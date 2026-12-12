extends Node
## The simulation owns the clock. This renderer reads its phase, saved fires and
## the eight named shards. There is no parallel clock and no ninth Crown shard.
var m
var recovery:=0.
var _loaded:=false
var _ribbon:ColorRect
var _rays:ShaderMaterial
var _glints:ShaderMaterial
var _garden
var _cell:=Vector2i(-99999,-99999)
var _age:=-1
var _weather:=1.
var _variants:={}
var _flower_ids:={}
const ENDINGS:=["","dawn","crowned","hearths","twins"]

func tint(base:Color,night:float)->Color:
	var day:=1.-night
	var dusk:=4.*day*night
	var shade:=Color("3d457d")
	var amber:=Color("d09569").lerp(Color("ffe6b6"),recovery)
	match m.lamps.ending:
		"dawn": return Color("576799").lerp(Color("fffdf8"),day).lerp(Color("ffac74"),dusk*.60)
		"twins": return Color("48708b").lerp(Color("fbfff8"),day).lerp(Color("ffc989"),dusk*.50)
		"hearths": return Color("35355b").lerp(Color("d1b0a3"),day).lerp(Color("fe9764"),dusk*.45)
		"crowned": return Color("652f52").lerp(Color("ff8764"),day).lerp(Color("ff583b"),dusk*.36)
	return shade.lerp(Color("53639a"),recovery).lerp(amber,day).lerp(base,.14).lerp(Color("eb908a"),dusk*.25)

func setup(host):
	m=host
	_rays=m._shader(AIR)
	m.world.add_child(m._world_sprite(_rays,42))
	_glints=m._shader(WATER)
	var ground:ShaderMaterial=m.world._ground.material
	if ground:
		_glints.set_shader_parameter("land",ground.get_shader_parameter("terrain"))
		_glints.set_shader_parameter("dimensions",m.size_tiles)
		m.world.add_child(m._world_sprite(_glints,-8))
	_garden=Meadow.new()
	m.world._cover_layer.add_child(_garden)
	for i in m.world.pieces.size():
		var piece:Dictionary=m.world.pieces[i]
		if piece.name in ["b_fern_0","b_flowers_0","c_grass_0","c_swampgrass_1","c_snowgrass_0"]:
			_flower_ids[piece.name]=i
	_ribbon=ColorRect.new()
	_ribbon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_ribbon.material=m._shader(HORIZON)
	_ribbon.position=Vector2(12,37)
	_ribbon.size=Vector2(362,63)
	var hud=m._hud.get_parent()
	hud.add_child(_ribbon)
	hud.move_child(_ribbon,m._hud.get_index())
	tick(0.)

func tick(dt:float):
	var mode:=ENDINGS.find(m.lamps.ending)
	var goal:=float(m.lamps.count)/8.
	if mode in [1,4]: goal=1.
	if mode==2: goal*=.42
	recovery=move_toward(recovery,goal,dt*.11) if _loaded else goal
	_loaded=true
	var density:=float({"storm":.18,"rain":.40,"fog":.30,"ash":.46}.get(m.play.weather.kind,1.))
	_weather=move_toward(_weather,density,dt*.75)
	var night:float=m._sky()[1]
	var dawn:=1.-smoothstep(.008,.11,absf(m.day_t-.27))
	var out:bool=not m.indoors()
	_ribbon.visible=(out or (m._in_city and m._city_id!="lumen" and m._room==null)) and not m._big_map and not m._show_info and not m.play.menu_open() and not m.combat.in_fight() and (m.touch==null or not m.touch.active)
	var state:=Vector4(m.day_t,night,recovery,float(mode))
	for mat in [_rays,_glints,_ribbon.material]:
		mat.set_shader_parameter("sky",state)
		mat.set_shader_parameter("clear_air",_weather)
	_ribbon.material.set_shader_parameter("sparks",m.lamps.count)
	m._dark_mat.set_shader_parameter("restored",recovery)
	m._dark_mat.set_shader_parameter("gleam",dawn*.12)
	m._dark_mat.set_shader_parameter("true_day",mode in [1,4])
	if out:
		var age:=roundi(recovery*8.)
		var cell:=Vector2i((m.cam.position/160.).floor())
		_garden.visible=m.cam.zoom.x>=.85
		if _garden.visible and (_cell!=cell or _age!=age):
			_cell=cell
			_age=age
			grow(cell,age)

class Meadow extends Node2D:
	var plants: Array=[]
	func _draw():
		for p in plants: draw_texture_rect(p[0],p[1],false,p[2])

# Each coordinate has a stable germination threshold. Keep the same clusters
# when crossing chunk boundaries, travelling or resuming from a save.
func grow(cell:Vector2i,age:int):
	_garden.plants.clear()
	_garden.queue_redraw()
	if age==0: return
	var rng:=RandomNumberGenerator.new()
	for y in range(cell.y-5,cell.y+6):
		for x in range(cell.x-8,cell.x+9):
			rng.seed=hash(Vector2i(x,y))
			if rng.randi_range(1,8)>age: continue
			var at:=Vector2(x+rng.randf(),y+rng.randf())*160.
			var biome:String=m.world.biome_at(at)
			if biome not in ["grass","forest","swamp","snow"]: continue
			for i in rng.randi_range(3,7):
				var p:=at+Vector2(rng.randf_range(-32,32),rng.randf_range(-21,21))
				if m.world.is_blocked(p) or m.world.on_road(p) or m.world.biome_at(p)!=biome: continue
				var pic:String="b_flowers_0" if i%2==0 else ("b_fern_0" if i==1 else "c_grass_0")
				if biome=="snow": pic="c_snowgrass_0"
				elif biome=="swamp" and i%2==1: pic="c_swampgrass_1"
				if not _flower_ids.has(pic): continue
				var id:int=_flower_ids[pic]
				var v:=rng.randi_range(0,m.world.pieces[id].variants.size()-1)
				var tex:Texture2D=m.world._atlas_tex(id,v)
				var size:=tex.get_size()*rng.randf_range(.82,1.28)
				var hue:=Color(1.22,1.25,1.08) if pic!="b_flowers_0" else Color(1.76,1.50,1.2)
				_garden.plants.append([tex,Rect2((p-size*Vector2(.5,1.)).round(),size),hue])

const BASE_SHADER:="""shader_type canvas_item;
uniform vec4 sky;
uniform float clear_air;
float grain(vec2 p) {
	vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
vec3 aurora(vec2 uv,float t) {
	float a=sin(uv.x*6.+t*.34)*.060+sin(uv.x*14.-t*.46)*.028;
	float p=uv.y-.125-a;
	float ribbon=exp(-abs(p)*30.)+.43*exp(-abs(p+.08)*22.);
	float threads=.74+.14*sin(uv.x*206.+t)+.12*cos(uv.x*337.-t*2.);
	return mix(vec3(.08,1.,.83),vec3(.66,.27,.99),.5+.5*cos(uv.x*8.+t*.36))*ribbon*threads;
}
"""
const AIR:=BASE_SHADER+"""
render_mode blend_add;
void fragment(){
	vec2 uv=SCREEN_UV;
	float time=TIME;
	float day=1.-sky.y;
	float dawn=1.-smoothstep(.0,.11,abs(sky.x-.27));
	float edge=1.-smoothstep(.0,.77,uv.y);
	float dir=mix(.46,-.52,smoothstep(.25,.77,sky.x));
	float axis=uv.x+uv.y*dir+sin(time*.12)*.04;
	float shaft=.5+.22*sin(axis*31.)+.23*sin(axis*53.+time*.13)+.14*sin(axis*108.);
	float veil=edge*(.25+shaft*shaft);
	vec3 gold=(sky.w==2.)? vec3(1.,.16,.055):mix(vec3(1.,.55,.19),vec3(1.,.91,.65),sky.z);
	vec3 light=gold*veil*day*(.10+.07*sky.z);
	light+=vec3(1.,.54,.24)*dawn*edge*(.16+.13*shaft);
	if(sky.w==4.) light+=aurora(uv,time)*.34*sky.y;
	if(sky.w==2.) light+=gold*.12*edge;
	if(sky.w==0. && dawn>.0) light+=aurora(uv,time)*vec3(.36,.12,.16)*dawn;
	COLOR=vec4(light*clear_air,1.);
}
"""
const WATER:=BASE_SHADER+"""
uniform sampler2D land:filter_nearest,repeat_disable;
uniform vec2 dimensions;
void fragment(){
	vec4 tile=texture(land,UV)*255.;
	float cover=0.;
	vec3 tint=vec3(0.);
	if(tile.r<1.5 && tile.b<1.5){
		vec2 p=floor(UV*dimensions*32.);
		vec2 uv=SCREEN_UV;
		float w=sin(p.y*.98+TIME*2.+sin(p.x*.064))*.06+sin(.23*p.y+TIME)*.07;
		float track=uv.x-.5+.28*cos(sky.x*6.283-1.57)+w;
		float glints=pow(max(0.,cos(.18*p.y+TIME*1.7+sin(p.x*.03+p.y))),5.);
		cover=exp(-abs(track)*10.)*(.13+glints*.63);
		tint=mix(vec3(1.,.79,.38),vec3(.65,.82,1.),sky.y);
		if(sky.w==0. || sky.w==3.) cover*=.12+.48*sky.z;
		if(sky.w==2.) tint=vec3(1.,.19,.08);
		if(sky.w==4.) {
			tint+=aurora(vec2(uv.x,uv.y*.3+w),TIME)*sky.y;
			cover+=.22*sky.y*glints;
		}
	}
	COLOR=vec4(tint,cover*clear_air);
}
"""

# A wide pixel diorama below the clock. The eight motes stay separate until
# the player actually restores the sun. Stars follow the existing clock.
const HORIZON:=BASE_SHADER+"""
uniform int sparks;
void fragment(){
	vec2 p=floor(UV*vec2(181.,32.));
	vec2 uv=p/vec2(181.,32.);
	float n=sky.y;
	float dusk=n*(1.-n)*4.;
	vec3 top=mix(vec3(.36,.16,.27),vec3(.24,.4,.63),sky.z);
	vec3 horizon=vec3(1.,.65,.32);
	bool whole=sky.w==1. || sky.w==4.;
	if(whole){top=vec3(.06,.36,.73);horizon=vec3(.8,.98,1.);}
	if(sky.w==2.){top=vec3(.26,.02,.17);horizon=vec3(1.,.22,.045);}
	if(sky.w==3.){top=vec3(.19,.10,.25);horizon=vec3(.89,.46,.32);}
	top=mix(top,vec3(.042,.048,.17),n);
	horizon=mix(horizon,vec3(.24,.21,.52),n);
	horizon=mix(horizon,vec3(1.,.46,.16),dusk*.9);
	float t=TIME;
	vec3 c=mix(top,horizon,min(1.,uv.y*1.47));
	if(grain(p)>.985) c+=vec3(.84,.95,1.)*n*(.73+.24*sin(p.x+t*1.6));
	if(sky.w==4.) c+=aurora(vec2(uv.x,uv.y*.5),t)*n;
	float x=smoothstep(.205,.8,sky.x);
	vec2 core=vec2(43.+x*87.,18.-8.*sin(x*3.14159));
	float r=length(core-p);
	vec3 fire=vec3(1.,.82,.38);
	if(sky.w==2.) fire=vec3(1.,.13,.03);
	if(whole || sky.w==2.){
		float sun=(sky.w==2.?1.:1.-n);
		c+=fire*(.70*exp(-r*.17)+.16*exp(-r*.05))*sun;
		if(r<=5.3) c=mix(c,whole?vec3(1.,1.,.87):vec3(1.,.36,.18),sun);
	}else{
		for(int i=0;i<8;i++){
			if(i>=sparks) break;
			float a=float(i)*.7854+t*.08;
			vec2 star=core+vec2(cos(a),sin(a))*7.;
			vec2 d=abs(p-floor(star));
			c+=fire*(.3*exp(-length(d)*.6)+step(d.x+d.y,1.))*(1.-.58*n);
		}
	}
	if(n>.01 && sky.w!=2.){
		vec2 d=p-vec2(83.,9.);
		if(length(d)<4.8 && length(d+vec2(-2.,1.))>4.) c=mix(c,vec3(.9,.97,1.),n);
	}
	float haze=sin(uv.y*57.+sin(uv.x*6.+t*.08))*sin(uv.x*26.+uv.y*10.+t*.18);
	if(haze>.47) c=mix(c,horizon,.33);
	c=mix(c,vec3(.23,.21,.29),.66*(1.-clear_air));
	float peaks=abs(fract(uv.x*3.+.17)-.5)*13.+sin(p.x*.41)*1.2;
	if(p.y>14.+peaks) c=mix(c,vec3(.19,.13,.27),.57);
	if(p.y>19.+4.*sin(p.x*.13)+2.*sin(p.x*.24)) c=mix(top,vec3(.12,.06,.16),.6);
	float wall=22.+2.*sin(p.x*.11);
	float tower=abs(p.x-137.);
	float spire=min(abs(p.x-129.),abs(p.x-145.));
	float keep=min(tower<4.?5.+tower*2.:40.,spire<3.?10.+spire*2.:40.);
	float trees=24.+floor(grain(vec2(p.x,0.))*4.)+sin(p.x*.09)*3.;
	if(p.y>trees || p.y>=keep || (tower<=13. && p.y>wall-3.+mod(p.x,2.))){
		c=vec3(.063,.042,.113);
		if(tower<10. && mod(p.x,4.)==1. && mod(p.y,4.)<2. && p.y>13. && p.y<23.) c=mix(c,fire,.37+.52*n);
		if(sky.w==3. && grain(p)>.85) c=fire;
	}
	float edge=smoothstep(0.,.055,UV.x)*(1.-smoothstep(.89,1.,UV.x));
	COLOR=vec4(c,.96*edge*(1.-smoothstep(.79,1.,UV.y))*smoothstep(.0,.08,UV.y));
}
"""
