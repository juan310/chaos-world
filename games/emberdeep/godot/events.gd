extends Node
## Claude, 2026-12-07: things that happen in the world by themselves. First of them: Gloam rifts.
##   * on a dark night, out in the wilds (never in a town), a rift of the Gloam tears open a short walk from the hero:
##     a violet wound in the ground with a crack of light standing out of it, told by a banner, an arrow and a clock
##   * walk up to it and it spews three waves of the land's own monsters; the last brings a named Gloamspawn chief
##   * clear all three and it seals: a burst of gold, a potion, experience, and one more in the journal's count
##   * left alone it closes by itself after three minutes, or at dawn; walk far off mid-fight and it swallows its own

const LIFE := 180.0                    # seconds an untouched rift stays open
const WAVES := 3
const NEAR := 6.0                      # tiles: this close and the waves begin
const ARC := Color(0.72, 0.35, 1.0)
const TOWNS := ["town", "city", "port", "village", "start", "homestead", "castle"]

var main
var combat
var hero
var play
var T := 32.0
var rift := {}                         # pos, left, wave, state ("open" / "between" / "fight"), foes, node, light, lv, region
var _wait := 30.0                      # seconds of night before the next rift may open
var _hud: Control
var _rng := RandomNumberGenerator.new()
var _film_on := false
var _film_t := 0


class Rift extends Node2D:
	var t := 0.0
	var size := 0.0                    # grows as it opens, shrinks as it seals
	var hot := false                   # its waves are coming: it turns faster

	func _process(delta: float) -> void:
		t += delta * (2.2 if hot else 1.0)
		queue_redraw()

	func _draw() -> void:
		var s := size
		if s <= 0.01:
			return
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 62.0 * s, Color(0.3, 0.06, 0.42, 0.5))
		draw_circle(Vector2.ZERO, 46.0 * s, Color(0.07, 0.0, 0.11, 0.96))
		for i in 3:
			var r := (18.0 + i * 13.0) * s
			var a0 := t * (1.6 + i * 0.7) * (1.0 if i % 2 == 0 else -1.0)
			draw_arc(Vector2.ZERO, r, a0, a0 + 4.2, 28, Color(0.8, 0.45, 1.0, 0.9 - i * 0.22), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var h := (96.0 + 10.0 * sin(t * 3.0)) * s
		var w := (9.0 + 3.0 * sin(t * 5.0)) * s
		draw_colored_polygon(PackedVector2Array([Vector2(0, -h), Vector2(w, -h * 0.5), Vector2(0, 0), Vector2(-w, -h * 0.5)]),
			Color(0.82, 0.55, 1.0, 0.85))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -h * 0.9), Vector2(w * 0.4, -h * 0.5), Vector2(0, -h * 0.1),
			Vector2(-w * 0.4, -h * 0.5)]), Color(1.0, 0.95, 1.0, 0.9))
		for i in 7:
			var u := fposmod(t * 0.55 + i / 7.0, 1.0)
			var x := sin(i * 2.3 + t) * 34.0 * s
			draw_circle(Vector2(x, -u * 120.0 * s), 2.6 * (1.0 - u) + 0.5, Color(0.85, 0.55, 1.0, 1.0 - u))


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


func _process(delta: float) -> void:
	if main == null or (main._film and not _film_on):
		return
	_hud.queue_redraw()
	if main.indoors():                              # the world waits while the party is indoors
		return
	var night: float = main._sky()[1]
	if rift.is_empty():
		if night > 0.7 and not main._film:
			_wait -= delta
			if _wait <= 0.0:
				_wait = _rng.randf_range(50.0, 110.0)
				open_rift()
		return
	_step(delta, night)


func _near_town(p: Vector2) -> bool:
	for q in play._places:
		if q[1] in TOWNS and p.distance_to(q[2]) < q[3] + 10.0 * T:
			return true
	return false


## a rift opens somewhere 15-25 tiles off (or right at `at`, for the film); false if no good ground was found
func open_rift(at := Vector2.INF) -> bool:
	if not rift.is_empty():
		return false
	var hp: Vector2 = hero.global_position
	var p := Vector2.INF
	for i in 40:
		var a := _rng.randf() * TAU
		var q: Vector2 = at if at != Vector2.INF else hp + Vector2(cos(a), sin(a)) * _rng.randf_range(15.0, 25.0) * T
		var ft: Vector2i = main.world._free_tile(Vector2i(int(q.x / T), int(q.y / T)))
		if ft.x < 0:
			continue
		q = (Vector2(ft) + Vector2(0.5, 0.5)) * T
		if main.world.is_blocked(q) or (at == Vector2.INF and _near_town(q)) or main._region_at(q) < 1:
			continue
		p = q
		break
	if p == Vector2.INF:
		return false
	var reg: int = main._region_at(p)
	var lv := int(main.world.zone_at(p).get("level", 1)) + 1
	var n := Rift.new()
	n.position = p
	main.world._entities.add_child(n)
	var g := Sprite2D.new()                          # its glow above the night's dark, so it reads from afar
	g.texture = play._glow
	g.material = play._add
	g.modulate = Color(0.75, 0.4, 1.0, 0.55)
	g.scale = Vector2(5.0, 4.0)
	g.position = Vector2(0, -40)
	g.z_as_relative = false
	g.z_index = 44
	n.add_child(g)
	n.create_tween().tween_property(n, "size", 1.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var light := [p + Vector2(0, -30), 280.0, Color(0.72, 0.38, 1.0), 1.0, 0.25]
	main._lights.append(light)
	rift = {"pos": p, "left": LIFE, "wave": 0, "state": "open", "foes": [], "node": n, "light": light, "lv": lv,
		"region": reg, "pause": 0.0}
	var where: String = main._dir_words(p - hp)
	play._banner("A GLOAM RIFT OPENS", "%s%s.   Seal it: three waves, then its hoard." % [where.substr(0, 1).to_upper(), where.substr(1)])
	main._say("The Gloam tears the night open - %s." % where)
	combat.screen_flash(Color(0.5, 0.2, 0.8, 0.3), 0.5)
	return true


func _alive() -> int:
	var n := 0
	for f in rift["foes"]:
		if is_instance_valid(f) and not f.dead:
			n += 1
	return n


func _step(delta: float, night: float) -> void:
	var p: Vector2 = rift["pos"]
	var d: float = hero.global_position.distance_to(p)
	match str(rift["state"]):
		"open":
			rift["left"] -= delta
			if rift["left"] <= 0.0 or (night < 0.3 and not _film_on):
				_close(false)
				return
			if d < NEAR * T and combat.hp > 0.0:
				rift["state"] = "between"
				rift["pause"] = 0.8
				rift["node"].hot = true
				main._say("The rift spews out the Gloam's creatures!")
		"between":
			rift["pause"] -= delta
			if rift["pause"] <= 0.0:
				_wave()
		"fight":
			if _alive() == 0:
				if rift["wave"] >= WAVES:
					_close(true)
				else:
					rift["state"] = "between"
					rift["pause"] = 2.5
					main._say("Wave %d of %d beaten - the rift heaves again..." % [rift["wave"], WAVES])
			elif d > 40.0 * T:
				_close(false)


func _wave() -> void:
	var p: Vector2 = rift["pos"]
	var lv: int = rift["lv"]
	var reg: int = rift["region"]
	rift["wave"] += 1
	rift["state"] = "fight"
	var wave: int = rift["wave"]
	var n := 2 + wave + (1 if lv > 12 else 0)
	for i in n:
		var a := TAU * i / n + _rng.randf() * 0.5
		var at: Vector2 = p + Vector2(cos(a), sin(a) * 0.7) * _rng.randf_range(44.0, 92.0)
		if main.world.is_blocked(at):
			at = p + Vector2(_rng.randf_range(-24.0, 24.0), 22.0)
		var k: String = main._kind_for(reg, _rng.randi() % 3)
		if k == "warden":
			k = "shade"
		var e = main._spawn_enemy(k, at, lv)
		e.engage()
		combat.burst(at, ARC, 10, 16.0, true)
		rift["foes"].append(e)
	if wave == WAVES:                                # the last wave brings its chief, with a name and a bar
		var ek := "ratking" if reg in [1, 2, 6] else "knight"
		var c = main._spawn_enemy(ek, p + Vector2(0, 34), lv + 1)
		c.display_name = "Gloamspawn " + str(c.display_name)
		c.hp_max *= 1.8
		c.hp = c.hp_max
		c.set_meta("chief", true)
		c.modulate = Color(1.15, 0.85, 1.25)
		c.engage()
		rift["foes"].append(c)
	combat.ring(p, 130.0, ARC, 0.5, 8.0)
	combat.trauma = minf(1.0, combat.trauma + 0.25)
	main._say("Wave %d of %d!" % [wave, WAVES])


func _close(won: bool) -> void:
	var p: Vector2 = rift["pos"]
	var n = rift["node"]
	main._lights.erase(rift["light"])
	if won:
		var lv: int = rift["lv"]
		var xp := 80 + 25 * lv
		play.spill(p + Vector2(0, -6), int((30 + 12 * lv) * 3 * _rng.randf_range(0.9, 1.2)), true)
		combat.give_xp(xp)
		play.loot.give(play.loot.make(lv + 1, "rift"), p)       # Claude, 2026-12-07: a piece of gear from the rift
		play.rifts += 1
		play._banner("RIFT SEALED", "+%d xp   ·   its hoard spills out   ·   rifts sealed: %d" % [xp, play.rifts])
		combat.ring(p, 220.0, Color(1.0, 0.85, 1.0), 0.9, 14.0)
		combat.burst(p, ARC, 60, 60.0, true)
		combat.screen_flash(Color(0.9, 0.8, 1.0, 0.4), 0.5)
		play.save_game()
	else:
		for f in rift["foes"]:                       # what it spewed goes back into the Gloam with it
			if is_instance_valid(f) and not f.dead:
				f.queue_free()
		main._say("The Gloam rift closes.")
	if is_instance_valid(n):
		var tw: Tween = n.create_tween()
		tw.tween_property(n, "size", 0.0, 0.6).set_ease(Tween.EASE_IN)
		tw.tween_callback(n.queue_free)
	rift = {}


# ------------------------------------------------------------------------------------------------ the HUD
func _draw_hud() -> void:
	if rift.is_empty() or main.indoors():
		return
	var c := _hud
	var f := ThemeDB.fallback_font
	var vp := c.get_viewport_rect().size
	var p: Vector2 = rift["pos"]
	var line := ""
	if str(rift["state"]) == "open":
		var s := int(ceilf(float(rift["left"])))
		line = "GLOAM RIFT   ·   closes in %d:%02d   ·   %s" % [s / 60, s % 60, main._dir_words(p - hero.global_position)]
	else:
		line = "GLOAM RIFT   ·   wave %d / %d   ·   %d left" % [rift["wave"], WAVES, _alive()]
	c.draw_string(f, Vector2(0, 108), line, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 18, Color(0.85, 0.65, 1.0))
	var xf: Transform2D = c.get_viewport().get_canvas_transform()
	var sp: Vector2 = xf * (p + Vector2(0, -40))
	var r := Rect2(Vector2(70, 70), vp - Vector2(140, 200))
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 160.0)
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
	c.draw_colored_polygon(PackedVector2Array([at + dir * 20.0, at - dir * 11.0 + side * 15.0, at - dir * 11.0 - side * 15.0]),
		Color(ARC.r, ARC.g, ARC.b, pulse))
	var dist := int(p.distance_to(hero.global_position) / T)
	c.draw_string(f, at - dir * 36.0 + Vector2(-40, 6), "rift %d" % dist, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, Color(0.9, 0.75, 1.0))


# ------------------------------------------------------------------------------------------------ the film
## Claude, 2026-12-07: set a rift up for a film shot: "open" (far off, with the arrow), "fight", "chief", "sealed"
func film_setup(f: Dictionary) -> void:
	film_reset()
	_film_on = true
	_film_t = 0
	combat.hp_max = 400.0
	combat.hp = 400.0
	var hp: Vector2 = hero.global_position
	var what := str(f["rift"])
	if what == "open":
		open_rift(hp + Vector2(30.0 * T, -6.0 * T))
		return
	open_rift(hp + Vector2(4.0 * T, -1.0 * T))
	if rift.is_empty():
		return
	if what == "chief":
		rift["wave"] = WAVES - 1
		rift["state"] = "between"
		rift["pause"] = 0.3
	elif what == "sealed":
		rift["wave"] = WAVES
		rift["state"] = "fight"


func film_frame(f: Dictionary) -> bool:
	_film_t += 1
	var what := str(f["rift"])
	if what == "open":
		hero.set_move_input(Vector2.ZERO)
		return _film_t >= 90
	if what == "sealed":
		hero.set_move_input(Vector2.ZERO)
		return _film_t >= 50
	var foe = null
	var fd := 1e9
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead:
			var d: float = e.global_position.distance_to(hero.global_position)
			if d < fd:
				fd = d
				foe = e
	if foe != null and _film_t > 30:
		var to: Vector2 = foe.global_position - hero.global_position
		if to.length() > 48.0:
			hero.set_move_input(to.normalized() * 0.9)
		else:
			hero.set_move_input(Vector2.ZERO)
			if _film_t % 14 == 0:
				hero.want_attack()
	if what == "chief":
		return _film_t >= 160
	return _film_t >= 170


func film_reset() -> void:
	if not rift.is_empty():
		var keep: int = play.rifts
		_close(false)
		play.rifts = keep
	_film_on = false
