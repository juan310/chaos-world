extends Node2D
## Claude, 2026-12-09: the hero's weapon, drawn in the hand (Sir: "the combo fighting is good but I dont see the
## weapon"). A small pixel weapon painted here (no sheet needed), one shape for each kind the loot makes - Sword, Axe,
## Mace, Glaive, Falchion, Warpick - with its edge in the colour of its rarity and a glow from Rare up.
## The hero (hero.gd) poses it every frame: pose(hand, angle, behind). It points along +x from the grip.

const RCOL := [Color(0.9, 0.88, 0.84), Color(0.45, 0.68, 1.0), Color(1.0, 0.85, 0.3), Color(0.82, 0.45, 1.0), Color(1.0, 0.55, 0.15)]
const KINDS := ["sword", "axe", "mace", "glaive", "falchion", "warpick"]
const LOOKS := ["sword", "axe", "mace", "glaive", "falchion", "warpick", "staff", "bow", "dagger"]   # Claude, 2026-12-10: + the callings' own
const W := 62
const H := 17
const GX := 6                          # the grip: where the hand holds it
const GY := 8
const DARK := Color(0.09, 0.07, 0.11)
const WOOD := Color(0.46, 0.29, 0.17)
const WOOD_D := Color(0.31, 0.19, 0.12)
const GOLD := Color(0.93, 0.74, 0.3)
const STEEL_L := Color(0.95, 0.96, 1.0)
const STEEL := Color(0.72, 0.76, 0.84)
const STEEL_D := Color(0.47, 0.5, 0.6)

static var _cache := {}

var kind := "sword"
var rarity := 0
var reach := 36.0                      # grip to tip, px
var _spr: Sprite2D
var _glow: Sprite2D
var _tip: Sprite2D
var _flare := 0.0
var _flare_col := Color.WHITE


# The ribbon samples only the last part of the moving edge. No hilt,
# body or glove is ever copied. Time belongs to the swing, so the
# stroke also holds during hit stop and clears on a cancel.
var _stroke: Array[Vector4] = []
var _hot := false


func trace_edge(t: float, active: bool, hot: bool) -> void:
	if not active:
		if not _stroke.is_empty():
			_stroke.clear()
			queue_redraw()
		return
	_hot = hot
	if not _stroke.is_empty():
		if t == _stroke[-1].w:
			return
		if t < _stroke[-1].w:
			_stroke.clear()
	var life := 0.094 if hot else 0.068
	while not _stroke.is_empty() and t - _stroke[0].w > life:
		_stroke.pop_front()
	_stroke.append(Vector4(position.x, position.y, rotation, t))
	queue_redraw()


func _draw() -> void:
	if _stroke.size() < 2:
		return
	# Subdivide fast arcs between physics samples. Two narrow bands,
	# translucent at the heel and bright only at the outer edge.
	draw_set_transform_matrix(transform.affine_inverse())
	var tint := Color("ffb758") if _hot else Color("a6dbff")
	var life := 0.094 if _hot else 0.068
	for i in range(1, _stroke.size()):
		var prev := _stroke[i-1]
		var cur := _stroke[i]
		var delta_angle := angle_difference(prev.z, cur.z)
		var energy := clampf(absf(delta_angle) / maxf(0.001, cur.w - prev.w) / 10.0, 0, 1)
		if energy < 0.05:
			continue
		var steps := maxi(1, ceili(absf(delta_angle) * 9))
		var a := Vector2(prev.x, prev.y)
		var u := Vector2.from_angle(prev.z)
		for j in steps:
			var f := float(j + 1) / steps
			var b := Vector2(prev.x, prev.y).lerp(Vector2(cur.x, cur.y), f)
			var v := Vector2.from_angle(prev.z + f * delta_angle)
			var t0 := lerpf(prev.w, cur.w, float(j) / steps)
			var t1 := lerpf(prev.w, cur.w, f)
			var span := maxf(0.001, _stroke[-1].w - _stroke[0].w)
			var wa := sqrt((t0 - _stroke[0].w) / span)
			var wb := sqrt((t1 - _stroke[0].w) / span)
			var strength := energy * (1.0 - (_stroke[-1].w - t1) / life) * wb
			var tip_a := a + u * reach
			var tip_b := b + v * reach
			for layer in 2:
				var width := reach * 0.37 if layer == 0 else 1.5
				var ink := Color(tint, 0.50 * strength) if layer == 0 else Color(1,0.97,0.86,0.88 * strength)
				var inside := Color(ink, 0.0) if layer == 0 else ink
				var base_a := tip_a - u * width * wa
				var base_b := tip_b - v * width * wb
				# Triangles also handle a tight change of direction at the tip.
				draw_primitive(PackedVector2Array([base_a,tip_a,tip_b]), PackedColorArray([inside,ink,ink]), PackedVector2Array())
				draw_primitive(PackedVector2Array([base_a,tip_b,base_b]), PackedColorArray([inside,ink,inside]), PackedVector2Array())
			a = b
			u = v


func _ready() -> void:
	_glow = Sprite2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.texture = _soft()
	_glow.visible = false
	add_child(_glow)
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.position = Vector2(-GX, -GY)
	add_child(_spr)
	_tip = Sprite2D.new()
	_tip.material = add
	_tip.texture = _soft()
	_tip.visible = false
	add_child(_tip)
	set_look(kind, rarity)


## which weapon it is: from a piece of loot's name ("Keen Axe of Ash" -> axe), or a plain sword
static func kind_of(item_name: String) -> String:
	var n := item_name.to_lower()
	for k in KINDS:
		if n.find(k) >= 0:
			return k
	if n.find("cleaver") >= 0:
		return "axe"
	return "sword"


## the picture of a weapon (the bag draws it)
static func icon(k: String, r: int) -> Texture2D:
	var kk := k if k in LOOKS else "sword"
	var key := "%s%d" % [kk, clampi(r, 0, 4)]
	if not _cache.has(key):
		var res := _paint(kk, clampi(r, 0, 4))
		_cache[key] = [ImageTexture.create_from_image(res[0]), float(res[1])]
	return _cache[key][0]


func set_look(k: String, r: int) -> void:
	kind = k if k in LOOKS else "sword"
	rarity = clampi(r, 0, 4)
	if _spr == null:
		return
	var key := "%s%d" % [kind, rarity]
	if not _cache.has(key):
		var res := _paint(kind, rarity)
		_cache[key] = [ImageTexture.create_from_image(res[0]), float(res[1])]
	_spr.texture = _cache[key][0]
	reach = _cache[key][1]
	_glow.position = Vector2(reach * 0.6, 0)
	_glow.scale = Vector2(reach / 21.0 * 0.75, 0.42)
	_tip.position = Vector2(reach - 2.0, 0)


## where the hand is (in the hero's own space), which way the weapon points, and whether the body hides it
func pose(hand: Vector2, ang: float, behind: bool) -> void:
	position = hand.round()
	rotation = ang
	var p := get_parent()
	if p != null:
		var want := 0 if behind else p.get_child_count() - 1
		if get_index() != want:
			p.move_child(self, want)


## a light on the blade this frame (a charged blow, a spell cast through it); 0 puts it out
func flare(col: Color, power: float) -> void:
	_flare = clampf(power, 0.0, 1.5)
	_flare_col = col
	var base := 0.34 if rarity >= 2 else 0.0
	var gc: Color = RCOL[rarity]
	if _flare > 0.01:
		_glow.visible = true
		_glow.modulate = Color(col.r, col.g, col.b, minf(1.0, base + 0.75 * _flare))
		_tip.visible = true
		_tip.modulate = Color(col.r, col.g, col.b, minf(1.0, _flare))
		_tip.scale = Vector2.ONE * (0.5 + 0.7 * _flare)
	else:
		_tip.visible = false
		_glow.visible = base > 0.0
		_glow.modulate = Color(gc.r, gc.g, gc.b, base)


static func _soft() -> Texture2D:
	if _cache.has("soft"):
		return _cache["soft"]
	var n := 21
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var a := clampf(1.0 - Vector2(x - 10, y - 10).length() / 10.5, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_cache["soft"] = ImageTexture.create_from_image(img)
	return _cache["soft"]


static func _run(img: Image, x0: int, x1: int, y: int, col: Color) -> void:
	for x in range(x0, x1 + 1):
		if x >= 0 and x < W and y >= 0 and y < H:
			img.set_pixel(x, y, col)


## a haft from the pommel out to x1
static func _haft(img: Image, x1: int) -> void:
	_run(img, 1, x1, GY - 1, WOOD)
	_run(img, 1, x1, GY, WOOD)
	_run(img, 1, x1, GY + 1, WOOD_D)
	_run(img, 3, 4, GY - 1, WOOD_D)                      # a binding where the hand goes
	_run(img, 8, 9, GY - 1, WOOD_D)


## paints one weapon; returns [image, reach]
static func _paint(k: String, r: int) -> Array:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var tip := 40
	match k:
		"sword", "falchion":
			# Codex, 2026-12-11. Cool end cap, distinct from the warm gloves.
			_run(img, 1, 2, GY - 1, STEEL_D)
			_run(img, 1, 2, GY, STEEL_D.darkened(0.35))
			_run(img, 1, 2, GY + 1, DARK)
			_run(img, 3, 8, GY - 1, WOOD)                       # grip
			_run(img, 3, 8, GY, WOOD)
			_run(img, 3, 8, GY + 1, WOOD_D)
			for y in range(GY - 5, GY + 6):                      # guard
				_run(img, 9, 10, y, GOLD if y < GY + 3 else GOLD.darkened(0.3))
			if k == "sword":
				_run(img, 11, 32, GY - 2, STEEL_L)
				_run(img, 11, 33, GY - 1, STEEL_L)
				_run(img, 11, 34, GY, STEEL)
				_run(img, 11, 33, GY + 1, STEEL_D)
				_run(img, 11, 32, GY + 2, STEEL_D)
				_run(img, 12, 30, GY, STEEL_D.darkened(0.15))    # the fuller
				_run(img, 35, 36, GY, STEEL_L)
				tip = 36
			else:                                              # a falchion: broad toward the point, one edge
				_run(img, 11, 30, GY - 1, STEEL_L)
				_run(img, 11, 33, GY, STEEL)
				_run(img, 11, 34, GY + 1, STEEL)
				_run(img, 11, 33, GY + 2, STEEL_D)
				_run(img, 19, 31, GY - 2, STEEL_L)
				_run(img, 23, 30, GY - 3, STEEL_L)
				_run(img, 18, 32, GY + 3, STEEL_D)
				_run(img, 35, 35, GY + 1, STEEL_L)
				tip = 35
		"axe":
			_haft(img, 34)
			for y in range(0, GY + 4):
				for x in range(22, 40):
					var d := Vector2((x - 30) / 8.5, (y - (GY - 1)) / 8.0).length()
					if d <= 1.0 and absf(x - 30) <= 2.0 + (GY - 1 - y) * 1.2 and y < GY - 1:
						img.set_pixel(x, y, STEEL_L if d > 0.78 else (STEEL if x < 31 else STEEL_D))
			_run(img, 28, 32, GY + 2, STEEL_D)                    # the poll, on the other side
			_run(img, 29, 31, GY + 3, STEEL_D)
			tip = 36
		"mace":
			_haft(img, 28)
			for y in H:
				for x in range(24, 42):
					var d := Vector2(x - 33, y - GY).length()
					if d <= 5.2:
						img.set_pixel(x, y, STEEL_L if (x - 33) + (GY - y) > 3 else (STEEL if d < 3.6 else STEEL_D))
			for s in [Vector2i(33, GY - 7), Vector2i(33, GY + 7), Vector2i(40, GY), Vector2i(38, GY - 5), Vector2i(38, GY + 5),
					Vector2i(28, GY - 5), Vector2i(28, GY + 5)]:
				img.set_pixel(s.x, s.y, STEEL_L)
				img.set_pixel(s.x - signi(s.x - 33), s.y - signi(s.y - GY), STEEL)
			tip = 40
		"glaive":
			_haft(img, 40)
			_run(img, 38, 40, GY - 2, GOLD)
			_run(img, 38, 40, GY + 2, GOLD.darkened(0.3))
			_run(img, 40, 52, GY - 3, STEEL_L)
			_run(img, 40, 55, GY - 2, STEEL_L)
			_run(img, 40, 57, GY - 1, STEEL)
			_run(img, 40, 58, GY, STEEL)
			_run(img, 40, 56, GY + 1, STEEL_D)
			_run(img, 44, 50, GY - 4, STEEL_L)
			_run(img, 59, 59, GY, STEEL_L)
			tip = 59
		"staff":                                               # Claude, 2026-12-10: an Emberkin's lantern-staff
			_haft(img, 44)
			for y in H:
				for x in range(42, 56):
					var d := Vector2(x - 49, y - GY).length()
					if d <= 5.0 and d >= 3.2:
						img.set_pixel(x, y, GOLD if y <= GY else GOLD.darkened(0.3))
					elif d < 3.2:
						img.set_pixel(x, y, Color(1.0, 0.62, 0.2) if d > 1.6 else Color(1.0, 0.92, 0.6))
			tip = 54
		"bow":                                                 # an Ashbow's bow, held at its middle
			for y in H:
				var u := (y - GY) / 8.0
				var bx := 8 + int(round(9.0 * (1.0 - u * u)))
				_run(img, bx, bx + 1, y, WOOD if y < GY else WOOD_D)
				img.set_pixel(8, y, Color(0.85, 0.85, 0.8))
			_run(img, 16, 18, GY, GOLD)
			tip = 24
		"dagger":                                              # a Nightwick's knife
			_run(img, 1, 2, GY, GOLD)
			_run(img, 3, 7, GY - 1, WOOD)
			_run(img, 3, 7, GY, WOOD_D)
			for y in range(GY - 3, GY + 3):
				_run(img, 8, 9, y, GOLD.darkened(0.2))
			_run(img, 10, 22, GY - 1, STEEL_L)
			_run(img, 10, 24, GY, STEEL)
			_run(img, 10, 21, GY + 1, STEEL_D)
			tip = 25
		"warpick":
			_haft(img, 36)
			for y in range(1, GY + 5):                           # the beak, curving forward to a point
				var x0 := 31 + int((GY - y) * 0.5) if y < GY else 31
				_run(img, x0, x0 + (3 if y > 3 else 2), y, STEEL_L if y < GY - 2 else STEEL)
			_run(img, 35, 37, 0, STEEL_L)
			_run(img, 30, 35, GY + 3, STEEL_D)                   # the hammer face behind
			_run(img, 30, 35, GY + 4, STEEL_D)
			tip = 38
	if r >= 1:                                                 # the bright steel takes the rarity's colour
		var c: Color = RCOL[r]
		for y in H:
			for x in W:
				var p := img.get_pixel(x, y)
				if p.a > 0.0 and p.is_equal_approx(STEEL_L):
					img.set_pixel(x, y, STEEL_L.lerp(c, 0.55))
	var out := img.duplicate()                                  # a dark line round it all, so it reads on any ground
	for y in H:
		for x in W:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and img.get_pixel(q.x, q.y).a > 0.0:
					out.set_pixel(x, y, DARK)
					break
	return [out, float(tip - GX)]
