extends Sprite2D
## A tiny orthographic 3D stage. Local +Z points toward the fangs.
## The cut of every plate, joint and tuft is in native model coordinates.
const BLACK := Color("160f23")
const FUR := Color("522f52")
const LILAC := Color("976183")
const RUST := Color("c75632")
const GOLD := Color("ffae57")
const BONE := Color("f9d8a0")
const EYE := Color("ff441b")
const VENOM := Color("bef94d")
const PEARL := Color("49f4da")
const KNEES := [Vector3(34,32,31),Vector3(46,34,13),Vector3(48,30,-12),Vector3(39,29,-33)]
const FEET := [Vector3(28,0,56),Vector3(58,0,31),Vector3(63,0,-22),Vector3(48,0,-51)]
var stage: SubViewport
var shell: Node3D
var thorax: Node3D
var limbs := []
var jaws := []
var claws := []
var mat: ShaderMaterial
var gaze := 0.0
var stride := 0.0
var clock := 0.0
var curl := 0.0
var travel := 0.0
var rng := RandomNumberGenerator.new()
var buf: SurfaceTool

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage = SubViewport.new()
	stage.size = Vector2i(166,166)
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	texture = stage.get_texture()
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 166
	eye.far = 500
	stage.add_child(eye)
	eye.look_at_from_position(Vector3(0,162,144),Vector3.ZERO)
	mat = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float flash = 0.;
uniform float pulse = 0.;
void fragment(){
	float nd = dot(normalize(NORMAL),normalize(vec3(-.5,.75,.55)));
	float light = .47+.2*floor(max(0.,nd)*3.9);
	vec3 c = pow(COLOR.rgb,vec3(.81)) * light;
	if(COLOR.g>.78 || COLOR.r>.95) c = COLOR.rgb*(1.+pulse*.5);
	if(abs(NORMAL.z)<.23) c*=.52;
	ALBEDO = mix(c,vec3(1.,.89,.75),flash*.83);
}"""
	mat.shader = shader
	rng.seed = 98117
	shell = Node3D.new()
	stage.add_child(shell)
	thorax = Node3D.new()
	shell.add_child(thorax)
	_begin()
	_egg(Vector3(0,4,-16),Vector3(22,18,23),FUR,16,9)
	_egg(Vector3(0,1,10),Vector3(18,13,16),Color("42223e"),14,8)
	# The pale blue tide mark forks into a double chevron on the abdomen.
	for side in [-1,1]:
		for j in 2:
			var z := -9.0-11*j
			_tube(Vector3(0,21.9,z),Vector3(side*10,20,z-5),2.1,1.9,PEARL)
			_tube(Vector3(side*10,20,z-5),Vector3(side*17,14,z-10),1.9,0.1,PEARL)
		for j in 7:
			var z := -30.0+j*4
			var x: float = side*(18.0-absf(z+16)*0.26)
			_tube(Vector3(x,10,z),Vector3(x*1.35,19+(j%3)*2,z-6),3.4,0.1,LILAC if j%2 else RUST)
		for j in 58:
			var a := rng.randf_range(-1.1,1.1)
			var b := rng.randf_range(-0.32,1.2)
			var n := Vector3(side*cos(a)*cos(b),sin(b),sin(a)*cos(b))
			var v := Vector3(0,4,-16)+n*Vector3(21,17,22)
			_tube(v,v+n*rng.randf_range(3,6)+Vector3(0,1,-4),1.3,0.05,LILAC if j%5==0 else FUR,4)
		_tube(Vector3(side*4,12,21),Vector3(side*16,12,13),3.0,4.0,RUST)
		for j in 4:
			var pos := Vector3(side*(4+j*3.55),7-j*0.9,23.0-j*j*0.54)
			var r := 3.7 if j==0 else 2.3-j*0.19
			_egg(pos,Vector3.ONE*(r+0.9),BLACK,8,5)
			_egg(pos+Vector3(0,1.5,1.4),Vector3.ONE*r,EYE,8,5)
			_egg(pos+Vector3(-0.4,2.9,2.5),Vector3.ONE*r*0.55,Color("fff394"),6,4)
		_tube(Vector3(side*14,2,15),Vector3(side*18,-3,26),3.8,2.7,FUR)
		_tube(Vector3(side*18,-3,26),Vector3(side*13,-4,32),2.9,0.1,BONE)
	_finish(thorax)
	for side in [-1,1]:
		_begin()
		_egg(Vector3(0,0,4),Vector3(5,5,7),Color("7a3745"))
		_tube(Vector3(0,0,8),Vector3(0,-4,14),3.5,2.4,BONE)
		_tube(Vector3(0,-4,14),Vector3(-side*3,-10,16),2.5,0.2,VENOM)
		var jaw := _finish(thorax)
		jaw.position = Vector3(side*6,0,23)
		jaws.append(jaw)
		for j in 4:
			_begin()
			_tube(Vector3.ZERO,Vector3.UP*30*0.9,5.0,3.6,FUR)
			_tube(Vector3.UP*30*0.76,Vector3.UP*30,3.8,4.5,RUST)
			_egg(Vector3.UP*30,Vector3(4.8,4.8,4.8),Color("793747"),8,5)
			_tube(Vector3(0,28,0),Vector3(3,42,1),3.6,0.1,BONE)
			var upper := _finish(shell)
			_begin()
			_tube(Vector3.ZERO,Vector3.UP*30*0.97,4.0,2.0,FUR)
			_tube(Vector3.UP*30*0.24,Vector3.UP*30*0.50,4.0,3.6,RUST)
			_tube(Vector3.UP*30*0.29,Vector3.UP*30*0.34,4.1,4.0,GOLD)
			for k in 8:
				var t := k*0.096
				var sign_x := 1 if k%2 else -1
				_tube(Vector3(0,t*30,0),Vector3(sign_x*7,t*30+3.6,2),1.8,0.1,LILAC if k%3==0 else BLACK,4)
			var lower := _finish(shell)
			_begin()
			_tube(Vector3.ZERO,Vector3.UP*30*0.68,2.5,1.8,BLACK)
			_tube(Vector3.UP*30*0.63,Vector3.UP*30,1.9,0.05,BONE)
			limbs.append([upper,lower,_finish(shell)])
	animate(0.0,Vector2.DOWN,0,0,0,0,0,0)

func _begin() -> void:
	buf = SurfaceTool.new()
	buf.begin(Mesh.PRIMITIVE_TRIANGLES)
	buf.set_material(mat)

func _finish(parent: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = buf.commit()
	parent.add_child(n)
	return n

func _tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	buf.set_normal(normal)
	buf.set_color(col)
	buf.add_vertex(a)
	buf.add_vertex(c)
	buf.add_vertex(b)

func _tube(a: Vector3,b: Vector3,r: float,s: float,col: Color,steps:=7) -> void:
	var axis := a.direction_to(b)
	var u := axis.cross(Vector3.RIGHT if absf(axis.x)<0.8 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var prev := u
	for j in range(1,steps+1):
		var angle := TAU*j/steps
		var p := u*cos(angle)+v*sin(angle)
		_tri(a+prev*r,a+p*r,b+p*s,col)
		_tri(a+prev*r,b+p*s,b+prev*s,col)
		_tri(a,a+p*r,a+prev*r,col)
		_tri(b,b+prev*s,b+p*s,col)
		prev = p

func _egg(at: Vector3,r: Vector3,col: Color,n:=10,m:=6) -> void:
	var row := PackedVector3Array()
	for j in m+1:
		var lat := PI*(float(j)/m-0.5)
		var next := PackedVector3Array()
		for k in n+1:
			var a := TAU*k/n
			next.append(at+r*Vector3(cos(a)*cos(lat),sin(lat),sin(a)*cos(lat)))
			if k>0 and j>0:
				var shade := col.lerp(BLACK,rng.randf()*0.13) if col==FUR else col
				_tri(row[k-1],next[k-1],next[k],shade)
				_tri(row[k-1],next[k],row[k],shade)
		row = next

func _bone(node: Node3D, a: Vector3,b: Vector3) -> void:
	var axis := a.direction_to(b)
	var right := axis.cross(Vector3.FORWARD if absf(axis.z)<0.95 else Vector3.RIGHT).normalized()
	node.transform = Transform3D(Basis(right,(b-a)/30,right.cross(axis)),a)

func animate(dt: float, aim: Vector2, speed: float, height: float, wall: float, rear: float, bite: float, flash: float) -> void:
	clock += dt
	gaze = lerp_angle(gaze,atan2(aim.x,aim.y),1-exp(-dt*12))
	stride = fposmod(stride+dt*speed/47,1)
	travel = move_toward(travel,minf(1,speed/65),dt*7)
	var center := Vector3(0,15+sin(clock*3)*0.8+rear*4-bite*3-curl*9,0)
	shell.rotation = Vector3(wall*1.38,gaze*(1-wall),0)
	shell.position = Vector3(0,-12+height,0)
	thorax.position = center
	thorax.rotation.x = 0.05*sin(clock*3)-rear*0.46+bite*0.37
	for i in 2:
		jaws[i].rotation.y = (1 if i else -1)*(0.16+0.10*sin(clock*4)+rear*0.61-bite*0.32)
	for i in 8:
		var side := Vector3(-1 if i<4 else 1,1,1)
		var j := i%4
		var t := fposmod(stride+0.5*((i+i/4)%2)+0.043*j,1)
		var lift := maxf(0,sin((t-0.58)*PI/0.42))*travel
		var ride := (0.5-t/0.58 if t<0.58 else (t-0.58)/0.42-0.5)*27.0*travel
		var arm := 1.0 if j==0 else (0.47 if j==1 else 0.0)
		var a := center+Vector3(11,0,14-j*8)*side
		var k: Vector3 = KNEES[j]*side+Vector3(0,4*lift+arm*rear*14+sin(clock*3+i)*0.8,ride*0.4)
		var foot: Vector3 = FEET[j]*side+Vector3(0,lift*10+arm*rear*29,ride+arm*bite*11)
		foot = foot.lerp(Vector3(12,3,8-j*4)*side,curl)
		k = k.lerp(Vector3(23,10,18-j*12)*side,curl)
		var ankle := k.lerp(foot,0.76)+Vector3(side.x*4,1,1)
		_bone(limbs[i][0],a,k)
		_bone(limbs[i][1],k,ankle)
		_bone(limbs[i][2],ankle,foot)
	mat.set_shader_parameter("flash",flash)
	mat.set_shader_parameter("pulse",rear)
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
