extends RefCounted
# In-game, isolated. Uses the actual quest queue, both siege waves and kill pickups.
const Shot=preload("res://depth_film.gd")
static func shots()->Array:
	var test:=new()
	var out:=[]
	for place in ["Start","Wick's End","Emberdeep","Wick's End"]:
		out.append([place,1.9,.79,Vector2.ZERO,"Lamp and dialogue",{"conversation_test":test,"wait":950}])
	return out
var held:=0
var done:={}
var phase:=0
var clock:=0
var last_row:=-1
var old_pos:=Vector2.ZERO
func verify(ok:bool,label:String):
	print("WICK ", "OK " if ok else "FAIL ",label)

func run(m,f,folder:String)->bool:
	if not m._film: return true
	var s=m.story
	var l=m.lamps
	var talk=m.fireside
	var h=m.hero
	var c=m.combat
	m._film_t+=1
	var i:int=m._film_i
	if i!=last_row:
		last_row=i
		phase=0
		clock=0
		s.active=true
		talk.testing=true
		c.hp_max=900.
		c.hp=900.
		if i==0:
			s.ready_up(null)
			verify(s._queue==["sunfall","elyndra","lamp"],"new campaign queue")
	if m.cut.playing:
		held+=1
		if held==4:
			var data:Dictionary=s.save_state()
			verify(data.pending.has(m.cut.id) and not data.seen.has(m.cut.id),"interrupted scene "+m.cut.id)
			m.cut.stop()
			held=0
		return false
	if talk.visible:
		held+=1
		var name:String=talk.key+str(talk.index)
		if held==6:
			done[name]=true
			Shot.snap(m.get_viewport(),folder+"/"+name)
			print("WICK conversation ",name)
		if held==10:
			var id:String=talk.key
			if talk.index==0 and talk.pages[0].size()>3:
				var arrow:=InputEventKey.new()
				arrow.pressed=true
				arrow.keycode=KEY_RIGHT
				talk.respond(arrow)
				verify(talk.selected==1,"question selection "+name)
			var prev:int=talk.index
			if i==1:
				var tap:=InputEventScreenTouch.new()
				tap.pressed=true
				tap.position=talk.zones[talk.selected].get_center()
				talk.respond(tap)
			elif i==2:
				var pad:=InputEventJoypadButton.new()
				pad.button_index=JOY_BUTTON_A
				pad.pressed=true
				talk.respond(pad)
			else:
				var enter:=InputEventKey.new()
				enter.keycode=KEY_E
				enter.pressed=true
				talk.respond(enter)
			verify(talk.index==prev+1,"single reply "+name)
			if not talk.visible:
				verify(talk.known(id),"answered "+id)
			held=0
		return false
	if not s._queue.is_empty(): return false
	clock+=1
	c.last_fight=-100.
	if i==0:
		if clock==18:
			verify(done.has("ash0"),"first direction")
			verify(l.oil>295.,"starts full")
			l.toggle()
			var before:float=l.oil
			l.fuel_tick(120.)
			verify(l.oil==before,"conservation")
			l.toggle()
			l.oil=61.
			l.fuel_tick(2.)
			verify(l.drop_for(false,false)==45.,"guaranteed low drop")
			l.fuel_tick(60.)
			l.toggle()
			verify(not h.lantern and l.oil==0.,"empty locks lamp")
			var save=JSON.parse_string(JSON.stringify(s.save_state()))
			l.oil=300.
			l.load_oil(save.lamp)
			verify(l.oil==0. and not h.lantern,"empty persists")
		if clock==23:
			Shot.snap(m.get_viewport(),folder+"/dry")
			l.dark_hunt(10.)
			verify(l.stalkers.size()==1,"outdoor pursuit")
		if clock==30:
			for hunter in l.stalkers:
				if is_instance_valid(hunter): hunter.queue_free()
			l.stalkers.clear()
			return true
	if i==1:
		if s.choices.has("wick_wave") and clock%12==0:
			for e in m.wick.attackers.values():
				if is_instance_valid(e) and not e.dead: c.dot(e,90000.,Color.WHITE)
		if s.choices.get("wick_saved",false) and talk.known("charge"):
			verify(talk.known("square") and s.ch==1,"rescued Wick and received mission")
			return true
	if i==2:
		if phase==0 and clock>=55:
			for list in m._doors.values():
				for door in list:
					if door.size()>4 and door[4].name=="Emberdeep":
						m._enter_dungeon(door)
						phase=1
						clock=0
						return false
		var d=m._dun
		if d==null: return false
		if phase==1 and clock==32:
			for coin in m.play._coins:
				if is_instance_valid(coin) and coin.fuel>0.: coin.queue_free()
			verify(done.has("threshold0"),"entrance conversation")
			l.oil=0.
			l.fuel_tick(.5)
			l.dark_time=0.
			l.next_hunt=8.
			l.dark_hunt(9.)
			verify(l.stalkers.size()==1 and c.oil_pressure>1.14,"dark hunter and damage")
			l.dark_hunt(30.)
			l.dark_hunt(30.)
			verify(l.stalkers.size()==2,"hunters limited")
			Shot.snap(m.get_viewport(),folder+"/hunt")
		if phase==1 and clock>=36 and clock<60:
			Shot.snap(m.get_viewport(),folder+"/oil_%03d"%clock)
		if phase==1 and clock==44:
			for e in l.stalkers:
				h.global_position=e.global_position
				c.dot(e,100000.,Color.WHITE)
				if not e.dead: c.dot(e,100000.,Color.WHITE)
			var found:=false
			for coin in m.play._coins:
				if is_instance_valid(coin) and coin.fuel>0.: found=true
			verify(found,"real flask spawned")
		if phase==1 and clock==55: Shot.snap(m.get_viewport(),folder+"/drop")
		if phase==1 and clock==125:
			verify(l.oil>0. and h.lantern,"walkover restores lamp")
			var original:float=l.oil
			l.toggle()
			var offline=JSON.parse_string(JSON.stringify(s.save_state()))
			l.oil=300.
			l.load_oil(offline.lamp)
			verify(is_equal_approx(l.oil,original) and not h.lantern,"partial oil and manual off persist")
			l.toggle()
			l.dark_hunt(3.)
			verify(is_equal_approx(c.oil_pressure,1.),"power normal after relighting")
			Shot.snap(m.get_viewport(),folder+"/relight")
			c.dot(d.keybearer,100000.,Color.WHITE)
			if is_instance_valid(d.key_node): h.global_position=d.key_node.global_position
		if phase==1 and clock==131:
			h.global_position=d.position+d.room_centre(1)
			m.cam.position=h.global_position
			m.cam.reset_smoothing()
		if phase==1 and clock==147:
			verify(done.has("warden0"),"warden conversation")
			# Stage the clear only. No fake kill or save call.
			d.cleared=true
			m.play.cleared.Emberdeep=true
			phase=2
		if phase==2 and talk.known("victory"):
			m._leave_dungeon()
			phase=3
			return true
	if i==3:
		if s.ch==2 and talk.known("well"):
			h.global_position=l.nearest_fire(l.WICK).global_position
			l.kindling()
		if s.ch==3 and talk.known("roads0"):
			verify(s.shards.has("hearth") and l.lit(l.WICK) and s.next_road()!="","torch and next shard directions")
			print("WICK COMPLETE ",done.keys())
			return true
	if clock>540:
		verify(false,"timeout row "+str(i))
		return true
	return false
