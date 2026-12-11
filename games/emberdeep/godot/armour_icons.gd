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
