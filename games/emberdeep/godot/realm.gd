extends "res://dungeon.gd"
# The outer lands share collision, monsters and chest accounting with the keeps.
# Their topology is open terrain, with no dungeon generation, room locks or boss.
const Rift=preload("res://rift.gd")
const LANDS=["Ashen Strand","Pearlwater","The Hungry Wood","Rimeglass Vale","Gilded Meridian","Redwake","Starfall"]
# return, castle, witness, five caches. Pairs below are roads between landmarks.
const POINTS=[
	[32,122,97,22,50,72,23,45,103,87,62,29,132,55,80,120],
	[115,122,50,23,115,70,60,101,30,63,82,55,129,29,27,117],
	[74,122,74,21,25,78,123,84,74,73,26,33,125,33,40,119],
	[31,122,125,22,79,92,106,56,36,67,41,25,78,31,125,117],
	[119,122,80,22,73,65,28,68,127,68,35,29,122,30,48,115],
	[70,122,31,21,125,78,48,83,87,51,28,55,127,25,116,119],
	[77,122,76,22,78,73,22,77,131,74,39,32,116,35,120,115]]
const LINKS=[
	"02 07 23 25 24 47 35 51 46 61",
	"02 03 26 25 37 34 74 45 56 41 51",
	"03 07 72 25 24 43 36 45 46 51 61",
	"04 02 27 73 42 45 56 63 23 31",
	"07 04 73 32 24 35 46 51 61 21",
	"03 07 72 32 35 54 42 26 64 51",
	"03 07 74 02 32 24 35 46 25 26 51 61"]
var returning:=false
var road:={}
var ground:Image

func setup()->void:
	_rng.seed=seed_n
	_add=CanvasItemMaterial.new()
	_add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	_glow=_soft_dot(12)
	W=154
	H=144
	last_hall=7
	grid.resize(W*H)
	grid.fill(0)
	for i in 8:
		var arr:Array=POINTS[domain]
		var p:=Vector2i(arr[i*2],arr[i*2+1])
		rooms.append(Rect2i(p-Vector2i(10,10),Vector2i(21,21)))
		if i>=3: vaults.append(i)
		var radius:=17.+3.*sin(domain+i*3.5)
		for x in range(-23,24):
			for y in range(-23,24):
				var v:=Vector2(x,y)
				var a:=v.angle()
				var r:=radius+sin(3*a+i)*2+cos(7*a+domain)*1.5+sin(11*a+i)*.8
				if v.length()<=r: _dig(p.x+x,p.y+y)
	door_col=_mid(0).x
	for pair in LINKS[domain].split(" "):
		var a:=Vector2(_mid(int(pair[0])))
		var b:=Vector2(_mid(int(pair[1])))
		var n:=ceili(a.distance_to(b)*1.6)
		for j in n+1:
			var u:=j/float(n)
			var pos:=a.lerp(b,u)+(b-a).normalized().orthogonal()*sin(PI*u)*4.*sin(int(pair)+domain)
			var radius:=5.7+1.7*cos(j*.14+domain)
			for x in range(-8,9):
				for y in range(-8,9):
					var tile:=Vector2i(pos.round())+Vector2i(x,y)
					var dist:=Vector2(tile).distance_to(pos)
					if dist<radius: _dig(tile.x,tile.y)
					if dist<2.6: road[tile]=maxf(road.get(tile,0.),1.-smoothstep(.8,2.6,dist))
	var keep:=_mid(1)
	for y in range(0,keep.y):
		for x in range(keep.x-13,keep.x+14):
			grid[y*W+x]=0
	ground=Image.create(W,H,false,Image.FORMAT_RGBA8)
	var reachable:=_reach({})
	for y in H:
		for x in W:
			var v:=Vector2i(x,y)
			if not reachable.has(v): grid[y*W+x]=0
			ground.set_pixel(x,y,Color(grid[y*W+x],road.get(v,0.),0.))
	actors=Node2D.new()
	actors.y_sort_enabled=true
	actors.position=-position
	add_child(actors)
	_surface()
	_garden()
	_bodies=StaticBody2D.new()
	_bodies.collision_layer=1
	_bodies.collision_mask=0
	add_child(_bodies)
	_walls()
	var gate:=Rift.new()
	gate.index=domain
	gate.active=false
	gate.position=room_centre(0)
	add_child(gate)
	var flare:=Color(Abyss.Flames[domain])
	for i in 3: lights.append([room_centre(i),230.,flare.lightened(.25),.64,.15])
	for i in range(3,8):
		_chest(room_centre(i),100+i,false)
		for j in 3:
			var at:=room_centre(i)+Vector2.from_angle(TAU*j/3.)*112
			var k:=(domain+i+j)%3
			var e=_foe(Abyss.Mark.HOST[k],at,level+j,false)
			Abyss.Mark.mark(e,k,false)
			if j==0: _affix(e,1+domain/4)
	_make_dark()
	add_child(Vista.new())

func _plant(group:String,i:int,at:Vector2,width:float):
	var spr:=Sprite2D.new()
	spr.texture=Rift.tile(group,i)
	spr.centered=false
	var sz:=spr.texture.get_size()
	spr.offset=Vector2(-sz.x*.5,-sz.y)
	spr.scale=Vector2.ONE*width/sz.x
	spr.position=at+position
	actors.add_child(spr)

func _garden():
	_plant("CASTLES",domain,room_centre(1)+Vector2(0,24),680)
	_plant("GROVES",14,room_centre(2),130)
	for side in [-1,1]:
		_plant("GROVES",15,room_centre(1)+Vector2(121*side,56),80)
		_plant("GROVES",2*domain,room_centre(1)+Vector2(331*side,74),180)
		_plant("GROVES",2*domain+1,room_centre(2)+Vector2(145*side,17),114)
		for x in [4,10,11]:
			var q:=_mid(1)+Vector2i(side*x,2)
			grid[W*q.y+q.x]=0
		var v:=_mid(2)+Vector2i(side*5,0)
		grid[W*v.y+v.x]=0
	var used:={}
	for j in 1850:
		var q:=Vector2i(_rng.randi_range(1,W-2),_rng.randi_range(1,H-2))
		if not is_floor(q.x,q.y) or road.has(q) or used.has(q): continue
		var ok:=true
		for k in 8:
			if q.distance_to(_mid(k))<(13 if k==1 else 6): ok=false
		if not ok: continue
		var tall:=_rng.randf()>.47
		var at:=(Vector2(q)+Vector2(.5,.8))*T
		_plant("GROVES",2*domain+(0 if tall else 1),at,_rng.randf_range(117,184) if tall else _rng.randf_range(59,113))
		grid[W*q.y+q.x]=0
		for x in range(-2,3):
			for y in range(-2,3): used[q+Vector2i(x,y)]=true

func entry()->Vector2:
	return room_centre(1 if returning else 0)+Vector2(0,108)

func at_exit(p:Vector2)->bool:
	return p.distance_to(room_centre(0))<34.

func lantern_passage()->bool:
	return false

func shade(at:Vector2,lit:bool)->void:
	super.shade(at,lit)
	_dmat.set_shader_parameter("ambient",Vector3(.84,.82,.91))

func unlocked()->bool:
	return main.fireside.known("rift%d_witness"%domain)

func step(p:Vector2)->String:
	_collect(p)
	if p.distance_to(room_centre(0))<85.: return "Step through the rift to return home"
	if unlocked(): return "Castle   ·   Red marker   "+main._dir_words(room_centre(1)-p)
	return "Find the witness   ·   Blue stone   "+main._dir_words(room_centre(2)-p)

func _surface():
	_floor=Node2D.new()
	_floor.z_index=-2
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=SOIL
	var fields:=Rift.tile("FIELDS",domain) as AtlasTexture
	mat.set_shader_parameter("land",ImageTexture.create_from_image(ground))
	mat.set_shader_parameter("fields",fields.atlas)
	mat.set_shader_parameter("cell",Vector2(domain%2,domain/2))
	mat.set_shader_parameter("edge",Color(Abyss.Flames[domain]))
	_floor.material=mat
	_floor.draw.connect(func(): _floor.draw_rect(Rect2(0,0,W*T,H*T),Color.WHITE))
	add_child(_floor)

const SOIL="""
shader_type canvas_item;
uniform sampler2D land : filter_linear, repeat_disable;
uniform sampler2D fields : source_color, filter_linear, repeat_disable;
uniform vec2 cell;
uniform vec4 edge : source_color;
varying vec2 tile;
void vertex(){ tile=VERTEX/32.0; }
void fragment(){
	vec2 p=floor(tile*16.0)/16.0;
	vec2 uv=p/vec2(textureSize(land,0));
	vec2 f=mix(vec2(.03),vec2(.97),abs(fract(p/19.)*2.-1.));
	vec3 base=texture(fields,(cell+f)/vec2(2.,4.)).rgb;
	vec3 road=texture(fields,(vec2(1,3)+f)/vec2(2.,4.)).rgb;
	vec2 info=texture(land,uv).rg;
	float grit=(base.r+road.r-1.)*.23;
	float weight=info.x+grit;
	vec3 col=mix(base,road*.78+base*.22,smoothstep(.06,.93,info.y+grit)*.79);
	if(weight<.48){
		float above=texture(land,uv-vec2(0.,.005)).r;
		float bottom=texture(land,uv-vec2(0.,.010)).r;
		if(max(above,bottom)<.49) discard;
		col=mix(vec3(.05,.028,.09),base*.48,above)*(.9+.17*sin(p.x*6.));
	}else if(weight<.64){col=mix(col,edge.rgb,.46);}
	COLOR=vec4(col,1.);
}
"""
