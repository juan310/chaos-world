extends RefCounted
## Claude, 2026-12-09: the character screen (Sir: "an easier menu to open bag and set level points, it looks blunt
## right now, and a weight limit that can be upgraded with points"). One screen, three pages, every part of it a
## button you can click, tap or reach with the keys:
##   Hero (P)  the hero's picture, level and gear; the five stats, each with a big + button; what the numbers come to
##   Bag  (I)  what you wear and what you carry as a grid of pictures in their rarity's colours; the piece under the
##             cursor with its powers, how it compares with what you wear, its weight; Wear and Drop; the carry bar
##   Skills (N) Claude, 2026-12-10: the calling's eight skills and its ultimate - learn them, rank them up (a point a
##             level), choose a twist at rank 3, put four on Q E R F; and the choice of a calling itself (five panels)
##   Help (F1) the keys, how every activity in the game works, and the story so far
## Owned by play.gd (play.sheet); play draws it and hands it the input while it is open.

const Blade = preload("res://blade.gd")
const TABS := [["hero", "Hero", "P"], ["skills", "Skills", "N"], ["bag", "Bag", "I"], ["help", "Help", "F1"]]
const COLS := 9
const ROWS := 5
const CELL := 55.0
const GAP := 5.0
const INK := Color(1.0, 0.95, 0.85)
const DIM := Color(0.72, 0.68, 0.64)
const GOLD := Color(1.0, 0.82, 0.4)
const EDGE := Color(0.75, 0.55, 0.3)
const ArmourIcons = preload("res://armour_icons.gd")
const SLOT_NAME := {"weapon":"Weapon","helmet":"Helmet","armour":"Chest","arms":"Arms","waist":"Waist","legs":"Legs","charm":"Charm","cloak":"Cloak"}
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
		["Q   E   R   F", "the four skills of your calling. They cost Ember (the orange bar)."],
		["", "Ember comes back with every blow you land and every foe that falls."],
		["C", "your calling's ultimate, when the Sun bar (yellow) is full. Fights fill it."],
		["G", "guard: blows hurt far less. Press it just as a blow lands and you parry it."],
		["A foe with its guard broken", "attack it for a finisher: a great blow that cannot miss"],
		["H", "drink a healing potion"],
		["Red marks on the ground", "a foe's blow is coming there: step or dash out before it fills"],
	]],
	["Your hero", [
		["P", "this screen's Hero page: spend stat points (3 for every level)"],
		["N", "Skills: a point for every level. Learn, rank up, and choose what sits on Q E R F."],
		["I", "the Bag: wear what you find, drop what you do not want"],
		["Carry weight", "every piece weighs something. Pack (a stat) raises what you can carry."],
		["O", "your party: who walks with you (two at a time)"],
		["U   Z", "U: the next order for your companions (free, on my mark, stay by me, hold).   Z: \"Together!\" - six seconds of fury"],
		["Joint moves", "while \"Together!\" rings, land a heavy blow (K): each companion joins it with a move of their own (a slam, a lit blade, a volley, a shield wall, twin cuts, a hex)"],
		["Tab", "the journal: bounties, places found, the story's scenes again"],
		["T", "travel to any beacon you have lit - and down into the Ember Pit: waves of foes for gold and gear"],
		["Y", "make camp outdoors: brew potions, hone the blade, cook a stew, draw a ward - and the anvil: temper and reforge your gear with ore"],
		["M   L   + / -", "the big map, your lantern on or off, zoom"],
		["F2   F5", "all sound off and on, the music alone off and on"],
		["A lord walks the land", "once a day, in the wild: follow the line under the clock, fell it for a hoard"],
		["Fishing", "make camp (Y) by water and cast a line: strike with J when the float plunges"],
		["Gems", "elites and bosses carry them: set them in your gear's sockets at camp's anvil (Y), fuse three into one"],
		["Tracks", "in the wild: step on the sign, follow the prints, strike the sleeping beast first for an ambush"],
		["Sieges", "in a town by night the bells may ring: break three waves with the watch and the town pays"],
		["The sky", "rain and fog shorten how far foes see; ash feeds your Ember; in a storm, lightning falls where a circle shows"],
		["Esc", "save and leave. The game also saves by itself, often."],
	]],
	["Armor and sets", [
		["Seven Seals", "Travel > Demon Gates for a whip and seven domains from level 40."],
		["Armor", "Helmet, chest, arms, waist, legs, charm and cloak."],
		["Seal bonuses", "3 gain 25% Ember, 5 add 20% damage, 7 add 12% crit and 55% crit damage."],
		["Rarity", "Common, Magic, Rare, Epic, Legendary."],
		["Ordinary armor", "Higher ranks can roll more powers. Compare before swapping."],
		["Legendary chests", "Each of these works on its own."],
		["The Warden's Shroud", "Reduces damage and earns more Ember on hit."],
		["Cinderplate", "Reduces damage and makes your attacks hit harder."],
		["Widowweave", "Hunt the Brine Widow in the Saltgrave Sea Caves."],
		["Each victory", "40% chance of a piece. Missing pieces come first."],
		["Widowveil / Venom Grips", "The helm adds critical chance. The grips add damage."],
		["Carapace / Greaves", "Both reduce incoming damage."],
		["Spinner's Sash", "Gain extra Ember when you hit an enemy."],
		["Wear any two", "Take 6% less damage."],
		["Wear all five", "Also deal 10% more damage and cut through floor webs."],
	]],
	["Boss hunts", [
		["Hunting sets", "Win for a 40% roll at a missing piece. Leave to reset."],
		["Old Barrow", "Burial Gold   /   Rare   /   The Barrow King"],
		["Two / five", "5% less harm   /   40% more guard damage"],
		["The Drowned Bell", "Deep Chime   /   Epic   /   The Bell-Drowned Abbot"],
		["Two / five", "15% more Ember on hit   /   22% more skill damage"],
		["Saltgrave Sea Caves", "Widowweave   /   Legendary   /   The Brine Widow"],
		["Two / five", "6% less harm   /   Cut floor webs and deal 10% more damage"],
		["The Sunken Forges", "Slagheart   /   Epic   /   Forgemaster Ulric"],
		["Two / five", "8% more damage   /   Charged strikes ignite enemies"],
		["The Ice Caves", "Frostfang   /   Legendary   /   Rimefang"],
		["Two / five", "+5% critical chance   /   Critical hits chill enemies"],
		["Sorrowmere Crypts", "Duskthorn   /   Legendary   /   The Shroud Queen"],
		["Two / five", "+20% critical damage   /   Direct kills heal 4% max HP"],
	]],
	["Knight orders", [
		["Boss rematches", "40% armor, 20% weapon, 40% neither. Return to retry."],
		["Sunken Chapel", "Sunward armor and Dawnspire, the sun sword"],
		["The Storm Eye", "Stormguard armor and Skybreaker, the storm glaive"],
		["Gravewatch", "Hollowguard armor and Knellstar, the void mace"],
		["Direct hits", "Knight set (5) and weapon each add 10% damage."],
		["Mixed elements", "Your weapon chooses the effect and bonus below."],
		["Light", "15% extra against undead"],
		["Lightning", "15% extra on critical hits"],
		["Void", "15% extra below 35% enemy health. Also on Gloamcleaver."],
		["Fire", "Ashbringer deals 15% extra on heavy strikes."]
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
var cell := COLS
var page := 0
var _hit: Array = []                   # [Rect2, what, arg]: everything that can be clicked, rebuilt as it is drawn
var _drop_arm := -1
var _spent_t := 0.0
var _spent_k := ""
# Claude, 2026-12-10: the Skills page and the choice of a calling
var srow := 0                          # the skill under the cursor (0..7 the skills, 8 the ultimate)
var pick := false                      # the five callings are up, to choose from
var pick_must := false                 # ... and the screen stays until one is taken
var pick_i := 0
var _pick_arm := -1
var _learn_t := 0.0


func setup(p) -> void:
	play = p
	combat = p.combat
	loot = p.loot
	main = p.main


func show(t := "hero") -> void:
	open = true
	tab = t
	_drop_arm = -1
	if t == "skills" and play.calling.id == "":
		pick_calling(true)


func close() -> void:
	if pick and pick_must:
		return                               # a calling must be taken
	pick = false
	open = false


## the five callings, to choose one. must: nothing else until it is done (a new hero, an old save); else it is the
## priest's unmaking, paid for when the choice is made
func pick_calling(must: bool) -> void:
	open = true
	tab = "skills"
	pick = true
	pick_must = must
	_pick_arm = -1
	pick_i = maxi(0, play.calling.ORDER.find(play.calling.id))


func _take_calling() -> void:
	var cl = play.calling
	var which: String = cl.ORDER[pick_i]
	if _pick_arm != pick_i:                  # asked twice: it is for good
		_pick_arm = pick_i
		return
	if not pick_must:
		if which == cl.id:
			pick = false
			return
		if play.gold < play.recall_cost():
			play._say("The priest asks %d gold for that - you have %d." % [play.recall_cost(), play.gold])
			pick = false
			return
		play.gold -= play.recall_cost()
	cl.choose(which)
	# Let Cinder take over after the first choice. Respecs stay on the skills tab.
	if pick_must: open=false
	pick = false
	pick_must = false
	srow = 0
	var hp: Vector2 = play.hero.global_position
	combat.bloom(hp + Vector2(0, -24), 90.0, cl.CALLINGS[which]["col"], 0.9)
	combat.ring(hp, 120.0, cl.CALLINGS[which]["col"], 0.6, 6.0)
	play._banner(str(cl.CALLINGS[which]["n"]).to_upper(), "your calling, of %s" % str(cl.CALLINGS[which]["of"]))
	play._say("You are a %s. %s" % [cl.title(), ("You have %d skill points to spend here." % cl.sp) if cl.sp > 0
		else "Q and E are your first two skills. Every level brings a skill point (N)."])
	play.save_game()


func _skill_list() -> Array:
	var cl = play.calling
	if cl.id == "":
		return []
	var l: Array = (cl.CALLINGS[cl.id]["skills"] as Array).duplicate()
	l.append(cl.ult)
	return l


func _learn() -> void:
	var cl = play.calling
	var l := _skill_list()
	if srow >= l.size():
		return
	var sk: String = l[srow]
	if cl.DEF[sk].get("ult", false):
		play._say("%s is your ultimate: it is yours already. C, when the Sun bar is full." % str(cl.DEF[sk]["n"]))
		return
	if cl.learn(sk):
		_learn_t = 0.5
		combat.ring(play.hero.global_position + Vector2(0, -20), 60.0, cl.CALLINGS[cl.id]["col"], 0.4, 3.0)
	else:
		play._say(cl.can_learn(sk) + ".")


func _assign(i: int) -> void:
	var cl = play.calling
	var l := _skill_list()
	if srow >= l.size():
		return
	var sk: String = l[srow]
	if not cl.assign(sk, i):
		if cl.R(sk) <= 0:
			play._say("Learn it first (Enter).")
		elif cl.DEF[sk].get("passive", false):
			play._say("%s is always on - it needs no key." % str(cl.DEF[sk]["n"]))
		elif cl.DEF[sk].get("ult", false):
			play._say("The ultimate sits on C.")


# ------------------------------------------------------------------------------------------------ what is in the bag
func _items() -> Array:
	var sorted: Array = loot.bag.duplicate()
	sorted.sort_custom(func(a, b): return int(a["r"]) * 1000 + int(a["lv"]) > int(b["r"]) * 1000 + int(b["lv"]))
	return sorted


## the piece under the cursor ({} for an empty place) and whether it is worn
func _sel() -> Array:
	if cell == COLS-1:
		return [loot.silk_cache.front() if not loot.silk_cache.is_empty() else {}, true]
	if cell < COLS:
		return [loot.worn[loot.SLOTS[cell]], true]
	var items := _items()
	var i := cell - COLS
	return [items[i] if i < items.size() else {}, false]


func _wear() -> void:
	var s := _sel()
	if (s[0] as Dictionary).is_empty(): return
	if cell == COLS-1:
		if not loot.claim_silk(): return
	elif s[1]:
		if not loot.take_off(s[0]): return
	else:
		loot.wear(s[0])
		cell = loot.SLOTS.find(s[0]["slot"])
	combat.ring(play.hero.global_position + Vector2(0, -20), 50.0, loot.colour(s[0]), 0.4, 3.0)
	_drop_arm = -1


func _drop() -> void:
	var s := _sel()
	if (s[0] as Dictionary).is_empty() or s[1]:
		return
	if _drop_arm != cell:                    # asked twice, so a slip of the finger loses nothing
		_drop_arm = cell
		return
	loot._remove_bag(s[0])
	loot._gems_back(s[0])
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
	elif tab == "skills":
		srow = clampi(srow + dy, 0, 8)
	elif tab == "help":
		page = posmod(page + dx + dy, HELP.size())
	else:
		if cell < COLS:
			if dy > 0:
				cell = COLS + mini(cell, COLS - 1)
			else:
				cell = clampi(cell + dx, 0, COLS-1)
		else:
			var i := cell - COLS
			var cx := i % COLS
			var cy := i / COLS
			if dy < 0 and cy == 0:
				cell = cx
				return
			cx = clampi(cx + dx, 0, COLS - 1)
			cy = clampi(cy + dy, 0, ROWS - 1)
			cell = COLS + mini(loot.BAG_MAX-1,cy * COLS + cx)


func _confirm() -> void:
	if tab == "hero":
		_spend(combat.STATS[row])
	elif tab == "skills":
		_learn()
	elif tab == "bag":
		_wear()
	else:
		page = posmod(page + 1, HELP.size())


func _pick_input(e: InputEvent) -> bool:
	var n: int = play.calling.ORDER.size()
	if e is InputEventKey:
		if not e.pressed or e.echo:
			return true
		match e.keycode:
			KEY_A, KEY_LEFT:
				pick_i = posmod(pick_i - 1, n)
				_pick_arm = -1
			KEY_D, KEY_RIGHT:
				pick_i = posmod(pick_i + 1, n)
				_pick_arm = -1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E, KEY_J:
				_take_calling()
			KEY_ESCAPE, KEY_BACKSPACE:
				if _pick_arm >= 0:
					_pick_arm = -1
				else:
					close()
			_:
				var k: int = e.keycode - KEY_1
				if k >= 0 and k < n:
					pick_i = k
					_pick_arm = -1
		return true
	if e is InputEventJoypadButton:
		if not e.pressed:
			return true
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER:
				pick_i = posmod(pick_i - 1, n)
				_pick_arm = -1
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER:
				pick_i = posmod(pick_i + 1, n)
				_pick_arm = -1
			JOY_BUTTON_A, JOY_BUTTON_X:
				_take_calling()
			JOY_BUTTON_B, JOY_BUTTON_BACK:
				if _pick_arm >= 0:
					_pick_arm = -1
				else:
					close()
		return true
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
		if click:
			for h in _hit:
				if not (h[0] as Rect2).has_point(e.position):
					continue
				if str(h[1]) == "take":
					pick_i = int(h[2])
					_pick_arm = pick_i if _pick_arm != pick_i else _pick_arm
					if _pick_arm == pick_i:
						_take_calling()
				elif str(h[1]) == "pick":
					if pick_i != int(h[2]):
						pick_i = int(h[2])
						_pick_arm = -1
				elif str(h[1]) == "close":
					close()
				break
		return e is InputEventMouseButton
	return false


func handle_input(e: InputEvent) -> bool:
	if pick:
		return _pick_input(e)
	if e is InputEventKey:
		if not e.pressed:
			return true
		var cl = play.calling
		if tab == "skills" and not e.echo:           # Claude, 2026-12-10: the Skills page's own keys
			var took := true
			match e.keycode:
				KEY_Q:
					_assign(0)
				KEY_E:
					_assign(1)
				KEY_R:
					_assign(2)
				KEY_F:
					_assign(3)
				KEY_1, KEY_2:
					if cl.ask_twist != "":
						cl.pick_twist(1 if e.keycode == KEY_1 else 2)
						_learn_t = 0.5
					else:
						took = false
				KEY_N:
					close()
				_:
					took = false
			if took:
				return true
		match e.keycode:
			KEY_N:
				show("skills")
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
				show("skills")
			KEY_3:
				tab = "bag"
			KEY_4:
				tab = "help"
			KEY_W, KEY_UP:
				_move(0, -1)
			KEY_S, KEY_DOWN:
				_move(0, 1)
			KEY_A, KEY_LEFT:
				_move(-1, 0)
			KEY_D, KEY_RIGHT:
				if tab == "hero" or tab == "skills":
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
				elif tab == "skills":                # the pad puts the skill on the next key round
					var sl := _skill_list()
					if srow < sl.size():
						_assign(posmod(play.calling.slots.find(sl[srow]) + 1, 4))
			JOY_BUTTON_Y:
				if tab == "skills" and play.calling.ask_twist != "":
					play.calling.pick_twist(2)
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
					if click and cell == int(h[2]) and int(h[2]) >= COLS and _drop_arm < 0:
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
						show(str(h[2]))
				"srow":
					srow = int(h[2])
				"learn":
					if click:
						_learn()
				"slot":
					if click:
						_assign(int(h[2]))
				"twist":
					if click and play.calling.ask_twist != "":
						play.calling.pick_twist(int(h[2]))
						_learn_t = 0.5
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
	if it.has("seal") or str(it["slot"]) in ArmourIcons.CUTS:
		var icon_tex := ArmourIcons.fitted(it)
		var side := floorf(r.size.x-6.0)
		c.draw_texture_rect(icon_tex,Rect2(mid-Vector2.ONE*side*0.5,Vector2.ONE*side),false)
		return
	match str(it["slot"]):
		"weapon":
			var kind: String = Blade.kind_of(str(it["name"]))
			var tex: Texture2D = Blade.icon(kind, int(it["r"]), str(it["name"]))
			var k := r.size.x / 62.0
			c.draw_set_transform(mid, -PI * 0.25, Vector2(k * (1.15 if kind == "glaive" else 1.55), k * 1.55))
			c.draw_texture(tex, Vector2(-30.0 if kind == "glaive" else -22.0, -8.5))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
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
	_learn_t = maxf(0.0, _learn_t - 0.016)
	c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.0, 0.0, 0.0, 0.55 if not pick else 0.78))
	var w := minf(1180.0, vp.x - 40.0)
	var h := minf(690.0, vp.y - 40.0)
	var r := Rect2((vp - Vector2(w, h)) * 0.5, Vector2(w, h))
	play._panel(c, r)
	if pick:
		_draw_pick(c, f, r)
		return
	var x := r.position.x
	var y := r.position.y
	# the pages along the top
	var tx := x + 20.0
	for t in TABS:
		var tr := Rect2(tx, y + 14.0, 170.0, 42.0)
		var label := "%s   (%s)" % [t[1], t[2]]
		if t[0] == "hero" and combat.points > 0:
			label = "%s  +%d   (%s)" % [t[1], combat.points, t[2]]
		elif t[0] == "skills" and play.calling.sp > 0:
			label = "%s  +%d   (%s)" % [t[1], play.calling.sp, t[2]]
		_button(c, f, tr, label, true, "tab", t[0], 19, tab == t[0])
		tx += 180.0
	_button(c, f, Rect2(r.end.x - 130.0, y + 14.0, 110.0, 42.0), "Close  (Esc)", true, "close", null, 15)
	c.draw_line(Vector2(x + 14, y + 66), Vector2(r.end.x - 14, y + 66), EDGE.darkened(0.3), 1.0)
	var body := Rect2(x + 20.0, y + 78.0, w - 40.0, h - 78.0 - 40.0)
	match tab:
		"hero":
			_draw_hero(c, f, body)
		"skills":
			_draw_skills(c, f, body)
		"bag":
			_draw_bag(c, f, body)
		_:
			_draw_help(c, f, body)
	var foot := {"hero": "W / S choose a stat      E or D spend a point      Tab next page",
		"skills": "W / S choose a skill      Enter learn or rank up      Q E R F put it on that key      Tab next page",
		"bag": "W A S D move      E equip / remove / claim      X drop      Tab next page",
		"help": "A / D turn the page      Tab next page"}
	c.draw_string(f, Vector2(x, r.end.y - 13.0), str(foot[tab]) + "      or click anything", HORIZONTAL_ALIGNMENT_CENTER, w, 14, DIM)


func _draw_hero(c: Control, f: Font, b: Rect2) -> void:
	var x := b.position.x
	var y := b.position.y
	# the hero, level and gear on the left
	var pw := 144.0
	var ph := 192.0
	var box := Rect2(x, y, 250.0, b.size.y)
	c.draw_rect(box, Color(0.05, 0.035, 0.045, 0.9))
	c.draw_rect(box, EDGE.darkened(0.45), false, 1.0)
	c.draw_texture_rect(play.hero.portrait(), Rect2(x + (250.0 - pw) * 0.5, y + 6.0, pw, ph), false)
	var ly := y + ph + 32.0
	c.draw_string(f, Vector2(x, ly), "Level %d   %s" % [combat.level, play.calling.title()], HORIZONTAL_ALIGNMENT_CENTER, 250.0, 24, GOLD)
	_bar(c, Rect2(x + 24.0, ly + 12.0, 202.0, 8.0), combat.xp_progress(), Color(0.55, 0.75, 1.0))
	c.draw_string(f, Vector2(x, ly + 38.0), "Maximum level reached" if combat.at_cap() else "%d / %d to the next level" % [combat.xp, combat.xp_need()], HORIZONTAL_ALIGNMENT_CENTER, 250.0, 13, DIM)
	ly += 64.0
	for s in loot.SLOTS:
		var it: Dictionary = loot.worn[s]
		c.draw_string(f, Vector2(x + 14.0, ly), str(SLOT_NAME[s]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		var title := str(it.get("name","nothing"))
		var fs := 15
		while fs>11 and f.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>226: fs-=1
		c.draw_string(f, Vector2(x + 14.0, ly + 18.0), title, HORIZONTAL_ALIGNMENT_LEFT, 226.0, fs,
			loot.colour(it) if not it.is_empty() else Color(0.5, 0.47, 0.45))
		ly += 33.0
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
	var set_title := "Boss armor"
	var most := 0
	var pairs := []
	for id in loot.Sets.DATA:
		var count: int = loot.set_count(id)
		if count>=2: pairs.append(loot.Sets.DATA[id].title)
		if count>most:
			most=count
			set_title=loot.Sets.DATA[id].title
	var sx := b.end.x - 280.0
	c.draw_string(f, Vector2(sx, y + 26.0), "What it comes to", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)
	var lines: Array = [
		["Damage", "%d" % int(combat.hero_damage())],
		["Critical chance", "%.1f%%" % (combat.crit_chance() * 100.0)],
		["Critical blow", "x %.2f" % combat.crit_mult()],
		["Health", "%d" % int(combat.hp_max)],
		["Gear protection", "%.1f%%" % (100.0*combat.gear["harm"])],
		[set_title, "%d / 5" % most],
		["Mending (out of a fight)", "%.1f / s" % (4.0 + 0.35 * combat.stats["vigor"])],
		["Skill damage", "+%d%%" % roundi(100*((1.0+0.02*combat.stats["spirit"])*(1.22 if combat.gear.get("full_set")=="bell" else 1.0)-1.0))],
		["Skill cooldowns", "-%d%%" % int(mini(40, combat.stats["spirit"]))],
		["Dash ready", "%.2f s" % (0.45 * maxf(0.6, 1.0 - 0.01 * float(combat.stats["agility"])))],
		["Carry weight", "%d / %d" % [int(ceilf(loot.carried())), int(loot.carry_max())]],
		["Gold", "%d" % play.gold],
		["Foes slain", "%d" % combat.kills],
	]
	var element: String=combat.gear.get("element","")
	if element!="":
		var labels: Dictionary=preload("res://knight_fx.gd").LABEL
		var both: bool=loot.Sets.RELICS.has(combat.gear.full_set) and combat.gear.weapon_element!=""
		var mix: String=labels[element]
		if both and element!=combat.gear.full_set: mix+=" / "+labels[combat.gear.full_set]
		lines.insert(1,["Elements",mix+(" +20%" if both else " +10%")])
	if pairs.size()==2:
		lines[5 if element=="" else 6]=["Set bonuses", " + ".join(pairs)]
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
	c.draw_string(f,Vector2(x+120,y+16),"Gold  %d     Potions  %d / %d" % [play.gold,play.potions,play.potion_max],HORIZONTAL_ALIGNMENT_RIGHT,COLS*step-126,15,DIM)
	for i in loot.SLOTS.size():
		var s: String = loot.SLOTS[i]
		_cell_box(c, f, Rect2(x + i * step, y + 26.0, CELL, CELL), loot.worn[s], i, str(SLOT_NAME[s]))
	var cached: Dictionary = loot.silk_cache.front() if not loot.silk_cache.is_empty() else {}
	_cell_box(c,f,Rect2(x+(COLS-1)*step,y+26,CELL,CELL),cached,COLS-1,"Cache")
	for i in COLS:
		var title: String = SLOT_NAME[loot.SLOTS[i]] if i<COLS-1 else "Cache %d" % loot.silk_cache.size()
		if (i==COLS-1 and not cached.is_empty()) or (i<COLS-1 and not loot.worn[loot.SLOTS[i]].is_empty()):
			c.draw_string(f,Vector2(x+i*step,y+103),title,HORIZONTAL_ALIGNMENT_CENTER,CELL,12,GOLD)
	# what you carry
	var gy := y + 26.0 + CELL + 54.0
	c.draw_string(f, Vector2(x, gy - 9.0), "Carrying", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	var items := _items()
	for i in loot.BAG_MAX:
		var it: Dictionary = items[i] if i < items.size() else {}
		_cell_box(c, f, Rect2(x + (i % COLS) * step, gy + (i / COLS) * step, CELL, CELL), it, COLS + i)
	# the weight
	var by := gy + ROWS * step + 22.0
	var have: float = loot.carried()
	var cap: float = loot.carry_max()
	var u := have / maxf(cap, 1.0)
	c.draw_string(f, Vector2(x, by), "Weight  %d / %d" % [int(ceilf(have)), int(cap)], HORIZONTAL_ALIGNMENT_LEFT, -1, 17,
		Color(1.0, 0.45, 0.35) if u > 0.9 else INK)
	_bar(c, Rect2(x + 170.0, by - 13.0, COLS * step - 176.0, 12.0), u, Color(0.95, 0.35, 0.25) if u > 0.9 else Color(0.9, 0.72, 0.35))
	c.draw_string(f, Vector2(x, by + 22.0), "Full bag? Boss gear goes to Cache. Other finds may be sold.",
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
		c.draw_string(f, Vector2(dx, y + 60.0), "Boss set cache" if cell==COLS-1 else "An empty place.", HORIZONTAL_ALIGNMENT_CENTER, dw, 18, DIM)
		c.draw_string(f, Vector2(dx, y + 90.0), "F1   ·   Boss hunts and Knight orders" if cell in [1,2,3,4,5,7] else "Find equipment in chests and markets.", HORIZONTAL_ALIGNMENT_CENTER, dw, 14, DIM)
		c.draw_string(f, Vector2(dx, y + 110.0), "Each victory gives a 40% chance of a piece." if cell in [1,2,3,4,5,7] else "", HORIZONTAL_ALIGNMENT_CENTER, dw, 14, DIM)
		return
	var col: Color = loot.colour(it)
	_icon(c, it, Rect2(dx + 16.0, y + 14.0, 84.0, 84.0))
	c.draw_string(f, Vector2(dx + 112.0, y + 40.0), str(it["name"]), HORIZONTAL_ALIGNMENT_LEFT, dw - 124.0, 21, col)
	c.draw_string(f, Vector2(dx + 112.0, y + 64.0), "%s %s   ·   level %d" % [loot.RARITY[int(it["r"])], str(SLOT_NAME[it["slot"]]), int(it["lv"])],
		HORIZONTAL_ALIGNMENT_LEFT, dw - 124.0, 14, DIM)
	c.draw_string(f, Vector2(dx + 112.0, y + 86.0), "weight %d   ·   worth %d gold" % [int(loot.weight(it)), int(it["value"])],
		HORIZONTAL_ALIGNMENT_LEFT, dw - 124.0, 14, DIM)
	var ly := y + 132.0
	for bit in str(loot.describe(it)).split(", "):
		c.draw_string(f, Vector2(dx + 20.0, ly), bit, HORIZONTAL_ALIGNMENT_LEFT, dw - 40.0, 19, INK)
		ly += 28.0
	ly += 8.0
	var fx=preload("res://knight_fx.gd")
	var school: String=fx.element_of(it.name)
	if it.slot=="weapon" and school!="":
		c.draw_string(f,Vector2(dx+20,ly+18),fx.LABEL[school]+"   +10% on direct hits",HORIZONTAL_ALIGNMENT_LEFT,dw-40,18,fx.TONE[school])
		c.draw_string(f,Vector2(dx+20,ly+46),"Extra 15% "+fx.TRAIT[school],HORIZONTAL_ALIGNMENT_LEFT,dw-40,16,INK)
		ly+=84
	if loot.Sets.DATA.has(it.get("set_id")):
		var data: Dictionary = loot.Sets.DATA[it.set_id]
		var count: int = loot.set_count(it.set_id)
		var silk := Color("77ebdb")
		c.draw_line(Vector2(dx+20,ly),Vector2(box.end.x-20,ly),silk.darkened(0.65))
		c.draw_string(f,Vector2(dx+20,ly+32),"%s    %d / 5 worn" % [data.title.to_upper(),count],HORIZONTAL_ALIGNMENT_LEFT,dw-40,18,silk)
		c.draw_string(f,Vector2(dx+20,ly+60),"2 pieces    "+data.two,HORIZONTAL_ALIGNMENT_LEFT,dw-40,16,silk if count>=2 else DIM)
		c.draw_string(f,Vector2(dx+20,ly+86),"5 pieces    "+data.five,HORIZONTAL_ALIGNMENT_LEFT,dw-40,16,silk if count==5 else DIM)
		c.draw_string(f,Vector2(dx+20,ly+118),str(loot.Sets.PLACE.find_key(it.set_id))+"   ·   40% chance per victory",HORIZONTAL_ALIGNMENT_LEFT,dw-40,14,DIM)
		ly+=160
	if s[1]:
		var cache := cell==COLS-1
		var fits: bool = loot.fits(it)
		_button(c,f,Rect2(dx+20,box.end.y-66,dw-40,50),("Claim  (E)" if cache else "Remove  (E)") if fits else "Make room in your bag",fits,"wear",null,19)
		c.draw_string(f, Vector2(dx + 20.0, ly), "Saved in your cache." if cache else "You are wearing this.", HORIZONTAL_ALIGNMENT_LEFT, dw - 40.0, 15, Color(0.6, 1.0, 0.6))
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
		_button(c, f, Rect2(x, y + i * minf(54.0, b.size.y / HELP.size()), 230.0, minf(46.0, b.size.y / HELP.size()-5)), str(HELP[i][0]), true, "page", i - page, 16, i == page)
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


# ------------------------------------------------------------------------------------------------ Claude, 2026-12-10: skills
func _draw_skills(c: Control, f: Font, b: Rect2) -> void:
	var cl = play.calling
	if cl.id == "":
		return
	var cal: Dictionary = cl.CALLINGS[cl.id]
	var ccol: Color = cal["col"]
	var x := b.position.x
	var y := b.position.y
	var l := _skill_list()
	srow = clampi(srow, 0, l.size() - 1)
	var lw := 500.0
	var pulse := 0.7 + 0.3 * sin(Time.get_ticks_msec() / 160.0)
	c.draw_string(f, Vector2(x, y + 24.0), str(cal["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ccol)
	c.draw_string(f, Vector2(x + 190.0, y + 24.0), "of %s" % str(cal["of"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
	c.draw_string(f, Vector2(x, y + 24.0), "%d skill point%s" % [cl.sp, "" if cl.sp == 1 else "s"] if cl.sp > 0 else "no skill points",
		HORIZONTAL_ALIGNMENT_RIGHT, lw, 20 if cl.sp > 0 else 15, Color(1.0, 0.85, 0.35, pulse) if cl.sp > 0 else DIM)
	var ry := y + 40.0
	var rh := minf(56.0, (b.size.y - 44.0) / float(l.size()))
	for i in l.size():
		var sk: String = l[i]
		var d: Dictionary = cl.DEF[sk]
		var rr := Rect2(x, ry + i * rh, lw, rh - 6.0)
		var rk: int = cl.R(sk)
		var is_ult: bool = d.get("ult", false)
		var passive: bool = d.get("passive", false)
		var can: bool = cl.can_learn(sk) == "" and not is_ult
		c.draw_rect(rr, Color(0.07, 0.05, 0.06, 0.95))
		if srow == i:
			c.draw_rect(rr, Color(ccol.r, ccol.g, ccol.b, 0.14))
			c.draw_rect(rr, Color(ccol.r, ccol.g, ccol.b, 0.9), false, 2.0)
		else:
			c.draw_rect(rr, Color(0.3, 0.25, 0.22), false, 1.0)
		cl.icon(c, sk, rr.position + Vector2(30.0, rr.size.y * 0.5), rk > 0, 0.95)
		c.draw_string(f, rr.position + Vector2(62.0, 22.0), str(d["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK if rk > 0 else DIM)
		var sub := ""
		var scol := DIM
		if is_ult:
			sub = "the ultimate  ·  C, when the Sun is full"
			scol = GOLD
		elif rk <= 0 and int(combat.level) < int(d["lv"]):
			sub = "at level %d" % int(d["lv"])
			scol = Color(0.85, 0.5, 0.45)
		elif rk <= 0:
			sub = "can be learnt" if cl.sp > 0 else "needs a skill point"
			scol = Color(0.6, 1.0, 0.6) if cl.sp > 0 else DIM
		elif passive:
			sub = "always on"
		else:
			sub = "%d Ember  ·  %.1f s" % [int(d["cost"]), cl.cd_full(sk)]
		c.draw_string(f, rr.position + Vector2(62.0, rr.size.y - 8.0), sub, HORIZONTAL_ALIGNMENT_LEFT, 250.0, 13, scol)
		if not is_ult:                                  # the five ranks
			for k in 5:
				var pr := Rect2(rr.end.x - 150.0 + k * 17.0, rr.position.y + rr.size.y * 0.5 - 6.0, 13.0, 12.0)
				c.draw_rect(pr, ccol if k < rk else Color(0.16, 0.13, 0.13))
				c.draw_rect(pr, Color(0.05, 0.04, 0.05), false, 1.0)
			if can:
				c.draw_string(f, Vector2(rr.end.x - 172.0, rr.position.y + rr.size.y * 0.5 + 7.0), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
					Color(1.0, 0.85, 0.35, pulse))
		var key := "C" if is_ult else ""
		var at: int = cl.slots.find(sk)
		if at >= 0:
			key = str(cl.KEYS[at])
		if key != "":
			var kr := Rect2(rr.end.x - 46.0, rr.position.y + rr.size.y * 0.5 - 15.0, 32.0, 30.0)
			c.draw_rect(kr, Color(0.2, 0.13, 0.09))
			c.draw_rect(kr, GOLD, false, 2.0)
			c.draw_string(f, kr.position + Vector2(0, 22.0), key, HORIZONTAL_ALIGNMENT_CENTER, 32.0, 18, INK)
		_hit.append([rr, "srow", i])
	# the skill under the cursor
	var dx := x + lw + 20.0
	var dw := b.end.x - dx
	var box := Rect2(dx, y, dw, b.size.y)
	c.draw_rect(box, Color(0.05, 0.035, 0.045, 0.9))
	c.draw_rect(box, EDGE.darkened(0.45), false, 1.0)
	var s: String = l[srow]
	var sd: Dictionary = cl.DEF[s]
	var r: int = cl.R(s)
	var ult: bool = sd.get("ult", false)
	var pas: bool = sd.get("passive", false)
	cl.icon(c, s, Vector2(dx + 46.0, y + 44.0), true, 1.7)
	c.draw_string(f, Vector2(dx + 96.0, y + 36.0), str(sd["n"]), HORIZONTAL_ALIGNMENT_LEFT, dw - 110.0, 24 + int(6.0 * _learn_t), ccol)
	var line := ""
	if ult:
		line = "Ultimate   ·   C   ·   costs a full Sun bar"
	elif pas:
		line = ("Rank %d / 5" % r if r > 0 else "Not learnt") + "   ·   passive: always on"
	else:
		line = ("Rank %d / 5" % r if r > 0 else "Not learnt") + "   ·   %d Ember   ·   ready every %.1f s" % [int(sd["cost"]), cl.cd_full(s)]
	c.draw_string(f, Vector2(dx + 96.0, y + 60.0), line, HORIZONTAL_ALIGNMENT_LEFT, dw - 110.0, 14, DIM)
	c.draw_multiline_string(f, Vector2(dx + 20.0, y + 104.0), str(sd["d"]), HORIZONTAL_ALIGNMENT_LEFT, dw - 40.0, 18, 2, INK)
	if not ult:
		c.draw_string(f, Vector2(dx + 20.0, y + 158.0), "Each rank: 12% stronger.  Rank 3: a twist.  Rank 5: ready a fifth sooner.",
			HORIZONTAL_ALIGNMENT_LEFT, dw - 40.0, 13, DIM)
	# the two twists
	var ty := y + 172.0
	if sd.has("tw"):
		var asking: bool = cl.ask_twist == s
		var have: int = cl.tw(s)
		c.draw_string(f, Vector2(dx + 20.0, ty + 14.0), "CHOOSE A TWIST  (1 or 2)" if asking else ("Twist" if have > 0 else "At rank 3, one of two twists:"),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.85, 0.35, pulse) if asking else GOLD)
		var bw := (dw - 52.0) * 0.5
		for k in 2:
			var tr := Rect2(dx + 20.0 + k * (bw + 12.0), ty + 24.0, bw, 92.0)
			var mine := have == k + 1
			c.draw_rect(tr, Color(0.2, 0.13, 0.09, 0.95) if (mine or asking) else Color(0.08, 0.06, 0.07, 0.9))
			c.draw_rect(tr, (Color(1.0, 0.85, 0.35, pulse) if asking else GOLD) if (mine or asking) else Color(0.3, 0.26, 0.24), false, 2.0)
			var tcol := INK if (mine or asking or have == 0) else Color(0.45, 0.42, 0.4)
			c.draw_string(f, tr.position + Vector2(12.0, 24.0), ("%d   " % (k + 1) if asking else "") + str(sd["tw"][k][0]), HORIZONTAL_ALIGNMENT_LEFT,
				bw - 20.0, 17, tcol if not mine else GOLD)
			c.draw_multiline_string(f, tr.position + Vector2(12.0, 46.0), str(sd["tw"][k][1]), HORIZONTAL_ALIGNMENT_LEFT, bw - 24.0, 14, 3, tcol)
			if asking:
				_hit.append([tr, "twist", k + 1])
	# learn, and the four keys
	var by := y + 316.0
	if not ult:
		var why: String = cl.can_learn(s)
		_button(c, f, Rect2(dx + 20.0, by, 210.0, 48.0), ("Learn" if r <= 0 else ("Rank up" if r < 5 else "Highest rank")) + ("  (Enter)" if r < 5 else ""),
			why == "", "learn", null, 18, why == "")
		if why != "" and r < 5:
			c.draw_string(f, Vector2(dx + 20.0, by + 68.0), why, HORIZONTAL_ALIGNMENT_LEFT, 300.0, 13, Color(0.85, 0.6, 0.5))
		if not pas:
			c.draw_string(f, Vector2(dx + 252.0, by - 6.0), "On key:", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
			for k in 4:
				_button(c, f, Rect2(dx + 250.0 + k * 58.0, by, 50.0, 48.0), str(cl.KEYS[k]), r > 0, "slot", k, 20, r > 0 and cl.slots[k] == s)
	# the calling's own gifts, by level
	var gy := y + 398.0
	c.draw_line(Vector2(dx + 14.0, gy - 14.0), Vector2(box.end.x - 14.0, gy - 14.0), EDGE.darkened(0.4), 1.0)
	c.draw_string(f, Vector2(dx + 20.0, gy + 6.0), "Gifts of the %s  (they wake by themselves)" % str(cal["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GOLD)
	var gh := minf(24.0, (box.end.y - gy - 16.0) / 6.0)
	for k in 6:
		var on: bool = int(combat.level) >= int(cl.PASSIVE_LV[k])
		var gl := gy + 28.0 + k * gh
		c.draw_string(f, Vector2(dx + 20.0, gl), "Lv %d" % int(cl.PASSIVE_LV[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ccol if on else Color(0.45, 0.42, 0.4))
		c.draw_string(f, Vector2(dx + 70.0, gl), str(cal["pas"][k][0]), HORIZONTAL_ALIGNMENT_LEFT, 130.0, 14, INK if on else Color(0.5, 0.47, 0.45))
		c.draw_string(f, Vector2(dx + 200.0, gl), str(cal["pas"][k][1]), HORIZONTAL_ALIGNMENT_LEFT, dw - 214.0, 13, DIM if on else Color(0.42, 0.4, 0.38))


## the five callings side by side
func _draw_pick(c: Control, f: Font, r: Rect2) -> void:
	var cl = play.calling
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 150.0)
	c.draw_string(f, Vector2(x, y + 44.0), "CHOOSE YOUR CALLING", HORIZONTAL_ALIGNMENT_CENTER, w, 30, GOLD)
	c.draw_string(f, Vector2(x, y + 68.0), "It is how you will fight from here on. Each has eight skills and an ultimate of its own." if pick_must
		else "The priest unmakes what you were, for %d gold. Your skill points come back to spend." % play.recall_cost(),
		HORIZONTAL_ALIGNMENT_CENTER, w, 15, DIM)
	if not pick_must:
		_button(c, f, Rect2(r.end.x - 130.0, y + 14.0, 110.0, 42.0), "Close  (Esc)", true, "close", null, 15)
	var n: int = cl.ORDER.size()
	var gap := 12.0
	var pw := (w - 40.0 - gap * (n - 1)) / n
	var top := y + 86.0
	var ph := r.size.y - 86.0 - 44.0
	for i in n:
		var id: String = cl.ORDER[i]
		var cal: Dictionary = cl.CALLINGS[id]
		var col: Color = cal["col"]
		var pr := Rect2(x + 20.0 + i * (pw + gap), top, pw, ph)
		var here := pick_i == i
		c.draw_rect(pr, Color(0.06, 0.045, 0.055, 0.96))
		c.draw_rect(Rect2(pr.position, Vector2(pw, 6.0)), col)
		if here:
			c.draw_rect(pr, Color(col.r, col.g, col.b, 0.1))
			c.draw_rect(pr.grow(2.0), Color(col.r, col.g, col.b, pulse), false, 3.0)
		else:
			c.draw_rect(pr, Color(0.3, 0.26, 0.24), false, 1.0)
		# its weapon
		var kind := str(cal["weapon"]) if str(cal["weapon"]) != "" else "sword"
		var tex: Texture2D = Blade.icon(kind, 2 if here else 0)
		var mid := pr.position + Vector2(pw * 0.5, 62.0)
		c.draw_circle(mid, 40.0, Color(col.r, col.g, col.b, 0.12 if not here else 0.22))
		c.draw_set_transform(mid, -PI * 0.25, Vector2(2.2, 2.2))
		c.draw_texture(tex, Vector2(-14.0 if kind == "bow" else -20.0, -8.5))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c.draw_string(f, pr.position + Vector2(0, 132.0), str(cal["n"]), HORIZONTAL_ALIGNMENT_CENTER, pw, 24, col)
		c.draw_string(f, pr.position + Vector2(0, 152.0), "of %s" % str(cal["of"]), HORIZONTAL_ALIGNMENT_CENTER, pw, 14, DIM)
		c.draw_multiline_string(f, pr.position + Vector2(12.0, 182.0), str(cal["d"]), HORIZONTAL_ALIGNMENT_LEFT, pw - 24.0, 14, 5, INK)
		var ly := pr.position.y + 286.0
		c.draw_string(f, Vector2(pr.position.x + 12.0, ly), {"melee": "Fights up close", "bolt": "Fights from afar: embers",
			"arrow": "Fights from afar: arrows"}[str(cal["basic"])], HORIZONTAL_ALIGNMENT_LEFT, pw - 24.0, 13, DIM)
		c.draw_string(f, Vector2(pr.position.x + 12.0, ly + 18.0), "Leans on " + str(cal["lean"]), HORIZONTAL_ALIGNMENT_LEFT, pw - 24.0, 13, DIM)
		ly += 46.0
		c.draw_string(f, Vector2(pr.position.x + 12.0, ly), "Skills", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
		var names: Array = []
		for sk in cal["skills"]:
			names.append(str(cl.DEF[sk]["n"]))
		c.draw_multiline_string(f, Vector2(pr.position.x + 12.0, ly + 18.0), ", ".join(names), HORIZONTAL_ALIGNMENT_LEFT, pw - 24.0, 13, 4,
			Color(0.86, 0.83, 0.8))
		ly += 92.0
		c.draw_string(f, Vector2(pr.position.x + 12.0, ly), "Ultimate", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
		c.draw_string(f, Vector2(pr.position.x + 12.0, ly + 18.0), str(cl.DEF[cal["ult"]]["n"]), HORIZONTAL_ALIGNMENT_LEFT, pw - 24.0, 15, col)
		_hit.append([Rect2(pr.position, Vector2(pw, ph - 60.0)), "pick", i])
		var label := "%d" % (i + 1)
		if here:
			label = "Sure?  Enter again" if _pick_arm == i else ("Yours now" if (not pick_must and id == cl.id) else "Choose  (Enter)")
		_button(c, f, Rect2(pr.position.x + 12.0, pr.end.y - 54.0, pw - 24.0, 42.0), label, true, "take", i, 16, here)
	c.draw_string(f, Vector2(x, r.end.y - 13.0), "A / D look      Enter take it (asked twice)      or click" + ("" if pick_must else "      Esc keep what you are"),
		HORIZONTAL_ALIGNMENT_CENTER, w, 14, DIM)
