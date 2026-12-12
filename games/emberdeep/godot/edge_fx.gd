extends Node2D
## Contact drawings on a 17px grid. Local X follows the impact normal.
## Centre is transparent after the flash so the target stays readable.
const FRAMES:=[
	["        o","        o","    a   g","     g  w","      wgw","       www","       www","   oggwwwwgo"," ogwwwwwwwwwwwgo","      gwww","       wwg","      ga a","     o"],
	["         g","   a     w","    g    w   a","     w  gw  g","      w wg g","      gww w","     gwwwwwg","     gwwwwwwwwgg","agwwwwwgggwwwwwga","     gwg www","    gw g  ww","   go  g   wg","  a    g    g","       a     o","       g","       o"],
	["  g       w","   w     wg    g","    w    g    g","     g   a   g","      a     a"," o          g","          o   gwg","            gwwwa","gwwgo       aa","  o   a      g","     g        g","    w  a    a  g","   g   g     g","  o   g       a","      w","     g","     o"],
	["  o       g","   g           g","              a","         o","", " o","               g","                o","ggo","", "              a","","   a","  g","","     g"],
	["          o","               o","","","","","","                o","","","","","","  o","","","     o"]
]
const TIMES:=[.037,.086,.145,.205,.29]
var elapsed:=0.
var tint:=Color.WHITE
var force:=1.
var strong:=false

func setup(at:Vector2,dir:Vector2,col:Color,big:bool,slope:float):
	position=at.round()
	rotation=dir.angle()
	tint=col
	strong=big
	force=1.36 if big else .9
	scale=Vector2(force,force*slope)

func _process(dt:float):
	elapsed+=dt
	if elapsed>TIMES[-1]: queue_free()
	else: queue_redraw()

func _draw():
	var i:=0
	while i<4 and elapsed>TIMES[i]: i+=1
	var rows:Array=FRAMES[i]
	var colors:={"a":Color(tint,.29),"g":Color(tint,.89),"o":Color(tint,.55),"w":tint.lerp(Color.WHITE,.87)}
	for y in rows.size():
		var line:String=rows[y]
		for x in line.length():
			if line[x]!=" ": draw_rect(Rect2((x-8)*2,(y-8)*2,2,2),colors[line[x]])
	var t:=minf(1.,elapsed/.29)
	for j in (9 if strong else 5):
		var u:=Vector2.from_angle(float(j)*2.4+.27)
		var v:=u*(23.+float(j%4)*9.)
		v.x+=15.
		var tip:Vector2=(v*(1.-pow(1.-t,3.))+Vector2(0,t*t*13.)).round()
		var base:=tip-v.normalized()*(2.+(1.-t)*11.)
		var normal:=v.normalized().orthogonal()*(1.-t)*1.7
		if t<.95:
			draw_primitive(PackedVector2Array([tip,base+normal,base-normal]),PackedColorArray([Color(Color.WHITE,1.-t),Color(tint,.6*(1.-t)),Color(tint,.0)]),PackedVector2Array())
