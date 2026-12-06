extends "res://sf_mover.gd"
## Claude, 2026-12-06: a companion who walks with the hero on the open world (Pip, Sister Ione). SightForge's
## movement controller under the same rules as the hero; it keeps a spot a little behind the hero, runs to catch
## up, walks round what is in the way by the world's path finding when stuck, and steps back beside the hero when
## left far behind (research: companions that block doors or get stuck are the top complaint, so it never stays lost).

var hero                              # the hero (hero.gd)
var world: Node
var sprite_name := "pip"
var side := -1.0                      # -1 keeps to the hero's left, 1 to the right
var _spr: Sprite2D
var _stuck_t := 0.0
var _path := PackedVector2Array()
var _pi := 0
var _repath_t := 0.0


func _init() -> void:
	max_speed = 160.0
	run_mult = 1.6
	accel_time = 0.09
	decel_time = 0.07
	foot_radius = 6.0
	stride = 28.0


func _ready() -> void:
	super._ready()
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	var r: Array = meta[sprite_name]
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


func _physics_process(delta: float) -> void:
	if hero == null:
		return
	var back := Vector2.RIGHT.rotated(hero.facing * PI / 4.0)
	var spot: Vector2 = hero.global_position - back * 46.0 + back.orthogonal() * side * 30.0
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
	var sz := _spr.texture.get_size()
	var bob := -2.0 if moving and (anim_frame == 1 or anim_frame == 3) else 0.0
	_spr.flip_h = facing >= 3 and facing <= 5
	_spr.position = Vector2(-sz.x * 0.5, -sz.y + 2.0 + bob).round()
