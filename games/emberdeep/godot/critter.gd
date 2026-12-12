extends Node2D
## Claude, 2026-12-06: a monster of the open world at one of the world's spawn spots (SightForge zones). It lives
## there (wanders, stops, looks about) until the hero comes into sight, then fights by the combat research:
##   * one clear job per kind: rats bite, bats swoop through, skeletons slash, shades and cultists shoot from a
##     distance, the rat king slams, knights swing wide, the Warden (a boss) mixes a leaping slam, a sweep and bolts
##   * every attack is warned: the monster rears back, glows, and paints where the blow will land (>= 0.45 s)
##   * the aim is locked when the warning starts, so a dash or a step aside beats it
##   * only two monsters swing at the hero at once (attack tokens); the rest circle and wait their turn
##   * hits flash it white, stop it for a few frames and push it back (less for elites, almost not for bosses)
##   * it gives up past its leash, walks home and mends
## hp and damage grow with the spot's level: hp x(1 + 0.10(L-1)), damage x(1 + 0.06(L-1)).

const SIGHT := 224.0
const LEASH := 576.0
const FLASH_SHADER := """shader_type canvas_item;
// the hit flash and the warning glow
uniform float flash = 0.0;
uniform vec4 swing = vec4(0.0);
varying vec2 world_point;
void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
uniform vec4 tint : source_color = vec4(1.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb * tint.rgb, vec3(1.0), flash);
	if (swing != vec4(0.0)) {
		vec2 reach = swing.zw - swing.xy;
		vec2 rel = world_point - swing.xy;
		float t = clamp(dot(rel, reach) / max(dot(reach, reach), 0.001), 0.0, 1.0);
		float d = length(rel - t * reach);
		c.a *= mix(0.29, 1.0, smoothstep(4.0, 15.0, d));
	}
	COLOR = c;
}
"""
## hp, dmg, speed (chase), walk (wander), atk, reach px, tell s, act s, rec s, cd s, r (body radius), lunge px/s,
## arc deg, keep (shooters stay this far), aoe px, rank
const WildArt:=preload("res://wild_art.gd")
var _wild_frames:Array=[]
var frontier_level:=1

# On-level fighters and the starting vale always use normal damage.
func frontier_gap()->int:
	if frontier_level<=1 or combat==null: return 0
	return clampi(frontier_level-int(combat.level)-1,0,6)

const KINDS := {
	"lanternmoth":{"hp":42,"dmg":9,"size":1.65,"speed":77,"walk":42,"atk":"web","reach":216,"keep":142,"tell":0.68,"act":0.19,"rec":0.82,"cd":2.6,"r":12,"fly":true,"chill":1.35},
	"saltspine":{"hp":70,"dmg":14,"size":1.9,"speed":54,"walk":27,"atk":"pounce","reach":178,"aoe":44,"tell":0.78,"act":0.48,"rec":1.14,"cd":2.65,"r":16},
	"kilnhorn":{"hp":87,"dmg":17,"size":2.1,"speed":62,"walk":32,"atk":"charge","reach":219,"tell":0.89,"act":0.56,"rec":1.05,"cd":2.85,"r":15,"lunge":450},
	"crownwraith":{"hp":74,"dmg":16,"size":2.0,"speed":71,"walk":30,"atk":"fire","reach":255,"keep":168,"tell":0.95,"act":0.22,"rec":1.1,"cd":2.85,"r":13,"fly":true},
	"rat": {"hp": 22, "dmg": 6, "speed": 76, "walk": 46, "atk": "bite", "reach": 30, "tell": 0.45, "act": 0.14, "rec": 0.5, "cd": 1.2, "r": 10, "lunge": 260, "arc": 70},
	"bat": {"hp": 16, "dmg": 5, "speed": 98, "walk": 60, "atk": "swoop", "reach": 110, "tell": 0.5, "act": 0.4, "rec": 0.7, "cd": 1.8, "r": 9, "lunge": 330, "arc": 30},
	"skel": {"hp": 40, "dmg": 10, "speed": 60, "walk": 32, "atk": "slash", "reach": 44, "tell": 0.55, "act": 0.12, "rec": 0.6, "cd": 1.6, "r": 11, "lunge": 140, "arc": 120},
	"shade": {"hp": 34, "dmg": 9, "speed": 54, "walk": 28, "atk": "bolt", "reach": 210, "keep": 140, "tell": 0.6, "act": 0.1, "rec": 0.8, "cd": 2.2, "r": 10},
	"ratking": {"hp": 90, "dmg": 14, "speed": 64, "walk": 36, "atk": "slam", "reach": 56, "aoe": 76, "tell": 0.8, "act": 0.14, "rec": 0.9, "cd": 2.4, "r": 16, "lunge": 200, "rank": "elite"},
	"knight": {"hp": 110, "dmg": 16, "speed": 56, "walk": 30, "atk": "cleave", "reach": 66, "arc": 150, "tell": 0.75, "act": 0.14, "rec": 0.9, "cd": 2.2, "r": 14, "lunge": 120, "rank": "elite"},
	"cultist": {"hp": 45, "dmg": 11, "speed": 58, "walk": 34, "atk": "fire", "reach": 230, "keep": 165, "tell": 0.6, "act": 0.1, "rec": 0.8, "cd": 2.4, "r": 11},
	# Claude, 2026-12-07: the night's kin and the wild's (SightForge sprites); new keys:
	#   blink (vanishes in mist and steps out beside its prey), combo (bites again at once, n in all), pack (one howl
	#   wakes its kin), rise (gets up once - strike it while it lies), armor (stone: takes this much of a blow),
	#   fly (passes over walls), chill (its blow slows), and the attacks pounce (a leap painted where it lands),
	#   wail (a ring around itself), web (a sticky bolt) and spread (a fan of bolts)
	"vampire": {"hp": 70, "dmg": 13, "speed": 82, "walk": 40, "atk": "slash", "reach": 46, "arc": 110, "tell": 0.5, "act": 0.14, "rec": 0.55, "cd": 1.6, "r": 11, "lunge": 340, "blink": true, "vamp": 0.8},
	"werewolf": {"hp": 130, "dmg": 12, "speed": 98, "walk": 44, "atk": "bite", "reach": 36, "arc": 80, "tell": 0.45, "act": 0.14, "rec": 0.3, "cd": 2.2, "r": 15, "lunge": 300, "combo": 3, "rank": "elite"},
	"wolf": {"hp": 26, "dmg": 7, "speed": 102, "walk": 52, "atk": "bite", "reach": 30, "arc": 70, "tell": 0.45, "act": 0.14, "rec": 0.5, "cd": 1.4, "r": 10, "lunge": 300, "pack": true},
	"ghoul": {"hp": 50, "dmg": 11, "speed": 70, "walk": 34, "atk": "pounce", "reach": 150, "aoe": 40, "tell": 0.55, "act": 0.34, "rec": 0.75, "cd": 2.0, "r": 11},
	"zombie": {"hp": 64, "dmg": 15, "speed": 36, "walk": 18, "atk": "slash", "reach": 40, "arc": 100, "tell": 0.75, "act": 0.14, "rec": 0.9, "cd": 2.0, "r": 12, "lunge": 90, "rise": true},
	"banshee": {"hp": 40, "dmg": 12, "speed": 72, "walk": 40, "atk": "wail", "reach": 70, "aoe": 92, "tell": 0.9, "act": 0.2, "rec": 0.9, "cd": 3.0, "r": 10, "fly": true, "chill": 1.2},
	"gargoyle": {"hp": 90, "dmg": 15, "speed": 64, "walk": 30, "atk": "pounce", "reach": 210, "aoe": 56, "tell": 0.75, "act": 0.44, "rec": 1.0, "cd": 2.8, "r": 13, "fly": true, "armor": 0.6},
	"spider": {"hp": 30, "dmg": 8, "speed": 84, "walk": 40, "atk": "web", "reach": 200, "keep": 120, "tell": 0.55, "act": 0.1, "rec": 0.7, "cd": 2.4, "r": 11, "chill": 1.6},
	"lich": {"hp": 280, "dmg": 17, "speed": 46, "walk": 24, "atk": "spread", "reach": 240, "keep": 170, "tell": 0.8, "act": 0.1, "rec": 0.9, "cd": 2.3, "r": 13, "rank": "elite", "summon": true},
	# the underworld's blades (people.gd): a cutthroat lifts a purse with every blow (dropped again when it falls)
	"cutthroat": {"hp": 46, "dmg": 10, "speed": 92, "walk": 40, "atk": "slash", "reach": 40, "arc": 90, "tell": 0.42, "act": 0.12, "rec": 0.5, "cd": 1.3, "r": 10, "lunge": 300, "steal": true},
	"assassin": {"hp": 90, "dmg": 17, "speed": 96, "walk": 40, "atk": "slash", "reach": 42, "arc": 80, "tell": 0.38, "act": 0.12, "rec": 0.6, "cd": 1.7, "r": 10, "lunge": 380, "blink": true, "rank": "elite"},
	# Claude, 2026-12-10: foes with a job of their own. They wear an older foe's picture, tinted and sized ("look",
	#   "tint", "size"), and their name always shows. New keys: shield (front blows turned until a heavy blow knocks
	#   it aside - or strike from behind), the attacks arrow (a fast shaft down a painted line), bomb (lobbed; it harms
	#   its own kin too) and charge (a run down a painted lane; a wall dazes it), mend (heals the worst hurt ally),
	#   split (what crawls out when it dies), ambush (sits still as a chest until you come this near)
	"bulwark": {"look": "skel", "tint": [0.72, 0.85, 1.15], "size": 1.12, "hp": 70, "dmg": 12, "speed": 48, "walk": 28, "atk": "slash", "reach": 46, "arc": 110, "tell": 0.65, "act": 0.12, "rec": 0.8, "cd": 1.9, "r": 12, "lunge": 120, "shield": 0.15},
	"bowman": {"look": "skel", "tint": [0.85, 1.2, 0.6], "hp": 30, "dmg": 13, "speed": 62, "walk": 32, "atk": "arrow", "reach": 300, "keep": 200, "tell": 0.85, "act": 0.1, "rec": 0.7, "cd": 2.6, "r": 10},
	"sapper": {"look": "cultist", "tint": [1.2, 0.9, 0.55], "hp": 36, "dmg": 16, "speed": 60, "walk": 34, "atk": "bomb", "reach": 250, "keep": 150, "aoe": 62, "tell": 0.5, "act": 0.1, "rec": 0.9, "cd": 3.0, "r": 11},
	"charger": {"look": "wolf", "tint": [1.9, 1.0, 0.85], "size": 1.4, "hp": 85, "dmg": 16, "speed": 70, "walk": 40, "atk": "charge", "reach": 250, "tell": 0.8, "act": 0.62, "rec": 0.9, "cd": 2.6, "r": 14, "lunge": 500},
	"mender": {"look": "cultist", "tint": [0.7, 1.2, 0.8], "hp": 34, "dmg": 7, "speed": 62, "walk": 32, "atk": "bolt", "reach": 220, "keep": 180, "tell": 0.6, "act": 0.1, "rec": 0.8, "cd": 2.4, "r": 11, "mend": 0.3},
	"caller": {"look": "shade", "tint": [1.25, 0.7, 1.2], "hp": 40, "dmg": 8, "speed": 50, "walk": 26, "atk": "bolt", "reach": 220, "keep": 170, "tell": 0.6, "act": 0.1, "rec": 0.8, "cd": 2.6, "r": 10, "summon": true},
	"brood": {"look": "spider", "tint": [1.3, 1.9, 1.1], "size": 1.5, "hp": 60, "dmg": 10, "speed": 60, "walk": 34, "atk": "bite", "reach": 34, "arc": 80, "tell": 0.5, "act": 0.14, "rec": 0.6, "cd": 1.6, "r": 15, "lunge": 240, "split": ["spiderling", 3]},
	"spiderling": {"look": "spider", "size": 0.6, "hp": 10, "dmg": 4, "speed": 104, "walk": 50, "atk": "bite", "reach": 26, "arc": 70, "tell": 0.4, "act": 0.12, "rec": 0.4, "cd": 1.0, "r": 7, "lunge": 260},
	"mimic": {"look": "rat", "chest": true, "ambush": 58, "hp": 120, "dmg": 14, "speed": 88, "walk": 50, "atk": "bite", "reach": 34, "arc": 90, "tell": 0.42, "act": 0.14, "rec": 0.35, "cd": 1.5, "r": 13, "lunge": 300, "combo": 2, "rank": "elite"},
	"warden": {"hp": 600, "dmg": 24, "speed": 52, "walk": 24, "atk": "boss", "reach": 100, "aoe": 92, "arc": 200, "tell": 1.1, "act": 0.25, "rec": 0.9, "cd": 1.4, "r": 24, "lunge": 0, "rank": "boss"},
}
const NAMES := {"lanternmoth":"Lantern Moth","saltspine":"Saltspine","kilnhorn":"Kilnhorn","crownwraith":"Crown Wraith",
	"warden": "The Gloam Warden", "ratking": "Rat King", "knight": "Hollow Knight", "lich": "Bone Lich",
	"gargoyle": "Gargoyle", "werewolf": "Werewolf", "bulwark": "Shieldbearer", "bowman": "Bone Archer", "sapper": "Ash Sapper",
	"charger": "Dire Wolf", "mender": "Gloam Mender", "caller": "Gravecaller", "brood": "Broodmother", "spiderling": "Spiderling",
	"mimic": "Mimic"}

var world: Node
var hero: Node2D
var combat
var kind := "rat"
const Walk = preload("res://walk.gd")
var _stand: Texture2D
var _wf: Array = []
var _step_rate := 7.0
var skin := ""                       # Claude, 2026-12-07: another picture for a named foe (story.gd: Morrow, the Regent)
var level := 1
var home := Vector2.ZERO
var dead := false
var boss := false
var elite := false
var hp := 20.0
var hp_max := 20.0
var dmg := 5.0
var body_h := 40.0
var radius := 10.0
var state := "wander"
var display_name := ""
var K: Dictionary = {}
var freeze_t := 0.0
var _spr: Sprite2D
var _mat: ShaderMaterial
var _over_grip := false
var _bar: Node2D
var _target := Vector2.ZERO
var _wait := 0.0
var _t := 0.0
var _st := 0.0                         # time in this state
var _fly := false
var _cd := 0.0
var _kb := Vector2.ZERO
var _flash := 0.0
var _burn_t := 0.0
var _burn_dps := 0.0
var _burn_tick := 0.0
var _dir := Vector2.RIGHT              # the attack's locked aim
var _did_hit := false
var _tel: Node2D
var _orbit := 1.0
var _move := ""                        # the boss's chosen move
var _moves := 0
var _phase2 := false
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var bar_t := 0.0
var poise := 0.0                       # Claude, 2026-12-07: an elite's, chief's or boss's guard; heavy blows break it
var broken_t := 0.0                    # seconds left stunned after the guard broke (it takes half again in that time)
var _poise_idle := 0.0
var _poise_set := false
var _hop := 0.0                        # the boss's leap height
# Claude, 2026-12-07: an elite's affixes (dungeon.gd gives them) and a boss's phases
var affixes: Array = []
var spd_mul := 1.0
var cd_mul := 1.0
var poise_mul := 1.0
var size_mul := 1.0
var vamp := 0.0
var _summon_t := 5.0
var _summons: Array = []
var _phase_n := 0
var foe = null                          # Claude, 2026-12-07: a town guard it fights instead of the hero (people.gd)
var host = null                         # who answers summon() outdoors (main); the dungeon answers it inside
var _blink_cd := 2.0
var _combo_n := 0
var _risen := false
var stolen := 0
## Claude, 2026-12-10: what ails it (calling.gd's skills, weapons): name -> seconds left, and how strong.
##   slow / chill (walks slower), root (cannot walk), stun / frozen (cannot act), bleed / poison (harm over time),
##   shock (blows jump to a neighbour), mark (takes more), weak (hits softer), blind (misses half its blows)
var cond := {}
var cond_pow := {}
var _face := Vector2.RIGHT              # Claude, 2026-12-10: where a shieldbearer's shield points
var _shield_down := 0.0                 # seconds its shield hangs aside after a heavy blow
var _block_say := 0.0
var _mend = null                        # the ally a mender is healing
var _woke := false                      # a mimic that has shown its teeth
var _cond_tick := 0.0
const COND_COL := {"slow": Color(0.7, 0.75, 0.8), "chill": Color(0.6, 0.85, 1.0), "root": Color(0.55, 0.75, 0.4), "stun": Color(1.0, 0.92, 0.5),
	"frozen": Color(0.75, 0.92, 1.0), "bleed": Color(0.9, 0.2, 0.2), "poison": Color(0.5, 0.95, 0.35), "shock": Color(0.75, 0.75, 1.0),
	"mark": Color(1.0, 0.4, 0.8), "weak": Color(0.7, 0.6, 0.9), "blind": Color(0.4, 0.4, 0.45)}


func setup(sheet: Texture2D, meta: Dictionary) -> void:
	K = KINDS.get(kind, KINDS["rat"])
	var look: String = str(K.get("look", kind))  # Claude, 2026-12-10: a new kind in an older one's picture
	if kind in WildArt.IDS: _wild_frames=WildArt.frames(kind)
	var r: Array = [0,0,36,28] if not _wild_frames.is_empty() else meta[skin if skin != "" and meta.has(skin) else look]
	var at := AtlasTexture.new()
	at.atlas = sheet if _wild_frames.is_empty() else _wild_frames[0]
	at.region = Rect2(r[0], r[1], r[2], r[3])
	var chest_tex := false
	if K.get("chest", false):                    # a mimic wears the chests' own picture (interior atlas)
		var mn = host if host != null else (world.get("main") if world != null else null)
		if mn != null and mn.get("_int_atlas") != null and mn._int_rects.has("i_chest"):
			r = mn._int_rects["i_chest"]
			at.atlas = mn._int_atlas
			at.region = Rect2(r[0], r[1], r[2], r[3])
			size_mul = 1.3
			chest_tex = true
	size_mul *= float(K.get("size", 1.0))
	_fly = kind == "bat" or K.get("fly", false)
	vamp = float(K.get("vamp", 0.0))
	if K.get("summon", false) and not ("Summoner" in affixes):
		affixes.append("Summoner")
		_summon_t = 4.0
	boss = K.get("rank", "") == "boss"
	elite = K.get("rank", "") == "elite"
	display_name = NAMES.get(kind, kind.capitalize())
	hp_max = roundf(float(K["hp"]) * (1.0 + 0.10 * (level - 1)))
	hp = hp_max
	dmg = float(K["dmg"]) * (1.0 + 0.06 * (level - 1))
	body_h = float(r[3]) * size_mul + (22.0 if _fly else 0.0)
	radius = float(K["r"])
	_orbit = 1.0 if randf() < 0.5 else -1.0
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	var w: float = float(r[2]) * (0.36 if _wild_frames.is_empty() else 0.21) * size_mul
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
	_stand = at                                  # Claude, 2026-12-09: walk frames (flyers keep their drift)
	if not _wild_frames.is_empty():
		_stand=_wild_frames[0]
		_spr.texture=_stand
		_spr.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	elif not _fly and not chest_tex:
		_wf = Walk.frames(sheet, Rect2i(r[0], r[1], r[2], r[3]), Walk.mode_for(look))
		_step_rate = clampf(float(K.get("speed", 60)) / 9.0, 5.0, 10.0)
	var sha := Shader.new()
	sha.code = FLASH_SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sha
	_spr.material = _mat
	if K.has("tint"):
		var tc: Array = K["tint"]
		_spr.modulate = Color(tc[0], tc[1], tc[2])
	add_child(_spr)
	if K.has("shield"):
		var sd := Shield.new()
		sd.e = self
		add_child(sd)
	if K["atk"] == "arrow":
		var bw := Bow.new()
		bw.e = self
		add_child(bw)
	var bar := Bar.new()
	bar.e = self
	bar.z_as_relative = false
	bar.z_index = 45
	_bar = bar
	add_child(bar)
	_t = randf() * 10.0
	_target = position
	_wait = randf() * 2.0
	if combat != null:
		combat.register(self)


func _exit_tree() -> void:
	if combat != null:
		combat.unregister(self)
	_drop_tel()


## aggro at once (film packs, or a monster that was hit)
func engage() -> void:
	if not dead and state in ["wander", "return"]:
		_to_state("chase")
		if K.has("ambush") and not _woke:        # Claude, 2026-12-10: the chest had teeth
			_woke = true
			_spr.modulate = Color(1.25, 0.8, 0.75)
			_cd = 0.3
			if combat != null:
				combat.number(global_position + Vector2(0, -body_h - 24), "A MIMIC!", Color(1.0, 0.5, 0.3), true)
				combat.ring(global_position, 60.0, Color(1.0, 0.5, 0.3), 0.35, 6.0)
				combat.trauma = minf(1.0, combat.trauma + 0.3)
		if combat != null:
			combat.number(combat.foe_label_anchor(self) + Vector2(0,-2), "!", Color(1.0, 0.85, 0.3), false)
			if K.get("pack", false):             # Claude, 2026-12-07: one howl and the whole pack comes
				for e in combat.enemies:
					if e != self and is_instance_valid(e) and e.kind == kind and e.position.distance_to(position) < 300.0:
						e.foe = foe
						e.engage()


func calm() -> void:
	if dead:
		return
	_drop_tel()
	if combat != null:
		combat.release_token(self)
	_to_state("return")


func _to_state(s: String) -> void:
	state = s
	_st = 0.0


# ------------------------------------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	_t += delta
	if dead or _spr == null:
		return
	_flash = maxf(0.0, _flash - delta * 7.0)
	bar_t = maxf(0.0, bar_t - delta)
	var warn := 0.0
	if state == "tell":
		warn = 0.5 + 0.5 * sin(_st * 26.0)
	# Keep a close-range hit readable even when the enemy lunges
	# between the camera and the attacking arm. Leave its outline,
	# feet and the warning on the floor visible.
	var segment := Vector4.ZERO
	if is_instance_valid(hero) and global_position.y >= hero.global_position.y and hero.has_method("swing_segment"):
		var gap := global_position - hero.global_position
		if absf(gap.x) < radius + 65.0 and gap.y < body_h + 36.0:
			segment = hero.call("swing_segment")
	if _over_grip or segment != Vector4.ZERO:
		_mat.set_shader_parameter("swing", segment)
		_over_grip = segment != Vector4.ZERO
	_mat.set_shader_parameter("flash", maxf(_flash * 0.65, warn * 0.25))
	_mat.set_shader_parameter("tint", Color(1.0, 1.0 - 0.35 * warn, 1.0 - 0.4 * warn, 1.0) if state == "tell" else Color.WHITE)
	if _burn_t > 0.0:
		_burn_t -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			if combat != null:
				combat.dot(self, _burn_dps * 0.5, Color(1.0, 0.55, 0.2))
				combat.burst(global_position + Vector2(0, -body_h * 0.5), Color(1.0, 0.5, 0.15), 4, 6.0, true)
			if dead:
				return
	if not cond.is_empty() and _run_cond(delta):
		return
	if freeze_t > 0.0:                        # hit-stop: frozen, shaking a little
		freeze_t -= delta
		_spr.offset = Vector2(randf_range(-1.5, 1.5), 0)
		return
	_spr.offset = Vector2.ZERO
	if _kb.length() > 2.0:                     # knockback slides out and eases to a stop
		_thrown(true)
		_try_move(_kb * delta)
		_thrown(false)
		_kb = _kb.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
	var cap := poise_cap()
	if cap > 0.0 and not _poise_set:            # (a chief is named after it is made: its guard is set here)
		_poise_set = true
		poise = cap
	if cap > 0.0:                              # the guard comes back when left alone for a while
		_poise_idle += delta
		if broken_t <= 0.0 and _poise_idle > 3.0:
			poise = minf(cap, poise + cap * 0.3 * delta)
	if broken_t > 0.0:                         # Claude, 2026-12-07: guard broken - dazed, swaying, open to blows
		broken_t -= delta
		_spr.rotation = sin(_t * 9.0) * 0.12
		_mat.set_shader_parameter("tint", Color(1.0, 0.95, 0.6, 1.0))
		if broken_t <= 0.0:
			_spr.rotation = 0.0
			poise = cap
			_to_state("chase")
		_pose()
		return
	_st += delta
	_blink_cd -= delta
	_shield_down = maxf(0.0, _shield_down - delta)
	_block_say = maxf(0.0, _block_say - delta)
	if foe != null and (not is_instance_valid(foe) or foe.get("down")):   # Claude, 2026-12-07: a guard fell or left
		foe = null
		if state == "chase":
			calm()
	if foe != null and state in ["wander", "chase", "return"] and hero != null and combat != null and combat.hp > 0.0 \
			and hero.global_position.distance_to(position) < SIGHT * 0.8:
		foe = null                              # the hero, close by, comes first
	var tgt: Node2D = foe if foe != null else hero
	var ok: bool = tgt != null and combat != null and (foe != null or combat.hp > 0.0)
	if ok and foe == null and combat.hidden_t > 0.0:   # Claude, 2026-12-10: the hero is in the dark: it has lost them
		if state in ["tell", "attack", "recover"]:
			pass                                  # a blow already thrown still lands where it was aimed
		elif boss or has_meta("chief"):
			_cd = maxf(_cd, 0.6)                  # a lord does not go home: it stands and searches
			_pose()
			return
		else:
			ok = false
	var to_h: Vector2 = tgt.global_position - position if tgt != null else Vector2.ZERO
	var dist := to_h.length()
	match state:
		"wander":
			if K.has("ambush"):                    # Claude, 2026-12-10: it sits as still as a chest
				if ok and dist < float(K["ambush"]):
					engage()
			else:
				_wander(delta)
				if ok and dist < SIGHT * (combat.sight_mul if combat != null else 1.0):
					engage()
		"chase":
			_cd -= delta
			if not ok or position.distance_to(home) > LEASH or dist > SIGHT * 2.2:
				calm()
			else:
				_chase(delta, to_h, dist)
				if "Summoner" in affixes:              # Claude, 2026-12-07: calls its kin while it fights
					_summon_t -= delta
					if _summon_t <= 0.0:
						_summon_t = 9.0
						var alive := 0
						for m in _summons:
							if is_instance_valid(m) and not m.dead:
								alive += 1
						var sm = world if world != null and world.has_method("summon") else host
						if alive < 4 and sm != null and sm.has_method("summon"):
							_summons.append_array(sm.summon(global_position, 2, maxi(1, level - 1)))
							combat.number(global_position + Vector2(0, -body_h - 24), "SUMMONS", Color(0.8, 0.45, 1.0), false)
		"tell":
			if _st >= _tell_time():
				_to_state("attack")
				_attack_start()
		"attack":
			_attack_step(delta)
			if _st >= float(K["act"]):
				_to_state("recover")
		"recover":
			if _st >= float(K["rec"]) * (0.75 if _phase2 else 1.0) * (0.7 if cd_mul < 0.9 else 1.0):
				if int(K.get("combo", 1)) > _combo_n + 1 and ok and dist < float(K["reach"]) * 2.6:
					_combo_n += 1                   # Claude, 2026-12-07: the werewolf bites again, faster
					_begin_tell(to_h)
				else:
					_combo_n = 0
					if combat != null:
						combat.release_token(self)
					_cd = float(K["cd"]) * randf_range(0.8, 1.25) * cd_mul
					_to_state("chase")
		"hurt":
			if _st >= 0.26:
				_to_state("chase")
		"down":                                    # Claude, 2026-12-07: a zombie lies still... then gets up
			if _st >= 3.2:
				hp = hp_max * 0.45
				_spr.rotation = 0.0
				_spr.modulate.a = 1.0
				_bar.visible = true
				combat.number(global_position + Vector2(0, -body_h - 20), "IT RISES", Color(0.6, 1.0, 0.5), true)
				combat.burst(global_position, Color(0.4, 0.5, 0.3), 14, 20.0, true)
				_to_state("chase")
		"return":
			var to := home - position
			if not cond.has("poison"):
				hp = minf(hp_max, hp + hp_max * 0.25 * delta)
			if to.length() < 8.0:
				_to_state("wander")
			else:
				_try_move(to.normalized() * float(K["walk"]) * 1.6 * delta)
	_pose()


func _tell_time() -> float:
	var t: float = K["tell"]
	if _move == "bolts":
		t *= 0.8
	if _combo_n > 0:
		t *= 0.55
	return t * (0.75 if _phase2 else 1.0) * (0.85 if cd_mul < 0.9 else 1.0)


func _wander(delta: float) -> void:
	if _wait > 0.0:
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
		elif not _try_move(to.normalized() * float(K["walk"]) * delta):
			_wait = randf_range(0.5, 1.5)


func _chase(delta: float, to_h: Vector2, dist: float) -> void:
	var spd: float = float(K["speed"]) * spd_mul * move_mul()
	var dir := to_h / maxf(dist, 0.01)
	if K.get("blink", false) and _blink_cd <= 0.0 and dist > 110.0 and dist < SIGHT * 1.6:
		_blink(to_h)                             # Claude, 2026-12-07: the vampire steps out of the mist beside you
		return
	if K.has("shield"):                        # Claude, 2026-12-10: the shield turns slowly: get behind it
		_face = _face.rotated(clampf(_face.angle_to(dir), -1.9 * delta, 1.9 * delta))
	if K.has("mend") and _cd <= 0.0 and _begin_mend():
		return
	var tangent := dir.orthogonal() * _orbit
	var want := Vector2.ZERO
	if K.has("keep"):                          # shooters: keep away, strafe, shoot when their turn comes
		var keep: float = K["keep"]
		if dist < keep * 0.75:
			want = -dir
		elif dist > float(K["reach"]) * 0.9:
			want = dir
		else:
			want = tangent * 0.5
		if dist < float(K["reach"]) and _cd <= 0.0 and (foe != null or combat.take_token(self, "ranged")):
			_begin_tell(to_h)
			return
	else:
		var tok := false
		if _cd <= 0.0:
			tok = foe != null or combat.take_token(self, "melee")
		var reach: float = K["reach"]
		if boss:
			reach = 150.0                       # the Warden picks its move from further away
		if tok:
			if dist <= reach + radius and (K["atk"] != "pounce" or dist > 40.0 or _st > 1.5):
				_begin_tell(to_h)
				return
			want = dir
		else:                                   # no turn yet: circle at a distance, waiting
			var ring := 92.0 + radius
			if dist > ring + 20.0:
				want = dir
			elif dist < ring - 16.0:
				want = -dir * 0.7 + tangent * 0.3
			else:
				want = tangent * 0.55
	_try_move(want.normalized() * spd * delta * (1.0 if want.length() > 0.9 else want.length()))
	if absf(want.x) > 0.1:
		_spr.flip_h = to_h.x < 0.0


## Claude, 2026-12-07: where its prey stands (the hero, or the guard it is fighting)
func _tpos() -> Vector2:
	if foe != null and is_instance_valid(foe):
		return foe.global_position
	return hero.global_position if hero != null else position


func _blink(to_h: Vector2) -> void:
	_blink_cd = 6.5
	var from := position
	var side := to_h.normalized().orthogonal() * (1.0 if randf() < 0.5 else -1.0)
	var to := position + to_h - to_h.normalized() * 40.0 + side * 30.0
	if world != null and world.is_blocked(to):
		to = position + to_h * 0.6
		if world.is_blocked(to):
			return
	combat.burst(from + Vector2(0, -20), Color(0.55, 0.1, 0.2), 18, 24.0, true)
	combat.bloom(from + Vector2(0, -20), 40.0, Color(0.6, 0.1, 0.25), 0.35)
	position = to
	combat.burst(to + Vector2(0, -20), Color(0.55, 0.1, 0.2), 18, 24.0, true)
	combat.bloom(to + Vector2(0, -20), 40.0, Color(0.7, 0.15, 0.3), 0.35)
	_cd = minf(_cd, 0.2)


## Claude, 2026-12-10: while a hard blow throws it, a dungeon's pit does not stop it (dungeon.gd: chasm_open)
func _thrown(on: bool) -> void:
	if world != null and world.get("chasm_open") != null:
		world.set("chasm_open", on and _kb.length() > 60.0 and not boss)


func _try_move(v: Vector2) -> bool:
	var nxt := position + v
	if world == null or _fly or not world.is_blocked(nxt):
		position = nxt
		return true
	var nx := position + Vector2(v.x, 0)
	if not world.is_blocked(nx):
		position = nx
		return true
	var ny := position + Vector2(0, v.y)
	if not world.is_blocked(ny):
		position = ny
		return true
	return false


# ------------------------------------------------------------------------------------------------ attacks
func _begin_tell(to_h: Vector2) -> void:
	_dir = to_h.normalized()
	_mend = null
	_face = _dir
	_spr.flip_h = _dir.x < 0.0
	_to_state("tell")
	if (elite or boss) and combat != null:
		combat.sfx("warn", 0.7 if boss else 1.0, -4.0)
	var t := _tell_time()
	var atk: String = K["atk"]
	if boss:
		_move = ["slam", "sweep", "bolts"][_moves % 3]
		_moves += 1
		if _move == "sweep" and to_h.length() > float(K["reach"]):
			_move = "slam"                      # too far for the sweep: it leaps instead
		t = _tell_time()
		match _move:
			"slam":
				_leap_from = position
				_leap_to = _tpos()
				_tel = combat.telegraph(_leap_to, float(K["aoe"]), t)
			"sweep":
				_tel = combat.telegraph(position, float(K["reach"]) + 10.0, t, _dir, float(K["arc"]))
			"bolts":
				combat.bloom(position + Vector2(0, -body_h * 0.55), 60.0, Color(0.7, 0.4, 1.0), t)
		return
	match atk:
		"bite", "slash", "cleave":
			_tel = combat.telegraph(position, float(K["reach"]) + 12.0, t, _dir, float(K.get("arc", 90)))
		"swoop":
			_tel = combat.telegraph(position, float(K["reach"]) + 30.0, t, _dir, 24.0)
		"slam":
			_tel = combat.telegraph(position + _dir * float(K["reach"]) * 0.6, float(K["aoe"]), t)
		"bolt", "fire":
			combat.bloom(position + Vector2(0, -body_h * 0.6) + _dir * 10.0, 22.0,
				Color(0.65, 0.4, 1.0) if atk == "bolt" else Color(1.0, 0.5, 0.2), t)
		"web":
			combat.bloom(position + Vector2(0, -body_h * 0.5) + _dir * 10.0, 20.0, Color(0.9, 0.9, 0.85), t)
		"arrow":                                   # Claude, 2026-12-10: the shaft's line is painted; step off it
			_tel = combat.telegraph_lane(position, _dir, float(K["reach"]) + 40.0, 12.0, t)
		"bomb":
			var bv := _tpos() - position
			if bv.length() > float(K["reach"]):
				bv = bv.normalized() * float(K["reach"])
			_leap_to = position + bv
			combat.bloom(position + Vector2(0, -body_h * 0.7), 18.0, Color(1.0, 0.6, 0.2), t)
		"charge":
			var kiln:=kind=="kilnhorn"
			_tel = combat.telegraph_lane(position, _dir, float(K["lunge"]) * float(K["act"]) + 20.0, (radius+18.0)*2 if kiln else 34.0, t)
			if kiln: _tel.set("cinders",true)
		"spread":
			combat.bloom(position + Vector2(0, -body_h * 0.6), 40.0, Color(0.45, 1.0, 0.6), t)
		"wail":
			_tel = combat.telegraph(position, float(K["aoe"]), t)
			combat.bloom(position + Vector2(0, -body_h * 0.6), 34.0, Color(0.7, 0.85, 1.0), t)
		"pounce":                                  # Claude, 2026-12-07: the leap's landing is painted first
			_leap_from = position
			var reach_to := _tpos()
			var v := reach_to - position
			if v.length() > float(K["reach"]) + 20.0:
				v = v.normalized() * (float(K["reach"]) + 20.0)
			_leap_to = position + v
			var tries := 0
			while not _fly and world != null and world.is_blocked(_leap_to) and tries < 6:
				_leap_to = _leap_to.lerp(position, 0.3)
				tries += 1
			_tel = combat.telegraph(_leap_to, float(K["aoe"]), t)
	if elite:
		combat.bloom(position + Vector2(0, -body_h * 0.5), 46.0, Color(1.0, 0.3, 0.2), 0.25)


func _drop_tel() -> void:
	if _tel != null and is_instance_valid(_tel):
		_tel.queue_free()
	_tel = null


func _attack_start() -> void:
	_did_hit = false
	_tel = null                                 # the decal flashes and fades by itself
	var atk: String = K["atk"]
	var mouth := position + Vector2(0, -body_h * 0.6)
	if _mend != null:                            # Claude, 2026-12-10: the mender's turn went to an ally
		var m = _mend
		_mend = null
		_did_hit = true
		if is_instance_valid(m) and not m.dead:
			var gain: float = roundf(m.hp_max * float(K["mend"]))
			m.hp = minf(m.hp_max, m.hp + gain)
			m.bar_t = 3.0
			var to_m: Vector2 = m.global_position - global_position
			combat.beam(mouth, to_m.normalized(), to_m.length(), 5.0, Color(0.4, 1.0, 0.55), 0.3)
			combat.ring(m.global_position, 30.0, Color(0.4, 1.0, 0.55), 0.4, 5.0)
			combat.number(m.global_position + Vector2(0, -m.body_h - 14), "+%d" % int(gain), Color(0.5, 1.0, 0.5), false)
		return
	if boss:
		match _move:
			"sweep":
				combat.slash(position + Vector2(0, -40), _dir, 40.0, float(K["reach"]) + 10.0, float(K["arc"]), Color(0.75, 0.45, 1.0, 0.9), 0.3)
			"bolts":
				var n := 14 if _phase2 else 10
				for i in n:
					var a := TAU * i / n + _t
					combat.bolt(mouth, Vector2(cos(a), sin(a)), 210.0, dmg * 0.55, false, Color(0.7, 0.4, 1.0))
		return
	match atk:
		"slash", "cleave":
			combat.slash(position + Vector2(0, -body_h * 0.45), _dir, float(K["reach"]) * 0.35, float(K["reach"]) + 6.0,
				float(K["arc"]), Color(1.0, 0.45, 0.35, 0.85) if elite else Color(0.95, 0.85, 0.8, 0.8), 0.2)
		"bolt":
			combat.bolt(mouth + _dir * 10.0, (_tpos() + Vector2(0, -24) - mouth).normalized(), 250.0, dmg, false, Color(0.65, 0.4, 1.0), _bolt_opts())
		"fire":
			var aim := (_tpos() + Vector2(0, -24) - mouth).normalized()
			if kind=="crownwraith":
				# Two lanes on either side of the central shot. The inner gaps widen at range.
				for angle in [-0.58,-0.29,0.0,0.29,0.58]:
					var ray:=aim.rotated(angle)
					combat.bolt(mouth+ray*12.0,ray,310.0 if angle==0.0 else 205.0,dmg if angle==0.0 else dmg*0.68,false,Color("ff9d4e") if angle==0.0 else Color("ef69cb"),_bolt_opts())
				return
			for k in ([-0.22, 0.0, 0.22] if level >= 8 else [0.0]):
				combat.bolt(mouth + aim * 10.0, aim.rotated(k), 290.0, dmg, false, Color(1.0, 0.5, 0.2), _bolt_opts())
		"arrow":                                   # Claude, 2026-12-10: fast, and straight down the painted line
			var oa := _bolt_opts()
			oa["arrow"] = true
			combat.bolt(mouth + _dir * 10.0, _dir, 560.0, dmg, false, Color(0.95, 0.92, 0.75), oa)
		"bomb":
			var lb := Lob.new()
			lb.combat = combat
			lb.src = self
			lb.from = position
			lb.to = _leap_to
			lb.aoe = float(K["aoe"])
			lb.dmg = dmg
			lb.hero = hero
			lb.foe = foe
			lb.z_as_relative = false
			lb.z_index = 44
			get_parent().add_child(lb)
			combat.telegraph(_leap_to, float(K["aoe"]), lb.total)
		"web":                                     # Claude, 2026-12-07: sticky: it slows whoever it strikes
			var o := _bolt_opts()
			o["chill"] = float(K.get("chill", 1.5))
			var silk_color:=Color("acff90") if kind=="lanternmoth" else Color(0.92, 0.92, 0.86)
			if kind=="lanternmoth": combat.burst(mouth,silk_color,10,23.0,true)
			combat.bolt(mouth, (_tpos() + Vector2(0, -24) - mouth).normalized(), 230.0, dmg, false, silk_color, o)
		"spread":
			var aim2 := (_tpos() + Vector2(0, -24) - mouth).normalized()
			var n := 5 if level < 14 else 7
			for i in n:
				var k2 := (float(i) - float(n - 1) * 0.5) * 0.2
				combat.bolt(mouth + aim2 * 10.0, aim2.rotated(k2), 220.0, dmg * 0.7, false, Color(0.45, 1.0, 0.6), _bolt_opts())


func _attack_step(delta: float) -> void:
	var atk: String = K["atk"]
	var act: float = K["act"]
	if boss:
		_boss_step(delta)
		return
	if atk in ["bite", "slash", "cleave", "swoop", "slam"]:
		var u := clampf(_st / act, 0.0, 1.0)
		_try_move(_dir * float(K["lunge"]) * (1.0 - u * 0.7) * delta)
	if atk == "pounce":                         # Claude, 2026-12-07: up, over, and down where it was painted
		var u2 := clampf(_st / act, 0.0, 1.0)
		position = _leap_from.lerp(_leap_to, u2 * u2 * (3.0 - 2.0 * u2))
		_hop = sin(u2 * PI) * (54.0 if _fly else 34.0)
		if u2 >= 1.0 and not _did_hit:
			_did_hit = true
			_shock(_leap_to, float(K["aoe"]), Color("8fc7e5") if kind=="saltspine" else Color(0.75, 0.7, 0.6))
			if combat.in_ellipse(_leap_to, _tpos(), float(K["aoe"]) + 6.0):
				_hurt(dmg, _leap_to)
		return
	if atk == "charge":                         # Claude, 2026-12-10: head down, straight on - into you, or into the wall
		var step: Vector2 = _dir * float(K["lunge"]) * delta
		if world != null and world.is_blocked(position + step + _dir * radius):
			_drop_tel()
			_shock(position + _dir * radius, 30.0, Color(0.9, 0.85, 0.7))
			afflict("stun", 2.6)
			afflict("mark", 2.6, 0.3)
			_cd = 1.2
			return
		position += step
		if int(_st * 30.0) % 3 == 0:
			combat.burst(global_position, Color("ff893e") if kind=="kilnhorn" else Color(0.6, 0.55, 0.5), 2, 8.0, true)
		if not _did_hit and position.distance_to(_tpos()) < radius + 18.0:
			_did_hit = true
			_hurt(dmg, position)
			if foe == null:
				combat.shove_hero(_dir * 240.0)
		return
	if _did_hit:
		return
	var hp_at: Vector2 = _tpos()
	match atk:
		"bite", "swoop":
			if position.distance_to(hp_at) < radius + 16.0:
				_did_hit = true
				_hurt(dmg, position)
		"slash", "cleave":
			if _in_arc(position, hp_at, float(K["reach"]) + 10.0, float(K["arc"])):
				_did_hit = true
				_hurt(dmg, position)
		"slam":
			if _st >= act * 0.8:
				_did_hit = true
				var c := position + _dir * float(K["reach"]) * 0.2
				_shock(c, float(K["aoe"]), Color(0.9, 0.7, 0.5))
				if combat.in_ellipse(c, hp_at, float(K["aoe"]) + 6.0):
					_hurt(dmg, c)
		"wail":                                    # Claude, 2026-12-07: a scream that rings out around it
			if _st >= act * 0.4:
				_did_hit = true
				combat.ring(position, float(K["aoe"]), Color(0.7, 0.85, 1.0), 0.45, 9.0, 0.15)
				combat.ring(position, float(K["aoe"]) * 0.6, Color(0.85, 0.95, 1.0), 0.35, 5.0, 0.1)
				combat.trauma = minf(1.0, combat.trauma + 0.2)
				if combat.in_ellipse(position, hp_at, float(K["aoe"]) + 6.0):
					_hurt(dmg, position)


func _boss_step(_delta: float) -> void:
	var act: float = K["act"]
	var hp_at: Vector2 = _tpos()
	match _move:
		"slam":                                  # a leap that lands where the warning was painted
			var u := clampf(_st / act, 0.0, 1.0)
			position = _leap_from.lerp(_leap_to, u * u * (3.0 - 2.0 * u))
			_hop = sin(u * PI) * 46.0
			if u >= 1.0 and not _did_hit:
				_did_hit = true
				_shock(_leap_to, float(K["aoe"]), Color(0.8, 0.5, 1.0))
				if combat.in_ellipse(_leap_to, hp_at, float(K["aoe"]) + 6.0):
					_hurt(dmg, _leap_to)
				if _phase2:                       # in its second phase the landing throws bolts too
					for i in 8:
						var a := TAU * i / 8.0
						combat.bolt(_leap_to + Vector2(0, -30), Vector2(cos(a), sin(a)), 200.0, dmg * 0.5, false, Color(0.7, 0.4, 1.0))
		"sweep":
			if not _did_hit and _in_arc(position, hp_at, float(K["reach"]) + 12.0, float(K["arc"])):
				_did_hit = true
				_hurt(dmg, position)


func _shock(at: Vector2, r: float, col: Color) -> void:
	combat.ring(at, r, col, 0.35, 8.0, 0.2)
	combat.burst(at, Color(0.6, 0.55, 0.5), 16, r * 0.5, true)
	combat.trauma = minf(1.0, combat.trauma + (0.45 if boss else 0.25))


## inside the warning painted on the ground (drawn squashed, so measured unsquashed)
func _in_arc(from: Vector2, p: Vector2, reach: float, arc: float) -> bool:
	var to: Vector2 = combat.ground(p - from)
	if to.length() > reach:
		return false
	return absf(rad_to_deg(_dir.angle_to(to))) <= arc * 0.5 + 12.0


# ------------------------------------------------------------------------------------------------ being hit
## returns true when the blow kills it
func take_hit(amount: float, dir: Vector2, kb: float, stagger: bool, stop: float) -> bool:
	if dead:
		return false
	if amount>0.0 and frontier_level>1:
		amount=maxf(1.0,roundf(amount*(1.0-0.05*frontier_gap())))
	if K.has("armor") and broken_t <= 0.0:       # Claude, 2026-12-07: stone skin turns part of every blow
		amount = roundf(amount * float(K["armor"]))
		if combat != null and randf() < 0.3:
			combat.sparks(global_position + Vector2(0, -body_h * 0.6), -dir, Color(0.75, 0.75, 0.7), 5, 0.8)
	if K.has("shield") and amount > 0.0 and dir != Vector2.ZERO and broken_t <= 0.0 and _shield_down <= 0.0 \
			and not cond.has("stun") and not cond.has("frozen") and dir.dot(_face) < -0.25:
		if kb >= 200.0:                            # Claude, 2026-12-10: a heavy blow knocks the shield aside
			_shield_down = 3.2
			amount = roundf(amount * 0.5)
			if combat != null:
				combat.number(global_position + Vector2(0, -body_h - 22), "SHIELD DOWN", Color(1.0, 0.9, 0.4), true)
				combat.sparks(global_position + Vector2(0, -body_h * 0.6), -dir, Color(1.0, 0.9, 0.5), 14, 1.3)
		else:
			amount = maxf(1.0, roundf(amount * float(K["shield"])))
			stagger = false
			kb *= 0.2
			if combat != null:
				combat.sparks(global_position + Vector2(0, -body_h * 0.6), -dir, Color(0.8, 0.85, 1.0), 6, 0.9)
				if _block_say <= 0.0:
					_block_say = 1.2
					combat.number(global_position + Vector2(0, -body_h - 22), "blocked - strike from behind, or hit hard", Color(0.8, 0.88, 1.0), false)
	if state == "down":                          # struck while it lies: it stays down for good
		hp = 0.0
		_die(dir)
		return true
	hp -= amount
	_flash = 1.0
	freeze_t = maxf(freeze_t, stop)
	bar_t = 5.0
	var heft := 0.08 if boss else (0.45 if elite else 1.0)
	if broken_t > 0.0:
		heft = maxf(heft, 0.5)
	_kb = dir * kb * heft
	engage()
	if boss and not _phase2 and hp <= hp_max * 0.5:
		_phase2 = true
		combat.number(global_position + Vector2(0, -body_h - 30), "ENRAGED", Color(0.85, 0.5, 1.0), true)
		combat.ring(global_position, 140.0, Color(0.75, 0.4, 1.0), 0.5, 10.0)
	if hp > 0.0 and (boss or has_meta("chief")) and world != null and world.has_method("boss_phase"):
		while _phase_n < 2 and hp <= hp_max * (0.66 if _phase_n == 0 else 0.33):   # Claude, 2026-12-07
			_phase_n += 1
			world.call_deferred("boss_phase", self, _phase_n)
	if hp <= 0.0 and K.get("rise", false) and not _risen:
		_risen = true                            # Claude, 2026-12-07: it falls... but this is not the end of it
		hp = 1.0
		_drop_tel()
		if combat != null:
			combat.release_token(self)
			combat.number(global_position + Vector2(0, -body_h - 14), "strike it while it lies!", Color(0.7, 1.0, 0.6), false)
		_spr.rotation = deg_to_rad(80.0) * (1.0 if dir.x >= 0.0 else -1.0)
		_spr.modulate.a = 0.75
		_bar.visible = false
		_kb = dir * kb * 0.5
		_to_state("down")
		return false
	if hp <= 0.0:
		_die(dir)
		return true
	# Protect the two longer tells against an endless stream of companion shots.
	# A heavy hit, a guard break or a status interrupt still stops the move.
	if kind in ["kilnhorn","crownwraith"] and state in ["tell","attack"] and broken_t<=0.0 and kb<200.0:
		stagger=false
		_kb=Vector2.ZERO
	if stagger and not boss and (not elite or kb >= 200.0) and state in ["tell", "attack", "chase", "recover"]:
		if state == "tell" or state == "attack":
			_drop_tel()
			combat.release_token(self)
			_cd = 0.5
		_to_state("hurt")
	return false


# ------------------------------------------------------------------------------------------------ conditions
## Claude, 2026-12-10: lay a condition on it. Lords shrug off stuns and roots (a short falter instead); elites halve them.
func afflict(what: String, sec: float, power := 0.0) -> void:
	if dead or sec <= 0.0:
		return
	if what in ["stun", "root", "frozen"]:
		if boss:
			if what != "root":
				_cd = maxf(_cd, 0.8)
			return
		if elite or has_meta("chief"):
			sec *= 0.5
	if what == "chill" and cond.has("chill") and not boss:   # chilled twice: frozen solid
		cond.erase("chill")
		afflict("frozen", 1.6 if not elite else 0.9)
		return
	cond[what] = maxf(float(cond.get(what, 0.0)), sec)
	if power != 0.0:
		cond_pow[what] = maxf(float(cond_pow.get(what, 0.0)), power)
	bar_t = maxf(bar_t, sec)
	if what in ["stun", "frozen"]:
		_drop_tel()
		if combat != null:
			combat.release_token(self)
			combat.number(global_position + Vector2(0, -body_h - 16), "FROZEN" if what == "frozen" else "STUNNED", COND_COL[what], false)
		if state in ["tell", "attack", "recover", "wander", "return"]:
			_to_state("chase")
		_cd = maxf(_cd, 0.4)


func has_cond(what: String) -> bool:
	return cond.has(what)


func clear_cond(what: String) -> void:
	cond.erase(what)
	cond_pow.erase(what)


## how fast it may walk (slowed, chilled, rooted)
func move_mul() -> float:
	if cond.is_empty():
		return 1.0
	if cond.has("root"):
		return 0.0
	var m := 1.0
	if cond.has("slow"):
		m *= clampf(1.0 - float(cond_pow.get("slow", 0.4)), 0.2, 1.0)
	if cond.has("chill"):
		m *= 0.6
	return m


## the conditions' clocks and their harm; true when it cannot act this frame (stunned, frozen)
func _run_cond(delta: float) -> bool:
	_cond_tick -= delta
	var tick := _cond_tick <= 0.0
	if tick:
		_cond_tick = 0.5
	for k in cond.keys():
		cond[k] = float(cond[k]) - delta
		if float(cond[k]) <= 0.0:
			cond.erase(k)
			cond_pow.erase(k)
			if k == "mark" and combat != null and combat.calling != null:
				combat.calling.mark_ended(self, false)
			continue
		if tick and k in ["bleed", "poison"] and combat != null:
			var dps := float(cond_pow.get(k, 1.0))
			if k == "bleed" and state == "chase":
				dps *= 1.5                              # a wound opens when it runs
			combat.dot(self, maxf(1.0, dps * 0.5), COND_COL[k])
			if dead:
				return true
	if cond.has("stun") or cond.has("frozen"):
		_spr.offset = Vector2.ZERO
		_mat.set_shader_parameter("tint", Color(0.7, 0.9, 1.3, 1.0) if cond.has("frozen") else Color(1.0, 0.95, 0.7, 1.0))
		if not cond.has("frozen"):
			_spr.rotation = sin(_t * 9.0) * 0.08
		if _kb.length() > 2.0:
			_thrown(true)
			_try_move(_kb * delta)
			_thrown(false)
			_kb = _kb.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
		_pose()
		return true
	if _spr.rotation != 0.0 and broken_t <= 0.0 and state != "down":
		_spr.rotation = 0.0
	return false


## Claude, 2026-12-07: an elite's affix: Swift, Hulking, Vampiric, Frenzied, Summoner, Ironclad, Splitting
func add_affix(a: String) -> void:
	affixes.append(a)
	match a:
		"Swift":
			spd_mul *= 1.45
		"Hulking":
			hp_max *= 1.7
			hp = hp_max
			dmg *= 1.15
			size_mul *= 1.18
			body_h *= 1.18
		"Vampiric":
			vamp = 1.2
			modulate = modulate * Color(1.15, 0.85, 0.85)
		"Frenzied":
			cd_mul *= 0.55
		"Ironclad":
			poise_mul *= 1.8
			modulate = modulate * Color(0.9, 0.95, 1.1)


## a blow that lands on the hero (a Vampiric foe drinks from it)
func _hurt(amount: float, from: Vector2) -> void:
	if foe != null and is_instance_valid(foe):   # Claude, 2026-12-07: the blow lands on the guard
		foe.take_blow(amount, from, self)
		return
	var before: float = combat.hp
	if cond.has("blind") and randf() < 0.5:        # Claude, 2026-12-10
		combat.number(global_position + Vector2(0, -body_h - 14), "miss", Color(0.7, 0.7, 0.75), false)
		return
	if cond.has("weak"):
		amount *= 0.7
	combat.hurt_hero(amount, from, self)
	if vamp > 0.0 and combat.hp < before:
		var gain := (before - float(combat.hp)) * vamp
		hp = minf(hp_max, hp + gain)
		combat.number(global_position + Vector2(0, -body_h - 14), "+%d" % int(gain), Color(0.5, 1.0, 0.5), false)
	if K.has("chill") and K["atk"] != "web" and combat.hp < before:
		combat.shove_hero(Vector2.ZERO, float(K["chill"]))
	if K.get("steal", false) and combat.hp < before and host != null and host.play != null and int(host.play.gold) > 0:
		var g: int = mini(int(host.play.gold), 5 + int(host.play.gold * 0.05))
		g = mini(g, 60)
		host.play.gold -= g                      # Claude, 2026-12-07: a cutthroat's quick fingers
		stolen += g
		combat.number(global_position + Vector2(0, -body_h - 14), "-%d gold" % g, Color(1.0, 0.8, 0.3), false)


func _bolt_opts() -> Dictionary:
	return {"foe": foe} if foe != null else {}


## Claude, 2026-12-07: how much guard this foe has (0: none - small foes are staggered by any blow anyway)
func poise_cap() -> float:
	if boss:
		return 200.0 * poise_mul
	if elite or has_meta("chief"):
		return (110.0 if not has_meta("dread") else 160.0) * poise_mul
	if kind in ["kilnhorn","crownwraith"]: return 52.0*poise_mul
	return 0.0


func is_broken() -> bool:
	return broken_t > 0.0


## a blow wears the guard down: heavy blows most, crits half again; at nothing it breaks and the foe is dazed
func break_poise(amount: float) -> void:
	var cap := poise_cap()
	if cap <= 0.0 or broken_t > 0.0 or dead:
		return
	if not _poise_set:
		_poise_set = true
		poise = cap
	_poise_idle = 0.0
	poise -= amount
	if poise > 0.0:
		return
	poise = 0.0
	broken_t = 2.0 if boss else 2.6
	_drop_tel()
	if combat != null:
		combat.release_token(self)
		combat.number(global_position + Vector2(0, -body_h - 34), "GUARD BROKEN", Color(1.0, 0.9, 0.4), true)
		combat.ring(global_position + Vector2(0, -body_h * 0.5), body_h * 1.1, Color(1.0, 0.85, 0.4), 0.4, 6.0)
		combat.sparks(global_position + Vector2(0, -body_h * 0.7), Vector2.UP, Color(1.0, 0.9, 0.5), 18, 1.4)
		combat.trauma = minf(1.0, combat.trauma + 0.35)
	_to_state("stun")


func burn(total: float, sec: float) -> void:
	_burn_dps = total / sec
	_burn_t = sec
	_burn_tick = 0.5


func _die(dir: Vector2) -> void:
	dead = true
	_drop_tel()
	var sm = world if world != null and world.has_method("summon") else host
	if "Splitting" in affixes and sm != null and sm.has_method("summon"):   # Claude, 2026-12-07
		sm.call_deferred("summon", global_position, 3, maxi(1, level - 1))
	if K.has("split") and sm != null and sm.has_method("summon"):           # Claude, 2026-12-10: its young crawl out
		sm.call_deferred("summon", global_position, int(K["split"][1]), level, str(K["split"][0]))
	if stolen > 0 and host != null and host.play != null:   # Claude, 2026-12-07: the purse falls with the thief
		host.play.spill(global_position, stolen, false)
		stolen = 0
	if combat != null:
		combat.unregister(self)
		combat.sparks(global_position + Vector2(0, -body_h * 0.5), dir, Color(1.0, 0.95, 0.85), 14 if (elite or boss) else 8, 1.3)
		combat.bloom(global_position + Vector2(0, -body_h * 0.5), body_h * 0.9,
			Color(0.6, 0.45, 1.0) if kind in ["shade", "warden", "lich", "banshee"] else Color(1.0, 0.85, 0.6), 0.45)
		if boss:
			combat.ring(global_position, 220.0, Color(1.0, 0.85, 0.5), 0.9, 14.0)
			combat.burst(global_position, Color(1.0, 0.8, 0.4), 60, 60.0, true)
			combat.screen_flash(Color(1.0, 0.95, 0.8, 0.5), 0.6)
	_bar.visible = false
	_mat.set_shader_parameter("swing", Vector4.ZERO)
	_mat.set_shader_parameter("flash", 1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position", position + dir * (8.0 if boss else 22.0), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(_spr, "rotation", (deg_to_rad(80.0) * (1.0 if dir.x >= 0.0 else -1.0)) if not _fly else 0.0, 0.3)
	tw.tween_property(_spr, "modulate:a", 0.0, 0.55 if not boss else 1.4).set_delay(0.12)
	tw.tween_method(func(v: float): _mat.set_shader_parameter("flash", v), 1.0, 0.0, 0.25)
	tw.chain().tween_callback(queue_free)


func _pose() -> void:
	if state == "down":
		return
	var walking := state in ["chase", "return"] or (state == "wander" and _wait <= 0.0)
	var m := size_mul
	var oy := (-_spr.texture.get_size().y + 2.0) * m
	if state != "attack":
		_hop = 0.0
	oy -= _hop
	if _fly:
		oy += -22.0 + sin(_t * 6.0) * 3.0
	if K.has("ambush") and walking and _woke:    # Claude, 2026-12-10: a chest has no feet: it hops
		oy -= absf(sin(_t * 11.0)) * 9.0
	var tex: Texture2D = _stand                  # Claude, 2026-12-09: walking is stepping feet, not a hop
	if not _wild_frames.is_empty():
		var frame:=int(_t*(9.0 if walking else 6.0))%4 if walking or _fly else 0
		if state=="tell": frame=4
		elif state=="attack": frame=5
		elif state=="recover" and _st<0.24: frame=6
		tex=_wild_frames[frame]
	elif walking and not _fly and _wf.size() >= 4:
		tex = _wf[int(_t * _step_rate * (1.0 if state == "chase" else 0.7)) % 4]
	if _spr.texture != tex:
		_spr.texture = tex
	var sx := 1.0
	var sy := 1.0
	var ox := 0.0
	if state == "tell":                          # rearing back, swelling
		var u := clampf(_st / _tell_time(), 0.0, 1.0)
		sy = 1.0 + 0.08 * u
		sx = 1.0 - 0.05 * u
		ox = -_dir.x * 3.0 * u
	elif state == "attack":
		sy = 0.94
		sx = 1.06
		ox = _dir.x * 4.0
	var w := _spr.texture.get_size().x
	_spr.scale = Vector2(sx, sy) * m
	_spr.position = Vector2(-w * 0.5 * sx * m + ox, oy * sy - (sy - 1.0) * 2.0).round()


class Bar extends Node2D:
	var e

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if e == null or e.dead or e.boss:
			return
		if e._wild_frames.is_empty() and e.bar_t <= 0.0 and e.hp >= e.hp_max and not e.elite and e.cond.is_empty() and not e.K.has("look"):
			return                                # (Claude, 2026-12-10: the new kinds show their name while they fight)
		if e.state in ["wander", "return"] and e.bar_t <= 0.0:
			return
		var w := 34.0 if e.elite else 24.0
		# Codex, 2026-12-11. Keep the bar and its pips off the hero's arms.
		if e.combat != null:
			draw_set_transform(e.combat.foe_label_anchor(e) - e.global_position, 0)
		else:
			draw_set_transform(Vector2(0, -e.body_h - 8.0), 0)
		var y := 0.0
		var u: float = clampf(e.hp / e.hp_max, 0.0, 1.0)
		draw_rect(Rect2(-w * 0.5 - 1.0, y - 1.0, w + 2.0, 5.0), Color(0.05, 0.03, 0.05, 0.85))
		draw_rect(Rect2(-w * 0.5, y, w * u, 3.0), Color(0.95, 0.3, 0.25) if not e.elite else Color(1.0, 0.6, 0.2))
		if e.K.has("ambush") and not e._woke:
			return
		if not e._wild_frames.is_empty() or not e.affixes.is_empty() or e.has_meta("chief") or e.K.has("look"):   # Claude, 2026-12-07: its name and affixes
			draw_string(ThemeDB.fallback_font, Vector2(-100, y - 5), e.display_name+("  Lv %d"%e.level if not e._wild_frames.is_empty() else ""), HORIZONTAL_ALIGNMENT_CENTER, 200, 11,
				Color(1.0, 0.72, 0.4))
		var ci := 0                              # Claude, 2026-12-10: a pip for each thing that ails it
		for k in e.cond:
			draw_rect(Rect2(-w * 0.5 + ci * 6.0, y - 7.0, 5.0, 4.0), Color(0.05, 0.03, 0.05, 0.9))
			draw_rect(Rect2(-w * 0.5 + ci * 6.0 + 1.0, y - 6.0, 3.0, 2.0), e.COND_COL.get(k, Color.WHITE))
			ci += 1
		var cap: float = e.poise_cap()
		if cap > 0.0:                            # Claude, 2026-12-07: the guard, under the health
			var g: float = 1.0 if e.broken_t > 0.0 else clampf(e.poise / cap, 0.0, 1.0)
			draw_rect(Rect2(-w * 0.5 - 1.0, y + 4.0, w + 2.0, 3.0), Color(0.05, 0.03, 0.05, 0.85))
			draw_rect(Rect2(-w * 0.5, y + 4.5, w * g, 2.0), Color(1.0, 0.92, 0.5) if e.broken_t <= 0.0 else Color(1.0, 0.6, 0.2))


# ------------------------------------------------------------------------------------------------ the new kinds' helpers
## Claude, 2026-12-10: a mender looks for the worst hurt ally near it; true when it starts to heal one
func _begin_mend() -> bool:
	if combat == null:
		return false
	var best = null
	var worst := 0.8
	for e in combat.enemies:
		if e == self or not is_instance_valid(e) or e.dead or e.get("boss") == true or e.get("hp_max") == null:
			continue
		if e.global_position.distance_to(global_position) > 260.0:
			continue
		var u: float = float(e.hp) / maxf(1.0, float(e.hp_max))
		if u < worst:
			worst = u
			best = e
	if best == null:
		return false
	_dir = (best.global_position - global_position).normalized()
	_spr.flip_h = _dir.x < 0.0
	_to_state("tell")
	_mend = best
	combat.bloom(position + Vector2(0, -body_h * 0.7), 30.0, Color(0.4, 1.0, 0.55), _tell_time())
	combat.number(global_position + Vector2(0, -body_h - 16), "mending", Color(0.5, 1.0, 0.6), false)
	return true


## the shieldbearer's shield: in front of it, or hanging aside
class Shield extends Node2D:
	var e

	func _process(_delta: float) -> void:
		if e == null or e.dead:
			visible = false
			return
		var f: Vector2 = e._face
		position = Vector2(f.x * 13.0, -e.body_h * 0.42 + f.y * 6.0)
		z_index = 1 if f.y > -0.2 else -1
		rotation = 0.9 if e._shield_down > 0.0 else 0.0
		modulate.a = 0.55 if e._shield_down > 0.0 else 1.0
		queue_redraw()

	func _draw() -> void:
		var w: float = 7.0 + 5.0 * absf(e._face.y)       # seen edge-on from the side, full from the front
		var pts := PackedVector2Array([Vector2(-w, -12), Vector2(w, -12), Vector2(w, 4), Vector2(0, 13), Vector2(-w, 4)])
		draw_colored_polygon(pts, Color(0.32, 0.38, 0.5))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.08, 0.08, 0.12), 2.0)
		draw_line(Vector2(0, -10), Vector2(0, 10), Color(0.75, 0.8, 0.9), 2.0)
		draw_line(Vector2(-w + 2.0, -4), Vector2(w - 2.0, -4), Color(0.75, 0.8, 0.9), 2.0)


## the bone archer's bow: held toward its prey, drawn back while it aims
class Bow extends Node2D:
	var e

	func _process(_delta: float) -> void:
		if e == null or e.dead:
			visible = false
			return
		var d: Vector2 = e._dir if e.state in ["tell", "attack", "recover"] else Vector2(-1.0 if e._spr.flip_h else 1.0, 0.0)
		position = Vector2(d.x * 12.0, -e.body_h * 0.45 + d.y * 6.0)
		rotation = d.angle()
		z_index = 1 if d.y > -0.2 else -1
		queue_redraw()

	func _draw() -> void:
		var pull := 0.0
		if e.state == "tell":
			pull = clampf(e._st / maxf(0.01, e._tell_time()), 0.0, 1.0) * 7.0
		draw_arc(Vector2(-4, 0), 12.0, -1.15, 1.15, 10, Color(0.1, 0.07, 0.05), 4.0)
		draw_arc(Vector2(-4, 0), 12.0, -1.15, 1.15, 10, Color(0.62, 0.42, 0.22), 2.0)
		var a := Vector2(-4, 0) + Vector2(cos(-1.15), sin(-1.15)) * 12.0
		var b := Vector2(-4, 0) + Vector2(cos(1.15), sin(1.15)) * 12.0
		var mid := Vector2(a.x - pull, 0)
		draw_polyline(PackedVector2Array([a, mid, b]), Color(0.9, 0.9, 0.85), 1.0)
		if e.state == "tell":
			draw_line(mid, mid + Vector2(18, 0), Color(0.95, 0.92, 0.75), 1.5)


## the sapper's bomb: up, over, and down on the painted circle; it does not care whose kin stands there
class Lob extends Node2D:
	var combat
	var src
	var hero
	var foe
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var aoe := 60.0
	var dmg := 10.0
	var total := 0.85
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		var u := clampf(t / total, 0.0, 1.0)
		position = from.lerp(to, u)
		queue_redraw()
		if u < 1.0:
			return
		set_process(false)
		combat.ring(to, aoe, Color(1.0, 0.6, 0.2), 0.4, 9.0, 0.2)
		combat.bloom(to + Vector2(0, -10), aoe * 1.1, Color(1.0, 0.55, 0.15), 0.4)
		combat.burst(to, Color(1.0, 0.6, 0.2), 22, aoe * 0.6, true)
		combat.trauma = minf(1.0, combat.trauma + 0.3)
		var by = src if is_instance_valid(src) else null
		if foe != null and is_instance_valid(foe):
			if combat.in_ellipse(to, foe.global_position, aoe + 6.0):
				foe.take_blow(dmg, to, by)
		elif hero != null and combat.in_ellipse(to, hero.global_position, aoe + 6.0):
			combat.hurt_hero(dmg, to, by)
		for e in combat.enemies.duplicate():
			if e != by and is_instance_valid(e) and not e.dead and combat.in_ellipse(to, e.global_position, aoe):
				combat.dot(e, dmg * 1.5, Color(1.0, 0.6, 0.2))
		queue_free()

	func _draw() -> void:
		var u := clampf(t / total, 0.0, 1.0)
		var h := sin(u * PI) * 70.0 + 24.0 * (1.0 - u)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(Vector2(0, -h), 6.0, Color(0.12, 0.1, 0.1))
		draw_circle(Vector2(-2, -h - 2), 2.0, Color(0.4, 0.38, 0.36))
		draw_circle(Vector2(3, -h - 7), 2.5 + sin(t * 40.0), Color(1.0, 0.7, 0.2))

