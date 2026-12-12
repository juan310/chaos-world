extends RefCounted
const Map=preload("res://bell_chart.gd")
static func shots()->Array:
	var out: Array=[]
	for s in [
		["passage",48,71,1.6,.43],["docks",48,70,1.38,.43],["chart",47,65,1.2,.55],
		["sand",43,52,1.9,.40],["kilns",33,37,1.25,.57],["garden",63,37,1.25,.61],
		["song",50,22,1.6,.53],["clock",48,21,1.15,.87],["pearls",33,42,1.6,.87],
		["inn",72,65,1.8,.81],["chamber",48,21,1.6,.47],["market",24,66,1.4,.5],
		["ebb",40,19,1.6,.52],["flood",56,19,1.6,.52],["run",48,42,1.45,.60],["save",48,69,1.3,.48],["home",48,75,1.4,.42]]:
		out.append(["Gallowsport",s[3],s[4],Vector2.ZERO,"Bellwater "+s[0],{"city":"at","bell_test":s[0],"at_xy":Vector2(s[1],s[2]),"wait":6000 if s[0]=="run" else 100}])
	return out

var time:=0.
var n:=0
func check(yes:bool,what:String):
	print("BELL ","PASS " if yes else "FAIL ",what)

func step(m,f:Dictionary,folder:String)->bool:
	m._film_t+=1
	var t:int=m._film_t
	var k:String=f.bell_test
	var p=m.play
	var b=m.bell
	var h=m.hero
	h.set_move_input(Vector2.ZERO)
	m._region_t=0
	p._banner_t=0
	if t==8 and k=="passage":
		p.gold=90
		p.sail_menu("Gallowsport")
		check("Bellwater" in p._menu[2][0],"passage listed")
	if k=="passage": return t>55
	if t==8:
		if not m._in_city:
			p.sail_menu("Gallowsport")
			p._choose(2)
			check(m._city_id=="bell" and p.gold==75,"fare 15")
			check(m.city._walkers.size()==24 and m.city.doors.size()==17,"24 walkers and 17 doors")
			check(m.city.walkable(m.city.arrive()),"landing")
			for flood in [true,false]:
				m.city.try_tide(not flood)
				survey(m.city,flood)
		m._big_map=k=="chart"
		h.global_position=m.city.global_position+f.at_xy*32
		h.velocity=Vector2.ZERO
		m.pip.global_position=h.global_position+Vector2(-29,16)
		m.ione.global_position=h.global_position+Vector2(26,18)
		m.cam.position=h.global_position
		m.cam.reset_smoothing()
		if k in ["inn","chamber","ebb","flood"]:
			if k=="ebb": m.city.try_tide(true)
			var id:="beacon" if k=="chamber" else k
			for d in m.city.doors:
				if d[1]==id:
					m.city_enter(id,m.city.global_position+d[3])
					check(m._room!=null and b.house==id,"room "+id)
					break
	if t==14:
		if k=="sand":
			check(not m.city.try_tide(false),"no drowning during flood")
		if k=="song":
			check(b.wheels==7,"all three wheels via E")
			m.city_use()
			p._choose(p._menu_i)
			check(p._menu_title.begins_with("Tide Clock"),"clock dialogue")
			p._choose(p._menu_i)
			check(not b.fixed and p._menu_title=="A broken chord","incorrect chord")
			p._choose(p._menu_i)
		if k=="clock":
			# The film closes menus between photos. Reopen the dialogue.
			b.tune(0)
			for i in b.ORDER: p._choose(p._menu_i+i)
			check(b.fixed and m.pets.has("crab"),"repair and pet")
			var cash:int=p.gold
			b.ring_note(1,2)
			check(p.gold==cash,"reward cannot repeat")
			p._menu_open=false
			b.shift()
			check(not b.low,"manual flood")
			var data=JSON.parse_string(JSON.stringify(b.save_state()))
			b.fixed=false
			b.load_state(data)
			check(b.fixed and b.wheels==7 and not b.low,"state round trip")
		if k in ["ebb","flood"]:
			var u:="bell:"+k
			var points:Array=m._room.uses.filter(func(pt):return pt[1]==u)
			check(points.size()==1,"working device "+u)
			if not points.is_empty():
				b.room_use(u)
				if k=="ebb":
					check(b.secret==1,"key inside the pendulum")
					p._choose(p._menu_i)
				else:
					check(b.secret==2,"high tide vault")
					p._menu_open=false
					var gems:int=p.gems.found
					b.room_use(u)
					check(p.gems.found==gems,"one gem only")
		if k=="run":
			m.city_use()
			p._choose(p._menu_i)
			check(m.city.trial==1,"relay via marshal")
		if k=="save": round_trip(m,folder)
		if k=="home":
			m.city_use()
			check(not m._in_city and not m.city.chart.visible,"return ferry")
			p.sail_menu("Gallowsport")
			check(p._menu[2][1]==0,"free passage after repair")
			p._menu_open=false
	if t==64 and k in ["sand","kilns","garden","pearls"]:
		check(m.city_use(),"collect "+k)
		if k=="pearls":
			check(b.pearls==1,"bridge pearl")
			var money:int=p.gold
			b.fish(1)
			b.fish(2)
			b.fish(2)
			check(p.gold==money+55,"three pearls pay once")
	if k=="run" and t>=14:
		if m.city.trial<0:
			check(b.record>0 and b.prize_day==m.day_n,"relay finish in "+str(b.record))
			print("BELL FRAMES ",n)
			return true
		var goal:Vector2=m.city.global_position+Map.RUN[m.city.trial]*32
		h.set_move_input(h.global_position.direction_to(goal),true)
		time+=m.get_process_delta_time()
		if time>=float(n)/8 and n<320:
			grab(m.get_viewport(),folder,n)
			n+=1
		return false
	return t>84

# Only the explicit test folder is used. Film mode blocks automatic writes.
func round_trip(m,folder:String):
	if not m._film or folder.is_empty(): return
	var root:=OS.get_environment("EMBERDEEP_TEST_SAVES").replace("\\","/")
	if not root.is_absolute_path() or not root.ends_with("/TestSaves"):
		print("BELL SKIP No isolated save directory")
		return
	var p=m.play
	var b=m.bell
	var path:=root.path_join("bell-%d.json"%OS.get_process_id())
	if not DirAccess.dir_exists_absolute(root) or FileAccess.file_exists(path): return
	var old:String=p._save_path
	var before:float=b.record
	p._save_path=path
	p.save_game(true)
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	check(data is Dictionary and data.has("lumen") and data.has("solmere") and data.has("bellwater"),"three city save")
	m.leave_city(m._city_from[0],str(m._city_from[1]))
	var loaded:bool=p.load_game(true)
	p._save_path=old
	check(loaded and p.city_data[3]=="bell","read test file")
	if not loaded: return
	b.record=0
	b.fixed=false
	b.secret=0
	b.load_state(p.bell_data)
	m.enter_city(str(p.city_data[2]),true,str(p.city_data[3]))
	check(m._in_city and m._city_id=="bell" and b.fixed and b.secret==2 and is_equal_approx(before,b.record) and b.record>0 and b.prize_day==m.day_n,"resumed at ferry with record and vault")
	check(m.city.walkable(m.hero.global_position-m.city.global_position),"dry arrival after load")

func survey(c,flood:bool):
	var seen:={}
	var q:=[Vector2i(48,71)]
	while not q.is_empty():
		var a:Vector2i=q.pop_back()
		if seen.has(a) or not c.walkable(Vector2(a)*32+Vector2(16,16)): continue
		seen[a]=true
		for v in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]: q.push_back(a+v)
	var bad:=[]
	for d in c.doors:
		if not seen.has(Vector2i(d[3]/32)): bad.append(d[2])
	for v in Map.RUN:
		if not seen.has(Vector2i(v)): bad.append(str(v))
	for i in range(1,Map.RUN.size()):
		for j in 61:
			var pt:Vector2=Map.RUN[i-1].lerp(Map.RUN[i],j/60.)
			if not c.walkable(pt*32):
				bad.append(str(pt))
				break
	for v in Map.COGS:
		if seen.has(Vector2i(v))==flood: bad.append(str(v))
	check(bad.is_empty(),"door and bridge paths high="+str(flood)+" "+str(bad))

func grab(vp:Viewport,folder:String,i:int):
	await RenderingServer.frame_post_draw
	var im:=vp.get_texture().get_image()
	im.resize(848,476,Image.INTERPOLATE_LANCZOS)
	im.save_png("%s/relay_%03d.png"%[folder,i])
