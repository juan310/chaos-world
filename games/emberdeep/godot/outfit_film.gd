extends RefCounted
## In-memory film fixture. Captures the real player, equipment and mount.
var seconds := 0.0
var shot := 0
var pieces := 0
var mounted := false
const ORDER := ["legs","armour","waist","arms","helmet"]

func frame(m, directory: String) -> bool:
	var h = m.hero
	var loot = m.play.loot
	if seconds==0.0:
		for a in [m.pip,m.ione]:
			if is_instance_valid(a): a.set_away(true)
		m.combat.level=33
		for slot in ORDER: loot.worn[slot]={}
		loot.apply()
		h.face(Vector2.DOWN)
	seconds += m.get_process_delta_time()
	if pieces<5 and seconds>=0.6+pieces*0.46:
		var slot: String = ORDER[pieces]
		loot.worn[slot]=loot.silk_piece(slot,33)
		loot.apply()
		pieces+=1
	var move := Vector2.ZERO
	if seconds>=3.2 and seconds<6.0:
		move=[Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN][clampi(int((seconds-3.2)/0.7),0,3)]
	elif seconds>=6.2 and seconds<7.65:
		h.want_attack(Vector2.RIGHT)
	elif seconds>=9.0:
		if not mounted:
			m.mounts.owned["horse"]=true
			m.mounts.choose("horse")
			m.mounts.toggle()
			mounted=true
			print("Armor mounted ",m.mounts.riding,"   pieces ",loot.silk_count())
		if seconds>=9.5: move=Vector2.RIGHT if seconds<10.9 else Vector2.DOWN
	h.set_move_input(move)
	if shot>=180: return true
	if seconds>=float(shot)/15.0:
		_capture(m.get_viewport(),directory,shot)
		shot+=1
	return false

var last_set: int = -1

func show_sets(m,directory: String) -> bool:
	var h=m.hero
	var l=m.play.loot
	if last_set<0:
		for a in [m.pip,m.ione]:
			if is_instance_valid(a): a.set_away(true)
		m.combat.level=33
	if shot>=360: return true
	seconds+=m.get_process_delta_time()
	var row:=mini(5,int(seconds/3.0))
	var phase:=seconds-row*3.0
	if row!=last_set:
		var id: String=l.Sets.DATA.keys()[row]
		for slot in ORDER: l.worn[slot]=l.Sets.piece(id,slot,33)
		l.worn.weapon={"name":["Sword","Glaive","Falchion","Ashbringer","Warpick","Gloamcleaver"][row],"r":l.Sets.DATA[id].rank,"aff":{}}
		l.apply()
		h.face(Vector2.DOWN)
		last_set=row
		print("Set ",id," ",l.set_count(id)," ",h.weapon_kind())
	var side:=Vector2.RIGHT if row%2==0 else Vector2.LEFT
	var move:=Vector2.ZERO
	if phase>0.48 and phase<0.93: move=Vector2.UP
	elif phase>=0.93 and phase<1.38: move=Vector2.DOWN
	elif phase>=1.38 and phase<1.78: move=side
	elif phase>=1.78 and phase<2.40: h.want_attack(side)
	h.set_move_input(move)
	if seconds>=float(shot)/20.0:
		_capture(m.get_viewport(),directory,shot)
		shot+=1
	return false

var engaged := false
var approaching := false

func knights(m,directory: String) -> bool:
	var h=m.hero
	var l=m.play.loot
	if last_set<0:
		for a in [m.pip,m.ione]:
			if is_instance_valid(a): a.set_away(true)
		m.combat.level=33
	m._banner.hide()
	m._banner_sub.hide()
	if shot>=300:
		print("Knight finish count ",m.combat.kills)
		return true
	seconds+=m.get_process_delta_time()
	var row:=mini(4,int(seconds/3.0))
	var phase:=seconds-row*3.0
	if row!=last_set:
		var id: String=["dawn","tempest","eclipse","forge","rose"][row]
		for slot in ORDER: l.worn[slot]=l.Sets.piece(id,slot,33)
		l.worn.weapon=l.Sets.weapon(id,33) if row<3 else {"name":"Ashbringer" if row==3 else "Gloamcleaver","r":4,"aff":{}}
		l.apply()
		h.face(Vector2.DOWN)
		m.combat.streak=0
		engaged=false
		approaching=false
		last_set=row
		print("Knight ",id," ",m.combat.gear.element," ",h.weapon_kind()," kills ",m.combat.kills)
	var move:=Vector2.ZERO
	if phase>0.42 and phase<0.81: move=Vector2.UP
	elif phase>=0.81 and phase<1.20: move=Vector2.DOWN
	if phase>=1.20 and not approaching:
		var e=m._spawn_enemy("skel",h.global_position+Vector2(87,0),1)
		e.engage()
		h.face(Vector2.RIGHT)
		m._film_pack.append(e)
		approaching=true
	if phase>=1.72 and not engaged:
		engaged=true
		h.want_attack(Vector2.RIGHT)
	h.set_move_input(move)
	if seconds>=float(shot)/20.0:
		_capture(m.get_viewport(),directory,shot)
		shot+=1
	return false

func _capture(vp: Viewport, directory: String, index: int) -> void:
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var center := img.get_size()/2
	var rect := Rect2i(center-Vector2i(320,294),Vector2i(640,440))
	img.get_region(rect).save_png("%s/outfit_%03d.png" % [directory,index])
