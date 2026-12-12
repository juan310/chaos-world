extends "res://solmere.gd"
## The three lost wheels and the six bridges. Only the streets keep a race
## in progress. Saved characters resume at the ferry on safe planks.
const Chart=preload("res://bell_chart.gd")
const NOTES=["Keel","Gull","Moon"]
const BANKS=["West Kilns","East Gardens","South Quay"]
const ORDER=[2,0,1]
const BEDS_TIME=78.0
const FLOOD_TIME=40.0
const RACE_TIME=46.0
var low:=true
var timer:=BEDS_TIME
var wheels:=0
var fixed:=false
var record:=0.0
var prize_day:=-1
var pearls:=0
var pearl_day:=-1
var secret:=0

func _init():
	NAME="Bellwater"
	KEY="bell"
	FARE=15
	FACTION_ORDER=[]
	NPCS={
		"ora":["Ora, ferry pilot","sailor","c"],
		"ness":["Ness, last clockmaker","keeper","c"],
		"fen":["Fen, relay marshal","courier","c"],
		"ril":["Rill, pearl diver","lakefisher","c"],
		"joss":["Joss, keeper of the Drift","hostess","c"],
		"baker":["Yarrow, salt baker","cook","c"],
		"toll":["Toll, a mudlark","child","c"],
		"dara":["Dara, night watch","deepwatch","c"]}
	USE_LABEL={"bell:log":"Read the drowned logbook","bell:chart":"Study the sea chart"}
	HOME_TALK=["My mother rowed me to school. I walked the same way home.","When that bell fell quiet, a hundred little crabs moved in.","Our windows face the water. The doors used to, too."]
	var names:={"house":"a canal house","smith":"the West Kilns","bakery":"Saltcrust Bakery","market":"the Net Market","inn":"the Drift Inn","beacon":"the Clock Chamber"}
	for h in names:
		HOUSES[h].name=names[h]
		var first=HOUSES[h].first
		HOUSES[h].floors[first].name=names[h]
	USE_LABEL["bell:ebb"]="Inspect the stopped pendulum"
	USE_LABEL["bell:flood"]="Inspect the salt-stained safe"
	for id in ["ebb","flood"]:
		HOUSES[id]=HOUSES.beacon.duplicate(true)
		HOUSES[id].name="Ebb Tower" if id=="ebb" else "Flood Tower"
		HOUSES[id].floors.top.name=HOUSES[id].name
		HOUSES[id].floors.top.w=11
		HOUSES[id].floors.top.floor="f_u_tile"
		HOUSES[id].floors.top.wall="w_u_stone"
	RECIPES["ebb/top"]=[["i_millstone","center","bell:ebb","candle"],["i_bookcase","back","",""],["i_candles","side","","candle"],["i_rack","back","",""],["i_rug","rug","",""],["i_crates","side","",""]]
	RECIPES["flood/top"]=[["i_chest","center","bell:flood","candle"],["i_nets","back","",""],["i_sacks","side","",""],["i_barrel","corner","",""],["i_bookcase","back","",""],["i_telescope","side","",""]]
	HOUSES.inn.floors.hall.w=16
	HOUSES.beacon.floors.top.w=14
	HOUSES.beacon.floors.top.d=8
	RECIPES["beacon/top"]=[
		["i_desk","bar","npc:ness","candle"],["k:ness","npc:ness","",""],
		["i_maptable","center","bell:chart","candle"],["i_telescope","side","bell:log",""],
		["i_bookcase","back","",""],["i_bookcase","back","",""],["i_crates","corner","",""],["i_stool","side","",""],["i_nets","back","",""],["i_millstone","side","",""],
		["i_candles","side","","candle"],["i_rug","rug","",""]]
	RECIPES["inn/hall"]=[
		["i_bar","bar","npc:joss","candle"],["k:joss","npc:joss","",""],
		["i_kegs","back","",""],["i_hearth","back","","hearth"],["i_rug","rug","",""],
		["i_roundtable","center","","candle"],["i_stool","around","",""],["i_stool","around","",""],
		["i_roundtable","side","","candle"],["i_kegs","corner","",""],["i_plant","side","",""],["i_bench","side","",""],["i_banner","back","",""],["i_barrel","corner","",""],["i_shelf","side","",""]]
	RECIPES["bakery/shop"]=[
		["i_bar","bar","npc:baker","candle"],["k:baker","npc:baker","",""],["i_hearth","back","","hearth"],
		["i_sacks","side","",""],["i_shelf","side","",""],["i_roundtable","center","","candle"]]

func _process(_dt:float)->void:
	pass

func guests(_h:String,_fl:String)->Array:
	return []

func save_state()->Dictionary:
	return {"visits":visits,"wheels":wheels,"fixed":fixed,"low":low,"timer":timer,"record":record,
		"prize":prize_day,"pearls":pearls,"day":pearl_day,"secret":secret}

func load_state(d)->void:
	if not d is Dictionary: return
	visits=int(d.get("visits",0))
	wheels=int(d.get("wheels",0))&7
	fixed=bool(d.get("fixed",false)) and wheels==7
	low=bool(d.get("low",true))
	timer=clampf(float(d.get("timer",BEDS_TIME)),0,BEDS_TIME if low else FLOOD_TIME)
	record=maxf(0,float(d.get("record",0)))
	prize_day=int(d.get("prize",-1))
	pearls=int(d.get("pearls",0))&7
	pearl_day=int(d.get("day",-1))
	secret=clampi(int(d.get("secret",0)),0,2)

func _choice(words:String,fn:Callable,cost:=0)->Array:
	return [words,cost,true,"call",fn]

func _menu(title:String,words:String,opts:Array):
	var rows:Array=society._lines(words,Color("ffe3ad"))
	rows.append_array(opts)
	rows.append(["Leave",0,true,"leave",null])
	play._open(title,rows)

func objective()->String:
	if fixed: return "Relay Court for the race. Rill buys the high tide catch."
	if wheels==7: return "Take the three wheels north to Ness at the Tide Clock."
	if not low: return "High water. Ask Ora to wait for the ebb, or fish the crossings."
	return "Find the brass wheels on the three sandbars. M opens the chart."

func talk(id:String)->void:
	if not NPCS.has(id): return
	var opts: Array=[]
	var words:=""
	match id:
		"ora":
			words="My sister Ness cut the clock loose to save the fleet. Now half the city blames her for the flood. "+objective()
			opts.append(_choice("Return to "+str(main._city_from[1])+"   (free)",sail_menu))
			if not low and not fixed: opts.append(_choice("Wait on the pier until the tide drops",shift))
			if fixed: opts.append(_choice("Ring for "+("high water" if low else "low water"),shift))
			opts.append(_choice("Read the harbour log",logbook))
		"ness":
			if fixed:
				words="The bell has its voice back. Look inside the western tower at low tide. My mother hid something in the works." if secret<2 else "Hear that answer out beyond the reef? That’s Ora bringing the fleet home."
				opts.append(_choice("Ring for "+("high water" if low else "low water"),shift))
			elif wheels==7:
				words="Three wheels, three voices. Mother's song says the moon pulled the keel from the mud, and only then did the gull cry."
				opts.append(_choice("Fit the wheels and tune the bells",tune.bind(0)))
			else:
				words="I let the tide in. The boats floated over the reef, and the clock broke its teeth. The wheels washed onto the sandbars to the west, east and south."
				opts.append(_choice("Which wheels are still missing?",logbook))
		"fen":
			words="The relay follows the old mail route. West over the water, north past the clock, back down through the gardens. Cross six flags in order. You can ride."
			if fixed:
				words+=" First clear each day pays 65 gold, or 90 under 24 seconds. Best time   "+("%.1f s"%record if record>0 else "unclaimed")
				opts.append(_choice("Start the relay   /   46 seconds",main.city.start_run))
			else: words+=" We'll need the bells working to time you."
		"ril":
			words="Each high tide floats three blue pearls to the bridges. One at each side of Relay Court, one to the south. Lift them with E. I pay 55 gold for the lot, once per day."
			if pearls==7: words+=" You've already sold today's catch."
		"baker":
			words="There's sea salt in every loaf. One roll and you'll feel the warmth in your fingers."
			opts.append(["Buy a healing potion",play.POTION_COST,play.potions<play.potion_max,"potion",null])
			opts.append(_choice("Hot salt roll   /   restore health",heal,8))
		"joss":
			words="Our beds hang from the rafters. You'll sleep through the tide."
			opts.append(_choice("Stay the night   /   rest until morning",rest,12))
		"toll": words="I saw a little red crab holding the clock together. Don't tell the grown-ups. They'll put him to work."
		"dara": words="When you hear the tide turn, get up on the bridge. We keep the sluices shut till everyone is clear."
	_menu(npc_name(id),words,opts)

func heal():
	combat.hp=combat.hp_max
	play._say("Warm bread and salted butter. Health restored.")

func rest():
	main.pass_time_to(.29)
	combat.ember=100
	combat.hp=combat.hp_max
	main.hero.chill_t=0
	play._say("You wake to the sound of gulls at the Drift Inn.")
	play.save_game()

func logbook():
	var words:="The harbour log   /   Three wheels torn free."
	for i in 3:
		words+="   "+NOTES[i]+"  -  "+("recovered" if wheels&(1<<i) else BANKS[i])+"."
	_menu("The night the bell went silent",words+" "+objective(),[])

func tune(n:int):
	var opts: Array=[]
	for i in 3:
		opts.append(_choice("Ring "+NOTES[i],ring_note.bind(i,n)))
	_menu("Tide Clock    /    %d of 3"%n,"The moon lifted the keel. Then the gull cried.",opts)

func ring_note(i:int,n:int):
	if fixed or wheels!=7: return
	if ORDER[n]!=i:
		combat.sfx("menu",.7)
		_menu("A broken chord","The clapper sticks. Ness shakes her head and resets the wheels.",[_choice("Try again",tune.bind(0))])
		return
	combat.sfx("pickup",.85+.2*n)
	if n<2:
		tune(n+1)
		return
	fixed=true
	var duplicate:bool=main.pets.has("crab")
	var amount:=220 if duplicate else 110
	play.add_gold(amount)
	combat.give_xp(125)
	if not duplicate: main.pets.give("crab","Bellwater's smallest clockmaker")
	main.city.celebrate()
	play.save_game()
	_menu("The first bell","Every boat in the harbour answers. Ora rings twice for her sister. "+("Pinch is already yours. " if duplicate else "Pinch the harbour crab joins you. ")+"You earn %d gold and 125 XP. The relay opens and your passage here is free."%amount,[_choice("Raise the tide",shift)])

func shift():
	if not fixed and low: return
	if not main.city.try_tide(not low):
		play._say("Someone is on the sand. The lock must wait.")
		return
	play._say("Pearls on the bridges." if not low else "The lower paths are open.")
	play.save_game()

func collect(i:int):
	if not low or wheels&(1<<i): return
	wheels|=1<<i
	combat.sfx("pickup")
	play._say(NOTES[i]+" wheel recovered. "+objective())
	play.save_game()

func fish(i:int):
	if low or pearls&(1<<i): return
	pearls|=1<<i
	combat.sfx("pickup")
	if pearls==7:
		play.add_gold(55)
		play._say("Rill takes the three pearls and pays 55 gold. Come back tomorrow.")
	else: play._say("A tide pearl. Find the rest on the three bridges.")
	play.save_game()

func sail_menu()->void:
	main.leave_city(main._city_from[0],str(main._city_from[1]))

func _room_more(u:String)->bool:
	match u:
		"bell:ebb","bell:flood": tower(u=="bell:ebb")
		"bell:log": logbook()
		"bell:chart": main.minimap.reveal(main.outside_at(),60.0); play._say("You copy the shipping lanes near your home port.")
		_: return false
	return true

func tower(west:bool):
	if not fixed:
		play._say("The teeth are jammed. Repair the Tide Clock first.")
	elif secret==2:
		play._say("An empty hollow. A sketch of the sisters is scratched into the brass.")
	elif west and low:
		secret=1
		play.save_game()
		_menu("The hollow pendulum","A brass key drops into your palm. A note reads 'For my girls. One tower gives at ebb, the other at flood.'",[_choice("Raise the water and visit the eastern tower",shift)])
	elif secret==0:
		play._say("Search the western tower at low tide.")
	elif low:
		play._say("The key turns, but the float is down. Ask Ness to raise the tide.")
	elif west:
		play._say("The key fits the safe in the east tower at high tide.")
	else:
		secret=2
		play.gems.give("ember",1,main.hero.global_position)
		play.save_game()
		_menu("The sisters' inheritance","A Clear Ash Opal lies beside a note. 'Never mind the clock. If a crew is out there, bring them home.'",[])
