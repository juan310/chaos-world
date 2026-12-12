extends RefCounted
const Art:=preload("res://wild_art.gd")
var enemy
var elapsed:=0.0
var frames:=0
var states:=[]
var hp0:float
var tests:=false
var probed:=false
var last_pos:Vector2
var peak_speed:=0.0
var last_tick:=0.0

static func shots()->Array:
	var out:=[]
	for id in Art.IDS:
		out.append(["Homestead",3.25,0.50,Vector2.ZERO,id,{"range_test":new(),"id":id}])
	out.append(["Rotfen Hollow",1.08,0.5,Vector2.ZERO,"Rotfen",{"range_test":new(),"id":"lair"}])
	return out

func grab(m,folder:String,id:String,num:int,cover:bool):
	await RenderingServer.frame_post_draw
	var im:Image=m.get_viewport().get_texture().get_image()
	im.resize(800,450,Image.INTERPOLATE_LANCZOS)
	im.save_jpg("%s/%s_%03d.jpg"%[folder,id,num],0.93)
	if cover: im.save_png("%s/%s.png"%[folder,id])

func run(m,f,folder:String)->bool:
	m._film_t+=1
	if f.id=="lair": return check_lair(m)
	if m._film_t<12: return false
	if m._film_t==12:
		m._film_wait=500
		m._region_t=0.0
		m.play._banner_t=0.0
		for a in [m.pip,m.ione]: a.set_away(true)
		m.combat.level=10
		m.combat.hp_max=240
		m.combat.hp=240
		hp0=m.combat.hp
		var center:Vector2=m.base.centre
		m.hero.global_position=center+Vector2(-56,0)
		m.cam.position=m.hero.global_position
		m.cam.reset_smoothing()
		var at:=center+Vector2(96,0)
		enemy=m._spawn_enemy(f.id,at,10)
		m._film_pack.append(enemy)
		last_pos=at
		last_tick=enemy._t
		m.train_foe(enemy,2)
		var normal:float=enemy.hp
		enemy.take_hit(10.0,Vector2.RIGHT,0.0,false,0.0)
		var first:float=normal-enemy.hp
		m.combat.level=2
		enemy.take_hit(10.0,Vector2.RIGHT,0.0,false,0.0)
		print("WILD ",f.id," damage on-level ",first," / eight below ",normal-first-enemy.hp)
		m.combat.level=10
		enemy.hp=normal
		enemy._cd=0.48
		m.hero.face(Vector2.RIGHT)
		enemy.engage()
		if f.id=="lanternmoth":
			print("WILD vale untouched ",m.frontier_kind(1,false)==""," regions ",m.FRONTIER.size())
			for zone in m.FRONTIER:
				assert(m.frontier_kind(zone,false) in Art.IDS and m.frontier_kind(zone,true) in Art.IDS)
	if not is_instance_valid(enemy): return true
	var dt:float=m.get_process_delta_time()
	elapsed+=dt
	var step:float=enemy._t-last_tick
	if step>0: peak_speed=maxf(peak_speed,last_pos.distance_to(enemy.position)/step)
	last_tick=enemy._t
	last_pos=enemy.position
	if enemy.state not in states: states.append(enemy.state)
	if not probed and enemy.kind in ["kilnhorn","crownwraith"] and enemy.state=="tell" and enemy._st>=0.24:
		enemy.take_hit(6.0,Vector2.RIGHT,45.0,true,0.0)
		print("WILD resisted light interrupt ",enemy.state=="tell")
		probed=true
	if elapsed>=frames*0.10 and frames<34:
		var cover:bool=enemy.state=="attack" and not tests
		grab(m,folder,f.id,frames,cover)
		if cover: tests=true
		frames+=1
	if elapsed>=3.4:
		print("WILD ",f.id," states ",states," hero damage ",hp0-m.combat.hp," frames ",frames," max world px/s ",roundi(peak_speed))
		if f.id=="crownwraith":
			var xp:int=m.combat.xp
			m.combat.dot(enemy,enemy.hp+1.0,Color.WHITE)
			print("WILD level 10 kill XP ",m.combat.xp-xp)
		return true
	return false

func check_lair(m)->bool:
	if m._film_t==45:
		var species:={}
		for cr in m._critters.values():
			if is_instance_valid(cr) and cr.kind in Art.IDS:
				species[cr.kind]=species.get(cr.kind,0)+1
		print("WILD field ",m._region," new patrol members ",species)
		for cell in m._doors:
			for d in m._doors[cell]:
				if d.size()>4 and d[4].name=="Rotfen Hollow":
					m.play.cleared.erase(d[4].name)
					m._enter_dungeon(d)
					var seen:={}
					for cr in m._dun.foes:
						if is_instance_valid(cr) and cr.kind in Art.IDS:
							seen[cr.kind]=seen.get(cr.kind,0)+1
					print("WILD dungeon ",m._dun.place_name," region ",m._dun.region," new hunters ",seen," total ",m._dun.foes.size())
					return false
		print("WILD missing lair")
	if m._film_t==92 and m._dun!=null: m._leave_dungeon()
	return m._film_t>=142
