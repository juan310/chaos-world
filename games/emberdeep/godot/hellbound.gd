extends Node2D
# Crown, wing and cheek sprites for the three infernal mutations.
# Half patterns from the left edge to the nose, idle / spread / snap.
const MASKS=[
	[".s....... .hs...... .thw...ss ..thh.shh ...tshhht ..s.ttshm ...hhxxxt ...stxeoe ....txxxh ....h.xtx",
	"s.......e sh......s thw...ssh .ths.shht .tthhhest .strtshhm ..shxxxxh ..httxeoe ...txxxxt ...s.h.tx",
	"...s..... ...hs.... ...thws.s .s..thshh ..h..thmt ...hthxxt ....txeoe ....txxxt .....s..h"],
	[".......s. ...h..hs. ..hs.hssh ..hhhthhm ...tthxte .shmxxsho ..thsxxxt ...tmeoeh ...shxxxh ..sh..hhx .h.....th",
	"s.....s.. .s.h.hs.h .hhshshsh ..hhthhmt .hsttxxee shmmxxsho .ttshxxxt ..htmeoeh .hsxxtxxh sh..h.hhx .......sh",
	"......ss. ....hshsh ...hhhthm ....tthxe ...shxxso ....tsxxh ....txeoe ..shhxxxt .hhx..hhh .....s.th"],
	[".....s... s....h..h .hh.shh.h ..hs.htsh .httshhth s..ttxhme .shxtxxxt ...txxeoe ..shxxtxh .hx..h..t",
	"s..s..s.. .h.h..h.h hshh.shsh .hthshhth .stthhxem .htxxxshe shtxeeeoh .txhxxtht sh..h.xtx h...s..th",
	".......s. ...h..hh. .h..hshth ..hsthheh ...hhxxxt .s..txeoe ..hxxxtht ...sh..xh .hh...h.t"]
]
const HUES=["ff5930","32eaba","d08cff"]
const NAMES=["Kiln Fiend","Brine Revenant","Veil Stalker"]
const HUNTS=["Ironsnout the Ravager","Lume the Drowned","Ravel of the Rift"]
const HOST=["charger","caller","shade"]
var family:int
var named:bool
var mask:Array=[]
var last:=-1

static func mark(e,k:int,rare:bool):
	var n:=new()
	n.family=k
	n.named=rare
	e.display_name=HUNTS[k] if rare else NAMES[k]
	e.K=e.K.duplicate()
	e.K.speed*=1.12 if rare else 1.05
	e.hp_max=ceilf(e.hp_max*(6.0 if rare else 1.55))
	e.hp=e.hp_max
	e.dmg*=1.85 if rare else 1.21
	if rare:
		e.elite=true
		e.set_meta("infernal_hunt",k)
		e.add_affix(["Swift","Summoner","Vampiric"][k])
	e.add_child(n)

func _ready():
	var glow:=Color(HUES[family])
	var ink={"h":glow,"s":Color("fff1bf"),"t":glow.darkened(.57),"x":Color("120b21"),"e":Color.WHITE,"o":glow,"m":glow.darkened(.32),"r":Color("f9b543")}
	for pose in MASKS[family]:
		var rows=pose.split(" ")
		var img:=Image.create(18,rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var c:String=rows[y][x]
				if ink.has(c):
					img.set_pixel(x,y,ink[c])
					img.set_pixel(17-x,y,ink[c])
		mask.append(ImageTexture.create_from_image(img))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(_dt):
	var e=get_parent()
	visible=not e.dead and e._spr.visible
	if not visible: return
	var size:Vector2=e._spr.texture.get_size()*e._spr.scale.abs()
	position=(e._spr.position+Vector2(size.x*.5,size.y*.16)).round()
	scale=Vector2.ONE*clampf(size.y/32.,.82,1.8)
	var frame:=1 if e.state=="tell" else (2 if e.state=="attack" else 0)
	if frame!=last:
		last=frame
		queue_redraw()

func _draw():
	if last<0: return
	var c:=Color(HUES[family])
	if named:
		draw_arc(Vector2(0,2),15.,-2.98,-.16,26,Color("ffda85"),1.4)
		for x in [-9,0,9]:
			draw_rect(Rect2(x-1,-18+abs(x)*.4,2,4),Color("fff6b2"))
	draw_texture(mask[last],Vector2(-9,-8))
	if last==1: draw_line(Vector2(-8,0),Vector2(8,0),Color(c,.7),1.5)
