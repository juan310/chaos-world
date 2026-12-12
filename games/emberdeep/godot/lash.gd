extends RefCounted
# Wrapped handle, coiled lash in the bag, free lash in combat.
const GRIP=["...........g...","..g......gswg..",".gxrrhrhrhgggx.",".wghrhrhrgxgoeg",".gxxxxxxxggggx.","..g......gswg..","...........g..."]
const BRAID=["................gghhhgg....",".........gggghhh......ggh..","..ghhhggg......hhgg......h.",".h....hg......g....hg.....h","g....h..hg...h.......h....g","h...h.....h.h.......g.....g","g...h.....hh.......h.....h.",".h..ghgggh.h.....gg.....g..","..hg..hg....ghhhh.......g..","....hggghh............gh...","..........gghhhhhhgggh....."]
# Authored successive positions in the plane of the blow relative to the hand.
# Rest, wind-up, traveling loop, contact, overshoot, return.
const KEYS=[
	[10,1,16,11,13,20,4,23,-4,16,-3,7,4,6,10,15],
	[3,-10,-12,-19,-35,-24,-53,-21,-61,-13,-53,-6,-38,-5,-29,-10],
	[11,-6,28,-19,46,-22,54,-16,48,-7,37,-4,17,-8,-5,-13],
	[12,0,25,1,39,2,54,0,69,-2,84,-1,99,1,112,0],
	[10,5,23,12,38,15,53,13,66,9,79,8,91,10,101,16],
	[9,5,18,18,26,29,41,32,54,24,57,12,49,7,37,11]]
static func icon(tone:Color,bag:bool)->Texture2D:
	var img:=Image.create(62,17,false,Image.FORMAT_RGBA8)
	var colors={"g":Color("d98539"),"r":Color("803333"),"x":Color("240d17"),"h":Color("ffcf79"),"w":Color.WHITE,"o":tone,"e":Color("fff2d7"),"s":Color("faedba")}
	for layer in ([0,1] if bag else [0]):
		var rows:Array=GRIP if layer==0 else BRAID
		var start:=Vector2i(10 if bag else 0,5) if layer==0 else Vector2i(24,3)
		for pass_n in 2:
			for y in rows.size():
				for x in rows[y].length():
					var code:String=rows[y][x]
					if not colors.has(code): continue
					var q:=start+Vector2i(x,y)
					if pass_n==0: img.fill_rect(Rect2i(q-Vector2i.ONE,Vector2i(3,3)),colors.x)
					else: img.set_pixelv(q,colors[code])
	return ImageTexture.create_from_image(img)

static func draw(b,step:float,sweep:float,aim:Vector2,reach:float):
	var i:=mini(5,int(step))
	var j:=(i+1)%6
	var p:=PackedVector2Array([Vector2(7,0)])
	var local:=aim.rotated(-b.rotation)
	var target:Vector2=aim*reach+Vector2(0,-24)-b.position
	var live:=smoothstep(2.,3.,step)*(1.-smoothstep(3.26,4.2,step))
	for k in range(0,16,2):
		var a:=Vector2(KEYS[i][k],KEYS[i][k+1])
		var z:=Vector2(KEYS[j][k],KEYS[j][k+1])
		var v:=a.lerp(z,step-i)
		v.y*=sweep
		v=v.rotated(local.angle()*smoothstep(0,1,step)*smoothstep(6,5,step))
		var u:=float(k+2)/16.
		# As the wrist rolls, constrain the tip to the impact plane. Let
		# the middle of the chain ripple behind it before it recoils.
		var snap:=target.rotated(-b.rotation)*u+local.orthogonal()*sin(u*TAU-step*4.)*sweep*3.2
		v=v.lerp(snap,live)
		p.append(v)
	b.draw_polyline(p,Color("301425"),3.6)
	b.draw_polyline(p,Color("e18339"),2.)
	for k in range(1,p.size()):
		b.draw_line(p[k-1],p[k-1].lerp(p[k],.6),Color("ffe1a2"),1.)
	if live>.1:
		b.draw_polyline(p,Color(1,.9,.45,live),1.6)
		for k in 6:
			var axis:=Vector2.from_angle(k*TAU/6+.3)
			b.draw_line(p[-1]+axis*3,p[-1]+axis*live*(12 if k%2 else 7),Color(1,.95,.7,live),1.6)
	b.draw_circle(p[-1],2.4,Color("ffc065"))
	b.draw_circle(p[-1],1.3,Color.WHITE)
