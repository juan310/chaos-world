extends Node2D
## Claude, 2026-12-07: building freely on your land (Sir: "people should be able to free build their base similar to
## Sims or ARK"). Once the Homestead is yours, press B (or the Build button on a phone) anywhere on your land:
##   * a bar of things to build opens at the bottom, in five groups: Rooms (floors, walls, doors, windows, roofs),
##     Furniture (beds, hearths, chests, tables ... the pictures the houses in town are furnished with), Fences,
##     Garden (lamps, carts, planters, statues, trees, flowers) and Buildings (the cabin, well, forge, windmill ...
##     and houses, a barn, a shop to put up as they are)
##   * a ghost of the piece follows the mouse on the tile grid: green where it fits, red where it does not (and the
##     bar says why: water, a cliff, something already there, too far from your land, short of wood)
##   * left click places it (hold and drag to lay floors, walls, fences and roofs in a line), right click takes it
##     away again and gives back all it cost; the wheel or 1-9 picks, Q / E change group, R flips, V changes style
##   * walls are drawn the way the dungeon's are, the face toward you and the top above it; a wall in front of you
##     turns see-through when you walk behind it, and a roof fades away while you stand under it, so a house you
##     build is a house you can walk into, furnish and sleep in
##   * what you build works: a bed or the cabin to rest, save and rise at; a chest or the stash tent to keep gear; a
##     hearth to warm and heal; an anvil or the forge to reforge; an altar or the chapel to take back stat points; a
##     map table to look out over the land; the well, market stall, windmill, watchtower and hall of trophies as before
## Wood and stone come from the world: strike a tree (3 blows) or a rock (4 blows) and it gives its timber or stone,
## ore gives gold as well; felled trees and broken rocks grow back after a while, when you are away. Building over
## trees, rocks and bushes clears them (and gives what they hold). You start with some of each when you claim the land.

const Interior = preload("res://interior.gd")
const LAND_R := 18.0                 # tiles from the Homestead's middle (more as you rise in rank: land_r())
const WALL_H := 80.0                 # how tall a wall's face stands (px; the hero is 58)
const START_WOOD := 60
var plans=preload("res://homestead_plan.gd").new()
const START_STONE := 25
const REGROW := 900.0                # seconds of play before a felled tree or broken rock comes back
const GROUPS := ["Rooms", "Furniture", "Fences", "Garden", "Buildings"]
const BUILDS_FN := {                 # the land's buildings (base.gd uses them): key -> [name, piece, gold, wood, stone, what]
	"cabin": ["Cabin", "h_house_3", 150, 20, 0, "rest, save, and rise here"],
	"well": ["Well", "h_well_0", 120, 0, 10, "potions refilled; carry one more"],
	"stall": ["Market Stall", "h_stall_1", 300, 15, 0, "sell and buy at home"],
	"stash": ["Stash Tent", "h_tent_0", 250, 10, 0, "keeps 30 pieces of gear"],
	"forge": ["Forge", "h_smithy_1", 500, 0, 20, "reforge gear; free honing"],
	"windmill": ["Windmill", "h_windmill_1", 700, 30, 0, "earns gold while you roam"],
	"tower": ["Watchtower", "h_tower_2", 900, 0, 40, "+10% experience from kills"],
	"chapel": ["Chapel", "h_chapel_0", 1200, 0, 50, "take back your stat points"],
	"statue": ["Hall of Trophies", "h_statue_2", 1500, 0, 30, "+3% damage per dread / dragon"],
}
const FN_ORDER := ["cabin", "well", "stall", "stash", "forge", "windmill", "tower", "chapel", "statue"]
const WALLS := {"timber": ["w_timber", Color(0.40, 0.27, 0.16)], "logs": ["w_logs", Color(0.42, 0.29, 0.16)],
	"stone": ["w_stone", Color(0.44, 0.42, 0.44)]}
const ROOFS := {"thatch": [Color(0.66, 0.53, 0.30), Color(0.46, 0.36, 0.19)], "slate": [Color(0.33, 0.35, 0.44), Color(0.21, 0.23, 0.30)],
	"tile": [Color(0.62, 0.27, 0.18), Color(0.42, 0.16, 0.10)]}
const LIGHT_INT := {"i_hearth": [190.0, Color(1.0, 0.6, 0.28), 1.0, 0.16, 0.45], "i_candles": [110.0, Color(1.0, 0.78, 0.45), 0.75, 0.1, 0.8],
	"i_forge": [230.0, Color(1.0, 0.45, 0.16), 1.1, 0.22, 0.45], "i_cauldron": [130.0, Color(0.7, 1.0, 0.45), 0.8, 0.18, 0.5]}
const RES := {"t_": ["wood", 3, 2, 3], "r_": ["stone", 4, 2, 3]}     # prefix -> [what, blows, per blow, at the last]

var main
var base
var active := false                  # build mode
var items: Array = []                # {"k", "x", "y", "f", "v"} (+ "n": the nodes, not saved)
var wood := 0
var stone := 0
var cut := {}                        # world piece id -> [play clock it grows back at, x, y]
var cat := {}                        # key -> {"name", "g", "kind", "src", "cost": [gold, wood, stone], "fn", "once", "about"}
var groups := {}                     # group -> [keys]
var gi := 0                          # the group shown
var ii := {}                         # group -> the item picked in it
var flip := false
var variant := 0
var ghost := Vector2i.ZERO
var why := ""                        # why the ghost does not fit
var _grid := {"floor": {}, "rug": {}, "thing": {}, "roof": {}}
var _res := {}                       # world piece id -> [node, kind prefix, blows left, last struck]
var _floor_layer: Node2D
var _roof_layer: Node2D
var _ghost_layer: Node2D
var _ui: CanvasLayer
var _bar: Control
var _cells: Array = []               # [Rect2, "group"/"item", index]
var _drag := 0                       # 1: painting, -1: taking away
var _last_cell := Vector2i(-99999, -99999)
var _roof_group := {}                # roof cell -> group id
var _faded := -1                     # the roof group the hero stands under
var _walls: Array = []               # the wall cells' nodes (see-through)
var _save_t := -1.0
var _regrow_t := 5.0
var _pad_t := 0.0
var _touch_ghost := false            # a phone: the ghost stays where the ground was tapped
var _chop: Array = []                # film: [tree id, blows left, seconds to the next]
var _font: Font
var _kit := {}                       # piece name -> index in world.pieces
var _kit_by := {}                    # base name -> [piece names]


class Cell extends Node2D:
	var b
	var it: Dictionary
	func _draw() -> void:
		b._draw_cell(self, Vector2.ZERO, it)


class Floors extends Node2D:
	var b
	func _draw() -> void:
		b._draw_floors(self)


class Roofs extends Node2D:
	var b
	func _draw() -> void:
		b._draw_roofs(self)


class Ghost extends Node2D:
	var b
	func _draw() -> void:
		b._draw_ghost(self)


class Bar extends Control:
	var b
	func _draw() -> void:
		b._draw_bar(self)


func setup(m, bs) -> void:
	main = m
	base = bs
	_font = ThemeDB.fallback_font
	var w = m.world
	for i in w.pieces.size():
		var n := str(w.pieces[i]["name"])
		_kit[n] = i
		var bn := n.rsplit("_", true, 1)[0]
		if not _kit_by.has(bn):
			_kit_by[bn] = []
		_kit_by[bn].append(n)
	_floor_layer = Floors.new()
	_floor_layer.b = self
	_floor_layer.z_index = -7                        # on the ground, under everyone
	add_child(_floor_layer)
	_roof_layer = Roofs.new()
	_roof_layer.b = self
	_roof_layer.z_index = 30                         # over everyone, under the night
	add_child(_roof_layer)
	_ghost_layer = Ghost.new()
	_ghost_layer.b = self
	_ghost_layer.z_index = 45                        # over the night too, so you see where it goes
	add_child(_ghost_layer)
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_bar = Bar.new()
	_bar.b = self
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_bar)
	_bar.visible = false
	_catalog()
	if m.combat != null:
		m.combat.on_blow = on_blow


# ------------------------------------------------------------------------------------------------ what can be built
func _add(key: String, name: String, g: String, kind: String, src, cost: Array, fn := "", once := false, about := "") -> void:
	cat[key] = {"name": name, "g": g, "kind": kind, "src": src, "cost": cost, "fn": fn, "once": once, "about": about}
	if not groups.has(g):
		groups[g] = []
	groups[g].append(key)


func _catalog() -> void:
	_add("floor_planks", "Plank floor", "Rooms", "floor", "f_planks", [0, 1, 0])
	_add("floor_stone", "Flagstone floor", "Rooms", "floor", "f_flagstone", [0, 0, 1])
	_add("floor_tiles", "Patterned tiles", "Rooms", "floor", "f_chapel", [0, 0, 2])
	_add("floor_earth", "Packed earth", "Rooms", "floor", "f_earth", [0, 0, 0])
	_add("wall_timber", "Timber wall", "Rooms", "wall", "timber", [0, 2, 0])
	_add("wall_logs", "Log wall", "Rooms", "wall", "logs", [0, 3, 0])
	_add("wall_stone", "Stone wall", "Rooms", "wall", "stone", [0, 0, 3])
	_add("door_timber", "Timber door", "Rooms", "door", "timber", [0, 4, 0], "", false, "walk through it")
	_add("door_stone", "Stone doorway", "Rooms", "door", "stone", [0, 2, 3], "", false, "walk through it")
	_add("window_timber", "Timber window", "Rooms", "window", "timber", [0, 3, 0], "", false, "glows at night")
	_add("window_stone", "Stone window", "Rooms", "window", "stone", [0, 0, 4], "", false, "glows at night")
	_add("roof_thatch", "Thatch roof", "Rooms", "roof", "thatch", [0, 1, 0], "", false, "lifts while you stand under it")
	_add("roof_slate", "Slate roof", "Rooms", "roof", "slate", [0, 0, 2], "", false, "lifts while you stand under it")
	_add("roof_tile", "Red tile roof", "Rooms", "roof", "tile", [0, 1, 1], "", false, "lifts while you stand under it")
	# furniture: the pictures the houses in town are furnished with
	var fur := [["i_bed", "Bed", [0, 6, 0], "rest", "rest, save, and rise here"], ["i_hearth", "Hearth", [0, 0, 8], "warm", "warms and heals"],
		["i_chest", "Chest", [150, 4, 0], "stash", "your stash: 30 pieces of gear"], ["i_table", "Table", [0, 4, 0], "", ""],
		["i_roundtable", "Round table", [0, 5, 0], "", ""], ["i_longtable", "Long table", [0, 8, 0], "", ""],
		["i_chair", "Chair", [0, 2, 0], "", ""], ["i_stool", "Stool", [0, 1, 0], "", ""], ["i_bench", "Bench", [0, 3, 0], "", ""],
		["i_rug", "Rug", [20, 0, 0], "", ""], ["i_bookcase", "Bookcase", [0, 6, 0], "", ""], ["i_shelf", "Shelf", [0, 3, 0], "", ""],
		["i_cupboard", "Cupboard", [0, 5, 0], "", ""], ["i_candles", "Candles", [10, 0, 0], "", "light"],
		["i_plant", "Potted plant", [0, 1, 0], "", ""], ["i_barrel", "Barrel", [0, 2, 0], "", ""], ["i_crates", "Crates", [0, 2, 0], "", ""],
		["i_sacks", "Sacks", [0, 1, 0], "", ""], ["i_kegs", "Kegs", [0, 4, 0], "", ""], ["i_banner", "Banner", [30, 0, 0], "", ""],
		["i_armor", "Armour stand", [50, 0, 2], "", ""], ["i_rack", "Weapon rack", [0, 4, 0], "", ""],
		["i_anvil", "Anvil", [400, 0, 6], "forge", "reforge gear; free honing"], ["i_forge", "Forge fire", [0, 0, 6], "", "light"],
		["i_grindstone", "Grindstone", [0, 0, 6], "", ""], ["i_altar", "Altar", [900, 0, 10], "chapel", "take back your stat points"],
		["i_maptable", "Map table", [0, 6, 0], "lookout", "look out over your land"], ["i_telescope", "Telescope", [100, 0, 0], "lookout", "look out over your land"],
		["i_cauldron", "Cauldron", [0, 0, 4], "brew", "a warming brew"], ["i_herbs", "Herb rack", [0, 2, 0], "", ""],
		["i_millstone", "Millstone", [0, 0, 10], "", ""], ["i_nets", "Nets", [0, 1, 0], "", ""], ["i_pew", "Pew", [0, 3, 0], "", ""],
		["i_throne", "Throne", [300, 0, 20], "", ""]]
	for f in fur:
		if main._int_rects.has(f[0]):
			_add(f[0], f[1], "Furniture", "int", f[0], f[2], f[3], false, f[4])
	_add("fence_wood", "Wooden fence", "Fences", "fence", "wood", [0, 1, 0])
	_add("fence_stone", "Low stone wall", "Fences", "fence", "stone", [0, 0, 2])
	_add("fence_hedge", "Hedge", "Fences", "fence", "hedge", [0, 1, 0])
	_add("gate_wood", "Gate", "Fences", "gate", "wood", [0, 2, 0], "", false, "walk through it")
	var deco := [["p_lamp", "Lamp post", [0, 2, 2], "lights the night"], ["p_bench", "Bench", [0, 3, 0], ""], ["p_barrels", "Barrels", [0, 2, 0], ""],
		["p_crates", "Crates", [0, 2, 0], ""], ["p_cart", "Cart", [0, 6, 0], ""], ["p_woodpile", "Woodpile", [0, 2, 0], ""],
		["p_hay", "Hay", [0, 1, 0], ""], ["p_planter", "Planter", [0, 0, 2], ""], ["p_garden", "Vegetable patch", [0, 2, 0], ""],
		["p_wheat", "Wheat", [0, 1, 0], ""], ["p_scarecrow", "Scarecrow", [0, 2, 0], ""], ["p_banner", "Banner", [30, 0, 0], ""],
		["p_board", "Notice board", [0, 3, 0], ""], ["h_statue", "Statue", [0, 0, 15], ""], ["h_fountain", "Fountain", [100, 0, 30], ""],
		["t_oak", "Oak tree", [0, 2, 0], ""], ["t_pine", "Pine tree", [0, 2, 0], ""], ["t_willow", "Willow", [0, 2, 0], ""],
		["b_flowers", "Flowers", [0, 0, 0], ""], ["b_shrub", "Shrub", [0, 1, 0], ""], ["b_berry", "Berry bush", [0, 1, 0], ""]]
	for d in deco:
		if _kit_by.has(d[0]):
			_add("k_" + str(d[0]), d[1], "Garden", "kit", _kit_by[d[0]], d[2], "", false, d[3])
	for k in FN_ORDER:
		var b: Array = BUILDS_FN[k]
		if _kit.has(b[1]):
			_add("b_" + k, b[0], "Buildings", "kit", [b[1]], [b[2], b[3], b[4]], k, true, b[5])
	var houses := [["h_house", "Cottage", [100, 30, 10]], ["h_stonehouse", "Stone house", [120, 10, 30]],
		["h_townhouse", "Town house", [160, 30, 20]], ["h_barn", "Barn", [80, 40, 0]], ["h_shop", "Shop front", [150, 20, 20]],
		["h_tent", "Tent", [20, 6, 0]]]
	for h in houses:
		if _kit_by.has(h[0]):
			_add("k_" + str(h[0]), h[1], "Buildings", "kit", _kit_by[h[0]], h[2], "", false, "a house to walk into")
	for g in GROUPS:
		ii[g] = 0


func key_now() -> String:
	var g: String = GROUPS[gi]
	var ks: Array = groups.get(g, [])
	if ks.is_empty():
		return ""
	return ks[clampi(int(ii[g]), 0, ks.size() - 1)]


func layer_of(e: Dictionary) -> String:
	match str(e["kind"]):
		"floor":
			return "floor"
		"roof":
			return "roof"
		"int":
			return "rug" if e["src"] == "i_rug" else "thing"
	return "thing"


func _piece(e: Dictionary, v: int) -> Dictionary:
	var names: Array = e["src"]
	var n: String = names[posmod(v, names.size())]
	return main.world.pieces[_kit[n]]


## the tiles a piece stands on: [x0, y0, w, d] (the feet are along the bottom row's middle)
func span(k: String, x: int, y: int, v: int) -> Array:
	var e: Dictionary = cat[k]
	var w := 1
	var d := 1
	match str(e["kind"]):
		"int":
			var fo: Array = Interior.FOOT.get(e["src"], [1, 1, true])
			w = int(fo[0])
			d = int(fo[1])
		"kit":
			var p := _piece(e, v)
			var sc := float(p["scale"][0])
			var bn := str(p["name"])
			var pw := float(p["size"][0]) * sc
			if bn.begins_with("h_"):
				w = clampi(int(round(pw * 0.72 / main.T)), 1, 9)
				d = 2
			elif bn.begins_with("t_"):
				w = 1
			else:
				w = clampi(int(round(pw * 0.8 / main.T)), 1, 4)
	return [x - (w - 1) / 2, y - d + 1, w, d]


func feet_of(it: Dictionary) -> Vector2:
	var s := span(it["k"], it["x"], it["y"], int(it.get("v", 0)))
	var T: float = main.T
	var e: Dictionary = cat[it["k"]]
	var lift := 0.0 if e["kind"] in ["wall", "door", "window", "fence", "gate", "floor", "roof"] else 3.0
	return Vector2((float(s[0]) + float(s[2]) * 0.5) * T, (float(it["y"]) + 1.0) * T - lift)


func half_width(it: Dictionary) -> float:
	var s := span(it["k"], it["x"], it["y"], int(it.get("v", 0)))
	return float(s[2]) * main.T * 0.5


func fn_of(it: Dictionary) -> String:
	return str(cat.get(it["k"], {}).get("fn", ""))


func name_of(it: Dictionary) -> String:
	return str(cat.get(it["k"], {}).get("name", "?"))


func has_fn(fn: String) -> bool:
	for it in items:
		if fn_of(it) == fn:
			return true
	return false


# ------------------------------------------------------------------------------------------------ where it can go
func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / main.T), floori(p.y / main.T))


func _home_cell() -> Vector2i:
	return cell_at(base.centre)


func on_land(c: Vector2i) -> bool:
	var h := _home_cell()
	return Vector2(c - h).length() <= land_r()


func can_build_here() -> bool:
	return base.claimed and not main.indoors() and on_land(cell_at(main.hero.global_position))


func _ground_ok(c: Vector2i, lvl: int) -> String:
	var w = main.world
	if c.x < 0 or c.y < 0 or c.x >= w._tw or c.y >= w._th:
		return "the edge of the world"
	var p: Vector2 = (Vector2(c) + Vector2(0.5, 0.5)) * main.T
	if not w._walls.is_empty() and (int(w._walls[c.y * w._tw + c.x]) & (15 | 16 | 32 | 64)) != 0:
		return "a cliff"
	if w.water_at(p) > 0:
		return "water"
	if w.level_at(p) != lvl:
		return "uneven ground"
	for id in base._houses:
		if (base._houses[id] as Rect2).has_point(p):
			return "a house stands there"
	return ""


func cost_text(cost: Array) -> String:
	var parts: Array = []
	if int(cost[0]) > 0:
		parts.append("%d gold" % int(cost[0]))
	if int(cost[1]) > 0:
		parts.append("%d wood" % int(cost[1]))
	if int(cost[2]) > 0:
		parts.append("%d stone" % int(cost[2]))
	return "free" if parts.is_empty() else ", ".join(parts)


func _afford(cost: Array) -> String:
	if main.play.gold < int(cost[0]):
		return "needs %d gold" % int(cost[0])
	if wood < int(cost[1]):
		return "needs %d wood (strike trees)" % int(cost[1])
	if stone < int(cost[2]):
		return "needs %d stone (strike rocks)" % int(cost[2])
	return ""


func check_place(k: String, c: Vector2i, geometry_only:=false) -> String:
	if k == "" or not cat.has(k):
		return "nothing picked"
	var e: Dictionary = cat[k]
	if bool(e["once"]):
		for it in items:
			if it["k"] == k:
				return "you have one already"
	var s := span(k, c.x, c.y, variant)
	var L := layer_of(e)
	var lvl: int = main.world.level_at(base.centre)
	var solid: bool = L == "thing" and not (e["kind"] in ["door", "gate"])
	var hc := cell_at(main.hero.global_position)
	for yy in range(int(s[1]), int(s[1]) + int(s[3])):
		for xx in range(int(s[0]), int(s[0]) + int(s[2])):
			var cc := Vector2i(xx, yy)
			if not on_land(cc):
				return "outside your land"
			var g := _ground_ok(cc, lvl)
			if g != "": return g
			if _grid[L].has(cc):
				return "something is already there"
			if solid and cc == hc:
				return "you are standing there"
	if e["kind"] == "kit" and str(_piece(e, variant)["name"]).begins_with("h_"):
		var door := Vector2i(c.x, c.y + 1)                # the doorstep stays clear
		if _grid["thing"].has(door):
			return "the doorstep is blocked"
	return "" if geometry_only else _afford(e["cost"])


# ------------------------------------------------------------------------------------------------ placing, taking away
func place(k: String, c: Vector2i, quiet := false, free := false) -> bool:
	if not free:
		why = check_place(k, c)
		if why != "":
			return false
		var cost: Array = cat[k]["cost"]
		main.play.gold -= int(cost[0])
		wood -= int(cost[1])
		stone -= int(cost[2])
	var it := {"k": k, "x": c.x, "y": c.y, "f": flip, "v": variant}
	_clear_under(it)
	_add_item(it)
	if cat[k]["fn"] == "windmill":
		base.mill_from = base.clock
	if not quiet:
		var at := feet_of(it)
		main.combat.burst(at, Color(0.75, 0.62, 0.45), 10, 26.0, true)
		if cat[k]["fn"] != "" and cat[k]["kind"] == "kit":
			main.combat.ring(at, 120.0, Color(1.0, 0.85, 0.5), 0.6, 8.0)
			main.play._banner(str(cat[k]["name"]).to_upper() + " BUILT", str(cat[k]["about"]).substr(0, 1).to_upper() + str(cat[k]["about"]).substr(1))
		_save_soon()
	if not plans.batching: base.apply()
	return true


func _add_item(it: Dictionary) -> void:
	items.append(it)
	var e: Dictionary = cat[it["k"]]
	var s := span(it["k"], it["x"], it["y"], int(it.get("v", 0)))
	var L := layer_of(e)
	for yy in range(int(s[1]), int(s[1]) + int(s[3])):
		for xx in range(int(s[0]), int(s[0]) + int(s[2])):
			_grid[L][Vector2i(xx, yy)] = it
	_make(it)
	var c := Vector2i(int(it["x"]), int(it["y"]))
	match L:
		"floor":
			_floor_layer.queue_redraw()
		"roof":
			_roof_groups()
		"rug":
			pass
	if e["kind"] in ["wall", "door", "window", "fence", "gate"]:
		_redraw_round(c)


func remove_at(c: Vector2i, quiet := false) -> bool:
	var order := ["thing", "rug", "floor", "roof"]
	var rg = _roof_group.get(c, -2)
	if _grid["roof"].has(c) and rg != _faded and not (active and plans.hide):
		order = ["roof", "thing", "rug", "floor"]
	for L in order:
		if _grid[L].has(c):
			remove_item(_grid[L][c], quiet)
			return true
	return false


func remove_item(it: Dictionary, quiet := false) -> void:
	var e: Dictionary = cat[it["k"]]
	var cost: Array = e["cost"]
	main.play.gold += int(cost[0])
	wood += int(cost[1])
	stone += int(cost[2])
	var s := span(it["k"], it["x"], it["y"], int(it.get("v", 0)))
	var L := layer_of(e)
	for yy in range(int(s[1]), int(s[1]) + int(s[3])):
		for xx in range(int(s[0]), int(s[0]) + int(s[2])):
			if _grid[L].get(Vector2i(xx, yy)) == it:
				_grid[L].erase(Vector2i(xx, yy))
	for n in it.get("n", []):
		if is_instance_valid(n):
			_walls.erase(n)
			n.queue_free()
	items.erase(it)
	var c := Vector2i(int(it["x"]), int(it["y"]))
	if L == "floor":
		_floor_layer.queue_redraw()
	elif L == "roof":
		_roof_groups()
	if e["kind"] in ["wall", "door", "window", "fence", "gate"]:
		_redraw_round(c)
	if not quiet:
		main.combat.burst(feet_of(it), Color(0.6, 0.5, 0.4), 8, 22.0, true)
		_save_soon()
	if not plans.batching: base.apply()


func _redraw_round(c: Vector2i) -> void:
	for d in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var o = _grid["thing"].get(c + d)
		if o != null:
			for n in o.get("n", []):
				if is_instance_valid(n) and n is Cell:
					n.queue_redraw()


## the trees, rocks and bushes under a new piece are cleared, and give what they hold
func _clear_under(it: Dictionary) -> void:
	var e: Dictionary = cat[it["k"]]
	if e["kind"] == "roof":
		return
	var s := span(it["k"], it["x"], it["y"], int(it.get("v", 0)))
	var T: float = main.T
	var r := Rect2(Vector2(float(s[0]), float(s[1])) * T, Vector2(float(s[2]), float(s[3])) * T).grow(T * 0.45)
	if e["kind"] == "kit" and str(_piece(e, int(it.get("v", 0)))["name"]).begins_with("h_"):
		r = r.merge(Rect2(r.position + Vector2(0, -3.0 * T), Vector2(r.size.x, 3.0 * T)))
	var gw := 0
	var gs := 0
	for id in base._clutter.keys():
		if r.has_point(base._clutter[id]):
			var nm := str(main.world.piece_of(id).get("name", ""))
			if nm.begins_with("t_"):
				gw += 3
			elif nm.begins_with("r_"):
				gs += 2
			main.world.remove_piece(id)
			base._clutter.erase(id)
			_res.erase(id)
	if gw + gs > 0:
		wood += gw
		stone += gs
		var t := []
		if gw > 0:
			t.append("+%d wood" % gw)
		if gs > 0:
			t.append("+%d stone" % gs)
		main.combat.number(feet_of(it) + Vector2(0, -50), "  ".join(t), Color(0.85, 0.75, 0.55), false)


# ------------------------------------------------------------------------------------------------ the pieces' nodes
func _make(it: Dictionary) -> void:
	var e: Dictionary = cat[it["k"]]
	var T: float = main.T
	var w = main.world
	var at := feet_of(it)
	var nodes: Array = []
	match str(e["kind"]):
		"wall", "door", "window", "fence", "gate":
			var n := Cell.new()
			n.b = self
			n.it = it
			n.position = at
			if not (e["kind"] in ["door", "gate"]):
				var body := StaticBody2D.new()
				body.collision_layer = 1
				body.collision_mask = 0
				var cs := CollisionShape2D.new()
				var sh := RectangleShape2D.new()
				sh.size = Vector2(T, T * (0.9 if e["kind"] != "fence" else 0.5))
				cs.shape = sh
				cs.position = Vector2(0, -sh.size.y * 0.5)
				body.add_child(cs)
				n.add_child(body)
			n.set_meta("built", it["k"])
			w._entities.add_child(n)
			nodes.append(n)
			if e["kind"] in ["wall", "door", "window"]:
				_walls.append(n)
			if e["kind"] == "window":
				_light(n, at - Vector2(0, WALL_H * 0.55), [120.0, Color(1.0, 0.76, 0.45), 0.8, 0.08])
		"int":
			var nm: String = e["src"]
			var r: Array = main._int_rects[nm]
			var spr := Sprite2D.new()
			var tex := AtlasTexture.new()
			tex.atlas = main._int_atlas
			tex.region = Rect2(r[0], r[1], r[2], r[3])
			spr.texture = tex
			spr.centered = false
			spr.offset = Vector2(-float(r[2]) * 0.5, -float(r[3]))
			spr.flip_h = bool(it.get("f", false))
			if nm == "i_rug":
				var s := span(it["k"], it["x"], it["y"], 0)
				spr.position = at - Vector2(0, float(s[3]) * T * 0.5 - float(r[3]) * 0.5)
				spr.z_index = 1
				_floor_layer.add_child(spr)
				nodes.append(spr)
			else:
				var holder := Node2D.new()
				holder.position = at
				holder.set_meta("built", it["k"])
				holder.add_child(spr)
				var fo: Array = Interior.FOOT.get(nm, [1, 1, true])
				if bool(fo[2]):
					var body := StaticBody2D.new()
					body.collision_layer = 1
					body.collision_mask = 0
					var cs := CollisionShape2D.new()
					var sh := RectangleShape2D.new()
					var bw := maxf(10.0, minf(float(fo[0]) * T - 6.0, float(r[2]) * 0.86))
					var bh := maxf(10.0, float(fo[1]) * T - 10.0)
					sh.size = Vector2(bw, bh)
					cs.shape = sh
					cs.position = Vector2(0, -bh * 0.5)
					body.add_child(cs)
					holder.add_child(body)
				w._entities.add_child(holder)
				nodes.append(holder)
				if LIGHT_INT.has(nm):
					var L: Array = LIGHT_INT[nm]
					_light(holder, at - Vector2(0, float(r[3]) * float(L[4])), L)
		"kit":
			var p := _piece(e, int(it.get("v", 0)))
			var idx: int = _kit[str(p["name"])]
			var sc := float(p["scale"][0])
			var spr := Sprite2D.new()
			spr.texture = w._atlas_tex(idx, 0)
			spr.centered = false
			spr.flip_h = bool(it.get("f", false))
			var fx := float(p["feet"][0])
			spr.offset = Vector2(-(float(p["size"][0]) - fx) if spr.flip_h else -fx, -float(p["feet"][1]))
			spr.scale = Vector2(sc, sc)
			var node: Node2D = spr
			if bool(p.get("blocks", true)) and str(p.get("kind", "")) != "bush":
				var body := StaticBody2D.new()
				body.collision_layer = 1
				body.collision_mask = 0
				var cs := CollisionShape2D.new()
				var shape := CircleShape2D.new()
				shape.radius = maxf(8.0, float(p["radius"]) * sc)
				cs.shape = shape
				body.add_child(cs)
				body.add_child(spr)
				node = body
			node.position = at
			if e["fn"] != "":
				node.set_meta("base", e["fn"])       # the land's buildings are used from outside (base.gd)
			node.set_meta("built", it["k"])
			w._entities.add_child(node)
			nodes.append(node)
			main._on_piece(node, -1, p)              # window lights, see-through, and a door into a house
	it["n"] = nodes


func _light(node: Node2D, at: Vector2, L: Array) -> void:
	var cell := Vector2i(floori(at.x / main.SEE_CELL), floori(at.y / main.SEE_CELL))
	if not main._blights.has(cell):
		main._blights[cell] = []
	main._blights[cell].append([at, L[0], L[1], L[2], L[3], node])


# ------------------------------------------------------------------------------------------------ drawing
func _wall_of(c: Vector2i) -> bool:
	var o = _grid["thing"].get(c)
	return o != null and cat[o["k"]]["kind"] in ["wall", "door", "window"]


func _fence_of(c: Vector2i) -> bool:
	var o = _grid["thing"].get(c)
	return o != null and cat[o["k"]]["kind"] in ["fence", "gate"]


## a wall, door, window, fence or gate on its tile, its feet at `at` (the tile's bottom middle)
func _draw_cell(ci: CanvasItem, at: Vector2, it: Dictionary, tint := Color.WHITE) -> void:
	var e: Dictionary = cat[it["k"]]
	var c := Vector2i(int(it["x"]), int(it["y"]))
	var T: float = main.T
	var kind: String = e["kind"]
	if kind in ["wall", "door", "window"]:
		var wl: Array = WALLS[e["src"]]
		var cap: Color = wl[1]
		var face_on := not _wall_of(c + Vector2i.DOWN)
		var top := Rect2(at + Vector2(-T * 0.5, -WALL_H - T), Vector2(T, T))
		if face_on:
			var r: Array = main._int_rects.get(wl[0], [0, 0, 128, 96])
			var src := Rect2(float(r[0]) + float(posmod(c.x, 4)) * 32.0, float(r[1]) + float(r[3]) - WALL_H, 32.0, WALL_H)
			if main._int_atlas != null:
				ci.draw_texture_rect_region(main._int_atlas, Rect2(at + Vector2(-T * 0.5, -WALL_H), Vector2(T, WALL_H)), src, tint)
			else:
				ci.draw_rect(Rect2(at + Vector2(-T * 0.5, -WALL_H), Vector2(T, WALL_H)), cap.darkened(0.2) * tint)
			ci.draw_rect(Rect2(at + Vector2(-T * 0.5, -5), Vector2(T, 5)), Color(0, 0, 0, 0.28 * tint.a))
			if kind == "door":
				var dr := Rect2(at + Vector2(-11, -50), Vector2(22, 50))
				ci.draw_rect(dr.grow(3), Color(0.30, 0.20, 0.11, tint.a))
				ci.draw_rect(dr, Color(0.07, 0.05, 0.04, tint.a))
				ci.draw_rect(Rect2(dr.position + Vector2(0, -6), Vector2(22, 4)), Color(0.48, 0.34, 0.2, tint.a))
			elif kind == "window":
				var night: float = main._sky()[1]
				var wr := Rect2(at + Vector2(-9, -WALL_H * 0.66), Vector2(18, 18))
				ci.draw_rect(wr.grow(2), Color(0.28, 0.19, 0.11, tint.a))
				var glow := Color(0.22, 0.28, 0.38).lerp(Color(1.0, 0.78, 0.42), clampf(night * 1.2, 0.0, 1.0))
				ci.draw_rect(wr, Color(glow.r, glow.g, glow.b, tint.a))
				ci.draw_line(wr.position + Vector2(9, 0), wr.position + Vector2(9, 18), Color(0.28, 0.19, 0.11, tint.a), 2.0)
				ci.draw_line(wr.position + Vector2(0, 9), wr.position + Vector2(18, 9), Color(0.28, 0.19, 0.11, tint.a), 2.0)
		# the top of the wall, joined to the walls beside and behind it
		ci.draw_rect(top, cap * tint)
		ci.draw_rect(Rect2(top.position, Vector2(T, 3)), cap.lightened(0.25) * tint)
		if not _wall_of(c + Vector2i.LEFT):
			ci.draw_rect(Rect2(top.position, Vector2(3, T)), cap.darkened(0.3) * tint)
		if not _wall_of(c + Vector2i.RIGHT):
			ci.draw_rect(Rect2(top.position + Vector2(T - 3, 0), Vector2(3, T)), cap.darkened(0.3) * tint)
		if not _wall_of(c + Vector2i.UP):
			ci.draw_rect(Rect2(top.position, Vector2(T, 2)), cap.lightened(0.45) * tint)
		if kind == "door" and face_on:
			ci.draw_rect(Rect2(top.position + Vector2(8, T - 8), Vector2(T - 16, 8)), cap.darkened(0.15) * tint)
		return
	# fences, joined to the ones beside them
	var st: String = e["src"]
	var l := _fence_of(c + Vector2i.LEFT)
	var rr := _fence_of(c + Vector2i.RIGHT)
	var up := _fence_of(c + Vector2i.UP)
	match st:
		"wood":
			var post := Color(0.38, 0.25, 0.13) * tint
			var rail := Color(0.55, 0.39, 0.22) * tint
			if up:
				ci.draw_rect(Rect2(at + Vector2(-2, -T - 22), Vector2(4, T)), rail)
			var x0 := -T * 0.5 if l else 0.0
			var x1 := T * 0.5 if rr else 0.0
			if x1 > x0:
				if kind == "gate":
					ci.draw_rect(Rect2(at + Vector2(-T * 0.5 + 4, -22), Vector2(T - 8, 18)), Color(0.48, 0.33, 0.18) * tint)
					ci.draw_line(at + Vector2(-T * 0.5 + 4, -22), at + Vector2(T * 0.5 - 4, -4), post, 2.0)
				else:
					ci.draw_rect(Rect2(at + Vector2(x0, -20), Vector2(x1 - x0, 3)), rail)
					ci.draw_rect(Rect2(at + Vector2(x0, -11), Vector2(x1 - x0, 3)), rail)
			ci.draw_rect(Rect2(at + Vector2(-3, -26), Vector2(6, 26)), post)
			ci.draw_rect(Rect2(at + Vector2(-3, -26), Vector2(6, 2)), post.lightened(0.3))
		"stone":
			var sc := Color(0.50, 0.48, 0.47) * tint
			var x0 := -T * 0.5 if l else -9.0
			var x1 := T * 0.5 if rr else 9.0
			if up:
				ci.draw_rect(Rect2(at + Vector2(-9, -T - 18), Vector2(18, T)), sc.darkened(0.1))
			ci.draw_rect(Rect2(at + Vector2(x0, -18), Vector2(x1 - x0, 18)), sc)
			ci.draw_rect(Rect2(at + Vector2(x0, -18), Vector2(x1 - x0, 4)), sc.lightened(0.25))
			for k in 3:
				ci.draw_line(at + Vector2(x0, -10 + k * 0.0), at + Vector2(x1, -10), sc.darkened(0.3), 1.0)
			ci.draw_line(at + Vector2(-2, -14), at + Vector2(-2, -10), sc.darkened(0.35), 1.0)
			ci.draw_line(at + Vector2(6, -10), at + Vector2(6, -2), sc.darkened(0.35), 1.0)
		"hedge":
			var g := Color(0.22, 0.38, 0.18) * tint
			var x0 := -T * 0.5 if l else -10.0
			var x1 := T * 0.5 if rr else 10.0
			if up:
				ci.draw_rect(Rect2(at + Vector2(-10, -T - 22), Vector2(20, T)), g.darkened(0.1))
			ci.draw_rect(Rect2(at + Vector2(x0, -24), Vector2(x1 - x0, 22)), g)
			for k in 3:
				ci.draw_circle(at + Vector2(-8 + k * 8, -24), 6.0, g.lightened(0.12))
			ci.draw_rect(Rect2(at + Vector2(x0, -4), Vector2(x1 - x0, 4)), g.darkened(0.35))


func _draw_floors(ci: CanvasItem) -> void:
	if main._int_atlas == null:
		return
	var T: float = main.T
	for c in _grid["floor"]:
		var it: Dictionary = _grid["floor"][c]
		var r: Array = main._int_rects.get(cat[it["k"]]["src"], [0, 0, 128, 128])
		var src := Rect2(float(r[0]) + float(posmod(c.x, 4)) * 32.0, float(r[1]) + float(posmod(c.y, 4)) * 32.0, 32.0, 32.0)
		ci.draw_texture_rect_region(main._int_atlas, Rect2(Vector2(c) * T, Vector2(T, T)), src)


func _draw_roofs(ci: CanvasItem) -> void:
	if active and plans.hide: return
	var T: float = main.T
	for c in _grid["roof"]:
		var it: Dictionary = _grid["roof"][c]
		if _roof_group.get(c, -1) == _faded and _faded >= 0: continue
		var a := 1.0
		_roof_tile(ci, c, cat[it["k"]]["src"], Color(1, 1, 1, a))


func _roof_tile(ci: CanvasItem, c: Vector2i, style: String, tint: Color) -> void:
	var T: float = main.T
	var cols: Array = ROOFS[style]
	var base_c: Color = cols[0]
	var line: Color = cols[1]
	var r := Rect2(Vector2(c) * T + Vector2(0, -WALL_H), Vector2(T, T))
	var has := func(d: Vector2i) -> bool: return _grid["roof"].has(c + d) and _grid["roof"][c + d]["k"] == _grid["roof"].get(c, {}).get("k", "")
	# Split each continuous run into a sunlit slope, a capped ridge and a shaded slope.
	var top:=c.y
	var bottom:=c.y
	while has.call(Vector2i(0,top-c.y-1)): top-=1
	while has.call(Vector2i(0,bottom-c.y+1)): bottom+=1
	var ridge:=top+int((bottom-top)*0.36)
	if c.y<ridge: base_c=base_c.darkened(0.29)
	elif c.y>ridge: base_c=base_c.lightened(0.1*(bottom-c.y)/maxf(1.0,bottom-ridge))
	ci.draw_rect(r, base_c * tint)
	for k in 4:                                       # courses of thatch, slate or tile
		var y := r.position.y + 6.0 + k * 8.0
		ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), line * tint, 2.0)
		if style != "thatch":
			var off := 8.0 if (k + c.y * 4) % 2 == 0 else 0.0
			for j in 2:
				var x := r.position.x + off + j * 16.0
				ci.draw_line(Vector2(x, y - 8.0), Vector2(x, y), line * tint, 1.0)
		var seam:=r.position+Vector2(0,8*k)
		ci.draw_rect(Rect2(seam,Vector2(T,1)),base_c.lightened(0.16)*tint)
		var offset:=posmod(c.x*43+c.y*71+k*23,24)
		ci.draw_rect(Rect2(seam+Vector2(offset,2),Vector2(6,2)),base_c.lightened(0.085)*tint)
	if c.y==ridge and bottom-top>=2:
		ci.draw_rect(Rect2(r.position,Vector2(T,10)),line.darkened(0.4)*tint)
		for x in [0,16]:
			var loc:=r.position+Vector2(x,1)
			ci.draw_rect(Rect2(loc,Vector2(15,6)),base_c.lightened(0.14)*tint)
			ci.draw_rect(Rect2(loc,Vector2(15,2)),base_c.lightened(0.46)*tint)
	if not has.call(Vector2i.UP):
		ci.draw_rect(Rect2(r.position, Vector2(T, 3)), base_c.lightened(0.3) * tint)
	if not has.call(Vector2i.DOWN):                   # the eaves, and their shadow on the wall below
		ci.draw_rect(Rect2(r.position + Vector2(0, T - 4), Vector2(T, 4)), line.darkened(0.3) * tint)
		ci.draw_rect(Rect2(r.position + Vector2(0, T), Vector2(T, 6)), Color(0, 0, 0, 0.25 * tint.a))
	if not has.call(Vector2i.LEFT):
		ci.draw_rect(Rect2(r.position, Vector2(3, T)), line.darkened(0.2) * tint)
	if not has.call(Vector2i.RIGHT):
		ci.draw_rect(Rect2(r.position + Vector2(T - 3, 0), Vector2(3, T)), line.darkened(0.2) * tint)


## roofs that touch are one roof: it fades as one while you stand under any of it
func _roof_groups() -> void:
	if plans.batching: return
	_roof_group.clear()
	var gid := 0
	for c in _grid["roof"]:
		if _roof_group.has(c):
			continue
		var stack: Array = [c]
		_roof_group[c] = gid
		while not stack.is_empty():
			var q: Vector2i = stack.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = q + d
				if _grid["roof"].has(n) and not _roof_group.has(n):
					_roof_group[n] = gid
					stack.append(n)
		gid += 1
	_faded = -2
	_roof_layer.queue_redraw()


func _draw_ghost(ci: CanvasItem) -> void:
	if not active:
		return
	var T: float = main.T
	# your land's edge
	var h := (Vector2(_home_cell()) + Vector2(0.5, 0.5)) * T
	var n := 72
	for i in n:
		if i % 2 == 0:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			ci.draw_line(h + Vector2(cos(a0), sin(a0)) * land_r() * T, h + Vector2(cos(a1), sin(a1)) * land_r() * T, Color(1.0, 0.85, 0.5, 0.55), 2.0)
	if plans.anchor!=null:
		plans.draw(self,ci)
		return
	var k := key_now()
	if k == "":
		return
	var e: Dictionary = cat[k]
	var ok := why == ""
	var tint := Color(0.6, 1.0, 0.6, 0.75) if ok else Color(1.0, 0.45, 0.4, 0.7)
	var s := span(k, ghost.x, ghost.y, variant)
	var fr := Rect2(Vector2(float(s[0]), float(s[1])) * T, Vector2(float(s[2]), float(s[3])) * T)
	ci.draw_rect(fr, Color(tint.r, tint.g, tint.b, 0.22))
	ci.draw_rect(fr, Color(tint.r, tint.g, tint.b, 0.9), false, 2.0)
	var it := {"k": k, "x": ghost.x, "y": ghost.y, "f": flip, "v": variant}
	var at := feet_of(it)
	match str(e["kind"]):
		"wall", "door", "window", "fence", "gate":
			_draw_cell(ci, at, it, tint)
		"roof":
			_roof_tile(ci, ghost, e["src"], tint)
		"floor":
			if main._int_atlas != null:
				var r: Array = main._int_rects.get(e["src"], [0, 0, 128, 128])
				ci.draw_texture_rect_region(main._int_atlas, Rect2(Vector2(ghost) * T, Vector2(T, T)),
					Rect2(float(r[0]) + float(posmod(ghost.x, 4)) * 32.0, float(r[1]) + float(posmod(ghost.y, 4)) * 32.0, 32, 32), tint)
		"int":
			var r: Array = main._int_rects[e["src"]]
			var dst := Rect2(at + Vector2(-float(r[2]) * 0.5, -float(r[3])), Vector2(float(r[2]), float(r[3])))
			if flip:
				dst = Rect2(dst.position + Vector2(dst.size.x, 0), Vector2(-dst.size.x, dst.size.y))
			ci.draw_texture_rect_region(main._int_atlas, dst, Rect2(r[0], r[1], r[2], r[3]), tint)
		"kit":
			var p := _piece(e, variant)
			var tex: Texture2D = main.world._atlas_tex(_kit[str(p["name"])], 0)
			var sc := float(p["scale"][0])
			var sz := Vector2(float(p["size"][0]), float(p["size"][1])) * sc
			var fx := float(p["feet"][0]) * sc
			var fy := float(p["feet"][1]) * sc
			var x0 := at.x - (sz.x - fx if flip else fx)
			var dst := Rect2(Vector2(x0, at.y - fy), sz)
			if flip:
				dst = Rect2(dst.position + Vector2(sz.x, 0), Vector2(-sz.x, sz.y))
			ci.draw_texture_rect(tex, dst, false, tint)


# ------------------------------------------------------------------------------------------------ the bar
func _bar_k() -> float:
	var vp := _bar.get_viewport_rect().size
	return clampf(minf(vp.x, vp.y) / 900.0, 0.75, 1.5)


func _draw_bar(ci: Control) -> void:
	if not active:
		return
	_cells.clear()
	var vp := ci.get_viewport_rect().size
	var k := _bar_k()
	var touch: bool = main.touch != null and main.touch.active
	var cs := 62.0 * k
	var h := 30.0 * k + cs + 52.0 * k
	var y0 := vp.y - h if not touch else 128.0 * k
	var x0 := 14.0 * k
	var w := vp.x - 28.0 * k if not touch else vp.x - 28.0 * k
	ci.draw_rect(Rect2(x0, y0, w, h), Color(0.06, 0.04, 0.06, 0.82))
	ci.draw_rect(Rect2(x0, y0, w, h), Color(0.85, 0.7, 0.45, 0.7), false, 2.0)
	plans.toolbar(self,ci,x0,y0+h if touch else y0-44*k,w,k,touch)
	var fs := int(15.0 * k)
	# the groups
	var tx := x0 + 10.0 * k
	ci.draw_string(_font, Vector2(tx, y0 + 20.0 * k), "Q" if not touch else "", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.9, 0.7, 0.7))
	tx += 18.0 * k
	for gx in GROUPS.size():
		var tw := _font.get_string_size(GROUPS[gx], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0 * k
		var r := Rect2(tx, y0 + 4.0 * k, tw, 22.0 * k)
		var on := gx == gi
		ci.draw_rect(r, Color(0.85, 0.62, 0.3, 0.9) if on else Color(0.2, 0.15, 0.12, 0.85))
		ci.draw_string(_font, r.position + Vector2(9.0 * k, 16.0 * k), GROUPS[gx], HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(0.1, 0.06, 0.03) if on else Color(1, 0.92, 0.8))
		_cells.append([r, "group", gx])
		tx += tw + 6.0 * k
	ci.draw_string(_font, Vector2(tx + 4.0 * k, y0 + 20.0 * k), "E" if not touch else "", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.9, 0.7, 0.7))
	# what you have
	var mat := "Gold %d    Wood %d    Stone %d" % [main.play.gold, wood, stone]
	var mw := _font.get_string_size(mat, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(_font, Vector2(x0 + w - mw - 12.0 * k, y0 + 20.0 * k), mat, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.86, 0.5))
	# the pieces of this group
	var g: String = GROUPS[gi]
	var ks: Array = groups.get(g, [])
	var per := maxi(1, int((w - 20.0 * k) / (cs + 6.0 * k)))
	var sel := clampi(int(ii[g]), 0, maxi(0, ks.size() - 1))
	var first := clampi(sel - per / 2, 0, maxi(0, ks.size() - per))
	var yy := y0 + 30.0 * k
	for j in range(first, mini(ks.size(), first + per)):
		var r := Rect2(x0 + 10.0 * k + (j - first) * (cs + 6.0 * k), yy, cs, cs)
		var on := j == sel
		var can := _afford(cat[ks[j]]["cost"]) == ""
		ci.draw_rect(r, Color(0.32, 0.22, 0.14, 0.95) if on else Color(0.14, 0.1, 0.09, 0.9))
		_icon(ci, ks[j], r.grow(-4.0 * k), Color(1, 1, 1, 1.0 if can else 0.4))
		ci.draw_rect(r, Color(1.0, 0.8, 0.4) if on else Color(0.5, 0.4, 0.3, 0.6), false, 3.0 if on else 1.0)
		if j - first < 9 and not touch:
			ci.draw_string(_font, r.position + Vector2(4.0 * k, 13.0 * k), str(j - first + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k), Color(1, 0.9, 0.7, 0.8))
		_cells.append([r, "item", j])
	# the one picked, what it costs, and whether it fits
	var key := key_now()
	if key != "":
		var e: Dictionary = cat[key]
		var line := "%s  -  %s" % [e["name"], cost_text(e["cost"])]
		if plans.anchor!=null:
			line="%d × %d   /   %d pieces    •    %s" % [plans.dims.x,plans.dims.y,plans.plan.size(),cost_text(plans.cost)]
		elif plans.tool==3:
			line=plans.HOMES[plans.style][0]+"   •   Select two corners for a floor, walls, windows, south door and roof. Minimum 5 × 4."
		elif str(e["about"]) != "":
			line += "  -  " + str(e["about"])
		ci.draw_string(_font, Vector2(x0 + 12.0 * k, yy + cs + 18.0 * k), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.85))
		var st := ("Fits here" if plans.tool==0 else ("Choose a start" if plans.anchor==null else "Ready to build")) if why == "" else "Cannot build: " + why
		ci.draw_string(_font, Vector2(x0 + 12.0 * k, yy + cs + 38.0 * k), st, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(0.6, 1.0, 0.6) if why == "" else Color(1.0, 0.55, 0.45))
		var help := "Tap the ground to aim, then Place" if touch else "Click to place    Right click to remove    Q / E groups    R flip    B done"
		var hw := _font.get_string_size(help, HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.0 * k)).x
		ci.draw_string(_font, Vector2(x0 + w - hw - 12.0 * k, yy + cs + 38.0 * k), help, HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.0 * k), Color(0.9, 0.85, 0.75, 0.8))


func _icon(ci: CanvasItem, k: String, r: Rect2, tint: Color) -> void:
	var e: Dictionary = cat[k]
	match str(e["kind"]):
		"floor":
			var fr: Array = main._int_rects.get(e["src"], [0, 0, 128, 128])
			if main._int_atlas != null:
				ci.draw_texture_rect_region(main._int_atlas, r, Rect2(fr[0], fr[1], 64, 64), tint)
		"wall", "door", "window":
			var wl: Array = WALLS[e["src"]]
			var fr: Array = main._int_rects.get(wl[0], [0, 0, 128, 96])
			var face := Rect2(r.position + Vector2(0, r.size.y * 0.3), Vector2(r.size.x, r.size.y * 0.7))
			if main._int_atlas != null:
				ci.draw_texture_rect_region(main._int_atlas, face, Rect2(fr[0], fr[1], 64, 64), tint)
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.3)), wl[1] * tint)
			if e["kind"] == "door":
				ci.draw_rect(Rect2(face.get_center() + Vector2(-r.size.x * 0.15, -r.size.y * 0.1), Vector2(r.size.x * 0.3, face.end.y - face.get_center().y + r.size.y * 0.1)), Color(0.07, 0.05, 0.04, tint.a))
			elif e["kind"] == "window":
				ci.draw_rect(Rect2(face.get_center() - Vector2(r.size.x * 0.14, r.size.x * 0.14), Vector2(r.size.x * 0.28, r.size.x * 0.28)), Color(1.0, 0.78, 0.42, tint.a))
		"roof":
			var cols: Array = ROOFS[e["src"]]
			ci.draw_rect(r, cols[0] * tint)
			for j in 4:
				var y := r.position.y + (j + 1) * r.size.y / 5.0
				ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), cols[1] * tint, 2.0)
		"fence", "gate":
			var it := {"k": k, "x": -99999, "y": -99999}
			_draw_cell(ci, Vector2(r.get_center().x, r.end.y - 6.0), it, tint)
		"int":
			var fr: Array = main._int_rects[e["src"]]
			_fit(ci, main._int_atlas, Rect2(fr[0], fr[1], fr[2], fr[3]), r, tint)
		"kit":
			var p := _piece(e, 0)
			var tex: Texture2D = main.world._atlas_tex(_kit[str(p["name"])], 0)
			if tex != null:
				var s := Vector2(float(p["size"][0]), float(p["size"][1]))
				var f := minf(r.size.x / s.x, r.size.y / s.y)
				var d := s * f
				ci.draw_texture_rect(tex, Rect2(r.get_center() - d * 0.5, d), false, tint)


func _fit(ci: CanvasItem, tex: Texture2D, src: Rect2, r: Rect2, tint: Color) -> void:
	if tex == null:
		return
	var f := minf(minf(r.size.x / src.size.x, r.size.y / src.size.y), 2.0)
	var d := src.size * f
	ci.draw_texture_rect_region(tex, Rect2(r.get_center() - d * 0.5, d), src, tint)


# ------------------------------------------------------------------------------------------------ input
func toggle(on: bool) -> void:
	if on and not can_build_here():
		if base.claimed:
			main._say("You can build on your land at the Homestead.")
		else:
			main._say("Claim the Homestead first: walk into it.")
		return
	active = on
	plans.cancel()
	_roof_layer.queue_redraw()
	_bar.visible = on
	_drag = 0
	_touch_ghost = false
	if on:
		_aim_ghost()
		main._say("Building. Wood %d, stone %d. Strike trees and rocks for more." % [wood, stone])
	else:
		_save_now()
	_ghost_layer.queue_redraw()


func pick(d: int) -> void:
	var g: String = GROUPS[gi]
	var n: int = groups.get(g, []).size()
	if n > 0:
		ii[g] = posmod(int(ii[g]) + d, n)
	variant = 0
	_select_piece()
	_refresh()


func group(d: int) -> void:
	gi = posmod(gi + d, GROUPS.size())
	variant = 0
	_select_piece()
	_refresh()


func _select_piece():
	plans.cancel()
	if plans.tool==3 or not plans.paintable(self): plans.tool=0

func _refresh() -> void:
	why = plans.quote(self)
	_ghost_layer.queue_redraw()
	_bar.queue_redraw()


func _mouse_cell() -> Vector2i:
	return cell_at(main.get_global_mouse_position())


## where the ghost stands without a mouse: in front of the hero
func _aim_ghost() -> void:
	var hp: Vector2 = main.hero.global_position
	var a: Vector2 = main.hero._aim if main.hero._aim != Vector2.ZERO else Vector2.DOWN
	ghost = cell_at(hp + a.normalized() * 1.6 * main.T + Vector2(0, 8))
	_refresh()


func _on_bar(p: Vector2) -> bool:
	for c in _cells:
		if (c[0] as Rect2).has_point(p):
			if c[1]=="tool":
				plans.command(self,int(c[2]))
				return true
			if c[1] == "group":
				gi = int(c[2])
			else:
				ii[GROUPS[gi]] = int(c[2])
			variant = 0
			_select_piece()
			_refresh()
			return true
	return _on_bar_rect(p)


func handle_input(e: InputEvent) -> bool:
	if not active:
		if base.claimed and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_B:
			toggle(true)
			return true
		if base.claimed and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_BACK and can_build_here():
			toggle(true)
			return true
		return false
	if e is InputEventMouseMotion:
		if _on_bar_rect(e.position):
			return true
		var c := _mouse_cell()
		if c != ghost:
			ghost = c
			_refresh()
			if _drag == 1 and c != _last_cell:
				_last_cell = c
				plans.commit(self)
			elif _drag == -1 and c != _last_cell:
				_last_cell = c
				remove_at(c)
		return true
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			pick(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return true
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				if _on_bar(e.position):
					return true
				ghost = _mouse_cell()
				_last_cell = ghost
				if plans.commit(self):
					var kd: String = cat[key_now()]["kind"]
					_drag = 1 if plans.tool==0 and kd in ["floor", "wall", "fence", "roof", "window"] else 0
				else:
					main._say("Cannot build there: " + why)
			else:
				_drag = 0
			_refresh()
			return true
		if e.button_index == MOUSE_BUTTON_RIGHT:
			if e.pressed:
				if _on_bar_rect(e.position): return true
				if plans.anchor!=null:
					plans.command(self,7)
					return true
				var c := _mouse_cell()
				_last_cell = c
				remove_at(c)
				_drag = -1
			else:
				_drag = 0
			_refresh()
			return true
		return true
	if e is InputEventKey and e.pressed:
		if e.echo: return true
		if e.keycode==KEY_ESCAPE and plans.anchor!=null:
			plans.command(self,7)
			return true
		if e.keycode in [KEY_B, KEY_ESCAPE] and not e.echo:
			toggle(false)
			return true
		match e.keycode:
			KEY_G:
				plans.switch(self,(plans.tool+1)%4)
			KEY_H: plans.command(self,5)
			KEY_Z: plans.undo(self)
			KEY_Q:
				group(-1)
			KEY_E:
				group(1)
			KEY_R:
				flip = not flip
				_refresh()
			KEY_V:
				plans.command(self,4)
				_refresh()
			KEY_X:
				remove_at(ghost)
				_refresh()
			KEY_ENTER, KEY_KP_ENTER:
				if not plans.commit(self):
					main._say("Cannot build there: " + why)
				_refresh()
			KEY_J, KEY_K, KEY_F, KEY_C:
				pass
			_:
				var n: int = e.keycode - KEY_1
				if n >= 0 and n < 9:
					var g: String = GROUPS[gi]
					var ks: Array = groups.get(g, [])
					var per := maxi(1,int((_bar.get_viewport_rect().size.x-48*_bar_k())/(68*_bar_k())))
					var sel := clampi(int(ii[g]), 0, maxi(0, ks.size() - 1))
					var first := clampi(sel - per / 2, 0, maxi(0, ks.size() - per))
					if first + n < ks.size():
						ii[g] = first + n
						_select_piece()
						variant = 0
						_refresh()
				else:
					return false
		return true
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_X:
				_aim_ghost()
				if not plans.commit(self):
					main._say("Cannot build there: " + why)
			JOY_BUTTON_DPAD_DOWN: plans.switch(self,(plans.tool+1)%4)
			JOY_BUTTON_LEFT_STICK: plans.command(self,5)
			JOY_BUTTON_RIGHT_STICK: plans.undo(self)
			JOY_BUTTON_B:
				if plans.anchor!=null:
					plans.command(self,7)
					return true
				_aim_ghost()
				remove_at(ghost)
			JOY_BUTTON_Y:
				flip = not flip
			JOY_BUTTON_LEFT_SHOULDER:
				group(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				group(1)
			JOY_BUTTON_DPAD_LEFT:
				pick(-1)
			JOY_BUTTON_DPAD_RIGHT:
				pick(1)
			JOY_BUTTON_DPAD_UP:
				plans.command(self,4)
			JOY_BUTTON_BACK, JOY_BUTTON_START:
				toggle(false)
			_:
				return false
		_refresh()
		return true
	return false


func _on_bar_rect(p: Vector2) -> bool:
	var phone:bool=main.touch!=null and main.touch.active
	var edge:Vector2=plans.panel.position if phone else plans.panel.end
	if plans.panel.expand(edge+Vector2(0,(-144 if phone else 144)*_bar_k())).has_point(p): return true
	for c in _cells:
		if (c[0] as Rect2).has_point(p):
			return true
	return false


## a phone: tap the ground to aim (touch.gd), the buttons do the rest
func touch_aim(screen: Vector2) -> void:
	if _on_bar(screen):
		return
	var wp: Vector2 = main.get_viewport().get_canvas_transform().affine_inverse() * screen
	ghost = cell_at(wp)
	_touch_ghost = true
	_refresh()


func touch_do(what: String) -> void:
	if not _touch_ghost:
		_aim_ghost()
	match what:
		"place":
			if not plans.commit(self):
				main._say("Cannot build there: " + why)
		"remove":
			remove_at(ghost)
		"flip":
			flip = not flip
		"group":
			group(1)
		"next":
			pick(1)
		"prev":
			pick(-1)
		"done":
			toggle(false)
	_refresh()


# ------------------------------------------------------------------------------------------------ wood and stone
## from main._on_piece: every tree and rock near the camera can be struck for its timber or stone
func note_res(node: Node2D, id: int, p: Dictionary) -> void:
	if id < 0 or node.has_meta("built") or bool(p.get("cover", false)):
		return
	var nm := str(p.get("name", ""))
	var pre := nm.substr(0, 2)
	if not RES.has(pre):
		return
	_res[id] = [node, pre, int(RES[pre][1]), -9.0]


## from combat.hit_arc: a blow of the hero's
func on_blow(origin: Vector2, dir: Vector2, reach: float, arc_deg: float, opts: Dictionary) -> void:
	if opts.get("ally", false) or opts.get("skill", false) or main.indoors():
		return
	var now: float = main._now()
	for id in _res.keys():
		var r: Array = _res[id]
		var n = r[0]
		if not is_instance_valid(n):
			_res.erase(id)
			continue
		var at: Vector2 = (n as Node2D).global_position + Vector2(0, -18)
		var to := at - origin
		var d := to.length()
		if d > reach + 22.0:
			continue
		if arc_deg < 359.0 and d > 22.0 and absf(rad_to_deg(dir.angle_to(to))) > arc_deg * 0.5 + 20.0:
			continue
		if now - float(r[3]) < 0.28:
			continue
		r[3] = now
		_strike(id, r, at)


func _strike(id: int, r: Array, at: Vector2) -> void:
	var c = main.combat
	var spec: Array = RES[r[1]]
	var nm := str(main.world.piece_of(id).get("name", ""))
	var per: int = spec[2]
	r[2] = int(r[2]) - 1
	var last: bool = int(r[2]) <= 0
	var gain: int = per + (int(spec[3]) if last else 0)
	var gold := 0
	if spec[0] == "wood":
		wood += gain
	else:
		stone += gain
		if nm.begins_with("r_ore"):
			gold = randi_range(4, 10) * (2 if last else 1)
			main.play.add_gold(gold)
		elif nm.begins_with("r_crystal"):
			c.ember = minf(100.0, c.ember + 6.0)
	var col := Color(0.62, 0.45, 0.26) if spec[0] == "wood" else Color(0.62, 0.6, 0.62)
	c.burst(at, col, 8 if not last else 22, 26.0 if not last else 46.0, true)
	c.trauma = minf(1.0, c.trauma + 0.06)
	var t := "+%d %s" % [gain, spec[0]]
	if gold > 0:
		t += "  +%d gold" % gold
	c.number(at + Vector2(0, -40), t, Color(0.88, 0.76, 0.52) if spec[0] == "wood" else Color(0.82, 0.84, 0.9), last)
	var n: Node2D = r[0]
	var spr: Node2D = n
	for ch in n.get_children():
		if ch is Sprite2D:
			spr = ch
	var x0 := spr.position.x
	var tw := create_tween()
	tw.tween_property(spr, "position:x", x0 + 4.0, 0.04)
	tw.tween_property(spr, "position:x", x0 - 3.0, 0.05)
	tw.tween_property(spr, "position:x", x0, 0.05)
	if last:
		_res.erase(id)
		var p := n.global_position
		cut[id] = [base.clock + REGROW, p.x, p.y]
		var fade := create_tween()
		fade.tween_property(n, "modulate:a", 0.0, 0.25)
		fade.tween_callback(func(): main.world.remove_piece(id))
		main._say("Felled: +%d wood." % gain if spec[0] == "wood" else "Broken: +%d stone." % gain)
		_save_soon()


# ------------------------------------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	if main == null or not main._ready_done:
		return
	_regrow_t -= delta
	if _regrow_t <= 0.0:
		_regrow_t = 5.0
		var hp: Vector2 = main.hero.global_position
		for id in cut.keys():
			var cdat: Array = cut[id]
			if base.clock >= float(cdat[0]) and hp.distance_to(Vector2(float(cdat[1]), float(cdat[2]))) > 24.0 * main.T:
				var cell:=cell_at(Vector2(float(cdat[1]),float(cdat[2])))
				if _grid.floor.has(cell) or _grid.thing.has(cell) or _grid.roof.has(cell): continue
				main.world.restore_piece(int(id))
				cut.erase(id)
	if _save_t > 0.0:
		_save_t -= delta
		if _save_t <= 0.0:
			_save_now()
	if not _chop.is_empty():
		_chop[2] = float(_chop[2]) - delta
		if float(_chop[2]) <= 0.0:
			if int(_chop[1]) <= 0 or not _res.has(_chop[0]):
				_chop = []
			else:
				var tp: Vector2 = (_res[_chop[0]][0] as Node2D).global_position + Vector2(0, -18)
				main.hero.want_attack((tp - main.hero.global_position - Vector2(0, -24)).normalized())
				_chop[1] = int(_chop[1]) - 1
				_chop[2] = 0.45
	if items.is_empty() and not active:
		return
	# the roof you stand under fades; the walls you are behind turn see-through
	var hc := cell_at(main.hero.global_position + Vector2(0, -4))
	var g = -1
	if not main.indoors():
		g = _roof_group.get(hc, -1)        # Claude, 2026-12-07: only under it, not standing at the door outside
	if g != _faded:
		_faded = g
		_roof_layer.queue_redraw()
	var hp2: Vector2 = main.hero.global_position
	for n in _walls:
		if not is_instance_valid(n):
			continue
		var rel: Vector2 = hp2 - (n as Node2D).position
		var behind: bool = absf(rel.x) < main.T * 0.9 and rel.y < -2.0 and rel.y > -WALL_H - main.T * 0.8
		var a := 0.35 if behind else 1.0
		if absf((n as Node2D).modulate.a - a) > 0.01:
			(n as Node2D).modulate.a = move_toward((n as Node2D).modulate.a, a, delta * 4.0)
	if active:
		if main.indoors() or Vector2(cell_at(main.hero.global_position) - _home_cell()).length() > land_r() + 6.0:
			toggle(false)
			return
		var pad := Input.get_connected_joypads().size() > 0 and Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)).length() > 0.3
		var touch: bool = main.touch != null and main.touch.active
		if (pad or (touch and not _touch_ghost)) and main._now() - main._mouse_t > 1.0:
			_pad_t -= delta
			if _pad_t <= 0.0:
				_pad_t = 0.15
				_aim_ghost()
		_bar.queue_redraw()
	var night: float = main._sky()[1]
	if night > 0.05:
		for n in _walls:
			if is_instance_valid(n) and cat[(n as Cell).it["k"]]["kind"] == "window":
				n.queue_redraw()


func _save_soon() -> void:
	_save_t = 2.0


func _save_now() -> void:
	_save_t = -1.0
	if main.play != null and not main._film:
		main.play.save_game()


# ------------------------------------------------------------------------------------------------ saving
func save_state() -> Dictionary:
	var out: Array = []
	for it in items:
		out.append([it["k"], int(it["x"]), int(it["y"]), 1 if bool(it.get("f", false)) else 0, int(it.get("v", 0))])
	var cs := {}
	for id in cut:
		cs[str(id)] = cut[id]
	return {"items": out, "wood": wood, "stone": stone, "cut": cs}


func load_state(d: Dictionary) -> void:
	plans.cancel()
	plans.undo_stack.clear()
	plans.batching=true
	for it in items.duplicate():
		for n in it.get("n", []):
			if is_instance_valid(n):
				n.queue_free()
	items.clear()
	_walls.clear()
	for L in _grid:
		_grid[L].clear()
	wood = int(d.get("wood", 0))
	stone = int(d.get("stone", 0))
	cut.clear()
	var cs = d.get("cut", {})
	if cs is Dictionary:
		for id in cs:
			cut[int(id)] = cs[id]
	for a in d.get("items", []):
		if a is Array and a.size() >= 3 and cat.has(str(a[0])):
			var it := {"k": str(a[0]), "x": int(a[1]), "y": int(a[2]), "f": a.size() > 3 and int(a[3]) == 1, "v": int(a[4]) if a.size() > 4 else 0}
			_add_item(it)
	plans.batching=false
	_floor_layer.queue_redraw()
	_roof_groups()


## a save from before free building: the plots' buildings stand where they stood
func from_plots(plots: Array) -> void:
	for p in plots:
		if p is Array and p.size() >= 3 and str(p[2]) != "" and cat.has("b_" + str(p[2])):
			var c := cell_at(Vector2(float(p[0]), float(p[1])) - Vector2(0, 4))
			_add_item({"k": "b_" + str(p[2]), "x": c.x, "y": c.y, "f": false, "v": 0})


## for the film: the nearest tree to the land's middle; the hero strikes it three times (-> where to stand)
func film_chop() -> Vector2:
	var best := -1
	var bd := 1e18
	for id in _res:
		var r: Array = _res[id]
		if r[1] == "t_" and is_instance_valid(r[0]):
			var d: float = (r[0] as Node2D).global_position.distance_squared_to(base.centre)
			if d < bd:
				bd = d
				best = id
	if best < 0:
		return main.hero.global_position
	_chop = [best, 3, 0.4]
	return (_res[best][0] as Node2D).global_position + Vector2(-44, 12)


## for the film: a small house built on the land, with its garden, and the land's buildings round it
func film_build() -> void:
	if not items.is_empty():
		return
	var h := _home_cell() + Vector2i(-6, -3)
	var lvl: int = main.world.level_at(base.centre)
	# find a clear patch near the middle for a 9 x 7 house
	var best := h
	for r in range(0, 9):
		var found := false
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var o := h + Vector2i(dx, dy)
				var ok := true
				for yy in range(o.y - 1, o.y + 8):
					for xx in range(o.x - 1, o.x + 10):
						if _ground_ok(Vector2i(xx, yy), lvl) != "" or not on_land(Vector2i(xx, yy)):
							ok = false
							break
					if not ok:
						break
				if ok:
					best = o
					found = true
					break
			if found:
				break
		if found:
			break
	var x0 := best.x
	var y0 := best.y
	var x1 := x0 + 8
	var y1 := y0 + 6
	for yy in range(y0, y1 + 1):
		for xx in range(x0, x1 + 1):
			place("floor_planks", Vector2i(xx, yy), true, true)
	for xx in range(x0, x1 + 1):
		place("wall_timber", Vector2i(xx, y0), true, true)
		var k := "wall_timber"
		if xx == x0 + 4:
			k = "door_timber"
		elif xx == x0 + 2 or xx == x1 - 2:
			k = "window_timber"
		place(k, Vector2i(xx, y1), true, true)
	for yy in range(y0 + 1, y1):
		place("wall_timber", Vector2i(x0, yy), true, true)
		place("wall_timber", Vector2i(x1, yy), true, true)
	for k in [["i_bed", Vector2i(x0 + 2, y0 + 2)], ["i_hearth", Vector2i(x0 + 5, y0 + 1)], ["i_chest", Vector2i(x1 - 1, y0 + 1)],
			["i_table", Vector2i(x0 + 5, y0 + 3)], ["i_chair", Vector2i(x0 + 4, y0 + 4)], ["i_rug", Vector2i(x0 + 5, y0 + 5)],
			["i_candles", Vector2i(x1 - 1, y0 + 4)], ["i_plant", Vector2i(x0 + 1, y1 - 1)]]:
		if cat.has(k[0]):
			place(k[0], k[1], true, true)
	for yy in range(y0 - 1, y1 + 1):
		for xx in range(x0, x1 + 1):
			place("roof_thatch", Vector2i(xx, yy), true, true)
	for xx in range(x0 - 2, x1 + 3):
		if xx != x0 + 4:
			place("fence_wood", Vector2i(xx, y1 + 4), true, true)
	place("gate_wood", Vector2i(x0 + 4, y1 + 4), true, true)
	for k in [["k_p_lamp", Vector2i(x0 + 2, y1 + 2)], ["k_p_garden", Vector2i(x1 + 3, y1 + 1)], ["k_p_woodpile", Vector2i(x0 - 2, y1)],
			["k_b_flowers", Vector2i(x0 + 6, y1 + 2)], ["k_t_oak", Vector2i(x1 + 4, y0 + 1)]]:
		if cat.has(k[0]):
			place(k[0], k[1], true, true)
	var spots := [Vector2i(x1 + 8, y0 + 4), Vector2i(x0 - 8, y0 + 4), Vector2i(x1 + 8, y1 + 9), Vector2i(x0 - 8, y1 + 9),
		Vector2i(x0 + 4, y1 + 11), Vector2i(x1 + 14, y0 + 6), Vector2i(x0 - 14, y0 + 6), Vector2i(x1 + 14, y1 + 10), Vector2i(x0 - 14, y1 + 10)]
	var si := 0
	for k in FN_ORDER:
		if k == "cabin" or not cat.has("b_" + k):
			continue
		while si < spots.size():
			var c: Vector2i = spots[si]
			si += 1
			var w := check_place("b_" + k, c)
			if w == "" or w.begins_with("needs"):
				place("b_" + k, c, true, true)
				break
	_save_t = -1.0


## Claude, 2026-12-07: your land grows as you are raised (a Knight gets 2 tiles more all round ... a Monarch 12)
func land_r() -> float:
	if main != null and main.society != null:
		return LAND_R + main.society.land_bonus()
	return LAND_R


## Claude, 2026-12-07: the land's edge moved: draw it again
func land_changed() -> void:
	if _ghost_layer != null:
		_ghost_layer.queue_redraw()
