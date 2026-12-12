extends Node
## The Eight Rays. Two overlapping stereo streams, including during paused cinematics.
## Source and cue sheets in tools/eight_rays.py. music.gd retains the original synth.
const THEMES := {
	"elyndra":"dawn","mercy":"brook","instinct":"vow","sacred":"lumen","wings":"fall","awaken":"flames",
	"dream":"cinder","mirror":"heart","twins":"dawn",
	"sunfall":"fall", "lamp":"cinder", "guttering":"ash", "warden":"lord", "relit":"flames",
	"bell":"crypt", "ledger":"sea", "forge":"vow", "furnace":"storm", "root":"brook",
	"gates":"court", "king":"ash", "papers":"crypt", "oath":"vow", "ashwall":"cinder",
	"regent":"fall", "morrow":"court", "fog":"sea", "pearl":"lumen", "tempest":"storm",
	"rim":"deep", "heart":"heart", "dawn":"dawn", "crowned":"crown", "hearths":"flames",
	"portlight":"solmere", "undertow":"lumen", "clockport":"bellwater"
}
const FAST := ["lord","web","vow","wing","heart","wrath","battle","siege","flags"]
const TOWNS := ["town","city","castle","keep","port","village","start","homestead","camp"]
const DIR := "res://assets/score/"
var main
var combat
var play
var mood := ""
var film_on := false
var _voices: Array[AudioStreamPlayer] = []
var _front := 0
var _tick := 0.0
var _battle := 0.0
var _hold := 0.0
var _special := ""
var _boss_hold := 0.0
var _danger := ""
var _note: Label
var _title := false
var _fade := 1.25
var _elapsed := 0.0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var a := AudioStreamPlayer.new()
		a.volume_db = -80
		add_child(a)
		_voices.append(a)

func title():
	_title = true
	_switch("cinder")

func setup(m):
	_title = false
	main = m
	combat = m.combat
	play = m.play
	combat.killed.connect(_slain)
	_tick = 0

func _slain(e):
	if e.get("boss")==true or e.has_meta("chief"):
		_battle = 0
		_boss_hold = 0
		accent("win",6.2)

func accent(id:String, seconds:float):
	_special = id
	_hold = seconds
	_tick = 0

func _enabled()->bool:
	return _title or (main!=null and (not main._film or film_on) and play.music_on and combat.snd.on)

func _process(dt:float):
	if not _enabled():
		if not mood.is_empty():
			for voice in _voices: voice.stop()
			mood = ""
		_hold = 0
		_tick = 0
		return
	_tick -= dt
	if _tick<=0 and not _title:
		var want := _want(.10-_tick)
		_tick = .10
		if want!=mood: _switch(want)
	_elapsed += dt
	var ratio := clampf(_elapsed/_fade,0,1)
	var db := -11.0 if _title or main.cut.playing else (-12.5 if mood in FAST else -14.0)
	for i in 2:
		var v:=_voices[i]
		if not v.playing: continue
		var gain:=sin(ratio*PI*.5) if i==_front else cos(ratio*PI*.5)*float(v.get_meta("gain",1.0))
		v.volume_db=db+linear_to_db(maxf(.0001,gain))
		if ratio>=1 and i!=_front: v.stop()
	if film_on and not main.cut.playing:
		if _note==null:
			var layer:=CanvasLayer.new()
			layer.layer=30
			add_child(layer)
			_note=Label.new()
			layer.add_child(_note)
			_note.position=Vector2(10,150)
		_note.text="Music   %s   %.1fs"%[mood,_voices[_front].get_playback_position()]

func _switch(id:String):
	var stream:=load(DIR+id+".ogg") as AudioStreamOggVorbis
	if stream==null: return
	stream.loop=id not in ["win","lost"]
	var old:=_voices[_front]
	old.set_meta("gain",clampf(db_to_linear(old.volume_db+13),0,1))
	_front=1-_front
	var now:=_voices[_front]
	now.stream=stream
	now.volume_db=-80
	now.play()
	_elapsed=0
	_fade=.45 if id in FAST or id in ["win","lost"] else 1.55
	mood=id
	if film_on: print("SCORE PLAY ",id," ",snappedf(stream.get_length(),.01))

static func boss_theme(e)->String:
	var who:=str(e.display_name).to_lower()
	if "heart of the gloam" in who: return "heart"
	if e.hp_max>0 and e.hp/e.hp_max<=.34: return "wrath"
	if "widow" in who or "tarantula" in who: return "web"
	if "morrow" in who or "maelis" in who: return "vow"
	if "hoarwing" in who or "dragon" in who: return "wing"
	return "lord"

func _want(dt:float)->String:
	if main.cut.playing:
		_hold=0
		_boss_hold=0
		_battle=0
		return THEMES.get(main.cut.id,"cinder")
	if combat.hp<=0 or main._fallen>0:
		_hold=0
		_battle=0
		_boss_hold=0
		return "lost"
	_hold=maxf(0,_hold-dt)
	if main.story._ask!="":
		return "cinder" if main.story._ask=="ending" else "ash"
	if main._in_city:
		_battle=0
		_boss_hold=0
		if main._city_id=="bell": return "flags" if main.city.trial>=0 else "bellwater"
		return "lumen" if main._city_id=="lumen" else "solmere"
	var at:Vector2=main.hero.global_position
	var foes:=0
	var danger:=""
	for e in combat.enemies:
		if not is_instance_valid(e) or e.dead or not e.is_processing(): continue
		if str(e.get("state")) in ["wander","return","down","sleep","idle"]: continue
		var chief:bool=e.get("boss")==true or e.has_meta("chief")
		if at.distance_squared_to(e.global_position)>(1254400 if chief else 270400): continue
		if chief:
			danger=boss_theme(e)
			break
		foes+=1
	if danger!="":
		_danger=danger
		_boss_hold=2.0
		_hold=0
	else:
		_boss_hold=maxf(0,_boss_hold-dt)
	if _boss_hold>0: return _danger
	if _hold>0 and _special=="win": return "win"
	if not main.indoors() and not main.siege.siege.is_empty(): return "siege"
	if main._dun!=null and main._dun.pit and main._dun.pit_state==1: return "battle"
	_battle=4.0 if foes>0 else maxf(0,_battle-dt)
	if _battle>0: return "battle"
	if main._dun!=null: return "crypt" if main._dun.kind=="crypt" else "deep"
	if play.fish!=null and play.fish.active: return "brook"
	if _hold>0: return _special
	for p in play._places:
		if p[1] not in TOWNS or at.distance_to(p[2])>float(p[3])+4.0*main.T: continue
		if p[0]=="Last Bell" or p[1] in ["castle","keep"]: return "court"
		return "sea" if p[1]=="port" else "town"
	if main.indoors(): return "town"
	if play.weather!=null and play.weather.kind=="storm": return "storm"
	if main.mounts!=null and main.mounts.riding: return "ride"
	return "night" if main.is_night() else "road"
