extends Sprite2D
## Jointed low-resolution stage. Local forward is +Z. Pixel rows are
## sculpted into volumes with separate bevels, face relief and rear surfaces.
const Art=preload("res://lord_art.gd")
var stage: SubViewport
var root3: Node3D
var chest: Node3D
var head: Node3D
var train: Node3D
var arms: Array=[]
var legs: Array=[]
var wings: Array=[]
var charms: Array=[]
var paint: ShaderMaterial
var design: Array
var ink: Dictionary
var build: String
var trim: String
var beast:=false
var stride:=0.0
var speed:=0.0
var clock:=0.0
var turn:=0.0
var reach:=0.0
var walking:=false
var cache: Dictionary={}
var buf: SurfaceTool

func joint(parent: Node3D,at: Vector3) -> Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	node.position=at
	return node

func _face(at: Vector3, u: Vector3,v: Vector3, tone: Color) -> void:
	var normal:=u.cross(v).normalized()
	buf.set_normal(normal)
	buf.set_color(tone)
	for p in [at,at+v,at+u,at+u,at+v,at+u+v]:
		buf.add_vertex(p)

func _carve(pattern: String, depth: float, mask: bool) -> ArrayMesh:
	var rows:=pattern.split(" ")
	var w:=0
	for line in rows: w=maxi(w,line.length())
	var surface: Dictionary={}
	var height:=rows.size()
	for y in height:
		var line:=rows[y]
		for i in line.length():
			var code:=line[i]
			if code==".": continue
			var x:=line.length()-1-i
			var section:=sqrt(maxf(0.05,1.0-pow((x+0.5)/w,2)-0.72*pow((2.0*y+1)/height-1,2)))
			var mass:=maxf(0.5,roundf(depth*section*2)*0.5)
			var lip:=0.5 if code in ["g","s","w"] else (-0.25 if code=="x" else 0.0)
			if mask and y>=height*0.6 and x<3 and trim!="royal": lip+=1.0
			for side in [-1,1]:
				surface[Vector2i(x if side>0 else -1-x,-y)]=[mass+lip,-mass,code]
	buf=SurfaceTool.new()
	buf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2i in surface:
		var span: Array=surface[q]
		var a: float=span[0]
		var b: float=span[1]
		var color: Color=ink[span[2]]
		var back: Color=ink["m"] if mask and span[2] in ["a","e","o"] else color
		if mask and q.y< -3: back=ink["d"] if q.y%3 else ink["m"]
		var p:=Vector3(q.x,q.y+height*0.5-1,0)
		_face(p+Vector3.BACK*a,Vector3.RIGHT,Vector3.UP,color)
		_face(p+Vector3.BACK*b,Vector3.UP,Vector3.RIGHT,back)
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var nb: Array=surface.get(q+dir,[0.0,0.0])
			var offset:=p+Vector3(1 if dir.x>0 or dir.y<0 else 0,1 if dir.y>0 or dir.x>0 else 0,0)
			var edge:=Vector3(dir.y,-dir.x,0)
			var shade: Color=ink["m"] if span[2] in ["a","e","o"] else color
			if trim=="drake" and depth>=2: shade=shade.lerp(ink.s,.25)
			if a>nb[0]: _face(offset+Vector3.BACK*a,edge,Vector3.FORWARD*(a-nb[0]),shade)
			if b<nb[1]: _face(offset+Vector3.BACK*nb[1],edge,Vector3.FORWARD*(nb[1]-b),back)
	buf.index()
	return buf.commit()

func piece(parent: Node3D,id: String,at: Vector3,depth: float,stretch:=Vector3.ONE) -> MeshInstance3D:
	var k:=id+str(depth)
	if not cache.has(k):
		var pattern: String=design[4] if id=="face" else (Art.PLATES[build] if id=="chest" else Art.PART.get(id,""))
		if id=="sigil": pattern=Art.CRESTS[design[3]]
		cache[k]=_carve(pattern,depth,id=="face")
	var mesh:=MeshInstance3D.new()
	mesh.mesh=cache[k]
	mesh.material_override=paint
	parent.add_child(mesh)
	mesh.position=at
	mesh.scale=stretch
	return mesh

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	stage=SubViewport.new()
	stage.own_world_3d=true
	stage.transparent_bg=true
	stage.size=Vector2i(128,128)
	stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(stage)
	texture=stage.get_texture()
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=76
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0,61,156),Vector3(0,17,0))
	sculpt(stage_root())

# The film stage shares the combat mesh, material and joints without a second camera.
func sculpt(anchor:Node3D) -> void:
	build=design[0]
	trim=design[1]
	beast=build in ["rat","wolf"]
	ink=Art.inks(design)
	paint=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float flash;
uniform float energy;
uniform vec3 eye;
void fragment(){
	float l = .56+.16*floor(3.95*max(dot(normalize(NORMAL),normalize(vec3(-.46,.76,.61))),0.));
	vec3 c=COLOR.rgb*l;
	if(distance(COLOR.rgb,eye)<.035) c=COLOR.rgb*(1.2+energy*.75);
	if(abs(NORMAL.z)<.14)c*=.76;
	ALBEDO=mix(c,vec3(1.,.88,.74),flash*.85);
}"""
	paint.shader=shader
	var eye: Color=ink.e
	paint.set_shader_parameter("eye",Vector3(eye.r,eye.g,eye.b))
	root3=joint(anchor,Vector3.ZERO)
	chest=joint(root3,Vector3(0,12,0))
	head=joint(chest,Vector3(0,11,1))
	piece(head,"face",Vector3(0,4,0),6)
	if trim in ["cleaver","hammer","lance","storm","fire","hook","tablet","duel"]:
		for s in [-1,1]:
			var crest:=piece(head,"stone",Vector3(s*5,8,-3),1.5,Vector3(.55,1.65,.8))
			crest.rotation=Vector3(-.59,0,-s*.53)
	if trim=="oath":
		ink.s=Color("ad241c")
		ink.m=Color("4c141a")
		ink.d=Color("270f14")
		piece(head,"stone",Vector3(0,7,-4),2,Vector3(.55,1.32,1)).rotation.x=-.75
	if beast: _quadruped()
	else: _upright()
	animate(0,Vector2.DOWN,0,"call",0,0,0,0,0)

func stage_root() -> Node3D:
	var anchor:=Node3D.new()
	stage.add_child(anchor)
	return anchor

func _quadruped() -> void:
	chest.position.y=12
	head.position=Vector3(0,5,11)
	piece(chest,"chest",Vector3(0,1,0),12,Vector3(1.08,1.5,1.12))
	piece(chest,"chest",Vector3(0,1,7),7,Vector3(1.25,1.82,1))
	piece(chest,"mantle",Vector3(0,1,-8),7,Vector3(1.1,1.8,1))
	piece(head,"snout",Vector3(0,0,6),4,Vector3(.82,1,1))
	train=joint(chest,Vector3(0,2,-12))
	piece(train,"tail",Vector3(0,-7,0),2,Vector3(.36 if build=="rat" else 1,1.3,1))
	for s in [-1,1]:
		for pair in [-1,1]:
			var hip:=joint(chest,Vector3(s*5,0,pair*8))
			piece(hip,"boot",Vector3(0,-3,0),3.4,Vector3(1,1.26,1))
			var foot:=joint(hip,Vector3(0,-6,0))
			piece(foot,"paw",Vector3(0,-3,0.9),3.3,Vector3(.81,1,1))
			legs.append([hip,foot,s*pair,hip.position])
		var antler:=piece(head,"stone",Vector3(6*s,8,-2),1.55,Vector3(.58,1.35,.6))
		antler.rotation.z=-s*.58
		if trim in ["tusk","fang","ice"]:
			piece(head,"stone",Vector3(s*3,-3,8),1,Vector3(.36,1,.7)).rotation.x=-.34
		if trim=="briar":
			for i in 4:
				piece(chest,"stone",Vector3(s*4,8,6-5*i),1.7,Vector3(.48,1.6-i*.22,1)).rotation.z=-s*.53

func _upright() -> void:
	var bulk:=1.21 if build in ["brute","giant"] else 1.0
	piece(chest,"chest",Vector3(0,5,0),5.8,Vector3(bulk,1.22,1))
	train=joint(chest,Vector3(0,8,-4))
	if build!="wing":
		piece(train,"sigil",Vector3(0,-7,-1.8),.5,Vector3(1.24,1.24,1)).rotation.y=PI
		piece(train,"cape",Vector3(0,-9,0),1.4,Vector3(1.08,1.15,1))
		if trim=="oath": ink=Art.inks(design)
	if build=="wraith":
		piece(chest,"robe",Vector3(0,-4,0),5.4)
	for s in [-1,1]:
		if build!="wraith":
			var hip:=joint(root3,Vector3(s*3.65,12,0))
			piece(hip,"bracer",Vector3(0,-3,0),3,Vector3(.8,1,1))
			var foot:=joint(hip,Vector3(0,-6,0))
			piece(foot,"boot",Vector3(0,-2.7,0.9),3.25,Vector3(.9,.94,1))
			legs.append([hip,foot,s,hip.position])
		var shoulder:=joint(chest,Vector3(8*s*bulk,8,0))
		piece(shoulder,"mantle",Vector3(0,-.8,0),4.0,Vector3(.72*bulk,1.35,1))
		piece(shoulder,"boot",Vector3(0,-4,0),2.7,Vector3(.77,1,1))
		var elbow:=joint(shoulder,Vector3(0,-6,0))
		piece(elbow,"bracer",Vector3(0,-3,0),3.1,Vector3(.82*bulk,1,1))
		var hand:=joint(elbow,Vector3(0,-6,0))
		arms.append([shoulder,elbow,hand,s])
		if build=="wing":
			var wing:=joint(chest,Vector3(s*5,9,-4))
			for j in 5:
				var pin:=piece(wing,"tail",Vector3(s*(5+j*3.4),j*1.6,0),1.7,Vector3(.8,1.05+j*.13,1))
				pin.rotation.z=-s*(.38+j*.07)
			wings.append([wing,s])
		if s==1 and trim=="shield":
			piece(hand,"target",Vector3(0,0,3),2,Vector3(1,1.8,1))
		if trim=="oath": ink.s=Color("dbe7ff")
		if s==-1 and build in ["giant","knight","brute"]:
			var prop: String={"hammer":"hammer","axe":"axe","cleaver":"axe","hook":"axe","thorn":"hammer","fang":"axe"}.get(trim,"blade")
			var tool:=piece(hand,prop,Vector3(0,0,6),1.45,Vector3(.76,1.35 if trim=="lance" else 1,1))
			tool.rotation.x=1.57
		elif build in ["wing","wraith"]:
			var prop: String={"bell":"chime","lantern":"chime","tablet":"target","bone":"blade"}.get(trim,"stone")
			piece(hand,prop,Vector3(0,0,4),2,Vector3.ONE*(.45 if prop in ["target","blade"] else .8))
	if trim in ["tide","halo","pearl","rose","storm","lantern","bone","gale"]:
		var count:int={"halo":9,"rose":5,"tide":7,"lantern":3,"pearl":6,"gale":3,"bone":4}.get(trim,7)
		for j in count:
			var a: float=(j-(count-1)*.5)*3.6/count
			var gem:=piece(head,"stone",Vector3(sin(a)*11,5+cos(a)*10,-5),1.2,Vector3(.43,.65,.45))
			gem.rotation.z=-a
			if trim=="rose": gem.scale.y=1.1
			if trim=="bone": gem.scale.x=.84
			charms.append(gem)

func animate(dt:float, aim:Vector2, walk:float, move:String, key:float, lift:float, stun:float, flash:float, rush:float) -> void:
	if not is_node_ready() and head==null: return
	if stage!=null: stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	clock+=dt
	var target:=atan2(aim.x,aim.y)
	turn=rotate_toward(turn,target,dt*8)
	root3.rotation.y=turn
	speed=move_toward(speed,walk,dt*6)
	stride+=dt*speed*(10.5 if beast else 7.9)
	var gait:=sin(stride)*speed
	var breath:=sin(clock*3.2)
	var shape: String="pounce" if beast else ("crush" if move in ["slam","charge","quench","cinder"] else ("cut" if move in ["sweep","blink","flank","duel"] else "call"))
	var frames:Array=Art.POSES[shape]
	if move==design[3]:
		frames=Art.RITES.get(design[2].left(6),frames)
	var a:=mini(4,int(key))
	var lo:Array=frames[a]
	var hi:Array=frames[(a+1)%5]
	var pose: Array[float]=[]
	for i in 5: pose.append(lerpf(lo[i],hi[i],smoothstep(0,1,key-a)))
	var hover:float=(3.5+sin(clock*2)*1.7) if build in ["wraith","wing"] else 0
	root3.position.y=lift+hover
	chest.position.y=12+pose[4]+breath*.36+absf(gait)*.56-stun*3
	chest.rotation=Vector3(pose[2]+stun*.43,pose[3]+.13*gait,.06*gait+.08*sin(clock*8)*stun)
	head.rotation=Vector3(-.42*pose[2]+.046*breath+stun*.3,clampf(angle_difference(turn,target),-.55,.55)-pose[3]*.83,.035*sin(clock*2))
	train.rotation.x=(1.3 if beast else .22)+.12*breath+speed*.28
	train.rotation.z=gait*.14+pose[3]*.3
	for data in legs:
		var step:float=data[2]*gait
		var up:=maxf(0,cos(stride)*data[2])*speed
		data[0].rotation.x=.44*step+.35*up-(.7*pose[0] if beast and data[3].z>0 else 0.0)
		data[1].rotation.x=-.75*up-.08*step
		data[0].position=data[3]+Vector3(0,1.8*up+absf(step)*.8,0)
	for data in arms:
		var s:int=data[3]
		var lead:float=.29 if shape=="cut" and s==1 else 1.0
		data[0].rotation=Vector3(-pose[0]*lead+.38*gait*s-.05*breath,pose[3]*.36,s*(.16+.09*pose[0]))
		data[1].rotation.x=-pose[1]*lead
		data[2].rotation.x=pose[0]*lead*.49+.18
		data[2].rotation.y=s*.54*(1.0-pose[0]*.41)
	for data in wings:
		data[0].rotation.z=data[1]*(.19+.28*sin(clock*4.8)+pose[0]*.25)
		data[0].rotation.y=data[1]*.53
	for j in charms.size(): charms[j].position.z=-5+sin(clock*3+j)*1.2
	paint.set_shader_parameter("flash",flash)
	paint.set_shader_parameter("energy",rush+.24*sin(clock*4))
