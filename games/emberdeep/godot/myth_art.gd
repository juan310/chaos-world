extends RefCounted
# Pencil keys translated to half-width pixel elevations. Read outside in.
# OSSUR • broken bronze shackles, open ribs, long forearms, jutting canine jaw.
const APE=["giant","barrow","947156 f5d699 56ffda","deadfall",
	"....xsss ...xswss ..xswwss .xsssmss xsmsswws xsmmxssm xssxxxxs .mxaeoxs .xsxxxdm ..smmssx ...xssmx"]
const BONES={
	"cage":"...swwsww ..ssmmmss .smmdddmw sm...xsms s..xsmmms .ssmd..mw sm..xssms s.ssmm.mw .mm..ssms ...smm.ms ..sm...ms .....xges .....xgeo .....xges",
	"jaw":"s..s..s swswsws smdmdmd .xmmmmx ..xsssm ...xmmx",
	"long":"xss xsw .ms .ms .ms .ms .ms .ms .ss xsw xsm",
	"cuff":".ggg gssmg gxxdg gegeg gdddg .ggg",
	"fist":".xss xssms ssmss mmsmm sxmsm mxdsm .xmxm",
	"club":"...mg ..xssg .xssms .smsms xggggg gmgggm xsmssm wsmmsm xsmxax xssxeo xmsxex xsmxmx .gmgmg .ggggg ..xmsm ...xms ....ms ....xm ....ms ....gg ....md ....xm ....mm ....gm ....gg",
	"cap":".ssw xssms smmms smmdm .mmm",
	"toe":"xms xss smm mmm sws msm",
	"spine":"sms .mm sms .mm sms .mm sms .mm sms .mm sms",
	"hip":"ss..ss smssmm .msmms .mmmmm ..xmmm"}
# Shoulder socket offsets are solved in root coordinates. Keys store the wrist
# xyz, club pitch, spine bend and twist, rise. The free hand braces at impact.
const HAMMER=[
	[-12,5,9,1.61,.24,.0,0],[-15,14,13,1.08,.06,.32,-2],
	[-9,33,4,-.3,-.29,.25,2],[-2,7,21,1.77,.62,-.22,-3],
	[-4,6,18,1.72,.52,-.15,-2],[-12,5,9,1.61,.24,.0,0]]
const BACKHAND=[
	[-12,5,9,1.61,.24,.0,0],[-17,11,9,1.38,.1,-.5,-1],
	[-21,15,4,1.34,.06,-.88,-2],[1,11,21,1.59,.34,.09,-1],
	[9,10,10,1.52,.3,1.,-1],[-12,5,9,1.61,.24,.0,0]]
# CERBERUS • three muzzles, brimstone collars, embers under soot
const HOUND=["wolf","cinderhound","532737 e66c37 ffca39","threefold",
	"s...... sm..... xss..sm xmmsmmg .xmsmsg .xssmse .xmxxms .xeoexs ..xmsmg ..xmmsx"]
const HELL={
	"muzzle":"xmsms xddmm .xxxx .w..w",
	"maw":"w...w xddmd .xxx",
	"ruff":"..smgg .gmmgg ggxegg gmmggg .gmmgg ..gmmg",
	"tailflame":"...o ..ee .eeo aeeo aeoa .aa"}
# Head windups offset by one beat, snapping forward as each lane ignites.
const HOWL=[[0,0,.1],[.15,1,.25],[.35,2,.36],[-.28,4,.06],[-.1,1,.17],[0,0,.1]]
# STHENO • cobra fan, gold diadem, coiling serpentine lower body
const GORGON=["wraith","asp","26656c b5eed2 bfff49","gaze",
	"g...gs. .gggseg .msgggg .mssmgm .sgggeg .smmxgs ..xeoxm ..sssms ...smmx ...xsss"]
const SCALES={
	"coil":"..ssm .sgms ssmmg smmgs mmgms .dmmm ..ddd",
	"hood":"..eg .gms gssms smgmm smgdm .mmd .xm",
	"snake":"..ss .ses xssm ..ms ..ms .msm .mm .dm",
	"bodice":"..gssg .ssmgg ggmsge gmmmgg .gmmsm .mgsmm ..mgmm ..gmmg .gssgg .mmsgg",
	"claw":"smm smm xmm .mm .mm .mg .gg .ss s.s"}
const PETRIFY=[[.2,.13,0],[.51,.48,-.12],[1.28,1.1,-.24],[1.51,.68,.15],[.68,.3,.23],[.2,.13,0]]
const MODELS=[APE,HOUND,GORGON]
const SIGILS={
	"deadfall":"s..s. .ssse ..seo .ssse s..s.",
	"threefold":"s.s.s seese .sgsg ..eee ...s.",
	"gaze":"...ss .sggg smxea .sggg ...ss"}
