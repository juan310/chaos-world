extends RefCounted
# A floating stage for the dawn scenes. Coordinates are metres. The camera faces -Z.
const Plates=preload("res://dawn_plates.gd")
const SUN:=Color("ffc454")
const PEARL:=Color("ffeab9")
const MID:=Vector3(0,2.4,0)
var plate:Dictionary={}
var c

func ring_at(p:Node3D,v:Vector3,r:float,w:float,mat)->MeshInstance3D:
	var torus:=TorusMesh.new()
	torus.inner_radius=r-w
	torus.outer_radius=r+w
	torus.rings=72
	torus.ring_segments=6
	return c._mi(torus,mat,v,p)

func arch(p:Node3D,x:float):
	var ivory=c._col(Color("dec9aa"))
	var gold=c._col(Color("c98130"),0.45,0.28)
	for side in [-1,1]:
		var loc:=Vector3(x+side*1.28,0,0)
		c._cyl(.26,.33,2.9,ivory,loc+Vector3.UP*1.45,p,8)
		for y in [.18,2.6,2.94]:
			c._box(Vector3(.78,.19,.8),ivory,loc+Vector3.UP*y,p)
			c._cyl(.35,.35,.1,gold,loc+Vector3.UP*(y+.14),p,8)
	for i in 15:
		var a:=PI*(i+.5)/15.
		var key:=i==7
		var stone=c._box(Vector3(.75 if key else .49,.28,.58),gold if key else ivory,Vector3(x+cos(a)*1.28,3.06+sin(a)*1.28,0),p)
		stone.rotation.z=a

func garden():
	c._sky(Color("060a38"),Color("7060ae"),Color("7167bc"),.012,Color("b4b4f9"),.56)
	c._sun_light(Vector3(-38,-28,0),Color("ffbc75"),1.12,false)
	var vista:=Sprite3D.new()
	vista.texture=Plates.texture("sky")
	c._root.add_child(vista)
	var paint:=StandardMaterial3D.new()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.disable_fog=true
	paint.albedo_texture=vista.texture
	vista.material_override=paint
	c._fx.append(func(_t):
		var view:Transform3D=c._cam.global_transform
		vista.global_transform=view.translated_local(Vector3(-view.origin.x*.62,-view.origin.y*.50,-68))
		var aspect:=float(c._vp.size.x)/float(c._vp.size.y)
		vista.pixel_size=2.*68*tan(deg_to_rad(c._cam.fov*.5))*1.13*maxf(1./vista.texture.get_height(),aspect/vista.texture.get_width()))
	var rng:RandomNumberGenerator=c._rng
	var stars=c._glow(PEARL,1.4)
	var rock=c._col(Color("31335b"))
	var grass=c._col(Color("246068"))
	var ivory=c._col(Color("ccb5a5"))
	for i in 174:
		var at:=Vector3(rng.randf_range(-61,61),rng.randf_range(-18,32),rng.randf_range(-52,-33))
		var size:=rng.randf_range(.013,.067)
		c._box(Vector3.ONE*size,stars,at)
		if i%13==0: c._halo(at,Color(1,.64,.24,.62),1.7)
	for spec in [[-10,-2.15,-8,.83],[11.2,-2.1,-10,.86]]:
		var isle:Node3D=c._n(Vector3(spec[0],spec[1],spec[2]))
		isle.scale=Vector3.ONE*float(spec[3])
		c._cyl(3.2,.3,4,rock,Vector3.DOWN*2,isle,11)
		c._cyl(3.26,3.2,.32,grass,Vector3.ZERO,isle,11)
		arch(isle,0.)
		for j in 9:
			var a:=TAU*j/9.
			var at:=Vector3(cos(a)*2.7,-.62,sin(a)*2.7)
			c._cyl(.65,.05,1.9+sin(a*2),rock,at,isle,6)
			c._ball(.48,c._col(Color("ce7836")) if j%2==0 else grass,at+Vector3.UP*.94,isle,6)
		for j in 6:
			var length:=11.+sin(j)*2.
			var at:=Vector3(-.25+j*.095,.1,3.12+sin(j)*.1)
			c._box(Vector3(.115,length,.07),c._addm(Color(.34,.76,1,.45 if j%2 else .74),false),at-Vector3.UP*length*.5,isle)
		c._parts(Vector3(0,0,3.12),Vector3(.31,.3,.16),90,Color(.68,.9,1),.09,Vector3(0,-4,0),2.2,true,isle)
	var stage:Node3D=c._n()
	c._cyl(6.5,5.8,.45,ivory,Vector3(0,-.24,1),stage,40)
	c._cyl(4.35,4.5,.15,c._col(Color("152c51"),.18,.2),Vector3(0,0,1),stage,48)
	for radius in [1.2,1.27,3.91,4.13]:
		ring_at(stage,Vector3(0,.08,1),radius,.014,c._glow(SUN,.7))
	for j in 8:
		var ray:Node3D=c._n(Vector3(0,.08,1))
		ray.rotation.y=j*PI/4
		c._box(Vector3(.035,.02,2.5),c._glow(SUN,.53),Vector3(0,0,2.55),ray)
		c._box(Vector3(.16,.025,.16),stars,Vector3(0,0,3.72),ray).rotation.y=PI/4
	for j in 105:
		var a:=TAU*j/105
		var r:=rng.randf_range(4.3,6.14)
		var point:=Vector3(r*cos(a),.12,1+r*sin(a))
		var flower:Node3D=c._n(point)
		flower.scale=Vector3.ONE*rng.randf_range(.45,1.32)
		flower.rotation.z=.24*sin(23.*a)
		c._cyl(.02,.024,.45,grass,Vector3.UP*.17,flower,5)
		c._ball(.09,stars,Vector3.UP*.41,flower,5)
		for petal in 4:
			var phi:=float(petal)*PI*.5+a
			var leaf=c._ball(.115,c._col(SUN if j%3 else PEARL),Vector3(.106*cos(phi),.45,.106*sin(phi)),flower,5)
			leaf.scale.y=.35
			leaf.rotation.y=-phi
			leaf.rotation.z=.65
		if j%6==0: c._halo(point+Vector3.UP*.45,Color(1,.47,.11,.55),1.1)
	c._parts(Vector3(0,1,1),Vector3(6,2,3.6),124,Color(1,.73,.24),.046,Vector3(.08,.36,0),5.)
	c._light(Vector3(0,2,1),SUN,3.5,7)
	c._light(Vector3(-3,1,2),Color("67dfff"),2.,6)

# Ridged, tapering flight feathers with a split vane, light shaft and warm underside.
func plume()->ArrayMesh:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ribs:=[]
	for v in [[0.,.025,.0],[.27,.098,.04],[.59,.105,.076],[.8,.063,.105],[1.,.0,.18]]:
		var row:=[]
		for h in [-1,0,1]:
			row.append(Vector3(v[0],v[2]+h*v[1],(.025 if h==0 else 0)-.12*float(v[0])*float(v[0])))
		ribs.append(row)
	for j in 4:
		for side in 2:
			for k in [0,1,3,0,3,2]:
				var part:int=j+k/2
				var color:Color=(Color("9861a0") if side==0 else Color("ec9a84")).lerp(PEARL,float(part)*.25)
				mesh.set_color(color.lightened(.32 if k%2+side==1 else 0.))
				mesh.add_vertex(ribs[part][k%2+side])
	return mesh.commit()

func apparition():
	var body:Node3D=c._n()
	var sprite:=Sprite3D.new()
	sprite.texture=Plates.texture("elyndra")
	sprite.pixel_size=3.65/sprite.texture.get_height()
	sprite.position=Vector3(.23,2.21,.07)
	sprite.render_priority=5
	body.add_child(sprite)
	var orbit:Node3D=c._n(Vector3(-.11,3.48,-.44),body)
	var brass=c._glow(SUN,1.12)
	for radius in [.76,.92,1.02]:
		ring_at(orbit,Vector3.ZERO,radius,.009,brass).rotation.x=PI/2
	for k in 32:
		var a:=k*PI/16
		var size:=.095 if k%4==0 else .025
		c._box(Vector3(size,size,.02),brass,Vector3(.92*cos(a),.92*sin(a),0),orbit).rotation.z=a+PI/4
	c._halo(Vector3(-.11,3.45,-.65),Color(1,.55,.2,.64),3.75,body)
	var feather:=plume()
	var silk:=StandardMaterial3D.new()
	silk.vertex_color_use_as_albedo=true
	silk.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	silk.cull_mode=BaseMaterial3D.CULL_DISABLED
	silk.albedo_color=Color("efbca3")
	for side in [-1,1]:
		var wing:Node3D=c._n(Vector3(.15*side,2.7,-.52),body)
		for tier in 3:
			for k in 15:
				var a:=1.-k/14.
				var angle:=lerpf(-.94,.68,a)
				var size:float=(1.72+1.62*a+.39*sin(a*PI)+.075*sin(k*2.3))*(1.-.24*tier)
				var fl:MeshInstance3D=c._mi(feather,silk,Vector3(.13*side,0,.095*tier+.009*k),wing)
				fl.scale=Vector3(size*side,size*.78,size*.6)
				fl.rotation.z=angle*side
		pose_wing(wing,side)
	var hand:=Vector3(-.77,2.91,.21)
	c._halo(hand,Color(1,.57,.1,.94),.74,body)
	c._ball(.047,c._glow(PEARL,2),hand,body)
	c._fx.append(func(t):
		body.position.y=.08*sin(t*1.38)+.48*(1.-smoothstep(5.,12.,t)) if c.id=="elyndra" else .06*sin(t)
		orbit.rotation.z=.21*t)

func pose_wing(wing:Node3D,side:int):
	c._fx.append(func(t):
		var fold:=1.-smoothstep(5.,10.,t) if c.id=="elyndra" else 0.
		wing.rotation.y=side*(.17+.12*sin(t*.91)+fold*.87)
		wing.rotation.z=side*(.065*sin(t*.91-.4)-.23*fold))

const MEMORIES:={
	"mercy":["Linn","Hold still, big brother. You always tie the bandage too tight.",
		"You","I remember her laugh. And the little sun she drew on my wrist.",
		"First Memory","Defeat a foe while wounded to restore 5% health. The gift rests for 12 seconds."],
	"instinct":["Linn","When the bell swings back, step through. Trust me, Aurel.",
		"You","Aurel. That was my name. We used to run between the bells.",
		"Warrior’s Instinct","A perfect dodge restores an extra 10 Ember and grants a moment of protection."],
	"sacred":["Elyndra","You guarded the seal that held the sun in the sky. Then the bell tower caught fire.",
		"You","Then I heard Linn calling from the other side.",
		"Sacred Flame","Melee finishers kindle a second flame that burns for two seconds."],
	"wings":["You","I broke the seal to save my sister. I brought down the sun.",
		"Elyndra","Then you held back the Gloam while the city fled. I should have told you.",
		"Wings of Dawn","Dash farther on foot. A golden wake follows you."],
	"awaken":["You","Did she make it out?",
		"Elyndra","She rang the bell until the last boat left. She lived to grow old.",
		"Aurel’s Awakening","Use your ultimate to shine for eight seconds and deal 25% more damage."],
	"dream":["Elyndra","I used to envy mortals their homes. Someone left a light on for you.",
		"You","I can leave one on for you, too.",
		"Elyndra","Stand at a shrine and open your journal. My temples lie beneath the stone."],
	"twins":["Elyndra","For sixty years I held the sky together. I cannot hold it for another day.",
		"You","Then let go. Linn rang the bell alone. This time the whole world will answer.",
		"Cinder","At sunrise, a mortal woman with silver hair knocks at your door. You left the light on."],
	"mirror":["Aurel","On the stair I heard her scream. Tell me you would have left her there.",
		"You","I’d go in after her again. This time I’d ask for help.",
		"Elyndra","You have made peace with your first life. Bring all eight shards to the Heart."]}

func begin(scene):
	c=scene
	garden()
	apparition()
	var hero=c._hero(Vector3(-1.27,.13,2.02),Vector3(.32,0,-1),{"px":.032,"tint":Color("ffdfac")})
	var mark:Node3D=c._n(Vector3(-1.26,1.18,2.16))
	c._halo(Vector3.ZERO,Color(1,.54,.09,.75),1.0,mark)
	for j in 4:
		c._box(Vector3(.017,.31 if j%2==0 else .18,.012),c._glow(PEARL,1.7),Vector3.ZERO,mark).rotation.z=j*PI/4
	if c.id=="elyndra":
		plate.oath=Plates.texture("oath")
		plate.seal=Plates.texture("seal")
		c._shot(5.,Vector3(0,4,11),MID,Vector3(0,3,10),MID,"","On the day the sun fell, one knight held the breach until the last boat left.")
		c._shot(5.,Vector3(-4,4.3,13),MID,Vector3(-1,2.4,9),MID,"Elyndra","Sixty years, and still you reach for that sword.",44.,40.)
		c._shot(4.,Vector3(.8,1.4,8),Vector3(-.8,2.42,0),Vector3(1,1.8,7.2),Vector3(-.7,2.46,0),"You","I know your voice. Why can’t I remember my own name?",40.)
		c._shot(5.,Vector3(-.91,3.18,4),Vector3(0,3.15,0),Vector3(-.15,3.28,3.22),Vector3(0,3.26,0),"Elyndra, Goddess of Dawn","You were Aurel, the first Torch-bearer. You died saving Last Bell.",38.,31.)
		c._shot(5.,Vector3(2,2.2,9.8),MID,Vector3(.8,1.9,9),MID,"Elyndra","I can give you one more life. Will you gather the eight shards and bring back the dawn?",42.)
		c._shot(3.5,Vector3(0,3,7),MID,Vector3(1,3,7),MID,"You","What if I fail again?")
		c._shot(5.,Vector3(1,3,7),MID,Vector3(0,3,7),MID,"Elyndra","Then I’ll remember you, even when the last star fades.")
		c._shot(4.5,Vector3(0,1.5,7),MID,Vector3(0,5,12),MID,"You","Send me back. They’re still waiting for the light.",40.)
		c._fx.append(func(t):
			mark.visible=t>=30.
			var fall:=smoothstep(34.,36.65,t)
			for s in hero: s.position.y=.13-fall*4.2
			mark.position.y=1.18-fall*4.2
			c._flash=.8*exp(-pow((t-5.)/.39,2))+.9*exp(-pow((t-32.42)/.38,2))+.97*exp(-pow((t-36.25)/.52,2)))
	else:
		var lines:Array=MEMORIES[c.id]
		if c.id in ["sacred","wings","mirror"]: plate.seal=Plates.texture("seal")
		if c.id in ["mercy","instinct","awaken"]: plate.linn=Plates.texture("linn")
		c._shot(5.3,Vector3(-2.5,2,10),MID,Vector3(0,3,8),MID,lines[0],lines[1],42.)
		c._shot(5.1,Vector3(.44,3,5),Vector3(0,3.0,0),Vector3(-.4,3.32,3.25),Vector3(0,3.22,0),lines[2],lines[3],37.)
		c._shot(5.5,Vector3(.9,1.6,7),MID,Vector3(-1,3,11),MID,lines[4],lines[5],44.)

func overlay(ui:Control,t:float,vp:Vector2):
	var key:=""
	if c.id=="elyndra":
		if t<5.: key="seal"
		elif t>=24. and t<32.5: key="oath"
	elif plate.has("seal") and t<5.3: key="seal"
	elif plate.has("linn") and t<5.3: key="linn"
	if key=="": return
	var tex:Texture2D=plate[key]
	var sz:=tex.get_size()
	var r:=sz*maxf(vp.x/sz.x,vp.y*.78/sz.y)
	var pos:=(vp-r)*.5
	if key=="oath": pos.y-=minf(vp.y*.05,maxf(0.,(r.y-.78*vp.y)*.5))
	ui.draw_texture_rect(tex,Rect2(pos,r),false)
	# Golden dust and light on the engraved star. The paintings stay intact.
	var spark:=pos+r*(Vector2(.346,.828) if key=="oath" else Vector2(.356,.522))
	if key=="linn": spark=pos+r*Vector2(.529,.544)
	var light:=1.+.24*sin(t*4)
	for j in range(12,0,-1):
		ui.draw_circle(spark,j*vp.y*.009*light,Color(1,.73,.2,.033))
	for i in 49:
		var f:=fposmod(.618*i+t*(.042+.009*(i%6)),1.)
		var at:=vp*Vector2(fposmod(.137*i+sin(t+i)*.009,1.),1.-f)
		ui.draw_circle(at,(1+i%3)*vp.y/1060.,Color(1,.86,.46,.69*sin(f*PI)))
