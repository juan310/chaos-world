extends Node
## Claude, 2026-12-10: things to do between fights.
##   * Gathering: herb patches and ore veins grow all over the world (the same spots each day; picked ones come back
##     at dawn). Walk over one to take it. Beasts leave hides, the dead and the cults leave ash, elites carry ore.
##   * Camp (Y, outdoors, no foe on you): brew a potion from herbs, hone the blade with ore, cook a stew from hides,
##     draw an ash ward. No shop needed; the smith and the priest still do it for gold.
##   * Treasure maps: now and then a foe carries one. It names a spot in the land; go there and the earth gives up a
##     hoard. One map at a time.
## play.gd owns it (setup, save, keys); main.gd is only asked where the hero is and whether a tile is free.

const CELL := 9                        # tiles: one chance of a patch per 9x9 tiles
const NAMES := {"herb": "herbs", "ore": "ore", "hide": "hides", "ash": "ash"}
const BEASTS := ["rat", "wolf", "bat", "spider", "werewolf", "ratking", "charger", "brood", "spiderling", "ghoul", "gargoyle"]

var play
var main
var combat
var hero
var mats := {"herb": 0, "ore": 0, "hide": 0, "ash": 0}
var map := {}                          # {"x", "y", "lv"}: the spot a treasure map names ({} = no map)
var stew_t := 0.0                      # a hunter's stew: health comes back slowly
var _taken := {}                       # patch key -> the day it was picked
var _nodes := {}                       # patch key -> its node
var _none := {}                        # keys that hold nothing (water, walls)
var _scan := 0.0
var _mark: Node2D                      # the X on the ground
var _label: Label
var _film_show := false                # the film asks to see it at work


func setup(p) -> void:
	play = p
	main = p.main
	combat = p.combat
	hero = p.hero
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(10, 30)
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.05))
	_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(_label)


func save_state() -> Dictionary:
	var keys: Array = []
	for k in _taken:
		if int(_taken[k]) == int(main.day_n):
			keys.append(k)
	return {"mats": mats, "map": map, "taken": keys, "day": int(main.day_n), "stew": stew_t}


func load_state(d) -> void:
	if typeof(d) != TYPE_DICTIONARY:
		return
	for k in mats:
		mats[k] = int(d.get("mats", {}).get(k, 0))
	map = d.get("map", {}) if typeof(d.get("map")) == TYPE_DICTIONARY else {}
	stew_t = float(d.get("stew", 0.0))
	_taken.clear()
	for k in d.get("taken", []):
		_taken[str(k)] = int(d.get("day", 0))


func _process(delta: float) -> void:
	if main == null or hero == null:
		return
	if stew_t > 0.0:
		stew_t -= delta
		if combat.hp > 0.0 and combat.hp < combat.hp_max:
			combat.hp = minf(combat.hp_max, combat.hp + combat.hp_max * 0.012 * delta)
	var out: bool = not main.indoors() and (not main.get("_film") or _film_show)
	_label.visible = out and not map.is_empty() and not play.menu_open()
	if not out:
		return
	if not map.is_empty():
		var to: Vector2 = Vector2(float(map["x"]), float(map["y"])) - hero.global_position
		_label.text = "Treasure map:  %d tiles, %s" % [int(to.length() / main.T), main._dir_words(to).get_slice(" to the ", 1)]
		_map_step(to)
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.4
		_patches()
	for k in _nodes.keys():
		var n = _nodes[k]
		if is_instance_valid(n) and n.position.distance_to(hero.global_position) < 26.0:
			_gather(k, n)


# ------------------------------------------------------------------------------------------------ gathering
func _patches() -> void:
	var T: float = main.T
	var hc := Vector2i(int(floor(hero.global_position.x / (CELL * T))), int(floor(hero.global_position.y / (CELL * T))))
	for k in _nodes.keys():
		var n = _nodes[k]
		if not is_instance_valid(n) or n.position.distance_to(hero.global_position) > 6.0 * CELL * T:
			if is_instance_valid(n):
				n.queue_free()
			_nodes.erase(k)
	for cy in range(hc.y - 3, hc.y + 4):
		for cx in range(hc.x - 3, hc.x + 4):
			var key := "%d,%d" % [cx, cy]
			if _nodes.has(key) or _none.has(key) or int(_taken.get(key, -1)) == int(main.day_n):
				continue
			var h := absi(hash("patch" + key))
			if h % 100 >= 26:
				_none[key] = true
				continue
			var at := Vector2((cx * CELL + 1 + (h / 100) % (CELL - 2) + 0.5) * T, (cy * CELL + 1 + (h / 1000) % (CELL - 2) + 0.6) * T)
			if main.world.is_blocked(at) or at.distance_to(hero.global_position) < 40.0:
				if main.world.is_blocked(at):
					_none[key] = true
				continue
			var p := Patch.new()
			p.what = "ore" if (h / 7) % 3 == 0 else "herb"
			p.position = at
			main.world._entities.add_child(p)
			_nodes[key] = p


func _gather(key: String, n: Node2D) -> void:
	var what: String = n.what
	var got := 1 + absi(hash(key + str(main.day_n))) % 3
	mats[what] += got
	play.combat.sfx("pickup")
	_taken[key] = int(main.day_n)
	_nodes.erase(key)
	combat.number(n.global_position + Vector2(0, -26), "+%d %s" % [got, NAMES[what]], Color(0.6, 1.0, 0.6) if what == "herb" else Color(0.8, 0.85, 1.0), false)
	combat.burst(n.global_position + Vector2(0, -8), Color(0.5, 0.9, 0.5) if what == "herb" else Color(0.75, 0.78, 0.9), 8, 12.0, true)
	n.queue_free()


## a foe falls: hides from beasts, ash from the dead and the cults, ore from elites; now and then a treasure map
func on_kill(e) -> void:
	var kind := str(e.get("kind"))
	var at: Vector2 = e.global_position
	if e.get("elite") == true or e.get("boss") == true:
		_give("ore", 2 if not e.boss else 5, at)
	if randf() < 0.35:
		_give("hide" if kind in BEASTS else "ash", 1, at)
	if map.is_empty() and not main.indoors() and randf() < (0.3 if e.get("elite") == true else 0.05):
		_new_map(at, int(e.level))


func _give(what: String, n: int, at: Vector2) -> void:
	mats[what] += n
	combat.number(at + Vector2(randf_range(-14, 14), -34), "+%d %s" % [n, NAMES[what]], Color(0.85, 0.8, 0.65), false)


# ------------------------------------------------------------------------------------------------ treasure maps
func _new_map(from: Vector2, lv: int) -> void:
	var T: float = main.T
	for t in 12:
		var a := randf() * TAU
		var p := from + Vector2(cos(a), sin(a)) * randf_range(45.0, 110.0) * T
		var ft: Vector2i = main.world._free_tile(Vector2i(int(p.x / T), int(p.y / T)))
		if ft.x < 0:
			continue
		var at := (Vector2(ft) + Vector2(0.5, 0.5)) * T
		map = {"x": at.x, "y": at.y, "lv": lv + 2}
		play._banner("A TREASURE MAP", "It marks a spot %s. The line under the clock shows the way." % main._dir_words(at - hero.global_position))
		return


func _map_step(to: Vector2) -> void:
	var at := Vector2(float(map["x"]), float(map["y"]))
	if to.length() < 900.0:
		if _mark == null or not is_instance_valid(_mark):
			_mark = Mark.new()
			_mark.position = at
			_mark.z_index = -1
			main.world._entities.add_child(_mark)
	elif _mark != null and is_instance_valid(_mark):
		_mark.queue_free()
		_mark = null
	if to.length() < 30.0:
		var lv := int(map.get("lv", 3))
		map = {}
		if _mark != null and is_instance_valid(_mark):
			_mark.queue_free()
		_mark = null
		var gold := 60 + 25 * lv
		play.add_gold(gold)
		combat.give_xp(40 + 15 * lv)
		play.loot.give(play.loot.make(lv, "boss"), at + Vector2(0, -20))
		play.loot.give(play.loot.make(lv, "elite"), at + Vector2(24, -10))
		_give("ore", 3, at)
		combat.ring(at, 80.0, Color(1.0, 0.85, 0.4), 0.6, 8.0)
		combat.burst(at, Color(1.0, 0.85, 0.4), 30, 40.0, true)
		play._banner("THE HOARD IS YOURS", "+%d gold, and what lay with it." % gold)
		play.save_game.call_deferred()


# ------------------------------------------------------------------------------------------------ the camp
func camp_menu() -> void:
	if main.indoors():
		play._say("Make camp under the open sky.")
		return
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and not (str(e.get("state")) in ["wander", "return", "sleep"]) \
				and e.global_position.distance_to(hero.global_position) < 500.0:
			play._say("Foes are on you - no time to make camp.")
			return
	var opts: Array = []
	opts.append(["Brew a healing potion   (3 herbs)   you carry %d / %d" % [play.potions, play.potion_max], 0,
		mats["herb"] >= 3 and play.potions < play.potion_max, "call", func(): _make("potion")])
	opts.append(["Hone your blade   (2 ore)   +25% damage for 5 minutes", 0, mats["ore"] >= 2, "call", func(): _make("hone")])
	opts.append(["Cook a hunter's stew   (2 hides, 1 herb)   health comes back for 5 minutes", 0,
		mats["hide"] >= 2 and mats["herb"] >= 1, "call", func(): _make("stew")])
	opts.append(["Draw an ash ward   (3 ash)   a fifth less harm for 5 minutes", 0, mats["ash"] >= 3, "call", func(): _make("ward")])
	if not map.is_empty():
		var to: Vector2 = Vector2(float(map["x"]), float(map["y"])) - hero.global_position
		opts.append(["Read the treasure map:  %d tiles, %s" % [int(to.length() / main.T), main._dir_words(to)], 0, false, "leave", null])
	opts.append(["Break camp", 0, true, "leave", null])
	play._open("Camp      herbs %d   ore %d   hides %d   ash %d" % [mats["herb"], mats["ore"], mats["hide"], mats["ash"]], opts)


func _make(what: String) -> void:
	match what:
		"potion":
			mats["herb"] -= 3
			play.potions += 1
			play._say("You brew a healing potion.")
		"hone":
			mats["ore"] -= 2
			combat.honed_t = 300.0
			play._say("The edge sings. +25% damage for five minutes.")
		"stew":
			mats["hide"] -= 2
			mats["herb"] -= 1
			stew_t = 300.0
			play._say("A hunter's stew. Your health comes back while it warms you.")
		"ward":
			mats["ash"] -= 3
			combat.ward_t = 300.0
			play._say("A ring of ash. You take a fifth less harm for five minutes.")
	combat.ring(hero.global_position, 40.0, Color(1.0, 0.8, 0.4), 0.4, 4.0)
	camp_menu.call_deferred()


## for the film (main.gd): patches at the hero's feet, the camp's menu, a map with its X near by
func film(what: String) -> void:
	_film_show = true
	match what:
		"patches":
			for i in 4:
				var p := Patch.new()
				p.what = "ore" if i % 2 == 1 else "herb"
				p.position = hero.global_position + Vector2(-110 + i * 70, 50 + (i % 2) * 24)
				main.world._entities.add_child(p)
				_nodes["film%d" % i] = p
		"camp":
			mats = {"herb": 7, "ore": 3, "hide": 2, "ash": 1}
			camp_menu()
		"map":
			map = {"x": hero.global_position.x + 130.0, "y": hero.global_position.y + 30.0, "lv": 6}


# ------------------------------------------------------------------------------------------------ what they look like
class Patch extends Node2D:
	var what := "herb"
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if what == "herb":
			for i in 5:
				var a := -PI * 0.5 + (i - 2) * 0.42
				var tip := Vector2(cos(a), sin(a)) * (13.0 + (i % 2) * 4.0)
				draw_line(Vector2.ZERO, tip, Color(0.12, 0.3, 0.14), 4.0)
				draw_line(Vector2.ZERO, tip, Color(0.35, 0.75, 0.35), 2.0)
				draw_circle(tip, 2.4, Color(1.0, 0.75 + 0.2 * pulse, 0.35))
		else:
			var pts := PackedVector2Array([Vector2(-11, 0), Vector2(-8, -10), Vector2(-1, -15), Vector2(8, -11), Vector2(12, 0)])
			draw_colored_polygon(pts, Color(0.36, 0.37, 0.42))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.1, 0.1, 0.13), 2.0)
			draw_line(Vector2(-6, -8), Vector2(-1, -3), Color(0.75, 0.8, 1.0, 0.6 + 0.4 * pulse), 2.0)
			draw_line(Vector2(3, -11), Vector2(7, -5), Color(1.0, 0.8, 0.45, 0.6 + 0.4 * pulse), 2.0)
			draw_circle(Vector2(1, -8), 1.6, Color(1.0, 1.0, 1.0, pulse))


class Mark extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var a := 0.6 + 0.4 * sin(_t * 4.0)
		draw_line(Vector2(-12, -6), Vector2(12, 6), Color(0.1, 0.05, 0.03, 0.9), 6.0)
		draw_line(Vector2(-12, 6), Vector2(12, -6), Color(0.1, 0.05, 0.03, 0.9), 6.0)
		draw_line(Vector2(-12, -6), Vector2(12, 6), Color(1.0, 0.3, 0.2, a), 3.0)
		draw_line(Vector2(-12, 6), Vector2(12, -6), Color(1.0, 0.3, 0.2, a), 3.0)
		draw_arc(Vector2.ZERO, 20.0 + 4.0 * sin(_t * 2.0), 0.0, TAU, 24, Color(1.0, 0.85, 0.4, 0.5 * a), 2.0)
