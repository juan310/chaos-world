extends Node
## Claude, 2026-12-10: night sieges.
##   * people.gd already lets two or three of the night's kin wander in at the gates. A SIEGE is the night coming in
##     earnest: when the hero is in or by a town after dark, the bells may ring (at most once a night, level 3 and up)
##   * three waves come in at one gate and walk for the square; the last brings a named captain with a bar
##   * break all three and the town pays: gold from its purse, experience, a piece of gear, full flasks, renown
##   * walk away, fall, or let the dawn come and the raiders slip off; nothing is lost but the reward
## main.gd owns it (after hunt.gd); play.gd keeps the count (`sieges`, saved as "sieges").

const WAVES := 3
const KINDS := ["town", "city", "port", "castle", "keep", "village"]
const CAPTAINS := ["Varr, Breaker of Gates", "The Tallow Duke", "Maggrith Nine-Fingers", "Osk the Unshriven", "The Lady of Rust"]
const SLOW := 150.0                    # seconds: a wave that drags this long is counted beaten (stragglers lost in the streets)
const COL := Color(1.0, 0.55, 0.35)

var main
var combat
var hero
var play
var T := 32.0
var siege := {}                        # name, at, radius, from, reg, lv, wave, state ("between" / "fight"), pause, foes, t
var film_on := false
var _night := -1                       # the night that has had its roll
var _wait := 30.0
var _hud: Control
var _rng := RandomNumberGenerator.new()


func setup(m) -> void:
	main = m
	combat = m.combat
	hero = m.hero
	play = m.play
	T = m.T
	_rng.randomize()
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.draw.connect(_draw_hud)
	layer.add_child(_hud)


## the night's own number: the evening and the small hours after it are one night
func _night_key() -> int:
	return int(main.day_n) if main.day_t * 24.0 >= 12.0 else int(main.day_n) - 1


func _town_here() -> Array:
	var hp: Vector2 = hero.global_position
	for q in play._places:
		if q[1] in KINDS and hp.distance_to(q[2]) < q[3] + 6.0 * T:
			return q
	return []


func _process(delta: float) -> void:
	if main == null or (main._film and not film_on):
		return
	_hud.queue_redraw()
	if main.indoors():                              # the world waits while the party is under a roof
		return
	if siege.is_empty():
		if main._film or not main.is_night() or int(combat.level) < 3 or _night == _night_key():
			return
		var q := _town_here()
		if q.is_empty():
			return
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(20.0, 45.0)
			_night = _night_key()
			if _rng.randf() < 0.6 * main.wick.raid_rate(q[0]):
				begin(q)
		return
	_step(delta)


## the bells ring for the town `q` (a row of play._places); false if no way in was found
func begin(q: Array) -> bool:
	if not siege.is_empty():
		return false
	var at: Vector2 = q[2]
	var hp: Vector2 = hero.global_position
	var from := Vector2.INF
	var tw = main.people._towns.get(q[0]) if main.get("people") != null else null
	if tw != null and not (tw["gates"] as Array).is_empty():
		var gates: Array = tw["gates"]
		var gt: Array = gates[_rng.randi() % gates.size()]
		from = gt[0] + gt[1] * 6.0 * T
	for i in 30:
		if from != Vector2.INF and not main.world.is_blocked(from) and from.distance_to(hp) > 7.0 * T:
			break
		var a := _rng.randf() * TAU
		var p := at + Vector2(cos(a), sin(a)) * (float(q[3]) + 4.0 * T)
		var ft: Vector2i = main.world._free_tile(Vector2i(int(p.x / T), int(p.y / T)))
		from = (Vector2(ft) + Vector2(0.5, 0.5)) * T if ft.x >= 0 else Vector2.INF
	if from == Vector2.INF or main.world.is_blocked(from):
		return false
	var reg: int = maxi(1, int(q[4]))
	siege = {"name": str(q[0]), "at": at, "radius": float(q[3]), "from": from, "reg": reg,
		"lv": maxi(int(main.world.zone_at(at).get("level", 1)) + 1, int(combat.level) - 2), "wave": 0, "state": "between",
		"pause": 5.0, "foes": [], "t": 0.0}
	var side: String = main._dir_words(from - at).get_slice(" to the ", 1)
	play._banner("THE BELLS RING", "%s is besieged from the %s.   Three waves: hold with the watch." % [q[0], side])
	main._say("Bells! The night comes for %s, from the %s." % [q[0], side])
	combat.sfx("gong", 1.2)
	combat.sfx("gong", 0.9, -4.0)
	combat.screen_flash(Color(1.0, 0.5, 0.3, 0.25), 0.5)
	return true


func _alive() -> int:
	var n := 0
	for f in siege["foes"]:
		if is_instance_valid(f) and not f.dead:
			n += 1
	return n


func _step(delta: float) -> void:
	var hp: Vector2 = hero.global_position
	if combat.hp <= 0.0:
		_end(false, "")
		return
	if hp.distance_to(siege["at"]) > float(siege["radius"]) + 45.0 * T:
		_end(false, "You left %s to its night. The raiders take what they came for and go." % siege["name"])
		return
	if not main.is_night() and not film_on:
		_end(false, "Dawn. What is left of the raiders slips away from %s." % siege["name"])
		return
	match str(siege["state"]):
		"between":
			siege["pause"] -= delta
			if float(siege["pause"]) <= 0.0:
				_wave()
		"fight":
			siege["t"] += delta
			if _alive() == 0 or float(siege["t"]) > SLOW:
				for f in siege["foes"]:                 # stragglers of a wave that dragged
					if is_instance_valid(f) and not f.dead:
						f.queue_free()
				siege["foes"].clear()
				if int(siege["wave"]) >= WAVES:
					_end(true, "")
				else:
					siege["state"] = "between"
					siege["pause"] = 4.0
					main._say("Wave %d of %d broken. They come again..." % [siege["wave"], WAVES])


func _wave() -> void:
	var from: Vector2 = siege["from"]
	var at: Vector2 = siege["at"]
	var lv: int = siege["lv"]
	var reg: int = siege["reg"]
	siege["wave"] += 1
	siege["state"] = "fight"
	siege["t"] = 0.0
	var wave: int = siege["wave"]
	var n := 3 + 2 * wave
	for i in n:
		var kind: String = main._kind_for(reg, _rng.randi() % 3, true)
		if i == 0:
			kind = main.special_for(reg, wave)       # each wave has one with a job of its own
		elif main.is_elite_kind(kind):
			kind = "zombie" if _rng.randf() < 0.5 else "ghoul"
		var pos: Vector2 = from + Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-50, 50))
		if main.world.is_blocked(pos):
			pos = from
		var e = main._spawn_enemy(kind, pos, lv)
		e.home = at
		e.calm()                                     # it walks in toward the square
		siege["foes"].append(e)
	if wave == WAVES:
		var c = main._spawn_enemy("ratking" if reg in [1, 2, 6] else "knight", from, lv + 1)
		c.display_name = CAPTAINS[(int(main.day_n) + reg) % CAPTAINS.size()]
		c.elite = true
		c.hp_max = roundf(c.hp_max * 2.5)
		c.hp = c.hp_max
		c.dmg *= 1.15
		c.set_meta("chief", true)
		c.set_meta("marked", true)
		c.scale = Vector2(1.2, 1.2)
		c.modulate = Color(1.25, 0.9, 0.8)
		c.home = at
		c.calm()
		siege["foes"].append(c)
		play._banner(str(c.display_name).to_upper(), "The last wave, and the one who leads it.")
	combat.ring(from, 120.0, COL, 0.5, 8.0)
	combat.sfx("warn")
	main._say("Wave %d of %d at the gate!" % [wave, WAVES])


func _end(won: bool, say: String) -> void:
	for f in siege["foes"]:
		if is_instance_valid(f) and not f.dead:
			f.queue_free()
	if won:
		var lv: int = siege["lv"]
		var gold := 100 + 40 * lv
		var xp := 100 + 30 * lv
		play.sieges += 1
		play.add_gold(gold)
		combat.give_xp(xp)
		play.loot.give(play.loot.make(lv + 1, "boss"), hero.global_position + Vector2(0, -24))
		play.potions = play.potion_max
		if main.get("society") != null:
			main.society.add_renown(12, "the siege of %s broken" % siege["name"])
		play._banner("%s STANDS" % str(siege["name"]).to_upper(),
			"+%d gold from the town's purse, +%d xp   ·   the healers fill your flasks   ·   sieges broken: %d" % [gold, xp, play.sieges])
		combat.ring(hero.global_position, 200.0, Color(1.0, 0.9, 0.6), 0.9, 12.0)
		combat.screen_flash(Color(1.0, 0.9, 0.7, 0.35), 0.5)
		combat.sfx("level")
		play.save_game.call_deferred()
	elif say != "":
		main._say(say)
	siege = {}


func _draw_hud() -> void:
	if siege.is_empty() or main.indoors():
		return
	var f := ThemeDB.fallback_font
	var vp := _hud.get_viewport_rect().size
	var line := ""
	if str(siege["state"]) == "between":
		line = "SIEGE OF %s   ·   wave %d of %d comes" % [str(siege["name"]).to_upper(), int(siege["wave"]) + 1, WAVES]
	else:
		line = "SIEGE OF %s   ·   wave %d / %d   ·   %d left" % [str(siege["name"]).to_upper(), siege["wave"], WAVES, _alive()]
	_hud.draw_string(f, Vector2(0, 132), line, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 18, COL)
	if str(siege["state"]) != "fight":
		return
	# an arrow to the nearest raider that is off the screen
	var xf: Transform2D = _hud.get_viewport().get_canvas_transform()
	var r := Rect2(Vector2(70, 70), vp - Vector2(140, 200))
	var best = null
	var bd := 1e9
	for e in siege["foes"]:
		if is_instance_valid(e) and not e.dead:
			var d: float = e.global_position.distance_to(hero.global_position)
			if d < bd:
				bd = d
				best = e
	if best == null:
		return
	var sp: Vector2 = xf * best.global_position
	if r.has_point(sp):
		return
	var mid := r.get_center()
	var dir := (sp - mid).normalized()
	var k := 1e9
	if absf(dir.x) > 0.001:
		k = minf(k, (r.size.x * 0.5) / absf(dir.x))
	if absf(dir.y) > 0.001:
		k = minf(k, (r.size.y * 0.5) / absf(dir.y))
	var at := mid + dir * k
	var side := dir.orthogonal()
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 160.0)
	_hud.draw_colored_polygon(PackedVector2Array([at + dir * 20.0, at - dir * 11.0 + side * 15.0, at - dir * 11.0 - side * 15.0]),
		Color(COL.r, COL.g, COL.b, pulse))


## the film: the bells, a wave in the streets, or the captain's wave
func film(what: String) -> void:
	film_on = true
	if not siege.is_empty():
		_end(false, "")
	var q := _town_here()
	if q.is_empty():
		return
	begin(q)
	if siege.is_empty():
		return
	if what != "bells":
		siege["from"] = hero.global_position + Vector2(260, -40)
		siege["pause"] = 0.3
	if what == "captain":
		siege["wave"] = WAVES - 1
