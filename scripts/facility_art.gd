extends RefCounted

const EXERCISE_MAT_HEIGHT := .09
const ESPRESSO_TRAY := Vector3(-.07,.844,.15)
const BOBA_WORK := Vector3(-.16,.92,-.19)
const PICNIC_BENCH_OFFSET := .80
const PILE_ORANGES := [Vector3(-.080,0,-.080),Vector3(.080,0,-.080),
	Vector3(-.080,0,.080),Vector3(.080,0,.080),Vector3(0,.107,0)]

const Bins = preload("res://scripts/bin_art.gd")
const ArcadePlush = preload("res://scripts/arcade_plush.gd")
const CinemaShorts = preload("res://scripts/cinema_shorts.gd")
const CHALK_DIAGRAMS := [
	[
		[Vector2(-.29,-.17),Vector2(-.22,.15),Vector2(-.07,-.17),Vector2(-.29,-.17)],
		[Vector2(.06,-.16),Vector2(.06,.13),Vector2(.29,.13),Vector2(.29,-.16),Vector2(.06,-.16)],
	],
	[
		[Vector2(-.22,-.17),Vector2(-.22,.17),Vector2(.29,.17),Vector2(.29,-.17),Vector2(-.22,-.17)],
		[Vector2(-.19,-.12),Vector2(-.08,-.09),Vector2(.03,.033),Vector2(.15,.019),Vector2(.24,.12)],
	],
	[
		[Vector2(-.09,-.18),Vector2(-.09,.13)],
		[Vector2(-.09,-.08),Vector2(-.23,-.01),Vector2(-.26,.07),Vector2(-.16,.045),Vector2(-.09,-.05),
			Vector2(.05,.07),Vector2(.20,.08),Vector2(.14,-.02),Vector2(-.09,-.08)],
		[Vector2(-.09,.11),Vector2(-.15,.19),Vector2(-.03,.19),Vector2(.04,.13),Vector2(-.09,.11)],
	],
]

static func draw_blackboard(desk: Node3D) -> void:
	var board := Node3D.new()
	board.name = "Blackboard"
	board.position = Vector3(0,1.34,-.33)
	desk.add_child(board)
	for x in [-.30,.30]:
		Art.box(board,Vector3(x,-.63,0),Vector3(.064,1.37,.082),"805c46")
	Art.box(board,Vector3.ZERO,Vector3(.78,.55,.085),"805c46")
	Art.box(board,Vector3(0,0,.049),Vector3(.715,.48,.024),"29473e")
	Art.box(board,Vector3(0,-.25,.073),Vector3(.75,.044,.12),"bf966b")
	Art.box(board,Vector3(.21,-.219,.107),Vector3(.08,.018,.022),"ffedd5")
	for i in CHALK_DIAGRAMS.size():
		var diagram := Node3D.new()
		diagram.name = "Diagram%d" % i
		diagram.visible = i == 0
		board.add_child(diagram)
		for path: Array in CHALK_DIAGRAMS[i]:
			for j in range(1,path.size()):
				var from: Vector2 = path[j-1]
				var to: Vector2 = path[j]
				var middle := (from+to)*.5
				var stroke := Art.box(diagram,Vector3(middle.x,middle.y,.066),Vector3(from.distance_to(to)+.012,.019,.007),["fff0c6","bce5ec","c7e3a0"][i])
				stroke.rotation.z = (to-from).angle()

static func school_book(parent: Node3D) -> Node3D:
	var book := Node3D.new()
	book.name = "SchoolBook"
	parent.add_child(book)
	Art.box(book,Vector3.ZERO,Vector3(.228,.020,.162),"b66972")
	Art.box(book,Vector3(0,.013,0),Vector3(.215,.013,.151),"ffeed2")
	Art.box(book,Vector3(0,.020,0),Vector3(.010,.007,.151),"b8a481")
	for side in [-1,1]:
		for row in 4:
			Art.box(book,Vector3(side*.054,.021,-.044+row*.027),Vector3(.076,.002,.004),"ae9c86")
	var notes := hinge(book,Vector3.ZERO,"Notes")
	for row in 3:
		for col in 5:
			var mark := Art.box(notes,Vector3(.023+col*.012,.024,-.048+row*.028),Vector3(.011,.002,.005),"555768")
			mark.rotation.y = .24 if col%2 else -.19
			mark.hide()
	var pencil := Node3D.new()
	pencil.name = "Pencil"
	pencil.position = Vector3(.102,0,.065)
	pencil.rotation.z = PI/2
	book.add_child(pencil)
	Art.box(pencil,Vector3.UP*.083,Vector3(.020,.153,.020),"e5a450")
	Art.box(pencil,Vector3.UP*.006,Vector3(.009,.018,.009),"655d56")
	Art.box(pencil,Vector3.UP*.165,Vector3(.021,.022,.021),"d48e92")
	return book

static func newspaper(parent: Node3D) -> Node3D:
	var paper := Node3D.new()
	paper.name = "Newspaper"
	paper.position = Vector3(0,.67,.48)
	paper.rotation.x = .40
	parent.add_child(paper)
	for side: float in [-1.0,1.0]:
		var page := Node3D.new()
		page.position.x = side*.14
		page.rotation.y = side*.12
		paper.add_child(page)
		Art.box(page,Vector3.ZERO,Vector3(.28,.36,.009),"f5eed9")
		for face: float in [-1.0,1.0]:
			var z := face*.006
			Art.box(page,Vector3(0,.125,z),Vector3(.22,.044,.003),"6d6157")
			for column: float in [-1.0,1.0]:
				for row in 5:
					Art.box(page,Vector3(column*.061,.071-row*.046,z),Vector3(.09-row%3*.012,.012,.003),"9c9180")
	return paper

static func coffee_cup(parent: Node3D, at: Vector3, hot := true) -> Node3D:
	var cup := Node3D.new()
	cup.name = "CoffeeCup"
	cup.position = at
	parent.add_child(cup)
	Art.disc(cup,Vector3.ZERO,Vector3(.159,.068,.159),"86c2b3")
	Art.disc(cup,Vector3.UP*.064,Vector3(.174,.008,.174),"d6eddd")
	Art.disc(cup,Vector3.UP*.071,Vector3(.137,.002,.137),"71472e")
	var ring := TorusMesh.new()
	ring.inner_radius = .021
	ring.outer_radius = .040
	ring.rings = 16
	ring.ring_segments = 8
	Art.piece(cup,ring,Vector3(.095,0,0),Vector3.ONE,"86c2b3").rotation.x = PI/2
	var steam := coffee_steam(cup,Vector3.UP*.074)
	steam.name = "CupSteam"
	steam.emitting = hot
	return cup

static func coffee_steam(parent: Node3D, at: Vector3, machine := false) -> CPUParticles3D:
	var size := .086 if machine else .057
	var steam := puff_particles(at,Vector2(size,size*.85),.95 if machine else 1.15,12 if machine else 8)
	steam.emission_sphere_radius = .024 if machine else .014
	steam.direction = Vector3.UP
	steam.spread = 18.0
	steam.initial_velocity_min = .22 if machine else .12
	steam.initial_velocity_max = .37 if machine else .22
	steam.gravity = Vector3(.055,.075,0)
	steam.color_ramp.offsets = PackedFloat32Array([0.0,.18,.55,1.0])
	steam.color_ramp.colors = PackedColorArray([Color("fffdf500"),Color("fffdf5ba"),Color("fffdf568"),Color("fffdf500")])
	steam.scale_amount_curve.max_value = 2.0
	steam.scale_amount_curve.add_point(Vector2(0,.55))
	steam.scale_amount_curve.add_point(Vector2(1,2.0))
	parent.add_child(steam)
	return steam

static func espresso_machine(parent: Node3D) -> void:
	Art.box(parent,Vector3(0,.34,0),Vector3(.68,.68,.55),"98664f")
	for x in [-.23,0,.23]:
		Art.box(parent,Vector3(x,.35,.281),Vector3(.19,.54,.022),"af7a5c")
	Art.box(parent,Vector3(0,.70,0),Vector3(.74,.068,.62),"ebcda6")
	Art.box(parent,Vector3(0,.781,0),Vector3(.66,.098,.56),"455755")
	Art.box(parent,Vector3(0,.992,-.214),Vector3(.63,.415,.092),"527b72")
	Art.box(parent,Vector3(0,1.192,-.015),Vector3(.66,.195,.49),"79a797")
	Art.box(parent,Vector3(0,1.274,-.015),Vector3(.59,.057,.43),"cdded4")
	for z in [.086,.141,.196,.251]:
		Art.box(parent,Vector3(-.06,.834,z),Vector3(.34,.014,.017),"a0b3af")
	Art.disc(parent,Vector3(-.07,1.065,.15),Vector3(.154,.079,.151),"c5d1ca")
	Art.box(parent,Vector3(-.07,1.059,.242),Vector3(.055,.047,.16),"384645")
	var gauge := Art.disc(parent,Vector3(-.145,1.192,.241),Vector3(.103,.027,.103),"f7ead0")
	gauge.rotation.x = PI/2
	Art.box(parent,Vector3(-.151,1.197,.258),Vector3(.009,.045,.006),"536461").rotation.z = -.65
	for x in [.011,.104,.197]:
		Art.oval(parent,Vector3(x,1.192,.242),Vector3(.044,.044,.039),"ecc778" if x == .197 else "dce7df")
	Art.box(parent,Vector3(.259,1.102,.244),Vector3(.038,.033,.094),"b8c8c2")
	Art.disc(parent,Vector3(.263,1.035,.278),Vector3(.032,.143,.032),"b8c8c2").rotation.z = .25
	var steam := coffee_steam(parent,Vector3(.281,.967,.278),true)
	steam.name = "MachineSteam"

static func cake_slice(parent: Node3D, at: Vector3) -> Node3D:
	var cake := Node3D.new()
	cake.name = "CakeSlice"
	cake.position = at
	parent.add_child(cake)
	var slice := PrismMesh.new()
	for layer in 4:
		var color := "d49364" if layer%2 == 0 else "f3c4bc"
		var portion := Art.piece(cake,slice,Vector3(0,-.035+layer*.026,0),Vector3(.18,.19,.028),color)
		portion.rotation.x = -PI/2
	Art.oval(cake,Vector3(0,.073,.036),Vector3(.056,.046,.055),"b85a6a")
	return cake

static func boba_cup(parent: Node3D, at: Vector3, tea := "d6aa85") -> Node3D:
	var cup := hinge(parent,at,"BobaCup")
	var plastic := Art.material("d5edef45")
	plastic.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Art.disc(cup,Vector3.ZERO,Vector3(.17,.10,.17),"d5edef45")
	var lip := TorusMesh.new()
	lip.inner_radius = .077
	lip.outer_radius = .086
	lip.rings = 24
	lip.ring_segments = 6
	Art.piece(cup,lip,Vector3.UP*.097,Vector3.ONE,"f4e9da")
	var fill := hinge(cup,Vector3.DOWN*.096,"Tea")
	Art.disc(fill,Vector3.UP*.090,Vector3(.159,.090,.159),tea)
	Art.disc(fill,Vector3.UP*.177,Vector3(.159,.004,.159),"f1d8b9")
	for i in 8:
		var angle := i*TAU/8
		Art.oval(cup,Vector3(cos(angle)*.074,-.072+(i%2)*.019,sin(angle)*.074),Vector3.ONE*.032,"51373b")
	var seal := hinge(cup,Vector3.UP*.102,"Seal")
	Art.disc(seal,Vector3.ZERO,Vector3(.18,.007,.18),"ba8ab8")
	Art.disc(seal,Vector3.UP*.008,Vector3(.165,.003,.165),"fff1df")
	var straw := Art.disc(seal,Vector3(.025,.057,0),Vector3(.026,.052,.026),"9e73aa")
	straw.name = "Straw"
	straw.rotation.z = -.18
	return cup

static func boba_pitcher(parent: Node3D) -> Node3D:
	var pitcher := hinge(parent,Vector3.ZERO,"BobaPitcher")
	Art.disc(pitcher,Vector3.ZERO,Vector3(.175,.093,.175),"83b7b0")
	Art.disc(pitcher,Vector3.UP*.081,Vector3(.182,.012,.182),"d4e7d9")
	Art.disc(pitcher,Vector3.UP*.094,Vector3(.153,.003,.153),"d6aa85")
	var handle := TorusMesh.new()
	handle.inner_radius = .032
	handle.outer_radius = .047
	handle.rings = 16
	handle.ring_segments = 8
	Art.piece(pitcher,handle,Vector3(-.087,.008,0),Vector3(1,1,1.40),"598b86").rotation.x = PI/2
	var spout := hinge(pitcher,Vector3(.115,.085,0),"Spout")
	Art.box(spout,Vector3(-.019,0,0),Vector3(.053,.020,.053),"d4e7d9").rotation.z = .18
	return pitcher

static func sushi_plate(parent: Node3D, at: Vector3, topping: String) -> Node3D:
	var plate := Node3D.new()
	plate.position = at
	parent.add_child(plate)
	Art.disc(plate,Vector3.ZERO,Vector3(.23,.035,.23),"f7e8c9")
	var serving := hinge(plate,Vector3.UP*.03,"Serving")
	Art.box(serving,Vector3.ZERO,Vector3(.12,.035,.082),"fff7e6")
	Art.box(serving,Vector3.UP*.025,Vector3(.13,.022,.087),topping)
	return plate

static func draw_sushi_robot(dock: Node3D) -> void:
	Art.box(dock,Vector3(0,.012,0),Vector3(.61,.025,.55),"617b79")
	Art.box(dock,Vector3(0,.026,.24),Vector3(.31,.008,.033),"b9dfcb")
	var robot := Node3D.new()
	robot.name = "SushiRobot"
	dock.add_child(robot)
	for x in [-.20,.20]:
		for z in [-.15,.15]:
			Art.disc(robot,Vector3(x,.10,z),Vector3(.14,.055,.14),"44545b").rotation.z = PI/2
		Art.box(robot,Vector3(x,.34,-.04),Vector3(.055,.38,.25),"96bdb2")
	Art.box(robot,Vector3(0,.18,0),Vector3(.48,.17,.45),"ebead8")
	Art.box(robot,Vector3(0,.47,.035),Vector3(.51,.065,.43),"96bdb2")
	Art.oval(robot,Vector3(0,.66,-.12),Vector3(.42,.29,.29),"ebead8")
	Art.box(robot,Vector3(0,.66,.018),Vector3(.27,.12,.038),"44545b")
	for x in [-.075,.075]:
		Art.oval(robot,Vector3(x,.67,.039),Vector3(.040,.052,.018),"b5eddd")
	var order := sushi_plate(robot,Vector3(0,.523,.104),"eb987d")
	order.name = "Order"

static func deliver_sushi(robot: Node3D, aisle: Array[Vector3], seat: Vector3, plate: Node3D) -> void:
	var delivery := robot.create_tween()
	robot.set_meta("delivery",delivery)
	robot.set_meta("guest_plate",weakref(plate))
	plate.hide()
	plate.set_meta("delivery_robot",weakref(robot))
	var order := robot.get_node("Order") as Node3D
	order.show()
	var route := aisle.duplicate()
	route.reverse()
	route.pop_front()
	route.append(robot.global_position)
	var previous: Vector3 = robot.global_position
	for point: Vector3 in aisle + route:
		var direction := point-previous
		if direction.length_squared() < .0001:
			continue
		delivery.tween_property(robot,"global_rotation:y",atan2(direction.x,direction.z),0.0)
		delivery.tween_property(robot,"global_position",point,direction.length()/SUSHI_ROBOT_SPEED)
		if point == aisle.back():
			var facing := seat-point
			delivery.tween_property(robot,"global_rotation:y",atan2(facing.x,facing.z),.15)
			delivery.tween_callback(func():
				if is_instance_valid(plate):
					plate.set_meta("delivery_start",order.global_position)
					plate.global_position = order.global_position
					plate.show()
				order.hide())
			delivery.tween_interval(.65)
		previous = point
	delivery.finished.connect(reset_sushi_robot.bind(robot))

static func reset_sushi_robot(robot: Node3D) -> void:
	if not robot.has_meta("delivery"):
		return
	var delivery: Tween = robot.get_meta("delivery")
	if delivery.is_running():
		delivery.kill()
	var plate := robot.get_meta("guest_plate").get_ref() as Node3D
	if plate != null:
		plate.show()
	robot.remove_meta("delivery")
	robot.remove_meta("guest_plate")
	robot.position = Vector3.ZERO
	robot.rotation.y = 0.0
	robot.get_node("Order").show()

static func draw_scarecrow(parent: Node3D) -> void:
	Art.box(parent,Vector3(0,.46,0),Vector3(.065,.92,.065),"81563a")
	Art.box(parent,Vector3(0,.74,0),Vector3(.73,.06,.06),"c9a36c")
	Art.box(parent,Vector3(0,.67,0),Vector3(.27,.32,.16),"c45a50")
	for side in [-1,1]:
		Art.box(parent,Vector3(side*.225,.74,0),Vector3(.19,.115,.13),"c45a50")
		Art.box(parent,Vector3(side*.346,.74,0),Vector3(.09,.075,.08),"e9be75")
		Art.oval(parent,Vector3(side*.043,.972,.105),Vector3(.025,.031,.015),"4f3929")
	Art.oval(parent,Vector3(0,.965,0),Vector3(.22,.24,.21),"e9c788")
	Art.box(parent,Vector3(0,.916,.101),Vector3(.073,.016,.012),"81563a")
	Art.oval(parent,Vector3(0,1.066,0),Vector3(.37,.058,.33),"d8ad58")
	Art.oval(parent,Vector3(0,1.103,0),Vector3(.215,.131,.21),"e4bd70")
	Art.box(parent,Vector3(.021,.811,.082),Vector3(.14,.046,.036),"709286")

static func draw_crop_bed(parent: Node3D, connections := []) -> void:
	if connections.has(true):
		Landscape.joined_planter(parent,connections,.28,"a16f4d","d5a377",.8,Vector3(.4,0,.4))
	else:
		Art.box(parent,Vector3(.4,.14,.4),Vector3(1.5,.28,1.5),"a16f4d")
		Art.box(parent,Vector3(.4,.28,.4),Vector3(1.36,.04,1.36),"604536")
		for side in [-1,1]:
			Art.box(parent,Vector3(.4+side*.72,.28,.4),Vector3(.08,.09,1.51),"d5a377")
			Art.box(parent,Vector3(.4,.28,.4+side*.72),Vector3(1.37,.09,.08),"d5a377")
	var plants := Node3D.new()
	plants.name = "Vegetables"
	plants.position.y = .30
	parent.add_child(plants)
	for crop in Facilities.CROPS.size():
		var x := (crop%3)*.43-.03
		var z := .13 if crop < 3 else .81
		for offset in [-.14,.14]:
			draw_vegetable(plants,Vector3(x,0,z+offset),crop,1.0)

static func draw_vegetable(parent: Node3D, at: Vector3, crop: int, size: float) -> void:
	var colors := ["e68e40","cf544e","92bd59","4b854b","eba941","aa4e67"]
	var shapes := [Vector3(.11,.20,.11),Vector3(.18,.14,.17),Vector3(.24,.16,.22),
		Vector3(.20,.20,.18),Vector3(.27,.19,.24),Vector3(.15,.13,.15)]
	var shape: Vector3 = shapes[crop]*size
	Art.oval(parent,at+Vector3.UP*shape.y*.52,shape,colors[crop])
	for side in [-1,1]:
		var leaf := Art.oval(parent,at+Vector3(side*.04,shapes[crop].y,.0)*size,
			Vector3(.045,.12,.055)*size,"659548")
		leaf.rotation.z = side*-.55

static func orange_pile(mount: Node3D) -> Node3D:
	var pile := Node3D.new()
	pile.name = "OrangePile"
	mount.add_child(pile)
	for at: Vector3 in PILE_ORANGES:
		var fruit := grocery_item(pile,Facilities.ORANGES)
		fruit.position = at
		fruit.scale = Vector3.ONE * 1.35
	return pile

static func produce_crate(parent: Node3D) -> Node3D:
	var crate := Node3D.new()
	parent.add_child(crate)
	crate.position = Vector3(0,.53,.48)
	Art.box(crate,Vector3.ZERO,Vector3(.36,.14,.26),"bc895d")
	for z in [-.125,.125]:
		Art.box(crate,Vector3(0,.045,z),Vector3(.37,.035,.022),"e2b483")
	for crop in Facilities.CROPS.size():
		draw_vegetable(crate,Vector3((crop%3-1)*.109,.067,.057 if crop < 3 else -.057),crop,.56)
	return crate

static func bread_loaf(parent: Node3D, at: Vector3, size := 1.0) -> Node3D:
	var loaf := Node3D.new()
	loaf.name = "FreshLoaf"
	parent.add_child(loaf)
	loaf.position = at
	loaf.scale = Vector3.ONE*size
	Art.oval(loaf,Vector3.ZERO,Vector3(.27,.14,.17),"d3914b")
	for offset: float in [-.065,0,.065]:
		Art.box(loaf,Vector3(offset,.066,0),Vector3(.022,.009,.084),"fbd199").rotation.y = -.37
	return loaf

static func grocery_item(parent: Node3D, product: String) -> Node3D:
	var item := Node3D.new()
	item.name = product
	parent.add_child(item)
	if product in Facilities.CROPS:
		draw_vegetable(item,Vector3.ZERO,Facilities.CROPS.find(product),.54)
		return item
	match product:
		"Apples":
			Art.oval(item,Vector3(0,.061,0),Vector3(.122,.122,.113),"cf5752")
			Art.box(item,Vector3(0,.127,0),Vector3(.015,.033,.014),"744e36")
			Art.oval(item,Vector3(.024,.138,0),Vector3(.04,.012,.024),"83a552")
		Facilities.ORANGES:
			Art.oval(item,Vector3(0,.058,0),Vector3(.119,.112,.119),"ed994c")
			Art.oval(item,Vector3(.016,.113,0),Vector3(.04,.014,.025),"83a552")
		"Bread":
			bread_loaf(item,Vector3(0,.04,0),.55)
		"Milk":
			Art.box(item,Vector3(0,.084,0),Vector3(.105,.168,.101),"e8eff1")
			Art.box(item,Vector3(0,.173,0),Vector3(.094,.025,.063),"6eaac8")
			Art.box(item,Vector3(0,.082,.053),Vector3(.087,.063,.008),"83b2ce")
		"Yogurt":
			Art.disc(item,Vector3(0,.043,0),Vector3(.097,.086,.097),"e8c5dc")
			Art.disc(item,Vector3(0,.093,0),Vector3(.112,.019,.112),"a677b6")
		"Cheese":
			Art.box(item,Vector3(0,.043,0),Vector3(.127,.083,.10),"f4cf70")
			Art.box(item,Vector3(0,.086,0),Vector3(.075,.008,.10),"e78e53")
		"Chicken","Sausages":
			Art.box(item,Vector3(0,.018,0),Vector3(.133,.035,.115),"f8e9de")
			for x: float in [-.033,.033]:
				Art.oval(item,Vector3(x,.047,0),Vector3(.051,.044,.086),"d89191" if product == "Chicken" else "ae5269")
		"Rice","Oats":
			Art.box(item,Vector3(0,.069,0),Vector3(.105,.138,.088),"8fad83" if product == "Rice" else "e3b358")
			Art.box(item,Vector3(0,.083,.046),Vector3(.080,.043,.008),"f8e6b8")
	return item

static func draw_grocery_display(parent: Node3D, display: String) -> void:
	var glass := Art.material("b9e3eb").duplicate() as StandardMaterial3D
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = .23
	match display:
		Facilities.PRODUCE_DISPLAY:
			Art.box(parent,Vector3(0,.30,0),Vector3(.69,.60,.56),"8a9d6c")
			Art.box(parent,Vector3(0,.44,.29),Vector3(.58,.15,.025),"c7d49a")
			Art.box(parent,Vector3(0,.60,0),Vector3(.74,.08,.62),"d5a26d")
			for x: float in [-.24,0,.24]:
				Art.box(parent,Vector3(x-.115,.665,0),Vector3(.026,.095,.58),"ad784f")
				for row in 3:
					var at := Vector3(x,.648,-.175+.174*row)
					if x < 0.0:
						Art.oval(parent,at+Vector3.UP*.06,Vector3(.124,.12,.115),"cf5752" if row != 1 else "abbe5d")
						Art.box(parent,at+Vector3.UP*.12,Vector3(.016,.035,.014),"744e36")
					else:
						draw_vegetable(parent,at,[0,2,3,4,5][(row+int(x > 0.0)*2)%5],.66)
			Art.box(parent,Vector3(.355,.665,0),Vector3(.026,.095,.58),"ad784f")
			for z: float in [-.286,.286]:
				Art.box(parent,Vector3(0,.665,z),Vector3(.73,.095,.027),"ad784f")
		Facilities.BAKERY_COUNTER,Facilities.BUTCHER_COUNTER:
			var bakery := display == Facilities.BAKERY_COUNTER
			Art.box(parent,Vector3(0,.30,0),Vector3(.68,.60,.55),"bd8363" if bakery else "985669")
			Art.box(parent,Vector3(0,.39,.285),Vector3(.57,.16,.023),"f0ca94" if bakery else "eab8b4")
			Art.box(parent,Vector3(0,.60,0),Vector3(.75,.07,.62),"f1dbb1" if bakery else "eee3de")
			if bakery:
				for x: float in [-.235,.235]:
					bread_loaf(parent,Vector3(x,.708,.04),.68)
				Art.box(parent,Vector3(0,.65,.235),Vector3(.70,.03,.055),"d6ac81")
			else:
				for x: float in [-.345,.345]:
					Art.box(parent,Vector3(x,.77,.23),Vector3(.036,.31,.039),"7f5367")
				Art.box(parent,Vector3(0,.93,.02),Vector3(.74,.037,.53),"cba2aa")
				var pane := Art.box(parent,Vector3(0,.78,.253),Vector3(.67,.28,.021),"b9e3eb")
				pane.material_override = glass
				for x: float in [-.225,0,.225]:
					Art.box(parent,Vector3(x,.647,.02),Vector3(.205,.024,.34),"f8e9de")
					for z: float in [-.086,.098]:
						Art.oval(parent,Vector3(x,.689,z),Vector3(.153,.063,.132),"cf7783")
						Art.oval(parent,Vector3(x+.027,.722,z),Vector3(.044,.013,.038),"f4c2ac")
		Facilities.GLASS_FRIDGE:
			Art.box(parent,Vector3(0,.69,-.261),Vector3(.71,1.38,.073),"597281")
			for x: float in [-.342,.342]:
				Art.box(parent,Vector3(x,.69,0),Vector3(.073,1.38,.59),"819aa6")
			Art.box(parent,Vector3(0,1.32,0),Vector3(.75,.13,.61),"526c7a")
			Art.box(parent,Vector3(0,1.32,.313),Vector3(.61,.055,.02),"a4ddeb")
			Art.box(parent,Vector3(0,.086,0),Vector3(.75,.17,.61),"617b87")
			for shelf in 3:
				var y := .22+shelf*.31
				Art.box(parent,Vector3(0,y,-.02),Vector3(.62,.035,.48),"c7e3e5")
				for x: float in [-.24,-.08,.08,.24]:
					var color: String = ["e8eff1","83b2ce","f4cf8e"][shelf]
					Art.box(parent,Vector3(x,y+.087,-.04),Vector3(.10,.14,.17),color)
					Art.box(parent,Vector3(x,y+.11,.048),Vector3(.075,.036,.013),"7191a0" if shelf == 0 else "fcf3d9")
			for side: float in [-1,1]:
				var pane := Art.box(parent,Vector3(side*.164,.736,.29),Vector3(.316,1.13,.022),"b9e3eb")
				pane.material_override = glass
				Art.box(parent,Vector3(side*.034,.74,.308),Vector3(.021,1.10,.025),"65808b")
				Art.box(parent,Vector3(side*.075,.66,.328),Vector3(.025,.22,.043),"e0edf0")
	var label := Label3D.new()
	label.text = {Facilities.PRODUCE_DISPLAY:"FRESH PRODUCE",Facilities.BAKERY_COUNTER:"BAKERY",
		Facilities.BUTCHER_COUNTER:"BUTCHER",Facilities.GLASS_FRIDGE:"CHILLED"}[display]
	label.position = Vector3(0,1.322,.328) if display == Facilities.GLASS_FRIDGE else Vector3(0,.42,.305)
	label.font_size = 32
	label.pixel_size = .0014
	label.outline_size = 0
	label.modulate = Color("423744")
	parent.add_child(label)

static func garden_bunny(parent: Node3D) -> Node3D:
	var bunny := Node3D.new()
	parent.add_child(bunny)
	var fur := "bca58e"
	Art.oval(bunny,Vector3(0,.16,0),Vector3(.24,.25,.37),fur)
	Art.oval(bunny,Vector3(0,.13,-.18),Vector3(.115,.12,.12),"f0e1cf")
	var head := Node3D.new()
	head.position = Vector3(0,.23,.115)
	bunny.add_child(head)
	Art.oval(head,Vector3(0,.03,.04),Vector3(.24,.21,.22),fur)
	Art.oval(head,Vector3(0,-.022,.152),Vector3(.061,.044,.048),"ac7279")
	var bite := Art.oval(head,Vector3(.039,-.062,.161),Vector3(.09,.033,.052),"86aa58")
	bite.rotation.z = -.43
	for side in [-1,1]:
		Art.oval(bunny,Vector3(side*.092,.052,-.06),Vector3(.12,.095,.17),fur)
		Art.oval(head,Vector3(side*.092,.055,.103),Vector3(.039,.048,.039),"3c302c")
		var ear := Art.oval(head,Vector3(side*.069,.191,.016),Vector3(.071,.237,.063),fur)
		ear.rotation.z = -.23*side
		var lining := Art.oval(head,Vector3(side*.074,.196,.043),Vector3(.042,.168,.021),"d79694")
		lining.rotation.z = ear.rotation.z
	var nibble := head.create_tween().set_loops()
	nibble.tween_property(head,"rotation:x",.29,.16)
	nibble.tween_property(head,"rotation:x",.04,.20)
	return bunny

const Art = preload("res://scripts/toy_art.gd")
const Landscape = preload("res://scripts/landscape_art.gd")
const SkincareVisit = preload("res://scripts/skincare_visit.gd")
const Clinic = preload("res://scripts/clinic_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Playground = preload("res://scripts/playground_art.gd")
const RANGE_BURNERS := [-.16,.16]
const SUSHI_ROBOT_SPEED := 1.65
const FOUNTAIN_BUTTON := Vector3(.20,.65,.278)
const FOUNTAIN_SPOUT := Vector3(.24,.81,-.12)
const FOUNTAIN_LANDING := Vector3(.08,.725,.235)

static func barbecue(parent: Node3D, wide: bool) -> void:
	var grill := Node3D.new()
	grill.name = "Grill"
	grill.position.x = .4 if wide else 0.0
	grill.scale.x = 1.0 if wide else .5
	parent.add_child(grill)
	var steel := Art.material("b5c3c9").duplicate() as StandardMaterial3D
	steel.metallic = .62
	steel.roughness = .36
	Art.box(grill,Vector3(0,.57,0),Vector3(1.48,.26,.66),"b5c3c9").material_override = steel
	Art.box(grill,Vector3(0,.105,0),Vector3(1.31,.05,.57),"819096")
	for x in [-.64,.64]:
		for z in [-.24,.24]:
			Art.box(grill,Vector3(x,.26,z),Vector3(.075,.48,.078),"b5c3c9").material_override = steel
			Art.box(grill,Vector3(x,.032,z),Vector3(.095,.062,.10),"41494e")
		Art.box(grill,Vector3(x,.713,0),Vector3(.17,.026,.65),"cdd9dc")
	Art.box(grill,Vector3(0,.70,0),Vector3(1.12,.026,.56),"333c40")
	Art.box(grill,Vector3(0,.722,-.289),Vector3(1.48,.055,.071),"cdd9dc")
	Art.box(grill,Vector3(0,.722,.289),Vector3(1.48,.055,.071),"cdd9dc")
	Art.box(grill,Vector3(0,.754,-.300),Vector3(1.48,.12,.054),"b5c3c9").material_override = steel
	Art.box(grill,Vector3(0,.602,.338),Vector3(1.34,.12,.018),"8d9da5")
	for x in [-.39,-.13,.13,.39]:
		Art.disc(grill,Vector3(x,.60,.361),Vector3(.072,.042,.072),"364248").rotation.x = PI/2
		Art.box(grill,Vector3(x,.617,.386),Vector3(.012,.026,.009),"e5e9e9")
	Art.box(grill,Vector3(0,.615,.356),Vector3(.076,.024,.014),"a94f3b")
	for row in 16:
		var x := (row-7.5)*.069
		Art.box(grill,Vector3(x,.723,0),Vector3(.019,.019,.55),"879397")
	Art.box(grill,Vector3(0,.733,0),Vector3(.037,.020,.55),"a8b4b8")

static func barbecue_food(grill: Node3D, station_x: float) -> Node3D:
	var batch := Node3D.new()
	batch.name = "BarbecueFood"
	var model: Node3D = grill.get_node("Grill")
	var cooktop_x := model.position.x
	batch.position = Vector3(lerpf(station_x,cooktop_x,.30),.736,0)
	grill.add_child(batch,true)
	for at_on_grill: Vector2 in [Vector2(-.18,-.13), Vector2(-.20,.034), Vector2(-.075,.14)]:
		var mushroom := Node3D.new()
		mushroom.name = "Mushroom"
		mushroom.position = Vector3(at_on_grill.x,0,at_on_grill.y)
		mushroom.rotation.z = -.28
		batch.add_child(mushroom,true)
		Art.disc(mushroom,Vector3(0,.023,0),Vector3(.051,.056,.054),"eee0c3")
		Art.disc(mushroom,Vector3(0,.049,0),Vector3(.120,.016,.110),"6e4b3c")
		Art.oval(mushroom,Vector3(0,.058,0),Vector3(.128,.060,.116),"bb9069")
	for row in 3:
		var sausage := Node3D.new()
		sausage.name = "Sausage"
		sausage.position = Vector3(.14,.034,(row-1)*.135)
		sausage.rotation.y = -.19+.16*row
		batch.add_child(sausage,true)
		Art.oval(sausage,Vector3.ZERO,Vector3(.229,.071,.083),"a75434")
		for mark in [-.061,0,.061]:
			var height := .033 if mark == 0 else .028
			Art.box(sausage,Vector3(mark,height,0),Vector3(.012,.006,.039),"663624").rotation.y = -.34
	var steam := coffee_steam(batch,Vector3(.025,.09,-.075),true)
	steam.emitting = true
	return batch

static func draw(parent: Node3D, item: String, long_fixture := true, clear_table := false) -> void:
	match item:
		var equipment when equipment in Facilities.PLAY_EQUIPMENT:
			Playground.draw(parent,equipment)
		var station when station in Facilities.SKINCARE_STATIONS:
			SkincareVisit.draw_station(parent,station)
		Facilities.DRINKING_FOUNTAIN:
			Art.disc(parent,Vector3(0,.045,0),Vector3(.60,.038,.49),"537a7a")
			Art.disc(parent,Vector3(0,.355,-.025),Vector3(.46,.325,.38),"77b6aa")
			Art.disc(parent,Vector3(0,.19,-.025),Vector3(.47,.045,.39),"609a91")
			Art.disc(parent,Vector3(0,.674,0),Vector3(.70,.048,.61),"a9c8bc")
			Art.disc(parent,Vector3(0,.722,0),Vector3(.64,.004,.55),"88cfd7")
			var rim := TorusMesh.new()
			rim.inner_radius = .315
			rim.outer_radius = .373
			rim.rings = 24
			rim.ring_segments = 8
			Art.piece(parent,rim,Vector3(0,.729,0),Vector3(1,.60,.85),"d5d9ce")
			Art.disc(parent,FOUNTAIN_LANDING+Vector3.UP*.004,Vector3(.070,.003,.070),"49696d")
			Art.box(parent,FOUNTAIN_SPOUT-Vector3(0,.035,.035),Vector3(.090,.14,.11),"d5d9ce")
			Art.oval(parent,FOUNTAIN_SPOUT,Vector3(.097,.067,.083),"d5d9ce")
			Art.oval(parent,FOUNTAIN_BUTTON,Vector3(.09,.076,.042),"e6b870").name = "WaterButton"
		"Clothes rack":
			for x in [-.29,.29]:
				Art.box(parent,Vector3(x,.43,0),Vector3(.055,.86,.055),"b27e66")
			Art.box(parent,Vector3(0,.85,0),Vector3(.64,.055,.055),"b27e66")
			for i in 3:
				var x := -.18 + i*.18
				var color: String = ["dd889a","83b8aa","e9bb69"][i]
				Art.box(parent,Vector3(x,.58,0),Vector3(.09,.34,.25),color)
		Facilities.FITTING_BOOTH, Facilities.CHANGING_BOOTH:
			Art.box(parent,Vector3(0,.70,-.34),Vector3(.78,1.40,.07),"a777a2")
			for side: float in [-1.0,1.0]:
				Art.box(parent,Vector3(side*.35,.70,0),Vector3(.07,1.40,.72),"c899bc")
				Art.box(parent,Vector3(side*.35,1.40,0),Vector3(.091,.04,.75),"f2ce98")
			var hinge := Node3D.new()
			hinge.name = "FittingDoor"
			parent.add_child(hinge)
			hinge.position = Vector3(-.315,0,.34)
			Art.box(hinge,Vector3(.315,.63,0),Vector3(.63,1.01,.064),"a75d90")
			Art.box(hinge,Vector3(.315,.63,.038),Vector3(.49,.81,.018),"d48eb8")
			Art.box(hinge,Vector3(.315,1.14,0),Vector3(.65,.045,.081),"f2ce98")
			Art.oval(hinge,Vector3(.55,.68,.067),Vector3(.058,.058,.058),"f2ce98")
		"Fitting mirror":
			Art.box(parent,Vector3(0,.06,0),Vector3(.55,.12,.40),"bf8c71")
			Art.box(parent,Vector3(0,.59,-.09),Vector3(.51,1.06,.10),"d996a7")
			Art.box(parent,Vector3(0,.59,-.027),Vector3(.42,.96,.04),"a8cbd7")
		Facilities.ESPRESSO_MACHINE:
			espresso_machine(parent)
		Facilities.SERVICE_COUNTER:
			Art.box(parent,Vector3(0,.33,0),Vector3(.69,.66,.53),"9d6257")
			for x in [-.25,-.125,0,.125,.25]:
				Art.box(parent,Vector3(x,.35,.27),Vector3(.10,.53,.028),"bd8370")
			Art.box(parent,Vector3(0,.68,0),Vector3(.76,.085,.63),"f1dcc0")
			Art.box(parent,Vector3(.17,.76,-.09),Vector3(.22,.08,.18),"566468")
			Art.box(parent,Vector3(.17,.82,-.12),Vector3(.19,.09,.06),"7e9792")
			for y in [.737,.76,.783]:
				Art.disc(parent,Vector3(-.18,y,.045),Vector3(.21,.022,.21),"fff0d5")
		Facilities.MAKEUP_COUNTER:
			Art.box(parent,Vector3(0,.33,0),Vector3(.69,.66,.55),"ad657f")
			for x in [-.27,-.18,-.09,0,.09,.18,.27]:
				Art.box(parent,Vector3(x,.35,.278),Vector3(.064,.51,.025),"d78fa6")
			Art.box(parent,Vector3(0,.105,.294),Vector3(.68,.03,.022),"e6b377")
			Art.box(parent,Vector3(0,.68,0),Vector3(.76,.075,.63),"fff0df")
			Art.box(parent,Vector3(.17,.76,-.08),Vector3(.20,.085,.16),"9e758f")
			Art.box(parent,Vector3(.17,.82,-.10),Vector3(.16,.07,.05),"d9b8c9")
			Art.box(parent,Vector3(-.17,.736,.045),Vector3(.29,.035,.20),"e7bd82")
			Art.disc(parent,Vector3(-.245,.775,.055),Vector3(.105,.045,.105),"cb7391")
			Art.disc(parent,Vector3(-.12,.783,.03),Vector3(.055,.065,.055),"e9bb7e")
			Art.disc(parent,Vector3(-.12,.828,.03),Vector3(.037,.035,.037),"b94b6b")
		Facilities.BUS_CART:
			for x in [-.27,.27]:
				for z in [-.17,.17]:
					Art.box(parent,Vector3(x,.34,z),Vector3(.039,.50,.039),"667c7b")
					Art.disc(parent,Vector3(x,.062,z),Vector3(.10,.048,.10),"4d545c").rotation.x = PI/2
			for y in [.17,.50]:
				Art.box(parent,Vector3(0,y,0),Vector3(.62,.06,.42),"8ba9a2")
			Art.box(parent,Vector3(.32,.59,0),Vector3(.065,.042,.39),"667c7b")
			for z in [-.17,.17]:
				Art.box(parent,Vector3(.29,.55,z),Vector3(.055,.10,.040),"667c7b")
			Art.box(parent,Vector3(0,.245,0),Vector3(.46,.11,.33),"b98672")
			for y in [.531,.555,.579]:
				Art.disc(parent,Vector3(-.15,y,0),Vector3(.21,.024,.21),"fff0d5")
			Art.box(parent,Vector3(.12,.57,.015),Vector3(.19,.09,.24),"e7bf91")
		Facilities.DRINKS:
			Art.box(parent,Vector3(0,.55,0),Vector3(.66,1.10,.56),"668b98")
			Art.box(parent,Vector3(0,.61,.3),Vector3(.53,.79,.06),"b1d7db")
			for y in [.32,.57,.82]:
				Art.box(parent,Vector3(0,y,.34),Vector3(.49,.025,.02),"608894")
				for i in 3:
					Art.box(parent,Vector3(-.15+i*.15,y+.075,.34),Vector3(.07,.13,.025),["d99071","8dbb82","e8c070"][i])
		"Ticket counter":
			Art.box(parent,Vector3(0,.34,0),Vector3(.70,.68,.58),"845779")
			Art.box(parent,Vector3(0,.7,0),Vector3(.75,.075,.64),"c38691")
			Art.box(parent,Vector3(.14,.81,-.06),Vector3(.22,.14,.18),"f0cf9e")
		var bin_style when bin_style in Facilities.BINS:
			Bins.draw(parent,bin_style)
		Facilities.CINEMA_SNACK_STAND:
			Art.box(parent,Vector3(0,.34,0),Vector3(.68,.68,.55),"b84e62")
			Art.box(parent,Vector3(0,.69,0),Vector3(.75,.07,.62),"ffe0a3")
			Art.box(parent,Vector3(0,.44,.28),Vector3(.57,.18,.018),"733e5c")
			var sign := Label3D.new()
			sign.text = "POP & SIP"
			sign.font_size = 40
			sign.pixel_size = .002
			sign.outline_size = 0
			sign.modulate = Color("ffe0a3")
			sign.position = Vector3(0,.44,.295)
			parent.add_child(sign)
			Art.box(parent,Vector3(-.18,1.04,-.095),Vector3(.30,.075,.31),"b84e62")
			for x: float in [-.315,-.045]:
				Art.box(parent,Vector3(x,.88,-.22),Vector3(.028,.32,.027),"b84e62")
			Art.box(parent,Vector3(-.18,.84,-.23),Vector3(.26,.25,.03),"f0ae70")
			cinema_popcorn(parent,Vector3(-.19,.72,.07))
			Art.box(parent,Vector3(.20,.88,-.15),Vector3(.23,.31,.23),"59667d")
			for x: float in [.14,.26]:
				Art.box(parent,Vector3(x,.99,-.028),Vector3(.08,.075,.02),"7ac4cb" if x < .2 else "eaad78")
				Art.box(parent,Vector3(x,.90,-.012),Vector3(.045,.037,.065),"353c55")
			cinema_drink(parent,Vector3(.19,.72,.135))
		Facilities.TRACK[0],Facilities.TRACK[1]:
			var corner := item == Facilities.TRACK[1]
			Art.box(parent,Vector3(0,.34,0),Vector3(.78,.68,.78),"be8c72")
			Art.box(parent,Vector3(0,.69,0),Vector3(.78,.08,.78),"e8c5a2")
			if corner:
				Art.box(parent,Vector3(.20,.738,.09),Vector3(.40,.023,.35),"6c7c82")
				Art.box(parent,Vector3(.09,.738,.27),Vector3(.35,.023,.26),"6c7c82")
			else:
				Art.box(parent,Vector3(0,.738,0),Vector3(.38,.023,.80),"6c7c82")
		Facilities.SUSHI_ROBOT:
			draw_sushi_robot(parent)
		"Range":
			Art.box(parent,Vector3(0,.33,0),Vector3(.68,.66,.59),"d0dcd9")
			Art.box(parent,Vector3(0,.29,.30),Vector3(.48,.29,.04),"617881")
			Art.box(parent,Vector3(0,.49,.32),Vector3(.44,.055,.07),"a4aeb3")
			for x: float in RANGE_BURNERS:
				Art.disc(parent,Vector3(x,.68,0),Vector3(.23,.04,.23),"526169")
		"Dining table":
			Art.disc(parent,Vector3(0,.29,0),Vector3(.14,.57,.14),"af8267")
			Art.disc(parent,Vector3(0,Facilities.TABLETOP_HEIGHTS[item]-.045,0),Vector3(.68,.09,.65),"ce8f83").name = "DiningSurface"
			if not clear_table:
				Art.disc(parent,Vector3(.07,.60,.02),Vector3(.22,.03,.22),"fff2d8")
				Art.disc(parent,Vector3(-.16,.63,-.13),Vector3(.09,.09,.09),"e9be78")
		"Café table":
			Art.disc(parent,Vector3(0,.260,0),Vector3(.105,.24,.105),"37544b")
			Art.disc(parent,Vector3(0,.041,0),Vector3(.38,.035,.38),"37544b")
			Art.disc(parent,Vector3(0,.53,0),Vector3(.32,.020,.32),"37544b")
			Art.disc(parent,Vector3(0,.561,0),Vector3(.72,.026,.72),"4e7564")
			Art.disc(parent,Vector3(0,.587,0),Vector3(.69,.008,.69),"efd5a6")
		Facilities.SQUARE_CAFE_TABLE:
			for x in [-.58,.58]:
				for z in [-.58,.58]:
					Art.box(parent,Vector3(x,.275,z),Vector3(.087,.55,.087),"37544b")
					Art.box(parent,Vector3(x,.029,z),Vector3(.092,.058,.092),"c19b69")
			Art.box(parent,Vector3(0,.548,0),Vector3(1.39,.060,1.39),"37544b")
			Art.box(parent,Vector3(0,.566,0),Vector3(1.48,.036,1.48),"4e7564")
			Art.box(parent,Vector3(0,.586,0),Vector3(1.45,.018,1.45),"efd5a6")
		Facilities.LONG_CAFE_TABLE:
			for z in [-.4,.4]:
				Art.disc(parent,Vector3(0,.27,z),Vector3(.14,.54,.14),"af8267")
				Art.disc(parent,Vector3(0,.025,z),Vector3(.34,.05,.34),"92684f")
			Art.disc(parent,Vector3(0,.56,0),Vector3(.68,.07,1.47),"8ab7a0")
		"Oak café table":
			for x in [-.23,.23]:
				for z in [-.23,.23]:
					Art.box(parent,Vector3(x,.28,z),Vector3(.065,.56,.065),"9d6d4e")
			Art.box(parent,Vector3(0,.56,0),Vector3(.68,.07,.65),"c89968")
		"Terrazzo café table":
			Art.disc(parent,Vector3(0,.258,0),Vector3(.19,.248,.19),"a95d4c")
			Art.disc(parent,Vector3(0,.038,0),Vector3(.35,.035,.35),"a95d4c")
			Art.disc(parent,Vector3(0,.558,0),Vector3(.72,.035,.72),"e4bba2")
			Art.disc(parent,Vector3(0,.586,0),Vector3(.70,.009,.70),"f4ddc7")
			for index in 39:
				var angle := index*2.4
				var radius := .32*sqrt((index+.5)/39.0)
				var width := .016+.006*(index%4)
				var chip := Art.box(parent,Vector3(cos(angle)*radius,.596,sin(angle)*radius),Vector3(width,.002,width*.64),
					["b86f62","748a77","c89765","fdf2e1","714c4f"][index%5])
				chip.rotation.y = angle*.67
		"Marble café table":
			Art.disc(parent,Vector3(0,.26,0),Vector3(.105,.255,.105),"373e46")
			Art.disc(parent,Vector3(0,.037,0),Vector3(.43,.033,.43),"373e46")
			Art.disc(parent,Vector3(0,.089,0),Vector3(.128,.016,.128),"b48955")
			Art.disc(parent,Vector3(0,.548,0),Vector3(.72,.010,.72),"b48955")
			Art.disc(parent,Vector3(0,.577,0),Vector3(.70,.018,.70),"f4eee7")
			var veins := [
				[Vector2(-.27,-.21),Vector2(-.18,-.14),Vector2(-.10,-.13),Vector2(.00,-.02),Vector2(.11,.02),Vector2(.19,.13),Vector2(.28,.19)],
				[Vector2(-.10,-.13),Vector2(-.03,-.17),Vector2(.08,-.16),Vector2(.17,-.12),Vector2(.25,-.14)],
				[Vector2(-.24,.12),Vector2(-.13,.14),Vector2(-.05,.23),Vector2(.04,.27),Vector2(.11,.32)],
			]
			for index in veins.size():
				var vein: Array = veins[index]
				for point in range(1,vein.size()):
					var middle: Vector2 = (vein[point]+vein[point-1])*.5
					var edge: Vector2 = vein[point]-vein[point-1]
					var mark := Art.box(parent,Vector3(middle.x,.596,middle.y),Vector3(edge.length()+.004,.002,.013 if index == 0 else .007),
						"9a8c8a" if index == 0 else "b9aaa4")
					mark.rotation.y = -edge.angle()
		"Teacher desk","Student desk",Facilities.DOUBLE_STUDENT_DESK,"Dispatch desk":
			var student := Facilities.fixture_kind(item) == "Student desk"
			var shared := item == Facilities.DOUBLE_STUDENT_DESK
			var height := .39 if student else .60
			var color: String = "e4b77f" if student else ("8faf86" if item == "Teacher desk" else "8397b2")
			for x in [-.63,0.0,.63] if shared else [-.23,.23]:
				Art.box(parent,Vector3(x,height/2,0),Vector3(.10,height,.43),"af8267")
			Art.box(parent,Vector3(0,height,0),Vector3(1.49 if shared else .69,.085,.48),color)
			if not student:
				Art.box(parent,Vector3(-.10,height+.06,.01),Vector3(.22,.035,.20),"fff1d6")
			if item == "Dispatch desk":
				Art.box(parent,Vector3(.17,height+.14,-.09),Vector3(.21,.19,.09),"566b87")
		"Evidence locker":
			Art.box(parent,Vector3(0,.48,0),Vector3(.63,.96,.51),"8195ac")
			for y in [.25,.70]:
				Art.box(parent,Vector3(0,y,.268),Vector3(.52,.38,.04),"a5b7c6")
				Art.box(parent,Vector3(.13,y,.30),Vector3(.13,.035,.04),"617180")
		"Weights rack":
			for x in [-.24,.24]:
				Art.box(parent,Vector3(x,.28,0),Vector3(.08,.56,.43),"77788f")
			Art.box(parent,Vector3(0,.31,0),Vector3(.66,.08,.38),"9094aa")
			for z in [-.09,.09]:
				Art.box(parent,Vector3(0,.40,z),Vector3(.40,.045,.045),"dac6af")
				for x in [-.20,.20]:
					Art.box(parent,Vector3(x,.40,z),Vector3(.10,.14,.15),"a986b4")
		Facilities.EXERCISE_MAT, Facilities.INSTRUCTOR_MAT:
			var color := "579c99" if item == Facilities.INSTRUCTOR_MAT else "a591ca"
			Art.box(parent,Vector3(0,EXERCISE_MAT_HEIGHT/2.0,0),Vector3(.69,EXERCISE_MAT_HEIGHT,.73),color)
			for z in [-.25,.25]:
				Art.box(parent,Vector3(0,EXERCISE_MAT_HEIGHT+.002,z),Vector3(.66,.012,.035),"d5c5eb")
		"Cinema seat":
			draw_cinema_recliner(parent)
		"Waiting chair","Reading chair":
			Art.box(parent,Vector3(0,.18,0),Vector3(.30,.34,.33),"b78b71")
			var fabric := "d3a279" if item == "Reading chair" else "a0c7bc"
			Art.box(parent,Vector3(0,.35,0),Vector3(.60,.10,.55),fabric)
			Art.box(parent,Vector3(0,.55,-.23),Vector3(.60,.37,.09),fabric)
		"Bakery oven":
			Art.box(parent,Vector3(0,.42,0),Vector3(.66,.84,.61),"be8d77")
			var door := hinge(parent,Vector3(-.26,.45,.33),"OvenDoor")
			Art.box(door,Vector3(.26,0,0),Vector3(.52,.38,.06),"533e48")
			Art.box(door,Vector3(.26,-.02,.035),Vector3(.39,.23,.02),"d48b60")
			Art.box(door,Vector3(.26,.19,.04),Vector3(.42,.04,.06),"dec0a2")
			Art.box(parent,Vector3(0,.45,.308),Vector3(.48,.35,.018),"48353a")
			Art.box(parent,Vector3(0,.37,.335),Vector3(.46,.025,.10),"afa3a0")
			for x in [-.16,.16]:
				Art.disc(parent,Vector3(x,.84,.19),Vector3(.11,.05,.11),"f4d6ac")
		"Kiln":
			var width := 1.48 if long_fixture else .69
			var depth := 1.48 if long_fixture else .63
			var front := depth/2.0
			var opening := width*.66
			Art.box(parent,Vector3(0,.20,0),Vector3(width,.40,depth),"9a6867")
			Art.box(parent,Vector3(0,1.03,0),Vector3(width,.24,depth),"a67b83")
			Art.box(parent,Vector3(0,.66,-depth*.22),Vector3(width,.53,depth*.56),"78535f")
			for side in [-1,1]:
				Art.box(parent,Vector3(side*(width+opening)/4,.66,0),Vector3((width-opening)/2,.53,depth),"a67b83")
			Art.box(parent,Vector3(0,.405,front-.13),Vector3(opening,.025,.26),"d4ab96")
			var door := hinge(parent,Vector3(-opening/2,.66,front+.025),"KilnDoor")
			Art.box(door,Vector3(opening/2,0,0),Vector3(opening,.52,.06),"583d47")
			Art.box(door,Vector3(opening/2,.02,.036),Vector3(opening*.73,.23,.03),"b27159")
			Art.box(door,Vector3(opening*.80,-.16,.047),Vector3(opening*.23,.035,.046),"eed0aa")
			var glow := Art.box(door,Vector3(opening/2,.02,.055),Vector3(opening*.65,.17,.022),"ffb551")
			glow.name = "KilnGlow"
			glow.hide()
			hinge(parent,Vector3(0,.418,front-.13),"KilnShelf")
			Art.disc(parent,Vector3(width*.28,1.17,-depth*.23),Vector3(.22,.20,.22),"78535f")
		"Takeaway counter","Return desk","Prize counter","Pottery worktable":
			var finish: String = {"Takeaway counter":"cf8f83","Return desk":"83a48a","Prize counter":"8071a4","Pottery worktable":"ba8c6d"}[item]
			Art.box(parent,Vector3(0,.37,0),Vector3(.70,.71,.57),finish)
			var top: float = Facilities.TABLETOP_HEIGHTS.get(item,.7675)
			Art.box(parent,Vector3(0,top-.0375,0),Vector3(.76,.075,.62),"ebcda7")
			match item:
				"Takeaway counter":
					Art.box(parent,Vector3(.13,.84,.06),Vector3(.22,.16,.18),"ddbb86")
					Art.box(parent,Vector3(.13,.86,.16),Vector3(.12,.08,.016),"fff0ce")
				"Return desk":
					for y in [.78,.83,.88]:
						Art.box(parent,Vector3(-.14,y,.06),Vector3(.27,.04,.22),"677fa7")
				"Pottery worktable":
					var clay_box := hinge(parent,Vector3(-.14,top,.025),"ClayBox")
					Art.box(clay_box,Vector3.UP*.022,Vector3(.36,.044,.26),"9e6952")
					for side in [-1,1]:
						Art.box(clay_box,Vector3(side*.16,.073,0),Vector3(.036,.13,.26),"b68459")
						Art.box(clay_box,Vector3(0,.073,side*.112),Vector3(.32,.13,.035),"be8c61")
					Art.box(clay_box,Vector3(0,.088,.132),Vector3(.11,.063,.012),"e6cab0")
					var clay_label := Label3D.new()
					clay_label.text = "CLAY"
					clay_label.font_size = 38
					clay_label.pixel_size = .00112
					clay_label.outline_size = 0
					clay_label.modulate = Color("614338")
					clay_label.position = Vector3(0,.088,.14)
					clay_box.add_child(clay_label)
					for z in [-.049,.049]:
						Art.oval(clay_box,Vector3(-.076,.082,z),Vector3(.13,.079,.082),"b77961")
					var pickup := hinge(clay_box,Vector3(.066,.060,.024),"ClayPickup")
					Art.oval(pickup,Vector3(0,.045,0),Vector3(.14,.11,.12),"c98267")
					Art.box(parent,Vector3(.226,top+.009,-.03),Vector3(.22,.018,.25),"eacfb3")
					var tool := Art.disc(parent,Vector3(.23,top+.029,-.032),Vector3(.031,.186,.031),"905c46")
					tool.rotation = Vector3(PI/2,0,.34)
					Art.oval(parent,Vector3(.15,top+.035,.077),Vector3(.074,.036,.063),"e1aa66")
				"Prize counter":
					Art.disc(parent,Vector3(-.12,top+.012,.12),Vector3(.16,.02,.15),"87755f").name = "TokenTray"
					var prize := hinge(parent,Vector3(.13,top+.085,.09),"DisplayPrize")
					Art.oval(prize,Vector3.ZERO,Vector3(.21,.16,.17),"e3b7ce")
					Art.oval(prize,Vector3(0,.105,0),Vector3(.16,.14,.15),"e3b7ce")
					for side in [-1,1]:
						Art.oval(prize,Vector3(side*.058,.164,0),Vector3(.056,.065,.05),"bb89a2")
						Art.oval(prize,Vector3(side*.037,.124,.064),Vector3(.017,.019,.014),"563e45")
		Facilities.CAKE_DISPLAY:
			Art.box(parent,Vector3(.4,.31,0),Vector3(1.52,.62,.59),"ba876b")
			Art.box(parent,Vector3(.4,.64,0),Vector3(1.54,.08,.64),"f3ddbf")
			for glass in ["b8dddf75","d1eee99c"]:
				Art.material(glass).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			Art.box(parent,Vector3(.4,.83,.28),Vector3(1.51,.36,.028),"b8dddf75")
			Art.box(parent,Vector3(.4,1.02,.02),Vector3(1.54,.045,.58),"d1eee99c")
			for x in [-.34,1.14]:
				Art.box(parent,Vector3(x,.83,.27),Vector3(.035,.37,.04),"7baca7")
				Art.box(parent,Vector3(x,.83,0),Vector3(.028,.36,.55),"b8dddf75")
			for x in [-.12,.22,.56,.90]:
				Art.disc(parent,Vector3(x,.694,0),Vector3(.25,.025,.24),"fff5e4")
				cake_slice(parent,Vector3(x,.746,0))
		Facilities.BAKERY_MIXER:
			Art.box(parent,Vector3(0,.31,-.06),Vector3(.69,.60,.60),"667e83")
			Art.box(parent,Vector3(0,.81,-.23),Vector3(.58,.54,.16),"98adb0")
			Art.box(parent,Vector3(0,1.08,-.10),Vector3(.59,.20,.47),"94a8aa")
			Art.box(parent,Vector3(.21,1.08,.141),Vector3(.13,.10,.02),"374954")
			Art.oval(parent,Vector3(.22,1.08,.156),Vector3(.036,.036,.013),"98c979")
			Art.oval(parent,Vector3(0,.68,.10),Vector3(.46,.31,.44),"b6cbce")
			Art.disc(parent,Vector3(0,.81,.10),Vector3(.48,.042,.46),"d4e3e1")
			Art.disc(parent,Vector3(0,.835,.10),Vector3(.40,.020,.38),"566f75")
			var hook := hinge(parent,Vector3(0,.87,.1),"MixerHook")
			Art.disc(hook,Vector3(0,.05,0),Vector3(.028,.22,.028),"c7d8d9")
			Art.oval(hook,Vector3(.049,-.008,0),Vector3(.12,.022,.038),"c7d8d9")
		Facilities.DOUGH_TABLE:
			for x in [-.29,.29]:
				for z in [-.22,.22]:
					Art.box(parent,Vector3(x,.35,z),Vector3(.065,.69,.065),"9e7864")
			Art.box(parent,Vector3.ZERO+Vector3.UP*.23,Vector3(.64,.055,.49),"bd9979")
			Art.box(parent,Vector3(0,.70,0),Vector3(.74,.09,.63),"dfb789")
			Art.box(parent,Vector3(.02,.755,.07),Vector3(.56,.02,.44),"f4ddbc")
			Art.box(parent,Vector3(-.26,.79,-.18),Vector3(.12,.073,.10),"ede6da")
		"Pastry display",Facilities.BREAD_DISPLAY:
			var width := 1.52 if long_fixture else .72
			var middle := .4 if long_fixture else 0.0
			Art.box(parent,Vector3(middle,.31,0),Vector3(width-.03,.61,.55),"a66e51")
			for y in [.65,.90]:
				Art.box(parent,Vector3(middle,y,0),Vector3(width,.065,.53),"d4a56f")
				Art.box(parent,Vector3(middle,y+.048,.252),Vector3(width,.045,.035),"efd0a4")
			Art.box(parent,Vector3(middle,.81,-.245),Vector3(width,.38,.05),"b88558")
			for x in [middle-width/2+.01,middle+width/2-.01]:
				Art.box(parent,Vector3(x,.81,0),Vector3(.045,.38,.53),"bf9368")
			var sign := Label3D.new()
			sign.text = "BREAD"
			sign.font_size = 44
			sign.pixel_size = .0021
			sign.modulate = Color("fff0d0")
			sign.position = Vector3(middle,.42,.284)
			parent.add_child(sign)
		"Bookshelf","Pottery shelf","Towel rack":
			var back := "a9876d" if item != "Towel rack" else "85a69e"
			Art.box(parent,Vector3(0,.53,-.18),Vector3(.73,1.06,.09),back)
			for y in [.15,.48,.82]:
				Art.box(parent,Vector3(0,y,.03),Vector3(.74,.08,.42),back)
				if item == "Bookshelf":
					for i in 5:
						var shade: String = ["c68b87","7f9d86","d7ae68","a1b9d1","b592ac"][i]
						var book := Art.box(parent,Vector3(-.25+i*.12,y+.15,.04),Vector3(.092,.19+(i%2)*.065,.20),shade)
						if is_equal_approx(y,.48) and i == 4: book.name = "LendingBook"
				if item == "Towel rack":
					for x in [-.17,.17]:
						var towel := Art.disc(parent,Vector3(x,y+.11,.06),Vector3(.16,.21,.16),"f1dbc7" if x < 0 else "b6d1bb")
						towel.rotation.x = PI/2
						towel.add_to_group("spring_towels")
		"Story rug":
			Art.disc(parent,Vector3(0,.018,0),Vector3(.74,.04,.74),"be8d9e")
			Art.disc(parent,Vector3(0,.040,0),Vector3(.59,.009,.59),"ead2a3")
			Art.disc(parent,Vector3(0,.047,0),Vector3(.29,.008,.29),"a4b69a")
		"Seed shed":
			Art.box(parent,Vector3(0,.49,0),Vector3(.71,.98,.64),"ae8f70")
			Art.box(parent,Vector3(0,1.0,0),Vector3(.79,.095,.73),"b97d73")
			Art.box(parent,Vector3(0,.49,.33),Vector3(.51,.84,.05),"d3ae80")
			Art.box(parent,Vector3(.19,.48,.36),Vector3(.043,.13,.04),"f0d8ad")
		"Watering station":
			Art.box(parent,Vector3(0,.26,0),Vector3(.36,.50,.35),"b3957c")
			Art.box(parent,Vector3(0,.51,0),Vector3(.60,.12,.47),"d0bdab")
			Art.box(parent,Vector3(0,.58,.02),Vector3(.48,.026,.34),"88baba")
			Art.box(parent,Vector3(0,.69,-.13),Vector3(.055,.23,.06),"788d8a")
			Art.box(parent,Vector3(0,.80,-.07),Vector3(.055,.065,.18),"788d8a")
		"Raised bed":
			Art.box(parent,Vector3(0,.16,0),Vector3(.72,.30,.72),"ac7e61")
			Art.box(parent,Vector3(0,.32,0),Vector3(.62,.04,.62),"765743")
		"Picnic table":
			for x in [-.28,.28]:
				Art.box(parent,Vector3(x,.24,0),Vector3(.075,.09,1.74),"aa7c5d")
				for side in [-1,1]:
					Art.box(parent,Vector3(x,.28,side*.22),Vector3(.075,.55,.075),"aa7c5d")
					Art.box(parent,Vector3(x,.15,side*PICNIC_BENCH_OFFSET),Vector3(.075,.30,.075),"aa7c5d")
			Art.box(parent,Vector3(0,Facilities.TABLETOP_HEIGHTS[item]-.0425,0),Vector3(.76,.085,.66),"d3a078")
			for side in [-1,1]:
				Art.box(parent,Vector3(0,.31,side*PICNIC_BENCH_OFFSET),Vector3(.79,.062,.31),"c29169")
		"Two-player cabinet":
			for player in 2:
				var x := player*.8
				Art.box(parent,Vector3(x,.52,0),Vector3(.70,1.03,.57),"987ab1")
				Art.box(parent,Vector3(x,.76,.30),Vector3(.51,.32,.028),"393153")
				for y in range(5):
					Art.box(parent,Vector3(x,.66+y*.05,.318),Vector3(.009,.025,.010),"756790")
				var orb := Art.disc(parent,Vector3(x,.76,.329),Vector3(.037,.012,.037),"f8d78d")
				orb.rotation.x = PI/2
				orb.name = "GameBall"+str(player)
				for side in [-1,1]:
					var paddle := Art.box(parent,Vector3(x+side*.20,.76,.328),Vector3(.022,.074,.012),"a1d9c7" if side < 0 else "efa7bb")
					paddle.name = "GamePaddle%d_%d" % [player,side]
				Art.box(parent,Vector3(x,.55,.33),Vector3(.53,.07,.20),"e5c3a0")
				for offset in [-.11,.11]:
					var button := Art.disc(parent,Vector3(x+offset,.61,.37),Vector3(.064,.058,.064),"f4ad7e")
					if offset < 0: button.name = "Control%d"%player
		"Claw machine":
			Art.box(parent,Vector3(0,.27,0),Vector3(.70,.54,.57),"bb809f")
			Art.box(parent,Vector3(0,.28,.29),Vector3(.22,.11,.024),"513a62")
			Art.box(parent,Vector3(0,.85,-.267),Vector3(.70,.61,.033),"674769")
			for x in [-.32,.32]:
				Art.box(parent,Vector3(x,.84,0),Vector3(.046,.61,.56),"bb809f")
			Art.box(parent,Vector3(0,1.15,0),Vector3(.70,.14,.57),"bb809f")
			Art.box(parent,Vector3(0,1.16,.29),Vector3(.56,.052,.021),"f5c9c9")
			for kind in ArcadePlush.NAMES.size():
				var plush := ArcadePlush.build(parent,Vector3((kind-1)*.18,.61,-.035),.19,kind)
				plush.rotation.y = [-.30,.44,-.39][kind]
			Art.box(parent,Vector3(0,1.05,-.03),Vector3(.47,.026,.029),"eac6aa")
			var claw := Node3D.new()
			claw.name = "PrizeClaw"
			parent.add_child(claw)
			claw.position = Vector3(.03,1.045,-.03)
			Art.box(claw,Vector3(0,-.063,0),Vector3(.018,.13,.018),"a8cbd1")
			Art.disc(claw,Vector3(0,-.126,0),Vector3(.12,.04,.10),"dbefeb")
			for side in [-1,1]:
				Art.box(claw,Vector3(side*.057,-.165,0),Vector3(.018,.085,.026),"a8cbd1").rotation.z = side*.45
			Art.box(parent,Vector3(0,.55,.33),Vector3(.53,.07,.20),"e5c3a0")
			Art.disc(parent,Vector3(-.11,.61,.37),Vector3(.064,.058,.064),"96baa0")
			Art.disc(parent,Vector3(.11,.61,.37),Vector3(.064,.054,.064),"f4ad7e").name = "Control0"
		Facilities.SLIME_BENCH:
			preload("res://scripts/slime_art.gd").bench(parent)
		Facilities.MANDARIN_ROLL:
			Art.box(parent,Vector3(0,.29,.01),Vector3(.68,.58,.64),"417b6d")
			Art.box(parent,Vector3(0,.52,.01),Vector3(.56,.055,.62),"e9ac6a").rotation.x = .22
			for x in [-.299,.299]:
				Art.box(parent,Vector3(x,.58,.01),Vector3(.057,.105,.65),"f6d39a").rotation.x = .22
			Art.box(parent,Vector3(0,.83,-.241),Vector3(.69,.57,.14),"4b8470")
			Art.box(parent,Vector3(0,1.058,-.16),Vector3(.60,.092,.03),"f6ca85")
			var sign := Label3D.new()
			sign.text = "MANDARIN ROLL"
			sign.font_size = 36
			sign.pixel_size = .0017
			sign.outline_size = 0
			sign.modulate = Color("4b392f")
			sign.position = Vector3(0,1.057,-.141)
			parent.add_child(sign)
			for x in [-.175,0.0,.175]:
				Art.disc(parent,Vector3(x,.72,-.16),Vector3(.154,.025,.154),"ffd18c").rotation.x = PI/2
				Art.disc(parent,Vector3(x,.72,-.142),Vector3(.104,.025,.104),"694a4a").rotation.x = PI/2
			var bonus := Art.disc(parent,Vector3(0,.90,-.136),Vector3(.128,.029,.128),"f8c168")
			bonus.rotation.x = PI/2
			bonus.name = "MovingBasket"
			var orange := Art.oval(parent,Vector3(0,.56,.22),Vector3.ONE*.092,"f8a138")
			orange.name = "Mandarin"
			Art.box(orange,Vector3(.04,.45,0),Vector3(.38,.15,.26),"739357").rotation.z = -.43
		"Pottery wheel":
			Art.box(parent,Vector3(0,.23,0),Vector3(.47,.46,.44),"8aa6a0")
			var wheel := hinge(parent,Vector3(0,.49,0),"Turntable")
			Art.disc(wheel,Vector3.ZERO,Vector3(.60,.075,.60),"c5b6a3")
			for i in 6:
				var angle := i*TAU/6.0
				var stripe := Art.box(wheel,Vector3(sin(angle)*.24,.039,cos(angle)*.24),Vector3(.021,.007,.083),"ab8a73")
				stripe.rotation.y = angle
			Art.disc(wheel,Vector3(0,.039,0),Vector3(.22,.008,.22),"a88973")
		var clinic_item when clinic_item in Facilities.CLINIC_FURNITURE:
			Clinic.draw(parent,clinic_item)
		Facilities.EXAM_TABLE:
			var center := .4 if long_fixture else 0.0
			var length := 1.56 if long_fixture else .77
			for z: float in [center-length*.29,center+length*.29]:
				Art.box(parent,Vector3(0,.21,z),Vector3(.21,.42,.13),"819a9e")
				Art.box(parent,Vector3(0,.07,z),Vector3(.59,.10,.18),"a2b7b7")
			Art.box(parent,Vector3(0,.43,center),Vector3(.72,.10,length),"769e9d")
			Art.box(parent,Vector3(0,.51,center),Vector3(.74,.10,length),"9ac8c3")
			Art.box(parent,Vector3(0,.565,center),Vector3(.60,.018,length-.06),"f4f0df")
			Art.oval(parent,Vector3(0,.58,center-length*.32),Vector3(.55,.10,length*.25),"fff9e7")

static func set_range_cooking(stove: Node3D, cooking: bool) -> void:
	var effects := stove.get_node_or_null("CookingEffects") as Node3D
	if effects == null:
		if not cooking:
			return
		effects = Node3D.new()
		effects.name = "CookingEffects"
		stove.add_child(effects)
		for x: float in RANGE_BURNERS:
			var flame := puff_particles(Vector3(x,.73,0),Vector2(.059,.13),.36,16)
			flame.emission_sphere_radius = .067
			flame.direction = Vector3.UP
			flame.spread = 14.0
			flame.initial_velocity_min = .20
			flame.initial_velocity_max = .48
			flame.gravity = Vector3.UP*.35
			flame.color_ramp.offsets = PackedFloat32Array([0.0,.32,.73,1.0])
			flame.color_ramp.colors = PackedColorArray([Color("fff393"),Color("ffad36"),Color("f44c10"),Color("e2391200")])
			flame.scale_amount_curve.add_point(Vector2(0,1))
			flame.scale_amount_curve.add_point(Vector2(1,.13))
			effects.add_child(flame)
		var smoke := puff_particles(Vector3(.04,.88,-.03),Vector2(.18,.14),2.25,21)
		smoke.name = "Smoke"
		smoke.emission_sphere_radius = .10
		smoke.direction = Vector3(.20,1,-.12)
		smoke.spread = 18.0
		smoke.initial_velocity_min = .22
		smoke.initial_velocity_max = .36
		smoke.gravity = Vector3(.045,.08,-.035)
		smoke.color_ramp.offsets = PackedFloat32Array([0.0,.20,.63,1.0])
		smoke.color_ramp.colors = PackedColorArray([Color("a9999100"),Color("b6aba479"),Color("bcb4af50"),Color("c4beba00")])
		smoke.scale_amount_curve.max_value = 2.4
		smoke.scale_amount_curve.add_point(Vector2(0,.5))
		smoke.scale_amount_curve.add_point(Vector2(1,2.4))
		effects.add_child(smoke)
	for particles: CPUParticles3D in effects.get_children():
		particles.emitting = cooking

static var pool_steam_mesh: QuadMesh

static func pool_steam(parent: Node3D, offset: Vector3) -> void:
	if pool_steam_mesh == null:
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(.5,.5)
		texture.fill_to = Vector2(1,.5)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
		material.vertex_color_use_as_albedo = true
		material.albedo_texture = texture
		pool_steam_mesh = QuadMesh.new()
		pool_steam_mesh.size = Vector2(.40,.28)
		pool_steam_mesh.material = material
	var steam := puff_particles(offset,Vector2.ZERO,2.5,8,pool_steam_mesh)
	steam.name = "PoolSteam"
	steam.emission_sphere_radius = .14
	steam.direction = Vector3.UP
	steam.spread = 16.0
	steam.initial_velocity_min = .15
	steam.initial_velocity_max = .25
	steam.gravity = Vector3(.09,.14,.025)
	steam.color_ramp.offsets = PackedFloat32Array([0.0,.22,.62,1.0])
	steam.color_ramp.colors = PackedColorArray([Color("e8fff400"),Color("e8fff45c"),Color("e8fff436"),Color("e8fff400")])
	steam.scale_amount_curve.max_value = 2.8
	steam.scale_amount_curve.add_point(Vector2(0,.45))
	steam.scale_amount_curve.add_point(Vector2(1,2.8))
	parent.add_child(steam)
	steam.emitting = true

static func puff_particles(at: Vector3, dimensions: Vector2, lifetime: float, amount: int, mesh: Mesh = null) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.position = at
	particles.lifetime = lifetime
	particles.amount = amount
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.scale_amount_curve = Curve.new()
	particles.color_ramp = Gradient.new()
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mesh != null:
		particles.mesh = mesh
		return particles
	var puff := SphereMesh.new()
	puff.radius = dimensions.x/2
	puff.height = dimensions.y
	puff.radial_segments = 12
	puff.rings = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	puff.material = material
	particles.mesh = puff
	return particles

static func draw_movie_picture(parent: Node3D) -> void:
	Art.box(parent,Vector3(0,.91,.105),Vector3(.70,.52,.03),"8093c6")
	Art.box(parent,Vector3(0,.78,.129),Vector3(.70,.25,.018),"4f7195")
	Art.disc(parent,Vector3(-.18,1.04,.126),Vector3(.13,.013,.13),"f4d6a7").rotation.x = PI/2
	Art.box(parent,Vector3(-.26,.80,.147),Vector3(.12,.025,.012),"f1ce99").name = "MovieBoat"
	Art.box(parent,Vector3(-.26,.838,.147),Vector3(.038,.061,.012),"e7a79b").name = "MovieSail"

static func draw_cinema_screen(parent: Node3D, step: float, index: int, count: int, lighting: bool) -> void:
	var left := -step*.5+(.05 if index == 0 else 0.0)
	var right := step*.5-(.05 if index == count-1 else 0.0)
	Art.box(parent,Vector3(0,.91,.03),Vector3(step-.01 if count == 1 else step,.62,.13),"4e435a")
	Art.box(parent,Vector3((left+right)*.5,.91,.105),Vector3(right-left,.52,.03),"282338")
	if index != 0 or not lighting:
		return
	var center := step*(count-1)*.5
	var glow := SpotLight3D.new()
	glow.name = "CinemaGlow"
	glow.position = Vector3(center,1.04,.20)
	glow.rotation = Vector3(deg_to_rad(-10),PI,0)
	glow.spot_range = 5.0
	glow.spot_angle = 62.0
	glow.hide()
	parent.add_child(glow)

	var picture := MeshInstance3D.new()
	picture.name = "CinemaPicture"
	picture.position = Vector3(center,.91,.124)
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	picture.hide()
	parent.add_child(picture)
	var viewport := SubViewport.new()
	viewport.name = "Viewport"
	viewport.size = CinemaShorts.SIZE
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	picture.add_child(viewport)
	var shorts := CinemaShorts.new()
	shorts.name = "Shorts"
	viewport.add_child(shorts)
	var aspect := float(viewport.size.x)/viewport.size.y
	var width := minf(step*count-.10,.52*aspect)
	var quad := QuadMesh.new()
	quad.size = Vector2(width,width/aspect)
	picture.mesh = quad
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = viewport.get_texture()
	picture.material_override = material

static func cinema_ticket(paw: Node3D) -> Node3D:
	var ticket := Node3D.new()
	ticket.name = "CinemaTicket"
	ticket.position = Vector3(.035,-.31,.10)
	ticket.rotation.x = .85
	ticket.rotation.z = -.20
	paw.add_child(ticket)
	Art.box(ticket,Vector3.ZERO,Vector3(.24,.133,.018),"ffd982")
	for x: float in [-.091,.091]:
		Art.box(ticket,Vector3(x,0,0),Vector3(.022,.13,.020),"dd8257")
	var print_ := Label3D.new()
	print_.text = "ADMIT ONE"
	print_.font_size = 32
	print_.outline_size = 0
	print_.pixel_size = .00079
	print_.modulate = Color("713c4c")
	print_.position.z = .011
	ticket.add_child(print_)
	return ticket

static func cinema_popcorn(parent: Node3D, at: Vector3) -> void:
	var tub := Art.box(parent,at+Vector3.UP*.08,Vector3(.18,.16,.15),"fff0cf")
	tub.name = "Popcorn"
	for x: float in [-.066,0,.066]:
		Art.box(parent,at+Vector3(x,.078,.075),Vector3(.031,.15,.011),"d94561")
	for offset: Vector3 in [Vector3(-.054,.159,.02),Vector3(.015,.177,.025),Vector3(.063,.158,-.014),Vector3(-.032,.178,-.036)]:
		Art.oval(parent,at+offset,Vector3(.079,.076,.080),"ffe091").set_meta("popcorn_kernel",true)

static func cinema_drink(parent: Node3D, at: Vector3) -> void:
	var cup := Node3D.new()
	cup.name = "SoftDrink"
	cup.position = at
	parent.add_child(cup)
	Art.disc(cup,Vector3.UP*.075,Vector3(.126,.15,.126),"65c2c9")
	Art.disc(cup,Vector3.UP*.15,Vector3(.139,.022,.139),"fff0cf")
	Art.box(cup,Vector3(.025,.184,0),Vector3(.018,.090,.018),"e57573").rotation.z = -.24

static func cinema_refreshments(paw: Node3D, order: String) -> Node3D:
	var snacks := Node3D.new()
	snacks.name = "CinemaRefreshments"
	snacks.position = Vector3(.035,-.30,.125)
	snacks.rotation.x = .85
	paw.add_child(snacks)
	match order:
		"popcorn":
			cinema_popcorn(snacks,Vector3.ZERO)
		"drink":
			cinema_drink(snacks,Vector3.ZERO)
		"both":
			Art.box(snacks,Vector3(0,-.016,0),Vector3(.36,.030,.19),"c69268")
			cinema_popcorn(snacks,Vector3(-.08,0,0))
			cinema_drink(snacks,Vector3(.095,0,0))
	return snacks

static func cinema_kernel(parent: Node3D, at: Vector3) -> MeshInstance3D:
	return Art.oval(parent,at,Vector3(.072,.050,.061),"ffe091")

static func cinema_prop_floor(parent: Node3D, at: Vector3, width: float) -> void:
	var floor := StaticBody3D.new()
	floor.collision_layer = 4
	floor.collision_mask = 0
	floor.position = at + Vector3.DOWN*.05
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width,.10,width)
	collision.shape = shape
	floor.add_child(collision)
	for edge: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		var rim := CollisionShape3D.new()
		var wall := BoxShape3D.new()
		wall.size = Vector3(.04,.30,width) if edge.x != 0 else Vector3(width,.30,.04)
		rim.shape = wall
		rim.position = edge*(width*.5)+Vector3.UP*.19
		floor.add_child(rim)
	parent.add_child(floor)

static func cinema_prop(parent: Node3D, at: Vector3, radius: float, settled := false) -> RigidBody3D:
	var prop := RigidBody3D.new()
	prop.collision_layer = 8
	prop.collision_mask = 12
	prop.mass = .08
	prop.physics_material_override = PhysicsMaterial.new()
	prop.physics_material_override.friction = 1.0
	prop.physics_material_override.bounce = .14
	prop.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	prop.linear_damp = .16
	prop.continuous_cd = true
	prop.position = at
	prop.freeze = settled
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	collision.shape = shape
	prop.add_child(collision)
	parent.add_child(prop)
	return prop

static func cinema_rubbish(parent: Node3D, at: Vector3, drink: bool, index: int, settled: bool) -> RigidBody3D:
	var litter := cinema_prop(parent,at,.092 if drink else .115,settled)
	var angle := float(index)*2.399963+(.8 if drink else 0.0)
	var direction := Vector3(cos(angle),0,sin(angle))
	litter.rotation = Vector3(1.12,angle,.63) if settled else Vector3(direction.z*.24,angle,-direction.x*.24)
	if not settled:
		litter.linear_velocity = direction*.16
		litter.angular_velocity = Vector3.UP.cross(direction)*4.2+Vector3.UP*.8
	var base := Vector3.DOWN*(.11 if drink else .085)
	if drink:
		cinema_drink(litter,base)
	else:
		cinema_popcorn(litter,base)
	return litter

static func cinema_bin_discard(bin: Node3D, order: String) -> void:
	if not bin.get_node("BinDoor").has_meta("motion"): Bins.open(bin)
	var opening := bin.get_node("BinOpening") as MeshInstance3D
	for drink: bool in [false,true]:
		if (drink and order == "popcorn") or (not drink and order == "drink"):
			continue
		var at := opening.position+Vector3.UP*(.15 if drink else .10)
		var piece := cinema_rubbish(bin,at,drink,0,false)
		piece.collision_layer = 0
		piece.collision_mask = 0
		piece.linear_velocity = Vector3.DOWN*.25
		for mesh: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
			mesh.layers = opening.layers
		piece.create_tween().tween_callback(piece.queue_free).set_delay(.34)

static func cinema_rubbish_flies(parent: Node3D, at: Vector3) -> void:
	var swarm := Node3D.new()
	swarm.name = "Flies"
	swarm.position = at
	parent.add_child(swarm)
	for i in 5:
		var fly := Node3D.new()
		swarm.add_child(fly)
		Art.oval(fly,Vector3.ZERO,Vector3(.038,.027,.044),"352834")
		Art.oval(fly,Vector3(.019,.014,0),Vector3(.038,.009,.023),"bac7cf")
		Art.oval(fly,Vector3(-.019,.014,0),Vector3(.038,.009,.023),"bac7cf")
		var phase := TAU*float(i)/5.0
		var flight := fly.create_tween().set_loops()
		flight.tween_method(func(angle: float) -> void:
			var heading := angle+phase
			fly.position = Vector3(.26*cos(heading),.30+.09*sin(2.0*heading),.23*sin(heading))
			fly.rotation.y = -heading,
			0.0,TAU,1.25+.12*i)

static func cinema_vacuum(parent: Node3D) -> Node3D:
	var vacuum := Node3D.new()
	vacuum.name = "CinemaVacuum"
	parent.add_child(vacuum)
	Art.box(vacuum,Vector3(0,.03,.54),Vector3(.32,.06,.19),"704093")
	Art.box(vacuum,Vector3(0,.074,.594),Vector3(.26,.028,.050),"d9a5e7")
	Art.box(vacuum,Vector3(0,.32,.43),Vector3(.045,.57,.05),"b4a7bc").rotation.x = -.39
	Art.oval(vacuum,Vector3(0,.18,.47),Vector3(.15,.22,.13),"a265b5")
	Art.box(vacuum,Vector3(0,.59,.325),Vector3(.21,.055,.065),"704093")
	return vacuum

static func cinema_scoop(paw: Node3D) -> Node3D:
	var scoop := Node3D.new()
	scoop.name = "PopcornScoop"
	scoop.position = Vector3(.035,-.32,.10)
	scoop.rotation.x = .9
	paw.add_child(scoop)
	Art.box(scoop,Vector3(0,0,.026),Vector3(.028,.033,.16),"bf8f6e")
	Art.box(scoop,Vector3(0,.003,.137),Vector3(.113,.036,.108),"99a9ba")
	for x: float in [-.033,.03]:
		Art.oval(scoop,Vector3(x,.035,.14),Vector3(.052,.044,.048),"ffe091")
	return scoop

static func cinema_filling_drink(stand: Node3D) -> Node3D:
	var filling := Node3D.new()
	filling.name = "FillingDrink"
	filling.position = Vector3(.26,.72,-.012)
	stand.add_child(filling)
	Art.disc(filling,Vector3.UP*.055,Vector3(.106,.11,.106),"65c2c9")
	Art.disc(filling,Vector3.UP*.111,Vector3(.092,.008,.092),"aa694d")
	Art.box(filling,Vector3.UP*.145,Vector3(.021,.075,.021),"b57551").name = "Pour"
	return filling

static func pulse_cinema_light(elapsed: float, glow: SpotLight3D) -> void:
	var pulse := .5 + .36*sin(elapsed*TAU/1.9) + .14*sin(elapsed*TAU/3.2)
	glow.light_energy = lerpf(.22,.88,pulse)
	glow.light_color = Color("81a5f2").lerp(Color("f7caaa"),pulse)

static func play_movie(screen: Node3D, seconds := 10.0) -> void:
	if screen.get_meta("screening",false):
		return
	screen.set_meta("screening",true)
	var movie := screen.create_tween().set_parallel(true).set_loops()
	screen.set_meta("movie_tween",movie)
	var picture := screen.get_node_or_null("CinemaPicture") as MeshInstance3D
	if picture != null:
		var viewport: SubViewport = picture.get_node("Viewport")
		var shorts: CinemaShorts = viewport.get_node("Shorts")
		shorts.next_short()
		viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		picture.show()
		movie.tween_method(shorts.advance,0.0,seconds,seconds)
	else:
		var travel := .26 * float(screen.get_meta("movie_width",1.0))
		for part_name in ["MovieBoat","MovieSail"]:
			var part: Node3D = screen.get_node(part_name)
			part.position.x = -travel
			movie.tween_property(part,"position:x",travel,seconds)
	var glow := screen.get_node_or_null("CinemaGlow") as SpotLight3D
	if glow != null:
		pulse_cinema_light(0.0,glow)
		glow.show()
		movie.tween_method(pulse_cinema_light.bind(glow),0.0,seconds,seconds)

static func finish_movie(screen: Node3D) -> void:
	screen.remove_meta("movie_tween")
	screen.set_meta("screening",false)
	var picture := screen.get_node_or_null("CinemaPicture") as MeshInstance3D
	if picture != null:
		var viewport: SubViewport = picture.get_node("Viewport")
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		picture.hide()
		screen.get_node("CinemaGlow").hide()

static func stop_movie(screen: Node3D) -> void:
	if not screen.has_meta("movie_tween"):
		return
	var movie: Tween = screen.get_meta("movie_tween")
	movie.kill()
	finish_movie(screen)
	if screen.has_node("CinemaPicture"):
		return
	var start := -.26 * float(screen.get_meta("movie_width",1.0))
	screen.get_node("MovieBoat").position.x = start
	screen.get_node("MovieSail").position.x = start

static func draw_delivery_drone(parent: Node3D, placed: bool) -> void:
	Art.disc(parent,Vector3(0,.035,0),Vector3(.66,.035,.66),"546a70")
	Art.disc(parent,Vector3(0,.077,0),Vector3(.58,.009,.58),"79a4a2")
	Art.box(parent,Vector3(0,.089,0),Vector3(.30,.008,.045),"f7de99")
	Art.box(parent,Vector3(0,.089,0),Vector3(.045,.008,.30),"f7de99")
	var drone := make_delivery_drone(parent)
	drone.position.y = .91
	if placed:
		var hover := drone.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		hover.tween_property(drone,"position:y",1.05,.95)
		hover.tween_property(drone,"position:y",.91,.95)

static func make_delivery_drone(parent: Node3D) -> Node3D:
	var drone := Node3D.new()
	drone.name = "Drone"
	parent.add_child(drone)
	Art.oval(drone,Vector3.ZERO,Vector3(.59,.28,.49),"bce4d3")
	Art.oval(drone,Vector3.UP*.097,Vector3(.45,.16,.39),"f8eed7")
	Art.oval(drone,Vector3(0,.008,.206),Vector3(.31,.152,.10),"476267")
	for side: float in [-1.0,1.0]:
		Art.oval(drone,Vector3(side*.071,.024,.254),Vector3(.046,.059,.018),"fff5d9")
		Art.oval(drone,Vector3(side*.12,-.017,.249),Vector3(.05,.025,.019),"edab9e")
		for end: float in [-1.0,1.0]:
			var tip := Vector3(side*.40,.065,end*.30)
			var strut := Art.oval(drone,tip*.6,Vector3(.44,.078,.095),"619985")
			strut.rotation.y = atan2(-tip.z,tip.x)
			Art.disc(drone,tip,Vector3(.14,.044,.14),"91bdad")
			var rotor := Node3D.new()
			drone.add_child(rotor)
			rotor.position = tip+Vector3.UP*.065
			rotor.set_meta("spin",side*end)
			Art.oval(rotor,Vector3.ZERO,Vector3(.275,.022,.053),"496c67")
			Art.oval(rotor,Vector3.ZERO,Vector3(.053,.022,.275),"496c67")
			Art.disc(rotor,Vector3.UP*.014,Vector3(.054,.028,.054),"edab9e")
	return drone

static func animate_arcade(cabinet: Node3D, seconds: float) -> void:
	var height := .76+sin(seconds*4.0)*.102
	var horizontal := .176*(1.0-absf(fposmod(seconds*2.3,4.0)-2.0))
	for player in 2:
		var ball: Node3D = cabinet.get_node("GameBall"+str(player))
		ball.position.x = player*.8+horizontal
		ball.position.y = height
		for side in [-1,1]:
			var paddle: Node3D = cabinet.get_node("GamePaddle%d_%d" % [player,side])
			paddle.position.y = lerpf(paddle.position.y,height,.13 if horizontal*side > 0 else .035)

static func animate_claw(machine: Node3D, progress: float) -> void:
	var claw: Node3D = machine.get_node("PrizeClaw")
	claw.position.x = lerpf(.03,-.17,smoothstep(0.0,.34,progress))
	claw.position.y = 1.045-.19*(smoothstep(.34,.53,progress)-smoothstep(.56,.83,progress))

static func animate_mandarin_roll(cabinet: Node3D, seconds: float) -> void:
	var bonus: Node3D = cabinet.get_node("MovingBasket")
	var fruit: Node3D = cabinet.get_node("Mandarin")
	var progress := fposmod(-seconds,1.2)/1.2
	bonus.position.x = sin(seconds*3.0)*.207
	fruit.position = Vector3(sin(seconds*1.9)*progress*.16,lerpf(.545,.725,progress),lerpf(.23,-.15,progress))

static func draw_cinema_recliner(parent: Node3D) -> void:
	Art.clay_block(parent,Vector3(0,.09,0),Vector3(.64,.17,.55),"4b283b")
	Art.clay_block(parent,Vector3(0,.23,-.02),Vector3(.69,.23,.56),"814358")
	Art.clay_block(parent,Vector3(0,.32,.015),Vector3(.61,.13,.61),"b96782")
	for side in [-1,1]:
		Art.clay_block(parent,Vector3(side*.335,.40,-.114),Vector3(.11,.28,.40),"814358")
		Art.clay_block(parent,Vector3(side*.335,.54,-.114),Vector3(.125,.085,.41),"a85670")
	var back := hinge(parent,Vector3(0,.34,-.205),"ReclinerBack")
	back.rotation.x = -.095
	Art.clay_block(back,Vector3(0,.36,-.047),Vector3(.68,.77,.15),"814358")
	Art.clay_block(back,Vector3(0,.31,.031),Vector3(.58,.61,.15),"b96782")
	Art.clay_block(back,Vector3(0,.71,.008),Vector3(.63,.22,.16),"c77890")
	var footrest := hinge(parent,Vector3(0,.35,.282),"ReclinerFootrest")
	Art.clay_block(footrest,Vector3(0,-.125,.01),Vector3(.54,.26,.10),"a85670")

static func hinge(parent: Node3D, at: Vector3, label: String) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = at
	parent.add_child(pivot)
	return pivot

static func baguette(parent: Node3D, at: Vector3, baked := true) -> Node3D:
	var bread := hinge(parent,at,"Baguette")
	Art.oval(bread,Vector3.ZERO,Vector3(.49,.106,.143) if baked else Vector3(.44,.083,.125),"cc8941" if baked else "f2d9a9")
	if baked:
		for x in [-.13,0.0,.13]:
			Art.oval(bread,Vector3(x,.047,0),Vector3(.034,.018,.094),"ffdc95").rotation.y = -.49
	return bread
