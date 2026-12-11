extends "res://boss.gd"
## Saltgrave Sea Caves. Break each silk mooring, then punish the fall.
const Rig = preload("res://widow_rig.gd")
const Silk = preload("res://widow_silk.gd")
const CAVE := "Saltgrave Sea Caves"
const ICE := Color("71f3ed")
const LIME := Color("c0f660")
const THREAD := Color("c2d5ff")
var rig
var silk
var hall: Rect2
var anchors := []
var pearls := []
var snares := []
var spit := []
var stains := []
var eggs := []
var brood := []
var mode := "nest"
var grip := 0
var tethers := 0
var elapsed := 0.0
var span := 0.0
var target := Vector2.ZERO
var source := Vector2.ZERO
var look := Vector2.DOWN
var on_rock := 0.0
var beat := 0
var volley := 0
var _watch := 0.0
var _grace := 0.0
var _shot_lock := 0.0
var _standing := [false,false]
var _cool := [0.0,0.0]
var _emit_at := 0.0
var _lift_y := 0.0
var _rear := 0.0
var _snap := 0.0
var _shade: Polygon2D

func crown(d: Dictionary) -> void:
	super.crown(d)
	var r: Rect2i = world.rooms[1]
	hall = Rect2(world.position+Vector2(r.position)*world.T,Vector2(r.size)*world.T)
	for side in [-1,1]:
		anchors.append(hall.get_center()+Vector2(side*hall.size.x*0.27,-hall.size.y*0.39))
		pearls.append(hall.get_center()+Vector2(side*hall.size.x*0.31,hall.size.y*0.26))
	_spr.hide()
	_aura.hide()
	_bar.hide()
	for child in get_children():
		if child is Polygon2D and child != _aura:
			_shade = child
			break
	_shade.scale = Vector2(3.3,3.0)
	radius = 39
	body_h = 74
	rig = Rig.new()
	add_child(rig)
	rig.position.y = -32
	silk = Silk.new()
	silk.queen = self
	silk.z_index = -1
	add_child(silk)
	state = "wander"

func _inside() -> bool:
	return is_instance_valid(hero) and combat.hp > 0 and hall.has_point(hero.global_position)

func engage() -> void:
	if not dead and mode == "nest" and _inside():
		state = "hunting"
		look = Vector2.DOWN
		_watch = 0
		_begin_move("wake",1.05)

func calm() -> void:
	if dead or mode == "nest":
		return
	for e in brood:
		if is_instance_valid(e) and not e.dead:
			combat.unregister(e)
			e.queue_free()
	brood.clear()
	for group in [spit,stains,snares,eggs]:
		group.clear()
	mode = "nest"
	phase = 1
	hp = hp_max
	state = "wander"
	global_position = home
	beat = 0
	grip = 0
	on_rock = 0
	_grace = 0
	_shot_lock = 0
	_flash = 0
	_burn_t = 0
	cond.clear()
	cond_pow.clear()
	_kb = Vector2.ZERO
	broken_t = 0
	_shade.show()
	rig.position.y = -32
	rig.curl = 0
	rig.animate(1,Vector2.DOWN,0,0,0,0,0,0)
	silk.queue_redraw()

func _begin_move(id: String, seconds: float) -> void:
	mode = id
	elapsed = 0
	span = seconds
	source = global_position

func _bound(p: Vector2) -> Vector2:
	return p.clamp(hall.position+Vector2(44,47),hall.end-Vector2(44,30))

func _enter_phase(n: int) -> void:
	phase = n
	tethers = 4 if n == 2 else 6
	grip = tethers
	volley = 0
	_cool = [0.0,0.0]
	_standing = [false,false]
	_grace = 0
	_shot_lock = 0
	target = anchors[n-2]
	_begin_move("climb",1.25)
	combat.sfx("dash",0.56)
	combat.number(global_position-Vector2(0,100),"TO THE WALL",ICE,true)

func high() -> bool:
	return mode in ["climb","perch","drop"]

func poise_cap() -> float:
	return 0.0 # silk moorings replace the ordinary guard meter

func is_broken() -> bool:
	return mode == "dazed"

# True consumes the blow before ordinary damage, poise and status effects.
func silk_guard(opts: Dictionary) -> bool:
	if not high() and mode != "nest":
		return false
	if mode == "perch" and opts.get("airborne",false) and not opts.get("ally",false) and _shot_lock <= 0:
		_shot_lock = 0.34
		grip -= 1
		_flash = 0.86
		combat.sfx("dash",1.6)
		combat.burst(global_position-Vector2(0,35),ICE,17,32,true)
		combat.number(global_position-Vector2(0,94),"%d LEFT" % grip if grip else "FALLING!",ICE,true)
		if grip <= 0:
			target = _bound(hall.get_center()+Vector2(0,12))
			_begin_move("drop",0.64)
	return true

func cap_blow(amount: float) -> float:
	if high() or mode == "nest": return 0.0
	var cap := hp_max*(0.66 if phase==1 else 0.33) if phase<3 else 0.0
	return clampf(amount,0,maxf(0,hp-cap))

func take_hit(amount: float, dir: Vector2, kb: float, stagger: bool, stop: float) -> bool:
	if high() or mode == "nest" or dead:
		return false
	# A large crit cannot skip a climb. Show the damage actually applied.
	return super.take_hit(cap_blow(amount),dir,0,false,stop)

func _die(dir: Vector2) -> void:
	super._die(dir)
	silk.hide()
	for e in brood:
		if is_instance_valid(e) and not e.dead:
			combat.unregister(e)
			e.queue_free()
	_begin_move("dead",1)

func _process(dt: float) -> void:
	if not is_instance_valid(rig):
		return
	if dead:
		elapsed += dt
		rig.curl = smoothstep(0,0.55,elapsed)
		rig.animate(dt,look,0,0,0,0,0,0)
		rig.modulate.a = 1-smoothstep(0.4,1.4,elapsed)
		_shade.color.a = rig.modulate.a*0.32
		return
	if not _inside():
		if mode != "nest":
			calm()
		return
	if mode == "nest":
		engage()
	_watch += dt
	if not high():
		# Use the normal critter burn, status and hit-stop handling.
		var held := freeze_t>0 or has_cond("stun") or has_cond("frozen")
		super._process(dt)
		if dead or held:
			return
	else:
		_flash = maxf(0,_flash-dt*8)
		_burn_t = maxf(0,_burn_t-dt)
		if not cond.is_empty(): _run_cond(dt)
		_shot_lock -= dt
	if combat.hp <= 0:
		return
	combat.last_fight = combat._clock
	var before := global_position
	elapsed += dt
	_grace = maxf(0,_grace-dt)
	var u := clampf(elapsed/span,0,1)
	var smooth := smoothstep(0,1,u)
	var player: Vector2 = hero.global_position
	_rear = 0
	_lift_y = 0
	_snap = 0
	match mode:
		"wake":
			_rear = sin(u*PI)
			if u>=1: _begin_move("stalk",0.9)
		"stalk":
			look = global_position.direction_to(player)
			if global_position.distance_to(player)>73:
				global_position = _bound(global_position.move_toward(player,dt*(82+phase*15)))
			if u>=1:
				match beat%4:
					0:
						target = _bound(player+hero.velocity.limit_length(140)*0.20)
						_begin_move("coil",0.93-phase*0.08)
					1:
						_web(player)
						_begin_move("spin_web",1.24)
					2:
						_acid(player)
						_begin_move("spit",1.35)
					3:
						_nest()
						_begin_move("hatch",1.26)
				beat += 1
		"coil":
			look = global_position.direction_to(target)
			_rear = smooth
			if u>=1:
				_begin_move("pounce",0.34)
				combat.sfx("swing",0.53)
		"pounce":
			_lift_y = sin(u*PI)*31
			_snap = u
			global_position = source.lerp(target,smooth)
			if u>=1:
				combat.ring(target,68,Color("ff7852"),0.33,5)
				combat.burst(target,Color("fe995c"),20,34,true)
				combat.trauma = maxf(combat.trauma,0.29)
				if player.distance_to(target) < 68:
					combat.hurt_hero(dmg*1.35,source,self)
				_begin_move("rest",0.78)
		"rest","hatch","spin_web","spit":
			_rear = sin(PI*minf(u*1.7,1.0))*0.65 if mode!="rest" else 0.0
			_snap = 1-smooth if mode=="rest" else 0.0
			if u>=1: _begin_move("stalk",0.95-phase*0.13)
		"climb":
			global_position = source.lerp(target,smooth)
			look = Vector2.DOWN
			on_rock = smoothstep(0.42,1,u)
			if u>=1:
				_begin_move("perch",1)
				_emit_at = 0.5
				_nest()
		"perch":
			var base: Vector2 = anchors[phase-2]
			global_position.x = base.x+sin(elapsed*1.45)*41
			_rear = maxf(0,1-absf(elapsed-_emit_at)*2)
			_pearls(dt,player)
			if elapsed>=_emit_at:
				match volley%4:
					0,2: _acid(player)
					1: _web(player)
					3: _nest()
				volley += 1
				_emit_at += 2.0 if phase==2 else 1.55
		"drop":
			global_position = source+(target-source)*Vector2(smooth,u*u)
			on_rock = 1-smooth
			_lift_y = sin(u*PI)*40
			if u>=1:
				combat.ring(target,115,ICE,0.45,8)
				combat.trauma = 0.52
				combat.sfx("hurt",0.49)
				for e in brood:
					if is_instance_valid(e) and not e.dead and e.global_position.distance_to(target)<115:
						combat.dot(e,e.hp+1,ICE)
				_begin_move("dazed",3.0)
		"dazed":
			if u>=1:
				beat = 0
				_begin_move("stalk",0.9)
	_hazards(dt,player)
	var pace := before.distance_to(global_position)/maxf(dt,0.001) if mode in ["stalk","climb","perch"] else 0.0
	rig.curl = move_toward(rig.curl,0.52 if mode=="dazed" else 0.0,dt*4)
	rig.position.y = -32-on_rock*16
	rig.modulate.a = 0.66 if (global_position-player).length()<49 and player.y<global_position.y else 1.0
	_shade.visible = on_rock<0.7
	rig.animate(dt,look,pace,0,on_rock,_rear,_snap,_flash)
	rig.position.y -= _lift_y
	silk.queue_redraw()

func _pearls(dt: float,p: Vector2) -> void:
	for i in 2:
		_cool[i] = maxf(0,_cool[i]-dt)
		var inside := p.distance_to(pearls[i]) < 28
		var trigger: bool = inside and not _standing[i] and _cool[i]<=0
		_standing[i] = inside
		if trigger:
			_cool[i] = 5.0
			var from: Vector2 = pearls[i]-Vector2(0,14)
			var dir := from.direction_to(global_position-Vector2(0,body_h*0.4))
			combat.bolt(from,dir,580,0,true,ICE,{"mult":0.7,"stop":0,"skill":true,"pierce":true,"size":16})
			combat.sfx("swing",1.8)

func _web(p: Vector2) -> void:
	var d := Vector2(1,0.45 if beat%2==0 else -0.45)
	if high(): d = Vector2(0.32 if phase==2 else -0.32,1)
	snares.append([_bound(p-d*155),_bound(p+d*155),-0.92])
	combat.sfx("swing",1.33)

func _acid(p: Vector2) -> void:
	for i in range(-1,2):
		if phase==1 and i!=0: continue
		spit.append([global_position-Vector2(0,34),_bound(p+Vector2(i*77,abs(i)*31)),0.0])
	combat.sfx("swing",0.74)

func _nest() -> void:
	brood = brood.filter(func(e):return is_instance_valid(e) and not e.dead)
	for side in [-1,1]:
		if brood.size()+eggs.size()>=4: break
		eggs.append([hall.get_center()+Vector2(side*147,-39),1.1])

func _hazards(dt: float,p: Vector2) -> void:
	for egg in eggs.duplicate():
		egg[1] -= dt
		if egg[1]<=0:
			brood.append_array(world.summon(egg[0],1,maxi(1,level-2),"spiderling"))
			eggs.erase(egg)
	for glob in spit.duplicate():
		glob[2] += dt
		if glob[2]>=1.03:
			var spot: Vector2 = glob[1]
			stains.append([spot,4.1,0.0])
			for web in snares.duplicate():
				if Geometry2D.get_closest_point_to_segment(spot,web[0],web[1]).distance_to(spot)<44:
					snares.erase(web)
					combat.number(spot,"SILK MELTED",LIME,false)
			combat.burst(spot,LIME,15,32,true)
			spit.erase(glob)
	for puddle in stains.duplicate():
		puddle[1] -= dt
		puddle[2] -= dt
		if puddle[1]<=0:
			stains.erase(puddle)
		elif puddle[2]<=0 and p.distance_to(puddle[0])<42:
			puddle[2] = 0.78
			combat.hurt_hero(dmg*0.48,puddle[0],self)
	for web in snares.duplicate():
		web[2] += dt
		if web[2]>5.5:
			snares.erase(web)
		elif web[2]>=0 and Geometry2D.get_closest_point_to_segment(p,web[0],web[1]).distance_to(p)<12:
			if hero.dashing() or combat.gear.get("webproof",false):
				snares.erase(web)
				combat.burst(p,THREAD,16,19,true)
			elif _grace<=0:
				combat.shove_hero(Vector2.ZERO,1.25)
				combat.number(p-Vector2(0,54),"WEBBED",THREAD,false)
				_grace = 1.3

func advice() -> String:
	match mode:
		"perch": return "Tethers left %d   •   Shoot her or step on a blue pearl" % grip
		"drop": return "The fall crushes her young!"
		"dazed": return "Exposed!  Strike now for 50% more damage"
		"coil","pounce": return "Dodge the fang leap!"
		"climb": return "She’s climbing!  Aim arrows or magic at the wall"
		"wake": return "The Brine Widow   •   Cut her silk with a dash"
	if not snares.is_empty(): return "Dash through silk or lure her acid onto it"
	if not eggs.is_empty(): return "The egg sacs are hatching!"
	if not spit.is_empty(): return "Keep clear of the venom!"
	return ""
