extends Node2D
## Claude, 2026-12-06: Emberdeep's combat on the open world, built on the numbers from the research
## (reports/Emberdeep open world and combat.md, "Combat feel comes from fast starts, short buffers, cancellable
## recoveries and scaled hit-stop"):
##   * every hit fires one bundle on its contact frame: hit-stop (attacker and victim freeze, 3-12 frames), a white
##     flash, sparks, a damage number, knockback that eases out, and screen shake by the trauma model (shake = trauma²)
##   * when the hero is hurt the whole game stops for a moment, so nothing else closes in
##   * attack tokens: at most 2 enemies swing and 2 shoot at the hero at once
##   * Ember is built by landing hits and spent on skills; the Sun meter fills by hits and kills for the ultimate
##   * effects are additive and sit above the darkness, so a fight lights up the night
## Hero skills keep the browser game's names: Cleave, Charge, Firebolt, Flame Wave; the ultimate is Sunflare.

signal hero_fell
signal leveled(level)
signal killed(e)                      # Claude, 2026-12-07: for loot and bounties

const FX_Z := 44
const TOKENS := {"melee": 2, "ranged": 2}
## skill: [Ember cost, cooldown s, name, key]
const SKILLS := {"cleave": [30.0, 3.5, "Cleave", "Q"], "charge": [25.0, 4.5, "Charge", "E"],
	"firebolt": [18.0, 0.9, "Firebolt", "R"], "wave": [40.0, 6.0, "Flame Wave", "F"], "sunflare": [0.0, 45.0, "Sunflare", "C"]}
const SKILL_ORDER := ["cleave", "charge", "firebolt", "wave", "sunflare"]
## Claude, 2026-12-07: stat points. Every level brings POINTS_PER_LEVEL to spend (P, or Stats on a phone):
const POINTS_PER_LEVEL := 3
# The Spiral Stair is level 58 with a level 60 lord. Older heroes keep their builds.
const LEVEL_CAP := 60
func at_cap()->bool:
	return level>=LEVEL_CAP

func xp_progress()->float:
	return 1.0 if at_cap() else clampf(float(xp)/xp_need(),0.,1.)
const STATS := ["might", "vigor", "agility", "spirit", "pack"]
const STAT_INFO := {
	"might": ["Might", "+3% damage, +2% critical damage"],
	"vigor": ["Vigor", "+9 health, mend faster"],
	"agility": ["Agility", "+0.6% critical chance, quicker dash"],
	"spirit": ["Spirit", "+3% Ember, +2% skill damage, -1% cooldowns"],
	"pack": ["Pack", "+10 carry weight (the bag holds more)"],     # Claude, 2026-12-09: Sir's weight limit
}
const CRIT_BASE := 0.05
const CRITX_BASE := 1.6

var hero
var cam: Camera2D
var enemies: Array = []
var tokens := {"melee": [], "ranged": []}
var hp := 100.0
var hp_max := 100.0
var ember := 40.0
var sun := 0.0
var level := 1
var xp := 0
var kills := 0
var hits := 0
var hurt_taken := 0.0
var cooldowns := {}
var trauma := 0.0
var kick := Vector2.ZERO               # Claude, 2026-12-11: the view thrown along a blow
var last_fight := -99.0               # seconds (game clock) when the hero last hit or was hit
var _add: CanvasItemMaterial
var _dot: Texture2D
var _px: Texture2D
var _glow: Texture2D
var _iframes := 0.0
var oil_pressure:=1.
var gloam_pressure := 1.0
var _mercy_cd := 0.0
var dawn_time := 0.0
var _clock := 0.0
var _flash_layer: ColorRect
var ice: Array = []                   # frost on the ground (a dragon's breath): [pos, radius, seconds left]
var _ice_layer: Node2D
var honed_t := 0.0                    # Claude, 2026-12-06: a smith's honing (+25% damage), seconds left
var ward_t := 0.0                     # a chapel's blessing (a fifth less harm), seconds left
var blade_mult := 1.0                 # Claude, 2026-12-07: the smith's better blades
var harm_mult := 1.0                  # and better armour
var soc_xp := 1.0                     # Claude, 2026-12-07: guilds, meals, a night's rest (society.gd)
var soc_dmg := 0.0
var soc_harm := 1.0
var soc_crit := 0.0
var stats := {"might": 0, "vigor": 0, "agility": 0, "spirit": 0, "pack": 0}
var points := 0                       # stat points not spent yet
var xp_mult := 1.0                    # Claude, 2026-12-07: the Watchtower on your land (base.gd)
var home_dmg := 0.0                   # Claude, 2026-12-07: the Hall of Trophies (base.gd)
var on_blow: Callable                 # Claude, 2026-12-07: the hero's blows strike trees and rocks too (build.gd)
var gear := {"dmg": 0.0, "crit": 0.0, "critx": 0.0, "ember": 0.0, "harm": 0.0, "gold": 0.0}   # what the hero wears (loot.gd)
var crits := 0
var calling                           # Claude, 2026-12-10: the hero's calling and its skills (calling.gd)
var joint                             # Claude, 2026-12-10: joint moves with companions (joint.gd)
var snd                               # Claude, 2026-12-10: the sounds (sfx.gd); F2 turns them off and on
## Claude, 2026-12-10: orders for those who walk with the hero (follower.gd reads them; U and Z in play.gd)
##   free: each picks the foe nearest the hero   focus: all on the foe the hero struck last
##   guard: only foes right by the hero          hold: they do not fight (a healer still mends)
const ORDERS := ["free", "focus", "guard", "hold"]
const ORDER_WORDS := {"free": "Fight as you see fit.", "focus": "On my mark: strike the foe I strike.",
	"guard": "Stay by me: only foes at my side.", "hold": "Hold: do not fight."}
var party_order := "free"
var focus = null                      # the foe the hero's own blow landed on last
var rally_t := 0.0                    # "Together!": for these seconds companions strike twice as fast and twice as hard
var rally_cd := 0.0
var sight_mul := 1.0                  # Claude, 2026-12-10: rain and fog shorten how far foes see (weather.gd)
var props: Array = []                 # Claude, 2026-12-10: ember casks (hazard.gd): a blow or a blast sets them off
var hidden_t := 0.0                   # the hero is in the dark: foes cannot see them
var streak := 0                       # blows landed in a row (a few seconds apart at most)
var streak_t := 0.0


func _ready() -> void:
	snd = load("res://sfx.gd").new()            # Claude, 2026-12-10
	add_child(snd)
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dot = _make_dot(3, false)
	_glow = _make_dot(10, true)
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_px = ImageTexture.create_from_image(img)
	for k in SKILLS:
		cooldowns[k] = 0.0
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_flash_layer = ColorRect.new()
	_flash_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_layer.color = Color(1, 0.9, 0.7, 0)
	layer.add_child(_flash_layer)
	var il := IceLayer.new()
	il.combat = self
	il.z_index = -8                      # on the ground: above the land and lava, under everyone
	_ice_layer = il
	add_child(il)


## Claude, 2026-12-10: a sound by name (sfx.gd); safe to call before the sounds exist
func sfx(name: String, pitch := 1.0, db := 0.0) -> void:
	if snd != null:
		snd.play(name, pitch, db)


func _make_dot(r: int, soft: bool) -> Texture2D:
	var n := r * 2 + 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - r, y - r).length() / (float(r) + 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a if soft else (1.0 if d <= 1.0 else 0.0)))
	return ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	_clock += delta
	_mercy_cd = maxf(0.0, _mercy_cd - delta)
	dawn_time = maxf(0.0, dawn_time - delta)
	_iframes = maxf(0.0, _iframes - delta)
	hidden_t = maxf(0.0, hidden_t - delta)
	if streak_t > 0.0:
		streak_t -= delta
		if streak_t <= 0.0:
			streak = 0
	honed_t = maxf(0.0, honed_t - delta)
	ward_t = maxf(0.0, ward_t - delta)
	rally_t = maxf(0.0, rally_t - delta)
	rally_cd = maxf(0.0, rally_cd - delta)
	for k in cooldowns:
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	trauma = maxf(0.0, trauma - delta * 1.2)
	if cam != null:
		var s := trauma * trauma * 7.0 / maxf(cam.zoom.x, 0.25)
		kick *= exp(-13.0 * delta)                      # Claude, 2026-12-11: a push of the view that dies away
		# Continuous shake keeps hit-stop readable without a new random offset each frame.
		var shake:=Vector2(sin(53.*_clock)+.37*sin(79.*_clock),sin(43.*_clock+.3)+.3*sin(69.*_clock))
		cam.offset = shake*.62*s + kick / maxf(cam.zoom.x, 0.25)
	if _clock - last_fight > 5.0 and hp < hp_max:       # out of a fight, the hero mends (faster with Vigor)
		hp = minf(hp_max, hp + delta * (4.0 + 0.35 * stats["vigor"]))
	for i in range(ice.size() - 1, -1, -1):
		ice[i][2] -= delta
		if ice[i][2] <= 0.0:
			ice.remove_at(i)
	for t in tokens:
		var arr: Array = tokens[t]
		for i in range(arr.size() - 1, -1, -1):
			if not is_instance_valid(arr[i]) or arr[i].dead:
				arr.remove_at(i)


## the ground as it is drawn: circles on the ground are drawn squashed (0.62 high); undo that to measure on it
func ground(v: Vector2) -> Vector2:
	return Vector2(v.x, v.y / 0.62)


func in_ellipse(center: Vector2, p: Vector2, r: float) -> bool:
	return ground(p - center).length() <= r


# ------------------------------------------------------------------------------------------------ frost on the ground
func add_ice(at: Vector2, r: float, sec: float) -> void:
	if ice.size() > 220:
		ice.remove_at(0)
	ice.append([at, r, sec])


func on_ice(p: Vector2) -> bool:
	for c in ice:
		if in_ellipse(c[0], p, c[1]):
			return true
	return false


## fire melts frost: every patch whose middle is within r goes, with a puff of steam
func melt(at: Vector2, r: float) -> void:
	var n := 0
	for i in range(ice.size() - 1, -1, -1):
		if in_ellipse(at, ice[i][0], r + ice[i][1] * 0.5):
			ice.remove_at(i)
			n += 1
	if n > 0:
		burst(at, Color(0.85, 0.9, 1.0, 0.7), mini(6 + n * 2, 24), r * 0.4, true)


func in_fight() -> bool:
	return _clock - last_fight < 4.0


# ------------------------------------------------------------------------------------------------ enemies
func register(e) -> void:
	enemies.append(e)


func unregister(e) -> void:
	enemies.erase(e)
	release_token(e)


func take_token(e, kind: String) -> bool:
	var arr: Array = tokens[kind]
	if e in arr:
		return true
	if arr.size() >= TOKENS[kind] + (1 if e.boss else 0):
		return false
	arr.append(e)
	return true


func release_token(e) -> void:
	for t in tokens:
		tokens[t].erase(e)


func hero_damage() -> float:
	return (10.0 + 2.2 * (level - 1)) * (1.25 if honed_t > 0.0 else 1.0) * blade_mult * (1.25 if dawn_time > 0.0 else 1.0) \
		* (1.0 + 0.03 * stats["might"] + float(gear["dmg"]) + home_dmg + soc_dmg)


func crit_chance() -> float:
	return CRIT_BASE + 0.006 * stats["agility"] + float(gear["crit"]) + soc_crit + (calling.crit_plus() if calling != null else 0.0)


func crit_mult() -> float:
	return CRITX_BASE + 0.02 * stats["might"] + float(gear["critx"])


## spend one stat point
func spend_point(stat: String) -> bool:
	if points <= 0 or not stats.has(stat):
		return false
	points -= 1
	stats[stat] += 1
	if stat == "vigor":
		hp_max += 9.0
		hp = minf(hp_max, hp + 9.0)
	return true


## the hero's blow lands on every enemy in an arc (arc 360 = all round). opts: mult, kb, stop (frames), stagger,
## burn, fire, crit, once (Dictionary of enemies already hit by this swing). Returns how many were hit.
func hit_arc(origin: Vector2, dir: Vector2, reach: float, arc_deg: float, opts: Dictionary) -> int:
	var n := 0
	var once: Dictionary = opts.get("once", {})
	if on_blow.is_valid():
		on_blow.call(origin, dir, reach, arc_deg, opts)
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead or once.has(e):
			continue
		var to: Vector2 = e.global_position + Vector2(0, -e.body_h * 0.4) - origin
		var d := to.length()
		if d > reach + e.radius:
			continue
		if arc_deg < 359.0 and d > e.radius:
			var ang := absf(rad_to_deg(dir.angle_to(to)))
			if ang > arc_deg * 0.5 + rad_to_deg(atan2(e.radius, d)):
				continue
		if e.has_method("silk_guard") and e.silk_guard(opts):
			once[e] = true
			continue
		once[e] = true
		_strike(e, to.normalized() if d > 0.5 else dir, opts)
		n += 1
	var pn := 0                                    # Claude, 2026-12-10: casks in the blow's way
	for p in props.duplicate():
		if not is_instance_valid(p) or p.dead or p.lit:
			continue
		var tp: Vector2 = p.global_position + Vector2(0, -p.body_h * 0.4) - origin
		var dp := tp.length()
		if dp > reach + p.radius:
			continue
		if arc_deg < 359.0 and dp > p.radius and absf(rad_to_deg(dir.angle_to(tp))) > arc_deg * 0.5 + rad_to_deg(atan2(p.radius, dp)):
			continue
		p.hit(dir, opts)
		pn += 1
	if n > 0 and opts.get("ally", false):          # Pip's and Ione's blows: no stop for the hero, a little Ember
		last_fight = _clock
		ember = minf(100.0, ember + 1.0 * n)
	elif n > 0 and opts.get("quiet", false):       # Claude, 2026-12-10: a zone's or a pet's harm: no stop, no shake
		last_fight = _clock
	elif n > 0:
		hits += n
		streak += n                                # Claude, 2026-12-10: blows in a row
		streak_t = 3.0
		if calling != null:
			calling.on_streak(streak, n)
		last_fight = _clock
		ember = minf(100.0, ember + (5.0 + 2.0 * float(opts.get("stop", 3)) / 3.0) * (1.0 if n == 1 else 1.4)
			* (1.0 + 0.03 * stats["spirit"] + float(gear["ember"])))
		sun = minf(100.0, sun + 1.5 * n)
		var stop: int = opts.get("stop", 3)
		# Codex, 2026-12-11. Short attacker accent, keep victim stun and Ember independent.
		hero.freeze_t = maxf(hero.freeze_t, minf(stop / 120.0, 0.083))
		nudge(dir * (1.0 + 0.35 * float(stop)))
		trauma = minf(1.0, trauma + float(opts.get("shake", 0.08 + stop * 0.02)))
	return n + pn


## the view is thrown a little along a blow (screen pixels), and settles back
func nudge(v: Vector2) -> void:
	kick = (kick + v).limit_length(9.0)


const KnightFX = preload("res://knight_fx.gd")

func _strike(e, dir: Vector2, opts: Dictionary) -> void:
	var dmg := hero_damage() * float(opts.get("mult", 1.0))
	var suit: String = "" if opts.get("ally",false) or opts.get("quiet",false) else gear.get("full_set","")
	if suit=="bell" and opts.get("skill",false): dmg*=1.22
	# Claude, 2026-12-07: critical hits from Agility (heavy blows and finishers crit more often), sized by Might;
	# skills grow with Spirit; a foe whose guard is broken takes half again
	var crit := randf() < crit_chance() + float(opts.get("crit", 0.0))
	if not opts.get("ally", false) and not opts.get("quiet", false):
		focus = e                                  # Claude, 2026-12-10: "on my mark" (the companions' focus order)
	elif opts.get("ally", false) and rally_t > 0.0:
		dmg *= 2.0
	if calling != null:                            # Claude, 2026-12-10: the calling's hand in every blow
		if not opts.get("ally", false) and calling.sure_crit(e, opts):
			crit = true
		dmg *= calling.dmg_mult(e, opts)
	if e.has_method("has_cond"):
		if e.has_cond("mark"):
			dmg *= 1.0 + float(e.cond_pow.get("mark", 0.4))
		if e.has_cond("frozen") and float(opts.get("kb", 0.0)) >= 280.0:   # a heavy blow shatters the frozen
			dmg *= 2.0
			e.clear_cond("frozen")
			burst(e.global_position + Vector2(0, -e.body_h * 0.5), Color(0.8, 0.93, 1.0), 22, 26.0, true)
			number(e.global_position + Vector2(0, -e.body_h - 26), "SHATTERED", Color(0.8, 0.93, 1.0), true)
	if crit:
		dmg *= crit_mult()
		crits += 1
	if opts.get("skill", false):
		dmg *= 1.0 + 0.02 * stats["spirit"]
	var broken: bool = e.has_method("is_broken") and e.is_broken()
	if broken:
		dmg *= 1.5
	if opts.get("fire", false) and e.kind == "shade":
		dmg *= 2.0
	var element: String="" if opts.get("ally",false) or opts.get("quiet",false) else gear.get("element","")
	if element!="":
		dmg*=1.0+KnightFX.bonus(element,suit,gear.get("weapon_element","")!="",crit,opts.get("id",""),e)
	dmg = roundf(dmg * randf_range(0.92, 1.08))
	var stop: int = opts.get("stop", 3) + (3 if crit else 0)
	if e.has_method("break_poise") and not opts.get("ally", false):
		e.break_poise(float(opts.get("poise", 8.0)) * (1.5 if crit else 1.0) * (1.4 if suit=="barrow" else 1.0))
	if e.has_method("challenge_hit"): e.challenge_hit(opts)
	if e.has_method("cap_blow"):
		dmg = e.cap_blow(dmg)
	var hp_before:float=e.hp if e.has_method("frontier_gap") else 0.0
	var killed: bool = e.take_hit(dmg, dir, float(opts.get("kb", 60.0)) * (1.25 if crit else 1.0), bool(opts.get("stagger", true)), stop / 60.0)
	if e.has_method("frontier_gap") and e.frontier_gap()>0: dmg=hp_before-e.hp
	var fire: float = opts.get("burn",0.0)
	if suit=="forge" and opts.get("id","") in ["h1","h2"]: fire+=0.65
	var sacred := level >= 30 and str(opts.get("id","")) == "fin"
	if sacred: fire += 0.6
	if fire>0.0 and not killed and e.has_method("burn"):
		e.burn(hero_damage()*fire,2.0 if sacred else 1.5)
		if sacred: burst(e.global_position, Color("fff1a4"), 12, 36.)
	if suit=="rose" and killed and hp>0: heal(hp_max*0.04)
	if suit=="rime" and crit and not killed and e.has_method("afflict") and not opts.get("cond",{}).has("chill"):
		e.afflict("chill",2.0)
	if not killed and opts.has("cond") and e.has_method("afflict"):   # Claude, 2026-12-10: {name: [seconds, power]}
		var cd: Dictionary = opts["cond"]
		for k in cd:
			var pw := float(cd[k][1]) if (cd[k] as Array).size() > 1 else 0.0
			if k in ["bleed", "poison"]:
				pw *= hero_damage()                    # harm a second, as a share of a blow
			e.afflict(k, float(cd[k][0]), pw)
	if calling != null and not opts.get("ally", false):
		calling.on_hit(e, dmg, opts, killed, crit, dir)
	if joint != null and not opts.get("ally", false):   # Claude, 2026-12-10: a heavy blow in a rally: the companions join it
		joint.on_hit(e, opts, dir)
	var col := Color(1.0, 0.62, 0.2) if opts.get("fire", false) else Color(1.0, 0.95, 0.8)
	var p: Vector2 = e.global_position + Vector2(0, -e.body_h * 0.5)
	if element!="" and dmg>0:
		col=KnightFX.TONE[element]
		var sigil:=KnightFX.new()
		sigil.school=element
		sigil.fatal=killed
		sigil.position=p
		_fx(sigil)
		bloom(p,54.0 if killed else 20.0,col,0.37 if killed else 0.12)
	sfx("crit" if crit else "hit", 1.0, -7.0 if opts.get("ally", false) else 0.0)
	var hero_hit:bool=not opts.get("ally",false) and not opts.get("quiet",false)
	var weight:bool=crit or broken or opts.get("id","") in ["h1","h2","a3","fin","cleave","da"]
	if hero_hit and dmg>0:
		var point:Vector2=p-dir*minf(14.,e.body_h*.17)
		var fx_color:Color=col if element!="" or opts.get("fire",false) else Color("ffac45" if weight else "77cfff")
		var impact:=preload("res://edge_fx.gd").new()
		impact.setup(point,dir,fx_color,weight,-1. if hits%2==0 else 1.)
		impact.material=_add
		_fx(impact)
		bloom(point,36. if weight else 20.,Color(fx_color,.55),.17)
		sparks(point,dir,fx_color,9 if weight else 4,1.3 if weight else .8)
	else:
		sparks(p,dir,col,3,.75)
	if crit:
		ring(p, 30.0, Color(1.0, 0.82, 0.3), 0.22, 3.0, 0.3)
		trauma = minf(1.0, trauma + 0.12)
	number(foe_label_anchor(e) + Vector2(0, -10), ("CRIT " if crit else "") + str(int(dmg)) + ("!" if crit else ""),
		col.lightened(0.28) if element!="" else Color(1.0, 0.85, 0.3) if crit else (Color(1.0, 0.75, 0.45) if broken else Color(1, 1, 1)), crit)
	if killed:
		_killed(e)


## damage over time (burning): a number and the kill counted, no push
func dot(e, amount: float, col: Color) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	amount = roundf(amount)
	if e.has_method("cap_blow"):
		amount = e.cap_blow(amount)
		if amount <= 0: return
	var hp_before:float=e.hp if e.has_method("frontier_gap") else 0.0
	var killed: bool = e.take_hit(amount, Vector2.ZERO, 0.0, false, 0.0)
	if e.has_method("frontier_gap") and e.frontier_gap()>0: amount=hp_before-e.hp
	number(foe_label_anchor(e) + Vector2(0, -10), str(int(amount)), col, false)
	if killed:
		_killed(e)


func heal(amount: float) -> void:
	if hp <= 0.0 or hp >= hp_max:
		return
	hp = minf(hp_max, hp + amount)
	if amount >= hp_max * 0.1:
		sfx("potion", 1.0, -4.0)
	if calling != null:
		calling.on_heal(amount)
	number(hero.global_position + Vector2(0, -74), "+%d" % int(amount), Color(0.55, 1.0, 0.6), false)
	bloom(hero.global_position + Vector2(0, -24), 34.0, Color(0.7, 1.0, 0.75), 0.5)
	burst(hero.global_position, Color(0.75, 1.0, 0.8), 10, 14.0, true)


func _killed(e) -> void:
	kills += 1
	if level >= 10 and hp > 0.0 and hp < hp_max and _mercy_cd <= 0.0:
		heal(hp_max * 0.05)
		_mercy_cd = 12.0
		ring(hero.global_position, 32., Color("ffda7b"), 0.45, 2.)
	sfx("gong" if e.boss else "kill", 0.8 if e.elite else 1.0)
	ember = minf(100.0, ember + 12.0)
	sun = minf(100.0, sun + (20.0 if e.boss else 8.0 if e.elite else 4.0))
	hero.freeze_t = maxf(hero.freeze_t, 0.12 if (e.elite or e.boss) else 0.05)
	trauma = minf(1.0, trauma + (0.5 if e.boss else 0.25 if e.elite else 0.1))
	var gain:=reward_for(int(e.level),e.boss,e.elite,level)
	if e.kind in ["lanternmoth","saltspine","kilnhorn","crownwraith"]: gain+=ceili(gain*0.25)
	var spacing := 32.0 / maxf(0.5, cam.zoom.x if cam != null else 1.0)
	if e.has_meta("rematch"): gain=maxi(1,roundi(.2*gain))
	if not at_cap():
		number(foe_label_anchor(e) - Vector2(0,10+spacing), "+%d xp" % roundi(gain*xp_mult*soc_xp), Color(0.75, 0.9, 1.0), false)
		give_xp(gain)
	if calling != null:
		calling.on_kill(e)
	killed.emit(e)
	# Claude, 2026-12-10: the last foe of a fight falls slowly (a real fight: a streak, an elite or a lord)
	var more := false
	for o in enemies:
		if o != e and is_instance_valid(o) and not o.dead and not (str(o.get("state")) in ["wander", "return", "sleep"]):
			more = true
			break
	if not more and (streak >= 4 or e.elite or e.boss) and Engine.time_scale > 0.9:
		Engine.time_scale = 0.3
		get_tree().create_timer(0.55 if e.boss else 0.3, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
		ring(e.global_position, 90.0, Color(1.0, 0.95, 0.8), 0.5, 3.0, 0.3)


## experience from anything (a kill, a found chest): levels come as it fills
func give_xp(gain: int) -> void:
	if at_cap() or gain<=0: return
	gain = int(round(gain * xp_mult * soc_xp))
	xp += gain
	while not at_cap() and xp >= xp_need():
		xp -= xp_need()
		level += 1
		if at_cap(): xp=0
		points += POINTS_PER_LEVEL
		if calling != null:
			calling.sp += 1                        # Claude, 2026-12-10: a skill point a level
		hp_max += 10.0
		# Level-ups during a battle no longer double as a free full potion.
		hp = minf(hp_max,hp+10.0) if in_fight() else hp_max
		ring(hero.global_position + Vector2(0, -20), 90.0, Color(1.0, 0.85, 0.4), 0.6, 4.0)
		number(hero.global_position + Vector2(0, -80), "LEVEL %d" % level, Color(1.0, 0.85, 0.4), true)
		sfx("level")
		leveled.emit(level)


# First act covers levels 1-10. Honour the levels and unspent XP on older saves.
static func reward_for(lv:int,chief:bool,elite_foe:bool,player:int)->int:
	var base:=(6+3*lv)*(7 if chief else 2 if elite_foe else 1)
	# Reward dangerous expeditions. Trivial enemies still drop materials and gear.
	if player>=LEVEL_CAP: return 0
	return maxi(1,roundi(base*maxf(.04,1.-.12*maxi(0,player-lv-3))))

static func xp_cost(lv:int)->int:
	var late:=maxi(0,lv-14)
	return 90+75*lv+4*late*late

func xp_need() -> int:
	return xp_cost(level)


# ------------------------------------------------------------------------------------------------ the hero is hit
## by: who struck (a monster, or a bolt in flight), when known
func hurt_hero(dmg: float, from: Vector2, by = null) -> void:
	if hero == null or hp <= 0.0:
		return
	if hero.invulnerable or _iframes > 0.0:
		if calling != null and hero.invulnerable and hero.dashing():
			calling.dodged(from, by)               # Claude, 2026-12-10: dashed through it at the last moment
		return
	if is_instance_valid(by) and by.has_meta("night"): dmg*=gloam_pressure
	if is_instance_valid(by) and by in enemies: dmg*=oil_pressure
	dmg = roundf(dmg * randf_range(0.92, 1.08) * (0.8 if ward_t > 0.0 else 1.0) * harm_mult * soc_harm * (1.0 - float(gear["harm"])))
	if joint != null:                              # Claude, 2026-12-10: the tank's Shield wall
		dmg = roundf(dmg * joint.harm_mult())
	if calling != null:                            # Claude, 2026-12-10: guard and parry, shields, wards
		dmg = roundf(calling.on_hurt(dmg, from, by))
		if dmg <= 0.0:
			return
	hp -= dmg
	if hp <= 0.0 and calling != null and calling.cheat_death():
		hp = 1.0
	streak = 0
	hurt_taken += dmg
	last_fight = _clock
	_iframes = 0.6
	hero.hurt(from)
	sfx("hurt")
	trauma = minf(1.0, trauma + 0.4)
	number(hero.global_position + Vector2(0, -70), str(int(dmg)), Color(1.0, 0.35, 0.3), false)
	sparks(hero.global_position + Vector2(0, -28), (hero.global_position - from).normalized(), Color(1.0, 0.3, 0.25), 8, 1.0)
	_world_stop(0.07)                                      # the whole game holds its breath
	if hp <= 0.0:
		hp = 0.0
		hero_fell.emit()


## a push without harm (a dragon's wing gust): the dash's i-frames ignore it
func shove_hero(v: Vector2, chill := 0.0) -> void:
	if hero == null or hero.invulnerable or hp <= 0.0:
		return
	hero.shove(v, chill)


func _world_stop(sec: float) -> void:
	Engine.time_scale = 0.05
	get_tree().create_timer(sec, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func revive() -> void:
	hp = hp_max
	_iframes = 2.0
	for e in enemies:
		if is_instance_valid(e):
			e.calm()


# ------------------------------------------------------------------------------------------------ skills
func can_use(id: String) -> bool:
	if calling != null:
		return calling.can_use(id)
	var s: Array = SKILLS[id]
	if cooldowns[id] > 0.0:
		return false
	if id == "sunflare":
		return sun >= 100.0
	return ember >= s[0]


func spend(id: String) -> void:
	if calling != null:
		calling.spend(id)
		return
	var s: Array = SKILLS[id]
	cooldowns[id] = s[1] * maxf(0.6, 1.0 - 0.01 * stats["spirit"])
	if id == "sunflare":
		sun = 0.0
		awaken()
	else:
		ember -= s[0]


func screen_flash(col: Color, sec: float) -> void:
	_flash_layer.color = col
	var tw := _flash_layer.create_tween()
	tw.tween_property(_flash_layer, "color:a", 0.0, sec)


# ------------------------------------------------------------------------------------------------ effects
func _fx(n: Node2D, z := FX_Z) -> Node2D:
	n.z_index = z
	add_child(n)
	return n


## a crescent slash: the blade's path as a bright arc that sweeps and fades
func slash(center: Vector2, dir: Vector2, r_in: float, r_out: float, arc_deg: float, col: Color, sec: float, sweep := 1.0) -> void:
	var root := Node2D.new()
	root.position = center
	root.rotation = dir.angle()
	root.material = _add
	var half := deg_to_rad(arc_deg) * 0.5
	for layer in 2:
		var poly := Polygon2D.new()
		var pts := PackedVector2Array()
		var steps := 18
		# Codex, 2026-12-11. A translucent ribbon with a thin cutting edge.
		var ro := r_out if layer == 0 else r_out - 1.0
		for i in steps + 1:
			var a := -half + 2.0 * half * i / steps
			pts.append(Vector2(cos(a), sin(a)) * ro)
		for i in range(steps, -1, -1):
			var u := float(i) / steps
			var a := -half + 2.0 * half * u
			var thick := sin(u * PI)                             # thickest in the middle of the swing
			var ri := ro - thick * (minf(15.0, (ro - r_in) * 0.46) if layer == 0 else 2.2) - 0.3
			pts.append(Vector2(cos(a), sin(a)) * ri)
		poly.polygon = pts
		poly.color = Color(col, col.a * 0.33) if layer == 0 else Color(1, 0.97, 0.85, col.a * 0.69)
		poly.use_parent_material = true
		root.add_child(poly)
	_fx(root)
	root.rotation -= half * 0.35 * sweep
	root.scale = Vector2(0.88, 0.88)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(root, "rotation", root.rotation + half * 0.5 * sweep, sec * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(root, "scale", Vector2(1.06, 1.06), sec * 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 0.0, sec).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(root.queue_free)


## an expanding ring (shockwaves, Flame Wave, level up)
func ring(center: Vector2, radius: float, col: Color, sec: float, width := 6.0, from := 0.15) -> void:
	var l := Line2D.new()
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		pts.append(Vector2(cos(a), sin(a) * 0.62) * radius)
	l.points = pts
	l.width = width
	l.default_color = col
	l.material = _add
	l.position = center
	l.scale = Vector2(from, from)
	_fx(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, sec).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tw.tween_property(l, "modulate:a", 0.0, sec).set_ease(Tween.EASE_IN)
	tw.tween_property(l, "width", width * 0.4, sec)
	tw.chain().tween_callback(l.queue_free)


## Claude, 2026-12-09: richer spells (Sir: "spells look blunt").
## tongues of flame thrown outward along the ground from a spot (Flame Wave, a firebolt bursting)
func flames(center: Vector2, radius: float, n: int, col: Color, sec: float, from := 0.2) -> void:
	for i in n:
		var a := TAU * (i + randf() * 0.6) / n
		var dir := Vector2(cos(a), sin(a) * 0.62)
		var s := Sprite2D.new()
		s.texture = _glow
		s.material = _add
		s.modulate = col.lerp(Color(1.0, 0.95, 0.6), randf() * 0.5)
		s.position = center + dir * radius * from
		s.rotation = dir.angle()
		s.scale = Vector2(2.3, 1.0) * (0.7 + randf() * 0.6)
		_fx(s, 43)
		var life := sec * (0.75 + randf() * 0.5)
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "position", center + dir * radius * (0.85 + randf() * 0.25) + Vector2(0, -10.0 - randf() * 14.0), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(s, "scale", Vector2(0.7, 2.0) * (0.8 + randf() * 0.5), life)
		tw.tween_property(s, "rotation", -PI * 0.5, life).set_ease(Tween.EASE_IN)
		tw.tween_property(s, "modulate", Color(0.9, 0.2, 0.05, 0.0), life).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(s.queue_free)


## rays of light bursting from a spot and turning slowly (Sunflare, a level gained)
func rays(center: Vector2, n: int, length: float, col: Color, sec: float) -> void:
	var root := Node2D.new()
	root.position = center
	root.material = _add
	for i in n:
		var a := TAU * i / n + randf() * 0.25
		var w := 0.035 + randf() * 0.045
		var l := length * (0.6 + randf() * 0.5)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2.ZERO, Vector2(cos(a - w), sin(a - w) * 0.8) * l, Vector2(cos(a + w), sin(a + w) * 0.8) * l])
		poly.vertex_colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.0)])
		poly.color = col
		poly.use_parent_material = true
		root.add_child(poly)
	_fx(root, 43)
	root.scale = Vector2(0.2, 0.2)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(root, "scale", Vector2.ONE, sec * 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tw.tween_property(root, "rotation", 0.5, sec)
	tw.tween_property(root, "modulate:a", 0.0, sec).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(root.queue_free)


## a pillar of light standing on a spot (Sunflare)
func pillar(center: Vector2, width: float, height: float, col: Color, sec: float) -> void:
	var root := Node2D.new()
	root.position = center
	root.material = _add
	for layer in 2:
		var w := width * (1.0 if layer == 0 else 0.4)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Vector2(w * 0.32, -height), Vector2(-w * 0.32, -height)])
		var c := col if layer == 0 else Color(1, 1, 0.92)
		poly.vertex_colors = PackedColorArray([Color(c.r, c.g, c.b, 0.85), Color(c.r, c.g, c.b, 0.85), Color(c.r, c.g, c.b, 0.0), Color(c.r, c.g, c.b, 0.0)])
		poly.use_parent_material = true
		root.add_child(poly)
	_fx(root, 43)
	root.scale = Vector2(0.15, 1.0)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector2(1.0, 1.0), sec * 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", Vector2(0.0, 1.15), sec * 0.8).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(root, "modulate:a", 0.0, sec * 0.8).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)


## Claude, 2026-12-10: a cone of light thrown forward (the Lampwright's Beam): bright at the hand, fading far off
func beam(from: Vector2, dir: Vector2, length: float, arc_deg: float, col: Color, sec: float) -> void:
	var root := Node2D.new()
	root.position = from
	root.material = _add
	var a0 := dir.angle()
	var half := deg_to_rad(arc_deg) * 0.5
	for layer in 2:
		var h := half * (1.0 if layer == 0 else 0.35)
		var pts := PackedVector2Array([Vector2.ZERO])
		var cols := PackedColorArray([Color(1, 1, 0.95, 0.75 if layer == 0 else 0.9)])
		for i in 9:
			var v := Vector2.from_angle(a0 - h + 2.0 * h * i / 8.0) * length
			pts.append(Vector2(v.x, v.y * 0.62))
			cols.append(Color(col.r, col.g, col.b, 0.0))
		var poly := Polygon2D.new()
		poly.polygon = pts
		poly.vertex_colors = cols
		poly.use_parent_material = true
		root.add_child(poly)
	_fx(root, 43)
	var tw := root.create_tween()
	tw.tween_property(root, "modulate:a", 0.0, sec).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)


## a burnt mark left on the ground, its edge still glowing for a while
func scorch(center: Vector2, radius: float, sec: float) -> void:
	var root := Node2D.new()
	root.position = center
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a), sin(a) * 0.62) * radius * (0.86 + randf() * 0.2))
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.color = Color(0.05, 0.03, 0.03, 0.34)
	root.add_child(poly)
	var edge := Line2D.new()
	edge.points = pts
	edge.closed = true
	edge.width = 2.0
	edge.default_color = Color(1.0, 0.45, 0.12, 0.8)
	edge.material = _add
	root.add_child(edge)
	_fx(root, -7)                                # on the ground, under everyone
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(edge, "modulate:a", 0.0, sec * 0.5)
	tw.tween_property(root, "modulate:a", 0.0, sec).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(root.queue_free)


## streaks of speed behind a rush (Charge, a dash attack)
func streaks(from: Vector2, dir: Vector2, length: float, col: Color, n := 6) -> void:
	var d := dir.normalized()
	var side := d.orthogonal()
	for i in n:
		var l := Line2D.new()
		var off := side * randf_range(-14.0, 14.0) + Vector2(0, randf_range(-26.0, 0.0))
		var ln := length * (0.5 + randf() * 0.6)
		l.points = PackedVector2Array([from + off, from + off - d * ln])
		l.width = 1.0 + randf() * 2.0
		l.default_color = col
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.95))
		g.set_color(1, Color(col.r, col.g, col.b, 0.0))
		l.gradient = g
		l.material = _add
		_fx(l, 43)
		var tw := l.create_tween()
		tw.tween_property(l, "modulate:a", 0.0, 0.18 + randf() * 0.12)
		tw.tween_callback(l.queue_free)


## a fireball bursting where it lands
func explode(at: Vector2, col: Color, radius := 30.0) -> void:
	sfx("boom", clampf(40.0 / maxf(20.0, radius), 0.6, 1.3), -2.0)
	for p in props.duplicate():                    # Claude, 2026-12-10: any blast lights the casks near it
		if is_instance_valid(p) and not p.dead and in_ellipse(at, p.global_position, radius + 26.0):
			p.light(0.4)
	bloom(at, radius * 1.5, col, 0.3)
	bloom(at, radius * 0.7, Color(1.0, 0.95, 0.7), 0.18)
	ring(at + Vector2(0, 16), radius, col, 0.3, 5.0, 0.2)
	flames(at + Vector2(0, 14), radius * 0.9, 7, col, 0.4)
	sparks(at, Vector2.UP, Color(1.0, 0.85, 0.4), 12, 0.9)
	scorch(at + Vector2(0, 18), radius * 0.55, 2.2)
	trauma = minf(1.0, trauma + 0.12)


## a soft glow that blooms and fades (impacts, casting)
func bloom(center: Vector2, radius: float, col: Color, sec: float) -> void:
	var s := Sprite2D.new()
	s.texture = _glow
	s.material = _add
	s.modulate = col
	s.position = center
	s.scale = Vector2.ONE * radius / 10.0 * 0.5
	_fx(s)
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "scale", Vector2.ONE * radius / 10.0, sec).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, sec).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(s.queue_free)


## a burst of sparks thrown along dir
func sparks(center: Vector2, dir: Vector2, col: Color, n: int, power := 1.0) -> void:
	var p := CPUParticles2D.new()
	p.texture = _px
	p.material = _add
	p.position = center
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = 0.32
	p.direction = dir if dir.length() > 0.1 else Vector2.UP
	p.spread = 55.0
	p.initial_velocity_min = 90.0 * power
	p.initial_velocity_max = 260.0 * power
	p.damping_min = 380.0
	p.damping_max = 520.0
	p.gravity = Vector2(0, 160)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = col
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.local_coords = false
	_fx(p)
	p.emitting = true
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


## embers or snow that rise or fall from a spot for a while (fire skills, the ultimate)
func burst(center: Vector2, col: Color, n: int, radius: float, up := true) -> void:
	var p := CPUParticles2D.new()
	p.texture = _dot
	p.material = _add
	p.position = center
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = n
	p.lifetime = 0.8
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector2.UP if up else Vector2.DOWN
	p.spread = 70.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, -60 if up else 60)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.color = col
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.local_coords = false
	_fx(p)
	p.emitting = true
	get_tree().create_timer(1.4).timeout.connect(p.queue_free)


## a damage number (or a word) that hops up and fades; it keeps one size on screen whatever the zoom
# Codex, 2026-12-11. When a foe stands directly below the hero,
# shift its health bar and damage readout together, out of the grip arc.
func foe_label_anchor(e: Node2D) -> Vector2:
	var above := e.global_position - Vector2(0, float(e.get("body_h")) + 8.0)
	if not is_instance_valid(hero):
		return above
	var delta: Vector2 = above - hero.global_position
	if delta.y < -62.0 or delta.y > 12.0 or absf(delta.x) >= 40.0:
		return above
	return Vector2(hero.global_position.x + (44.0 if delta.x >= -4.0 else -44.0), above.y)


func number(at: Vector2, text: String, col: Color, big: bool) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 26 if big else 19)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.05))
	l.add_theme_constant_override("outline_size", 6)
	var holder := Node2D.new()
	holder.position = at + Vector2(randf_range(-8, 8), 0)
	var z := 1.0 / maxf(0.5, cam.zoom.x if cam != null else 1.0)
	holder.scale = Vector2(z, z)
	holder.add_child(l)
	l.position = Vector2(-40, -14)
	l.size = Vector2(80, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fx(holder, 46)
	var tw := holder.create_tween()
	tw.tween_property(holder, "position:y", holder.position.y - 26.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(holder, "position:y", holder.position.y - 34.0, 0.45)
	tw.parallel().tween_property(holder, "modulate:a", 0.0, 0.45).set_delay(0.1)
	tw.tween_callback(holder.queue_free)


## Warnings and safe spots sit above the ground (-10) and ice (-8),
## below both combatants (0). The warning before an enemy strikes has an outline at once, filling as the blow comes
func telegraph(center: Vector2, radius: float, sec: float, dir := Vector2.ZERO, arc_deg := 360.0) -> Node2D:
	var t := Telegraph.new()
	t.position = center
	t.radius = radius
	t.total = sec
	t.dir = dir
	t.arc = arc_deg
	_fx(t, -2)
	return t


## a lane on the ground (breath): from center along dir, `length` long and `width` wide
func telegraph_lane(center: Vector2, dir: Vector2, length: float, width: float, sec: float) -> Node2D:
	var t := Telegraph.new()
	t.position = center
	t.dir = dir.normalized()
	t.total = sec
	t.lane = length
	t.width = width
	_fx(t, -2)
	return t


## a safe spot (blue): stand here when the big one comes
func safe_spot(center: Vector2, radius: float, sec: float) -> Node2D:
	var t := Telegraph.new()
	t.position = center
	t.radius = radius
	t.total = sec
	t.safe = true
	_fx(t, -1)
	return t


class IceLayer extends Node2D:
	var combat

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		for c in combat.ice:
			var r: float = c[1]
			var a: float = clampf(float(c[2]) / 1.5, 0.0, 1.0)
			var pts := PackedVector2Array()
			for i in 21:
				var ang := TAU * i / 20.0
				pts.append(c[0] + Vector2(cos(ang), sin(ang) * 0.62) * r)
			draw_colored_polygon(pts, Color(0.72, 0.86, 1.0, 0.42 * a))
			draw_polyline(pts, Color(0.92, 0.97, 1.0, 0.5 * a), 1.5)


class Telegraph extends Node2D:
	var radius := 40.0
	var total := 0.5
	var t := 0.0
	var dir := Vector2.ZERO
	var arc := 360.0
	var lane := 0.0
	var cinders:=false
	var width := 0.0
	var safe := false

	func _process(delta: float) -> void:
		t += delta
		if t > total + 0.12:
			queue_free()
		queue_redraw()

	func _shape(r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		if lane > 0.0:
			var n := dir.orthogonal() * width * 0.5
			var l := dir * lane * (r / maxf(radius, 0.01))
			return PackedVector2Array([n, n + l, -n + l, -n])
		if arc >= 359.0:
			for i in 33:
				var a := TAU * i / 32.0
				pts.append(Vector2(cos(a), sin(a) * 0.62) * r)
		else:
			pts.append(Vector2.ZERO)
			var half := deg_to_rad(arc) * 0.5
			for i in 17:
				var a := dir.angle() - half + 2.0 * half * i / 16.0
				pts.append(Vector2(cos(a), sin(a) * 0.62) * r)
		return pts

	func _draw() -> void:
		var u := clampf(t / maxf(total, 0.01), 0.0, 1.0)
		var flash := 1.0 if t > total else 0.0
		if safe:                                  # Claude, 2026-12-06: bright and pulsing, on top of the red
			var so := _shape(radius)
			var pulse := 0.5 + 0.5 * sin(t * 7.0)
			draw_colored_polygon(so, Color(0.45, 0.85, 1.0, 0.42 + 0.18 * pulse))
			draw_polyline(so + PackedVector2Array([so[0]]), Color(0.85, 0.97, 1.0, 1.0), 3.0)
			var inner := _shape(radius * (0.35 + 0.5 * fmod(t * 0.9, 1.0)))
			draw_polyline(inner + PackedVector2Array([inner[0]]), Color(1.0, 1.0, 1.0, 0.7 * (1.0 - fmod(t * 0.9, 1.0))), 2.0)
			return
		if cinders:
			# Twin ember furrows, with a hot leading edge. Leave the centre clear to see the hero.
			var normal:=dir.orthogonal()
			draw_line(Vector2.ZERO,dir*lane,Color(1.0,0.2,0.04,0.10+0.1*u),width,true)
			for side in [-1,1]:
				var edge:Vector2=normal*width*0.5*side
				for k in 24:
					var f:=float(k)/24.0
					var from:=edge+dir*lane*f
					var to:=from+dir*lane/24.0
					draw_line(from,to,Color("ba3e23"),2.0,true)
					if f>u: continue
					var spark:=to+normal*(3.0*sin(k*3.4+side*0.88+t*7))
					draw_line(from,spark,Color(1,.36,.08,.6),4,true)
					draw_line(from,spark,Color(1,.82,.36,.95),1.4,true)
					if k%3==0: draw_circle(spark+normal*side*(1+u*6),1.4,Color("ffa539"))
			return
		var outline := _shape(radius)
		draw_polyline(outline + PackedVector2Array([outline[0]]), Color(1.0, 0.25, 0.15, 0.55 + 0.4 * flash), 2.0)
		draw_colored_polygon(_shape(maxf(2.0, radius * u)), Color(1.0, 0.2 + 0.5 * flash, 0.1, 0.22 + 0.3 * u))


## a bolt (Firebolt, a shade's gloam bolt, a cultist's fire): flies, glows, trails sparks, hits the first thing
func bolt(from: Vector2, dir: Vector2, speed: float, dmg: float, by_hero: bool, col: Color, opts := {}) -> void:
	var b := Bolt.new()
	b.combat = self
	if not by_hero:
		sfx("swing", 1.6, -6.0)                   # an arrow, a spit, a thrown bone
	b.position = from
	b.vel = dir.normalized() * speed
	b.dmg = dmg
	b.by_hero = by_hero
	b.col = col
	b.opts = opts
	b.life = float(opts.get("life", 1.4))
	b.pierce = bool(opts.get("pierce", false))
	if not by_hero:
		b.add_to_group("foe_bolts")
	b.material = _add
	var s := Sprite2D.new()
	s.texture = _glow
	s.modulate = col
	s.scale = Vector2(1.1, 1.1)
	s.use_parent_material = true
	b.add_child(s)
	var core := Sprite2D.new()
	core.texture = _dot
	core.modulate = Color(1, 1, 0.9)
	core.use_parent_material = true
	b.add_child(core)
	var trail := CPUParticles2D.new()
	trail.texture = _px
	trail.amount = 24
	trail.lifetime = 0.3
	trail.local_coords = false
	trail.spread = 180.0
	trail.initial_velocity_min = 5.0
	trail.initial_velocity_max = 25.0
	trail.color = col
	trail.use_parent_material = true
	b.add_child(trail)
	trail.emitting = true
	if by_hero and opts.get("fire", false):      # Claude, 2026-12-09: the hero's firebolt is a ball of fire with a tail
		b.rotation = dir.angle()
		s.scale = Vector2(1.7, 1.7)
		core.scale = Vector2(1.6, 1.6)
		var tail := Sprite2D.new()
		tail.texture = _glow
		tail.modulate = Color(1.0, 0.4, 0.1, 0.9)
		tail.position = Vector2(-16, 0)
		tail.scale = Vector2(2.6, 0.75)
		tail.use_parent_material = true
		b.add_child(tail)
		b.move_child(tail, 0)
		trail.texture = _dot
		trail.amount = 40
		trail.lifetime = 0.45
		trail.spread = 25.0
		trail.direction = Vector2.LEFT
		trail.initial_velocity_min = 20.0
		trail.initial_velocity_max = 70.0
		trail.gravity = Vector2(0, -50)
		trail.scale_amount_min = 0.5
		trail.scale_amount_max = 1.3
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1.0, 0.95, 0.6, 1.0))
		ramp.add_point(0.4, Color(1.0, 0.5, 0.12, 0.9))
		ramp.set_color(ramp.get_point_count() - 1, Color(0.7, 0.1, 0.05, 0.0))
		trail.color = Color.WHITE
		trail.color_ramp = ramp
		b.fireball = true
	if opts.get("arrow", false):                 # Claude, 2026-12-10: an arrow: a thin bright shaft
		b.rotation = dir.angle()
		s.scale = Vector2(1.5, 0.28)
		core.scale = Vector2(2.6, 0.5)
		trail.amount = 10
		trail.lifetime = 0.18
	_fx(b, 43)


class Bolt extends Node2D:
	var combat
	var vel := Vector2.ZERO
	var dmg := 10.0
	var by_hero := true
	var col := Color.WHITE
	var opts := {}
	var life := 1.4
	var fireball := false
	var _fl := 0.0
	var pierce := false                        # Claude, 2026-12-10: flies on through what it hits
	var _once := {}

	func _process(delta: float) -> void:
		life -= delta
		position += vel * delta
		if fireball:                              # it flickers as it flies
			_fl += delta
			var k := 1.0 + 0.12 * sin(_fl * 38.0)
			scale = Vector2(k, 2.0 - k)
		if by_hero and opts.get("fire", false) and not combat.ice.is_empty():
			combat.melt(position + Vector2(0, 22), 36.0)
		if life <= 0.0:
			queue_free()
			return
		if combat.hero != null and combat.hero.world != null and combat.hero.world.is_blocked(position + Vector2(0, 22)):
			if fireball:
				combat.explode(position, col, 24.0)
			else:
				combat.bloom(position, 22.0, col, 0.25)
			queue_free()
			return
		if by_hero:
			var o: Dictionary = opts.duplicate()
			o["airborne"] = true
			o["once"] = _once # A slow bolt touching silk must not tear another strand next tick.
			if combat.calling != null:
				o["mult"] = float(o.get("mult", 1.0)) * combat.calling.range_mult(self)
			if combat.hit_arc(position, vel.normalized(), float(opts.get("size", 10.0)), 360.0, o) > 0:
				if fireball:
					combat.explode(position, col)
				else:
					combat.bloom(position, 34.0, col, 0.3)
				combat.burst(position, col, 10, 6.0)
				if opts.has("on_hit"):
					(opts["on_hit"] as Callable).call(position, vel.normalized())
				if not pierce:
					queue_free()
		else:
			var f = opts.get("foe")                      # Claude, 2026-12-07: a monster's bolt at a town guard
			if f != null and is_instance_valid(f) and not f.down:
				if position.distance_to(f.global_position + Vector2(0, -24)) < 18.0:
					f.take_blow(dmg, position - vel, null)
					combat.bloom(position, 28.0, col, 0.25)
					queue_free()
					return
			var h: Vector2 = combat.hero.global_position + Vector2(0, -24)
			if position.distance_to(h) < 16.0:
				var hp0: float = combat.hp
				combat.hurt_hero(dmg, position - vel, self)
				if by_hero:                              # Claude, 2026-12-10: parried: it flies back at its sender
					return
				if opts.has("chill") and combat.hp < hp0:   # Claude, 2026-12-07: a spider's web slows
					combat.shove_hero(Vector2.ZERO, float(opts["chill"]))
				combat.bloom(position, 28.0, col, 0.25)
				queue_free()

func awaken() -> void:
	if level < 50: return
	if dawn_time <= 0.0:
		var mantle := DawnMantle.new()
		mantle.source = self
		hero.add_child(mantle)
		mantle.z_index = -1
	dawn_time = 8.0
	burst(hero.global_position, Color("ffe885"), 16, 46.)
	ring(hero.global_position, 90., Color("ffb441"), 0.55)

# Light follows the existing armour, with no duplicate hero sprite.
class DawnMantle extends Node2D:
	var source
	func _process(_dt:float):
		if not is_instance_valid(source) or source.dawn_time <= 0.0:
			queue_free()
			return
		queue_redraw()
	func _draw():
		var t:float=source.dawn_time
		var fade:=clampf(minf(8.0-t,t)*3.,0.,1.)
		var root:=Vector2(0,-29.-source.hero.ride_lift)
		var gold:=Color(1.,.65,.14,.67*fade)
		var white:=Color(1.,.98,.69,.91*fade)
		draw_arc(root,34.,0.,TAU,48,gold,1.5,true)
		for i in 8:
			var d:=Vector2.from_angle(t*.7+i*PI/4.)
			draw_line(root+d*31.,root+d*39.,white,2.,true)
		for s in [-1,1]:
			for i in 6:
				var p:=root+Vector2(s*7.,i*2.)
				var bend:=p+Vector2(s*(23.-i*2.),-9.-sin(t*4.)*4.)
				var tip:=bend+Vector2(s*(22.-i*3.),-27.+i*6.)
				draw_colored_polygon(PackedVector2Array([p,bend,tip,bend+Vector2(0,5.)]),gold)
				draw_line(bend,tip,white,1.4,true)
