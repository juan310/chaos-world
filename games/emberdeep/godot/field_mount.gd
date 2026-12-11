extends "res://mount_pose.gd"
## Cut lines, saddle anchors and hand-pixelled replacement parts for the
## other five stable portraits. Coordinates are in native atlas pixels.
const ART := {
	"ram":{
		"size":Vector2(64,58), "axis":28, "saddle":16,
		"body":[[4,15],[38,10],[51,14],[59,21],[53,34],[47,40],[41,41],[35,40],[20,41],[10,39],[4,30]],
		"head":[[36,0],[64,0],[64,28],[53,27],[41,18],[37,14]],
		"tail":[[0,23],[5,25],[10,39],[5,44],[0,43]],
		"neck":Vector2(46,16),"dock":Vector2(4,27),
		"hip":Vector2(15,33),"chest":Vector2(44,33),
		"ink":["200f1a","37191b","562a1f","85442a","bc7853","fef9eb","d9c7aa","ac907e"],
		"reach":9.0, "step":36.0,"sprint":72.0,"bounce":1.15,"drop":0.37,
		"beats":[0.0,0.42,0.19,0.66],
		"swing":[[-9,0],[-11,3],[-7,8],[0,10],[8,7],[11,3],[9,0]]
	},
	"wolf":{
		"size":Vector2(71,56), "axis":34, "saddle":15,
		"body":[[12,17],[42,8],[53,12],[61,26],[55,35],[50,38],[44,38],[29,36],[23,38],[16,38],[12,30]],
		"head":[[42,14],[52,0],[71,0],[71,25],[60,30],[52,26],[46,21]],
		"tail":[[0,18],[17,16],[19,21],[15,35],[13,47],[0,50]],
		"neck":Vector2(53,21),"dock":Vector2(16,20),
		"hip":Vector2(21,31),"chest":Vector2(50,30),
		"ink":["19101b","2d202a","493340","544853","6d606a","857780","746771","534753"],
		"reach":11.0, "step":40.0,"sprint":91.0,"bounce":1.4,"drop":0.22,
		"beats":[0.0,0.52,0.14,0.39],
		"swing":[[-11,0],[-15,5],[-9,9],[3,11],[12,7],[15,2],[11,0]]
	},
	"stag":{
		"size":Vector2(86,86), "axis":40,"saddle":36,
		"body":[[14,38],[35,32],[60,27],[71,33],[71,49],[65,57],[57,61],[48,65],[45,61],[28,60],[16,62],[12,55]],
		"head":[[48,0],[86,0],[86,41],[75,50],[67,45],[57,37],[58,34]],
		"tail":[[0,39],[15,40],[15,50],[11,64],[9,71],[0,71]],
		"neck":Vector2(66,37),"dock":Vector2(14,44),
		"hip":Vector2(21,55),"chest":Vector2(56,55),
		"ink":["210f1a","3c1c21","59251e","84432c","b76942","f8fbff","bfd5e5","789bbf"],
		"reach":13.0, "step":49.0,"sprint":98.0,"bounce":2.2,"drop":0.10,
		"beats":[0.0,0.48,0.12,0.60],
		"swing":[[-13,0],[-15,5],[-10,12],[-1,16],[12,11],[17,5],[13,0]]
	},
	"lizard":{
		"size":Vector2(73,68), "axis":36,"saddle":26,
		"body":[[17,40],[30,21],[49,16],[58,13],[60,30],[53,38],[48,41],[36,46],[26,48],[19,45]],
		"head":[[50,19],[55,0],[73,0],[73,24],[59,29],[54,27]],
		"tail":[[0,37],[16,38],[25,37],[26,45],[20,52],[18,67],[0,68]],
		"neck":Vector2(57,21),"dock":Vector2(21,42),
		"hip":Vector2(34,40),"chest":Vector2(55,29),
		"ink":["11101c","18202a","1b343d","225965","287f88","55bbbb","389c9d","603326"],
		"reach":12.0,"step":45.0,"sprint":83.0,"bounce":1.6,"drop":0.26,
		"beats":[0.5,0.0],
		"swing":[[-12,0],[-15,6],[-11,12],[2,14],[13,10],[15,3],[12,0]]
	},
	"beetle":{
		"size":Vector2(63,48),"axis":23,"saddle":6,
		"body":[[0,0],[38,0],[47,13],[45,25],[41,31],[32,35],[18,36],[6,35],[0,34]],
		"head":[[39,19],[50,10],[62,0],[63,0],[63,33],[43,33],[39,26]],
		"neck":Vector2(43,23),"dock":Vector2.ZERO,
		"hip":Vector2(10,29),"chest":Vector2(38,29),
		"ink":["110c18","261326","3a1d25","5b2b29","934929","be8051","884ea7","472669"],
		"reach":6.0,"step":24.0,"sprint":55.0,"bounce":0.65,"drop":0.24,
		"beats":[0.0,0.5,0.0,0.5,0.0,0.5],
		"swing":[[-6,0],[-7,2],[-5,4],[1,5],[6,4],[7,2],[6,0]]
	}
}

# Outer thigh or shoulder, lower leg, and foot. Distinct toe silhouettes
# for split hoof, padded paw, pin hoof, hooked toes and shell claws.
const PARTS := {
	"ram":[
		["..655555556..",".65555555556.","6555555555567","6555555555567","6555555555667","7655555555667",".65555555567.",".76555555667.","..665555567..","..765555667..","...7655677...","....76671....",".....771....."],
		["123321","123321","123221",".2321.",".1321.",".1321.",".1321.","123321","122221"],
		["..13221..",".123321..",".1343321.","123222210","011011100"]],
	"wolf":[
		["..34444433..",".3444544433.","344555444433","344454444433","344444444432","344444444332","344444443332","34444443332.","34444433322.","3444433322..",".34333322...","..333222....","..32.21.....","..2........."],
		["123331","134431","133321","123321",".2321.",".2321.",".1321.",".1221."],
		[".123321....","123343221..","1234434321.","12333232110","0111011010."]],
	"stag":[
		[".6555555566.","655555555567","655555555567","655555555667","655555555667","65555555667.","65555555667.","6555555667..",".655555667..",".65555667...","..6555667...","..655567....","...6567.....","...667......","....7......."],
		["12321","13421","12321",".321.",".321.",".321.",".321.",".221.","12321","12221"],
		[".1221..",".13321.","123221.","0111100"]],
	"lizard":[
		["..34444433...",".3444555443..","344455555443.","3455566655443","3456666665443","3466666666443","3446666664432","2344466644432",".23444444432.","..233444332..","....223322..."],
		["1234432","1345642","1346432","1344321",".23321.",".23321.",".12321.",".12221."],
		[".123321.......","12344332221...","1344464443321.","12333233733770","011111110110.."]],
	"beetle":[
		[".01777210.","0176667210","1766673321","1777723421",".12233221.","..011110.."],
		["012321","123431","133321","123210","012210","012210","012210"],
		[".1221..","123431.","1232110","0100..."]]
}

# A high pommel on the beetle shell and a strapped pad on the strider.
# The raised loop meets the rider's bare hand in the seated pose.
const SHELL_SEAT := [
	"...................011110.",
	"..................01444310",
	"..................01322310",
	"..................01312310",
	".0110.............01312310",
	"013310...........01332210.",
	"013331000000000001343210..",
	".0134444444433333443210...",
	"..012333333322222333210...",
	"...0122222221111222210....",
	"....01111111233211110.....",
	"...........0144310........",
	"...........0122310........",
	"...........0133210........"]
const TRAIL_SEAT := [
	"....................01110.",
	"...................0144310",
	"...................0133210",
	"..................0133210.",
	"................01344310..",
	"...............0133210....",
	"............001343210.....",
	".010.....00134433210......",
	"013310001344332110........",
	"0123434433322110..........",
	".01233332222310...........",
	"..0112210133210...........",
	"....010..013310...........",
	".........0133210..........",
	"..........012310..........",
	"..........0123210........."]
var species := ""
var _dip := 0.0
var _turn := 0.0

func fit(source: Image, id: String) -> void:
	species = id
	art = ART[id]
	atlas_h = source.get_height()
	_saddle = Vector2(art.axis,art.saddle)
	for c in art.ink:
		_ink.append(Color(c))
	for part in ["body","head","tail"]:
		if art.has(part):
			_pieces[part] = _trace(source,art[part])
	for i in 3:
		_pieces[i] = _paint(PARTS[id][i])
	if id in ["lizard","beetle"]:
		_pieces.seat = _paint(TRAIL_SEAT if id == "lizard" else SHELL_SEAT,true)
	if id == "lizard":
		_pieces.arm = _trace(source,[[53,28],[58,28],[64,44],[55,49],[53,39]])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	advance(0,0,false,false)


func advance(dt: float, distance: float, left: bool, charge: bool) -> void:
	breath += dt
	scale.x = -1.0 if left else 1.0
	_speed = lerpf(_speed,distance/maxf(dt,0.001),1.0-exp(-dt*18))
	effort = move_toward(effort,1.0 if distance > 0.02 else 0.0,dt*8)
	run = smoothstep(55,235,_speed)
	_dip = move_toward(_dip,1.0 if charge else 0.0,dt*8)
	stride_length = lerpf(art.step,art.sprint,run) + maxf(0,_speed-235)*0.21
	cycle = fposmod(cycle + distance/stride_length,1.0)
	_turn = cycle*TAU
	var rock := sin(_turn*2-0.6)
	var galloping := smoothstep(125,218,_speed) if species in ["ram","wolf","stag"] else 0.0
	gallop = galloping
	lean = effort * lerpf(sin(_turn)*0.024,sin(_turn-1.0)*0.074,galloping) + 0.045*_dip
	rise = effort * (0.54+run*0.46) * art.bounce * lerpf(rock,-cos(_turn-1.75),galloping)
	var seat := Vector2(0,art.saddle-atlas_h-roundf(rise))
	_body = Transform2D(lean,seat).translated_local(-_saddle)
	queue_redraw()


func _part(tex: Texture2D, at: Vector2, angle: float, col: Color) -> void:
	draw_set_transform(at.round(),angle,Vector2.ONE)
	draw_texture(tex,Vector2(-floorf(tex.get_width()*0.5),-floorf(tex.get_height()*0.5)),col)


func _leg(i: int, far: bool) -> void:
	var front := i%2 == 1 and species != "lizard"
	var shell := species == "beetle"
	var col := Color(0.56,0.54,0.66) if far else Color.WHITE
	var mount_at: Vector2 = art.chest if front else art.hip
	var base := mount_at.x - _saddle.x
	if shell:
		mount_at = Vector2(10+14*(i%3),29+(2 if i%3 == 1 else 0))
		base = mount_at.x - _saddle.x + (i%3-1)*7
	elif species == "lizard":
		base += 3
	elif not front:
		base -= 3
	var socket := _body * mount_at
	var beat: float = art.beats[i]
	if not shell and species != "lizard":
		beat = lerpf([0.0,0.32,0.5,0.82][i],beat,gallop)
	var p := fposmod(cycle-beat,1.0)
	var step: float = art.reach
	var stance := 2.0*step/stride_length
	var move := Vector2(step-p*stride_length,0)
	if p > stance:
		var u := (p-stance)*6.0/(1.0-stance)
		var k := mini(5,floori(u))
		var a: Array = art.swing[k]
		var b: Array = art.swing[k+1]
		move = Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),u-k)
	var spread := (5.0 if species == "lizard" else 3.0) * (1.0 if far else -1.0)
	var lift := move.y*effort*(0.5+0.5*run)
	var toe := Vector2(base+lerpf(spread,move.x,effort),(-2.0 if far else 0.0)-lift).round()
	var tilt := clampf(lift*0.055,0,0.65) * (1.0-smoothstep(0,step,move.x))
	var ankle := toe+Vector2(-1,-3).rotated(tilt)
	var bend := ankle-socket
	var leg: Texture2D = _pieces[1]
	var joint: Vector2
	if shell:
		# Six bent outriggers. Knee plates travel above the lower leg.
		var side := -1 if i%3 == 0 else 1
		joint = (socket+Vector2(side*7+0.60*bend.x, -2-lift*0.65)).round()
		_shaft(leg,socket,joint,col)
		_part(_pieces[0],joint,side*0.26,col)
	elif front:
		joint = (socket+0.6*bend+Vector2(lift*0.84,-lift*0.23)).round()
		_shaft(leg,socket,joint,col)
	else:
		var knee := (socket+Vector2(5.0+0.25*bend.x,7-lift*0.39)).round()
		if species == "lizard":
			knee.x += 3.0
		joint = (knee.lerp(ankle,0.5)+Vector2(-5-lift*0.36,-lift*0.15)).round()
		_shaft(leg,socket,knee,col)
		_shaft(leg,knee,joint,col)
		if species == "lizard":
			_part(_pieces[0],knee,0.25,col)
	_shaft(leg,joint,ankle,col)
	draw_set_transform(toe,tilt,Vector2.ONE)
	draw_texture(_pieces[2],Vector2(-3,-_pieces[2].get_height()),col)
	if not shell:
		_part(_pieces[0],socket+Vector2(bend.x*0.17,2),lean-bend.x*0.023,col)


func _draw() -> void:
	if _pieces.is_empty():
		return
	if waiting:
		draw_set_transform(Vector2.ZERO,0,Vector2(1,0.21))
		draw_circle(Vector2.ZERO,art.size.x*0.36,Color(0,0,0,0.32))
	if _pieces.has("tail"):
		var dock: Vector2 = art.dock
		var lag := sin(breath*2.2)*0.082+effort*(0.12*sin(_turn-0.74)+run*0.42)
		if species == "lizard":
			lag = sin(breath*1.7)*0.035 + effort*(0.11*sin(_turn)+0.21*run)
		draw_set_transform((_body*dock).round(),lag,Vector2.ONE)
		draw_texture(_pieces.tail,-dock)
	var n: int = art.beats.size()/2
	for i in n:
		_leg(i,true)
	draw_set_transform_matrix(_body)
	draw_texture(_pieces.body,Vector2.ZERO)
	for i in n:
		_leg(i+n,false)
	if species == "lizard":
		var arm: Vector2 = art.chest
		draw_set_transform((_body*arm).round(),-0.33+effort*0.46*sin(_turn),Vector2.ONE)
		draw_texture(_pieces.arm,-arm)
	if _pieces.has("seat"):
		draw_set_transform_matrix(_body)
		draw_texture(_pieces.seat,_saddle-Vector2(10,7))
	var neck: Vector2 = art.neck
	var nod := sin(breath*1.72)*0.034 + effort*(0.052*sin(_turn+0.45)+0.08*run)
	draw_set_transform((_body*neck).round(),lean+nod+_dip*art.drop,Vector2.ONE)
	draw_texture(_pieces.head,-neck)
