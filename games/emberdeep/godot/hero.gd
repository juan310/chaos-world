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

const Blade = preload("res://blade.gd")   # Claude, 2026-12-09: the weapon in the hand
const Arm = preload("res://arm.gd")       # Claude, 2026-12-11: the sword arm and the free arm (a hand that travels with the blade)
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
	"a1": {"s": 0.09, "a": 0.07, "r": 0.18, "m": 1.0, "reach": 58.0, "arc": 110.0, "kb": 60.0, "stop": 3, "lunge": 150.0},
	"a2": {"s": 0.07, "a": 0.07, "r": 0.22, "m": 1.0, "reach": 58.0, "arc": 110.0, "kb": 60.0, "stop": 3, "lunge": 150.0},
	"a3": {"s": 0.13, "a": 0.09, "r": 0.34, "m": 1.7, "reach": 66.0, "arc": 150.0, "kb": 240.0, "stop": 7, "lunge": 240.0, "fin": true},
	"h1": {"s": 0.10, "a": 0.10, "r": 0.31, "m": 2.2, "reach": 74.0, "arc": 160.0, "kb": 300.0, "stop": 10, "lunge": 210.0, "fin": true},
	"h2": {"s": 0.10, "a": 0.12, "r": 0.37, "m": 3.2, "reach": 86.0, "arc": 360.0, "kb": 380.0, "stop": 12, "lunge": 100.0, "fin": true},
	"da": {"s": 0.03, "a": 0.08, "r": 0.22, "m": 1.2, "reach": 72.0, "arc": 70.0, "kb": 160.0, "stop": 5, "lunge": 340.0},
	"cleave": {"s": 0.10, "a": 0.12, "r": 0.26, "m": 1.6, "reach": 86.0, "arc": 360.0, "kb": 220.0, "stop": 6, "lunge": 0.0},
	"charge": {"s": 0.04, "a": 0.30, "r": 0.18, "m": 1.3, "reach": 30.0, "arc": 360.0, "kb": 260.0, "stop": 5, "lunge": 640.0, "fin": true},
	"firebolt": {"s": 0.12, "a": 0.02, "r": 0.16, "m": 1.3, "reach": 0.0, "arc": 0.0, "kb": 90.0, "stop": 3, "lunge": 0.0},
	"wave": {"s": 0.18, "a": 0.35, "r": 0.20, "m": 1.1, "reach": 150.0, "arc": 360.0, "kb": 220.0, "stop": 4, "lunge": 0.0, "fin": true},
	"sunflare": {"s": 0.45, "a": 0.10, "r": 0.40, "m": 4.0, "reach": 230.0, "arc": 360.0, "kb": 420.0, "stop": 10, "lunge": 0.0, "fin": true},
	# Claude, 2026-12-10: the finisher on a foe whose guard is broken, and the block (G: a blow in its first moment is parried)
	"fin": {"s": 0.12, "a": 0.10, "r": 0.34, "m": 4.0, "reach": 78.0, "arc": 130.0, "kb": 320.0, "stop": 14, "lunge": 240.0, "fin": true},
	"guard": {"s": 0.0, "a": 0.8, "r": 0.12, "m": 0.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "guard"},
}
## Claude, 2026-12-11: (Sir: "the player combat looks very dull stiff") a blow moves the whole body, about the feet: the
## weight sinks and turns back in the wind-up, drives forward and stretches on the blow (a little past its mark), then
## settles on a spring. Per blow: [drawn back px, driven forward px, lean degrees, wind-up squash, strike stretch];
## the big blows throw more of the body than the quick ones, a held guard barely moves.
const BODY := {
	"a1": [5.0, 12.0, 13.0, 0.95, 1.09], "a2": [5.0, 12.0, 13.0, 0.95, 1.09], "a3": [9.0, 18.0, 19.0, 0.89, 1.15],
	"h1": [11.0, 20.0, 22.0, 0.87, 1.17], "h2": [5.0, 6.0, 40.0, 0.90, 1.12], "da": [3.0, 15.0, 10.0, 0.95, 1.10],
	"fin": [9.0, 18.0, 17.0, 0.89, 1.15], "cleave": [6.0, 10.0, 30.0, 0.92, 1.10], "charge": [4.0, 12.0, 6.0, 0.90, 1.08],
	"firebolt": [3.0, 5.0, 4.0, 0.97, 1.05], "wave": [4.0, 4.0, 0.0, 0.92, 1.10], "sunflare": [0.0, 0.0, 0.0, 0.94, 1.12],
	"guard": [3.0, -3.0, 0.0, 0.94, 0.94],
}
const BODY_DEFAULT := [6.0, 10.0, 12.0, 0.93, 1.08]
const PLAIN := ["a1", "a2", "a3", "h1", "h2", "da", "fin", "guard"]   # the blows every hero has; the rest are skills
## Claude, 2026-12-07: how hard each blow wears down a guard (elites, chiefs, bosses), and extra critical chance
const POISE := {"a1": 8.0, "a2": 8.0, "a3": 18.0, "h1": 34.0, "h2": 52.0, "da": 12.0, "cleave": 14.0, "charge": 22.0,
	"firebolt": 6.0, "wave": 10.0, "sunflare": 70.0, "fin": 0.0}
const CRIT_PLUS := {"a3": 0.10, "h1": 0.15, "h2": 0.30, "da": 0.05, "fin": 1.0}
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
var _mirror_view := false
# Codex, 2026-12-11. One articulated hero across movement, mounts and attacks.
const Parts := preload("res://hero_parts.gd")
var _parts := Parts.new()
var _load_back := 0.0
var _drive := 0.0
var _travel := 0.0
var _settle := 0.0
var _hip := Vector2.ZERO
var _entry_hand := Vector2.ZERO
var _entry_angle := 0.0
var _enter_drive := 0.0
var _enter_load := 0.0
var _enter_hip := Vector2(0,-14)
var _enter_rot := 0.0
var _cut := -1
var _step_from := Vector2.ZERO
var _carry_step := Vector2.ZERO
const CUT_INDEX := {"a1":0, "a2":1, "a3":2, "h1":3, "h2":3, "fin":3}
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
var _body_rot := 0.0
var _lunge_k := 1.0                   # how much of a blow's step is taken (none when a foe is already in the way)
var _arm                              # Claude, 2026-12-11: the sword arm (arm.gd), posed after the blade
var _arm2                             # the free arm: counterweight in a one-hand blow, on the haft in a two-hand one
var _grip2 := 0.0                     # 0..1: how much the free hand has joined the grip
var _hand2 := Vector2.ZERO            # where the free hand is (hero space): it trails the body a little
var _hand2_on := false
# Claude, 2026-12-10: the callings' skills (calling.gd): held skills that fire in beats, leaps, re-aiming
var aim_now: Callable                  # main.gd: where the player is aiming this frame (ZERO: where the hero faces)
var _tick_t := 0.0
var _done_a := false
var _hop := 0.0
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _guard_fx := 0.0
var _fin_aim := Vector2.ZERO
var mounts                            # Claude, 2026-12-10: mounts.gd - the beast under the saddle
var mount_mul := 1.0                  # its pace
var sure_foot := false                # the cave strider: water, bog and snow do not slow it
var ride_lift := 0.0                  # > 0: in the saddle (how far the rider sits above the ground)
var _armed_t := 0.0
var _look_t := 0.0
var ride_bob := 0.0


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
	# Codex, 2026-12-11. Only borrow the painted hood and face.
	var sheet := tex.get_image()
	if sheet.is_compressed():
		sheet.decompress()
	for k in ["hero_down", "hero_up", "hero_side"]:
		var r: Array = meta[k]
		_parts.prepare(k, sheet.get_region(Rect2i(r[0], r[1], r[2], 26)))
	_shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 11.0, sin(a) * 4.0))
	_shadow.polygon = pts
	_shadow.color = Color(0, 0, 0, 0.38)
	visual.add_child(_shadow)
	visual.add_child(_parts)
	_blade = Blade.new()
	visual.add_child(_blade)
	_arm2 = Arm.new()
	visual.add_child(_arm2)
	_arm = Arm.new()
	visual.add_child(_arm)
	for arm in [_arm,_arm2]:
		arm.armor_style = _parts.kit.get("arms",-1)
	_show()


## Claude, 2026-12-09: the weapon the hero wears (loot.gd calls this): its shape and its rarity's colour
func set_weapon(it: Dictionary) -> void:
	if _blade == null:
		return
	var kind := "sword" if it.is_empty() else Blade.kind_of(str(it.get("name", "")))
	if combat != null and combat.calling != null:      # Claude, 2026-12-10: a calling's own weapon (staff, bow, dagger, mace)
		if kind!="whip": kind = combat.calling.weapon_look(kind)
	_blade.set_look(kind, int(it.get("r",0)), str(it.get("name","")))
	if combat!=null and _blade.element=="": _blade.element=combat.gear.get("element","")


# One pose for the equipment screen, drawn only when the outfit changes.
# It uses the same rig pieces and sleeve sockets without creating a second hero.
var _portrait: SubViewport
var _doll: Node2D
var _gloves := []

func set_armour(worn: Dictionary) -> void:
	var next := Parts.Outfit.build(worn)
	if _parts.kit == next: return
	_parts.kit = next
	_parts.queue_redraw()
	if _arm==null: return
	for arm in [_arm,_arm2]:
		arm.armor_style = next.get("arms",-1)
		arm.queue_redraw()
	if _portrait!=null: _update_portrait()

func _update_portrait() -> void:
	_doll.kit = _parts.kit
	_doll.queue_redraw()
	for arm in _gloves:
		arm.armor_style = _parts.kit.get("arms",-1)
		arm.queue_redraw()
	_portrait.render_target_update_mode = SubViewport.UPDATE_ONCE

func portrait() -> Texture2D:
	if _portrait==null:
		_portrait=SubViewport.new()
		_portrait.size=Vector2i(48,64)
		_portrait.transparent_bg=true
		_portrait.disable_3d=true
		_portrait.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(_portrait)
		_doll=Parts.new()
		_doll._hood=_parts._hood
		_doll.position=Vector2(24,60)
		_portrait.add_child(_doll)
		_doll.pose("hero_down",false,Vector2(0,-14),0,Vector2.DOWN,0,0,0,0,0,1)
		for side in [-1,1]:
			var arm := Arm.new()
			arm.position=_doll.position
			_portrait.add_child(arm)
			arm.reach(Vector2(side*8,-30),Vector2(side*13,-19),side)
			_gloves.append(arm)
		_update_portrait()
	return _portrait.get_texture()

# Capture the same hood, plates, sleeves and gloves used on this save.
func story_back(parent:Node) -> Texture2D:
	var vp:=SubViewport.new()
	vp.size=Vector2i(48,64)
	vp.transparent_bg=true
	vp.disable_3d=true
	vp.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	parent.add_child(vp)
	var body:=Parts.new()
	body._hood=_parts._hood
	body.kit=_parts.kit
	body.position=Vector2(24,60)
	for s in [-1,1]:
		var arm:=Arm.new()
		arm.position=body.position
		arm.armor_style=body.kit.get("arms",-1)
		vp.add_child(arm)
		arm.reach(Vector2(s*8,-30),Vector2(s*13,-19),s)
	vp.add_child(body)
	body.pose("hero_up",false,Vector2(0,-14),0,Vector2.UP,0,0,0,0,0,1)
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	return vp.get_texture()

func weapon_kind() -> String:
	return _blade.kind if _blade != null else "sword"


## Claude, 2026-12-10: G raises the guard
func want_guard(aim := Vector2.ZERO) -> void:
	_off_saddle()
	_queue("guard", aim)


func dashing() -> bool:
	return _dash_t > 0.0


## the live part of the act under way (after the wind-up, before the recovery)
func in_active() -> bool:
	return act != "" and act_t >= _s and act_t < _s + float(_ad["a"])


## moved at once to a spot (a Blink, a Shadowstep)
func warp(to: Vector2) -> void:
	global_position = to
	velocity = Vector2.ZERO


func face(d: Vector2) -> void:
	if d.length() > 0.1:
		_aim = d.normalized()
		facing = posmod(int(roundf(_aim.angle() / (PI / 4.0))), 8)


## a parry lands: the guard ends at once, free to strike back
func parried() -> void:
	if act == "guard":
		act_t = _s + float(_ad["a"]) + float(_ad["r"]) * 0.5
	_guard_fx = 0.25


func _act_def(id: String) -> Dictionary:
	if weapon_kind()=="whip" and id in PLAIN and id!="guard":
		var lash:Dictionary=ACTS[id].duplicate()
		var hard:=id in ["a3","h1","h2","fin"]
		lash.reach=146. if hard else 126.
		lash.arc=60. if hard else 42.
		lash.s=maxf(.16,lash.s)
		lash.m*=.92
		lash.lunge=70.
		lash.lash=true
		return lash
	var cl = combat.calling if combat != null else null
	if cl != null:
		if cl.DEF.has(id):
			return cl.act(id)
		if ACTS.has(id) and id != "guard":
			# Preserve the old bow and spell releases. Only melee moves
			# 20 ms (opener) or 50 ms (heavy) from recovery to wind-up.
			if cl.basic() != "melee" and id in ["a1", "h1", "h2"]:
				var ranged: Dictionary = ACTS[id].duplicate()
				var extra := 0.02 if id == "a1" else 0.05
				ranged.s -= extra
				ranged.r += extra
				return cl.basic_act(id, ranged)
			return cl.basic_act(id, ACTS[id])
	return ACTS[id]


# ------------------------------------------------------------------------------------------------ the buttons
## Space was pressed: dash now, or as soon as the last one allows (a short buffer keeps the press)
func want_dash() -> void:
	_off_saddle()
	_dash_buf = BUFFER
	if heavy_held:
		heavy_held = false                     # dashing drops a charging blow


## attack button. aim: a direction (the mouse, the right stick) or ZERO to aim where the hero faces
func want_attack(aim := Vector2.ZERO) -> void:
	if ride_lift > 0.0 and mounts != null:         # Claude, 2026-12-10: in the saddle the attack is a charge
		mounts.charge(aim)
		return
	_queue("attack", aim)


func want_skill(id: String, aim := Vector2.ZERO) -> void:
	_off_saddle()
	_queue("skill:" + id, aim)


## Claude, 2026-12-10: anything but the charge is done on foot
func _off_saddle() -> void:
	if ride_lift > 0.0 and mounts != null:
		mounts.dismount()


func heavy_down(aim := Vector2.ZERO) -> void:
	if _dash_t > 0.0 or _hurt_t > 0.0:
		return
	_off_saddle()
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
	if ride_lift > 0.0 and mounts != null:         # Claude, 2026-12-10: thrown from the saddle
		mounts.struck(from)
	if act != "" or _dash_t > 0.0 or heavy_held:
		return
	if combat != null and combat.calling != null and combat.calling.buffs.has("ironwill"):
		return                                     # Claude, 2026-12-10: Iron Will: nothing staggers
	_hurt_t = 0.12
	_hurt_v = (global_position - from).normalized() * 220.0


# ------------------------------------------------------------------------------------------------ every frame
func step(delta: float) -> void:
	_dt = delta
	_red_t = maxf(0.0, _red_t - delta)
	chill_t = maxf(0.0, chill_t - delta)
	_no_ember_t = maxf(0.0, _no_ember_t - delta)
	_guard_fx = maxf(0.0, _guard_fx - delta)
	if freeze_t > 0.0:                         # hit-stop: nothing moves, the pose holds
		freeze_t -= delta
		velocity = Vector2.ZERO if not (act != "" and _ad.get("rush", false)) else velocity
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
		if combat != null:
			combat.sfx("dash")
			if combat.level >= 40 and ride_lift <= 0.0:
				combat.burst(global_position, Color("ffdf80"), 12, 30.)
		if combat != null and combat.calling != null:   # Claude, 2026-12-10: a dash begun as the blow falls is a perfect dodge
			combat.calling.dash_began()
	if _buf != "" and _dash_t <= 0.0 and _can_start(_buf):
		var b := _buf
		_buf = ""
		_buf_t = 0.0
		_start(b, _buf_aim)
	_terrain()
	if heavy_held:
		heavy_t += delta * (combat.calling.heavy_rate() if combat != null and combat.calling != null else 1.0)
		max_speed *= 0.4
		_charge_glow(delta)
	if _dash_t > 0.0:
		_dash_t -= delta
		invulnerable = _dash_t > DASH_TIME * (1.0 - DASH_IFRAMES)
		velocity = _dash_dir * DASH_SPEED * (1.2 if combat != null and combat.level >= 40 and ride_lift <= 0.0 else 1.0)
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
			_dash_cd = DASH_COOLDOWN * maxf(0.6, 1.0 - 0.01 * float(combat.stats["agility"])) \
				* (combat.calling.dash_cd_mul() if combat.calling != null else 1.0)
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
	if _ad.get("rush", false) or _ad.get("inv", false) or _ad.has("leap") or act == "sunflare":
		return false
	if _ad.has("tick"):
		return true                                # a held skill may always be dashed out of
	if act_t < _s:
		return not _ad.get("fin", false)
	return act_t >= _s + float(_ad["a"])


func _can_start(b: String) -> bool:
	if heavy_held and b == "attack":
		return false
	if b == "guard" and (act == "guard" or (combat != null and combat.calling != null and not combat.calling.can_guard())):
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
		elif _finisher_at(aim):                 # Claude, 2026-12-10: a foe with its guard broken, in reach
			id = "fin"
			_combo = 0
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
				var why := "Not ready"
				if combat.calling != null:
					why = combat.calling.why_not(id)
				elif combat.cooldowns.get(id, 0.0) <= 0.0:
					why = "Sun not full" if id == "sunflare" else "No Ember"
				combat.number(global_position + Vector2(0, -78), why, Color(0.8, 0.75, 0.9), false)
			return
		combat.spend(id)
	elif b == "guard" and combat != null and combat.calling != null:
		combat.calling.guard_used()
	_begin(id, aim)


## is there a foe to finish: its guard broken, close by and in front
func _finisher_at(aim: Vector2) -> bool:
	if combat == null:
		return false
	var d := _aim_dir(aim)
	for e in combat.enemies:
		if not is_instance_valid(e) or e.dead or not e.has_method("is_broken") or not e.is_broken():
			continue
		var to: Vector2 = e.global_position - global_position
		if to.length() < 84.0 + e.radius and (to.length() < 30.0 or absf(rad_to_deg(d.angle_to(to))) < 75.0):
			_fin_aim = to.normalized()
			return true
	return false


# Codex, 2026-12-11. Draw to the outside of the silhouette. A vertical
# strike starts on the sword side, so the edge clears the face and hood.
func _swing_direction(id: String) -> float:
	var side := 1.0 if facing in [0, 3, 5] else -1.0
	return -side if id == "a2" else side


func _begin(id: String, aim: Vector2) -> void:
	act = id
	if combat != null and id != "guard":            # Claude, 2026-12-10: the blade through the air, or a skill's breath
		if id in PLAIN:
			combat.sfx("swing", 0.75 if id in ["h1", "h2", "fin"] else 1.0 + 0.08 * _combo)
		else:
			combat.sfx("cast")
	act_t = 0.0
	_ad = _act_def(id)
	_tick_t = 0.0
	_done_a = false
	_hop = 0.0
	_s = float(_ad["s"])
	if id == "h1" and heavy_t < HEAVY_MIN:
		_s += HEAVY_MIN - heavy_t               # a barely held heavy still takes its full wind-up
	_hit_once = {}
	_fired = false
	_aim = _aim_dir(aim if id != "fin" else _fin_aim)
	_lunge_k = 1.0                                  # Claude, 2026-12-11: step into the blow, but not through the foe
	if combat != null:
		for e in combat.enemies:
			if is_instance_valid(e) and not e.dead:
				var to: Vector2 = e.global_position - global_position
				var along := to.dot(_aim)
				if along > 0.0 and absf(to.cross(_aim)) < e.radius + 16.0:
					_lunge_k = minf(_lunge_k, clampf((along - e.radius - 14.0) / 30.0, 0.0, 1.0))
	facing = posmod(int(roundf(_aim.angle() / (PI / 4.0))), 8)
	velocity *= 0.25
	_carry_step = _parts.slide if _drive > 0.22 else Vector2.ZERO
	_step_from = global_position
	_enter_drive = _drive
	_enter_load = _load_back
	_enter_hip = _hip
	_enter_rot = _body_rot
	_entry_hand = _blade_hand
	_entry_angle = _blade_ang
	# Codex, 2026-12-11. A cut, a return cut, then a descending finish.
	_sweep = -_sweep
	if id in ["a1", "a2", "a3", "h1", "h2", "fin"]:
		_sweep = _swing_direction(id)
	if _ad.has("leap"):                            # Claude, 2026-12-10: where the jump comes down (never inside a wall)
		_leap_from = global_position
		var far: float = _ad["leap"]
		_leap_to = global_position
		while far > 20.0:
			if world == null or not world.is_blocked(global_position + _aim * far):
				_leap_to = global_position + _aim * far
				break
			far -= 20.0
	if _ad.get("inv", false):
		invulnerable = true
	if combat != null and combat.calling != null and not (id in PLAIN):
		combat.calling.begin(id)
	if id == "fin":
		combat.bloom(global_position + Vector2(0, -26), 36.0, Color(1.0, 0.85, 0.4), _s + 0.1)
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
	if act != "" and (act == "sunflare" or _ad.get("rush", false) or _ad.get("inv", false) or _ad.has("leap")):
		invulnerable = false
	_hop = 0.0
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
	var live := act_t >= _s and act_t < _s + a
	var cl = combat.calling if combat != null else null
	# the body: feet planted in the wind-up, a lunge on the blow, a glide to a stop after
	if _ad.get("rush", false):                   # Claude, 2026-12-10: a rush nothing can hurt (Charge, Shield Bash, Flurry, a roll)
		if live:
			invulnerable = true
			velocity = _aim * float(_ad["lunge"])
			_ghost_t -= delta
			if _ghost_t <= 0.0:
				_ghost_t = 0.03
				_ghost()
		else:
			invulnerable = false
			velocity = velocity.move_toward(Vector2.ZERO, 2600.0 * delta)
	elif _ad.has("leap"):                        # up, over, and down
		if live:
			var u := clampf((act_t - _s) / a, 0.0, 1.0)
			invulnerable = true
			global_position = _leap_from.lerp(_leap_to, u * u * (3.0 - 2.0 * u))
			_hop = sin(u * PI) * 46.0
		else:
			_hop = 0.0
			invulnerable = false
		velocity = Vector2.ZERO
	elif _ad.has("free") and live:               # a held skill: the hero may walk (slowly) while it runs
		var want := move_input.normalized() * _base_speed * float(_ad["free"]) if move_input.length() > 0.2 else Vector2.ZERO
		velocity = velocity.move_toward(want, 1800.0 * delta)
	elif act_t < _s:
		velocity = velocity.move_toward(Vector2.ZERO, 1600.0 * delta)
	elif not _fired:
		velocity = _aim * float(_ad["lunge"]) * _lunge_k
	else:
		velocity = velocity.move_toward(Vector2.ZERO, maxf(float(_ad["lunge"]), 200.0) / 0.16 * delta)
	move_and_slide()
	if act_t >= _s and not _fired:
		_fired = true
		_on_blow(center)
	var hit: Dictionary = _ad.get("hit", {})
	if live and _ad.has("tick") and cl != null:   # a held skill fires in beats; it may be re-aimed between them
		_tick_t -= delta
		if _tick_t <= 0.0:
			_tick_t += float(_ad["tick"])
			if not _ad.get("rush", false):
				var na: Vector2 = aim_now.call() if aim_now.is_valid() else Vector2.ZERO
				if na.length() > 0.1:
					_aim = na.normalized()
				elif move_input.length() > 0.2 and not _ad.has("free"):
					_aim = move_input.normalized()
				facing = posmod(int(roundf(_aim.angle() / (PI / 4.0))), 8)
			if not cl.tick(act, center, _aim):
				act_t = _s + a                       # it ran dry: straight to the recovery
	# the blow lands on everything in reach while it is live (each foe once)
	elif _fired and act_t < _s + a + delta * 0.5 and float(_ad["reach"]) > 0.0:
		var reach: float = _ad["reach"]
		var at := center
		if act == "wave":
			reach = lerpf(24.0, reach, clampf((act_t - _s) / a, 0.0, 1.0))
		elif _ad.get("rush", false):
			at = global_position + Vector2(0, -18)
		var o := {"mult": _ad["m"], "kb": _ad["kb"], "stop": _ad["stop"],
			"once": _hit_once, "poise": POISE.get(act, 8.0), "crit": CRIT_PLUS.get(act, 0.0), "skill": not (act in PLAIN),
			"shake": 0.6 if act == "sunflare" else (0.25 if _ad.get("fin", false) else 0.1), "id": act}
		for k in hit:
			o[k] = hit[k]
		var n: int = combat.hit_arc(at, _aim, reach, float(_ad["arc"]), o)
		if act == "fin" and n > 0 and not _done_a:  # the finisher lands: a breath of slow time, a little health back
			_done_a = true
			combat.number(global_position + Vector2(0, -90), "FINISHER", Color(1.0, 0.85, 0.4), true)
			combat.heal(combat.hp_max * 0.06)
			combat._world_stop(0.14)
			combat.ring(center + _aim * 40.0, 70.0, Color(1.0, 0.85, 0.4), 0.4, 7.0, 0.2)
	if act_t >= _s + a and not _done_a and act != "fin":
		_done_a = true
		if cl != null and not (act in PLAIN):
			cl.landed(act, center, _aim)
	if act_t >= _s + a + r:
		_end_act()


## what each blow looks like the moment it lands
func _on_blow(center: Vector2) -> void:
	var reach: float = _ad["reach"]
	if combat != null and act in PLAIN and act != "guard":          # Claude, 2026-12-11: the view is thrown a little with the blow
		combat.nudge(_aim * (1.5 if act in ["a1", "a2"] else 3.5))
	if _ad.get("lash",false):
		combat.sparks(center+_aim*reach,_aim,Color("ffb04e"),7,1.0)
		combat.sfx("swing",1.28)
		return
	if _ad.get("shot", false) and combat.calling != null:   # Claude, 2026-12-10: a staff's ember, a bow's arrow
		combat.calling.basic_shot(act, center, _aim)
		return
	match act:
		"fin":
			combat.slash(center, _aim, reach * 0.3, reach + 10.0, 150.0, Color(1.0, 0.85, 0.4, 0.95), 0.3, _sweep)
			combat.slash(center, _aim, reach * 0.5, reach + 2.0, 110.0, Color(1.0, 1.0, 0.85, 0.9), 0.22, -_sweep)
			combat.streaks(center, _aim, reach, Color(1.0, 0.85, 0.4), 8)
		"guard":
			combat.ring(center + _aim * 14.0, 22.0, Color(0.9, 0.92, 1.0), 0.2, 3.0, 0.4)
		"a3":
			combat.sparks(center + _aim * reach * 0.8, _aim, Color(1.0, 0.85, 0.5), 8, 1.1)
		"da":
			combat.slash(center + _aim * 10.0, _aim, reach * 0.3, reach, 80.0, Color(0.75, 0.92, 1.0, 0.95), 0.2, _sweep)
		"h1":
			# Codex, 2026-12-11. Light the far half of the edge, clear of both wrists.
			combat.bloom(center + _aim * 47.0, 28.0, Color(1.0, 0.6, 0.25, 0.45), 0.16)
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
			if combat.calling == null:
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
	if combat.calling != null and not (act in PLAIN):       # Claude, 2026-12-10: what the skill itself does
		combat.calling.fire(act, center, _aim)


func _charge_glow(delta: float) -> void:
	_charge_fx -= delta
	# Codex, 2026-12-11. Keep embers off the wrists and belt. The old
	# emitter generated glove-sized highlights on both sides of the torso.
	var before := heavy_t - delta
	var tip: Vector2 = _blade.to_global(Vector2(_blade.reach - 2, 0))
	if before < HEAVY_MIN and heavy_t >= HEAVY_MIN:
		combat.bloom(tip, 20.0, Color(1.0, 0.75, 0.4), 0.2)
	if before < HEAVY_T2 and heavy_t >= HEAVY_T2:
		combat.bloom(tip, 32.0, Color(1.0, 0.55, 0.2), 0.3)
		combat.sparks(tip, Vector2.UP, Color(1.0, 0.7, 0.3), 9, 0.7)
	if heavy_t >= 0.15 and _charge_fx <= 0.0:
		_charge_fx = 0.14
		combat.sparks(tip, Vector2.UP,
			Color(1.0, 0.75, 0.35) if heavy_t < HEAVY_T2 else Color(1.0, 0.5, 0.2), 2, 0.35)


func _terrain() -> void:
	max_speed = _base_speed * mount_mul            # Claude, 2026-12-10: a mount's pace (1 on foot)
	run_mult = 1.12 if ride_lift > 0.0 else 1.45    # in the saddle Shift is a gallop, a little quicker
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
	if sure_foot:
		max_speed = maxf(max_speed, _base_speed * mount_mul)
	if chill_t > 0.0:
		max_speed *= 0.8
	if combat != null and combat.calling != null and ride_lift <= 0.0:
		max_speed *= combat.calling.move_mul(world.on_road(p))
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


# World-space segment from the chest to the moving grip. A creature
# passing in front can expose just this region of the attacking hero.
func swing_segment() -> Vector4:
	if _cut < 0 and not heavy_held:
		return Vector4.ZERO
	var chest := visual.to_global(_body_tf(Vector2(0,-30)))
	var grip: Vector2 = _blade.global_position
	return Vector4(chest.x, chest.y, grip.x, grip.y)


# A strike has separate clocks for the step, shoulder and cutting edge.
# The lead foot gets there first. The cape and the weight of the upper
# body keep travelling for a beat after the wrist starts coming down.
func _swing_body(view: String, prep: float, live: float, recovery: float) -> Vector4:
	var heavy := _cut == 3
	var down := _cut >= 2
	var side := view == "hero_side"
	var axis := _aim * Vector2(1.0, 0.43)
	var chain := _enter_drive > 0.22
	var loaded := heavy and act != "fin" and heavy_t >= HEAVY_MIN
	var coil := 0.0 if loaded else (0.23 if chain else 0.29)
	var shift := smoothstep(coil * 0.5, 0.94, prep)
	var plant := smoothstep(coil * 0.45, 0.86, prep)
	var take := 1.0 if loaded else smoothstep(0.0, maxf(coil, 0.26), prep)
	var relax := smoothstep(0.02, 0.98, recovery)
	var unload := 1.0 - relax
	var through := smoothstep(0.0, 0.84, live)
	var swing := smoothstep(coil, 1.0, prep)
	var lower := 3.0 if down else 1.4
	var pull := -1.0 if chain else (3.0 if heavy else 1.6)
	var lean := 0.19 if down else (0.085 if _cut == 1 else 0.135)
	var twist := _aim.x if side else _sweep * 0.72
	var wind := -axis * pull + Vector2(0, lower)
	var land := axis * (5.0 if down else 3.5) + Vector2(0, 0.5 if down else 0.0)
	var follow := axis * (1.8 if heavy else 0.8) + Vector2(0, [1.5,-1.0,2.2,3.0][_cut])
	if not side:
		# Across the screen the turn reads as a lateral weight transfer.
		# The torso turns under the hood while the eyes stay on target.
		wind.x -= 2.0 * _sweep
		land.x += 1.0 * _sweep
		follow.x += 1.0 * _sweep
	var origin := _enter_hip + Vector2(0,14)
	if loaded:
		wind = origin
	var travel := origin.lerp(wind, take).lerp(land, shift) + follow * through
	var start_angle := _enter_rot if loaded else -twist * (0.06 if not down else 0.105)
	var rotation_at_hit := lerpf(lerpf(_enter_rot, start_angle, take), twist * lean, swing)
	var pitch := rotation_at_hit + twist * float([0.045,-0.06,0.055,0.075][_cut]) * through
	_load_back = lerpf(_enter_load, 1.0, take) * (1.0 - shift)
	_travel = through
	_settle = relax
	_drive = lerpf(_enter_drive, 1.0, plant) * (1.0 - smoothstep(0.16, 0.96, recovery))
	# Keep the lead boot under load across a queued return cut.
	var heel := sin(PI * plant) * (0.08 if chain else 0.92) + sin(PI * relax) * 0.45
	_parts.slide = ((global_position - _step_from).limit_length(6.0) + _carry_step * (1.0 - plant)) * _drive
	var lag := (shift - through * 0.68) * unload - 0.48 * sin(PI * relax)
	_parts.brace = 1.0 + (0.42 if heavy else (0.23 if down else 0.0)) * _drive
	_body_rot = pitch * unload
	return Vector4(travel.x * unload, travel.y * unload, heel, lag)


# Interpolate grip and edge separately. In particular, don't stop the
# wrist on the contact pose or return to idle between queued attacks.
func _swing_blade(view: String, mx: float, prep: float, live: float, recovery: float, ready: Vector2, rest: float) -> Vector3:
	var poses: Array = Parts.CUTS[view][_cut]
	var start: Vector3 = poses[0]
	var lead: Vector3 = poses[1]
	var contact: Vector3 = poses[2]
	var carry: Vector3 = poses[3]
	var aa := _aim.angle()
	var begin := Vector3(_entry_hand.x * mx, _entry_hand.y, rad_to_deg(angle_difference(aa, _entry_angle)) * mx)
	var release := 0.42 if _cut == 0 else 0.32
	if _cut == 3 and act != "fin" and heavy_t >= HEAVY_MIN:
		release = 0.0
		start = begin
	if absf(_aim.x) > 0.2 and view != "hero_side":
		contact.x = _aim.x * mx * 16.0
		contact.y = -24.0 + _aim.y * 14.0
	var p: Vector3
	if prep < release:
		p = begin.lerp(start, smoothstep(0.0, release, prep))
	else:
		# A quadratic path rounds the corner at the elbow-leading key.
		var u := (prep - release) / (1.0 - release)
		var pull := u * (0.72 + 0.28 * u)
		p = start.lerp(lead, pull).lerp(lead.lerp(contact, pull), pull)
		var follow: float = 1.0 - pow(1.0 - live, 2.0)
		p = p.lerp(carry, follow)
	var grip := Vector2(p.x * mx, p.y)
	var edge := aa + deg_to_rad(p.z * mx)
	var home := smoothstep(0.18, 0.98, recovery)
	grip = grip.lerp(ready, home)
	edge = lerp_angle(edge, rest, smoothstep(0.25, 0.985, recovery))
	return Vector3(grip.x, grip.y, edge)


# Keep the equipped item and all of its bonuses. Only the hand pose and
# the held art change. Nearby pursuers prompt a draw before the first hit.
func _combat_ready() -> bool:
	if ride_lift > 0.0:
		_armed_t = 0.0
		_look_t = 0.0
		return false
	if act != "" or heavy_held or _red_t > 0.0:
		_armed_t = 2.0
	elif combat != null and combat.in_fight():
		_armed_t = maxf(_armed_t - _dt,0.2)
	else:
		_armed_t = maxf(0.0,_armed_t - _dt)
		_look_t -= _dt
		if combat != null and _look_t <= 0.0 and _armed_t <= 0.4:
			_look_t = 0.10
			for e in combat.enemies:
				if not is_instance_valid(e) or e.dead or e.get("foe") != null:
					continue
				var reach := 228.0 if e.get("kind") == "hoarwing" else 150.0
				if e.state in ["chase","tell","attack","fight","act","roar"] and global_position.distance_squared_to(e.global_position) < reach * reach:
					_armed_t = 1.0
					break
	return _armed_t > 0.0


func _show() -> void:
	if _blade == null:
		return
	if heavy_held and act == "" and _heavy_aim.length() > 0.1:
		facing = posmod(roundi(_heavy_aim.angle() / (PI / 4.0)), 8)
	var k := _pick()
	_mirror_view = facing in [3,4,5]
	_parts.seated = ride_lift > 0.0
	_parts.in_saddle = _parts.seated and mounts != null and mounts.rider_pose(_dt)
	if _parts.in_saddle:
		k = "hero_side"
		_mirror_view = mounts._left
	_shadow.scale = mounts.shadow_scale() if _parts.in_saddle else Vector2.ONE
	_blade.visible = _combat_ready()
	_parts.walking = moving and _dash_t <= 0.0 and act == "" and _hurt_t <= 0.0 and not _parts.seated
	_parts.stride_phase = phase
	_cut = -1 if _ad.get("shot",false) else CUT_INDEX.get(act, -1)
	_parts.brace = 1.0
	_parts.slide = Vector2.ZERO
	var squash := 1.0
	var off := Vector2.ZERO
	var rot := 0.0
	_load_back = 0.0
	_drive = 0.0
	_travel = 0.0
	_settle = 0.0
	var lift := 0.0
	var drag := 0.0
	var axis := _aim
	if _dash_t > 0.0:                              # Claude, 2026-12-11: low and long, leaning into the run
		var du := 1.0 - clampf(_dash_t / DASH_TIME, 0.0, 1.0)
		squash = lerpf(0.86, 0.96, du)
		rot = clampf(_dash_dir.x, -1.0, 1.0) * deg_to_rad(13.0) * (1.0 - du * 0.5)
		off = _dash_dir * 3.0
	if act != "":
		var bp: Array = BODY.get(act, BODY_DEFAULT)
		var a: float = _ad["a"]
		# Codex, 2026-12-11. Anticipate before the damage tick so hit-stop
		# catches an extended arm and a planted foot, never a wind-up.
		var prep := clampf(act_t / maxf(_s, 0.001), 0.0, 1.0)
		var live := clampf((act_t - _s) / maxf(a, 0.001), 0.0, 1.0)
		var recovery := clampf((act_t - _s - a) / maxf(float(_ad["r"]), 0.001), 0.0, 1.0)
		if _cut >= 0:
			var pose := _swing_body(k, prep, live, recovery)
			off = Vector2(pose.x,pose.y)
			rot = _body_rot
			lift = pose.z
			drag = pose.w
		else:
			var weight := 0.0 if act == "guard" else 1.0
			var advance := smoothstep(0.48, 1.0, prep)
			_travel = smoothstep(0.06, 1.0, live)
			_settle = smoothstep(0.12, 0.96, recovery)
			_load_back = smoothstep(0.0, 0.50, prep) * (1.0 - advance)
			if act in ["h1", "h2"]:
				_load_back = 1.0 - advance
			_drive = advance * (1.0 - _settle) * weight
			lift = (sin(PI * prep) + 0.6 * sin(PI * _settle)) * weight
			drag = _drive * (1.0 - _travel) - 0.6 * sin(PI * _settle)
			var push := _drive * (1.0 + 0.12 * sin(PI * live))
			var sideways := _aim.x if k == "hero_side" else _sweep * 0.45
			var turn := deg_to_rad(minf(float(bp[2]), 18.0)) * sideways
			rot = turn * (push - 0.7 * _load_back - 0.22 * sin(PI * recovery))
			off = _aim * (float(bp[1]) * push - float(bp[0]) * _load_back) * Vector2(0.4, 0.25)
			squash = 1.0 + (float(bp[3]) - 1.0) * _load_back + (float(bp[4]) - 1.0) * push * 0.35
			if act == "guard":
				squash = 0.94
	elif heavy_held:
		axis = _heavy_aim.normalized() if _heavy_aim.length() > 0.1 else _facing_vec()
		_load_back = smoothstep(0.0, 0.22, heavy_t)
		squash = 1.0 - 0.12 * _load_back
		off = -axis * 4.0 * _load_back
		rot = -(axis.x if k == "hero_side" else 0.42) * deg_to_rad(6.0) * _load_back
		_parts.brace = 1.0 + 0.35 * _load_back
	if _hurt_t > 0.0:                              # Claude, 2026-12-11: struck: thrown back, bent over, then up again
		var hu := clampf(_hurt_t / 0.12, 0.0, 1.0)
		var hd := _hurt_v.normalized() if _hurt_v.length() > 1.0 else Vector2.ZERO
		off += hd * 5.0 * hu + Vector2(randf_range(-1.5, 1.5), 0)
		squash = minf(squash, lerpf(1.0, 0.88, hu))
		rot += signf(hd.x) * deg_to_rad(9.0) * hu
	off.y -= _hop                                  # Claude, 2026-12-10: a leap
	if ride_lift > 0.0:
		off.y -= ride_lift + ride_bob
	_body_rot = rot if (act != "" or _hurt_t > 0.0 or heavy_held or _dash_t > 0.0) else (deg_to_rad(_lean * 3.0) if moving and ride_lift <= 0.0 else 0.0)
	if _parts.in_saddle:
		_body_rot = (-1.0 if _mirror_view else 1.0) * mounts.rider_lean()
	if _red_t > 0.0:
		_parts.modulate = Color(1.7, 0.55, 0.5, 1.0)
	elif invulnerable:
		_parts.modulate = Color(1.25, 1.25, 1.35, 1.0)
	elif chill_t > 0.0:
		_parts.modulate = Color(0.8, 0.92, 1.25, 1.0)
	elif heavy_held:
		var g2 := clampf(heavy_t / HEAVY_T2, 0.0, 1.0)
		_parts.modulate = Color(1.0 + 0.45 * g2, 1.0 + 0.2 * g2, 1.0, 1.0)
	else:
		_parts.modulate = Color.WHITE
	# The same body is used on every tick. No sprite swap at the seam
	# between the end of a swing and the first step of a walk.
	if _parts.walking:
		off.y += 1.3 * absf(sin(phase * TAU))
		drag += 0.15 * sin(phase * TAU)
		axis = _facing_vec()
	_hip = (off + Vector2(0, -14 + (1.0 - squash) * 22)).round()
	var lead := signf(axis.x) if k == "hero_side" else -_sweep
	if k != "hero_side" and (_cut >= 0 or heavy_held):
		# The return cut reverses the edge, not the planted foot.
		lead = -1.0 if k == "hero_up" else 1.0
		if _mirror_view:
			lead = -lead
	_parts.pose(k, _mirror_view, _hip, _body_rot, axis, _load_back, _drive, lift, drag, _hop, lead)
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
	var keys: Array = Parts.KEYS[view]
	var mx := -1.0 if _mirror_view else 1.0
	var mirror := Vector2(mx, 1)
	var ready_hand: Vector2 = keys[0] * mirror
	# Reserve clearance for the walk bob and the head of a long weapon.
	var clearance := asin(clampf((-ready_hand.y-6.0)/maxf(_blade.reach,1.0),0.0,1.0))
	var pitch := minf(0.62 if view == "hero_side" else 0.92,clearance)
	var rest_angle := PI - pitch if view=="hero_down" else pitch
	if mx < 0.0:
		rest_angle = PI - rest_angle
	if act != "":
		var a: float = _ad["a"]
		var half := deg_to_rad(minf(float(_ad["arc"]), 360.0)) * 0.5
		var us := clampf(act_t / maxf(_s, 0.001), 0.0, 1.0)
		var ua := clampf((act_t - _s) / maxf(a, 0.001), 0.0, 1.0)
		var ur := clampf((act_t - _s - a) / maxf(float(_ad["r"]), 0.001), 0.0, 1.0)
		var pose: String = _ad.get("pose", act)
		var scol: Color = FIRE
		if combat != null and combat.calling != null and combat.calling.DEF.has(act):
			scol = combat.calling.DEF[act]["ic"][1]
		if _ad.get("shot", false):
			pose = "cast"
			scol = Color(1.0, 0.9, 0.7)
		match pose:
			"da", "charge", "thrust":                # a thrust
				ang = aa
				hand = c + _aim * (-5.0 * us if act_t < _s else lerpf(12.0, 16.0, ua) * (1.0 - 0.5 * ur))
				if act != "da":
					flare_col = Color(0.7, 0.9, 1.0) if act == "charge" else scol
					flare = 0.9 * (1.0 - ur)
			"guard":                                 # held across the body
				ang = aa + PI * 0.5 * _sweep
				hand = c + _aim * 9.0
				flare_col = Color(0.9, 0.95, 1.0)
				flare = 0.5 + 2.0 * _guard_fx
			"spin":                                  # whirling
				ang = act_t * 24.0
				hand = c + Vector2.from_angle(ang) * 8.0
				flare_col = scol
				flare = 0.5
			"cast":
				ang = aa
				hand = c + _aim * (4.0 + 6.0 * us - 3.0 * ur)
				flare_col = scol
				flare = us * (1.0 - ur)
			"plant":
				if act_t < _s:
					ang = -PI * 0.5 + 0.15 * sin(act_t * 40.0)
					hand = c + Vector2(0, -8.0 - 6.0 * us)
				else:
					ang = PI * 0.5
					hand = c + Vector2(6.0 * (1.0 if _aim.x >= 0.0 else -1.0), 2.0)
				flare_col = scol
				flare = maxf(us, 1.0 - ur)
			"raise":
				ang = -PI * 0.5 + (0.1 * sin(act_t * 46.0) if act_t < _s else 0.0)
				hand = c + Vector2(0, -10.0 - 8.0 * us)
				flare_col = scol
				flare = 0.4 + us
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
			_:
				if _cut >= 0:
					var p := _swing_blade(view, mx, us, ua, ur, ready_hand, rest_angle)
					hand = Vector2(p.x,p.y)
					ang = p.z
				else:
					var back: Vector2 = keys[1] * mirror
					var cut: Vector2 = keys[2] * mirror
					var follow: Vector2 = keys[3] * mirror
					var wide := minf(half + 0.28, 1.65)
					var drawn := aa - _sweep * wide
					var impact := aa - _sweep * 0.08
					var finish := aa + _sweep * minf(half + 0.16, 1.08)
					if view == "hero_down":
						impact = aa + mx * 0.30
					elif view == "hero_up":
						impact = aa + mx * 0.36
						finish = aa + mx * -0.38
					if absf(_aim.x) > 0.2 and view != "hero_side":
						cut = c + _aim * 16.0
					if act_t < _s:
						var draw_u := smoothstep(0.0, 0.48, us)
						var release := smoothstep(0.48, 1.0, us)
						hand = _entry_hand.lerp(back, draw_u).lerp(cut, release)
						ang = lerp_angle(lerp_angle(_entry_angle, drawn, draw_u), impact, release)
					else:
						hand = cut.lerp(follow, _travel).lerp(ready_hand, _settle)
						ang = lerp_angle(lerp_angle(impact, finish, _travel), rest_angle, _settle)
				if act in ["h1", "h2", "a3", "fin"]:
					flare_col = Color(1.0, 0.7, 0.35)
					flare = (0.8 if act != "a3" else 0.45) * (1.0 - ur)
	elif heavy_held:                                 # a charging blow: drawn back over the shoulder, glowing
		var g := clampf(heavy_t / HEAVY_T2, 0.0, 1.0)
		var av := _heavy_aim if _heavy_aim.length() > 0.1 else _facing_vec()
		var coil: Vector3 = Parts.CUTS[view][3][0]
		ang = av.angle() + deg_to_rad(coil.z * mx)
		hand = Vector2(coil.x * mx, coil.y + sin(heavy_t * 7.0) * 0.55)
		flare_col = Color(1.0, 0.75, 0.4) if g < 1.0 else Color(1.0, 0.5, 0.2)
		flare = 0.25 + 0.9 * g if heavy_t >= 0.12 else 0.0
		snap = false
	elif _dash_t > 0.0:                              # trailing behind the dash
		ang = (-_dash_dir).angle() + 0.5 * (1.0 if _dash_dir.x >= 0.0 else -1.0)
		hand = c + Vector2(4.0 * mx, 4.0) if view == "hero_side" else ready_hand + Vector2(0,-2)
	else:                                            # at rest, in the hand
		snap = false
		hand = ready_hand
		ang = rest_angle
		if moving:
			ang += sin(phase * TAU) * minf(0.14,2.2/maxf(_blade.reach,1.0))
			hand.y += 1.0 if (anim_frame == 0 or anim_frame == 2) else 0.0
	if not _blade.visible:
		# Empty hands oppose the legs on foot and hold the reins in the saddle.
		var stride_arm := sin(phase * TAU) if _parts.walking else 0.0
		if _parts.seated:
			hand = Vector2(12 * mx,-22) if view == "hero_side" else Vector2(7 * mx,-23)
		elif view == "hero_side":
			hand = Vector2((4.0 - 5.0 * stride_arm) * mx,-18.0 - 2.0 * absf(stride_arm))
		else:
			hand = Vector2(13.0 if view == "hero_up" else -12.0,-19.0 + 2.0 * stride_arm) * mirror
		ang = rest_angle
		snap = false
	elif _armed_t < 0.18 and act == "" and not heavy_held:
		hand = hand.lerp(Vector2(mx * (6 if view != "hero_down" else -6),-18), 1.0 - _armed_t / 0.18)
	if snap:
		_blade_ang = ang
		_blade_hand = hand
	else:                                            # ease into the resting hold (no pop when a blow ends)
		var k := 1.0 - exp(-20.0 * _dt)
		_blade_ang = lerp_angle(_blade_ang, ang, k)
		_blade_hand = _blade_hand.lerp(hand, k)
	var tipy := sin(_blade_ang)
	var behind := tipy < -0.3 or (act == "" and not heavy_held and _dash_t <= 0.0 and view == "hero_up")
	if view == "hero_up" and (act != "" or heavy_held):
		behind = true
	# Keep even the first frame after a turn on the sword side of
	# the rib cage. A full spin deliberately crosses the body.
	if view == "hero_side" and act != "spin" and _blade.visible:
		_blade_hand.x = mx * maxf(4.0, _blade_hand.x * mx)
	var hb := _body_tf(_blade_hand).round()
	if view == "hero_side" and _cut >= 0:
		# The blade turns out along the floor at the end of a cut.
		# Limit by the equipped blade length, with a soft last few degrees.
		var angle := atan2(sin(_blade_ang), mx * cos(_blade_ang))
		var floor_angle := asin(clampf((1.0 - hb.y) / _blade.reach,0.0,1.0))
		if angle > floor_angle - 0.14 and angle < PI * 0.5:
			var bend := (angle - floor_angle + 0.14) / 0.14
			angle = floor_angle - 0.14 * exp(-bend)
			_blade_ang = angle if mx > 0.0 else PI - angle
	# When the carry turns through the camera, project its length toward
	# the viewer. Keep the pivot at the glove and full reach for all blows.
	var projected := 1.0
	if _blade.visible and act=="" and not heavy_held and _dash_t<=0.0 and tipy>0.01:
		projected=clampf((-hb.y-2.0)/(tipy*_blade.reach),0.1,1.0)
	_blade.scale.x=projected
	_blade.pose(hb, _blade_ang, behind)
	var trace := _cut >= 0 and act_t >= _s * (0.0 if _cut == 3 else 0.40)
	if trace:
		trace = act_t <= _s + float(_ad["a"]) + 0.09
	if _blade.kind=="whip":
		_blade.coil=0.
		_blade.direction=_aim
		_blade.turn=_sweep
		if act!="" and _ad.get("lash",false):
			_blade.length_px=_ad.reach
			# Keep the snap extended throughout contact, including a hit-stop frame.
			var wind:=clampf(act_t/maxf(.01,_s),0.,1.)
			var live_part:=clampf((act_t-_s)/maxf(.01,_ad.a),0.,1.)
			var recoil:=clampf((act_t-_s-_ad.a)/maxf(.01,_ad.r),0.,1.)
			_blade.coil=3.*wind+.26*live_part+2.74*recoil
		_blade.queue_redraw()
	_blade.trace_edge(act_t, trace and _blade.kind!="whip", _cut >= 2)
	_blade.flare(flare_col, flare)
	_blade.modulate = _parts.modulate
	_pose_arms(view, hb)


# Codex, 2026-12-11. Arms and weapon inherit exactly the same hip transform.
func _body_tf(p: Vector2) -> Vector2:
	return _hip + (p + Vector2(0, 14)).rotated(_body_rot)


## Claude, 2026-12-11: the arms. The sword hand IS the grip the blade was posed at; its shoulder is on the body, so the
## arm reaches out to it through the whole swing. The free hand guards the chest in profile,
## balances the strike from the front and back, and closes on the weapon for the two-handed ones (glaive, warpick, staff) and for
## heavy blows and finishers (a hand behind the grip on the hilt).
func _pose_arms(view: String, hb: Vector2) -> void:
	if _arm == null:
		return
	var side_view := view == "hero_side"
	var d := 1.0                                     # which side the sword hand is on
	if side_view:
		d = -1.0 if _mirror_view else 1.0
	else:
		d = 1.0 if _mirror_view else -1.0
		if view == "hero_up":
			d = -d
	# Codex, 2026-12-11. Counterbalance outside the cloak. Lock the
	# second glove to the pommel until the heavy blow recovers.
	var shoulder_x := 11.0 if view == "hero_up" else 8.0
	var sh_main := Vector2(d * 2.5, -30.0) if side_view else Vector2(d * shoulder_x, -30.0)
	if _cut >= 0:
		# Roll the shoulder socket through the swing before the elbow opens.
		sh_main.x += d * (2.0 * _drive - 1.0 * _load_back) * (1.0 if side_view else 0.35)
		sh_main.y += _travel * (1.5 if _cut != 1 else -1.5) * (1.0 - _settle)
	var sh_free := Vector2(d * 1.0, -29.0) if side_view else Vector2(-d * shoulder_x, -30.0)
	var two: bool = _blade.visible and _blade.kind in ["glaive", "warpick", "staff"]
	var hv := heavy_held or act in ["h1", "h2", "fin"]
	var want := 1.0 if (two or hv) else 0.0
	_grip2 = move_toward(_grip2, want, _dt * 10.0)
	if hv and act != "" and act_t >= _s:
		_grip2 = 1.0
	var dir := Vector2.from_angle(_blade_ang)
	var profile := Vector2(d, 1)
	var rest := Parts.SIDE_GUARD[0] * profile if side_view else Vector2(-d * 13.0, -21.0)
	if _parts.walking:
		rest.x += d * 3.0 * sin(phase * TAU)
		rest.y -= absf(sin(phase * TAU))
	if _parts.seated:
		rest = Vector2(10.0 * d,-23) if side_view else Vector2(-7.0 * d,-23)
	var brace := Parts.SIDE_GUARD[1] * profile if side_view else Vector2(-d * 9.0, -25.0)
	var extend := Parts.SIDE_GUARD[2] * profile if side_view else Vector2(-d * 19.0, -28.0)
	if view == "hero_up":
		rest.x = -d * 14.0
		brace.x = -d * 15.0
	if not side_view and _cut >= 0:
		# Counter-rotate the far elbow, then fold back toward the belt.
		# A raised hand fixed at full reach makes a rigid T silhouette.
		var outwards := Vector2(-d * 17.0, -26.0)
		var tucked := Vector2(-d * (14.0 if view == "hero_up" else 11.0), -22.0)
		extend = outwards.lerp(tucked, _travel) if _cut == 1 else tucked.lerp(outwards, _travel)
	var free := _body_tf(rest.lerp(brace, _load_back).lerp(extend, _drive))
	var on_weapon: Vector2 = hb + dir * (8.0 if two else -5.0) * _blade.scale.x
	var free_sh := _body_tf(sh_free)
	# Don't drag a glove across the cape on a change of facing.
	if not _hand2_on or _hand2.distance_to(free) > 32 or (side_view and (_hand2.x - _hip.x) * d < 0.0):
		_hand2 = free
		_hand2_on = true
	_hand2 = _hand2.lerp(free, 1.0 - exp(-32.0 * _dt))
	_hand2 = free_sh + (_hand2 - free_sh).limit_length(14.0)
	var support := _hand2.lerp(on_weapon, _grip2) if _blade.visible else _hand2
	# The far shoulder rolls forward on a two-hand grip, but its
	# elbow stays below the sword arm instead of crossing the cloak.
	if side_view:
		free_sh += Vector2(d * 2.0, 1.5) * _grip2
	else:
		free_sh += (support - free_sh).limit_length(5.0) * _grip2
	for ar in [_arm, _arm2]:
		ar.modulate = _parts.modulate
	_arm2.open = _grip2 < 0.5 and _drive > 0.3
	_arm2.modulate *= Color(0.77, 0.82, 0.87) if side_view else Color.WHITE
	_arm.reach(_body_tf(sh_main), hb, d)
	_arm2.reach(free_sh, support, -d)
	# Keep palms above the grip even when the edge passes behind the hood.
	var p: Node = _arm.get_parent()
	if p == null:
		return
	if _arm.get_index() != p.get_child_count() - 1:
		p.move_child(_arm, p.get_child_count() - 1)
	if side_view and _grip2 < 0.5:
		# The torso occludes the far sleeve and glove during a cut.
		if _arm2.get_index() > _parts.get_index():
			p.move_child(_arm2, _parts.get_index())
	elif _arm2.get_index() != p.get_child_count() - 2:
		p.move_child(_arm2, p.get_child_count() - 2)


# Codex, 2026-12-11. A short slipstream instead of duplicate bodies.
func _ghost() -> void:
	if get_parent() == null or velocity.length_squared() < 1.0:
		return
	var trail := Line2D.new()
	trail.width = 1.5
	trail.points = PackedVector2Array([Vector2.ZERO, -velocity.normalized() * 15.0])
	trail.default_color = Color(0.6, 0.87, 1.0, 0.48)
	trail.z_index = -1
	get_parent().add_child(trail)
	trail.global_position = global_position + Vector2(0, -17)
	var fade := trail.create_tween()
	fade.tween_property(trail, "modulate:a", 0.0, 0.14)
	fade.tween_callback(trail.queue_free)
