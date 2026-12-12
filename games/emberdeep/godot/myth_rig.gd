extends "res://lord_rig.gd"
const Drawn=preload("res://myth_art.gd")
var club:Node3D
var jaws:=[]
var crown:=[]
var tail:=[]
var grip:Node3D
var beat_time:=-1.
var beat_period:=1.
var last_key:=0.

func _ready():
	super._ready()
	stage.size=Vector2i(192,192)
	stage.get_camera_3d().size=106 if trim=="barrow" else 82

func part(parent:Node3D,id:String,at:Vector3,depth:float,stretch:=Vector3.ONE)->MeshInstance3D:
	var sheet:Dictionary=Drawn.BONES if trim=="barrow" else (Drawn.HELL if trim=="cinderhound" else Drawn.SCALES)
	var key:=id+str(depth)
	if not cache.has(key): cache[key]=_carve(sheet[id],depth,false)
	var obj:=MeshInstance3D.new()
	obj.mesh=cache[key]
	obj.material_override=paint
	parent.add_child(obj)
	obj.position=at
	obj.scale=stretch
	return obj

func _upright():
	if trim=="asp":
		_serpent()
		return
	head.position=Vector3(0,5,8)
	jaws.append(part(head,"jaw",Vector3(0,-2,4),3.7,Vector3(.91,1,1)))
	part(chest,"spine",Vector3(0,4,-3),3,Vector3(1,1.65,1))
	part(chest,"cage",Vector3(0,3,1),6.6,Vector3(1.18,1.19,1))
	part(root3,"hip",Vector3(0,11,-3),4)
	for s in [-1,1]:
		part(chest,"cap",Vector3(10*s,8,1),4.5,Vector3(1.16,1.44,1))
		var upper:=joint(root3,Vector3.ZERO)
		var lower:=joint(root3,Vector3.ZERO)
		var fist:=joint(root3,Vector3.ZERO)
		part(upper,"long",Vector3.ZERO,2.65,Vector3(1.08,1,1))
		for k in [-1,1]:
			part(lower,"long",Vector3(1.45*k,0,0),1.8,Vector3(.64,1,1))
		part(lower,"cuff",Vector3(0,2.3,0),3.6,Vector3(.94,.8,1))
		part(fist,"fist",Vector3.ZERO,3.2,Vector3(.85,1,1))
		arms.append([upper,lower,fist,s])
		if s<0:
			club=joint(fist,Vector3.ZERO)
			part(club,"club",Vector3(0,9,0),5.2)
		var thigh:=joint(root3,Vector3.ZERO)
		var shin:=joint(root3,Vector3.ZERO)
		part(thigh,"long",Vector3.ZERO,2.8)
		part(shin,"long",Vector3.ZERO,2.4)
		var foot:=part(root3,"toe",Vector3.ZERO,4,Vector3(1,.67,1.15))
		legs.append([thigh,shin,foot,s])

func _quadruped():
	chest.position.y=12
	piece(chest,"chest",Vector3(0,1,0),13,Vector3(1.48,1.62,1))
	piece(chest,"mantle",Vector3(0,2,-8),6.5,Vector3(1.18,1.8,1))
	train=joint(chest,Vector3(0,2,-11))
	piece(train,"tail",Vector3(0,-6,0),2)
	part(train,"tailflame",Vector3(0,-14,0),2)
	for s in [-1,1]:
		for pair in [-1,1]:
			var hip:=joint(chest,Vector3(s*6,0,pair*8))
			piece(hip,"boot",Vector3(0,-3,0),3.4,Vector3(1,1.26,1))
			var ankle:=joint(hip,Vector3(0,-6,0))
			piece(ankle,"paw",Vector3(0,-3,.9),3.3,Vector3(.81,1,1))
			legs.append([hip,ankle,s*pair,hip.position])
	for s in [-1,0,1]:
		var neck:=head if s==0 else joint(chest,Vector3.ZERO)
		if s!=0: piece(neck,"face",Vector3(0,4,0),6)
		neck.position=Vector3(s*10,8-5*abs(s),12-4*abs(s))
		neck.scale=Vector3.ONE*(1.-.19*abs(s))
		part(neck,"ruff",Vector3(0,2,-5),5,Vector3(1.25,1.42,1))
		part(neck,"muzzle",Vector3(0,2,6),3.55)
		var jaw:=part(neck,"maw",Vector3(0,-1,6),3.2)
		jaws.append([neck,jaw,neck.position,s])

func _serpent():
	part(chest,"bodice",Vector3(0,5,0),4.2,Vector3(1,1.28,1))
	for j in 14:
		tail.append(part(root3,"coil",Vector3.ZERO,4.2,Vector3.ONE*(1.-.047*j)))
	for s in [-1,1]:
		var arm:=joint(chest,Vector3(s*6,8,0))
		part(arm,"claw",Vector3(0,-6,0),2,Vector3(.93,1.62,1))
		arms.append([arm,s])
		for j in 4:
			var snake:=joint(head,Vector3(s*(3+j*1.25),6-j*2,-2))
			part(snake,"snake",Vector3(0,4,0),1.55,Vector3(.74,1.12,1))
			part(snake,"hood",Vector3(0,8,0),2.4,Vector3(.72,.86,1))
			crown.append([snake,s,j])

func _pose(rows:Array,k:float)->Array:
	k=clampf(k,0.,5.)
	var a:=mini(4,int(k))
	var out:=[]
	for j in rows[0].size():
		out.append(lerpf(rows[a][j],rows[a+1][j],smoothstep(0.,1.,k-a)))
	return out

func _shaft(node:Node3D,a:Vector3,b:Vector3):
	node.position=(a+b)*.5
	node.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(1,(b-a).length()/9.7,1))

func _ape(move:String,key:float,stun:float):
	var sweep:=move=="sweep"
	var pose:=_pose(Drawn.BACKHAND if sweep else Drawn.HAMMER,key)
	var gait:=sin(stride)*speed
	var idle:=sin(clock*2.9)
	var settle:=smoothstep(2.,3.,key)*(1.-smoothstep(4.,5.,key))
	chest.position=Vector3(gait,14.+pose[6]+idle*.35+absf(gait)*.86-stun*4,0)
	chest.rotation=Vector3(float(pose[4])+stun*.38,float(pose[5])*.45+.15*gait,.075*gait)
	head.rotation.x=-chest.rotation.x*.67+idle*.056
	jaws[0].position.y=-2.2-smoothstep(0.,1.7,key)*(1.-smoothstep(2.5,4.,key))*1.9
	for limb in legs:
		var s:int=limb[3]
		var heel:=Vector3(s*5.,2.+maxf(0.,cos(stride)*s)*speed*2.,-3.-s*gait*4)
		var hip:=Vector3(s*4.,11,-3)
		var knee:=(hip+heel)*.5+Vector3(s*1.7,0,4.+stun)
		_shaft(limb[0],hip,knee)
		_shaft(limb[1],knee,heel)
		limb[2].position=heel+Vector3.BACK
	for limb in arms:
		var s:int=limb[3]
		var socket:=chest.transform*Vector3(10*s,8,1)
		var wrist:=Vector3(14.,3.2,11.)
		if s<0: wrist=Vector3(pose[0],pose[1],pose[2])
		wrist.y+=maxf(0.,-cos(stride)*s)*speed*3.
		wrist.z+=s*gait*5.
		var elbow:=(socket+wrist)*.5+Vector3(s*4.,0,-4.5)
		_shaft(limb[0],socket,elbow)
		_shaft(limb[1],elbow,wrist)
		limb[2].position=wrist
	var carry:=1.-smoothstep(0.,1.75,key)+smoothstep(4.,5.,key)
	club.rotation=Vector3(float(pose[3])+.055*settle,float(pose[5])*.93-.98*carry,-.06)

func animate(dt:float,aim:Vector2,walk:float,move:String,key:float,lift:float,stun:float,flash:float,rush:float):
	if trim=="cinderhound":
		super.animate(dt,aim,walk,move,key,lift,stun,flash,rush)
		for dog in jaws:
			var s:int=dog[3]
			var k:=key
			if beat_time>=0:
				k=clampf((beat_time-1.25-(s+1)*beat_period)*4+3,0,5)
			var pose:=_pose(Drawn.HOWL,k)
			dog[0].position=dog[2]+Vector3(0,pose[1]*.3,pose[1])
			dog[0].rotation=Vector3(-pose[0]+.08*sin(clock*3+s),s*.44+.1*sin(clock*2+s),0)
			dog[1].rotation.x=pose[2]
			dog[1].position.y=-.7-pose[2]*4.
		return
	if stage!=null: stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	clock+=dt
	speed=move_toward(speed,walk,dt*6.)
	stride+=dt*speed*6.1
	turn=rotate_toward(turn,atan2(aim.x,aim.y),dt*7.3)
	root3.rotation.y=turn
	root3.position.y=lift
	paint.set_shader_parameter("flash",flash)
	paint.set_shader_parameter("energy",rush+.24*sin(clock*4))
	if trim=="barrow":
		if beat_time>=0:
			key=2.*smoothstep(0.,1.22,beat_time)+smoothstep(1.22,1.55,beat_time)+.85*smoothstep(1.6,2.,beat_time)
		if stun>0 and last_key>2.: key=3.85
		if key<.01 and last_key>2.: key=minf(5.,last_key+dt*3.)
		last_key=key if key<5. else 0.
		_ape(move,key,stun)
		return
	var pose:=_pose(Drawn.PETRIFY,key)
	chest.position.y=13.+.78*sin(clock*3.2)-stun*4
	chest.rotation.x=pose[2]+stun*.41
	head.rotation.y=sin(clock*2.5)*.19
	for j in tail.size():
		var a:=j*.52+clock*.54
		tail[j].position=Vector3(sin(a)*j, maxf(2,11-j*1.6),cos(a)*j*.85)
		tail[j].rotation.y=a
	for limb in arms: limb[0].rotation=Vector3(-pose[0],0,limb[1]*(pose[1]+.2*sin(clock*3)))
	for item in crown:
		var phase:float=clock*3.+item[2]*1.5+item[1]
		item[0].rotation=Vector3(.23+.16*sin(phase),.3*item[1],-item[1]*(.25+.33*item[2]+.13*cos(phase)))
