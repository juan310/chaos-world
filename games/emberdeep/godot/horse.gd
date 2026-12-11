extends Sprite2D
## Hazel and Mistral. All coordinates are native pixels in the two
## original under.png portraits. Keep the saddle and coat markings.
## Each drawing ends at the joint of the next piece.
const HAZEL := {
	"body":[[9,26],[20,19],[35,16],[44,15],[56,25],[62,33],[62,43],[57,48],[52,48],[47,45],[26,45],[22,48],[14,49],[10,44]],
	"head":[[35,18],[48,0],[73,0],[73,34],[57,34],[44,26],[40,23]],
	"tail":[[0,26],[11,26],[10,41],[9,46],[10,49],[9,54],[8,61],[0,62]],
	"neck":Vector2(46,23), "dock":Vector2(10,30), "axis":34, "saddle":23,
	"fore":Vector2(53,39), "hind":Vector2(18,37),
	"ink":["21111a","401d1b","65291d","8a4129","b36037","f7e7c3","c6b499","565056"]
}
const MISTRAL := {
	"body":[[12,27],[27,15],[43,11],[50,13],[59,22],[68,34],[65,45],[61,49],[56,48],[51,45],[46,45],[45,51],[37,51],[36,45],[30,45],[24,49],[16,50],[13,44]],
	"head":[[43,13],[52,0],[80,0],[80,37],[63,37],[53,29],[48,20]],
	"tail":[[0,21],[17,21],[17,25],[13,32],[12,42],[12,56],[11,63],[10,70],[0,70]],
	"neck":Vector2(52,23), "dock":Vector2(14,25), "axis":37, "saddle":19,
	"fore":Vector2(59,41), "hind":Vector2(20,39),
	"ink":["201629","463449","686376","9996a7","ceced5","f7f6f5","b5a499","5b515d"]
}
# Hand-pixelled breeches, cannon bones and hoof caps, with a
# different stocking and leather pattern for each stable portrait.
const HAUNCH := [
	"...2223333322...",
	"..233444433332..",
	".23344433333332.",
	"2334443333333321",
	"2333333333333221",
	"2333333333333221",
	"1233333333332221",
	"1233333333322221",
	".12333333322221.",
	".12233333222221.",
	"..122333222221..",
	"...1222222221...",
	"....11222211...."
]
const SOCK := [
	"..445555544..",
	".45555555554.",
	"4555555555543",
	"4555555555443",
	"3455555555443",
	"3455555554432",
	".345555554432",
	".34555555432.",
	"..3455555432.",
	"..345555432..",
	"...34454432..",
	"....334432..."
]
const SHOULDER := [
	"..225555553..",
	".23555555532.",
	"2355555555321",
	"2355555555321",
	"1235555553221",
	"1233555533221",
	".12355553221.",
	".12335333221.",
	"..123553221..",
	"...1233221..."
]
const FORE := ["..233332.","..2334321",".12334321",".12333321",".12333321",".12333221","..1233221","..123321.","..123321.","..112221."]
const GASKIN := [".1233333321","12334433321","12344333221","12333333221",".123333221.",".12333221..","..1233221..","..123321...","..122221...","...1221...."]
const SHIN := [".12221.","1233321","1234321",".13321.",".13321.",".13321.",".13321.",".13221.",".13221.","1233321","1233221",".12221."]
const WRAP := [".12221.","1223321","1234421",".12321.",".12321.",".12321.",".12321.",".12321.",".12321.","1233321","1234321",".12221."]
const HOOF := ["..12221...",".1233321..",".12333321.",".11222321.","..1776610.","..07776610","...0000000"]
const BRIDLE := ["..12221...",".1234421..",".12233221.",".11222221.","..1077760.","..00777660","...0000000"]
# Hand keyed swing phase after toe-off. x and y of toe relative to
# neutral, bend at the hock/knee, toe pitch. Front knees fold forward,
# hind hocks trail the stifle. The weight-bearing phase is linear.
const FORE_SWING := [
	Vector4(-13,0,0,0),Vector4(-15,4,3,0.36),Vector4(-12,9,7,0.72),
	Vector4(-6,12,10,0.86),Vector4(2,13,11,0.67),Vector4(11,10,9,0.33),
	Vector4(17,6,5,-0.06),Vector4(16,2,1,-0.10),Vector4(13,0,0,0)]
const HIND_SWING := [
	Vector4(-13,0,0,0),Vector4(-16,5,-1,0.55),Vector4(-12,10,-3,0.81),
	Vector4(-5,12,-4,0.72),Vector4(4,10,-5,0.53),Vector4(11,7,-5,0.4),
	Vector4(16,4,-4,0.24),Vector4(16,1.5,-1,0.08),Vector4(13,0,0,0)]

var grey := false
var art: Dictionary
var atlas_h: float
var cycle := 0.0
var run := 0.0
var effort := 0.0
var gallop := 0.0
var breath := 0.0
var rise := 0.0
var lean := 0.0
var stride_length := 46.0
var _pieces := {}
var _ink := []
var _saddle := Vector2.ZERO
var _body := Transform2D.IDENTITY
var _speed := 0.0
var waiting := false

func _trace(source: Image, outline: Array) -> ImageTexture:
	var poly := PackedVector2Array()
	for pt in outline:
		poly.append(Vector2(pt[0],pt[1]))
	var img := Image.create_empty(source.get_width(),source.get_height(),false,Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			if Geometry2D.is_point_in_polygon(Vector2(x+0.5,y+0.5),poly):
				img.set_pixel(x,y,source.get_pixel(x,y))
	return ImageTexture.create_from_image(img)


func _paint(rows: Array, leather := false) -> ImageTexture:
	var img := Image.create_empty(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	var colors: Array = _ink.duplicate()
	if leather:
		colors[1] = Color("301a22")
		colors[2] = Color("542c20")
		colors[3] = Color("844429")
		colors[4] = Color("b16a3b")
	for y in rows.size():
		for x in rows[y].length():
			var c: String = rows[y][x]
			if c != ".":
				img.set_pixel(x,y,colors[int(c)])
	return ImageTexture.create_from_image(img)


func fit(source: Image, silver: bool) -> void:
	grey = silver
	art = MISTRAL if grey else HAZEL
	atlas_h = source.get_height()
	_saddle = Vector2(art.axis,art.saddle)
	for c in art.ink:
		_ink.append(Color(c))
	for part in ["body","head","tail"]:
		_pieces[part] = _trace(source,art[part])
	_pieces.hip = _paint(SOCK if grey else HAUNCH)
	_pieces.chest = _paint(SOCK if grey else SHOULDER)
	_pieces.fore = _paint(FORE)
	_pieces.hind = _paint(GASKIN)
	_pieces.shin = _paint(WRAP if grey else SHIN,grey)
	_pieces.hoof = _paint(BRIDLE if grey else HOOF,grey)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pose()


# Stride is measured in world pixels. A planted hoof moves one pixel
# backwards for each pixel gained. Stops settle the last raised foot.
func advance(delta: float, travel: float, left: bool, charging: bool) -> void:
	breath += delta
	scale.x = -1.0 if left else 1.0
	_speed = lerpf(_speed, travel/maxf(0.001,delta), 1.0-exp(-delta*18.0))
	effort = move_toward(effort, 1.0 if travel > 0.02 else 0.0, delta*7.0)
	run = smoothstep(75.0,165.0,_speed)
	gallop = smoothstep(170.0,235.0,_speed)
	stride_length = 46.0 + run*21.0 + gallop*25.0
	if charging or _speed > 295.0:
		stride_length += clampf((_speed-270.0)*0.25,0.0,22.0)
	cycle = fposmod(cycle + travel / stride_length,1.0)
	_pose()


func _pose() -> void:
	# The pelvis rolls under a nearly level saddle. The loose head
	# and tail respond out of phase with the barrel.
	var t := cycle * TAU
	var trot := -cos(t*2.0+0.6)
	var bound := -cos(t-2.1)
	var pitch := lerpf(sin(t)*0.016, sin(t-0.9)*0.068, gallop)
	lean = pitch * effort
	rise = effort * lerpf(trot * (0.42 + run*0.46),bound*1.45,gallop)
	var seat := Vector2(0, art.saddle - atlas_h - roundf(rise))
	_body = Transform2D(lean,seat).translated_local(-_saddle)
	queue_redraw()


func _shaft(tex: Texture2D, a: Vector2, b: Vector2, col: Color) -> void:
	var span := b - a
	draw_set_transform(a, span.angle()-PI/2,Vector2(1,(span.length()+4)/tex.get_height()))
	draw_texture(tex,Vector2(-floorf(tex.get_width()*0.5),-2.0 * tex.get_height() / (span.length()+4)),col)


func _leg(i: int) -> void:
	var front := i % 2 == 1
	var far := i < 2
	var col := Color(0.59,0.57,0.65) if far else Color.WHITE
	var pivot: Vector2 = art.fore if front else art.hind
	var socket := _body * pivot
	var home := pivot.x - _saddle.x + (1.0 if front else -1.0)
	var spread := (3.0 if front else 4.0) * (1.0 if far else -1.0)
	# Order: off hind, off fore, near hind, near fore. Four separate
	# contacts at a walk, diagonal pairs in trot, trailing and leading
	# hind feet then the fore pair on the gallop.
	var beat := lerpf([0.0,0.25,0.50,0.75][i],[0.0,0.50,0.50,1.0][i],run)
	beat = lerpf(beat,[0.0,0.44,0.17,0.65][i],gallop)
	var p := fposmod(cycle - beat,1.0)
	var stance := 26.0 / stride_length
	var key := Vector4(13.0 - p*stride_length,0,0,0)
	if p > stance:
		var u := (p - stance) * 8.0 / (1.0 - stance)
		var n := mini(floori(u),7)
		var table: Array = FORE_SWING if front else HIND_SWING
		key = table[n].lerp(table[n+1],u-n)
	var power := lerpf(0.48,1.0,run)
	var toe := Vector2(home + lerpf(spread,key.x,effort),(-2.0 if far else 0.0) - key.y * power * effort).round()
	var fold := key.z * effort * power
	var tilt := key.w * effort * power
	var fetlock := toe + Vector2(-1.0,-5.0).rotated(tilt)
	var knee: Vector2
	if front:
		knee = socket.lerp(fetlock,0.60) + Vector2(0.7 + fold,-absf(fold)*0.34)
		_shaft(_pieces.fore,socket,knee.round(),col)
	else:
		var stifle := socket + Vector2(5.5 + (toe.x-home)*0.28,9.0 - key.y * effort*0.35)
		knee = stifle.lerp(fetlock,0.49) + Vector2(-5.0 + fold,-absf(fold)*0.55)
		_shaft(_pieces.hind,socket,stifle.round(),col)
		_shaft(_pieces.hind,stifle.round(),knee.round(),col)
	_shaft(_pieces.shin,knee.round(),fetlock.round(),col)
	draw_set_transform(toe,tilt,Vector2.ONE)
	draw_texture(_pieces.hoof,Vector2(-5,-7),col)
	if not far:
		var patch: Texture2D = _pieces.chest if front else _pieces.hip
		draw_set_transform(socket.round(),lean+(toe.x-home)*0.013,Vector2.ONE)
		draw_texture(patch,Vector2(-floorf(patch.get_width()*0.5),-5),col)


func _draw() -> void:
	if _pieces.is_empty():
		return
	if waiting:
		draw_set_transform(Vector2.ZERO,0.0,Vector2(1.0,0.19))
		draw_circle(Vector2.ZERO,32.0,Color(0,0,0,0.32))
	var t := cycle*TAU
	var dock: Vector2 = art.dock
	var flick: float = 0.08 * sin(breath*2.0) + 0.13 * pow(maxf(0,sin(breath*2.8)),8)
	var stream := 0.04 + flick + effort*(0.14 + run*0.47 + sin(t-0.6)*0.11)
	draw_set_transform((_body*dock).round(),stream,Vector2.ONE)
	draw_texture(_pieces.tail,-dock)
	_leg(0)
	_leg(1)
	draw_set_transform_matrix(_body)
	draw_texture(_pieces.body,Vector2.ZERO)
	_leg(2)
	_leg(3)
	var neck: Vector2 = art.neck
	var nod := 0.038 * sin(breath*1.55) * (1.0-effort) + effort*(0.05*sin(t+0.6) + gallop*0.15)
	draw_set_transform((_body*neck).round(),lean+nod,Vector2.ONE)
	draw_texture(_pieces.head,-neck)
