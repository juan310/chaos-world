extends CanvasLayer
# Conversations take place on the map. Only a real reply marks a conversation complete.
const Art=preload("res://wick_art.gd")
const GOLD:=Color("ffd285")
const LETTER:=Color("fff1d4")
const WICK:="Wick's End"
const NAMES:={"pip":"Pip","noble":"Mayor Esk","hero":"Aurel","light":"Cinder","lord":"The Gloam Warden","briar":"Briar","captain":"Watch Captain"}
var m
var ui:Control
var key:=""
var pages:=[]
var index:=0
var selected:=0
var zones:=[]
var until:=0
const Tales=preload("res://realm_tales.gd")
var elapsed:=0.
var testing:=false
var current_face:Texture2D
var tucked:=[]
var owns_pause:=false

func setup(main):
	m=main
	layer=48
	process_mode=Node.PROCESS_MODE_ALWAYS
	ui=Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ui)
	ui.draw.connect(paint)
	hide()

func known(id:String)->bool:
	return m.story.choices.get("talks",{}).has(id)

func begin(id:String,lines:Array)->bool:
	if known(id) or visible or lines.is_empty(): return false
	elapsed=0.
	key=id
	pages=lines.duplicate(true)
	index=0
	m.hero.set_move_input(Vector2.ZERO)
	if m.touch!=null:
		m.touch._held.clear()
		m.touch._stick_i=-1
		m.touch._atk_t=-1.
		m.touch.move_vec=Vector2.ZERO
		m.touch.run=false
	# Keep the town and the actual characters in view, free of quest text and banners.
	tucked.clear()
	for hud in [m._bars.get_parent(),m.play._hud,m.touch]:
		if hud.visible:
			tucked.append(hud)
			hud.hide()
	show()
	owns_pause=not m._film and not get_tree().paused
	if owns_pause: get_tree().paused=true
	present()
	return true

func present():
	selected=0
	until=Time.get_ticks_msec()+180
	var face:String=pages[index][0]
	current_face=null
	if face=="hero": current_face=m.hero.portrait()
	elif face=="light": current_face=preload("res://rift.gd").tile("PORTRAITS",7) if key.begins_with("rift") else Art.icon("lantern")
	elif face in ["voice","echo"]:
		current_face=preload("res://rift.gd").tile("PORTRAITS",m._dun.domain) if face=="echo" else preload("res://rift.gd").tile("CASTLES",m._dun.domain)
	elif face=="lord":
		var lord=m._dun.boss
		if is_instance_valid(lord) and lord.model!=null:
			lord.model.stage.render_target_update_mode=SubViewport.UPDATE_ONCE
			current_face=lord.model.texture
	else:
		var r:Array=m._meta[face]
		var spr:=AtlasTexture.new()
		spr.atlas=m._sheet
		spr.region=Rect2(r[0],r[1],r[2],r[3])
		current_face=spr
	ui.queue_redraw()

func answer(option:int):
	if not visible: return
	var row:Array=pages[index]
	if option==1 and row.size()>3: pages.insert(index+1,row[4])
	index+=1
	if index<pages.size():
		present()
		return
	var q:Dictionary=m.story.choices
	if not q.has("talks"): q.talks={}
	q.talks[key]=true
	hide()
	current_face=null
	for hud in tucked: hud.show()
	tucked.clear()
	if owns_pause: get_tree().paused=false
	owns_pause=false
	m.play.save_game()

func _input(e:InputEvent):
	if not visible or m._film: return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec()<until: return
	respond(e)

func respond(e:InputEvent):
	if not visible: return
	var change:=false
	var confirm:=false
	if e is InputEventKey and e.pressed and not e.echo:
		change=e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_TAB]
		confirm=e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E,KEY_J]
	elif e is InputEventJoypadButton and e.pressed:
		change=e.button_index in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]
		confirm=e.button_index==JOY_BUTTON_A
	elif (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION):
		for i in zones.size():
			if zones[i].has_point(e.position):
				answer(i)
				return
	if change and pages[index].size()>3:
		selected=1-selected
		ui.queue_redraw()
	if confirm: answer(selected)

func _process(dt:float):
	if visible and key.begins_with("rift"):
		elapsed+=dt
		ui.queue_redraw()

func paint():
	if not visible or index>=pages.size(): return
	var vp:=ui.size
	var font:=ThemeDB.fallback_font
	var row:Array=pages[index]
	var width:=minf(1340.,vp.x-80.)
	var rect:=Rect2((vp.x-width)*.5,vp.y-335.,width,298.)
	var o:=rect.position
	var speaker:String=NAMES.get(row[0],"")
	if key.begins_with("myth") and row[0]=="lord": speaker=m._dun.boss.display_name
	if key.begins_with("rift"):
		Tales.backdrop(self)
		if row[0]=="echo": speaker=Tales.TALES[m._dun.domain][1]
		if row[0] in ["voice","lord"]: speaker=Tales.A.Lords[m._dun.domain]
	else: ui.draw_rect(Rect2(Vector2.ZERO,vp),Color(0.025,.014,.055,.29))
	ui.draw_rect(rect.grow(6),Color("100e1a"))
	ui.draw_rect(rect,Color("201c30"))
	ui.draw_rect(rect,Color("b68553"),false,3.)
	ui.draw_rect(rect.grow(-9),Color("584051"),false,2.)
	var box:=Rect2(o+Vector2(28,28),Vector2(209,242))
	ui.draw_rect(box,Color("141322"))
	ui.draw_rect(box,Color("705045"),false,2.)
	for corner in [box.position,box.end,Vector2(box.end.x,box.position.y),Vector2(box.position.x,box.end.y)]:
		ui.draw_rect(Rect2(corner-Vector2(4,4),Vector2(8,8)),GOLD)
	if current_face!=null:
		var sz:=current_face.get_size()
		var k:=minf(184./sz.x,213./sz.y)
		if row[0]=="lord": k=minf(2.48,218./sz.y) if key.begins_with("rift") or key.begins_with("myth") else 2.48
		ui.draw_texture_rect(current_face,Rect2((box.get_center()-sz*k*.5).round(),sz*k),false)
	var start:=o+Vector2(270,57)
	var span:=width-301.
	ui.draw_string(font,start,speaker,HORIZONTAL_ALIGNMENT_LEFT,-1,35,GOLD)
	var hint:="Tap a reply" if m.touch.active else "E  /  A     Continue"
	if row.size()>3 and not m.touch.active: hint="Arrows   Choose      E  /  A   Reply"
	ui.draw_string(font,start+Vector2(0,-4),hint,HORIZONTAL_ALIGNMENT_RIGHT,span,20,Color("c1b5c7"))
	ui.draw_line(start+Vector2(0,15),start+Vector2(span,15),Color("604658"),2.)
	ui.draw_multiline_string(font,start+Vector2(0,56),row[1],HORIZONTAL_ALIGNMENT_LEFT,span,29,3,LETTER)
	zones.clear()
	var count:=2 if row.size()>3 else 1
	var cell:=(span-15.*(count-1))/count
	for i in count:
		var r:=Rect2(o+Vector2(270.+i*(cell+15.),208.),Vector2(cell,62))
		zones.append(r)
		ui.draw_rect(r,Color("5b3828") if i==selected else Color("312b42"))
		ui.draw_rect(r,GOLD if i==selected else Color("836986"),false,2.)
		ui.draw_string(font,r.position+Vector2(0,40),row[2+i],HORIZONTAL_ALIGNMENT_CENTER,cell,24,LETTER)

func check()->bool:
	if visible: return true
	var s=m.story
	if m._dun!=null and (m._dun.domain>=0 or m._dun.myth>=0):
		if (m._film and not testing) or m.cut.playing or m.play.menu_open() or m._big_map or m.combat.hp<=0. or m._fallen>0.: return false
		if m._dun.myth>=0: return preload("res://myths.gd").scene(self,m._dun)
		return Tales.check(self,m._dun)
	if not s.active or (m._film and not testing) or m.cut.playing or not s._queue.is_empty(): return false
	if m.play.menu_open() or m._big_map or m.combat.hp<=0. or m._fallen>0 or s._ask!="": return false
	if not m._film and (not m.play.tutor.intro_done or m.play.calling.id==""): return false
	var d=m._dun
	if d!=null:
		if d.pit or d.set_rematch: return false
		var room:int=d._room_of(Vector2i((m.hero.global_position-d.position)/m.T))
		if d.place_name=="Emberdeep":
			if d.cleared:
				return begin("victory",[
					["light","I can hear them again. Every voice at the well. The Hearthshard is safe inside the lantern.","How do we get home?"],
					["pip","Take the hoard against the north wall. Raise the lantern here to leave. Back in Wick’s End, light the torch by the well.","Let’s bring it home."]])
			if d.has_key and room in [1,d.last_hall] and is_instance_valid(d.boss):
				return begin("warden",[
					["lord","Sixty winters I fed that fire. When the sun fell, where was your goddess?","Those people still need you."],
					["hero","I don’t remember the day the sun fell. I remember a boy trapped in a well house. He’s waiting for me to come back.","Stand your ground."],
					["lord","Then take my watch, little flame. Let’s see how long you last.","Draw your blade."],
					["light","Watch for the glowing seal on the floor. Stand inside until it shines. That breaks his guard.","I’ll hold the seal."]])
			if room==0 and not d.has_key:
				return begin("threshold",[
					["pip","Gran scratched a lantern into this stone. She came this way! The Keybearer patrols past the ambush hall.","What opens the last gate?"],
					["light","Bring down the Keybearer and walk over the Hall Key. Follow the galleries to the Warden. Save a potion for the fight.","Find the Hall Key."]])
		if not d.cleared and room==0 and (s.ROADS.has(d.place_name) or s.ISLES.has(d.place_name)):
			var road:Array=s.ROADS.get(d.place_name,s.ISLES.get(d.place_name,[]))
			return begin("trail_"+road[0],[["light","I can feel %s under our feet. Find the Hall Key and face the keeper of %s."%[road[1],d.place_name],"Into the dark."]])
		return false
	if m.indoors(): return false
	if s.choices.has("wick_wave"):
		if s.choices.wick_wave==0 and not known("square") and m.wick.attackers.is_empty() and s._near(WICK,11):
			return begin("square",[
				["pip","Aurel! My little brother’s hiding in the well house. The wolves are between us. Please, get them away from the well!","I’ll clear the square.","Where are the guards?",["captain","I sent them to carry the wounded. We’ll hold the gate. You take the wolves and watch for a second rush.","I’ve got the well."]]])
		return false
	if m.combat.in_fight() or m.base.builder.active: return false
	if s.ch==3 and not known("ash") and not known("oil"):
		return begin("oil",[["light","Our lantern burns oil now. Watch the gauge by your health. Walk over amber flasks from fallen monsters to refill it. An empty lamp draws stronger hunters.","Show me the next shard."]])
	var controls:="Tap Lantern" if m.touch.active else "Press L or hold RB and tap LT"
	if s.ch==0:
		return begin("ash",[
			["light","Aurel, listen. That’s the alarm bell at Wick’s End. Follow the gold arrow. Someone there is still ringing it.","I’m on my way.","Why does the flame shake?",["light","I’ve never been this far from a hearth. Maren used to cup her hands around the glass when I got scared.","I’ll keep you safe."]],
			["light","%s to save oil in daylight. Pick up amber flasks from fallen monsters. If I go dark, more will come. They’ll hit harder, too."%controls,"Follow the bell."]])
	if s.ch==1 and not m.play.cleared.has("Emberdeep") and (s._near(WICK,16) or not s.choices.get("wick_saved",false)):
		return begin("charge",[
			["noble","You saved the square. See those black windows? We can’t hold another night. Our old protector stole the Hearthshard.","Where did he take it?","Why would he steal it?",["noble","He stood watch alone for sixty years. Last winter he stopped calling us by name. Then he stopped opening the gate.","What became of him?"]],
			["pip","The Gloam Warden took it into the Emberdeep. Follow the gold arrow. I know a way past his gate.","I’ll bring back the Hearthshard."]])
	if s.ch==2 and not m.lamps.lit(WICK):
		if s._near(WICK,11):
			return begin("well",[["pip","There! The torch by the well. Raise your lantern beside it and the whole town will see us.","Light the torch."]])
		return begin("home",[["light","Take the Hearthshard to Wick’s End. Stand by a cold torch and raise the lantern. A fireplace inside a house works too.","Back to Wick’s End."]])
	if s.ch==3 and s.road_shards()<3:
		var n:int=s.road_shards()
		return begin("roads%d"%n,[["pip",("Look! There’s light in Gran’s window. " if n==0 else "That makes %d of the three we need. "%n)+s.road_tip(),"Follow the next light.","Why Last Bell?",["light","The gate listens for three different notes. Each road shard sings one. We can choose which three to bring.","Let’s go."]]])
	if s.ch in [4,6,10,11,12,13] and not s.choices.get("searching",false):
		var line:String={4:"Three notes. Hear them? The gate of Last Bell will open now. Find King Corvin in the great hall.",6:"The king remembers a name. Hollis Vane hid his papers in the Catacombs. Find them before the Regent does.",10:"We’ll need a ship. Sail to Drowned Harbor or Stormwatch. Two shards are still calling from across the sea.",11:"One call comes from the Tide Temple, the other from the Storm Eye. We need both shards before we face the Maw.",12:"Both lights are steady. It’s time to climb to Sun’s Core Rim. Take supplies for the descent.",13:"The Spiral Stair leads to the Heart of the Gloam. Whatever you decide down there, I’ll stay with you."}[s.ch]
		return begin("act%d"%s.ch,[["light",line,"Lead the way."]])
	return false
