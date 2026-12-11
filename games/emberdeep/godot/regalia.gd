extends RefCounted
## Original, editable fittings for the hero. Each crest is one half, mirrored
## across the shell. Profile plumes, breastplates and buckles use their own grids.
## Palette follows Outfit.KEYS. Each row is one pixel high.
const IDS := {"dawn":35,"tempest":36,"eclipse":37,"barrow":30, "bell":31, "forge":32, "rime":33, "rose":34}
const INK := {
	30:["150f20","281431","4a263a","8d3941","dea13f","ffda74","fff5c6","42cbb7","baffdf","b38050"],
	31:["0c1426","0e223a","153f58","146379","30afae","89eee3","e6fff2","e5a552","ffec97","ad7845"],
	32:["150f19","25202c","403743","625466","b07850","ffbc67","fff0a6","f44819","ffce32","b06b3f"],
	33:["131632","1e294e","314675","5079ad","94bfe1","cedfea","ffffff","39dcf0","ccffff","9688a6"],
	34:["160d20","281229","48183d","8d1f47","c43a55","ff8870","ffe5b3","e8ae60","fff5b2","995262"]
}
# Gold coronet, twin shell fins, forge vents, wolf ears, bat wings.
const DRAW := {
	30:{
	"spine":["...xxxxxxxxx","..xhhsssshhs",".xhmtthptthp","xhmttthphtop","xthssssphxfo","xmpttthphxof","xptthphhshhh","xhsmptmmsmtt","xttmtphpssss",".xmppthpppth",".xtththpmpph","..xpttppphpp","..xhhshsmsmh","...xpppppppp"],
	"flank":["..xxxxxxxxxxx...","..xhhhsssssshx..",".xhtttppppmtshx.",".xptmmttthhpmhx.","xhmspppthomxpmhx","xmppptphoftxpmhx","xhshhpthomppthmx","xptmmphhhhsptshx",".xptppmttmtpphx.",".xmmmtpshhtthmx.","..xthptmhptppx..","..xptmshhppptx..","...xhhhsshmxx...","....xxxxxxxx...."],
	"crest":["......x.....",".....xhx....",".....xwx...x","x...xhwhx.xh","hx..xshsx.xs","shxxhsohxxhs","mshhshopshsm","tmshhophhstm","ptmssttsmttp","xhhhhhhhhhhh","xsttotttttto","xppppppppppp"],
	"fin":[".......x......","......xhx....x","..x...xwx...xh","..hx.xhshx..xs","..shxxsmshxxhs","..tmhhmomshhsm","..ptssmopsttmx","..xhhhsshhhhxx","...xtttttppx..","....xxxxxxx..."],
	"front":["..xpppxxxx",".xhssshppp","xhmmmsmhhs","xsttstthsm","xptmhmpphh","xtphmhmpxo","xspthshxof","xmspphhpxo",".xmhptthhh",".xpshptmsh","..xpmhppmh","..xtpshpth","..xmtthssh","..xpttpppp"],
	"arm":["..xhhhhx..",".xhssssshx","xhsmtomtmx","xsmptpttpx","xphhhhhhhx","xsttmmttpx",".xppppppx.","..xxxxxx.."],
	"belt":["............",".........xxx","xxxxxxx.xshh","xhhshhhxhmtp","xtptmptxhtoo","xppppppxhtof","xhhshhhxhmtp","xxxxxxx.xshh",".........xpt","..........xh","...........x"],
	"shin":["..xhhx...","..hsoshx.","xhhhshhsx","xpthhtptx","xstphttsx",".xmphtpx.",".xthhhtx.",".xpppppx.",".xhsmmshx","xmmmtttpx","xxxxxxxxx"]},
	31:{
	"spine":["...xxxxxxxxx","..xhsmmmsssh",".xhmmhmmptph","xhmphshsppph","xspmhmphxxsh","xpphmpptxhtm","xhhmpptxhmtm","xmtpppxhsptm","xshhxxhhtpth",".xmshhsooooo",".xpttppptpxf","..xphhhhmphx","..xhsmmmhhsh","...xpppppppp"],
	"flank":["..xxxxxxxxxxx...","..xshshhhssshx..",".xhmpmhssshmmhx.",".xptmptmhmptpmhx","xhhshhhhptmtphsx","xpsmmttmmtppshtx","xhsshhshhmtppoxx","xttppppsshpxofhx",".xpshhhhhpxpoomx",".xhmppthhhptpmx.","..xppsmttpthhx..","..xhshhhshpmx...","...xmtppptxx....","....xxxxxx......"],
	"crest":["............","............","x...........","hx..........","shx......xx.","mshx....xshx","tshhxx.xhmmh","ptsswhxsmoot","xphhshhhtoff",".xmtshshhtoo","..xpsmmmshhh","...xpppppppt"],
	"fin":["..............","x.............","hhx...........","tshhx.........","pthshhx.......","xptmsswhxx....","xhhpttshhhxx..",".xmhhxxmmootx.","..xtshhhtofox.","...xpttmmootx.","....xhhhhxxx..",".....xxxx....."],
	"front":["..xxxxxxxx",".xhhsssshh","xhsmttttpt","xhmptmhmpp","xsmpshpsmh","xtphmptttp","xshmtthhpo","xptthhsxof",".xhhmtpxto",".xmtppshhp","..xppshmsh","..xhsmtttp","..xsmptshh","..xppphmtt"],
	"arm":["..xhhxx...","xhsmsshwxx","xpmttphssx","xhhhhhptmx","xtmsshhppx","xhhpppshhx",".xshhhhpx.","..xxxxxx.."],
	"belt":["............","...........x","xxxxxxxxxxxo","xhssshsshxof","xpmpppmppxot","xmttttmmxoot","xhhhhhxxofff","xxxxxxx.xppp","..........xo","..........xf","...........x"],
	"shin":[".xxx.....","xhhshhxx.","xtpppsshx","xhhhhpttx","xttsshhpx",".xpppshx.",".xshhptx.",".xmtshhx.","xhhmpttsx","xptppphhx","xxxxxxxxx"]},
	32:{
	"spine":["...xxxxxxxxx","..xhhsmhhsmm",".xsmttthmppo","xsmhhhxhpxto","xpmptpxhpxpf","xhpophxhpxpf","xhpophxhpxpf","xhpophxhpxpo","xhpophxhpxpo",".xpttphmhhhp",".xmhhmmtttth","..xpptthhhhp","..xhhshssmmt","...xpppppppp"],
	"flank":["..xxxxxxxxxxx...",".xhssshhssshhx..","xhppttpppttpmhx.","xmtptppopptpshx.","xhtxtpofoothphsx","xmxpxptotptmptox","xmxpxppppthmphfx","xhtpthhhhhspphox","xpttpttmtmptphsx",".xpphhpphtphhsx.",".xhhmmspphtptx..","..xttohhtpptmx..","...xhhssshhxx...","....xxxxxxxx...."],
	"crest":["...xx.......","..xhhx......","..xmmx..xx..","..xptx.xhhx.","..xotx.xmmx.","..xftx.xopx.","..xotxxhftx.","..xphhhpotxx","..xhtttphhhp","..xtpopptttp","...xpfpfpfpf","....xppppppp"],
	"fin":["..xxxx........",".xshhhx.......",".xpmmtx.xxxx..",".xfoptxxhhsx..",".xootpxxpoox..",".xpttsxxtftx..",".xhmttxxtotx..",".xpphshhhppxx.","..xhmmmmthhhx.","..xtpofofoopx.","...xpppppppx..","....xxxxxxx..."],
	"front":["..xxxxxxpp",".xhhhssshh","xhsmtttmpt","xttotttpxh","xtpptphxpo","xhhhphxpof","xmtpxhxtof","xppophxpof",".xhshphxpo",".xptttphxh","..xhohxxpp","..xpppthhh","..xsshpotp","..xppppppp"],
	"arm":[".xx....xx.","xhhxxxxhhx","xtshhhhsmt","xpthtptptx","xmtofofomx","xhhpppphhx",".xmmtttmx.","..xxxxxx.."],
	"belt":["............",".........xxx","xxxxxxxxxhhh","xssmtmhxhtpp","xtotpttxhpfo","xppphhhxhpof","xtotpttxhtpp","xssmtmhxphhh","xxxxxxxxxptt",".........xof",".........xpp"],
	"shin":["..xxxx...","xhhsshhx.","xttofotpx","xmtpppthx","xhhhhhhpx",".xtopotx.",".xtpfptx.",".xhpophx.","xmhsshhmx","xpppttppx","xxxxxxxxx"]},
	33:{
	"spine":["...xxxxxxhxx","..xwhwhwhwhh",".xhwhhwhwhwh","xwhhwhhwhhhw","xhmhswhhhwhh","xshmshhwshwh","xpmhtmshhhso","xphmpxhmshso","xmmptxptshmt",".xppxhptpsms",".xhxxshtpxtm","..xhtpmmpptp","..xpphmhppph","...xptppthhm"],
	"flank":["..xxxxxxx..xx...","xxwhhwwhhxxwhx..","xhwshhhwwhwhwhx.","xhhwhhshwhhwhwhx","xshsmhwhhwhhhshx","xhmhsmpwhmhwsshx","xpmthmpmshshmsox","xxhtptptmhshpoox",".xmtmshmptmhhtx.",".xhmpmtshpmthmx.","..xmsmtphhmtpx..","..xppppmpthmhx..","...xhhhshhmxx...","....xxxxxxxx...."],
	"crest":["..xx........","..xwx.......","..xhxx......","..xhpwx.....","..xhptwx....","..xhmptwx...","..xhstpwhx..","..xwhssshwxx",".xhmhwhhwhhw",".xwsshwmhhhs","..xhmmswhsmo","..xptttmshtt"],
	"fin":["....xx........","....xwx.......","....xhhx......","....xhpwx.....","....xhtpwx....","....xhmptwx...","..xxwhstphwx..",".xwwhhmshwhwx.","xhhmmwwhhmsswx",".xshhhmmhhwshx","..xwmmwhhmshx.","...xhhmmshhx.."],
	"front":["xx..xxxxxx","xwxxwhhxhw","xhwhhwhhwh","xshwshwhhm","xwhshhwhhs","xtshwmhmwo","xmhmsmwhof","xptshhmtwo",".xhppmhshh",".xsmhtmwhm","..xpmshmth","..xshpmmhh","..xhmmpsmt","..xppphptt"],
	"arm":[".xxx..x...","xwhhxxhxxx","xhwwhhwwhx","xwhhhwhhhs","xhshwhmwhx","xsmhsmhshx",".xhftthmx.","..xxxxxx.."],
	"belt":["............","............","xxxxxxxxxxxx","xhwhhwhwxxwh","xsmwhhmwxhmo","xhtmshmxshof","xpmpttpxshmo","xxxxxx..xwhs",".........xhh","..........xh","...........x"],
	"shin":[".xx..xx..","xwwxxwwxx","xhhwwhhwx","xshhwhhsx","xxmshtmxx",".xhpopmx.",".xhpftmx.",".xhsoshx.","xhhhwwhhx","xmmssmtpx","xxxxxxxxx"]},
	34:{
	"spine":["...xxxxxxxxx","..xhshhmshpm",".xshppthmhxt","xhtmsppthmhx","xptmhtpptohh","xptpxhtppptm","xhmmxphhptpp","xptphxpshhpp","xppptphmpsho",".xmtptphhpxf",".xpmtpptohph","..xptppphtph","..xhhssmthmh","...xpppppppp"],
	"flank":["..xxxxxxxxxxx...","..xhthhpptshhx..",".xhmmpthhpptshx.","xhtmttppthhpptmx","xptphhpttmohptmx","xpphmphmptpomphx","xshmppptpppohphx","xppphtpphhtptohx",".xppthhhmtthtpx.",".xtpptpmsshptmx.","..xpttpmppohhx..","..xpthhmpptpmx..","...xppshhshxx...","....xxxxxxxx...."],
	"crest":["x...........","hx..........","mhxx........","pthhxx......","pttsshx.....","xptmthhxx...",".xpsmmsshx..",".xhtthmtshxx","..xpxohpmmsh","..xx.xhspphm","......xhhxpo",".......xxxpf"],
	"fin":["x.............","hhxx..........","pshhxx........","xpttshhxx.....",".xptttmmhhxx..","..xsmmpttmshx.","..xpxssptotmhx","...x.xmhtpfthx","......xhhpptx.",".......xsmhx..","........xxx..."],
	"front":["..xxxxxxxx",".xshhhmsht","xhsmppptmh","xhtphhptps","xmpomshppt","xppthhmppo","xhooppsmof","xptmohhpso",".xptmohhpm",".xmtppohhs","..xsmptohh","..xhmpttpo","..xsmtttpt","..xppppppp"],
	"arm":["x........x","hhxxxxxxhh","xshhhhmhsx","xpmttottmx",".xpohfhpx.",".xmtpoppmx","..xshhtpx.","...xxxxx.."],
	"belt":["............","..........xx","xxxxxxxxxxmh","xhtmptmhxhoo","xtpptthxhopm","xhhhxxxhofph","xpppmthxhomt","xxxxxtthxhoo",".....xxhhxmh",".......xxpxx",".........xot","..........xf"],
	"shin":["x......x.","hhxxxxhhx","xshhhhsxx","xptmohptx","xsmptphmx",".xhpmtpx.",".xshmhpx.",".xpohhpx.","xhtpmshhx","xmttttppx","xxxxxxxxx"]}
}
