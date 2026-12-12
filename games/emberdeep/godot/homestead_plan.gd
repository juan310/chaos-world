extends RefCounted
# A plan is only a preview until the second corner is confirmed.
const TOOLS := ["Piece","Line","Fill","Room"]
const HOMES := [
	["Cottage","floor_stone","wall_timber","door_timber","window_timber","roof_thatch"],
	["Lodge","floor_planks","wall_logs","door_timber","window_timber","roof_tile"],
	["Keep","floor_tiles","wall_stone","door_stone","window_stone","roof_slate"]]
var tool:=0
var style:=0
var anchor=null
var plan:Array=[]
var cost:=[0,0,0]
var dims:=Vector2i.ZERO
var undo_stack:Array=[]
var hide:=false
var batching:=false
var panel:=Rect2()
var bad=null

func cancel():
	anchor=null
	plan.clear()
	bad=null

func switch(b,index:int):
	cancel()
	b._drag=0
	tool=index
	if tool==3:
		b.gi=0
		b.ii["Rooms"]=b.groups.Rooms.find(HOMES[style][2])
	elif tool>0 and not paintable(b):
		b.gi=0
		b.ii["Rooms"]=0
	b._refresh()

func paintable(b)->bool:
	return b.cat[b.key_now()].kind in ["wall","fence","roof","floor","window"]

func add(b,key:String,c:Vector2i):
	var layer:String=b.layer_of(b.cat[key])
	var existing=b._grid[layer].get(c)
	if existing!=null and existing.k==key: return
	plan.append([key,c])
	for i in 3: cost[i]+=b.cat[key].cost[i]

func quote(b)->String:
	plan.clear()
	bad=null
	cost=[0,0,0]
	if tool==0: return b.check_place(b.key_now(),b.ghost)
	if anchor==null: return "" if b.on_land(b.ghost) else "outside your land"
	var a:Vector2i=anchor
	var z:Vector2i=b.ghost
	if tool==1:
		if absi(z.x-a.x)>=absi(z.y-a.y): z.y=a.y
		else: z.x=a.x
	var lo:=a.min(z)
	var hi:=a.max(z)
	dims=hi-lo+Vector2i.ONE
	if maxi(dims.x,dims.y)>64 or dims.x*dims.y>400: return "split into smaller sections (400 tiles max)"
	if tool==3 and (dims.x<5 or dims.y<4): return "room needs at least 5 × 4 tiles"
	var home:Array=HOMES[style]
	var entry:=Vector2i(lo.x+dims.x/2,hi.y)
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var c:=Vector2i(x,y)
			if tool!=3:
				add(b,b.key_now(),c)
				continue
			add(b,home[1],c)
			if y==lo.y or y==hi.y or x==lo.x or x==hi.x:
				var key:String=home[2]
				if c==entry: key=home[3]
				elif y==hi.y and (x==lo.x+1 or x==hi.x-1): key=home[4]
				add(b,key,c)
			add(b,home[5],c)
	if plan.is_empty(): return "already built"
	if tool==3:
		var outside:=entry+Vector2i.DOWN
		if b._grid.thing.has(outside) or b._ground_ok(outside,b.main.world.level_at(b.base.centre))!="":
			bad=outside
			return "clear the doorway first"
	for step in plan:
		var msg:String=b.check_place(step[0],step[1],true)
		if msg!="":
			bad=step[1]
			return msg
	var need:=[]
	if cost[1]>b.wood: need.append("%d wood"%[cost[1]-b.wood])
	if cost[2]>b.stone: need.append("%d stone"%[cost[2]-b.stone])
	if not need.is_empty(): return "gather "+" and ".join(need)+" more"
	return b._afford(cost)

func remember(batch:Array):
	undo_stack.append(batch)
	if undo_stack.size()>24: undo_stack.pop_front()

func commit(b)->bool:
	if tool==0:
		if not b.place(b.key_now(),b.ghost): return false
		remember([b.items.back()])
		return true
	if anchor==null and b.on_land(b.ghost):
		anchor=b.ghost
		return true
	b.why=quote(b)
	if b.why!="": return false
	batching=true
	var made:=[]
	for step in plan:
		# All layers, existing footprints, and total materials checked together above.
		if not b.place(step[0],step[1],true):
			for it in made: b.remove_item(it,true)
			finish(b)
			return false
		made.append(b.items.back())
	remember(made)
	finish(b)
	b.main.combat.sfx("pickup")
	b.main.combat.burst(b.feet_of(made.back()),Color("ffcf81"),22,52.,true)
	b.main._say("Built %d pieces for %s."%[made.size(),b.cost_text(cost)])
	cancel()
	return true

func finish(b):
	batching=false
	b._roof_groups()
	b.base.apply()
	b._save_soon()

func undo(b):
	cancel()
	batching=true
	while not undo_stack.is_empty():
		var count:=0
		for it in undo_stack.pop_back():
			var layer:String=b.layer_of(b.cat[it.k])
			if is_same(b._grid[layer].get(Vector2i(it.x,it.y)),it):
				b.remove_item(it,true)
				count+=1
		if count:
			b.main._say("Returned the cost of %d pieces."%count)
			break
	finish(b)
	b._refresh()

func draw(b,ci):
	var size:=Vector2.ONE*float(b.main.T)
	var color:=Color("62e9c4") if b.why=="" else Color("ffa090")
	var start:Vector2i=anchor
	for step in plan:
		var r:=Rect2(Vector2(step[1])*size,size)
		var kind:String=b.cat[step[0]].kind
		if tool==3 and kind=="roof": continue
		var ink:=color
		if kind=="door": ink=Color("ffc465")
		if kind=="window": ink=Color("8ad4ff")
		var strong:=kind not in ["floor","roof"]
		ci.draw_rect(r,Color(ink,.57 if strong else .17))
		ci.draw_rect(r.grow(-1),Color(ink,.8),false,1.5)
		if strong and kind!="fence":
			var center:=r.get_center()
			ci.draw_line(center-Vector2(8,0),center+Vector2(8,0),ink,3)
	ci.draw_rect(Rect2(Vector2(start)*size,size),Color.WHITE,false,3)
	ci.draw_rect(Rect2(Vector2(b.ghost)*size,size),color,false,3)
	if bad!=null: ci.draw_rect(Rect2(Vector2(bad)*size,size),Color.RED,false,4)

func toolbar(b,ci,x,y,w,k,touch):
	var h:float=44.*k
	panel=Rect2(x,y,w,h)
	ci.draw_rect(panel,Color("101b25f7"))
	var tx:float=x+9*k
	var labels:=TOOLS.duplicate()
	labels.append("Style  /  "+HOMES[style][0] if tool==3 else "Style  V")
	labels.append("Show roof" if hide else "Hide roof")
	labels.append("Undo")
	if anchor!=null: labels.append("Cancel")
	for i in labels.size():
		var fs:=int(16*k)
		var tw:float=b._font.get_string_size(labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+28.*k
		var rect:=Rect2(tx,y+4*k,tw,36*k)
		ci.draw_rect(rect,Color("e9b765") if i==tool else Color("254054"))
		ci.draw_string(b._font,rect.position+Vector2(0,24*k),labels[i],HORIZONTAL_ALIGNMENT_CENTER,tw,fs,Color("142433") if i==tool else Color("eff4ed"))
		b._cells.append([rect,"tool",i])
		tx+=tw+5*k
	var guidance:="Choose a tool   •   G cycle   H roof   Z undo"
	if tool!=0:
		guidance="Pick the first corner" if anchor==null else "Confirm opposite corner   •   Esc cancels"
		if tool==1 and anchor!=null: guidance="Confirm the end of your line"
	if touch and tool==0: guidance="Pick a piece and tap the ground"
	if x+w-tx>410*k:
		ci.draw_string(b._font,Vector2(tx+14*k,y+28*k),guidance,HORIZONTAL_ALIGNMENT_LEFT,w-(tx-x)-16*k,int(16*k),Color("96edd7"))

func command(b,i:int):
	if i<4: switch(b,i)
	elif i==4:
		if tool==3:
			style=(style+1)%HOMES.size()
			b.ii["Rooms"]=b.groups.Rooms.find(HOMES[style][2])
		else: b.variant+=1
	elif i==5:
		hide=not hide
		b._roof_layer.queue_redraw()
	elif i==6: undo(b)
	else: cancel()
	b._refresh()
