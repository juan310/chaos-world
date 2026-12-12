extends RefCounted
const M=preload("res://myths.gd")
const Snap=preload("res://depth_film.gd")
var counter:=0
var done:=false
var hero_start:=Vector2.ZERO
var shown:={}
static func shots()->Array:
	var rows:=[]
	for i in 3: rows.append(["Wick's End",2.,.5,Vector2.ZERO,M.HALLS[i],{"myth_test":new(),"hunt":i}])
	return rows

func test(ok:bool,what:String):
	print("MYTH ","OK " if ok else "FAIL ",what)

func talk(f,d):
	test(M.scene(f,d),"scene "+d.place_name)
	while f.visible: f.answer(0)

func run(m,f,folder:String)->bool:
	if not m._film: return true
	var i:int=f.hunt
	var p=m.play
	var h=m.hero
	var c=m.combat
	m._film_t+=1
	var t:int=m._film_t
	if t==1:
		m._film_wait=610
		c.level=M.LEVEL[i]-1
		M.hunt(p,i)
		test(m._dun==null,"level requirement")
		c.level+=1
		c.hp_max=4000
		c.hp=c.hp_max
		# A staged triple phase change shoves the player across the next film cut.
		h._hurt_t=0.
		h._hurt_v=Vector2.ZERO
		h.chill_t=0.
		c._iframes=0.
		for ally in [m.pip,m.ione]:
			if is_instance_valid(ally): ally.set_away(true)
		M.menu(p)
		p._choose(i)
		if not m._dun:
			test(false,"travel")
			return true
		var dn=m._dun
		test(dn.myth==i and dn.boss.display_name==M.NAMES[i],"hunt "+M.NAMES[i])
		var seen:Dictionary=dn._reach({})
		test(seen.has(dn._mid(1)) and dn._before_gate.has(dn._mid(dn.last_hall-2)) and not dn._before_gate.has(dn._mid(1)),"gate and key")
		talk(m.fireside,dn)
	var d=m._dun
	var b=d.boss
	var o=b.ordeal
	p._banner_t=0.
	m._region_t=0.
	if t==4:
		d.has_key=true
		h.global_position=d.position+d.room_centre(1)+Vector2(0,112)
		b.position=d.position+d.room_centre(1)-Vector2(0,16)
		b._cd=8.
		b._to_state("chase")
		m.cam.position=d.position+d.room_centre(1)-Vector2(0,37)
		m.cam.reset_smoothing()
		talk(m.fireside,d)
	if t==34: Snap.snap(m.get_viewport(),folder+"/idle%d"%i)
	if t<45: return false
	if t==45:
		b._drop_tel()
		b.position=d.position+d.room_centre(1)-Vector2(0,16)
		h.warp(b.position+Vector2(0,128))
		b._challenge_due=true
		b._begin_tell(h.global_position-b.position)
		test(o.live,"start "+o.key)
		hero_start=h.position
	if not done and o.live:
		if i==0:
			if not o.lock: h.position=o.sites[0]
			elif o.elapsed<o.impact(): h.position=h.position.move_toward(o.mark+o.axis.orthogonal()*103,12.)
			elif o.elapsed>o.impact()+.45:
				test(o.count==1 and not o.miss,"club trapped")
				c._strike(b,Vector2.RIGHT,{"mult":1.,"stop":0.,"kb":0.})
		if i==1: h.position=o.center-o.axis*88.
		if i==2: h.facing=2
		for s in [0.35,1.12,1.9,2.42,3.5]:
			if o.elapsed>=s and not shown.has(s):
				shown[s]=true
				Snap.snap(m.get_viewport(),folder+"/trial%d_%d"%[i,int(s*100)])
		if i==0 and counter<120:
			counter+=1
			Snap.snap(m.get_viewport(),folder+"/club_%03d"%counter)
	if not done and not o.live:
		test(b.broken_t>0,"successful counter "+o.key)
		done=true
		m._film_phase=t
	if not done: return false
	var a:int=t-m._film_phase
	if a==5:
		# Replay the failure as a unit of game time, including the actual damage route.
		b.broken_t=0
		b._to_state("tell")
		h.global_position=b.position+Vector2(0,118) if i==0 else hero_start
		h.facing=6
		o.begin()
		var health:float=c.hp
		b._st=1.65
		o.step(.01)
		b._st=2.5
		o.step(.01)
		if o.live: o.timeout()
		test(c.hp<health,"missed counter hurts "+o.key)
	if a==9:
		b._drop_tel()
		b._challenge_due=false
		b._ordinary=0
		b._next=["sweep","breath","fan"][i]
		b._begin_tell(h.position-b.position)
	if a>=9 and a<=80 and i==0: Snap.snap(m.get_viewport(),folder+"/swing_%03d"%(a-8))
	if a==45: Snap.snap(m.get_viewport(),folder+"/attack%d"%i)
	if a==85:
		test(b.cap_blow(b.hp_max)<=b.hp_max*.34+1.,"phase cap")
		for n in 3:
			b._roar_t=0
			c._strike(b,Vector2.RIGHT,{"mult":100000.,"poise":0.,"stop":0.})
		test(b.dead and d.cleared and p.cleared.has(M.HALLS[i]),"all phases")
		if b.dead:
			test(p.loot.bag.back().name==M.PRIZE[i],"award "+M.PRIZE[i])
			talk(m.fireside,d)
	if a==96:
		var points:int=c.points
		m._leave_dungeon()
		M.hunt(p,i)
		test(m._dun.set_rematch and is_instance_valid(m._dun.boss) and c.points==points,"return hunt")
		return true
	return false
