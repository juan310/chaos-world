extends Node2D
## One contact, one damage roll. A weapon leads the visual when two elements mix.
const WEAPONS := {"Dawnspire":"dawn","Skybreaker":"tempest","Knellstar":"eclipse","Ashbringer":"fire","Gloamcleaver":"eclipse"}
const TONE := {"dawn":Color("ffd559"),"tempest":Color("38edff"),"eclipse":Color("c77aff"),"fire":Color("ff6826")}
const LABEL := {"dawn":"Light","tempest":"Lightning","eclipse":"Void","fire":"Fire"}
const TRAIT := {"dawn":"against undead","tempest":"on critical hits","eclipse":"below 35% target health","fire":"on heavy strikes"}
const DEAD := ["skel","ghoul","banshee","shade","vampire","lich","zombie"]
static func base_name(title: String) -> String:
	# Tempering appends " +N" to the display name.
	return title.get_slice(" +",0)

static func element_of(title: String) -> String:
	return WEAPONS.get(base_name(title),"")

static func bonus(element: String, suit: String, armed: bool, crit: bool, id: String, foe) -> float:
	var base := (0.1 if armed else 0.0)+(0.1 if suit in ["dawn","tempest","eclipse"] else 0.0)
	# Only the leading element can trigger its conditional bonus.
	match element:
		"dawn":
			if foe.get("kind") in DEAD: base+=0.15
		"tempest":
			if crit: base+=0.15
		"eclipse":
			if foe.get("hp_max")!=null and foe.get("hp")!=null and foe.hp<foe.hp_max*0.35: base+=0.15
		"fire":
			if id in ["h1","h2"]: base+=0.15
	return base

# Ember tongues, tips first. Textures are shared by all active death bursts.
const FLAMES := [
	[".....r.....",".....rr....",".....ro....","....roo....","....ror....",
	"...roo...r.","..royo...r.",".rroyyo.rr.",".rooyyo.or.","..ooyyooo..",
	"..royyyyo..",".royywyyo..",".roywwyyor.","rooywwwwyo.","royywwwyyo.",
	".oywwwwwyo.",".roywwyyo..","..rooyoo..."],
	[".......r...","......r....",".....rr....",".....or....","....roo....",
	"..r.roor...","..r.ryor...","..or.oyor..","..ooryyor.r","..royyyyo.r",
	".royywyyroo",".oyyywwyyor","roywwwyyyyo","royywwwwyo.",".oywwwwwyo.",
	".royywwyoo.","..royyyyo..","...roooo..."],
	["...r.......","...or......","....r....r.","....ro.....",".....or....",
	"....roo....",".r..roor...","..o.royo...","..oroyyo.r.",".rooyyyoro.",
	".royywyyo..",".oywwwwyyo.","royywwwyyo.","roywwwwwyor","royywwwwyo.",
	".roywwwyyo.","..oyyyyoo..","...roooo..."]
]
static var embers := []
static func flame(index: int) -> Texture2D:
	if embers.is_empty():
		var palette:={"r":Color("e43423"),"o":Color("ff7b19"),"y":Color("ffce38"),"w":Color("fffac2")}
		for rows in FLAMES:
			var img:=Image.create_empty(11,18,false,Image.FORMAT_RGBA8)
			for y in 18:
				for x in 11:
					var key: String=rows[y][x]
					if key!=".": img.set_pixel(x,y,palette[key])
			embers.append(ImageTexture.create_from_image(img))
	return embers[index]

var school: String
var fatal := false
var elapsed := 0.0
var ink: Color

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(dt: float) -> void:
	elapsed+=dt/(0.68 if fatal else 0.18)
	if elapsed>=1.0: queue_free()
	else: queue_redraw()

func _ray(a: Vector2,b: Vector2,w: float) -> void:
	draw_line(a,b,Color(ink,0.19),w+5)
	draw_line(a,b,ink,w+1)
	draw_line(a,b,ink.lightened(0.8),maxf(w*0.46,1.0))

func _star(at: Vector2,r: float) -> void:
	for u in [Vector2.RIGHT,Vector2.DOWN]:
		var end: Vector2=u*r
		_ray(at-end,at+end,1.0)

func _draw() -> void:
	var t:=clampf(elapsed,0,1)
	ink=TONE[school]
	var pulse:=sin(PI*sqrt(t))
	if t<0.001 or t>0.997: return
	modulate.a=minf(1.0,(1.0-t)*2.6)
	if not fatal:
		_star(Vector2.ZERO,3+7*pulse)
		return
	var open:=1.0-pow(1.0-t,4.0)
	match school:
		"dawn":
			# A sun rises between two fans of three separate gold feathers.
			var center:=Vector2(0,-24*t)
			for side in [-1,1]:
				for i in 3:
					var a:=center+Vector2(side*5,i*4)
					var b:=center+Vector2(side*(38-i*7)*open,(-22+i*13)*pulse)
					var root:=a+Vector2(0,5)
					if absf(b.x-a.x)>0.1: draw_colored_polygon(PackedVector2Array([a,b,root]),Color(ink,0.58))
					_ray(a,b,1.4)
			draw_arc(center,12*open,0,TAU,32,ink,1.7)
			_ray(center+Vector2.UP*44*pulse,center+Vector2.DOWN*32*pulse,2.4)
			_star(center,9*pulse)
		"tempest":
			# The fork changes on the second discharge.
			var mirror:=1 if t<0.28 else -1
			for path in [[Vector2(-14,-96),Vector2(9,-62),Vector2(-5,-58),Vector2(12,-35),Vector2(-4,-29),Vector2(5,-17),Vector2(0,5)],
					[Vector2(12,-35),Vector2(33,-26),Vector2(22,-19),Vector2(42,3)],
					[Vector2(-5,-58),Vector2(-26,-38),Vector2(-19,-30),Vector2(-36,-8)]]:
				var prev: Vector2=path[0]*Vector2(mirror,1)
				for j in range(1,path.size()):
					var b: Vector2=path[j]*Vector2(mirror,1)
					if t<0.52: _ray(prev,b,3.2 if path.size()>4 else 1.1)
					prev=b
			_star(Vector2.ZERO,18*pulse)
		"eclipse":
			# Orbiting crescents fold into a dark core and vanish.
			var radius:=maxf(0.4,21*pulse)
			for j in 5:
				draw_circle(Vector2.ZERO,radius*(1.48-0.10*j),Color(ink,0.10))
			draw_circle(Vector2.ZERO,radius,Color("15082d"))
			for j in 4:
				draw_arc(Vector2.ZERO,radius*(0.9-j*0.2),j+8*t,j+8*t+PI,22,Color(ink,0.44-0.08*j),1.8)
			for i in 3:
				var a:=TAU*(i/3.0+t)
				draw_arc(Vector2.ZERO,40*pulse,a,a+1.45,20,ink,2)
				draw_arc(Vector2.ZERO,radius,a,a+2.04,20,ink.lightened(0.52),1.6)
				_star(Vector2.from_angle(a)*40*pulse,4)
			_ray(Vector2.UP*38*pulse,Vector2.DOWN*38*pulse,1.3)
		"fire":
			for i in [-2,-1,2,1,0]:
				var base:=Vector2(i*12*open,19-36*t+abs(i)*2)
				var size:=Vector2(26*pulse,(74-abs(i)*17)*pulse)
				draw_texture_rect(flame(posmod(int(t*10)+i,3)),Rect2((base-size*Vector2(0.5,1)).round(),size.ceil()),false)
	for i in 12:
		var v:=Vector2.from_angle(i*2.4)
		var pos:=v*(20+i*2)*(1.0-open if school=="eclipse" else open)-Vector2(0,t*20)
		draw_rect(Rect2(pos.round(),Vector2(2,3)),ink.lightened(0.4))
