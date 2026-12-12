extends RefCounted
## Claude, 2026-12-09: how the game teaches itself.
##   * a new game opens on a card: the story in short, then the controls
##   * "first steps": a short list at the left of the screen; each line ticks itself off as you do it
##   * a tip the first time each thing in the game comes up (a find, a level, an inn, a dungeon, night, a port ...)
## Each one shows once; play.gd keeps what has been shown under "tips" in the save. F1 has it all again.

const INK := Color(1.0, 0.95, 0.85)
const DIM := Color(0.72, 0.68, 0.64)
const GOLD := Color(1.0, 0.82, 0.4)
const EDGE := Color(0.75, 0.55, 0.3)
const DONE := Color(0.55, 0.9, 0.55)

## the opening card: [title, [lines]]  (a line that is an Array is a key and what it does)
const CARD := [
	["The Ashen World", [
		"Sixty years ago the sun fell. It broke into eight Sunshards, and where it struck the earth - the Maw - a darkness called the Gloam began to spread.",
		"Wick's End was the last village to keep a lamp lit. Its lamplighter, Maren Ashwick, walked into the dark a year ago and did not come back. Then the Gloam Warden came, took the village's Hearthshard, and carried it down into the Emberdeep.",
		"Elyndra called you Aurel and gave you a second life. You woke holding Maren's lantern. Inside it burns Cinder, the sun's last spark.",
		"Win back the eight shards. At a shrine, open the Journal’s Scenes page to find the trials of your first life.",
	]],
	["How to play", [
		["W A S D", "walk.   Hold Shift to run."],
		["Space", "dash. Nothing can hurt you for most of it."],
		["J  or  left click", "attack. Three in a row is a combo."],
		["K  or  right click", "hold, then let go: a heavy blow."],
		["Q  E  R  F", "your calling's skills. They cost Ember, the orange bar."],
		["G", "guard. Just as a blow lands, it is a parry."],
		["H", "drink a healing potion."],
		["I   P   N   F1", "your bag,   your hero,   your skills,   help."],
		["L   or   RB + LT", "toggle the lantern. Walk over amber monster drops for oil."],
		"The gold arrow points to your goal. The game saves by itself.",
	]],
]
const CARD_TOUCH := [
	["Left thumb", "walk. Push far to run."],
	["Dash", "nothing can hurt you for most of it."],
	["Attack", "tap three times for a combo. Hold it for a heavy blow."],
	["The four small buttons", "skills. They cost Ember, the orange bar."],
	["Potion", "drink a healing potion."],
	["Bag   Stats", "at the top: your bag and your hero."],
	["Lantern", "tap to save oil. Collect amber flasks from fallen monsters."],
	"The gold arrow points to your goal. The game saves by itself.",
]

## first steps: id, what, keys, touch
const STEPS := [
	["walk", "Walk", "W A S D", "left thumb"],
	["run", "Run", "hold Shift", "push the stick far"],
	["dash", "Dash", "Space", "Dash"],
	["combo", "Hit three times in a row", "J or left click", "Attack, three taps"],
	["heavy", "Land a heavy blow", "hold K or right click", "hold Attack"],
	["skill", "Use a skill", "Q", "the first skill button"],
	["bag", "Open your bag", "I", "Bag"],
	["hero", "Open your hero page", "P", "Stats"],
	["town", "Walk to Wick's End", "follow the gold arrow", "follow the gold arrow"],
]

## a tip, the first time: id -> [title, words, words on a phone ("" = the same)]
const TIPS := {
	# Claude, 2026-12-10: Solmere and the pets
	"solmere": ["Solmere, the Sunlit City", "Walk up to a door to go in; stairs lead to other floors. E talks to people and uses things. The Lodge has paid work, the Menagerie has pets, and Captain Hale on the quay sails you home.",
		"Walk up to a door to go in; stairs lead to other floors. Tap Talk for people and things. The Lodge has paid work, the Menagerie has pets, and Captain Hale on the quay sails you home."],
	"chasm": ["A pit in the floor", "Walk into one and you fall and lose some health. Dash (Space) carries you over it. Foes walk round - but a heavy blow (K) that throws a foe can send it in.",
		"Walk into one and you fall and lose some health. Dash carries you over it. Foes walk round - but a heavy blow that throws a foe can send it in."],   # Claude, 2026-12-10
	"pet": ["A pet of your own", "It follows you everywhere and its gift is always on. Press O, then Pets, to choose which one walks with you or to give it a treat.",
		"It follows you everywhere and its gift is always on. Open Party, then Pets, to choose which one walks with you or to give it a treat."],
	"lumen": ["Lumenhollow, the City Below", "A city in a cavern: the lake shines from beneath and the lamps never go out. Walk up to a door to go in; E talks and uses. The Reeve at the Counting House sells houses you can live in or let for gold every day; the Mirrormere Table's dishes make you stronger; the Glowstable sells mounts. Ferryman Noll on the dock takes you back.",
		"A city in a cavern: the lake shines from beneath and the lamps never go out. Walk up to a door to go in; tap Talk for people and things. The Reeve at the Counting House sells houses you can live in or let for gold every day; the Mirrormere Table's dishes make you stronger; the Glowstable sells mounts. Ferryman Noll on the dock takes you back."],
	"estate": ["A house of your own", "At the Reeve's desk choose what the house is for. LIVE in it and its bed is yours, free. LET it and a tenant pays you every dawn; the Reeve keeps up to seven days of rent for you to collect. Furnishing raises the rent by a quarter each step. You can own all five.",
		"At the Reeve's desk choose what the house is for. LIVE in it and its bed is yours, free. LET it and a tenant pays you every dawn; the Reeve keeps up to seven days of rent for you to collect. Furnishing raises the rent by a quarter each step. You can own all five."],
	"mount": ["A mount of your own", "Press X outdoors to whistle for it and ride: it is much faster than walking. Attack with a run-up to charge through your foes. A skill, a heavy blow or a dash puts you back on foot; a blow that lands throws you off. O, then Mounts, picks which beast comes.",
		"Open Party, then Mounts, and tap Ride: it is much faster than walking. Tap Attack with a run-up to charge through your foes. A skill, a heavy blow or a dash puts you back on foot; a blow that lands throws you off."],
	"new": ["New in this version", "I opens your bag, P your hero page, F1 the help pages. Your pack now has a weight limit: points in Pack raise it.",
		"The Bag and Stats buttons open the new bag and hero pages. Your pack now has a weight limit: points in Pack raise it."],
	"basics": ["You know the basics", "F1 opens the help pages whenever you want them. Now: the Emberdeep, and the Warden.", "Now: the Emberdeep, and the Warden."],
	"points": ["You grew stronger", "A level gives 3 points. Press P and spend them: Might hits harder, Vigor gives health, Agility crits, Spirit feeds your skills, Pack lets you carry more.",
		"A level gives 3 points. Tap Stats and spend them: Might hits harder, Vigor gives health, Agility crits, Spirit feeds your skills, Pack lets you carry more."],
	"loot": ["A find", "Press I to open your bag. Pick the piece and press E to wear it. Green words mean it is better than what you wear.",
		"Tap Bag. Tap the piece twice to wear it. Green words mean it is better than what you wear."],
	"heavy": ["Your pack is nearly full", "When it is full, new finds are sold where they fall. Sell at a market, drop what you do not need, or put points in Pack.", ""],
	"hurt": ["You are hurt", "Press H to drink a potion. Inns and shops sell more.", "Tap Potion to drink one. Inns and shops sell more."],
	"dry": ["No potions left", "Buy more at an inn or an apothecary in any town. A night's sleep at an inn heals you too.", ""],
	"sun": ["The Sun bar is full", "Press C for your calling's ultimate: its greatest skill, and it costs the whole bar.", "Tap the Sun button for your calling's ultimate: its greatest skill."],
	"skillpoint": ["A skill point", "Every level brings one. Press N: learn a new skill, or make one you have stronger. At rank 3 a skill takes a twist.",
		"Every level brings one. Tap Skills: learn a new skill, or make one you have stronger. At rank 3 a skill takes a twist."],
	"forage": ["Herbs, ore, hides and ash", "The wilds give them, and so do fallen foes. Press Y outdoors to make camp: brew a potion, hone your blade, cook a stew, draw a ward.", ""],
	"tmap": ["A treasure map", "It names a spot in this land. The line under the clock tells how far and which way. Walk onto the X.", ""],
	"pit": ["The Ember Pit", "Want a fight? Press T: the first line is the Ember Pit - wave after wave, for gold and gear.", ""],
	"anvil": ["Ore for the anvil", "You carry ore. Press Y to make camp: at the anvil it tempers what you wear, +1 to +5. Gear you do not want breaks down into more.", ""],
	"storm": ["A storm", "Lightning falls where a circle shows on the ground: step out of it - or lead a foe into it. Rain hides you a little; fog hides you more; falling ash feeds your Ember.", ""],
	"orders": ["Orders", "You are not alone now. U gives the next order: fight freely, strike what I strike, stay by me, or hold. Z calls \"Together!\": for six seconds they hit twice as fast and twice as hard - and if you land a heavy blow (K) while it rings, each companion joins it with a move of their own.", ""],
	"brazier": ["A brazier", "Strike it and it tips over the way your blow went: a lane of coals that burns for five seconds. Knock it toward your foes, and do not stand in it.", ""],
	"lever": ["A lever", "Strike it and every spike plate and flame vent in this room fires at once: foes standing on them lose a third of their health and are stunned. Then the traps lie still for eight seconds - a safe way across.", ""],
	"shard": ["A Gloam shard", "Strike it and it rings: every foe near is stunned and your Ember rises. It goes dull, and rings again a little later.", ""],
	"fish": ["Water", "There are fish in it. Make camp (Y) and cast a line: wait for the float to plunge, then strike with J. Fish grill at camp for half your health; now and then the hook brings up gold, or a gem.", ""],
	"gem": ["Gems", "You hold a gem. Gear of Magic rarity and better has sockets: at camp's anvil (Y) set the gem in a piece you wear. Gems come back out whole for 1 ore, and three of a kind fuse into a better one.", ""],
	"tracks": ["Tracks", "A great beast has crossed your path. Step on the churned ground, then follow the prints from sign to sign before the trail goes cold. At its end the beast sleeps: strike first and the blow is an ambush - three times the harm.", ""],
	"siege": ["A siege", "The bells ring: the night comes for this town in three waves at one gate. Hold with the watch. Break all three and the town pays in gold, gear and full flasks. Leave, and only the reward is lost.", ""],
	"roamer": ["A lord walks the land", "Once a day a named lord sets out across the wild. The line under the clock tells how far and which way. It is strong, it pays well, and it will not wait: in six minutes it is gone.", ""],
	"cask": ["Ember casks", "Strike a glowing cask and step back: it bursts a moment later and takes half the life of every foe near it. It hurts you too.", ""],
	"ember": ["Out of Ember", "Skills cost Ember. Every blow you land brings some back, and every foe that falls brings more.", ""],
	"night": ["Night falls", "The dark is more dangerous: Gloam rifts open and worse things walk. L turns your lantern. An inn's bed passes the night.",
		"The dark is more dangerous: Gloam rifts open and worse things walk. An inn's bed passes the night."],
	"bounty": ["A bounty", "Bounties pay gold and experience. They are listed at the right; Tab opens the journal. Taverns have more.",
		"Bounties pay gold and experience. They are listed at the right; the Journal button shows them all. Taverns have more."],
	"room": ["Indoors", "Walk up to someone and press E to talk, trade or take work. Walk out of the door to leave.", "Walk up to someone and tap the talk button. Walk out of the door to leave."],
	"deep": ["Into the deep", "Dungeons have keys, traps, shrines and a lord in the last hall. Its blows are painted on the floor first: red means move, blue means stand there. It changes twice as it weakens.", ""],
	"party": ["A companion walks with you", "Companions fight beside you and grow with you. O opens the party page.", "Companions fight beside you and grow with you. The Party button shows them."],
	"pip": ["Someone is waiting", "Pip Ashwick sits in the tavern at Wick's End. Go in and talk: a companion makes the Emberdeep easier.", ""],
	"travel": ["Fast travel", "Press T to travel at once to any place you have found.", "Tap Travel to go at once to any place you have found."],
	"beacon": ["A beacon is lit", "If you fall, you rise at the nearest lit beacon or town. Light every one you pass.", ""],
	"shrine": ["A shrine's blessing", "Every shrine gives 5 health for good. They are worth leaving the road for.", ""],
	"town": ["A town", "Tavern: bounties, a meal, a bed. Market stalls: sell finds, buy gear. Smith: sharpen your blade. Guild halls and nobles have work that raises your rank.", ""],
	"port": ["A port", "Boats sail from the pier to other ports, and to the isles once the story opens them.", ""],
	"land": ["Your own land", "Build on it: a house, a forge, a stash for spare gear, walls. Everything you build stays.", ""],
	"fell": ["You fell", "You rise at the nearest town or lit beacon and lose a little gold. Better gear, a companion and a few levels turn most fights.", ""],
	"lord": ["A lord's domain", "A lord is a long fight. Every blow it makes is painted on the ground first: red means move, blue means stand there. At two thirds and one third of its health it changes. Heavy blows break its guard.", ""],
	"market": ["The market", "Sell what you do not wear: gold is for potions, sharpening and better gear. A stall's stock changes each day.", ""],
}

var play
var active := true
var seen := {}                       # tip id -> true
var steps := {}                      # step id -> true
var intro_done := false
var old_save := false                # a save from before this file: no card, no first steps
var card_open := false
var card_page := 0
var _card_wait := 0.8
var _tip: Array = []                 # [title, words]
var _tip_t := 0.0
var _q: Array = []
var _poll_t := 0.5
var _walked := 0.0
var _ran := 0.0
var _first_poll := true
var _hit: Array = []                 # the card's buttons: [rect, what]


func setup(p) -> void:
	play = p
	active = not p.main._film


func load_state(d) -> void:
	if d is Dictionary:
		for k in d.get("seen", []):
			seen[str(k)] = true
		for k in d.get("steps", []):
			steps[str(k)] = true
		intro_done = bool(d.get("intro", true))
	else:                                           # a game begun before the tutorial: straight to the tips
		old_save = true
		intro_done = true
		for s in STEPS:
			steps[s[0]] = true
		seen["basics"] = true


func save_state() -> Dictionary:
	return {"seen": seen.keys(), "steps": steps.keys(), "intro": intro_done}


func new_game() -> void:
	seen["new"] = true


func _phone() -> bool:
	return play.main.touch != null and play.main.touch.active


func steps_left() -> int:
	return STEPS.size() - steps.size()


## show a tip now (the first time only)
func tip(id: String) -> void:
	if not active or seen.has(id) or not TIPS.has(id):
		return
	seen[id] = true
	var t: Array = TIPS[id]
	_q.append([str(t[0]), str(t[2]) if _phone() and str(t[2]) != "" else str(t[1])])


func _try(id: String, on: bool) -> void:
	if on and not seen.has(id):
		if _first_poll and old_save and id != "new":   # things an old game already has: no need to say
			seen[id] = true
		else:
			tip(id)


func _step(id: String, on: bool) -> void:
	if on and not steps.has(id):
		steps[id] = true
		play.combat.number(play.hero.global_position + Vector2(0, -70), "done", DONE, false)
		if steps_left() == 0:
			tip("basics")
			play.save_game()


func update(delta: float) -> void:
	if not active:
		return
	var m = play.main
	var busy: bool = m.cut != null and m.cut.playing
	if not intro_done:
		if not busy and not play.menu_open() and play.calling.id!="":
			_card_wait -= delta
			if _card_wait <= 0.0:
				card_open = true
				card_page = 0
				intro_done = true
		return
	if card_open or busy:
		return
	var hero = play.hero
	# the first steps
	if steps_left() > 0:
		if hero.moving:
			_walked += delta
			if m._running:
				_ran += delta
		_step("walk", _walked > 0.5)
		_step("run", _ran > 0.5)
		_step("dash", hero._dash_t > 0.0)
		_step("combo", hero.act == "a3")
		_step("heavy", hero.act in ["h1", "h2"] and hero._fired)
		_step("skill", hero.act != "" and not (hero.act in hero.PLAIN))   # Claude, 2026-12-10: any skill of the calling
		_step("bag", play.sheet.open and play.sheet.tab == "bag")
		_step("hero", play.sheet.open and play.sheet.tab == "hero")
		_step("town", play.visited.has("Wick's End"))
	# one tip at a time; it waits while a menu is open
	if _tip_t > 0.0:
		if not play.menu_open():
			_tip_t -= delta
	elif not _q.is_empty() and not play.menu_open():
		_tip = _q.pop_front()
		_tip_t = 9.0
	_poll_t -= delta
	if _poll_t > 0.0:
		return
	_poll_t = 0.3
	var c = play.combat
	_try("new", old_save)
	_try("points", c.points > 0)
	_try("skillpoint", play.get("calling") != null and play.calling.id != "" and play.calling.sp > 0 and c.level > 1)   # Claude, 2026-12-10
	if play.get("forage") != null:                   # Claude, 2026-12-10
		var fm: Dictionary = play.forage.mats
		_try("forage", int(fm["herb"]) + int(fm["ore"]) + int(fm["hide"]) + int(fm["ash"]) >= 3)
		_try("tmap", not play.forage.map.is_empty())
		_try("anvil", int(play.forage.mats["ore"]) >= 3)
	_try("pit", c.level >= 4 and c.hp >= c.hp_max and play.get("pit_best") != null and int(play.pit_best) == 0)
	var near_cask := false                         # Claude, 2026-12-10
	var near_other := ""
	for k in c.props:
		if is_instance_valid(k) and k.global_position.distance_to(c.hero.global_position) < 220.0:
			if str(k.get("kind")) in ["brazier", "shard", "lever"]:
				near_other = str(k.kind)
			else:
				near_cask = true
	_try("cask", near_cask)
	_try("brazier", near_other == "brazier")
	_try("shard", near_other == "shard")
	_try("lever", near_other == "lever")
	var rm = play.main.get("roamer") if play.get("main") != null else null
	_try("roamer", rm != null and not rm.lord.is_empty())
	_try("fish", play.get("fish") != null and play.fish.near)      # Claude, 2026-12-10
	_try("gem", play.get("gems") != null and play.gems.count() > 0)
	var hn = play.main.get("hunt") if play.get("main") != null else null      # Claude, 2026-12-10
	_try("tracks", hn != null and not hn.hunt.is_empty())
	var sg = play.main.get("siege") if play.get("main") != null else null
	_try("siege", sg != null and not sg.siege.is_empty())
	_try("orders", play.has_method("party_here") and not play.party_here().is_empty())
	_try("storm", play.get("weather") != null and play.weather.kind == "storm" and play.weather.power > 0.6 and play.weather.outdoors())
	_try("loot", not play.loot.bag.is_empty())
	_try("heavy", play.loot.carried() > 0.85 * play.loot.carry_max())
	_try("hurt", c.hp > 0.0 and c.hp < c.hp_max * 0.4 and play.potions > 0)
	_try("dry", play.potions <= 0)
	_try("sun", c.sun >= 100.0)
	_try("ember", c.ember < 10.0)
	_try("night", m.is_night() and not m.indoors())
	_try("bounty", not play.bounties.is_empty() and steps_left() == 0)
	_try("room", m._room != null)
	_try("deep", m._dun != null)
	_try("beacon", not play.lit.is_empty())
	_try("shrine", play.shrines > 0)
	_try("fell", m._fallen > 0.0)
	_try("land", m.base != null and m.base.claimed)
	if m.society != null:
		_try("party", not m.society.party.is_empty())
		_try("pip", play.visited.has("Wick's End") and m.society.party.is_empty() and not m.society.recruited.has("pip"))
	var towns := 0
	var ports := 0
	var found := 0
	for p in play._places:
		if play.visited.has(p[0]):
			if p[1] in ["town", "city", "village", "castle"]:
				towns += 1
			elif p[1] == "port":
				ports += 1
			if not (p[1] in ["start", "homestead"]):
				found += 1
	_try("town", towns > 0)
	_try("port", ports > 0)
	_try("travel", found >= 2)
	_first_poll = false


# ------------------------------------------------------------------------------------------------ the card's keys
func handle_input(e: InputEvent) -> bool:
	if not card_open:
		return false
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				_close()
			KEY_A, KEY_LEFT, KEY_BACKSPACE:
				card_page = maxi(0, card_page - 1)
			_:
				_next()
		return true
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_B:
			_close()
		else:
			_next()
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for h in _hit:
			if h[0].has_point(e.position):
				if h[1] == "back":
					card_page = maxi(0, card_page - 1)
				elif h[1] == "skip":
					_close()
				else:
					_next()
				return true
		_next()
		return true
	return e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton


func _next() -> void:
	card_page += 1
	if card_page >= CARD.size():
		_close()


func _close() -> void:
	card_open = false
	card_page = 0
	play.save_game()


# ------------------------------------------------------------------------------------------------ drawing
func _box(c: Control, r: Rect2, a := 0.9) -> void:
	c.draw_rect(r, Color(0.07, 0.04, 0.06, a))
	c.draw_rect(r, EDGE, false, 2.0)


func draw(c: Control, f: Font, vp: Vector2) -> void:
	if not active:
		return
	if card_open:
		_draw_card(c, f, vp)
		return
	if play.menu_open() or (play.main.cut != null and play.main.cut.playing):
		return
	var y := 96.0
	if _tip_t > 0.0 and _tip.size() == 2:
		var w := minf(470.0, vp.x - 36.0)
		var lines := _wrap(f, str(_tip[1]), w - 28.0, 16)
		var h := 44.0 + 21.0 * lines.size()
		var a := clampf(_tip_t / 0.5, 0.0, 1.0) * clampf((9.0 - _tip_t) / 0.3, 0.0, 1.0)
		var r := Rect2(18.0, y, w, h)
		c.draw_rect(r, Color(0.07, 0.04, 0.06, 0.88 * a))
		c.draw_rect(Rect2(r.position, Vector2(5.0, h)), Color(GOLD.r, GOLD.g, GOLD.b, a))
		c.draw_string(f, r.position + Vector2(18, 26), str(_tip[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(GOLD.r, GOLD.g, GOLD.b, a))
		for i in lines.size():
			c.draw_string(f, r.position + Vector2(18, 50.0 + 21.0 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK.r, INK.g, INK.b, a))
		y += h + 12.0
	if steps_left() > 0:
		var phone := _phone()
		var w2 := 360.0
		var r2 := Rect2(18.0, y, w2, 42.0 + 28.0 * STEPS.size())
		c.draw_rect(r2, Color(0.07, 0.04, 0.06, 0.72))
		c.draw_string(f, r2.position + Vector2(14, 25), "FIRST STEPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)
		c.draw_string(f, r2.position + Vector2(0, 25), "%d / %d" % [steps.size(), STEPS.size()], HORIZONTAL_ALIGNMENT_RIGHT, w2 - 14.0, 14, DIM)
		var next := true
		for i in STEPS.size():
			var s: Array = STEPS[i]
			var ok: bool = steps.has(s[0])
			var ly := r2.position.y + 52.0 + 28.0 * i
			var box := Rect2(r2.position.x + 14.0, ly - 12.0, 13.0, 13.0)
			c.draw_rect(box, DONE if ok else DIM, false, 1.5)
			if ok:
				c.draw_line(box.position + Vector2(2.5, 7), box.position + Vector2(5.5, 10.5), DONE, 2.0)
				c.draw_line(box.position + Vector2(5.5, 10.5), box.position + Vector2(11, 2.5), DONE, 2.0)
			var col := DIM if ok else (INK if next else Color(0.85, 0.8, 0.76))
			c.draw_string(f, Vector2(r2.position.x + 36.0, ly), str(s[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col)
			if not ok:
				c.draw_string(f, Vector2(r2.position.x, ly), str(s[3] if phone else s[2]), HORIZONTAL_ALIGNMENT_RIGHT, w2 - 14.0, 15,
					GOLD if next else Color(0.8, 0.66, 0.4))
				next = false


func _wrap(f: Font, t: String, w: float, size: int) -> Array:
	var out: Array = []
	var line := ""
	for word in t.split(" "):
		var tryl := word if line == "" else line + " " + word
		if f.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and line != "":
			out.append(line)
			line = word
		else:
			line = tryl
	if line != "":
		out.append(line)
	return out


func _draw_card(c: Control, f: Font, vp: Vector2) -> void:
	_hit.clear()
	c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.01, 0.02, 0.8))
	var w := minf(860.0, vp.x - 40.0)
	var h := minf(560.0, vp.y - 40.0)
	var r := Rect2((vp - Vector2(w, h)) * 0.5, Vector2(w, h))
	_box(c, r, 0.97)
	var pg: Array = CARD[card_page]
	c.draw_string(f, r.position + Vector2(0, 58), str(pg[0]), HORIZONTAL_ALIGNMENT_CENTER, w, 34, GOLD)
	c.draw_line(r.position + Vector2(w * 0.3, 76), r.position + Vector2(w * 0.7, 76), EDGE, 1.5)
	var y := r.position.y + 116.0
	var rows: Array = pg[1]
	if card_page == 1 and _phone():
		rows = CARD_TOUCH
	for row in rows:
		if row is Array:
			c.draw_string(f, Vector2(r.position.x + 70.0, y), str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GOLD)
			c.draw_string(f, Vector2(r.position.x + 310.0, y), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, w - 350.0, 19, INK)
			y += 40.0
		else:
			var lines := _wrap(f, str(row), w - 140.0, 19)
			for l in lines:
				c.draw_string(f, Vector2(r.position.x + 70.0, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
				y += 27.0
			y += 15.0
	# the buttons
	var last := card_page == CARD.size() - 1
	var by := r.end.y - 66.0
	var nb := Rect2(r.end.x - 250.0, by, 220.0, 44.0)
	c.draw_rect(nb, Color(0.42, 0.26, 0.12))
	c.draw_rect(nb, GOLD, false, 2.0)
	c.draw_string(f, nb.position + Vector2(0, 29), "Begin   (Enter)" if last else "Next   (Enter)", HORIZONTAL_ALIGNMENT_CENTER, nb.size.x, 19, INK)
	_hit.append([nb, "next"])
	if card_page > 0:
		var bb := Rect2(r.position.x + 30.0, by, 150.0, 44.0)
		c.draw_rect(bb, Color(0.16, 0.1, 0.08))
		c.draw_rect(bb, EDGE, false, 2.0)
		c.draw_string(f, bb.position + Vector2(0, 29), "Back", HORIZONTAL_ALIGNMENT_CENTER, bb.size.x, 18, INK)
		_hit.append([bb, "back"])
	else:
		var sb := Rect2(r.position.x + 30.0, by, 150.0, 44.0)
		c.draw_rect(sb, EDGE, false, 1.0)
		c.draw_string(f, sb.position + Vector2(0, 29), "Skip   (Esc)", HORIZONTAL_ALIGNMENT_CENTER, sb.size.x, 16, DIM)
		_hit.append([sb, "skip"])
	c.draw_string(f, Vector2(r.position.x, r.end.y - 38.0), "%d / %d" % [card_page + 1, CARD.size()], HORIZONTAL_ALIGNMENT_CENTER, w, 14, DIM)
