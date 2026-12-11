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
	var plain=c.hp_max
	for slot in l.SLOTS:
		for r in 5:
			var item=l.make(33,"foe",slot,r)
			assert(item.slot==slot and item.aff.has(l.MAIN[slot]))
			l._compare(item)
	var old=l.make(10,"foe","armour",4)
	l.load_state({"worn":{"armour":old}})
	assert(l.worn.armour==old and l.worn.helmet.is_empty() and l.SLOTS.size()==7)
	l.load_state({})
	assert(c.hp_max==plain)
	var wins=0
	for k in 5000:
		if not l.roll_silk(33).is_empty(): wins+=1
	print("set pieces from 5000 rolls ",wins)
	assert(wins>1850 and wins<2150)
	for i in 5:
		var item: Dictionary = {}
		for k in 100:
			item=l.roll_silk(33)
			if item.size(): break
		assert(l.worn[item.slot].is_empty())
		l.give(item,h.position)
		ui.cell=ui.COLS
		ui._confirm()
		assert(l.silk_count()==i+1)
		assert(h._parts.kit.size()==i+1 and h._parts.kit[item.slot]==h._parts.Outfit.SILK)
		assert(c.gear.webproof==(i==4))
		assert(is_equal_approx(c.gear.harm,l.total("harm")+(0.06 if i>=1 else 0.0)))
	var full=c.hp_max
	assert(full>plain and is_equal_approx(c.gear.dmg,0.18))
	for slot in l.SILK:
		assert(ui.ArmourIcons.icon(slot,true).get_width()==26)
		ui.cell=l.SLOTS.find(slot)
		ui._confirm()
		assert(l.silk_count()==4 and not c.gear.webproof)
		assert(not h._parts.kit.has(slot))
		ui.cell=ui.COLS
		ui._confirm()
		assert(l.silk_count()==5 and c.hp_max==full)
	for i in 50: l.give(l.silk_piece("arms",33),Vector2.ZERO)
	assert(l.bag.size()+l.silk_cache.size()==50 and not l.silk_cache.is_empty())
	var data=JSON.parse_string(JSON.stringify(l.save_state()))
	l.load_state(data)
	assert(h._parts.kit.size()==5 and h._arm.armor_style==h._parts.Outfit.SILK)
	assert(l.bag.size()+l.silk_cache.size()==50 and c.hp_max==full and c.gear.webproof)
	ui.cell=ui.COLS-1
	var count=l.silk_cache.size()
	ui._confirm()
	assert(count==l.silk_cache.size())
	l.bag.pop_back()
	ui._confirm()
	assert(count==l.silk_cache.size()+1)
	ui.cell=ui.COLS
	ui._move(0,-1)
	assert(ui.cell==0)
	ui._move(0,1)
	assert(ui.cell==ui.COLS)
	var twin=l.bag[0]
	l.sell(twin)
	assert(l.silk_count()==5)
	print("PASS 35 ordinary items, legacy chest, set, UI equip/remove, bonuses, cache, JSON, duplicate sale")
	m.play=p
	m.combat=c
	m.hero=h
	l.load_state({})
	var dn=P.DungeonS.new()
	m._dun=dn
	dn.cleared=true
	dn.main=m
	dn.place_name=P.Widow.CAVE
	p.cleared[dn.place_name]=true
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
	assert(dn.widow_rematch and not dn.cleared and dn.has_key and dn.boss is P.Widow)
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
	assert(dn.cleared and p.cleared.has(dn.place_name) and dn.chests.size()==before)
	assert(l.bag.size()==1 and l.bag[0].set_id=="widow" and xp==c.xp)
	print("PASS rematch, no duplicate clear, one reward, story progress preserved")
	l.load_state(data)
	var w=dn.boss
	w.snares=[[h.position-Vector2(35,0),h.position+Vector2(35,0),0.0]]
	w._hazards(0.02,h.position)
	assert(w.snares.is_empty() and h.chill_t==0)
	l.take_off(l.worn.helmet) # make room in the full bag first if needed
	if l.silk_count()==5:
		l.bag.clear()
		l.take_off(l.worn.helmet)
	w.snares=[[h.position-Vector2(35,0),h.position+Vector2(35,0),0.0]]
	w._hazards(0.02,h.position)
	assert(not w.snares.is_empty() and h.chill_t>0)
	print("PASS five pieces cut silk on contact, four pieces still snared")
	p.free()
	quit()
