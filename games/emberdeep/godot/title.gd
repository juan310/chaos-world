extends CanvasLayer
## Claude, 2026-12-10: the title screen and its three pages (save slots).
## main.gd shows it before it builds the world, and waits for `chosen`; the page picked decides which file the
## game loads and saves to (play._save_path):
##   page I    user://emberdeep_save.json      (the save there has always been: nothing is moved or renamed)
##   page II   user://emberdeep_save_2.json
##   page III  user://emberdeep_save_3.json
## An empty page starts a new journey. The page last played is the one the cursor starts on (user://emberdeep_slot.txt).
## Keys: W/S or the arrows choose, Enter / Space / J plays, Delete erases (it asks first), Esc quits.
## Mouse and touch: tap a page to choose it, tap it again to play; "erase" sits at the right of a written page.
## Erasing does not destroy the file: it is renamed to <file>.erased (one such copy is kept), so a slip can be undone
## by renaming it back.

signal chosen(slot: int)

const SLOTS := 3
const LAST := "user://emberdeep_slot.txt"
const NUMERAL := ["I", "II", "III"]
const EMBER := Color(1.0, 0.62, 0.22)
const PALE := Color(0.93, 0.88, 0.8)
const DIM := Color(0.62, 0.57, 0.52)

var sel := 0
var filming := false                   # a film looks at it; nothing can be chosen or erased
var _pages: Array = []                 # what each page holds (see read())
var _ask := -1                         # the page whose erasing is being asked about
var _rows: Array = []                  # each page's rectangle on the screen, for taps
var _erase_at: Array = []              # and its "erase" word's
var _yes := Rect2()
var _no := Rect2()
var _sparks: Array = []
var _t := 0.0
var _c: Control
var _done := false
var _said := ""


static func path(n: int) -> String:
	return "user://emberdeep_save.json" if n <= 1 else "user://emberdeep_save_%d.json" % n


## the page last played (1 to SLOTS)
static func last() -> int:
	if not FileAccess.file_exists(LAST):
		return 1
	return clampi(int(FileAccess.get_file_as_string(LAST).strip_edges()), 1, SLOTS)


## what a page holds: {} when it is empty, {"bad": true} when its file cannot be read, else level, calling, day, gold…
static func read(n: int) -> Dictionary:
	var p := path(n)
	if not FileAccess.file_exists(p):
		return {}
	var js := JSON.new()                              # (parse_string would shout in the log about a damaged file)
	if js.parse(FileAccess.get_file_as_string(p)) != OK:
		return {"bad": true}
	var d = js.data
	if not (d is Dictionary) or int(d.get("v", 0)) != 1:
		return {"bad": true}
	var who := ""
	var cs = d.get("calling")
	if cs is Dictionary and str(cs.get("id", "")) != "":
		var all: Dictionary = load("res://calling.gd").CALLINGS
		if all.has(str(cs["id"])):
			who = str(all[str(cs["id"])]["n"])
	var out := {"level": int(d.get("level", 1)), "who": who, "day": maxi(1, int(d.get("dayn", 1))), "gold": int(d.get("gold", 0)),
		"kills": int(d.get("kills", 0)), "when": "", "score": bool(d.get("music",true)) and bool(d.get("sound",true))}
	var t := FileAccess.get_modified_time(p)
	if t > 0:
		var q := Time.get_datetime_dict_from_unix_time(t + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
		out["when"] = "%d %s %d, %02d:%02d" % [q["day"], ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][int(q["month"]) - 1],
			q["year"], q["hour"], q["minute"]]              # (the file's own time, set to this machine's clock)
	return out


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_draw)
	add_child(_c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1210
	for i in 70:
		_sparks.append([rng.randf(), rng.randf(), rng.randf_range(0.015, 0.06), rng.randf_range(1.2, 3.4), rng.randf() * TAU])
	refresh()
	sel = last() - 1


func refresh() -> void:
	_pages.clear()
	for n in SLOTS:
		_pages.append(read(n + 1))


func _process(delta: float) -> void:
	_t += delta
	_c.queue_redraw()


func _input(e: InputEvent) -> void:
	if _done or filming:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		if _ask >= 0:
			if e.keycode == KEY_DELETE:
				erase(_ask)
			else:
				_ask = -1
				_said = "Kept."
			return
		match e.keycode:
			KEY_UP, KEY_W:
				_move(-1)
			KEY_DOWN, KEY_S:
				_move(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J:
				go()
			KEY_DELETE:
				ask(sel)
			KEY_1, KEY_2, KEY_3:
				sel = e.keycode - KEY_1
				_said = ""
			KEY_ESCAPE:
				get_tree().quit()
	elif e is InputEventJoypadButton and e.pressed:
		if _ask >= 0:
			if e.button_index == JOY_BUTTON_X:
				erase(_ask)
			else:
				_ask = -1
				_said = "Kept."
			return
		match e.button_index:
			JOY_BUTTON_DPAD_UP:
				_move(-1)
			JOY_BUTTON_DPAD_DOWN:
				_move(1)
			JOY_BUTTON_A, JOY_BUTTON_START:
				go()
			JOY_BUTTON_X:
				ask(sel)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		tap(e.position)


func _move(by: int) -> void:
	sel = posmod(sel + by, SLOTS)
	_said = ""


## a click or a finger at `p`
func tap(p: Vector2) -> void:
	if _done or filming:
		return
	if _ask >= 0:
		if _yes.has_point(p):
			erase(_ask)
		else:
			_ask = -1
			_said = "Kept."
		return
	for i in _rows.size():
		if i < _erase_at.size() and _erase_at[i].has_point(p):
			sel = i
			ask(i)
			return
		if _rows[i].has_point(p):
			if sel == i:
				go()
			else:
				sel = i
				_said = ""
			return


## asks before a page is erased (an empty page has nothing to erase)
func ask(i: int) -> void:
	if filming or _pages[i].is_empty():
		return
	_ask = i


## the page's file is set aside as <file>.erased, and the page is empty again
func erase(i: int) -> void:
	_ask = -1
	if filming or _done:
		return
	var p := ProjectSettings.globalize_path(path(i + 1))
	if not FileAccess.file_exists(path(i + 1)):
		return
	if FileAccess.file_exists(path(i + 1) + ".erased"):
		DirAccess.remove_absolute(p + ".erased")
	var err := DirAccess.rename_absolute(p, p + ".erased")
	_said = "Page %s is empty again. (Its file was kept beside it, renamed .erased.)" % NUMERAL[i] if err == OK else "That page could not be erased."
	refresh()


## plays the chosen page
func go() -> void:
	if _done or filming:
		return
	if _pages[sel].get("bad", false):
		_said = "This page's file cannot be read. Erase it (Delete) to start it afresh, or choose another."
		return
	_done = true
	var f := FileAccess.open(LAST, FileAccess.WRITE)
	if f != null:
		f.store_string(str(sel + 1))
		f.close()
	chosen.emit(sel + 1)
	queue_free()


# ------------------------------------------------------------------------------------------------ the picture
func _draw() -> void:
	var c := _c
	var f := ThemeDB.fallback_font
	var vp := c.get_viewport_rect().size
	var mid := vp.x * 0.5
	# the dark, warmer toward the ground
	c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.025, 0.022, 0.035))
	for i in 24:
		var k := float(i) / 23.0
		c.draw_rect(Rect2(0, vp.y * (0.45 + 0.55 * k), vp.x, vp.y * 0.55 / 23.0 + 1.0), Color(0.5, 0.16, 0.04, 0.012 + 0.05 * k * k))
	# the glow the name stands in, breathing slowly
	var breath := 0.5 + 0.5 * sin(_t * 0.7)
	for i in 14:
		var r := 620.0 - i * 38.0
		c.draw_circle(Vector2(mid, 250.0), r, Color(1.0, 0.45, 0.1, 0.006 + 0.0025 * i * (0.7 + 0.3 * breath)))
	# embers rising
	for s in _sparks:
		var y := fposmod(float(s[1]) - _t * float(s[2]), 1.0)
		var x := float(s[0]) + 0.012 * sin(_t * 0.6 + float(s[4]))
		var a := sin(y * PI) * (0.55 + 0.45 * sin(_t * 2.0 + float(s[4])))
		c.draw_circle(Vector2(x * vp.x, y * vp.y), float(s[3]), Color(1.0, 0.55 + 0.3 * y, 0.2, 0.75 * a))
	# the name
	var big := "EMBERDEEP"
	var size := 150
	var w := f.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	for o in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3), Vector2(0, 7)]:
		c.draw_string(f, Vector2(mid - w * 0.5, 290.0) + o, big, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.35, 0.08, 0.0, 0.6))
	c.draw_string(f, Vector2(mid - w * 0.5, 290.0), big, HORIZONTAL_ALIGNMENT_LEFT, -1, size, EMBER.lerp(Color(1.0, 0.85, 0.5), 0.25 + 0.2 * breath))
	_centre(f, "T H E   A S H E N   W O R L D", mid, 350.0, 30, PALE * Color(1, 1, 1, 0.85))
	c.draw_line(Vector2(mid - 330, 378), Vector2(mid + 330, 378), Color(1.0, 0.6, 0.25, 0.35), 2.0)
	# the three pages
	_rows.clear()
	_erase_at.clear()
	var rw := minf(1040.0, vp.x - 80.0)
	var rh := 124.0
	var y0 := 430.0
	for i in SLOTS:
		var r := Rect2(mid - rw * 0.5, y0 + i * (rh + 18.0), rw, rh)
		_rows.append(r)
		var on := i == sel
		var d: Dictionary = _pages[i]
		c.draw_rect(r, Color(0.16, 0.09, 0.05, 0.92) if on else Color(0.07, 0.06, 0.07, 0.85))
		c.draw_rect(r, EMBER if on else Color(0.35, 0.3, 0.28), false, 3.0 if on else 1.5)
		if on:
			c.draw_rect(r.grow(5.0), Color(1.0, 0.55, 0.2, 0.18 + 0.14 * breath), false, 4.0)
		var nw := f.get_string_size(NUMERAL[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
		c.draw_string(f, Vector2(r.position.x + 70.0 - nw * 0.5, r.position.y + 82.0), NUMERAL[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 54, EMBER if on else DIM)
		c.draw_line(Vector2(r.position.x + 140, r.position.y + 22), Vector2(r.position.x + 140, r.end.y - 22), Color(1, 1, 1, 0.12), 2.0)
		var tx := r.position.x + 170.0
		var erase_r := Rect2()
		if d.is_empty():
			c.draw_string(f, Vector2(tx, r.position.y + 58.0), "An empty page", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, PALE if on else DIM)
			c.draw_string(f, Vector2(tx, r.position.y + 96.0), "Begin a new journey here.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, DIM)
		elif d.get("bad", false):
			c.draw_string(f, Vector2(tx, r.position.y + 58.0), "A page that cannot be read", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1.0, 0.5, 0.45))
			c.draw_string(f, Vector2(tx, r.position.y + 96.0), "Its file is damaged. Erase it to use this page again.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, DIM)
		else:
			var head := "Level %d %s" % [d["level"], d["who"] if d["who"] != "" else "wanderer"]
			c.draw_string(f, Vector2(tx, r.position.y + 58.0), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, PALE if on else DIM.lightened(0.25))
			var line := "Day %d   ·   %s gold   ·   %s foes felled" % [d["day"], _thousands(d["gold"]), _thousands(d["kills"])]
			c.draw_string(f, Vector2(tx, r.position.y + 96.0), line, HORIZONTAL_ALIGNMENT_LEFT, rw - 400.0, 22, DIM.lightened(0.15) if on else DIM)
			if d["when"] != "":
				var hw := f.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
				c.draw_string(f, Vector2(tx + hw + 28.0, r.position.y + 56.0), "last played " + str(d["when"]), HORIZONTAL_ALIGNMENT_LEFT, r.end.x - 150.0 - (tx + hw + 28.0), 19, DIM)
		if not d.is_empty() and _ask != i:
			erase_r = Rect2(r.end.x - 130.0, r.position.y + 12.0, 118.0, 44.0)
			c.draw_string(f, Vector2(erase_r.position.x + 28.0, erase_r.position.y + 30.0), "erase", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.75, 0.45, 0.4, 0.9 if on else 0.55))
		_erase_at.append(erase_r)
		if on and _ask != i and not d.get("bad", false):
			var word := "Enter: begin" if d.is_empty() else "Enter: continue"
			var ww := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			c.draw_string(f, Vector2(r.end.x - ww - 26.0, r.end.y - 22.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, EMBER)
		if _ask == i:                                   # the question, over the page it is about
			c.draw_rect(r, Color(0.2, 0.03, 0.03))
			c.draw_rect(r, Color(1.0, 0.4, 0.3), false, 3.0)
			c.draw_string(f, Vector2(r.position.x + 36.0, r.position.y + 54.0), "Erase page %s for good?" % NUMERAL[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.8, 0.75))
			c.draw_string(f, Vector2(r.position.x + 36.0, r.position.y + 94.0), "Delete again erases it. Any other key keeps it.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, PALE)
			_yes = Rect2(r.end.x - 330.0, r.position.y + 34.0, 140.0, 56.0)
			_no = Rect2(r.end.x - 170.0, r.position.y + 34.0, 140.0, 56.0)
			c.draw_rect(_yes, Color(0.55, 0.1, 0.08))
			c.draw_rect(_no, Color(0.2, 0.2, 0.22))
			c.draw_string(f, _yes.position + Vector2(34, 37), "Erase", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
			c.draw_string(f, _no.position + Vector2(42, 37), "Keep", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	var by := y0 + SLOTS * (rh + 18.0) + 26.0
	if _said != "":
		_centre(f, _said, mid, by, 22, Color(1.0, 0.8, 0.6))
	_centre(f, "W / S or the arrows: choose      Enter: play      Delete: erase      Esc: quit", mid, vp.y - 74.0, 22, DIM)
	_centre(f, "On a phone: tap a page to choose it, tap it again to play.", mid, vp.y - 42.0, 20, DIM * Color(1, 1, 1, 0.8))


func _centre(f: Font, s: String, x: float, y: float, size: int, col: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_c.draw_string(f, Vector2(x - w * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


# ------------------------------------------------------------------------------------------------ a film looks at it
## "film boot": the title shows for half a second, its picture is taken, and page I is chosen by itself, so the
## game's real start (the wait for a page, then the world) is walked through. Nothing is written: the page last
## played is not noted, and a film keeps to its own save file.
func film_pick(dir: String) -> void:
	filming = true
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/title_boot.png" % dir)
	_done = true
	chosen.emit(1)
	queue_free()


## two pictures into `dir` (the title; the question before a page is erased), then the game closes.
## Nothing is chosen, written or erased.
func film(dir: String) -> void:
	filming = true
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/film_00.png" % dir)
	for i in SLOTS:                                 # the question, over the first written page there is
		if not _pages[i].is_empty():
			sel = i
			_ask = i
			break
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/film_01.png" % dir)
	print("title film: pages ", _pages)
	get_tree().quit()
