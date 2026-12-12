extends Node2D
## Claude, 2026-12-09: the hero's weapon, drawn in the hand (Sir: "the combo fighting is good but I dont see the
## weapon"). A small pixel weapon painted here (no sheet needed), one shape for each kind the loot makes - Sword, Axe,
## Mace, Glaive, Falchion, Warpick - with its edge in the colour of its rarity and a glow from Rare up.
## The hero (hero.gd) poses it every frame: pose(hand, angle, behind). It points along +x from the grip.

const RCOL := [Color(0.9, 0.88, 0.84), Color(0.45, 0.68, 1.0), Color(1.0, 0.85, 0.3), Color(0.82, 0.45, 1.0), Color(1.0, 0.55, 0.15)]
const KINDS := ["whip", "sword", "axe", "mace", "glaive", "falchion", "warpick"]
const LOOKS := ["whip", "sword", "axe", "mace", "glaive", "falchion", "warpick", "staff", "bow", "dagger"]   # Claude, 2026-12-10: + the callings' own
const W := 62
const H := 17
const GX := 6                          # the grip: where the hand holds it
const GY := 8
const DARK := Color(0.09, 0.07, 0.11)
const Art = preload("res://arms_art.gd")


static var _cache := {}

const FX = preload("res://knight_fx.gd")
var element := ""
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
	var life := 0.128 if hot else 0.092
	while not _stroke.is_empty() and t - _stroke[0].w > life:
		_stroke.pop_front()
	_stroke.append(Vector4(position.x, position.y, rotation, t))
	queue_redraw()


const Lash=preload("res://lash.gd")
var coil:=0.
var turn:=1.
var direction:=Vector2.RIGHT
var length_px:=110.
static var handles:={}

func _draw() -> void:
	if kind=="whip":
		Lash.draw(self,coil,turn,direction,length_px)
		return
	if _stroke.size() < 2:
		return
	# Subdivide fast arcs between physics samples. Two narrow bands,
	# translucent at the heel and bright only at the outer edge.
	draw_set_transform_matrix(transform.affine_inverse())
	var tint := Color("ffb758") if _hot else Color("a6dbff")
	if element!="": tint=FX.TONE[element]
	var life := 0.128 if _hot else 0.092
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
			# A separate hairline follows the hottest outer edge, never across the fist.
			if energy>.4:
				draw_line(tip_a+u*3.,tip_b+v*3.,Color(tint,.62*strength),1.45)
				if _hot: draw_line(tip_a-u*8.,tip_b-v*8.,Color(tint,.45*strength),1.)
			for layer in 2:
				var width := reach * 0.43 if layer == 0 else 1.8
				var ink := Color(tint, 0.63 * strength) if layer == 0 else Color(1,0.97,0.86,0.88 * strength)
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
	item_name=FX.base_name(item_name)
	if item_name=="Skybreaker": return "glaive"
	if item_name=="Knellstar": return "mace"
	var n := item_name.to_lower()
	for k in KINDS:
		if n.find(k) >= 0:
			return k
	if n.find("cleaver") >= 0:
		return "axe"
	return "sword"


## the picture of a weapon (the bag draws it)
static func artwork(k: String, title: String) -> String:
	title=FX.base_name(title)
	if title in ["Dawnspire","Skybreaker","Knellstar"] and k==kind_of(title): return FX.WEAPONS[title]
	if k=="sword" and title=="Ashbringer": return "ashbringer"
	if k=="axe" and title=="Gloamcleaver": return "gloamcleaver"
	return k

static func icon(k: String, r: int, title := "") -> Texture2D:
	var kk := artwork(k if k in LOOKS else "sword",title)
	var key := "%s%d" % [kk, clampi(r, 0, 4)]
	if not _cache.has(key):
		if kk=="whip":
			_cache[key]=[Lash.icon(RCOL[clampi(r,0,4)],true),8.]
			return _cache[key][0]
		var res := _paint(kk, clampi(r, 0, 4))
		_cache[key] = [ImageTexture.create_from_image(res[0]), float(res[1])]
	return _cache[key][0]


func set_look(k: String, r: int, title := "") -> void:
	element=FX.element_of(title)
	kind = k if k in LOOKS else "sword"
	rarity = clampi(r, 0, 4)
	if _spr == null:
		return
	_spr.texture = icon(kind,rarity,title)
	if kind=="whip":
		if not handles.has(rarity): handles[rarity]=Lash.icon(RCOL[rarity],false)
		_spr.texture=handles[rarity]
	queue_redraw()
	var key := "%s%d" % [artwork(kind,title), rarity]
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
	if element!="":
		col=FX.TONE[element]
		_flare=maxf(_flare,0.3+0.14*sin(Time.get_ticks_msec()*0.006))
		base=0.36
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


static func _paint(k: String, r: int) -> Array:
	var img := Art.paint(k,FX.TONE.get(k,RCOL[r]))
	var tip := int(Art.HEAD[k][2])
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
