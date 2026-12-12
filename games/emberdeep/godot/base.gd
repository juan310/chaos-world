extends Node2D
## Claude, 2026-12-07: your land. The Homestead in Cinderfall Vale is yours the first time you walk into it, and from
## then on you build on it freely (build.gd: press B there). What you build works - walk up to it to use it:
##   Cabin or a bed      rest and save; you rise here when you fall nearby
##   Well                fills your potions (every 10 minutes of play), and you carry one more
##   Market Stall        sell and buy at home
##   Stash Tent or a chest  keeps 30 pieces of gear safe
##   Forge or an anvil   reforge a piece (new affixes, same level and rarity); hone your blade for free
##   Windmill            earns gold while you roam; collect it here
##   Watchtower          +10% experience from every kill
##   Chapel or an altar  take back your stat points to spend again (for a fee)
##   Hall of Trophies    +3% damage for every dread dungeon cleared and dragon slain
##   Hearth              warms you and heals a fifth of your health
##   Map table, telescope  look out over the land
##   Cauldron            a warming brew
## The buildings are the world's own pictures (SightForge's atlas) and the furniture the town houses' own, so a home
## you build matches the towns.

const Build = preload("res://build.gd")
const BUILDS := Build.BUILDS_FN
const ORDER := Build.FN_ORDER
const STASH_MAX := 30
const WELL_EVERY := 600.0            # seconds of play
const MILL_CAP := 600

var main
var builder                          # build.gd: what you have built, and building
var claimed := false
var stash: Array = []
var clock := 0.0                     # seconds of play (saved)
var well_t := -1e9
var mill_from := 0.0
var centre := Vector2.ZERO
var _houses := {}                    # sf id -> Rect2 (a standing building's picture and its doorstep)
var _clutter := {}                   # sf id -> Vector2 (a tree, rock or bush's feet)
var _apply_t := 0.0
var _well_on := false
var _font: Font


func setup(m) -> void:
	main = m
	_font = ThemeDB.fallback_font
	var p: Dictionary = m.world.place("Homestead")
	if not p.is_empty():
		centre = Vector2(float(p["x"]), float(p["y"]))
	builder = Build.new()
	m.add_child(builder)
	builder.setup(m, self)


# ------------------------------------------------------------------------------------------------ the land
## from main._on_piece: the houses standing near the Homestead (nothing is built over them), and the trees and rocks
func note(node: Node2D, id: int, p: Dictionary) -> void:
	if centre == Vector2.ZERO or node.has_meta("base") or node.has_meta("built"):
		return
	var wp := node.position
	var par := node.get_parent()
	if par is Node2D:
		wp += (par as Node2D).position
	if wp.distance_to(centre) > 44.0 * main.T:
		return
	var nm := str(p.get("name", ""))
	if nm.begins_with("h_"):
		var sc := float(p["scale"][0])
		var sz := Vector2(float(p["size"][0]), float(p["size"][1])) * sc
		var ft := Vector2(float(p["feet"][0]), float(p["feet"][1])) * sc
		_houses[id] = Rect2(wp - ft, sz).grow(6.0).grow_side(SIDE_BOTTOM, 1.5 * main.T)
	elif not bool(p.get("cover", false)):
		_clutter[id] = wp


func claim() -> void:
	if claimed:
		return
	claimed = true
	builder.wood += builder.START_WOOD
	builder.stone += builder.START_STONE
	var how := "Tap Build" if main.touch != null and main.touch.active else "Press B"
	main.play._banner("YOUR LAND", "The Homestead is yours. %s to build: walls, floors, roofs, furniture, gardens." % how)
	main._say("Your land. %s to build anything on it. Strike trees and rocks for wood and stone." % how)
	main.play.save_game()


func _built(k: String) -> bool:
	return builder.has_fn(k)


# ------------------------------------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	if main == null or not main._ready_done:
		return
	clock += delta
	_apply_t -= delta
	if _apply_t <= 0.0:
		_apply_t = 3.0
		apply()
	if not claimed and centre != Vector2.ZERO and not main.indoors() and not main._film \
			and main.hero.global_position.distance_to(centre) < 7.0 * main.T:
		claim()


## the passive gifts of the land: the Watchtower's experience, the Hall of Trophies' damage
func apply() -> void:
	if main.play == null:
		return
	var c = main.combat
	c.xp_mult = 1.1 if _built("tower") else 1.0
	var n := 0
	if _built("statue"):
		for k in main.play.DungeonS.DREAD:
			if main.play.cleared.has(k):
				n += 1
		n += int(main.play.dragons)
	c.home_dmg = 0.03 * n
	var w := _built("well")
	if w != _well_on:
		main.play.potion_max += 1 if w else -1
		_well_on = w
		if w:
			well_t = -1e9


func mill_gold() -> int:
	if not _built("windmill"):
		return 0
	return mini(MILL_CAP, int((clock - mill_from) / 5.0 * (1.0 + main.combat.level / 10.0)))


## for main's door check: something you built with a use, near the hero (the hint, and walking up to use it)
func check() -> bool:
	if not claimed or main.indoors() or builder.active:
		return false
	var hp: Vector2 = main.hero.global_position
	if hp.distance_to(centre) > (builder.land_r() + 8.0) * main.T:
		return false
	for it in builder.items:
		var k: String = builder.fn_of(it)
		if k == "":
			continue
		var at: Vector2 = builder.feet_of(it)
		var rel: Vector2 = hp - at
		if absf(rel.x) < builder.half_width(it) + 16.0 and rel.y > -6.0 and rel.y < 56.0:
			if main.play.menu_open():
				return true
			main._hint.text = "Walk up to use the %s   (%s)" % [builder.name_of(it), _status(k)]
			if not main._film and main._door_cool <= 0.0 and rel.y < 40.0 and (main._push_up or main.hero.velocity.y < -30.0):
				main._door_cool = 1.5
				use(k)
			return true
	if builder.can_build_here() and main._hint.text == "":
		main._hint.text = "Your land: %s to build" % ("tap Build" if main.touch != null and main.touch.active else "press B")
	return false


func _status(k: String) -> String:
	match k:
		"well":
			var left := WELL_EVERY - (clock - well_t)
			return "ready" if left <= 0.0 else "refills in %d min" % int(ceil(left / 60.0))
		"windmill":
			return "%d gold waiting" % mill_gold()
		"stash":
			return "%d / %d kept" % [stash.size(), STASH_MAX]
		"cabin", "rest":                   # Claude, 2026-12-07: the furniture's uses have no BUILDS row
			return "sleep till morning, save"
		"warm":
			return "warm yourself"
		"lookout":
			return "see the land around"
		"brew":
			return "a hot brew"
	return str(BUILDS[k][5]) if BUILDS.has(k) else ""


# ------------------------------------------------------------------------------------------------ using them
func use(k: String) -> void:
	var play = main.play
	var c = main.combat
	var at: Vector2 = main.hero.global_position
	match k:
		"cabin", "rest":
			main._sleep(false)
			if main.story != null: main.story.home_dream()
			play.save_game()
		"warm":
			main.hero.chill_t = 0.0
			c.heal(c.hp_max * 0.2)
			main._say("The fire's warmth soaks into your bones.")
		"lookout":
			main.minimap.reveal(at, 45.0)
			main._say("From up high you see the land for 45 tiles around. Your map is filled in.")
		"brew":
			c.heal(c.hp_max * 0.3)
			main.hero.chill_t = 0.0
			main._say("The bitter brew burns going down, and the cold leaves you.")
		"well":
			if clock - well_t >= WELL_EVERY:
				well_t = clock
				play.potions = play.potion_max
				c.ring(at, 60.0, Color(0.5, 0.8, 1.0), 0.4, 5.0)
				main._say("You draw from the well: potions filled (%d)." % play.potions)
			else:
				main._say("The well is still filling - %s." % _status("well"))
		"stall":
			play.market_at(at)
		"stash":
			stash_menu()
		"forge":
			forge_menu()
		"windmill":
			var g := mill_gold()
			if g <= 0:
				main._say("The sails turn. Nothing to collect yet.")
			else:
				play.gold += g
				mill_from = clock
				c.number(at + Vector2(0, -70), "+%d gold" % g, play.GOLD, true)
				main._say("The miller hands over %d gold." % g)
		"tower":
			main.minimap.reveal(centre, 40.0)
			main._say("From the tower you see far over your land. Your banner flies: +10% experience from every kill.")
		"chapel":
			chapel_menu()
		"statue":
			main._say("The Hall of Trophies: +%d%% damage from your dread dungeons and dragons." % int(round(c.home_dmg * 100.0)))


func stash_menu() -> void:
	var loot = main.play.loot
	var opts: Array = []
	opts.append(["Put something away...   (bag %d / %d)" % [loot.bag.size(), loot.BAG_MAX], 0, not loot.bag.is_empty() and stash.size() < STASH_MAX,
		"call", _stash_pick.bind(true)])
	opts.append(["Take something out...", 0, not stash.is_empty() and loot.bag.size() < loot.BAG_MAX, "call", _stash_pick.bind(false)])
	opts.append(["Leave", 0, true, "leave", null])
	main.play._open("Stash Tent   %d / %d" % [stash.size(), STASH_MAX], opts)


func _stash_pick(put: bool) -> void:
	var loot = main.play.loot
	var from: Array = loot.bag if put else stash
	var opts: Array = []
	for it in from:
		opts.append([loot.label(it), 0, true, "call", _stash_move.bind(it, put), null, loot.colour(it)])
	opts.append(["Back", 0, true, "call", stash_menu])
	main.play._open("Put away" if put else "Take out", opts)


func _stash_move(it: Dictionary, put: bool) -> void:
	var loot = main.play.loot
	if put:
		loot.bag.erase(it)
		stash.append(it)
	else:
		stash.erase(it)
		loot.bag.append(it)
	main.play.save_game()
	_stash_pick(put)


func forge_menu() -> void:
	var loot = main.play.loot
	var opts: Array = []
	opts.append(["Hone your blade   (+25% damage for 5 minutes)", 0, true, "call", _hone])
	var all: Array = []
	for s in loot.SLOTS:
		if not (loot.worn[s] as Dictionary).is_empty():
			all.append(loot.worn[s])
	all.append_array(loot.bag)
	for it in all:
		if it.get("set_id")=="widow": continue # unique powers cannot be rerolled
		var cost := maxi(20, int(it["value"]))
		opts.append(["Reforge (new affixes)  " + loot.label(it), cost, true, "call", _reforge.bind(it), null, loot.colour(it)])
	opts.append(["Leave", 0, true, "leave", null])
	main.play._open("Forge", opts)


func _hone() -> void:
	main.combat.honed_t = maxf(main.combat.honed_t, 300.0)
	main._say("You hone your blade at your own forge: +25% damage for 5 minutes.")


func _reforge(it: Dictionary) -> void:
	var loot = main.play.loot
	var nw: Dictionary = loot.make(int(it["lv"]), "market", str(it["slot"]), int(it["r"]))
	var i: int = loot.bag.find(it)
	if i >= 0:
		loot.bag[i] = nw
	else:
		for s in loot.SLOTS:
			if loot.worn[s] == it:
				loot.worn[s] = nw
				loot.apply()
	main.combat.sparks(main.hero.global_position + Vector2(0, -30), Vector2.UP, Color(1.0, 0.7, 0.3), 18, 1.4)
	main._say("Reforged: %s - %s." % [nw["name"], loot.describe(nw)])
	main.play.save_game()
	forge_menu()


func chapel_menu() -> void:
	var c = main.combat
	var spent := 0
	for s in c.STATS:
		spent += int(c.stats[s])
	var cost := 50 * int(c.level)
	var opts: Array = [["Take back your %d stat points to spend again" % spent, cost, spent > 0, "call", _respec]]
	opts.append(["Leave", 0, true, "leave", null])
	main.play._open("Chapel", opts)


func _respec() -> void:
	var c = main.combat
	var spent := 0
	for s in c.STATS:
		spent += int(c.stats[s])
	c.hp_max -= 9.0 * float(c.stats["vigor"])
	c.hp = minf(c.hp, c.hp_max)
	for s in c.STATS:
		c.stats[s] = 0
	c.points += spent
	main._say("Your points are yours again: %d to spend (P)." % c.points)
	main.play.save_game()


## where to rise after a fall: the Cabin or a bed you built, if it is nearer than the town or beacon found
func rise_point(from: Vector2, best: Vector2) -> Vector2:
	for it in builder.items:
		if builder.fn_of(it) in ["cabin", "rest"]:
			var at: Vector2 = builder.feet_of(it) + Vector2(0, 40)
			if best.x < 0.0 or from.distance_squared_to(at) < from.distance_squared_to(best):
				return at
	return best


func built_count() -> int:
	return builder.items.size()


# ------------------------------------------------------------------------------------------------ the film
## for the film: claim now, open build mode, or build a house and the land's buildings at once (free)
func film(what: String) -> void:
	if not claimed:
		claim()
	main.play.gold = 99999
	match what:
		"claim":
			pass
		"menu":
			builder.film_build()
			builder.toggle(true)
			builder.gi = 0
			builder.ii["Rooms"] = 4
			builder._refresh()
		"built", "forge", "stash", "mill", "chapel", "inside", "night", "chop":
			builder.film_build()
			builder.toggle(false)
			match what:
				"forge":
					forge_menu()
				"stash":
					for k in 4:
						stash.append(main.play.loot.make(12, "foe", "", k % 4))
					_stash_pick(false)
				"mill":
					mill_from = clock - 600.0
					use("windmill")
				"chapel":
					chapel_menu()


## for the film: where the building with this use stands
func film_at(k: String) -> Vector2:
	for it in builder.items:
		if builder.fn_of(it) == k:
			return builder.feet_of(it)
	return centre


# ------------------------------------------------------------------------------------------------ saving
func save_state() -> Dictionary:
	var d: Dictionary = builder.save_state()
	d.merge({"claimed": claimed, "stash": stash, "clock": clock, "well": well_t, "mill": mill_from})
	return d


func load_state(d: Dictionary) -> void:
	claimed = bool(d.get("claimed", false))
	clock = float(d.get("clock", 0.0))
	well_t = float(d.get("well", -1e9))
	mill_from = float(d.get("mill", 0.0))
	stash.clear()
	for it in d.get("stash", []):
		if it is Dictionary:
			stash.append(main.play.loot._fix(it))
	builder.load_state(d)
	if not d.has("items"):                           # a save from before free building
		builder.from_plots(d.get("plots", []))
		if claimed:
			builder.wood += builder.START_WOOD
			builder.stone += builder.START_STONE
	apply()
