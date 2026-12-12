extends "res://city.gd"
const Chart=preload("res://bell_chart.gd")
const Ink=preload("res://bell_ink.gd")
const SHOALS=[Vector2(33,42),Vector2(63,42),Vector2(48,52)]
var tide_wall:StaticBody2D
var clocks:Array=[]
var gears:Array=[]
var pearls:Array=[]
var pennant:Sprite2D
var chart:Control
var steel:Label
var trial:=-1
var elapsed:=0.0
var now_t:=0.0
var bobbers:Array=[]
var ripples:Sprite2D
var _dial:Sprite2D
var _face:Sprite2D

func _town(m): return m.bell
func _sheet(m)->Array: return [m._under_atlas,m._under_rects]
func label()->String: return "Bellwater  /  The Clock Isles"

func _data():
	W=96
	H=80
	ARRIVE=Vector2(48,71)
	HOME_WORDS="a canal house"
	WINDOW=Color("ffb961")
	DUMMIES=[]
	SPOTS={}
	POINTS=[[47.8,75.5,"ferry","Sail back"],[48,21.1,"npc:ness","Tide Clock"],[44,66.3,"log","Read the harbour log"]]
	BUILDINGS=[
		["u_court",48,20,"beacon","Tide Clock"],["u_spire",40,18,"ebb","Ebb Tower"],["u_spire",56,18,"flood","Flood Tower"],
		["u_house_a",20,17,"house",""],["c_house_e",28,17,"house",""],
		["c_house_e",68,17,"house",""],["u_house_c",76,17,"house",""],
		["c_smithy",12,39,"smith","West Kilns"],["u_house_c",24,39,"house",""],
		["u_gazebo",41,39,"",""],["u_gazebo",55,39,"",""],
		["u_house_d",72,39,"house",""],["c_bakery",84,39,"bakery","Saltcrust Bakery"],
		["u_boathouse",16,64,"house",""],["c_shop",24,64,"market","Net Market"],
		["u_house_a",35,64,"house",""],["u_house_c",61,64,"house",""],
		["c_inn",72,64,"inn","The Drift Inn"],["c_house_a",82,64,"house",""]]
	PROPS=[
		["c_ship",37.8,76,"sea"],["u_barge",57,75,"sea"],["c_crates",43,68,"prop"],["c_board",44,65.8,"post"],
		["c_crates",52,68,"prop"],["c_boat",54,70.6,"sea"],["u_boat",11,29,"sea"],
		["c_stall_b",28.8,65,"big"],["u_stall_a",19.6,65,"big"],["c_cafe",65,66,"prop"],
		["c_stall_a",41,63,"big"],["u_stall_b",55,63,"big"],
		["u_fountain",48,39,"big"],["c_bench",43,44.5,"prop"],["c_bench",53,44.5,"prop"],
		["u_boat",71,29,"sea"],["c_boat_b",13,53,"sea"],["u_barge",84,53,"sea"],
		["u_cart",7,43,"prop"],["c_rack",9,40.5,"prop"],["u_brazier",14.5,40.6,"post"],
		["u_lamp_b",21,40,"post"],["c_crates",27.2,45,"prop"],["c_statue",88,37,"big"],
		["u_table",86,45,"prop"],["c_bench",81,45,"prop"],["u_board",52,46,"post"],
		["c_boat_b",31,29,"sea"],["c_boat_b",62,29,"sea"],["u_boat",92,45,"sea"]]
	for x in [14,31,36,60,65,82]:
		PROPS.append(["c_tree_blossom",x,18.2,"tree"])
		PROPS.append(["u_flowerbed",x,19.0,"prop"])
	for x in [14,22,36,60,74,82]:
		PROPS.append(["u_tree_teal",x,10,"tree"])
	for x in [43,53]:
		PROPS.append(["u_statue",x,21.4,"big"])
		PROPS.append(["u_lamp",x,22.3,"post"])
	for x in [7,15,21,27,38,44,52,58,69,75,81,89]:
		PROPS.append(["u_tree_gold" if x<30 else "c_tree_blossom",x,34.5,"tree"])
	for x in [69,73,83,89]:
		PROPS.append(["u_tree_gold",x,47,"tree"])
		PROPS.append(["c_flowerbed",x,47.7,"prop"])
	for x in [11,20,30,39,57,65,78,85]:
		PROPS.append(["c_tree_cypress",x,61,"tree"])
	for x in [41,55]:
		PROPS.append(["u_tree_glow",x,58,"tree"])
		PROPS.append(["u_banner",x,45,"post"])
	for x in [18,48,78]:
		for y in [24,32,48,56]:
			for dx in [-2.35,2.35]:
				PROPS.append(["u_lamp_c",x+dx,y+.25 if y!=48 else y-.15,"post"])
	for x in [45.3,50.7]:
		for y in [70,73,76]: PROPS.append(["c_post",x,y,"post"])
		PROPS.append(["c_lamp",x,69,"post"])
	for at in [[11,48],[14,48],[24,48],[27,48],[39,48],[57,48],[69,48],[73,48],[84,48],[87,48],[6,31],[90,31],[30,24],[66,24],[40,24],[56,24]]:
		PROPS.append(["c_post",at[0],at[1]+.7,"post"])
	for at in [[6,47],[27,47],[37,47],[59,47],[70,39],[85,47],[17,19],[22,19],[74,19],[80,19]]:
		PROPS.append(["c_planter",at[0],at[1],"prop"])
	for x in [29,37,59,67]:
		for y in [40,44]: PROPS.append(["u_lamp",x,y,"post"])
	PEOPLE=[
		["ora","sailor","c",49.3,69,"npc:ora","Talk to Ora / ferry",0,0,false],
		["ness","keeper","c",50,21.5,"npc:ness","Talk to Ness",0,0,false],
		["fen","courier","c",48,42,"npc:fen","Talk to Fen / relay",0,0,false],
		["ril","lakefisher","c",39,46.5,"npc:ril","Talk to Rill / tide pearls",0,0,false],
		["toll","child","c",25,66,"npc:toll","Talk to Toll",2,48,true],
		["dara","deepwatch","c",18,22,"npc:dara","Talk to Dara",0,47,false,[[18,22],[78,22]]],
		["","deepwatch","c",18,47,"watch","Harbour watch",0,46,false,[[18,47],[18,22]]],
		["","sunguard","c",78,47,"watch","Harbour watch",0,50,false,[[78,47],[78,22]]],
		["","tenant","c",33,42,"gossip","Dock worker",0,41,false,[[13,42],[38,42]]],
		["","gardener","c",78,42,"gossip","Gardener",0,36,true,[[55,42],[86,42]]],
		["","sailor","c",15,67,"gossip","Sailor",0,39,false,[[15,67],[42,67]]],
		["","courier","c",48,62,"gossip","Courier",0,71,false,[[48,66],[48,41]]]]
	for at in [[11,45],[22,44],[72,44],[86,42],[27,21],[66,21],[72,66],[79,66],[55,67],[34,66],[19,66],[40,24]]:
		PEOPLE.append(["",["clerk","veiled","juggler","chef","sergeant","tenant"][PEOPLE.size()%6],"c",at[0],at[1],"gossip","Talk",1.7,35,PEOPLE.size()%3==0])
	LINES={"watch":["We take the bridges when the sand goes under."],"gossip":["You can hear the bell underwater, even now.","Fen runs the bridges in a single breath. Or so Fen says.","I saw a wheel in the sand just west of the ferry bridge.","They still make good steel at the West Kilns."]}

func _plan():
	_g.resize(W*H)
	_g.fill("w".unicode_at(0))
	for q in Chart.QUAYS: _fill(q[0],q[1],q[2],q[3],"p")
	for r in [[14,7,81,18],[67,32,90,47],[10,56,85,62],[37,32,58,39]]:
		_fill(r[0],r[1],r[2],r[3],"g")
	_fill(34,10,61,23,"z")
	_fill(5,32,27,39,"b")
	_fill(37,35,58,47,"z")
	_fill(66,40,89,43,"p")
	_fill(14,21,81,23,"p")
	for x in [18,48,78]:
		_fill(x-2,21,x+1,68,"p")
	_fill(63,58,85,65,"b")
	_fill(46,56,49,68,"z")
	for r in Chart.BRIDGES: _fill(r[0],r[1],r[2],r[3],"d")
	for r in Chart.BEDS: _fill(r[0],r[1],r[2],r[3],"s")

func _ground()->Dictionary:
	var t:=super._ground()
	for k in ["p","z","g","b","s","w"]:
		var img:=_img_of(main._city_atlas)
		var r:Array=main._city_rects["g_c_"+{"p":"paving","z":"plaza","g":"grass","b":"brick","s":"sand","w":"water"}[k]]
		t[k]=img.get_region(Rect2i(r[0],r[1],r[2],r[3]))
	t.d=Ink.plank()
	return t

func _tile(im:Image,dst:Vector2i,x:int,y:int,c:String,tex:Dictionary):
	if c!="d":
		super._tile(im,dst,x,y,c,tex)
		return
	im.blit_rect(tex.d,Rect2i(0,0,32,32),dst)
	for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if gat(x+dir.x,y+dir.y)!="w": continue
		var size:=Vector2i(5,32) if dir.x else Vector2i(32,5)
		var pos:=dst+Vector2i(maxi(0,dir.x)*27,maxi(0,dir.y)*27)
		im.fill_rect(Rect2i(pos,size),Color("482334"))
		im.fill_rect(Rect2i(pos+Vector2i(1,1),size-Vector2i(2,2)),Color("df9958"))

func _edges():
	# Merge adjacent wet tiles into row spans, separately from the locks.
	for y in H:
		var x:=0
		while x<W:
			if gat(x,y)!="w":
				x+=1
				continue
			var first:=x
			while x<W and gat(x,y)=="w": x+=1
			_box(Rect2(first*T,y*T,(x-first)*T,T),false)
	tide_wall=StaticBody2D.new()
	tide_wall.collision_mask=0
	add_child(tide_wall)
	for bed in Chart.BEDS:
		var shape:=CollisionShape2D.new()
		var rect:=RectangleShape2D.new()
		rect.size=_bed(bed).size
		shape.shape=rect
		shape.position=_bed(bed).get_center()
		tide_wall.add_child(shape)

func _bed(q:Array)->Rect2:
	return Rect2(Vector2(q[0],q[1])*T,Vector2(q[2]-q[0]+1,q[3]-q[1]+1)*T)

func _prop_more(n:String,feet:Vector2,w:float,h:float):
	super._prop_more(n,feet,w,h)
	if n in ["u_lamp_c","u_lamp","u_tree_glow","u_fountain","u_brazier","u_lamp_b"]:
		_glow(feet-Vector2(0,h*.71),105,Color("49e8ec") if n!="u_brazier" else WINDOW,.64)

func _sprite(n:String,feet:Vector2)->Sprite2D:
	var s:=super._sprite(n,feet)
	if s!=null:
		if n in ["u_boat","c_ship","c_boat","c_boat_b","u_barge"]: bobbers.append([s,feet.y])
		if n=="u_court": _face=s
	return s

func _sea():
	var mask:=Image.create(W,H,false,Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var c:=gat(x,y)
			if c in ["w","s"]:
				mask.set_pixel(x,y,Color.RED if c=="s" else Color.WHITE)
	ripples=Sprite2D.new()
	ripples.texture=ImageTexture.create_from_image(mask)
	ripples.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	ripples.centered=false
	ripples.scale=Vector2.ONE*T
	ripples.z_index=-2
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type canvas_item;
uniform bool ebb;
uniform sampler2D paint : repeat_enable, filter_nearest;
float noise2(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 seed=vec4(0.,17.1,71.7,88.8)+dot(i,vec2(17.1,71.7));
	vec4 n=fract(sin(seed)*217.5);
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}
void fragment(){
	vec4 mask = texture(TEXTURE,UV);
	if(mask.a < .5 || (ebb && mask.g < .5)){discard;}
	vec2 p = floor(UV*vec2(1536.,1280.))*2.;
	float t = TIME*.84;
	float curl=noise2(p*vec2(.009,.028)+vec2(t*.21,0.));
	float eddy=noise2(p*vec2(.019,.063)-vec2(0.,t*.24));
	float a=sin(p.y*.135+t+curl*4.+sin(p.x*.071+t)*.6);
	float b = sin(p.x*.046+p.y*.15-t*.7+sin(p.y*.026-t)*2.);
	vec3 base = texture(paint,(p+vec2(floor(a*4.),floor(b*3.)))/256.).rgb;
	float shoal=.04+.39*curl+.26*eddy+.16*sin(.019*p.x+.022*p.y)+.1*b+.05*a;
	vec3 tone = mix(vec3(.028,.14,.26),vec3(.075,.52,.54),shoal);
	vec2 v=fract(UV/TEXTURE_PIXEL_SIZE);
	vec2 s=sign(v-.5);
	vec2 coast = vec2(texture(TEXTURE,UV+vec2(s.x,0.)*TEXTURE_PIXEL_SIZE).a,texture(TEXTURE,UV+vec2(0.,s.y)*TEXTURE_PIXEL_SIZE).a);
	float d=max((1.-coast.x)*abs(v.x-.5),(1.-coast.y)*abs(v.y-.5));
	vec3 col = tone*.73 + base*vec3(.09,.2,.21);
	col=mix(col,vec3(.20,.75,.68),smoothstep(.08,.47,d)*.55);
	if(eddy>.66 && a>.64){col+=vec3(.06,.12,.14);}
	if(eddy>.73 && a>.87 || d>.44+.033*b){col+=vec3(.29,.31,.28);}
	if(d>.19 && eddy>.6){col+=vec3(.13,.17,.19);}
	if(d>.49){col*=.62;}
	COLOR=vec4(col,1.);
}"""
	m.set_shader_parameter("paint",ImageTexture.create_from_image(_ground().w))
	ripples.material=m
	add_child(ripples)

func _icon(parent:Node,im:Image,point:Vector2,sz:float)->Sprite2D:
	var s:=Sprite2D.new()
	s.texture=ImageTexture.create_from_image(im)
	s.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	s.position=point
	s.scale=Vector2.ONE*sz
	parent.add_child(s)
	return s

func _scenery():
	_sea()
	_dial=_icon(_face,Ink.dial(),Vector2(0,-241),4)
	for h in [1.0,.68]:
		var hand:=_icon(_dial,Ink.pointer(),Vector2.ZERO,h)
		hand.offset=Vector2(0,-5)
		clocks.append(hand)
	for x in [-1,1]:
		var wheel:=_icon(_face,Ink.wheel(),Vector2(x*94,-183),2.4)
		clocks.append(wheel)
	_glow(_face.position-Vector2(0,240),235,Color("63f6ff"),.64)
	for i in 3:
		gears.append(_icon(actors,Ink.wheel(),Chart.COGS[i]*T,2))
		pearls.append(_icon(actors,Ink.stamp(Ink.PEARL),SHOALS[i]*T,3))
	pennant=_icon(actors,Ink.stamp(Ink.PENNANT),Vector2.ZERO,3)
	pennant.z_index=4
	pennant.visible=false
	chart=Chart.new()
	main.minimap.get_parent().add_child(chart)
	steel=Label.new()
	steel.add_theme_font_size_override("font_size",15)
	steel.add_theme_color_override("font_color",Color("ffebab"))
	steel.add_theme_constant_override("outline_size",6)
	steel.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	steel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	steel.size=Vector2(400,56)
	main.minimap.get_parent().add_child(steel)
	try_tide(solmere.low,false)
	_day()

func _day():
	if solmere.pearl_day!=main.day_n:
		solmere.pearl_day=main.day_n
		solmere.pearls=0

func shown(on:bool)->void:
	super.shown(on)
	if chart!=null:
		chart.visible=on
		steel.visible=on
	if not on:
		trial=-1
		if pennant: pennant.hide()

func try_tide(ebb:bool,reset:=true)->bool:
	if not ebb and reset:
		for a in [main.hero,main.pip,main.ione]:
			if not is_instance_valid(a) or a.get_parent()!=actors: continue
			for bed in Chart.BEDS:
				if _bed(bed).grow(14).has_point(a.position):
					if a==main.hero: return false
					# Companions occasionally stay on the sand after a turn.
					a.global_position=main.hero.global_position
	solmere.low=ebb
	if reset: solmere.timer=solmere.BEDS_TIME if ebb else solmere.FLOOD_TIME
	tide_wall.collision_layer=0 if ebb else 1
	ripples.material.set_shader_parameter("ebb",ebb)
	for bed in Chart.BEDS:
		for y in range(bed[1],bed[3]+1):
			for x in range(bed[0],bed[2]+1):
				_blocked[y*W+x]=0 if ebb else 1
	return true

func _use_more(u:String)->bool:
	match u:
		"ferry": solmere.sail_menu()
		"log": solmere.logbook()
		_:
			if u.begins_with("gear"): solmere.collect(int(u.right(1)))
			elif u.begins_with("pearl"): solmere.fish(int(u.right(1)))
			else: return false
	return true

func _spots(_dt:float,_hp:Vector2)->void:
	pass

func _light(sky:Array)->float:
	var night:=smoothstep(.1,.77,float(sky[1]))
	_dusk.modulate=Color("ffefdd").lerp(Color("646090"),night)
	return .10+night*.53

func celebrate():
	combat.sfx("pickup",1.4)
	if main._room==null:
		combat.ring(_face.global_position-Vector2(0,241),200,Chart.FOAM,.8,4)

func start_run():
	if not solmere.fixed or trial>=0: return
	trial=1
	elapsed=0
	pennant.visible=true
	play._say("Follow the red flags. West bridge first!")

func _race(dt:float,hp:Vector2):
	elapsed+=dt
	if elapsed>solmere.RACE_TIME:
		trial=-1
		pennant.hide()
		play._say("The last bell rang. Fen will let you try again.")
		return
	var dest:Vector2=Chart.RUN[trial]*T
	if hp.distance_to(dest)<45:
		combat.sfx("pickup",.83+trial*.09)
		combat.ring(dest+global_position,63,Chart.GOLD,.38,3)
		trial+=1
		if trial==Chart.RUN.size():
			trial=-1
			pennant.hide()
			var prize:bool=solmere.prize_day!=main.day_n
			var best:bool=solmere.record==0 or elapsed<solmere.record
			if best: solmere.record=elapsed
			if prize:
				solmere.prize_day=main.day_n
				play.add_gold(90 if elapsed<24 else 65)
			play._say("Relay   %.1f s%s%s"%[elapsed,"   Personal best!" if best else "",("   +90 gold" if elapsed<24 else "   +65 gold") if prize else ""])
			play.save_game()
			return
	pennant.position=Chart.RUN[trial]*T-Vector2(-14,30+sin(now_t*5)*4)

func dress_room(room,house_id:String):
	if house_id not in ["beacon","ebb","flood"]: return
	var center:=Vector2(room.W*16,-48)
	var dial:=_icon(room,Ink.dial(),center,2.5)
	dial.z_index=-1
	for h in [1.,.69]:
		var hand:=_icon(dial,Ink.pointer(),Vector2.ZERO,h)
		hand.offset=Vector2(0,-5)
		hand.rotation=-.8 if h==1. else 1.7
	for i in [-1,1]:
		var wheel:=_icon(room,Ink.wheel(),center+Vector2(i*63,8),2.0)
		wheel.z_index=-1
		if solmere.fixed:
			wheel.create_tween().set_loops().tween_property(wheel,"rotation",TAU*i,12.).as_relative()

func _nav(hp:Vector2):
	var vp:=get_viewport_rect().size
	var big:bool=main._big_map
	chart.visible=not play.menu_open()
	steel.visible=chart.visible and not big
	var k:=minf(vp.x/760.,vp.y/670.) if big else minf(.28,minf(vp.x/4750.,vp.y/3200.))
	chart.scale=Vector2.ONE*k
	chart.position=(vp-Vector2(672,560)*k)*.5 if big else Vector2(vp.x-672*k-16,16)
	steel.position=chart.position+Vector2(336*k-200,560*k+8)
	var nav:Vector2=Vector2.ZERO
	if trial>=0:
		nav=Chart.RUN[trial]
		steel.text="Relay  %d / 6    •    %.1f s left"%[trial,solmere.RACE_TIME-elapsed]
	else:
		steel.text=("%s    •    %ds"%["LOW TIDE" if solmere.low else "HIGH TIDE",ceili(solmere.timer)])+"\n"
		if solmere.fixed:
			steel.text+="Relay ready" if solmere.low else "Pearls   %d / 3"%count_bits(solmere.pearls)
			if not solmere.low:
				for i in 3:
					if pearls[i].visible: nav=SHOALS[i]; break
		elif solmere.wheels==7:
			nav=Vector2(50,21.5)
			steel.text+="Meet Ness at the clock"
		else:
			steel.text+="Wheels   %d / 3   •   M chart"%count_bits(solmere.wheels)
			if solmere.wheels==0: nav=Vector2(49,69)
	if solmere.timer<=0: steel.text="Leave the sandbar\nto let the tide rise"
	chart.large=big
	chart.low=solmere.low
	chart.target=nav
	chart.focus=hp/T
	chart.found=solmere.wheels
	chart.complete=solmere.fixed
	chart.race=trial
	chart.queue_redraw()

func count_bits(v:int)->int:
	return (v&1)+((v>>1)&1)+((v>>2)&1)

func step(delta:float)->String:
	var hp:Vector2=main.hero.global_position-global_position
	var dt:=0.0 if play.menu_open() else delta
	now_t+=dt
	_day()
	solmere.timer=maxf(0,solmere.timer-dt)
	if solmere.timer<=0 and dt>0 and try_tide(not solmere.low):
		play._say("The tide drops. The sandbars are open." if solmere.low else "Tide rising! Blue pearls have surfaced by the bridges.")
	if trial>=0 and dt>0: _race(dt,hp)
	for b in bobbers: b[0].position.y=b[1]+sin(now_t*1.6+b[0].position.x)*3
	var ang:float=main.day_t*TAU*2 if solmere.fixed else -1.12
	clocks[0].rotation=ang*12
	clocks[1].rotation=ang
	clocks[2].rotation=now_t*.41 if solmere.fixed else 0.
	clocks[3].rotation=-clocks[2].rotation
	var hint:=super.step(dt)
	if main._room!=null: return ""
	for i in 3:
		gears[i].visible=solmere.low and not (solmere.wheels&(1<<i))
		pearls[i].visible=not solmere.low and not (solmere.pearls&(1<<i))
		var s:Sprite2D=gears[i] if solmere.low else pearls[i]
		if not s.visible: continue
		s.position.y=(Chart.COGS[i].y if solmere.low else SHOALS[i].y)*T-10+sin(now_t*3+i)*4
		if hp.distance_to(s.position)<55:
			use_here=["gear%d"%i,"Lift the "+solmere.NOTES[i]+" wheel"] if solmere.low else ["pearl%d"%i,"Catch a tide pearl"]
			hint="E  "+str(use_here[1])
	_nav(hp)
	return hint.replace("E  ","E / X   ") if not play.menu_open() else ""
