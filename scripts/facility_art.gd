extends RefCounted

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

static func coffee_cup(parent: Node3D, at: Vector3) -> Node3D:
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
	return cup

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
	var cup := Node3D.new()
	cup.name = "BobaCup"
	cup.position = at
	parent.add_child(cup)
	Art.disc(cup,Vector3.ZERO,Vector3(.16,.20,.16),tea)
	Art.disc(cup,Vector3.UP*.102,Vector3(.17,.023,.17),"fff1df")
	Art.disc(cup,Vector3(.027,.147,0),Vector3(.024,.092,.024),"9e73aa").rotation.z = -.18
	for i in 8:
		var angle := i*TAU/8
		Art.oval(cup,Vector3(cos(angle)*.078,-.072+(i%2)*.019,sin(angle)*.078),Vector3.ONE*.030,"51373b")
	return cup

static func sushi_plate(parent: Node3D, at: Vector3, topping: String) -> Node3D:
	var plate := Node3D.new()
	plate.position = at
	parent.add_child(plate)
	Art.disc(plate,Vector3.ZERO,Vector3(.23,.035,.23),"f7e8c9")
	Art.box(plate,Vector3.UP*.030,Vector3(.12,.035,.082),"fff7e6")
	Art.box(plate,Vector3.UP*.055,Vector3(.13,.022,.087),topping)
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

static func draw_crop_bed(parent: Node3D) -> void:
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

static func vegetable_crate(parent: Node3D) -> Node3D:
	var crate := Node3D.new()
	parent.add_child(crate)
	crate.position = Vector3(0,.53,.48)
	Art.box(crate,Vector3.ZERO,Vector3(.36,.14,.26),"bc895d")
	for z in [-.125,.125]:
		Art.box(crate,Vector3(0,.045,z),Vector3(.37,.035,.022),"e2b483")
	for crop in Facilities.CROPS.size():
		draw_vegetable(crate,Vector3((crop%3-1)*.109,.067,.057 if crop < 3 else -.057),crop,.56)
	return crate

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
const Clinic = preload("res://scripts/clinic_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Playground = preload("res://scripts/playground_art.gd")
const RANGE_BURNERS := [-.16,.16]
const SUSHI_ROBOT_SPEED := 1.65

static func draw(parent: Node3D, item: String, long_fixture := true, clear_table := false) -> void:
	match item:
		var equipment when equipment in Facilities.PLAY_EQUIPMENT:
			Playground.draw(parent,equipment)
		"Clothes rack":
			for x in [-.29,.29]:
				Art.box(parent,Vector3(x,.43,0),Vector3(.055,.86,.055),"b27e66")
			Art.box(parent,Vector3(0,.85,0),Vector3(.64,.055,.055),"b27e66")
			for i in 3:
				var x := -.18 + i*.18
				var color: String = ["dd889a","83b8aa","e9bb69"][i]
				Art.box(parent,Vector3(x,.58,0),Vector3(.09,.34,.25),color)
		"Fitting mirror":
			Art.box(parent,Vector3(0,.06,0),Vector3(.55,.12,.40),"bf8c71")
			Art.box(parent,Vector3(0,.59,-.09),Vector3(.51,1.06,.10),"d996a7")
			Art.box(parent,Vector3(0,.59,-.027),Vector3(.42,.96,.04),"a8cbd7")
		"Coffee counter":
			Art.box(parent,Vector3(0,.33,0),Vector3(.68,.66,.57),"ba876b")
			Art.box(parent,Vector3(0,.68,0),Vector3(.72,.09,.64),"ecd0aa")
			Art.box(parent,Vector3(-.13,.83,-.06),Vector3(.33,.23,.28),"779d91")
			Art.disc(parent,Vector3(.19,.76,.11),Vector3(.12,.12,.12),"fff0d5")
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
		"Movie screen":
			Art.box(parent,Vector3(0,.55,0),Vector3(.10,1.1,.33),"4e435a")
			Art.box(parent,Vector3(0,.91,.03),Vector3(.79,.62,.13),"4e435a")
			draw_movie_picture(parent)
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
		"Café table","Dining table":
			var color := "8ab7a0" if item == "Café table" else "ce8f83"
			Art.disc(parent,Vector3(0,.29,0),Vector3(.14,.57,.14),"af8267")
			Art.disc(parent,Vector3(0,Facilities.TABLETOP_HEIGHTS[item]-.045,0),Vector3(.68,.09,.65),color)
			if not clear_table:
				Art.disc(parent,Vector3(.07,.60,.02),Vector3(.22,.03,.22),"fff2d8")
				Art.disc(parent,Vector3(-.16,.63,-.13),Vector3(.09,.09,.09),"e9be78")
		"Teacher desk","Student desk","Dispatch desk":
			var height := .39 if item == "Student desk" else .60
			var color: String = {"Student desk":"e4b77f","Teacher desk":"8faf86","Dispatch desk":"8397b2"}[item]
			for x in [-.23,.23]:
				Art.box(parent,Vector3(x,height/2,0),Vector3(.10,height,.43),"af8267")
			Art.box(parent,Vector3(0,height,0),Vector3(.69,.085,.48),color)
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
		"Exercise mat":
			Art.box(parent,Vector3(0,.045,0),Vector3(.53,.09,.69),"a591ca")
			for z in [-.25,.25]:
				Art.box(parent,Vector3(0,.092,z),Vector3(.50,.012,.035),"d5c5eb")
		"Waiting chair","Cinema seat","Reading chair":
			Art.box(parent,Vector3(0,.18,0),Vector3(.30,.34,.33),"b78b71")
			Art.box(parent,Vector3(0,.35,0),Vector3(.60,.10,.55),"a66b84" if item == "Cinema seat" else ("d3a279" if item == "Reading chair" else "a0c7bc"))
			Art.box(parent,Vector3(0,.55,-.23),Vector3(.60,.37,.09),"a66b84" if item == "Cinema seat" else ("d3a279" if item == "Reading chair" else "a0c7bc"))
		"Bakery oven","Kiln":
			var oven := item == "Bakery oven"
			var body := "be8d77" if oven else "a67b83"
			Art.box(parent,Vector3(0,.42,0),Vector3(.66,.84,.61),body)
			Art.box(parent,Vector3(0,.45,.32),Vector3(.52,.38,.06),"533e48")
			Art.box(parent,Vector3(0,.43,.355),Vector3(.39,.23,.02),"d48b60")
			Art.box(parent,Vector3(0,.64,.36),Vector3(.42,.04,.06),"dec0a2")
			for x in [-.16,.16]:
				Art.disc(parent,Vector3(x,.84,.19),Vector3(.11,.05,.11),"f4d6ac")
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
				"Prize counter":
					Art.oval(parent,Vector3(.11,.83,.04),Vector3(.21,.16,.17),"e3b7ce")
					Art.oval(parent,Vector3(.11,.95,.04),Vector3(.16,.14,.15),"e3b7ce")
		"Pastry display":
			Art.box(parent,Vector3(0,.32,0),Vector3(.70,.63,.55),"bc8877")
			Art.box(parent,Vector3(0,.65,-.13),Vector3(.70,.09,.40),"f4d6b3")
			Art.box(parent,Vector3(0,.98,-.20),Vector3(.70,.06,.29),"a4c8ca")
			for x in [-.22,0.0,.22]:
				Art.oval(parent,Vector3(x,.75,-.01),Vector3(.18,.13,.20),"e3a265")
				Art.oval(parent,Vector3(x,.90,-.12),Vector3(.14,.09,.14),"f5c684")
		"Bookshelf","Pottery shelf","Towel rack":
			var back := "a9876d" if item != "Towel rack" else "85a69e"
			Art.box(parent,Vector3(0,.53,-.18),Vector3(.73,1.06,.09),back)
			for y in [.15,.48,.82]:
				Art.box(parent,Vector3(0,y,.03),Vector3(.74,.08,.42),back)
				if item == "Bookshelf":
					for i in 5:
						var shade: String = ["c68b87","7f9d86","d7ae68","a1b9d1","b592ac"][i]
						Art.box(parent,Vector3(-.25+i*.12,y+.15,.04),Vector3(.092,.19+(i%2)*.065,.20),shade)
				if item == "Towel rack":
					for x in [-.17,.17]:
						Art.disc(parent,Vector3(x,y+.11,.06),Vector3(.16,.21,.16),"f1dbc7" if x < 0 else "b6d1bb").rotation.x = PI/2
		"Story rug":
			Art.disc(parent,Vector3(0,.018,0),Vector3(.74,.04,.74),"be8d9e")
			Art.disc(parent,Vector3(0,.040,0),Vector3(.59,.009,.59),"ead2a3")
			Art.disc(parent,Vector3(0,.047,0),Vector3(.29,.008,.29),"a4b69a")
		"Seed shed","Changing booth":
			var booth := item == "Changing booth"
			Art.box(parent,Vector3(0,.49,0),Vector3(.71,.98,.64),"9faf97" if booth else "ae8f70")
			Art.box(parent,Vector3(0,1.0,0),Vector3(.79,.095,.73),"789786" if booth else "b97d73")
			Art.box(parent,Vector3(0,.49,.33),Vector3(.51,.84,.05),"93b9a3" if booth else "d3ae80")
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
		"Barbecue":
			Art.disc(parent,Vector3(0,.24,0),Vector3(.14,.46,.14),"7f7274")
			Art.disc(parent,Vector3(0,.50,0),Vector3(.62,.16,.52),"aa6b62")
			Art.disc(parent,Vector3(0,.585,0),Vector3(.52,.03,.46),"524a50")
			for z in [-.15,-.05,.05,.15]:
				Art.box(parent,Vector3(0,.605,z),Vector3(.39,.023,.024),"9a8c84")
		"Picnic table":
			for x in [-.23,.23]:
				Art.box(parent,Vector3(x,.28,0),Vector3(.067,.55,.64),"aa7c5d")
			Art.box(parent,Vector3(0,Facilities.TABLETOP_HEIGHTS[item]-.0425,0),Vector3(.73,.085,.36),"d3a078")
			for z in [-.28,.28]:
				Art.box(parent,Vector3(0,.31,z),Vector3(.74,.062,.19),"c29169")
		"Two-player cabinet","Claw machine":
			var cabinet := item == "Two-player cabinet"
			for x in ([0.0,.8] if cabinet else [0.0]):
				Art.box(parent,Vector3(x,.52,0),Vector3(.70,1.03,.57),"987ab1" if cabinet else "bb809f")
				Art.box(parent,Vector3(x,.76,.30),Vector3(.51,.32,.028),"5d5990" if cabinet else "a8cbd1")
				if cabinet:
					var orb := Art.disc(parent,Vector3(x,.76,.319),Vector3(.048,.012,.048),"f8d78d")
					orb.rotation.x = PI/2
					orb.name = "GameBall"+str(roundi(x/.8))
					var paddle := Art.box(parent,Vector3(x-.19,.76,.32),Vector3(.027,.083,.016),"a1c6b6")
					paddle.name = "GamePaddle"+str(roundi(x/.8))
				else:
					Art.oval(parent,Vector3(.04,.68,.325),Vector3(.21,.09,.026),"e2b1cb")
				Art.box(parent,Vector3(x,.55,.33),Vector3(.53,.07,.20),"e5c3a0")
				for z in [-.11,.11]:
					Art.disc(parent,Vector3(x+z,.61,.37),Vector3(.064,.058,.064),"f4ad7e" if cabinet else "96baa0")
		"Pottery wheel":
			Art.box(parent,Vector3(0,.23,0),Vector3(.47,.46,.44),"8aa6a0")
			Art.disc(parent,Vector3(0,.49,0),Vector3(.60,.075,.60),"c5b6a3")
			Art.disc(parent,Vector3(0,.54,0),Vector3(.19,.045,.19),"b98168")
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

static func puff_particles(at: Vector3, dimensions: Vector2, lifetime: float, amount: int) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.position = at
	particles.lifetime = lifetime
	particles.amount = amount
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.scale_amount_curve = Curve.new()
	particles.color_ramp = Gradient.new()
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	Art.disc(parent,Vector3(-.18,1.04,.126),Vector3(.13,.013,.13),"f4d6a7").rotation.x = PI/2
	Art.box(parent,Vector3(0,.78,.129),Vector3(.70,.25,.018),"4f7195")
	Art.box(parent,Vector3(-.26,.80,.147),Vector3(.12,.025,.012),"f1ce99").name = "MovieBoat"
	Art.box(parent,Vector3(-.26,.838,.147),Vector3(.038,.061,.012),"e7a79b").name = "MovieSail"

static func play_movie(screen: Node3D, seconds: float) -> void:
	if screen.get_meta("screening",false):
		return
	var boat: Node3D = screen.get_node("MovieBoat")
	var sail: Node3D = screen.get_node("MovieSail")
	var travel := .26 * float(screen.get_meta("movie_width",1.0))
	screen.set_meta("screening",true)
	boat.position.x = -travel
	sail.position.x = -travel
	var movie := screen.create_tween().set_parallel(true)
	screen.set_meta("movie_tween",movie)
	movie.tween_property(boat,"position:x",travel,seconds)
	movie.tween_property(sail,"position:x",travel,seconds)
	movie.chain().tween_callback(func():
		screen.remove_meta("movie_tween")
		screen.set_meta("screening",false))

static func stop_movie(screen: Node3D) -> void:
	if not screen.has_meta("movie_tween"):
		return
	var movie: Tween = screen.get_meta("movie_tween")
	movie.kill()
	screen.remove_meta("movie_tween")
	screen.set_meta("screening",false)
	var start := -.26 * float(screen.get_meta("movie_width",1.0))
	screen.get_node("MovieBoat").position.x = start
	screen.get_node("MovieSail").position.x = start

static func draw_delivery_drone(parent: Node3D, placed: bool) -> void:
	Art.disc(parent,Vector3(0,.035,0),Vector3(.66,.035,.66),"546a70")
	Art.disc(parent,Vector3(0,.077,0),Vector3(.58,.009,.58),"79a4a2")
	Art.box(parent,Vector3(0,.089,0),Vector3(.30,.008,.045),"f7de99")
	Art.box(parent,Vector3(0,.089,0),Vector3(.045,.008,.30),"f7de99")
	var drone := Node3D.new()
	drone.name = "Drone"
	parent.add_child(drone)
	drone.position.y = .91
	Art.oval(drone,Vector3.ZERO,Vector3(.41,.23,.35),"e6eade")
	Art.oval(drone,Vector3(0,.014,.151),Vector3(.28,.11,.09),"455665")
	for x in [-.065,.065]:
		Art.oval(drone,Vector3(x,.023,.189),Vector3(.036,.035,.019),"9be4d4")
	Art.box(drone,Vector3(0,-.15,0),Vector3(.24,.16,.22),"d8a470")
	Art.box(drone,Vector3(0,-.15,.112),Vector3(.06,.16,.011),"f3dfb6")
	for x in [-1,1]:
		for z in [-1,1]:
			var arm := Art.box(drone,Vector3(x*.146,0,z*.135),Vector3(.24,.046,.05),"718987")
			arm.rotation.y = -x*z*PI/4
			Art.disc(drone,Vector3(x*.25,.012,z*.225),Vector3(.18,.045,.18),"759d99")
			Art.disc(drone,Vector3(x*.25,.04,z*.225),Vector3(.14,.016,.14),"a2bbb5")
			Art.box(drone,Vector3(x*.25,.052,z*.225),Vector3(.13,.013,.025),"55676c").rotation.y = x*z*PI/4
	if placed:
		var hover := drone.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		hover.tween_property(drone,"position:y",1.05,.95)
		hover.tween_property(drone,"position:y",.91,.95)

static func animate_arcade(cabinet: Node3D, seconds: float) -> void:
	for player in 2:
		var ball: Node3D = cabinet.get_node("GameBall"+str(player))
		var paddle: Node3D = cabinet.get_node("GamePaddle"+str(player))
		var height := .76+sin(seconds*5.0+player)*.10
		ball.position.x = player*.8+sin(seconds*7.0+player)*.17
		ball.position.y = height
		paddle.position.y = lerpf(paddle.position.y,height,.13)
