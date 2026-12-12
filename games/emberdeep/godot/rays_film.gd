extends RefCounted
# No save writes. Each shot samples the game camera and the live audio director.
const Score=preload("res://score.gd")
const Scenes=preload("res://scenes3d.gd")
const New=["papers","oath","ashwall","pearl","tempest","portlight","clockport","undertow"]
static func shots()->Array:
	var result:=[]
	for id in New:
		result.append(["Wick's End",1.6,.5,Vector2.ZERO,id,{"story":id,"rays":new(),"wait":135}])
	for id in Scenes.ORDER:
		if id not in New:
			result.append(["Wick's End",1.6,.5,Vector2.ZERO,id,{"story":id,"rays":new(),"wait":30 if id=="hearths" else 21}])
	return result

func check(ok:bool,label:String):
	print("RAYS ","PASS " if ok else "FAIL ",label)

func run(m,f,folder:String)->bool:
	m._film_t+=1
	var t:int=m._film_t
	var id:String=f.story
	if t==2 and id=="papers":
		for k in Score.THEMES:
			check(k in Scenes.ORDER and ResourceLoader.exists(Score.DIR+Score.THEMES[k]+".ogg"),"cue "+k)
		for name in ["road","ride","night","town","flags","battle","web","wing","wrath","siege","win","lost"]:
			check(ResourceLoader.exists(Score.DIR+name+".ogg"),"file "+name)
	if id in New and t>=4:
		var j:=t-4
		if j>=roundi(m.cut._len*8): return true
		m.cut.seek(j/8.)
		capture(m.get_viewport(),folder,id,j)
	if (id in New and t==32) or (id not in New and t==19):
		var s=m.music
		check(s.mood==Score.THEMES[id] and s._voices[s._front].playing,"playing "+id+" / "+s.mood)
		if m._film_i==m._film_list.size()-1:
			branches(m)
			m.music.film_on=false
			for v in m.music._voices:
				v.stop()
				v.stream=null
	return false

func branches(m):
	var s=m.story
	m.cut.stop()
	s._queue.clear()
	s.ch=7
	s._morrow("morrow1","slain")
	check(s.chapter().id=="regent","slain skips rematch")
	s.ch=7
	s._morrow("morrow1","spared")
	check(s.chapter().id=="duel2","spared keeps rematch")
	s.ch=11
	m.play.cleared["The Storm Eye"]=true
	m.play.cleared["The Tide Temple"]=true
	s._shards_from_dungeons()
	s._shards_from_dungeons()
	check(s.isle_shards()==2 and s._queue==["pearl","tempest"],"both island memories once")
	var data=s.save_state()
	s._queue.clear()
	s.ready_up(data)
	check(s._queue==["pearl","tempest"],"queued on resume")
	s.ch=13
	s._go_back()
	s.active=true
	check(s._ask=="" and s.target()!=Vector2.INF and s.choices.get("searching")==true,"defer ending")
	s.active=false
	var music=m.music
	var places=m.play._places
	var at=m.hero.global_position
	var sky=m.play.weather.kind
	m.play.weather.kind="clear"
	m.play._places=[]
	m.day_t=.46
	check(music._want(6.)=="road","day road")
	m.day_t=.94
	check(music._want(6.)=="night","night road")
	m.mounts.riding=true
	check(music._want(.1)=="ride","mount")
	m.mounts.riding=false
	m.play.weather.kind="storm"
	check(music._want(.1)=="storm","weather")
	m.play.weather.kind=sky
	m.play.fish.active=true
	check(music._want(.1)=="brook","fishing")
	m.play.fish.active=false
	for row in [["village","town"],["keep","court"],["port","sea"]]:
		m.play._places=[["Film town",row[0],at,300.,1]]
		check(music._want(.1)==row[1],"settlement "+row[0])
	m.play._places=places
	music.accent("ride",7)
	check(music._want(.1)=="ride","fast travel")
	music.accent("sea",9)
	check(music._want(.1)=="sea","sailing")
	m._fallen=.3
	check(music._want(.1)=="lost","fallen")
	m._fallen=0
	var foe=m._spawn_enemy("knight",m.hero.global_position+Vector2(75,0),32,"morrow")
	foe.boss=false
	foe.engage()
	check(music._want(.1)=="battle","hostile contact")
	foe.boss=true
	for pair in [["The Gloam Warden","lord"],["Morrow","vow"],["Brine Widow","web"],["Hoarwing","wing"],["The Heart of the Gloam","heart"]]:
		foe.display_name=pair[0]
		check(music._want(.1)==pair[1],"boss "+pair[1])
	foe.display_name="Brine Widow"
	foe.hp=foe.hp_max*.25
	check(music._want(.1)=="wrath","last phase")
	foe.dead=true
	music._slain(foe)
	check(music._want(.1)=="win","boss win")
	foe.queue_free()
	m.play.music_on=false
	check(not music._enabled(),"mute")
	m.play.music_on=true
	for port in ["solmere","lumen","bell"]:
		m.enter_city("Gallowsport",true,port)
		check(music._want(.1)==("bellwater" if port=="bell" else port),"city "+port)
	m.city.trial=1
	check(music._want(.1)=="flags","relay")
	m.city.trial=-1

func capture(vp:Viewport,folder:String,id:String,j:int):
	await RenderingServer.frame_post_draw
	var im:=vp.get_texture().get_image()
	im.resize(800,450,Image.INTERPOLATE_LANCZOS)
	im.save_jpg("%s/%s_%03d.jpg"%[folder,id,j],.93)
