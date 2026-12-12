extends RefCounted
# Isolated visual regression for Act I. Stage positions and kill gates, never force a save.
const Dungeon=preload("res://dungeon.gd")
const Combat=preload("res://combat.gd")
var hits:=0
var total:=0
var initial_level:=1

static func shots()->Array:
	var out:=[]
	var check:=new()
	for place in ["Emberdeep","Hollow Oak Den","Old Barrow","The Rat Warrens","The Catacombs","The Spiral Stair"]:
		out.append([place,2.,.45,Vector2.ZERO,place,{"dun":"passage","check":check,"wait":700}])
	for id in ["warden","relit","root"]:
		out.append(["Wick's End",1.8,.43,Vector2.ZERO,id,{"debrief":id,"check":check,"wait":260}])
	return out

static func verify(ok:bool,label:String):
	print("DEPTH ", "OK " if ok else "FAIL ",label)

static func snap(vp:Viewport,path:String):
	await RenderingServer.frame_post_draw
	var pic:=vp.get_texture().get_image()
	pic.resize(1280,720,Image.INTERPOLATE_LANCZOS)
	pic.save_jpg(path+".jpg",.95)

func sample(m,d):
	# Budget a complete sweep of all placed monsters, both ambush waves, chests and clear.
	var gain:int=60+20*d.level
	for e in d.foes:
		gain+=Combat.reward_for(e.level,e.boss,e.elite,initial_level)
	gain+=(10+5*d.level)*(d.chests.size()+6)+10*(6+3*d.level)
	total+=gain
	var balance:=total
	initial_level=1
	while initial_level<Combat.LEVEL_CAP and balance>=Combat.xp_cost(initial_level):
		balance-=Combat.xp_cost(initial_level)
		initial_level+=1
	print("BUDGET ",d.place_name," depth ",d.level," foes ",d.foes.size()," xp ",gain," total ",total," projected Lv ",initial_level," boss hp ",d.boss.hp_max," dmg ",d.boss.dmg)

func floor_test(m,d,folder:String)->bool:
	if not m._film: return true
	var t:int=m._film_t
	var h=m.hero
	var c=m.combat
	var num:int=m._film_i
	var dir:=folder+"/deep%d_"%num
	if t==1:
		print("DEPTH site ",d.place_name," ",d.rooms.size()," rooms ",d.W," x ",d.H)
		verify(d.rooms.size()>=16 and d.ambush_room==6,"long route with ambush")
		verify(d._before_gate.has(d._mid(d.last_hall-2)) and not d._before_gate.has(d._mid(1)) and d._reach({}).has(d._mid(1)),"key before gate")
		if num<2: sample(m,d)
		elif num>=4:
			var lord=d.boss
			print("DEPTH danger ",d.place_name," Lv ",lord.level," HP ",lord.hp_max," damage ",lord.dmg)
			verify(lord.level>=30 and lord.dmg>65.,"late lord pressure")
		if num==0:
			var raw:=784
			for lv in range(1,26): raw+=40+30*lv
			var lv:=1
			while raw>=Combat.xp_cost(lv):
				raw-=Combat.xp_cost(lv)
				lv+=1
			print("DEPTH previous XP replay ",lv)
		hits=c.hits
		if num==0:
			for slot in ["legs","armour","waist","arms","helmet"]:
				m.play.loot.worn[slot]=m.play.loot.silk_piece(slot,8)
			m.play.loot.apply()
		for ally in [m.pip,m.ione]:
			if is_instance_valid(ally): ally.set_away(true)
		m.cam.zoom=Vector2.ONE*2.2
	if t==18:
		d._spring_ambush()
		verify(d._gate_sets.ambush.shut,"ambush seals")
		for e in d.ambush_foes: c.dot(e,100000.,Color.WHITE)
	# Crypt undead can drop to one HP. Finish them on the ground in either wave.
	if t>=19 and t<29:
		for e in d.ambush_foes:
			if is_instance_valid(e) and not e.dead: c.dot(e,100000.,Color.WHITE)
	if t==29:
		verify(d.ambush_state==2 and not d._gate_sets.ambush.shut,"ambush reopens")
		c.last_fight=-100.
		verify(d.lantern_passage() and h.global_position.distance_to(d.position+d.room_centre(6))<2.,"lantern checkpoint")
	if t==39:
		c.dot(d.keybearer,100000.,Color.WHITE)
		if is_instance_valid(d.keybearer) and not d.keybearer.dead: c.dot(d.keybearer,100000.,Color.WHITE)
		if is_instance_valid(d.key_node): h.global_position=d.key_node.global_position
	if t==44:
		verify(d.has_key and not d._gate_sets.boss.shut,"hall key opens boss path")
		h.global_position=d.position+d.room_centre(1)+Vector2(0,84)
		m.cam.position=h.global_position+Vector2.UP*38.
		m.cam.reset_smoothing()
		m.play._banner_t=0.
	if t==63:
		print("DEPTH outfit ",d.place_name," ",m.play.loot.worn.helmet.get("name","starter"))
		snap(m.get_viewport(),dir+"lord")
	if t>=65 and t<175:
		var delta:Vector2=d.boss.global_position-h.global_position
		if delta.length()>54: h.set_move_input(delta.normalized())
		elif h._buf=="": h.want_attack(delta.normalized())
		if num==0 and t%2==0: snap(m.get_viewport(),dir+"fx%03d"%t)
	if t==177:
		print("DEPTH hits ",c.hits-hits)
		if num==0: verify(c.hits>hits,"hero landed real attacks")
		if d.place_name=="The Spiral Stair":
			verify(d.boss.level==Combat.LEVEL_CAP,"final dungeon level")
			c.level=Combat.LEVEL_CAP-1
			c.xp=c.xp_need()-1
			c.last_fight=c._clock
			c.hp=120.
			var before:int=c.points
			c.give_xp(1000000)
			c.give_xp(1000000)
			verify(c.at_cap() and c.level==60 and c.xp==0 and c.points==before+3 and c.xp_progress()==1.,"level cap on overflow and repeat awards")
			verify(c.hp<=130.,"no free combat refill")
			verify(Combat.reward_for(8,false,false,30)<3,"trivial farm returns")
			c.level=72
			c.give_xp(100000)
			verify(c.level==72 and c.points==before+3,"legacy veteran kept without runaway levelling")
		h.set_move_input(Vector2.ZERO)
		# Only test return interaction here. Boss mechanics have a separate trial.
		d.cleared=true
		verify(d.lantern_passage() and m._dun==null,"lantern exit")
	return t>=180

func scene(m,f,folder:String)->bool:
	if not m._film: return true
	m._film_t+=1
	var t:int=m._film_t
	if t==1:
		m.cut.play(f.debrief,false)
		print("DEPTH scene ",f.debrief," ",m.cut._shots.size()," ",m.play.loot.worn.helmet.get("name","starter"))
		m.cut.seek(m.cut.shot_time(0))
	if (t-1)%14==0:
		m.cut.seek(m.cut.shot_time((t-1)/14))
	if t%14==12:
		snap(m.get_viewport(),folder+"/scene_%s_%d"%[f.debrief,t/14])
	return t>=14*m.cut._shots.size()
