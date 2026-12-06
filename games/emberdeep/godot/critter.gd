extends Node2D
## Claude, 2026-12-06: a creature of the open world at one of the world's spawn spots (SightForge zones). For now it
## lives there: wanders round its spot, stops, looks about, turns to watch the hero who comes close, and bats flutter
## above the ground. Fighting comes with the combat step (research: each enemy one clear job, readable telegraphs).

var world: Node
var kind := "rat"
var level := 1
var home := Vector2.ZERO
var hero: Node2D
var _spr: Sprite2D
var _target := Vector2.ZERO
var _wait := 0.0
var _speed := 38.0
var _t := 0.0
var _fly := false


func setup(sheet: Texture2D, meta: Dictionary) -> void:
	var r: Array = meta[kind]
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = Rect2(r[0], r[1], r[2], r[3])
	_fly = kind == "bat"
	_speed = {"rat": 46.0, "bat": 60.0, "skel": 32.0, "shade": 28.0, "ratking": 36.0, "knight": 30.0,
		"cultist": 34.0, "warden": 24.0}.get(kind, 36.0)
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	var w: float = float(r[2]) * 0.36
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a) * w, sin(a) * w * 0.36))
	sh.polygon = pts
	sh.color = Color(0, 0, 0, 0.3 if _fly else 0.36)
	add_child(sh)
	_spr = Sprite2D.new()
	_spr.texture = at
	_spr.centered = false
	_spr.position = Vector2(-r[2] * 0.5, -r[3] + 2.0 - (22.0 if _fly else 0.0)).round()
	add_child(_spr)
	_t = randf() * 10.0
	_target = position
	_wait = randf() * 2.0


func _process(delta: float) -> void:
	_t += delta
	if hero != null and position.distance_to(hero.global_position) < 150.0:
		_spr.flip_h = hero.global_position.x < position.x
		_wait = maxf(_wait, 0.4)
	elif _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			var a := randf() * TAU
			_target = home + Vector2(cos(a), sin(a) * 0.8) * randf_range(20.0, 96.0)
			if world != null and world.is_blocked(_target):
				_target = position
	else:
		var to := _target - position
		if to.length() < 3.0:
			_wait = randf_range(1.2, 3.5)
		else:
			var stepv := to.normalized() * _speed * delta
			var nxt := position + stepv
			if world != null and world.is_blocked(nxt):
				_wait = randf_range(0.5, 1.5)
			else:
				position = nxt
				_spr.flip_h = stepv.x < 0.0
	var walking := _wait <= 0.0
	var oy := -r_h() + 2.0
	if _fly:
		oy += -22.0 + sin(_t * 6.0) * 3.0
	elif walking:
		oy += -2.0 if fmod(_t * 8.0, 2.0) < 1.0 else 0.0
	_spr.position.y = roundf(oy)


func r_h() -> float:
	return _spr.texture.get_size().y if _spr != null else 0.0
