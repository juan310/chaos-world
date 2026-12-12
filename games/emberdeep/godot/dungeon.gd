extends Node2D
## Claude, 2026-12-07: what lies under the world's 20 dungeon mouths and crypt doors.
## Each one is made from its own seed, so it is the same place every visit:
##   * an entrance hall at the bottom (walk back down through its opening to leave), the boss's hall at the top,
##     rooms between, joined by three-wide passages (and one loop, so it is not a straight line)
##   * stone floors and walls drawn from SightForge's room pictures; torches on the walls; furniture by what it is:
##     racks, barrels, crates and a throne in a dungeon; bookcases, candles, banners and an altar in a crypt
##   * monsters of the land above in each room, an elite somewhere, and a boss in the top hall with a name and a bar
##   * chests to find (walk into them); slaying the boss clears the dungeon and leaves a great chest
## Claude, 2026-12-07 (harder, more to do): every dungeon now also has
##   * traps: spike plates that rise in a rhythm and flame vents in the walls (dash through them, or time them)
##   * an ambush room: it looks empty, then its gates slam shut and two waves come; a chest when the last one falls
##   * a sealed gate on the boss's hall: the keybearer (an elite with an affix or two) carries the key
##   * elites with affixes: Swift, Hulking, Vampiric, Frenzied, Summoner, Ironclad, Splitting
##   * a boss that calls help at two thirds and a third of its health, and goes enraged at the last third
##   * an Ember shrine somewhere: health and Ember back, and the blade burns hotter for a while
##   * six DREAD dungeons, far above their lands' level (the grind gate): bigger, darker, two elites, a harder boss,
##     a richer hoard. The door tells their level before you go down.
## The party walks on the room's own walls (physics); monsters ask is_blocked(), so they stay inside too.
## The things that move (party, monsters, chests, loot) live in `actors`, which sits back at the world's origin: their
## positions are world positions, as everywhere else the game's fighting code (critter.gd, combat.gd) is used.

const Widow = preload("res://widow.gd")
const Critter = preload("res://critter.gd")
const Boss = preload("res://boss.gd")       # Claude, 2026-12-10: every deep place has its own lord (boss.gd)
const BOSSES := {"dungeon": ["the Pit Lord", "the Hollow Chieftain", "the Rust King", "the Deep Warden", "the Mire Tyrant"],
	"crypt": ["the Bone Abbot", "the Grave Warden", "the Shroud Queen", "the Last Bellringer", "the Pale Prior"]}

## Claude, 2026-12-07: the dread dungeons and their levels (their lands are far lower: come back strong)
const DREAD := {"The Rat Warrens": 18, "Rotfen Hollow": 38, "The Ice Caves": 40, "Solace, the Buried City": 44,
	"Sorrowmere Crypts": 50, "The Spiral Stair": 58}
const AFFIXES := ["Swift", "Hulking", "Vampiric", "Frenzied", "Summoner", "Ironclad", "Splitting"]


var T := 32.0
var seed_n := 1
var place_name := ""
var kind := "dungeon"                 # or "crypt"
var region := 1
var level := 2
const Sets = preload("res://boss_sets.gd")
var set_rematch := false
var widow_rematch := false
var cleared := false                  # its boss was slain before: no boss, no great chest
var opened := {}                      # chest index -> true (found on an earlier visit)
var atlas: Texture2D
var rects: Dictionary = {}
var shader_code := ""
var main
var sheet: Texture2D
var meta: Dictionary = {}

var last_hall:=0
var vaults:=[]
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
# Claude, 2026-12-07: traps, gates, the ambush, the key, the shrine
const Abyss=preload("res://abyss.gd")
const Vista=preload("res://abyss_view.gd")
const Myths=preload("res://myths.gd")
var myth:=-1
var domain:=-1
var dread := false
var casks: Array = []                 # Claude, 2026-12-10: ember casks (hazard.gd)
var traps: Array = []                 # {kind "spikes"/"flame", rect (local px), phase, period, hit, light}
var chasms: Array = []               # Claude, 2026-12-10: pits in the floor (Rect2i, cells): fall in, or throw a foe in
var chasm_open := false               # true only while a thrown foe slides: then a pit does not stop it (critter.gd)
var chasm_falls := 0                  # times the hero fell
var chasm_kills := 0                  # foes thrown in
var _chasm_cells := {}
var _chasm_safe := Vector2.ZERO       # where the hero last stood clear of every pit
var _chasm_until := 0.0
var _chasm_told := false
var _slam := {}                       # Claude, 2026-12-10: room -> the clock time a thrown lever holds its traps up until
var _still := {}                      # ... and then down until
const SLAM := 1.2
const STILL := 8.0
var keybearer = null
var has_key := false
var key_node: Node2D
var ambush_room := -1
var ambush_state := 0                 # 0 waiting, 1 fighting, 2 done
var ambush_wave := 0
var ambush_foes: Array = []
var shrine_node: Node2D
var shrine_used := false
var _gate_sets := {}                  # "boss"/"ambush" -> {cells, shut, body}
var _gate_cells := {}                 # cells under a shut gate
var _before_gate := {}                # cells reached from the entrance without passing the boss's gate
var _trap_n: Node2D
var _fire_n: Node2D
var _gate_n: Node2D
var _clock := 0.0
var _flame_t := 0.0
## Claude, 2026-12-10: the Ember Pit: one hall, no chests, no lord - wave after wave for as long as you can stand
var pit := false
var pit_wave := 0
var pit_state := 0                    # 0 waiting for you in the hall, 1 fighting, 2 a breath between waves
var pit_t := 0.0
var pit_foes: Array = []


func setup() -> void:
	_rng.seed = seed_n
	set_rematch = cleared and (myth>=0 or domain>=0 or Sets.PLACE.has(place_name))
	widow_rematch = set_rematch and place_name == Widow.CAVE
	if set_rematch: cleared = false
	has_key = opened.has(-1) or set_rematch
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = _soft_dot(12)
	_gen()
	_plan_gates()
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
	_trap_n = Node2D.new()
	_trap_n.z_index = -1
	_trap_n.draw.connect(_draw_traps)
	add_child(_trap_n)
	_fire_n = Node2D.new()
	_fire_n.z_index = 41
	_fire_n.material = _add
	_fire_n.draw.connect(_draw_fire)
	add_child(_fire_n)
	_gate_n = Node2D.new()
	_gate_n.z_index = 1
	_gate_n.draw.connect(_draw_gates)
	add_child(_gate_n)
	_shrine()
	_chests()
	_place_traps()
	_chasms()
	_monsters()
	_casks()
	for nm in _gate_sets:
		if _gate_sets[nm]["shut"]:
			_gate_sets[nm]["shut"] = false
			_shut(nm)
	_make_dark()
	if domain>=0:
		for i in [0,1]:
			lights.append([room_centre(i),360.,Color(Abyss.Flames[domain]).lightened(.3),.75,.05])
		add_child(Vista.new())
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
	var c := Vector2i(floori(q.x / T), floori(q.y / T))
	return not is_floor(c.x, c.y) or _gate_cells.has(c) or (not chasm_open and _chasm_cells.has(c))   # Claude, 2026-12-10: walkers go round a pit


func _gen() -> void:
	if domain>=0:
		Abyss.carve(self)
		return
	if pit:
		W = 44
		H = 40
		grid.resize(W * H)
		grid.fill(0)
		rooms.clear()
		rooms.append(Rect2i(W / 2 - 4, H - 12, 9, 7))
		rooms.append(Rect2i(W / 2 - 11, 4, 23, 17))
		for r in rooms:
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					_dig(x, y)
		_passage(_mid(0), _mid(1))
		var rp: Rect2i = rooms[0]
		door_col = rp.position.x + rp.size.x / 2
		for y in range(rp.end.y, rp.end.y + 3):
			for x in range(door_col - 1, door_col + 2):
				_dig(x, y)
		return
	# A procession of galleries. The open end of each wing turns up to the next.
	# The displaced middle room changes the bend. Vaults are optional side rooms.
	var rows:=(4 if kind=="crypt" else 5)+(1 if dread else 0)
	var stride:=_rng.randi_range(21,25)
	W=6*stride
	H=24*(rows+1)+22
	grid.resize(W*H)
	grid.fill(0)
	rooms.clear()
	var side:=1 if _rng.randi_range(0,1)==0 else -1
	var start_x:=W/2-side*stride
	rooms.append(Rect2i(start_x-5,H-13,11,8))
	rooms.append(Rect2i(0,3,15,11))
	var route:=[0]
	var branches:=[]
	for row in rows:
		var cy:=H-31-row*24
		for col in 3:
			var x:=W/2+(col-1)*side*stride+_rng.randi_range(-2,2)
			var y:=cy+_rng.randi_range(-2,2)
			var shape:Vector2i=[Vector2i(15,8),Vector2i(9,14),Vector2i(11,10),Vector2i(13,12)][_rng.randi_range(0,3)]
			if col==1:
				x+=_rng.randi_range(-3,3)
				y+=_rng.randi_range(-3,3)
			if row==1 and col==1: shape=Vector2i(15,13)
			route.append(rooms.size())
			rooms.append(Rect2i(Vector2i(x,y)-shape/2,shape))
		if row%2==0:
			branches.append([route[-1],Vector2i(W/2+2*side*stride,cy-7),side])
		side=-side
	last_hall=route[-1]
	rooms[1]=Rect2i(_mid(last_hall).x-7,3,15,11)
	if myth>=0: rooms[1]=Rect2i(_mid(last_hall).x-10,2,21,14)
	route.append(1)
	for vault in branches:
		vaults.append(rooms.size())
		rooms.append(Rect2i(vault[1]-Vector2i(5,4),Vector2i(11,9)))
	for room in rooms:
		for y in range(room.position.y,room.end.y):
			for x in range(room.position.x,room.end.x): _dig(x,y)
	for i in range(1,route.size()):
		_passage(_mid(route[i-1]),_mid(route[i]))
	for j in branches.size():
		var v:Array=branches[j]
		_passage(_mid(v[0]),_mid(vaults[j]))
		# A two-way detour rejoins only the adjacent landing, never a later wing.
		if v[0]<last_hall:
			var join:=Vector2i(v[1].x,_mid(v[0]+1).y)
			_passage(v[1],join)
			_passage(join,_mid(v[0]+1))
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
		if domain>=0 and i in [0,1]: continue
		var gap := 4 if i != 1 else 3
		for x in range(r.position.x + 1, r.end.x - 1, gap):
			if not is_floor(x, r.position.y - 1) and not is_floor(x, r.position.y - 2):
				var at := Vector2((x + 0.5) * T, (r.position.y - 1) * T + 10.0)
				lights.append([at + Vector2(0, 26), 175.0, Color(1.0, 0.6, 0.28) if not dread else Color(1.0, 0.36, 0.22), 0.95, 0.2])
				var g := Sprite2D.new()
				g.texture = _glow
				g.material = _add
				g.modulate = Color(1.0, 0.6, 0.25, 0.8) if not dread else Color(1.0, 0.32, 0.2, 0.8)
				g.scale = Vector2(0.9, 1.2)
				g.position = at
				g.z_as_relative = false
				g.z_index = 44
				add_child(g)
				_flames.append(g)
	var r0: Rect2i = rooms[0]
	lights.append([Vector2((door_col + 0.5) * T, (r0.end.y + 2) * T), 150.0, Color(0.55, 0.6, 0.85), 0.6, 0.0])


func _process(delta: float) -> void:
	_clock += delta
	if _trap_n != null and not traps.is_empty():
		_trap_n.queue_redraw()
		_fire_n.queue_redraw()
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
	_dmat.set_shader_parameter("ambient", Vector3(0.27, 0.24, 0.27) if not dread else Vector3(0.21, 0.15, 0.16))
	if domain>=0:
		var amb:=Color(Abyss.Floors[domain]).lightened(.42)
		_dmat.set_shader_parameter("ambient",Vector3(amb.r,amb.g,amb.b))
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
	if domain<0: c.draw_rect(Rect2(-4 * T, -4 * T, (W + 8) * T, (H + 8) * T), Color(0.03, 0.02, 0.03))
	var fl := _tex_region("f_flagstone" if kind == "crypt" else "f_earth")
	var wl := _tex_region("w_stone")
	var tint := Color(0.78, 0.76, 0.82) if kind == "crypt" else Color(0.7, 0.62, 0.58)
	if dread:                                         # Claude, 2026-12-07: a dread place's stone runs rust-red
		tint = tint * Color(1.0, 0.78, 0.74)
	var wtint := Color(0.62, 0.6, 0.68) if kind == "crypt" else Color(0.58, 0.5, 0.48)
	if domain>=0:
		fl=_tex_region("f_flagstone")
		tint=Color(Abyss.Floors[domain]).lightened(.35)
		wtint=tint.darkened(.19)
	if myth>=0:
		fl=_tex_region("f_flagstone")
		tint=Color(["73848a","975340","547d65"][myth])
		wtint=tint.darkened(.13)
	if place_name == Widow.CAVE:
		fl = _tex_region("f_flagstone")
		tint = Color(0.42,0.55,0.65)
		wtint = Color(0.42,0.57,0.67)
	for y in range(H):
		for x in range(W):
			if not is_floor(x, y):
				continue
			var at := Vector2(x * T, y * T)
			if domain>=0:
				var texture:Texture2D=Vista.tiles
				var unit:=texture.get_width()/4.
				var box:=Vector2i(domain%2*2+1,domain/2)
				var uv:=Vector2i(posmod(x,4),posmod(y,4))
				var bridge:=not is_floor(x-3,y) and not is_floor(x+3,y) or not is_floor(x,y-3) and not is_floor(x,y+3)
				if bridge: box=Vector2i(3,3)
				var src:=Rect2(Vector2(box)*unit+Vector2.ONE*3+Vector2(uv)*(unit-6.)/4.,Vector2.ONE*(unit-6.)/4.)
				c.draw_texture_rect_region(texture,Rect2(at,Vector2(T,T)),src,Color(.70,.68,.74))
			elif atlas != null and fl.size.x > 0:
				var src := Rect2(fl.position + Vector2(fmod(x * T, fl.size.x), fmod(y * T, fl.size.y)), Vector2(T, T))
				c.draw_texture_rect_region(atlas, Rect2(at, Vector2(T, T)), src, tint)
			else:
				c.draw_rect(Rect2(at, Vector2(T, T)), Color(0.25, 0.22, 0.22) if (x + y) % 2 == 0 else Color(0.22, 0.2, 0.2))
			# the wall above shows its face (two tiles of it, where the wall is that thick)
			if domain>=0:
				# A narrow coping follows the real edge. Leave open sky above the bridges.
				for axis in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
					if is_floor(x+axis.x,y+axis.y): continue
					var edge:=Vector2(axis)
					var a:=at+Vector2.ONE*T/2+edge*(T/2+3)
					var v:=edge.orthogonal()*T/2
					c.draw_line(a-v,a+v,wtint.darkened(.56),11.)
					c.draw_line(a-v-edge*4,a+v-edge*4,wtint.lightened(.25),2.)
					if (x+y)%2==0:
						c.draw_rect(Rect2(a-Vector2.ONE*6,Vector2.ONE*12),wtint.darkened(.25))
						c.draw_rect(Rect2(a-Vector2.ONE*3,Vector2.ONE*6),Color(Abyss.Flames[domain]))
				continue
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
	for y in range(H if domain<0 else 0):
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
	if domain>=0: Vista.dress(self)
	if myth>=0: Myths.court(self)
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
	if pit:
		return
	var back := ["i_bookcase", "i_banner", "i_shelf", "i_candles"] if kind == "crypt" else ["i_rack", "i_shelf", "i_banner", "i_armor"]
	var corner := ["i_crates", "i_barrel", "i_candles"] if kind == "crypt" else ["i_barrel", "i_crates", "i_sacks", "i_barrel"]
	for i in rooms.size():
		var r: Rect2i = rooms[i]
		if domain>=0 and i in [0,1]: continue
		if i==1 and myth>=0:
			for side in [-1,1]:
				lights.append([room_centre(1)+Vector2(side*133,-70),270.,Color(Myths.HUES[myth]).lightened(.35),.85,.06])
			continue
		if i == 1 and place_name == Widow.CAVE:
			for side in [-1,1]:
				var lamp := room_centre(1)+Vector2(side*118,-104)
				lights.append([lamp,236.0,Color(0.47,0.92,0.98),1.1,0.04])
				lights.append([room_centre(1)+Vector2(side*147,91),139.0,Color(0.26,1.0,0.94),1.14,0.14])
			continue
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
	if pit:
		return
	var idx := 0
	for i in range(2, rooms.size()):
		if i not in vaults and i%3!=0: continue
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
	if pit:
		return
	for i in range(2, rooms.size()):
		var r: Rect2i = rooms[i]
		if i == ambush_room or (i==6 and opened.has(-2)):
			continue                                 # Claude, 2026-12-07: it looks empty...
		var n := 2 + _rng.randi() % 2 + (1 if dread else 0)
		if i in vaults: n=2
		if i==last_hall-1: continue # the quiet shrine before the last guard post
		for k in n:
			var kind_s: String = main._kind_for(region, _rng.randi() % 3)
			if k==0 and i>=5:
				if place_name=="Emberdeep": kind_s=["bulwark","bowman","skel","charger"][i%4]
				elif place_name=="Hollow Oak Den": kind_s=["wolf","charger","spider","bowman"][i%4]
			if main.is_elite_kind(kind_s) or kind_s in ["gargoyle", "vampire"]:   # Claude, 2026-12-07
				kind_s = "skel"
			if kind == "crypt" and _rng.randf() < 0.5:
				kind_s = ["skel", "shade", "zombie", "ghoul"][_rng.randi() % 4]
			if k==0 and main.FRONTIER.has(region) and (i+seed_n)%3!=0:
				kind_s=main.frontier_kind(region,(i+seed_n)%3==2)
			if domain>=0 and k<2:
				var family:int=posmod(domain+i+k,3)
				Abyss.Mark.mark(_foe(Abyss.Mark.HOST[family],_cell_in(r),level,false),family,false)
			elif k==0 and main.story != null and main.story.TRIALS.has(place_name):
				var fallen=_foe("knight",_cell_in(r),level,false)
				fallen.display_name="Fallen Sun Knight"
				fallen.modulate=Color("d291f8")
			else:
				_foe(kind_s, _cell_in(r), level, false)
		if _rng.randf() < 0.55:                      # Claude, 2026-12-10: and often one with a job of its own
			var sk: String = ["bowman", "bulwark", "caller"][_rng.randi() % 3] if kind == "crypt" else main.special_for(region, _rng.randi() % 6)
			_foe(sk, _cell_in(r), level, false)
	if rooms.size() > 3 and _rng.randf() < 0.3:      # ...and now and then a chest that is not a chest
		_foe("mimic", _cell_in(rooms[2 + _rng.randi() % (rooms.size() - 2)]), level + 1, false)
	# Claude, 2026-12-07: the keybearer (and in a dread place a second elite): rooms this side of the boss's gate
	var open_rooms: Array = []
	for i in range(2, rooms.size()):
		if i != ambush_room and _before_gate.has(_mid(i)):
			open_rooms.append(i)
	if open_rooms.is_empty():
		open_rooms = [0]
	var ek := "knight" if region in [3, 4, 5, 7, 8, 9, 10] or kind == "crypt" else "ratking"
	var ri: int = last_hall-2 if last_hall-2 in open_rooms else open_rooms.back()
	var el = _foe(ek, _cell_in(rooms[ri]), level + 1, false)
	_affix(el, 2 if dread else 1)
	if _gate_sets.has("boss") and _gate_sets["boss"]["shut"]:
		keybearer = el
		el.display_name = "Keybearer " + el.display_name
	if dread:
		var ri2: int = open_rooms[(open_rooms.find(ri) + 1 + _rng.randi() % maxi(1, open_rooms.size() - 1)) % open_rooms.size()]
		_affix(_foe("ratking" if ek == "knight" else "knight", _cell_in(rooms[ri2]), level + 1, false), 2)
	if not cleared:
		var rb: Rect2i = rooms[1]
		# Claude, 2026-12-10: the place's own lord, with its moves and phases; never weaker than the hero who comes
		var bd: Dictionary = Boss.for_place(place_name, kind == "crypt", region, seed_n)
		if domain>=0: bd=Abyss.crown(domain)
		if myth>=0: bd=Myths.crown(myth)
		boss = _lord(bd, Vector2((rb.position.x + rb.size.x * 0.5) * T, (rb.position.y + (6 if myth>=0 else 4)) * T),
			maxi(level + 2, int(main.combat.level)))
		if dread:                                    # a dread boss is a wall to climb
			boss.hp_max = roundf(boss.hp_max * 1.25)
			boss.hp = boss.hp_max
			boss.dmg *= 1.1
		for k in (0 if myth>=0 or place_name == Widow.CAVE else (3 if dread else 2)):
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
	if not chief:
		main.train_foe(cr,region)
		# A veteran still benefits from gear. Do not turn every dungeon into level scaling.
		var gap:=clampi(int(main.combat.level)-lv-3,0,14)
		cr.hp_max=ceilf(cr.hp_max*(1.20+.075*gap))
		cr.hp=cr.hp_max
		cr.dmg*=1.15+.04*gap
	if dread:
		cr.set_meta("dread", true)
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


func _lord(d: Dictionary, at: Vector2, lv: int):
	var cr = Widow.new() if place_name == Widow.CAVE else Boss.new()
	cr.world = self
	cr.hero = main.hero
	cr.combat = main.combat
	cr.kind = str(d.get("kind", "knight"))
	cr.level = maxi(1, lv)
	cr.home = at + position
	cr.position = at + position
	actors.add_child(cr)
	cr.setup(sheet, meta)
	cr.crown(d)
	if set_rematch: cr.set_meta("rematch",true)
	if dread:
		cr.set_meta("dread", true)
	foes.append(cr)
	return cr


func _on_killed(e) -> void:
	if e == keybearer and keybearer != null and not has_key:     # Claude, 2026-12-07: the key falls where it fell
		_drop_key(e.global_position - position)
	if e == boss and not cleared:
		cleared = true
		var rb: Rect2i = rooms[1]
		if not set_rematch:
			_chest(Vector2((rb.position.x + rb.size.x * 0.5) * T, (rb.position.y + 2.2) * T), 99, true)
		main.play.dungeon_cleared(place_name, kind_label)
		if place_name=="Emberdeep" and main.story.ch==1:
			main._say("Cinder: The Hearthshard! Take the hoard, then use my light to leave this hall.")


## each frame from the game: open the chests the hero walks into; spring the ambush, take the key, touch the shrine,
## feel the traps. Returns a hint for the screen ("" when nothing is near).
func step(hero_local: Vector2) -> String:
	var hint := _step_more(hero_local)
	if is_instance_valid(boss) and boss is Widow and not boss.dead and boss.mode != "nest":
		hint = boss.advice()
	_collect(hero_local)
	if not pit and hint=="":
		var room:=_room_of(Vector2i(hero_local/T))
		if room==1 and cleared:
			hint="Collect the hoard at the north wall" if hoard_waits() else "Lantern  ·  Return to the surface" if main.touch.active else "L / LT  ·  Lantern passage to the surface"
		elif room==0 and opened.has(-2):
			hint="Lantern  ·  Return to the cleared ambush hall" if main.touch.active else "L / LT  ·  Return to the cleared ambush hall"
		elif room in vaults: hint="Side vault  ·  Search the corners for treasure"
		elif room>=2:
			var mark:="The keybearer" if room==last_hall-2 and not has_key else ("Ember sanctuary" if room==last_hall-1 else "Boss threshold" if room==last_hall else "Gallery")
			if domain>=0 and mark=="Gallery": mark=Abyss.Districts[domain][clampi(3*(room-2)/last_hall,0,2)]
			hint="%s  ·  %d / %d" % [mark,room-1,last_hall-1]
			if room!=last_hall and ambush_state!=1:
				hint+="  ·  "+main._dir_words(room_centre(room+1)-hero_local).get_slice("to the ",1)
	return hint

func _collect(hero_local:Vector2):
	for c in chests:
		if c[3] or not is_instance_valid(c[0]):
			continue
		if hero_local.distance_to(c[0].position - position) < 30.0:
			c[3] = true
			opened[c[1]] = true
			c[0].modulate = Color(0.55, 0.5, 0.5)
			c[0].get_child(c[0].get_child_count() - 1).visible = false
			main.play.dungeon_chest(place_name, int(c[1]), bool(c[2]), c[0].global_position, level)

func hoard_waits()->bool:
	for item in chests:
		if item[2] and not item[3]: return true
	return false

func lantern_passage()->bool:
	if pit or main.combat.hp<=0.: return false
	var here:=_room_of(Vector2i((main.hero.global_position-position)/T))
	if here==1 and cleared and not hoard_waits():
		main._leave_dungeon()
		return true
	if here!=0 or not opened.has(-2) or main.combat.in_fight() or ambush_state==1: return false
	var dest:=position+room_centre(6)
	main.hero.global_position=dest
	for ally in [main.pip,main.ione]:
		if is_instance_valid(ally): ally.global_position=dest+Vector2(-24 if ally==main.pip else 24,18)
	main.cam.position=dest
	main.cam.reset_smoothing()
	main.combat.ring(dest,80,Color("ffd87f"),.45)
	return true


# ------------------------------------------------------------------------------------------------ gates, traps, ambush
## Claude, 2026-12-07: the floor cells just outside a room's walls: where the passages come in
func _mouths(ri: int) -> Array:
	var r: Rect2i = rooms[ri]
	var out: Array = []
	for y in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			if not r.has_point(Vector2i(x, y)) and is_floor(x, y):
				out.append(Vector2i(x, y))
	return out


## the cells reached from the entrance, not stepping on `blocked`
func _reach(blocked: Dictionary) -> Dictionary:
	var r0: Rect2i = rooms[0]
	var start := Vector2i(door_col, r0.end.y - 1)
	var seen := {start: true}
	var q: Array = [start]
	var steps := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in steps:
			var nb: Vector2i = c + d
			if not seen.has(nb) and is_floor(nb.x, nb.y) and not blocked.has(nb):
				seen[nb] = true
				q.append(nb)
	return seen


## the boss's hall is sealed until the key is found; one roomy room this side of it waits as an ambush
func _plan_gates() -> void:
	if pit:
		return
	if not cleared and not has_key:
		var cells := _mouths(1)
		var bl := {}
		for c in cells:
			bl[c] = true
		_before_gate = _reach(bl)
		_gate_sets["boss"] = {"cells": cells, "shut": true, "body": null}
	else:
		_before_gate = _reach({})
	if opened.has(-2):
		return                                       # its ambush was beaten on an earlier visit
	var cands: Array = []
	for i in range(2, rooms.size()):
		var r: Rect2i = rooms[i]
		if r.size.x >= 8 and r.size.y >= 6 and _before_gate.has(_mid(i)):
			cands.append(i)
	if cands.size() >= 2:                            # (never the only room on the way)
		ambush_room = 6 if 6 in cands else cands[0]
		_gate_sets["ambush"] = {"cells": _mouths(ambush_room), "shut": false, "body": null}


func _shut(nm: String) -> void:
	var g: Dictionary = _gate_sets[nm]
	if g["shut"]:
		return
	g["shut"] = true
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	for c in g["cells"]:
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(T, T)
		cs.shape = rs
		cs.position = (Vector2(c) + Vector2(0.5, 0.5)) * T
		b.add_child(cs)
		_gate_cells[c] = true
	add_child(b)
	g["body"] = b
	_gate_n.queue_redraw()


func _open_gate(nm: String) -> void:
	if not _gate_sets.has(nm):
		return
	var g: Dictionary = _gate_sets[nm]
	if not g["shut"]:
		return
	g["shut"] = false
	if g["body"] != null and is_instance_valid(g["body"]):
		g["body"].queue_free()
	g["body"] = null
	for c in g["cells"]:
		_gate_cells.erase(c)
		main.combat.burst(Vector2(c) * T + Vector2(T * 0.5, T * 0.5) + position, Color(0.6, 0.55, 0.5), 4, 14.0, true)
	main.combat.trauma = minf(1.0, main.combat.trauma + 0.3)
	_gate_n.queue_redraw()


func _draw_gates() -> void:
	var n := _gate_n
	for nm in _gate_sets:
		var g: Dictionary = _gate_sets[nm]
		if not g["shut"]:
			continue
		var cells: Array = g["cells"]
		for cell in cells:
			var o := Vector2(cell) * T
			n.draw_rect(Rect2(o + Vector2(0, -14), Vector2(T, 5)), Color(0.16, 0.14, 0.15))
			for k in 4:
				var x := o.x + 4.0 + k * 8.0
				n.draw_rect(Rect2(Vector2(x, o.y - 10.0), Vector2(4, T + 6.0)), Color(0.36, 0.33, 0.35))
				n.draw_line(Vector2(x + 0.5, o.y - 10.0), Vector2(x + 0.5, o.y + T - 5.0), Color(0.8, 0.74, 0.66), 1.0)
			n.draw_rect(Rect2(o + Vector2(0, T * 0.42), Vector2(T, 3)), Color(0.2, 0.18, 0.19))
		if nm == "boss" and not cells.is_empty():            # the lock the key opens
			var mid: Vector2 = (Vector2(cells[cells.size() / 2]) + Vector2(0.5, 0.45)) * T
			n.draw_arc(mid + Vector2(0, -6), 5.0, PI, TAU, 10, Color(0.95, 0.78, 0.3), 2.0)
			n.draw_rect(Rect2(mid + Vector2(-7, -6), Vector2(14, 11)), Color(0.95, 0.75, 0.25))
			n.draw_circle(mid + Vector2(0, -1), 1.8, Color(0.2, 0.12, 0.05))


## the Ember shrine, against a back wall of a room this side of the gate
func _shrine() -> void:
	if pit:
		return
	var cands: Array = []
	for i in range(2, rooms.size()):
		if i != ambush_room and _before_gate.has(_mid(i)):
			cands.append(i)
	if cands.is_empty():
		return
	var c := Vector2i(-1, -1)                         # a back wall if one is free, else a side, else any room's corner
	var first: int = maxi(0,cands.find(last_hall-1))
	for where in ["back", "side", "corner"]:
		for k in cands.size():
			c = _spot(cands[(first + k) % cands.size()], where)
			if c.x >= 0:
				break
		if c.x >= 0:
			break
	if c.x < 0:
		return
	_take(c)
	var at := Vector2((c.x + 0.5) * T, (c.y + 1) * T - 4.0)
	var sn := Shrine.new()
	sn.glow = _glow
	sn.position = at + position
	actors.add_child(sn)
	shrine_node = sn
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(20, 12)
	cs.shape = rs
	cs.position = at + Vector2(0, -6)
	_bodies.add_child(cs)
	lights.append([at + Vector2(0, -12), 160.0, Color(0.5, 0.85, 1.0), 0.9, 0.08])


## spike bands across rooms (they rise in a wave: time the crossing, or dash) and flame vents in the top walls
func _place_traps() -> void:
	if pit:
		return
	for i in range(1, rooms.size()):
		if i in [6,last_hall-1]: continue
		if i == 1 and (not dread or myth>=0):
			continue
		var r: Rect2i = rooms[i]
		if i != 1 and _rng.randf() < (0.5 if not dread else 0.65):
			var horiz := r.size.x >= r.size.y
			var mid := (r.position.y + r.size.y / 2) if horiz else (r.position.x + r.size.x / 2)
			var a0 := r.position.x if horiz else r.position.y
			var a1 := r.end.x if horiz else r.end.y
			for a in range(a0, a1):
				var cc := Vector2i(a, mid) if horiz else Vector2i(mid, a)
				if _used.has(cc):
					continue
				traps.append({"k": "spikes", "c": cc, "ph": float(a1 - a) * 0.2, "per": 3.0, "hit": -1, "room": i})
				_used[cc] = true
		if _rng.randf() < (0.45 if not dread else 0.7) or (i == 1 and dread):
			var xs: Array = []
			for x in range(r.position.x + 1, r.end.x - 1):
				if not is_floor(x, r.position.y - 1) and not _used.has(Vector2i(x, r.position.y)):
					xs.append(x)
			var n := 1 + _rng.randi() % (3 if dread else 2)
			for k in n:
				if xs.is_empty():
					break
				var x: int = xs[_rng.randi() % xs.size()]
				xs.erase(x)
				xs.erase(x - 1)
				xs.erase(x + 1)
				var ln := 0
				while ln < 4 and is_floor(x, r.position.y + ln):
					ln += 1
				if ln < 3:
					continue
				var L := [Vector2((x + 0.5) * T, (r.position.y + 2) * T), 150.0, Color(1.0, 0.5, 0.2), 0.0, 0.1]
				lights.append(L)
				traps.append({"k": "flame", "c": Vector2i(x, r.position.y), "len": ln, "ph": _rng.randf() * 3.6, "per": 3.6,
					"hit": -9.0, "L": L, "room": i})


## Claude, 2026-12-10: an ember cask at a spot (local): it stops feet until it bursts
func _cask(at: Vector2, kind := "cask"):
	var c = load("res://hazard.gd").new()
	c.combat = main.combat
	c.kind = kind
	c.position = (at + position).round()
	actors.add_child(c)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(20.0, 12.0)
	cs.shape = rs
	cs.position = at + Vector2(0, -6)
	_bodies.add_child(cs)
	c.shape = cs
	var gl := [at + Vector2(0, -14), 105.0, Color(1.0, 0.55, 0.25), 0.8, 0.2]   # it glows: seen across a dark room
	if kind == "brazier":
		gl = [at + Vector2(0, -26), 170.0, Color(1.0, 0.6, 0.3), 1.0, 0.3]
	elif kind == "shard":
		gl = [at + Vector2(0, -18), 120.0, Color(0.7, 0.45, 1.0), 0.8, 0.25]
	elif kind == "lever":
		gl = [at + Vector2(0, -16), 70.0, Color(1.0, 0.75, 0.4), 0.5, 0.15]
	lights.append(gl)
	c.glow_in = lights
	c.glow_l = gl
	casks.append(c)
	return c


## casks in six rooms of ten: one, or two or three side by side (its own dice, so nothing else in the place moves)
func _casks() -> void:
	if pit:
		return
	var rg := RandomNumberGenerator.new()
	rg.seed = seed_n * 31 + 7
	for i in range(1, rooms.size()):
		var r: Rect2i = rooms[i]
		if domain>=0 and i in [0,1]: continue
		if i==1 and myth>=0:
			for side in [-1,1]:
				lights.append([room_centre(1)+Vector2(side*133,-70),270.,Color(Myths.HUES[myth]).lightened(.35),.85,.06])
			continue
		if i == 1 and place_name == Widow.CAVE:
			continue
		if i in [6,last_hall-1]: continue
		if rg.randf() > 0.6 or r.size.x < 5 or r.size.y < 5:
			continue
		var first := Vector2i(-1, -1)
		for k in 1 + rg.randi() % 3:
			for t in 12:
				var c := Vector2i(rg.randi_range(r.position.x + 1, r.end.x - 2), rg.randi_range(r.position.y + 1, r.end.y - 2))
				if k > 0:
					c = first + Vector2i(rg.randi_range(-1, 1), rg.randi_range(-1, 1))
				if _used.has(c) or c.x <= r.position.x or c.x >= r.end.x - 1 or c.y <= r.position.y or c.y >= r.end.y - 1:
					continue
				_used[c] = true
				if k == 0:
					first = c
				_cask((Vector2(c) + Vector2(0.5, 0.75)) * T)
				break
			if first.x < 0:
				break
	# Claude, 2026-12-10: and in four rooms of ten a brazier to knock over or a Gloam shard to ring
	for i in range(1, rooms.size()):
		var r: Rect2i = rooms[i]
		if rg.randf() > 0.4 or r.size.x < 5 or r.size.y < 5:
			continue
		var what := "brazier" if rg.randf() < 0.6 else "shard"
		for t in 12:
			var c := Vector2i(rg.randi_range(r.position.x + 1, r.end.x - 2), rg.randi_range(r.position.y + 1, r.end.y - 2))
			if _used.has(c):
				continue
			_used[c] = true
			_cask((Vector2(c) + Vector2(0.5, 0.75)) * T, what)
			break
	# Claude, 2026-12-10: and a lever in three of four rooms that have traps: thrown, it slams them all at once
	var trapped := {}
	for t in traps:
		trapped[int(t.get("room", -1))] = true
	for i in range(1, rooms.size()):
		if not trapped.has(i) or rg.randf() > 0.75:
			continue
		var r: Rect2i = rooms[i]
		for t in 16:
			var c := Vector2i(rg.randi_range(r.position.x + 1, r.end.x - 2), rg.randi_range(r.position.y + 1, r.end.y - 2))
			if _used.has(c) or _used.has(c + Vector2i(0, -1)):   # not on a plate, nor right under one
				continue
			_used[c] = true
			var lv = _cask((Vector2(c) + Vector2(0.5, 0.75)) * T, "lever")
			lv.on_pull = lever_pulled.bind(i)
			lv.set_meta("room", i)
			break


## Claude, 2026-12-10: where a trap is in its rhythm (seconds into its period). A thrown lever holds its room's
## traps up for SLAM seconds, then down for STILL more.
func _trap_u(t: Dictionary) -> float:
	var room := int(t.get("room", -1))
	if _clock < float(_slam.get(room, -1.0)):
		return 2.3 if t["k"] == "spikes" else 3.0
	if _clock < float(_still.get(room, -1.0)):
		return 0.0
	return fmod(_clock + float(t["ph"]), float(t["per"]))


## a lever in room `room` was thrown: every spike plate and flame vent there fires at once. Foes standing on them
## lose a share of their health and are stunned; then the room's traps lie still, so it is also a safe way across.
func lever_pulled(room: int) -> void:
	_slam[room] = _clock + SLAM
	_still[room] = _clock + SLAM + STILL
	var c = main.combat
	var caught := {}
	for t in traps:
		if int(t.get("room", -1)) != room:
			continue
		var cell: Vector2i = t["c"]
		var rect := Rect2(Vector2(cell) * T, Vector2(T, T))
		if t["k"] == "flame":
			rect = Rect2(Vector2(cell.x * T + 2.0, cell.y * T - 6.0), Vector2(T - 4.0, float(t["len"]) * T + 6.0))
		rect.position += position
		for e in c.enemies:
			if is_instance_valid(e) and not e.dead and not caught.has(e) and rect.grow(float(e.radius) * 0.6).has_point(e.global_position):
				caught[e] = true
	for e in caught:
		var share := 0.05 if e.boss else (0.12 if (e.elite or e.has_meta("chief")) else 0.3)
		c.dot(e, maxf(4.0, roundf(e.hp_max * share)), Color(0.9, 0.9, 0.95))
		if is_instance_valid(e) and not e.dead:
			e.afflict("stun", 1.2)
	c.sfx("boom", 1.4, -3.0)
	c.trauma = maxf(c.trauma, 0.35)
	c.number(main.hero.global_position + Vector2(0, -96), "THE TRAPS SLAM" if caught.is_empty() else "THE TRAPS SLAM - %d caught" % caught.size(),
		Color(1.0, 0.85, 0.5), true)


## Claude, 2026-12-10: PITS. In four rooms of ten that are big enough, a hole two or three tiles wide, two tiles clear
## of every wall so there is always a way round. Walk into one and you fall: a sixth of your health, and you climb out
## where you last stood. A dash carries you over. Foes walk round them - but a blow that throws a foe (a heavy blow,
## a charge, a blast) slides it in: a plain foe is gone, an elite loses two fifths of its health and crawls out stunned.
## Lords and flying things do not fall. Its own dice, so nothing else in the place moves.
func _chasms() -> void:
	if pit:
		return
	var rg := RandomNumberGenerator.new()
	rg.seed = seed_n * 53 + 11
	var keep: Array = []
	for ch in chests:
		if is_instance_valid(ch[0]):
			keep.append(ch[0].position - position)
	if shrine_node != null and is_instance_valid(shrine_node):
		keep.append(shrine_node.position - position)
	for i in range(2, rooms.size()):
		var r: Rect2i = rooms[i]
		if i in [6,last_hall-1,last_hall-2,ambush_room]: continue
		if r.size.x < 8 or r.size.y < 7 or rg.randf() > 0.4:
			continue
		for t in 12:
			var w := 2 + rg.randi() % 2
			var h := 2
			if rg.randf() < 0.3:
				w = 2
				h = 3
			if r.end.x - 2 - w < r.position.x + 2 or r.end.y - 2 - h < r.position.y + 3:
				break
			var x := rg.randi_range(r.position.x + 2, r.end.x - 2 - w)
			var y := rg.randi_range(r.position.y + 3, r.end.y - 2 - h)
			var ok := true
			for yy in range(y - 1, y + h + 1):
				for xx in range(x - 1, x + w + 1):
					var cc := Vector2i(xx, yy)
					if not is_floor(xx, yy) or _gate_cells.has(cc) or _used.has(cc):
						ok = false
			var px := Rect2(Vector2(x, y) * T, Vector2(w, h) * T)
			for kp in keep:
				if px.grow(2.5 * T).has_point(kp):
					ok = false
			if not ok:
				continue
			var rr := Rect2i(x, y, w, h)
			chasms.append(rr)
			for yy in range(y, y + h):
				for xx in range(x, x + w):
					_chasm_cells[Vector2i(xx, yy)] = true
					_used[Vector2i(xx, yy)] = true
			lights.append([px.get_center(), 120.0, Color(1.0, 0.45, 0.2), 0.45, 0.12])
			break


## the nearest spot just outside a pit
func _chasm_edge(px: Rect2, q: Vector2) -> Vector2:
	var g := px.grow(13.0)
	var d := [q.x - g.position.x, g.end.x - q.x, q.y - g.position.y, g.end.y - q.y]
	var m := 0
	for i in 4:
		if d[i] < d[m]:
			m = i
	if m == 0:
		return Vector2(g.position.x, q.y)
	if m == 1:
		return Vector2(g.end.x, q.y)
	if m == 2:
		return Vector2(q.x, g.position.y)
	return Vector2(q.x, g.end.y)


func _chasm_step(hl: Vector2) -> void:
	var c = main.combat
	var hero = main.hero
	var in_one := false
	var near := false
	for r in chasms:
		var px := Rect2(Vector2(r.position) * T, Vector2(r.size) * T)
		if px.grow(-7.0).has_point(hl):
			in_one = true
		if px.grow(12.0).has_point(hl):
			near = true
		for e in c.enemies.duplicate():
			if not is_instance_valid(e) or e.dead or e.get("_fly") == true:
				continue
			var q: Vector2 = e.global_position - position
			if not px.grow(-4.0).has_point(q):
				continue
			var thrown: bool = (e.get("_kb") as Vector2).length() > 25.0 if e.get("_kb") != null else false
			e.global_position = position + _chasm_edge(px, q)       # at the rim: what it drops can be picked up
			if e.boss or not thrown:
				continue
			e.set("_kb", Vector2.ZERO)
			chasm_kills += 1
			c.number(e.global_position + Vector2(0, -float(e.body_h) - 20.0), "INTO THE PIT", Color(1.0, 0.8, 0.4), true)
			c.sfx("boom", 0.7, -6.0)
			c.trauma = maxf(c.trauma, 0.3)
			if e.elite or e.has_meta("chief"):
				c.dot(e, maxf(6.0, roundf(float(e.hp_max) * 0.4)), Color(1.0, 0.7, 0.4))
				if is_instance_valid(e) and not e.dead:
					e.afflict("stun", 1.6)
			else:
				c.dot(e, float(e.hp) + 1.0, Color(1.0, 0.7, 0.4))
	if not near:
		_chasm_safe = hl
	if in_one and not hero.dashing() and hero._since_dash > 0.15 and _clock > _chasm_until and c.hp > 0.0:   # Claude, 2026-12-11: a dash's last stride still carries
		_chasm_until = _clock + 1.0
		chasm_falls += 1
		if _chasm_safe == Vector2.ZERO:
			_chasm_safe = entry()
		hero.global_position = position + _chasm_safe
		hero.velocity = Vector2.ZERO
		c.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 0.45)
		c.number(hero.global_position + Vector2(0, -96), "YOU FALL", Color(1.0, 0.5, 0.4), true)
		c.sfx("boom", 0.6, -4.0)
		c.hurt_hero(maxf(5.0, roundf(float(c.hp_max) * 0.16)), hero.global_position + Vector2(0, 20))
		if not _chasm_told:
			_chasm_told = true
			main._say("You drop into the dark and haul yourself out, bruised. A dash clears a pit - and a heavy blow can throw a foe into one.")
			if main.play != null and main.play.get("tutor") != null:
				main.play.tutor.tip("chasm")


func _trap_dmg() -> float:
	return 9.0 * (1.0 + 0.07 * (level - 1)) * (1.25 if dread else 1.0)


func _draw_traps() -> void:
	var n := _trap_n
	for r in chasms:                                 # Claude, 2026-12-10: a pit: its far wall lit from below, embers deep down
		var o2 := Vector2(r.position) * T
		var s2 := Vector2(r.size) * T
		n.draw_rect(Rect2(o2, s2), Color(0.02, 0.015, 0.03))
		for k in 6:
			n.draw_rect(Rect2(o2 + Vector2(0, k * 4.0), Vector2(s2.x, 4.0)), Color(0.24 - k * 0.036, 0.17 - k * 0.026, 0.15 - k * 0.022))
		for k in 4:
			var ins := 6.0 + k * 6.0
			n.draw_rect(Rect2(o2 + Vector2(ins, s2.y * 0.5 + k * 3.0), Vector2(s2.x - ins * 2.0, s2.y * 0.42 - k * 6.0)), Color(1.0, 0.42, 0.12, 0.05))
		n.draw_rect(Rect2(o2, s2), Color(0.5, 0.45, 0.42), false, 2.0)
		n.draw_rect(Rect2(o2 + Vector2(2, 2), s2 - Vector2(4, 4)), Color(0.0, 0.0, 0.0, 0.7), false, 2.0)
	for t in traps:
		var cell: Vector2i = t["c"]
		var u := _trap_u(t)
		var o := Vector2(cell) * T
		if t["k"] == "spikes":
			n.draw_rect(Rect2(o + Vector2(2, 2), Vector2(T - 4, T - 4)), Color(0.13, 0.11, 0.12))
			n.draw_rect(Rect2(o + Vector2(2, 2), Vector2(T - 4, T - 4)), Color(0.32, 0.28, 0.28), false, 1.0)
			var h := 0.0
			if u >= 2.1:
				h = 13.0
			elif u >= 1.6:
				h = 3.5
			for gy in 3:
				for gx in 3:
					var b := o + Vector2(7 + gx * 9, 11 + gy * 8)
					n.draw_circle(b, 2.0, Color(0.04, 0.03, 0.04))
					if h > 0.0:
						var pts := PackedVector2Array([b + Vector2(-2.6, 0), b + Vector2(0, -h), b + Vector2(2.6, 0)])
						n.draw_colored_polygon(pts, Color(0.8, 0.8, 0.84) if h > 5.0 else Color(0.55, 0.53, 0.52))
						if h > 5.0:
							n.draw_line(b + Vector2(0, -h), b + Vector2(-2.6, 0), Color(1.0, 1.0, 1.0, 0.7), 1.0)
		else:
			var v := o + Vector2(T * 0.5, -6)                   # the vent in the wall's face, glowing as it wakes
			var hot := 0.0 if u < 2.0 else (0.5 if u < 2.6 else 1.0)
			n.draw_rect(Rect2(o + Vector2(6, 0), Vector2(T - 12, float(t["len"]) * T)), Color(0.0, 0.0, 0.0, 0.2))
			n.draw_rect(Rect2(v + Vector2(-10, -7), Vector2(20, 10)), Color(0.07, 0.05, 0.05))
			for k in 3:
				n.draw_line(v + Vector2(-6 + k * 6, -6), v + Vector2(-6 + k * 6, 2),
					Color(0.3 + 0.7 * hot, 0.22 + 0.35 * hot, 0.18, 1.0), 2.0)


func _draw_fire() -> void:
	var n := _fire_n
	for t in traps:
		if t["k"] != "flame":
			continue
		var u := _trap_u(t)
		if u < 2.0:
			continue
		var cell: Vector2i = t["c"]
		var top := Vector2((cell.x + 0.5) * T, cell.y * T - 4.0)
		if u < 2.6:                                       # the warning: embers spit from the vent
			for k in 4:
				var p := top + Vector2(sin(_clock * 17.0 + k * 2.1) * 6.0, 2.0 + fmod(_clock * 60.0 + k * 9.0, 22.0))
				n.draw_texture_rect(_glow, Rect2(p - Vector2(5, 5), Vector2(10, 10)), false, Color(1.0, 0.5, 0.2, 0.7))
			continue
		var ln := float(t["len"]) * T
		var w := 1.0 - clampf((u - 3.35) / 0.25, 0.0, 1.0)
		var y := 0.0
		while y < ln:
			var f := y / ln
			var sz := T * (1.3 + 0.9 * f) * (0.85 + 0.15 * sin(_clock * 31.0 + y * 0.3)) * w
			var p := top + Vector2(sin(_clock * 23.0 + y * 0.2) * 3.0, y)
			n.draw_texture_rect(_glow, Rect2(p - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(1.0, 0.36 + 0.25 * (1.0 - f), 0.12, 0.75))
			n.draw_texture_rect(_glow, Rect2(p - Vector2(sz, sz) * 0.3, Vector2(sz, sz) * 0.6), false, Color(1.0, 0.75, 0.35, 0.7))
			n.draw_texture_rect(_glow, Rect2(p - Vector2(sz, sz) * 0.14, Vector2(sz, sz) * 0.28), false, Color(1.0, 0.97, 0.8, 0.8))
			y += 8.0


## an elite's affixes (also in its name)
func _affix(e, n: int) -> void:
	if e == null:
		return
	var pool: Array = AFFIXES.duplicate()
	var got := PackedStringArray()
	for k in n:
		var a: String = pool[_rng.randi() % pool.size()]
		pool.erase(a)
		e.add_affix(a)
		got.append(a)
	e.display_name = " ".join(got) + " " + e.display_name


## for critter.gd (a Summoner, a Splitting elite, a boss calling help): more foes, at a world position
func summon(at: Vector2, n: int, lv: int, kind_s := "") -> Array:
	var out: Array = []
	var local := at - position
	for k in n:
		var kk: String = "skel" if kind == "crypt" else main._kind_for(region, k % 3)
		if main.is_elite_kind(kk) or kk in ["gargoyle", "vampire"]:   # Claude, 2026-12-07
			kk = "skel"
		if kind_s != "":                             # Claude, 2026-12-10: a brood's young
			kk = kind_s
		var a := TAU * float(k) / float(n) + _rng.randf()
		var p := local + Vector2(cos(a), sin(a) * 0.7) * (56.0 if kind_s == "" else 26.0)
		if is_blocked(p + position):
			p = local
		var cr = _foe(kk, p, lv, false)
		cr.engage()
		main.combat.bloom(cr.global_position + Vector2(0, -20), 40.0, Color(0.8, 0.3, 1.0), 0.4)
		out.append(cr)
	return out


## for critter.gd: the boss at two thirds (calls help) and at a third (calls help and goes enraged)
func boss_phase(e, n: int) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	if e.get("def") != null:                        # Claude, 2026-12-10: a lord (boss.gd) runs its own phases
		return
	var c = main.combat
	c.number(e.global_position + Vector2(0, -e.body_h - 44), "IT CALLS THE DEEP" if n == 1 else "ENRAGED", Color(1.0, 0.4, 0.3), true)
	c.ring(e.global_position, 170.0, Color(1.0, 0.35, 0.25), 0.6, 10.0)
	c.trauma = minf(1.0, c.trauma + 0.5)
	summon(e.global_position, 3 if dread else 2, level)
	if n >= 2:
		e.spd_mul *= 1.3
		e.cd_mul *= 0.7
		e.dmg *= 1.2
		e.modulate = Color(1.35, 0.72, 0.68)
		main._say("%s is enraged!" % e.display_name)
	else:
		main._say("%s calls for help from the deep!" % e.display_name)


func _drop_key(at: Vector2) -> void:
	var k := KeyN.new()
	k.glow = _glow
	k.position = at + position
	actors.add_child(k)
	key_node = k
	lights.append([at, 110.0, Color(1.0, 0.8, 0.35), 0.8, 0.1])
	main.combat.number(k.position + Vector2(0, -60), "KEY", Color(1.0, 0.85, 0.35), true)
	main._say("The keybearer drops a heavy iron key.")


func _spring_ambush() -> void:
	ambush_state = 1
	_shut("ambush")
	for a in [main.pip, main.ione]:
		if a != null and is_instance_valid(a):
			a.global_position = main.hero.global_position + Vector2(_rng.randf_range(-30.0, 30.0), 24.0)
	main.combat.trauma = minf(1.0, main.combat.trauma + 0.6)
	main.combat.screen_flash(Color(0.5, 0.1, 0.05, 0.35), 0.3)
	main._say("The gates slam shut behind you - an ambush!")
	_wave(1)


func _wave(n: int) -> void:
	ambush_wave = n
	var r: Rect2i = rooms[ambush_room]
	var hl: Vector2 = main.hero.global_position - position
	var count := (4 if n == 1 else 3) + (1 if dread else 0)
	for k in count:
		var p := _cell_in(r)
		for t in 8:
			if p.distance_to(hl) > 3.0 * T:
				break
			p = _cell_in(r)
		var kk: String = main._kind_for(region, _rng.randi() % 3)
		if main.is_elite_kind(kk) or kk in ["gargoyle", "vampire"]:   # Claude, 2026-12-07
			kk = "skel"
		if kind == "crypt" and _rng.randf() < 0.5:
			kk = ["skel", "shade", "zombie", "ghoul"][_rng.randi() % 4]
		var cr = _foe(kk, p, level, false)
		cr.engage()
		ambush_foes.append(cr)
		main.combat.bloom(cr.global_position + Vector2(0, -20), 44.0, Color(1.0, 0.35, 0.25), 0.4)
	if n == 2:
		var ek := "knight" if region in [3, 4, 5, 7, 8, 9, 10] or kind == "crypt" else "ratking"
		var el = _foe(ek, _cell_in(r), level + 1, false)
		_affix(el, 2 if dread else 1)
		el.engage()
		ambush_foes.append(el)
	main.combat.number(main.hero.global_position + Vector2(0, -96), "AMBUSH!" if n == 1 else "SECOND WAVE", Color(1.0, 0.45, 0.3), true)


func _end_ambush() -> void:
	ambush_state = 2
	_open_gate("ambush")
	opened[-2]=true
	main.play.dungeon_flag(place_name, -2)
	var r: Rect2i = rooms[ambush_room]
	_chest(Vector2((r.position.x + r.size.x * 0.5) * T, (r.position.y + r.size.y * 0.5) * T), 50, false)
	main.combat.number(main.hero.global_position + Vector2(0, -96), "AMBUSH BEATEN", Color(1.0, 0.85, 0.4), true)
	main._say("Pip: This hall is safe. Next time, use your lantern at the entrance to come straight here.")


## the traps, the ambush, the key, the shrine, the sealed gate's hint
func _step_more(hl: Vector2) -> String:
	if pit:
		return _pit_step(hl)
	var hint := ""
	var c = main.combat
	var dmg := _trap_dmg()
	if not chasms.is_empty():                        # Claude, 2026-12-10
		_chasm_step(hl)
	for t in traps:
		var per: float = t["per"]
		var u := _trap_u(t)
		var cell: Vector2i = t["c"]
		if t["k"] == "spikes":
			var cyc := floori((_clock + float(t["ph"])) / per)
			if _clock < float(_slam.get(int(t.get("room", -1)), -1.0)):      # a lever's slam bites once, whatever the rhythm
				cyc = -1000 - int(float(_slam[int(t["room"])]) * 10.0)
			if u >= 2.1 and int(t["hit"]) != cyc:
				if Rect2(Vector2(cell) * T + Vector2(4, 4), Vector2(T - 8, T - 8)).has_point(hl):
					t["hit"] = cyc
					c.hurt_hero(dmg, (Vector2(cell) + Vector2(0.5, 0.5)) * T + position)
		else:
			var L: Array = t["L"]
			L[3] = 0.0 if u < 2.0 else (0.35 if u < 2.6 else 1.1)
			if u >= 2.6 and u < 3.5:
				var fr := Rect2(Vector2(cell.x * T + 5.0, cell.y * T - 6.0), Vector2(T - 10.0, float(t["len"]) * T + 6.0))
				if fr.has_point(hl) and _clock - float(t["hit"]) > 0.45:
					t["hit"] = _clock
					c.hurt_hero(dmg * 0.8, Vector2((cell.x + 0.5) * T, cell.y * T) + position)
	if ambush_room >= 0:
		if ambush_state == 0:
			var r: Rect2i = rooms[ambush_room]
			if Rect2((Vector2(r.position) + Vector2(1.5, 1.5)) * T, (Vector2(r.size) - Vector2(3, 3)) * T).has_point(hl):
				_spring_ambush()
		elif ambush_state == 1:
			var alive := 0
			for f in ambush_foes:
				if is_instance_valid(f) and not f.dead:
					alive += 1
			if alive == 0:
				if ambush_wave == 1:
					_wave(2)
				else:
					_end_ambush()
			else:
				hint = "The gates are shut - %d left" % alive
	if key_node != null and is_instance_valid(key_node) and hl.distance_to(key_node.position - position) < 30.0:
		key_node.queue_free()
		key_node = null
		has_key = true
		main.play.dungeon_flag(place_name, -1)
		_open_gate("boss")
		c.number(main.hero.global_position + Vector2(0, -96), "HALL KEY", Color(1.0, 0.85, 0.35), true)
		main._say("The Hall Key! Above, the gate to the boss's hall grinds open.")
	if shrine_node != null and not shrine_used and hl.distance_to(shrine_node.position - position) < 36.0:
		shrine_used = true
		shrine_node.used = true
		c.heal(c.hp_max)
		c.ember = 100.0
		c.honed_t = maxf(c.honed_t, 90.0)
		c.ring(shrine_node.position, 120.0, Color(0.5, 0.9, 1.0), 0.6, 8.0)
		main._say("An Ember shrine: health and Ember restored, and your blade burns hotter (+25% damage, 90 s).")
	if _gate_sets.has("boss") and _gate_sets["boss"]["shut"]:
		for cell in _gate_sets["boss"]["cells"]:
			if hl.distance_to((Vector2(cell) + Vector2(0.5, 0.5)) * T) < 2.4 * T:
				if keybearer != null and is_instance_valid(keybearer) and not keybearer.dead:
					hint = "Sealed. %s carries the key." % keybearer.display_name
				else:
					hint = "Sealed. The key lies where the keybearer fell."
				break
	return hint


class Shrine extends Node2D:
	var glow: Texture2D
	var used := false
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-12, -8, 24, 8), Color(0.2, 0.18, 0.22))
		draw_rect(Rect2(-7, -34, 14, 27), Color(0.32, 0.3, 0.36))
		draw_rect(Rect2(-7, -34, 3, 27), Color(0.46, 0.44, 0.52))
		draw_rect(Rect2(-10, -38, 20, 5), Color(0.26, 0.24, 0.3))
		var a := 0.22 if used else 0.8 + 0.2 * sin(t * 3.0)
		var bob := sin(t * 2.0) * 2.0
		draw_texture_rect(glow, Rect2(-20, -66 + bob, 40, 40), false, Color(0.45, 0.85, 1.0, a))
		draw_circle(Vector2(0, -46 + bob), 6.0, Color(0.7, 0.95, 1.0, 0.3 + a * 0.6))
		draw_circle(Vector2(0, -46 + bob), 3.0, Color(1, 1, 1, a))
		for k in 3:
			draw_rect(Rect2(-2, -30 + k * 8, 4, 3), Color(0.5, 0.9, 1.0, a * 0.8))


class KeyN extends Node2D:
	var glow: Texture2D
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var b := sin(t * 3.0) * 3.0 - 16.0
		var g := Color(1.0, 0.82, 0.3)
		draw_texture_rect(glow, Rect2(-22, b - 22, 44, 44), false, Color(1.0, 0.8, 0.3, 0.7))
		draw_arc(Vector2(-6, b), 5.0, 0.0, TAU, 14, g, 3.0)
		draw_rect(Rect2(-1, b - 1.5, 13, 3), g)
		draw_rect(Rect2(8, b + 1, 2, 5), g)
		draw_rect(Rect2(4, b + 1, 2, 4), g)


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


# ------------------------------------------------------------------------------------------------ the Ember Pit
## Claude, 2026-12-10: waves without end. Step into the hall to begin; between waves there is a breath to drink, to
## leave by the steps, or to stay. Every fifth wave an elite leads; every tenth, a chief. play.gd pays and keeps the best.
func _pit_step(hl: Vector2) -> String:
	var hall := Rect2(Vector2(rooms[1].position) * T, Vector2(rooms[1].size) * T)
	var inside := hall.grow(-T).has_point(hl)
	match pit_state:
		0:
			if inside:
				_pit_wave(pit_wave + 1)
				return ""
			return "The Ember Pit - step into the hall to call wave %d" % (pit_wave + 1)
		1:
			var left := 0
			for f in pit_foes:
				if is_instance_valid(f) and not f.dead:
					left += 1
			if left == 0:
				pit_state = 2
				pit_t = 6.0
				pit_foes.clear()
				main.play.pit_wave_done(pit_wave, level, main.hero.global_position)
				return ""
			return "Wave %d   -   %d left" % [pit_wave, left]
		2:
			pit_t -= get_process_delta_time()
			if not inside:
				pit_state = 0
				return ""
			if pit_t <= 0.0:
				_pit_wave(pit_wave + 1)
				return ""
			return "Wave %d beaten.  The next comes in %d...   (leave by the steps to stop)" % [pit_wave, int(ceil(pit_t))]
	return ""


func _pit_wave(n: int) -> void:
	pit_wave = n
	pit_state = 1
	var r: Rect2i = rooms[1]
	var hl: Vector2 = main.hero.global_position - position
	var lv := level + n / 3
	var land := 1 + ((n - 1) / 2 + seed_n) % 10       # the pit draws its foes from every land in turn
	var count := mini(3 + n / 2, 9)
	casks = casks.filter(func(c): return is_instance_valid(c) and not c.dead)   # Claude, 2026-12-10: three casks a wave
	for k in 3 - casks.size():
		var cp := _cell_in(r)
		for t in 8:
			if cp.distance_to(hl) > 3.0 * T:
				break
			cp = _cell_in(r)
		_cask(cp)
	for k in count:
		var p := _cell_in(r)
		for t in 8:
			if p.distance_to(hl) > 4.0 * T:
				break
			p = _cell_in(r)
		var kk: String = main._kind_for(land, _rng.randi() % 3, n % 2 == 0)
		if k % 3 == 2:
			kk = main.special_for(land, _rng.randi() % 6)
		if main.is_elite_kind(kk) or kk in ["gargoyle", "vampire", "warden"]:
			kk = "skel"
		var cr = _foe(kk, p, lv, false)
		cr.engage()
		pit_foes.append(cr)
		main.combat.bloom(cr.global_position + Vector2(0, -20), 44.0, Color(1.0, 0.45, 0.2), 0.4)
	if n % 10 == 0:
		var ch = _foe(["knight", "werewolf", "lich"][(n / 10) % 3], _cell_in(r), lv + 1, true)
		ch.engage()
		pit_foes.append(ch)
	elif n % 5 == 0:
		var el = _foe(["ratking", "knight", "werewolf", "assassin"][(n / 5) % 4], _cell_in(r), lv + 1, false)
		_affix(el, mini(3, 1 + n / 10))
		el.engage()
		pit_foes.append(el)
	main.combat.number(main.hero.global_position + Vector2(0, -96), "WAVE %d" % n, Color(1.0, 0.6, 0.25), true)
	main.combat.trauma = minf(1.0, main.combat.trauma + 0.3)

