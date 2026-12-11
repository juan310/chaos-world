extends Node2D
## Codex, 2026-12-11. Editable 1:1 pixel layers for the Ashen World hero.
## Keep the painter's face, hood and back pleats. The new tunics fill the gaps
## under the old painted hands, so there is only one pair of arms.

const INK := {
	"x": "130f1b", "k": "0c2227", "d": "113633", "m": "18524b",
	"t": "247467", "l": "369889", "p": "6bc2a9", "n": "291522",
	"b": "47221e", "w": "713520", "r": "a7582d", "s": "c17b40",
	"g": "f6c46b", "h": "ffeaab"
}
const COAT := [
	"....xxxxxxxxxxxx....",
	"..xkddmmmmmmmmddkx..",
	".xkmtlttmmddmtttmkx.",
	"xkmttmlttmmttltmmmkx",
	"xmtmmddmlttlmddmtmdx",
	"xmmddmmdkppkdmmddmdx",
	"xddkttmmksgkmttmkddx",
	".xkmtmmmkgwkmmmdmkx.",
	"..xmtmmmdkkdmmmmdx..",
	"..xmtmmddkmttmmddx..",
	"..xmmdddmktmmmdddx..",
	"..xnnnnnnnnnnnnnnx..",
	"..xwrrrrbsggswrrbx..",
	"..xwbbbbbsnnsbbwbx..",
	"..xnnnnnbsssbnnnnx..",
	"..xdmtmmkddkmmmddx..",
	".xkmtmmddkkdtmmmdkx.",
	".xdmttmdkxxkmtmmdkx.",
	".xkddmdkx..xkdmdkkx.",
	"..xxxxxx....xxxxxx.."
]
const PROFILE := [
	"..xxxxxxxxxxxxxx..",
	".xnwwwwwrrrwwbbnx.",
	"xnbbrsrwwwrrwwbbnx",
	"xnwwbbwwwwbbbrwbnx",
	".xnbwwbbbbbbbbsnx.",
	"..xnnnbbbbbnnggnx.",
	"...xkmttttmmknkx..",
	"...xdmtlttmmmdkx..",
	"...xdmmtttmmmdkx..",
	"...xkdmtttmmmmdx..",
	"...xkddmmttmmdkx..",
	"...xnnnnnnnnnnnx..",
	"...xbwrrrwwwsgsx..",
	"...xnbwbbbbbrsnx..",
	"...xnnnnnnnnnnnx..",
	"..xkdmtmtmmmmmdx..",
	"..xdmmtmmtmmmdkx..",
	".xkddmmddmmdkkkx..",
	".xkkddkkkkkxxxx...",
	"..xxxxxxxxx......."
]
const MANTLE := [
	".......xxxxxxxxxx.......",
	".....xkdmmmmmmmmddx.....",
	"....xkdmtltttmttmddx....",
	"...xkdmttmtmmttmmmdkx...",
	"...xdmtmmmdmmmdmmmdkx...",
	"..xkmtmmddkmmdkdmmdkkx..",
	"..xdmtmdkkkddkkkdmmdkx..",
	"..xdmmdkkxxxxxxkkdmdkx..",
	".xkmtmdkx......xkdmdkkx.",
	".xkmtmdkx......xkdmdkkx.",
	".xdmmdkkx......xkkmddkx.",
	".xdmmdkkx......xkkmddkx.",
	".xdmddkkx......xkkmddkx.",
	"xkdmddkkx......xkkmddkkx",
	"xkmtddkkx......xkkmmddkx",
	"xkmtddkkx......xkkmdddkx",
	"xkmtddkkx......xkkmdddkx",
	"xkmmdkkkx......xkkddmdkx",
	"xkdmdkkkx......xkkddmdkx",
	"xmdmdkkkx......xkkddmdkx",
	"xltmdkkx........xkkdmmdx",
	"xdtmdkx..........xkdmmdx",
	".xkddx............xkddx.",
	"..xxx..............xxx.."
]
const BOOT := [
	".xxxxxx..",
	"xnwrrwbx.",
	"xbwbbbnx.",
	"xnbwwbnx.",
	".xbwwbnx.",
	".xbwbbnx.",
	".xbrwbnx.",
	".xwrrwbnx",
	".xbwwwbnx",
	".xnnnnnnx",
	"..xxxxxx."
]
const THIGH := ["..xxxx..",".xnnbnx.","xnbwwbnx","xnbwwbnx","xnbwbbnx","xnbbbbnx","xnnbbbnx",".xnnnnx.","..xxxx.."]
const MITT := [".xxx.","xgsrx","xrwbx","xsbwx",".xxx."]
const OPEN := ["..xx.","x.xsx","xrwrx","xswbx",".xxx."]

static var _art := {}
static func pixel(rows: Array) -> Texture2D:
	var key: String = "/".join(rows)
	if not _art.has(key):
		var im := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var c: String = rows[y][x]
				if c != ".":
					im.set_pixel(x, y, Color(INK[c]))
		_art[key] = ImageTexture.create_from_image(im)
	return _art[key]


# Grip keys in hero pixels. The back-view hand travels around the edge of
# the cloak. In the front view the off hand opens away from the chest.
#                 ready       draw         cut          carry
const KEYS := {
	"hero_side": [Vector2(6,-19), Vector2(-11,-34), Vector2(18,-26), Vector2(10,-15)],
	"hero_down": [Vector2(-9,-20), Vector2(-17,-30), Vector2(-10,-14), Vector2(5,-20)],
	"hero_up":   [Vector2(14,-20), Vector2(20,-24), Vector2(16,-39), Vector2(12,-41)]
}

# Codex, 2026-12-11. Side hem folds away at the trailing corner.
const TAIL := [
	".........xxxxxx..",
	".......xkdmttmdx.",
	"......xkdttmmddkx",
	".....xkdtlmmdkkkx",
	"....xkdtlmmdkkddx",
	"....xdtmmmdkkdmdx",
	"...xktmmmdkkdmmdx",
	"...xdtmmdkkdmmdkx",
	"..xktmmdkkdmmddkx",
	"..xdmmdkkdmmddkkx",
	".xktmmdkdmmddkkdx",
	".xdmmdkdmmmdkkdmx",
	"xktmdkdmmmdkkdmdx",
	"xdmmdkdtmdkkdmddx",
	"xlmdkdtmddkdmddkx",
	"xmdkdtlmddkdmddkx",
	".xkdtmmdkkdmmddkx",
	"..xkmmddkkdmdkkkx",
	"...xkddkxdmmdkkx.",
	"....xkkxxkmddkx..",
	".....xx..xkddkx..",
	"..........xkkx...",
	"...........xx...."
]

var _hood := {}
var _back: Texture2D
var _view := ""
var _mirror := 1.0
var _hip := Vector2.ZERO
var _lean := 0.0
var _pitch := 0.0
var _drag := Vector2.ZERO
var _feet := [Vector2.ZERO, Vector2.ZERO]
var _knees := [Vector2.ZERO, Vector2.ZERO]


# Codex, 2026-12-11. Every body under the two moving gloves must be
# handless, including the walking frames, dash ghosts and seated crop.
# Copy only the head and the boots from the painted front and profile.
static func unarmed(view: String, source: Image) -> Image:
	var im := source.duplicate() as Image
	im.convert(Image.FORMAT_RGBA8)
	if view == "hero_up":
		return im # the rear painting is already a solid cape
	var side := view == "hero_side"
	if side:
		_teal(im)
	var body := Image.create_empty(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
	var cloak := pixel(TAIL if side else MANTLE).get_image()
	var tunic := pixel(PROFILE if side else COAT).get_image()
	body.blit_rect(cloak, cloak.get_used_rect(), Vector2i(0 if side else 2,24))
	var feet := Rect2i(12,43,16,15) if side else Rect2i(6,43,16,15)
	body.blend_rect(im, feet, feet.position)
	body.blend_rect(tunic, Rect2i(Vector2i.ZERO, tunic.get_size()), Vector2i(10 if side else 4,25))
	body.blend_rect(im, Rect2i(0,0,im.get_width(),26), Vector2i.ZERO)
	return body


# Match the side cowl to the two teal views, preserving the original
# luminance detail. Leave the trim, scarf, hair, skin and boots alone.
static func _teal(im: Image) -> void:
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.0 and c.g > c.r and c.g > c.b:
				im.set_pixel(x, y, Color(c.g * 0.46, c.g * 1.36, c.g * 1.24, c.a))


func prepare(view: String, tex: Texture2D) -> void:
	var im := tex.get_image()
	_hood[view] = ImageTexture.create_from_image(im.get_region(Rect2i(0, 0, im.get_width(), 26)))
	if view == "hero_up":
		_back = ImageTexture.create_from_image(im.get_region(Rect2i(0, 23, 28, 26)))


# The hip turns with the body. Feet are solved separately in floor space:
# back foot braces, lead foot clears the ground, toe lands before the hit.
func pose(view: String, flip: bool, hip: Vector2, lean: float, aim: Vector2,
		load_back: float, strike: float, lift: float, trail: float, hop: float, lead: float) -> void:
	_view = view
	_mirror = -1.0 if flip else 1.0
	_hip = hip.round()
	_lean = lean
	_pitch = 1.8 * load_back - 1.2 * strike + 1.4 * trail
	_drag = -aim * (5.0 * trail + 1.7 * strike - 1.5 * load_back)
	var side := view == "hero_side"
	for i in 2:
		var sign_x := -1.0 if i == 0 else 1.0
		var forward := (sign_x == lead)
		var step := (8.0 * strike + 2.0 * load_back) if forward else (-4.0 * strike - 3.0 * load_back)
		var toe := Vector2(sign_x * (3.0 if side else 5.0), 2.0 - hop)
		toe += aim * step * Vector2(1.0, 0.56)
		toe.y -= lift * (4.0 if forward else 0.0)
		if not side:
			toe.x += sign_x * 2.0 * (strike + load_back)
		_feet[i] = toe.round()
		var socket := _hip + Vector2(sign_x * 3.0, -1)
		var knee := socket.lerp(toe - Vector2(0, 7), 0.67)
		knee.x += (aim.x if side else sign_x) * (1.0 + 2.0 * load_back + lift)
		_knees[i] = knee.round()
	queue_redraw()


func _leg(i: int, shade: Color) -> void:
	var toe: Vector2 = _feet[i]
	var knee: Vector2 = _knees[i]
	var socket := _hip + Vector2(-3 if i == 0 else 3, -1)
	var shin := toe - knee
	var boot_flip := _mirror if _view == "hero_side" else (-1.0 if i == 0 else 1.0)
	draw_set_transform(socket, (knee - socket).angle() - PI * 0.5, Vector2(1, (socket.distance_to(knee) + 5) / 9))
	draw_texture(pixel(THIGH), Vector2(-4, -2), shade)
	draw_set_transform(toe, shin.angle() - PI * 0.5, Vector2(boot_flip, (shin.length() + 2) / 11))
	draw_texture(pixel(BOOT), Vector2(-4, -11), shade)


func _draw() -> void:
	if _view.is_empty():
		return
	var side := _view == "hero_side"
	var back := _view == "hero_up"
	var scale_x := Vector2(_mirror, 1)
	var shoulder := _hip + Vector2(0, -15).rotated(_lean)
	var cloth := _lean - atan2(_drag.x, 24.0)
	if not back:
		draw_set_transform(shoulder.round(), cloth, scale_x)
		if side:
			draw_texture(pixel(TAIL), Vector2(-16,-3))
		else:
			draw_texture(pixel(MANTLE), Vector2(-12,-3))
	var far := 0 if _mirror > 0 else 1
	_leg(far, Color(0.72,0.71,0.78))
	_leg(1 - far, Color.WHITE)
	draw_set_transform(_hip, _lean, scale_x)
	draw_texture(pixel(PROFILE if side else COAT), Vector2(-6 if side else -10,-17))
	if back:
		draw_set_transform(shoulder.round(), cloth, scale_x)
		draw_texture(_back, Vector2(-14,-4) + Vector2(0, roundf(_drag.y * 0.4)))
	var head := _hip + Vector2(0, -15 + _pitch).rotated(_lean)
	var hood: Texture2D = _hood[_view]
	draw_set_transform(head.round(), _lean * 0.54, scale_x)
	draw_texture(hood, Vector2(-hood.get_width() * 0.5, -25))
