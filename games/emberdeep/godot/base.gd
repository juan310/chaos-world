extends Node2D
## Claude, 2026-12-07: your land. The Homestead in Cinderfall Vale is yours the first time you walk into it: staked
## plots appear around it, each with room for one building (worked out from the houses already standing there, the
## water, the cliffs and the roads, so nothing overlaps; the trees and rocks on a plot are cleared when you build).
## Walk up to a plot to build; walk up to a building to use it:
##   Cabin        rest and save; you rise here when you fall nearby
##   Well         fills your potions (every 10 minutes of play), and you carry one more
##   Market Stall sell and buy at home
##   Stash Tent   keeps 30 pieces of gear safe
##   Forge        reforge a piece (new affixes, same level and rarity); hone your blade for free
##   Windmill     earns gold while you roam; collect it here
##   Watchtower   +10% experience from every kill
##   Chapel       take back your stat points to spend again (for a fee)
##   Hall of Trophies  +3% damage for every dread dungeon cleared and dragon slain
## The buildings are the world's own pictures (SightForge's atlas), so they match the towns.

const BUILDS := {
	"cabin": ["Cabin", "h_house_3", 150, "rest and save; you rise here when you fall nearby"],
	"well": ["Well", "h_well_0", 120, "fills your potions every 10 minutes, and you carry one more"],
	"stall": ["Market Stall", "h_stall_1", 300, "sell and buy at home"],
	"stash": ["Stash Tent", "h_tent_0", 250, "keeps 30 pieces of gear safe"],
	"forge": ["Forge", "h_smithy_1", 500, "reforge gear (new affixes); hone your blade free"],
	"windmill": ["Windmill", "h_windmill_1", 700, "earns gold while you roam"],
	"tower": ["Watchtower", "h_tower_2", 900, "+10% experience from every kill"],
	"chapel": ["Chapel", "h_chapel_0", 1200, "take back your stat points to spend again"],
	"statue": ["Hall of Trophies", "h_statue_2", 1500, "+3% damage per dread dungeon cleared and dragon slain"],
}
const ORDER := ["cabin", "well", "stall", "stash", "forge", "windmill", "tower", "chapel", "statue"]
const STASH_MAX := 30
const WELL_EVERY := 600.0            # seconds of play
const MILL_CAP := 600

var main
var claimed := false
var plots: Array = []                # {"at": Vector2 (the feet), "b": "" or a BUILDS key}
var stash: Array = []
var clock := 0.0                     # seconds of play (saved)
var well_t := -1e9
var mill_from := 0.0
var centre := Vector2.ZERO
var _houses := {}                    # sf id -> Rect2 (a standing building's picture and its doorstep)
var _clutter := {}                   # sf id -> Vector2 (a tree, rock or bush's feet)
var _nodes := {}                     # plot index -> the building's node
var _apply_t := 0.0
var _font: Font


func setup(m) -> void:
	main = m
	z_index = -8                                     # the plots are drawn on the ground, under everyone
	_font = ThemeDB.fallback_font
	var p: Dictionary = m.world.place("Homestead")
	if not p.is_empty():
		centre = Vector2(float(p["x"]), float(p["y"]))


# ------------------------------------------------------------------------------------------------ the land
## from main._on_piece: the houses standing near the Homestead (plots keep clear of them), and the trees and rocks
func note(node: Node2D, id: int, p: Dictionary) -> void:
	if centre == Vector2.ZERO or node.has_meta("base"):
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
	plots.clear()
	for at in _find_plots():
		plots.append({"at": at, "b": ""})
	main.play._banner("YOUR LAND", "The Homestead is yours: %d plots staked. Walk up to one to build." % plots.size())
	main._say("Your land. Walk up to a staked plot to build - gold buys the timber and the hands.")
	queue_redraw()
	main.play.save_game()


func _ground_box(at: Vector2) -> Rect2:
	var T: float = main.T
	return Rect2(at + Vector2(-2.5 * T, -1.6 * T), Vector2(5.0 * T, 2.2 * T))


func _picture_box(at: Vector2) -> Rect2:
	var T: float = main.T
	return Rect2(at + Vector2(-2.6 * T, -8.6 * T), Vector2(5.2 * T, 9.2 * T))


## the plots: nearest the Homestead first, on open dry level ground off the roads, clear of the houses and each other
func _find_plots() -> Array:
	var w = main.world
	var T: float = main.T
	var out: Array = []
	var boxes: Array = []
	var lvl: int = w.level_at(centre)
	var cands: Array = []
	for dy in range(-16, 17):
		for dx in range(-18, 19):
			var at := (Vector2(floorf(centre.x / T) + dx, floorf(centre.y / T) + dy) + Vector2(0.5, 0.9)) * T
			cands.append([at.distance_squared_to(centre), at])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for c in cands:
		if out.size() >= ORDER.size() + 1:
			break
		var at: Vector2 = c[1]
		var pic := _picture_box(at)
		var ok := true
		for b in boxes:
			if pic.grow(4.0).intersects(b):
				ok = false
				break
		if ok:
			for id in _houses:
				if pic.intersects(_houses[id]):
					ok = false
					break
		if ok:
			ok = _open_ground(_ground_box(at), lvl)
		if ok:
			out.append(at)
			boxes.append(pic)
	return out


func _open_ground(r: Rect2, lvl: int) -> bool:
	var w = main.world
	var T: float = main.T
	var y := r.position.y + T * 0.5
	while y < r.end.y:
		var x := r.position.x + T * 0.5
		while x < r.end.x:
			var p := Vector2(x, y)
			var tx := int(floor(x / T))
			var ty := int(floor(y / T))
			if tx < 0 or ty < 0 or tx >= w._tw or ty >= w._th:
				return false
			if not w._walls.is_empty() and (int(w._walls[ty * w._tw + tx]) & (15 | 16 | 32 | 64)) != 0:
				return false
			if w.water_at(p) > 0 or w.on_road(p) or w.level_at(p) != lvl:
				return false
			x += T
		y += T
	return true


# ------------------------------------------------------------------------------------------------ building
func build_menu(pi: int) -> void:
	var opts: Array = []
	for k in ORDER:
		if _built(k):
			continue
		var b: Array = BUILDS[k]
		opts.append(["%s   -   %s" % [b[0], b[3]], int(b[2]), true, "call", _build.bind(pi, k)])
	if opts.is_empty():
		opts.append(["Everything is built - your land is complete", 0, false, "none", null])
	opts.append(["Leave", 0, true, "leave", null])
	main.play._menu_at = plots[pi]["at"]
	main.play._open("Build on your land   (plot %d of %d)" % [pi + 1, plots.size()], opts)


func _built(k: String) -> bool:
	for p in plots:
		if p["b"] == k:
			return true
	return false


func _build(pi: int, k: String, quiet := false) -> void:
	plots[pi]["b"] = k
	var at: Vector2 = plots[pi]["at"]
	var clear := _ground_box(at).grow(main.T * 0.6).merge(Rect2(at + Vector2(-2.2 * main.T, -6.0 * main.T), Vector2(4.4 * main.T, 6.0 * main.T)))
	for id in _clutter.keys():
		if clear.has_point(_clutter[id]):
			main.world.remove_piece(id)
			_clutter.erase(id)
	_make(pi)
	if k == "well":
		main.play.potion_max += 1
		well_t = -1e9
	if k == "windmill":
		mill_from = clock
	apply()
	queue_redraw()
	if not quiet:
		var b: Array = BUILDS[k]
		main.combat.ring(at, 120.0, Color(1.0, 0.85, 0.5), 0.6, 8.0)
		main.combat.burst(at, Color(0.75, 0.62, 0.45), 30, 50.0, true)
		main.play._banner(str(b[0]).to_upper() + " BUILT", str(b[3]).substr(0, 1).to_upper() + str(b[3]).substr(1))
		main.play.save_game()


## the building's picture from the world's atlas, standing on its plot, solid like the world's own
func _make(pi: int) -> void:
	if _nodes.has(pi) and is_instance_valid(_nodes[pi]):
		_nodes[pi].queue_free()
	var k: String = plots[pi]["b"]
	if k == "":
		return
	var w = main.world
	var want: String = BUILDS[k][1]
	var idx := -1
	for i in w.pieces.size():
		if str(w.pieces[i]["name"]) == want:
			idx = i
			break
	if idx < 0:
		return
	var p: Dictionary = w.pieces[idx]
	var sc := float(p["scale"][0])
	var spr := Sprite2D.new()
	spr.texture = w._atlas_tex(idx, 0)
	spr.centered = false
	spr.offset = Vector2(-float(p["feet"][0]), -float(p["feet"][1]))
	spr.scale = Vector2(sc, sc)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = maxf(10.0, float(p["radius"]) * sc)
	cs.shape = shape
	body.add_child(cs)
	body.add_child(spr)
	body.position = plots[pi]["at"]
	body.set_meta("base", k)
	w._entities.add_child(body)
	_nodes[pi] = body
	main._on_piece(body, -1, p)                     # window lights and see-through, as the world's own houses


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
	if claimed and not main.indoors() and main.hero.global_position.distance_to(centre) < 30.0 * main.T:
		queue_redraw()


## the passive gifts of the land: the Watchtower's experience, the Hall of Trophies' damage
func apply() -> void:
	var c = main.combat
	c.xp_mult = 1.1 if _built("tower") else 1.0
	var n := 0
	if _built("statue"):
		for k in main.play.DungeonS.DREAD:
			if main.play.cleared.has(k):
				n += 1
		n += int(main.play.dragons)
	c.home_dmg = 0.03 * n


func mill_gold() -> int:
	if not _built("windmill"):
		return 0
	return mini(MILL_CAP, int((clock - mill_from) / 5.0 * (1.0 + main.combat.level / 10.0)))


## for main's door check: a plot or a building near the hero (the hint, and walking up to use it)
func check() -> bool:
	if not claimed or main.indoors():
		return false
	var hp: Vector2 = main.hero.global_position
	if hp.distance_to(centre) > 34.0 * main.T:
		return false
	for i in plots.size():
		var at: Vector2 = plots[i]["at"]
		var rel: Vector2 = hp - at
		var k: String = plots[i]["b"]
		var half := 60.0 if k == "" else 52.0
		if absf(rel.x) < half and rel.y > (-40.0 if k == "" else -6.0) and rel.y < 60.0:
			if main.play.menu_open():
				return true
			if k == "":
				main._hint.text = "Your land: walk up to build here"
			else:
				main._hint.text = "Walk up to use the %s   (%s)" % [BUILDS[k][0], _status(k)]
			if not main._film and main._door_cool <= 0.0 and rel.y < 40.0 and (main._push_up or main.hero.velocity.y < -30.0):
				main._door_cool = 1.5
				if k == "":
					build_menu(i)
				else:
					use(k)
			return true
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
	return str(BUILDS[k][3])


# ------------------------------------------------------------------------------------------------ using them
func use(k: String) -> void:
	var play = main.play
	var c = main.combat
	var at: Vector2 = main.hero.global_position
	match k:
		"cabin":
			main._sleep(false)
			play.save_game()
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
		var cost := maxi(20, int(it["value"]))
		opts.append(["Reforge  " + loot.label(it), cost, true, "call", _reforge.bind(it), null, loot.colour(it)])
	opts.append(["Leave", 0, true, "leave", null])
	main.play._open("Forge   (reforge: new affixes, same level and rarity)", opts)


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


## where to rise after a fall: the Cabin, if it is nearer than the town or beacon found
func rise_point(from: Vector2, best: Vector2) -> Vector2:
	if not _built("cabin"):
		return best
	for p in plots:
		if p["b"] == "cabin":
			var at: Vector2 = p["at"] + Vector2(0, 40)
			if best.x < 0.0 or from.distance_squared_to(at) < from.distance_squared_to(best):
				return at
	return best


func built_count() -> int:
	var n := 0
	for p in plots:
		if p["b"] != "":
			n += 1
	return n


# ------------------------------------------------------------------------------------------------ drawing the plots
func _draw() -> void:
	if not claimed or main == null or main.indoors():
		return
	for i in plots.size():
		if plots[i]["b"] != "":
			continue
		var r := _ground_box(plots[i]["at"])
		draw_rect(r, Color(0.32, 0.22, 0.14, 0.45))
		for k in 5:                                  # furrows
			var y := r.position.y + 6.0 + k * (r.size.y - 12.0) / 4.0
			draw_line(Vector2(r.position.x + 6, y), Vector2(r.end.x - 6, y), Color(0.2, 0.13, 0.08, 0.5), 2.0)
		draw_rect(r, Color(0.85, 0.75, 0.55, 0.6), false, 1.0)   # the rope between the stakes
		for cpt in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
			draw_rect(Rect2(cpt + Vector2(-2, -12), Vector2(4, 14)), Color(0.36, 0.24, 0.13))
			draw_rect(Rect2(cpt + Vector2(-2, -12), Vector2(4, 3)), Color(0.85, 0.7, 0.45))
		var mid := r.get_center()
		draw_rect(Rect2(mid + Vector2(-16, -10), Vector2(32, 16)), Color(0.5, 0.36, 0.2))
		draw_rect(Rect2(mid + Vector2(-2, 6), Vector2(4, 10)), Color(0.36, 0.24, 0.13))
		draw_string(_font, mid + Vector2(-16, 3), "BUILD", HORIZONTAL_ALIGNMENT_CENTER, 32, 9, Color(1.0, 0.92, 0.75))


# ------------------------------------------------------------------------------------------------ the film
## for the film: claim now, open a plot's menu, or build everything at once (free)
func film(what: String) -> void:
	match what:
		"claim":
			claimed = false
			claim()
		"menu":
			if not claimed:
				claim()
			main.play.gold = 99999
			if not plots.is_empty():
				build_menu(0)
		"built", "forge", "stash", "mill", "chapel":
			if not claimed:
				claim()
			for k in ORDER:
				if not _built(k):
					for i in plots.size():
						if plots[i]["b"] == "":
							_build(i, k, true)
							break
			main.play.gold = 99999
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


# ------------------------------------------------------------------------------------------------ saving
func save_state() -> Dictionary:
	var ps: Array = []
	for p in plots:
		ps.append([p["at"].x, p["at"].y, p["b"]])
	return {"claimed": claimed, "plots": ps, "stash": stash, "clock": clock, "well": well_t, "mill": mill_from}


func load_state(d: Dictionary) -> void:
	claimed = bool(d.get("claimed", false))
	clock = float(d.get("clock", 0.0))
	well_t = float(d.get("well", -1e9))
	mill_from = float(d.get("mill", 0.0))
	stash.clear()
	for it in d.get("stash", []):
		if it is Dictionary:
			stash.append(main.play.loot._fix(it))
	for pi in _nodes:
		if is_instance_valid(_nodes[pi]):
			_nodes[pi].queue_free()
	_nodes.clear()
	plots.clear()
	for p in d.get("plots", []):
		plots.append({"at": Vector2(float(p[0]), float(p[1])), "b": str(p[2])})
	for i in plots.size():
		_make(i)
	if _built("well"):
		main.play.potion_max += 1
	queue_redraw()
