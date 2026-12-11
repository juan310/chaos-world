extends Node2D
## One contact, one damage roll. A weapon leads the visual when two elements mix.
const WEAPONS := {"Dawnspire":"dawn","Skybreaker":"tempest","Knellstar":"eclipse","Ashbringer":"fire","Gloamcleaver":"eclipse"}
const TONE := {"dawn":Color("ffd559"),"tempest":Color("38edff"),"eclipse":Color("c77aff"),"fire":Color("ff6826")}
const LABEL := {"dawn":"Light","tempest":"Lightning","eclipse":"Void","fire":"Fire"}
const TRAIT := {"dawn":"against undead","tempest":"on critical hits","eclipse":"below 35% target health","fire":"on heavy strikes"}
const DEAD := ["skel","ghoul","banshee","shade","vampire","lich","zombie"]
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

var school: String
var fatal := false
var elapsed := 0.0
var ink: Color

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
					draw_colored_polygon(PackedVector2Array([a,b,root]),Color(ink,0.58))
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
			draw_circle(Vector2.ZERO,radius,Color("1d0934"))
			for i in 3:
				var a:=TAU*(i/3.0+t)
				draw_arc(Vector2.ZERO,40*pulse,a,a+1.45,20,ink,2)
				draw_arc(Vector2.ZERO,radius,a,a+2.04,20,ink.lightened(0.52),1.6)
				_star(Vector2.from_angle(a)*40*pulse,4)
			_ray(Vector2.UP*38*pulse,Vector2.DOWN*38*pulse,1.3)
		"fire":
			for i in [-2,-1,2,1,0]:
				var a:=Vector2(i*10*open,16-14*t)
				var height: float=(68-abs(i)*15)*pulse
				var tip:=a+Vector2(i*5+sin(10*t+i)*6,-height)
				for k in 3:
					var w: float=(13-4*k)*pulse
					var v:=a.lerp(tip,1.0-0.25*k)
					var verts:=PackedVector2Array([a+Vector2(0,w),a+Vector2(-w,0),v,a+Vector2(w,-w)])
					draw_colored_polygon(verts,[Color("ef3b22"),Color("ff9624"),Color("fff5a4")][k])
	for i in 12:
		var v:=Vector2.from_angle(i*2.4)
		var pos:=v*(20+i*2)*(1.0-open if school=="eclipse" else open)-Vector2(0,t*20)
		draw_rect(Rect2(pos.round(),Vector2(2,3)),ink.lightened(0.4))
