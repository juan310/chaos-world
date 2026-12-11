extends SceneTree
# Claude, 2026-12-10: Solmere's streets in the scratch project (pictures only; the real game is filmed on the PC)
class FakeMain extends Node:
	var play = null
	var combat = null
	var solmere = null
	var lumen = null
	var _under_atlas: Texture2D
	var _under_rects := {}
	var society = null
	var hero: Node2D
	var _city_atlas: Texture2D
	var _city_rects := {}
	var _sheet: Texture2D
	var _meta := {}
	var _int_atlas: Texture2D
	var _int_rects := {}
	var day_n := 1
	var day_t := 0.5
	var _door_cool := 0.0
	var _push_up := false
	var cam_dummy := 0
	func _sky() -> Array:
		var keys := [[0.0, Color(0.30, 0.33, 0.52), 1.0], [0.22, Color(0.34, 0.36, 0.55), 0.95], [0.28, Color(0.92, 0.68, 0.62), 0.35],
			[0.36, Color(0.90, 0.88, 0.88), 0.0], [0.64, Color(0.93, 0.88, 0.80), 0.0], [0.72, Color(0.98, 0.62, 0.48), 0.35],
			[0.80, Color(0.42, 0.40, 0.62), 0.85], [1.0, Color(0.30, 0.33, 0.52), 1.0]]
		for i in keys.size() - 1:
			var a: Array = keys[i]
			var b: Array = keys[i + 1]
			if day_t >= a[0] and day_t <= b[0]:
				var u: float = (day_t - a[0]) / maxf(0.0001, b[0] - a[0])
				return [a[1].lerp(b[1], u), lerpf(a[2], b[2], u)]
		return [Color.WHITE, 0.0]
	var entered := ""
	func city_enter(h, _d) -> void:
		entered = str(h)
	func outside_at() -> Vector2:
		return Vector2.ZERO
class PlayStub extends RefCounted:
	func menu_open() -> bool:
		return false
	func _say(_t: String) -> void:
		pass
class Comb extends RefCounted:
	var props: Array = []

var m: FakeMain
var city
var cam: Camera2D
var f := 0
var plan: Array = []

func _tex(p: String) -> Texture2D:
	var im := Image.load_from_file(ProjectSettings.globalize_path(p))
	return ImageTexture.create_from_image(im)

func _json(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))

func _initialize() -> void:
	RenderingServer.set_default_clear_color(Color(0.1, 0.1, 0.12))
	m = FakeMain.new()
	root.add_child(m)
	m.combat = Comb.new()
	m._city_atlas = _tex("res://assets/city.png")
	m._city_rects = _json("res://assets/city.json")
	m._sheet = _tex("res://assets/sprites.png")
	m._meta = _json("res://assets/sprites.json")
	m._int_atlas = _tex("res://assets/interior.png")
	m._int_rects = _json("res://assets/interior.json")
	m._under_atlas = _tex("res://assets/under.png")
	m._under_rects = _json("res://assets/under.json")
	var sol = load("res://lumen.gd").new()
	sol.main = m
	m.add_child(sol)
	m.lumen = sol
	m.hero = Node2D.new()
	var hs := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = m._sheet
	var hr: Array = m._meta["hero_down"]
	at.region = Rect2(hr[0], hr[1], hr[2], hr[3])
	hs.texture = at
	hs.centered = false
	hs.offset = Vector2(-hr[2] * 0.5, -hr[3] + 2)
	m.hero.add_child(hs)
	city = load("res://deepcity.gd").new()
	m.add_child(city)
	city.setup(m)
	print("city ok ", city.ok)
	city.shown(true)
	city.actors.add_child(m.hero)
	cam = Camera2D.new()
	m.add_child(cam)
	cam.make_current()
	for k in m.lumen.ESTATE_ORDER:
		m.lumen.own[k] = {"use": "empty", "furn": 0, "from": 0, "who": ""}
	m.play = PlayStub.new()
	city.play = m.play
	body = CharacterBody2D.new()
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = float(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 10.0
	cs.shape = sh
	body.add_child(cs)
	body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	city.add_child(body)
	m.hero = body
	print("proxy hero radius ", sh.radius)

var body: CharacterBody2D
var door_i := 0
var dt := 0
var dist := {}
var seed_t := Vector2i.ZERO
var ok_n := 0
var bad_n := 0
var warm := 0

func _tile_ok(c: Vector2i) -> bool:
	return city.walkable((Vector2(c) + Vector2(0.5, 0.5)) * 32.0)

func _process(delta: float) -> bool:
	warm += 1
	if warm < 6:
		return false
	if door_i >= city.doors.size():
		print("DOORS walked: ", ok_n, " ok, ", bad_n, " failed, of ", city.doors.size())
		return true
	var d: Array = city.doors[door_i]
	var zone: Rect2 = d[0]
	if dist.is_empty():
		var goal := Vector2i(int(floor(zone.get_center().x / 32.0)), int(floor((zone.end.y - 6.0) / 32.0)))
		var seed_tile := goal
		if not _tile_ok(goal):
			var found := false
			for rr in range(1, 4):
				for dy in range(-rr, rr + 1):
					for dx in range(-rr, rr + 1):
						var c := goal + Vector2i(dx, dy)
						if not found and _tile_ok(c):
							seed_tile = c
							found = true
		var dd := {seed_tile: 0}
		var q: Array = [seed_tile]
		var far := seed_tile
		while not q.is_empty():
			var c: Vector2i = q.pop_front()
			for o in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
				var n: Vector2i = c + o
				if dd.has(n) or not _tile_ok(n):
					continue
				dd[n] = int(dd[c]) + 1
				q.append(n)
				if int(dd[n]) <= 9:
					far = n
		dist = dd
		seed_t = seed_tile
		body.position = (Vector2(far) + Vector2(0.5, 0.5)) * 32.0
		m.entered = ""
		dt = 0
		return false
	dt += 1
	var loc: Vector2 = body.position
	var here := Vector2i(int(floor(loc.x / 32.0)), int(floor(loc.y / 32.0)))
	var best := here
	var bd: int = int(dist.get(here, 9999))
	for o in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
		var n2: Vector2i = here + o
		if dist.has(n2) and int(dist[n2]) < bd:
			bd = int(dist[n2])
			best = n2
	var v := Vector2.ZERO
	if here == seed_t or bd == 0:
		v = Vector2(0, -1)
		m._push_up = true
	else:
		v = ((Vector2(best) + Vector2(0.5, 0.5)) * 32.0 - loc).normalized()
		m._push_up = false
	body.move_and_collide(v * 210.0 * (1.0 / 60.0))
	m._door_cool = 0.0
	city.step(1.0 / 60.0)
	if m.entered != "":
		ok_n += 1
		print("ok   ", d[1], "  (", dt, " frames)")
		door_i += 1
		dist = {}
		return false
	if dt > 600:
		bad_n += 1
		print("FAIL ", d[1], " stuck at ", body.position / 32.0, " zone ", zone, " push=", m._push_up)
		door_i += 1
		dist = {}
	return false
