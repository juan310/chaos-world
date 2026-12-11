extends "res://lord_rig.gd"
## Hoarwing. Pivot the neck, not the breath lane. A long curling tail and
## paired wing spars follow the silhouette of assets/dragon_hoarwing.png.
var neck:Node3D
var chin:Node3D
var links: Array=[]
var fold:=0.0
var cry:=0.0
var stride_amount:=0.0
var tip: Node3D

func _quadruped() -> void:
	stage.size=Vector2i(192,192)
	stage.get_camera_3d().size=100
	chest.position.y=13
	piece(chest,"chest",Vector3(0,1,0),12,Vector3(1.05,1.68,1.06))
	piece(chest,"scale",Vector3(0,2,7),6,Vector3(1.35,1.8,1.1))
	for j in 4:
		piece(chest,"drakehorn",Vector3(0,9,5-j*4),1.3,Vector3(.55,.92-j*.13,.9)).rotation.x=-.64
	neck=joint(chest,Vector3(0,5,7))
	piece(neck,"scale",Vector3(0,4,0),4.3,Vector3(1.14,1.57,1)).rotation.x=-.25
	piece(neck,"scale",Vector3(0,12,.45),3.65,Vector3(.84,1.38,1)).rotation.x=.39
	head.reparent(neck,false)
	head.position=Vector3(0,13,5)
	head.scale=Vector3(.77,.77,.94)
	ink.r=Color("ff313a")
	ink.w=Color("d8fdff")
	piece(head,"drakejaw",Vector3(0,2,7),4.5)
	chin=joint(head,Vector3(0,1,3))
	piece(chin,"snout",Vector3(0,-.95,4),4.6,Vector3(.74,.39,1)).rotation.z=PI
	tip=joint(head,Vector3(0,1,10))
	for s in [-1,1]:
		var pupil:=piece(head,"iris",Vector3(s*5.35,3.1,3.5),.66,Vector3(.71,.77,.78))
		pupil.rotation.y=s*1.03
		var horn:=piece(head,"drakehorn",Vector3(s*4,10,-6),1.75,Vector3(.62,1.65,.9))
		horn.rotation=Vector3(-.98,0,-s*.26)
		for k in 3:
			piece(head,"stone",Vector3(s*6,4-k*2.2,-3),1.7,Vector3(.6,1,1)).rotation=Vector3(-1.9,0,-s*.8)
		var wing:=joint(chest,Vector3(s*4,5,-2))
		var sail:=piece(wing,"wingweb",Vector3(s*14,10,-6),.88,Vector3(.67,1.04,1))
		sail.rotation.z=-s*.28
		piece(wing,"webspike",Vector3(s*13,21,-6),1.1,Vector3(.5,.84,.78)).rotation.z=-s*.93
		piece(wing,"webspike",Vector3(s*21,8,-6),1.1,Vector3(.55,1.44,.86)).rotation.z=s*.63
		piece(wing,"rib",Vector3(s*7,10,-5),1.22,Vector3(.63,1.15,1)).rotation=Vector3(-.4,0,-s*.59)
		wings.append([wing,s])
		ink.d=Color("36557c")
		ink.x=Color("1e2b48")
		for pair in [-1,1]:
			var hip:=joint(chest,Vector3(s*5,0,pair*7))
			piece(hip,"boot",Vector3(0,-3,0),3.2,Vector3(1.03 if pair<0 else .82,1.39,1.04))
			var foot:=joint(hip,Vector3(0,-6,0))
			piece(foot,"paw",Vector3(0,-3.8,1),3.35,Vector3(.76,1.1,1))
			legs.append([hip,foot,s*pair,hip.position])
	var parent:=chest
	for i in 8:
		var link:=joint(parent,Vector3(0,1,-9) if i==0 else Vector3(0,0,-4.1))
		var girth:=.89-i*.097
		piece(link,"scale",Vector3(0,0,-1.9),4*girth,Vector3(girth,.68,girth)).rotation.x=PI/2
		piece(link,"drakehorn",Vector3(0,4*girth,-2),1,Vector3(.39,.45*girth,.7)).rotation.x=-.81
		links.append(link)
		parent=link

func animate(_dt:float,_aim:Vector2,_walk:float,_move:String,_key:float,_lift:float,_stun:float,_flash:float,_rush:float) -> void:
	pass # This stage is driven by the drake states below.

func play_pose(b,dt:float,walking:bool) -> void:
	stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	clock+=dt
	var asleep:bool=b.state in ["sleep","curl","topple"]
	var casting:bool=b.state=="act"
	var rear:float=clampf(b._st/b._tell_time(),0,1) if b.state=="tell" else 0.0
	fold=move_toward(fold,1 if asleep else 0,dt*1.8)
	cry=move_toward(cry,1.0 if casting or b.state=="roar" else rear*.38,dt*7)
	var goal:float=b._face*1.23
	turn=rotate_toward(turn,goal,dt*6.8)
	root3.rotation.y=turn
	stride_amount=move_toward(stride_amount,1 if walking else 0,dt*5)
	stride+=dt*6.4*stride_amount
	var beat:=sin(clock*2.2)
	chest.position.y=13+.43*beat-4.2*fold+rear*1.3
	chest.rotation.x=-.1*rear+.08*cry+.04*beat
	chest.rotation.z=lerpf(chest.rotation.z,.87 if b.state=="topple" else 0.0,minf(1,dt*5))
	neck.rotation.x=.1+1.19*fold-.31*rear+.13*cry
	neck.rotation.y=.10*sin(clock*1.2)-1.14*fold
	head.rotation.x=.11+cry*.21-neck.rotation.x*.52
	head.rotation.y=.12*sin(clock*.86)-fold*.85
	chin.rotation.x=.14+cry*.72
	for data in legs:
		var lift:float=maxf(0,cos(stride)*data[2])*stride_amount
		var lean:float=.36*sin(stride)*stride_amount*data[2]
		data[0].rotation.x=lean+.62*fold+.2*lift
		data[1].rotation.x=-.89*fold-.48*lift
		data[0].position=data[3]+Vector3(0,fold*2.8+lift*1.7,0)
	for data in wings:
		var s:int=data[1]
		data[0].rotation=Vector3(-.3+.15*rear-.72*fold,s*(.82+.4*fold-.24*cry),s*(.21+.11*beat+.28*rear+.43*cry*sin(14*clock)-.7*fold))
	for i in links.size():
		var sweep:float=sin(b._st*PI/b.MOVES.tail[1]) if casting and b._move=="tail" else 0.0
		links[i].rotation.y=.075*sin(clock*2-i*.41)+fold*.35+.36*sweep
		links[i].rotation.x=-.34 if i==0 else (.04 if i<4 else .23)
	paint.set_shader_parameter("flash",b._flash)
	paint.set_shader_parameter("energy",cry)
