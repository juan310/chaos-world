extends RefCounted
## Editable pixel drawings. Front elevations read from left edge to centre seam.
## Name | build | regalia | enamel, rim, gem | encounter | crown and face rows
const SHEETS = {
	"Morrow, the Regent's Knight":["knight","oath","403848 9e9bac ff3817","oath",
		"x...... x.m.... xmms... xdmsdmm xdmssmsg xmdmdmsg xdmdmmg xmdxxdg xdxeexa xmdwwww xddxwwx xmdxxd xmdmd"],
	"Maelis, the Regent of Ash":["wraith","royal","403238 c49142 ff8945","regent",
		"...g..g ..ggggg ..ggegag xwwsssw xwwsswws xwsswwsw xswsppsw xwspxppw xspxxppr xswppppp xsmpppp xmdppp xmdx xdx"],
	"The Gloam Warden":["giant","cleaver","6441a9 cda5ff b956ff","seal",
		"x....... xg.....x xsg...xg xsg.xxgm xmsgmmgm xdmsgmme xdmgggea xsmddxxx mdxxeeeo sgmmddxg xgmdggdg xmdxdxdg xdxmdxmg xxxddxdg xxgg"],
	"Mother Skrit, the Nest Queen":["rat","cubs","885247 f7b58c cff65c","nest",
		"..x...g. .xsg..gg xwssgggmg xsmassgm xmdaamss xdmdmsmg xdddsmmm xdmmxmd xmxoexs smmxxsm smssww mwssxd xwxd xwx"],
	"The Barrow King":["knight","sword","825031 ffe385 51ffe0","crown",
		"...g....g ..g.g..gg x.gmg.ggag xgggggggag xgaggggggg xggmmsw xwwwwww xwwmmss xsmxxxd xwxeexw xssmmwx xxdwwss xwwxwxw xmxmxsm"],
	"The Bell-Drowned Abbot":["wraith","bell","316377 bce7dc 26fbdc","bell",
		".gg g..gg xggg xgmms xgmmmg xgmmsmg xsgmmmg xsgdmmg xgsggggg xggssssg xxdxxdd xdxeeeo xdmxadm xdxgxg xdxg xg"],
	"The Weeping Sister":["wraith","halo","65759b ece5fa 74edff","tears",
		"..gggg xxxxgs xmswwsw xwssmsww xwmsdggg xsmgddxg xsgxxddg xsdmeeox xmdaeexs xmdxaxws xsdxaasm xsdxexmx xmdxaxss xmdxx.. xdx..."],
	"The Mire Tyrant":["brute","thorn","55732e d9da6f baff35","mire",
		"a....... .aa...a. xa...mma xma..maas xmmaammm xssmmmms xmmdmmma xdeeemdd xmmmxdsa xamssssd xxwwxxmm xwxxwwx xssmmm xdmad"],
	"Captain Harrow, the Drowned":["knight","hook","287074 75e2c8 48ffb0","anchor",
		".ww...... .sw...xxx xsw..xmdg xmwwxmmdg xmdmwmmws xgmddmwxw xggmmmdmd xgggggggg xdmssmm xdxeexs xmxxmsd xmsswwx xdmxmms xmdmmg xgmx"],
	"Forgemaster Ulric, the Slag-Bound":["brute","hammer","a33f29 f6b049 ff7014","quench",
		"gg...... gmg..xxx gmggxgmm gsgggmsg xmgssmsg xmgmmdmg xgmdddmg xgxeexxe xsgmggge xgmddxdg xdmxexgg xdmxexdg xgxxgxxg xgdgdg xgmg"],
	"Rimefang, the White Hunger":["wolf","ice","6487bb e5fcff 51ecff","frost",
		"x....... xs...... xws..sww xwmswwss xwmswssw xsmsmmss xssmssww xwsmxxmd msmmxeeo swwsmmds xwwwwss xwswwx mdwwxx xwwxw xwx"],
	"The Last Magistrate of Solace":["wraith","tablet","8c5645 ffe3a3 ffc348","verdict",
		"gggggggg gsmmgsg gmmgggm gmmmdmg gsggagg xmsxxdg xxmeexs gxxmdsg xgdxssg xgmddgm xgmxmg xgmxg xgmg g"],
	"Cinderjaw":["wing","fire","9b3433 ff9c36 ff591a","cinder",
		"x........ xg.....gg xsg..ggdm xmsgmmmea xgmmsmms xmdmmddd xsmxeeex xgdmddmm xgmssssg xwxxaaxe xgwexeae xmwxxmmg xgmmm xgg"],
	"Old Thornhide":["wolf","briar","526233 c1ca75 9aff50","briar",
		"x...x.... xg.xg.... xgggg..mg ..xggxgsm x..xgmgss xmmsgmms xsdsmms xsmxxdd xmdxees smsmmxs xmsmssw xsmwwx xdwwxx xwx"],
	"Gnarl, the Root-Eater":["rat","briar","805030 e1b980 ffa938","roots",
		"..mm... .xmsm.. xsmwmg. xmgddgm xmagmmms xmddsmmm xdmdmgm xddmmgd xsmxeex xmsmmms xsmssww mswsxd xwwx xwwx"],
	"The Bone Abbot":["wraith","bone","39715c e1f9ba 5aff84","ossuary",
		"w......g sw....gg xsw..ggsg xsw.xgwwg xwsgswsm xwgggggg xmswwww xwsdddw xwxeexs xssmmwx wmdxwsd xwxxwxw xwxwxw xw"],
	"The Grave Warden":["knight","shield","4d5275 c3beec bd89ff","flank",
		"g....... xg.....g xsg...xg xmsgxgsg xssgmsmg xgmsmdmg xmdmsssg xsgmmmgg xxxeeeea xsgddddg xmgxdxsg xdmxdxmg xdxmg xgg"],
	"The Shroud Queen":["wraith","rose","8b2348 fec5c9 ff265b","heart",
		"g......g g..gg.ga xg.gaggg xgggggag xamggggg xgmddggg xmgssww xmdxeem xmdxasw xmdxwws xmdxxds xgmxdgg xag..gx xg...."],
	"The Heart of the Gloam":["giant","halo","602875 d987ff f13fff","heartfire",
		"g..a.... xg..a..g xmg.magg xsggagmm xgsmgddg xmdmdggg xgdmgaae xmdgexxo xsgdeaao xmgdmggg xgmmdxsg xdmgdxag xdxdxgxg xax..ge x...xa"],
	"The Storm-Eyed":["wing","storm","30598e bceafa 31fbff","rod",
		"....g.... x..xsg..g xs..xsggg xsgxgmsgm xmsgmsmsg xmsmgdddg xsgmdgaae xgmdgexxo xgmsggaae xmmsmdggg xmgxmdxg xgxxgsg xgmg xg"],
	"The Tide Mother":["wraith","tide","186466 9de4cb 31ffcf","ebb",
		"..a....g a..a..gg xg.aa.gsa xsgmaggag xgsmggggg xmmsdggg xsmdxxsa xsmxeeos xmdxxssw xamdxws xamdxms xgm..dg xa...mg x...a"],
	"Grisk the Gnawer":["rat","fang","8c4e26 ebaa4a ffd14d","gnaw",
		".xxxx.. xgsssx. xsmaamm xmdaadsm xmdamssm xmgdmssg xddmmgd xsmxxms xmxeesm xsmmsmw mswssxd xwwxx xwxx xw"],
	"The Lantern-Eater":["wraith","lantern","493560 a086eb ad5fff","lantern",
		"x.....gg xs...ggg xmsmmgsg xsmdmgag xgmdxgdg xmdxxmmg xdxeeexx xmxxaxdx xdmxaxax xmxgexmx xmx.xag xdx..xg xx..xa"],
	"Red Maud, the Wrecker Queen":["knight","axe","923038 ffc09a ff672c","wreck",
		"......w.. g....wwww xg..wmwgg xggwwggmm xgmggmaag xmsmmgggg xgdgmssw xmdgxxmd xmmdxeew xgmdxmsw xmdxws xdmgxs xgmg xgm"],
	"Old Frostmaw":["wolf","tusk","465573 c2d9ef 86f7ff","ice",
		".s...... .ws....w .sws..sw xsmswssm xwmsmsmw xsmswsm xsmxxmd xmxeeex ssmmdss xwssmss wswssxd xwwxxwx xswxxw xw..w"],
	"The Glass Stalker":["knight","dagger","6f676a fcd68d 80fff1","glass",
		"....sgg ...gsmg ..gsmgg .gsmgga xsgggagg xgmmdggg xmdsmmg xmsmxxg xdxeeeg xmdxasg xgmxdgg xmgxag xdmg xg"],
	"Greymaw, the Pack-Father":["wolf","pack","40594f b5c5ad 6fff9d","pack",
		"x....... xs.....m xsm..msm xsmsssmg xsgmdmsm xsmdsggm xmdxxms xmxeeeg xsmmdsm smwsssm xwsswxd xwsxxw xwx"],
	"Sir Aldous the Unresting":["knight","lance","544573 e3d4b4 b591ff","duel",
		"....a... ...aaagg ..a...gg ....xggg xmmmsg xsmmsg xgmmmg xmsgggg xgddxxg xxeeexg xgmxdmg xdmxdmg xdmxdmg xggmg"],
	"The Maw-Born":["giant","fang","75234d f38494 ff2a64","maw",
		"w....... sw....mm xws..mss xgwswsmm xxmmmxee xmxxeedx xwmsmmsw xwwxxwxw xmwxadxa xgxxaexa xwxwxxxw xswxxwms xwwwwsw xmdmdg xmxxg"],
	"The Gale Sovereign":["wing","gale","416896 d7edff 79dbff","wind",
		"w........ xs.....sw xws...swg xssw.gwgg xgsswwgsm xsgssgggg xmsmdmmg xsmmxxdg xmsxeexg xgsmmssw xmmsxxw xgswss xgsw xw"],
	"The Pearl Leech":["wraith","pearl","376986 ffc6e2 79ffff","pearl",
		"...a...a ..aa..aas .as..xasg xamxxssgg xmsggggga xamsmsdm xsgxxddg xmeeeoxs xxdaxws xmxdxww xmswxmx xswxwx xaxsx xax"],
}
const PLATES = {
	"knight":"ggmggg ssgsmgg xssgddg xmmggeg xmdggeg dmmgdg xsssgg xmmmdg xdddg xgggg",
	"giant":"xgxxggg gsgmgsgg sgmsmgag gmsgggea mgmmgaeo xmgmggga xdmggmga xgmdmmg xxgmmg xgxxg",
	"brute":"xggggg ssggmggg smmddmgg mssgmgag xmsmggea xxgmmmag xmsmmmg xmdmdg xggggg",
	"wraith":"gmmgg xgsmsg xmdggeg xsmgag xmdxgg xsmxg xmdxg xdggg xgggg",
	"wing":"smmsmm xswsmgs xmsmgga xsmggae xmmdxga xsmmsmg xmmmdg xmdxg xmdg",
	"wolf":"xsmsmsw smswsmss xmsswmsw xsmssms xmsmsw xdmss xsmw xsw",
	"rat":"xmsmm ssmmsm xmssmsw xmmsms xdmss xdms xms"
}
# Heraldry on the reverse, also used on the floor during each ordeal.
const CRESTS = {
 "oath":"g... .g.. .ag. ..gg gagg ..ag g..g",
 "regent":"...g ..ga g.gg agge gggg ..ga ..gg",
 "drake":"...e g.ag .geg ..ee .geg g.ag ...e",
 "seal":"g..g .ggg .gea ggeo .gea .ggg g..g",
 "nest":"..g. .g.. .ga. gea. .gae ..ge ...g",
 "crown":"...g g..g gage ggeg .ggg .gag .ggg",
 "bell":"...g ..gg .gaa .gae .gae gggg ...e",
 "tears":"...e ..ga ..ga .gae gaae gaee .ggg",
 "mire":"...a ..a. .a.a gaea .g.a ..gg ...a",
 "anchor":"..gg ..ge ..gg g..g gg.g .ggg ..gg",
 "quench":"g... gggg gaee gggg ...g ..gg .ggg",
 "frost":"...e g..g .g.g ..ge ggge .g.g g..e",
 "verdict":"...g gggg .g.g g.aa gggg ...g ..gg",
 "cinder":"...e ..ga ..ae g.ae ggae .gae ..gg",
 "briar":"g... ga.g .gag .gag .gga ..ge ...g",
 "roots":"..gg ...e ..ga .gga ga.g g.g. .g..",
 "ossuary":"..gg .gaa gaee gag. .ggg ..g. .g.g",
 "flank":"...g .ggg gaag gaeg .gag ..gg ...g",
 "heart":".gg. gaag gaee gaee .gae ..ga ...g",
 "heartfire":"g..a gage .gaa ggeo .gaa gaag g..a",
 "rod":"...g ..ga .gae gggg ...e ..g. .g..",
 "ebb":"..gg .ga. .g.e g.aa gaag .gge ...g",
 "gnaw":"g... .a.g g.ae .gae ..gg .g.g g..g",
 "lantern":"..gg .gag gggg .gae .gae gggg ..gg",
 "wreck":"g..g ag.g aggg geag g..g ...g ..gg",
 "ice":"...g g.ga ggaa gaee .gga ..g. ..g.",
 "glass":"...e ..ga .g.a g.ee .g.a ..ga ...e",
 "pack":"..g. g.a. a..a ..ae .gae .gaa .g..",
 "duel":"...e ...a ...g gggg .g.g ...g ..gg",
 "maw":"gggg .g.g .g.g ..ea .g.g .g.g gggg",
 "wind":"..gg .g.. g..a .ggg ..ga .g.. g...",
 "pearl":"..gg .gaa gaee gaee gaee .gaa ..gg"
}
# Hoarwing's swept wing web, brow, snout and crystal keel, based on the
# existing SightForge portrait. The two spars fold about separate shoulders.
const DRAKE=["wolf","drake","668ec2 99e5ff 64ffff","drake",
	"w........ sw......s xsw....ss xmswwsws xmsmsss xsmmsms xsmmssm xsmxrxs xmsxxsm xsdmss xswssm xwxxw"]
const PART = {
	"wingweb":"xgs xgsm xggmm xsgdmm xsmdmmm xsgmddmm xsgmdmdmm xsgmdmmdmm xsgmddmddmm xsgmddmdddmm xsgmdmdmdddmm xsgmddmmddddmm xsgmmddmddddmmm xsmgmmddmddddmmm xsmggmmddmmdddmmm xssmgggmddmddddmmm xssmmggmmddmddddmmm xwsssmggmmdmdddddmmm xwwsssmggmmdmmddddmmx ..xwwssmmgmmmdmdddxx ....xwwssgmmdmmmdx ......xwssggmmmxx ........xwsmmxx ..........xwx",
	"scale":"xxss xssm xmsm xsem xsee xmee xssa xmee xssa",
	"iris":"x rw rx",
	"webspike":"s ss ss sm sm sm ms sm sm dm dm md",
	"drakejaw":"ss sss xswss xmsmms xmdxxm .w.w",
	"drakehorn":"w ws ws ss sm sm sm ms sm mm xsm xmd xmm",
	"rib":"ws sm sm ms ms ms ms ms ms ms ms ms ms ms ms ms md md md md md xd xd xd",
	"mantle":"..xggmg .xggmma xsgssgm ggmmsmd xggmmdd ..xgxx",
	"bracer":"xggg xmsm xmmg xdmg xggg xdmm xmdm xdd",
	"boot":"xgg xms xmg xdm xsmg xggg xddd",
	"paw":"xms xsm xdm xmsm xssm xgwx",
	"cape":"xgggggg xmsmdmd xmmddmdm xmmddmdmm xmdmdmdmm xmmddmdmm xmmdmmddm xmdmdmdmd xmmdmmdmm xmdmddmmd xmdmdmmdm xmdmdmmdm xmdmdmdmd xmdmdmdmd xmgmdmmdg xgggmgggg x..xg.xg",
	"robe":"xggggg xmmgmdg xmsgmdg xmdgmdg xmdgmdg xmdgmmmg xmmdgmdg xmsdgmdg xmmdgmdg xmsdgmdg xmdmdgmda xmsmdgmda xmmmdgmdg xgggggmgg xmdxxgxxg xmx..g..g",
	"snout":"xmmms msmsmm mssswm xsdxxx xwxxxd xwxwwx .w..w",
	"tail":"xms xms xmd xmd xmd xsm xsm xmd xdm xms xsg xg xg",
	"blade":"w ws ws wms wms wmg wmg wma wma wma wma wms wms wms wgg g..ggg xgggaa ..xgg ..xd ..xd ..xd ..xd ..xd ..gg",
	"hammer":"..ggg xgggsgg xsmmmsg xgmmmsg xgageeg xgmmmsg xsmmmsg xgggggg g...g d d d g d d d g d d g",
	"target":"gggsggg xmmmsgmg xgmmggag xmdgmaeo xmdgmaeo xgmmggag xmmmsgmg xgggsggg ..gggg",
	"chime":"g gg xgsg xmgg xgmg xgmg xgmg xgmmg xgmmg xgmmmg xggggg ...a",
	"axe":"w....g ws..gg wms.g wmsggg wmmgag wsmgsdg wms.gg ws..g w...g g d d d g d d d g d",
	"stone":"a aea aee aeoa aeoa aee aea a"
}
# Rest, gather, peak, impact and recovery keys in rig space.
# shoulders, elbow, torso pitch, yaw, vertical shift
const POSES = {
	"cut":[[0.04,0.32,0,0,0],[0.4,0.52,-0.05,0.48,-1],[1.45,0.95,-0.23,0.85,-2],[1.3,0.21,0.29,-0.75,0],[0.46,0.31,0.12,-0.37,-2]],
	"crush":[[0.12,0.21,0,0,0],[1.15,0.64,-0.19,0,-2],[2.28,0.54,-0.33,0,1],[0.83,0.17,0.58,0,-3],[0.52,0.26,0.24,0,-2]],
	"call":[[0.1,0.41,0,0,0],[0.58,1.2,0.16,0,-1],[1.62,0.92,-0.12,0,2],[1.39,0.18,0.13,0,1],[0.81,0.32,0.08,0,0]],
	"pounce":[[0,0,0,0,0],[0.17,0.2,0.08,-0.12,-1],[0.33,0.18,0.2,-0.18,-2],[1.23,0.13,-0.24,0.21,2],[0.28,0.13,0.12,0,-1]]
}
static func design(title: String, kind: String) -> Array:
	if SHEETS.has(title): return SHEETS[title]
	return SHEETS[{"lich":"The Bone Abbot","ratking":"Grisk the Gnawer"}.get(kind,"The Grave Warden")]

static func inks(d: Array) -> Dictionary:
	var hues: PackedStringArray=d[2].split(" ")
	var base:=Color(hues[0])
	return {"p":Color("ffceb0"),"r":Color("c9886a"),"x":Color("150f21"),"d":base.darkened(0.48),"m":base,"s":Color(hues[1]),
		"w":Color("fff3d1"),"g":Color(hues[1]).lerp(Color("ffa538"),0.4),
		"a":Color(hues[2]).darkened(0.32),"e":Color(hues[2]),"o":Color("fffbc5")}
