extends Sprite2D
## Shared native pixel tools for the articulated stable sprites.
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


func _shaft(tex: Texture2D, a: Vector2, b: Vector2, col: Color) -> void:
	var span := b - a
	draw_set_transform(a, span.angle()-PI/2,Vector2(1,(span.length()+4)/tex.get_height()))
	draw_texture(tex,Vector2(-floorf(tex.get_width()*0.5),-2.0 * tex.get_height() / (span.length()+4)),col)
