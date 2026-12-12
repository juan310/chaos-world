extends CanvasLayer
## Claude, 2026-12-07: the story's scenes in 3D (design/storyline.md, section 9).
## The game is top-down pixel art; its story scenes step out into real 3D sets, built here from code, with the game's own
## pixel people standing in them as paper figures (they always turn to the camera; the hero shows his back when the
## camera is behind him). Nothing is loaded but the game's own pictures, so they run on a phone like the game.
##   * the set kit: terrain from a height function (flat-shaded), water, lava, stone and timber walls in the game's own
##     wall pictures, houses, towers, walls, gates, a keep, trees, rocks, lamps, braziers, bells, a ship, a lighthouse,
##     the sun, the black sun, the shards, Cinder, fire, embers, ash, snow, fireflies and mist
##   * each scene is a few camera shots with a line of words each (who says it, typed out), letterbox bars, a title at
##     the start, a fade in and out
##   * E, Space, Enter or a tap: the next shot; Esc: skip the scene. The rest of the game waits (the tree is paused)
##   * the 3D is drawn at a third of the screen and blown up without smoothing: chunky pixels, like the game
## story.gd chooses when each plays; the film (main.gd, mode "story") stops time at chosen moments to photograph them.

const PIX := 2.5
const GOLD := Color(1.0, 0.82, 0.42)
const WARM := Color(1.0, 0.62, 0.28)
const GLOAM := Color(0.62, 0.3, 0.95)

## id -> [kicker, title]
var garden
const SCENES := {
	"elyndra":["Prologue","The Reborn Flame"],"mercy":["Memory I","A Bandage of Linen"],
	"instinct":["Memory II","Between the Bells"],"sacred":["Memory III","Behind the Door"],
	"wings":["Memory IV","The Broken Seal"],"awaken":["Memory V","The Last Boat"],
	"dream":["Homestead","One Light Left On"],"mirror":["The First Life","What We Forgive"],
	"twins":["The End","The Ninth Light"],
	"papers":["Act III","A Name in the Wax"], "oath":["Act III","Orders at Kingsgate"],
	"ashwall":["Act III","A Second Reading"], "pearl":["Act IV","The Breath Below"],
	"tempest":["Act IV","A Storm in Reverse"], "portlight":["Solmere","The Last Boat In"],
	"undertow":["Lumenhollow","Stars Below"], "clockport":["Bellwater","The Missing Stroke"],
	"sunfall": ["Prologue", "The Sunfall"], "lamp": ["Prologue", "The Lamp in the Ash"],
	"guttering": ["Act I", "The Guttering Town"], "warden": ["Act I", "The Warden Falls"], "relit": ["Act I", "The Hearth Relit"],
	"bell": ["Act II", "The Drowned Bell"], "ledger": ["Act II", "The Salt Ledger"], "forge": ["Act II", "The Cold Forge"],
	"furnace": ["Act II", "The Glass Furnace"], "root": ["Act II", "Root and Flame"],
	"gates": ["Act III", "The Gates of Last Bell"], "king": ["Act III", "The King Who Forgets"],
	"regent": ["Act III", "The Regent of Ash"], "morrow": ["Act III", "Morrow Kneels"],
	"fog": ["Act IV", "Into the Black Fog"], "rim": ["Act V", "The Rim"], "heart": ["Act V", "The Heart of the Gloam"],
	"dawn": ["The End", "Dawn"], "crowned": ["The End", "The Ember King"], "hearths": ["The End", "Many Hearths"],
}
const ORDER := ["sunfall", "elyndra","lamp","dream","mercy","instinct","sacred","wings","awaken","mirror", "guttering", "warden", "relit", "bell", "ledger", "forge", "furnace", "root", "gates", "king",
	"papers", "oath", "ashwall", "regent", "morrow", "fog", "pearl", "tempest", "rim", "heart", "dawn", "crowned", "hearths", "twins", "portlight", "undertow", "clockport"]

var main
var playing := false
var hold := false                    # the film: time stays where seek() put it
var id := ""
var _vp: SubViewport
var _view: TextureRect
var _ui: Control
var _root: Node3D
var _cam: Camera3D
var _env: Environment
var _skym: ProceduralSkyMaterial
var _t := 0.0
var _len := 1.0
var _shots: Array = []
var _fx: Array = []                  # Callables: f(t)
var _flick: Array = []               # OmniLight3D that flicker round their "base" energy
var _flash := 0.0
var _paused := false
var _mats := {}
var _texs := {}
var _shaders := {}
var _atlas_img: Image
var _soft: Texture2D
var _grain: Texture2D
var _ramp: Gradient
var _nz := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _crater_on := true


func setup(m) -> void:
	main = m
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.size = Vector2i(640, 360)
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_view = TextureRect.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.texture = _vp.get_texture()
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	visible = false
	_nz.seed = 7
	_nz.frequency = 0.02
	_soft = _make_soft()
	_grain = _make_grain()
	_ramp = Gradient.new()
	_ramp.set_color(0, Color(1, 1, 1, 0))
	_ramp.set_color(1, Color(1, 1, 1, 0))
	_ramp.add_point(0.2, Color(1, 1, 1, 1))
	_ramp.add_point(0.7, Color(1, 1, 1, 0.85))


# ------------------------------------------------------------------------------------------------ playing
func play(scene_id: String, pause := true) -> void:
	if not SCENES.has(scene_id):
		return
	if playing:
		stop()
	id = scene_id
	_t = 0.0
	_flash = 0.0
	_shots.clear()
	_fx.clear()
	_flick.clear()
	_rng.seed = hash(scene_id)
	_crater_on = true
	_root = Node3D.new()
	_vp.add_child(_root)
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 900.0
	_root.add_child(_cam)
	_cam.current = true
	_make_env()
	if id=="elyndra" or preload("res://dawn_garden.gd").MEMORIES.has(id):
		garden=preload("res://dawn_garden.gd").new()
		garden.begin(self)
	else:
		call("_s_" + scene_id)
	_len = 0.0
	for s in _shots:
		_len += float(s["d"])
	_len = maxf(_len, 1.0)
	var ws: Vector2 = get_viewport().get_visible_rect().size
	_vp.size = Vector2i(maxi(320, int(ws.x / PIX)), maxi(180, int(ws.y / PIX)))
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	visible = true
	playing = true
	_paused = pause and not main._film
	if _paused:
		get_tree().paused = true
	_apply(0.0)


func stop() -> void:
	var finished:bool=playing and main.story!=null and main.story._showing==id
	_fx.clear()
	garden=null
	if _root != null:
		_root.queue_free()
		_root = null
	_cam = null
	visible = false
	playing = false
	hold = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _paused:
		get_tree().paused = false
		_paused = false
	if finished:
		main.story._showing=""
		main.play.save_game()


## the film: jump to a moment and keep it there
func seek(t: float) -> void:
	_t = clampf(t, 0.0, _len - 0.05)
	hold = true
	_apply(_t)
	_ui.queue_redraw()


## the film: a moment in shot k when its words are typed out (shot 0: while the title still shows)
func shot_time(k: int) -> float:
	var acc := 0.0
	for i in mini(k, _shots.size() - 1):
		acc += float(_shots[i]["d"])
	var d: float = _shots[mini(k, _shots.size() - 1)]["d"]
	return acc + (2.4 if k == 0 else minf(d - 0.4, 3.6))


func film_info() -> Dictionary:
	var n := 0
	var stack: Array = [_root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		n += 1
		stack.append_array(nd.get_children())
	return {"id": id, "t": snappedf(_t, 0.01), "len": snappedf(_len, 0.01), "shots": _shots.size(), "nodes": n,
		"vp": [_vp.size.x, _vp.size.y], "fx": _fx.size()}


func _process(delta: float) -> void:
	if not playing:
		return
	if not hold:
		_t += delta
	if _t >= _len:
		stop()
		return
	_apply(_t)
	_ui.queue_redraw()


func _input(e: InputEvent) -> void:
	if not playing or main._film:
		return
	var next := false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE or e.keycode == KEY_TAB:
			stop()
			get_viewport().set_input_as_handled()
			return
		next = e.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_J]
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		next = e.device != InputEvent.DEVICE_ID_EMULATION   # a phone's tap comes as a touch too: count it once
	elif e is InputEventScreenTouch and e.pressed:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		if e.position.x > vp.x - 220.0 and e.position.y < vp.y * 0.12:     # the skip corner
			stop()
			get_viewport().set_input_as_handled()
			return
		next = true
	elif e is InputEventJoypadButton and e.pressed:
		next = e.button_index == JOY_BUTTON_A
		if e.button_index == JOY_BUTTON_B or e.button_index == JOY_BUTTON_START:
			stop()
			get_viewport().set_input_as_handled()
			return
	if next:
		var acc := 0.0
		for s in _shots:
			acc += float(s["d"])
			if acc > _t + 0.05:
				break
		if acc >= _len - 0.01:
			stop()
		else:
			_t = acc
	get_viewport().set_input_as_handled()


func _shot_at(t: float) -> Array:
	var acc := 0.0
	for i in _shots.size():
		var d: float = _shots[i]["d"]
		if t < acc + d or i == _shots.size() - 1:
			return [i, clampf((t - acc) / d, 0.0, 1.0), t - acc]
		acc += d
	return [0, 0.0, 0.0]


func _apply(t: float) -> void:
	if _shots.is_empty() or _cam == null:
		return
	var at: Array = _shot_at(t)
	var sh: Dictionary = _shots[int(at[0])]
	var u: float = at[1]
	var e := u * u * (3.0 - 2.0 * u)
	var pos: Vector3 = (sh["a"] as Vector3).lerp(sh["b"], e)
	var look: Vector3 = (sh["al"] as Vector3).lerp(sh["bl"], e)
	_cam.fov = lerpf(float(sh["fov"]), float(sh["fov2"]), e)
	if pos.distance_to(look) > 0.01:
		_cam.look_at_from_position(pos, look, Vector3.UP)
	for f in _fx:
		(f as Callable).call(t)
	for l in _flick:
		var ol := l as OmniLight3D
		if is_instance_valid(ol):
			var ph: float = ol.get_meta("ph", 0.0)
			ol.light_energy = float(ol.get_meta("base", 1.0)) * (0.86 + 0.09 * sin(t * 11.0 + ph) + 0.05 * sin(t * 23.0 + ph * 1.7))


# ------------------------------------------------------------------------------------------------ the words on screen
func _draw_ui() -> void:
	if not playing:
		return
	var f := ThemeDB.fallback_font
	var vp: Vector2 = _ui.get_viewport_rect().size
	var bar := vp.y * 0.11
	if garden!=null: garden.overlay(_ui,_t,vp)
	_ui.draw_rect(Rect2(0, 0, vp.x, bar), Color(0, 0, 0))
	_ui.draw_rect(Rect2(0, vp.y - bar, vp.x, bar), Color(0, 0, 0))
	var at: Array = _shot_at(_t)
	var sh: Dictionary = _shots[int(at[0])]
	var into: float = at[2]
	var who: String = sh["who"]
	var say: String = sh["say"]
	if say != "":
		var n := mini(say.length(), int(into * 48.0) + 1)
		var tx := say.substr(0, n)
		var w := minf(vp.x * 0.74, 1300.0)
		var y0 := vp.y - bar + 8.0
		if who != "":
			_ui.draw_string(f, Vector2((vp.x - w) * 0.5, y0 + 18.0), who, HORIZONTAL_ALIGNMENT_CENTER, w, 19, GOLD)
			y0 += 22.0
		_ui.draw_multiline_string(f, Vector2((vp.x - w) * 0.5, y0 + 26.0), tx, HORIZONTAL_ALIGNMENT_CENTER, w, 23, 2,
			Color(1.0, 0.95, 0.88) if who != "" else Color(0.92, 0.88, 0.82))
	var phone: bool = main.touch != null and main.touch.active
	_ui.draw_string(f, Vector2(vp.x - 330.0, bar * 0.62), "tap  next      SKIP" if phone else "E / tap  next      Esc  skip",
		HORIZONTAL_ALIGNMENT_RIGHT, 310, 16 if phone else 14, Color(0.6, 0.56, 0.52))
	var k: Array = SCENES[id]
	var ta := clampf(_t / 0.7, 0.0, 1.0) * clampf((3.6 - _t) / 0.8, 0.0, 1.0)
	if ta > 0.0:
		var title_y:=bar*.17
		_ui.draw_string(f, Vector2(0, title_y+14), str(k[0]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 20, Color(GOLD, ta * 0.9))
		_ui.draw_string(f, Vector2(0, title_y + 56.0), str(k[1]), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 32, Color(1.0, 0.95, 0.85, ta))
	var fade := 1.0 - clampf(_t / 0.9, 0.0, 1.0)
	fade = maxf(fade, 1.0 - clampf((_len - _t) / 0.9, 0.0, 1.0))
	if fade > 0.0:
		_ui.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, fade))
	if _flash > 0.0:
		_ui.draw_rect(Rect2(Vector2.ZERO, vp), Color(1.0, 0.95, 0.85, _flash))


# ------------------------------------------------------------------------------------------------ the kit: basics
func _shot(d: float, a: Vector3, al: Vector3, b: Vector3, bl: Vector3, who: String, say: String, fov := 50.0, fov2 := -1.0) -> void:
	if a.distance_to(al) < 3.0:                     # pixel people blow up into squares nearer than this
		a = al + (a - al).normalized() * 3.0
	if b.distance_to(bl) < 3.0:
		b = bl + (b - bl).normalized() * 3.0
	_shots.append({"d": d, "a": a, "al": al, "b": b, "bl": bl, "who": who, "say": say, "fov": fov, "fov2": fov if fov2 < 0.0 else fov2})


func _make_env() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_skym = ProceduralSkyMaterial.new()
	_skym.sun_angle_max = 1.0
	sky.sky_material = _skym
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.25
	## Claude, 2026-12-07: no sky reflections; at a grazing angle they washed the daylight ground pale
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.tonemap_exposure = 1.25
	_env.glow_enabled = true
	_env.glow_intensity = 0.9
	_env.glow_bloom = 0.0  ## Claude, 2026-12-07: bloom spread the bright sky over the ground (a pale haze by day); glow stays for lights
	_env.glow_hdr_threshold = 0.9
	var we := WorldEnvironment.new()
	we.environment = _env
	_root.add_child(we)


## sky top, horizon, fog colour and thickness, ambient colour and strength
func _sky(top: Color, hor: Color, fog: Color, fogd: float, amb: Color, amb_e := 0.5) -> void:
	_skym.sky_top_color = top
	_skym.sky_horizon_color = hor
	_skym.ground_horizon_color = hor
	_skym.ground_bottom_color = hor.darkened(0.7)
	_env.fog_light_color = fog
	_env.fog_density = fogd
	_env.ambient_light_color = amb
	_env.ambient_light_energy = amb_e


## Claude, 2026-12-07: by day the film curve keeps its colour: a wider white and less exposure (at white 1.0 the
## bright ground burned pale); by night the dark scenes keep the lift they were lit for
func _day_tone(day: float) -> void:
	_env.tonemap_exposure = lerpf(1.25, 0.8, day)
	_env.tonemap_white = lerpf(1.0, 4.0, day)


func _sun_light(deg: Vector3, col: Color, e: float, shadow := true) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = deg
	l.light_color = col
	l.light_energy = e
	l.shadow_enabled = shadow
	l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_root.add_child(l)
	return l


func _n(at := Vector3.ZERO, p: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = at
	(p if p != null else _root).add_child(n)
	return n


func _mi(mesh: Mesh, mat: Material, at: Vector3, p: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	if mat != null:
		m.material_override = mat
	m.position = at
	(p if p != null else _root).add_child(m)
	return m


func _box(sz: Vector3, mat: Material, at: Vector3, p: Node3D = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = sz
	return _mi(b, mat, at, p)


func _cyl(rt: float, rb: float, h: float, mat: Material, at: Vector3, p: Node3D = null, seg := 12) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return _mi(c, mat, at, p)


func _ball(r: float, mat: Material, at: Vector3, p: Node3D = null, seg := 12) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = maxi(2, seg / 2)
	return _mi(s, mat, at, p)


func _prism(sz: Vector3, mat: Material, at: Vector3, p: Node3D = null) -> MeshInstance3D:
	var pr := PrismMesh.new()
	pr.size = sz
	return _mi(pr, mat, at, p)


## a basis whose Y runs along dir (for beams and branches)
func _along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var rf := Vector3.UP if absf(y.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := rf.cross(y).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


func _ease(a: float, b: float, t: float) -> float:
	var u := clampf((t - a) / (b - a), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


# ------------------------------------------------------------------------------------------------ the kit: materials
func _col(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var k := "c%s|%.2f|%.2f" % [c.to_html(), rough, metal]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = minf(metal, 0.35)  ## Claude, 2026-12-07: with no sky to reflect, full metal goes dark; keep its colour
	_mats[k] = m
	return m


func _glow(c: Color, e := 2.0) -> StandardMaterial3D:
	var k := "g%s|%.2f" % [c.to_html(), e]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	_mats[k] = m
	return m


## see-through and adding light: beams, halos, glass
func _addm(c: Color, tex := true) -> StandardMaterial3D:
	var k := "a%s|%s" % [c.to_html(), tex]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	m.no_depth_test = false
	m.disable_receive_shadows = true
	if tex:
		m.albedo_texture = _soft
	_mats[k] = m
	return m


## a see-through shade that darkens (fog banks, the Gloam's dome, mist)
func _shadem(c: Color, tex := true, bill := false) -> StandardMaterial3D:
	var k := "s%s|%s|%s" % [c.to_html(), tex, bill]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	m.disable_receive_shadows = true
	if tex:
		m.albedo_texture = _soft
	if bill:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mats[k] = m
	return m


## one of the game's own wall or floor pictures, laid over the shape in the world (pixel-sharp)
func _wallm(nm: String, tint := Color.WHITE, sc := 0.5) -> StandardMaterial3D:
	var k := "w%s|%s|%.2f" % [nm, tint.to_html(), sc]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	var tx := _tex(nm)
	m.albedo_color = tint
	if tx != null:
		m.albedo_texture = tx
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(sc, sc, sc)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.95
	_mats[k] = m
	return m


func _tex(nm: String) -> Texture2D:
	if _texs.has(nm):
		return _texs[nm]
	var out: Texture2D = null
	var rects = main.get("_int_rects")
	var atlas = main.get("_int_atlas")
	if atlas != null and rects is Dictionary and (rects as Dictionary).has(nm):
		if _atlas_img == null:
			_atlas_img = (atlas as Texture2D).get_image()
			if _atlas_img != null and _atlas_img.is_compressed():
				_atlas_img.decompress()
		if _atlas_img != null:
			var r: Array = rects[nm]
			out = ImageTexture.create_from_image(_atlas_img.get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))))
	_texs[nm] = out
	return out


func _make_soft() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 64
	gt.height = 64
	return gt


## a tiling grain for the ground: a few waves and a speckle (it repeats without a seam)
func _make_grain() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var waves := [[1, 2, 0.3], [3, 1, 1.7], [2, 5, 2.9], [5, 3, 0.8], [7, 6, 4.1]]
	for y in 64:
		for x in 64:
			var v := 0.0
			for w in waves:
				v += sin(TAU * (float(w[0]) * x + float(w[1]) * y) / 64.0 + float(w[2])) / 5.0
			var hsh := float((x * 73 + y * 151 + x * y * 7) % 97) / 97.0
			var c := clampf(0.82 + 0.12 * v + 0.10 * (hsh - 0.5), 0.0, 1.0)
			img.set_pixel(x, y, Color(c, c, c))
	return ImageTexture.create_from_image(img)


func _shader(name: String, code: String) -> Shader:
	if _shaders.has(name):
		return _shaders[name]
	var s := Shader.new()
	s.code = code
	_shaders[name] = s
	return s


# ------------------------------------------------------------------------------------------------ the kit: ground, water, lava
## a flat-shaded ground: height from hf(x, z), a colour per triangle from cf(centre)
func _terrain(size: float, n: int, hf: Callable, cf: Callable, at := Vector3.ZERO) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var step := size / float(n)
	var o := -size * 0.5
	for i in n:
		for j in n:
			var x0 := at.x + o + i * step
			var z0 := at.z + o + j * step
			var x1 := x0 + step
			var z1 := z0 + step
			var a := Vector3(x0, float(hf.call(x0, z0)), z0)
			var b := Vector3(x1, float(hf.call(x1, z0)), z0)
			var c := Vector3(x1, float(hf.call(x1, z1)), z1)
			var d := Vector3(x0, float(hf.call(x0, z1)), z1)
			for tri in [[a, b, d], [b, c, d]]:
				var col: Color = cf.call((tri[0] + tri[1] + tri[2]) / 3.0)
				for v in tri:
					st.set_color(col)
					st.set_uv(Vector2(v.x, v.z) * 0.25)
					st.add_vertex(v)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _grain
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mi(st.commit(), m, Vector3.ZERO)


func _water(size: Vector2, at: Vector3, deep: Color, shine: Color) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = 48
	pm.subdivide_depth = 48
	var sm := ShaderMaterial.new()
	sm.shader = _shader("water", """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 deep : source_color = vec4(0.01, 0.03, 0.05, 1.0);
uniform vec4 shine : source_color = vec4(0.10, 0.20, 0.26, 1.0);
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 0.6 + TIME * 1.1) * 0.05 + cos(wp.z * 0.8 + TIME * 0.9) * 0.05;
}
void fragment() {
	float r = sin(wp.x * 1.9 + TIME * 1.3) * sin(wp.z * 1.4 - TIME * 0.9) + 0.5 * sin((wp.x + wp.z) * 3.1 + TIME * 2.0);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(deep.rgb, shine.rgb, clamp(0.35 + 0.25 * r, 0.0, 1.0));
	ROUGHNESS = 0.12;
	SPECULAR = 0.8;
	EMISSION = shine.rgb * fres * 0.5;
}
""")
	sm.set_shader_parameter("deep", deep)
	sm.set_shader_parameter("shine", shine)
	return _mi(pm, sm, at)


func _lava(size: Vector2, at: Vector3, rot := 0.0, p: Node3D = null) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = size
	var sm := ShaderMaterial.new()
	sm.shader = _shader("lava", """
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float n = sin(wp.x * 1.3 + TIME * 0.5) * sin(wp.z * 1.1 - TIME * 0.4) + 0.5 * sin(wp.x * 3.7 - wp.z * 2.9 + TIME * 1.3);
	float h = clamp(0.5 + 0.45 * n, 0.0, 1.0);
	ALBEDO = mix(vec3(0.45, 0.04, 0.0), vec3(1.0, 0.62, 0.15), h * h);
}
""")
	var m := _mi(pm, sm, at, p)
	m.rotation.y = rot
	return m


# ------------------------------------------------------------------------------------------------ the kit: light, fire, air
func _light(at: Vector3, col: Color, e: float, rng: float, p: Node3D = null, flick := false, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.light_energy = e
	l.omni_range = rng
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow
	l.set_meta("base", e)
	l.set_meta("ph", _rng.randf() * 10.0)
	(p if p != null else _root).add_child(l)
	if flick:
		_flick.append(l)
	return l


func _halo(at: Vector3, col: Color, size: float, p: Node3D = null) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := _addm(col).duplicate() as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return _mi(q, m, at, p)


func _pmat(add: bool) -> StandardMaterial3D:
	var k := "p%s" % add
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft
	m.disable_receive_shadows = true
	_mats[k] = m
	return m


## a cloud of particles: where, the box they start in, how many, colour, size, velocity, how long each lives
func _parts(at: Vector3, ext: Vector3, n: int, col: Color, size: float, vel: Vector3, life: float, add := true,
		p: Node3D = null) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = maxi(1, n)
	c.lifetime = life
	c.preprocess = life
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = ext
	c.direction = vel.normalized() if vel.length() > 0.001 else Vector3.UP
	c.spread = 25.0
	c.gravity = Vector3.ZERO
	c.initial_velocity_min = vel.length() * 0.6
	c.initial_velocity_max = vel.length() * 1.2
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _pmat(add)
	c.mesh = q
	c.color = col
	c.color_ramp = _ramp
	c.position = at
	(p if p != null else _root).add_child(c)
	return c


func _fire(at: Vector3, s := 1.0, col := WARM, p: Node3D = null) -> Node3D:
	var n := _n(at, p)
	var f := _parts(Vector3(0, 0.1 * s, 0), Vector3(0.16, 0.04, 0.16) * s, int(22 * s) + 6, col, 0.55 * s, Vector3(0, 1.3 * s, 0), 0.7, true, n)
	f.spread = 10.0
	_parts(Vector3(0, 0.4 * s, 0), Vector3(0.2, 0.1, 0.2) * s, 6, Color(1.0, 0.8, 0.45), 0.09 * s, Vector3(0, 1.8 * s, 0), 1.5, true, n)
	_halo(Vector3(0, 0.5 * s, 0), Color(col, 0.4), 2.2 * s, n)
	var l := _light(Vector3(0, 0.9 * s, 0), col, 1.6 * minf(s, 1.2), 7.0 * s, n, true)
	n.set_meta("light", l)
	return n


## ash, snow, embers or fireflies over an area
func _air(kind: String, at: Vector3, ext: Vector3, n: int) -> CPUParticles3D:
	match kind:
		"ash":
			return _parts(at, ext, n, Color(0.62, 0.6, 0.6, 0.7), 0.09, Vector3(0.3, -0.6, 0.1), 9.0, false)
		"snow":
			return _parts(at, ext, n, Color(0.92, 0.95, 1.0, 0.85), 0.08, Vector3(0.4, -1.1, 0.2), 8.0, false)
		"embers":
			return _parts(at, ext, n, Color(1.0, 0.55, 0.2), 0.08, Vector3(0.1, 0.9, 0.0), 5.0, true)
		"flies":
			var c := _parts(at, ext, n, Color(0.85, 1.0, 0.45), 0.10, Vector3(0.2, 0.15, 0.1), 6.0, true)
			c.spread = 180.0
			return c
		"mist":
			return _parts(at, ext, n, Color(0.55, 0.6, 0.6, 0.16), 6.0, Vector3(0.25, 0.02, 0.0), 14.0, false)
		"gloam":
			return _parts(at, ext, n, Color(GLOAM, 0.6), 0.2, Vector3(0.0, 0.7, 0.0), 4.0, true)
	return _parts(at, ext, n, Color.WHITE, 0.1, Vector3.UP, 4.0)


# ------------------------------------------------------------------------------------------------ the kit: people
## one of the game's sprites standing in the set, feet on the ground; o: tint, flip, alpha, lean, scale
func _actor(nm: String, at: Vector3, o := {}) -> Sprite3D:
	var meta: Dictionary = main._meta
	var r: Array = meta.get(nm, meta["hero_down"])
	var s := Sprite3D.new()
	if nm in ["hero_down","hero_up"] and not o.has("lie"):
		s.texture=main.hero.portrait() if nm=="hero_down" else main.hero.story_back(_root)
	else:
		s.texture = main._sheet
		s.region_enabled = true
		s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.pixel_size = float(o.get("px", 0.03))
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if not o.has("lean") and not o.has("lie") else BaseMaterial3D.BILLBOARD_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	s.double_sided = true
	var tint: Color = o.get("tint", Color(0.92, 0.88, 0.84))
	s.modulate = Color(tint, float(o.get("alpha", 1.0)))
	if o.has("alpha"):
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.flip_h = bool(o.get("flip", false))
	s.offset = Vector2(0, float(r[3]) * 0.5)
	s.position = at
	if o.has("lean"):
		s.rotation = Vector3(float(o["lean"]), float(o.get("turn", 0.0)), 0.0)
		s.scale = Vector3(1.0, float(o.get("squash", 0.82)), 1.0)
	if o.has("lie"):
		s.rotation = Vector3(-PI * 0.5, float(o.get("turn", 0.0)), 0.0)
	(o.get("p", _root) as Node3D).add_child(s)
	_blob(at, float(r[2]) * 0.03 * 0.7, o.get("p", _root) as Node3D)
	return s


## a soft shadow on the ground
func _blob(at: Vector3, r: float, p: Node3D = null) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(r * 2.0, r * 1.3)
	var m := _mi(q, _shadem(Color(0, 0, 0, 0.55)), at + Vector3(0, 0.03, 0), p)
	m.rotation.x = -PI * 0.5


## the hero: his face when the camera is in front of him, his back when it is behind
func _hero(at: Vector3, facing: Vector3, o := {}) -> Array:
	var fr := _actor("hero_down", at, o)
	var o2 := o.duplicate()
	var bk := _actor("hero_up", at, o2)
	var fd := facing.normalized()
	_fx.append(func(_t: float):
		if _cam == null:
			return
		var front: bool = (_cam.global_position - fr.global_position).dot(fd) > 0.0
		fr.visible = front and fr.get_meta("show", true)
		bk.visible = not front and fr.get_meta("show", true))
	return [fr, bk]


## a piece of furniture from the game's interior pictures, standing in the set
func _prop(nm: String, at: Vector3, px := 0.03, p: Node3D = null) -> Sprite3D:
	var rects = main.get("_int_rects")
	var atlas = main.get("_int_atlas")
	if atlas == null or not (rects is Dictionary) or not (rects as Dictionary).has(nm):
		return null
	var r: Array = rects[nm]
	var s := Sprite3D.new()
	s.texture = atlas
	s.region_enabled = true
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.pixel_size = px
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	s.modulate = Color(0.85, 0.8, 0.76)
	s.offset = Vector2(0, float(r[3]) * 0.5)
	s.position = at
	(p if p != null else _root).add_child(s)
	return s


# ------------------------------------------------------------------------------------------------ the kit: buildings
func _roofc(i: int) -> Color:
	return [Color(0.36, 0.17, 0.12), Color(0.27, 0.2, 0.17), Color(0.3, 0.24, 0.2), Color(0.42, 0.22, 0.14)][posmod(i, 4)]


## a house: walls, a pitched roof, a door, windows (returned, to light them), a chimney
func _house(at: Vector3, rot: float, w: float, d: float, h: float, wall := "w_timber", roof := Color(0.36, 0.17, 0.12),
		p: Node3D = null) -> Array:
	var n := _n(at, p)
	n.rotation.y = rot
	_box(Vector3(w, h, d), _wallm(wall, Color(0.9, 0.85, 0.8)), Vector3(0, h * 0.5, 0), n)
	var rh := minf(w, d) * 0.6
	_prism(Vector3(w + 0.5, rh, d + 0.5), _wallm("f_planks", roof * 2.2, 0.7), Vector3(0, h + rh * 0.5, 0), n)
	_box(Vector3(0.9, 1.7, 0.1), _col(Color(0.16, 0.09, 0.05)), Vector3(0, 0.85, d * 0.5 + 0.03), n)
	var wins: Array = []
	for wx in [-w * 0.3, w * 0.3]:
		wins.append(_box(Vector3(0.55, 0.65, 0.08), _col(Color(0.06, 0.05, 0.06)), Vector3(wx, h * 0.62, d * 0.5 + 0.03), n))
	wins.append(_box(Vector3(0.08, 0.65, 0.55), _col(Color(0.06, 0.05, 0.06)), Vector3(w * 0.5 + 0.03, h * 0.62, 0), n))
	_box(Vector3(0.5, rh + 1.0, 0.5), _wallm("w_stone", Color(0.8, 0.78, 0.76)), Vector3(w * 0.25, h + rh * 0.5 + 0.3, -d * 0.18), n)
	return wins


const WIN_ON := Color(1.0, 0.72, 0.36)


## light windows: at once, or each at its own moment between a and b
func _light_windows(wins: Array, a := -1.0, b := -1.0) -> void:
	var on := _glow(WIN_ON, 1.6)
	var off := _col(Color(0.06, 0.05, 0.06))
	for w in wins:
		var mw := w as MeshInstance3D
		if a < 0.0:
			mw.material_override = on
			continue
		var when := _rng.randf_range(a, b)
		_fx.append(func(t: float): mw.material_override = on if t >= when else off)


func _tower(at: Vector3, r: float, h: float, roof := true, wall := "w_stone", p: Node3D = null) -> Node3D:
	var n := _n(at, p)
	_cyl(r * 0.92, r, h, _wallm(wall, Color(0.85, 0.83, 0.82)), Vector3(0, h * 0.5, 0), n, 14)
	if roof:
		_cyl(0.0, r * 1.25, r * 2.4, _wallm("f_planks", Color(0.55, 0.3, 0.24), 0.7), Vector3(0, h + r * 1.2, 0), n, 14)
	else:
		_cyl(r * 1.08, r * 1.08, 0.5, _wallm(wall, Color(0.85, 0.83, 0.82)), Vector3(0, h + 0.25, 0), n, 14)
		for i in 8:
			var a := TAU * i / 8.0
			_box(Vector3(0.55, 0.7, 0.55), _wallm(wall, Color(0.85, 0.83, 0.82)), Vector3(cos(a) * r, h + 0.85, sin(a) * r), n)
	_box(Vector3(0.25, 0.9, 0.25), _glow(WIN_ON, 1.2), Vector3(0, h * 0.72, r * 0.95), n)
	return n


## a stretch of wall with battlements, from a to b
func _wallseg(a: Vector3, b: Vector3, h := 5.0, th := 1.4, p: Node3D = null) -> MeshInstance3D:
	var mid := (a + b) * 0.5
	var ln := a.distance_to(b)
	var m := _box(Vector3(ln, h, th), _wallm("w_stone", Color(0.82, 0.8, 0.8)), mid + Vector3(0, h * 0.5, 0), p)
	m.rotation.y = -atan2(b.z - a.z, b.x - a.x)
	var cnt := int(ln / 1.3)
	for i in cnt:
		var x := -ln * 0.5 + (i + 0.5) * ln / cnt
		_box(Vector3(0.6, 0.7, th + 0.1), _wallm("w_stone", Color(0.82, 0.8, 0.8)), Vector3(x, h * 0.5 + 0.35, 0), m)
	return m


## a gate between two towers; returns its two doors' hinges (turn them to open)
func _gate(at: Vector3, rot: float, w := 7.0, h := 6.5, p: Node3D = null) -> Array:
	var n := _n(at, p)
	n.rotation.y = rot
	_tower(Vector3(-w * 0.5 - 1.6, 0, 0), 2.6, h + 6.0, false, "w_stone", n)
	_tower(Vector3(w * 0.5 + 1.6, 0, 0), 2.6, h + 6.0, false, "w_stone", n)
	_box(Vector3(w + 2.0, 3.2, 3.0), _wallm("w_stone", Color(0.82, 0.8, 0.8)), Vector3(0, h + 1.6, 0), n)
	var wood := _wallm("f_planks", Color(0.75, 0.55, 0.4), 0.8)
	var hl := _n(Vector3(-w * 0.5, 0, 0), n)
	_box(Vector3(w * 0.5, h, 0.35), wood, Vector3(w * 0.25, h * 0.5, 0), hl)
	var hr := _n(Vector3(w * 0.5, 0, 0), n)
	_box(Vector3(w * 0.5, h, 0.35), wood, Vector3(-w * 0.25, h * 0.5, 0), hr)
	for sx in [-1.0, 1.0]:
		_fire(Vector3(sx * (w * 0.5 + 0.2), h - 0.6, 1.0), 0.45, WARM, n)
	return [hl, hr]


## a ring of walls and towers round c, with a gap toward +z for a gate
func _ring(c: Vector3, r: float, n: int, h := 6.0, gap := true) -> void:
	var off := PI * 0.5 - PI / n                     # stretch 0 is centred on +z
	for i in n:
		var a0 := off + TAU * i / n
		var a1 := off + TAU * (i + 1) / n
		var p0 := c + Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := c + Vector3(cos(a1), 0, sin(a1)) * r
		_tower(p0, 1.7, h + 3.5, i % 2 == 0)
		if gap and i == 0:
			continue
		_wallseg(p0, p1, h, 1.4)


func _dead_tree(at: Vector3, h: float, p: Node3D = null) -> void:
	var bark := _col(Color(0.13, 0.1, 0.09))
	var n := _n(at, p)
	n.rotation.y = _rng.randf() * TAU
	_cyl(h * 0.025, h * 0.07, h, bark, Vector3(0, h * 0.5, 0), n, 6)
	for i in 4:
		var y := h * (0.45 + 0.13 * i)
		var dir := Vector3(cos(i * 2.1), 0.8 + 0.2 * i, sin(i * 2.1)).normalized()
		var bl := h * (0.35 - 0.05 * i)
		var b := _cyl(h * 0.008, h * 0.03, bl, bark, Vector3(0, y, 0) + dir * bl * 0.5, n, 5)
		b.basis = _along(dir)


func _pine(at: Vector3, h: float, col := Color(0.09, 0.17, 0.14), p: Node3D = null) -> void:
	var n := _n(at, p)
	_cyl(h * 0.03, h * 0.05, h * 0.35, _col(Color(0.16, 0.11, 0.08)), Vector3(0, h * 0.17, 0), n, 6)
	for i in 3:
		var r := h * (0.3 - 0.07 * i)
		_cyl(0.0, r, h * 0.42, _col(col.lightened(0.05 * i)), Vector3(0, h * (0.38 + 0.2 * i), 0), n, 8)


func _oak(at: Vector3, h: float, col := Color(0.12, 0.2, 0.1), p: Node3D = null) -> void:
	var n := _n(at, p)
	_cyl(h * 0.06, h * 0.1, h * 0.55, _col(Color(0.18, 0.13, 0.09)), Vector3(0, h * 0.27, 0), n, 7)
	for i in 4:
		var a := i * 1.7
		_ball(h * (0.26 - 0.02 * i), _col(col.lightened(0.04 * i)), Vector3(cos(a) * h * 0.14, h * (0.62 + 0.06 * i), sin(a) * h * 0.14), n, 8)


func _rock(at: Vector3, s: float, col := Color(0.2, 0.19, 0.2), p: Node3D = null) -> MeshInstance3D:
	var m := _ball(s, _col(col, 1.0), at, p, 6)
	m.scale = Vector3(_rng.randf_range(0.8, 1.4), _rng.randf_range(0.5, 0.9), _rng.randf_range(0.8, 1.3))
	m.rotation.y = _rng.randf() * TAU
	return m


## a street lamp; returns its light (off unless lit)
func _lamp(at: Vector3, col := WARM, lit := true, p: Node3D = null) -> OmniLight3D:
	var n := _n(at, p)
	_cyl(0.05, 0.07, 3.0, _col(Color(0.1, 0.09, 0.09), 0.6, 0.5), Vector3(0, 1.5, 0), n, 6)
	_box(Vector3(0.3, 0.38, 0.3), _glow(col, 1.8) if lit else _col(Color(0.1, 0.1, 0.1)), Vector3(0, 3.1, 0), n)
	var l := _light(Vector3(0, 3.0, 0), col, 1.6 if lit else 0.0, 7.0, n, lit)
	if lit:
		_halo(Vector3(0, 3.1, 0), col, 1.6, n)
	return l


func _brazier(at: Vector3, col := WARM, p: Node3D = null) -> Node3D:
	var n := _n(at, p)
	_cyl(0.06, 0.09, 1.0, _col(Color(0.12, 0.1, 0.09), 0.5, 0.6), Vector3(0, 0.5, 0), n, 6)
	_cyl(0.45, 0.25, 0.3, _col(Color(0.16, 0.13, 0.1), 0.5, 0.6), Vector3(0, 1.1, 0), n, 10)
	_fire(Vector3(0, 1.15, 0), 0.7, col, n)
	return n


func _bell(at: Vector3, s := 1.0, p: Node3D = null) -> Node3D:
	var n := _n(at, p)
	var bronze := _col(Color(0.5, 0.34, 0.16), 0.35, 0.8)
	_cyl(0.38 * s, 0.85 * s, 1.1 * s, bronze, Vector3(0, -0.55 * s, 0), n, 16)
	_ball(0.38 * s, bronze, Vector3(0, 0, 0), n, 12)
	var t := TorusMesh.new()
	t.inner_radius = 0.78 * s
	t.outer_radius = 0.95 * s
	_mi(t, bronze, Vector3(0, -1.1 * s, 0), n)
	return n


func _ship(at: Vector3, rot: float, p: Node3D = null) -> Node3D:
	var n := _n(at, p)
	n.rotation.y = rot
	var wood := _wallm("f_planks", Color(0.6, 0.45, 0.34), 0.6)
	_box(Vector3(2.4, 1.3, 7.0), wood, Vector3(0, 0.25, 0), n)
	var bow := _prism(Vector3(2.4, 2.4, 1.3), wood, Vector3(0, 0.25, 4.7), n)
	bow.rotation.x = PI * 0.5
	_box(Vector3(2.0, 0.7, 1.6), wood, Vector3(0, 1.25, -2.8), n)
	_box(Vector3(2.2, 0.08, 7.0), _col(Color(0.3, 0.2, 0.12)), Vector3(0, 0.92, 0), n)
	for z in [-1.0, 1.6]:
		_cyl(0.09, 0.12, 7.0, _col(Color(0.22, 0.15, 0.09)), Vector3(0, 4.3, z), n, 6)
		_box(Vector3(3.0, 2.6, 0.06), _col(Color(0.4, 0.36, 0.3)), Vector3(0, 4.7, z + 0.16), n)
	return n


func _lighthouse(at: Vector3, p: Node3D = null) -> Node3D:
	var n := _n(at, p)
	_cyl(1.0, 1.5, 9.0, _col(Color(0.78, 0.76, 0.72)), Vector3(0, 4.5, 0), n, 12)
	for y in [3.0, 6.2]:
		_cyl(1.3, 1.36, 0.9, _col(Color(0.5, 0.1, 0.08)), Vector3(0, y, 0), n, 12)
	_cyl(0.85, 0.85, 1.2, _glow(Color(1.0, 0.88, 0.55), 2.5), Vector3(0, 9.6, 0), n, 10)
	_cyl(0.0, 1.3, 1.5, _col(Color(0.3, 0.08, 0.06)), Vector3(0, 10.95, 0), n, 10)
	var piv := _n(Vector3(0, 9.6, 0), n)
	var beam := _cyl(4.0, 0.35, 40.0, _addm(Color(1.0, 0.85, 0.5, 0.16), false), Vector3(0, 0, 20.0), piv, 12)
	beam.rotation.x = PI * 0.5
	_halo(Vector3(0, 9.6, 0), Color(1.0, 0.85, 0.5), 7.0, n)
	_light(Vector3(0, 9.6, 0), Color(1.0, 0.85, 0.55), 3.0, 30.0, n)
	_fx.append(func(t: float): piv.rotation.y = t * 0.8)
	return n


# ------------------------------------------------------------------------------------------------ the kit: the story's things
func _shard(at: Vector3, col := GOLD, p: Node3D = null) -> Node3D:
	var n := _n(at, p)
	var s := SphereMesh.new()
	s.radius = 0.22
	s.height = 0.75
	s.radial_segments = 4
	s.rings = 2
	var cr := _mi(s, _glow(col.lightened(0.3), 3.0), Vector3.ZERO, n)
	_halo(Vector3.ZERO, col, 2.2, n)
	var l := _light(Vector3.ZERO, col, 2.5, 8.0, n)
	n.set_meta("light", l)
	_fx.append(func(t: float): cr.rotation.y = t * 1.6)
	return n


## the shard rises out of `at` between a and b (its light swelling), and bobs once it is up
func _rise(sh: Node3D, at: Vector3, a: float, b: float, up := 1.6) -> void:
	var l := sh.get_meta("light") as OmniLight3D
	_fx.append(func(t: float):
		var k := _ease(a, b, t)
		sh.position = at + Vector3(0, up * k + 0.08 * sin(t * 2.0) * k, 0)
		sh.scale = Vector3.ONE * maxf(0.01, k)
		l.light_energy = 3.0 * k)


func _cinder(at: Vector3, p: Node3D = null) -> Node3D:
	var n := _n(at, p)
	_ball(0.07, _glow(Color(1.0, 0.85, 0.5), 4.0), Vector3.ZERO, n, 8)
	_halo(Vector3.ZERO, Color(1.0, 0.6, 0.25), 0.9, n)
	_parts(Vector3.ZERO, Vector3(0.04, 0.04, 0.04), 10, Color(1.0, 0.7, 0.3), 0.05, Vector3(0, 0.5, 0), 0.8, true, n)
	var l := _light(Vector3.ZERO, Color(1.0, 0.65, 0.3), 1.4, 4.5, n)
	n.set_meta("light", l)
	return n


func _sun(at: Vector3, r: float) -> Node3D:
	var n := _n(at)
	_ball(r, _glow(Color(1.0, 0.92, 0.7), 4.0), Vector3.ZERO, n, 18)
	_halo(Vector3.ZERO, Color(1.0, 0.8, 0.45), r * 7.0, n)
	_halo(Vector3.ZERO, Color(1.0, 0.95, 0.8), r * 3.0, n)
	return n


func _black_sun(at: Vector3, r: float) -> Node3D:
	var n := _n(at)
	var sm := ShaderMaterial.new()
	sm.shader = _shader("blacksun", """
shader_type spatial;
render_mode unshaded;
uniform vec4 rim : source_color = vec4(0.6, 0.25, 0.95, 1.0);
uniform float beat = 1.6;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float p = 0.75 + 0.25 * sin(TIME * beat);
	ALBEDO = vec3(0.012, 0.0, 0.02) + rim.rgb * f * p * 1.3;
}
""")
	_ball(r, sm, Vector3.ZERO, n, 24)
	_halo(Vector3.ZERO, Color(GLOAM, 0.55), r * 4.0, n)
	return n


func _crown(at: Vector3, p: Node3D = null) -> Node3D:
	var n := _n(at, p)
	var t := TorusMesh.new()
	t.inner_radius = 0.13
	t.outer_radius = 0.18
	_mi(t, _glow(Color(1.0, 0.75, 0.3), 2.5), Vector3.ZERO, n)
	for i in 8:
		var a := TAU * i / 8.0
		_cyl(0.0, 0.03, 0.14, _glow(Color(1.0, 0.8, 0.35), 2.5), Vector3(cos(a) * 0.155, 0.08, sin(a) * 0.155), n, 4)
	_halo(Vector3.ZERO, Color(1.0, 0.7, 0.3), 1.0, n)
	return n


## a beam of light from a toward b; returns its holder (scale its y to grow it)
func _beam(a: Vector3, b: Vector3, col: Color, r := 0.4) -> Node3D:
	var n := _n(a)
	n.basis = _along(b - a)
	var ln := a.distance_to(b)
	_cyl(r * 0.6, r, ln, _addm(Color(col, 0.55), false), Vector3(0, ln * 0.5, 0), n, 8)
	_cyl(r * 2.2, r * 3.0, ln, _addm(Color(col, 0.12), false), Vector3(0, ln * 0.5, 0), n, 8)
	return n


## a dark see-through dome (the Gloam, spreading)
func _dome(at: Vector3, col: Color) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 24
	s.rings = 12
	return _mi(s, _shadem(col, false), at)


# ------------------------------------------------------------------------------------------------ shared sets
## Last Bell and the old kingdom round it; the crater (when on) lies 60 m north
func _kh(x: float, z: float) -> float:
	var h := 2.6 * _nz.get_noise_2d(x, z) + 1.2 * _nz.get_noise_2d(x * 3.1 + 40.0, z * 3.1)
	h *= smoothstep(26.0, 40.0, Vector2(x, z).length())
	if _crater_on:
		var dc := Vector2(x, z + 60.0).length()
		h -= 11.0 * (1.0 - smoothstep(0.0, 17.0, dc))
		h += 3.2 * exp(-pow((dc - 18.0) / 3.6, 2.0))
	return h


func _kc(c: Vector3) -> Color:
	var dc := Vector2(c.x, c.z + 60.0).length()
	var g := Color(0.2, 0.22, 0.14).lerp(Color(0.26, 0.24, 0.16), _nz.get_noise_2d(c.x * 4.0, c.z * 4.0) * 0.5 + 0.5)
	if _crater_on and dc < 17.0:
		g = Color(0.16, 0.1, 0.08).lerp(Color(0.5, 0.18, 0.06), 1.0 - dc / 17.0)
	if Vector2(c.x, c.z).length() < 25.0:
		g = Color(0.26, 0.24, 0.22)
	return g


func _set_kingdom() -> Dictionary:
	var wins: Array = []
	_ring(Vector3.ZERO, 25.0, 12, 6.0, true)
	var gate := _gate(Vector3(0, 0, 25.0), 0.0)
	var keep := _n(Vector3(0, 0, -2))
	_box(Vector3(10, 11, 10), _wallm("w_stone", Color(0.8, 0.78, 0.78)), Vector3(0, 5.5, 0), keep)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_tower(Vector3(sx * 5.0, 0, sz * 5.0), 1.6, 15.0, true, "w_stone", keep)
	_tower(Vector3(0, 0, 0), 2.4, 22.0, true, "w_stone", keep)
	for bx in [-13.0, 13.0]:
		var bt := _tower(Vector3(bx, 0, -8), 1.7, 13.0, true)
		_bell(Vector3(0, 12.2, 0), 0.6, bt)
	for i in 34:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(9.5, 21.5)
		var at := Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(at.x) < 4.0 and at.z > 8.0:
			continue
		wins.append_array(_house(at, -a + PI * 0.5, _rng.randf_range(3.0, 4.6), _rng.randf_range(3.6, 5.2), _rng.randf_range(3.0, 4.2),
			"w_timber" if _rng.randf() < 0.6 else "w_stone", _roofc(i)))
	for i in 24:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(42.0, 110.0)
		var at := Vector3(cos(a) * r, 0, sin(a) * r)
		if Vector2(at.x, at.z + 60.0).length() < 24.0:
			continue
		at.y = _kh(at.x, at.z)
		if _rng.randf() < 0.5:
			_pine(at, _rng.randf_range(5.0, 9.0))
		else:
			_oak(at, _rng.randf_range(4.0, 7.0))
	return {"wins": wins, "gate": gate}


## Wick's End's square and its hearth
func _set_wicks(blaze_at: float) -> Dictionary:
	var hf := func(x: float, z: float) -> float: return 0.5 * _nz.get_noise_2d(x * 2.0, z * 2.0) * smoothstep(11.0, 20.0, Vector2(x, z).length())
	var cf := func(c: Vector3) -> Color:
		if Vector2(c.x, c.z).length() < 10.5:
			return Color(0.3, 0.28, 0.26)
		return Color(0.16, 0.18, 0.11).lerp(Color(0.2, 0.2, 0.13), _nz.get_noise_2d(c.x * 5.0, c.z * 5.0) * 0.5 + 0.5)
	_terrain(80.0, 50, hf, cf)
	_cyl(10.0, 10.0, 0.06, _wallm("f_flagstone", Color(0.62, 0.6, 0.6), 0.45), Vector3(0, 0.02, 0), null, 32)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.95
	ring.outer_radius = 1.55
	ring.rings = 16
	ring.ring_segments = 8
	var rm := _mi(ring, _wallm("w_stone", Color(0.7, 0.68, 0.66), 1.0), Vector3(0, 0.15, 0))
	rm.scale = Vector3(1, 0.6, 1)
	_cyl(1.0, 1.0, 0.08, _col(Color(0.06, 0.04, 0.03)), Vector3(0, 0.12, 0), null, 16)
	var embers := _n(Vector3(0, 0.15, 0))
	_parts(Vector3(0, 0.05, 0), Vector3(0.5, 0.02, 0.5), 10, Color(1.0, 0.35, 0.1), 0.18, Vector3(0, 0.4, 0), 1.2, true, embers)
	_halo(Vector3(0, 0.2, 0), Color(1.0, 0.3, 0.1), 1.6, embers)
	var el := _light(Vector3(0, 0.5, 0), Color(1.0, 0.35, 0.12), 0.9, 5.0, embers, true)
	var blaze := _fire(Vector3(0, 0.15, 0), 2.2, WARM)
	blaze.visible = false
	var wins: Array = []
	var kinds := ["w_timber", "w_timber", "w_stone", "w_logs"]
	for i in 11:
		var a := TAU * i / 11.0 + 0.2
		var r := 13.5 + _rng.randf_range(-0.8, 1.2)
		if i == 3:
			continue
		wins.append_array(_house(Vector3(cos(a) * r, 0, sin(a) * r), -a - PI * 0.5, _rng.randf_range(3.6, 4.6), _rng.randf_range(4.0, 5.0),
			_rng.randf_range(3.0, 3.8), kinds[i % 4], _roofc(i)))
	var cha := _n(Vector3(cos(TAU * 3 / 11.0 + 0.2) * 14.5, 0, sin(TAU * 3 / 11.0 + 0.2) * 14.5))
	cha.rotation.y = -(TAU * 3 / 11.0 + 0.2) - PI * 0.5
	wins.append_array(_house(Vector3.ZERO, 0.0, 5.0, 7.0, 4.2, "w_stone", Color(0.25, 0.22, 0.2), cha))
	_tower(Vector3(0, 0, -4.0), 1.3, 10.0, true, "w_stone", cha)
	var lamps: Array = []
	for i in 6:
		var a := TAU * i / 6.0 + 0.5
		lamps.append(_lamp(Vector3(cos(a) * 8.5, 0, sin(a) * 8.5), WARM, true))
	for i in 10:
		var a := _rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(20.0, 34.0)
		at.y = float(hf.call(at.x, at.z))
		if i % 2 == 0:
			_dead_tree(at, _rng.randf_range(5.0, 8.0))
		else:
			_pine(at, _rng.randf_range(5.0, 8.0))
	_air("embers", Vector3(0, 1.0, 0), Vector3(1, 0.3, 1), 8)
	if blaze_at >= 0.0:
		var bl := blaze.get_meta("light") as OmniLight3D
		_fx.append(func(t: float):
			var k := _ease(blaze_at, blaze_at + 3.0, t)
			blaze.visible = k > 0.02
			embers.visible = k < 0.6
			bl.set_meta("base", 3.2 * k)
			el.set_meta("base", 0.9 * (1.0 - k)))
	return {"wins": wins, "lamps": lamps}


## the throne room of Last Bell (gold: the Ember King's)
func _set_throne(gold: bool) -> Dictionary:
	var stone := _wallm("w_stone", Color(0.7, 0.68, 0.68), 0.5)
	_box(Vector3(15, 0.2, 40), _wallm("f_flagstone", Color(0.6, 0.58, 0.58), 0.4), Vector3(0, -0.1, -12))
	_box(Vector3(3.0, 0.03, 30), _col(Color(0.42, 0.06, 0.06)), Vector3(0, 0.02, -10))
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.6, 11, 40), stone, Vector3(sx * 7.5, 5.5, -12))
		for i in 6:
			var z := -2.0 - i * 4.8
			_cyl(0.55, 0.65, 9.0, stone, Vector3(sx * 4.6, 4.5, z), null, 10)
			_box(Vector3(1.6, 0.5, 1.6), stone, Vector3(sx * 4.6, 0.25, z))
			_box(Vector3(0.08, 3.6, 1.5), _col(Color(0.45, 0.07, 0.07)), Vector3(sx * 7.15, 5.5, z - 2.4))
			_box(Vector3(0.1, 0.18, 1.7), _glow(Color(0.9, 0.7, 0.3), 1.2), Vector3(sx * 7.12, 7.35, z - 2.4))
			_box(Vector3(0.1, 2.6, 0.6), _glow(Color(0.45, 0.6, 1.0), 0.8), Vector3(sx * 7.18, 8.4, z), null)
	_box(Vector3(15, 11, 0.6), stone, Vector3(0, 5.5, -31))
	for i in 3:
		_box(Vector3(6.0 - i * 1.2, 0.3, 3.0 - i * 0.6), stone, Vector3(0, 0.15 + i * 0.3, -26.5 - i * 0.3))
	var throne := _n(Vector3(0, 0.9, -27.4))
	var tc := _col(Color(0.75, 0.55, 0.2), 0.35, 0.8)
	var tr := _col(Color(0.4, 0.05, 0.06))
	_box(Vector3(1.6, 0.5, 1.1), tc, Vector3(0, 0.25, 0), throne)
	_box(Vector3(1.3, 0.12, 0.9), tr, Vector3(0, 0.56, 0.05), throne)
	_box(Vector3(1.6, 2.8, 0.3), tc, Vector3(0, 1.4, -0.45), throne)
	_box(Vector3(1.2, 2.2, 0.08), tr, Vector3(0, 1.4, -0.28), throne)
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.22, 0.6, 1.0), tc, Vector3(sx * 0.75, 0.55, 0.05), throne)
	_cyl(0.0, 0.35, 0.6, tc, Vector3(0, 3.1, -0.45), throne, 8)
	var fc := Color(1.0, 0.85, 0.5) if gold else WARM
	for z in [-6.0, -14.0, -22.0]:
		for sx in [-2.6, 2.6]:
			_brazier(Vector3(sx, 0, z), fc)
	_sky(Color(0.02, 0.02, 0.03), Color(0.04, 0.03, 0.04), Color(0.05, 0.04, 0.05), 0.02, Color(0.4, 0.34, 0.32), 0.5)
	if gold:
		_light(Vector3(0, 4, -24), Color(1.0, 0.78, 0.4), 5.0, 22.0, null, true)
		_air("embers", Vector3(0, 2, -18), Vector3(6, 2, 10), 40)
	return {"throne": throne}


## the rim of the Maw: a bowl 35 m deep, its middle 50 m north
func _rh(x: float, z: float) -> float:
	var dc := Vector2(x, z + 50.0).length()
	var h := -34.0 * (1.0 - smoothstep(10.0, 42.0, dc)) + 2.0 * exp(-pow((dc - 43.0) / 4.0, 2.0))
	return h + 1.2 * _nz.get_noise_2d(x * 2.0, z * 2.0)


# ------------------------------------------------------------------------------------------------ the scenes
func _s_sunfall() -> void:
	_sky(Color(0.22, 0.4, 0.75), Color(0.85, 0.76, 0.6), Color(0.62, 0.66, 0.74), 0.0028, Color(0.75, 0.75, 0.8), 0.55)
	var sl := _sun_light(Vector3(-40, 20, 0), Color(1.0, 0.88, 0.7), 1.4)
	_crater_on = false
	var before := _terrain(260.0, 70, _kh, _kc)
	_crater_on = true
	var after := _terrain(260.0, 70, _kh, _kc)
	after.visible = false
	var k := _set_kingdom()
	_light_windows(k["wins"], 14.0, 22.0)
	var sun := _sun(Vector3(25, 95, -150), 6.0)
	var trail := _parts(Vector3.ZERO, Vector3(2, 2, 2), 60, Color(1.0, 0.7, 0.3), 1.6, Vector3.ZERO, 2.5, true, sun)
	trail.local_coords = false
	var cl := _light(Vector3(0, 4, -60), Color(1.0, 0.4, 0.12), 0.0, 60.0)
	var glow := _halo(Vector3(0, -2, -60), Color(1.0, 0.45, 0.15), 40.0)
	glow.visible = false
	var dome := _dome(Vector3(0, -4, -60), Color(0.12, 0.04, 0.18, 0.55))
	dome.visible = false
	var wisps := _air("gloam", Vector3(0, 0, -60), Vector3(14, 1, 14), 50)
	wisps.visible = false
	var shards: Array = []
	for i in 8:
		var s := _shard(Vector3(0, 0, -60))
		s.visible = false
		var dir := Vector3(cos(TAU * i / 8.0 + 0.3), 0, sin(TAU * i / 8.0 + 0.3))
		var far := 90.0 + 20.0 * (i % 3)
		shards.append(s)
		_fx.append(func(t: float):
			var u := clampf((t - 12.0) / 3.6, 0.0, 1.0)
			s.visible = t > 12.0 and u < 1.0
			s.scale = Vector3.ONE * 2.0
			s.position = Vector3(0, 0, -60) + dir * far * u + Vector3(0, 55.0 * 4.0 * u * (1.0 - u), 0))
	var top0 := Color(0.22, 0.4, 0.75)
	var hor0 := Color(0.85, 0.76, 0.6)
	_fx.append(func(t: float):
		var f := clampf((t - 6.0) / 5.8, 0.0, 1.0)
		sun.visible = t < 11.9
		sun.position = Vector3(25, 95, -150).lerp(Vector3(0, 0, -60), f * f)
		var imp := t >= 11.8
		before.visible = not imp
		after.visible = imp
		glow.visible = imp
		_flash = clampf(1.0 - (t - 11.8) / 1.4, 0.0, 1.0) if imp else 0.0
		var night := _ease(11.8, 17.0, t)
		_skym.sky_top_color = top0.lerp(Color(0.015, 0.01, 0.03), night)
		_skym.sky_horizon_color = hor0.lerp(Color(0.14, 0.05, 0.14), night)
		_skym.ground_horizon_color = _skym.sky_horizon_color
		_env.ambient_light_color = Color(0.75, 0.75, 0.8).lerp(Color(0.35, 0.25, 0.45), night)
		_env.ambient_light_energy = lerpf(0.55, 0.35, night)
		_env.fog_light_color = Color(0.62, 0.66, 0.74).lerp(Color(0.12, 0.05, 0.16), night)
		_env.fog_density = lerpf(0.0028, 0.012, night)
		_day_tone(1.0 - night)
		sl.light_energy = lerpf(1.4, 0.15, _ease(8.0, 13.0, t))
		cl.light_energy = 6.0 * _ease(11.8, 12.4, t)
		var g := _ease(13.0, 24.0, t)
		dome.visible = g > 0.0
		dome.scale = Vector3.ONE * lerpf(4.0, 75.0, g)
		wisps.visible = imp)
	_shot(6.0, Vector3(34, 20, 46), Vector3(0, 5, -8), Vector3(26, 15, 36), Vector3(0, 8, -18), "",
		"Before the Sunfall, the Sun Kingdom ruled from Last Bell, under a crest of eight rays.")
	_shot(5.8, Vector3(-30, 14, 60), Vector3(14, 60, -110), Vector3(-28, 13, 56), Vector3(3, 12, -62), "",
		"Then, one bright noon, the sun fell.", 60.0)
	_shot(5.6, Vector3(64, 46, 34), Vector3(0, 0, -58), Vector3(54, 40, 26), Vector3(0, 2, -60), "",
		"It struck the heart of the old kingdom and broke into eight burning shards.")
	_shot(6.5, Vector3(2, 8.8, -23), Vector3(0, 3, -60), Vector3(1, 9.2, -25.5), Vector3(0, 6, -60), "",
		"Out of the crater spilled its shadow: the Gloam. Cold and patient, it wants the whole world to be still.")
	_shot(5.6, Vector3(0, 32, 62), Vector3(0, 0, -20), Vector3(0, 55, 96), Vector3(0, 0, -30), "",
		"Sixty years later, the last lights are going out.")


func _s_lamp() -> void:
	_sky(Color(0.06, 0.06, 0.08), Color(0.2, 0.19, 0.22), Color(0.22, 0.21, 0.24), 0.035, Color(0.4, 0.42, 0.5), 0.45)
	_sun_light(Vector3(-35, 60, 0), Color(0.6, 0.65, 0.8), 0.35)
	var hf := func(x: float, z: float) -> float: return 0.8 * _nz.get_noise_2d(x * 2.5, z * 2.5) * smoothstep(2.5, 9.0, Vector2(x, z).length())
	var cf := func(c: Vector3) -> Color: return Color(0.3, 0.29, 0.3).lerp(Color(0.4, 0.39, 0.39), _nz.get_noise_2d(c.x * 6.0, c.z * 6.0) * 0.5 + 0.5)
	_terrain(90.0, 60, hf, cf)
	for i in 9:
		var a := TAU * i / 9.0
		_rock(Vector3(cos(a) * 0.75, 0.05, sin(a) * 0.75), 0.18, Color(0.22, 0.21, 0.22))
	for i in 3:
		var lg := _cyl(0.06, 0.07, 1.0, _col(Color(0.07, 0.06, 0.06)), Vector3(0, 0.08, 0))
		lg.rotation = Vector3(PI * 0.5, i * 1.05, 0)
	for i in 14:
		var a := _rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(8.0, 40.0)
		at.y = float(hf.call(at.x, at.z))
		_dead_tree(at, _rng.randf_range(3.5, 7.0))
		_rock(at + Vector3(2, 0, 1), _rng.randf_range(0.3, 0.9))
	var lying := _actor("hero_down", Vector3(1.3, 0.06, 0.3), {"lie": true, "turn": 1.3})
	var hs := _hero(Vector3(1.0, 0, 0.6), Vector3(-0.3, 0, -1))
	(hs[0] as Node3D).set_meta("show", false)
	var lan := _n(Vector3(0.6, 0.0, 1.0))
	var iron := _col(Color(0.12, 0.11, 0.1), 0.5, 0.7)
	_box(Vector3(0.26, 0.04, 0.26), iron, Vector3(0, 0.02, 0), lan)
	_box(Vector3(0.24, 0.05, 0.24), iron, Vector3(0, 0.36, 0), lan)
	for sx in [-0.11, 0.11]:
		for sz in [-0.11, 0.11]:
			_box(Vector3(0.025, 0.34, 0.025), iron, Vector3(sx, 0.19, sz), lan)
	var cin := _cinder(Vector3(0.6, 0.18, 1.0))
	var cl := cin.get_meta("light") as OmniLight3D
	for i in 4:
		_halo(Vector3(-22 + i * 3.0, 1.5, -62 - i), WARM, 3.0)
	_air("ash", Vector3(0, 6, 0), Vector3(16, 4, 16), 220)
	_fx.append(func(t: float):
		var wake := _ease(3.0, 9.0, t)
		cin.scale = Vector3.ONE * lerpf(0.3, 1.0, wake)
		cl.light_energy = lerpf(0.15, 2.2, wake)
		var up := _ease(11.5, 14.0, t)
		var orbit := _ease(14.0, 16.0, t)
		var c0 := Vector3(0.6, 0.18 + 1.0 * up, 1.0)
		var o := Vector3(1.0 + cos(t * 1.7) * 0.7, 1.7 + 0.15 * sin(t * 2.3), 0.6 + sin(t * 1.7) * 0.7)
		cin.position = c0.lerp(o, orbit)
		var stand := t >= 13.0
		lying.visible = not stand
		(hs[0] as Node3D).set_meta("show", stand))
	_shot(6.0, Vector3(12, 9, 14), Vector3(0, 0, 0), Vector3(8, 5, 9), Vector3(0.5, 0, 0.5), "",
		"You wake in the ash beside a cold watchfire. A little sun burns over your heart.")
	_shot(5.5, Vector3(2.2, 0.6, 2.6), Vector3(0.6, 0.2, 1.0), Vector3(1.6, 0.5, 2.0), Vector3(0.6, 0.25, 1.0), "",
		"A lamplighter’s lantern rests in your hand. A spark inside it stirs.", 40.0)
	_shot(6.0, Vector3(-0.2, 1.5, -2.4), Vector3(0.9, 1.2, 0.6), Vector3(0.1, 1.6, -2.2), Vector3(0.95, 1.35, 0.6), "Cinder",
		"...You can carry me? Then carry me. I am Cinder. Let's find a fire.")
	_shot(6.0, Vector3(2.0, 2.2, 5.5), Vector3(-14, 1, -40), Vector3(2.4, 3.0, 7.0), Vector3(-16, 2, -52), "",
		"Someone is ringing the alarm at Wick’s End. Follow the gold arrow to the square.")


func _s_guttering() -> void:
	_sky(Color(0.02, 0.025, 0.05), Color(0.08, 0.07, 0.1), Color(0.07, 0.07, 0.1), 0.02, Color(0.3, 0.32, 0.45), 0.35)
	_sun_light(Vector3(-50, -30, 0), Color(0.5, 0.55, 0.8), 0.3)
	var w := _set_wicks(-1.0)
	_light_windows(w["wins"])
	var warm := Color(1.0, 0.86, 0.74)
	_hero(Vector3(0, 0, 6), Vector3(0, 0, -1))
	_actor("pip", Vector3(-1.6, 0, 4.5), {"tint": warm})
	_actor("noble", Vector3(2.0, 0, 3.0), {"tint": warm})
	_actor("farmer", Vector3(-3.0, 0, 1.0), {"tint": warm})
	_actor("beggar", Vector3(3.2, 0, -1.0), {"tint": warm})
	_actor("crier", Vector3(-2.4, 0, -2.6), {"tint": warm})
	_actor("merchant", Vector3(1.0, 0, -3.4), {"tint": warm})
	_shot(6.5, Vector3(16, 12, 20), Vector3(0, 1, 0), Vector3(10, 7, 13), Vector3(0, 1, 0), "",
		"Wick’s End. Its hearth burned for sixty years. Now only embers remain.")
	_shot(5.5, Vector3(-0.5, 1.4, 6.6), Vector3(-1.6, 1.1, 4.5), Vector3(-0.8, 1.35, 6.1), Vector3(-1.6, 1.15, 4.5), "Pip",
		"That lantern... that's Gran's! That's Maren's! Where did you find it?", 40.0)
	_shot(6.5, Vector3(3.5, 1.5, 6.6), Vector3(2.0, 1.25, 3.0), Vector3(3.2, 1.5, 5.8), Vector3(2.0, 1.3, 3.0), "Warden-Mayor Esk",
		"Find our Hearthshard in the Emberdeep. The Gloam Warden took it. Bring it back before our last fire dies.", 42.0)
	_shot(5.5, Vector3(0, 0.8, 7.6), Vector3(0, 1, 0), Vector3(0, 0.9, 5.2), Vector3(0, 1, 0), "Warden-Mayor Esk",
		"Wolves in the square! Help the watch, then bring our shard home.")


func _fallen_lord(title:String,kind:String,at:Vector3,yaw:float,height:float,start:float,finish:float) -> Node3D:
	var base:=_n(at)
	base.scale=Vector3.ONE*height
	base.rotation.y=yaw
	var body:=preload("res://lord_rig.gd").new()
	body.design=preload("res://lord_art.gd").design(title,kind)
	body.sculpt(base)
	# The rig controller stays off the canvas. Free it with its film set.
	base.tree_exiting.connect(body.free)
	_blob(at,1.4)
	_fx.append(func(t:float):
		var fold:=_ease(start,finish-1.7,t)
		var gone:=_ease(finish-1.35,finish,t)
		body.clock=t
		body.animate(0.,Vector2.DOWN,0.,"call",0.,0.,fold,0.,1.-fold)
		body.chest.rotation.x+=fold*.13
		body.head.rotation.x+=fold*.12
		for leg in body.legs:
			leg[0].rotation.x+=fold*.91
			leg[1].rotation.x-=fold*1.66
		base.position=at-Vector3.UP*height*(2.2*fold+43.*gone)
		base.visible=gone<.995)
	return base

func _s_warden() -> void:
	_sky(Color(0.0, 0.0, 0.0), Color(0.01, 0.01, 0.01), Color(0.02, 0.04, 0.03), 0.04, Color(0.35, 0.4, 0.36), 0.6)
	var hf := func(x: float, z: float) -> float:
		var d := Vector2(x, z * 0.8).length()
		return 0.25 * _nz.get_noise_2d(x * 6.0, z * 6.0) + 9.0 * smoothstep(8.0, 13.0, d)
	var cf := func(c: Vector3) -> Color: return Color(0.14, 0.12, 0.11).lerp(Color(0.2, 0.17, 0.14), clampf(c.y / 6.0, 0.0, 1.0))
	_terrain(40.0, 60, hf, cf)
	var wood := _wallm("w_logs", Color(0.7, 0.55, 0.42), 0.8)
	for z in [-5.0, 0.0, 5.0]:
		for sx in [-1.0, 1.0]:
			_box(Vector3(0.35, 5.0, 0.35), wood, Vector3(sx * 6.0, 2.5, z))
		_box(Vector3(12.6, 0.4, 0.4), wood, Vector3(0, 5.0, z))
	for sx in [-0.6, 0.6]:
		_box(Vector3(0.08, 0.08, 24), _col(Color(0.2, 0.18, 0.16), 0.4, 0.7), Vector3(sx, 0.05, 0))
	for i in 12:
		_box(Vector3(1.6, 0.08, 0.25), wood, Vector3(0, 0.03, -10 + i * 1.8))
	_prop("i_crates", Vector3(-4.5, 0, 2))
	_prop("i_barrel", Vector3(4.2, 0, 3))
	_prop("i_sacks", Vector3(-4.0, 0, -3))
	var pil := _cyl(0.6, 0.7, 2.2, _wallm("w_stone", Color(0.6, 0.58, 0.56)), Vector3(3.2, 1.1, -2.5), null, 10)
	pil.rotation.z = 0.2
	_fire(Vector3(-5.5, 2.2, 4.8), 0.4, WARM)
	_fire(Vector3(5.5, 2.2, 4.8), 0.4, WARM)
	_brazier(Vector3(-4.0, 0, -3.5))
	_brazier(Vector3(4.2, 0, -1.0))
	var wd := _fallen_lord("The Gloam Warden","warden",Vector3.ZERO,.18,.103,4.,11.)
	var gl := _light(Vector3(0.6, 2.6, 0.6), Color(0.69, 0.31, 1.0), 3.5, 13.0, null, true)
	var gw := _air("gloam", Vector3(0, 1.5, 0), Vector3(1.5, 1.2, 1.5), 30)
	_hero(Vector3(-1.6, 0, 4.2), Vector3(0.3, 0, -1))
	var sh := _shard(Vector3(0, 0.4, 0))
	_rise(sh, Vector3(0, 0.4, 0), 10.5, 14.0, 1.8)
	var cin := _cinder(Vector3(-1.2, 1.2, 4.2))
	_fx.append(func(t: float):
		var gone := _ease(7.5, 11.5, t)
		wd.position.x = sin(t * 30.0) * 0.028 * (1.0 - gone)
		gl.set_meta("base", 3.5 * (1.0 - gone) * (0.7 + 0.3 * sin(t * 17.0)))
		gw.emitting = gone < 0.8
		var fly := _ease(12.0, 15.5, t)*(1.-_ease(15.5,17.5,t))
		var o := Vector3(cos(t * 2.0) * 0.6, 2.2 + 0.1 * sin(t * 3.0), sin(t * 2.0) * 0.6)
		cin.position = Vector3(-.76, 1.3+.12*sin(3.*t), 4.13).lerp(o, fly))
	_shot(5.5, Vector3(5.0, 1.3, 7.5), Vector3(0, 2.0, 0), Vector3(3.0, 1.5, 8.0), Vector3(0, 2.0, 0), "",
		"The Gloam Warden falls.")
	_shot(5.0, Vector3(2.1, 2.4, 4.6), Vector3(0, 1.8, .7), Vector3(1.7, 1.6, 3.9), Vector3(0, .95, 1.0), "",
		"The Warden's grip breaks. A spark answers your lantern.", 45.0)
	_shot(5.5, Vector3(3.6, 1.0, 2.5), Vector3(0, 1.2, 0), Vector3(3.0, 2.6, 3.0), Vector3(0, 2.2, 0), "",
		"Out of the dark rises the Hearthshard, a piece of the fallen sun.")
	_shot(6.0, Vector3(-1.0, 1.8, 0.6), Vector3(-1.25, 1.1, 4.2), Vector3(-0.6, 1.5, 1.1), Vector3(-1.1, 1.25, 4.2), "Cinder",
		"I can carry the Hearthshard. Take me to Wick's End and light a torch or a fireplace.")


func _s_relit() -> void:
	_sky(Color(0.02, 0.025, 0.05), Color(0.08, 0.07, 0.1), Color(0.07, 0.07, 0.1), 0.016, Color(0.3, 0.32, 0.45), 0.35)
	_sun_light(Vector3(-50, -30, 0), Color(0.5, 0.55, 0.8), 0.3)
	var w := _set_wicks(3.0)
	_light_windows(w["wins"], 5.0, 11.0)
	var warm := Color(1.0, 0.88, 0.76)
	_hero(Vector3(0, 0, 4.5), Vector3(0, 0, -1))
	_actor("pip", Vector3(-1.6, 0, 4.0), {"tint": warm})
	_actor("noble", Vector3(2.2, 0, 3.6), {"tint": warm})
	_actor("farmer", Vector3(-3.2, 0, 0.8), {"tint": warm})
	_actor("crier", Vector3(3.0, 0, -1.6), {"tint": warm})
	_actor("herbalist", Vector3(-2.0, 0, -3.0), {"tint": warm})
	var roads := ["Mirewood", "Saltgrave", "Hollowpeak", "Ashen Waste", "Thornreach"]
	for i in roads.size():
		var a := TAU * i / roads.size() + 0.6
		var to := Vector3(cos(a) * 140.0, 70.0, sin(a) * 140.0)
		var bm := _beam(Vector3(0, 2.0, 0), to, GOLD, 0.35)
		var tip := _halo(Vector3.ZERO, GOLD, 6.0)
		_fx.append(func(t: float):
			var k := _ease(11.5 + i * 0.25, 14.5 + i * 0.25, t)
			bm.visible = k > 0.0
			bm.scale = Vector3(1, maxf(0.001, k), 1)
			tip.visible = k > 0.0
			tip.position = Vector3(0, 2.0, 0).lerp(to, k))
	_shot(6.0, Vector3(3.5, 2.0, 10.0), Vector3(0, 1.2, 0), Vector3(3.0, 2.2, 9.0), Vector3(0, 1.6, 0), "",
		"The Hearthshard comes home.")
	_shot(6.0, Vector3(8, 4, 10), Vector3(0, 2, 0), Vector3(12, 9, 16), Vector3(0, 2, 0), "",
		"Wick's End burns bright for the first time in a year.")
	_shot(6.0, Vector3(18, 14, 26), Vector3(0, 10, 0), Vector3(26, 24, 36), Vector3(0, 22, -10), "",
		"Then the shard throws five beams into the night, toward five far hearths that have gone dark.")
	_shot(5.5, Vector3(-1.9, 1.5, 7.7), Vector3(-1.1, .96, 4.0), Vector3(-1.75, 1.5, 7.5), Vector3(-1.1, 1.02, 4.0), "Pip",
		main.story.road_tip(), 40.0)


## the five shard scenes share their end: the shard rises from `at`, its light warm
func _s_bell() -> void:
	_sky(Color(0.03, 0.04, 0.04), Color(0.12, 0.15, 0.13), Color(0.16, 0.2, 0.17), 0.04, Color(0.35, 0.42, 0.4), 0.4)
	_sun_light(Vector3(-30, 40, 0), Color(0.6, 0.7, 0.75), 0.3)
	var hf := func(x: float, z: float) -> float:
		var isle := 1.0 - smoothstep(3.0, 5.0, Vector2(x * 0.6, z - 3.8).length())
		return lerpf(-0.9 + 0.9 * _nz.get_noise_2d(x * 3.0, z * 3.0), 0.15, isle)
	var cf := func(c: Vector3) -> Color: return Color(0.15, 0.17, 0.1).lerp(Color(0.22, 0.2, 0.12), _nz.get_noise_2d(c.x * 7.0, c.z * 7.0) * 0.5 + 0.5)
	_terrain(80.0, 60, hf, cf)
	_water(Vector2(120, 120), Vector3(0, 0.0, 0), Color(0.02, 0.04, 0.03), Color(0.08, 0.14, 0.1))
	var tw := _tower(Vector3(-1.5, -2.0, -9.0), 2.2, 13.0, true, "w_stone")
	tw.rotation.z = 0.22
	var bell := _bell(Vector3(2.2, 0.35, -3.2), 1.1)
	bell.rotation = Vector3(0.12, 0, 0.22)
	for i in 14:
		var a := _rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(6.0, 30.0)
		at.y = -0.3
		_dead_tree(at, _rng.randf_range(4.0, 8.0))
	var pale := Color(0.85, 0.88, 0.95)
	var ban: Array = []
	for b in [Vector3(-4, 1.2, -6), Vector3(3.5, 1.6, -9), Vector3(-1, 2.0, -12)]:
		ban.append(_actor("banshee", b, {"tint": pale, "alpha": 0.7}))
	_actor("ione", Vector3(-1.2, 0.15, 3.0), {"tint": Color(0.85, 0.88, 0.9)})
	_hero(Vector3(0.6, 0.15, 3.6), Vector3(0, 0, -1))
	var gl := _light(Vector3(2.2, 1.5, -3.2), Color(0.6, 0.4, 1.0), 2.5, 10.0, null, true)
	var sh := _shard(Vector3(2.2, 0.4, -3.2), GOLD)
	_rise(sh, Vector3(2.2, 0.4, -3.2), 12.5, 16.5, 1.8)
	_air("mist", Vector3(0, 0.4, -4), Vector3(14, 0.3, 10), 26)
	_fx.append(func(t: float):
		var go := _ease(13.5, 18.0, t)
		for i in ban.size():
			var s := ban[i] as Sprite3D
			s.modulate = Color(pale, 0.7 * (1.0 - go))
			s.position.y = [1.2, 1.6, 2.0][i] + 0.2 * sin(t * 1.5 + i) + 2.0 * go
		gl.set_meta("base", 2.5 * (1.0 - go)))
	_shot(6.5, Vector3(5, 2, 9), Vector3(0, 3, -8), Vector3(3, 1.6, 7), Vector3(0, 3, -8), "",
		"Under the Mirewood's black water, Sister Knell rang the drowned bell for the Gloam.")
	_shot(6.0, Vector3(-0.2, 1.4, 5.6), Vector3(-1.2, 1.25, 3.0), Vector3(-0.5, 1.4, 5.1), Vector3(-1.2, 1.3, 3.0), "Sister Ione",
		"Mother Knell... I'll pray for you. I'll pray for all of them.", 40.0)
	_shot(6.5, Vector3(4.5, 1.2, 2.2), Vector3(2.2, 1.0, -3.2), Vector3(3.6, 2.4, 1.2), Vector3(2.2, 2.2, -3.2), "",
		"The Bell Shard rises from the deep, and the Mirewood's dead fall quiet at last.")


func _s_ledger() -> void:
	_sky(Color(0.01, 0.02, 0.04), Color(0.05, 0.08, 0.12), Color(0.04, 0.06, 0.09), 0.02, Color(0.3, 0.38, 0.5), 0.4)
	_sun_light(Vector3(-30, 140, 0), Color(0.55, 0.65, 0.9), 0.5)
	var hf := func(x: float, z: float) -> float:
		var isle := 1.0 - smoothstep(3.5, 6.5, Vector2(x * 0.7, z - 1.5).length())
		return lerpf(-2.5, 0.8 + 0.35 * _nz.get_noise_2d(x * 5.0, z * 5.0), isle)
	var cf := func(c: Vector3) -> Color: return Color(0.08, 0.08, 0.09).lerp(Color(0.16, 0.15, 0.16), _nz.get_noise_2d(c.x * 8.0, c.z * 8.0) * 0.5 + 0.5)
	_terrain(60.0, 60, hf, cf)
	_water(Vector2(220, 220), Vector3(0, 0, 0), Color(0.01, 0.02, 0.04), Color(0.05, 0.09, 0.14))
	for i in 8:
		var a := _rng.randf() * TAU
		_rock(Vector3(cos(a) * _rng.randf_range(5, 9), 0.2, -3 + sin(a) * _rng.randf_range(3, 6)), _rng.randf_range(0.8, 1.8), Color(0.1, 0.1, 0.11))
	var wreck := _ship(Vector3(2.5, -0.5, -10.5), 0.9)
	wreck.rotation = Vector3(0.12, 0.9, 0.35)
	_cyl(0.05, 0.07, 2.6, _col(Color(0.15, 0.11, 0.08)), Vector3(-1.2, 1.8, -1.6), null, 6)
	_box(Vector3(0.6, 0.05, 0.05), _col(Color(0.15, 0.11, 0.08)), Vector3(-0.95, 3.05, -1.6))
	var lan := _n(Vector3(-0.7, 3.0, -1.6))
	_box(Vector3(0.22, 0.3, 0.22), _glow(Color(0.7, 1.0, 0.75), 1.6), Vector3(0, -0.4, 0), lan)
	_light(Vector3(0, -0.4, 0), Color(0.6, 0.95, 0.7), 1.6, 8.0, lan, true)
	_fx.append(func(t: float): lan.rotation.z = 0.35 * sin(t * 1.6))
	_actor("smuggler", Vector3(-3.0, 0.8, 1.0), {"tint": Color(0.78, 0.82, 0.92)})
	_actor("kestrel", Vector3(2.2, 0.8, 2.0), {"tint": Color(0.8, 0.84, 0.95)})
	_hero(Vector3(0.4, 0.8, 3.0), Vector3(0, 0, -1))
	var sh := _shard(Vector3(0.6, 0.6, -2.4), Color(0.55, 0.95, 0.9))
	_rise(sh, Vector3(0.6, 0.6, -2.4), 12.5, 16.0, 2.0)
	_air("mist", Vector3(0, 0.3, -6), Vector3(20, 0.3, 14), 18)
	_shot(6.5, Vector3(-7, 2.4, 5), Vector3(1.5, 1, -6), Vector3(-5.5, 2.0, 3), Vector3(2, 1, -7), "",
		"The Salt-Eyed Bosun bought a shard from the Black Lantern, and drowned holding it.")
	_shot(6.0, Vector3(3.3, 2.0, 4.6), Vector3(2.2, 1.95, 2.0), Vector3(3.0, 2.0, 4.1), Vector3(2.2, 2.0, 2.0), "Kestrel",
		"His ledger. Every buyer, every seller. Someone in Gallowsport is going to pay for this.", 40.0)
	_shot(6.0, Vector3(6, 4, 8), Vector3(0.5, 1.5, -2), Vector3(8, 6, 10), Vector3(0.5, 2, -2), "",
		"The Tide Shard comes home to Gallowsport.")


func _s_forge() -> void:
	_sky(Color(0.04, 0.05, 0.08), Color(0.3, 0.33, 0.4), Color(0.35, 0.38, 0.45), 0.03, Color(0.55, 0.6, 0.75), 0.45)
	_sun_light(Vector3(-40, 30, 0), Color(0.7, 0.78, 1.0), 0.5)
	var hf := func(x: float, z: float) -> float:
		var d := Vector2(x, z).length()
		return 0.3 * _nz.get_noise_2d(x * 4.0, z * 4.0) + 0.04 * pow(maxf(0.0, d - 11.0), 2.0) * (0.7 + 0.6 * _nz.get_noise_2d(x * 1.5, z * 1.5))
	var cf := func(c: Vector3) -> Color: return Color(0.72, 0.76, 0.84).lerp(Color(0.32, 0.33, 0.38), clampf((c.y - 4.0) / 18.0, 0.0, 1.0) * 0.6)
	_terrain(90.0, 60, hf, cf)
	var stone := _wallm("w_stone", Color(0.7, 0.72, 0.78))
	_box(Vector3(12, 6, 0.8), stone, Vector3(0, 3, -4.5))
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.8, 6, 8), stone, Vector3(sx * 6.0, 3, -1.0))
	var rf := _prism(Vector3(13, 2.5, 9), _wallm("f_planks", Color(0.5, 0.45, 0.45), 0.7), Vector3(0, 7.25, -1.0))
	rf.rotation.y = PI * 0.5
	_box(Vector3(3.4, 2.4, 2.0), stone, Vector3(-3.0, 1.2, -3.4))
	var mouth := _box(Vector3(1.6, 1.0, 0.1), _glow(Color(0.45, 0.65, 1.0), 2.0), Vector3(-3.0, 1.0, -2.35))
	_box(Vector3(1.2, 6.0, 1.2), stone, Vector3(-3.0, 5.0, -3.8))
	var iron := _col(Color(0.16, 0.16, 0.18), 0.4, 0.8)
	_box(Vector3(0.8, 0.6, 0.6), iron, Vector3(0, 0.3, 1.0))
	_box(Vector3(0.5, 0.35, 0.4), iron, Vector3(0, 0.75, 1.0))
	_box(Vector3(1.3, 0.3, 0.55), iron, Vector3(0, 1.05, 1.0))
	var horn := _cyl(0.0, 0.16, 0.5, iron, Vector3(0.88, 1.05, 1.0), null, 8)
	horn.rotation.z = PI * 0.5
	var blade := _box(Vector3(1.1, 0.04, 0.14), _glow(Color(0.25, 0.1, 0.35), 1.2), Vector3(0, 1.24, 1.0))
	_prop("i_anvil", Vector3(3.0, 0, -2.0))
	_prop("i_rack", Vector3(4.0, 0, -3.6))
	var cold := _light(Vector3(-3.0, 1.5, -1.6), Color(0.5, 0.7, 1.0), 3.0, 12.0, null, true)
	var hot := _light(Vector3(-3.0, 1.5, -1.6), Color(1.0, 0.55, 0.22), 0.0, 14.0, null, true)
	_actor("tova", Vector3(1.8, 0, 3.0), {"tint": Color(0.85, 0.88, 0.95)})
	_hero(Vector3(-0.6, 0, 3.5), Vector3(0, 0, -1))
	var sh := _shard(Vector3(0, 1.3, 1.0), Color(1.0, 0.6, 0.25))
	_rise(sh, Vector3(0, 1.3, 1.0), 12.5, 16.0, 1.2)
	_air("snow", Vector3(0, 8, 4), Vector3(18, 3, 14), 260)
	var sparks := _air("embers", Vector3(-3.0, 1.2, -2.2), Vector3(0.6, 0.2, 0.3), 30)
	var hotm := _glow(Color(1.0, 0.5, 0.15), 2.5)
	var coldm := _glow(Color(0.45, 0.65, 1.0), 2.0)
	_fx.append(func(t: float):
		var k := _ease(13.0, 17.0, t)
		cold.set_meta("base", 3.0 * (1.0 - k))
		hot.set_meta("base", 4.0 * k)
		mouth.material_override = hotm if k > 0.5 else coldm
		blade.scale = Vector3(maxf(0.01, 1.0 - k), 1, 1)
		sparks.emitting = k > 0.3)
	_shot(6.5, Vector3(6, 2.5, 9), Vector3(0, 1.5, -2), Vector3(4, 2.0, 6.5), Vector3(0, 1.5, -2), "",
		"Deep under Emberhold, the clan's founder hammered the Forge Shard into a black blade.")
	_shot(6.0, Vector3(2.7, 1.5, 5.5), Vector3(1.8, 1.35, 3.0), Vector3(2.4, 1.5, 5.0), Vector3(1.8, 1.4, 3.0), "Tova Ironsong",
		"So that's what became of him. An Ironsong keeps their word, even to the dead.", 40.0)
	_shot(6.0, Vector3(-3, 1.4, 4), Vector3(0, 1.4, 1), Vector3(-2.5, 2.2, 3), Vector3(0, 1.8, 1), "",
		"The forge fire wakes. The Forge Shard is free.")


func _s_furnace() -> void:
	_sky(Color(0.05, 0.02, 0.02), Color(0.35, 0.14, 0.07), Color(0.3, 0.14, 0.08), 0.025, Color(0.6, 0.4, 0.3), 0.45)
	_sun_light(Vector3(-25, 60, 0), Color(1.0, 0.6, 0.4), 0.4)
	var river := func(x: float) -> float: return -2.0 + 2.0 * sin(x * 0.2)
	var hf := func(x: float, z: float) -> float:
		var dz: float = z - float(river.call(x))
		return 1.2 * sin(x * 0.15) * cos(z * 0.12) + 0.4 * _nz.get_noise_2d(x * 3.0, z * 3.0) - 1.4 * exp(-pow(dz / 1.8, 2.0)) + 0.6
	var cf := func(c: Vector3) -> Color: return Color(0.24, 0.2, 0.18).lerp(Color(0.38, 0.32, 0.26), _nz.get_noise_2d(c.x * 4.0, c.z * 4.0) * 0.5 + 0.5)
	_terrain(80.0, 64, hf, cf)
	for i in 16:
		var x := -30.0 + i * 4.0
		var z: float = river.call(x)
		var slope := atan(0.4 * cos(x * 0.2))
		_lava(Vector2(4.4, 2.6), Vector3(x, -0.35, z), -slope)
		if i % 3 == 0:
			_light(Vector3(x, 0.6, z), Color(1.0, 0.45, 0.15), 2.5, 9.0, null, true)
	var glass := _addm(Color(0.4, 0.9, 1.0, 0.35), false)
	for i in 12:
		var a := _rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(6.0, 22.0)
		at.y = float(hf.call(at.x, at.z)) - 0.2
		var sp := _cyl(0.0, _rng.randf_range(0.3, 0.7), _rng.randf_range(2.5, 6.0), glass, at, null, 5)
		sp.position.y += sp.mesh.get("height") * 0.5
		sp.rotation.z = _rng.randf_range(-0.2, 0.2)
	_actor("ashka", Vector3(1.6, float(hf.call(1.6, 3.5)), 3.5), {"tint": Color(1.0, 0.85, 0.75)})
	_hero(Vector3(-0.4, float(hf.call(-0.4, 4.0)), 4.0), Vector3(0, 0, -1))
	var sh := _shard(Vector3(0, -0.3, -2.0), Color(1.0, 0.8, 0.5))
	_rise(sh, Vector3(0, -0.3, -2.0), 12.5, 16.0, 2.0)
	_air("embers", Vector3(0, 1.0, -2), Vector3(20, 1.0, 4), 90)
	_air("ash", Vector3(0, 7, 0), Vector3(18, 3, 14), 120)
	_shot(6.5, Vector3(-12, 1.6, 0.5), Vector3(0, 0.5, -2), Vector3(-6, 1.3, -0.2), Vector3(2, 0.5, -2), "",
		"In the Cinder Pits, the Kiln Beast swallowed the Glass Shard and breathed its fire for ten years.")
	_shot(6.0, Vector3(2.5, 2.4, 6.2), Vector3(1.6, 2.0, 3.5), Vector3(2.3, 2.4, 5.7), Vector3(1.6, 2.05, 3.5), "Ashka Dunewind",
		"Sahra's caravan came this way. If she's alive, she's out past those dunes.", 40.0)
	_shot(6.0, Vector3(5, 2.5, 5), Vector3(0, 1.0, -2), Vector3(7, 4.0, 7), Vector3(0, 1.6, -2), "",
		"The Glass Shard cools in your hand. The Waste remembers daylight.")


func _s_root() -> void:
	_sky(Color(0.01, 0.03, 0.02), Color(0.06, 0.1, 0.07), Color(0.06, 0.1, 0.07), 0.025, Color(0.35, 0.48, 0.38), 0.75)
	_sun_light(Vector3(-50, 30, 0), Color(0.6, 0.8, 0.65), 0.55)
	var hf := func(x: float, z: float) -> float: return 0.5 * _nz.get_noise_2d(x * 3.0, z * 3.0)
	var cf := func(c: Vector3) -> Color: return Color(0.09, 0.14, 0.07).lerp(Color(0.15, 0.2, 0.09), _nz.get_noise_2d(c.x * 6.0, c.z * 6.0) * 0.5 + 0.5)
	_terrain(80.0, 60, hf, cf)
	var bark := _wallm("w_logs", Color(0.5, 0.42, 0.36), 0.35)
	_cyl(2.6, 4.0, 14.0, bark, Vector3(0, 7.0, -5.0), null, 14)
	_box(Vector3(2.0, 3.0, 0.3), _col(Color(0.02, 0.015, 0.01)), Vector3(0, 1.5, -1.05))
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var dir := Vector3(cos(a), -0.35, sin(a)).normalized()
		var rt := _cyl(0.25, 0.75, 7.0, bark, Vector3(0, 0.8, -5.0) + dir * 3.8, null, 7)
		rt.basis = _along(dir)
	for i in 7:
		var a := TAU * i / 7.0
		_ball(4.2 - 0.3 * (i % 3), _col(Color(0.07, 0.14, 0.07).lightened(0.05 * (i % 3))), Vector3(cos(a) * 4.0, 15.0 + (i % 2) * 1.5, -5.0 + sin(a) * 4.0), null, 9)
	for c in [Vector3(-6, 0, 1.5), Vector3(5.5, 0, 0.0), Vector3(-2, 0, 8)]:
		var arch := TorusMesh.new()
		arch.inner_radius = 2.1
		arch.outer_radius = 2.5
		var am := _mi(arch, _col(Color(0.16, 0.13, 0.08)), c)
		am.rotation = Vector3(PI * 0.5, _rng.randf() * PI, 0)
	for i in 10:
		var a := _rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(12.0, 30.0)
		at.y = float(hf.call(at.x, at.z))
		_oak(at, _rng.randf_range(6.0, 10.0))
	_fallen_lord("Old Thornhide","wolf",Vector3(-2.1,0,.4),.65,.105,1.7,6.4)
	_actor("briar", Vector3(1.8, 0, 3.5), {"tint": Color(0.85, 0.92, 0.85)})
	_hero(Vector3(-0.4, 0, 4.0), Vector3(0, 0, -1))
	var sh := _shard(Vector3(0, 0.3, 0.6), Color(0.75, 1.0, 0.45))
	_rise(sh, Vector3(0, 0.3, 0.6), 12.5, 16.0, 1.6)
	_air("flies", Vector3(0, 1.5, 0), Vector3(10, 1.5, 8), 70)
	_shot(6.5, Vector3(-1.9, 1.6, 6.9), Vector3(-1.7, 1.4, .4), Vector3(-2.8, 2.3, 7.2), Vector3(-1.5, 1.25, .4), "",
		"Old Thornhide loosens his jaws. In the roots, something begins to glow.")
	_shot(6.0, Vector3(2.2, 1.4, 6.65), Vector3(1.8, 1., 3.5), Vector3(1.9, 1.4, 6.45), Vector3(1.8, 1.05, 3.5), "Briar",
		"You spared the oak. Take the Thorn Shard beneath it. The Elders will remember.", 40.0)
	_shot(6.0, Vector3(-2.5, 1.0, 4.0), Vector3(0, 1.0, 0.6), Vector3(-3, 2.5, 5.5), Vector3(0, 1.8, 0.6), "",
		"The Thorn Shard. The old forest breathes again.")


func _s_gates() -> void:
	_sky(Color(0.02, 0.02, 0.04), Color(0.1, 0.09, 0.13), Color(0.1, 0.09, 0.13), 0.012, Color(0.38, 0.38, 0.52), 0.7)
	_sun_light(Vector3(-35, 150, 0), Color(0.6, 0.65, 0.9), 0.7)
	var hf := func(x: float, z: float) -> float: return 0.6 * _nz.get_noise_2d(x * 2.0, z * 2.0) * smoothstep(4.0, 12.0, absf(x))
	var cf := func(c: Vector3) -> Color: return Color(0.15, 0.16, 0.12) if absf(c.x) > 3.4 else Color(0.28, 0.27, 0.26)
	_terrain(120.0, 60, hf, cf)
	_box(Vector3(6.5, 0.05, 60), _wallm("f_flagstone", Color(0.55, 0.54, 0.55), 0.4), Vector3(0, 0.03, 10))
	for sx in [-1.0, 1.0]:
		_wallseg(Vector3(sx * 6.6, 0, 0), Vector3(sx * 40.0, 0, 0), 8.0, 2.0)
	var doors := _gate(Vector3(0, 0, 0), 0.0, 7.0, 7.0)
	for bx in [-14.0, 14.0]:
		var bt := _tower(Vector3(bx, 0, -10.0), 1.8, 15.0, true)
		var b := _bell(Vector3(0, 13.8, 0), 0.7, bt)
		_fx.append(func(t: float): b.rotation.z = 0.4 * sin(t * 2.4 + bx))
	for i in 6:
		var z := -6.0 - i * 4.5
		for sx in [-2.6, 2.6]:
			_lamp(Vector3(sx, 0, z), Color(0.45, 1.0, 0.55), true)
	for i in 8:
		_house(Vector3(-9.0 + (i % 2) * 18.0, 0, -8.0 - (i / 2) * 6.0), PI * 0.5 * (1.0 if i % 2 == 0 else -1.0), 4.0, 5.0, 4.0,
			"w_stone", _roofc(i))
	var cold := Color(0.78, 0.82, 0.95)
	_actor("guard", Vector3(-3.6, 0, 3.5), {"tint": cold})
	_actor("guard", Vector3(3.6, 0, 3.5), {"tint": cold})
	_actor("guard", Vector3(-3.6, 0, 7.0), {"tint": cold})
	_actor("guard", Vector3(3.6, 0, 7.0), {"tint": cold})
	_actor("captain", Vector3(1.0, 0, 6.5), {"tint": Color(1.0, 0.88, 0.76)})
	var hs := _hero(Vector3(0, 0, 20), Vector3(0, 0, -1))
	_fx.append(func(t: float):
		var k := _ease(6.5, 12.0, t)
		(doors[0] as Node3D).rotation.y = 1.45 * k
		(doors[1] as Node3D).rotation.y = -1.45 * k
		var walk := _ease(0.0, 11.0, t)
		var p := Vector3(0, 0, lerpf(20.0, 5.5, walk))
		(hs[0] as Node3D).position = p
		(hs[1] as Node3D).position = p)
	_shot(6.5, Vector3(1.5, 2.5, 30), Vector3(0, 6, 0), Vector3(1.2, 2.3, 22), Vector3(0, 6, 0), "",
		"The shards in your lantern hum. From the capital, a bell answers.")
	_shot(6.0, Vector3(-7, 2.2, 16), Vector3(0, 3.5, 0), Vector3(-5.5, 2.0, 13), Vector3(0, 3.5, 0), "",
		"For the first time in thirty years, the gates of the capital open.")
	_shot(6.0, Vector3(2.2, 1.7, 10.0), Vector3(1.0, 1.4, 6.5), Vector3(2.0, 1.7, 9.6), Vector3(0.6, 1.6, 2.0), "Captain of the Watch",
		"The Regent bids you welcome, Torch-bearer. The King will see you now.", 42.0)
	_shot(5.5, Vector3(0, 2, 3), Vector3(0, 2, -20), Vector3(0, 2.2, -2), Vector3(0, 2, -26), "",
		"Inside, every street lamp burns with green Gloam fire.")


func _s_king() -> void:
	_set_throne(false)
	var warm := Color(1.0, 0.86, 0.74)
	for i in 3:
		for sx in [-3.4, 3.4]:
			_actor("royal", Vector3(sx, 0, -8.0 - i * 6.0), {"tint": warm})
	var king := _actor("king", Vector3(-1.2, 0.9, -25.6), {"tint": warm})
	var reg := _actor("regent", Vector3(3.6, 0.9, -27.0), {"tint": Color(0.92, 0.88, 0.95)})
	var hs := _hero(Vector3(0, 0, 0), Vector3(0, 0, -1))
	_fx.append(func(t: float):
		var walk := _ease(0.0, 10.0, t)
		var p := Vector3(0, 0, lerpf(2.0, -18.0, walk))
		(hs[0] as Node3D).position = p
		(hs[1] as Node3D).position = p
		var st := _ease(11.5, 15.0, t)
		reg.position = Vector3(3.6, 0.9, -27.0).lerp(Vector3(1.2, 0.9, -25.4), st)
		king.position.y = 0.9 + 0.02 * sin(t * 1.3))
	_shot(6.0, Vector3(0, 3.5, 4), Vector3(0, 2, -26), Vector3(0, 3, -4), Vector3(0, 2, -26), "King Corvin",
		"Ah! A Torch-bearer! In my day the lamplighters sang as they walked their rounds...")
	_shot(5.5, Vector3(-0.4, 2.0, -21.6), Vector3(-1.2, 1.9, -25.6), Vector3(-0.6, 2.0, -22.2), Vector3(-1.2, 1.95, -25.6), "King Corvin",
		"...Forgive me. Who are you, child?", 40.0)
	_shot(6.0, Vector3(0.4, 2.0, -19.5), Vector3(1.6, 1.8, -26), Vector3(0.7, 2.0, -20.5), Vector3(1.2, 1.9, -25.4), "Regent Maelis",
		"Father forgets. I remember for him. And I thank you, Torch-bearer...")
	_shot(5.5, Vector3(1.7, 2.05, -22.5), Vector3(1.2, 1.95, -25.4), Vector3(1.55, 2.05, -23.0), Vector3(1.2, 2.0, -25.4), "Regent Maelis",
		"...for bringing the shards so close to me.", 36.0)


func _s_regent() -> void:
	_sky(Color(0.01, 0.0, 0.02), Color(0.04, 0.02, 0.05), Color(0.05, 0.03, 0.07), 0.025, Color(0.38, 0.34, 0.48), 0.75)
	var stone := _wallm("w_stone", Color(0.55, 0.58, 0.56), 0.5)
	_box(Vector3(22, 0.2, 30), _wallm("f_flagstone", Color(0.4, 0.42, 0.42), 0.4), Vector3(0, -0.12, -6))
	_water(Vector2(22, 30), Vector3(0, 0.12, -6), Color(0.01, 0.03, 0.03), Color(0.08, 0.14, 0.14))
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.8, 12, 30), stone, Vector3(sx * 11.0, 6, -6))
		for i in 4:
			var z := 4.0 - i * 6.0
			var h := 10.0 if (i + int(sx)) % 3 != 0 else 4.5
			var pc := _cyl(0.6, 0.7, h, stone, Vector3(sx * 6.0, h * 0.5, z), null, 10)
			pc.rotation.z = 0.0 if h > 5.0 else 0.12 * sx
			var ped := _box(Vector3(1.2, 1.4, 1.2), stone, Vector3(sx * 8.5, 0.7, z - 2.0))
			if i % 2 == 0:
				_actor("gargoyle", Vector3(0, 0.7, 0), {"p": ped, "tint": Color(0.7, 0.75, 0.72)})
	_box(Vector3(22, 12, 0.8), stone, Vector3(0, 6, -21))
	for c in [Vector3(-4, 6.5, -2), Vector3(4, 6.5, -6), Vector3(0, 7.0, -12)]:
		var ch := TorusMesh.new()
		ch.inner_radius = 1.0
		ch.outer_radius = 1.15
		_mi(ch, _col(Color(0.2, 0.18, 0.12), 0.4, 0.8), c)
		for i in 6:
			var a := TAU * i / 6.0
			_halo(c + Vector3(cos(a) * 1.07, 0.15, sin(a) * 1.07), Color(0.45, 1.0, 0.55), 0.6)
		_light(c, Color(0.45, 1.0, 0.55), 2.2, 11.0, null, true)
		_cyl(0.01, 0.01, 5.0, _col(Color(0.1, 0.1, 0.1)), c + Vector3(0, 2.6, 0), null, 4)
	var reg := _actor("regent", Vector3(0, 0.2, -6.0), {"tint": Color(0.85, 0.95, 0.88)})
	var cr := _crown(Vector3(0, 2.15, -6.0))
	_light(Vector3(0, 2.0, -5.5), Color(1.0, 0.7, 0.35), 1.6, 5.0, null, true)
	_air("gloam", Vector3(0, 0.5, -6), Vector3(5, 0.5, 5), 50)
	var dead: Array = []
	for i in 5:
		var a := -0.6 + i * 0.3
		var at := Vector3(sin(a) * 5.0, -1.9, -6.0 + cos(a) * 4.0)
		dead.append([_actor(["zombie", "ghoul", "zombie", "skel", "ghoul"][i], at, {"tint": Color(0.7, 0.85, 0.75)}), at, 9.0 + i * 0.9])
	_hero(Vector3(0, 0.15, 2.0), Vector3(0, 0, -1))
	_fx.append(func(t: float):
		var lev := 0.25 + 0.06 * sin(t * 1.4)
		reg.position.y = 0.2 + lev
		cr.position.y = 2.15 + lev
		cr.rotation.y = t * 0.6
		for d in dead:
			var k := _ease(float(d[2]), float(d[2]) + 3.0, t)
			(d[0] as Node3D).position = (d[1] as Vector3) + Vector3(0, 2.05 * k, 0))
	_shot(6.5, Vector3(6, 2, -1), Vector3(0, 1.8, -6), Vector3(2, 2, 0), Vector3(0, 1.8, -6), "",
		"The Sunken Palace, where the old queen drowned sixty years ago.")
	_shot(6.5, Vector3(-1.2, 2.1, -3.6), Vector3(0, 2.1, -6), Vector3(-0.9, 2.2, -3.9), Vector3(0, 2.15, -6), "Regent Maelis",
		"Do you hear her? My mother. In the dark she isn't drowning any more. Nothing hurts in the dark.", 40.0)
	_shot(6.5, Vector3(-6, 3, 2), Vector3(0, 1.5, -6), Vector3(-7, 4, 4), Vector3(0, 1.5, -6), "Regent Maelis",
		"Put out your little light, Torch-bearer. Let us all be still.")


func _s_morrow() -> void:
	_sky(Color(0.03, 0.03, 0.04), Color(0.2, 0.17, 0.17), Color(0.22, 0.19, 0.18), 0.03, Color(0.45, 0.42, 0.42), 0.45)
	_sun_light(Vector3(-30, 50, 0), Color(0.8, 0.7, 0.65), 0.5)
	var hf := func(x: float, z: float) -> float: return 0.15 * _nz.get_noise_2d(x * 4.0, z * 4.0)
	var cf := func(c: Vector3) -> Color: return Color(0.3, 0.28, 0.27).lerp(Color(0.36, 0.34, 0.32), _nz.get_noise_2d(c.x * 6.0, c.z * 6.0) * 0.5 + 0.5)
	_terrain(80.0, 50, hf, cf)
	_ring(Vector3(0, 0, -2), 14.0, 10, 6.0, false)
	_tower(Vector3(0, 0, -12), 3.0, 16.0, true)
	_brazier(Vector3(-3, 0, -2))
	_brazier(Vector3(3, 0, -2))
	_actor("morrow", Vector3(0, -0.1, -1.0), {"lean": -0.35, "squash": 0.8, "tint": Color(0.88, 0.84, 0.82)})
	_hero(Vector3(0, 0, 2.0), Vector3(0, 0, -1))
	_air("ash", Vector3(0, 6, 0), Vector3(14, 3, 14), 260)
	_shot(6.5, Vector3(5, 1.5, 0.6), Vector3(0, 1, 0.4), Vector3(4.4, 1.3, 0.7), Vector3(0, 1, 0.4), "",
		"Ashwall Castle. For the second time, Morrow lowers his sword.")
	_shot(6.0, Vector3(0.7, 1.0, 1.4), Vector3(0, 1.05, -1.0), Vector3(0.45, 0.9, 1.2), Vector3(0, 1.1, -1.0), "Morrow",
		"My oath was to the Crown, not to her. You carry the King's word, Knight.", 40.0)
	_shot(6.0, Vector3(-4, 3, 6), Vector3(0, 1, 0), Vector3(-5, 4, 8), Vector3(0, 1.2, 0), "Morrow",
		"Then my blade is yours, until the Crown is safe.")


func _s_fog() -> void:
	_sky(Color(0.0, 0.0, 0.01), Color(0.03, 0.03, 0.05), Color(0.03, 0.03, 0.05), 0.03, Color(0.36, 0.38, 0.5), 0.7)
	_sun_light(Vector3(-30, 150, 0), Color(0.55, 0.6, 0.85), 0.45)
	_water(Vector2(500, 500), Vector3(0, 0, 0), Color(0.01, 0.025, 0.04), Color(0.07, 0.12, 0.18))
	var ship := _ship(Vector3(0, 0, 0), 0.0)
	var crown := _crown(Vector3(0, 2.6, 4.2), ship)
	crown.scale = Vector3.ONE * 2.0
	_light(Vector3(0, 2.6, 5.0), Color(1.0, 0.75, 0.4), 4.0, 30.0, ship, true)
	var bm := _cyl(6.0, 0.3, 40.0, _addm(Color(1.0, 0.75, 0.4, 0.05), false), Vector3(0, 2.6, 24.6), ship, 12)
	bm.rotation.x = PI * 0.5
	var crew := Color(0.95, 0.85, 0.72)
	_hero(Vector3(0, 0.96, 2.6), Vector3(0, 0, 1), {"p": ship, "tint": crew})
	_actor("kestrel", Vector3(-0.6, 0.96, 0.5), {"p": ship, "tint": crew})
	_actor("smuggler", Vector3(0.7, 0.96, -1.0), {"p": ship, "tint": crew})
	_lighthouse(Vector3(26, 0, 95))
	_rock(Vector3(26, -0.5, 95), 4.0, Color(0.08, 0.08, 0.09))
	var banks: Array = []
	for i in 16:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := 10.0 + (i / 2) * 7.0
		var q := QuadMesh.new()
		q.size = Vector2(13, 12)
		var m := _mi(q, _shadem(Color(0.02, 0.02, 0.03, 0.92), true, true), Vector3(side * 7.0, 4.0, z))
		banks.append([m, side, z])
	_fx.append(func(t: float):
		ship.position.y = 0.12 * sin(t * 1.1)
		ship.rotation.z = 0.04 * sin(t * 0.9)
		ship.rotation.x = 0.025 * sin(t * 1.3)
		for b in banks:
			var part := _ease(4.0 + float(b[2]) * 0.12, 10.0 + float(b[2]) * 0.12, t)
			(b[0] as Node3D).position = Vector3(float(b[1]) * lerpf(7.0, 20.0, part), 4.0, float(b[2]) - t * 0.8))
	_shot(6.5, Vector3(0, 7, -14), Vector3(0, 1, 10), Vector3(0, 6, -11), Vector3(0, 1, 14), "",
		"No ship has crossed the black fog since the Sunfall.")
	_shot(6.0, Vector3(2.5, 10, -10), Vector3(0, 2.5, 14), Vector3(1.5, 11, -7), Vector3(0, 2.5, 24), "",
		"But the light of the Ember Crown parts it like a curtain.")
	_shot(6.5, Vector3(-3.0, 2.6, 2.4), Vector3(-0.6, 2.3, 0.5), Vector3(-2.8, 2.7, 2.1), Vector3(-0.6, 2.4, 0.5), "Kestrel",
		"Isles ahead. Drowned Harbor to the south-west, Stormwatch where the storms are.", 40.0)
	_shot(6.0, Vector3(-12, 10, -10), Vector3(5, 2, 40), Vector3(-14, 14, -14), Vector3(10, 2, 60), "",
		"Act Four: Sea and Sky.")


func _s_rim() -> void:
	_sky(Color(0.01, 0.0, 0.02), Color(0.12, 0.04, 0.08), Color(0.1, 0.03, 0.07), 0.012, Color(0.4, 0.3, 0.45), 0.6)
	_sun_light(Vector3(-25, 20, 0), Color(0.7, 0.5, 0.8), 0.3)
	var cf := func(c: Vector3) -> Color:
		var deep := clampf(-c.y / 30.0, 0.0, 1.0)
		return Color(0.18, 0.14, 0.15).lerp(Color(0.32, 0.1, 0.07), deep * deep)
	_terrain(200.0, 80, _rh, cf, Vector3(0, 0, -30))
	_lava(Vector2(34, 34), Vector3(0, -33.5, -50))
	_light(Vector3(0, -28, -50), Color(1.0, 0.4, 0.15), 6.0, 50.0, null, true)
	_black_sun(Vector3(0, -24, -50), 8.0)
	_air("gloam", Vector3(0, -24, -50), Vector3(12, 4, 12), 60)
	_air("ash", Vector3(0, 6, -12), Vector3(14, 4, 10), 160)
	var y0 := _rh(2.2, -6.0)
	_fire(Vector3(2.2, y0, -6.0), 0.8)
	var warm := Color(1.0, 0.82, 0.7)
	_actor("pip", Vector3(3.6, _rh(3.6, -5.2), -5.2), {"tint": warm})
	_actor("ione", Vector3(1.0, _rh(1.0, -4.8), -4.8), {"tint": warm})
	_actor("skel", Vector3(-2.5, _rh(-2.5, -9.0) + 0.06, -9.0), {"lie": true, "turn": 0.6, "tint": Color(0.8, 0.8, 0.78)})
	for i in 3:
		var pg := _box(Vector3(0.36, 0.01, 0.27), _col(Color(0.45, 0.4, 0.3)), Vector3(-1.7 + i * 0.4, _rh(-1.7, -8.3) + 0.04, -8.3 - i * 0.3))
		pg.rotation.y = i * 0.5
		_box(Vector3(0.24, 0.012, 0.015), _glow(Color(0.45, 0.65, 1.0), 1.5), Vector3(0, 0.01, 0), pg)
	var hy := _rh(-1.5, -11.0)
	_hero(Vector3(-1.5, hy, -11.0), Vector3(0, 0, -1))
	var cin := _cinder(Vector3(-1.0, hy + 1.9, -11.0))
	_fx.append(func(t: float):
		cin.position = Vector3(-1.5 + 0.5 * cos(t * 1.4), hy + 1.9 + 0.1 * sin(t * 2.1), -11.0 + 0.5 * sin(t * 1.4)))
	_shot(7.0, Vector3(1.5, 6, 0), Vector3(0, -18, -50), Vector3(1.0, 4.5, -4), Vector3(0, -22, -50), "",
		"Sun's Core Rim. Below lies the Maw, and the sun's corpse, beating slowly like a heart.", 55.0)
	_shot(6.0, Vector3(-5.3, _rh(-5.3, -8.1) + 1.7, -8.1), Vector3(-3.0, _rh(-3.0, -9.7) + 0.1, -9.7),
		Vector3(-5.0, _rh(-5.0, -7.9) + 1.5, -7.9), Vector3(-2.6, _rh(-2.6, -9.2) + 0.1, -9.2), "",
		"Beside Magister Orvane's bones lie his star charts. The sun did not die, they say. It split in two.", 45.0)
	_shot(6.5, Vector3(-0.3, _rh(-0.3, -14.0) + 1.8, -14.0), Vector3(-1.5, hy + 1.5, -11.0),
		Vector3(-0.5, _rh(-0.5, -13.8) + 1.9, -13.8), Vector3(-1.5, hy + 1.7, -11.0), "Cinder",
		"...Why do I know that light down there?", 42.0)


func _s_heart() -> void:
	_sky(Color(0.0, 0.0, 0.01), Color(0.06, 0.01, 0.06), Color(0.06, 0.01, 0.06), 0.02, Color(0.3, 0.18, 0.35), 0.35)
	var hf := func(x: float, z: float) -> float: return 0.35 * _nz.get_noise_2d(x * 3.0, z * 3.0) + 0.02 * pow(maxf(0.0, Vector2(x, z).length() - 14.0), 2.0)
	var cf := func(c: Vector3) -> Color: return Color(0.06, 0.04, 0.06).lerp(Color(0.14, 0.07, 0.12), _nz.get_noise_2d(c.x * 6.0, c.z * 6.0) * 0.5 + 0.5)
	_terrain(90.0, 60, hf, cf)
	for i in 9:
		var a := _rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(3.0, 16.0)
		at.y = float(hf.call(at.x, at.z)) + 0.02
		_lava(Vector2(_rng.randf_range(3.0, 7.0), 0.35), at, _rng.randf() * PI)
	_black_sun(Vector3(0, 12, -32), 16.0)
	_air("gloam", Vector3(0, 6, -30), Vector3(20, 10, 4), 90)
	var cin := _cinder(Vector3(-3, 1.8, -4))
	cin.scale = Vector3.ONE * 2.5
	_light(Vector3(-3, 1.8, -3.5), Color(1.0, 0.65, 0.3), 3.5, 10.0, null, true)
	var hrt := _n(Vector3(3, 1.8, -4))
	_ball(0.45, _shader_ball(), Vector3.ZERO, hrt, 16)
	_halo(Vector3.ZERO, Color(GLOAM, 0.8), 3.0, hrt)
	_parts(Vector3.ZERO, Vector3(0.3, 0.3, 0.3), 30, GLOAM, 0.25, Vector3(0, 0.6, 0), 1.6, true, hrt)
	_light(Vector3(3, 1.8, -3.5), GLOAM, 3.5, 10.0, null, true)
	_hero(Vector3(0, float(hf.call(0.0, -2.0)), -2.0), Vector3(0, 0, -1))
	_fx.append(func(t: float):
		cin.position.y = 1.8 + 0.12 * sin(t * 2.0)
		hrt.position.y = 1.8 + 0.12 * sin(t * 2.0 + PI)
		hrt.scale = Vector3.ONE * (1.0 + 0.08 * sin(t * 1.6)))
	_shot(6.5, Vector3(0, 1.6, 4), Vector3(0, 3, -15), Vector3(0, 1.4, 1.5), Vector3(0, 4, -20), "The Heart of the Gloam",
		"Little spark. You came all this way to come home.")
	_shot(6.0, Vector3(-5, 1.9, -1.5), Vector3(-3, 1.8, -4), Vector3(-4.5, 1.95, -2), Vector3(-3, 1.85, -4), "Cinder",
		"I remember now. We were one sun. I wanted to shine. You wanted to rest.", 42.0)
	_shot(6.0, Vector3(5, 1.9, -1.5), Vector3(3, 1.8, -4), Vector3(4.5, 1.95, -2), Vector3(3, 1.85, -4), "The Heart of the Gloam",
		"Then let them choose, Torch-bearer: a light that burns, or a dark that never hurts.", 42.0)
	_shot(5.5, Vector3(0, 8, 10), Vector3(0, 2, -8), Vector3(0, 12, 16), Vector3(0, 4, -10), "",
		"What will the world keep?")


func _shader_ball() -> Material:
	var sm := ShaderMaterial.new()
	sm.shader = _shaders.get("blacksun") as Shader
	if sm.shader == null:
		return _col(Color(0.02, 0.0, 0.03))
	return sm


func _s_dawn() -> void:
	_sky(Color(0.015, 0.01, 0.03), Color(0.14, 0.05, 0.14), Color(0.12, 0.05, 0.16), 0.03, Color(0.35, 0.25, 0.45), 0.35)
	var sl := _sun_light(Vector3(-5, 0, 0), Color(1.0, 0.78, 0.5), 0.0)
	_terrain(260.0, 70, _kh, _kc)
	var k := _set_kingdom()
	_light_windows(k["wins"])
	var cg := _halo(Vector3(0, -2, -60), Color(1.0, 0.45, 0.15), 40.0)
	var dome := _dome(Vector3(0, -4, -60), Color(0.12, 0.04, 0.18, 0.5))
	dome.scale = Vector3.ONE * 70.0
	var meet := Vector3(0, 32, -95)
	for i in 8:
		var s := _shard(Vector3(0, 0, -60))
		s.scale = Vector3.ONE * 2.0
		var off := Vector3(cos(TAU * i / 8.0), 0.2 * sin(i * 1.3), sin(TAU * i / 8.0)) * 9.0
		_fx.append(func(t: float):
			var u := _ease(1.5, 9.0, t)
			s.visible = t < 10.0
			s.position = Vector3(0, 0, -60).lerp(meet + off * (1.0 - u), u))
	var cin := _cinder(Vector3(0, 0, -60))
	cin.scale = Vector3.ONE * 6.0
	var sun := _sun(meet, 6.0)
	var hero_at := Vector3(14, _kh(14, 34), 34)
	_hero(hero_at, Vector3(-0.3, 0, -1))
	_actor("pip", hero_at + Vector3(-1.4, 0, 0.4), {"tint": Color(1.0, 0.9, 0.8)})
	_actor("ione", hero_at + Vector3(1.3, 0, 0.3), {"tint": Color(1.0, 0.9, 0.8)})
	var top1 := Color(0.24, 0.44, 0.8)
	var hor1 := Color(0.95, 0.78, 0.6)
	_fx.append(func(t: float):
		cin.position = Vector3(0, 0, -60).lerp(meet, _ease(1.5, 9.0, t))
		cin.visible = t < 10.0
		var born := _ease(9.0, 12.0, t)
		sun.scale = Vector3.ONE * maxf(0.01, born)
		var up := _ease(12.0, 24.0, t)
		sun.position = meet + Vector3(0, 30.0 * up, -20.0 * up)
		var day := _ease(10.0, 20.0, t)
		var glow := _ease(8.0, 11.0, t)
		_skym.sky_top_color = Color(0.015, 0.01, 0.03).lerp(top1, day)
		_skym.sky_horizon_color = Color(0.14, 0.05, 0.14).lerp(Color(0.85, 0.42, 0.3), glow).lerp(hor1, day)
		_skym.ground_horizon_color = _skym.sky_horizon_color
		_env.ambient_light_color = Color(0.35, 0.25, 0.45).lerp(Color(0.8, 0.8, 0.82), day)
		_env.ambient_light_energy = lerpf(0.35, 0.6, day)
		_env.fog_light_color = Color(0.12, 0.05, 0.16).lerp(Color(0.68, 0.7, 0.76), day)
		_env.fog_density = lerpf(0.03, 0.0025, day)
		_day_tone(day)
		cg.visible = day < 0.6
		sl.light_energy = 1.3 * day
		sl.rotation_degrees = Vector3(lerpf(-3.0, -28.0, up), 180.0, 0)
		dome.scale = Vector3.ONE * maxf(0.01, 70.0 * (1.0 - _ease(5.5, 10.0, t))))
	_shot(7.0, Vector3(30, 20, 0), Vector3(0, 10, -60), Vector3(25, 22, -10), Vector3(0, 20, -72), "",
		"You give the shards back to the sky, and Cinder with them.")
	_shot(7.0, Vector3(18, 14, 54), Vector3(0, 28, -95), Vector3(15, 15, 48), Vector3(0, 40, -105), "",
		"And the sun rises over the old kingdom, for the first time in sixty years.")
	_shot(6.0, hero_at + Vector3(2.5, 1.7, 4.5), hero_at + Vector3(-8, 3, -40), hero_at + Vector3(3.0, 1.9, 5.5), hero_at + Vector3(-8, 4.5, -40), "",
		"The embers in the ground go cold. The lava sleeps. Your lantern is only a lantern now.")
	_shot(6.0, Vector3(-40, 35, 60), Vector3(0, 5, -20), Vector3(-50, 45, 75), Vector3(0, 5, -25), "",
		"But it is morning.")


func _s_crowned() -> void:
	_set_throne(true)
	var gold := Color(1.0, 0.9, 0.7)
	var me := Vector3(0, 0.9, -26.2)
	_hero(me, Vector3(0, 0, 1), {"tint": gold})
	var cr := _crown(me + Vector3(0, 1.95, 0))
	_halo(me + Vector3(0, 1.0, 0), Color(1.0, 0.75, 0.35), 5.0)
	_light(me + Vector3(0, 1.6, 1.0), Color(1.0, 0.8, 0.45), 4.0, 14.0, null, true)
	var sworn:bool=main.story.choices.get("morrow2")=="spared" and main.story.choices.get("morrow1")!="slain"
	_actor("morrow" if sworn else "royal", Vector3(0, 0.05, -22.6), {"lean": 0.35, "squash": 0.8, "turn": PI, "tint": gold})
	for i in 2:
		for sx in [-3.2, 3.2]:
			_actor("royal", Vector3(sx, 0, -12.0 - i * 6.0), {"lean": -0.25, "squash": 0.85, "tint": gold})
	_fx.append(func(t: float): cr.rotation.y = t * 0.5)
	_shot(6.5, Vector3(0, 3, 2), Vector3(0, 2, -26), Vector3(0, 2.6, -10), Vector3(0, 2, -26), "",
		"You take the Heart's fire into yourself, and the Ember Crown upon your brow.")
	_shot(6.0, Vector3(1.2, 1.2, -19.2), Vector3(0, 1.1, -22.6), Vector3(1.0, 1.1, -19.8), Vector3(0, 1.4, -24.5), "Morrow" if sworn else "Captain of the Watch",
		"Long live the living sun.")
	_shot(6.5, Vector3(0, 2.3, -21.6), Vector3(0, 2.2, -26.2), Vector3(0, 2.4, -22.6), Vector3(0, 2.4, -26.2), "",
		"Wherever you walk, it is day. Everywhere else, it is night. In time, you forget why.", 40.0)


func _hh(x: float, z: float) -> float:
	return 7.0 * _nz.get_noise_2d(x * 0.5, z * 0.5) + 2.5 * _nz.get_noise_2d(x * 2.0 + 30.0, z * 2.0) + 4.0 * exp(-pow(Vector2(x, z - 62.0).length() / 9.0, 2.0))


func _s_hearths() -> void:
	_sky(Color(0.02, 0.03, 0.08), Color(0.1, 0.1, 0.18), Color(0.08, 0.08, 0.14), 0.005, Color(0.4, 0.42, 0.6), 0.65)
	_sun_light(Vector3(-40, 120, 0), Color(0.55, 0.6, 0.85), 0.6)
	var cf := func(c: Vector3) -> Color: return Color(0.1, 0.13, 0.09).lerp(Color(0.16, 0.17, 0.12), _nz.get_noise_2d(c.x * 3.0, c.z * 3.0) * 0.5 + 0.5)
	_terrain(300.0, 80, _hh, cf)
	_water(Vector2(600, 600), Vector3(0, -4.0, 0), Color(0.01, 0.02, 0.04), Color(0.04, 0.07, 0.11))
	var c0 := Vector3(0, 26, 0)
	var cin := _cinder(c0)
	cin.scale = Vector3.ONE * 8.0
	for i in 16:
		var a := TAU * i / 16.0 + _rng.randf_range(-0.2, 0.2)
		var r := _rng.randf_range(35.0, 125.0)
		var at := Vector3(cos(a) * r, 0, sin(a) * r)
		at.y = _hh(at.x, at.z)
		if at.y < -3.5:
			continue
		var wins: Array = []
		for j in 4:
			var o := Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4))
			var hp := at + o
			hp.y = _hh(hp.x, hp.z)
			wins.append_array(_house(hp, _rng.randf() * TAU, 2.4, 3.0, 2.2, "w_timber", _roofc(j)))
		var when := 6.0 + r / 125.0 * 10.0
		var f := _fire(at + Vector3(0, 0.2, 0), 1.4)
		var spark := _halo(c0, GOLD, 3.0)
		_light_windows(wins, when, when + 1.5)
		_fx.append(func(t: float):
			f.visible = t >= when
			var u := clampf((t - 3.0) / (when - 3.0), 0.0, 1.0)
			spark.visible = t > 3.0 and t < when
			spark.position = c0.lerp(at + Vector3(0, 1, 0), u) + Vector3(0, 30.0 * u * (1.0 - u), 0))
	var hill := Vector3(0, _hh(0, 62), 62)
	_hero(hill, Vector3(0, 0, -1))
	_actor("pip", hill + Vector3(-1.3, 0, 0.3), {"tint": Color(1.0, 0.9, 0.8)})
	_fx.append(func(t: float):
		cin.visible = t < 3.4
		cin.scale = Vector3.ONE * (8.0 + 10.0 * _ease(2.0, 3.4, t)))
	_shot(6.0, Vector3(0, 30, 30), Vector3(0, 25, 0), Vector3(0, 32, 36), Vector3(0, 24, 0), "",
		"You break the Heart, and Cinder breaks with it, into a thousand sparks.")
	_shot(7.0, Vector3(-80, 60, 80), Vector3(0, 0, 0), Vector3(-40, 70, 110), Vector3(0, 0, -10), "",
		"A spark for every hearth, in every town, on every road.")
	_shot(6.0, Vector3(60, 25, 60), Vector3(0, 0, -20), Vector3(80, 30, 40), Vector3(0, 0, -30), "",
		"There will never be a sun again. But no town will ever be dark.")
	_shot(6.0, hill + Vector3(1.5, 2.2, 6.0), hill + Vector3(0, 0, -60), hill + Vector3(1.8, 2.5, 8.0), hill + Vector3(0, -2, -80), "Pip",
		"Gran would have liked this.")

# The court evidence and the two duels. Reuse the existing stage kit and cast.
func _s_papers():
	_sky(Color("100f21"),Color("47334c"),Color("2b2336"),.04,Color("827592"),.42)
	var stone:=_wallm("w_stone",Color("887690"))
	_box(Vector3(24,.4,24),stone,Vector3(0,-.2,0))
	_box(Vector3(24,10,1),stone,Vector3(0,5,-5))
	for x in [-4,-2,2,4]:
		_cyl(.42,.6,8,stone,Vector3(x,4,-3))
	_brazier(Vector3(-2,0,-1.5))
	_brazier(Vector3(2,0,-1.5))
	_box(Vector3(3,1.02,1.75),_wallm("f_planks"),Vector3(0,.51,0))
	var ink:=_col(Color("553127"))
	var wax:=_col(Color("a01e26"))
	for k in 4:
		var leaf:=_n(Vector3(.02*k,1.04+k*.012,0))
		leaf.rotation.y=.17*k-.44
		_box(Vector3(.9,.009,1.32),_col(Color("ffc88b")),Vector3.ZERO,leaf)
		for line in 8:
			_box(Vector3(.52+.13*sin(line*14),.006,.014),ink,Vector3(0,.006,-.51+.08*line),leaf)
	_cyl(.14,.16,.04,wax,Vector3(0,1.11,.36))
	for j in 4:
		_box(Vector3(.018,.008,.2),_col(GOLD),Vector3(0,1.133,.36)).rotation.y=j*PI/4
	_hero(Vector3(-1,0,1.45),Vector3.FORWARD)
	_actor("pip",Vector3(1.16,0,1.18))
	var spark:=_cinder(Vector3.ZERO)
	_fx.append(func(t:float):
		spark.position=Vector3(1.8-_ease(0,6,t)*1.56-.82*_ease(9,11,t),1.39+.1*sin(t*1.8)+.59*_ease(9,11,t),.3+.12*cos(t)))
	_air("embers",Vector3(0,2,0),Vector3(4,2,4),50)
	_shot(4.7,Vector3(3,3,6),Vector3(0,1,0),Vector3(2,2.3,4),Vector3(0,1,0),"Pip","Hollis hid a copy under the register. Look at the seal.")
	_shot(5.2,Vector3(.09,2.53,.41),Vector3(0,1,0),Vector3(-.1,2.22,.46),Vector3(0,1,.19),"Maelis, daughter of Corvin, Voice of the Hush","Bar the gates at the ninth bell. Leave the lower streets to me.",42.0)
	_shot(4.8,Vector3(1.94,2.56,-1.62),Vector3(.93,1.24,.97),Vector3(1.8,2.16,-1.12),Vector3(1.1,1.23,1.16),"Pip","Gran’s name is on the list. Take this to Morrow at Kingsgate.")

func _s_oath():
	_witness(false)

func _s_ashwall():
	_witness(true)

func _witness(second:bool):
	var hue:=Color("6d75ac") if second else Color("ffa06a")
	_sky(Color("22233f"),hue,hue.darkened(.5),.023,hue.lightened(.18),.57)
	_sun_light(Vector3(-39,49,0),hue,1.18)
	_box(Vector3(50,.3,48),_wallm("w_stone",Color("8f8297")) ,Vector3(0,-.15,0))
	_wallseg(Vector3(-24,0,-6),Vector3(-3,0,-6))
	_wallseg(Vector3(3,0,-6),Vector3(24,0,-6))
	var doors:=_gate(Vector3(0,0,-6),0,6)
	for x in [-1,1]:
		_tower(Vector3(5*x,0,-6),2.1,10.6)
		_brazier(Vector3(3.1*x,0,-2.5))
		_lamp(Vector3(4*x,0,1),GOLD)
	if second:
		_dead_tree(Vector3(-3.5,0,-2.6),5.4)
		_dead_tree(Vector3(5.8,0,3.8),7)
		for i in 6:
			_rock(Vector3(-3-i*.53,0,-1.9+.3*sin(i)),.42+.21*sin(i))
		_air("mist",Vector3(0,.35,-1),Vector3(10,.12,4),10)
	_actor("morrow",Vector3(0,0,-1))
	_hero(Vector3(-1.55,0,2.4),Vector3(.3,0,-1))
	var spark:=_cinder(Vector3.ZERO)
	_fx.append(func(t:float):
		spark.position=Vector3(-1.3+.78*_ease(2,10,t),1.55+sin(2*t)*.1,2-1.4*_ease(4,11,t))
		doors[0].rotation.y=-1.37*(1-_ease(0,4,t))
		doors[1].rotation.y=-doors[0].rotation.y)
	_air("ash",Vector3(0,4,0),Vector3(11,4,9),150)
	if second:
		_shot(4.4,Vector3(6,7,1),Vector3(-1,0,0),Vector3(4,4,1),Vector3(-1,1,0),"Morrow","I read it twelve times. I even held it to the light.")
		_shot(4.7,Vector3(-2.7,1.1,-.2),Vector3(0,1,-1),Vector3(-1.83,1.23,-.3),Vector3(0,1.19,-1),"Morrow","She signed it. I was the one who turned the key.")
		_shot(4,Vector3(-3.8,1.6,-.84),Vector3(-.94,1.25,1.18),Vector3(-3.1,1.5,-.9),Vector3(-1.24,1.1,1.23),"Cinder","Then put down your sword, Morrow. Open the gate.")
		return
	_shot(4.4,Vector3(1,4,12),Vector3(0,3,-5),Vector3(-.1,2,7),Vector3(0,1.4,-1),"Morrow",
		"Fold that paper away. My orders are to burn it, and whoever brings it.")
	_shot(4.7,Vector3(1.45,1.66,1.6),Vector3(0,1.15,-1),Vector3(.64,1.49,.93),Vector3(0,1.27,-1),"Morrow",
		"I stood here the night they closed the city. I heard them knocking.")
	_shot(4,Vector3(4.5,1.6,2),Vector3(-.8,1,.7),Vector3(3.8,1.2,.8),Vector3(-.7,1,.7),"Cinder",
		"If you win, give him the page. Let him read the names.")


func _s_pearl():
	_isle_echo(false)

func _s_tempest():
	_isle_echo(true)

func _isle_echo(storm:bool):
	var hue:=Color("bca5ff") if storm else Color("5cece7")
	_sky(Color("120e2b"),hue.darkened(.43),hue.darkened(.6),.036,hue.lightened(.2),.54)
	_sun_light(Vector3(-53,65,0),hue,.71)
	var sea:=_water(Vector2(220,220),Vector3(0,-.8,0),Color("071938"),hue.darkened(.4))
	var rock:=_wallm("w_stone",Color("78859d"))
	for i in 4:
		var r:=5.4-i*.7
		_cyl(r,r+.22,.4,rock,Vector3(0,-1.25+i*.38,0),null,16)
	var ring:=_n()
	for j in 12:
		var a:=TAU*j/12
		var pt:=Vector3(sin(a)*6.4,-1.9,cos(a)*6.4)
		if pt.z>2.8: continue
		var height:=5.5+2.3*cos(a*3)
		_cyl(.46,.76,height,rock,pt+Vector3.UP*height*.5,ring,8)
		_cyl(.78,.58,.29,rock,pt+Vector3.UP*height,ring,8)
		_cyl(.62,.62,.064,_glow(hue,2),pt+Vector3.UP*(height-.45),ring,8)
	var center:=Vector3(0,.1,0)
	_rise(_shard(center,hue),center,3.2,7.2,1.81)
	_hero(Vector3(-1.94,.1,1.46),Vector3(.67,0,-1))
	_cinder(Vector3(-1.39,1.6,1.22))
	_air("mist",Vector3(0,1,-5),Vector3(20,3,17),24)
	_parts(Vector3(0,0,0),Vector3(3,.1,3),140,hue,.055,Vector3(0,1.7,0),2.2)
	if storm:
		sea.position.y=-8
		for i in 10:
			_rock(Vector3(-22+i*5,-2,-16),3+absf(sin(i*3.6))*5,Color("29273e"))
		_air("mist",Vector3(0,-1.5,-4),Vector3(15,.5,8),40)
		var arcs:=_n()
		for side in [-1,1]:
			var p:=Vector3(0,1.8,0)
			for j in 12:
				var q:=p+Vector3(side*_rng.randf_range(-.42,1.4),.7,_rng.randf_range(-.8,.8))
				var bolt:=_beam(p,q,Color("efe4ff"),.108)
				bolt.reparent(arcs,false)
				p=q
		_fx.append(func(t:float):
			arcs.visible=(t>6.38 and t<6.93) or (t>7.42 and t<8.13)
			_flash=.21*maxf(0,1-absf(t-7.5)*4)
			ring.position.y=3.2*_ease(5,11,t))
	else:
		_fx.append(func(t:float):
			sea.position.y=.89-1.73*_ease(.3,5.4,t)
			ring.position.y=-2+2*_ease(1.8,8,t))
	_shot(4.6,Vector3(-8,6,12),Vector3(0,1,-2),Vector3(-5,4,8),Vector3(0,1,0),"",
		"At the Storm Eye, the last thunderclap rolls back into the sky." if storm else "The Tide Temple lets out sixty years of breath.")
	_shot(4.7,Vector3(1.1,.9,5.3),Vector3(0,1.5,0),Vector3(.15,1.2,3.4),Vector3(0,2.12,0),"Cinder",
		"I used to count the seconds between the flash and the sound." if storm else "I know that tune. Maren used to hum it when she cleaned the glass.")
	_shot(5.5,Vector3(3,2.5,3),Vector3(-.64,1.5,.3),Vector3(6,5,7),Vector3(0,1,0),"Cinder",
		"The Storm Shard remembers what came before the flash. We were afraid." if storm else "Listen to the Pearl Shard. There are two voices singing. Both are mine.")

func _s_portlight():
	_landfall(0)

func _s_clockport():
	_landfall(1)

func _s_undertow():
	_landfall(2)

func _landfall(port:int):
	var horizon:Color=[Color("ffc27d"),Color("a4b4cd"),Color("1e4660")][port]
	var gleam:Color=[Color("ffdc93"),Color("6cf7f7"),Color("5ce9f1")][port]
	_sky(Color("141634") if port else Color("709abc"),horizon,horizon.darkened(.48),.017,horizon.lightened(.28),.64 if port!=2 else .34)
	_sun_light(Vector3(-28,-56,0),horizon,1.2 if port!=2 else .27)
	_water(Vector2(350,350),Vector3.ZERO,Color("0a3048"),gleam.darkened(.42))
	var dock:=_wallm("w_stone",Color("a7a1a3"))
	_box(Vector3(92,3,30),dock,Vector3(0,-.26,-19))
	for j in range(-5,6):
		if abs(j)<1: continue
		var h:=4.8+1.8*sin(5*j)
		_light_windows(_house(Vector3(j*6,1.24,-10),0,5.8,5,h,"w_timber",_roofc(absi(j))))
		_light_windows(_house(Vector3(j*6-2,1.24,-17),0,6,6,h+3,"w_stone",_roofc(absi(j)+2)))
		_lamp(Vector3(j*5,1.25,-4.5),GOLD)
	for x in [-2,2]:
		_box(Vector3(3.2,.5,10),_wallm("f_planks"),Vector3(x*4,1,1))
		_brazier(Vector3(x*4,1.25,5.3),WARM)
	if port==0:
		_lighthouse(Vector3(-10,1,-5))
		_tower(Vector3(1,1,-12),3,10)
		_sun(Vector3(37,16,-82),7)
	elif port==1:
		_tower(Vector3(0,1,-9),3.6,11)
		for x in [-6,6]: _tower(Vector3(x,1,-9),2.3,8)
		var face:=Vector3(0,8.9,-5.33)
		_cyl(2.14,2.14,.2,_glow(GOLD,1.1),face).rotation.x=PI/2
		_cyl(1.94,1.94,.24,_col(Color("122b46")),face).rotation.x=PI/2
		for i in 12:
			var tick:=_n(face+Vector3.BACK*.15)
			tick.rotation.z=i*TAU/12
			_box(Vector3(.085,.22,.08),_glow(GOLD),Vector3.UP*1.68,tick)
		var hand:=_n(face+Vector3.BACK*.19)
		_box(Vector3(.1,1.5,.1),_glow(gleam),Vector3.UP*.75,hand)
		_box(Vector3(1.1,.13,.09),_glow(GOLD),face+Vector3(.55,0,.18))
		_fx.append(func(t:float): hand.rotation.z=-.32+.15*sin(t*5))
	else:
		for j in range(-6,7):
			_rock(Vector3(j*6,19,-8),6+cos(j),Color("1b1c35"))
			_cyl(1.8,.06,4+sin(j)*2,_col(Color("181628")),Vector3(j*4,13,-7),null,6)
			_rock(Vector3(j*6,9,-28),11,Color("171c30"))
		for side in [-1,1]:
			_rock(Vector3(18*side,4,-5),9,Color("142032"))
			for j in 6:
				_shard(Vector3(side*(6.2+.19*j),2.1+.86*j,-5),gleam)
		_parts(Vector3(0,2,1),Vector3(13,3,6),240,gleam,.067,Vector3(0,.5,0),4)
		_tower(Vector3(0,1,-12),2.7,8)
		_light(Vector3(-.8,5,-6),Color("68bdff"),4.4,16)
		for j in 5:
			var at:=Vector3(-2+j,2.8+sin(j*.8)*1.9,-9.22)
			_box(Vector3(.34,.76,.15),_glow(GOLD),at)
			_halo(at,GOLD,1.3)
		for j in 14:
			var point:=Vector3(-7+j,1.8+sin(j)*.23,-3.81)
			_halo(point,gleam,.59)
			_ball(.12,_glow(gleam),point)
			_halo(Vector3(point.x,.16,-1.8+sin(j*3)),gleam,.75)
	var boat:=_ship(Vector3.ZERO,.32)
	# Show a different prow and sail trim on each ferry.
	var trim:=_col([Color("ae3e29"),Color("146076"),Color("52407e")][port])
	var livery:=_col(Color("d9a450"),.48,.41)
	for z in [-1.0,1.6]:
		for y in [3.44,5.96]:
			_box(Vector3(3.22,.11,.14),trim,Vector3(0,y,z+.2),boat)
		for side in [-1,1]:
			_box(Vector3(.1,2.6,.12),trim,Vector3(side*1.43,4.7,z+.19),boat)
		for j in 4:
			_box(Vector3(.052,1.62,.12),livery,Vector3(0,4.7,z+.19),boat).rotation.z=j*PI/4
		_cyl(.13,.13,.2,livery,Vector3(0,4.7,z+.2),boat).rotation.x=PI/2
	for side in [-1,1]:
		_box(Vector3(.09,.1,6.9),livery,Vector3(1.15*side,1.26,0),boat)
		for j in 8:
			_box(Vector3(.09,.33,.09),trim,Vector3(1.15*side,1.1,j-3.5),boat)
		_lamp(Vector3(1.02*side,.97,3.2),gleam,true,boat)
	_hero(Vector3(0,.98,2.6),Vector3.BACK,{"p":boat})
	_cinder(Vector3(.58,2.3,2.85),boat)
	_fx.append(func(t:float):
		boat.position=Vector3(-5+.72*t,sin(1.7*t)*.09,5-.32*t)
		boat.rotation.z=.036*sin(1.4*t))
	_shot(4.3,Vector3(6,8,25),Vector3(-2,4,-7),Vector3(4,6,20),Vector3(-1,4,-7),"",
		["Each night Solmere keeps one fire burning for the last boat in.","Bellwater runs on a clock that has forgotten how to strike.","The ferryman puts his lantern out at the mouth of the cave."][port])
	_shot(4.6,Vector3(5,3,11),Vector3(-.5,2.05,5),Vector3(6,3,10),Vector3(2,2.28,4.8),"Cinder",
		["Look. Someone’s still waiting for us.","The hands keep trying. Can you hear the gears catch?","I thought I’d never see stars again."][port])
	var look:=Vector3(-8,8,-5) if port==0 else (Vector3(0,8,-6) if port==1 else Vector3(0,3,-6))
	_shot(4.8,Vector3(-6,6,5),look,Vector3(-4,6,1),look,"",
		["On the quay a bell rings. The Beacon turns out to sea again.","Find Ora on the pier. She knows why her sister stopped the tide.","Every light beneath the lake has a twin in a window above it."][port])
