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
# Articulated sole. Let the shin pitch over the ankle, without
# rotating the planted boot through the floor.
const SOLE := [
	".xxxxxx.....",
	"xnbbwwbx....",
	"xnbbbrwwxx..",
	"xnbbbbbwwbx.",
	"xnnnnnnnnbbx",
	".xxxxxxxxxx."
]
# Near riding leg, heel and stirrup. The far leg sits behind the horse.
const SEATED_LEG := [
	"..xxxxxxxx...",
	".xvcccccavx..",
	"xvvvcccvvvax.",
	"xavvvvvvvaax.",
	".xaavvvvaaax.",
	"..xxaaaannx..",
	"....xnnwwbx..",
	"....xnrrwbx..",
	"...xnbwwbnx..",
	"...xnbwwbnx..",
	"...xnbbbbnx..",
	"..xgnbwwbnx..",
	"..xgnbbbbwxx.",
	"..xgnnnnnbwnx",
	"...xgggggggx.",
	"....xxxxxxx.."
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

# Strike drawings, keyed in body pixels. Each Vector3 gives the grip
# and edge angle, relative to the aim in the unmirrored view (degrees).
# Columns: coil, lead with the elbow, contact, carry the edge through.
# The second cut picks up low. The third lifts out of that cut.
const CUTS := {
	"hero_side": [
		[Vector3(9,-28,-53),Vector3(14,-30,-38),Vector3(17,-28,-6),Vector3(12,-22,46)],
		[Vector3(9,-22,43),Vector3(14,-21,43),Vector3(17,-26,8),Vector3(12,-32,-58)],
		[Vector3(12,-35,-93),Vector3(15,-34,-58),Vector3(18,-29,-10),Vector3(11,-23,53)],
		[Vector3(14,-35,-84),Vector3(16,-34,-59),Vector3(18,-28,-9),Vector3(12,-24,55)]
	],
	"hero_down": [
		[Vector3(-16,-28,68),Vector3(-16,-22,42),Vector3(-9,-18,12),Vector3(2,-21,-54)],
		[Vector3(2,-21,-56),Vector3(1,-18,-36),Vector3(-7,-17,-6),Vector3(-18,-27,62)],
		[Vector3(-18,-33,85),Vector3(-18,-24,54),Vector3(-10,-17,8),Vector3(3,-19,-64)],
		[Vector3(-14,-34,93),Vector3(-15,-25,55),Vector3(-8,-17,9),Vector3(2,-20,-57)]
	],
	"hero_up": [
		[Vector3(20,-27,72),Vector3(20,-31,43),Vector3(16,-36,8),Vector3(15,-37,-36)],
		[Vector3(15,-37,-40),Vector3(15,-37,-26),Vector3(16,-36,-6),Vector3(21,-27,64)],
		[Vector3(21,-24,86),Vector3(21,-31,53),Vector3(16,-37,9),Vector3(14,-38,-44)],
		[Vector3(19,-24,84),Vector3(20,-32,56),Vector3(16,-37,9),Vector3(14,-38,-41)]
	]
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

const Outfit = preload("res://outfit.gd")
var kit := {}
var _hood := {}
var brace := 1.0
var slide := Vector2.ZERO
var seated := false
var in_saddle := false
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
		var coil := load_back * (1.0 - strike)
		var step := (8.0 * strike * brace + 3.0 * coil) if forward else (-4.0 * strike * brace - 3.0 * coil)
		var toe := Vector2(sign_x * (3.0 if side else 5.0), 2.0 - hop)
		toe += aim * step * Vector2(1.0, 0.56)
		toe -= slide * (1.0 if forward else 0.45)
		toe.y -= lift * (4.0 if forward else 0.0)
		if not side:
			toe.x += sign_x * 2.0 * (strike + coil)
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
		knee.x += (aim.x if side else sign_x) * (1.0 + 2.0 * load_back + lift + (brace - 1.0) * 6.0)
		_knees[i] = knee.round()
	queue_redraw()


func _leg_piece(id: String, bare: Array) -> Texture2D:
	return Outfit.art(id,kit.legs) if kit.has("legs") else pixel(bare)


func _helm(hood: Texture2D, side: bool, back: bool) -> void:
	var style: int = kit.helmet
	var origin := Vector2(-hood.get_width()*0.5,-25)
	var closed := Outfit.Knights.DRAW.has(style)
	if not back and not closed:
		# Keep the original eyes, hair and jaw under the visor.
		var face := Rect2(18,10,11,11) if side else Rect2(5,11,18,15)
		draw_texture_rect_region(hood,Rect2(origin+face.position,face.size),face)
	var shell := "temple" if side else ("nape" if back else "visor")
	draw_texture(Outfit.art(shell,style),origin)
	if closed and not back:
		var iris:=Vector2(23,15) if side else Vector2(14,14)
		_gleam(style,origin+iris,10.0)
	if side and not closed:
		# Profile eye and jaw at the edge of the cheek guard.
		draw_texture(pixel([".xxx",".xpx",".xxx","....","....","....","xxx."]),origin+Vector2(23,14))
	if Outfit.Regalia.DRAW.has(style) or closed:
		if side:
			draw_texture(Outfit.art("fin",style),origin+Vector2(5,-4))
		else:
			var crown := Outfit.art("crest",style)
			draw_texture(crown,origin+Vector2(2,-5))
			draw_texture_rect(crown,Rect2(origin+Vector2(14,-5),Vector2(-12,12)),false)
	elif style==Outfit.SILK:
		if side:
			draw_texture(Outfit.art("fin",style),origin+Vector2(3,-3))
		else:
			var horn := Outfit.art("crest",style)
			draw_texture_rect(horn,Rect2(origin+Vector2(2,-4),Vector2(-6,10)),false)
			draw_texture(horn,origin+Vector2(20,-4))


func _gleam(style: int, center: Vector2, diameter: float) -> void:
	var tone := Color(Outfit.Knights.INK[style][7])
	var pulse := 0.7+0.25*sin(Time.get_ticks_msec()*0.004)
	draw_texture_rect(Outfit.light(),Rect2(center-Vector2.ONE*diameter,Vector2.ONE*diameter*2),false,Color(tone,pulse*0.75))
	draw_rect(Rect2(center.round(),Vector2(1,1)),Color.WHITE)

func _leg(i: int, shade: Color) -> void:
	var toe: Vector2 = _feet[i]
	var knee: Vector2 = _knees[i]
	var socket := _hip + Vector2(-3 if i == 0 else 3, -1)
	var profile := _view == "hero_side"
	var ankle := toe - Vector2(0, 3 if profile else 0)
	var shin := ankle - knee
	var boot_flip := _mirror if _view == "hero_side" else (-1.0 if i == 0 else 1.0)
	draw_set_transform(socket, (knee - socket).angle() - PI * 0.5, Vector2(1, (socket.distance_to(knee) + 5) / 9))
	draw_texture(_leg_piece("thigh",THIGH), Vector2(-4, -2), shade)
	draw_set_transform(ankle, shin.angle() - PI * 0.5, Vector2(boot_flip, (shin.length() + 2) / 11))
	draw_texture(_leg_piece("shin",BOOT), Vector2(-4, -11), shade)
	if profile:
		var heel := clampf((toe.x - socket.x) * _mirror * -0.028,0,0.34)
		draw_set_transform(toe - Vector2(0, roundf(heel * 4)), heel * _mirror, Vector2(boot_flip,1))
		draw_texture(_leg_piece("sole",SOLE), Vector2(-6,-6), shade)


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
			# The collar rides the shoulder. The fold opens progressively
			# down the mantle, keeping its hem a few pixels behind the hip.
			var cloth_art := Outfit.art("cape",kit.get("cloak",kit.get("armour"))) if kit.has("cloak") or kit.has("armour") else pixel(TAIL)
			var drag := -_drag.x * _mirror
			for y in cloth_art.get_height():
				var u := y / 22.0
				var dx := roundf(drag * u * u * 0.85)
				var strip := Rect2(0,y,cloth_art.get_width(),1)
				draw_texture_rect_region(cloth_art, Rect2(Vector2(-16 - dx,y - 3),strip.size),strip)
		else:
			if kit.has("armour") or kit.has("cloak"):
				draw_texture(Outfit.art("back",kit.get("cloak",kit.get("armour"))),Vector2(-12,-3))
			else:
				draw_texture(pixel(MANTLE), Vector2(-12,-3))
	var far := 0 if _mirror > 0 else 1
	if not seated:
		_leg(far, Color(0.72,0.71,0.78))
		_leg(1 - far, Color.WHITE)
	draw_set_transform(_hip, _lean, scale_x)
	var tunic := pixel(PROFILE if side else COAT)
	var span := Vector2(tunic.get_width(), 12 if seated or kit.has("armour") else tunic.get_height())
	draw_texture_rect_region(tunic, Rect2(Vector2(-7 if side else -10,-17), span), Rect2(Vector2.ZERO, span))
	if kit.has("armour"):
		if not seated:
			draw_texture(Outfit.art("skirt",kit.armour),Vector2(-10,-3))
		draw_texture(Outfit.art("flank" if side else "front",kit.armour),Vector2(-6 if side else -10,-17))
		if not kit.has("waist"):
			draw_texture_rect_region(tunic,Rect2(-7 if side else -10,-5,span.x,4),Rect2(0,12,span.x,4))
	if back:
		draw_set_transform(shoulder.round(), cloth, scale_x)
		var cloak := Outfit.art("back",kit.get("cloak",kit.get("armour"))) if kit.has("cloak") or kit.has("armour") else pixel(BACK)
		var cape := Vector2(24, 14 if seated else cloak.get_height())
		draw_texture_rect_region(cloak, Rect2(Vector2(-12,-4 + roundf(_drag.y * 0.4)), cape), Rect2(Vector2.ZERO, cape))
		draw_set_transform(_hip, _lean, scale_x)
		if kit.has("armour"):
			draw_texture(Outfit.art("spine",kit.armour),Vector2(-12,-18))
	if kit.has("armour") and Outfit.Knights.INK.has(kit.armour):
		_gleam(kit.armour,Vector2(8 if side else 0,-11),8)
	if kit.has("charm") and not back:
		draw_texture(Outfit.art("collar",kit.charm),Vector2(-6 if side else -8,-16))
		_gleam(kit.charm,Vector2(2 if side else 0,-11),5)
	if kit.has("waist"):
		var sash := Outfit.art("sash" if side else "belt",kit.waist)
		var cut := Vector2(sash.get_width(),5 if seated else sash.get_height())
		draw_texture_rect_region(sash,Rect2(Vector2(-6 if side else -12,-7),cut),Rect2(Vector2.ZERO,cut))
	if in_saddle:
		draw_texture(_leg_piece("rider",SEATED_LEG),Vector2(-5,-6))
	var head := _hip + Vector2(0, -15 + _pitch).rotated(_lean)
	var hood: Texture2D = _hood[_view]
	draw_set_transform(head.round(), _lean * 0.54, scale_x)
	if kit.has("helmet"):
		_helm(hood,side,back)
	else:
		draw_texture(hood, Vector2(-hood.get_width() * 0.5, -25))
