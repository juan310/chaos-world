extends RefCounted
# Staged encounters, in-memory only. Never use the campaign save.
const A=preload("res://abyss.gd")
const Shot=preload("res://depth_film.gd")
var strikes:=0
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
		c.level=A.Levels[i]-1
		test(not A.unlocked(p,i),"level gate "+A.Places[i])
		c.level=60
		if i==0:
			test(not A.unlocked(p,6),"lock on eclipse")
			var freq:=0
			for x in 60000:
				if A.hunt(Vector2(1234+x*32,554),4,15)>=0: freq+=1
			print("ABYSS hunts ",freq," / 60000")
			l.worn.weapon=A.whip(60)
		for j in i: p.cleared[A.Places[j]]=true
		for j in 7: l.worn[A.Gear[j][0]]=A.prize(j)
		l.load_state(JSON.parse_string(JSON.stringify(l.save_state())))
		test(l.seal_count()==7 and h.weapon_kind()=="whip","equipment round trip")
		c.hp=c.hp_max
		for ally in [m.pip,m.ione]:
			if is_instance_valid(ally): ally.set_away(true)
		A.gate(p,i)
		if m._dun==null:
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
	if t==56:
		h.global_position=b.global_position+Vector2(-106,0)
		m.cam.zoom=Vector2.ONE*2.25
		m.cam.position=h.global_position
		m.cam.reset_smoothing()
		strikes=c.hits
	if t in [64,92,119]: h.want_attack(Vector2.RIGHT)
	if t==77 or t==112: Shot.snap(m.get_viewport(),folder+"/lord%d_%d"%[i,t])
	if i==0 and t>=60 and t<138: Shot.snap(m.get_viewport(),folder+"/whip_%03d"%(t-59))
	if t==138:
		print("ABYSS strikes ",c.hits-strikes," boss ",b.hp)
		l.bag.clear()
		for j in 40: l.bag.append(A.whip(5))
		var n:int=l.silk_cache.size()
		d._on_killed(b)
		test(l.silk_cache.size()==n+1 and l.silk_cache.back().get("seal",-1)==i and p.cleared.has(A.Places[i]),"cached "+A.Gear[i][1])
		l.bag.clear()
		if i==6: p.sheet.show("bag")
	if i==6 and t==148: Shot.snap(m.get_viewport(),folder+"/seals")
	return t>=150
