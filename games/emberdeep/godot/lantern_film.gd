extends RefCounted
# Test pages only. The regular save entry point ignores film sessions.
static func shots()->Array:
	var result:=[]
	for row in [["Wick's End",.94,0,"","kindle"],["Start",.5,0,"","ash"],["Start",.5,4,"","four"],["Start",.5,8,"","eight"],["Start",.5,8,"dawn","morning"],["Start",.50,8,"crowned","blood"],["Wick's End",.94,8,"hearths","warm"],["Start",.94,8,"twins","lights"],["Start",.27,2,"","firstlight"],["Wick's End",.94,2,"","room"],["Wick's End",.92,3,"","port"]]:
		result.append([row[0],1.85,row[1],Vector2.ZERO,row[4],{"lantern_test":new(),"state":row,"wait":240}])
	return result

func test(ok:bool,label:String):
	print("LAMP ", "OK " if ok else "FAIL ",label)

func snap(vp:Viewport,path:String):
	await RenderingServer.frame_post_draw
	var im:=vp.get_texture().get_image()
	im.resize(1280,720,Image.INTERPOLATE_LANCZOS)
	im.save_jpg(path+".jpg",.94)

func run(m,f,folder:String)->bool:
	if not m._film: return true
	m._film_t+=1
	var t:int=m._film_t
	var row:Array=f.state
	var kind:String=row[4]
	var lamps=m.lamps
	var s=m.story
	var c=m.combat
	var p=m.play
	var wick:String=lamps.WICK
	m.day_t=row[1]
	m._region_t=0.
	p._banner_t=0.
	m._note_until=0.
	m._banner.modulate.a=0
	m._banner_sub.modulate.a=0
	c.last_fight=-100.
	m.hero.set_move_input(Vector2.ZERO)
	if t==1:
		m.hero.lantern=true
		s.shards.clear()
		s.choices.clear()
		s._queue.clear()
		s._after.clear()
		s.ch=2
		p.weather.set_now("clear")
		for i in row[2]: s.shards[lamps.SHARDS[i]]=true
		s.shards.crown=true
		if row[3]!="": s.choices.ending=row[3]
		lamps.sync()
		m.skyfire._loaded=false
		lamps._tick=0.
		m._light_t=0.
		test(lamps.count==row[2],kind+" shard count excluding crown")
		if kind=="kindle":
			var all_ok:=true
			for town in lamps.towns:
				if town in lamps.PORTS.values(): continue
				if not lamps.torches.has(town): all_ok=false
				for b in lamps.torches.get(town,[]):
					if m.world.water_at(b.global_position)!=0 or m.world.is_blocked(b.global_position): all_ok=false
			test(all_ok and lamps.towns.size()==30,"27 mainland settlements plus three connected cities")
			check_time(m)
		if kind in ["kindle","warm"]:
			m.hero.global_position=lamps.torches[wick][0].global_position+Vector2(36,24)
			m.cam.global_position=m.hero.global_position
			m.cam.reset_smoothing()
	if kind=="kindle":
		if t==20:
			s.ch=1
			lamps.kindling()
			test(not lamps.lit(wick),"Hearthshard required")
			s.ch=2
			test(lamps.near_fire(wick) and not lamps.lit(wick),"cold torch")
		if t==30:
			m.touch._press("lantern")
			test(lamps.lit(wick),"touch relight")
			s.active=true
			s._t=0.
			s.update(.5)
			s.active=false
			test(s.shards.has("hearth") and s._queue.has("relit"),"Wick quest")
			var saved=JSON.parse_string(JSON.stringify(s.save_state()))
			s.choices={}
			s.shards.clear()
			s.ready_up(saved)
			test(s.choices.get("fires",{}).has(wick),"fire survives story round trip")
			c.ember=5.
		if t>23 and t<=83: snap(m.get_viewport(),folder+"/wave_%03d"%t)
		if t==84:
			test(lamps.ward and c.ember>5.,"refuge charge")
			lamps._wave=0.
		return t>=96
	if kind=="room":
		if t==18:
			s.choices.clear()
			s.shards.clear()
			lamps.sync()
			for bucket in m._doors.values():
				if m._room!=null: break
				for d in bucket:
					if d.size()>4 or lamps.district(d[0])!=wick: continue
					if m._bld[d[1]].room in ["house","stonehouse","tavern"]:
						m._enter(d)
						break
			test(m._room!=null and not m._room.hearths.is_empty(),"room has hearth")
			if m._room!=null:
				for u in m._room.uses:
					if u[1]=="warm": m.hero.global_position=m._room.global_position+u[0]
		if t==29: snap(m.get_viewport(),folder+"/room_cold")
		if t==33:
			m._use()
			test(lamps.lit(wick) and m._room!=null and m._room.fire_on,"indoor action lights district")
		if t==47: snap(m.get_viewport(),folder+"/room_lit")
		return t>=50
	if kind=="port":
		if t==8: m.enter_city("Gallowsport",true,"solmere")
		if t==19:
			lamps.use_lantern()
			test(lamps.lit("Solmere"),"Solmere")
		if t==33: snap(m.get_viewport(),folder+"/port")
		if t==42: m.leave_city(m._city_from[0],"Gallowsport")
		if t==46:
			for v in c.snd._players:
				v.stop()
				v.stream=null
		return t>84
	if t==34:
		print("LIGHT ",kind," ",m._sky()," plants ",m.skyfire._garden.plants.size()," wild multiplier ",c.gloam_pressure)
		snap(m.get_viewport(),folder+"/"+kind)
	return t>37

func check_time(m):
	var valid:bool=m.DAY_LEN==900.
	for hour in [0.,5.49,5.5,12.,20.49,20.5,23.]:
		m.day_t=hour/24.
		var v:float=m._sky()[1]
		for k in m.skyfire.ENDINGS:
			m.lamps.ending=k
			if v!=m._sky()[1] or m.is_night()!=(hour<5.5 or hour>=20.5): valid=false
	m.lamps.sync()
	test(valid,"15 minute cycle and night boundaries in every ending")
