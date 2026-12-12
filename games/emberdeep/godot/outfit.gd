extends RefCounted
## Body-scale pixel art for the live rig. X is outline, p through h are
## plate values, w is ivory, o/f the stone, r the stirrup.
const KEYS := "xptmshwofr"
const METAL := ["130f1b","222536","39435b","53657d","92aaba","c9e0de","effff8","d68d3f","ffe28b","d29c54"]
const WIDOW := ["150f20","311839","54265e","813a79","b35c9c","e6a0bd","8cfae9","ff6636","ffdf77","d29c54"]
const TRIM := ["bf9464","63bdff","fbcd52","d481ff","ff9344"]
const GRADES := ["8695a5","7197c6","b3a18d","9986bb","bf8759"]
# The centre seam of the front and back plates is at 14. Draw the hero's
# own eyes through the opening at rows 17-22. Only the Widow has fangs.
const VISOR := [
	"..........xxxx",
	".........xhhss",
	".......xxhssmm",
	"......xhsmmmpm",
	".....xhsmmmppt",
	"....xhsmmpptts",
	"...xhsmmpptthh",
	"...xsmppthhhst",
	"..xsmppthsmmpp",
	"..xsppthsmmpto",
	".xsmpttsmmpowf",
	".xtppotppppowo",
	".xtpowopottpop",
	"xttpoopowopptt",
	"xsttpppoppptss",
	"xsssttpppttxxx",
	"xtmpstxxxx....",
	"xpmttx........",
	"xpttpx........",
	"xtppptx.......",
	".xptthx.......",
	".xmtphsx......",
	"..xpptwx......",
	"...xptwsx.....",
	"....xptwx.....",
	".....xxsx.....",
	".......xx....."
]
const NAPE := [
	"..........xxxx",".........xhhss",".......xxhssmm",
	"......xhsmmmpm",".....xhsmmmppt","....xhsmmpptts",
	"...xhsmmpptthh","...xsmppthhhst","..xsmppthsmmpp",
	"..xsppthsmmptt",".xsmpttsmmptss",".xtppttmmptshh",
	".xtpphhtttshst","xttphhmmtthstm","xsttssmmmmmtpw",
	"xsssttmmppptww","xtmpppttttwwoo","xpmttppptwwopt",
	"xptsttpppttott","xtpppssttpppss",".xptttssssttpp",
	".xmttpppttssss","..xpppstttpppt","...xxppppttttp",
	".....xxppppptt",".......xxxxppp","...........xxx"
]
const TEMPLE := [
	"................xxxxxxx.........",
	"..............xxhhhssmmxx.......",
	".............xhssmmmmmttxx......",
	"............xhsmmppttsssstxx....",
	"...........xhsmmpptshhhsssmtx...",
	"..........xhsmptthhssmmpppmttx..",
	".........xhsmpthhsmmmpppttttssx.",
	".........xsspthsmmpptttsshhhhhtx",
	"........xsspthmmptttssstmmpptttx",
	"........xtpthsmptssmmpppppowftpx",
	"........xpphsmptsmpppottoopootx.",
	".......xtphsmppppopowootpppttx..",
	".......xtshmptsspoottppptsxxx...",
	".......xtstpthmsstppptsspx......",
	"......xptpptssmptssttpppx.......",
	"......xtpphtmptppppthx..........",
	".....xptphtmpttttpthsx..........",
	".....xptphttshsstpthsx..........",
	"....xpttptttsmmptpptwx..........",
	"....xxpttmmppttppptthx..........",
	".....xptpppttppppxxthx..........",
	"......xxppppxxxxx..xswx.........",
	"........xxxx.......xswx.........",
	"....................xsx.........",
	".....................xx........."
]
const CREST := ["..xx..","..xwx.",".xwhx.",".xhssx",".xhtsx","xstmsx","xstmpx","xtmpx.","xppx..",".xx..."]
const FIN := ["xx........","xwx.......",".xwhxx....",".xshssxx..","..xshhssx.","...xttttsx","....xppptx",".....xxxx."]
# Breast, profile, shield over the shoulder blades. One pixel of rim light.
const PLATE := [
	"....xxxxxx","..xxhtpppt",".xthshhttm","xthmsmmhtt",
	"xstpphssmp","xtpshtpppo","xpthmptpow","xpttmpoowf",
	".xppstpoow",".xthppttpo","..xtshmttt","..xpttshhh",
	"..xmtppptt","..xptstppp","..xxxxpttt","......xxxx"
]
const FLANK := [
	"....xxxxxxxx....","...xssppsmttxx..","..xthhhmttsshtx.",
	".xthsttthhttttsx",".xsmpttpshhsmptx","xttttpppttssmmpt",
	"xpmpsssttpppttox","xppttsmmttpppowx",".xtppttppptspoot",
	".xmttpppsttthtpx","..xptttsmstthtx.","..xtppptttshspx.",
	"..xpttppppttpx..","...xxxxxxxxxx..."]
const SPINE := [
	".....xxxxxxx","....xhssmppx","...xtthhhspt","..xthmttpssh",
	".xthmtppptts","xthmptpttpto","xtsptptssptw","xpmptshpttww",
	"xppthmppwtps",".xptppptthhh",".xtthhppptss","..xttsshttpp",
	"...xppttsssh","...xptttpppt","....xpppthhs",".....xxxpppt"]
const BELT := [
	"..xxxxxxppxx",".xtthrpshtth","xtmppptphtow","xpppttpshtow",
	"xthpstpphtpp","xtmtpppttsht","xpmthsttppth","xpxtmpptttpp",
	"xxtspxxtmphx",".xtpx..xpptx",".xhx....xhtx",".xx......xx."]
const SASH := [
	".xxxxxxxxxxxxxx.","xtthhrpttthhsspx","xmmppptpppttpthx","xppttthsssttptox",
	"xssppptthmtppthx","xptssptppptssptx",".xptptttsshttxp.","..xtpxppttxpx...",
	"..xhx.xhptx.....","..xx...xtx......"]
const SKIRT := ["..xtsstmpt","..xttppptt",".xthpttptp",".xthmptptx","xtsmtpppx.","xthpttpx..","xpppxxx..."]
const TRAIN := [
	"......xxxxxx","....xxhhsspt","...xtsttthhs","...xtpttpppt",
	"..xthpmttpph","..xptphtttph","..xttphmptts","..xpthstpppt",
	".xtpttptmptp",".xtphmptppth",".xtphtptppsx",".xpttptphtpx",
	"xphstppmhtpx","xthmpppttptt","xptpttptppph","xppthtpttpps",
	"xptphptpthpp","xxtpttptpstp",".xtpptppphsx",".xphtppptsxx",
	"..xptxxtpx..","...xx..xx..."]
const CAPE := [
	"..........xxxxx..",".........xpthhtx.","........xtpssttpx","........xpttppptx",".......xtphpttttx","......xpthmppptpx",
	"......xptstpppttx",".....xtpthpptttpx",".....xptstppttppx","....xtpttpptttppx","....xpthpppttpppx",
	"...xtpsmptttpptpx","...xpttppttpttppx","..xpttppttppttppx","..xpthpttppptpppx",
	".xtpsmttppptpttpx",".xpttptppttppptpx","xtstmppptppptttpx","xtptppttppptttppx",
	"xpppmhtpppptpppx.",".xpphtpptttpppx..","..xxptpppptxxx...","....xxxppxx......"]

# Arm strips run shoulder to wrist, normal to the joint's local Y.
const PAULDRON := ["..xxx.....",".xhssxx...","xhhtttsx..","xstppthtsx","xmtpowpptx","xttpoopstx","xptpttmtpx",".xpppxtpx.","..xxx.xx.."]
const CUFF := [".xxxxxxx.","xhshptshx","xsttpotmx","xtpmtptpx","xpppppppx",".xxxxxxx."]
const FIST := [".xxxx.","xhssmx","xtmppx","xphtmx",".xptx.","..xx.."]
const PALM := [".xx....","xhpxxxx","xthhssx","xpttmtx",".xpppx.","..xxx.."]
const THIGH := ["..xxxx..",".xhsspx.","xsttmtpx","xppthhpx","xtmtttpx","xpppttpx","xthttppx",".xppppx.","..xxxx.."]
const SHIN := [".xxxxxx..","xhsssttx.","xsmtpopx.","xtmmpppx.",".xtshtpx.",".xpmstpx.",".xpthtpx.",".xtmmptpx",".xhhtstpx",".xppppppx","..xxxxxx."]
const SABATON := [".xxxxxx.....","xpttthtx....","xttptthhxx..","xpppxpptssx.","xttttttpttpx",".xxxxxxxxxx."]
const RIDER := [
	"..xxxxxxxx...",".xhhstthhtx..","xttthhhphtpx.","xpttppptttsx.",".xppppttpppx.","..xxpppthtx..",
	"....xtttohx..","....xphstpx..","...xpthmtpx..","...xptttmpx..","...xpmthspx..","..xrptmhppx..",
	"..xrpptttshx.","..xrppppptspx","...xrrrrrrrx.","....xxxxxxx.."]

# Forge gear. A riveted, ridged helm with a nasal bar and cheek guards.
const SALLET := [
	"............xx","..........xxhs","........xxhspt","......xxhsmmpt",".....xhsmmtmpt","....xhssmmmtpt",
	"...xhssmmtttpt","...xsmmmttttpt","..xssmmtttttpt","..xmmmttttpppt","..xtttppppppph",
	".xxppphhhhhhhh",".xhhshmmommhhs",".xssmmttpttsst","xptttppppppptp","xpppxxxxxxxxxt",
	"xpttx........x","xpttx........x","xpttx........x","xptttx.......x","xpttshx......x",
	".xptmshx......",".xpttmshx.....",".xptttshx.....","..xpttpx......","...xppx.......","....xx........"]
const SALLET_REAR := [
	"............xx","..........xxhs","........xxhspt","......xxhsmmpt",".....xhsmmtmpt","....xhssmmmtpt",
	"...xhssmmtttpt","...xsmmmttttpt","..xssmmtttttpt","..xmmmttttpppt","..xtttppppppph",
	".xxppphhhhhhhh",".xhhshmmommhhs",".xssmmttpttsst","xptttppppppptp","xpppppppptttpt",
	"xptthhhhhhhhhh","xpttmttttttttt","xpttpppppppppp","xptthhhsssssss","xpttmttttttttt",
	".xptpppppppppp",".xpmttshhhhhhh","..xpttmttttttt","...xxpttpppppp",".....xxxxxxxxx"]
const SALLET_SIDE := [
	"...............xxxxxxx..........",".............xxmhhhhhsxx........","...........xxshhttttsshsx.......",
	"..........xhhsttmmmmmtshsx......",".........xhsmmmmmmmmmtpthsx.....","........xhsmmmmmmmtttttpthsx....",
	".......xhssmmmmmtttttttpthsx....",".......xsmmmmtttttttttttpthsx...","......xsmmmtttttttttttttpptmx...",
	"......xtttttttppppppppppppppxx..",".....xxppppppphhhhhhhhhhhhhhhsx.",".....xhhhshsssmmmommmmommmmssshx",
	".....xsmmtomtttttpttttpttttppppx",".....xttpppppppptpppxxxxxxx.xptx",".....xpppsssshhhptmx........xptx",
	"....xhhsttppppppttsx........xptx","....xpttttpppptttshx........xptx","....xppppppppptttshx.........xx.",
	"...xhhsssstttpttmshx............","...xptttppppppttmshhx...........","...xppppppppxptttmshhx..........",
	"..xhhsssssssxpttttmsxx..........","..xpttttttttxpttttpx............","..xxxxxxxxxx.xpttpx.............",
	"..............xxx..............."]
const MAIL := [
	"...xxxxx..","..xshsspxx",".xhhmmshpp","xhsmmttshh","xtsmttttms","xtmtttpppt","xtttpphhhp",
	"xppphhsmmh",".xthsmttth",".xtsmtptth","..xmtptosh","..xtppttth","..xpshtpth","..xptmshhh","...xpppppp"]
const MAIL_BACK := [
	"....xxxxxx..","...xhhssssxx","..xhsmmmmshh",".xhsmmmtttss",".xsmttttmmtp","xsttttppmthp",
	"xtppphhhsthp","xshssttttthp","xmtottttpthp","xptppppppthp",".xpshhhssthp",".xttmmmttthp","..xpttpppthp","...xpppppppp"]
const GORGET := [
	"...xxxxxxxxxx...","..xhhhsssssssx..",".xhsmtmmmmmmtxx.",".xtmttttttphhsx.",".xtppppppphmmtsx",
	".xhhssssshmmttsx",".xmmtttpsmttpphx",".xtttpphtttptthx",".xppppmttptmtthx",".xshhpttptohtthx",
	"..xttpptttptthx.","..xpttmshsssshx.","..xpttttttttpx..","...xxxxxxxxxx..."]
const BUCKLE := [
	"..xxxxxxxxxx","..xhhhtpxsss",".xtttmppxspp",".xpottttxsph",".xppppppxspm",
	"..xxxxxxxtss","..xhttxxxxxx","..xmtpxttpx.",".xhtppxppx..",".xtppxxxx...","..xxx......."]
const STRAP := [
	".xxxxxxxxxxxxxx.","xsshhstssssshhtx","xtmtttpppttptsxx","xptoottttttptshx",
	"xppppppppppptshx",".xpttpxxxxxxtssx",".xhtptx.....xxx.","..xpttx.........","...xxx.........."]
const VAMBRACE := ["..xxxxxx.","xhssmhtpx","xtmtmhtpx","xttptstpx","xpppppppx",".xxxxxxx."]
const RONDEL := ["..xxxxx...",".xhssshx..","xhmmttthx.","xmmtttttsx","xtttppptpx","xttphhptpx","xphtttppx.",".xppppxx.."]
const CUISSE := ["..xxxx...","xshhsspx.","xtmmtttx.","xppppppx.",".xhtthtx.",".xhttstx.",".xhtmtpx.",".xttttpx.",".xppphhpx",".xttttttx","..xxxxxx."]
# The Warden wears layered petrol cloth. Cinderplate has a split
# flaming ribcage. The coif's scales echo the hauberk.
const SHROUD := [
	"....xxxxxx","...xsstptt","..xthsttpt",".xstppshhp","xhtptmtpsh","xstmhpttpo","xpthstpmtw",
	"xtptmtpmtw","xpthmtptpo","xptmtppssm",".xthmtptpt",".xpmhptmtp","..xptpttpt","..xxpppppx"]
const SHROUD_SIDE := [
	"....xxxxxxxx....","...xsthsttttxx..","..xphhtthhsshtx.",".xthmpppptthtthx",
	"xhtpmttttppppthx","xhtptthsstmtpshx","xtthstpttmtppowx","xptsttmtptmtpthx",
	"xtptpttmptmptshx","xpthptptpttpptxx",".xthptttpttpshx.",".xptpptmpttpttx.","..xppptpptpppx.."]
const SHROUD_BACK := [
	"...xxxxxxx..","..xpthhshpxx","..xhtpppthhh",".xhtptppttpt","xttptwtppssh","xhtptowtttpt","xtmpttwwppto",
	"xptptptswpto","xpmptppttwpo","xttpttppptsw","xhtpmtppttsw",".xptmtppttwp","..xpttpptwpw","...xptpttpps"]
const CINDER := [
	"...xxx....","..xthtxxxx",".xhthtptth","xhppthtttp","xstmptoptt","xptmtptopt","xhmmtptopp",
	"xptttppoop",".xhhstpowo",".xppptspwo",".xstpttpfw","..xthttpof","..xptthttp","...xppppth"]
const CINDER_SIDE := [
	".xx..xxxxx......",".xhxxsssthxxx...","..xthtptpothhx..","..xstptthtptppx.",
	".xttptmtpttppotx","xphppttthsttpowx","xstphtptttptpowx","xptptttphhtpofwx",
	".xhhppttttpptotx",".xpthtttptshptx.","..xtptpppttpphx.","..xphtttptthtx..","...xppppttppx..."]
const CINDER_BACK := [
	"...xx..xxxxx","..xhtxxppptt",".xhtphttthhh","xhtpothhttpp","xtpotpppthht","xtpottthpppt",
	"xpttpppttpto","xthtttotppoo","xppttppttpof",".xptthtpppow",".xphpphttpto","..xpttppthtp","...xxppttpth"]
const CHAIN := [
	"...xxxxxxx","..xhhtshpt",".xhtstptsh",".xpttthtpp","xthpsttpth","xstpttshpt","xpththptts","xttpttthtp",
	"xthpthptts",".xpttthtpt",".xthstptht","..xptthtpt","..xthtptth","..xpppttpp"]
const COIF := [
	"..........xxxx",".........xhhss",".......xxhsmtp","......xhsmmptt",".....xhsmmptth","....xhsmptthst",
	"...xhsmptttptt","...xsmpthtppht","..xsmpttpphhtt","..xsppthhhttpp",".xsmhhttpppxxx",
	".xhtppxxxx....",".xpttx........","xthpx.........","xtstx.........","xpttx.........",
	"xthpx.........","xpttx.........","xtptx.........","xthtx.........","xtpttx........",
	".xthpx........",".xptttx.......",".xthpttx......","..xptthpx.....","..xthppttxxxxx","...xxxxxttpsht"]
const COIF_SIDE := [
	"................xxxxxxx.........","..............xxhhhssmmxx.......",".............xhssmmmmmttxx......",
	"............xhsmmppttsssstxx....","...........xhsmmpptshhhsssmtx...","..........xhsmptthhssmmpppmttx..",
	".........xhsmpthhsmmmpppttttssx.",".........xsspthsmmpptttsshhhhhtx","........xsspthmmptttssstmmpptttx",
	"........xtpthsmptssmmppppxxxxxx.","........xpphsmptsmppxxxxx.......",".......xtphsmpppphtx............",
	".......xtshmptsspttx............",".......xtstpthmsthpx............","......xptpptssmpttx.............",
	"......xtpptpttpthpx.............",".....xptptthtptpttx.............",".....xthtptptththpx.............",
	"....xtptpthhtptpttx.............","....xthptpttptptthx.............","....xttptthptpthptx.............",
	"...xhtptptpthptptttx............","...xptptthptptttthptx...........","...xxhtptptptthptptptx..........",
	".....xxxxxxptptpttxxxx.........."]

const STEEL := {"visor":SALLET,"temple":SALLET_SIDE,"nape":SALLET_REAR,
	"front":MAIL,"spine":MAIL_BACK,"flank":GORGET,"belt":BUCKLE,"sash":STRAP,
	"bracer":VAMBRACE,"arm":RONDEL,"shin":CUISSE}
const RINGS := {"visor":COIF,"temple":COIF_SIDE,"nape":NAPE,"front":CHAIN,
	"arm":PAULDRON,"bracer":CUFF,"belt":BELT,"sash":SASH,"shin":SHIN}
const MIST := {"front":SHROUD,"flank":SHROUD_SIDE,"spine":SHROUD_BACK}
const FIRE := {"front":CINDER,"flank":CINDER_SIDE,"spine":CINDER_BACK}
const SHADOW := ["120f21","11202e","1d3945","286367","42a6a3","7fe3c1","ffefd1","ecb45e","ffedac","c1804e"]
const EMBER := ["140d17","2e1a29","55303a","8d4138","c3754d","ffc572","ffcf50","ff5420","fff3a6","de8c48"]
const Regalia = preload("res://regalia.gd")
const RIVETS := [
	"...xxxxxxx","..xhsmmhpx",".xhhpoophs","xhmtoottpt","xstwthhotm","xtppttpttp",
	"xhmommhomo","xtptpptpht","xhmmommtoo","xptmtpttpt",".xmommtohm",".xptppptpp","..xhhmhmhs","..xptttptp"]
const KEEL := [
	"..xxxxxxxx",".xhhshphts","xhsttshhmh","xmmptmmshh","xshhptttms","xtmshmmptm","xpttmsmshh",
	"xpppttmhhs",".xhhhpttms",".xsmhhhpth","..xptmhhpt","..xmmmmhhs","..xppptmsh","..xhhhshhh"]
const HAUBERK := [
	"..xxxxxxpx",".xshhhhhhs","xhmtpsmtps","xtphsptthp","xhhptshppt","xttshptshp","xhpptshppt",
	"xtpshptshp",".xshptshpt",".xpthshtpt","..xptpshpt","..xhhptshp","..xtpshptt","..xpttptss"]
const Knights = preload("res://knight_art.gd")
const SILK := 5
const WARDEN := 20
const CINDERS := 21
const SOFT := 10
static var _textures := {}

static func build(worn: Dictionary) -> Dictionary:
	var kit := {}
	for slot in ["helmet","armour","arms","waist","legs","cloak","charm"]:
		var item: Dictionary = worn.get(slot,{})
		if item.is_empty(): continue
		var rank := clampi(int(item.get("r",0)),0,4)
		var title := str(item.get("name",""))
		if item.has("seal"):
			kit[slot]=71+int(item.seal)
		elif slot=="charm": continue
		elif Regalia.IDS.has(item.get("set_id","")):
			kit[slot]=Regalia.IDS[item.set_id]
		elif item.get("set_id")=="widow":
			kit[slot] = SILK
		elif title.begins_with("The Warden's Shroud"):
			kit[slot] = WARDEN
		elif title.begins_with("Cinderplate"):
			kit[slot] = CINDERS
		else:
			if slot=="armour":
				for base in ["Brigandine","Cuirass","Hauberk"]:
					if title.contains(base):
						kit[slot]=int({"Brigandine":40,"Cuirass":50,"Hauberk":60}[base])+rank
			if kit.has(slot): continue
			kit[slot] = rank
			for variant in ["Coif","Bracers","Hauberk","Mail","Sash","Greaves"]:
				if title.contains(variant):
					kit[slot] += SOFT
					break
	return kit

static func light() -> Texture2D:
	if not _textures.has("light"):
		var img:=Image.create_empty(25,25,false,Image.FORMAT_RGBA8)
		for y in 25:
			for x in 25:
				var falloff:=maxf(0.0,1.0-Vector2(x-12,y-12).length()/12.0)
				img.set_pixel(x,y,Color(1,1,1,falloff*falloff))
		_textures["light"]=ImageTexture.create_from_image(img)
	return _textures["light"]

static func art(id: String, style: int) -> Texture2D:
	var key := id + str(style)
	if _textures.has(key): return _textures[key]
	var pattern: Array = {
		"collar":Knights.DRAW[75].collar, "visor":VISOR, "temple":TEMPLE, "nape":NAPE, "crest":CREST, "fin":FIN,
		"front":PLATE, "spine":SPINE, "flank":FLANK, "skirt":SKIRT, "back":TRAIN,
		"belt":BELT, "sash":SASH, "cape":CAPE, "arm":PAULDRON, "bracer":CUFF,
		"fist":FIST, "palm":PALM, "thigh":THIGH, "shin":SHIN, "sole":SABATON, "rider":RIDER
	}[id]
	if style!=SILK:
		pattern=STEEL.get(id,pattern)
		if style==WARDEN: pattern=MIST.get(id,pattern)
		elif style==CINDERS: pattern=FIRE.get(id,pattern)
		elif Knights.DRAW.has(style):
			pattern=Knights.DRAW[style].get(id,pattern)
		elif Regalia.DRAW.has(style):
			if style in [31,33,34]: pattern=RINGS.get(id,pattern)
			pattern=Regalia.DRAW[style].get(id,pattern)
		elif style>=40:
			if style>=60: pattern=RINGS.get(id,pattern)
			if id=="front": pattern=RIVETS if style<50 else (KEEL if style<60 else HAUBERK)
		elif style>=SOFT: pattern=RINGS.get(id,pattern)
	var symmetric := id in ["visor","nape","front","spine","skirt","back","belt"]
	var w: int = pattern[0].length()
	var tex := Image.create_empty(w*2 if symmetric else w,pattern.size(),false,Image.FORMAT_RGBA8)
	var palette := METAL.duplicate()
	match style:
		SILK: palette=WIDOW
		WARDEN: palette=SHADOW
		CINDERS: palette=EMBER
		_:
			var tier := 0 if Knights.INK.has(style) else style%SOFT
			palette[4]=GRADES[tier]
			palette[7]=TRIM[tier]
			if tier==3:
				palette[1]="221d36"
				palette[2]="483460"
				palette[3]="71588e"
				palette[5]="f0c468"
			elif tier==4:
				palette[1]="472123"
				palette[2]="82411f"
				palette[3]="ac652b"
				palette[4]="e0a643"
				palette[5]="ffe794"
	if Regalia.INK.has(style): palette=Regalia.INK[style]
	elif Knights.INK.has(style): palette=Knights.INK[style]
	for y in pattern.size():
		for x in w:
			var c: String = pattern[y][x]
			if c==".": continue
			var color := Color(palette[KEYS.find(c)])
			tex.set_pixel(x,y,color)
			if symmetric: tex.set_pixel(2*w-1-x,y,color)
	var result := ImageTexture.create_from_image(tex)
	_textures[key] = result
	return result
