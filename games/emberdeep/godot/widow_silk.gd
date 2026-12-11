extends Node2D
## Silk painted into the masonry, with separate warning and active frames.
var queen
const AQUA := Color("73ffe7")
const SILVER := Color("daeaff")
const LIME := Color("c2fc62")
const HOT := Color("ff8053")
const INK := Color("171528")

func _lace(a: Vector2,b: Vector2,slack: float,c: Color,width: float) -> void:
	var last := a
	for i in range(1,10):
		var t := i/9.0
		var p := a.lerp(b,t)+Vector2(0,sin(t*PI)*slack)
		draw_line(last,p,c,width)
		last = p

func _net(center: Vector2,reach: float,c: Color) -> void:
	var ring := PackedVector2Array()
	for i in 11:
		var ray := Vector2.from_angle(TAU*i/11)*Vector2(1,0.82)*reach
		draw_line(center,center+ray,c,1)
		ring.append(ray)
	for i in 11:
		for s in [0.27,0.57,0.87]:
			var a: Vector2 = ring[i]*s
			var b: Vector2 = ring[(i+1)%11]*s
			draw_polyline(PackedVector2Array([center+a,center+(a+b)*0.41,center+b]),c,1)

func _pearl(p: Vector2,live: bool,u: float) -> void:
	var c := AQUA if live else Color("71809d")
	draw_circle(p,25,Color("141425"))
	for k in 9:
		var d := Vector2.from_angle(-PI*0.9+k*PI*0.1)
		draw_line(p+Vector2(0,12),p+d*21,c.darkened(0.48),6)
		draw_line(p+Vector2(0,12),p+d*21,c,1.4)
	draw_arc(p,25,-PI/2,-PI/2+TAU*u,38,c,2)
	if live:
		draw_circle(p,30+sin(queen._watch*5)*4,Color(0.23,0.97,1,0.16))
		p.y -= 6+sin(queen._watch*5)*2
		draw_circle(p,11,INK)
		draw_circle(p,9,Color("24c9dc"))
		draw_circle(p-Vector2(1,1),7,AQUA)
		draw_circle(p-Vector2(3,3),4,Color.WHITE)

func _draw():
	if not is_instance_valid(queen) or queen.dead: return
	var q = queen
	var at: Vector2 = q.global_position
	var h: Rect2 = q.hall
	var t: float = q._watch
	var middle := h.get_center()-at
	# Web curtains and the mother-of-pearl clasps along the cave wall.
	for a in q.anchors:
		var center: Vector2 = a-at-Vector2(0,47)
		_net(center,78,Color(0.75,0.93,1,0.38))
		for i in range(-2,3):
			_lace(center,center+Vector2(i*53,-64),18,Color(0.84,0.91,1,0.48),1.2)
		draw_circle(center,6,AQUA)
	_lace(q.anchors[0]-at-Vector2(0,47),q.anchors[1]-at-Vector2(0,47),32,Color(0.78,0.9,1,0.6),2)
	for side in [-1,1]:
		_net(middle+Vector2(side*(h.size.x/2-22),-78),65,Color(0.78,0.9,1,0.24))
	for i in 2:
		_pearl(q.pearls[i]-at,q.mode=="perch" and q._cool[i]<=0,1-q._cool[i]/5)
	if q.high():
		# Keep anchors fixed to stone as she strafes. Snap outside strands first.
		var wall: Vector2 = q.anchors[q.phase-2]-at
		var torn: int = q.tethers-q.grip
		for i in range(ceili(torn*0.5),q.tethers-floori(torn*0.5)):
			var end := Vector2(wall.x+44*(i-0.5*(q.tethers-1)),h.position.y-at.y-71)
			_lace(Vector2(0,-37),end,4,INK,6)
			_lace(Vector2(0,-37),end,4,AQUA,3)
			draw_circle(end,7,INK)
			draw_circle(end,5,AQUA)
			draw_circle(end,2,Color.WHITE)
	if q.mode in ["coil","pounce","drop"]:
		var p: Vector2 = q.target-at
		var c := AQUA if q.mode=="drop" else HOT
		var size := 115 if q.mode=="drop" else 68
		draw_circle(p,size,Color(c,0.18))
		draw_arc(p,size,0,TAU,48,c,2)
		if q.mode=="coil":
			draw_arc(p,size*(1-q.elapsed/q.span),0,TAU,40,c,2)
			for side in [-1,1]:
				var d: Vector2 = p.normalized().orthogonal()*side*14
				draw_line(d,p+d,c,2)
	if q.mode=="dazed":
		for i in 4:
			var a := i*PI/2+t*4
			var p := Vector2(30*cos(a),-77+9*sin(a))
			draw_line(p-Vector2(0,6),p+Vector2(0,6),AQUA,2)
			draw_line(p-Vector2(4,0),p+Vector2(4,0),Color.WHITE,2)
	for f in q.stains:
		var p: Vector2 = f[0]-at
		var r := minf(1,f[1]*2.5)
		draw_circle(p,42*r,Color("40521a"))
		for k in 13:
			var d := Vector2.from_angle(k*TAU/13)
			var b := p+d*(27*r)
			draw_circle(b,(14+sin(k*17+t*6)*3)*r,Color("85c532"))
			draw_circle(b,(11+sin(k*17+t*6)*3)*r,Color("5c8b2c"))
			var bubble := p+d*(23*sin(k*7))
			draw_arc(bubble,2+fposmod(k+t*7,5),1,5,10,LIME,1.4)
	for web in q.snares:
		var a: Vector2 = web[0]-at
		var b: Vector2 = web[1]-at
		if web[2]<0:
			draw_dashed_line(a,b,SILVER,2,6)
			draw_circle(a,6,SILVER)
			draw_circle(b,6,SILVER)
		else:
			var n := a.direction_to(b).orthogonal()*9
			for i in range(-1,2):
				_lace(a+n*i,b+n*i,3,SILVER,1.4)
			for i in 16:
				draw_line(a.lerp(b,i/16.0)-n,a.lerp(b,(i+1)/16.0)+n,SILVER,1)
			_net(a,23,SILVER)
			_net(b,23,SILVER)
	for egg in q.eggs:
		var p: Vector2 = egg[0]-at
		_net(p,36,Color(0.8,0.9,1,0.6))
		for i in 5:
			var b := p+Vector2.from_angle(i*TAU/5)*(10+sin(t*17+i)*2)
			draw_circle(b,9,INK)
			draw_circle(b,8,Color("92a4bf"))
			draw_circle(b-Vector2(1,2),6,SILVER)
			draw_circle(b,3,Color("c66d44"))
	for g in q.spit:
		var p: Vector2 = g[1]-at
		draw_circle(p,42,Color(0.78,1,0.13,0.22))
		draw_arc(p,42,0,TAU,32,LIME,2)
		draw_arc(p,42*(1-g[2]/1.03),0,TAU,32,LIME,1.5)
		for i in range(6,-1,-1):
			var u := clampf(g[2]/1.03-i*0.022,0,1)
			var b: Vector2 = (g[0]-at).lerp(p,u)-Vector2(0,sin(u*PI)*72)
			draw_circle(b,10-i,Color("3f7723"))
			draw_circle(b,8-i,LIME)
			if i==0: draw_circle(b-Vector2(2,3),3,Color.WHITE)
