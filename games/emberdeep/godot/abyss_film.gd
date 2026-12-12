extends RefCounted
# Staged encounters, in-memory only. Never use the campaign save.
const A=preload("res://abyss.gd")
const Shot=preload("res://depth_film.gd")
var strikes:=0
var hunts:=[]
static func shots()->Array:
	var out:=[]
	var f:=new()
	for i in 7:
		out.append(["Wick's End",1.8,.5,Vector2.ZERO,A.Places[i],{"abyss_test":f,"isle":i,"wait":230}])
	return out

static func test(ok:bool,label:String):
	print("ABYSS ","OK " if ok else "FAIL ",label)

func run(m,f,folder:String)->bool:
	if not m._film: return true
	var h=m.hero
	var c=m.combat
	var p=m.play
	var l=p.loot
	var i:int=f.isle
	m._film_t+=1
	var t:int=m._film_t
	if t==1:
		m._film_wait=290
		l._hp_given=0. # Each film row resets base HP before it calls this test.
		c.level=A.Levels[i]-1
		test(not A.unlocked(p,i),"level gate "+A.Places[i])
		c.level=60
		if i==0:
			test(not A.unlocked(p,6),"lock on eclipse")
			var freq:=0
			for x in 60000:
				if A.hunt(Vector2(1234+x*32,554),4,15)>=0: freq+=1
			print("ABYSS hunts ",freq," / 60000")
			test(l._stock_for("Abyss test",40).size()==9,"standard market stock")
			p.gold=500
			A.menu(p)
			p._choose(0)
			test(p.gold==145 and l.bag.back().name=="Dawn Chain Whip","buy with gold")
			l.wear(l.bag.back())
		for j in i: p.cleared[A.Places[j]]=true
		for j in 7: l.worn[A.Gear[j][0]]=A.prize(j)
		l.load_state(JSON.parse_string(JSON.stringify(l.save_state())))
		test(l.seal_count()==7 and h.weapon_kind()=="whip","equipment round trip")
		c.hp=c.hp_max
		for ally in [m.pip,m.ione]:
			if is_instance_valid(ally): ally.set_away(true)
		A.gate(p,i)
		test(is_instance_valid(m._rift),"surface rift")
		if not is_instance_valid(m._rift): return true
	if t<80: return outdoors(m,i,t,folder)
	t-=79
	if t==1:
		test(m._cross_keep(),"cross "+A.Places[i])
		if m._dun==null or m._dun.kind=="realm":
			test(false,"entry")
			return true
		var dn=m._dun
		var reach:Dictionary=dn._reach({})
		var valid:=true
		for j in dn.rooms.size(): valid=valid and reach.has(dn._mid(j))
		test(valid and dn._before_gate.has(dn._mid(dn.last_hall-2)) and not dn._before_gate.has(dn._mid(1)) and dn.ambush_room==6 and dn.boss.display_name==A.Lords[i],"route "+A.Places[i])
		print("ABYSS ",i," rooms ",dn.rooms.size()," count ",dn.foes.size()," HP ",dn.boss.hp_max," attack ",dn.boss.dmg)
		m.cam.zoom=Vector2.ONE*1.8
		m.cam.position=h.global_position-Vector2(0,120)
		m.cam.reset_smoothing()
	if m._dun==null: return true
	var d=m._dun
	var b=d.boss
	c.hp=c.hp_max
	p._banner_t=0.
	m._region_t=0.
	if t==54: Shot.snap(m.get_viewport(),folder+"/gate%d"%i)
	if t==55 and i==2:
		h.global_position=d.global_position+d.room_centre(3)
		m.cam.position=h.global_position
		m.cam.reset_smoothing()
	if t==59 and i==2: Shot.snap(m.get_viewport(),folder+"/patrol")
	if t==55 and i==1:
		for j in 3:
			var rare=d._foe(A.Mark.HOST[j],d.entry()+Vector2((j-1)*79,-106),35,false)
			var hp:float=rare.hp
			A.Mark.mark(rare,j,true)
			hunts.append(rare)
			test(rare.hp>=hp*6 and rare.elite,rare.display_name)
	if t==60 and i==1: Shot.snap(m.get_viewport(),folder+"/hunt")
	if t==61 and i==1:
		for rare in hunts:
			rare.hp=1
			c._strike(rare,Vector2.RIGHT,{"mult":10.})
			test(rare.dead and l.bag.back().r==4 and l.bag.back().has("unique_hunt"),"rare bounty")
		hunts.clear()
	if t==(61 if i in [1,2] else 56):
		h.global_position=b.global_position+(Vector2(-106,0) if i==0 else Vector2(-48,96))
		m.cam.zoom=Vector2.ONE*2.25
		m.cam.position=h.global_position-Vector2(0,82)
		m.cam.reset_smoothing()
		strikes=c.hits
	if t==(57 if i==0 else 61):
		d.has_key=true
		test(scene(m.fireside),"throne scene")
	if t==58 and i==0: Shot.snap(m.get_viewport(),folder+"/challenge")
	if t==(59 if i==0 else 63):
		finish(m.fireside)
	if t in [64,92,119]: h.want_attack((b.global_position-h.global_position).normalized())
	if t==77 or t==112: Shot.snap(m.get_viewport(),folder+"/lord%d_%d"%[i,t])
	if i==0 and t>=60 and t<138: Shot.snap(m.get_viewport(),folder+"/whip_%03d"%(t-59))
	if t==138:
		print("ABYSS strikes ",c.hits-strikes," boss ",b.hp)
		test(b.hp<b.hp_max,"whip lands")
		l.bag.clear()
		for j in 40: l.bag.append(A.whip(5))
		var n:int=l.silk_cache.size()
		b.phase=3
		b.hp=1.
		b._roar_t=0.
		c._strike(b,Vector2.RIGHT,{"mult":10.,"kb":0.,"stop":0,"poise":0.})
		test(b.dead,"final hit")
		test(l.silk_cache.size()==n+1 and l.silk_cache.back().get("seal",-1)==i and p.cleared.has(A.Places[i]),"cached "+A.Gear[i][1])
		l.bag.clear()
	if t==139: test(scene(m.fireside),"dawn")
	if t==141 and i==6: Shot.snap(m.get_viewport(),folder+"/ending")
	if t==142:
		finish(m.fireside)
		var saved:Dictionary=JSON.parse_string(JSON.stringify(m.story.save_state()))
		var complete:=true
		for beat in ["arrival","witness","throne","dawn"]:
			complete=complete and saved.choices.talks.has("rift%d_%s"%[i,beat])
		test(complete,"four scene flags in save")
		if i==6:
			p.sheet.cell=1
			p.sheet.show("bag")
	if i==6 and t==148: Shot.snap(m.get_viewport(),folder+"/seals")
	if i==5 and t==144: A.menu(p)
	if i==5 and t==148: Shot.snap(m.get_viewport(),folder+"/menu")
	if i==6 and t==150: p.sheet.show("hero")
	if i==6 and t==154: Shot.snap(m.get_viewport(),folder+"/knight")
	if t==155:
		p.film("close")
		test(m._cross_keep() and m._dun.kind=="realm" and m._dun.unlocked() and m._dun.returning,"castle stairs back")
		var outside:Vector2=m.outside_at()
		h.global_position=m._dun.position+m._dun.room_centre(0)
		if m._dun.at_exit(h.global_position-m._dun.position): m._leave_dungeon()
		test(not m.indoors() and h.global_position.distance_to(outside)<1.,"home from return rift")
	return t>=155

func scene(f)->bool:
	f.testing=true
	var triggered:bool=f.check()
	f.testing=false
	return triggered

func finish(f):
	for j in 5:
		if f.visible: f.answer(0)

func outdoors(m,i:int,t:int,folder:String)->bool:
	var talk=m.fireside
	var h=m.hero
	m.play._banner_t=0.
	m._region_t=0.
	if t==9 and i==0: Shot.snap(m.get_viewport(),folder+"/rift")
	if t==10:
		h.global_position=m._rift.global_position
		test(m._cross_rift(),"portal to wilds")
	if t<10: return false
	if m._dun==null: return true
	var d=m._dun
	if t==11:
		var reach:Dictionary=d._reach({})
		var valid:bool=d.at_exit(d.room_centre(0)) and not d.at_exit(d.entry())
		for j in 8: valid=valid and reach.has(d._mid(j))
		test(valid and d.chests.size()==5 and d.foes.size()==15,"landmarks "+d.place_name)
		test(not m._cross_keep(),"sealed before memory")
	if t==31: test(scene(talk),"arrival")
	if t==33: Shot.snap(m.get_viewport(),folder+"/arrival%d"%i)
	if t==34:
		finish(talk)
		h.global_position=d.position+d.room_centre(2)+Vector2(0,68)
		m.cam.position=h.global_position
		m.cam.reset_smoothing()
	if t==42: Shot.snap(m.get_viewport(),folder+"/stone%d"%i)
	if t==43:
		test(scene(talk),"witness")
	if t==45: Shot.snap(m.get_viewport(),folder+"/memory%d"%i)
	if t==46:
		talk.answer(1)
		test(talk.pages.size()==3,"ask for clue")
		finish(talk)
		test(d.unlocked() and not talk.Tales.check(talk,d),"remember witness")
		h.global_position=d.position+d.room_centre(1)+Vector2(0,107)
		m.cam.position=h.global_position-Vector2(0,213)
		m.cam.reset_smoothing()
	if i==0 and t>=48 and t<=78: Shot.snap(m.get_viewport(),folder+"/vista_%03d"%(t-47))
	if t==78: Shot.snap(m.get_viewport(),folder+"/castle%d"%i)
	return false
