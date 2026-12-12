extends RefCounted
# Test pages only. The regular save entry point ignores film sessions.
static func shots()->Array:
	var result:=[]
	for row in [["Wick's End",.48,0,"","rescue"],["Wick's End",.48,1,"","rebuild"],["Wick's End",.94,0,"","kindle"],["Start",.5,0,"","ash"],["Start",.5,4,"","four"],["Start",.5,8,"","eight"],["Start",.5,8,"dawn","morning"],["Start",.50,8,"crowned","blood"],["Wick's End",.94,8,"hearths","warm"],["Start",.94,8,"twins","lights"],["Start",.27,2,"","firstlight"],["Wick's End",.94,2,"","room"],["Wick's End",.92,3,"","port"]]:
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
	if kind!="rescue": c.last_fight=-100.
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
		if kind in ["rescue","rebuild"]:
			m.hero.global_position=m.wick.center+Vector2(0,97)
			m.cam.global_position=m.hero.global_position
			m.cam.reset_smoothing()
			m.cam.zoom=Vector2.ONE*1.48
	if kind=="rescue":
		var w=m.wick
		if t==5:
			c.hp_max=100.
			c.hp=100.
			m._film_wait=900
			s.active=true
			s.ch=0
			s._t=0.
			s.update(.5)
			test(s.ch==1 and s._queue.has("guttering") and s.choices.has("wick_wave"),"arrival starts watch")
			s._queue.clear()
			s._after.clear()
		if t==11:
			test(w.attackers.size()==2 and w.raid_rate(wick)==0.,"two attackers without extra raids")
			w._leave()
			w.tick(.1)
			test(w.attackers.size()==2,"leaving does not clear the attack")
		if t==20: snap(m.get_viewport(),folder+"/defend")
		if t>=21:
			var near=null
			var best:=INF
			for e in w.attackers.values():
				if not is_instance_valid(e) or e.dead: continue
				var dist:float=e.global_position.distance_to(m.hero.global_position)
				if dist<best:
					best=dist
					near=e
			if near!=null:
				var direction:Vector2=m.hero.global_position.direction_to(near.global_position)
				if best>48.: m.hero.set_move_input(direction)
				elif m.hero._buf=="": m.hero.want_attack(direction)
			if not f.has("checkpoint") and s.choices.get("wick_wave",0)==1:
				var data=JSON.parse_string(JSON.stringify(s.save_state()))
				test(data.choices.get("wick_wave",-1)==1,"second wave checkpoint")
				f.checkpoint=true
			if f.has("checkpoint") and not f.has("charge") and w.attackers.has(0):
				test(w.attackers.size()==2 and w.attackers[0].kind=="charger","charge and flank")
				f.charge=t
			if t==int(f.get("charge",-100))+20: snap(m.get_viewport(),folder+"/charge")
			if t%3==0 and t<=600: snap(m.get_viewport(),folder+"/watch_%03d"%(t/3))
			if s.choices.get("wick_saved",false) or t>=830:
				print("WATCH frames ",t," hits ",c.hits," hp ",c.hp," of ",c.hp_max)
				test(f.has("charge") and c.hits>0 and c.hp>0 and s.choices.get("wick_saved",false) and not s.choices.has("wick_wave") and s.ch==1,"level one square defense before Warden")
				s.active=false
				return true
		return false
	if kind=="rebuild":
		var w=m.wick
		if t==1: s.choices.wick_day=m.day_n
		if t==15:
			test(w.growth()==1 and w.raid_rate(wick)<.6,"herbalist and watch")
			snap(m.get_viewport(),folder+"/return")
			m.day_n+=1
			w._refresh=0.
		if t==28:
			test(w.stage==2,"merchant returns after midnight")
			m.day_n+=2
			w._refresh=0.
		if t==41:
			test(w.stage==3 and w.raid_rate(wick)<.21 and w.greeting(wick,"bard","")!="","harvest, recognition and reduced attacks")
			m.people._refresh()
			w._settle()
			w._settle()
			var staff=0
			for npc in m.people._towns[wick].people:
				if npc.has_meta("wick_stall"):
					staff+=1
					if npc.role=="merchant": f.trader=npc
			test(staff==2,"one of each vendor")
			snap(m.get_viewport(),folder+"/harvest")
			m.day_n-=3
		if t==44 and f.has("trader"):
			m.people._talk(f.trader)
			var discount:=false
			for item in p._menu:
				if item[0]=="Buy a healing draught" and item[1]==13: discount=true
			test(discount,"actual merchant dialogue and price")
		if t==52: snap(m.get_viewport(),folder+"/thanks")
		if t==55: p.film("close")
		return t>=59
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
		if t==70: snap(m.get_viewport(),folder+"/room_cold")
		if t==75:
			m._use()
			test(lamps.lit(wick) and m._room!=null and m._room.fire_on,"indoor action lights district")
		if t==103: snap(m.get_viewport(),folder+"/room_lit")
		return t>=108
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
