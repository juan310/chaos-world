extends Node2D
## Claude, 2026-12-07: the walls of castles and cities, drawn whole (Sir: "the castle needs to be like the brick
## emoji - closed, put together"). The world builder (towns.py) lays out where each wall runs: a closed ring round
## every castle and city, broken only by gates, openings and the ground itself (water, a cliff). Here each stretch is
## drawn as one solid wall of stone bricks in the same 3/4 view as the buildings:
##   * a wall running east-west shows its face of bricks (running bond, every brick its own shade, weathered and
##     mossy ones here and there, arrow slits, grime at its foot, darker toward the ground), a parapet with
##     battlements along the front and back and the walkway between them;
##   * a wall running north-south shows its walkway from above, battlements down both edges, and its face of bricks
##     where it ends to the south; it throws a shadow on the ground to the east.
## The towers and gatehouses from the building kit stand over the joins. The wall stops you like any building; a wall
## standing between you and the camera turns see-through while you walk behind it. Pieces of a few tiles each go in
## the world's y-sorted layer, so people and monsters pass in front of and behind them properly.

const FACE := 104.0                     # how high the face of bricks stands, px (towns.py: WALL_FACE = 3.3 tiles)
const THICK := 1.1                      # how thick the wall is, tiles (its walkway)
const LIP := 8.0                        # the parapet above the face, px
const MERLON := 10.0                    # the battlements, px
const CHUNK := 4                        # tiles per piece along an east-west wall
const STONE := Color(0.355, 0.335, 0.365)
const MORTAR := Color(0.14, 0.13, 0.15)
const WALK := Color(0.43, 0.41, 0.44)

var main
var T := 32.0
var _face: ImageTexture
var _top: ImageTexture
var _h_pieces: Array = []               # east-west pieces (they can stand between you and the camera)
var _see_t := 0.0


class Piece extends Node2D:
	var o                               # walls.gd
	var horiz := true
	var length := 0.0                   # px along the wall
	var along := 0.0                    # world px where it starts along the wall (the bricks line up across pieces)
	var first := false
	var last := false
	var alpha := 1.0

	func _draw() -> void:
		o.draw_piece(self)


func setup(m, data: Array) -> void:
	main = m
	T = float(m.T)
	_face = _make_face()
	_top = _make_top()
	var n := 0
	for s in data:
		var a := Vector2(float(s["a"][0]), float(s["a"][1])) * T
		var b := Vector2(float(s["b"][0]), float(s["b"][1])) * T
		if bool(s.get("h", true)):
			_horizontal(a, b)
		else:
			_vertical(a, b)
		n += 1
	print("walls: ", n, " stretches, ", _h_pieces.size(), " east-west pieces")


# ------------------------------------------------------------------------------------------------ building them
func _piece(pos: Vector2, horiz: bool, length: float, along: float, first: bool, last: bool) -> Piece:
	var p := Piece.new()
	p.o = self
	p.horiz = horiz
	p.length = length
	p.along = along
	p.first = first
	p.last = last
	p.position = pos
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	p.set_meta("wall", true)
	main.world._entities.add_child(p)
	return p


func _body(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	body.add_child(cs)
	add_child(body)


## east-west: the face's foot a little in front of the line the towers stand on, so they stand over it
func _horizontal(a: Vector2, b: Vector2) -> void:
	var y := a.y - 0.15 * T
	var x0 := minf(a.x, b.x)
	var x1 := maxf(a.x, b.x)
	_body(Rect2(x0, y - THICK * T, x1 - x0, THICK * T))
	var x := x0
	while x < x1 - 0.5:
		var w := minf(CHUNK * T, x1 - x)
		_h_pieces.append(_piece(Vector2(x, y), true, w, x, x <= x0 + 0.5, x + w >= x1 - 0.5))
		x += w


## north-south: one piece a tile long, so each sorts with what stands beside it
func _vertical(a: Vector2, b: Vector2) -> void:
	var x := a.x
	var y0 := minf(a.y, b.y)
	var y1 := maxf(a.y, b.y)
	_body(Rect2(x - 0.5 * THICK * T, y0, THICK * T, y1 - y0))
	var y := y0
	while y < y1 - 0.5:
		var h := minf(T, y1 - y)
		_piece(Vector2(x, y + h), false, h, y, y <= y0 + 0.5, y + h >= y1 - 0.5)
		y += h


# ------------------------------------------------------------------------------------------------ drawing them
func draw_piece(p: Piece) -> void:
	if p.horiz:
		_draw_h(p)
	else:
		_draw_v(p)


func _draw_h(p: Piece) -> void:
	var L := p.length
	var th := THICK * T
	var a := p.alpha
	var tint := Color(1, 1, 1, a)
	# its shadow on the ground in front
	p.draw_rect(Rect2(0, 0, L, 8), Color(0, 0, 0, 0.30 * a))
	p.draw_rect(Rect2(0, 8, L, 6), Color(0, 0, 0, 0.13 * a))
	var top := -FACE - LIP                         # where the walkway's front edge is
	# the back parapet and its battlements (seen from inside: its face toward us, in shade)
	p.draw_rect(Rect2(0, top - th - LIP, L, LIP), STONE.darkened(0.25) * tint)
	_merlons(p, top - th - LIP, L, STONE.darkened(0.2), a)
	# the walkway
	p.draw_texture_rect_region(_top, Rect2(0, top - th, L, th), Rect2(fposmod(p.along, 64.0), 0, L, th), tint, false, false)
	p.draw_rect(Rect2(0, top - 3, L, 3), Color(0, 0, 0, 0.18 * a))
	# the front parapet (the face carries on up) and its battlements
	p.draw_texture_rect_region(_face, Rect2(0, top, L, LIP), Rect2(fposmod(p.along, 128.0), 0, L, LIP), tint, false, false)
	_merlons(p, top, L, STONE, a)
	p.draw_rect(Rect2(0, -FACE, L, 2), Color(0, 0, 0, 0.35 * a))
	# the face
	p.draw_texture_rect_region(_face, Rect2(0, -FACE, L, FACE), Rect2(fposmod(p.along, 128.0), 0, L, FACE), tint, false, false)
	p.draw_rect(Rect2(0, -FACE + 2, L, 2), Color(1, 1, 1, 0.10 * a))
	# arrow slits, every 3.5 tiles along the wall
	var every := 112.0
	var sx := ceilf(p.along / every) * every - p.along + 40.0
	while sx < L - 6.0:
		if sx > 6.0:
			p.draw_rect(Rect2(sx - 3, -FACE * 0.68, 6, 20), Color(0.05, 0.05, 0.07, a))
			p.draw_rect(Rect2(sx - 1, -FACE * 0.68 + 2, 2, 16), Color(0.0, 0.0, 0.0, a))
			p.draw_rect(Rect2(sx - 5, -FACE * 0.68 + 20, 10, 3), STONE.lightened(0.2) * tint)
		sx += every
	# grime at its foot, and a dark edge where a stretch ends
	p.draw_rect(Rect2(0, -12, L, 12), Color(0.07, 0.09, 0.05, 0.32 * a))
	p.draw_rect(Rect2(0, -4, L, 4), Color(0.03, 0.04, 0.02, 0.35 * a))
	if p.first:
		p.draw_rect(Rect2(0, top - th - LIP, 3, FACE + LIP + th + LIP), Color(0, 0, 0, 0.35 * a))
	if p.last:
		p.draw_rect(Rect2(L - 3, top - th - LIP, 3, FACE + LIP + th + LIP), Color(0, 0, 0, 0.35 * a))


func _merlons(p: Piece, y: float, L: float, c: Color, a: float) -> void:
	var step := 24.0
	var mx := fposmod(-p.along, step)
	while mx < L:
		var w := minf(13.0, L - mx)
		if w > 2.0:
			p.draw_rect(Rect2(mx, y - MERLON, w, MERLON), Color(c.r, c.g, c.b, a))
			p.draw_rect(Rect2(mx, y - MERLON, w, 3), Color(c.r, c.g, c.b, a).lightened(0.22))
			p.draw_rect(Rect2(mx + w - 2, y - MERLON + 3, 2, MERLON - 3), Color(0, 0, 0, 0.25 * a))
		mx += step


func _draw_v(p: Piece) -> void:
	var L := p.length
	var th := THICK * T
	var hw := 0.5 * th
	var a := p.alpha
	var tint := Color(1, 1, 1, a)
	# its shadow on the ground to the east
	p.draw_rect(Rect2(hw, -L, 12, L), Color(0, 0, 0, 0.24 * a))
	# the walkway from above, raised as high as the wall
	var y0 := -L - FACE - LIP
	p.draw_texture_rect_region(_top, Rect2(-hw, y0, th, L), Rect2(0, fposmod(p.along, 64.0), th, L), tint, false, false)
	# the parapets down both edges, with their battlements
	for side in [-1.0, 1.0]:
		var ex: float = -hw if side < 0 else hw - 7.0
		p.draw_rect(Rect2(ex, y0, 7, L), (STONE.lightened(0.08) if side < 0 else STONE.darkened(0.12)) * tint)
		var my := fposmod(-p.along, 24.0)
		while my < L:
			var h := minf(12.0, L - my)
			if h > 2.0:
				p.draw_rect(Rect2(ex - 1, y0 + my - 6, 9, 6), STONE.lightened(0.25) * tint)
				p.draw_rect(Rect2(ex - 1, y0 + my, 9, minf(6.0, h)), STONE.darkened(0.15) * tint)
			my += 24.0
	p.draw_rect(Rect2(-hw + 7, y0, 2, L), Color(0, 0, 0, 0.20 * a))
	p.draw_rect(Rect2(hw - 9, y0, 2, L), Color(0, 0, 0, 0.20 * a))
	if p.last:                                     # the south end: its face, parapet and shadow
		p.draw_rect(Rect2(-hw, 0, th, 8), Color(0, 0, 0, 0.30 * a))
		p.draw_texture_rect_region(_face, Rect2(-hw, -FACE - LIP, th, FACE + LIP), Rect2(fposmod(p.position.x, 128.0), 0, th, FACE + LIP), tint, false, false)
		p.draw_rect(Rect2(-hw, -FACE - LIP - MERLON, 11, MERLON), STONE * tint)
		p.draw_rect(Rect2(hw - 11, -FACE - LIP - MERLON, 11, MERLON), STONE * tint)
		p.draw_rect(Rect2(-hw, -12, th, 12), Color(0.07, 0.09, 0.05, 0.32 * a))


# ------------------------------------------------------------------------------------------------ the bricks
## the face: courses of stone bricks 16 x 8 in running bond, every brick its own shade, a few weathered dark or
## green with moss, lit along the top of each, darker toward the ground; it tiles east to west
func _make_face() -> ImageTexture:
	var W := 128
	var H := int(FACE + LIP)
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(MORTAR)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	var bw := 16
	var bh := 8
	var row := 0
	var y := 0
	while y < H:
		var x := -8 if row % 2 == 1 else 0
		while x < W:
			var tone := rng.randf_range(-0.045, 0.045)
			var c := Color(STONE.r + tone, STONE.g + tone, STONE.b + tone + rng.randf_range(-0.01, 0.01))
			var r := rng.randf()
			if r < 0.07:
				c = c.darkened(0.28)
			elif r < 0.12:
				c = c.lerp(Color(0.27, 0.34, 0.23), 0.4)
			elif r < 0.17:
				c = c.lerp(Color(0.42, 0.35, 0.30), 0.3)
			for yy in range(y + 1, mini(y + bh, H)):
				for xx in range(x + 1, x + bw):
					var n := rng.randf_range(-0.018, 0.018)
					var cc := c
					if yy == y + 1:
						cc = c.lightened(0.14)
					elif yy == y + bh - 1:
						cc = c.darkened(0.18)
					elif xx == x + 1:
						cc = c.lightened(0.06)
					img.set_pixel(posmod(xx, W), yy, Color(cc.r + n, cc.g + n, cc.b + n))
			x += bw
		y += bh
		row += 1
	for yy in H:                                   # light from above
		var k := 1.0 - 0.22 * float(yy) / float(H)
		for xx in W:
			var c := img.get_pixel(xx, yy)
			img.set_pixel(xx, yy, Color(c.r * k, c.g * k, c.b * k))
	return ImageTexture.create_from_image(img)


## the walkway: worn flagstones, lighter than the face, that tile both ways
func _make_top() -> ImageTexture:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(MORTAR.lightened(0.1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 991
	for row in 4:
		var off := 8 if row % 2 == 1 else 0
		for col in 4:
			var tone := rng.randf_range(-0.05, 0.05)
			var c := Color(WALK.r + tone, WALK.g + tone, WALK.b + tone)
			if rng.randf() < 0.12:
				c = c.lerp(Color(0.33, 0.38, 0.29), 0.35)
			for yy in range(row * 16 + 1, row * 16 + 16):
				for xx in range(col * 16 + off + 1, col * 16 + off + 16):
					var n := rng.randf_range(-0.02, 0.02)
					var cc := c.lightened(0.1) if yy == row * 16 + 1 else c
					img.set_pixel(posmod(xx, S), yy, Color(cc.r + n, cc.g + n, cc.b + n))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------------------------------------ see-through
## a wall between you and the camera turns see-through while you walk behind it
func _process(delta: float) -> void:
	_see_t -= delta
	if _see_t > 0.0 or main == null or main.hero == null:
		return
	_see_t = 0.08
	var hp: Vector2 = main.hero.global_position
	for p in _h_pieces:
		var pc: Piece = p
		var rel: Vector2 = hp - pc.position
		var behind := rel.y < -2.0 and rel.y > -FACE - LIP - THICK * T - 24.0 and rel.x > -24.0 and rel.x < pc.length + 24.0
		var want := 0.42 if behind else 1.0
		if absf(pc.alpha - want) > 0.01:
			pc.alpha = want
			pc.queue_redraw()
