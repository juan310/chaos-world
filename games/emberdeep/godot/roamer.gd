extends Node
## Claude, 2026-12-10: a lord walks the land. Once a day, out in the wild, a named lord sets out somewhere 20 to 30
## tiles from the hero and WALKS - it does not wait in a lair. A line under the clock tells how far and which way.
## Come within nine tiles and it is there in the flesh: six times the life of its kind, two marks of an elite, a
## name and a bar. Walk away and it walks on (it keeps its wounds). Leave it for six minutes and it is gone beyond
## the hills until tomorrow. Fell it: a purse, two pieces of gear, ore, and one more on the tally (play.lords_felled).
## main.gd owns it (main.roamer); the day it last set out and the tally are play.gd's, and go in the save.

const NAMES := ["Old Harrow, the Field-Breaker", "The Ashen Stag-King", "Mother Gallows", "Brannoch the Unburied",
	"The Lantern-Eater", "Sir Corvane, Twice-Fallen", "Hunger-of-the-Hollow", "The Cinder Widow"]
const KINDS := ["ratking", "knight", "werewolf", "lich"]
const TOWNS := ["town", "city", "port", "village", "start", "homestead", "castle", "keep", "camp"]
const LIFE := 360.0
const NEAR := 9.0                      # tiles: this close and it stands before you
const FAR := 22.0                      # tiles: this far and it is a rumour again
const PACE := 46.0                     # px a second while it is only a rumour

var main
var combat
var hero
var play
var T := 32.0
var lord := {}                         # pos, dir, left, name, kind, lv, node (the critter, when near), hp (0..1), seen
var _wait := 75.0
var _label: Label
var _rng := RandomNumberGenerator.new()
var _turn_t := 0.0
var film_on := false


func setup(m) -> void:
	main = m
	combat = m.combat
	hero = m.hero
	play = m.play
	T = m.T
	_rng.randomize()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(10, 46)
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.45))
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.05))
	_label.add_theme_constant_override("outline_size", 4)
	_label.visible = false
	layer.add_child(_label)
	combat.killed.connect(_on_killed)


func _near_town(p: Vector2) -> bool:
	for q in play._places:
		if q[1] in TOWNS and p.distance_to(q[2]) < q[3] + 9.0 * T:
			return true
	return false


func _good(p: Vector2) -> bool:
	return not main.world.is_blocked(p) and main._region_at(p) >= 1 and not _near_town(p)


func _process(delta: float) -> void:
	if main == null or (main._film and not film_on):
		return
	if main.indoors():
		_label.visible = false
		return
	if lord.is_empty():
		_label.visible = false
		if main._film or combat.level < 4 or int(play.lord_day) == int(main.day_n) or main.is_night():
			return
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(40.0, 90.0)
			set_out()
		return
	_step(delta)


## a lord sets out 20-30 tiles off (or right at `at`, for the film); false if no good ground was found
func set_out(at := Vector2.INF) -> bool:
	if not lord.is_empty():
		return false
	var hp: Vector2 = hero.global_position
	var p := Vector2.INF
	for i in 40:
		var a := _rng.randf() * TAU
		var q: Vector2 = at if at != Vector2.INF else hp + Vector2(cos(a), sin(a)) * _rng.randf_range(20.0, 30.0) * T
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
	var lv := int(main.world.zone_at(p).get("level", 1)) + 2
	var day := int(main.day_n)
	lord = {"pos": p, "dir": (hp - p).normalized().rotated(_rng.randf_range(-0.9, 0.9)), "left": LIFE,
		"name": NAMES[(day + reg * 3) % NAMES.size()], "kind": KINDS[(day + reg) % KINDS.size()], "lv": lv, "node": null,
		"hp": 1.0, "seen": false}
	play.lord_day = day
	var where: String = main._dir_words(p - hp)
	play._banner("A LORD WALKS THE LAND", "%s, %s.   Hunt it before it is gone." % [lord["name"], where])
	main._say("The ground carries a heavy tread - %s." % where)
	return true


func _step(delta: float) -> void:
	var hp: Vector2 = hero.global_position
	var n = lord["node"]
	if n != null and (not is_instance_valid(n) or n.dead):
		n = null
		lord["node"] = null
	if n != null:                                    # in the flesh: it is where its body is
		lord["pos"] = n.global_position
		lord["hp"] = clampf(n.hp / maxf(1.0, n.hp_max), 0.01, 1.0)
		if n.global_position.distance_to(hp) > FAR * T and str(n.state) in ["wander", "return", "sleep"]:
			n.queue_free()                               # left behind: a rumour again, wounds and all
			lord["node"] = null
	else:
		lord["left"] -= delta
		if lord["left"] <= 0.0:
			main._say("%s has walked on beyond the hills." % lord["name"])
			lord = {}
			_label.visible = false
			return
		_turn_t -= delta
		var d: Vector2 = lord["dir"]
		var nxt: Vector2 = lord["pos"] + d * PACE * delta
		if _turn_t <= 0.0:
			_turn_t = 1.5
			if not _good(nxt + d * 2.0 * T):
				for k in 8:                                  # the way is shut: try the turns, nearest first
					var d2 := d.rotated((0.6 + 0.4 * k) * (1.0 if k % 2 == 0 else -1.0))
					if _good(lord["pos"] + d2 * 2.5 * T):
						d = d2
						break
				lord["dir"] = d
				nxt = lord["pos"]
			elif _rng.randf() < 0.25:
				lord["dir"] = d.rotated(_rng.randf_range(-0.5, 0.5))
		lord["pos"] = nxt
		if nxt.distance_to(hp) < NEAR * T:
			_appear()
	var to: Vector2 = lord["pos"] - hp
	_label.visible = not play.menu_open()
	_label.text = "%s walks the land: %d tiles, %s" % [lord["name"], int(to.length() / T), main._dir_words(to)]


func _appear() -> void:
	var p: Vector2 = lord["pos"]
	var ft: Vector2i = main.world._free_tile(Vector2i(int(p.x / T), int(p.y / T)))
	if ft.x >= 0:
		p = (Vector2(ft) + Vector2(0.5, 0.5)) * T
	var c = main._spawn_enemy(str(lord["kind"]), p, int(lord["lv"]))
	c.display_name = str(lord["name"])
	c.elite = true
	c.hp_max = roundf(c.hp_max * 6.0)
	c.hp = maxf(1.0, c.hp_max * float(lord["hp"]))
	c.dmg *= 1.3
	c.add_affix("Ironclad")
	c.add_affix("Swift" if int(lord["lv"]) % 2 == 0 else "Vampiric")
	c.set_meta("chief", true)
	c.set_meta("marked", true)
	c.set_meta("roamer", true)
	c.scale = Vector2(1.35, 1.35)
	c.modulate = Color(1.25, 0.95, 0.8)
	lord["node"] = c
	if not lord["seen"]:
		lord["seen"] = true
		play._banner(str(lord["name"]).to_upper(), "It has seen you.")
		combat.sfx("gong", 0.7)
		combat.trauma = minf(1.0, combat.trauma + 0.3)


func _on_killed(e) -> void:
	if lord.is_empty() or e != lord["node"]:
		return
	var p: Vector2 = e.global_position
	var lv: int = lord["lv"]
	var xp := 120 + 40 * lv
	play.spill(p + Vector2(0, -6), int((40 + 16 * lv) * 3 * _rng.randf_range(0.9, 1.2)), true)
	combat.give_xp(xp)
	play.loot.give(play.loot.make(lv + 1, "boss"), p + Vector2(-20, 0))
	play.loot.give(play.loot.make(lv + 1, "big"), p + Vector2(20, 0))
	if play.get("forage") != null:
		play.forage.mats["ore"] += 4
	play.lords_felled += 1
	play._banner("%s IS FELLED" % str(lord["name"]).get_slice(",", 0).to_upper(),
		"+%d xp   ·   its hoard, two pieces of gear, 4 ore   ·   lords felled: %d" % [xp, play.lords_felled])
	combat.ring(p, 200.0, Color(1.0, 0.8, 0.5), 0.9, 12.0)
	combat.screen_flash(Color(1.0, 0.9, 0.7, 0.4), 0.5)
	lord = {}
	_label.visible = false
	play.save_game.call_deferred()


## the film: a lord right there, or the rumour of one
func film(what: String) -> void:
	film_on = true
	if not lord.is_empty() and lord["node"] != null and is_instance_valid(lord["node"]):
		lord["node"].queue_free()                # the film asks twice: never two lords at once
	lord = {}
	if what == "near":
		set_out(hero.global_position + Vector2(150, -20))
	else:
		set_out(hero.global_position + Vector2(26.0 * T, -9.0 * T))
