extends Node2D
## Claude, 2026-12-06: Hoarwing, the frost drake of Rimecrown Keep - the first of Emberdeep's eight dragons, from the
## dragon research (research_notes/Emberdeep dragon bosses/dragon_bosses.md, section 11.1). Her one verb: the floor.
## Every frost attack leaves ice that makes the hero slide; the hero's fire (Firebolt, Flame Wave, Sunflare) melts it.
##   * she sleeps on her nest until the hero comes near (or strikes), then wakes with a roar that pushes, never stuns
##   * phase 1 (100-60 %): Rime Lane (a breath lane that leaves ice), Brood Snap (a bite), Tail Scythe (behind her)
##   * phase 2 (60-25 %): + Wing Chill (a gust that shoves and chills, no harm) and Eave Shake (falling icicles)
##   * phase 3 (25 % and under): Rimefall once (everything freezes but the shade of her wing), then she topples
##   * at 15 % she curls round her eggs: stand near her for 4 s without striking and she yields (a Dragon Egg);
##     strike her then and there is no more mercy
## Every attack paints its true shape on the ground first (one danger style); her picture is SightForge's frost drake
## at twice the pixel size, like the buildings (4.5 heroes tall), moved by a breathing, rearing, lunging pose set.

signal yielded(dragon)

const T := 32.0
const ART := "res://assets/dragon_hoarwing.png"
const NEST_LEASH := 6.0 * T
const WAKE := 9.0 * T
const FROST := Color(0.7, 0.9, 1.0)
## attack: [tell s, active s, recover s]
const MOVES := {"lane": [1.1, 1.0, 0.9], "snap": [0.45, 0.12, 0.7], "tail": [0.65, 0.16, 0.8],
	"gust": [0.8, 0.25, 0.8], "eave": [1.3, 0.2, 1.0], "rimefall": [2.5, 0.3, 0.2]}

var world: Node
var hero: Node2D
var combat
var kind := "hoarwing"
var display_name := "Hoarwing, the Frost Drake"
var level := 22
var nest := Vector2.ZERO
var dead := false
var boss := true
var elite := false
var hp := 1000.0
var hp_max := 1000.0
var dmg := 30.0
var body_h := 200.0
var radius := 78.0
var state := "sleep"
var bar_t := 0.0
var freeze_t := 0.0
var force_next := ""                    # film: the next attack to use
var spared := false
var _phase2 := false
var _phase3 := false
var _rimefall_done := false
var _no_mercy := false
const Drake=preload("res://drake_rig.gd")
var drake: Drake
var _previous:=Vector2.ZERO
var _spr: Sprite2D
var _mat: ShaderMaterial
var _shadow: Polygon2D
var _st := 0.0
var _t := 0.0
var _move := ""
var _dir := Vector2.RIGHT
var _did_hit := false
var _tel: Node2D
var _tel2: Array = []
var _breath: CPUParticles2D
var _flash := 0.0
var _burn_t := 0.0
var _burn_dps := 0.0
var _burn_tick := 0.0
var _face := 1.0                        # 1 faces right, -1 left
var _last := ""
var _repeat := 0
var _calm_t := 0.0
var _topple_t := 0.0
var _safe_at := Vector2.ZERO
var _w := 220.0
var _h := 256.0
var _art := false


func setup() -> void:
	hp_max = roundf(3000.0 * (1.0 + 0.10 * (level - 1)))
	hp = hp_max
	dmg = 30.0 * (1.0 + 0.06 * (level - 1))
	_shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a) * 92.0, sin(a) * 30.0))
	_shadow.polygon = pts
	_shadow.color = Color(0, 0, 0, 0.4)
	add_child(_shadow)
	_spr = Sprite2D.new()
	_spr.centered = false
	var tex: Texture2D = load(ART) if ResourceLoader.exists(ART) else null
	if tex == null and FileAccess.file_exists(ART):  # Claude, 2026-12-06: fetched but not imported yet - read the png itself
		var img := Image.load_from_file(ProjectSettings.globalize_path(ART))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_art = tex != null
	if tex == null:                                  # no art yet: the Warden's picture, frosted
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
		var r: Array = meta["warden"]
		var at := AtlasTexture.new()
		at.atlas = load("res://assets/sprites.png")
		at.region = Rect2(r[0], r[1], r[2], r[3])
		tex = at
		_spr.scale = Vector2(2.0, 2.0)
	_spr.texture = tex
	_w = tex.get_size().x * _spr.scale.x
	_h = tex.get_size().y * _spr.scale.y
	body_h = _h * 0.8
	var sha := Shader.new()
	sha.code = """shader_type canvas_item;
uniform float flash = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb * tint.rgb, vec3(1.0), flash);
	COLOR = c;
}
"""
	_mat = ShaderMaterial.new()
	_mat.shader = sha
	_spr.material = _mat
	add_child(_spr)
	_spr.hide()
	drake=Drake.new()
	drake.design=Drake.Art.DRAKE
	add_child(drake)
	drake.scale=Vector2.ONE*(_w/55.0)*100.0/192
	drake.position.y=-16.35*(_w/55.0)
	drake.turn=1.23
	drake.fold=1
	_previous=position
	_breath = CPUParticles2D.new()
	_breath.emitting = false
	_breath.amount = 140
	_breath.lifetime = 0.75
	_breath.local_coords = false
	_breath.spread = 7.0
	_breath.initial_velocity_min = 520.0
	_breath.initial_velocity_max = 640.0
	_breath.scale_amount_min = 2.0
	_breath.scale_amount_max = 4.5
	_breath.color = Color(0.82, 0.94, 1.0, 0.85)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	_breath.color_ramp = fade
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_breath.material = add
	_breath.z_as_relative = false
	_breath.z_index = 43
	add_child(_breath)
	if combat != null:
		combat.register(self)


func _exit_tree() -> void:
	if combat != null:
		combat.unregister(self)
	_drop_tels()


func engage() -> void:
	if state == "sleep" and not dead:
		_to("roar")


func calm() -> void:
	if dead or state == "sleep":
		return
	_drop_tels()
	_breath.emitting = false
	_to("return")


func _to(s: String) -> void:
	state = s
	_st = 0.0


func _mouth() -> Vector2:
	return position + Vector2(_face * _w * 0.4, -_h * 0.62)


# ------------------------------------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	_t += delta
	if dead or _spr == null:
		return
	_flash = maxf(0.0, _flash - delta * 6.0)
	bar_t = maxf(0.0, bar_t - delta)
	_mat.set_shader_parameter("flash", _flash)
	if _burn_t > 0.0:
		_burn_t -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			combat.dot(self, _burn_dps * 0.5, Color(1.0, 0.55, 0.2))
			if dead:
				return
	if freeze_t > 0.0:
		freeze_t -= delta
		_spr.offset = Vector2(randf_range(-1.0, 1.0), 0)
		return
	_spr.offset = Vector2.ZERO
	_st += delta
	var ok: bool = hero != null and combat != null and combat.hp > 0.0
	var to_h: Vector2 = hero.global_position - position if hero != null else Vector2.ZERO
	var dist := to_h.length()
	match state:
		"sleep":
			if ok and dist < WAKE:
				_to("roar")
			elif fmod(_t, 2.2) < delta:
				combat.number(position + Vector2(_face * 50.0, -_h * 0.7), "z", Color(0.75, 0.85, 1.0), false)
		"roar":
			if _st >= 0.9 and _st - delta < 0.9:
				_roar()
			if _st >= 1.6:
				_to("fight")
		"return":
			var back := nest - position
			hp = minf(hp_max, hp + hp_max * 0.02 * delta)
			if back.length() < 6.0:
				_to("sleep")
			else:
				position += back.normalized() * minf(70.0 * delta, back.length())
			if ok and dist < WAKE * 0.8 and position.distance_to(nest) < NEST_LEASH:
				_to("fight")
		"fight":
			if not ok or hero.global_position.distance_to(nest) > NEST_LEASH + 18.0 * T:
				calm()
			else:
				_fight(delta, to_h, dist)
		"tell":
			_tell_step(delta)
			if _st >= _tell_time():
				_to("act")
				_act_start()
		"act":
			_act_step(delta)
			if _st >= float(MOVES[_move][1]):
				_breath.emitting = false
				_to("recover")
				if _move == "rimefall":
					_to("topple")
					_topple_t = 4.5
					combat.number(position + Vector2(0, -_h - 10), "TOPPLED", Color(0.8, 0.95, 1.0), true)
		"recover":
			if _st >= float(MOVES[_move][2]) * (0.85 if _phase2 else 1.0):
				_to("fight")
		"topple":
			_topple_t -= delta
			if _topple_t <= 0.0:
				_to("fight")
		"curl":                                      # the mercy window: near her, not striking, for 4 s
			if ok and dist < 150.0:
				_calm_t += delta
				if fmod(_calm_t, 1.0) < delta:
					combat.number(position + Vector2(0, -_h * 0.8), "%d" % int(ceilf(4.0 - _calm_t)), Color(0.7, 0.9, 1.0), false)
				if _calm_t >= 4.0:
					_yield()
			else:
				_calm_t = maxf(0.0, _calm_t - delta)
	_pose()
	_see_through()
	drake.play_pose(self,delta,position.distance_to(_previous)>.01)
	drake.modulate.a=_spr.modulate.a
	if _breath.emitting:
		_breath.position=snout()
	_previous=position

func snout() -> Vector2:
	var px:=drake.stage.get_camera_3d().unproject_position(drake.tip.global_position)
	return drake.position+(px-Vector2(drake.stage.size)*.5)*drake.scale


func _fight(delta: float, to_h: Vector2, dist: float) -> void:
	_face = 1.0 if to_h.x >= 0.0 else -1.0
	if not _no_mercy and hp <= hp_max * 0.15:
		_to("curl")
		_calm_t = 0.0
		combat.number(position + Vector2(0, -_h - 20), "she curls round her eggs...", Color(0.75, 0.9, 1.0), true)
		return
	# drift toward the hero, but never far from the nest
	var want := position + to_h.normalized() * maxf(0.0, dist - 110.0)
	if want.distance_to(nest) > NEST_LEASH:
		want = nest + (want - nest).normalized() * NEST_LEASH
	var step := want - position
	position += step.normalized() * minf(46.0 * delta, step.length())
	if _st < (0.55 if _phase2 else 0.8):
		return
	_begin(_pick(to_h, dist))


## the attack for where the hero stands: close in front a bite, behind the tail, further the breath or the gust
func _pick(to_h: Vector2, dist: float) -> String:
	if force_next != "":
		var f := force_next
		force_next = ""
		return f
	if _phase3 and not _rimefall_done:
		return "rimefall"
	var choices := []
	if dist < 130.0:
		choices = ["snap", "snap", "tail"]
		if _phase2:
			choices.append("gust")
	elif dist < 420.0:
		choices = ["lane", "lane", "snap"]
		if _phase2:
			choices += ["gust", "eave", "eave"]
	else:
		choices = ["lane"] + (["eave"] if _phase2 else [])
	var m: String = choices[randi() % choices.size()]
	if m == _last and _repeat >= 1:
		m = choices[(choices.find(m) + 1) % choices.size()]
	_repeat = _repeat + 1 if m == _last else 0
	_last = m
	return m


func _tell_time() -> float:
	var t: float = MOVES[_move][0]
	return t * (1.15 if _phase3 and _move != "rimefall" else 1.0)


func _begin(m: String) -> void:
	_move = m
	_to("tell")
	_did_hit = false
	var tt := _tell_time()
	var hp_at: Vector2 = hero.global_position
	_dir = (hp_at - position).normalized()
	match m:
		"lane":
			_dir = (hp_at - Vector2(_mouth().x, position.y)).normalized()
			_tel = combat.telegraph_lane(Vector2(_mouth().x, position.y + 4.0), _dir, 14.0 * T, 3.0 * T, tt)
		"snap":
			_tel = combat.telegraph(position + Vector2(_face * 40.0, 0), 2.5 * T + 30.0, tt, Vector2(_face, 0), 80.0)
		"tail":
			_tel = combat.telegraph(position, 5.0 * T, tt, Vector2(-_face, 0), 180.0)
		"gust":
			_tel = combat.telegraph(position + Vector2(_face * 50.0, 0), 7.0 * T, tt, _dir, 60.0)
		"eave":
			_tel2.clear()
			var n := 8 if _phase3 else 6
			for i in n:
				var at := hp_at if i == 0 else hp_at + Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(60.0, 210.0)
				_tel2.append(combat.telegraph(at, 1.5 * T, tt))
		"rimefall":
			_rimefall_done = true
			_safe_at = position + Vector2(-_face * (_w * 0.25), 30.0)
			_tel = combat.telegraph(position, 13.0 * T, tt)
			_tel2 = [combat.safe_spot(_safe_at, 64.0, tt + 0.3)]  # Claude, 2026-12-06: wider, easier to read
			combat.number(position + Vector2(0, -_h - 24), "RIMEFALL - hide under her wing!", Color(0.8, 0.95, 1.0), true)


func _tell_step(_delta: float) -> void:
	match _move:
		"lane":                                       # frost motes drawn into the glowing throat
			if fmod(_st, 0.12) < get_process_delta_time():
				var a := randf() * TAU
				combat.sparks(_mouth() + Vector2(cos(a), sin(a)) * 46.0, -Vector2(cos(a), sin(a)), FROST, 3, 0.35)
			if fmod(_st, 0.36) < get_process_delta_time():
				combat.bloom(_mouth(), 30.0, FROST, 0.3)
		"rimefall":
			if fmod(_st, 0.1) < get_process_delta_time():
				var a := randf() * TAU
				combat.sparks(position + Vector2(cos(a), sin(a) * 0.62) * 13.0 * T * (1.0 - _st / 2.6), -Vector2(cos(a), sin(a)), FROST, 4, 0.5)


func _act_start() -> void:
	var hp_at: Vector2 = hero.global_position
	match _move:
		"lane":
			_breath.position = _mouth() - position
			_breath.direction = _dir
			_breath.emitting = true
			combat.trauma = minf(1.0, combat.trauma + 0.25)
		"snap":
			combat.slash(position + Vector2(_face * 70.0, -60.0), Vector2(_face, 0), 30.0, 2.5 * T + 30.0, 80.0, Color(0.85, 0.95, 1.0, 0.9), 0.2)
		"tail":
			combat.slash(position + Vector2(0, -30.0), Vector2(-_face, 0), 60.0, 5.0 * T, 180.0, Color(0.75, 0.9, 1.0, 0.8), 0.3)
		"gust":
			combat.ring(position + Vector2(_face * 60.0, 0), 7.0 * T, Color(0.85, 0.95, 1.0), 0.4, 6.0)
			combat.burst(position + Vector2(_face * 80.0, -20.0), Color(0.9, 0.95, 1.0), 30, 60.0, true)
			if combat.in_ellipse(position, hp_at, 7.0 * T) and absf(rad_to_deg(_dir.angle_to(combat.ground(hp_at - position)))) < 40.0:
				combat.shove_hero((hp_at - position).normalized() * 3.0 * T, 3.0)
		"eave":
			combat.trauma = minf(1.0, combat.trauma + 0.35)
			for tl in _tel2:
				if not is_instance_valid(tl):
					continue
				var at: Vector2 = tl.position
				combat.sparks(at + Vector2(0, -8), Vector2.UP, Color(0.9, 0.97, 1.0), 10, 1.0)   # the icicle shatters
				combat.bloom(at + Vector2(0, -10), 40.0, FROST, 0.25)
				combat.ring(at, 1.5 * T, FROST, 0.3, 4.0, 0.4)
				combat.add_ice(at, 1.5 * T, 40.0 if _phase2 else 25.0)
				if combat.in_ellipse(at, hp_at, 1.5 * T + 4.0):
					combat.hurt_hero(dmg * 0.9, at)
		"rimefall":
			combat.screen_flash(Color(0.75, 0.9, 1.0, 0.45), 0.6)
			combat.trauma = minf(1.0, combat.trauma + 0.6)
			for i in 40:
				var a := TAU * i / 40.0
				for rr in [3.0, 6.0, 9.0, 12.0]:
					var at: Vector2 = position + Vector2(cos(a), sin(a) * 0.62) * rr * T
					if at.distance_to(_safe_at) > 72.0:
						combat.add_ice(at, 1.6 * T, 30.0)
			combat.ring(position, 13.0 * T, FROST, 0.6, 14.0, 0.95)
			if not combat.in_ellipse(_safe_at, hp_at, 68.0):
				combat.hurt_hero(dmg * 1.6, position)
			_drop_tels()


func _act_step(delta: float) -> void:
	var hp_at: Vector2 = hero.global_position
	match _move:
		"lane":                                       # the breath: harm while in the lane, and it leaves ice behind
			var from := Vector2(_mouth().x, position.y + 4.0)
			var u := clampf(_st / float(MOVES["lane"][1]), 0.0, 1.0)
			var reach := 14.0 * T * minf(1.0, u * 2.5)
			if fmod(_st, 0.07) < delta:
				var d := randf() * reach
				combat.add_ice(from + _dir * d + _dir.orthogonal() * randf_range(-1.0, 1.0) * T, T * 1.1, 40.0 if _phase2 else 25.0)
			var rel := hp_at - from
			var along := rel.dot(_dir)
			if along > 0.0 and along < reach and absf(rel.dot(_dir.orthogonal())) < 1.5 * T + 6.0:
				combat.hurt_hero(dmg * 0.6, from)
		"snap":
			var u := clampf(_st / float(MOVES["snap"][1]), 0.0, 1.0)
			position += Vector2(_face, 0) * 2.5 * T / float(MOVES["snap"][1]) * delta * (1.0 - u * 0.5)
			if not _did_hit and _in_arc(position + Vector2(_face * 40.0, 0), hp_at, 2.5 * T + 34.0, Vector2(_face, 0), 80.0):
				_did_hit = true
				combat.hurt_hero(dmg, position)
		"tail":
			if not _did_hit and _in_arc(position, hp_at, 5.0 * T + 6.0, Vector2(-_face, 0), 180.0):
				_did_hit = true
				combat.hurt_hero(dmg * 0.9, position)


func _in_arc(from: Vector2, p: Vector2, reach: float, d: Vector2, arc: float) -> bool:
	var to: Vector2 = combat.ground(p - from)
	return to.length() <= reach and absf(rad_to_deg(d.angle_to(to))) <= arc * 0.5 + 10.0


func _roar() -> void:
	combat.number(position + Vector2(0, -_h - 30), "HOARWING", Color(0.8, 0.95, 1.0), true)
	combat.ring(position + Vector2(0, -_h * 0.4), 260.0, FROST, 0.6, 10.0)
	combat.trauma = minf(1.0, combat.trauma + 0.5)
	var hp_at: Vector2 = hero.global_position
	if hp_at.distance_to(position) < 240.0:          # a roar pushes, it does not stun
		combat.shove_hero((hp_at - position).normalized() * 2.0 * T)


func _drop_tels() -> void:
	if _tel != null and is_instance_valid(_tel):
		_tel.queue_free()
	_tel = null
	for t in _tel2:
		if is_instance_valid(t):
			t.queue_free()
	_tel2.clear()


# ------------------------------------------------------------------------------------------------ being hit
func take_hit(amount: float, dir: Vector2, _kb: float, _stagger: bool, stop: float) -> bool:
	if dead or spared:
		return false
	if state == "sleep":
		amount *= 1.5                                  # a sleeping dragon's opening blow
		_to("roar")
	if state == "curl":
		_no_mercy = true
		combat.number(position + Vector2(0, -_h - 20), "NO MERCY NOW", Color(1.0, 0.5, 0.45), true)
		_to("fight")
	if state == "topple":
		amount *= 1.5
	hp -= amount
	_flash = 1.0
	freeze_t = maxf(freeze_t, stop * 0.6)
	bar_t = 5.0
	position += dir * 1.5
	if not _phase2 and hp <= hp_max * 0.6:
		_phase2 = true
		combat.number(position + Vector2(0, -_h - 20), "She climbs the walls!", Color(0.8, 0.95, 1.0), true)
		combat.ring(position, 200.0, FROST, 0.5, 10.0)
	if not _phase3 and hp <= hp_max * 0.25:
		_phase3 = true
	if hp <= 0.0:
		_die(dir)
		return true
	return false


func burn(total: float, sec: float) -> void:
	_burn_dps = total / sec * 1.3                     # fire bites a frost drake harder
	_burn_t = sec
	_burn_tick = 0.5


func _yield() -> void:
	spared = true
	dead = true
	_drop_tels()
	combat.unregister(self)
	combat.number(position + Vector2(0, -_h - 30), "Hoarwing yields. A Dragon Egg rolls to your feet.", Color(0.8, 0.95, 1.0), true)
	combat.bloom(position + Vector2(0, -_h * 0.5), 160.0, FROST, 1.2)
	combat.burst(position, FROST, 40, 80.0, true)
	yielded.emit(self)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position", position + Vector2(0, -120), 2.0).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 2.0)
	tw.chain().tween_callback(queue_free)


func _die(dir: Vector2) -> void:
	dead = true
	_drop_tels()
	_breath.emitting = false
	combat.unregister(self)
	combat.ring(position, 300.0, FROST, 1.0, 16.0)
	combat.burst(position, FROST, 70, 90.0, true)
	combat.screen_flash(Color(0.85, 0.95, 1.0, 0.5), 0.8)
	combat.number(position + Vector2(0, -_h - 30), "Hoarwing's Heart", Color(0.8, 0.95, 1.0), true)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(drake,"rotation",_face*1.02,.9).set_ease(Tween.EASE_IN)
	tw.tween_property(_spr, "rotation", deg_to_rad(80.0) * (1.0 if dir.x >= 0.0 else -1.0), 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 2.5).set_delay(1.0)
	tw.chain().tween_callback(queue_free)


# ------------------------------------------------------------------------------------------------ her poses
func _pose() -> void:
	var sx := 1.0
	var sy := 1.0 + 0.015 * sin(_t * 2.2)            # breathing
	var off := Vector2.ZERO
	var rot := 0.0
	var tint := Color.WHITE
	match state:
		"sleep":
			sy = 0.9 + 0.02 * sin(_t * 1.4)
			tint = Color(0.75, 0.8, 0.95)
		"roar":
			var u := clampf(_st / 0.9, 0.0, 1.0)
			sy = 1.0 + 0.1 * u
			rot = -_face * deg_to_rad(8.0) * u
		"tell":
			var u := clampf(_st / maxf(_tell_time(), 0.01), 0.0, 1.0)
			match _move:
				"lane":                               # head lowers, throat glows
					rot = _face * deg_to_rad(6.0) * u
					tint = Color(1.0 - 0.15 * u, 1.0, 1.0 + 0.3 * u)
				"snap":
					off = Vector2(-_face * 10.0 * u, 0)
				"tail":
					rot = -_face * deg_to_rad(7.0) * u
					off = Vector2(_face * 6.0 * u, 0)
				"gust", "eave":                       # rearing up, wings high
					sy = 1.0 + 0.1 * u
					off = Vector2(0, -16.0 * u)
					rot = -_face * deg_to_rad(5.0) * u
				"rimefall":
					sy = 1.0 - 0.1 * u
					tint = Color(1.0 - 0.2 * u, 1.0, 1.0 + 0.4 * u)
		"act":
			match _move:
				"snap":
					off = Vector2(_face * 12.0, 4.0)
					sx = 1.05
				"eave":
					sy = 0.92
				"tail":
					rot = _face * deg_to_rad(9.0)
		"topple":
			rot = _face * deg_to_rad(24.0)                  # Claude, 2026-12-06: slumped on her side, head down
			sy = 0.8
			off = Vector2(0, 8.0)
		"curl":
			sy = 0.85
			tint = Color(0.9, 0.95, 1.1)
	_spr.flip_h = _face < 0.0
	_spr.scale = Vector2(sx, sy) * (1.0 if _art else 2.0)
	_spr.rotation = rot
	# Claude, 2026-12-06: pivot at her feet (offset in texture pixels), so a topple or tail swing turns about the ground
	var tsz: Vector2 = _spr.texture.get_size()
	_spr.offset = Vector2(-tsz.x * 0.5, -tsz.y)
	_spr.position = (Vector2(0.0, 6.0) + off).round()
	if not _art:
		tint = tint * Color(0.75, 0.9, 1.3)
	_mat.set_shader_parameter("tint", tint)


## the hero behind her shows through (she goes see-through where the hero stands behind her)
func _see_through() -> void:
	if hero == null:
		return
	var hp_at: Vector2 = hero.global_position
	var behind := hp_at.y < position.y - 4.0 and absf(hp_at.x - position.x) < _w * 0.5 and hp_at.y > position.y - _h * 0.9
	_spr.modulate.a = move_toward(_spr.modulate.a, 0.55 if behind else 1.0, 0.08)
