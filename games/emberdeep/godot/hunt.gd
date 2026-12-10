extends Node
## Claude, 2026-12-10: hunts by tracks.
##   * out in the wild (never by a town) the hero now and then comes across the tracks of a great beast: a churned
##     patch of ground, told by a line under the clock
##   * step on it and a trail of prints leads on to the next sign, three legs in all. The trail goes cold: each leg
##     must be walked in 80 seconds, and the prints fade as the clock runs
##   * at the end of the trail the beast lies asleep. Strike it before it wakes (it wakes when you stand near it for a
##     breath) and the first blow is an AMBUSH: three times the harm, and it reels
##   * felled, it gives hides, gold, experience and a piece of gear, and counts toward the hunter's rank
## main.gd owns it (after roamer.gd); play.gd keeps the count (`hunts`, saved as "hunts").

const LEGS := 3                        # signs to find before the lair
const COLD := 80.0                     # seconds a leg stays warm
const FIRST := 150.0                   # seconds the first sign waits to be found
const FAR := 42.0                      # tiles: walk this far from the trail's end and the hunt is lost
const TOWNS := ["town", "city", "port", "village", "start", "homestead", "castle", "keep", "camp"]
const BEAST := {"wolf": "charger", "spider": "brood", "rat": "ratking", "bat": "gargoyle", "werewolf": "werewolf",
	"gargoyle": "gargoyle", "ratking": "ratking"}
const NAMES := {
	"charger": ["Old Greyjaw", "The Ashen Howler", "Bonegnawer"],
	"brood": ["Mother of Webs", "The Silk Widow", "Eightfold Hunger"],
	"ratking": ["The Gutter Prince", "Lord of Fleas", "Whiskerfang"],
	"gargoyle": ["Stonewing", "The Roofless One", "Grimperch"],
	"werewolf": ["The Red Moon's Son", "Hollow Fenric", "The Pale Stalker"]}
const WORDS := {"charger": "a dire wolf", "brood": "a broodmother", "ratking": "a rat king", "gargoyle": "a gargoyle",
	"werewolf": "a werewolf"}
const RANKS := [[1, "Tracker"], [3, "Stalker"], [6, "Beastslayer"], [10, "Master of the Hunt"]]
const SAYS := ["The prints are deeper here: it is heavy, and not hurrying.", "Fur on the thorns, still warm. It is close.",
	"The ground is torn where it turned. Go quietly now."]

var main
var combat
var hero
var play
var T := 32.0
var hunt := {}                         # at, leg, cold, dir, kind, name, lv, node (the beast), asleep, near, last_hp
var film_on := false
var _wait := 120.0                     # seconds of walking the wild before tracks turn up
var _marks: Array = []                 # the signs and trails on the ground
var _label: Label
var _zz := 0.0
var _rng := RandomNumberGenerator.new()
var _film_hit := -1


## a churned patch of ground with prints in it, and a pale glint so it reads from afar
class Sign extends Node2D:
	var t := 0.0
	var found := false

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, 22.0, Color(0.16, 0.11, 0.08, 0.55))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 5:
			var a := i * 1.9 + 0.4
			_print(Vector2(cos(a), sin(a) * 0.55) * (7.0 + (i % 2) * 6.0), a, 1.0)
		if not found:
			var k := 0.5 + 0.5 * sin(t * 3.0)
			draw_arc(Vector2.ZERO, 26.0 + 3.0 * k, 0.0, TAU, 28, Color(1.0, 0.9, 0.6, 0.35 + 0.35 * k), 2.0)
			draw_circle(Vector2(0, -30.0 - 3.0 * k), 3.0, Color(1.0, 0.92, 0.65, 0.9))
			draw_line(Vector2(0, -24), Vector2(0, -8), Color(1.0, 0.92, 0.65, 0.5), 1.5)

	func _print(at: Vector2, ang: float, a: float) -> void:
		var c := Color(0.95, 0.85, 0.62, 0.85 * a)
		draw_circle(at, 3.2, c)
		for j in 3:
			draw_circle(at + Vector2(cos(ang + (j - 1) * 0.6), sin(ang + (j - 1) * 0.6)) * 5.0, 1.5, c)


## the prints between two signs; they fade as the trail goes cold
class Trail extends Node2D:
	var to := Vector2.ZERO             # the next sign, from this node's own place
	var fresh := 1.0

	func _draw() -> void:
		var n := int(to.length() / 34.0)
		if n < 1:
			return
		var d := to.normalized()
		var side := d.orthogonal()
		for i in range(1, n):
			var u := float(i) / n
			var wob := sin(i * 1.7) * 6.0
			var at := to * u + side * ((7.0 if i % 2 == 0 else -7.0) + wob)
			var a := 0.35 + 0.65 * fresh
			draw_circle(at + d * 2.0, 8.5, Color(0.1, 0.07, 0.05, 0.5 * a))      # the pressed earth under the print
			var c := Color(1.0, 0.9, 0.66, a)
			draw_circle(at, 4.2, c)
			for j in 3:
				draw_circle(at + d.rotated((j - 1) * 0.62) * 6.6, 1.9, c)


func setup(m) -> void:
	main = m
	combat = m.combat
	hero = m.hero
	play = m.play
	T = m.T
	_rng.randomize()
	_wait = _rng.randf_range(90.0, 180.0)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(10, 62)
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(0.8, 0.95, 0.6))
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.05))
	_label.add_theme_constant_override("outline_size", 4)
	_label.visible = false
	layer.add_child(_label)
	combat.killed.connect(_on_killed)


func rank() -> String:
	var r := ""
	for row in RANKS:
		if int(play.hunts) >= int(row[0]):
			r = str(row[1])
	return r


func _near_town(p: Vector2) -> bool:
	for q in play._places:
		if q[1] in TOWNS and p.distance_to(q[2]) < q[3] + 10.0 * T:
			return true
	return false


func _good(p: Vector2) -> bool:
	return not main.world.is_blocked(p) and main._region_at(p) >= 1 and not _near_town(p)


func _process(delta: float) -> void:
	if main == null or (main._film and not film_on):
		return
	if main.indoors():                              # the trail waits while the party is under a roof
		_label.visible = false
		return
	if hunt.is_empty():
		_label.visible = false
		if int(combat.level) >= 2 and not film_on and not _near_town(hero.global_position):
			_wait -= delta
			if _wait <= 0.0:
				_wait = _rng.randf_range(150.0, 260.0)
				start()
		return
	_step(delta)


## tracks turn up 7-11 tiles off (or right at `at`, for the film); false if no good ground was found
func start(at := Vector2.INF) -> bool:
	if not hunt.is_empty():
		return false
	var hp: Vector2 = hero.global_position
	var p := Vector2.INF
	for i in 40:
		var a := _rng.randf() * TAU
		var q: Vector2 = at if at != Vector2.INF else hp + Vector2(cos(a), sin(a)) * _rng.randf_range(7.0, 11.0) * T
		var ft: Vector2i = main.world._free_tile(Vector2i(int(q.x / T), int(q.y / T)))
		if ft.x < 0:
			continue
		q = (Vector2(ft) + Vector2(0.5, 0.5)) * T
		if at == Vector2.INF and not _good(q):
			continue
		p = q
		break
	if p == Vector2.INF:
		return false
	var reg: int = maxi(1, main._region_at(p))
	var kind := "charger"
	for i in 3:
		var k: String = main._kind_for(reg, i)
		if BEAST.has(k):
			kind = BEAST[k]
			break
	var names: Array = NAMES[kind]
	hunt = {"at": p, "leg": 0, "cold": FIRST, "dir": (p - hp).normalized() if p != hp else Vector2.RIGHT, "kind": kind,
		"name": names[(int(main.day_n) + int(play.hunts)) % names.size()],
		"lv": int(main.world.zone_at(p).get("level", 1)) + 1, "node": null, "asleep": false, "near": 0.0, "last_hp": 0.0}
	_sign(p)
	main._say("Something heavy has crossed the ground near here: tracks, %s." % main._dir_words(p - hp).get_slice(" to the ", 1))
	return true


func _sign(p: Vector2) -> Node2D:
	var s := Sign.new()
	s.position = p
	s.z_index = -1
	main.world._entities.add_child(s)
	_marks.append(s)
	return s


func _clear_marks() -> void:
	for m in _marks:
		if is_instance_valid(m):
			m.queue_free()
	_marks.clear()


func _step(delta: float) -> void:
	var hp: Vector2 = hero.global_position
	var n = hunt["node"]
	if n != null:
		if not is_instance_valid(n) or n.dead:
			return                                   # _on_killed ends the hunt
		_beast(delta, n)
		return
	hunt["cold"] -= delta
	var leg: int = hunt["leg"]
	var share := clampf(float(hunt["cold"]) / (COLD if leg > 0 else FIRST), 0.0, 1.0)
	for m in _marks:
		if is_instance_valid(m) and m is Trail:
			m.fresh = share
			m.queue_redraw()
	if float(hunt["cold"]) <= 0.0 or hp.distance_to(hunt["at"]) > FAR * T:
		_end("The trail has gone cold." if leg > 0 else "")
		return
	_label.visible = not play.menu_open()
	if leg == 0:
		var to: Vector2 = hunt["at"] - hp
		_label.text = "Tracks: %d tiles, to the %s" % [int(to.length() / T), main._dir_words(to).get_slice(" to the ", 1)]
	else:
		_label.text = "The trail of %s:  sign %d of %d  ·  %s" % [WORDS[hunt["kind"]], leg, LEGS,
			"fresh" if share > 0.6 else "cooling" if share > 0.28 else "nearly cold"]
	if hp.distance_to(hunt["at"]) < 34.0:
		_reach()


## the hero stands on a sign: the trail leads on, or (after the last) to where the beast lies
func _reach() -> void:
	var p: Vector2 = hunt["at"]
	hunt["leg"] += 1
	var leg: int = hunt["leg"]
	for m in _marks:
		if is_instance_valid(m) and m is Sign:
			m.found = true
	combat.sfx("pickup")
	combat.give_xp(8 + 3 * int(hunt["lv"]))
	if leg == 1:
		play._banner("FRESH TRACKS", "%s went this way. Follow the prints before the trail goes cold." % str(WORDS[hunt["kind"]]).capitalize())
	else:
		main._say(SAYS[(leg - 2) % SAYS.size()])
	var d: Vector2 = hunt["dir"]
	var nxt := Vector2.INF
	for i in 30:
		var d2 := d.rotated(_rng.randf_range(-0.6, 0.6) * (1.0 + i * 0.12))
		var q := p + d2 * _rng.randf_range(9.0, 13.0) * T
		var ft: Vector2i = main.world._free_tile(Vector2i(int(q.x / T), int(q.y / T)))
		if ft.x < 0:
			continue
		q = (Vector2(ft) + Vector2(0.5, 0.5)) * T
		if q.distance_to(p) < 6.0 * T or (not film_on and not _good(q)):
			continue
		nxt = q
		hunt["dir"] = (q - p).normalized()
		break
	if nxt == Vector2.INF:                           # no way on: the beast is right here, and awake
		_lair(p + Vector2(60, -20), false)
		return
	var tr := Trail.new()
	tr.position = p
	tr.to = nxt - p
	tr.z_index = -1
	main.world._entities.add_child(tr)
	_marks.append(tr)
	hunt["at"] = nxt
	hunt["cold"] = COLD
	if leg >= LEGS:
		_lair(nxt, true)
	else:
		_sign(nxt)


## the beast, at the end of the trail
func _lair(p: Vector2, asleep: bool) -> void:
	var lv: int = hunt["lv"]
	var c = main._spawn_enemy(str(hunt["kind"]), p, lv)
	c.display_name = str(hunt["name"])
	c.elite = true
	c.hp_max = roundf(c.hp_max * 3.5)
	c.hp = c.hp_max
	c.dmg *= 1.2
	c.add_affix("Hulking")
	c.set_meta("chief", true)
	c.set_meta("marked", true)
	c.set_meta("hunted", true)
	c.scale = Vector2(1.25, 1.25)
	hunt["node"] = c
	hunt["asleep"] = asleep
	hunt["near"] = 0.0
	hunt["last_hp"] = c.hp
	if asleep:
		c.set_meta("asleep", true)                  # the watch and the party leave a sleeping beast be
		c.set_process(false)                         # it sleeps: it neither sees nor moves until it wakes
	else:
		c.engage()
		play._banner(str(hunt["name"]).to_upper(), "The trail ends here - and it is awake.")


func _beast(delta: float, c) -> void:
	var hp: Vector2 = hero.global_position
	var d: float = hp.distance_to(c.global_position)
	if d > FAR * T or combat.hp <= 0.0:
		c.queue_free()
		_end("The beast has slipped away.")
		return
	_label.visible = not play.menu_open()
	if not hunt["asleep"]:
		_label.text = "%s, the hunted" % hunt["name"]
		return
	_label.text = "%s sleeps at the trail's end: strike first" % hunt["name"]
	_zz -= delta
	if _zz <= 0.0:
		_zz = 1.5
		combat.number(c.global_position + Vector2(8, -c.body_h - 14), "z z", Color(0.75, 0.8, 0.9), false)
	if c.hp < float(hunt["last_hp"]):                # struck in its sleep
		var blow: float = float(hunt["last_hp"]) - c.hp
		c.hp = maxf(1.0, c.hp - blow * 2.0)
		combat.number(c.global_position + Vector2(0, -c.body_h - 30), "AMBUSH!  %d" % int(blow * 3.0), Color(1.0, 0.85, 0.3), true)
		combat.ring(c.global_position, 70.0, Color(1.0, 0.85, 0.4), 0.35, 6.0)
		combat.trauma = minf(1.0, combat.trauma + 0.3)
		combat.sfx("crit", 0.8)
		_wake(c, true)
		return
	if d < 150.0 and combat.hidden_t <= 0.0:
		hunt["near"] += delta
		if float(hunt["near"]) > 1.4:
			_wake(c, false)


func _wake(c, ambushed: bool) -> void:
	hunt["asleep"] = false
	c.remove_meta("asleep")
	c.set_process(true)
	if ambushed:
		c.afflict("stun", 1.5)
	c.engage()
	play._banner(str(hunt["name"]).to_upper(), "You caught it sleeping." if ambushed else "It has smelled you.")
	combat.sfx("warn")


func _on_killed(e) -> void:
	if hunt.is_empty() or e != hunt["node"]:
		return
	var p: Vector2 = e.global_position
	var lv: int = hunt["lv"]
	var xp := 60 + 25 * lv
	var before := rank()
	play.hunts += 1
	play.spill(p + Vector2(0, -6), int((30 + 12 * lv) * 2 * _rng.randf_range(0.9, 1.2)), false)
	combat.give_xp(xp)
	play.loot.give(play.loot.make(lv + 1, "boss" if int(play.hunts) >= 3 else "elite"), p + Vector2(0, -16))
	if play.get("forage") != null:
		play.forage.mats["hide"] += 3
	var now := rank()
	play._banner("THE HUNT IS DONE", "%s is felled   ·   +%d xp, 3 hides, its hoard   ·   hunts: %d%s" % [hunt["name"], xp, play.hunts,
		("   ·   you are now a %s" % now) if now != before else ""])
	combat.ring(p, 160.0, Color(0.85, 1.0, 0.6), 0.8, 10.0)
	hunt = {}
	_clear_marks()
	_label.visible = false
	play.save_game.call_deferred()


func _end(say: String) -> void:
	hunt = {}
	_clear_marks()
	_label.visible = false
	if say != "":
		main._say(say)


## the film: the first sign, the trail under way, or the beast asleep at its end
func film(what: String) -> void:
	film_on = true
	_film_hit = -1
	if not hunt.is_empty() and hunt["node"] != null and is_instance_valid(hunt["node"]):
		hunt["node"].queue_free()
	_end("")
	var hp: Vector2 = hero.global_position
	if what == "sign":
		start(hp + Vector2(130, -30))
		return
	start(hp)
	if hunt.is_empty():
		return
	hunt["dir"] = Vector2(1.0, -0.15).normalized()
	_reach()
	if what in ["beast", "ambush"] and hunt["node"] == null:
		_clear_marks()
		hunt["leg"] = LEGS
		_lair(hp + Vector2(190, -30), true)


## the film's autopilot: stand still, or (for the ambush) run at the sleeping beast and strike; true = take the picture
func film_frame(what: String) -> bool:
	if what != "ambush" or hunt.is_empty() or hunt["node"] == null or not is_instance_valid(hunt["node"]):
		hero.set_move_input(Vector2.ZERO)
		return false
	var c = hunt["node"]
	var to: Vector2 = c.global_position - hero.global_position
	if to.length() > 46.0:
		hero.set_move_input(to.normalized())
	else:
		hero.set_move_input(Vector2.ZERO)
		hero.want_attack()
	if not hunt["asleep"]:
		_film_hit += 1
	return _film_hit >= 12
