extends "res://sf_mover.gd"
## Claude, 2026-12-06: a companion who walks with the hero on the open world (Pip, Sister Ione). SightForge's
## movement controller under the same rules as the hero; it keeps a spot a little behind the hero, runs to catch
## up, walks round what is in the way by the world's path finding when stuck, and steps back beside the hero when
## left far behind (research: companions that block doors or get stuck are the top complaint, so it never stays lost).
## In a fight (combat.gd) each has one job: Pip goes in with his blade at the foe nearest the hero; Sister Ione keeps
## by the hero, shoots bolts of light and mends the hero when hurt. They cannot fall, and never block the hero's way.

var hero                              # the hero (hero.gd)
var world: Node
var sprite_name := "pip"
var side := -1.0                      # -1 keeps to the hero's left, 1 to the right
var _spr: Sprite2D
const Walk = preload("res://walk.gd")     # Claude, 2026-12-09: real walk frames
var _stand: AtlasTexture
var _wf: Array = []                   # [contact, step, contact, step, standing]
var _stuck_t := 0.0
var _path := PackedVector2Array()
var _pi := 0
var _repath_t := 0.0
var combat                            # combat.gd
var _foe = null
var _atk_cd := 0.0
var _heal_cd := 0.0
var _swing_t := 0.0
var role := ""                        # Claude, 2026-12-07: how they fight (society.gd): melee, healer, archer, tank, fast, hex
var away := false                     # resting at home: not in the party
var _meta: Dictionary = {}


func _init() -> void:
	max_speed = 160.0
	run_mult = 1.6
	accel_time = 0.09
	decel_time = 0.07
	foot_radius = 6.0
	stride = 66.0                         # Claude, 2026-12-09: a walk cycle every 66 px (it was 28: a flurry of hops)


func _ready() -> void:
	super._ready()
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	if role == "":
		role = "healer" if sprite_name == "ione" else "melee"
	var r: Array = _meta[sprite_name]
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/sprites.png")
	at.region = Rect2(r[0], r[1], r[2], r[3])
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(Vector2(cos(a) * 10.0, sin(a) * 3.6))
	sh.polygon = pts
	sh.color = Color(0, 0, 0, 0.34)
	visual.add_child(sh)
	_spr = Sprite2D.new()
	_spr.texture = at
	_spr.centered = false
	visual.add_child(_spr)
	_stand = at
	_wf = Walk.frames(at.atlas, Rect2i(r[0], r[1], r[2], r[3]), Walk.mode_for(sprite_name))


## Claude, 2026-12-07: a companion from society.gd takes this slot: their face and their way of fighting
func set_companion(id: String, how: String) -> void:
	role = how
	if id == sprite_name and _spr != null:
		return
	sprite_name = id
	if _spr == null or _meta.is_empty() or not _meta.has(id):
		return
	var r: Array = _meta[id]
	_stand.region = Rect2(r[0], r[1], r[2], r[3])
	_wf = Walk.frames(_stand.atlas, Rect2i(r[0], r[1], r[2], r[3]), Walk.mode_for(id))
	_foe = null


## Claude, 2026-12-07: out of the party: gone from the world, nothing to bump into
func set_away(v: bool) -> void:
	away = v
	visible = not v
	set_physics_process(not v)
	collision_layer = 0 if v else 4
	_foe = null


func _physics_process(delta: float) -> void:
	if hero == null or away:
		return
	var back := Vector2.RIGHT.rotated(hero.facing * PI / 4.0)
	var spot: Vector2 = hero.global_position - back * 46.0 + back.orthogonal() * side * 30.0
	var fight := _fight(delta)
	if fight != Vector2.INF:
		spot = fight
	var to := spot - global_position
	var far := to.length()
	if far > 720.0:
		_jump_to(spot)
		return
	var goal := spot
	if not _path.is_empty():
		while _pi < _path.size() and global_position.distance_to(_path[_pi]) < 14.0:
			_pi += 1
		if _pi >= _path.size():
			_path = PackedVector2Array()
		else:
			goal = _path[_pi]
	var dir := goal - global_position
	if far < 18.0 and _path.is_empty():
		set_move_input(Vector2.ZERO)
	else:
		set_move_input(dir.normalized() * clampf(dir.length() / 40.0, 0.35, 1.0), far > 150.0)
	step(delta)
	# stuck: wanting to move but not moving -> ask the world for a way round
	if move_input.length() > 0.3 and ground_speed < 12.0:
		_stuck_t += delta
	else:
		_stuck_t = maxf(0.0, _stuck_t - delta * 2.0)
	_repath_t -= delta
	if _stuck_t > 0.5 and _repath_t <= 0.0 and world != null:
		_repath_t = 1.0
		_path = world.find_path(global_position, spot)
		_pi = 0
		if _path.is_empty() and _stuck_t > 2.0:
			_jump_to(spot)
	_draw_pose()


## Claude, 2026-12-06: the companion's part in a fight; returns where to stand, or Vector2.INF to follow the hero
func _fight(delta: float) -> Vector2:
	if combat == null:
		return Vector2.INF
	_atk_cd -= delta * (2.0 if combat.rally_t > 0.0 else 1.0)   # Claude, 2026-12-10: "Together!"
	_heal_cd -= delta
	_swing_t = maxf(0.0, _swing_t - delta)
	if _foe == null or not is_instance_valid(_foe) or _foe.dead or _foe.state in ["wander", "return", "sleep", "curl"] \
			or _foe.global_position.distance_to(hero.global_position) > 280.0:
		_foe = _nearest(230.0)
	# Claude, 2026-12-10: the hero's orders (combat.party_order)
	var order: String = combat.party_order
	if order == "focus" and combat.focus != null and is_instance_valid(combat.focus) and not combat.focus.dead:
		_foe = combat.focus
	elif order == "guard" and _foe != null and _foe.global_position.distance_to(hero.global_position) > 120.0:
		_foe = _nearest(120.0)
	elif order == "hold":
		_foe = null
	if role == "healer":
		if combat.hp < combat.hp_max * 0.75 and _heal_cd <= 0.0 and combat.in_fight():
			_heal_cd = 3.0
			_swing_t = 0.25
			combat.heal(6.0 + 1.0 * (combat.level - 1))
		if _foe != null and _atk_cd <= 0.0:
			_shoot(1.6, 430.0, Color(0.8, 0.92, 1.0), {"mult": 0.4, "kb": 40.0, "stop": 2, "ally": true})
		return Vector2.INF
	# Claude, 2026-12-07: the archer and the witch keep by the hero and shoot from there
	if role == "archer":
		if _foe != null and _atk_cd <= 0.0:
			_shoot(1.05, 620.0, Color(1.0, 0.86, 0.55), {"mult": 0.55, "kb": 45.0, "stop": 2, "ally": true})
		return Vector2.INF
	if role == "hex":
		if _foe != null and _atk_cd <= 0.0:
			_shoot(2.0, 360.0, Color(0.72, 0.4, 1.0), {"mult": 0.3, "kb": 20.0, "stop": 2, "ally": true, "burn": 0.35})
		return Vector2.INF
	# in close: Pip and Briar with blades, Ashka's quick spear, Tova's and Morrow's heavy blows
	if _foe == null:
		return Vector2.INF
	var st: Array = {"melee": [0.9, 0.45, 50.0, 26.0, Color(0.8, 0.9, 1.0, 0.8)],
		"fast": [0.55, 0.32, 30.0, 34.0, Color(1.0, 0.9, 0.6, 0.8)],
		"tank": [1.3, 0.75, 120.0, 28.0, Color(1.0, 0.7, 0.45, 0.85)]}.get(role, [0.9, 0.45, 50.0, 26.0, Color(0.8, 0.9, 1.0, 0.8)])
	var tv: Vector2 = _foe.global_position - global_position
	var reach: float = float(st[3]) + _foe.radius
	if tv.length() < reach + 6.0:
		if _atk_cd <= 0.0:
			_atk_cd = float(st[0])
			_swing_t = 0.18
			var c := global_position + Vector2(0, -22)
			var big: bool = role == "tank"
			combat.slash(c, tv.normalized(), 16.0 if big else 14.0, float(st[3]) + 14.0, 130.0 if big else 110.0, st[4], 0.15)
			combat.hit_arc(c, tv.normalized(), float(st[3]) + 16.0, 130.0 if big else 120.0, {"mult": float(st[1]),
				"kb": float(st[2]), "stop": 3 if big else 2, "ally": true, "once": {}})
		facing = posmod(int(roundf(tv.angle() / (PI / 4.0))), 8)
		return global_position
	return _foe.global_position - tv.normalized() * reach


## a bolt of light, an arrow, a curse: from the companion at the foe
func _shoot(cd: float, speed: float, col: Color, opts: Dictionary) -> void:
	_atk_cd = cd
	_swing_t = 0.2
	var from := global_position + Vector2(0, -34)
	var to: Vector2 = _foe.global_position + Vector2(0, -_foe.body_h * 0.4) - from
	facing = posmod(int(roundf(to.angle() / (PI / 4.0))), 8)
	combat.bloom(from, 20.0, col, 0.2)
	combat.bolt(from + to.normalized() * 8.0, to, speed, 0.0, true, col, opts)


func _nearest(r: float):
	var best = null
	var bd := r
	for e in combat.enemies:
		if not is_instance_valid(e) or e.dead or e.state in ["wander", "return", "sleep", "curl"]:
			continue
		var d: float = e.global_position.distance_to(hero.global_position)
		if d < bd:
			bd = d
			best = e
	return best


func _jump_to(spot: Vector2) -> void:
	var p := spot
	if world != null and world.is_blocked(p):
		p = hero.global_position
	global_position = p
	velocity = Vector2.ZERO
	_path = PackedVector2Array()
	_stuck_t = 0.0


func _draw_pose() -> void:
	if _spr == null:
		return
	var sz := _stand.get_size()
	var bob := 0.0                               # Claude, 2026-12-09: the feet step instead of the whole body hopping
	_spr.texture = _wf[anim_frame % 4] if moving and _wf.size() >= 4 else _stand
	_spr.flip_h = facing >= 3 and facing <= 5
	var lunge := Vector2.ZERO
	if _swing_t > 0.0:
		lunge = Vector2.RIGHT.rotated(facing * PI / 4.0) * 4.0
	_spr.position = (Vector2(-sz.x * 0.5, -sz.y + 2.0 + bob) + lunge).round()
	_spr.modulate = Color(1.25, 1.2, 1.1) if _swing_t > 0.0 else Color.WHITE
