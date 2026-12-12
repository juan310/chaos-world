extends Control
## Bellwater composition and working navigator. One square is one street tile.
const QUAYS := [
	[13,6,82,24],[10,11,85,21],[4,31,29,48],[36,31,59,48],[66,31,91,48],
	[8,55,87,68],[12,69,29,70],[66,69,83,70]]
const BRIDGES := [
	[16,25,19,30],[46,25,49,30],[76,25,79,30],
	[30,40,35,43],[60,40,65,43],
	[16,49,19,54],[46,49,49,54],[76,49,79,54],[45,69,50,76]]
const BEDS := [[30,34,35,39],[60,34,65,39],[40,49,45,54]]
const COGS := [Vector2(33,37),Vector2(63,37),Vector2(43,52)]
const RUN := [Vector2(48,42),Vector2(18,42),Vector2(18,22),Vector2(48,22),Vector2(78,22),Vector2(78,42),Vector2(48,42)]
const INK:=Color("112237")
const SEA:=Color("135368")
const FOAM:=Color("61ecdb")
const GOLD:=Color("ffc879")
var focus:=Vector2(48,71)
var target:=Vector2(51,68)
var low:=true
var large:=true
var complete:=false
var found:=0
var race:=-1
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func _tile(x:float,y:float)->Vector2:
	return Vector2(x,y)*7
func _text(x:float,y:float,t:String,font:int,col:Color):
	var f:=ThemeDB.fallback_font
	var w:=f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x
	var a:=_tile(x,y)-Vector2(w*.5,0)
	draw_string(f,a+Vector2(1,2),t,HORIZONTAL_ALIGNMENT_LEFT,-1,font,INK)
	draw_string(f,a,t,HORIZONTAL_ALIGNMENT_LEFT,-1,font,col)
func _draw():
	var frame:=Rect2(-6,-6,684,572)
	draw_rect(frame,INK)
	draw_rect(frame,GOLD,false,2)
	for r in QUAYS:
		var box:=Rect2(_tile(r[0],r[1]),_tile(r[2]-r[0]+1,r[3]-r[1]+1))
		draw_rect(box.grow(5),SEA)
		draw_rect(box.grow(2),Color("78a8a1"))
		draw_rect(box,Color("496672"))
	for r in BRIDGES+BEDS:
		var bed:bool=r in BEDS
		var box:=Rect2(_tile(r[0],r[1]),_tile(r[2]-r[0]+1,r[3]-r[1]+1))
		draw_rect(box, (Color("937058") if low else SEA) if bed else Color("c79361"))
	for p in [[20,17],[28,17],[40,18],[56,18],[68,17],[76,17],[12,39],[23,39],[42,39],[54,39],[73,39],[84,39],[16,64],[24,64],[35,64],[61,64],[72,64],[80,64]]:
		var h:=_tile(p[0],p[1])
		draw_rect(Rect2(h-Vector2(18,21),Vector2(36,25)),Color("284253"))
		draw_colored_polygon(PackedVector2Array([h-Vector2(21,18),h-Vector2(0,34),h+Vector2(21,-18)]),Color("c27255"))
	var clock:=_tile(48,14)
	draw_circle(clock,30,INK)
	draw_arc(clock,27,0,TAU,32,GOLD,4)
	draw_line(clock-Vector2(0,20),clock,GOLD,3)
	draw_line(clock,clock+Vector2(16,-6),FOAM,3)
	if race>=0:
		for i in range(1,RUN.size()):
			draw_line(RUN[i-1]*7,RUN[i]*7,GOLD,3)
	if not complete:
		for i in 3:
			if not (found & (1<<i)): draw_circle(COGS[i]*7,10,GOLD)
	if large:
		for p in [[48,4,"B E L L W A T E R"],[48,23,"Tide Clock"],[17,46,"West Kilns"],[48,46,"Relay Court"],[79,46,"East Gardens"],[24,67,"Net Market"],[71,67,"Drift Inn"],[60,74,"Ferry"]]:
			_text(p[0],p[1],p[2],18,Color("fff4cf"))
		_text(48,79,"LOW TIDE    /    Walk the sandbars" if low else "HIGH TIDE    /    Use the bridges",15,FOAM)
	if target!=Vector2.ZERO:
		draw_arc(target*7,15,0,TAU,24,GOLD,5)
	draw_circle(focus*7,12,INK)
	draw_circle(focus*7,8,FOAM)
