extends RefCounted
## Claude, 2026-12-09: the character screen (Sir: "an easier menu to open bag and set level points, it looks blunt
## right now, and a weight limit that can be upgraded with points"). One screen, three pages, every part of it a
## button you can click, tap or reach with the keys:
##   Hero (P)  the hero's picture, level and gear; the five stats, each with a big + button; what the numbers come to
##   Bag  (I)  what you wear and what you carry as a grid of pictures in their rarity's colours; the piece under the
##             cursor with its powers, how it compares with what you wear, its weight; Wear and Drop; the carry bar
##   Help (F1) the keys, how every activity in the game works, and the story so far
## Owned by play.gd (play.sheet); play draws it and hands it the input while it is open.

const Blade = preload("res://blade.gd")
const TABS := [["hero", "Hero", "P"], ["bag", "Bag", "I"], ["help", "Help", "F1"]]
const COLS := 8
const ROWS := 5
const CELL := 62.0
const GAP := 6.0
const INK := Color(1.0, 0.95, 0.85)
const DIM := Color(0.72, 0.68, 0.64)
const GOLD := Color(1.0, 0.82, 0.4)
const EDGE := Color(0.75, 0.55, 0.3)
const SLOT_NAME := {"weapon": "Weapon", "armour": "Armour", "charm": "Charm"}
const STAT_COL := {"might": Color(1.0, 0.5, 0.35), "vigor": Color(0.45, 0.9, 0.45), "agility": Color(0.5, 0.85, 1.0),
	"spirit": Color(0.8, 0.6, 1.0), "pack": Color(0.95, 0.8, 0.5)}
## the Help page: [title, [[left, right], ...]]
const HELP := [
	["Moving and fighting", [
		["W A S D / arrows", "walk.  Hold Shift to run."],
		["Space", "dash: quick, and nothing can hurt you for most of it"],
		["J / left click", "attack. Three in a row is a combo; the third hits hardest."],
		["K / hold right click", "a heavy blow. Hold longer for a full circle. It breaks a foe's guard."],
		["Space, then J", "a dash attack: a thrust right out of the dash"],
		["Q   E   R   F", "Cleave, Charge, Firebolt, Flame Wave. They cost Ember (the orange bar)."],
		["", "Ember comes back with every blow you land and every foe that falls."],
		["C", "Sunflare, when the Sun bar (yellow) is full. Fights fill it."],
		["H", "drink a healing potion"],
		["Red marks on the ground", "a foe's blow is coming there: step or dash out before it fills"],
	]],
	["Your hero", [
		["P", "this screen's Hero page: spend stat points (3 for every level)"],
		["I", "the Bag: wear what you find, drop what you do not want"],
		["Carry weight", "every piece weighs something. Pack (a stat) raises what you can carry."],
		["O", "your party: who walks with you (two at a time)"],
		["Tab", "the journal: bounties, places found, the story's scenes again"],
		["T", "travel to any beacon you have lit"],
		["M   L   + / -", "the big map, your lantern on or off, zoom"],
		["Esc", "save and leave. The game also saves by itself, often."],
	]],
	["Towns and people", [
		["The inn", "a room for the night, food that helps for a while, bounties, rumours"],
		["Companions", "people who will join you wait in inns, chapels and halls. Talk to them (E)."],
		["The smith", "makes your blade and your armour better, for gold"],
		["Market stalls", "buy gear, and sell what you carry"],
		["The chapel", "potions, a blessing, and your stat points back to spend again"],
		["Townsfolk", "press E beside anyone. Many have small jobs that pay."],
		["Lords and guilds", "renown wins ranks from the lords; guilds take you in and teach"],
		["Piers", "in a port, a boat takes you to any other port for a fare"],
	]],
	["The wild and the deep", [
		["Bounties", "taken at an inn. The gold arrow at the screen's edge points the way."],
		["Cave mouths, crypt doors", "walk up to go down. The door tells you its level against yours."],
		["Inside", "find the keybearer for the chief's hall. Mind the spikes and the flame vents."],
		["Chests and shrines", "walk into a chest to open it. A shrine gives health for good."],
		["Beacons", "they light as you pass. You rise at the nearest if you fall."],
		["Night", "the Gloam is bolder. Rifts open; sealing one pays well."],
		["Your land", "the Homestead is yours once you reach it: stake plots and build"],
		["Dragons", "eight of them. The first sleeps at Rimecrown Keep. Come back strong."],
	]],
	["The story so far", [
		["", "Sixty years ago the sun fell. It broke into eight Sunshards, and where it struck the"],
		["", "earth - the Maw - a darkness called the Gloam began to spread."],
		["", "Wick's End was the last village to keep a lamp lit. Its lamplighter, Maren Ashwick,"],
		["", "walked into the dark a year ago and did not come back. Then the Gloam Warden came,"],
		["", "took the village's Hearthshard, and carried it down into the Emberdeep."],
		["", "You woke in the ash with Maren's lantern in your hand. In it burns Cinder, the sun's"],
		["", "last spark. It chose you."],
		["", "Win back the eight shards, and the sun can be lit again."],
	]],
]

var play
var combat
var loot
var main
var open := false
var tab := "hero"
var row := 0
var cell := 3
var page := 0
var _hit: Array = []                   # [Rect2, what, arg]: everything that can be clicked, rebuilt as it is drawn
var _drop_arm := -1
var _spent_t := 0.0
var _spent_k := ""


func setup(p) -> void:
	play = p
	combat = p.combat
	loot = p.loot
	main = p.main


func show(t := "hero") -> void:
	open = true
	tab = t
	_drop_arm = -1


func close() -> void:
	open = false


# ------------------------------------------------------------------------------------------------ what is in the bag
func _items() -> Array:
	var sorted: Array = loot.bag.duplicate()
	sorted.sort_custom(func(a, b): return int(a["r"]) * 1000 + int(a["lv"]) > int(b["r"]) * 1000 + int(b["lv"]))
	return sorted


## the piece under the cursor ({} for an empty place) and whether it is worn
func _sel() -> Array:
	if cell < 3:
		return [loot.worn[loot.SLOTS[cell]], true]
	var items := _items()
	var i := cell - 3
	return [items[i] if i < items.size() else {}, false]


func _wear() -> void:
	var s := _sel()
	if (s[0] as Dictionary).is_empty() or s[1]:
		return
	loot.wear(s[0])
	combat.ring(play.hero.global_position + Vector2(0, -20), 50.0, loot.colour(s[0]), 0.4, 3.0)
	_drop_arm = -1


func _drop() -> void:
	var s := _sel()
	if (s[0] as Dictionary).is_empty() or s[1]:
		return
	if _drop_arm != cell:                    # asked twice, so a slip of the finger loses nothing
		_drop_arm = cell
		return
	loot.bag.erase(s[0])
	play._say("You leave %s behind." % str(s[0]["name"]))
	_drop_arm = -1


func _spend(k: String) -> void:
	if combat.spend_point(k):
		_spent_k = k
		_spent_t = 0.5
		combat.ring(play.hero.global_position + Vector2(0, -20), 60.0, STAT_COL.get(k, GOLD), 0.4, 3.0)
	elif combat.points <= 0:
		play._say("No points to spend - every level brings 3 more.")


# ------------------------------------------------------------------------------------------------ input
func _next_tab(d: int) -> void:
	var i := 0
	for j in TABS.size():
		if TABS[j][0] == tab:
			i = j
	tab = TABS[posmod(i + d, TABS.size())][0]
	_drop_arm = -1


func _move(dx: int, dy: int) -> void:
	_drop_arm = -1
	if tab == "hero":
		row = clampi(row + dy, 0, combat.STATS.size() - 1)
	elif tab == "help":
		page = posmod(page + dx + dy, HELP.size())
	else:
		if cell < 3:
			if dy > 0:
				cell = 3 + mini(cell, COLS - 1)
			else:
				cell = clampi(cell + dx, 0, 2)
		else:
			var i := cell - 3
			var cx := i % COLS
			var cy := i / COLS
			if dy < 0 and cy == 0:
				cell = mini(cx, 2)
				return
			cx = clampi(cx + dx, 0, COLS - 1)
			cy = clampi(cy + dy, 0, ROWS - 1)
			cell = 3 + cy * COLS + cx


func _confirm() -> void:
	if tab == "hero":
		_spend(combat.STATS[row])
	elif tab == "bag":
		_wear()
	else:
		page = posmod(page + 1, HELP.size())


func handle_input(e: InputEvent) -> bool:
	if e is InputEventKey:
		if not e.pressed:
			return true
		match e.keycode:
			KEY_ESCAPE, KEY_BACKSPACE:
				close()
			KEY_P:
				if tab == "hero" and not e.echo:
					close()
				else:
					tab = "hero"
			KEY_I, KEY_B:
				if tab == "bag" and not e.echo:
					close()
				else:
					tab = "bag"
			KEY_F1:
				if tab == "help" and not e.echo:
					close()
				else:
					tab = "help"
			KEY_TAB:
				_next_tab(-1 if e.shift_pressed else 1)
			KEY_1:
				tab = "hero"
			KEY_2:
				tab = "bag"
			KEY_3:
				tab = "help"
			KEY_W, KEY_UP:
				_move(0, -1)
			KEY_S, KEY_DOWN:
				_move(0, 1)
			KEY_A, KEY_LEFT:
				_move(-1, 0)
			KEY_D, KEY_RIGHT:
				if tab == "hero":
					_confirm()
				else:
					_move(1, 0)
			KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J:
				if not e.echo:
					_confirm()
			KEY_X, KEY_DELETE:
				if tab == "bag" and not e.echo:
					_drop()
		return true
	if e is InputEventJoypadButton:
		if not e.pressed:
			return true
		match e.button_index:
			JOY_BUTTON_DPAD_UP:
				_move(0, -1)
			JOY_BUTTON_DPAD_DOWN:
				_move(0, 1)
			JOY_BUTTON_DPAD_LEFT:
				_move(-1, 0)
			JOY_BUTTON_DPAD_RIGHT:
				_move(1, 0)
			JOY_BUTTON_A:
				_confirm()
			JOY_BUTTON_X:
				if tab == "bag":
					_drop()
			JOY_BUTTON_B, JOY_BUTTON_BACK, JOY_BUTTON_START:
				close()
			JOY_BUTTON_LEFT_SHOULDER:
				_next_tab(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_next_tab(1)
		return true
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var mp: Vector2 = e.position
		var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
		for h in _hit:
			if not (h[0] as Rect2).has_point(mp):
				continue
			match str(h[1]):
				"cell":
					if click and cell == int(h[2]) and int(h[2]) >= 3 and _drop_arm < 0:
						_wear()                      # a second click on a piece wears it
					elif cell != int(h[2]):
						cell = int(h[2])
						_drop_arm = -1
				"stat":
					row = int(h[2])
				"plus":
					row = int(h[2])
					if click:
						_spend(combat.STATS[row])
				"tab":
					if click:
						tab = str(h[2])
						_drop_arm = -1
				"wear":
					if click:
						_wear()
				"drop":
					if click:
						_drop()
				"page":
					if click:
						page = posmod(page + int(h[2]), HELP.size())
				"close":
					if click:
						close()
			break
		return e is InputEventMouseButton
	return false


# ------------------------------------------------------------------------------------------------ drawing
func _button(c: Control, f: Font, r: Rect2, text: String, on: bool, what: String, arg, size := 18, hot := false) -> void:
	c.draw_rect(r, Color(0.2, 0.13, 0.09, 0.95) if on else Color(0.1, 0.08, 0.08, 0.9))
	if hot:
		c.draw_rect(r, Color(0.8, 0.5, 0.2, 0.35))
	c.draw_rect(r, (GOLD if hot else EDGE) if on else Color(0.35, 0.3, 0.28), false, 2.0)
	c.draw_string(f, r.position + Vector2(0, r.size.y * 0.5 + size * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size,
		INK if on else Color(0.5, 0.47, 0.45))
	_hit.append([r, what, arg])


func _bar(c: Control, r: Rect2, u: float, col: Color) -> void:
	c.draw_rect(r.grow(2.0), Color(0.02, 0.01, 0.02, 0.9))
	c.draw_rect(r, Color(0.14, 0.1, 0.1))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(u, 0.0, 1.0), r.size.y)), col)


## a piece's picture in a square: a weapon is its own shape, an armour a breastplate, a charm a gem on a chain
func _icon(c: Control, it: Dictionary, r: Rect2) -> void:
	var col: Color = loot.colour(it)
	var mid := r.get_center()
	match str(it["slot"]):
		"weapon":
			var kind: String = Blade.kind_of(str(it["name"]))
			var tex: Texture2D = Blade.icon(kind, int(it["r"]))
			var k := r.size.x / 62.0
			c.draw_set_transform(mid, -PI * 0.25, Vector2(k * (1.15 if kind == "glaive" else 1.55), k * 1.55))
			c.draw_texture(tex, Vector2(-30.0 if kind == "glaive" else -22.0, -8.5))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"armour":
			var s := r.size.x / 62.0
			var steel := Color(0.62, 0.66, 0.74).lerp(col, 0.25)
			var body := PackedVector2Array([Vector2(-17, -16), Vector2(-8, -20), Vector2(0, -15), Vector2(8, -20), Vector2(17, -16),
				Vector2(20, -5), Vector2(13, -2), Vector2(12, 18), Vector2(0, 22), Vector2(-12, 18), Vector2(-13, -2), Vector2(-20, -5)])
			var pts := PackedVector2Array()
			for p in body:
				pts.append(mid + p * s)
			c.draw_colored_polygon(pts, steel)
			c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.08, 0.06, 0.1), 2.0)
			c.draw_line(mid + Vector2(0, -14) * s, mid + Vector2(0, 20) * s, steel.darkened(0.3), 2.0)
			c.draw_line(mid + Vector2(-12, 6) * s, mid + Vector2(12, 6) * s, col, 2.0)
			c.draw_circle(mid + Vector2(0, -4) * s, 3.5 * s, col)
		_:
			var s := r.size.x / 62.0
			c.draw_arc(mid + Vector2(0, -8) * s, 13.0 * s, PI * 0.9, PI * 2.1, 14, Color(0.8, 0.7, 0.45), 2.0)
			var gem := PackedVector2Array([mid + Vector2(0, -4) * s, mid + Vector2(9, 7) * s, mid + Vector2(0, 20) * s, mid + Vector2(-9, 7) * s])
			c.draw_colored_polygon(gem, col)
			c.draw_polyline(gem + PackedVector2Array([gem[0]]), Color(0.08, 0.06, 0.1), 2.0)
			c.draw_line(mid + Vector2(-3, 5) * s, mid + Vector2(0, 0) * s, Color(1, 1, 1, 0.8), 2.0)


func _cell_box(c: Control, f: Font, r: Rect2, it: Dictionary, idx: int, label := "") -> void:
	var here := cell == idx
	c.draw_rect(r, Color(0.06, 0.04, 0.05, 0.95))
	if not it.is_empty():
		var col: Color = loot.colour(it)
		c.draw_rect(r, Color(col.r, col.g, col.b, 0.16))
		_icon(c, it, r)
		c.draw_rect(r, col.darkened(0.2), false, 2.0)
		c.draw_string(f, r.position + Vector2(4, r.size.y - 5), str(int(it["lv"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.85))
	else:
		c.draw_rect(r, Color(0.3, 0.25, 0.22), false, 1.0)
		if label != "":
			c.draw_string(f, r.position + Vector2(0, r.size.y * 0.5 + 5), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Color(0.45, 0.42, 0.4))
	if here:
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 140.0)
		c.draw_rect(r.grow(2.0), Color(1.0, 0.9, 0.55, pulse), false, 3.0)
	_hit.append([r, "cell", idx])


func draw(c: Control, f: Font, vp: Vector2) -> void:
	_hit.clear()
	_spent_t = maxf(0.0, _spent_t - 0.016)
	c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.0, 0.0, 0.0, 0.55))
	var w := minf(1180.0, vp.x - 40.0)
	var h := minf(690.0, vp.y - 40.0)
	var r := Rect2((vp - Vector2(w, h)) * 0.5, Vector2(w, h))
	play._panel(c, r)
	var x := r.position.x
	var y := r.position.y
	# the pages along the top
	var tx := x + 20.0
	for t in TABS:
		var tr := Rect2(tx, y + 14.0, 170.0, 42.0)
		var label := "%s   (%s)" % [t[1], t[2]]
		if t[0] == "hero" and combat.points > 0:
			label = "%s  +%d   (%s)" % [t[1], combat.points, t[2]]
		_button(c, f, tr, label, true, "tab", t[0], 19, tab == t[0])
		tx += 180.0
	_button(c, f, Rect2(r.end.x - 130.0, y + 14.0, 110.0, 42.0), "Close  (Esc)", true, "close", null, 15)
	c.draw_line(Vector2(x + 14, y + 66), Vector2(r.end.x - 14, y + 66), EDGE.darkened(0.3), 1.0)
	var body := Rect2(x + 20.0, y + 78.0, w - 40.0, h - 78.0 - 40.0)
	match tab:
		"hero":
			_draw_hero(c, f, body)
		"bag":
			_draw_bag(c, f, body)
		_:
			_draw_help(c, f, body)
	var foot := {"hero": "W / S choose a stat      E or D spend a point      Tab next page",
		"bag": "W A S D move      E wear      X drop      Tab next page",
		"help": "A / D turn the page      Tab next page"}
	c.draw_string(f, Vector2(x, r.end.y - 13.0), str(foot[tab]) + "      or click anything", HORIZONTAL_ALIGNMENT_CENTER, w, 14, DIM)


func _draw_hero(c: Control, f: Font, b: Rect2) -> void:
	var x := b.position.x
	var y := b.position.y
	# the hero, level and gear on the left
	var pr: Array = main._meta["hero_down"]
	var k := 4.0
	var pw := float(pr[2]) * k
	var ph := float(pr[3]) * k
	var box := Rect2(x, y, 250.0, b.size.y)
	c.draw_rect(box, Color(0.05, 0.035, 0.045, 0.9))
	c.draw_rect(box, EDGE.darkened(0.45), false, 1.0)
	c.draw_texture_rect_region(main._sheet, Rect2(x + (250.0 - pw) * 0.5, y + 14.0, pw, ph), Rect2(pr[0], pr[1], pr[2], pr[3]))
	var ly := y + ph + 44.0
	c.draw_string(f, Vector2(x, ly), "Level %d" % combat.level, HORIZONTAL_ALIGNMENT_CENTER, 250.0, 26, GOLD)
	_bar(c, Rect2(x + 24.0, ly + 12.0, 202.0, 8.0), float(combat.xp) / float(combat.xp_need()), Color(0.55, 0.75, 1.0))
	c.draw_string(f, Vector2(x, ly + 38.0), "%d / %d to the next level" % [combat.xp, combat.xp_need()], HORIZONTAL_ALIGNMENT_CENTER, 250.0, 13, DIM)
	ly += 70.0
	for s in loot.SLOTS:
		var it: Dictionary = loot.worn[s]
		c.draw_string(f, Vector2(x + 14.0, ly), str(SLOT_NAME[s]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		c.draw_string(f, Vector2(x + 14.0, ly + 18.0), str(it["name"]) if not it.is_empty() else "nothing", HORIZONTAL_ALIGNMENT_LEFT, 226.0, 15,
			loot.colour(it) if not it.is_empty() else Color(0.5, 0.47, 0.45))
		ly += 42.0
	# the stats in the middle
	var mx := x + 270.0
	var mw := b.size.x - 270.0 - 300.0
	var has: bool = combat.points > 0
	var pulse := 0.7 + 0.3 * sin(Time.get_ticks_msec() / 160.0)
	c.draw_string(f, Vector2(mx, y + 26.0), "%d point%s to spend" % [combat.points, "" if combat.points == 1 else "s"] if has
		else "No points to spend - each level brings 3", HORIZONTAL_ALIGNMENT_LEFT, mw, 24 if has else 18,
		Color(1.0, 0.85, 0.35, pulse) if has else DIM)
	var ry := y + 46.0
	var rh := minf(84.0, (b.size.y - 56.0) / combat.STATS.size())
	for i in combat.STATS.size():
		var sk: String = combat.STATS[i]
		var info: Array = combat.STAT_INFO[sk]
		var rr := Rect2(mx, ry + i * rh, mw, rh - 8.0)
		var col: Color = STAT_COL.get(sk, GOLD)
		c.draw_rect(rr, Color(0.07, 0.05, 0.06, 0.95))
		if row == i:
			c.draw_rect(rr, Color(col.r, col.g, col.b, 0.14))
			c.draw_rect(rr, Color(col.r, col.g, col.b, 0.9), false, 2.0)
		else:
			c.draw_rect(rr, Color(0.3, 0.25, 0.22), false, 1.0)
		c.draw_rect(Rect2(rr.position, Vector2(6.0, rr.size.y)), col)
		var flash := _spent_t * 2.0 if _spent_k == sk else 0.0
		c.draw_string(f, rr.position + Vector2(20, 30), str(info[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col.lerp(Color.WHITE, flash))
		c.draw_string(f, rr.position + Vector2(150, 32), str(combat.stats[sk]), HORIZONTAL_ALIGNMENT_LEFT, -1, 30 + int(8.0 * flash), INK)
		c.draw_string(f, rr.position + Vector2(20, rr.size.y - 12.0), str(info[1]), HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 100.0, 14, DIM)
		var pb := Rect2(rr.end.x - 66.0, rr.position.y + (rr.size.y - 52.0) * 0.5, 54.0, 52.0)
		_hit.append([Rect2(rr.position, Vector2(rr.size.x - 72.0, rr.size.y)), "stat", i])
		_button(c, f, pb, "+", has, "plus", i, 34, has and row == i)
	# what it all comes to, on the right
	var sx := b.end.x - 280.0
	c.draw_string(f, Vector2(sx, y + 26.0), "What it comes to", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)
	var lines: Array = [
		["Damage", "%d" % int(combat.hero_damage())],
		["Critical chance", "%.1f%%" % (combat.crit_chance() * 100.0)],
		["Critical blow", "x %.2f" % combat.crit_mult()],
		["Health", "%d" % int(combat.hp_max)],
		["Mending (out of a fight)", "%.1f / s" % (4.0 + 0.35 * combat.stats["vigor"])],
		["Skill damage", "+%d%%" % int(2 * combat.stats["spirit"])],
		["Skill cooldowns", "-%d%%" % int(mini(40, combat.stats["spirit"]))],
		["Dash ready", "%.2f s" % (0.45 * maxf(0.6, 1.0 - 0.01 * float(combat.stats["agility"])))],
		["Carry weight", "%d / %d" % [int(ceilf(loot.carried())), int(loot.carry_max())]],
		["Gold", "%d" % play.gold],
		["Foes slain", "%d" % combat.kills],
	]
	var sy := y + 58.0
	for l in lines:
		c.draw_string(f, Vector2(sx, sy), str(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
		c.draw_string(f, Vector2(sx, sy), str(l[1]), HORIZONTAL_ALIGNMENT_RIGHT, 276.0, 17, INK)
		sy += 30.0
	c.draw_string(f, Vector2(sx, b.end.y - 26.0), "A chapel on your land gives your", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
	c.draw_string(f, Vector2(sx, b.end.y - 8.0), "points back to spend again.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)


func _draw_bag(c: Control, f: Font, b: Rect2) -> void:
	var x := b.position.x
	var y := b.position.y
	var step := CELL + GAP
	# what you wear
	c.draw_string(f, Vector2(x, y + 16.0), "Wearing", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	for i in 3:
		var s: String = loot.SLOTS[i]
		_cell_box(c, f, Rect2(x + i * step, y + 26.0, CELL, CELL), loot.worn[s], i, str(SLOT_NAME[s]))
	c.draw_string(f, Vector2(x + 3 * step + 14.0, y + 52.0), "gold  %d" % play.gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, GOLD)
	c.draw_string(f, Vector2(x + 3 * step + 14.0, y + 76.0), "potions  %d / %d" % [play.potions, play.potion_max], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.75, 0.75))
	# what you carry
	var gy := y + 26.0 + CELL + 34.0
	c.draw_string(f, Vector2(x, gy - 8.0), "Carrying", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	var items := _items()
	for i in COLS * ROWS:
		var it: Dictionary = items[i] if i < items.size() else {}
		_cell_box(c, f, Rect2(x + (i % COLS) * step, gy + (i / COLS) * step, CELL, CELL), it, 3 + i)
	# the weight
	var by := gy + ROWS * step + 22.0
	var have: float = loot.carried()
	var cap: float = loot.carry_max()
	var u := have / maxf(cap, 1.0)
	c.draw_string(f, Vector2(x, by), "Weight  %d / %d" % [int(ceilf(have)), int(cap)], HORIZONTAL_ALIGNMENT_LEFT, -1, 17,
		Color(1.0, 0.45, 0.35) if u > 0.9 else INK)
	_bar(c, Rect2(x + 170.0, by - 13.0, COLS * step - 176.0, 12.0), u, Color(0.95, 0.35, 0.25) if u > 0.9 else Color(0.9, 0.72, 0.35))
	c.draw_string(f, Vector2(x, by + 22.0), "When it is full, new finds are sold where they fall.",
		HORIZONTAL_ALIGNMENT_LEFT, COLS * step, 13, DIM)
	c.draw_string(f, Vector2(x, by + 39.0), "Put points in Pack (Hero page) to carry more.",
		HORIZONTAL_ALIGNMENT_LEFT, COLS * step, 13, DIM)
	# the piece under the cursor
	var dx := x + COLS * step + 22.0
	var dw := b.end.x - dx
	var box := Rect2(dx, y, dw, b.size.y)
	c.draw_rect(box, Color(0.05, 0.035, 0.045, 0.9))
	c.draw_rect(box, EDGE.darkened(0.45), false, 1.0)
	var s := _sel()
	var it: Dictionary = s[0]
	if it.is_empty():
		c.draw_string(f, Vector2(dx, y + 60.0), "An empty place.", HORIZONTAL_ALIGNMENT_CENTER, dw, 18, DIM)
		c.draw_string(f, Vector2(dx, y + 90.0), "Foes drop gear; markets sell it;", HORIZONTAL_ALIGNMENT_CENTER, dw, 14, DIM)
		c.draw_string(f, Vector2(dx, y + 110.0), "chests and chiefs hold the best.", HORIZONTAL_ALIGNMENT_CENTER, dw, 14, DIM)
		return
	var col: Color = loot.colour(it)
	_icon(c, it, Rect2(dx + 16.0, y + 14.0, 84.0, 84.0))
	c.draw_string(f, Vector2(dx + 112.0, y + 40.0), str(it["name"]), HORIZONTAL_ALIGNMENT_LEFT, dw - 124.0, 21, col)
	c.draw_string(f, Vector2(dx + 112.0, y + 64.0), "%s %s   ·   level %d" % [loot.RARITY[int(it["r"])], str(it["slot"]), int(it["lv"])],
		HORIZONTAL_ALIGNMENT_LEFT, dw - 124.0, 14, DIM)
	c.draw_string(f, Vector2(dx + 112.0, y + 86.0), "weight %d   ·   worth %d gold" % [int(loot.weight(it)), int(it["value"])],
		HORIZONTAL_ALIGNMENT_LEFT, dw - 124.0, 14, DIM)
	var ly := y + 132.0
	for bit in str(loot.describe(it)).split(", "):
		c.draw_string(f, Vector2(dx + 20.0, ly), bit, HORIZONTAL_ALIGNMENT_LEFT, dw - 40.0, 19, INK)
		ly += 28.0
	ly += 8.0
	if s[1]:
		c.draw_string(f, Vector2(dx + 20.0, ly), "You are wearing this.", HORIZONTAL_ALIGNMENT_LEFT, dw - 40.0, 15, Color(0.6, 1.0, 0.6))
	else:
		var cmp: String = loot._compare(it)
		c.draw_string(f, Vector2(dx + 20.0, ly), cmp, HORIZONTAL_ALIGNMENT_LEFT, dw - 40.0, 15,
			Color(0.6, 1.0, 0.6) if cmp.begins_with("+") and not cmp.begins_with("+0") else (Color(1.0, 0.55, 0.5) if cmp.begins_with("-") else DIM))
		var bw := (dw - 52.0) * 0.5
		_button(c, f, Rect2(dx + 20.0, box.end.y - 66.0, bw, 50.0), "Wear  (E)", true, "wear", null, 19, true)
		_button(c, f, Rect2(dx + 32.0 + bw, box.end.y - 66.0, bw, 50.0), "Sure?  (X)" if _drop_arm == cell else "Drop  (X)", true, "drop", null, 19,
			_drop_arm == cell)
		c.draw_string(f, Vector2(dx, box.end.y - 80.0), "Sell it at a market stall instead of dropping it.", HORIZONTAL_ALIGNMENT_CENTER, dw, 13, DIM)


func _draw_help(c: Control, f: Font, b: Rect2) -> void:
	var x := b.position.x
	var y := b.position.y
	page = clampi(page, 0, HELP.size() - 1)
	var pg: Array = HELP[page]
	# the pages down the left
	for i in HELP.size():
		_button(c, f, Rect2(x, y + i * 54.0, 230.0, 46.0), str(HELP[i][0]), true, "page", i - page, 16, i == page)
	var tx := x + 260.0
	var tw := b.end.x - tx
	c.draw_string(f, Vector2(tx, y + 28.0), str(pg[0]), HORIZONTAL_ALIGNMENT_LEFT, tw, 26, GOLD)
	var ly := y + 70.0
	var lh := minf(44.0, (b.size.y - 90.0) / maxf(1.0, float((pg[1] as Array).size())))
	for l in pg[1]:
		if str(l[0]) == "":
			c.draw_string(f, Vector2(tx, ly), str(l[1]), HORIZONTAL_ALIGNMENT_LEFT, tw, 19, INK)
		else:
			c.draw_string(f, Vector2(tx, ly), str(l[0]), HORIZONTAL_ALIGNMENT_LEFT, 250.0, 18, Color(1.0, 0.86, 0.55))
			c.draw_string(f, Vector2(tx + 262.0, ly), str(l[1]), HORIZONTAL_ALIGNMENT_LEFT, tw - 262.0, 17, INK)
		ly += lh
	if page == HELP.size() - 1 and main.story != null:       # the story page ends on what to do now
		var sl: Array = main.story.hud_lines()
		if sl.size() == 2:
			c.draw_string(f, Vector2(tx, ly + 14.0), "Now:  " + str(sl[1]), HORIZONTAL_ALIGNMENT_LEFT, tw, 19, Color(1.0, 0.72, 0.35))
