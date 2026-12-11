extends Node2D
## Codex, 2026-12-11. Editable 1:1 pixel layers for the Ashen World hero.
## The original hood is the only part sampled from the atlas. These
## sleeveless designs contain no exposed hands, bracers or extra sleeves.
const INK := {
	"x": "130f1b", "k": "0c2227", "d": "113633", "m": "18524b",
	"t": "247467", "l": "369889", "p": "6bc2a9", "n": "291522",
	"b": "47221e", "w": "713520", "r": "a7582d", "s": "c17b40",
	"g": "f6c46b", "h": "ffeaab",
	"a": "131b2c", "v": "213246", "c": "35495b", "e": "628090",
	"y": "f1b378", "u": "bf714b", "o": "814439", "j": "ffd59b"
}
# Codex, 2026-12-11. Crossed chest wrap, narrow belt, split skirt.
# Buckle and cuffs are cool steel. Warm highlights belong to the gloves.
const COAT := [
	"....xxxxxxxxxxxx....",
	"...xkkddddddddkkx...",
	"..xkmmttmmmmtmmmkx..",
	"..xktmtllttttmmdkx..",
	"..xkdmmtllllmtmdkx..",
	"..xakddmttmmddkkax..",
	"..xvaakdmmdkkvcvax..",
	"..xvvvaakkavccvvax..",
	"..xavcvvaacccvvvax..",
	"..xavvvvcccvvvvax...",
	"...xavvccvvvvaaax...",
	"...xavccvvvvvvaax...",
	"...xnnnnnnnnnnnnx...",
	"...xbwwbvccvbwwbx...",
	"...xnbbbvcavbbbnx...",
	"...xnnnnnnnnnnnnx...",
	"..xkdmttmadmttmdkx..",
	"..xdmmtmdkdmmtmdkx..",
	".xkdmmmdkxkdmmdkkx..",
	".xkkddkkx.xxkkkkx...",
	"..xxxxxx....xxxx...."
]
const PROFILE := [
	"....xxxxxxxxxx....",
	"...xnnnnnnnnnnx...",
	"..xnwwwrrwwwwbnx..",
	".xnnbwwwwrrwwwwnx.",
	".xnbbbwwwbbwwbbnx.",
	"..xnnnbbbbbbbbnx..",
	"...xkkdmmmddkkkx..",
	"...xkavvvvccvvax..",
	"...xkavvvccvvvax..",
	"...xkavvccvvvaxx..",
	"...xaavccvvvvaax..",
	"...xaaccvvvvvaax..",
	"...xnnnnnnnnnnnx..",
	"...xbwwwbbwwbvcx..",
	"...xnbbbbbbbbvvx..",
	"...xnnnnnnnnnnnx..",
	"..xkdmttmmdmmmkx..",
	".xkdmtmmmdmtmdkx..",
	".xkdmmdkkdmmdkkx..",
	"xkkddkkxkkkkxxx...",
	".xxxxxx.xxx......."
]
const MANTLE := [
	"......xxxxxxxxxxxx......",
	".....xkkkddddddkkkx.....",
	"....xkdddmttmmdddkxx....",
	"....xkdmmmtmmmddmdkx....",
	"...xkdmtmmmdmmmdmdkkx...",
	"...xkmmdkkdddddkkdmkx...",
	"...xkmdkxxxxxxxxkdmkx...",
	"...xkmdx........xdmkx...",
	"..xkdmdx........xdmkx...",
	"..xkdmkx........xkmdkx..",
	"..xkdmkx........xkmdkx..",
	"..xkddkx........xkmdkx..",
	".xkkddkx........xkddkkx.",
	".xkdmkkx........xkkmdkx.",
	".xkdmkkx........xkkmdkx.",
	".xkdmkkx........xkkmdkx.",
	"xkddmkkx........xkkmddkx",
	"xkdmkkkx........xkkkmdkx",
	"xkdmkkkx........xkkkmdkx",
	"xkddkkkx........xkkkddkx",
	"xkkkddkx........xkddkkkx",
	".xxxxkkx........xkkxxxx.",
	".....xxx........xxx....."
]
const BACK := [
	".....xxxxxxxxxxxxxx.....",
	"....xkddmmmmmmmmddkx....",
	"...xkdmtllttttlltmkkx...",
	"...xkdmmtllttlltmmkkx...",
	"...xkdmmmtlllltmmddkx...",
	"...xkddmmttttttmmddkx...",
	"...xkdddmmtltmmddmdkx...",
	"...xkdmmddmtmddmmdkkx...",
	"...xkmmmdkdmddmmdmdkx...",
	"..xkdmtdkkdmmdmddmdkkx..",
	"..xkdmtmkkdmmdmkdmddkx..",
	"..xkdmtmkkdmmddkdmmdkx..",
	"..xkdmmdkkdmmddkdmmdkx..",
	".xkkdmmdkkdmtmdkdmmdkkx.",
	".xkdmmdkkkdmtmdkkdmmdkx.",
	".xkdmmdkkkdmtmdkkdmmdkx.",
	".xkdmddkkdmmtmdkkdmmdkx.",
	"xkdmmdkkkdmmtmdkkkdmdkkx",
	"xkdmmdkkkdmmtmdkkkdmdkkx",
	"xkdmmdkkdmmmmdkkkdmmdkkx",
	"xkddmdkkdmmmmdkkdmmmdkkx",
	"xkkddkkddmmmdkkddmmmdkkx",
	"xkdkddkkddddkkdkddmdkkkx",
	".xxxkkxxkkkkkkxxxkkkxxx.",
	"....xx..xxxxxx...xxx...."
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
# Fingers curl round the grip. The support hand opens on the backswing.
const MITT := [".xxxx.","xjjyyx","xyuoux","xoyyux",".xoox.","..xx.."]
const OPEN := [".xx....","xuyxxxx","xuyyjjx","xoyyyux",".xuuux.","..xxx.."]
const SLEEVE := [
	"..xxx....",
	".xltmxxx.",
	"xltttttmx",
	"xttmmmmmx",
	"xmmmddddx",
	".xddkkkx.",
	"..xxxxx.."
]
const BRACER := [
	".xxxxxxx.",
	"xcecccvvx",
	"xvcvvvaax",
	"xvaaaaaax",
	".xxxxxxx."
]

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
# The far hand guards the chest on the draw, then folds into the ribs.
const SIDE_GUARD := [Vector2(4,-19), Vector2(11,-25), Vector2(2,-23)]
const KEYS := {
	"hero_side": [Vector2(10,-21), Vector2(8,-31), Vector2(19,-27), Vector2(11,-16)],
	"hero_down": [Vector2(-11,-21), Vector2(-18,-31), Vector2(-11,-15), Vector2(3,-19)],
	"hero_up":   [Vector2(14,-20), Vector2(20,-24), Vector2(16,-39), Vector2(12,-41)]
}

# Codex, 2026-12-11. Side hem folds away at the trailing corner.
# Fold the mantle into one dark wedge instead of sleeve-like stripes.
const TAIL := [
	"..........xxxxx..",
	".........xkdddkx.",
	"........xkmmmddkx",
	".......xkdmmdkkkx",
	".......xdmmddkkkx",
	"......xkmmddkkkdx",
	"......xdmmdkkkddx",
	".....xkdmdkkkkddx",
	".....xdmddkkkddkx",
	"....xkdmdkkkkddkx",
	"....xdmddkkkddkkx",
	"...xkdmddkkkddkkx",
	"...xdmddkkkddkkkx",
	"..xkdmddkkkddkkkx",
	"..xdmddkkkddkkkdx",
	".xkdmddkkkddkkddx",
	".xdmddkkkddkkddkx",
	"xkdmddkkkddkddkkx",
	"xkkddkkkddkddkkx.",
	".xxkkddkkkddkkx..",
	"...xxkkddkkkkx...",
	".....xxxkkkkx....",
	"........xxxx....."
]

var _hood := {}
var seated := false
var stride_phase := 0.0
var walking := false
var _view := ""
var _mirror := 1.0
var _hip := Vector2.ZERO
var _lean := 0.0
var _pitch := 0.0
var _drag := Vector2.ZERO
var _feet := [Vector2.ZERO, Vector2.ZERO]
var _knees := [Vector2.ZERO, Vector2.ZERO]


# Extract only the head. No original torso, hands, boots or walking
# frame ever enters the renderer, including during a state transition.
func prepare(view: String, head: Image) -> void:
	head.convert(Image.FORMAT_RGBA8)
	if view == "hero_side":
		_teal(head)
	_hood[view] = ImageTexture.create_from_image(head)


# Match the side cowl to the two teal views, preserving the original
# luminance detail. Leave the trim, scarf, hair, skin and boots alone.
static func _teal(im: Image) -> void:
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.0 and c.g > c.r and c.g > c.b:
				im.set_pixel(x, y, Color(c.g * 0.46, c.g * 1.36, c.g * 1.24, c.a))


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
		if walking:
			var stride := stride_phase * TAU + i * PI
			var swing := sin(stride)
			var raise_toe := maxf(0.0, cos(stride))
			if side:
				toe.x += _mirror * 5.5 * swing
			else:
				toe.y += (-2.0 if view == "hero_up" else 2.0) * swing
			toe.y -= 3.5 * raise_toe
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
	var cloth := 0.65 * _lean - atan2(_drag.x, 32.0)
	if not back and not seated:
		draw_set_transform(shoulder.round(), cloth, scale_x)
		if side:
			draw_texture(pixel(TAIL), Vector2(-16,-3))
		else:
			draw_texture(pixel(MANTLE), Vector2(-12,-3))
	var far := 0 if _mirror > 0 else 1
	if not seated:
		_leg(far, Color(0.72,0.71,0.78))
		_leg(1 - far, Color.WHITE)
	draw_set_transform(_hip, _lean, scale_x)
	var tunic := pixel(PROFILE if side else COAT)
	var span := Vector2(tunic.get_width(), 12 if seated else tunic.get_height())
	draw_texture_rect_region(tunic, Rect2(Vector2(-7 if side else -10,-17), span), Rect2(Vector2.ZERO, span))
	if back:
		draw_set_transform(shoulder.round(), cloth, scale_x)
		var cape := Vector2(24, 14 if seated else 25)
		draw_texture_rect_region(pixel(BACK), Rect2(Vector2(-12,-4 + roundf(_drag.y * 0.4)), cape), Rect2(Vector2.ZERO, cape))
	var head := _hip + Vector2(0, -15 + _pitch).rotated(_lean)
	var hood: Texture2D = _hood[_view]
	draw_set_transform(head.round(), _lean * 0.54, scale_x)
	draw_texture(hood, Vector2(-hood.get_width() * 0.5, -25))
