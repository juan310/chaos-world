extends Node
## Claude, 2026-12-10: joint moves - what a companion does WITH you, beyond striking faster.
## Call "Together!" (Z). While it rings (6 s), the first heavy blow of yours that lands (K, or any blow that hits as
## hard) sets off one joint move with each companion at your side. What they do follows how they fight:
##   melee   (Pip, Briar)   Boost         they leap in on your blow: a slam that harms and stuns all within 95 px
##   healer  (Ione)         Lit blade     mends you a little, and for 8 s every blow of yours burns and mends you more
##   archer  (Kestrel)      Volley        five arrows into what you struck
##   tank    (Tova)         Shield wall   for 5 s you take 60% less harm, and foes within 220 px strike weakly
##   fast    (Ashka)        Twin strike   two cuts through your target; it bleeds
##   hex     (Old Nan)      Hex           what you struck and all within 200 px take 30% more harm for 8 s
## One set per rally; the rally's own wait (25 s) is the wait. play.gd owns it; combat.gd asks it on every blow of
## the hero's (on_hit) and for the hero's harm (harm_mult).

const HEAVY_KB := 280.0                # a blow that pushes this hard is a heavy one (the same line the frozen break on)
const PALE := Color(0.75, 0.92, 1.0)
const MOVES := {
	"melee": ["Boost", "leaps in on your blow: a slam that stuns all near"],
	"healer": ["Lit blade", "lights your blade for 8 s: every blow burns, and mends you"],
	"archer": ["Volley", "looses five arrows into what you struck"],
	"tank": ["Shield wall", "for 5 s you take far less harm, and foes near strike weakly"],
	"fast": ["Twin strike", "cuts through your target twice; it bleeds"],
	"hex": ["Hex", "what you struck and all near it take more harm for 8 s"]}

var play
var combat
var hero
var ready_now := false                 # a rally rings, and no heavy blow of it has landed yet
var lit_t := 0.0                       # Lit blade: seconds left
var wall_t := 0.0                      # Shield wall: seconds left
var done := 0                          # joint moves made (the journal counts them)
var _was := 0.0


func setup(p) -> void:
	play = p
	combat = p.combat
	hero = p.hero
	combat.joint = self


func _process(delta: float) -> void:
	if combat == null:
		return
	lit_t = maxf(0.0, lit_t - delta)
	wall_t = maxf(0.0, wall_t - delta)
	if combat.rally_t > 0.0 and _was <= 0.0:
		ready_now = true
	elif combat.rally_t <= 0.0:
		ready_now = false
	_was = combat.rally_t


## what is left of a blow against the hero
func harm_mult() -> float:
	return 0.4 if wall_t > 0.0 else 1.0


## the words for the Help page and the tip: what each companion here would do
func words() -> String:
	var out := PackedStringArray()
	for a in play.party_here():
		var mv: Array = MOVES.get(str(a.role), MOVES["melee"])
		out.append("%s: %s" % [mv[0], mv[1]])
	return "; ".join(out)


## every blow of the hero's that lands comes by here (combat._strike)
func on_hit(e, opts: Dictionary, dir: Vector2) -> void:
	if opts.get("ally", false) or opts.get("joint", false):
		return
	if lit_t > 0.0 and is_instance_valid(e):
		if not e.dead:
			e.burn(combat.hero_damage() * 0.5, 2.0)
		if combat.hp > 0.0:                          # (quietly: a number on every blow would bury the fight)
			combat.hp = minf(combat.hp_max, combat.hp + roundf(combat.hp_max * 0.015))
		combat.flames(e.global_position + Vector2(0, -e.body_h * 0.5), 16.0, 3, Color(1.0, 0.85, 0.4), 0.35)
	if not ready_now or float(opts.get("kb", 0.0)) < HEAVY_KB:
		return
	var party: Array = play.party_here()
	if party.is_empty():
		return
	ready_now = false
	var k := 0
	for a in party:
		make(str(a.role), a, e, dir, k)
		k += 1


func _near(at: Vector2, r: float) -> Array:
	var out: Array = []
	for x in combat.enemies:
		if is_instance_valid(x) and not x.dead and x.global_position.distance_to(at) <= r + float(x.radius):
			out.append(x)
	return out


## companion `a` makes its joint move on foe `e` (struck along `dir`); `k` stacks the words when two speak at once
func make(role: String, a, e, dir: Vector2, k := 0) -> void:
	if not MOVES.has(role):
		role = "melee"
	done += 1
	var at: Vector2 = e.global_position if is_instance_valid(e) else hero.global_position
	if dir.length() < 0.01:
		dir = Vector2.RIGHT
	dir = dir.normalized()
	combat.number(a.global_position + Vector2(0, -72 - 24 * k), str(MOVES[role][0]).to_upper() + "!", PALE, true)
	combat.sfx("gong", 1.8, -6.0)
	match role:
		"healer":
			lit_t = 8.0
			combat.heal(roundf(combat.hp_max * 0.12))
			combat.rays(hero.global_position + Vector2(0, -30), 8, 64.0, Color(1.0, 0.85, 0.4), 0.45)
			combat.bloom(hero.global_position + Vector2(0, -30), 60.0, Color(1.0, 0.85, 0.4), 0.6)
		"archer":
			for i in 5:
				get_tree().create_timer(0.07 * i).timeout.connect(_arrow.bind(a, e, i))
		"tank":
			wall_t = 5.0
			combat.ring(hero.global_position + Vector2(0, -10), 120.0, Color(0.7, 0.8, 1.0), 0.5, 7.0)
			combat.bloom(hero.global_position + Vector2(0, -24), 70.0, Color(0.7, 0.8, 1.0), 0.6)
			for x in _near(hero.global_position, 220.0):
				x.afflict("weak", 5.0)
		"fast":
			a._jump_to(at + dir * 44.0)
			_cut(e, dir)
			get_tree().create_timer(0.16).timeout.connect(_cut.bind(e, -dir))
		"hex":
			combat.ring(at + Vector2(0, -10), 200.0, Color(0.72, 0.4, 1.0), 0.6, 5.0)
			for x in _near(at, 200.0):
				x.afflict("mark", 8.0, 0.3)
				combat.bloom(x.global_position + Vector2(0, -x.body_h * 0.5), 26.0, Color(0.72, 0.4, 1.0), 0.5)
		_:                                               # the boost: they come down beside your blow
			a._jump_to(at + dir.orthogonal() * 30.0)
			combat.ring(at + Vector2(0, -6), 95.0, PALE, 0.35, 8.0)
			combat.burst(at, PALE, 16, 40.0, true)
			combat.trauma = minf(1.0, combat.trauma + 0.3)
			combat.sfx("boom", 1.5, -4.0)
			for x in _near(at, 95.0):
				var away: Vector2 = x.global_position - at
				combat._strike(x, away.normalized() if away.length() > 1.0 else dir,
					{"mult": 1.6, "kb": 320.0, "stop": 5, "joint": true, "quiet": true, "cond": {"stun": [1.0]}})


func _cut(e, dir: Vector2) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	combat.slash(e.global_position + Vector2(0, -e.body_h * 0.5), dir, 10.0, 46.0, 150.0, PALE, 0.18)
	combat._strike(e, dir, {"mult": 0.9, "kb": 30.0, "stop": 3, "joint": true, "quiet": true, "cond": {"bleed": [4.0, 0.25]}})


func _arrow(a, e, i: int) -> void:
	if not is_instance_valid(a):
		return
	var foe = e
	if not is_instance_valid(foe) or foe.dead:
		foe = a._nearest(420.0)
	if foe == null or not is_instance_valid(foe):
		return
	var from: Vector2 = a.global_position + Vector2(0, -34)
	var to: Vector2 = foe.global_position + Vector2(0, -foe.body_h * 0.4) - from
	to = to.rotated((i - 2) * 0.05)
	combat.bloom(from, 16.0, Color(1.0, 0.86, 0.55), 0.15)
	combat.bolt(from + to.normalized() * 8.0, to, 680.0, 0.0, true, Color(1.0, 0.86, 0.55), {"mult": 0.3, "kb": 45.0, "stop": 2, "ally": true})   # (the rally doubles an ally's blow: 0.6 each)


func save_state() -> Dictionary:
	return {"done": done}


func load_state(d) -> void:
	if d is Dictionary:
		done = int(d.get("done", 0))
