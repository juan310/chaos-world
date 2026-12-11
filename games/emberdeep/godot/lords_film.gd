extends RefCounted
## Scripted movement in live boss rooms. No puzzle completion shortcuts.
var time:=0.0
var n:=0
var seen:=false
var won:=false
var index:=0
var logged:=false
func frame(m,dn,folder: String,row:int) -> bool:
	var b=dn.boss
	var h=m.hero
	if not is_instance_valid(b) or b.get("ordeal")==null:
		print("TRIAL MISSING ",dn.place_name)
		return true
	var o=b.ordeal
	if time==0:
		index=row
		m.play._banner_t=0
		for ally in [m.pip,m.ione]: ally.set_away(true)
		dn._open_gate("boss")
		h.global_position=b.global_position+Vector2(0,108)
		h.face(Vector2.UP)
		m.combat.hp_max=6000
		m.combat.hp=6000
		b.engage()
		m.cam.position=h.global_position
		m.cam.reset_smoothing()
		print("TRIAL ",dn.place_name," ",b.display_name," ",o.key)
	time+=m.get_process_delta_time()
	var target:Vector2=h.global_position
	if o.live:
		seen=true
		match o.key:
			"bell","roots","nest","crown": target=o.sites[o.count]
			"seal","verdict": target=o.sites[0]
			"quench","rod","wreck": target=o.sites[0] if not o.lock else o.center
			"frost","wind": target=o.sites[1]
			"flank":
				target=o.center+Vector2.RIGHT*85 if h.global_position.y>o.center.y+10 and h.global_position.x<o.center.x+69 else o.center-Vector2.DOWN*44
				if h.global_position.distance_to(target)<14: h.want_attack(Vector2.DOWN)
			"tears","pearl": target=o.pearl(o.count)
			_: target=b.global_position
	elif seen:
		if b.broken_t>0: won=true
		target=b.global_position
		if h.global_position.distance_to(target)<56:
			h.want_attack(h.global_position.direction_to(target))
			target=h.global_position
	var delta:Vector2=target-h.global_position
	h.set_move_input(delta.normalized() if delta.length()>9 else Vector2.ZERO)
	if time>=float(n)/12 and n<102:
		_grab(m.get_viewport(),folder,index*102+n)
		n+=1
	if n>=102:
		print("TRIAL RESULT ",o.key," solved ",won," HP ",b.hp,"/",b.hp_max)
		return true
	return false

func _grab(vp:Viewport,folder:String,i:int):
	await RenderingServer.frame_post_draw
	var img:=vp.get_texture().get_image()
	img.resize(896,504,Image.INTERPOLATE_LANCZOS)
	img.save_png("%s/lord_%03d.png"%[folder,i])
