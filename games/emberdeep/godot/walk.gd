extends RefCounted
## Claude, 2026-12-09: walk frames made from one standing picture, so nobody hops any more (Sir: "the characters
## instead of walking they are jumping"). The same idea as the browser game's walkC, with the feet found in the
## picture instead of guessed from its halves:
##   "fb"    front and back views: the two feet are found in the bottom rows; one lifts, then the other, and between
##           the steps the body settles a pixel onto planted feet. A robe with no feet showing sways its hem instead.
##   "side"  the legs scissor (the far leg darker) and the body dips a pixel
##   "quad"  four legs: the front pair and the back pair swing against each other, the body dips a pixel
## frames() gives [contact, step, contact, step, standing]: play 0..3 while walking, show 4 when still.
## Every frame is the size of the standing picture, so nothing else about a sprite's place changes.

const QUADS := ["rat", "wolf", "spider"]

static var _img: Image
static var _cache := {}


static func mode_for(name: String) -> String:
	return "quad" if name in QUADS else "fb"


static func frames(sheet: Texture2D, r: Rect2i, mode: String) -> Array:
	var key := "%d,%d,%d,%d,%s" % [r.position.x, r.position.y, r.size.x, r.size.y, mode]
	if _cache.has(key):
		return _cache[key]
	if _img == null:
		_img = sheet.get_image()
		if _img.is_compressed():
			_img.decompress()
		_img.convert(Image.FORMAT_RGBA8)
	var im := _img.get_region(r)
	var out: Array = []
	for f in _build(im, mode):
		out.append(ImageTexture.create_from_image(f))
	out.append(ImageTexture.create_from_image(im))
	_cache[key] = out
	return out


static func _solid(im: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height() and im.get_pixel(x, y).a > 0.16


## the runs of solid columns along the bottom rows: [x0, x1) pairs
static func _feet(im: Image) -> Array:
	var w := im.get_width()
	var h := im.get_height()
	var n := maxi(2, roundi(h * 0.05))
	var cols := PackedByteArray()
	cols.resize(w)
	for x in w:
		for i in n:
			if _solid(im, x, h - 1 - i):
				cols[x] = 1
				break
	var runs: Array = []
	var x := 0
	while x < w:
		if cols[x] == 1:
			var x0 := x
			while x < w and cols[x] == 1:
				x += 1
			runs.append(Vector2i(x0, x))
		else:
			x += 1
	return runs


static func _body_cx(im: Image) -> float:
	var w := im.get_width()
	var h := im.get_height()
	var sx := 0.0
	var n := 0
	for y in range(int(h * 0.35), int(h * 0.75)):
		for x in w:
			if _solid(im, x, y):
				sx += x
				n += 1
	return sx / maxf(1.0, n)


static func _blank(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


## rows of the leg zone slide sideways, more toward the ground
static func _shear(dst: Image, im: Image, amt: int, x0: int, cw: int, hy: int, lh: int) -> void:
	for row in lh:
		var dx := roundi(float(amt) * (row + 1) / lh)
		dst.blend_rect(im, Rect2i(x0, hy + row, cw, 1), Vector2i(x0 + dx, hy + row))


static func _build(im: Image, mode: String) -> Array:
	var w := im.get_width()
	var h := im.get_height()
	var lh := maxi(3, roundi(h * (0.30 if mode == "quad" else 0.21)))
	var hy := h - lh
	var out: Array = []
	if mode == "fb":
		var cx := _body_cx(im)
		var runs: Array = []
		for r in _feet(im):
			if r.y - r.x >= 3:
				runs.append(r)
		runs.sort_custom(func(a, b):
			var wa: int = a.y - a.x
			var wb: int = b.y - b.x
			if wa != wb:
				return wa > wb
			return absf((a.x + a.y) * 0.5 - cx) < absf((b.x + b.y) * 0.5 - cx))
		var two: Array = runs.slice(0, 2)
		two.sort_custom(func(a, b): return a.x < b.x)
		var lift := maxi(2, roundi(h / 22.0))
		if two.size() == 2 and two[1].x - two[0].y <= w * 0.5 and maxi(two[0].y - two[0].x, two[1].y - two[1].x) <= w * 0.45:
			for f in 4:
				var c := _blank(w, h)
				if f == 1 or f == 3:
					c.blit_rect(im, Rect2i(0, 0, w, h), Vector2i.ZERO)
					var ft: Vector2i = two[0 if f == 1 else 1]
					var x0 := maxi(0, ft.x - 1)
					var x1 := mini(w, ft.y + 1)
					c.fill_rect(Rect2i(x0, hy, x1 - x0, lh), Color(0, 0, 0, 0))
					c.blend_rect(im, Rect2i(x0, hy, x1 - x0, lh), Vector2i(x0, hy - lift))
				else:
					c.blit_rect(im, Rect2i(0, 0, w, hy), Vector2i(0, 1))
					c.blit_rect(im, Rect2i(0, hy + 1, w, lh - 1), Vector2i(0, hy + 1))
				out.append(c)
			return out
		for f in 4:                                # a robe: the hem sways, the body bobs
			var c := _blank(w, h)
			if f == 1 or f == 3:
				c.blit_rect(im, Rect2i(0, 0, w, hy), Vector2i.ZERO)
				_shear(c, im, 2 if f == 1 else -2, 0, w, hy, lh)
			else:
				c.blit_rect(im, Rect2i(0, 0, w, h - 1), Vector2i(0, 1))
				c.blit_rect(im, Rect2i(0, h - 1, w, 1), Vector2i(0, h - 1))
			out.append(c)
		return out
	var a := maxi(3, roundi(w / 9.0)) if mode == "side" else maxi(2, roundi(w / 12.0))
	for f in 4:
		var c := _blank(w, h)
		if f == 0 or f == 2:
			c.blit_rect(im, Rect2i(0, 0, w, h), Vector2i.ZERO)
			out.append(c)
			continue
		var d := a if f == 1 else -a
		if mode == "side":
			var t := _blank(w, h)
			_shear(t, im, -d, 0, w, hy, lh)
			for y in range(hy, h):                  # the far leg, in shadow
				for x in w:
					var p := t.get_pixel(x, y)
					if p.a > 0.0:
						t.set_pixel(x, y, Color(p.r * 0.58 + 0.013, p.g * 0.58 + 0.007, p.b * 0.58 + 0.023, p.a))
			c.blend_rect(t, Rect2i(0, 0, w, h), Vector2i.ZERO)
			c.blend_rect(im, Rect2i(0, 0, w, hy), Vector2i(0, 1))
			_shear(c, im, d, 0, w, hy, lh)
		else:
			var hw := w >> 1
			c.blend_rect(im, Rect2i(0, 0, w, hy), Vector2i(0, 1))
			_shear(c, im, -d, 0, hw, hy, lh)
			_shear(c, im, d, hw, w - hw, hy, lh)
		out.append(c)
	return out
