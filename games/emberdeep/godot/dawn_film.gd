extends RefCounted
# Review capture writes one MJPEG stream per scene instead of thousands of files.
const FPS := 20
var stream:FileAccess
static func shots(full:bool)->Array:
	var out:=[]
	var list:=["elyndra","mercy","instinct","sacred","wings","awaken","dream","mirror","twins"]
	if full: list=["sunfall","elyndra","lamp"]
	for id in list:
		out.append(["Wick's End",1.6,.5,Vector2.ZERO,id,{"story":id,"dawnfilm":new(),"full":full,"wait":900}])
	if not full: out.append(["Wick's End",1.6,.5,Vector2.ZERO,"Trials",{"trial_dawn":true,"dawnfilm":new(),"wait":120}])
	return out

func run(m,f,folder:String)->bool:
	m._film_t+=1
	var t:int=m._film_t
	if f.has("trial_dawn"): return trials(m,t,folder)
	var s=m.cut
	if t<4: return false
	var j:=t-4
	if j==0: print("DAWN ",s.film_info())
	if t==19: print("DAWN music ",f.story," ",m.music.mood," ",m.music._voices[m.music._front].playing)
	if f.full:
		if j==0: stream=FileAccess.open(folder+"/"+f.story+".mjpg",FileAccess.WRITE)
		if j>=roundi(s._len*FPS):
			if stream: stream.close()
			return finish(m)
		s.seek(float(j)/FPS)
		capture(m.get_viewport(),folder,f.story,j)
	else:
		if j>=s._shots.size()*6: return finish(m)
		var shot:int=j/6
		s.seek(34.0 if f.story=="elyndra" and shot==7 else s.shot_time(shot))
		if j%6==4: capture(m.get_viewport(),folder,f.story,shot)
	return false

func finish(m)->bool:
	if m._film_i==m._film_list.size()-1:
		m.music.film_on=false
		for v in m.music._voices:
			v.stop()
			v.stream=null
	return true

func capture(vp:Viewport,folder:String,id:String,j:int):
	await RenderingServer.frame_post_draw
	var im:=vp.get_texture().get_image()
	im.resize(1152,648,Image.INTERPOLATE_LANCZOS)
	if stream: stream.store_buffer(im.save_jpg_to_buffer(.93))
	else: im.save_jpg("%s/%s_%03d.jpg"%[folder,id,j],.93)

func check(result:bool,what:String):
	print("REBORN ", "OK " if result else "FAIL ",what)

func trials(m,t:int,folder:String)->bool:
	if not m._film: return true
	var s=m.story
	var p=m.play
	var c=m.combat
	if t==2:
		s.active=true
		s.ready_up({})
		check(s._queue==["sunfall","elyndra","lamp"],"opening order")
		var data=s.save_state()
		s._after.clear()
		s._queue.clear()
		s.ready_up(data)
		check(s._queue==["sunfall","elyndra","lamp"],"prologue round trip")
		s._queue.clear()
		s.seen.elyndra=true
		s.home_dream()
		s.home_dream()
		check(s._queue==["dream"],"dream once")
		s._queue.clear()
		c.last_fight=-99.
		for i in 5:
			c.level=10*(i+1)
			s._memory_after=0.
			check(s.memory_check() and s._queue==[s.MEMORIES[i]],s.MEMORIES[i])
			s.seen[s.MEMORIES[i]]=true
			s._queue.clear()
		s.active=false
		var before:float=c.hero_damage()
		c.sun=100.
		c.spend("sunflare")
		check(c.dawn_time==8. and is_equal_approx(c.hero_damage(),before*1.25),"awakening")
		for row in p._places:
			if row[1]=="shrine":
				p.visited[row[0]]=true
				m.hero.global_position=row[2]
				break
		c.level=19
		check(not s.can_enter(s.CHOIR),"lv19 locked")
		c.level=20
		check(s.can_enter(s.CHOIR) and not s.can_enter(s.VIGIL),"first shrine")
		p.scenes_menu()
		p._choose(0)
	if t==6 or t==30:
		var first:=t==6
		var title:String=s.CHOIR if first else s.VIGIL
		var boss_name:String="The Voiceless Cantor" if first else "Aurel, First Torch-bearer"
		var dn=m._dun
		check(dn!=null and dn.place_name==title and dn.boss.display_name==boss_name,title+" boss")
		if dn!=null:
			m.hero.global_position=dn.boss.global_position+Vector2(0,112)
			m.cam.global_position=m.hero.global_position-Vector2(0,56)
			m.cam.reset_smoothing()
	if t==12 or t==36:
		capture(m.get_viewport(),folder,"trial",0 if t==12 else 1)
	if t==16 or t==40:
		if m._dun!=null:
			var before:int=p.loot.bag.size()+p.loot.silk_cache.size()
			p.dungeon_cleared(m._dun.place_name,"Trial")
			check(p.loot.bag.size()+p.loot.silk_cache.size()==before+3,"three rewards")
			m._leave_dungeon()
	if t==22:
		c.last_fight=-99.
		c.level=40
		check(not s.can_enter(s.CHOIR) and s.can_enter(s.VIGIL),"second shrine")
		p.scenes_menu()
		p._choose(0)
	if t==45:
		c.last_fight=-99.
		for key in ["hearth","bell","tide","forge","glass","thorn","pearl","storm"]: s.shards[key]=true
		s._ending_menu()
		check("Go back" in p._menu.back()[0],"all shards can defer")
		p._choose(p._menu.size()-1)
		check(s.memory_check() and s._queue==["mirror"],"reconciliation")
		s._queue.clear()
		s.seen.mirror=true
		s._ending_menu()
		check("Ninth Light" in p._menu.back()[0],"secret unlocked")
	if t==49: capture(m.get_viewport(),folder,"trial",2)
	if t==52:
		p._choose(p._menu.size()-1)
		check(s.choices.get("ending")=="twins" and s._queue==["twins"],"ending queued")
		s._after.clear()
		s.seen.clear()
		s._queue.clear()
		s.active=true
		s.ready_up({"ch":4,"seen":["sunfall","lamp"]})
		check(s.seen.has("elyndra") and s.seen.has("wings") and s._queue.is_empty() and s.ch==4,"returning player")
		s.active=false
		var enemy=m._spawn_enemy("rat",m.hero.global_position+Vector2(0,70),1)
		enemy.hp_max=10000.
		enemy.hp=10000.
		c.level=30
		c._strike(enemy,Vector2.DOWN,{"id":"fin","mult":.1})
		check(enemy._burn_t==2.,"sacred finisher")
		c.hp=c.hp_max*.5
		enemy.hp=1.
		c._strike(enemy,Vector2.DOWN,{"id":"a1"})
		check(c._mercy_cd==12. and c.hp>=c.hp_max*.549,"first memory heal")
		c.ember=0.
		c.calling._dodge_cd=0.
		c.calling.dodged(m.hero.global_position,enemy)
		check(c.ember>=20. and c._iframes>=.38,"perfect dodge")
	if t==64:
		for player in c.snd._players:
			player.stop()
			player.stream=null
		c.snd.on=false
	if t==110: return finish(m)
	return false
