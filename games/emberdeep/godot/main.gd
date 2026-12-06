extends Node2D
## Claude, 2026-12-06: Emberdeep - the Ashen World. The open world Sir asked for ("a huge open world map with
## dungeons, towns, cities, ports and buildable bases ... alive and beautiful, dark at the same time"), made by
## continent.py + build_world.py with SightForge Studio and streamed by SightForge's sf_world.gd.
##   * the world: 2048 x 2048 tiles of 32 px, nine regions round the Maw plus two island chains, every town, city,
##     port, castle, crypt, dungeon mouth, beacon and lair standing at its place
##   * the hero (hero.gd) with Pip and Sister Ione (follower.gd); creatures at the world's spawn spots (critter.gd)
##   * lava that glows and moves, frozen lakes, the Gloam (darkness that thickens toward the Maw), a day and night
##     cycle, lights in every settlement, a lantern for the hero, region banners, place names, the minimap
##   * the air of every region (snow, ash, embers, leaves, fireflies, spores, mist, rain), and trees and buildings
##     that let you see the party through them
## Keys: WASD / arrows walk, Shift runs, Space dashes, mouse wheel or +/- zooms, M map, L lantern, T time, F3 info.
## Pad: left stick walks, A dashes, RB runs.
## Film (for checks and pictures): godot --path <project> -- film <shots folder>   prints ED_FILM {json}, quits.

const World = preload("res://sf_world.gd")
const Minimap = preload("res://sf_minimap.gd")
const Hero = preload("res://hero.gd")
const Follower = preload("res://follower.gd")
const Critter = preload("res://critter.gd")
const DIR := "res://world/ashen_world/"
const DAY_LEN := 600.0
const ZOOMS := [0.25, 0.5, 1.0, 2.0, 3.0]
const MAX_CRITTERS := 40
const MAX_LIGHTS := 64

const OVERLAY_SHADER := """shader_type canvas_item;
// Emberdeep's lava and ice over SightForge's ground: soft wandering edges, lava that pulses and creeps
uniform sampler2D lava_mask : filter_linear, repeat_disable;
uniform sampler2D ice_mask : filter_linear, repeat_disable;
uniform sampler2D lava_tex : filter_nearest, repeat_enable;
uniform sampler2D ice_tex : filter_nearest, repeat_enable;
uniform sampler2D wob : filter_linear, repeat_enable;
uniform vec2 size_tiles = vec2(2048.0);
uniform float tile_px = 32.0;
uniform float tex_tiles = 4.0;
void fragment() {
	vec2 p = UV * size_tiles;
	vec2 ps = (floor(p * tile_px) + 0.5) / tile_px;
	vec2 n = texture(wob, ps * 0.11).rg - 0.5;
	vec2 q = (ps + n * 0.9) / size_tiles;
	float lv = texture(lava_mask, q).r;
	float ic = texture(ice_mask, q).r;
	float la = smoothstep(0.32, 0.55, lv);
	float ia = smoothstep(0.32, 0.55, ic);
	vec4 col = vec4(0.0);
	if (ia > 0.0) {
		vec3 c = texture(ice_tex, ps / tex_tiles).rgb;
		c = mix(c, vec3(0.80, 0.90, 1.0), 0.18);
		if (ic < 0.62) c *= 1.18;
		col = vec4(c, ia * 0.94);
	}
	if (la > 0.0) {
		vec2 uv = ps / tex_tiles + vec2(sin(TIME * 0.35 + ps.y * 0.45), cos(TIME * 0.3 + ps.x * 0.45)) * 0.035 + vec2(TIME * 0.006, 0.0);
		vec3 c = texture(lava_tex, uv).rgb;
		float pulse = 0.88 + 0.12 * sin(TIME * 2.1 + ps.x * 0.7 + ps.y * 0.5);
		c = c * pulse * 1.2 + vec3(0.10, 0.03, 0.0);
		c = mix(vec3(0.07, 0.045, 0.04), c, smoothstep(0.34, 0.7, lv));
		col = vec4(c, la);
	}
	COLOR = col;
}
"""

const DARK_SHADER := """shader_type canvas_item;
render_mode blend_mul;
// the light of the world, multiplied over everything: the day's colour, the Gloam's darkness (thickest toward the
// Maw), the glow of lava, and the lights of towns, beacons, lanterns - in bands, like the pixel art it lies on
uniform sampler2D gloam : filter_linear, repeat_disable;
uniform sampler2D glow : filter_linear, repeat_disable;
uniform vec2 size_tiles = vec2(2048.0);
uniform float tile_px = 32.0;
uniform vec3 ambient = vec3(1.0);
uniform float night = 0.0;
uniform int nlights = 0;
uniform vec4 lights[64];
uniform vec4 lcols[64];
void fragment() {
	vec2 p = UV * size_tiles;
	vec2 wp = (floor(p * tile_px) + 0.5);
	float g = texture(gloam, UV).r;
	vec3 base = ambient * mix(vec3(1.0), vec3(0.40, 0.34, 0.52), g);
	vec3 add = vec3(0.0);
	for (int i = 0; i < nlights; i++) {
		vec4 L = lights[i];
		float d = distance(wp, L.xy);
		float a = 1.0 - smoothstep(L.z * 0.15, L.z, d);
		add += lcols[i].rgb * a * a * L.w;
	}
	float gl = texture(glow, UV).r;
	add += vec3(1.0, 0.42, 0.12) * gl * 1.4;
	float dark = max(night, g);
	vec3 col = base + add * smoothstep(0.25, 0.85, dark);      // lights show only once it is dark
	col = floor(min(col, vec3(0.94)) * 12.0 + 0.5) / 12.0;    // and never wash the ground out to white
	// the edges of the screen sink into the dark (more at night)
	float vg = smoothstep(0.85, 0.30, distance(SCREEN_UV, vec2(0.5)));
	col *= mix(0.78 - 0.16 * dark, 1.0, vg);
	COLOR = vec4(min(col, vec3(1.0)), 1.0);
}
"""

var world: Node2D
var hero
var pip
var ione
var cam: Camera2D
var minimap: Control
var ed: Dictionary = {}
var T := 32.0
var size_tiles := Vector2(2048, 2048)
var region_img: Image
var day_t := 0.30
var zoom_i := 3
var _dark_mat: ShaderMaterial
var _lights: Array = []           # [pos, radius px, colour, strength, flicker]
var _sheet: Texture2D
var _meta: Dictionary
var _critters := {}               # spawn key -> critter node
var _spawn_t := 0.0
var _light_t := 0.0
var _region := -1
var _region_t := 0.0
var _banner: Label
var _banner_sub: Label
var _hud: Label
var _note: Label
var _note_until := 0.0
var _labels: Control
var _label_nodes := {}
var _big_map := false
var _show_info := false
var _ready_done := false
var _film := false
var _shots_dir := ""
var _film_list: Array = []
var _film_i := -1
var _film_wait := 0
var _film_out: Array = []
var _fps_acc: Array = []
var _tall := {}                   # cell -> trees and buildings there (Sprite2D), for seeing the party through them
var _faded := {}                  # Sprite2D -> true while see-through
var _see_t := 0.0
var _sweep_t := 10.0
var _air := {}                    # name -> CPUParticles2D
var _air_t := 0.0
var _gloam_img: Image
var _blights := {}                # cell -> [[pos, radius, colour, strength, flicker, building node]]: lit windows
var _edge: Control                # glows at the screen's edge toward beacons, towns and dungeons out of sight
var _edge_marks: Array = []
var _edge_t := 0.0
## the light a building gives at night: [radius px, colour, strength, flicker, height share]
const WINDOW := {"h_house": [70.0, Color(1.0, 0.74, 0.42), 0.8, 0.08, 0.4], "h_stonehouse": [70.0, Color(1.0, 0.74, 0.42), 0.8, 0.08, 0.4],
	"h_stilt": [65.0, Color(1.0, 0.76, 0.45), 0.75, 0.1, 0.45], "h_tent": [55.0, Color(1.0, 0.62, 0.3), 0.75, 0.15, 0.3],
	"h_tavern": [115.0, Color(1.0, 0.72, 0.38), 1.0, 0.1, 0.35], "h_smithy": [105.0, Color(1.0, 0.48, 0.18), 1.0, 0.2, 0.3],
	"h_chapel": [95.0, Color(1.0, 0.9, 0.66), 0.85, 0.04, 0.45], "h_keep": [140.0, Color(1.0, 0.7, 0.45), 0.9, 0.06, 0.3],
	"h_tower": [70.0, Color(1.0, 0.7, 0.45), 0.8, 0.08, 0.6], "h_stall": [55.0, Color(1.0, 0.8, 0.5), 0.7, 0.1, 0.3],
	"h_ship": [80.0, Color(1.0, 0.8, 0.5), 0.8, 0.12, 0.5], "h_dock": [55.0, Color(1.0, 0.78, 0.48), 0.7, 0.12, 0.6],
	"h_beacon": [150.0, Color(1.0, 0.55, 0.22), 1.0, 0.15, 0.6], "h_crypt": [85.0, Color(0.55, 1.0, 0.7), 0.8, 0.08, 0.3],
	"h_cave": [80.0, Color(0.72, 0.4, 1.0), 0.8, 0.08, 0.3], "h_lighthouse": [90.0, Color(1.0, 0.92, 0.7), 1.0, 0.05, 0.85]}
## what glows at the screen's edge, and in what colour
const EDGE := {"beacon": Color(1.0, 0.55, 0.2), "city": Color(1.0, 0.84, 0.5), "town": Color(1.0, 0.84, 0.5),
	"port": Color(0.75, 0.9, 1.0), "castle": Color(0.95, 0.9, 1.0), "dungeon": Color(0.72, 0.45, 1.0),
	"crypt": Color(0.55, 1.0, 0.7), "lighthouse": Color(1.0, 0.95, 0.75), "shrine": Color(0.45, 1.0, 0.95)}
const SEE_CELL := 256.0
## the air of each region: [Cinderfall Vale, Mirewood, Saltgrave Coast, Hollowpeak, Ashen Waste, Thornreach,
## Hollow Capital, the Maw, Skyrift Isles, Sunken Isles]
const AIR := {1: ["leaves", "fireflies"], 2: ["spores", "mist", "fireflies_green"], 3: ["drizzle", "mist_sea"], 4: ["snow"],
	5: ["ash", "embers"], 6: ["leaves", "spores", "fireflies"], 7: ["dust", "ash_light"], 8: ["ash", "embers_rise"],
	9: ["snow_wind"], 10: ["rain", "mist_sea"]}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() >= 1 and a[0] == "film":
		_film = true
		_shots_dir = a[1] if a.size() > 1 else OS.get_user_data_dir()
	ed = JSON.parse_string(FileAccess.get_file_as_string(DIR + "emberdeep_world.json"))
	_sheet = load("res://assets/sprites.png")
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	world = World.new()
	world.world_file = DIR + "ashen_world.sfworld.json"
	world.piece_made.connect(_on_piece)
	add_child(world)
	if world.info.is_empty():
		push_error("Emberdeep: the world did not load")
		return
	T = float(world.info["tile"])
	size_tiles = Vector2(world.info["sizePx"][0], world.info["sizePx"][1]) / T
	region_img = _img("region.png")
	_gloam_img = _img("gloam.png")
	if _gloam_img != null:
		_gloam_img.convert(Image.FORMAT_L8)
	_overlay()
	_darkness()
	_make_lights()
	_spawn_party()
	_make_hud()
	_ready_done = true
	if _film:
		_film_setup()
	else:
		_say("WASD walk   Shift run   Space dash   Wheel zoom   M map   L lantern   T time   F3 info")


func _img(name: String) -> Image:
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(DIR + name)) != OK:
		var raw := FileAccess.get_file_as_bytes(DIR + name)
		if raw.is_empty() or img.load_png_from_buffer(raw) != OK:
			push_error("Emberdeep: missing " + name)
			return null
	return img


func _tex(name: String, mip := false) -> Texture2D:
	var img := _img(name)
	if img == null:
		img = Image.create(1, 1, false, Image.FORMAT_L8)
	if mip:
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _world_sprite(mat: ShaderMaterial, z: int) -> Sprite2D:
	var one := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	one.fill(Color.WHITE)
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(one)
	spr.centered = false
	spr.scale = size_tiles * T
	spr.material = mat
	spr.z_index = z
	return spr


func _shader(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _overlay() -> void:
	var m := _shader(OVERLAY_SHADER)
	m.set_shader_parameter("lava_mask", _tex("lava.png"))
	m.set_shader_parameter("ice_mask", _tex("ice.png"))
	m.set_shader_parameter("lava_tex", _tex("tex_lava.png"))
	m.set_shader_parameter("ice_tex", _tex("tex_ice.png"))
	m.set_shader_parameter("wob", _tex("wobble.png"))
	m.set_shader_parameter("size_tiles", size_tiles)
	m.set_shader_parameter("tile_px", T)
	m.set_shader_parameter("tex_tiles", 4.0)
	world.add_child(_world_sprite(m, -9))


func _darkness() -> void:
	_dark_mat = _shader(DARK_SHADER)
	_dark_mat.set_shader_parameter("gloam", _tex("gloam.png"))
	_dark_mat.set_shader_parameter("glow", _tex("lava_glow.png"))
	_dark_mat.set_shader_parameter("size_tiles", size_tiles)
	_dark_mat.set_shader_parameter("tile_px", T)
	add_child(_world_sprite(_dark_mat, 40))


## every settlement, beacon and lighthouse lights its ground; dungeons and crypts glow in their own colours
func _make_lights() -> void:
	var warm := Color(1.0, 0.78, 0.48)
	for p in ed.get("places", []):
		var pos := Vector2(float(p["x"]), float(p["y"])) * T
		var r := float(p.get("radius", 4)) * T
		match str(p["kind"]):
			"city", "town", "port":
				_lights.append([pos, r * 1.25, warm, 1.0, 0.04])
			"village", "homestead":
				_lights.append([pos, maxf(r, 6.0 * T), warm, 0.9, 0.06])
			"castle":
				_lights.append([pos, 7.0 * T, Color(1.0, 0.7, 0.45), 0.9, 0.05])
			"beacon":
				_lights.append([pos, 6.0 * T, Color(1.0, 0.55, 0.22), 1.0, 0.12])
			"lighthouse":
				_lights.append([pos, 11.0 * T, Color(1.0, 0.92, 0.7), 1.0, -1.0])
			"dungeon":
				_lights.append([pos, 4.0 * T, Color(0.72, 0.4, 1.0), 0.85, 0.08])
			"crypt":
				_lights.append([pos, 4.0 * T, Color(0.55, 1.0, 0.7), 0.8, 0.08])
			"shrine":
				_lights.append([pos, 3.5 * T, Color(0.45, 1.0, 0.95), 0.9, 0.05])
			"lair":
				_lights.append([pos, 3.0 * T, Color(1.0, 0.25, 0.2), 0.7, 0.1])
			"landmark":
				_lights.append([pos, 3.5 * T, Color(0.9, 0.85, 1.0), 0.6, 0.03])


func _spawn_party() -> void:
	var start: Dictionary = world.place("start")
	var pos := Vector2(start["x"], start["y"]) if not start.is_empty() else size_tiles * T * 0.5
	var ft: Vector2i = world._free_tile(Vector2i(int(pos.x / T), int(pos.y / T)))
	if ft.x >= 0:
		pos = (Vector2(ft) + Vector2(0.5, 0.5)) * T
	hero = Hero.new()
	hero.world = world
	hero.tile = T
	hero.ice_img = _img("ice.png")
	if hero.ice_img != null:
		hero.ice_img.convert(Image.FORMAT_L8)
	hero.collision_layer = 2
	hero.collision_mask = 1
	hero.position = pos
	world._entities.add_child(hero)
	for k in [["pip", -1.0], ["ione", 1.0]]:
		var f = Follower.new()
		f.sprite_name = k[0]
		f.side = k[1]
		f.hero = hero
		f.world = world
		f.collision_layer = 4
		f.collision_mask = 1
		f.position = pos + Vector2(k[1] * 30.0, 30.0)
		world._entities.add_child(f)
		if k[0] == "pip":
			pip = f
		else:
			ione = f
	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	cam.position = pos
	add_child(cam)
	cam.make_current()


func _make_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_labels = Control.new()
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_labels)
	_edge = Control.new()
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.draw.connect(_draw_edge)
	layer.add_child(_edge)
	minimap = Minimap.new()
	minimap.size = Vector2(230, 230)
	layer.add_child(minimap)
	minimap.setup(world, hero)
	minimap.place_found.connect(func(p): _say("Found: " + str(p["name"])))
	_hud = _label(16, Color(0.95, 0.9, 0.8))
	_hud.position = Vector2(16, 12)
	layer.add_child(_hud)
	_note = _label(20, Color(1.0, 0.92, 0.75))
	layer.add_child(_note)
	_banner = _label(44, Color(0.96, 0.86, 0.66))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	layer.add_child(_banner)
	_banner_sub = _label(18, Color(0.85, 0.82, 0.78))
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.modulate.a = 0.0
	layer.add_child(_banner_sub)


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03))
	l.add_theme_constant_override("outline_size", maxi(4, size / 4))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _say(t: String) -> void:
	_note.text = t
	_note_until = Time.get_ticks_msec() / 1000.0 + 5.0


# ------------------------------------------------------------------------------------------------ every frame
func _unhandled_input(e: InputEvent) -> void:
	if not _ready_done or _film:
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(-1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE:
				hero.want_dash()
			KEY_EQUAL, KEY_KP_ADD:
				_zoom(1)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_zoom(-1)
			KEY_M:
				_big_map = not _big_map
			KEY_L:
				hero.lantern = not hero.lantern
			KEY_T:
				day_t = fposmod(day_t + 0.125, 1.0)
			KEY_F3:
				_show_info = not _show_info
			KEY_ESCAPE:
				get_tree().quit()
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A:
		hero.want_dash()


func _zoom(d: int) -> void:
	zoom_i = clampi(zoom_i + d, 0, ZOOMS.size() - 1)
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]


func _physics_process(_delta: float) -> void:
	if not _ready_done or _film:
		return
	var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		v.y += 1.0
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if stick.length() > 0.18:                       # a round dead zone, then the push rescaled from there
		v += stick.normalized() * inverse_lerp(0.18, 1.0, minf(stick.length(), 1.0))
	var run := Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	hero.set_move_input(v.limit_length(1.0), run)


func _process(delta: float) -> void:
	if not _ready_done:
		return
	if _film:
		_film_step(delta)
	day_t = fposmod(day_t + delta / DAY_LEN, 1.0)
	cam.position = hero.global_position + hero.velocity * 0.12
	_update_light(delta)
	_update_region(delta)
	_update_critters(delta)
	_update_see_through(delta)
	_update_air(delta)
	_update_edge(delta)
	_update_labels()
	_update_hud()


func _sky() -> Array:
	# [time, colour, night]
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


func _update_light(delta: float) -> void:
	var sky := _sky()
	var amb: Color = sky[0]
	_dark_mat.set_shader_parameter("ambient", Vector3(amb.r, amb.g, amb.b))
	_dark_mat.set_shader_parameter("night", sky[1])
	_light_t -= delta
	if _light_t > 0.0:
		return
	_light_t = 0.1
	var c: Vector2 = cam.global_position
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var reach := view.length() * 0.75 + 12.0 * T
	var near: Array = []
	for L in _lights:
		var d: float = c.distance_to(L[0])
		if d < reach + L[1]:
			near.append([d, L])
	if sky[1] > 0.05 or _gloam_here() > 0.3:      # lit windows near the camera, only once it is dark
		var c0 := Vector2i(floori(c.x / SEE_CELL), floori(c.y / SEE_CELL))
		var rc := int(ceil(reach / SEE_CELL))
		for dy in range(-rc, rc + 1):
			for dx in range(-rc, rc + 1):
				var bl = _blights.get(c0 + Vector2i(dx, dy))
				if bl == null:
					continue
				for L in bl:
					if is_instance_valid(L[5]):
						var d: float = c.distance_to(L[0])
						if d < reach:
							near.append([d, L])
	near.sort_custom(func(x, y): return x[0] < y[0])
	var pos := PackedColorArray()                 # vec4 uniform arrays take colours: x, y, radius, strength
	var cols := PackedColorArray()
	var now := Time.get_ticks_msec() / 1000.0
	if hero.lantern:
		var hp: Vector2 = hero.global_position + Vector2(0, -20)
		pos.append(Color(hp.x, hp.y, 190.0 + 6.0 * sin(now * 5.3), 0.95))
		cols.append(Color(1.0, 0.83, 0.56, 1.0))
	for item in near:
		if pos.size() >= MAX_LIGHTS:
			break
		var L: Array = item[1]
		var s: float = L[3]
		var fl: float = L[4]
		if fl > 0.0:
			s *= 1.0 - fl + fl * sin(now * 7.0 + L[0].x * 0.013 + L[0].y * 0.007) * 0.5 + fl * 0.5
		elif fl < 0.0:
			s *= 0.75 + 0.25 * sin(now * 1.6)             # a lighthouse's slow sweep
		var col: Color = L[2]
		pos.append(Color(L[0].x, L[0].y, L[1], s))
		cols.append(col)
	_dark_mat.set_shader_parameter("nlights", pos.size())
	_dark_mat.set_shader_parameter("lights", pos)
	_dark_mat.set_shader_parameter("lcols", cols)


func _region_at(p: Vector2) -> int:
	if region_img == null:
		return -1
	var x := clampi(int(p.x / T), 0, region_img.get_width() - 1)
	var y := clampi(int(p.y / T), 0, region_img.get_height() - 1)
	return int(round(region_img.get_pixel(x, y).r * 255.0))


func _update_region(delta: float) -> void:
	_region_t -= delta
	var a := _banner.modulate.a
	if _region_t > 4.5:
		a = minf(1.0, a + delta * 1.5)
	elif _region_t > 0.0:
		a = maxf(0.0, a - delta * 0.6)
	else:
		a = 0.0
	_banner.modulate.a = a
	_banner_sub.modulate.a = a
	var vp := get_viewport().get_visible_rect().size
	_banner.position = Vector2(0, vp.y * 0.16)
	_banner.size = Vector2(vp.x, 60)
	_banner_sub.position = Vector2(0, vp.y * 0.16 + 58)
	_banner_sub.size = Vector2(vp.x, 30)
	var r := _region_at(hero.global_position)
	if r != _region and r > 0:
		_region = r
		for reg in ed.get("regions", []):
			if int(reg["id"]) == r:
				_banner.text = str(reg["name"]).to_upper()
				var lv: Array = reg["levels"]
				_banner_sub.text = "Levels %d - %d   ·   %s" % [int(lv[0]), int(lv[1]), str(reg["about"])]
				_region_t = 7.0


func _kind_for(region: int, pick: int) -> String:
	var table := {1: ["rat", "rat", "bat"], 2: ["shade", "rat", "bat"], 3: ["skel", "rat", "skel"], 4: ["bat", "knight", "skel"],
		5: ["cultist", "skel", "skel"], 6: ["rat", "ratking", "bat"], 7: ["knight", "skel", "shade"], 8: ["cultist", "shade", "warden"],
		9: ["bat", "skel", "knight"], 10: ["skel", "shade", "bat"]}
	var row: Array = table.get(region, ["rat"])
	if region == 8 and pick % 50 != 0:
		row = ["cultist", "shade"]
	return row[pick % row.size()]


func _update_critters(delta: float) -> void:
	_spawn_t -= delta
	if _spawn_t > 0.0:
		return
	_spawn_t = 0.5
	var c: Vector2 = cam.global_position
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var keep := Rect2(c - view, view * 2.0)
	for key in _critters.keys():
		var n: Node2D = _critters[key]
		if not keep.has_point(n.position):
			n.queue_free()
			_critters.erase(key)
	if cam.zoom.x < 0.9:
		return
	var area := Rect2(c - view * 0.8, view * 1.6)
	for sp in world.spawns_in(area):
		if _critters.size() >= MAX_CRITTERS:
			break
		var key := "%d,%d" % [int(sp[0]), int(sp[1])]
		if _critters.has(key):
			continue
		var pos := Vector2(sp[0], sp[1])
		if pos.distance_to(hero.global_position) < 200.0 or world.is_blocked(pos):
			continue
		var cr = Critter.new()
		cr.world = world
		cr.hero = hero
		cr.kind = _kind_for(_region_at(pos), int(sp[4]) if sp.size() > 4 else 0)
		cr.level = int(sp[2]) if sp.size() > 2 else 1
		cr.home = pos
		cr.position = pos
		world._entities.add_child(cr)
		cr.setup(_sheet, _meta)
		_critters[key] = cr


func _update_labels() -> void:
	var xf := get_viewport().get_canvas_transform()
	var vp := get_viewport().get_visible_rect().size
	var hp: Vector2 = hero.global_position
	var seen := {}
	for p in ed.get("places", []):
		var kind := str(p["kind"])
		if kind in ["beacon", "lair", "shrine", "start"]:
			continue
		var wp := Vector2(float(p["x"]), float(p["y"])) * T
		var near := hp.distance_to(wp) < 30.0 * T or cam.zoom.x <= 0.5
		if cam.zoom.x <= 0.25 and not (kind in ["city", "town", "port"]):
			near = false
		if not near:
			continue
		var sp: Vector2 = xf * (wp - Vector2(0, float(p.get("radius", 3)) * T * 0.6))
		if sp.x < -200 or sp.y < -60 or sp.x > vp.x + 200 or sp.y > vp.y + 60:
			continue
		var nm := str(p["name"])
		seen[nm] = true
		var l: Label = _label_nodes.get(nm)
		if l == null:
			var big := kind in ["city", "town", "port", "castle"]
			l = _label(20 if big else 15, Color(1.0, 0.9, 0.62) if big else Color(0.86, 0.84, 0.92))
			l.text = nm
			_labels.add_child(l)
			_label_nodes[nm] = l
		l.position = (sp - Vector2(l.size.x * 0.5, 0)).round()
	for nm in _label_nodes.keys():
		if not seen.has(nm):
			_label_nodes[nm].queue_free()
			_label_nodes.erase(nm)


func _update_hud() -> void:
	var vp := get_viewport().get_visible_rect().size
	var s := 230.0 if not _big_map else minf(vp.x, vp.y) * 0.8
	minimap.size = Vector2(s, s)
	minimap.position = Vector2(vp.x - s - 14, 14) if not _big_map else (vp - Vector2(s, s)) * 0.5
	_note.position = Vector2(16, vp.y - 48)
	if Time.get_ticks_msec() / 1000.0 > _note_until:
		_note.text = ""
	var hours := int(day_t * 24.0)
	var mins := int(fmod(day_t * 24.0 * 60.0, 60.0))
	var zone: Dictionary = world.zone_at(hero.global_position)
	var reg := ""
	for r in ed.get("regions", []):
		if int(r["id"]) == _region:
			reg = str(r["name"])
	var txt := "%s   ·   %02d:%02d   ·   danger %d" % [reg, hours, mins, int(zone.get("level", 0))]
	if _show_info:
		var st: Dictionary = world.stats()
		txt += "\nFPS %d   zoom %.2f   land %s   %s\n%s" % [Engine.get_frames_per_second(), cam.zoom.x, hero.land, str(hero.global_position.round() / T), JSON.stringify(st)]
	_hud.text = txt


func _gloam_here() -> float:
	if _gloam_img == null:
		return 0.0
	var u: Vector2 = hero.global_position / (size_tiles * T)
	var x := clampi(int(u.x * _gloam_img.get_width()), 0, _gloam_img.get_width() - 1)
	var y := clampi(int(u.y * _gloam_img.get_height()), 0, _gloam_img.get_height() - 1)
	return _gloam_img.get_pixel(x, y).r


## beacons, towns, castles and dungeons out of sight glow at the edge of the screen in their direction, brighter the
## nearer they are (research: with no horizon in a top-down world, light is the way to show where things are)
func _update_edge(delta: float) -> void:
	_edge_t -= delta
	if _edge_t > 0.0:
		return
	_edge_t = 0.1
	_edge_marks.clear()
	var vp := get_viewport().get_visible_rect().size
	var xf := get_viewport().get_canvas_transform()
	var hp: Vector2 = hero.global_position
	var found: Array = []
	for p in ed.get("places", []):
		var kind := str(p["kind"])
		if not EDGE.has(kind):
			continue
		var wp := Vector2(float(p["x"]), float(p["y"])) * T
		var d := hp.distance_to(wp)
		if d > 170.0 * T or d < 8.0 * T:
			continue
		var sp: Vector2 = xf * wp
		if sp.x > 0 and sp.y > 0 and sp.x < vp.x and sp.y < vp.y:
			continue
		found.append([d, wp, EDGE[kind], kind])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var ctr := vp * 0.5
	for f in found.slice(0, 8):
		var dir: Vector2 = (xf * f[1] - ctr).normalized()
		var k := minf((ctr.x - 26.0) / maxf(0.001, absf(dir.x)), (ctr.y - 26.0) / maxf(0.001, absf(dir.y)))
		var a := clampf(1.0 - f[0] / (170.0 * T), 0.15, 1.0)
		var big := 1.0 if f[3] in ["beacon", "city", "lighthouse"] else 0.75
		_edge_marks.append([ctr + dir * k, f[2], a, big])
	_edge.queue_redraw()


func _draw_edge() -> void:
	for m in _edge_marks:
		var c: Color = m[1]
		for i in 4:
			var r: float = (30.0 - i * 7.0) * m[3]
			_edge.draw_circle(m[0], r, Color(c.r, c.g, c.b, m[2] * (0.08 + i * 0.09)))


# ------------------------------------------------------------------------------------------------ seeing through
## trees and buildings standing in front of the hero or a companion turn see-through, so the party is never lost
## behind a forest or a house
func _on_piece(node: Node2D, _id: int, p: Dictionary) -> void:
	var base := str(p.get("name", "")).rsplit("_", true, 1)[0]
	if WINDOW.has(base):
		var w: Array = WINDOW[base]
		var wp0 := node.position
		var par0 := node.get_parent()
		if par0 is Node2D:
			wp0 += (par0 as Node2D).position
		var lp := wp0 - Vector2(0, float(p["size"][1]) * float(w[4]))
		var cell0 := Vector2i(floori(lp.x / SEE_CELL), floori(lp.y / SEE_CELL))
		if not _blights.has(cell0):
			_blights[cell0] = []
		_blights[cell0].append([lp, w[0], w[1], w[2], w[3], node])
	var k := str(p.get("kind", ""))
	if (k != "tree" and k != "other") or float(p["size"][1]) < 40.0:
		return
	var spr: Sprite2D = node as Sprite2D
	if spr == null:
		for ch in node.get_children():
			if ch is Sprite2D:
				spr = ch
	if spr == null:
		return
	var wp := node.position
	var par := node.get_parent()
	if par is Node2D:
		wp += (par as Node2D).position
	var cell := Vector2i(floori(wp.x / SEE_CELL), floori(wp.y / SEE_CELL))
	if not _tall.has(cell):
		_tall[cell] = []
	_tall[cell].append(spr)


func _update_see_through(delta: float) -> void:
	_sweep_t -= delta
	if _sweep_t <= 0.0:                               # forget what the streamer has let go
		_sweep_t = 10.0
		for cell in _tall.keys():
			var arr: Array = _tall[cell]
			for i in range(arr.size() - 1, -1, -1):
				if not is_instance_valid(arr[i]):
					arr.remove_at(i)
			if arr.is_empty():
				_tall.erase(cell)
		for cell in _blights.keys():
			var bl: Array = _blights[cell]
			for i in range(bl.size() - 1, -1, -1):
				if not is_instance_valid(bl[i][5]):
					bl.remove_at(i)
			if bl.is_empty():
				_blights.erase(cell)
	_see_t -= delta
	if _see_t > 0.0:
		return
	_see_t = 0.05
	var want := {}
	for a in [hero, pip, ione]:
		if a == null:
			continue
		var ap: Vector2 = a.global_position
		var body := ap + Vector2(0, -22)
		var c := Vector2i(floori(ap.x / SEE_CELL), floori(ap.y / SEE_CELL))
		for dy in range(0, 2):
			for dx in range(-1, 2):
				var arr = _tall.get(c + Vector2i(dx, dy))
				if arr == null:
					continue
				for spr in arr:
					if not is_instance_valid(spr) or not spr.is_inside_tree():
						continue
					var feet: Vector2 = spr.global_position
					if feet.y <= ap.y + 2.0 or feet.y - ap.y > 300.0:
						continue
					var r := Rect2(feet + spr.offset * spr.scale, spr.texture.get_size() * spr.scale).grow(-6.0)
					if r.has_point(body) or r.has_point(ap):
						want[spr] = true
	for spr in want:
		_faded[spr] = true
	for spr in _faded.keys():
		if not is_instance_valid(spr):
			_faded.erase(spr)
			continue
		var to := 0.38 if want.has(spr) else 1.0
		spr.modulate.a = move_toward(spr.modulate.a, to, 0.12)
		if to == 1.0 and spr.modulate.a >= 1.0:
			_faded.erase(spr)


# ------------------------------------------------------------------------------------------------ the air
## snow, ash and embers, leaves, fireflies, spores, mist and rain: particles round the camera that stay where they
## fall; the glowing ones (embers, fireflies) sit above the darkness so they shine at night
func _dot(r: int, soft: bool) -> Texture2D:
	var n := r * 2 + 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - r, y - r).length() / maxf(1.0, float(r) + 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a if soft else (1.0 if d <= 1.0 else 0.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _px(w: int, h: int) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)


func _make_air(name: String) -> CPUParticles2D:
	# name: [texture, amount, lifetime, direction, spread, speed min, max, gravity, scale min, max, colour, z, spin]
	var specs := {
		"snow": [_px(2, 2), 260, 8.0, Vector2(0.15, 1), 20.0, 22.0, 48.0, Vector2(6, 10), 1.0, 2.0, Color(0.95, 0.97, 1.0, 0.9), 30, false],
		"snow_wind": [_px(2, 2), 320, 6.0, Vector2(1, 0.35), 15.0, 70.0, 120.0, Vector2(30, 8), 1.0, 2.0, Color(0.93, 0.96, 1.0, 0.9), 30, false],
		"ash": [_px(2, 2), 200, 9.0, Vector2(0.3, 1), 30.0, 12.0, 30.0, Vector2(5, 5), 1.0, 2.0, Color(0.55, 0.52, 0.50, 0.8), 30, false],
		"ash_light": [_px(2, 2), 70, 9.0, Vector2(0.3, 1), 30.0, 10.0, 24.0, Vector2(4, 4), 1.0, 1.5, Color(0.6, 0.58, 0.56, 0.5), 30, false],
		"embers": [_dot(1, false), 50, 4.5, Vector2(0.2, -1), 40.0, 14.0, 36.0, Vector2(0, -6), 1.0, 2.0, Color(1.0, 0.55, 0.15, 1.0), 41, false],
		"embers_rise": [_dot(1, false), 110, 5.0, Vector2(0, -1), 30.0, 20.0, 50.0, Vector2(0, -10), 1.0, 2.5, Color(1.0, 0.45, 0.12, 1.0), 41, false],
		"fireflies": [_dot(2, true), 45, 7.0, Vector2(0, -1), 180.0, 4.0, 14.0, Vector2.ZERO, 1.0, 1.6, Color(1.0, 0.92, 0.45, 1.0), 41, false],
		"fireflies_green": [_dot(2, true), 55, 7.0, Vector2(0, -1), 180.0, 4.0, 14.0, Vector2.ZERO, 1.0, 1.6, Color(0.62, 1.0, 0.55, 1.0), 41, false],
		"leaves": [_px(3, 2), 40, 10.0, Vector2(0.6, 1), 25.0, 16.0, 34.0, Vector2(8, 6), 1.0, 1.6, Color(0.70, 0.30, 0.16, 0.95), 30, true],
		"spores": [_dot(1, true), 80, 8.0, Vector2(0, -1), 180.0, 3.0, 10.0, Vector2(0, -2), 1.0, 2.0, Color(0.78, 0.92, 0.58, 0.7), 30, false],
		"dust": [_dot(1, true), 60, 9.0, Vector2(1, 0), 180.0, 3.0, 9.0, Vector2.ZERO, 1.0, 2.0, Color(0.86, 0.80, 0.70, 0.45), 30, false],
		"mist": [_dot(28, true), 16, 16.0, Vector2(1, 0.1), 20.0, 6.0, 14.0, Vector2.ZERO, 3.0, 6.0, Color(0.70, 0.80, 0.72, 0.10), 30, false],
		"mist_sea": [_dot(28, true), 12, 16.0, Vector2(1, 0.1), 20.0, 8.0, 18.0, Vector2.ZERO, 3.0, 6.0, Color(0.80, 0.86, 0.92, 0.08), 30, false],
		"drizzle": [_px(1, 5), 220, 1.3, Vector2(0.2, 1), 4.0, 260.0, 320.0, Vector2.ZERO, 1.0, 1.0, Color(0.75, 0.82, 0.92, 0.45), 30, false],
		"rain": [_px(1, 6), 380, 1.2, Vector2(0.25, 1), 4.0, 300.0, 380.0, Vector2.ZERO, 1.0, 1.0, Color(0.72, 0.80, 0.92, 0.55), 30, false],
	}
	var s: Array = specs[name]
	var p := CPUParticles2D.new()
	p.texture = s[0]
	p.amount = s[1]
	p.lifetime = s[2]
	p.preprocess = s[2]
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = s[3]
	p.spread = s[4]
	p.initial_velocity_min = s[5]
	p.initial_velocity_max = s[6]
	p.gravity = s[7]
	p.scale_amount_min = s[8]
	p.scale_amount_max = s[9]
	p.color = s[10]
	p.z_index = s[11]
	if s[12]:
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -160.0
		p.angular_velocity_max = 160.0
		p.hue_variation_min = -0.04
		p.hue_variation_max = 0.06
	var fade := Gradient.new()                       # every speck fades in and out
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.15, Color.WHITE)
	fade.add_point(0.8, Color.WHITE)
	if name.begins_with("fireflies"):
		fade.add_point(0.45, Color(1, 1, 1, 0.25))       # a firefly blinks
		fade.add_point(0.6, Color.WHITE)
	p.color_ramp = fade
	p.emitting = false
	cam.add_child(p)
	return p


func _update_air(delta: float) -> void:
	_air_t -= delta
	if _air_t > 0.0:
		return
	_air_t = 0.25
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var want: Array = AIR.get(_region, []) if cam.zoom.x >= 0.5 else []
	var night: float = _sky()[1]
	for n in want:
		if not _air.has(n):
			_air[n] = _make_air(n)
	for n in _air.keys():
		var p: CPUParticles2D = _air[n]
		var on: bool = n in want
		if on and not p.emitting:
			p.restart()
		p.emitting = on
		p.emission_rect_extents = view * 0.6
		if n.begins_with("fireflies"):
			p.modulate.a = smoothstep(0.25, 0.8, night)
		elif n.begins_with("embers"):
			p.modulate.a = 0.55 + 0.45 * smoothstep(0.2, 0.8, maxf(night, 0.5))


# ------------------------------------------------------------------------------------------------ film (checks)
func _film_setup() -> void:
	# [place, zoom, time of day, walk direction, what it shows]
	_film_list = [
		["Start", 2.0, 0.42, Vector2(1, 0), "the start, the Homestead and Wick's End"],
		["Wick's End", 2.0, 0.76, Vector2(0, 1), "a town at dusk"],
		["Lanternmoss", 2.0, 0.86, Vector2(-1, 0), "the Mirewood at night"],
		["Gallowsport", 1.0, 0.55, Vector2(0, 1), "a port on the Saltgrave Coast"],
		["Emberhold", 1.0, 0.45, Vector2(1, 0), "Hollowpeak, the mountain city"],
		["The Cinder Pits", 1.0, 0.92, Vector2(1, 0), "lava in the Ashen Waste at night"],
		["Sun's Core Rim", 1.0, 0.50, Vector2(0, -1), "the Maw"],
		["Last Bell", 1.0, 0.90, Vector2(1, 0), "the Hollow Capital at night"],
		["Thornwall Keep", 2.0, 0.60, Vector2(-1, 0), "a castle"],
		["Briarhome", 2.0, 0.55, Vector2(0, 1), "the Thornreach"],
		["Stormwatch", 1.0, 0.40, Vector2(1, 0), "the Skyrift Isles"],
		["The Ice Caves", 1.0, 0.48, Vector2(0, 1), "frozen north"],
		["Last Bell", 0.25, 0.50, Vector2.ZERO, "zoomed far out"],
	]
	DirAccess.make_dir_recursive_absolute(_shots_dir)


func _film_step(_delta: float) -> void:
	if _film_wait > 0:
		_film_wait -= 1
		_fps_acc.append(Engine.get_frames_per_second())
		if _film_wait == 40 and _film_i >= 0:
			hero.set_move_input(Vector2.ZERO)
		if _film_wait == 0 and _film_i >= 0:
			_film_snap()
		return
	_film_i += 1
	if _film_i >= _film_list.size():
		print("ED_FILM " + JSON.stringify({"shots": _film_out, "critters": _critters.size()}))
		get_tree().quit()
		return
	var s: Array = _film_list[_film_i]
	var p: Dictionary = world.place(s[0])
	if p.is_empty():
		_film_out.append({"name": s[0], "missing": true})
		return
	var pos := Vector2(p["x"], p["y"])
	var ft: Vector2i = world._free_tile(Vector2i(int(pos.x / T), int(pos.y / T)) + Vector2i(0, 4))
	if ft.x >= 0:
		pos = (Vector2(ft) + Vector2(0.5, 0.5)) * T
	hero.global_position = pos
	hero.velocity = Vector2.ZERO
	pip.global_position = pos + Vector2(-30, 30)
	ione.global_position = pos + Vector2(30, 30)
	cam.zoom = Vector2.ONE * float(s[1])
	cam.reset_smoothing()
	day_t = float(s[2])
	hero.set_move_input(s[3] * 0.8)
	_fps_acc.clear()
	_film_wait = 150


func _film_snap() -> void:
	var s: Array = _film_list[_film_i]
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var fn := "%s/film_%02d.png" % [_shots_dir, _film_i]
	img.save_png(fn)
	var avg := 0.0
	for f in _fps_acc:
		avg += f
	avg /= maxf(1.0, _fps_acc.size())
	_film_out.append({"i": _film_i, "name": s[0], "shows": s[4], "file": fn, "fps": round(avg), "region": _region,
		"land": hero.land, "tile": [int(hero.global_position.x / T), int(hero.global_position.y / T)], "stats": world.stats()})
