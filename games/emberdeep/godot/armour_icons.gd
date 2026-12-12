extends RefCounted
## Hand-pixelled half patterns, mirrored at the centre seam. Each grid is
## an editable 24px icon. Widowweave uses amber eyes, silk and chitin.
const CUTS := {
	"helmet": [
		"....w.......","....ws...ppp","....hs.pphww","....hhpphwtt",
		"....thphwtth",".....thhtthp","....phttppht","...phttphhtt",
		"...phtphhtpp","...tpppppppo","..thtooopooo","..htpowopooo",
		"..tpppoppopp","..tthtppphht","..ptthtoooph","..ppthpooopt",
		".pp.phsooott",".p..ptwoooph",".....phooopt","......w..op.",
		],
	"armour": [
		"...w....p...","...wh..phh..","..phthphwth.","..htttphhtth",
		".phhttpphhtt","whtppphhpphh","hthtppphhhpp","tppphhtthhpo",
		"pp.phhhtppoo","p..ptthhpoow","...ppttthpoo","...thpphhhpt",
		"...phttpphht","...ppthhttpp","....phppthhh","....pthhtpph",
		"....ppptthhp","....pthhppth","....phtthhpp","....ppttthhh",
		"......ppttth",".........ppt"],
	"arms": [
		"..w.........","..hw....ww..","..hth..phh..","..tthhhhtt..",
		".phwttttpp..",".pptthhhto..","..hthppott..","..ttppowop..",
		"..phhhpoht..","...ttthhpt..","...phppthp..","..phtthhhh..",
		"..tthhhpptp.",".pthtpptthp.",".phpphttpt..",".thtphtpp...",
		".phpptpop...",".shphphp....",".w.hw.h.....","...w..w....."],
	"waist": [
		"............","............","...pp.......","..phtpppp...",
		".phttthhtppp",".ppptthhhhhh",".phhppptttph",".ptthhhppphh",
		".pppppttpho0",".phtttpptho0",".pthhppphhoo",".ppthhtphpto",
		"..phptthptph","..sthtpphtth","..htpphhppht","..sp..ptthpp",
		"..w...phhptt","......thpphh","......sp..ph","......w....p"],
	"legs": [
		"...phhhhhhhh","...tpppppppp","...phhtphhtt","...pthhpthht",
		"...pptthpthh","..phhhphtppp","..ptthhttpp.","..phppthhtp.",
		".phtthpppt..",".phhhttoop..","..tphhpoht..","..hptthhtp..",
		"..phhptthp..","..ptthhttp..","...phptthp..","...pthhtpp..",
		"..ppphtthp..",".phhhpphtp..","phhhtttppp..","tttppppppp..",
		"pppppppppp.."]
}
const CHITIN := {"p":"382047","t":"623772","h":"a464a0","s":"65cfce","w":"e5ffda","o":"ff7542","0":"ffe79a"}
const STEEL := {"p":"273142","t":"53617b","h":"91a9bd","s":"c0d5da","w":"f6eee0","o":"ab7544","0":"e7c183"}
static var cache := {}
const Outfit = preload("res://outfit.gd")

# Assemble the same fitted pieces for the bag, including the helmet silhouette.
static func fitted(it: Dictionary) -> Texture2D:
	var slot: String = it.slot
	var style: int = Outfit.build({slot:it})[slot]
	if style==Outfit.SILK: return icon(slot,true)
	var key := slot+str(style)
	if cache.has(key): return cache[key]
	var im := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	var layers := []
	match slot:
		"cloak": layers=[["back",4,4]]
		"charm": layers=[["collar",8,12]]
		"helmet":
			layers=[["visor",2,5]]
			if Outfit.Regalia.DRAW.has(style) or Outfit.Knights.DRAW.has(style):
				layers.append_array([["crest",4,0],["crest",16,0,true]])
		"armour": layers=[["skirt",6,20],["front",6,6],["arm",0,5],["arm",22,5,true]]
		"waist": layers=[["belt",4,10]]
		"arms": layers=[["arm",4,6],["arm",18,6,true],["bracer",5,13],["bracer",18,13,true],["fist",7,19],["fist",18,19,true]]
		"legs": layers=[["thigh",6,4],["thigh",18,4,true],["shin",5,12,true],["shin",18,12],["sole",2,20,true],["sole",18,20]]
	for layer in layers:
		var src := Outfit.art(layer[0],style).get_image()
		if layer.size()>3: src.flip_x()
		im.blend_rect(src,Rect2i(Vector2i.ZERO,src.get_size()),Vector2i(layer[1],layer[2]))
	var tex := ImageTexture.create_from_image(im)
	cache[key]=tex
	return tex

static func icon(slot: String, silk: bool) -> Texture2D:
	var key := slot + ("_silk" if silk else "")
	if cache.has(key): return cache[key]
	var rows: Array = CUTS[slot]
	var palette := CHITIN if silk else STEEL
	var im := Image.create(26,26,false,Image.FORMAT_RGBA8)
	for pass_i in 2:
		for i in rows.size():
			var y := (26-rows.size())/2+i
			for j in 12:
				var c: String = rows[i][j]
				if c==".": continue
				for x in [1+j,24-j]:
					if pass_i==0:
						im.fill_rect(Rect2i(x-1,y-1,3,3),Color("110f20"))
					else:
						im.set_pixel(x,y,Color(palette[c]))
	var tex := ImageTexture.create_from_image(im)
	cache[key]=tex
	return tex
