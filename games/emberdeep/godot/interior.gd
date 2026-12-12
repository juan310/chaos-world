extends Node2D
## Claude, 2026-12-06: the inside of a building. Its floor plan comes from the building's own outline
## (world/interiors.py -> assets/buildings.json): as wide as the building, deeper where the building stands taller, round
## in round towers, and the door where the door is outside (mirrored when the building is). The room is furnished by what
## the building is for (a tavern's bar and keeper, a smithy's forge and anvil, a chapel's altar and pews ...) from the
## pictures SightForge drew (assets/interior.png), lit by its hearth, candles and windows, and every room has a use:
## rest, warmth, a blessing, a honed blade, rumours that mark the map, a lookout over the land.

const T := 32.0
const FACE := 3                      # the back wall's face, in tiles (furniture stands against it)
## prop -> [tiles wide, tiles deep, collides]
const FOOT := {"i_bed": [2, 2, true], "i_table": [2, 1, true], "i_roundtable": [2, 1, true], "i_chair": [1, 1, true],
	"i_stool": [1, 1, false], "i_bench": [3, 1, true], "i_hearth": [3, 1, true], "i_shelf": [2, 1, true], "i_bookcase": [2, 1, true],
	"i_cupboard": [2, 1, true], "i_chest": [1, 1, true], "i_barrel": [1, 1, true], "i_crates": [1, 1, true], "i_sacks": [2, 1, true],
	"i_rug": [3, 2, false], "i_candles": [1, 1, true], "i_plant": [1, 1, true], "i_bar": [5, 1, true], "i_kegs": [2, 1, true],
	"i_forge": [3, 1, true], "i_anvil": [1, 1, true], "i_rack": [2, 1, true], "i_grindstone": [1, 1, true], "i_altar": [3, 1, true],
	"i_pew": [3, 1, true], "i_banner": [1, 1, true], "i_throne": [2, 1, true], "i_longtable": [5, 1, true], "i_armor": [1, 1, true],
	"i_maptable": [2, 1, true], "i_stairs": [2, 2, true], "i_telescope": [1, 1, true], "i_millstone": [2, 2, true],
	"i_cauldron": [2, 1, true], "i_herbs": [2, 1, true], "i_nets": [2, 1, true],
	# Claude, 2026-12-10: Solmere's rooms (assets/city.png)
	"i_bunk": [2, 2, true], "i_desk": [3, 1, true], "i_trophy": [1, 1, true], "i_bath": [2, 2, true], "i_finebed": [2, 2, true],
	"i_stage": [4, 1, true], "i_petbed": [1, 1, false], "i_counter": [3, 1, true], "c_board": [2, 1, true], "c_cage": [2, 1, true],
	"i_divider": [1, 2, true]}
## what each room holds, in order (what does not fit is left out, so a small cottage is plainer than a big one):
## [picture, where, use, light]
const RECIPE := {
	"house": [["i_hearth", "back", "warm", "hearth"], ["i_bed", "corner", "rest", ""], ["i_cupboard", "back", "", ""],
		["i_rug", "rug", "", ""], ["i_table", "center", "", ""], ["i_chair", "around", "", ""], ["i_chair", "around", "", ""],
		["i_chest", "side", "chest", ""], ["i_shelf", "back", "", ""], ["i_barrel", "corner", "", ""], ["i_candles", "side", "", "candle"],
		["i_plant", "corner", "", ""], ["k_villager", "free", "talk", ""]],
	"stonehouse": [["i_hearth", "back", "warm", "hearth"], ["i_bed", "corner", "rest", ""], ["i_bookcase", "back", "", ""],
		["i_rug", "rug", "", ""], ["i_table", "center", "", ""], ["i_chair", "around", "", ""], ["i_chest", "side", "chest", ""],
		["i_crates", "corner", "", ""], ["i_candles", "side", "", "candle"], ["k_villager", "free", "talk", ""]],
	"tavern": [["i_bar", "bar", "inn", "candle"], ["i_kegs", "back", "", ""], ["i_hearth", "back", "warm", "hearth"],
		["i_shelf", "back", "", ""], ["i_rug", "rug", "", ""], ["i_roundtable", "center", "", "candle"], ["i_stool", "around", "", ""],
		["i_stool", "around", "", ""], ["i_roundtable", "center", "", ""], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""],
		["i_roundtable", "center", "", ""], ["i_stool", "around", "", ""], ["i_bench", "side", "", ""], ["i_barrel", "corner", "", ""],
		["i_barrel", "corner", "", ""], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"]],
	"smithy": [["i_forge", "back", "", "forge"], ["i_rack", "back", "", ""], ["i_anvil", "center", "sharpen", ""],
		["i_grindstone", "side", "", ""], ["i_barrel", "corner", "", ""], ["i_crates", "corner", "", ""], ["i_armor", "side", "", ""]],
	"chapel": [["i_altar", "altar", "bless", "altar"], ["i_banner", "back", "", ""], ["i_banner", "back", "", ""],
		["i_pew", "pews", "", ""], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_plant", "corner", "", ""]],
	"keep": [["i_throne", "throne", "lord", ""], ["i_banner", "back", "", ""], ["i_banner", "back", "", ""], ["i_hearth", "back", "warm", "hearth"],
		["i_rug", "rug", "", ""], ["i_longtable", "center", "", "candle"], ["i_maptable", "center", "lookout", "candle"],
		["i_armor", "side", "", ""], ["i_armor", "side", "", ""], ["i_chest", "corner", "chest", ""], ["i_candles", "side", "", "candle"],
		["i_candles", "side", "", "candle"], ["i_bookcase", "back", "", ""]],
	"tower": [["i_stairs", "corner", "lookout", ""], ["i_rack", "back", "", ""], ["i_maptable", "center", "", "candle"],
		["i_barrel", "corner", "", ""], ["i_crates", "corner", "", ""], ["i_armor", "side", "", ""], ["i_candles", "side", "", "candle"]],
	"lighthouse": [["i_stairs", "corner", "lookout", ""], ["i_nets", "side", "", ""], ["i_telescope", "side", "", ""],
		["i_barrel", "corner", "", ""], ["i_crates", "corner", "", ""], ["i_candles", "side", "", "candle"]],
	"windmill": [["i_millstone", "center", "bread", ""], ["i_sacks", "side", "", ""], ["i_sacks", "side", "", ""],
		["i_barrel", "corner", "", ""], ["i_crates", "corner", "", ""], ["i_candles", "side", "", "candle"]],
	## Claude, 2026-12-07: a shop on the street (its counter opens the town's market) and a barn
	"shop": [["i_bar", "bar", "trade", "candle"], ["i_shelf", "back", "", ""], ["i_shelf", "back", "", ""], ["i_rug", "rug", "", ""],
		["i_crates", "corner", "", ""], ["i_barrel", "corner", "", ""], ["i_sacks", "side", "", ""], ["i_chest", "corner", "chest", ""],
		["i_candles", "side", "", "candle"], ["i_plant", "corner", "", ""]],
	"barn": [["i_sacks", "side", "", ""], ["i_sacks", "side", "", ""], ["i_crates", "corner", "", ""], ["i_barrel", "corner", "", ""],
		["i_barrel", "corner", "", ""], ["i_chest", "corner", "chest", ""], ["i_candles", "side", "", "candle"], ["k_villager", "free", "talk", ""]],
	"stilt": [["i_cauldron", "center", "brew", "fire"], ["i_herbs", "back", "", ""], ["i_bed", "corner", "rest", ""],
		["i_shelf", "back", "", ""], ["i_nets", "side", "", ""], ["i_barrel", "corner", "", ""], ["i_candles", "side", "", "candle"]],
}
const KEEPER := {"tavern": "k_innkeeper", "smithy": "k_smith", "chapel": "k_priest", "keep": "k_steward", "shop": "k_villager"}
const LIGHTS := {"hearth": [190.0, Color(1.0, 0.6, 0.28), 1.0, 0.16], "candle": [110.0, Color(1.0, 0.78, 0.45), 0.75, 0.1],
	"forge": [230.0, Color(1.0, 0.45, 0.16), 1.1, 0.22], "altar": [150.0, Color(1.0, 0.88, 0.6), 0.9, 0.05],
	"fire": [130.0, Color(0.7, 1.0, 0.45), 0.8, 0.18]}
# Claude, 2026-12-07: the keepers open their shops (play.gd)
const LABEL := {"rest": "Rest", "warm": "Warm yourself", "chest": "Open the chest", "inn": "Talk to the innkeeper",
	"sharpen": "Talk to the smith", "bless": "Talk to the priest", "lookout": "Look out over the land", "bread": "Share the miller's bread", "brew": "Drink the brew",
	"talk": "Talk", "trade": "Trade with the shopkeeper", "lord": "Speak with the lord"}

var info: Dictionary
var flip := false
var kind := ""
var title := ""
var atlas: Texture2D
var rects: Dictionary
var shader_code := ""
var seed_n := 0
var W := 0
var D := 0                            # floor rows (row D-1 is the front, by the door)
var door_col := 0
var hearths:Array=[]
var fire_on:=true

func fireplace(on:bool,frame:int):
	fire_on=on
	for spr in hearths:
		preload("res://lamplight_art.gd").dress(spr,"fireplace",frame if on else -1)

var lights: Array = []               # [pos, radius, colour, strength, flicker]
var uses: Array = []                 # [stand pos, use, label, node]
var actors: Node2D                   # y-sorted: furniture, keepers, the party
var top := 0                         # first drawn row (the back wall's face starts FACE rows above the deepest floor)
var _floor := []                     # [c][r]
var _used := []
var _rng := RandomNumberGenerator.new()
var _back: Node2D
var _dark: Sprite2D
var _dmat: ShaderMaterial
var _windows: Array = []             # [face rect]
var _last_table := Rect2i()
var _bodies: StaticBody2D
# Claude, 2026-12-10: Solmere's rooms (solmere.gd): their own list of furniture, a second sheet of pictures, the named
# people who keep them, a warm bright light, and upper floors with no street door (one comes and goes by the stairs)
var recipe: Array = []
var atlas2: Texture2D
var rects2: Dictionary = {}
var atlas3: Texture2D                  # Claude, 2026-12-10: a third sheet (Lumenhollow's)
var rects3: Dictionary = {}
var keepers := {}                    # npc -> [texture, region]
var labels := {}                     # use -> what the hint says
var bright := 0.0
var no_door := false


func setup() -> void:
	_rng.seed = seed_n
	kind = str(info["room"])
	var cols: Array = info["cols"]
	W = cols.size()
	D = 0
	for c in cols:
		D = maxi(D, int(c[1]))
	door_col = int(info["door_col"])
	if flip:
		cols = cols.duplicate()
		cols.reverse()
		door_col = W - 1 - door_col
	_floor = []
	_used = []
	for c in W:
		var col := []
		var u := []
		for r in D:
			col.append(r >= D - int(cols[c][1]) and r < D - int(cols[c][0]))
			u.append(false)
		_floor.append(col)
		_used.append(u)
	_back = Node2D.new()
	_back.z_index = -2
	_back.draw.connect(_draw_back)
	add_child(_back)
	actors = Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)
	_bodies = StaticBody2D.new()
	_bodies.collision_layer = 1
	_bodies.collision_mask = 0
	add_child(_bodies)
	_walls()
	_reserve_path()
	_windows_plan()
	_furnish()
	_make_dark()


func is_floor(c: int, r: int) -> bool:
	return c >= 0 and r >= 0 and c < W and r < D and _floor[c][r]


func top_row(c: int) -> int:
	for r in D:
		if _floor[c][r]:
			return r
	return -1


## where the party stands when it comes in, and the line it walks out over
func entry() -> Vector2:
	return Vector2((door_col + 0.5) * T, (D - 0.5) * T - 6.0)


## Claude, 2026-12-10: where one stands coming up or down a stair: by the thing with that use (else by the door)
func entry_at(use: String) -> Vector2:
	for u in uses:
		if u[1] == use:
			return u[0] + Vector2(0, 6.0)
	for u in uses:
		if str(u[1]).begins_with("stairs:"):
			return u[0] + Vector2(0, 6.0)
	return entry()


## a picture by name, from the rooms' sheet or the second one: [texture, region] ([] when there is none)
func _pic(name: String) -> Array:
	if rects.has(name):
		var r: Array = rects[name]
		return [atlas, Rect2(r[0], r[1], r[2], r[3])]
	if rects2.has(name) and atlas2 != null:
		var r2: Array = rects2[name]
		return [atlas2, Rect2(r2[0], r2[1], r2[2], r2[3])]
	if rects3.has(name) and atlas3 != null:
		var r3: Array = rects3[name]
		return [atlas3, Rect2(r3[0], r3[1], r3[2], r3[3])]
	return []


func door_out() -> Rect2:
	return Rect2((door_col) * T + 4.0, D * T - 2.0, T - 8.0, T)


func centre() -> Vector2:
	return Vector2(W * T * 0.5, (D - 1) * T * 0.5)


# ------------------------------------------------------------------------------------------------ walls
func _walls() -> void:
	# a wall body on every tile beside the floor that is not floor, but the doorway stays open
	for c in range(-1, W + 1):
		for r in range(-1, D + 1):
			if is_floor(c, r):
				continue
			if c == door_col and r == D and not no_door:
				continue
			var near := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				if is_floor(c + d.x, r + d.y):
					near = true
			if near:
				_box(Rect2(c * T, r * T, T, T))
	# the doorway's sides and a stop just past it (leaving is by the door line, never by walking off)
	_box(Rect2(door_col * T, (D + 1) * T, T, T))


func _box(r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	_bodies.add_child(cs)


func _reserve_path() -> void:
	# the way in stays clear: the door's column up to the middle of the room, and the tiles either side of the door
	var mid := int(D * 0.4)
	for r in range(mid, D):
		_mark(door_col, r)
	for dc in [-1, 1]:
		_mark(door_col + dc, D - 1)


func _mark(c: int, r: int) -> void:
	if c >= 0 and r >= 0 and c < W and r < D:
		_used[c][r] = true


func _free(c: int, r: int, w: int, h: int) -> bool:
	for i in w:
		for j in h:
			if not is_floor(c + i, r + j) or _used[c + i][r + j]:
				return false
	return true


func _take(c: int, r: int, w: int, h: int) -> void:
	for i in w:
		for j in h:
			_mark(c + i, r + j)


# ------------------------------------------------------------------------------------------------ windows
func _windows_plan() -> void:
	var c := 1
	while c < W - 1:
		var r := top_row(c)
		if r >= 0 and top_row(c - 1) == r and top_row(c + 1) == r and _rng.randf() < 0.8:
			_windows.append(Rect2(c * T + 8.0, (r - FACE) * T + 18.0, 16.0, 26.0))
			c += 4
		else:
			c += 1


# ------------------------------------------------------------------------------------------------ furniture
func _furnish() -> void:
	var list: Array = recipe if not recipe.is_empty() else RECIPE.get(kind, [])
	for item in list:
		var name: String = item[0]
		var where: String = item[1]
		if name.begins_with("k:"):                   # Claude, 2026-12-10: a named keeper, by the station with that use
			var kp: Array = keepers.get(name.substr(2), [])
			if not kp.is_empty():
				_place_keeper("", "", kp[0], kp[1], where)
			continue
		if name == "gap":                            # Claude, 2026-12-10: floor kept clear in a "row"
			var gs := _find("row", 1, 2)
			if gs.x >= 0:
				_take(gs.x, gs.y, 1, 1)
			continue
		if _pic(name).is_empty():
			continue
		if name.begins_with("k_"):
			_place_keeper(name, item[2])
			continue
		if where == "pews":
			_pews(name)
			continue
		var fo: Array = FOOT.get(name, [1, 1, true])
		var spot := _find(where, int(fo[0]), int(fo[1]))
		if spot.x < 0:
			continue
		_put(name, spot, int(fo[0]), int(fo[1]), bool(fo[2]), where, item[2], item[3])
	if KEEPER.has(kind):
		_place_keeper(KEEPER[kind], "")


## a free block for a piece of furniture: against the back wall, in a corner, along a side, in the middle ...
func _find(where: String, w: int, h: int) -> Vector2i:
	var cands: Array = []
	match where:
		"back", "bar", "altar", "throne":
			for c in W - w + 1:
				var r := top_row(c)
				if r < 0:
					continue
				var flat := true
				for i in w:
					if top_row(c + i) != r:
						flat = false
				if where == "bar":
					r += 1                               # the bar stands one step out; the keeper works behind it
				if flat and _free(c, r, w, h):
					var mid := absf(c + w * 0.5 - W * 0.5)
					cands.append([mid if where != "back" else _rng.randf() * W, Vector2i(c, r)])
		"row":                                       # Claude, 2026-12-10: along the back wall from the left, in the order given
			for c in W - w + 1:
				var r2 := top_row(c)
				if r2 >= 0 and _free(c, r2, w, h):
					return Vector2i(c, r2)
			return Vector2i(-1, -1)
		"corner":
			# the ends of the room, the back first
			for c in range(0, W - w + 1):
				for r in D - h + 1:
					if not _free(c, r, w, h):
						continue
					var at_side := not is_floor(c - 1, r) or not is_floor(c + w, r)
					var at_back := not is_floor(c, r - 1)
					if at_side and at_back:
						cands.append([r * 0.2 + _rng.randf() * 0.5, Vector2i(c, r)])
			if cands.is_empty():
				return _find("side", w, h)
		"side":
			for c in W - w + 1:
				for r in D - h + 1:
					if not _free(c, r, w, h):
						continue
					if not is_floor(c - 1, r) or not is_floor(c + w, r):
						if r > top_row(c):
							cands.append([_rng.randf(), Vector2i(c, r)])
		"center", "rug":
			var ctr := Vector2(W * 0.5, (top_row(door_col) + D) * 0.5)
			for c in range(1, W - w):
				for r in range(1, D - h):
					if where == "rug":
						var ok := true
						for i in w:
							for j in h:
								if not is_floor(c + i, r + j):
									ok = false
						if ok and r > top_row(c):
							cands.append([Vector2(c + w * 0.5, r + h * 0.5).distance_to(ctr), Vector2i(c, r)])
						continue
					if not _free(c, r, w, h):
						continue
					# not against a wall: there is floor all round it
					var open := true
					for i in range(-1, w + 1):
						if not is_floor(c + i, r - 1) or not is_floor(c + i, r + h):
							open = false
					if not is_floor(c - 1, r) or not is_floor(c + w, r):
						open = false
					if open:
						cands.append([Vector2(c + w * 0.5, r + h * 0.5).distance_to(ctr) + _rng.randf() * 2.0, Vector2i(c, r)])
		"around":
			var t := _last_table
			if t.size.x > 0:
				for p in [Vector2i(t.position.x - 1, t.position.y), Vector2i(t.end.x, t.position.y),
						Vector2i(t.position.x, t.end.y), Vector2i(t.position.x, t.position.y - 1)]:
					if _free(p.x, p.y, w, h):
						cands.append([cands.size(), p])
	if cands.is_empty():
		return Vector2i(-1, -1)
	cands.sort_custom(func(a, b): return a[0] < b[0])
	return cands[0][1]


func _put(name: String, spot: Vector2i, w: int, h: int, solid: bool, where: String, use: String, light: String) -> void:
	if where != "rug":
		_take(spot.x, spot.y, w, h)
	if name.ends_with("table") or name == "i_roundtable":
		_last_table = Rect2i(spot, Vector2i(w, h))
	var pc := _pic(name)
	var rg: Rect2 = pc[1]
	var r: Array = [rg.position.x, rg.position.y, rg.size.x, rg.size.y]
	var spr := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = pc[0]
	at.region = rg
	spr.texture = at
	spr.centered = false
	var feet := Vector2((spot.x + w * 0.5) * T, (spot.y + h) * T - 3.0)
	if where in ["back", "altar", "throne"] or (where == "row" and name != "i_divider"):
		feet.y = (spot.y + 1) * T - 4.0
	spr.offset = Vector2(-float(r[2]) * 0.5, -float(r[3]))
	if name=="i_hearth":
		hearths.append(spr)
		preload("res://lamplight_art.gd").dress(spr,"fireplace",0)
	spr.flip_h = flip and name in ["i_hearth", "i_bed", "i_forge", "i_stairs", "i_shelf"]
	if where == "rug":
		spr.position = feet - Vector2(0, h * T * 0.5 - float(r[3]) * 0.5)
		spr.z_index = -1                                     # under everything
		add_child(spr)
		return
	spr.position = feet
	actors.add_child(spr)
	if solid:
		var bw := maxf(10.0, minf(w * T - 6.0, float(r[2]) * 0.86))
		var bh := maxf(10.0, h * T - 10.0)
		_box(Rect2(feet.x - bw * 0.5, feet.y - bh, bw, bh))
	if light != "" and LIGHTS.has(light):
		var L: Array = LIGHTS[light]
		var lp := feet - Vector2(0, float(r[3]) * (0.45 if light == "hearth" or light == "forge" else 0.8))
		lights.append([lp, L[0], L[1], L[2], L[3],light])
	if use != "":
		uses.append([feet + Vector2(0, 20.0), use, labels.get(use, LABEL.get(use, use)), spr])


func _pews(name: String) -> void:
	# rows of pews either side of an aisle that runs from the door to the altar
	var fo: Array = FOOT[name]
	var w := int(fo[0])
	var r := top_row(door_col) + 2
	while r < D - 2:
		for side in [-1, 1]:
			var c := door_col - w - 1 if side < 0 else door_col + 2
			if _free(c, r, w, 1):
				_put(name, Vector2i(c, r), w, 1, true, "center", "", "")
		r += 2


func _place_keeper(name: String, use: String, tex: Texture2D = null, region := Rect2(), station := "") -> void:
	# the keeper stands by their work: behind the bar, at the anvil, beside the altar or the throne, else anywhere free
	var spot := Vector2i(-1, -1)
	var found := false
	for u in uses:
		if (station == "" and u[1] in ["inn", "sharpen", "bless", "trade", "lord", "sol:bread"]) or (station != "" and u[1] == station):
			var n: Node2D = u[3]
			var t := Vector2i(int(n.position.x / T), int(n.position.y / T))   # the tile the station stands on
			for d in [Vector2i(0, -1), Vector2i(-2, 0), Vector2i(2, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-2, 1),
					Vector2i(2, 1), Vector2i(-1, 1), Vector2i(1, 1)]:
				if is_floor(t.x + d.x, t.y + d.y) and not _used[t.x + d.x][t.y + d.y]:
					spot = t + d
					break
			if spot.x >= 0:
				found = true
				if use == "" and station == "":
					use = u[1]
				break
	if spot.x < 0:
		var s := _find("center", 1, 1)
		if s.x < 0:
			s = _find("side", 1, 1)
		spot = s
	if spot.x < 0:
		return
	if station != "" and not found:                  # no room by their work: they stand apart, and one talks to them there
		use = station
	_take(spot.x, spot.y, 1, 1)
	var spr := Sprite2D.new()
	var at := AtlasTexture.new()
	if tex != null:
		at.atlas = tex
		at.region = region
	else:
		var pc := _pic(name)
		at.atlas = pc[0]
		at.region = pc[1]
	var r: Array = [0, 0, at.region.size.x, at.region.size.y]
	spr.texture = at
	spr.centered = false
	spr.offset = Vector2(-float(r[2]) * 0.5, -float(r[3]))
	spr.position = Vector2((spot.x + 0.5) * T, (spot.y + 1) * T - 4.0)
	spr.set_meta("keeper", true)
	actors.add_child(spr)
	_box(Rect2(spr.position.x - 8.0, spr.position.y - 10.0, 16.0, 10.0))
	if use != "":
		uses.append([spr.position + Vector2(0, 22.0), use, labels.get(use, LABEL.get(use, use)), spr])


## Claude, 2026-12-07: someone else in the room (society.gd): a local at the inn, a guild's agent, a companion waiting
## on their terms. Either a picture from the room's own sheet (name) or any texture and region (a companion).
func add_guest(name: String, tex: Texture2D, region: Rect2, use: String, label: String, tint: Color, near := "") -> void:
	var s := Vector2i(-1, -1)
	if near != "":                               # Claude, 2026-12-07: royal guards and the king stand by the throne
		for u in uses:
			if u[1] == near and u[3] is Node2D:
				var n: Node2D = u[3]
				var t := Vector2i(int(n.position.x / T), int(n.position.y / T))
				for dd in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(-2, 1), Vector2i(2, 1), Vector2i(-3, 1), Vector2i(3, 1), Vector2i(-1, 2), Vector2i(1, 2)]:
					var c: Vector2i = t + dd
					if is_floor(c.x, c.y) and not _used[c.x][c.y]:
						s = c
						break
				break
	if s.x < 0:
		for where in ["around", "center", "side", "corner"]:
			s = _find(where, 1, 1)
			if s.x >= 0:
				break
	if s.x < 0:
		return
	_take(s.x, s.y, 1, 1)
	var at := AtlasTexture.new()
	if name != "":
		var pc := _pic(name)
		if pc.is_empty():
			return
		at.atlas = pc[0]
		at.region = pc[1]
	else:
		at.atlas = tex
		at.region = region
	var spr := Sprite2D.new()
	spr.texture = at
	spr.centered = false
	spr.offset = Vector2(-at.region.size.x * 0.5, -at.region.size.y)
	spr.position = Vector2((s.x + 0.5) * T, (s.y + 1) * T - 4.0)
	spr.flip_h = (s.x * 7 + s.y) % 2 == 0
	spr.self_modulate = tint
	spr.set_meta("keeper", true)
	actors.add_child(spr)
	_box(Rect2(spr.position.x - 8.0, spr.position.y - 10.0, 16.0, 10.0))
	if use != "":
		uses.append([spr.position + Vector2(0, 22.0), use, label, spr])


# ------------------------------------------------------------------------------------------------ drawing
func _tex_rect(name: String) -> Rect2:
	var r: Array = rects.get(name, [0, 0, 0, 0])
	return Rect2(r[0], r[1], r[2], r[3])


func _draw_back() -> void:
	var fp := _pic(str(info["floor"]))
	var wp := _pic(str(info["wall"]))
	var fr: Rect2 = fp[1] if not fp.is_empty() else Rect2()
	var wr: Rect2 = wp[1] if not wp.is_empty() else Rect2()
	var f_at: Texture2D = fp[0] if not fp.is_empty() else atlas
	var w_at: Texture2D = wp[0] if not wp.is_empty() else atlas
	var cap := Color(0.09, 0.07, 0.07).lerp(Color(0.34, 0.24, 0.17), bright)
	var rim := Color(0.24, 0.19, 0.16).lerp(Color(0.72, 0.56, 0.38), bright)
	# the dark all round
	_back.draw_rect(Rect2(-6 * T, -(FACE + 4) * T, (W + 12) * T, (D + FACE + 10) * T), Color(0.02, 0.02, 0.03))
	for c in W:
		var tr := top_row(c)
		if tr < 0:
			continue
		# the back wall's face above the floor
		if wr.size.x > 0:
			var sx := fmod(c * T, wr.size.x)
			_back.draw_texture_rect_region(w_at, Rect2(c * T, (tr - FACE) * T, T, FACE * T),
				Rect2(wr.position.x + sx, wr.position.y, T, minf(wr.size.y, FACE * T)))
		_back.draw_rect(Rect2(c * T, (tr - FACE) * T, T, 4.0), rim)
		_back.draw_rect(Rect2(c * T, tr * T - 5.0, T, 5.0), Color(0, 0, 0, 0.35))      # the wall's foot in shadow
		for r in D:
			if not _floor[c][r]:
				continue
			if fr.size.x > 0:
				var u := fmod(c * T, fr.size.x)
				var v := fmod(r * T, fr.size.y)
				_back.draw_texture_rect_region(f_at, Rect2(c * T, r * T, T, T), Rect2(fr.position.x + u, fr.position.y + v, T, T))
			else:
				_back.draw_rect(Rect2(c * T, r * T, T, T), Color(0.3, 0.22, 0.16))
	# windows on the back wall: daylight or night through them (the colour is set each frame)
	for w in _windows:
		_back.draw_rect(w.grow(3.0), Color(0.16, 0.11, 0.08))
		_back.draw_rect(w, _glass)
		_back.draw_rect(Rect2(w.position.x + w.size.x * 0.5 - 1.0, w.position.y, 2.0, w.size.y), Color(0.16, 0.11, 0.08))
		_back.draw_rect(Rect2(w.position.x, w.position.y + w.size.y * 0.45, w.size.x, 2.0), Color(0.16, 0.11, 0.08))
	# wall tops: the sides and the front seen from above, as dark caps with a lit rim
	for c in range(-1, W + 1):
		for r in range(-FACE - 1, D + 1):
			var here := is_floor(c, r) or _is_face(c, r)
			if here:
				continue
			var nb := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				if is_floor(c + d.x, r + d.y) or _is_face(c + d.x, r + d.y):
					nb = true
			if not nb:
				continue
			if c == door_col and r == D and not no_door:
				continue
			var rect := Rect2(c * T, r * T, T, T)
			if is_floor(c, r - 1):                          # the front wall: only its top shows, a thick dark band
				rect = Rect2(c * T, r * T, T, 16.0)
			_back.draw_rect(rect, cap)
			_back.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2.0)), rim)
	# the doorway: a threshold and the night or day outside
	if no_door:
		return
	var dw := Rect2(door_col * T + 3.0, D * T, T - 6.0, 18.0)
	_back.draw_rect(dw, _glass.darkened(0.35))
	_back.draw_rect(Rect2(door_col * T + 2.0, D * T - 6.0, T - 4.0, 8.0), Color(0.36, 0.24, 0.14))
	_back.draw_rect(Rect2(door_col * T, D * T, 3.0, 18.0), rim)
	_back.draw_rect(Rect2((door_col + 1) * T - 3.0, D * T, 3.0, 18.0), rim)


func _is_face(c: int, r: int) -> bool:
	if c < 0 or c >= W:
		return false
	var tr := top_row(c)
	return tr >= 0 and r < tr and r >= tr - FACE


# ------------------------------------------------------------------------------------------------ light
var _glass := Color(0.12, 0.14, 0.22)


func _make_dark() -> void:
	var sh := Shader.new()
	sh.code = shader_code
	_dmat = ShaderMaterial.new()
	_dmat.shader = sh
	var one := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	one.fill(Color.BLACK)
	var black := ImageTexture.create_from_image(one)
	_dmat.set_shader_parameter("gloam", black)
	_dmat.set_shader_parameter("glow", black)
	var size := Vector2(W + 12, D + FACE + 10)
	_dmat.set_shader_parameter("size_tiles", size)
	_dmat.set_shader_parameter("tile_px", T)
	var px := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	px.fill(Color.WHITE)
	_dark = Sprite2D.new()
	_dark.texture = ImageTexture.create_from_image(px)
	_dark.centered = false
	_dark.position = Vector2(-6 * T, -(FACE + 4) * T)
	_dark.scale = size * T
	_dark.material = _dmat
	_dark.z_index = 40
	add_child(_dark)


## each frame from the game: the sky outside (its colour and how dark it is) and the hero's lantern
func shade(sky_col: Color, night: float, lantern_at: Vector2, lantern: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var day := 1.0 - night
	_glass = Color(0.12, 0.14, 0.22).lerp(sky_col.lightened(0.25), day)
	_back.queue_redraw()
	var amb := Color(0.30, 0.27, 0.27).lerp(Color(0.52, 0.48, 0.45), day * 0.8)
	if bright > 0.0:                                 # Claude, 2026-12-10: Solmere's rooms are warm and well lit
		amb = amb.lerp(Color(0.78, 0.68, 0.56).lerp(Color(1.0, 0.95, 0.86), day), bright)
	_dmat.set_shader_parameter("ambient", Vector3(amb.r, amb.g, amb.b))
	_dmat.set_shader_parameter("night", 1.0)
	var pos := PackedColorArray()
	var cols := PackedColorArray()
	var o := _dark.position
	if lantern:
		pos.append(Color(lantern_at.x - o.x, lantern_at.y - 20.0 - o.y, 150.0, 0.7))
		cols.append(Color(1.0, 0.83, 0.56))
	for L in lights:
		if L.size()>5 and L[5]=="hearth" and not fire_on: continue
		var s: float = L[3]
		var fl: float = L[4]
		if fl > 0.0:
			s *= 1.0 - fl + fl * (0.5 + 0.5 * sin(now * 9.0 + L[0].x * 0.05)) + fl * 0.3 * sin(now * 23.0 + L[0].y)
		pos.append(Color(L[0].x - o.x, L[0].y - o.y, L[1], s))
		cols.append(L[2])
	for w in _windows:                                   # daylight falls through the windows onto the floor
		if day > 0.05:
			var p: Vector2 = w.position + Vector2(w.size.x * 0.5, FACE * T + 10.0)
			pos.append(Color(p.x - o.x, p.y - o.y, 120.0, 0.55 * day))
			cols.append(sky_col.lightened(0.2))
	if not no_door:
		var dp := Vector2((door_col + 0.5) * T, D * T)       # and through the open door
		pos.append(Color(dp.x - o.x, dp.y - o.y, 110.0, 0.35 + 0.35 * day))
		cols.append(sky_col.lightened(0.1) if day > 0.3 else Color(0.5, 0.55, 0.8))
	while pos.size() > 64:
		pos.remove_at(pos.size() - 1)
		cols.remove_at(cols.size() - 1)
	_dmat.set_shader_parameter("nlights", pos.size())
	_dmat.set_shader_parameter("lights", pos)
	_dmat.set_shader_parameter("lcols", cols)


## the use the hero stands at, if any: [stand pos, use, label, node]
func use_near(p: Vector2) -> Array:
	var best: Array = []
	var bd := 40.0
	for u in uses:
		var d: float = p.distance_to(u[0])
		if d < bd:
			bd = d
			best = u
	return best
