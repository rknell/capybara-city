extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Shoes = preload("res://scripts/shoe_art.gd")
const CHALK := "fff5dd"
const HOME := Vector3(0,0,2.19)
const FIRST := Vector3(2.42,0,-.23)
const SECOND := Vector3(0,0,-2.65)
const THIRD := Vector3(-2.42,0,-.23)
const MOUND := Vector3(0,0,-.23)
const GOAL_X := 4.32
const NET_HEIGHT := .65
const UMPIRE := Vector3(0,.98,-2.23)
const BLOCK := Vector3(0,.47,4.31)
const WATER := .13
const POOL_TURN := 3.25
const SKATING_RADII := Vector2(2.66,2.20)
const SHIRTS := ["217e88","bd514d"]

static func line(parent: Node3D, from: Vector3, to: Vector3, width := .033, color := CHALK) -> void:
	var edge := to-from
	var stripe := Art.box(parent,from.lerp(to,.5),Vector3(width,.008,edge.length()),color)
	stripe.rotation.y = atan2(edge.x,edge.z)
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func boundary(parent: Node3D, x: float, z: float, y := .064, color := CHALK) -> void:
	for side: float in [-1.0,1.0]:
		line(parent,Vector3(-x,y,z*side),Vector3(x,y,z*side),.035,color)
		line(parent,Vector3(x*side,y,-z),Vector3(x*side,y,z),.035,color)

static func ring(parent: Node3D, at: Vector3, radius: float, width: float, color: String) -> void:
	for i in 24:
		var a := i*TAU/24.0
		var b := (i+1)*TAU/24.0
		line(parent,at+Vector3(cos(a),0,sin(a))*radius,at+Vector3(cos(b),0,sin(b))*radius,width,color)

static func build(parent: Node, type: String, at: Vector3) -> void:
	var model := Node3D.new()
	model.name = type.to_pascal_case()
	model.position = at
	parent.add_child(model)
	match type:
		Facilities.BASEBALL: diamond(model)
		Facilities.SOCCER: pitch(model)
		Facilities.TENNIS: court(model)
		Facilities.SWIMMING: pool(model)
		Facilities.SKATING: rink(model)

static func rink(model: Node3D) -> void:
	Art.box(model,Vector3(0,.012,0),Vector3(7.2,.022,7.2),"d6b5ae")
	Art.disc(model,Vector3(0,.027,0),Vector3(6.96,.010,6.48),"775577")
	Art.disc(model,Vector3(0,.037,0),Vector3(6.74,.010,6.26),"f5d8a2")
	Art.disc(model,Vector3(0,.047,0),Vector3(6.58,.010,6.10),"77b9b0")
	Art.disc(model,Vector3(0,.056,0),Vector3(6.06,.008,5.58),"d6a780")
	for row in range(-9,10):
		var z := row*.28
		var span := 6.04*sqrt(1.0-pow((absf(z)+.14)/2.79,2))
		Art.box(model,Vector3(0,.067,z),Vector3(span,.003,.273),
			["dcb291","e7bb97","efc7a4"][posmod(row,3)])
	Art.disc(model,Vector3(0,.073,0),Vector3(1.66,.006,1.66),"fff0cc")
	Art.disc(model,Vector3(0,.080,0),Vector3(1.51,.005,1.51),"c1788e")
	for i in 4:
		var ray := Art.box(model,Vector3(0,.088,0),Vector3(.057,.004,.88),"fff0cc")
		ray.rotation.y = i*PI/4

static func rink_accessory(model: Node3D, item: String) -> void:
	var hire := item == Facilities.SKATE_HIRE
	var color := "6c9e99" if hire else "c4778d"
	Art.box(model,Vector3(0,.32,0),Vector3(.68,.64,.55),color)
	Art.box(model,Vector3(0,.65,0),Vector3(.75,.07,.62),"ffe5b5")
	Art.box(model,Vector3(0,.40,.28),Vector3(.61,.18,.018),"63485e")
	var sign := Label3D.new()
	sign.text = "SKATE HIRE" if hire else "SNACK BAR"
	sign.font_size = 40
	sign.outline_size = 0
	sign.pixel_size = .002
	sign.modulate = Color("fff0cc")
	sign.position = Vector3(0,.40,.292)
	model.add_child(sign)
	if hire:
		for x: float in [-.18,.18]:
			var skate := Node3D.new()
			skate.position = Vector3(x,.69,-.052)
			skate.scale = Vector3.ONE*.63
			model.add_child(skate)
			Shoes.build(skate,Shoes.SKATES)
	else:
		for x: float in [-.21,.21]:
			Art.box(model,Vector3(x,.88,-.23),Vector3(.039,.40,.044),color)
		for i in 5:
			Art.box(model,Vector3((i-2)*.146,1.08,-.025),Vector3(.146,.047,.49),
				color if i%2 == 0 else "fff0cc").rotation.x = .17
		for i in 3:
			Art.disc(model,Vector3(-.22+i*.13,.745,.115),Vector3(.090,.115,.090),["f2b47e","84b9a6","dd8da2"][i])
		Art.box(model,Vector3(.23,.75,.06),Vector3(.16,.115,.15),"f4cc87")

static func diamond(model: Node3D) -> void:
	Art.box(model,Vector3(0,.019,0),Vector3(8,.032,7.2),"779c64")
	var infield := Art.box(model,MOUND+Vector3.UP*.041,Vector3(3.6,.026,3.6),"c9916c")
	infield.rotation.y = PI*.25
	var grass := Art.box(model,MOUND+Vector3.UP*.054,Vector3(2.45,.016,2.45),"87a967")
	grass.rotation.y = PI*.25
	Art.disc(model,MOUND+Vector3.UP*.055,Vector3(1.13,.031,1.13),"c9916c")
	Art.box(model,MOUND+Vector3.UP*.074,Vector3(.36,.016,.09),CHALK)
	Art.disc(model,HOME+Vector3.UP*.035,Vector3(1.79,.037,1.79),"c9916c")
	for base: Vector3 in [HOME,FIRST,SECOND,THIRD]:
		Art.box(model,base+Vector3.UP*.087,Vector3(.29,.052,.29),CHALK).rotation.y = PI*.25
	for side: float in [-1.0,1.0]:
		line(model,HOME+Vector3.UP*.086,Vector3(3.38*side,.086,-1.19),.042)
		var batter := HOME+Vector3(.57*side,.071,0)
		for offset: float in [-.35,.35]:
			line(model,batter+Vector3(-.22,0,offset),batter+Vector3(.22,0,offset),.022)
		for offset: float in [-.22,.22]:
			line(model,batter+Vector3(offset,0,-.35),batter+Vector3(offset,0,.35),.022)

static func pitch(model: Node3D) -> void:
	for index in 8:
		Art.box(model,Vector3(-4.2+index*1.2,.024,0),Vector3(1.2,.045,7.2),
			"628f53" if index%2 == 0 else "719c5e")
	boundary(model,GOAL_X,2.91)
	line(model,Vector3(0,.064,-2.91),Vector3(0,.064,2.91))
	ring(model,Vector3(0,.065,0),.91,.035,CHALK)
	Art.disc(model,Vector3(0,.062,0),Vector3(.10,.014,.10),CHALK)
	for side: float in [-1.0,1.0]:
		for z: float in [-1.61,1.61]:
			line(model,Vector3(GOAL_X*side,.064,z),Vector3(3.12*side,.064,z))
		line(model,Vector3(3.12*side,.064,-1.61),Vector3(3.12*side,.064,1.61))
		for z: float in [-.88,.88]:
			Art.box(model,Vector3(GOAL_X*side,.56,z),Vector3(.075,1.07,.075),CHALK)
			Art.box(model,Vector3(4.68*side,.45,z),Vector3(.037,.81,.037),CHALK)
			Art.box(model,Vector3(4.50*side,.12,z),Vector3(.37,.035,.032),CHALK)
		Art.box(model,Vector3(GOAL_X*side,1.09,0),Vector3(.075,.075,1.83),CHALK)
		for i in 9:
			Art.box(model,Vector3(4.68*side,.46,-.88+i*.22),Vector3(.012,.82,.013),"e1ead7")
		for i in 5:
			Art.box(model,Vector3(4.68*side,.07+i*.19,0),Vector3(.012,.013,1.76),"e1ead7")

static func court(model: Node3D) -> void:
	Art.box(model,Vector3(0,.018,0),Vector3(8,.032,6.4),"7b9b83")
	Art.box(model,Vector3(0,.037,0),Vector3(7.09,.019,3.96),"527f91")
	boundary(model,3.52,1.94)
	for z: float in [-1.44,1.44]:
		line(model,Vector3(-3.52,.064,z),Vector3(3.52,.064,z))
	for x: float in [-1.92,1.92]:
		line(model,Vector3(x,.064,-1.44),Vector3(x,.064,1.44))
	line(model,Vector3(-1.92,.064,0),Vector3(1.92,.064,0))
	for z: float in [-2.05,2.05]:
		Art.disc(model,Vector3(0,.38,z),Vector3(.11,.68,.11),"e2dcc5")
	Art.box(model,Vector3(0,NET_HEIGHT,0),Vector3(.035,.055,4.1),CHALK)
	for i in 25:
		Art.box(model,Vector3(0,.36,-2+i/6.0),Vector3(.013,.54,.017),"315761")
	for i in 6:
		Art.box(model,Vector3(0,.12+i*.09,0),Vector3(.015,.017,4.1),"315761")
	var seat := UMPIRE
	Art.box(model,seat-Vector3.UP*.035,Vector3(.55,.085,.48),"be7759")
	Art.box(model,seat+Vector3(0,.23,-.24),Vector3(.57,.40,.074),"be7759")
	for x: float in [-.31,.31]:
		Art.box(model,seat+Vector3(x,-.47,-.18),Vector3(.053,1.0,.055),"ece3ce")
		Art.box(model,seat+Vector3(x,-.47,.18),Vector3(.053,1.0,.055),"ece3ce")
	for i in 4:
		Art.box(model,seat+Vector3(0,-.15-i*.21,.20),Vector3(.65,.051,.08),"eccb9d")

static func pool(model: Node3D) -> void:
	for x: float in [-2.40,2.40]:
		Art.box(model,Vector3(x,.046,0),Vector3(.80,.09,9.6),"dcceb5")
	for z: float in [-4.40,4.40]:
		Art.box(model,Vector3(0,.046,z),Vector3(4,.09,.80),"dcceb5")
	for x: float in [-1.98,1.98]:
		Art.box(model,Vector3(x,.12,0),Vector3(.13,.10,8.16),"eee3c9")
	for z: float in [-4.00,4.00]:
		Art.box(model,Vector3(0,.12,z),Vector3(4,.10,.13),"eee3c9")
	Art.box(model,Vector3(0,WATER-.025,0),Vector3(3.88,.05,7.88),"4faabb")
	var barrier := StaticBody3D.new()
	model.add_child(barrier)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.84,.36,7.84)
	collider.shape = shape
	barrier.add_child(collider)
	for x: float in [-.65,.65]:
		line(model,Vector3(x,WATER+.008,-3.84),Vector3(x,WATER+.008,3.84),.044,"f1e7ae")
		for i in 18:
			Art.disc(model,Vector3(x,WATER+.014,-3.78+i*.445),Vector3(.099,.042,.12),
				"f0edd5" if i%2 == 0 else "df907e")
	for x: float in [-1.23,0,1.23]:
		var mark := "70c3cf"
		line(model,Vector3(x,WATER+.008,-3.45),Vector3(x,WATER+.008,3.45),.050,mark)
		for z: float in [-3.45,3.45]:
			line(model,Vector3(x-.28,WATER+.008,z),Vector3(x+.28,WATER+.008,z),.05,mark)
	Art.box(model,BLOCK-Vector3.UP*.18,Vector3(.34,.29,.32),"729fa9")
	Art.box(model,BLOCK-Vector3.UP*.037,Vector3(.59,.074,.44),"e7f0ea")
	for z: float in [-.12,.12]:
		Art.box(model,BLOCK+Vector3(0,.004,z),Vector3(.46,.012,.028),"73a8b7")

static func caption(parent: Node3D, at: Vector3) -> Label3D:
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 42
	label.outline_size = 12
	label.pixel_size = .006
	label.modulate = Color(CHALK)
	label.outline_modulate = Color("50382d")
	label.position = at
	parent.add_child(label)
	return label

static func football(parent: Node3D) -> Node3D:
	var ball := Node3D.new()
	parent.add_child(ball)
	Art.oval(ball,Vector3.ZERO,Vector3.ONE*.27,"fff9ea")
	for direction: Vector3 in [Vector3.UP,Vector3.DOWN,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		var patch := Art.oval(ball,direction*.125,Vector3(.096,.029,.092),"343a39")
		patch.rotate(Vector3.UP.cross(direction).normalized() if absf(direction.y) < .5 else Vector3.RIGHT,
			PI*.5 if absf(direction.y) < .5 else 0.0)
	return ball

static func racket(parent: Node3D) -> Node3D:
	var prop := Node3D.new()
	parent.add_child(prop)
	Art.box(prop,Vector3(0,.045,0),Vector3(.064,.22,.068),"72786b")
	Art.box(prop,Vector3(0,.19,0),Vector3(.035,.17,.036),"e9afb1")
	var head := Vector3(0,.38,0)
	for i in 16:
		var a := i*TAU/16.0
		var b := (i+1)*TAU/16.0
		var from := head+Vector3(cos(a)*.12,sin(a)*.14,0)
		var to := head+Vector3(cos(b)*.12,sin(b)*.14,0)
		Art.box(prop,from.lerp(to,.5),Vector3(.026,from.distance_to(to)+.013,.028),"ba6569").rotation.z = (to-from).angle_to(Vector3.UP)*signf(from.x-to.x)
	for offset: float in [-.072,-.036,0,.036,.072]:
		Art.box(prop,head+Vector3(offset,0,0),Vector3(.009,.224,.012),"f5e8ce")
		Art.box(prop,head+Vector3(0,offset,0),Vector3(.20,.009,.012),"f5e8ce")
	return prop

static func tongue(member: Node3D) -> Node3D:
	var model := Node3D.new()
	member.head_space.add_child(model)
	model.position = member.head_point(0,1.023)
	Art.oval(model,Vector3(0,0,.012),Vector3(.154,.081,.037),"553037")
	Art.oval(model,Vector3(0,-.023,.082),Vector3(.124,.051,.177),"ef8096").rotation.x = .29
	return model

static func jersey(parent: Node3D, from: Vector3, color: String) -> Node3D:
	var shirt := Node3D.new()
	parent.add_child(shirt)
	shirt.position = from
	Art.box(shirt,Vector3(0,.17,0),Vector3(.42,.35,.048),color)
	for side: float in [-1.0,1.0]:
		Art.box(shirt,Vector3(side*.225,.275,0),Vector3(.17,.15,.052),color).rotation.z = side*.38
	Art.box(shirt,Vector3(0,.19,.031),Vector3(.083,.15,.013),CHALK)
	return shirt
