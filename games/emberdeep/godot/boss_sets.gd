extends RefCounted
## Extra armor or weapon roll. Keep the durable slot and set IDs independent of the title.
const CHANCE := 0.40
const PLACE := {
	"Old Barrow":"barrow", "The Drowned Bell":"bell", "Saltgrave Sea Caves":"widow",
	"The Sunken Forges":"forge", "The Ice Caves":"rime", "Sorrowmere Crypts":"rose",
	"Sunken Chapel":"dawn", "The Storm Eye":"tempest", "Gravewatch":"eclipse"
}
const DATA := {
	"barrow":{"title":"Burial Gold","rank":2,"two":"Take 5% less damage","five":"Deal 40% more guard damage",
		"bonus":{"harm":0.05},"items":{
		"helmet":["Grave Crown",{"hp":36,"harm":0.02}], "armour":["Barrow Mantle",{"hp":185,"harm":0.07}],
		"arms":["Oath Fists",{"hp":28,"dmg":0.05}], "waist":["King's Tribute",{"hp":38,"gold":0.09}],
		"legs":["Tombstriders",{"hp":50,"harm":0.04}]}},
	"bell":{"title":"Deep Chime","rank":3,"two":"Gain 15% more Ember on hit","five":"Deal 22% more skill damage",
		"bonus":{"ember":0.15},"items":{
		"helmet":["Tide Mitre",{"hp":32,"ember":0.06}], "armour":["Drowned Vestment",{"hp":165,"harm":0.06}],
		"arms":["Echo Cuffs",{"hp":28,"crit":0.02}], "waist":["Bell Rope",{"hp":35,"ember":0.08}],
		"legs":["Tidewalkers",{"hp":45,"dmg":0.05}]}},
	"widow":{"title":"Widowweave","rank":4,"two":"Take 6% less damage","five":"Break floor webs and deal 10% more damage",
		"bonus":{"harm":0.06},"items":{
		"helmet":["Widowveil",{"hp":35,"crit":0.025}], "armour":["Widow's Carapace",{"hp":210,"harm":0.08}],
		"arms":["Venom Grips",{"hp":28,"dmg":0.08}], "waist":["Spinner's Sash",{"hp":35,"ember":0.09}],
		"legs":["Nightstalk Greaves",{"hp":55,"harm":0.04}]}},
	"forge":{"title":"Slagheart","rank":3,"two":"Deal 8% more damage","five":"Charged strikes ignite foes for 1.5 s",
		"bonus":{"dmg":0.08},"items":{
		"helmet":["Smelter's Visor",{"hp":40,"harm":0.03}], "armour":["Furnace Heart",{"hp":195,"harm":0.07}],
		"arms":["Crucible Grips",{"hp":30,"dmg":0.07}], "waist":["Anvil Chains",{"hp":40,"critx":0.08}],
		"legs":["Slag Sabatons",{"hp":50,"harm":0.03}]}},
	"rime":{"title":"Frostfang","rank":4,"two":"Add 5 points to critical chance","five":"Crits chill. Chill twice to freeze lesser foes",
		"bonus":{"crit":0.05},"items":{
		"helmet":["Winter Pelt",{"hp":35,"crit":0.03}], "armour":["White Hunger",{"hp":182,"harm":0.075}],
		"arms":["Frostclaws",{"hp":32,"critx":0.14}], "waist":["Hunt Cord",{"hp":36,"crit":0.02}],
		"legs":["Ice Runners",{"hp":46,"dmg":0.05}]}},
	"rose":{"title":"Duskthorn","rank":4,"two":"Add 20 points to critical damage","five":"Direct kills restore 4% of maximum health",
		"bonus":{"critx":0.20},"items":{
		"helmet":["Thorn Tiara",{"hp":32,"crit":0.035}], "armour":["Queen's Shroud",{"hp":178,"harm":0.07}],
		"arms":["Red Talons",{"hp":32,"dmg":0.085}], "waist":["Rose Chain",{"hp":40,"critx":0.10}],
		"legs":["Dusk Steps",{"hp":44,"ember":0.08}]}},
	"dawn":{"title":"Sunward","rank":4,"two":"Take 5% less damage","five":"Add 10% light damage to direct hits",
		"bonus":{"harm":0.05},"items":{
		"helmet":["Daystar Helm",{"hp":44,"harm":0.02}], "armour":["Chapel Aegis",{"hp":205,"harm":0.08}],
		"arms":["Sunsteel Gauntlets",{"hp":30,"dmg":0.07}], "waist":["Votive Girdle",{"hp":36,"ember":0.08}],
		"legs":["Pilgrim Sabatons",{"hp":58,"harm":0.04}]}},
	"tempest":{"title":"Stormguard","rank":4,"two":"Gain 4% critical chance","five":"Add 10% lightning damage to direct hits",
		"bonus":{"crit":0.04},"items":{
		"helmet":["Skywatch Helm",{"hp":36,"crit":0.03}], "armour":["Thunderplate",{"hp":187,"harm":0.07}],
		"arms":["Fulminant Grips",{"hp":28,"critx":0.18}], "waist":["Gale Chain",{"hp":36,"dmg":0.055}],
		"legs":["Cloudbreak Greaves",{"hp":49,"ember":0.09}]}},
	"eclipse":{"title":"Hollowguard","rank":4,"two":"Gain 15% critical damage","five":"Add 10% void damage to direct hits",
		"bonus":{"critx":0.15},"items":{
		"helmet":["Helm of Silence",{"hp":39,"crit":0.03}], "armour":["Nightfall Plate",{"hp":196,"harm":0.08}],
		"arms":["Gravebinders",{"hp":34,"dmg":0.08}], "waist":["Vesper Links",{"hp":39,"critx":0.12}],
		"legs":["Pallbearer Boots",{"hp":50,"harm":0.04}]}}
}

const RELICS := {
	"dawn":["Dawnspire",{"dmg":0.28,"harm":0.035,"ember":0.1}],
	"tempest":["Skybreaker",{"dmg":0.25,"crit":0.05,"critx":0.16}],
	"eclipse":["Knellstar",{"dmg":0.29,"critx":0.28,"hp":24}]
}

static func weapon(id: String, lv: int) -> Dictionary:
	var row: Array=RELICS[id]
	var aff: Dictionary=row[1].duplicate()
	for key in aff:
		aff[key]*=maxf(0.5,1.0+0.06*(lv-10))
		if key=="hp": aff[key]=roundf(aff[key])
	return {"name":row[0],"slot":"weapon","r":4,"lv":lv,"value":(lv+2)*30,"sock":2,"aff":aff,"relic_id":id}

static func piece(id: String, slot: String, lv: int) -> Dictionary:
	var row: Array = DATA[id].items[slot]
	var aff: Dictionary = row[1].duplicate()
	aff.hp=roundf(aff.hp*maxf(0.5,(lv+10.0)/43.0))
	var rank: int = DATA[id].rank
	return {"name":row[0],"slot":slot,"lv":lv,"aff":aff,"r":rank,"set_id":id,
		"value":(lv+2)*[0,0,12,20,30][rank],"sock":(1 if rank==2 else 2) if slot=="armour" else (0 if rank==2 else 1)}
