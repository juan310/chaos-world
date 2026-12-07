extends Node2D
## Claude, 2026-12-07: what lies under the world's 20 dungeon mouths and crypt doors.
## Each one is made from its own seed, so it is the same place every visit:
##   * an entrance hall at the bottom (walk back down through its opening to leave), the boss's hall at the top,
##     rooms between, joined by three-wide passages (and one loop, so it is not a straight line)
##   * stone floors and walls drawn from SightForge's room pictures; torches on the walls; furniture by what it is:
##     racks, barrels, crates and a throne in a dungeon; bookcases, candles, banners and an altar in a crypt
##   * monsters of the land above in each room, an elite somewhere, and a boss in the top hall with a name and a bar
##   * chests to find (walk into them); slaying the boss clears the dungeon and leaves a great chest
## The party walks on the room's own walls (physics); monsters ask is_blocked(), so they stay inside too.
## The things that move (party, monsters, chests, loot) live in `actors`, which sits back at the world's origin: their
## positions are world positions, as everywhere else the game's fighting code (critter.gd, combat.gd) is used.

const Critter = preload("res://critter.gd")
const BOSSES := {"dungeon": ["the Pit Lord", "the Hollow Chieftain", "the Rust King", "the Deep Warden", "the Mire Tyrant"],
	"crypt": ["the Bone Abbot", "the Grave Warden", "the Shroud Queen", "the Last Bellringer", "the Pale Prior"]}

var T := 32.0
var seed_n := 1
var place_name := ""
var kind := "dungeon"                 # or "crypt"
var region := 1
var level := 2
var cleared := false                  # its boss was slain before: no boss, no great chest
var opened := {}                      # chest index -> true (found on an earlier visit)
var atlas: Texture2D
var rects: Dictionary = {}
var shader_code := ""
var main
var sheet: Texture2D
var meta: Dictionary = {}

var W := 0
var H := 0
var grid := PackedByteArray()         # 1 = floor
var rooms: Array = []                 # Rect2i, [0] the entrance, [1] the boss's hall
var actors: Node2D
var lights: Array = []                # [pos, radius, colour, strength, flicker]
var foes: Array = []
var boss = null
var chests: Array = []                # [node, index, big, opened]
var door_col := 0
var kind_label := ""
var _floor: Node2D
var _bodies: StaticBody2D
var _dark: Sprite2D
var _dmat: ShaderMaterial
var _flames: Array = []
var _glow: Texture2D
var _add: CanvasItemMaterial
var _used := {}                       # cells taken by furniture
var _rng := RandomNumberGenerator.new()


func setup() -> void:
	_rng.seed = seed_n
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = _soft_dot(12)
	_gen()
	_floor = Node2D.new()
	_floor.z_index = -2
	_floor.draw.connect(_draw_floor)
	add_child(_floor)
	actors = Node2D.new()
	actors.y_sort_enabled = true
	actors.position = -position                       # world coordinates for all that moves (see above)
	add_child(actors)
	_bodies = StaticBody2D.new()
	_bodies.collision_layer = 1
	_bodies.collision_mask = 0
	add_child(_bodies)
	_walls()
	_torches()
	_furnish()
	_chests()
	_monsters()
	_make_dark()
	main.combat.killed.connect(_on_killed)


func _soft_dot(r: int) -> Texture2D:
	var n := r * 2 + 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - r, y - r).length() / (float(r) + 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------------------------------------ the plan
func is_floor(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H and grid[y * W + x] == 1


func _dig(x: int, y: int) -> void:
	if x >= 1 and y >= 1 and x < W - 1 and y < H - 1:
		grid[y * W + x] = 1


## for the monsters: a point (a world position) they may not step on
func is_blocked(p: Vector2) -> bool:
	var q := p - position
	return not is_floor(floori(q.x / T), floori(q.y / T))


func _gen() -> void:
	W = 70 if kind == "dungeon" else 58
	H = 54 if kind == "dungeon" else 44
	grid.resize(W * H)
	grid.fill(0)
	rooms.clear()
	var ew := 9
	var eh := 7
	rooms.append(Rect2i(W / 2 - ew / 2, H - eh - 5, ew, eh))
	var bw := 15
	var bh := 11
	rooms.append(Rect2i(clampi(W / 2 - bw / 2 + _rng.randi_range(-14, 14), 3, W - bw - 3), 3, bw, bh))
	var want := 9 if kind == "dungeon" else 7
	var tries := 0
	while rooms.size() < want and tries < 600:
		tries += 1
		var w := _rng.randi_range(7, 12)
		var h := _rng.randi_range(6, 9)
		var r := Rect2i(_rng.randi_range(3, W - w - 3), _rng.randi_range(3, H - h - 6), w, h)
		var ok := true
		for o in rooms:
			if r.grow(3).intersects(o):
				ok = false
				break
		if ok:
			rooms.append(r)
	for r in rooms:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				_dig(x, y)
	# passages: each room joins the nearest room already joined (a tree), then one loop
	var joined: Array = [0]
	var left: Array = []
	for i in range(1, rooms.size()):
		left.append(i)
	while not left.is_empty():
		var ba := 0
		var bb := 0
		var bd := 1e18
		for a in joined:
			for b in left:
				var d := Vector2(_mid(a)).distance_squared_to(Vector2(_mid(b)))
				if d < bd:
					bd = d
					ba = a
					bb = b
		_passage(_mid(ba), _mid(bb))
		joined.append(bb)
		left.erase(bb)
	if rooms.size() > 4:
		_passage(_mid(2), _mid(rooms.size() - 1))
	var r0: Rect2i = rooms[0]
	door_col = r0.position.x + r0.size.x / 2
	for y in range(r0.end.y, r0.end.y + 3):
		for x in range(door_col - 1, door_col + 2):
			_dig(x, y)


func _mid(i: int) -> Vector2i:
	var r: Rect2i = rooms[i]
	return r.position + r.size / 2


func _passage(a: Vector2i, b: Vector2i) -> void:
	var across_first := _rng.randf() < 0.5
	var corner := Vector2i(b.x, a.y) if across_first else Vector2i(a.x, b.y)
	for seg in [[a, corner], [corner, b]]:
		var p: Vector2i = seg[0]
		var q: Vector2i = seg[1]
		var dv := Vector2i(signi(q.x - p.x), signi(q.y - p.y))
		while true:
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					_dig(p.x + ox, p.y + oy)
			if p == q:
				break
			p += dv


func _room_of(c: Vector2i) -> int:
	for i in rooms.size():
		if (rooms[i] as Rect2i).has_point(c):
			return i
	return -1


# ------------------------------------------------------------------------------------------------ walls and light
func _walls() -> void:
	# boxes on every wall cell next to the floor, run together along each row
	for y in range(H):
		var run := -1
		for x in range(W + 1):
			var wall := x < W and not is_floor(x, y) and _near_floor(x, y)
			if wall and run < 0:
				run = x
			elif not wall and run >= 0:
				var cs := CollisionShape2D.new()
				var rs := RectangleShape2D.new()
				rs.size = Vector2((x - run) * T, T)
				cs.shape = rs
				cs.position = Vector2((run + x) * 0.5 * T, (y + 0.5) * T)
				_bodies.add_child(cs)
				run = -1
	# the way out stays open, but nothing walks past its foot
	var cs2 := CollisionShape2D.new()
	var rs2 := RectangleShape2D.new()
	rs2.size = Vector2(5 * T, T)
	cs2.shape = rs2
	var r0: Rect2i = rooms[0]
	cs2.position = Vector2((door_col + 0.5) * T, (r0.end.y + 3.5) * T)
	_bodies.add_child(cs2)


func _near_floor(x: int, y: int) -> bool:
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			if is_floor(x + ox, y + oy):
				return true
	return false


func _torches() -> void:
	for i in rooms.size():
		var r: Rect2i = rooms[i]
		var gap := 4 if i != 1 else 3
		for x in range(r.position.x + 1, r.end.x - 1, gap):
			if not is_floor(x, r.position.y - 1) and not is_floor(x, r.position.y - 2):
				var at := Vector2((x + 0.5) * T, (r.position.y - 1) * T + 10.0)
				lights.append([at + Vector2(0, 26), 175.0, Color(1.0, 0.6, 0.28), 0.95, 0.2])
				var g := Sprite2D.new()
				g.texture = _glow
				g.material = _add
				g.modulate = Color(1.0, 0.6, 0.25, 0.8)
				g.scale = Vector2(0.9, 1.2)
				g.position = at
				g.z_as_relative = false
				g.z_index = 44
				add_child(g)
				_flames.append(g)
	var r0: Rect2i = rooms[0]
	lights.append([Vector2((door_col + 0.5) * T, (r0.end.y + 2) * T), 150.0, Color(0.55, 0.6, 0.85), 0.6, 0.0])


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in _flames.size():
		var g: Sprite2D = _flames[i]
		g.modulate.a = 0.6 + 0.25 * sin(now * 11.0 + i * 1.7) + 0.1 * sin(now * 23.0 + i)
	for c in chests:
		if not c[3] and is_instance_valid(c[0]):
			var gl: Sprite2D = c[0].get_child(c[0].get_child_count() - 1)
			gl.modulate.a = 0.45 + 0.25 * sin(now * 3.3)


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
	var size := Vector2(W + 8, H + 8)
	_dmat.set_shader_parameter("size_tiles", size)
	_dmat.set_shader_parameter("tile_px", T)
	var px := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	px.fill(Color.WHITE)
	_dark = Sprite2D.new()
	_dark.texture = ImageTexture.create_from_image(px)
	_dark.centered = false
	_dark.position = Vector2(-4 * T, -4 * T)
	_dark.scale = size * T
	_dark.material = _dmat
	_dark.z_index = 40
	add_child(_dark)


## each frame from the game: the hero's lantern and the torches nearest to it (the shader takes 64 lights)
func shade(lantern_at: Vector2, lantern: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_dmat.set_shader_parameter("ambient", Vector3(0.27, 0.24, 0.27))
	_dmat.set_shader_parameter("night", 1.0)
	var pos := PackedColorArray()
	var cols := PackedColorArray()
	var o := _dark.position
	pos.append(Color(lantern_at.x - o.x, lantern_at.y - 20.0 - o.y, 215.0 if lantern else 90.0, 0.8 if lantern else 0.35))
	cols.append(Color(1.0, 0.83, 0.56))
	var near: Array = []
	for L in lights:
		near.append([lantern_at.distance_squared_to(L[0]), L])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for k in mini(near.size(), 62):
		var L: Array = near[k][1]
		var s: float = L[3]
		var fl: float = L[4]
		if fl > 0.0:
			s *= 1.0 - fl + fl * (0.5 + 0.5 * sin(now * 9.0 + L[0].x * 0.05)) + fl * 0.3 * sin(now * 23.0 + L[0].y)
		pos.append(Color(L[0].x - o.x, L[0].y - o.y, L[1], s))
		cols.append(L[2])
	_dmat.set_shader_parameter("nlights", pos.size())
	_dmat.set_shader_parameter("lights", pos)
	_dmat.set_shader_parameter("lcols", cols)


# ------------------------------------------------------------------------------------------------ drawing
func _tex_region(name: String) -> Rect2:
	if rects.has(name):
		var r: Array = rects[name]
		return Rect2(r[0], r[1], r[2], r[3])
	return Rect2()


func _draw_floor() -> void:
	var c := _floor
	c.draw_rect(Rect2(-4 * T, -4 * T, (W + 8) * T, (H + 8) * T), Color(0.03, 0.02, 0.03))
	var fl := _tex_region("f_flagstone" if kind == "crypt" else "f_earth")
	var wl := _tex_region("w_stone")
	var tint := Color(0.78, 0.76, 0.82) if kind == "crypt" else Color(0.7, 0.62, 0.58)
	var wtint := Color(0.62, 0.6, 0.68) if kind == "crypt" else Color(0.58, 0.5, 0.48)
	for y in range(H):
		for x in range(W):
			if not is_floor(x, y):
				continue
			var at := Vector2(x * T, y * T)
			if atlas != null and fl.size.x > 0:
				var src := Rect2(fl.position + Vector2(fmod(x * T, fl.size.x), fmod(y * T, fl.size.y)), Vector2(T, T))
				c.draw_texture_rect_region(atlas, Rect2(at, Vector2(T, T)), src, tint)
			else:
				c.draw_rect(Rect2(at, Vector2(T, T)), Color(0.25, 0.22, 0.22) if (x + y) % 2 == 0 else Color(0.22, 0.2, 0.2))
			# the wall above shows its face (two tiles of it, where the wall is that thick)
			if not is_floor(x, y - 1):
				var tall := 2 if not is_floor(x, y - 2) else 1
				var dst := Rect2(Vector2(x * T, (y - tall) * T), Vector2(T, tall * T))
				if atlas != null and wl.size.x > 0:
					var src2 := Rect2(wl.position + Vector2(fmod(x * T, wl.size.x), wl.size.y - tall * T), Vector2(T, tall * T))
					c.draw_texture_rect_region(atlas, dst, src2, wtint)
				else:
					c.draw_rect(dst, Color(0.3, 0.27, 0.28))
				c.draw_rect(Rect2(Vector2(x * T, y * T - 3), Vector2(T, 3)), Color(0, 0, 0, 0.45))
	# the tops of the walls: dark, with a lit rim along the floor
	for y in range(H):
		for x in range(W):
			if is_floor(x, y) or not _near_floor(x, y):
				continue
			if is_floor(x, y + 1) or is_floor(x, y + 2) and not is_floor(x, y + 1):
				continue                                  # this cell shows a wall's face
			var r := Rect2(Vector2(x * T, y * T), Vector2(T, T))
			c.draw_rect(r, Color(0.09, 0.07, 0.08))
			if is_floor(x, y - 1):
				c.draw_rect(Rect2(r.position, Vector2(T, 4)), Color(0.32, 0.27, 0.26))
			if is_floor(x - 1, y):
				c.draw_rect(Rect2(r.position, Vector2(3, T)), Color(0.24, 0.2, 0.2))
			if is_floor(x + 1, y):
				c.draw_rect(Rect2(r.position + Vector2(T - 3, 0), Vector2(3, T)), Color(0.24, 0.2, 0.2))
	# torch brackets
	for g in _flames:
		var p: Vector2 = g.position
		c.draw_rect(Rect2(p + Vector2(-2, 2), Vector2(4, 12)), Color(0.2, 0.13, 0.08))
		c.draw_circle(p + Vector2(0, -2), 5.0, Color(1.0, 0.62, 0.22))
		c.draw_circle(p + Vector2(0, -3), 2.5, Color(1.0, 0.9, 0.55))
	# the way out: steps up toward the daylight
	var r0: Rect2i = rooms[0]
	for i in 3:
		c.draw_rect(Rect2(Vector2((door_col - 1) * T, (r0.end.y + i) * T + 4), Vector2(3 * T, 6)), Color(0.5, 0.48, 0.5, 0.5 - i * 0.12))


# ------------------------------------------------------------------------------------------------ things in the rooms
func _piece(name: String, at: Vector2, block: bool) -> Sprite2D:
	if atlas == null or not rects.has(name):
		return null
	var r: Array = rects[name]
	var tex := AtlasTexture.new()
	tex.atlas = atlas
	tex.region = Rect2(r[0], r[1], r[2], r[3])
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-float(r[2]) * 0.5, -float(r[3]))
	s.position = (at + position).round()
	actors.add_child(s)
	if block:
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(maxf(12.0, r[2] * 0.8), 12.0)
		cs.shape = rs
		cs.position = at + Vector2(0, -6)
		_bodies.add_child(cs)
	return s


## a cell along a room's wall, away from the passages: "back" (under the top wall), "corner", or "side"
func _spot(ri: int, where: String) -> Vector2i:
	var r: Rect2i = rooms[ri]
	var cands: Array = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if _used.has(Vector2i(x, y)):
				continue
			var top := y == r.position.y and not is_floor(x, y - 1)
			var lft := x == r.position.x and not is_floor(x - 1, y)
			var rgt := x == r.end.x - 1 and not is_floor(x + 1, y)
			var ok := false
			match where:
				"back":
					ok = top and not lft and not rgt
				"corner":
					ok = (top or y == r.end.y - 1) and (lft or rgt)
				"side":
					ok = (lft or rgt) and y > r.position.y and y < r.end.y - 1
			if not ok:
				continue
			var open := false                         # keep clear of passage mouths
			for oy in range(-2, 3):
				for ox in range(-2, 3):
					var q := Vector2i(x + ox, y + oy)
					if is_floor(q.x, q.y) and not r.has_point(q):
						open = true
			if not open:
				cands.append(Vector2i(x, y))
	if cands.is_empty():
		return Vector2i(-1, -1)
	return cands[_rng.randi() % cands.size()]


func _take(c: Vector2i) -> void:
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			_used[c + Vector2i(ox, oy)] = true


func _furnish() -> void:
	var back := ["i_bookcase", "i_banner", "i_shelf", "i_candles"] if kind == "crypt" else ["i_rack", "i_shelf", "i_banner", "i_armor"]
	var corner := ["i_crates", "i_barrel", "i_candles"] if kind == "crypt" else ["i_barrel", "i_crates", "i_sacks", "i_barrel"]
	for i in rooms.size():
		var r: Rect2i = rooms[i]
		if i == 1:
			var top := Vector2i(r.position.x + r.size.x / 2, r.position.y)
			_take(top)
			_piece("i_altar" if kind == "crypt" else "i_throne", Vector2((top.x + 0.5) * T, (top.y + 1) * T - 2.0), true)
			if kind == "crypt":
				lights.append([Vector2((top.x + 0.5) * T, (top.y + 1.5) * T), 190.0, Color(0.75, 0.8, 1.0), 0.9, 0.05])
		var n := 2 + _rng.randi() % 3
		for k in n:
			var c := _spot(i, "back")
			if c.x < 0:
				break
			_take(c)
			var nm: String = back[_rng.randi() % back.size()]
			_piece(nm, Vector2((c.x + 0.5) * T, (c.y + 1) * T - 3.0), true)
			if nm == "i_candles":
				lights.append([Vector2((c.x + 0.5) * T, (c.y + 0.6) * T), 120.0, Color(1.0, 0.78, 0.45), 0.75, 0.12])
		for k in 1 + _rng.randi() % 3:
			var c2 := _spot(i, "corner" if k == 0 else "side")
			if c2.x < 0:
				continue
			_take(c2)
			_piece(corner[_rng.randi() % corner.size()], Vector2((c2.x + 0.5) * T, (c2.y + 1) * T - 3.0), true)
	if kind == "dungeon" and rooms.size() > 3:
		var r3: Rect2i = rooms[3]
		var cc := r3.position + r3.size / 2
		if not _used.has(cc):
			_take(cc)
			_piece("i_cauldron", Vector2((cc.x + 0.5) * T, (cc.y + 1) * T - 4.0), true)
			lights.append([Vector2((cc.x + 0.5) * T, (cc.y + 0.5) * T), 140.0, Color(0.7, 1.0, 0.45), 0.8, 0.18])


func _chests() -> void:
	var idx := 0
	for i in range(2, rooms.size(), 2):
		var c := _spot(i, "corner")
		if c.x < 0:
			c = _spot(i, "side")
		if c.x < 0:
			continue
		_take(c)
		_chest(Vector2((c.x + 0.5) * T, (c.y + 1) * T - 4.0), idx, false)
		idx += 1


func _chest(at: Vector2, idx: int, big: bool) -> void:
	var holder := Node2D.new()
	holder.position = at + position
	actors.add_child(holder)
	var s := _piece("i_chest", Vector2.ZERO, false)
	if s != null:
		s.reparent(holder, false)
		s.position = Vector2.ZERO
		if big:
			s.scale = Vector2(1.6, 1.6)
	var was: bool = opened.has(idx) and not big
	var g := Sprite2D.new()
	g.texture = _glow
	g.material = _add
	g.scale = Vector2(3.0, 3.0) if big else Vector2(2.2, 2.2)
	g.modulate = Color(1.0, 0.8, 0.35, 0.6)
	g.position = Vector2(0, -14)
	g.z_as_relative = false
	g.z_index = 44
	g.visible = not was
	holder.add_child(g)
	if was:
		holder.modulate = Color(0.55, 0.5, 0.5)
	chests.append([holder, idx, big, was])


func _monsters() -> void:
	for i in range(2, rooms.size()):
		var r: Rect2i = rooms[i]
		var n := 2 + _rng.randi() % 3
		for k in n:
			var kind_s: String = main._kind_for(region, _rng.randi() % 3)
			if kind_s == "warden" or kind_s == "ratking" or kind_s == "knight":
				kind_s = "skel"
			if kind == "crypt" and _rng.randf() < 0.5:
				kind_s = ["skel", "shade"][_rng.randi() % 2]
			_foe(kind_s, _cell_in(r), level, false)
	var ri := 2 + _rng.randi() % maxi(1, rooms.size() - 2)
	if ri < rooms.size():
		_foe("knight" if region in [3, 4, 5, 7, 8, 9, 10] or kind == "crypt" else "ratking", _cell_in(rooms[ri]), level + 1, false)
	if not cleared:
		var rb: Rect2i = rooms[1]
		var bk := "knight"
		if region in [7, 8] or (kind == "crypt" and region >= 2):
			bk = "warden"
		elif kind == "dungeon" and region in [1, 2, 6]:
			bk = "ratking"
		boss = _foe(bk, Vector2((rb.position.x + rb.size.x * 0.5) * T, (rb.position.y + 4) * T), level + 2, true)
		for k in 2:
			_foe("skel" if kind == "crypt" else main._kind_for(region, k), _cell_in(rb), level, false)


func _cell_in(r: Rect2i) -> Vector2:
	for t in 30:
		var c := Vector2i(_rng.randi_range(r.position.x + 1, r.end.x - 2), _rng.randi_range(r.position.y + 1, r.end.y - 2))
		if not _used.has(c):
			return (Vector2(c) + Vector2(0.5, 0.7)) * T
	return (Vector2(r.position + r.size / 2) + Vector2(0.5, 0.7)) * T


func _foe(k: String, at: Vector2, lv: int, chief: bool):
	var cr = Critter.new()
	cr.world = self
	cr.hero = main.hero
	cr.combat = main.combat
	cr.kind = k
	cr.level = maxi(1, lv)
	cr.home = at + position
	cr.position = at + position
	actors.add_child(cr)
	cr.setup(sheet, meta)
	if chief:
		var names: Array = BOSSES[kind]
		var nm := str(names[seed_n % names.size()])
		cr.display_name = nm.substr(0, 1).to_upper() + nm.substr(1)
		if not cr.boss:
			cr.hp_max *= 4.0
			cr.hp = cr.hp_max
			cr.dmg *= 1.3
			cr.set_meta("chief", true)
			cr.modulate = Color(1.2, 0.95, 0.85)
	foes.append(cr)
	return cr


func _on_killed(e) -> void:
	if e == boss and not cleared:
		cleared = true
		var rb: Rect2i = rooms[1]
		_chest(Vector2((rb.position.x + rb.size.x * 0.5) * T, (rb.position.y + 2.2) * T), 99, true)
		main.play.dungeon_cleared(place_name, kind_label)


## each frame from the game: open the chests the hero walks into
func step(hero_local: Vector2) -> void:
	for c in chests:
		if c[3] or not is_instance_valid(c[0]):
			continue
		if hero_local.distance_to(c[0].position - position) < 30.0:
			c[3] = true
			opened[c[1]] = true
			c[0].modulate = Color(0.55, 0.5, 0.5)
			c[0].get_child(c[0].get_child_count() - 1).visible = false
			main.play.dungeon_chest(place_name, int(c[1]), bool(c[2]), c[0].global_position, level)


# ------------------------------------------------------------------------------------------------ for the game
func entry() -> Vector2:
	var r0: Rect2i = rooms[0]
	return Vector2((door_col + 0.5) * T, (r0.end.y - 1) * T)


func at_exit(p: Vector2) -> bool:
	var r0: Rect2i = rooms[0]
	return p.y > (r0.end.y + 1.6) * T and absf(p.x - (door_col + 0.5) * T) < 2.0 * T


func room_centre(i: int) -> Vector2:
	var r: Rect2i = rooms[clampi(i, 0, rooms.size() - 1)]
	return (Vector2(r.position) + Vector2(r.size) * 0.5) * T


func foes_left() -> int:
	var n := 0
	for f in foes:
		if is_instance_valid(f) and not f.dead:
			n += 1
	return n
