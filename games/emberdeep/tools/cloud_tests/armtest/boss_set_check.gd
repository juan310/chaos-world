extends SceneTree
## No disk saves. Exercise real gear, kill bonuses and the character sheet.
const P = preload("res://play.gd")
const C = preload("res://combat.gd")
const H = preload("res://hero.gd")
class Trial:
	extends RefCounted
	var play
	var combat
	var hero
	func is_elite_kind(_k): return false
	func _kind_for(_r,_i): return "skel"
	func special_for(_r,_i): return "spider"
	var pets
	var base
	var _film := true
	var _dun
	func _say(_msg): pass

func _initialize(): call_deferred("run")

func run():
	seed(82)
	var m=Trial.new()
	var p=P.new()
	p.main=m
	var c=C.new()
	root.add_child(c)
	p.combat=c
	c.snd=null
	var h=H.new()
	h.auto_process=false
	root.add_child(h)
	c.hero=h
	h.combat=c
	p.hero=h
	p.loot=P.Loot.new()
	var l=p.loot
	l.setup(p)
	var ui=P.CharScreen.new()
	ui.setup(p)
	ui.show("bag")
	m.hero=h
	m.play=p
	m.combat=c
	var dummy=Target.new()
	root.add_child(dummy)
	for id in l.Sets.DATA:
		l.load_state({})
		var n:=0
		for i in 5000:
			if not l.roll_set(id,33).is_empty(): n+=1
		assert(n>1850 and n<2150)
		for i in 5:
			var it: Dictionary={}
			for k in 100:
				it=l.roll_set(id,33)
				if not it.is_empty(): break
			assert(not it.is_empty() and l.worn[it.slot].is_empty())
			l.give(it,h.position)
			ui.cell=ui.COLS
			ui._confirm()
			assert(l.set_count(id)==i+1 and h._parts.kit.size()==i+1)
			for key in l.Sets.DATA[id].bonus:
				var extra:float=l.Sets.DATA[id].bonus[key] if i>=1 else 0.0
				assert(is_equal_approx(c.gear[key],l.total(key)+extra))
		assert(c.gear.full_set==id)
		for i in 42: l.give(l.Sets.piece(id,"legs",33),Vector2.ZERO)
		l.load_state(JSON.parse_string(JSON.stringify(l.save_state())))
		assert(l.silk_cache.size()>0 and l.silk_cache[0].set_id==id and l.set_count(id)==5)
		var stats=c.gear.duplicate()
		var hp=c.hp_max
		l.apply()
		assert(c.hp_max==hp and c.gear==stats)
		c.hp=hp*0.5
		dummy.fatal=false
		seed(57)
		c._strike(dummy,Vector2.RIGHT,{"poise":10,"crit":-1.0})
		var ordinary=dummy.damage
		match id:
			"barrow": assert(dummy.guard==14.0)
			"bell":
				seed(57)
				c._strike(dummy,Vector2.RIGHT,{"skill":true,"crit":-1.0})
				assert(absf(dummy.damage-ordinary*1.22)<=1.15)
			"forge":
				assert(dummy.fire==0.0)
				c._strike(dummy,Vector2.RIGHT,{"id":"h1"})
				assert(dummy.fire>0.0)
			"rime":
				assert(dummy.cold==0)
				c._strike(dummy,Vector2.RIGHT,{"crit":1.0})
				assert(dummy.cold==1)
			"rose":
				dummy.fatal=true
				c._strike(dummy,Vector2.RIGHT,{"ally":true})
				assert(is_equal_approx(c.hp,hp*0.5))
				c._strike(dummy,Vector2.RIGHT,{})
				assert(is_equal_approx(c.hp,hp*0.54))
		if l.Sets.RELICS.has(id):
			assert(c.gear.element==id and c.gear.weapon_element=="")
			var weapons:=0
			var plates:=0
			for i in 5000:
				var drop=l.roll_hunt(id,33)
				if drop.get("relic_id")==id: weapons+=1
				if drop.get("set_id")==id: plates+=1
			assert(weapons>850 and weapons<1150 and plates>1850 and plates<2150)
			l.give(l.Sets.weapon(id,33),h.position)
			l.load_state(JSON.parse_string(JSON.stringify(l.save_state())))
			assert(l.silk_cache.back().relic_id==id)
			l.worn.weapon=l.silk_cache.pop_back()
			var base_title: String=l.worn.weapon.name
			l.worn.weapon.name+=" +3"
			l.worn.weapon.plus=3
			assert(H.Blade.kind_of(base_title)==H.Blade.kind_of(l.worn.weapon.name))
			assert(H.Blade.artwork(H.Blade.kind_of(base_title),l.worn.weapon.name)==id)
			l.apply()
			assert(c.gear.element==id and c.gear.weapon_element==id)
			seed(26)
			c._strike(dummy,Vector2.RIGHT,{"crit":-1.0})
			var paired=dummy.damage
			for flag in ["ally","quiet"]:
				seed(26)
				c._strike(dummy,Vector2.RIGHT,{"crit":-1.0,flag:true})
				assert(absf(paired-dummy.damage*1.2)<1.2)
			print("PASS ",id," per 5000 hunts, relics ",weapons," armor ",plates)
		l.bag.clear()
		l.take_off(l.worn.helmet)
		assert(c.gear.full_set=="" and not h._parts.kit.has("helmet"))
		print("PASS ",id," equipment, JSON, powers, cache. Drops per 5000 = ",n)
	dummy.kind="skel"
	dummy.hp=34
	for school in ["dawn","tempest","eclipse","fire"]:
		assert(is_equal_approx(C.KnightFX.bonus(school,"",true,true,"h1",dummy),0.25))
		assert(is_equal_approx(C.KnightFX.bonus(school,"dawn",true,true,"h1",dummy),0.35))
	print("PASS four conditional powers and mixed elements")
	dummy.free()
	l.load_state({})
	for slot in ["legs","arms"]: l.worn[slot]=l.Sets.piece("barrow",slot,10)
	for slot in ["waist","helmet"]: l.worn[slot]=l.Sets.piece("forge",slot,10)
	l.apply()
	assert(c.gear.full_set=="" and is_equal_approx(c.gear.harm,l.total("harm")+0.05) and is_equal_approx(c.gear.dmg,l.total("dmg")+0.08))
	print("PASS mixed two-piece bonuses")
	for place in l.Sets.PLACE:
		for again in [false,true]:
			check_room(m,place,again)
	print("PASS first clear and rematch for all nine bosses")
	p.free()
	quit()

class Target:
	extends Node2D
	var body_h:=35.0
	var level:=1
	var boss:=false
	var elite:=false
	var damage:=0.0
	var kind:="rat"
	var hp:=100.0
	var hp_max:=100.0
	var guard:=0.0
	var fire:=0.0
	var cold:=0
	var fatal:=false
	func take_hit(hit,_dir,_kb,_stagger,_sec):
		damage=hit
		return fatal
	func break_poise(amount): guard=amount
	func burn(amount,_sec): fire=amount
	func afflict(effect,_sec):
		if effect=="chill": cold+=1

func check_room(m,place,again):
	var p=m.play
	var c=m.combat
	var l=p.loot
	l.load_state({})
	var dn=P.DungeonS.new()
	m._dun=dn
	dn.cleared=again
	dn.dread=dn.DREAD.has(place)
	if place in ["Old Barrow","Sorrowmere Crypts"]: dn.kind="crypt"
	dn.main=m
	dn.place_name=place
	if again: p.cleared[place]=true
	else: p.cleared.erase(place)
	dn.seed_n=absi(hash(dn.place_name))%1000003+1
	dn.position=Vector2(-90000,-60000)
	dn.region=3
	dn.level=31
	dn.sheet=load("res://assets/sprites.png")
	dn.meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	dn.atlas=ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://assets/interior.png")))
	dn.rects=JSON.parse_string(FileAccess.get_file_as_string("res://assets/interior.json"))
	dn.shader_code=preload("res://main.gd").DARK_SHADER
	root.add_child(dn)
	dn.setup()
	assert(dn.set_rematch==again and not dn.cleared and dn.has_key==again and dn.boss!=null)
	var before=dn.chests.size()
	var xp=c.xp
	seed(1)
	var state=0
	for i in 100:
		seed(i)
		if randf()<l.SILK_CHANCE:
			state=i
			break
	seed(state)
	dn._on_killed(dn.boss)
	dn._on_killed(dn.boss)
	assert(dn.cleared and p.cleared.has(place))
	assert(dn.chests.size()==before+(0 if again else 1))
	assert(l.bag.size()==1 and l.bag[0].set_id==l.Sets.PLACE[place])
	assert((xp==c.xp)==again)
	dn.free()
