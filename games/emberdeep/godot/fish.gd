extends Node
## Claude, 2026-12-10: fishing.
##   * make camp (Y) within five tiles of water and the camp offers "Cast a line". The float goes out on the water
##   * wait. It may twitch (a nibble: do nothing). When it PLUNGES - a splash, a "!" and a sound - strike at once with
##     the attack key (J, E, Space, a click, the phone's Attack). Too soon and the fish is gone; too late and it
##     has taken the bait
##   * the catch: fish for the fire (camp: grill one for half your health back), a prize fish the inns pay for, an old
##     lockbox, and once in fifty casts the water's king with a gem in its belly. Rain brings them up sooner; at
##     night the eels bite
##   * a stretch of water gives five catches a day, then goes quiet: try another bank
## Owned by play.gd (play.fish). Fish are a fifth thing in forage.mats; the count and the best weight are saved here.

const REACH := 5                       # tiles from the hero to the water
const PER_SPOT := 5                    # catches a stretch of water gives in a day
const SPOT := 12                       # tiles: the size of a "stretch"
## name, share of 100, fish for the fire, bite window in seconds, heaviest it comes (lb)
const CATCH := [
	["Ash Minnow", 34, 1, 0.75, 2.0], ["Cinder Perch", 24, 1, 0.75, 5.0], ["Lantern Carp", 20, 2, 0.7, 12.0],
	["Saltgrave Pike", 12, 2, 0.55, 30.0], ["lockbox", 8, 0, 0.6, 0.0], ["The King of This Water", 2, 3, 0.45, 80.0]]

var play
var main
var combat
var hero
var active := false
var caught := 0
var best := 0.0                        # the heaviest yet (lb)
var best_name := ""
var _state := ""                       # "wait" / "bite" / "done"
var _t := 0.0                          # seconds in this state
var _bite_at := 0.0
var _nibbles: Array = []               # the seconds at which the float twitches
var _roll: Array = []                  # the CATCH row on the hook
var _float: Node2D
var _label: Label
var _spots := {}                       # "x,y" -> [day, catches]
var _hp0 := 0.0
var film_on := false
var near := false                      # water within reach, looked at once a second (the tutor asks)
var _scan := 0.0
var _film_what := ""


## the line and the float on the water
class Float extends Node2D:
	var from := Vector2.ZERO           # the hero's hand, in this node's own space
	var t := 0.0
	var dip := 0.0                     # 0 riding, 1 pulled under
	var twitch := 0.0

	func _process(delta: float) -> void:
		t += delta
		twitch = maxf(0.0, twitch - delta * 3.0)
		queue_redraw()

	func _draw() -> void:
		var bob := sin(t * 2.4) * 1.5 + dip * 7.0 + twitch * 3.0 * sin(t * 30.0)
		var top := Vector2(0, -6.0 + bob)
		var mid := (from + top) * 0.5 + Vector2(0, 14.0)
		var pts := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			pts.append(from.lerp(mid, u).lerp(mid.lerp(top, u), u))
		draw_polyline(pts, Color(0.92, 0.9, 0.82, 0.8), 1.2)
		for i in 2:                                  # rings on the water
			var u := fposmod(t * 0.6 + i * 0.5, 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
			draw_arc(Vector2.ZERO, 5.0 + u * (16.0 + 14.0 * dip), 0.0, TAU, 20, Color(0.85, 0.95, 1.0, (0.5 + 0.4 * dip) * (1.0 - u)), 1.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if dip < 0.9:
			draw_circle(top + Vector2(0, 2), 3.6, Color(0.95, 0.95, 0.9))
			draw_circle(top + Vector2(0, -1), 3.2, Color(0.9, 0.25, 0.2))
			draw_line(top + Vector2(0, -4), top + Vector2(0, -9), Color(0.2, 0.15, 0.12), 1.5)


func setup(p) -> void:
	play = p
	main = p.main
	combat = p.combat
	hero = p.hero
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.position = Vector2(-260, -190)
	_label.custom_minimum_size = Vector2(520, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	_label.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.08))
	_label.add_theme_constant_override("outline_size", 6)
	_label.visible = false
	layer.add_child(_label)


func save_state() -> Dictionary:
	return {"caught": caught, "best": best, "name": best_name}


func load_state(d) -> void:
	if typeof(d) != TYPE_DICTIONARY:
		return
	caught = int(d.get("caught", 0))
	best = float(d.get("best", 0.0))
	best_name = str(d.get("name", ""))


# ------------------------------------------------------------------------------------------------ the water
## the nearest water within `reach` tiles of the hero (Vector2.INF if there is none)
func water_near(reach := REACH) -> Vector2:
	if main == null or main.world == null or not main.world.has_method("water_at"):
		return Vector2.INF
	var T: float = main.T
	var hp: Vector2 = hero.global_position
	for r in range(1, reach + 1):
		for i in 16:
			var a := TAU * i / 16.0
			var q := hp + Vector2(cos(a), sin(a)) * r * T
			if main.world.water_at(q) > 0:
				return q + Vector2(cos(a), sin(a)) * 0.4 * T
	return Vector2.INF


func _spot_key(p: Vector2) -> String:
	var T: float = main.T
	return "%d,%d" % [int(floor(p.x / (SPOT * T))), int(floor(p.y / (SPOT * T)))]


func _left_here(p: Vector2) -> int:
	var s = _spots.get(_spot_key(p))
	if s == null or int(s[0]) != int(main.day_n):
		return PER_SPOT
	return maxi(0, PER_SPOT - int(s[1]))


## the camp's line for it: [text, enabled]
func camp_line() -> Array:
	var w := water_near()
	if w == Vector2.INF:
		return ["Cast a line   (no water within %d tiles)" % REACH, false]
	if _left_here(w) <= 0:
		return ["Cast a line   (this water has gone quiet today: try another bank)", false]
	return ["Cast a line   (wait for the float to plunge, then strike with J)", true]


# ------------------------------------------------------------------------------------------------ a cast
func cast() -> void:
	if active:
		return
	var w := water_near()
	if w == Vector2.INF or _left_here(w) <= 0:
		play._say("There is no water to fish here.")
		return
	_begin(w)


func _begin(w: Vector2) -> void:
	active = true
	_state = "wait"
	_t = 0.0
	_hp0 = combat.hp
	var total := 0
	for c in CATCH:
		total += int(c[1])
	var roll := randi() % total
	for c in CATCH:
		roll -= int(c[1])
		if roll < 0:
			_roll = c
			break
	var quick: bool = play.get("weather") != null and play.weather.kind in ["rain", "storm"]
	_bite_at = randf_range(2.5, 6.5) * (0.6 if quick else 1.0)
	_nibbles.clear()
	for i in randi() % 3:
		_nibbles.append(randf_range(0.8, _bite_at - 0.7))
	_float = Float.new()
	_float.position = w
	_float.from = hero.global_position + Vector2(0, -34) - w
	_float.z_index = 3
	main.world._entities.add_child(_float)
	hero.set_move_input(Vector2.ZERO)
	combat.sfx("dash", 1.4, -6.0)
	_label.text = "The line is out.   Wait for the float to plunge...   (move to pull it in)"
	_label.visible = true


func _stop() -> void:
	active = false
	_state = ""
	_label.visible = false
	if _float != null and is_instance_valid(_float):
		_float.queue_free()
	_float = null


func _process(delta: float) -> void:
	if not active:
		_scan -= delta
		if _scan <= 0.0 and main != null and not main.get("_film"):
			_scan = 1.0
			near = not main.indoors() and water_near() != Vector2.INF
		return
	_t += delta
	if _state == "done":
		if _t > 1.1:
			_stop()
		return
	if combat.hp < _hp0 - 0.5 or combat.hp <= 0.0 or main.indoors():
		play._say("No time for fishing!")
		_stop()
		return
	if _t > 0.4 and not film_on and _moving():
		play._say("You pull the line in.")
		_stop()
		return
	if is_instance_valid(_float):
		_float.from = hero.global_position + Vector2(0, -34) - _float.position
	if _state == "wait":
		for n in _nibbles.duplicate():
			if _t >= float(n):
				_nibbles.erase(n)
				_float.twitch = 1.0
				combat.sfx("pickup", 0.6, -10.0)
		if _t >= _bite_at:
			_state = "bite"
			_t = 0.0
			_float.dip = 1.0
			combat.number(_float.global_position + Vector2(0, -26), "!", Color(1.0, 0.9, 0.3), true)
			combat.burst(_float.global_position, Color(0.8, 0.92, 1.0), 12, 14.0, true)
			combat.sfx("warn", 1.3)
			_label.text = "NOW!   strike   (J)"
	elif _state == "bite" and film_on and _film_what == "catch" and _t > 0.3:
		_land()
	elif _state == "bite" and _t > float(_roll[3]):
		_end("It took the bait and left.")


func _moving() -> bool:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		if Input.is_physical_key_pressed(k):
			return true
	var tc = main.get("touch")
	return tc != null and tc.move_vec.length() > 0.3


## the keys while the line is out (play.handle_input asks first); true = the key is used up
func handle_input(e: InputEvent) -> bool:
	if not active:
		return false
	var hit := false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_J, KEY_E, KEY_SPACE, KEY_ENTER]:
			hit = true
		elif e.keycode == KEY_ESCAPE:
			_stop()
			return true
		elif e.keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			return false                               # walking pulls the line in (_process sees it)
		else:
			return true                                # no skills, no menus, with a rod in your hands
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		hit = true
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_X]:
		hit = true
	if hit:
		strike()
		return true
	return e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton


## the attack key (or the phone's Attack) while the line is out
func strike() -> void:
	if not active or _state == "done":
		return
	if _state == "wait":
		_end("Too soon - you pulled the hook from an empty mouth.")
		return
	_land()


func _end(say: String) -> void:
	play._say(say)
	_state = "done"
	_t = 0.6
	if is_instance_valid(_float):
		_float.dip = 0.0
	_label.text = say


func _land() -> void:
	var at: Vector2 = _float.global_position
	var hp: Vector2 = hero.global_position
	var key := _spot_key(at)
	var s = _spots.get(key)
	_spots[key] = [int(main.day_n), (int(s[1]) if s != null and int(s[0]) == int(main.day_n) else 0) + 1]
	var nm := str(_roll[0])
	var lv := int(combat.level)
	var say := ""
	combat.burst(at, Color(0.8, 0.92, 1.0), 20, 22.0, true)
	combat.sfx("coin", 0.8)
	if nm == "lockbox":
		var gold := 30 + 12 * lv
		play.add_gold(gold)
		play.loot.give(play.loot.make(lv, "chest"), hp + Vector2(0, -20))
		say = "An old lockbox on the hook!   +%d gold, and what lay in it." % gold
	else:
		var night: bool = main.is_night()
		if night and nm in ["Cinder Perch", "Lantern Carp"]:
			nm = "Gloam Eel"
		var lb := snappedf(randf_range(0.25, 1.0) * float(_roll[4]), 0.1)
		var n := int(_roll[2])
		play.forage.mats["fish"] = int(play.forage.mats.get("fish", 0)) + n
		caught += 1
		var record := lb > best
		if record:
			best = lb
			best_name = nm
		say = "%s, %.1f lb   ·   +%d fish for the fire%s" % [nm, lb, n, "   ·   your heaviest yet" if record and caught > 1 else ""]
		if nm == "Saltgrave Pike":
			var gold := 20 + 8 * lv
			play.add_gold(gold)
			say += "   ·   the inns pay %d gold for such a fish" % gold
		elif n >= 3:                                 # the king
			if play.get("gems") != null:
				var G = play.gems
				G.give(G.KINDS[randi() % G.KINDS.size()], G._grade_for(maxi(lv, 8)), hp)
			combat.give_xp(40 + 12 * lv)
			play._banner("THE KING OF THIS WATER", "%.1f lb   ·   a gem in its belly" % lb)
			combat.trauma = minf(1.0, combat.trauma + 0.25)
	combat.number(hp + Vector2(0, -70), nm if nm != "lockbox" else "A lockbox!", Color(0.8, 0.95, 1.0), true)
	_end(say)
	play.save_game.call_deferred()


## the camp's fire: a fish grilled gives half your health back
func grill() -> bool:
	var m: Dictionary = play.forage.mats
	if int(m.get("fish", 0)) < 1 or combat.hp >= combat.hp_max:
		return false
	m["fish"] = int(m["fish"]) - 1
	combat.heal(combat.hp_max * 0.5)
	play._say("Grilled over the coals. Half your health comes back.")
	return true


## the film: the line out, the bite, or a catch landed
func film(what: String) -> void:
	film_on = true
	_film_what = what
	_stop()
	var w := water_near()
	if w == Vector2.INF:                             # walk the film's hero to the nearest bank
		var T: float = main.T
		var hp: Vector2 = hero.global_position
		for r in range(6, 60):
			for i in 24:
				var a := TAU * i / 24.0
				var q := hp + Vector2(cos(a), sin(a)) * r * T
				if main.world.water_at(q) > 0:
					var back := q - Vector2(cos(a), sin(a)) * 2.0 * T
					var ft: Vector2i = main.world._free_tile(Vector2i(int(back.x / T), int(back.y / T)))
					if ft.x >= 0:
						hero.global_position = (Vector2(ft) + Vector2(0.5, 0.5)) * T
						w = water_near()
				if w != Vector2.INF:
					break
			if w != Vector2.INF:
				break
	if w == Vector2.INF:
		print("FISH FILM: no water found")
		return
	if what == "camp":
		play.forage.mats["fish"] = 3
		combat.hp = combat.hp_max * 0.6
		play.forage.camp_menu()
		return
	_begin(w)
	_nibbles.clear()
	if what == "bite":
		_bite_at = 0.5
		_roll = CATCH[2]
		_roll = [_roll[0], _roll[1], _roll[2], 30.0, _roll[4]]       # the film holds the bite open
	elif what == "catch":
		_bite_at = 0.3
		_roll = [CATCH[2][0], 0, 2, 30.0, 12.0]
	else:
		_bite_at = 60.0
