extends "res://sf_mover.gd"
## Claude, 2026-12-06: Emberdeep's hero on the open world. Built on SightForge's movement controller (smooth
## starts and stops, 8-way facing that holds, feet that slide along walls, steps paced by real distance) with the
## numbers from the movement research (reports/Emberdeep open world and combat.md):
##   walk ~5 tiles a second, full speed in ~4 frames, stopped in ~3; run x1.45 (hold Shift)
##   dash (Space): 0.2 s, ~3.5 tiles, cannot be hurt for the first 70 %, ready again 0.45 s after, input buffered
##   the land changes the pace: roads quicker, shallow water and bog slower, ice slippery (long slides)
## The picture is the hero from the browser game (front, back, side), with a walk bob, a lean and dash afterimages.

signal dashed

const SHEET := "res://assets/sprites.png"
const DASH_SPEED := 560.0
const DASH_TIME := 0.2
const DASH_IFRAMES := 0.7
const DASH_COOLDOWN := 0.45
const BUFFER := 0.13

var world: Node                       # the sf_world node (land, roads, water)
var ice_img: Image                    # Emberdeep's ice layer (1 pixel a tile)
var tile := 32.0
var invulnerable := false
var lantern := true
var _frames := {}
var _spr: Sprite2D
var _shadow: Polygon2D
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector2.DOWN
var _dash_buf := 0.0
var _ghost_t := 0.0
var _base_speed := 165.0
var _base_accel := 0.07
var _base_decel := 0.055
var _lean := 0.0
var land := ""


func _init() -> void:
	max_speed = 165.0
	run_mult = 1.45
	accel_time = 0.07
	decel_time = 0.055
	foot_radius = 7.0
	stride = 30.0
	cycle_frames = 4


func _ready() -> void:
	super._ready()
	var tex: Texture2D = load(SHEET)
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	for k in ["hero_down", "hero_up", "hero_side"]:
		var r: Array = meta[k]
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(r[0], r[1], r[2], r[3])
		_frames[k] = at
	_shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 11.0, sin(a) * 4.0))
	_shadow.polygon = pts
	_shadow.color = Color(0, 0, 0, 0.38)
	visual.add_child(_shadow)
	_spr = Sprite2D.new()
	_spr.centered = false
	visual.add_child(_spr)
	_show()


## Space was pressed: dash now, or as soon as the last one allows (a short buffer keeps the press)
func want_dash() -> void:
	_dash_buf = BUFFER


func step(delta: float) -> void:
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_dash_buf = maxf(0.0, _dash_buf - delta)
	if _dash_buf > 0.0 and _dash_t <= 0.0 and _dash_cd <= 0.0:
		_dash_buf = 0.0
		_dash_dir = move_input.normalized() if move_input.length() > 0.2 else _facing_vec()
		_dash_t = DASH_TIME
		dashed.emit()
	_terrain()
	if _dash_t > 0.0:
		_dash_t -= delta
		invulnerable = _dash_t > DASH_TIME * (1.0 - DASH_IFRAMES)
		velocity = _dash_dir * DASH_SPEED
		var before := global_position
		move_and_slide()
		var d := (global_position - before).length()
		distance += d
		phase = fposmod(phase + d / stride, 1.0)
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.035
			_ghost()
		if _dash_t <= 0.0:
			_dash_cd = DASH_COOLDOWN
			velocity = _dash_dir * max_speed
			invulnerable = false
		if pixel_snap and visual != null:
			visual.position = global_position.round() - global_position
	else:
		super.step(delta)
	_show()
	_lean = lerpf(_lean, clampf(velocity.x / maxf(max_speed, 1.0), -1.0, 1.0), minf(1.0, delta * 12.0))


func _terrain() -> void:
	max_speed = _base_speed
	accel_time = _base_accel
	decel_time = _base_decel
	land = ""
	if world == null or world.info.is_empty():
		return
	var p := global_position
	land = world.biome_at(p)
	if world.on_road(p):
		max_speed *= 1.12
	elif world.water_at(p) > 0:
		max_speed *= 0.62
	elif land == "swamp":
		max_speed *= 0.86
	elif land == "snow":
		max_speed *= 0.93
	if ice_img != null:
		var tx := int(p.x / tile)
		var ty := int(p.y / tile)
		if tx >= 0 and ty >= 0 and tx < ice_img.get_width() and ty < ice_img.get_height() and ice_img.get_pixel(tx, ty).r > 0.5:
			accel_time = 0.6
			decel_time = 0.9
			land = "ice"


func _facing_vec() -> Vector2:
	return Vector2.RIGHT.rotated(facing * PI / 4.0)


func _pick() -> String:
	if facing == 0 or facing == 4:
		return "hero_side"
	if facing >= 5:
		return "hero_up"
	return "hero_down"


func _show() -> void:
	if _spr == null:
		return
	var k := _pick()
	var t: AtlasTexture = _frames[k]
	_spr.texture = t
	_spr.flip_h = facing == 4 or facing == 3 or facing == 5
	if k == "hero_side":
		_spr.flip_h = facing == 4
	var sz := t.region.size
	var bob := 0.0
	var squash := 1.0
	if moving and _dash_t <= 0.0:
		var f := anim_frame
		bob = -2.0 if (f == 1 or f == 3) else 0.0
		squash = 1.03 if (f == 1 or f == 3) else 0.98
	if _dash_t > 0.0:
		squash = 0.92
	_spr.scale = Vector2(1.0 / squash, squash)
	_spr.position = Vector2(-sz.x * 0.5 / squash, -sz.y * squash + 2.0 + bob).round()
	_spr.rotation = deg_to_rad(_lean * 3.0) if moving else 0.0
	_spr.modulate = Color(1.25, 1.25, 1.35, 1.0) if invulnerable else Color.WHITE


func _ghost() -> void:
	if _spr == null or get_parent() == null:
		return
	var g := Sprite2D.new()
	g.texture = _spr.texture
	g.centered = false
	g.flip_h = _spr.flip_h
	g.scale = _spr.scale
	g.global_position = _spr.global_position
	g.modulate = Color(0.55, 0.85, 1.0, 0.55)
	g.z_index = -1
	get_parent().add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.22)
	tw.tween_callback(g.queue_free)
