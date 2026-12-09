extends "res://sf_mover.gd"
## Claude, 2026-12-06: Emberdeep's hero on the open world. Built on SightForge's movement controller (smooth
## starts and stops, 8-way facing that holds, feet that slide along walls, steps paced by real distance) with the
## numbers from the movement research (reports/Emberdeep open world and combat.md):
##   walk ~5 tiles a second, full speed in ~4 frames, stopped in ~3; run x1.45 (hold Shift)
##   dash (Space): 0.2 s, ~3.5 tiles, cannot be hurt for the first 70 %, ready again 0.45 s after, input buffered
##   the land changes the pace: roads quicker, shallow water and bog slower, ice slippery (long slides)
## Fighting (combat.gd keeps the numbers, effects and enemies), from the combat research:
##   * a 3-hit combo (the third a heavier finisher), fast starts (4-8 frames), short recoveries the dash cancels
##   * a heavy blow: hold to charge, two tiers (a wide blow, then a full circle)
##   * a dash attack within 0.15 s of a dash
##   * the newest press is kept for 0.13 s (buffer); the dash always wins
##   * aim at the mouse when clicking, otherwise where the hero faces, with a small pull toward the nearest foe
##   * skills Cleave, Charge, Firebolt, Flame Wave (paid in Ember), and Sunflare (the Sun meter)
## The picture is the hero from the browser game (front, back, side) with a walk bob, a lean, dash afterimages, and
## a wind-up, a strike and a recovery pose for every attack (SightForge skeleton animation comes later).

signal dashed

const SHEET := "res://assets/sprites.png"
const Walk = preload("res://walk.gd")     # Claude, 2026-12-09: real walk frames (the feet step; nobody hops)
const Blade = preload("res://blade.gd")   # Claude, 2026-12-09: the weapon in the hand
const DASH_SPEED := 560.0
const DASH_TIME := 0.2
const DASH_IFRAMES := 0.7
const DASH_COOLDOWN := 0.45
const BUFFER := 0.13
const COMBO_WINDOW := 0.35
const DASH_ATTACK_WINDOW := 0.15
const HEAVY_T2 := 1.1
const HEAVY_MIN := 0.45
## s startup, a active, r recovery (seconds); m damage x; reach px; arc degrees; kb knockback; stop hit-stop frames;
## lunge px/s; fin = a finisher (its startup cannot be dashed out of)
const ACTS := {
	"a1": {"s": 0.07, "a": 0.07, "r": 0.20, "m": 1.0, "reach": 58.0, "arc": 110.0, "kb": 60.0, "stop": 3, "lunge": 90.0},
	"a2": {"s": 0.07, "a": 0.07, "r": 0.22, "m": 1.0, "reach": 58.0, "arc": 110.0, "kb": 60.0, "stop": 3, "lunge": 90.0},
	"a3": {"s": 0.13, "a": 0.09, "r": 0.34, "m": 1.7, "reach": 66.0, "arc": 150.0, "kb": 240.0, "stop": 7, "lunge": 160.0, "fin": true},
	"h1": {"s": 0.05, "a": 0.10, "r": 0.36, "m": 2.2, "reach": 74.0, "arc": 160.0, "kb": 300.0, "stop": 10, "lunge": 120.0, "fin": true},
	"h2": {"s": 0.05, "a": 0.12, "r": 0.42, "m": 3.2, "reach": 86.0, "arc": 360.0, "kb": 380.0, "stop": 12, "lunge": 60.0, "fin": true},
	"da": {"s": 0.03, "a": 0.08, "r": 0.22, "m": 1.2, "reach": 72.0, "arc": 70.0, "kb": 160.0, "stop": 5, "lunge": 300.0},
	"cleave": {"s": 0.10, "a": 0.12, "r": 0.26, "m": 1.6, "reach": 86.0, "arc": 360.0, "kb": 220.0, "stop": 6, "lunge": 0.0},
	"charge": {"s": 0.04, "a": 0.30, "r": 0.18, "m": 1.3, "reach": 30.0, "arc": 360.0, "kb": 260.0, "stop": 5, "lunge": 640.0, "fin": true},
	"firebolt": {"s": 0.12, "a": 0.02, "r": 0.16, "m": 1.3, "reach": 0.0, "arc": 0.0, "kb": 90.0, "stop": 3, "lunge": 0.0},
	"wave": {"s": 0.18, "a": 0.35, "r": 0.20, "m": 1.1, "reach": 150.0, "arc": 360.0, "kb": 220.0, "stop": 4, "lunge": 0.0, "fin": true},
	"sunflare": {"s": 0.45, "a": 0.10, "r": 0.40, "m": 4.0, "reach": 230.0, "arc": 360.0, "kb": 420.0, "stop": 10, "lunge": 0.0, "fin": true},
}
## Claude, 2026-12-07: how hard each blow wears down a guard (elites, chiefs, bosses), and extra critical chance
const POISE := {"a1": 8.0, "a2": 8.0, "a3": 18.0, "h1": 34.0, "h2": 52.0, "da": 12.0, "cleave": 14.0, "charge": 22.0,
	"firebolt": 6.0, "wave": 10.0, "sunflare": 70.0}
const CRIT_PLUS := {"a3": 0.10, "h1": 0.15, "h2": 0.30, "da": 0.05}
const BLADE := Color(1.0, 0.93, 0.78, 0.9)
const FIRE := Color(1.0, 0.55, 0.18, 0.95)

var world: Node                       # the sf_world node (land, roads, water)
var combat                            # combat.gd
var ice_img: Image                    # Emberdeep's ice layer (1 pixel a tile)
var tile := 32.0
var invulnerable := false
var lantern := true
var freeze_t := 0.0                   # hit-stop: the hero holds still for a few frames when a blow lands
var autopilot := false                # film: a script presses the buttons
var _frames := {}
var _walk := {}                       # Claude, 2026-12-09: view -> [contact, step, contact, step, standing]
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
# fighting
var act := ""                         # the attack or skill under way ("" when free)
var act_t := 0.0
var _ad: Dictionary = {}
var _s := 0.0                         # this action's startup (a heavy's is lengthened when barely charged)
var _aim := Vector2.RIGHT
var _hit_once := {}
var _fired := false
var _combo := 0
var _combo_t := 0.0
var _buf := ""
var _buf_t := 0.0
var _buf_aim := Vector2.ZERO
var _since_dash := 99.0
var heavy_held := false
var heavy_t := 0.0
var _heavy_aim := Vector2.ZERO
var _charge_fx := 0.0
var _hurt_t := 0.0
var _hurt_v := Vector2.ZERO
var _red_t := 0.0
var _sweep := 1.0
var _no_ember_t := 0.0
var chill_t := 0.0                    # chilled (a frost gust): slower for a while
var _blade                            # Claude, 2026-12-09: the weapon in the hand (blade.gd)
var _blade_ang := 0.92
var _blade_hand := Vector2(-9, -19)
var _dt := 0.016
var _show_off := Vector2.ZERO


func _init() -> void:
	max_speed = 165.0
	run_mult = 1.45
	accel_time = 0.07
	decel_time = 0.055
	foot_radius = 7.0
	stride = 74.0                         # Claude, 2026-12-09: one walk cycle (two steps) every 74 px: about 2 a second,
	cycle_frames = 4                      # 3 at a run (it was 30: eleven hops a second)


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
		_walk[k] = Walk.frames(tex, Rect2i(r[0], r[1], r[2], r[3]), "side" if k == "hero_side" else "fb")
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
	_blade = Blade.new()
	visual.add_child(_blade)
	_show()


## Claude, 2026-12-09: the weapon the hero wears (loot.gd calls this): its shape and its rarity's colour
func set_weapon(it: Dictionary) -> void:
	if _blade == null:
		return
	if it.is_empty():
		_blade.set_look("sword", 0)
	else:
		_blade.set_look(Blade.kind_of(str(it.get("name", ""))), int(it.get("r", 0)))


# ------------------------------------------------------------------------------------------------ the buttons
## Space was pressed: dash now, or as soon as the last one allows (a short buffer keeps the press)
func want_dash() -> void:
	_dash_buf = BUFFER
	if heavy_held:
		heavy_held = false                     # dashing drops a charging blow


## attack button. aim: a direction (the mouse, the right stick) or ZERO to aim where the hero faces
func want_attack(aim := Vector2.ZERO) -> void:
	_queue("attack", aim)


func want_skill(id: String, aim := Vector2.ZERO) -> void:
	_queue("skill:" + id, aim)


func heavy_down(aim := Vector2.ZERO) -> void:
	if _dash_t > 0.0 or _hurt_t > 0.0:
		return
	heavy_held = true
	heavy_t = 0.0
	_heavy_aim = aim
	_charge_fx = 0.0


func heavy_up(aim := Vector2.ZERO) -> void:
	if not heavy_held:
		return
	heavy_held = false
	_queue("h2" if heavy_t >= HEAVY_T2 else "h1", aim if aim != Vector2.ZERO else _heavy_aim)


func _queue(what: String, aim: Vector2) -> void:
	_buf = what                                # the newest press wins
	_buf_t = BUFFER
	_buf_aim = aim


## pushed without harm (a wing gust), and maybe chilled
func shove(v: Vector2, chill := 0.0) -> void:
	_hurt_t = 0.22
	_hurt_v = v / 0.22 * 1.25
	chill_t = maxf(chill_t, chill)


func busy() -> bool:
	return act != "" or _dash_t > 0.0 or _hurt_t > 0.0


## the hero is hit (combat.gd calls this): a red flash; a blow never breaks the hero's own swing or skill (ARPG
## heroes do not flinch mid-attack), but a hero who is only walking is shoved a step away from it
func hurt(from: Vector2) -> void:
	_red_t = 0.25
	if act != "" or _dash_t > 0.0 or heavy_held:
		return
	_hurt_t = 0.12
	_hurt_v = (global_position - from).normalized() * 220.0


# ------------------------------------------------------------------------------------------------ every frame
func step(delta: float) -> void:
	_dt = delta
	_red_t = maxf(0.0, _red_t - delta)
	chill_t = maxf(0.0, chill_t - delta)
	_no_ember_t = maxf(0.0, _no_ember_t - delta)
	if freeze_t > 0.0:                         # hit-stop: nothing moves, the pose holds
		freeze_t -= delta
		velocity = Vector2.ZERO if act != "charge" else velocity
		_show()
		return
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_dash_buf = maxf(0.0, _dash_buf - delta)
	_buf_t = maxf(0.0, _buf_t - delta)
	if _buf_t <= 0.0:
		_buf = ""
	_combo_t = maxf(0.0, _combo_t - delta)
	_since_dash += delta
	if _hurt_t > 0.0:
		_hurt_t -= delta
		if not (_dash_buf > 0.0 and _dash_cd <= 0.0 and _hurt_t < 0.08):
			velocity = _hurt_v
			_hurt_v = _hurt_v.move_toward(Vector2.ZERO, 1400.0 * delta)
			move_and_slide()
			_show()
			return
		_hurt_t = 0.0
	# the dash comes first, and cuts short a wind-up (not a finisher's) or a recovery
	if _dash_buf > 0.0 and _dash_t <= 0.0 and _dash_cd <= 0.0 and _dash_can_cancel():
		_dash_buf = 0.0
		_end_act()
		_dash_dir = move_input.normalized() if move_input.length() > 0.2 else _facing_vec()
		_dash_t = DASH_TIME
		dashed.emit()
	if _buf != "" and _dash_t <= 0.0 and _can_start(_buf):
		var b := _buf
		_buf = ""
		_buf_t = 0.0
		_start(b, _buf_aim)
	_terrain()
	if heavy_held:
		heavy_t += delta
		max_speed *= 0.4
		_charge_glow(delta)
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
			_dash_cd = DASH_COOLDOWN * maxf(0.6, 1.0 - 0.01 * float(combat.stats["agility"]))
			velocity = _dash_dir * max_speed
			invulnerable = false
			_since_dash = 0.0
		if pixel_snap and visual != null:
			visual.position = global_position.round() - global_position
	elif act != "":
		_run_act(delta)
		if pixel_snap and visual != null:
			visual.position = global_position.round() - global_position
	else:
		super.step(delta)
	_show()
	_lean = lerpf(_lean, clampf(velocity.x / maxf(max_speed, 1.0), -1.0, 1.0), minf(1.0, delta * 12.0))


func _dash_can_cancel() -> bool:
	if act == "":
		return true
	if act == "charge" or act == "sunflare":
		return false
	if act_t < _s:
		return not _ad.get("fin", false)
	return act_t >= _s + float(_ad["a"])


func _can_start(b: String) -> bool:
	if heavy_held and b == "attack":
		return false
	if act == "":
		return true
	var rec: float = _s + float(_ad["a"])
	if act_t < rec:
		return false
	if b.begins_with("skill:"):
		return true                              # a skill cuts any recovery short
	return act_t >= rec + float(_ad["r"]) * 0.35  # the next blow, after a short beat of the recovery


func _start(b: String, aim: Vector2) -> void:
	var id := b
	if b == "attack":
		if _since_dash < DASH_ATTACK_WINDOW + 0.02 and act == "":
			id = "da"
		else:
			if _combo_t <= 0.0:
				_combo = 0
			id = ["a1", "a2", "a3"][_combo]
			_combo = (_combo + 1) % 3
	elif b.begins_with("skill:"):
		id = b.substr(6)
		if combat == null or not combat.can_use(id):
			if combat != null and _no_ember_t <= 0.0:
				_no_ember_t = 0.8
				var why := "Not ready" if combat.cooldowns[id] > 0.0 else ("Sun not full" if id == "sunflare" else "No Ember")
				combat.number(global_position + Vector2(0, -78), why, Color(0.8, 0.75, 0.9), false)
			return
		combat.spend(id)
	_begin(id, aim)


func _begin(id: String, aim: Vector2) -> void:
	act = id
	act_t = 0.0
	_ad = ACTS[id]
	_s = float(_ad["s"])
	if id == "h1" and heavy_t < HEAVY_MIN:
		_s += HEAVY_MIN - heavy_t               # a barely held heavy still takes its full wind-up
	_hit_once = {}
	_fired = false
	_aim = _aim_dir(aim)
	facing = posmod(int(roundf(_aim.angle() / (PI / 4.0))), 8)
	velocity *= 0.25
	_sweep = -_sweep
	if id in ["a1", "a2", "a3", "da"]:
		_combo_t = _s + float(_ad["a"]) + float(_ad["r"]) + COMBO_WINDOW
		if id == "a3" or id == "da":
			_combo = 0
	if id == "sunflare":
		invulnerable = true
		combat.bloom(global_position + Vector2(0, -26), 70.0, Color(1.0, 0.85, 0.4), _s)
		combat.burst(global_position + Vector2(0, -10), Color(1.0, 0.8, 0.35), 26, 40.0, true)
		combat.rays(global_position + Vector2(0, -40), 9, 60.0, Color(1.0, 0.85, 0.4), _s)        # Claude, 2026-12-09: gathering
	elif id == "wave":
		combat.bloom(global_position + Vector2(0, -24), 40.0, FIRE, _s + 0.1)
		combat.sparks(global_position + Vector2(0, -50), Vector2.UP, FIRE, 10, 0.7)               # Claude, 2026-12-09
	elif id == "firebolt":
		combat.bloom(global_position + Vector2(0, -26) + _aim * 14.0, 18.0, FIRE, _s + 0.05)
		combat.sparks(global_position + Vector2(0, -26) + _aim * 30.0, _aim, Color(1.0, 0.8, 0.4), 6, 0.6)   # Claude, 2026-12-09


func _end_act() -> void:
	if act == "sunflare" or act == "charge":
		invulnerable = false
	act = ""
	act_t = 0.0


## aim: the given direction, else the stick or the way the hero faces, pulled toward the nearest foe in front
func _aim_dir(aim: Vector2) -> Vector2:
	if aim.length() > 0.1:
		return aim.normalized()
	var d := move_input.normalized() if move_input.length() > 0.2 else _facing_vec()
	if combat == null:
		return d
	var best = null
	var best_score := 1e9
	var me := global_position + Vector2(0, -20)
	for e in combat.enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var to: Vector2 = e.global_position + Vector2(0, -e.body_h * 0.4) - me
		var dist := to.length()
		if dist > 160.0 or dist < 1.0:
			continue
		var ang := absf(rad_to_deg(d.angle_to(to)))
		if ang > 35.0 and dist > 40.0:
			continue
		var score := dist + ang * 2.0
		if score < best_score:
			best_score = score
			best = to
	return (best as Vector2).normalized() if best != null else d


func _run_act(delta: float) -> void:
	act_t += delta
	var a: float = _ad["a"]
	var r: float = _ad["r"]
	var center := global_position + Vector2(0, -24)
	# the body: feet planted in the wind-up, a lunge on the blow, a glide to a stop after
	if act == "charge":
		if act_t >= _s and act_t < _s + a:
			invulnerable = true
			velocity = _aim * float(_ad["lunge"])
			_ghost_t -= delta
			if _ghost_t <= 0.0:
				_ghost_t = 0.03
				_ghost()
		else:
			invulnerable = false
			velocity = velocity.move_toward(Vector2.ZERO, 2600.0 * delta)
	elif act_t < _s:
		velocity = velocity.move_toward(Vector2.ZERO, 1600.0 * delta)
	elif not _fired:
		velocity = _aim * float(_ad["lunge"])
	else:
		velocity = velocity.move_toward(Vector2.ZERO, maxf(float(_ad["lunge"]), 200.0) / 0.12 * delta)
	move_and_slide()
	if act_t >= _s and not _fired:
		_fired = true
		_on_blow(center)
	# the blow lands on everything in reach while it is live (each foe once)
	if _fired and act_t < _s + a + delta * 0.5 and act != "firebolt":
		var reach: float = _ad["reach"]
		var at := center
		if act == "wave":
			reach = lerpf(24.0, reach, clampf((act_t - _s) / a, 0.0, 1.0))
		elif act == "charge":
			at = global_position + Vector2(0, -18)
		combat.hit_arc(at, _aim, reach, float(_ad["arc"]), {"mult": _ad["m"], "kb": _ad["kb"], "stop": _ad["stop"],
			"once": _hit_once, "poise": POISE.get(act, 8.0), "crit": CRIT_PLUS.get(act, 0.0), "skill": combat.SKILLS.has(act), "fire": act in ["wave", "sunflare"], "burn": 0.25 if act == "wave" else 0.0,
			"shake": 0.6 if act == "sunflare" else (0.25 if _ad.get("fin", false) else 0.1)})
	if act_t >= _s + a + r:
		_end_act()


## what each blow looks like the moment it lands
func _on_blow(center: Vector2) -> void:
	var reach: float = _ad["reach"]
	match act:
		"a1", "a2":
			combat.slash(center, _aim, reach * 0.42, reach, 120.0, BLADE, 0.17, _sweep)
		"a3":
			combat.slash(center, _aim, reach * 0.36, reach + 6.0, 165.0, Color(1.0, 0.82, 0.45, 0.95), 0.24, _sweep)
			combat.sparks(center + _aim * reach * 0.8, _aim, Color(1.0, 0.85, 0.5), 8, 1.1)
		"da":
			combat.slash(center + _aim * 10.0, _aim, reach * 0.3, reach, 80.0, Color(0.75, 0.92, 1.0, 0.95), 0.2, _sweep)
		"h1":
			combat.slash(center, _aim, reach * 0.3, reach + 8.0, 175.0, Color(1.0, 0.7, 0.35, 0.95), 0.28, _sweep)
			combat.bloom(center + _aim * 30.0, 60.0, Color(1.0, 0.6, 0.25), 0.25)
		"h2":
			combat.slash(center, _aim, reach * 0.45, reach + 10.0, 350.0, Color(1.0, 0.65, 0.3, 0.95), 0.34, _sweep)
			combat.ring(global_position, reach * 1.1, Color(1.0, 0.7, 0.35), 0.35, 7.0)
			combat.burst(global_position, Color(1.0, 0.6, 0.25), 18, reach * 0.6, true)
		"cleave":
			combat.slash(center, _aim, reach * 0.4, reach, 350.0, BLADE, 0.3, _sweep)
			combat.slash(center, -_aim, reach * 0.55, reach * 0.85, 300.0, Color(1.0, 0.8, 0.5, 0.7), 0.22, -_sweep)
			combat.ring(global_position, reach, Color(1.0, 0.92, 0.75), 0.28, 4.0, 0.4)
			combat.ring(global_position, reach * 1.25, Color(0.75, 0.7, 0.62, 0.7), 0.45, 9.0, 0.5)   # Claude, 2026-12-09: dust thrown wide
			for i in 4:
				var av := _aim.rotated(TAU * i / 4.0 + 0.4)
				combat.sparks(center + Vector2(av.x, av.y * 0.62) * reach * 0.9, av, Color(1.0, 0.9, 0.6), 5, 0.8)
		"charge":
			combat.bloom(center, 40.0, Color(0.7, 0.9, 1.0), 0.3)
			combat.sparks(global_position, -_aim, Color(0.8, 0.9, 1.0), 12, 1.2)
			combat.streaks(global_position, _aim, 90.0, Color(0.7, 0.9, 1.0), 9)                    # Claude, 2026-12-09
			combat.ring(global_position, 46.0, Color(0.7, 0.9, 1.0), 0.25, 5.0, 0.3)
		"firebolt":
			combat.bolt(center + _aim * 16.0, _aim, 520.0, 0.0, true, FIRE, {"mult": _ad["m"], "kb": _ad["kb"], "stop": _ad["stop"],
				"burn": 0.3, "fire": true, "poise": POISE["firebolt"], "skill": true})
		"wave":
			combat.melt(global_position, reach)
			combat.ring(global_position, reach, FIRE, 0.4, 12.0, 0.15)
			combat.ring(global_position, reach * 0.8, Color(1.0, 0.85, 0.45), 0.32, 5.0, 0.15)
			combat.burst(global_position, FIRE, 30, reach * 0.5, true)
			combat.trauma = minf(1.0, combat.trauma + 0.2)
			combat.flames(global_position, reach, 18, FIRE, 0.5)                                   # Claude, 2026-12-09: a wall of
			combat.flames(global_position, reach * 0.6, 10, Color(1.0, 0.8, 0.35), 0.38, 0.1)      # fire rolling out, the
			combat.scorch(global_position, reach * 0.8, 3.0)                                       # ground left burnt
			combat.bloom(global_position + Vector2(0, -6), reach * 0.9, Color(1.0, 0.45, 0.12), 0.35)
		"sunflare":
			combat.melt(global_position, reach)
			combat.screen_flash(Color(1.0, 0.85, 0.55, 0.28), 0.35)
			combat.ring(global_position, reach, Color(1.0, 0.85, 0.4), 0.55, 16.0, 0.1)
			combat.ring(global_position, reach * 0.7, Color(1.0, 1.0, 0.85), 0.4, 8.0, 0.1)
			combat.bloom(global_position + Vector2(0, -20), reach * 0.7, Color(0.75, 0.5, 0.2), 0.5)
			combat.burst(global_position, Color(1.0, 0.85, 0.4), 60, reach * 0.7, true)
			combat._world_stop(0.17)
			combat.pillar(global_position, 70.0, 420.0, Color(1.0, 0.85, 0.45), 0.9)                # Claude, 2026-12-09: the sun
			combat.rays(global_position + Vector2(0, -20), 16, reach * 1.15, Color(1.0, 0.8, 0.35), 0.9)   # comes down
			combat.flames(global_position, reach * 0.9, 22, Color(1.0, 0.75, 0.3), 0.7)
			combat.ring(global_position, reach * 1.3, Color(1.0, 0.6, 0.25, 0.8), 0.8, 6.0, 0.2)
			combat.scorch(global_position, reach * 0.6, 4.0)


func _charge_glow(delta: float) -> void:
	_charge_fx -= delta
	var before := heavy_t - delta
	if before < HEAVY_MIN and heavy_t >= HEAVY_MIN:
		combat.bloom(global_position + Vector2(0, -26), 26.0, Color(1.0, 0.75, 0.4), 0.2)
	if before < HEAVY_T2 and heavy_t >= HEAVY_T2:
		combat.bloom(global_position + Vector2(0, -26), 46.0, Color(1.0, 0.55, 0.2), 0.3)
		combat.sparks(global_position + Vector2(0, -26), Vector2.UP, Color(1.0, 0.7, 0.3), 12, 1.0)
	if _charge_fx <= 0.0:
		_charge_fx = 0.09
		var a := randf() * TAU
		combat.sparks(global_position + Vector2(cos(a), sin(a) * 0.5) * 22.0 + Vector2(0, -18), -Vector2(cos(a), sin(a)),
			Color(1.0, 0.75, 0.35) if heavy_t < HEAVY_T2 else Color(1.0, 0.5, 0.2), 2, 0.4)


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
	if chill_t > 0.0:
		max_speed *= 0.8
	if combat != null and not combat.ice.is_empty() and combat.on_ice(p):
		accel_time = 0.6
		decel_time = 0.9
		land = "ice"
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
	var stepping := moving and _dash_t <= 0.0 and act == "" and _hurt_t <= 0.0
	_spr.texture = _walk[k][anim_frame % 4] if stepping else t   # Claude, 2026-12-09: the feet step
	_spr.flip_h = facing == 4 or facing == 3 or facing == 5
	if k == "hero_side":
		_spr.flip_h = facing == 4
	var sz := t.region.size
	var bob := 0.0
	var squash := 1.0
	var off := Vector2.ZERO
	var rot := 0.0
	if _dash_t > 0.0:
		squash = 0.92
	var side := signf(_aim.x) if absf(_aim.x) > 0.2 else 0.0
	if act != "":
		# wind-up: drawn back and low; the blow: thrown forward and tall; then easing back
		var a: float = _ad["a"]
		if act_t < _s:
			var u := act_t / maxf(_s, 0.001)
			off = -_aim * 3.0 * u
			squash = lerpf(1.0, 0.93, u)
			rot = -side * deg_to_rad(9.0) * u
		elif act_t < _s + a:
			off = _aim * 5.0
			squash = 1.07
			rot = side * deg_to_rad(11.0)
		else:
			var u := clampf((act_t - _s - a) / maxf(float(_ad["r"]), 0.001), 0.0, 1.0)
			var e := 1.0 - (1.0 - u) * (1.0 - u)
			off = _aim * 5.0 * (1.0 - e)
			squash = lerpf(1.07, 1.0, e)
			rot = side * deg_to_rad(11.0) * (1.0 - e)
	elif heavy_held:
		squash = lerpf(1.0, 0.92, clampf(heavy_t / HEAVY_T2, 0.0, 1.0))
		off = Vector2(randf_range(-1, 1), 0) * (1.0 if heavy_t >= HEAVY_T2 else 0.0)
	if _hurt_t > 0.0:
		off += Vector2(randf_range(-2, 2), 0)
	_show_off = off
	_spr.scale = Vector2(1.0 / squash, squash)
	_spr.position = (Vector2(-sz.x * 0.5 / squash, -sz.y * squash + 2.0 + bob) + off).round()
	_spr.rotation = rot if act != "" else (deg_to_rad(_lean * 3.0) if moving else 0.0)
	if _red_t > 0.0:
		_spr.modulate = Color(1.7, 0.55, 0.5, 1.0)
	elif invulnerable:
		_spr.modulate = Color(1.25, 1.25, 1.35, 1.0)
	elif chill_t > 0.0:
		_spr.modulate = Color(0.8, 0.92, 1.25, 1.0)
	elif heavy_held:
		var g := clampf(heavy_t / HEAVY_T2, 0.0, 1.0)
		_spr.modulate = Color(1.0 + 0.45 * g, 1.0 + 0.2 * g, 1.0, 1.0)
	else:
		_spr.modulate = Color.WHITE
	_pose_blade(k)


## Claude, 2026-12-09: the weapon follows every move. At rest it hangs in the hand; a blow cocks it back in the
## wind-up, sweeps it through the same arc the slash paints, and lets it follow through; a thrust drives it along
## the aim; a spell is cast through it (raised, then driven into the ground for the Flame Wave).
func _pose_blade(view: String) -> void:
	if _blade == null:
		return
	var c := Vector2(0, -24)
	var ang := 0.0
	var hand := c
	var snap := true
	var flare_col := Color.WHITE
	var flare := 0.0
	var aa := _aim.angle()
	if act != "":
		var a: float = _ad["a"]
		var half := deg_to_rad(minf(float(_ad["arc"]), 360.0)) * 0.5
		var us := clampf(act_t / maxf(_s, 0.001), 0.0, 1.0)
		var ua := clampf((act_t - _s) / maxf(a, 0.001), 0.0, 1.0)
		var ur := clampf((act_t - _s - a) / maxf(float(_ad["r"]), 0.001), 0.0, 1.0)
		match act:
			"da", "charge":                          # a thrust
				ang = aa
				hand = c + _aim * (-5.0 * us if act_t < _s else lerpf(12.0, 16.0, ua) * (1.0 - 0.5 * ur))
				if act == "charge":
					flare_col = Color(0.7, 0.9, 1.0)
					flare = 0.9 * (1.0 - ur)
			"firebolt":                              # cast along the blade
				ang = aa
				hand = c + _aim * (4.0 + 6.0 * us - 3.0 * ur)
				flare_col = FIRE
				flare = us * (1.0 - ur)
			"wave":                                  # raised, then driven into the ground
				if act_t < _s:
					ang = -PI * 0.5 + 0.15 * sin(act_t * 40.0)
					hand = c + Vector2(0, -8.0 - 6.0 * us)
				else:
					ang = PI * 0.5
					hand = c + Vector2(6.0 * (1.0 if _aim.x >= 0.0 else -1.0), 2.0)
				flare_col = FIRE
				flare = maxf(us, 1.0 - ur)
			"sunflare":                              # held high
				ang = -PI * 0.5 + (0.1 * sin(act_t * 46.0) if act_t < _s else 0.0)
				hand = c + Vector2(0, -10.0 - 8.0 * us)
				flare_col = Color(1.0, 0.9, 0.5)
				flare = 0.4 + us
			_:                                       # a swing through the slash's own arc
				var back := -_sweep * (half + 0.5)
				var fore := _sweep * half
				var rel := 0.0
				if act_t < _s:
					rel = lerpf(-_sweep * half, back, us)
				elif act_t < _s + a:                    # the blow lands with the blade on its mark (hit-stop holds this
					rel = lerpf(-_sweep * half * 0.15, fore, 1.0 - (1.0 - ua) * (1.0 - ua))   # pose), then it carries through
				else:
					rel = fore + _sweep * 0.3 * (1.0 - (1.0 - ur) * (1.0 - ur))
				ang = aa + rel
				hand = c + Vector2.from_angle(ang) * (6.0 if act_t < _s else lerpf(11.0, 7.0, ur))
				if act in ["h1", "h2", "a3"]:
					flare_col = Color(1.0, 0.7, 0.35)
					flare = (0.8 if act != "a3" else 0.45) * (1.0 - ur)
	elif heavy_held:                                 # a charging blow: drawn back over the shoulder, glowing
		var g := clampf(heavy_t / HEAVY_T2, 0.0, 1.0)
		var av := _heavy_aim if _heavy_aim.length() > 0.1 else _facing_vec()
		ang = av.angle() + _sweep * (PI * 0.6 + 0.35 * g) + (randf_range(-0.06, 0.06) if g >= 1.0 else 0.0)
		hand = c + Vector2.from_angle(ang) * 6.0
		flare_col = Color(1.0, 0.75, 0.4) if g < 1.0 else Color(1.0, 0.5, 0.2)
		flare = 0.25 + 0.9 * g if heavy_t >= 0.12 else 0.0
		snap = false
	elif _dash_t > 0.0:                              # trailing behind the dash
		ang = (-_dash_dir).angle() + 0.5 * (1.0 if _dash_dir.x >= 0.0 else -1.0)
		hand = c - _dash_dir * 5.0
	else:                                            # at rest, in the hand
		snap = false
		var flip := _spr.flip_h
		if view == "hero_side":
			var d := -1.0 if facing == 4 else 1.0
			hand = Vector2(5.0 * d, -19.0)
			ang = 0.62 if d > 0.0 else PI - 0.62
		else:
			var d := 1.0 if flip else -1.0             # the sword hand
			if view == "hero_up":
				d = -d
			hand = Vector2(9.0 * d, -20.0)
			ang = 0.92 if d > 0.0 else PI - 0.92
		if moving:
			ang += sin(phase * TAU) * 0.14
			hand.y += 1.0 if (anim_frame == 0 or anim_frame == 2) else 0.0
	if snap:
		_blade_ang = ang
		_blade_hand = hand
	else:                                            # ease into the resting hold (no pop when a blow ends)
		var k := 1.0 - exp(-20.0 * _dt)
		_blade_ang = lerp_angle(_blade_ang, ang, k)
		_blade_hand = _blade_hand.lerp(hand, k)
	var tipy := sin(_blade_ang)
	var behind := tipy < -0.3 or (act == "" and not heavy_held and _dash_t <= 0.0 and view == "hero_up")
	_blade.pose(_blade_hand + _show_off, _blade_ang, behind)
	_blade.flare(flare_col, flare)
	_blade.modulate = _spr.modulate


func _ghost() -> void:
	if _spr == null or get_parent() == null:
		return
	var g := Sprite2D.new()
	g.texture = _spr.texture
	g.centered = false
	g.flip_h = _spr.flip_h
	g.scale = _spr.scale
	g.global_position = _spr.global_position
	g.modulate = Color(0.55, 0.85, 1.0, 0.55) if act != "charge" else Color(1.0, 0.85, 0.55, 0.6)
	g.z_index = -1
	get_parent().add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.22)
	tw.tween_callback(g.queue_free)
