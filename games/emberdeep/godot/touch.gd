extends CanvasLayer
## Claude, 2026-12-07: playing on a phone. Shows by itself on phones (and on any screen the first time it is touched):
##   * left half of the screen: a stick that appears where the thumb lands; pushed all the way, the hero runs
##   * right thumb: a big Attack button (hold it for the charged heavy blow; indoors it is Use), Dash beside it,
##     and the five skills in an arc above, each with its cooldown, greyed when the Ember is short
##   * Potion by the thumb; Map, Journal, Travel and Lantern along the top left
## Shop menus and the journal are tapped directly (Godot turns a tap into a click for them). Attacks aim where the
## stick points, or at the nearest foe when the stick is let go.

const Combat = preload("res://combat.gd")
const HOLD := 0.32                     # seconds on Attack before it becomes the heavy blow

var main
var hero
var combat
var play
var active := false                    # shown (a phone, or the screen was touched)
var move_vec := Vector2.ZERO
var run := false
var _c: Control
var _stick_i := -1                     # the finger on the stick
var _stick_base := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _held := {}                        # finger index -> button id
var _atk_t := -1.0                     # how long Attack has been held (-1: not held)
var _heavy := false
var _buttons: Array = []               # [id, centre, radius, label]


func setup(m) -> void:
	main = m
	hero = m.hero
	combat = m.combat
	play = m.play
	layer = 7
	active = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	_c = Control.new()
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.draw.connect(_draw_ui)
	add_child(_c)


func _k() -> float:
	var vp := _c.get_viewport_rect().size
	return clampf(minf(vp.x, vp.y) / 900.0, 0.7, 1.6)


func _builder():
	return main.base.builder if main.base != null else null


func _layout() -> void:
	var vp := _c.get_viewport_rect().size
	var k := _k()
	var a := Vector2(vp.x - 150.0 * k, vp.y - 160.0 * k)
	var bd = _builder()
	if bd != null and bd.active:                     # Claude, 2026-12-07: building on your land (build.gd)
		_buttons = [["b_place", a, 64.0 * k, "Place"], ["b_remove", a + Vector2(-150.0 * k, 40.0 * k), 38.0 * k, "Remove"],
			["b_flip", a + Vector2(-120.0 * k, -100.0 * k), 34.0 * k, "Flip"], ["b_prev", a + Vector2(-30.0 * k, -150.0 * k), 32.0 * k, "<"],
			["b_next", a + Vector2(60.0 * k, -150.0 * k), 32.0 * k, ">"], ["b_group", a + Vector2(-230.0 * k, -60.0 * k), 34.0 * k, "Group"],
			["b_done", Vector2(vp.x - 60.0 * k, 84.0 * k), 34.0 * k, "Done"]]
		return
	_buttons = [["attack", a, 64.0 * k, "Attack"]]
	var angs := [180.0, 214.0, 248.0, 282.0, 316.0]
	for i in 5:                                      # Claude, 2026-12-10: the calling's bar (four skills and the ultimate)
		var r := deg_to_rad(angs[i])
		_buttons.append(["slot%d" % i, a + Vector2(cos(r), sin(r)) * 150.0 * k, 36.0 * k, ""])
	_buttons.append(["dash", a + Vector2(cos(deg_to_rad(146.0)), sin(deg_to_rad(146.0))) * 150.0 * k, 40.0 * k, "Dash"])
	_buttons.append(["guard", a + Vector2(cos(deg_to_rad(112.0)), sin(deg_to_rad(112.0))) * 132.0 * k, 34.0 * k, "Guard"])
	_buttons.append(["potion", a + Vector2(-290.0 * k, 96.0 * k), 34.0 * k, "Potion"])
	if main.get("mounts") != null and main.mounts.ready_art() and not main.mounts.owned.is_empty():   # Claude, 2026-12-11: X on the keys: into the saddle, or down
		_buttons.append(["mount", a + Vector2(-290.0 * k, -40.0 * k), 34.0 * k, "Mount"])
	var top := ["map", "journal", "travel", "lantern", "stats", "skills", "bag", "party", "camp", "order", "rally"]   # Claude, 2026-12-07: + party; 12-10: + skills, camp, order, rally
	var names := ["Map", "Journal", "Travel", "Light", "Stats", "Skills", "Bag", "Party", "Camp", "Order", "Rally"]
	if bd != null and bd.can_build_here():
		top.append("build")
		names.append("Build")
	for i in top.size():
		_buttons.append([top[i], Vector2(48.0 * k + i * 82.0 * k, 84.0 * k), 30.0 * k, names[i]])


func _hit(p: Vector2) -> String:
	for b in _buttons:
		if p.distance_to(b[1]) <= float(b[2]) * 1.15:
			return str(b[0])
	return ""


func _aim() -> Vector2:
	var v := _stick_at - _stick_base
	return v.normalized() if _stick_i >= 0 and v.length() > 18.0 else Vector2.ZERO


func _input(e: InputEvent) -> void:
	if main == null or not main._ready_done or main._film:
		return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):
		return
	if not active:
		active = true
	if play.menu_open() or play._journal:
		return                                       # menus and the journal take the tap as a click
	_layout()
	var bd = _builder()
	if e is InputEventScreenTouch:
		if e.pressed:
			if bd != null and bd.active and bd._on_bar_rect(e.position):
				bd._on_bar(e.position)
				get_viewport().set_input_as_handled()
				return
			var id := _hit(e.position)
			if id != "":
				_held[e.index] = id
				_press(id)
			elif e.position.x < _c.get_viewport_rect().size.x * 0.5 and _stick_i < 0:
				_stick_i = e.index
				_stick_base = e.position
				_stick_at = e.position
			elif bd != null and bd.active:
				bd.touch_aim(e.position)                 # build mode: a tap on the ground aims the piece
			get_viewport().set_input_as_handled()
		else:
			if e.index == _stick_i:
				if bd!=null and bd.active and e.position.distance_to(_stick_base)<12: bd.touch_aim(e.position)
				_stick_i = -1
				move_vec = Vector2.ZERO
				run = false
			if _held.has(e.index):
				_release(str(_held[e.index]))
				_held.erase(e.index)
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and e.index == _stick_i:
		_stick_at = e.position
		var v := _stick_at - _stick_base
		var r := 70.0 * _k()
		if v.length() > r * 1.4:                         # the stick follows a thumb that slides too far
			_stick_base = _stick_at - v.normalized() * r * 1.4
			v = _stick_at - _stick_base
		move_vec = (v / r).limit_length(1.0)
		if move_vec.length() < 0.12:
			move_vec = Vector2.ZERO
		run = v.length() >= r * 0.98
		get_viewport().set_input_as_handled()


func _press(id: String) -> void:
	match id:
		"attack":
			if main._room != null:
				main._use()
			elif main.play != null and main.play.get("fish") != null and main.play.fish.active:   # Claude, 2026-12-10
				main.play.fish.strike()
			else:
				hero.want_attack(_aim())
				_atk_t = 0.0
				_heavy = false
		"dash":
			hero.want_dash()
		"potion":
			play.drink()
		"mount":                                        # Claude, 2026-12-11
			if main.get("mounts") != null:
				main.mounts.toggle()
		"map":
			main._big_map = not main._big_map
		"journal":
			play._journal = true
		"travel":
			play.travel_menu()
		"lantern":
			hero.lantern = not hero.lantern
		"stats":
			play.stats_menu()
		"bag":
			play.bag_screen()
		"skills":
			play.sheet.show("skills")
		"guard":
			if main._room == null:
				hero.want_guard(_aim())
		"party":
			if main.society != null:
				main.society.party_menu()
		"camp":                                         # Claude, 2026-12-10: what Y, U and Z do on the keys
			play.forage.camp_menu()
		"order":
			play.party_order_next()
		"rally":
			play.party_rally()
		"build":
			_builder().toggle(true)
		"b_place", "b_remove", "b_flip", "b_prev", "b_next", "b_group", "b_done":
			_builder().touch_do(id.substr(2))
		_:
			if main._room == null and id.begins_with("slot"):
				var n := int(id.substr(4))
				if n == 1 and (main.city_use() or (main.people != null and main.people.talk_near())):   # Claude, 2026-12-07: talk first
					return
				main._slot(n, _aim())


func _release(id: String) -> void:
	if id == "attack":
		if _heavy:
			hero.heavy_up(_aim())
		_atk_t = -1.0
		_heavy = false


func _process(delta: float) -> void:
	if main == null:
		return
	_c.visible = active
	if _atk_t >= 0.0:
		_atk_t += delta
		if _atk_t >= HOLD and not _heavy and main._room == null:
			_heavy = true
			hero.heavy_down(_aim())
	if active:
		_c.queue_redraw()


func _draw_ui() -> void:
	if not active or main == null:
		return
	if play.menu_open() or play._journal:
		return
	_layout()
	var c := _c
	var f := ThemeDB.fallback_font
	var k := _k()
	var pressed := {}
	for i in _held:
		pressed[_held[i]] = true
	# the stick, where the thumb is (a faint hint of it when no thumb is on it)
	var vp := c.get_viewport_rect().size
	if _stick_i >= 0:
		c.draw_circle(_stick_base, 70.0 * k, Color(0.05, 0.03, 0.05, 0.35))
		c.draw_arc(_stick_base, 70.0 * k, 0.0, TAU, 40, Color(1.0, 0.9, 0.75, 0.5), 2.0 * k)
		var knob := _stick_base + (_stick_at - _stick_base).limit_length(70.0 * k)
		c.draw_circle(knob, 30.0 * k, Color(1.0, 0.88, 0.7, 0.55 if not run else 0.8))
	else:
		var hint := Vector2(170.0 * k, vp.y - 170.0 * k)
		c.draw_arc(hint, 70.0 * k, 0.0, TAU, 40, Color(1.0, 0.9, 0.75, 0.18), 2.0 * k)
		c.draw_circle(hint, 26.0 * k, Color(1.0, 0.88, 0.7, 0.12))
	for b in _buttons:
		var id: String = b[0]
		var at: Vector2 = b[1]
		var r: float = b[2]
		var on: bool = pressed.has(id)
		var lit := true
		var cd := 0.0
		var sk := ""                                   # Claude, 2026-12-10: the skill on this button, if it is one of the bar's
		var is_slot := id.begins_with("slot")
		if is_slot:
			sk = str(play.calling.bar()[int(id.substr(4))])
			lit = sk != "" and combat.can_use(sk)
			cd = play.calling.cd_left(sk) / play.calling.cd_full(sk) if sk != "" else 0.0
		c.draw_circle(at, r, Color(0.06, 0.04, 0.06, 0.62 if on else 0.42))
		var edge := Color(1.0, 0.82, 0.45) if id in ["attack", "slot4"] else Color(0.9, 0.78, 0.7)
		if id == "potion":
			edge = Color(1.0, 0.45, 0.45)
		c.draw_arc(at, r, 0.0, TAU, 36, Color(edge.r, edge.g, edge.b, 0.95 if on else 0.7), 2.5 * k)
		if is_slot:
			play.calling.icon(c, sk, at, lit)
			if cd > 0.0:
				c.draw_arc(at, r - 4.0 * k, -PI * 0.5, -PI * 0.5 + TAU * cd, 30, Color(0, 0, 0, 0.7), 6.0 * k)
		if (id == "stats" and combat.points > 0) or (id == "skills" and play.calling.sp > 0):   # Claude, 2026-12-07: points waiting
			c.draw_circle(at + Vector2(r * 0.7, -r * 0.7), 7.0 * k, Color(1.0, 0.8, 0.3))
		var text: String = b[3]
		if id == "attack" and main._room != null:
			text = "Use"
		elif id == "potion":
			text = "Potion %d" % play.potions
		elif id == "mount" and main.get("mounts") != null:
			text = "Down" if main.mounts.riding else "Ride"
		var fs := int((15.0 if r > 50.0 else 12.0) * k)
		var ty := at.y + (5.0 * k if not is_slot else r + 14.0 * k)
		c.draw_string(f, Vector2(at.x - r - 20.0 * k, ty), text, HORIZONTAL_ALIGNMENT_CENTER, (r + 20.0 * k) * 2.0, fs,
			Color(1.0, 0.95, 0.85, 0.95 if lit else 0.5))
	if _heavy:
		var a: Vector2 = _buttons[0][1]
		c.draw_arc(a, 72.0 * k, -PI * 0.5, -PI * 0.5 + TAU * clampf((_atk_t - HOLD) / 0.9, 0.0, 1.0), 40,
			Color(1.0, 0.7, 0.3, 0.9), 5.0 * k)


## for the film: show the controls with a thumb on the stick
func film_show(stick: Vector2) -> void:
	active = true
	_layout()
	if stick != Vector2.ZERO:
		var vp := _c.get_viewport_rect().size
		_stick_i = 99
		_stick_base = Vector2(190.0 * _k(), vp.y - 200.0 * _k())
		_stick_at = _stick_base + stick * 70.0 * _k()
	else:
		_stick_i = -1
