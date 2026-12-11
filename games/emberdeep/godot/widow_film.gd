extends RefCounted
## Film-only staging. Enter through the real door, skip to the arena,
## speed up health thresholds and test actual bolt collisions. No save.
var started := false
var last := ""
var since := 0.0
var next := 0.0
var weapon_t := 0.0
var n := 0
var end_t := 0.0

func frame(m,dn,folder: String) -> bool:
	var w = dn.boss
	var h = m.hero
	var c = m.combat
	var dt: float = m.get_process_delta_time()
	if not started:
		if not is_instance_valid(w) or not w.has_method("silk_guard"):
			print("WIDOW FAIL ",dn.place_name)
			return true
		started = true
		c.hp_max=5000
		c.hp=c.hp_max
		h.global_position=w.hall.get_center()+Vector2(0,100)
		h.face(Vector2.UP)
		for a in [m.pip,m.ione]:
			a.global_position=h.global_position+Vector2(-70 if a==m.pip else 70,0)
		dn._open_gate("boss")
		m.cam.position=w.hall.get_center()-Vector2(0,38)
		m.cam.reset_smoothing()
		print("WIDOW START ",dn.place_name," ",w.hp)
		return false
	since+=dt
	if since>=next and n<465:
		_grab(m.get_viewport(),folder,n)
		n+=1
		next+=0.1
	if dn.cleared:
		end_t+=dt
		if end_t>1.6:
			print("WIDOW CLEAR ",dn.chests[-1][2]," frames ",n)
			return true
		return false
	if since>46 or not is_instance_valid(w):
		print("WIDOW TIMEOUT ",last)
		return true
	if last!=w.mode:
		print("WIDOW ",w.mode," ",w.phase," grip ",w.grip," frame ",n)
		last=w.mode
	var aim: Vector2 = h.global_position.direction_to(w.position)
	if w.mode=="coil" and w.elapsed>0.53 and w.phase==1:
		h.set_move_input(Vector2.RIGHT)
		h.want_dash()
	elif w.mode=="hatch" and w.elapsed>1.13 and w.phase==1:
		c.dot(w,w.hp_max,Color.WHITE)
	elif w.mode=="perch":
		if w.phase==2 and w.grip==w.tethers and w.elapsed<2.6:
			var d: Vector2 = w.pearls[1]-h.global_position
			if d.length()>10: h.set_move_input(d.normalized())
		elif w.elapsed>2.1 and weapon_t<=since:
			weapon_t=since+0.90
			var at: Vector2 = h.global_position+Vector2(0,-22)
			h.face(aim)
			var dir := at.direction_to(w.position-Vector2(0,32))
			var bow: bool = w.phase==2
			c.bolt(at,dir,740,0,true,Color("99ffff") if bow else Color("ff8034"),{"mult":1,"arrow":bow,"fire":not bow,"pierce":true})
	elif w.mode=="dazed":
		if h.global_position.distance_to(w.position)>52: h.set_move_input(aim)
		elif not h.busy(): h.want_attack(aim)
		if w.elapsed>2.55: c.dot(w,w.hp_max,Color.WHITE)
	elif w.mode=="stalk" and h.global_position.distance_to(w.position)<70 and not h.busy():
		h.want_attack(aim)
	return false

func _grab(vp: Viewport,folder: String,i: int):
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.resize(960,540,Image.INTERPOLATE_BILINEAR)
	img.save_png("%s/widow_%03d.png"%[folder,i])
