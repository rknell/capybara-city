extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Clinic = preload("res://scripts/clinic_art.gd")
const StlFit = preload("res://scripts/stl_wardrobe_fit.gd")
const Facilities = preload("res://scripts/facilities.gd")
const PUMPKIN_HEM := 0.205
const PUMPKIN_NECK := 0.755

# Wardrobe saves store these positions after the legacy clothes. Append new entries.
const CASUAL := {
	"Cloud tee": ["tee", "eae6db", "d4cbc1"],
	"Sage sweatshirt": ["sweatshirt", "839a76", "657f5d"],
	"Blue weekend set": ["tee", "6f91b2", "a9c4d6", "d3bb92"],
	"Oat cardigan": ["cardigan", "c5a283", "f2e1cb"],
	"Lilac skirt set": ["tee", "ad98c6", "e8d8ef", "806598"],
	"Denim jacket": ["cardigan", "547996", "e5dfd2"],
	"Peach sundress": ["dress", "e6a48c", "f8d4ae"],
	"Harbor stripes": ["tee", "e5e6d5", "456d89"],
	"Cocoa sweater": ["sweatshirt", "7d5147", "ad7662"],
	"Rose lounge set": ["sweatshirt", "b9758a", "d89bad", "975c71"],
	"Strawberry dress": ["dress", "c94262", "618b55"],
	"Bumblebee romper": ["tee", "e7ac4f", "644237", "644237"],
	"Starry pajamas": ["sweatshirt", "464571", "7b72a2", "514f82"],
	"Rainbow jumper": ["sweatshirt", "836cad", "bfa5db"],
	"Daisy dress": ["dress", "4e8c82", "a2c6a4"],
	"Watermelon set": ["tee", "ec7780", "f7c6a5", "548353"],
	"Mushroom tunic": ["dress", "a35154", "f2d4ad"],
	"Little dragon": ["sweatshirt", "72915d", "a9b973"],
	"Raincloud sweater": ["sweatshirt", "5a8fba", "88b4d3"],
	"Confetti party dress": ["dress", "ad639c", "f6c584"],
}

const FIRST_HAT := 8
const HATS := [
	"Straw sunhat", "Lavender beret", "Cherry bow", "Daisy crown", "Blue bucket hat",
	"Mushroom cap", "Frog beanie", "Bee headband", "Party hat", "Gold crown",
	"Chef hat", "Floppy sun hat", "Propeller beanie", "Cowboy hat",
	"Cherry trucker cap", "Ocean trucker cap", "Moss trucker cap", "Grape trucker cap",
	"Pirate hat", "Boba tea hat",
]

const WORKWEAR := {
	Facilities.OFFICE: {
		"Slate blazer": ["jacket","525d78","e6d8b8"],
		"Sage cardigan": ["jacket","698477","f1dac4"],
	},
	Facilities.GROCERY: {
		"Orchard apron": ["apron","88504b","b56c56","edd28e"],
		"Market vest": ["top","426a73","e7c589"],
	},
	"Clothes shop": {
		"Mulberry cardigan": ["jacket","8a4367","f4cedc"],
		"Indigo boutique vest": ["top","4c507e","dbabdc"],
	},
	"Café": {
		"Espresso apron": ["apron","624538","875e48","ebd7b6"],
		"Matcha waist apron": ["waist apron","46665b","76926b","e0e6bc"],
	},
	Facilities.RESTAURANT: {
		"Bistro chef coat": ["jacket","29394a","e5ba91"],
		"Paprika chef coat": ["jacket","a74843","f8dec5"],
	},
	"Waiter": {
		"Evening service vest": ["top","3b455e","edcca1"],
		"Terracotta apron": ["waist apron","8d4b3f","bd6953","f4d5aa"],
	},
	Facilities.SCHOOL: {
		"Chalkboard cardigan": ["jacket","436f67","e8d0a3"],
		"Plum teacher vest": ["top","765575","e2aac4"],
	},
	"Pupil": {
		"Burgundy school vest": ["top","8b4859","f4d290"],
		"Forest school blazer": ["jacket","426b56","e9d5a6"],
	},
	Facilities.POLICE: {
		"Navy patrol uniform": ["police","3c5273","708caf"],
		"Olive field uniform": ["police","758061","b9c394"],
	},
	"Gym": {
		"Coral track jacket": ["jacket","ab4d62","ffd2b2"],
		"Mint training top": ["sport","3e8278","b9ead2"],
	},
	"Doctor": {
		"Lilac clinic coat": ["doctor","e0d8f1","9c79b2"],
		"Seafoam clinic coat": ["doctor","d6e9df","548b83"],
	},
	Facilities.MAKEUP: {
		"Peach studio apron": ["waist apron","9a575f","e1937c","ffe0c0"],
		"Lilac salon jacket": ["jacket","8864a6","f4d0ea"],
	},
	Facilities.CINEMA: {
		"Marquee red vest": ["top","9c384f","f6cc7e"],
		"Midnight usher jacket": ["jacket","30395a","d99aa5"],
	},
	Facilities.SUSHI: {
		"Indigo sushi jacket": ["jacket","425c83","e1e9f0"],
		"Wasabi prep apron": ["apron","596d45","8d9e56","e8dca7"],
	},
	Facilities.BAKERY: {
		"Honey baker apron": ["apron","a67336","c78d44","f3d99f"],
		"Blueberry baker coat": ["jacket","58688a","f6e4ce"],
	},
	Facilities.LIBRARY: {
		"Moss reading cardigan": ["jacket","64764d","e9daa9"],
		"Ink library vest": ["top","475b82","d6a88d"],
	},
	Facilities.FARM: {
		"Moss field overalls": ["overalls","617553","9aac77"],
		"Clay harvest overalls": ["overalls","a9684f","d79868"],
	},
	Facilities.POTTERY: {
		"Kiln clay apron": ["apron","985a48","b8755c","ecd2aa"],
		"Glaze studio jacket": ["jacket","536d9b","c9e2df"],
	},
	"Fast food cart": {
		"Ketchup cart apron": ["apron","923747","c65153","f8d18b"],
		"Mustard counter top": ["top","bb823b","fff0c3"],
	},
	"Grocery stand": {
		"Berry stall apron": ["apron","784361","ae6382","f4d6df"],
		"Harvest stand vest": ["top","687952","ebc57f"],
	},
	Facilities.BOBA_CART: {
		"Taro boba apron": ["apron","6e527d","a688b5","f7d6ed"],
		"Honey milk apron": ["waist apron","8b6546","ce9c52","fff0cf"],
	},
	"Shop duty": {
		"Denim shop apron": ["apron","3c5e78","567e9c","f0d6a8"],
		"Copper counter vest": ["top","936047","f0c5a0"],
	},
}

static func build_workwear(host: Node3D, parent: Node3D, role: String, style: String) -> void:
	var design: Array = WORKWEAR[role][style]
	var cloth: String = design[1]
	var trim: String = design[2]
	match design[0]:
		"apron": _apron(host,parent,cloth,trim,design[3],trim)
		"waist apron":
			_wrap(host,parent,Vector2(.37,.426),cloth,.038)
			_panel(host,parent,[Vector2(-.90,.411),Vector2(.90,.411),Vector2(1.12,.216),Vector2(-1.12,.216)],trim,.048)
			_pocket(host,parent,.39,.367,design[3],.059,.23)
			_seam(host,parent,[Vector2(-.9,.247),Vector2(0,.238),Vector2(.9,.247)],.053,.009,design[3])
		"top": _trade_top(host,parent,cloth,trim)
		"jacket":
			_wrap(host,parent,Vector2(.318,.767),trim,.017)
			_wrap(host,parent,Vector2(.306,.759),cloth,.039,Vector2(.043,.43))
			for side: float in [-1.0,1.0]:
				_sleeve(host,parent,side,cloth,true)
				_seam(host,parent,[Vector2(side*.45,.751),Vector2(side*.27,.644),Vector2(side*.076,.546)],.052,.013,trim)
				_pocket(host,parent,side*.59,.47,trim,.057,.14)
			for y: float in [.42,.48,.54]:
				_button(host,parent,.15,y,.059,.028,trim)
		"sport":
			_trade_top(host,parent,cloth,trim)
			for y: float in [.399,.432]:
				_wrap(host,parent,Vector2(y,y+.017),trim,.043)
		"doctor": _doctor(host,parent,cloth,trim)
		"police": _officer(host,parent,cloth,trim)
		"overalls": _overalls(host,parent,cloth,trim)

static func build_clothes(host: Node3D, parent: Node3D, index: int, label: String) -> void:
	match index:
		1: _apron(host, parent)
		2: _overalls(host, parent)
		3: _doctor(host, parent)
		4: _officer(host, parent)
		5: _pumpkin(host, parent)
		6: _apron(host, parent, "749782", "86ad92", "dfebc6")
		7: _trade_top(host, parent, "c086a6", "f3d5e1")
		8: _trade_top(host, parent, "f4eddc", "a74f54")
		9: _trade_top(host, parent, "b78d68", "f7db9e")
		10: _trade_top(host, parent, "7d72a5", "e1d0ef")
		11: _trade_top(host, parent, "647e9d", "efd28c")
		12: _apron(host, parent, "94666b", "a87778", "f5ceba")
		13:
			_wrap(host,parent,Vector2(.33,.77),"367553",.037)
			for side: float in [-1.0,1.0]:
				_sleeve(host,parent,side,"367553",true)
			for y: float in [.36,.73]:
				_wrap(host,parent,Vector2(y,y+.025),"efdbc0",.044)
			_button(host,parent,0,.55,.057,.116,"f3a65a")
			Art.oval(parent,_fabric_point(host,.10,.61,.071),Vector3(.056,.025,.019),"a6bd75").rotation.z = .48
		_:
			if CASUAL.has(label):
				_casual_outfit(host, parent, label)

static func _casual_outfit(host: Node3D, parent: Node3D, label: String) -> void:
	var design: Array = CASUAL[label]
	var cut: String = design[0]
	var cloth: String = design[1]
	var trim: String = design[2]
	if design.size() == 4:
		if label == "Lilac skirt set":
			_wrap(host, parent, Vector2(.225,.45), design[3], .065)
		else:
			_trousers(host, parent, Vector2(.18,.435), design[3], .033, .153)
	match cut:
		"cardigan":
			_wrap(host, parent, Vector2(.344,.768), trim, .022)
			_wrap(host, parent, Vector2(.334,.753), cloth, .041, Vector2(.065,.49))
			for side: float in [-1.0,1.0]:
				_sleeve(host, parent, side, cloth, true)
				_seam(host, parent, [Vector2(side*.47,.751),Vector2(side*.25,.654),Vector2(side*.08,.552),Vector2(side*.08,.352)], .052, .01, trim)
				_pocket(host, parent, side*.62, .486, cloth, .064, .16)
			for height: float in [.40,.46,.52]:
				_button(host, parent, .14, height, .059, .031, trim)
		"dress":
			_wrap(host, parent, Vector2(.207,.750), cloth, .058)
			_wrap(host, parent, Vector2(.399,.432), trim, .069)
			for side: float in [-1.0,1.0]:
				_panel(host, parent, [Vector2(side*.34,.744),Vector2(side*.77,.774),Vector2(side*1.06,.706),Vector2(side*.47,.677)], trim, .073)
		_:
			var long_sleeves := cut == "sweatshirt"
			_wrap(host, parent, Vector2(.354,.754), cloth, .036)
			_wrap(host, parent, Vector2(.708,.742), trim, .046)
			for side: float in [-1.0,1.0]:
				_sleeve(host, parent, side, cloth, long_sleeves)
			if long_sleeves:
				_wrap(host, parent, Vector2(.349,.402), trim, .049)

	match label:
		"Cloud tee", "Blue weekend set":
			_pocket(host, parent, .5, .592, trim, .048, .16)
		"Harbor stripes", "Bumblebee romper":
			for height: float in [.409,.487,.565]:
				_wrap(host, parent, Vector2(height,height+.053), trim, .046)
		"Strawberry dress", "Watermelon set", "Mushroom tunic", "Confetti party dress":
			var dots := ["fcdfab"]
			var size := .028
			var height := .49
			if label == "Watermelon set":
				dots = ["633e49"]
			elif label == "Mushroom tunic":
				size = .074
				height = .32
			elif label == "Confetti party dress":
				dots = ["f7da8a", "a9dec6", "f3a595", "fbe1ea"]
				size = .045
				height = .29
			for row in 2:
				for dot in 8:
					var angle := TAU * (dot + row * .5) / 8.0
					_button(host, parent, angle, height + row * .122, .075, size, dots[(dot+row)%dots.size()])
		"Starry pajamas":
			for star: Vector2 in [Vector2(-.48,.58),Vector2(.13,.53),Vector2(.6,.626),Vector2(2.6,.54),Vector2(3.5,.59)]:
				var points: Array[Vector2] = []
				for point in 10:
					var angle := PI * point / 5.0
					var radius := 1.0 if point % 2 == 0 else .43
					points.append(star + Vector2(sin(angle)*.17,cos(angle)*.056)*radius)
				_panel(host, parent, points, "f6d784", .049)
		"Rainbow jumper":
			var stripes := ["ec8d90", "f3bb83", "eddb93", "9bcba9", "a2c7eb"]
			for stripe in stripes.size():
				var path: Array[Vector2] = []
				var radius := .163 - .023 * stripe
				for point in 13:
					var angle := PI * point / 12.0
					path.append(Vector2(cos(angle)*radius*2.85,.454+sin(angle)*radius))
				_seam(host, parent, path, .061, .013, stripes[stripe])
		"Daisy dress":
			for flower: Vector2 in [Vector2(-.55,.53),Vector2(.2,.588),Vector2(.57,.491),Vector2(2.9,.55)]:
				for petal in 5:
					var angle := TAU * petal / 5.0
					_button(host, parent, flower.x+cos(angle)*.090, flower.y+sin(angle)*.032, .073, .045, "fff1d7")
				_button(host, parent, flower.x, flower.y, .083, .045, "e7b356")
		"Little dragon":
			_panel(host, parent, [Vector2(-.53,.47),Vector2(-.47,.62),Vector2(0,.677),Vector2(.47,.62),Vector2(.53,.47),Vector2(0,.424)], "d9bb79", .061)
			for height: float in [.47,.55,.63,.71]:
				var at := _fabric_point(host, PI, height, .073)
				_tapered_piece(parent, at, .008, .067, .12, "d4ab6a").rotation.x = -1.05
		"Raincloud sweater":
			for puff: Vector2 in [Vector2(-.28,.553),Vector2(-.073,.599),Vector2(.19,.555),Vector2(.34,.536),Vector2(-.12,.53)]:
				_button(host, parent, puff.x, puff.y, .063, .119, "f5eee5")
			for drop: Vector2 in [Vector2(-.25,.462),Vector2(.03,.423),Vector2(.3,.464)]:
				_button(host, parent, drop.x, drop.y, .060, .049, "c4e9ed")

static func build_stethoscope(host: Node3D, parent: Node3D) -> void:
	_seam(host,parent,[Vector2(-1.26,.80),Vector2(-.76,.72),Vector2(-.30,.63),
		Vector2(.13,.60),Vector2(.53,.70),Vector2(.84,.80)],.103,.015,"426c71")
	Clinic.duck(parent,_fabric_point(host,.53,.67,.128),.155)

static func build_extra(host: Node3D, parent: Node3D, index: int) -> void:
	match index:
		1:
			_wrap(host, parent, Vector2(0.715, 0.80), "679485", 0.046)
			_panel(host, parent, [Vector2(-0.03, 0.754), Vector2(0.25, 0.766), Vector2(0.56, 0.610), Vector2(0.33, 0.621)], "87ac8f", 0.051)
			Art.oval(parent, _fabric_point(host, 0.17, 0.754, 0.057), Vector3(0.107, 0.084, 0.075), "719d88")
		2:
			_head_band(host, parent)
			var disc := Node3D.new()
			var center: Vector3 = host.head_point(-0.081, 1.468)
			var right: Vector3 = (host.head_point(-0.076, 1.468) - center).normalized()
			var up: Vector3 = (host.head_point(-0.081, 1.473) - center).normalized()
			var normal := right.cross(up).normalized()
			disc.basis = Basis(right, normal.cross(right), normal)
			disc.position = center + normal * 0.023
			parent.add_child(disc)
			Art.oval(disc, Vector3.ZERO, Vector3(0.191, 0.169, 0.043), "799493")
			Art.oval(disc, Vector3(0, 0, 0.020), Vector3(0.155, 0.139, 0.020), "dce9df")
			Art.oval(disc, Vector3(0.007, 0.002, 0.034), Vector3(0.034, 0.032, 0.013), "6a8484")
		3:
			var cap := Node3D.new()
			cap.position = Vector3(0, 1.506, 0.081)
			cap.rotation.x = -0.072
			if host.uses_stl:
				StlFit.fit_cap(cap)
			parent.add_child(cap)
			Art.oval(cap, Vector3(0, 0.012, 0.01), Vector3(0.592, 0.129, 0.55), "293a51")
			Art.oval(cap, Vector3(0, -0.021, 0.202), Vector3(0.522, 0.047, 0.369), "28364b")
			Art.oval(cap, Vector3(0, 0.067, 0.024), Vector3(0.662, 0.159, 0.583), "42546d")
			Art.oval(cap, Vector3(0, 0.056, 0.313), Vector3(0.084, 0.078, 0.026), "e1b864")
			Art.oval(cap, Vector3(0, 0.053, 0.33), Vector3(0.043, 0.044, 0.013), "f1d68a")
		4:
			var beret := Node3D.new()
			beret.position = Vector3(0.015, 1.515, 0.093)
			beret.rotation.z = -0.16
			if host.uses_stl:
				StlFit.fit_beret(beret)
			parent.add_child(beret)
			Art.oval(beret, Vector3.ZERO, Vector3(0.481, 0.137, 0.43), "d77738")
			for side: float in [-1.0, 1.0]:
				var leaf := Art.oval(beret, Vector3(side * 0.093, 0.074, 0.052), Vector3(0.202, 0.060, 0.099), "708654")
				leaf.rotation.y = side * 0.50
			_tube(beret, PackedVector3Array([Vector3(0, 0.04, 0), Vector3(0.007, 0.106, 0), Vector3(0.051, 0.154, -0.023), Vector3(0.042, 0.196, -0.037)]), 0.032, "698052")
		5:
			var towel := Node3D.new()
			towel.position = Vector3(-0.016, 1.541, 0.098)
			towel.rotation = Vector3(-0.09, -0.23, 0.10)
			if host.uses_stl:
				StlFit.fit_towel(towel)
			parent.add_child(towel)
			var underside := _fold(towel, Vector3(0.307, 0.036, 0.192), "e4c4bd")
			underside.position = Vector3(-0.009, 0.006, 0.005)
			var top := _fold(towel, Vector3(0.358, 0.052, 0.213), "f1d5cb")
			top.position = Vector3(0.008, 0.038, -0.003)
			top.rotation.y = 0.065

		7:
			var at := Vector3(.025,1.52,.094)
			if host.uses_stl:
				at.y += .04
			Art.oval(parent,at,Vector3(.30,.10,.33),"fff0da")
			var crown := Art.oval(parent,at+Vector3(.023,.09,-.031),Vector3(.257,.23,.26),"a82f48")
			crown.rotation.z = -.29
			var tip := Art.oval(parent,at+Vector3(.115,.135,-.065),Vector3(.19,.128,.146),"a82f48")
			tip.rotation.z = -.42
			Art.oval(parent,at+Vector3(.194,.11,-.064),Vector3.ONE*.102,"fff0da")

		_:
			if index >= FIRST_HAT and index < FIRST_HAT + HATS.size():
				_build_hat(host, parent, HATS[index - FIRST_HAT])

static func _build_hat(host: Node3D, parent: Node3D, style: String) -> void:
	var hat := Node3D.new()
	hat.position = Vector3(0, 1.52, .09)
	if host.uses_stl:
		StlFit.fit_cap(hat)
	parent.add_child(hat)
	match style:
		"Straw sunhat":
			Art.oval(hat, Vector3.ZERO, Vector3(.82,.065,.72), "deb576")
			Art.oval(hat, Vector3(0,.081,0), Vector3(.43,.214,.415), "efc989")
			Art.oval(hat, Vector3(0,.053,0), Vector3(.438,.062,.424), "588778")
			Art.oval(hat, Vector3(.164,.059,.151), Vector3(.118,.07,.058), "6aa091")
		"Lavender beret":
			hat.rotation.z = -.17
			Art.oval(hat, Vector3(0,.016,0), Vector3(.47,.083,.43), "745a93")
			Art.oval(hat, Vector3(.032,.072,0), Vector3(.585,.145,.524), "ad8ecb")
			Art.oval(hat, Vector3(.048,.148,0), Vector3(.045,.052,.045), "9070b0")
		"Cherry bow":
			hat.position += Vector3(.145,-.031,.177)
			hat.rotation.z = -.14
			for side: float in [-1.0,1.0]:
				Art.oval(hat, Vector3(side*.085,.022,0), Vector3(.186,.13,.069), "be405b").rotation.z = side*.35
				Art.oval(hat, Vector3(side*.049,-.041,-.011), Vector3(.058,.107,.037), "a53050").rotation.z = side*.43
			Art.oval(hat, Vector3(0,.011,.028), Vector3(.076,.081,.062), "e26b7d")
		"Daisy crown":
			hat.transform = Transform3D.IDENTITY
			_head_band(host, hat, "5c8452")
			for side: int in range(-2,3):
				var x := side*.082
				var spot: Vector3 = host.head_point(x, 1.472) + Vector3(0,.012,.026)
				var leaf := Art.oval(hat, spot+Vector3(.041,-.018,-.009), Vector3(.104,.047,.028), "7ba05d")
				leaf.rotation.z = .48
				for petal in 5:
					var angle := TAU*petal/5.0
					var tip := spot+Vector3(cos(angle),sin(angle),0)*.031
					Art.oval(hat, tip, Vector3(.048,.033,.024), "fff2df").rotation.z = angle
				Art.oval(hat, spot+Vector3(0,0,.014), Vector3(.047,.048,.025), "e5ae50")
		"Blue bucket hat":
			hat.rotation.x = -.09
			_tapered_piece(hat, Vector3(0,-.011,0), .252, .354, .084, "5989a7")
			_tapered_piece(hat, Vector3(0,.085,0), .206, .261, .173, "6f9cb8")
			Art.oval(hat, Vector3(.108,.081,.222), Vector3(.079,.05,.022), "f4d39a").rotation.z = -.15
		"Mushroom cap":
			Art.oval(hat, Vector3(0,.023,0), Vector3(.54,.090,.48), "f2d8af")
			Art.oval(hat, Vector3(0,.097,-.012), Vector3(.58,.213,.51), "b94d59")
			for spot: Vector3 in [Vector3(-.115,.163,.143),Vector3(.111,.134,.20),Vector3(.034,.203,.014),Vector3(.193,.142,-.068),Vector3(-.115,.17,-.134)]:
				var dot := Art.oval(hat, spot, Vector3(.084,.028,.067), "fff2d8")
				dot.rotation.x = spot.z*3.8
				dot.rotation.z = -spot.x*2.2
		"Frog beanie":
			Art.oval(hat, Vector3(0,.043,0), Vector3(.51,.188,.46), "7fac68")
			Art.oval(hat, Vector3(0,.003,0), Vector3(.532,.085,.48), "648c55")
			for side: float in [-1.0,1.0]:
				var eye := Vector3(side*.145,.147,.123)
				Art.oval(hat, eye, Vector3(.151,.142,.14), "89b472")
				Art.oval(hat, eye+Vector3(0,.005,.054), Vector3(.085,.078,.041), "fff2cf")
				Art.oval(hat, eye+Vector3(0,.005,.073), Vector3(.044,.051,.026), "373f37")
		"Bee headband":
			_head_band(host, parent, "735742")
			for side: float in [-1.0,1.0]:
				var tip := Vector3(side*.209,.224,.071)
				_tube(hat, PackedVector3Array([Vector3(side*.125,-.014,.081),Vector3(side*.157,.143,.083),tip]), .013, "654a38")
				Art.oval(hat, tip, Vector3(.113,.095,.102), "f0bb4f")
				Art.oval(hat, tip, Vector3(.115,.029,.104), "77533b")
		"Party hat":
			hat.position.x = -.068
			hat.rotation.z = .15
			_tapered_piece(hat, Vector3(0,.111,0), .012, .161, .30, "bb7fa8")
			_tapered_piece(hat, Vector3(0,-.025,0), .151, .172, .035, "eed484")
			Art.oval(hat, Vector3(0,.275,0), Vector3.ONE*.088, "f4d989")
			for dot: Vector3 in [Vector3(-.074,.064,.108),Vector3(.065,.085,.093),Vector3(-.023,.173,.061)]:
				Art.oval(hat, dot, Vector3(.048,.052,.021), "f9e4ac")
		"Gold crown":
			var points := PackedVector3Array()
			for i in range(21):
				var angle := TAU*i/20.0
				points.append(Vector3(sin(angle)*.208, .064 if i % 2 == 0 else .155, cos(angle)*.194))
			_tapered_piece(hat, Vector3(0,.028,0), .211, .189, .083, "c99443")
			_tube(hat, points, .022, "edbd61")
			for i in range(1,20,2):
				Art.oval(hat, points[i], Vector3.ONE*.056, "f5d88b")
			Art.oval(hat, Vector3(0,.049,.208), Vector3(.061,.073,.035), "b64c62")

		"Chef hat":
			Art.disc(hat,Vector3(0,.082,0),Vector3(.58,.18,.49),"fbf2e1")
			Art.disc(hat,Vector3(0,.027,0),Vector3(.59,.057,.50),"eee0cb")
			for i in 7:
				var a := TAU*i/7.0
				Art.oval(hat,Vector3(.202*sin(a),.216,.167*cos(a)),Vector3(.267,.286,.245),"fff9ec")
			Art.oval(hat,Vector3(0,.272,0),Vector3(.49,.206,.43),"fff9ec")
		"Floppy sun hat":
			_hat_brim(hat,Vector2(.245,.208),Vector2(.54,.465),"e8bc74",
				func(a: float) -> float: return -.049 + .049*sin(3*a+.45) + .024*cos(a))
			Art.oval(hat,Vector3(0,.031,0),Vector3(.612,.355,.53),"e8bc74")
			Art.disc(hat,Vector3(0,.066,0),Vector3(.611,.059,.534),"be5b6a")
			for side: float in [-1.0,1.0]:
				Art.oval(hat,Vector3(.286,.062,.084+side*.048),Vector3(.073,.073,.106),"c76876").rotation.x = side*.35
			Art.oval(hat,Vector3(.321,.065,.084),Vector3(.052,.056,.051),"ac5061")
		"Propeller beanie":
			var panels := ["df6868","edbc5b","64a785","648fc0"]
			for i in panels.size():
				var start := i*PI/2-PI/4
				_hat_dome(hat,Vector3(.314,.228,.266),start,start+PI/2,panels[i])
			Art.disc(hat,Vector3(0,.011,0),Vector3(.632,.044,.536),"537b9b")
			Art.disc(hat,Vector3(0,.252,0),Vector3(.057,.079,.057),"f0ca59")
			var rotor := Node3D.new()
			rotor.position = Vector3(0,.3,0)
			rotor.rotation.y = .32
			hat.add_child(rotor)
			for side: float in [-1.0,1.0]:
				Art.oval(rotor,Vector3(side*.119,0,side*.016),Vector3(.277,.037,.118),"eabf4d").rotation.y = -.25
			Art.oval(rotor,Vector3.ZERO,Vector3(.089,.069,.089),"d96757")
		"Cowboy hat":
			_hat_brim(hat,Vector2(.25,.202),Vector2(.49,.43),"b77a50",
				func(a: float) -> float: return .142*pow(sin(a),4) - .037*cos(a))
			Art.oval(hat,Vector3(0,.082,0),Vector3(.572,.28,.488),"b77a50")
			for side: float in [-1.0,1.0]:
				Art.oval(hat,Vector3(side*.099,.157,-.015),Vector3(.321,.229,.413),"b77a50").rotation.z = side*.13
			Art.disc(hat,Vector3(0,.055,0),Vector3(.57,.049,.487),"724835")
			Art.oval(hat,Vector3(0,.055,.247),Vector3(.079,.052,.028),"edbc72")
		"Cherry trucker cap": _trucker_cap(hat,"b94e5d","e5aaa5","f9dbb2","♥")
		"Ocean trucker cap": _trucker_cap(hat,"36688b","8eb6c3","bcdfda","≈")
		"Moss trucker cap": _trucker_cap(hat,"5f7650","adc398","e6cd82","▲")
		"Grape trucker cap": _trucker_cap(hat,"76568f","bca3cd","ebbad7","◆")
		"Pirate hat":
			Art.oval(hat,Vector3(0,.093,0),Vector3(.64,.37,.53),"332c3b")
			_hat_brim(hat,Vector2(.262,.194),Vector2(.466,.355),"332c3b",
				func(a: float) -> float: return .046 + .284*pow(cos(a),4),"c39b58")
			Art.oval(hat,Vector3(0,.219,.324),Vector3(.184,.173,.067),"332c3b")
			for side: float in [-1.0,1.0]:
				Art.oval(hat,Vector3(0,.204,.355),Vector3(.116,.025,.021),"f6e9ce").rotation.z = side*.52
			Art.oval(hat,Vector3(0,.249,.357),Vector3(.094,.081,.042),"f6e9ce")
			Art.box(hat,Vector3(0,.220,.366),Vector3(.05,.034,.022),"f6e9ce")
			for side: float in [-1.0,1.0]:
				Art.oval(hat,Vector3(side*.021,.249,.379),Vector3(.019,.024,.012),"332c3b")
		"Boba tea hat":
			_tapered_piece(hat,Vector3(0,.152,0),.228,.174,.311,"d9a777")
			Art.disc(hat,Vector3(0,.314,0),Vector3(.486,.038,.486),"fff0d9")
			Art.disc(hat,Vector3(0,.332,0),Vector3(.448,.018,.448),"ead1af")
			for i in 13:
				var a := TAU*i/13.0
				var y := .048+.031*(i%3)
				var radius := lerpf(.174,.228,y/.311)
				Art.oval(hat,Vector3(radius*sin(a),y,radius*cos(a)),Vector3.ONE*.071,"583a38")
			Art.oval(hat,Vector3(0,.197,.201),Vector3(.166,.101,.035),"fff0d9")
			for side: float in [-1.0,0.0,1.0]:
				Art.oval(hat,Vector3(side*.034,.197,.220),Vector3.ONE*.023,"9c6863")
			var straw := Node3D.new()
			straw.position = Vector3(.060,.333,-.035)
			straw.rotation.z = -.31
			hat.add_child(straw)
			Art.disc(straw,Vector3(0,.096,0),Vector3(.061,.207,.061),"b77ba0")
			for y: float in [.047,.114,.173]:
				Art.disc(straw,Vector3(0,y,0),Vector3(.063,.025,.063),"fae1e2")
			Art.disc(straw,Vector3(0,.201,0),Vector3(.033,.002,.033),"704962")

static func _hat_brim(hat: Node3D, inner: Vector2, outer: Vector2, paint: String, lift: Callable, binding := "") -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 48
	var edge := PackedVector3Array()
	for i in SEGMENTS:
		var angle := TAU*i/SEGMENTS
		var rise: float = lift.call(angle)
		var direction := Vector2(sin(angle),cos(angle))
		var base := inner*direction
		var rim := outer*direction
		for point: Vector3 in [Vector3(base.x,.023,base.y),Vector3(rim.x,rise+.018,rim.y),
			Vector3(rim.x,rise-.014,rim.y),Vector3(base.x,-.012,base.y)]:
			surface.add_vertex(point)
		edge.append(Vector3(rim.x,rise+.006,rim.y))
	for i in SEGMENTS:
		var start := i*4
		var next := (i+1)%SEGMENTS*4
		for j in 4:
			var k := (j+1)%4
			for vertex: int in [start+j,next+j,start+k,start+k,next+j,next+k]:
				surface.add_index(vertex)
	surface.generate_normals()
	Art.piece(hat,surface.commit(),Vector3.ZERO,Vector3.ONE,paint)
	if not binding.is_empty():
		edge.append(edge[0])
		_tube(hat,edge,.017,binding)

static func _hat_dome(hat: Node3D, radii: Vector3, start: float, end: float, paint: String) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SLICES := 16
	const ROWS := 8
	for row in ROWS+1:
		var elevation := PI*.5*row/ROWS
		for slice in SLICES+1:
			var angle := lerpf(start,end,float(slice)/SLICES)
			var direction := Vector3(sin(angle)*cos(elevation),sin(elevation),cos(angle)*cos(elevation))
			surface.set_normal((direction/radii).normalized())
			surface.add_vertex(direction*radii)
	for row in ROWS:
		for slice in SLICES:
			var low := row*(SLICES+1)+slice
			var high := low+SLICES+1
			for vertex: int in [low,high,low+1,low+1,high,high+1]:
				surface.add_index(vertex)
	Art.piece(hat,surface.commit(),Vector3.ZERO,Vector3.ONE,paint)

static func _trucker_cap(hat: Node3D, cloth: String, mesh_color: String, patch: String, logo: String) -> void:
	var crown := Vector3(.318,.239,.274)
	_hat_dome(hat,crown,-PI/2,PI/2,"fbedd8")
	_hat_dome(hat,crown,PI/2,3*PI/2,mesh_color)
	for row in 3:
		var elevation := .22+row*.26
		for column in 11:
			var angle := PI/2+.20+column*.27+row%2*.085
			var direction := Vector3(sin(angle)*cos(elevation),sin(elevation),cos(angle)*cos(elevation))
			Art.oval(hat,direction*(crown+.002*Vector3.ONE),Vector3.ONE*.019,cloth)
	Art.disc(hat,Vector3(0,.004,0),Vector3(.64,.044,.551),cloth)
	Art.oval(hat,Vector3(0,.005,.27),Vector3(.57,.058,.425),cloth).rotation.x = .04
	Art.oval(hat,Vector3(0,.241,0),Vector3(.074,.033,.074),cloth)
	Art.oval(hat,Vector3(0,.112,.241),Vector3(.196,.113,.053),cloth)
	Art.oval(hat,Vector3(0,.112,.265),Vector3(.164,.085,.023),patch)
	var badge := Label3D.new()
	badge.text = logo
	badge.font_size = 32
	badge.pixel_size = .0025
	badge.outline_size = 0
	badge.modulate = Color(cloth)
	badge.position = Vector3(0,.112,.279)
	hat.add_child(badge)

static func _tapered_piece(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, paint: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 32
	mesh.rings = 0
	return Art.piece(parent, mesh, at, Vector3.ONE, paint)

static func _fold(parent: Node3D, size: Vector3, paint: String) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.subdivide_width = 18
	box.subdivide_height = 4
	box.subdivide_depth = 12
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var radius := minf(size.y * 0.45, 0.017)
	var inner := size * 0.5 - Vector3.ONE * radius
	for i in vertices.size():
		var core := vertices[i].clamp(-inner, inner)
		normals[i] = (vertices[i] - core).normalized()
		var rounded := core + normals[i] * radius
		var bend := 1.55 * rounded.x * rounded.x + 0.40 * rounded.z * rounded.z
		vertices[i] = rounded - Vector3.UP * bend
		normals[i] = Vector3(normals[i].x + 3.10 * rounded.x * normals[i].y,
			normals[i].y, normals[i].z + 0.80 * rounded.z * normals[i].y).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return Art.piece(parent, mesh, Vector3.ZERO, Vector3.ONE, paint)

static func _trade_top(host: Node3D, parent: Node3D, cloth: String, trim: String) -> void:
	_wrap(host,parent,Vector2(.355,.754),cloth,.033)
	for side: float in [-1.0,1.0]:
		_sleeve(host,parent,side,cloth,false)
		_panel(host,parent,[Vector2(side*.06,.725),Vector2(side*.37,.756),Vector2(side*.55,.697),Vector2(side*.19,.649)],trim,.05)
	_pocket(host,parent,.53,.55,trim,.05,.16)
	_button(host,parent,0.0,.55,.053,.038,trim)

static func _apron(host: Node3D, parent: Node3D, strap := "ac6f56", cloth := "c67f64", pocket := "eab88e", binding := "e9be92") -> void:
	_wrap(host, parent, Vector2(0.363, 0.423), strap, 0.028)
	var bib := [Vector2(-0.49, 0.686), Vector2(0.49, 0.686), Vector2(0.41, 0.437), Vector2(0.93, 0.382), Vector2(1.16, 0.208), Vector2(0.91, 0.174), Vector2(-0.91, 0.174), Vector2(-1.16, 0.208), Vector2(-0.93, 0.382), Vector2(-0.41, 0.437)]
	_panel(host, parent, bib, cloth, 0.044)
	for side: float in [-1.0, 1.0]:
		_seam(host, parent, [Vector2(side * 0.37, 0.674), Vector2(side * 0.49, 0.746), Vector2(side * 0.95, 0.783), Vector2(side * 1.72, 0.75)], 0.022, 0.021, binding)
	_pocket(host, parent, 0.0, 0.32, pocket, 0.052, 0.42)

static func _trousers(host: Node3D, parent: Node3D, heights: Vector2, paint: String, loft: float, ankle: float) -> void:
	for hip in host.legs:
		_cuffed_limb(hip, parent, paint, ankle)
	# The seat follows the actual pelvis between two individually moving legs.
	if host.uses_stl:
		heights.x = 0.205
	_wrap(host, parent, heights, paint, loft, Vector2.ZERO, false, host.uses_stl)

static func _overalls(host: Node3D, parent: Node3D, cloth := "668896", trim := "7395a1") -> void:
	_trousers(host, parent, Vector2(0.165, 0.431), cloth, 0.024, 0.144 if host.uses_stl else 0.173)
	_panel(host, parent, [Vector2(-0.65, 0.399), Vector2(-0.45, 0.636), Vector2(0.45, 0.636), Vector2(0.65, 0.399)], trim, 0.033)
	for side: float in [-1.0, 1.0]:
		_seam(host, parent, [Vector2(side * 0.345, 0.593), Vector2(side * 0.51, 0.727), Vector2(side * 0.95, 0.789), Vector2(side * 1.87, 0.746), Vector2(side * 2.57, 0.428)], 0.034, 0.027, trim)
		_button(host, parent, side * 0.36, 0.607, 0.056, 0.037, "e2bd7c")
	_pocket(host, parent, 0.0, 0.527, cloth, 0.044, 0.25)

static func _doctor(host: Node3D, parent: Node3D, cloth := "ece9dd", scrubs := "90b6b2") -> void:
	_wrap(host, parent, Vector2(0.246, 0.767), scrubs, 0.014)
	_wrap(host, parent, Vector2(0.191, 0.757), cloth, 0.037, Vector2(0.065, 0.41))
	for side: float in [-1.0, 1.0]:
		_sleeve(host, parent, side, Color(cloth).darkened(.025).to_html(false), true)
		var lapel := [Vector2(side * 0.57, 0.753), Vector2(side * 0.23, 0.772), Vector2(side * 0.08, 0.513), Vector2(side * 0.52, 0.639), Vector2(side * 0.39, 0.663), Vector2(side * 0.67, 0.683)]
		_panel(host, parent, lapel, "fffaf0", 0.053)
		_pocket(host, parent, side * 0.625, 0.362, "dedfd7", 0.050, 0.15)
	_button(host, parent, 0.14, 0.460, 0.052, 0.026, "a9b4ae")
	_button(host, parent, 0.13, 0.390, 0.052, 0.026, "a9b4ae")
	_seam(host, parent, [Vector2(-0.66, 0.754), Vector2(-0.63, 0.684), Vector2(-0.53, 0.593), Vector2(-0.33, 0.580), Vector2(-0.25, 0.623), Vector2(-0.27, 0.727)], 0.068, 0.010, "425b5c")
	_seam(host, parent, [Vector2(-0.44, 0.574), Vector2(-0.38, 0.511), Vector2(-0.17, 0.489)], 0.069, 0.009, "425b5c")
	_button(host, parent, -0.155, 0.491, 0.073, 0.064, "637c7c")
	_button(host, parent, -0.155, 0.491, 0.085, 0.043, "bdd0c5")

static func _officer(host: Node3D, parent: Node3D, cloth := "84a9be", trim := "acd0d8") -> void:
	var shaded := Color(cloth).darkened(.075).to_html(false)
	_trousers(host, parent, Vector2(0.164, 0.409), "374963", 0.022, 0.113 if host.uses_stl else 0.150)
	_wrap(host, parent, Vector2(0.366, 0.756), cloth, 0.028)
	_wrap(host, parent, Vector2(0.352, 0.417), "3a4554", 0.048)
	_panel(host, parent, [Vector2(-0.142, 0.406), Vector2(0.142, 0.406), Vector2(0.142, 0.365), Vector2(-0.142, 0.365)], "e7c881", 0.058)
	for side: float in [-1.0, 1.0]:
		_sleeve(host, parent, side, shaded, false)
		_panel(host, parent, [Vector2(side * 0.05, 0.722), Vector2(side * 0.36, 0.758), Vector2(side * 0.54, 0.702), Vector2(side * 0.22, 0.665)], trim, 0.043)
		_pocket(host, parent, side * 0.53, 0.56, shaded, 0.041, 0.145)
	_panel(host, parent, [Vector2(-0.083, 0.729), Vector2(0.083, 0.729), Vector2(0.049, 0.680), Vector2(0.103, 0.526), Vector2(0, 0.489), Vector2(-0.103, 0.526), Vector2(-0.049, 0.680)], "354961", 0.052)
	_panel(host, parent, [Vector2(0.34, 0.643), Vector2(0.47, 0.663), Vector2(0.6, 0.643), Vector2(0.578, 0.595), Vector2(0.468, 0.568), Vector2(0.358, 0.595)], "ddba72", 0.053)
	_button(host, parent, 0.47, 0.625, 0.059, 0.030, "f4d89c")

# The sleeve uses the foreleg's actual rest mesh. Its cuff follows the foreleg
# joint as the resident walks and sits, and leaves the wrist and digits free.
static var fabric_shader: Shader

static func _sleeve(host: Node3D, garment: Node3D, side: float, paint: String, long_sleeve: bool) -> void:
	var cut := 0.468 if long_sleeve else 0.559
	if host.uses_stl:
		cut = 0.431 if long_sleeve else 0.586
	_cuffed_limb(host.arms[0 if side < 0 else 1], garment, paint, cut)

static func _cuffed_limb(joint: Node3D, garment: Node3D, paint: String, cut: float) -> void:
	if fabric_shader == null:
		fabric_shader = Shader.new()
		fabric_shader.code = """
shader_type spatial;
uniform vec4 fabric : source_color;
uniform float cuff_height;
varying float above_cuff;
void vertex() {
	above_cuff = VERTEX.y - cuff_height;
	float folded_edge = 1.0 - smoothstep(0.0, 0.025, abs(above_cuff - 0.013));
	VERTEX += NORMAL * (0.013 + 0.009 * folded_edge);
}
void fragment() {
	if (above_cuff < 0.0) { discard; }
	float edging = 1.0 - smoothstep(0.015, 0.021, above_cuff);
	ALBEDO = fabric.rgb * mix(1.0, 0.84, edging);
	ROUGHNESS = 0.94;
	SPECULAR = 0.22;
}
"""
	var material := ShaderMaterial.new()
	material.shader = fabric_shader
	material.set_shader_parameter("fabric", Color(paint))
	material.set_shader_parameter("cuff_height", cut)
	var limb: MeshInstance3D = joint.get_child(0).get_child(0)
	var fabric := MeshInstance3D.new()
	fabric.mesh = limb.mesh
	fabric.material_override = material
	limb.add_child(fabric)
	garment.tree_exiting.connect(fabric.queue_free, CONNECT_ONE_SHOT)

static func _pumpkin(host: Node3D, parent: Node3D) -> void:
	_wrap(host, parent, Vector2(PUMPKIN_HEM, PUMPKIN_NECK), "db843d", 0.0, Vector2.ZERO, true)
	for side: float in [-1.0, 1.0]:
		var eye := side * 0.27
		_panel(host, parent, [Vector2(eye - 0.133, 0.474), Vector2(eye + 0.133, 0.474), Vector2(eye, 0.584)], "6b4432", 0.008, true)
	var grin := [Vector2(-0.402, 0.401), Vector2(-0.18, 0.369), Vector2(-0.179, 0.336), Vector2(-0.09, 0.336), Vector2(-0.082, 0.363), Vector2(0.181, 0.364), Vector2(0.401, 0.401), Vector2(0.305, 0.321), Vector2(0.14, 0.287), Vector2(-0.14, 0.287), Vector2(-0.305, 0.321)]
	_panel(host, parent, grin, "6b4432", 0.008, true)
	for leaf in 9:
		var a := TAU * leaf / 9
		_panel(host, parent, [Vector2(a - PI / 9, 0.754), Vector2(a - PI / 9, 0.729), Vector2(a - 0.19, 0.720),
			Vector2(a + 0.08, 0.650), Vector2(a + 0.23, 0.719), Vector2(a + PI / 9, 0.729), Vector2(a + PI / 9, 0.754)], "81915c" if leaf % 2 else "779154", 0.027, true)

static func _pumpkin_loft(host: Node3D, angle: float, height: float) -> float:
	var progress := clampf(inverse_lerp(PUMPKIN_HEM, PUMPKIN_NECK, height), 0.0, 1.0)
	var puff := pow(maxf(0.0, sin(PI * progress)), 0.7)
	if host.uses_stl:
		# Build deep gores across the front and back, with less stuffing just under the arms.
		var lobe := 0.79 + 0.21 * cos(8.0 * angle)
		var underarm := smoothstep(0.80, 0.99, absf(sin(angle)))
		return 0.017 + puff * lobe * (0.199 - 0.129 * underarm)
	var ribs := 0.80 + 0.20 * cos(8.0 * angle)
	var arm_clearance := smoothstep(0.35, 0.84, absf(sin(angle))) * smoothstep(-0.20, 0.52, cos(angle))
	return 0.020 + puff * ribs * (0.119 - 0.081 * arm_clearance)

static func _fabric_point(host: Node3D, angle: float, height: float, lift: float, fitted_seat := false) -> Vector3:
	if host.uses_stl:
		return StlFit.fabric_point(host, angle, height, lift, fitted_seat)
	return host._surface(angle, height, lift)

# Tailoring coordinates use angle around the animal and height from the ground.
static func _wrap(host: Node3D, parent: Node3D, heights: Vector2, paint: String, loft: float, gap := Vector2.ZERO, pumpkin := false, fitted_seat := false) -> void:
	const COLUMNS := 64
	const ROWS := 16
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(ROWS + 1):
		var v := float(row) / ROWS
		var y := lerpf(heights.x, heights.y, v)
		var opening := lerpf(gap.x, gap.y, smoothstep(0.47, 1.0, v))
		for col in range(COLUMNS + 1):
			var a := lerpf(opening, TAU - opening, float(col) / COLUMNS)
			var edge := minf(1.0, minf(v, 1.0 - v) * 28.0)
			var distance := lerpf(0.007, loft, edge)
			if pumpkin:
				distance = _pumpkin_loft(host, a, y)
			surface.add_vertex(_fabric_point(host, a, y, distance, fitted_seat))
	for row in ROWS:
		for col in COLUMNS:
			var lower := row * (COLUMNS + 1) + col
			var upper := lower + COLUMNS + 1
			for index: int in [lower, upper, lower + 1, lower + 1, upper, upper + 1]:
				surface.add_index(index)
	surface.generate_normals()
	Art.piece(parent, surface.commit(), Vector3.ZERO, Vector3.ONE, paint)

static func _panel(host: Node3D, parent: Node3D, outline: Array, paint: String, lift: float, pumpkin := false) -> void:
	var polygon := PackedVector2Array(outline)
	var indices := Geometry2D.triangulate_polygon(polygon)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Smaller triangles follow the belly even across wide lapels and the apron.
	for i in range(0, indices.size(), 3):
		var a := polygon[indices[i]]
		var b := polygon[indices[i + 2]]
		var c := polygon[indices[i + 1]]
		_panel_triangle(host, surface, a, b, c, lift, pumpkin, 2)
	surface.index()
	surface.generate_normals()
	Art.piece(parent, surface.commit(), Vector3.ZERO, Vector3.ONE, paint)

static func _panel_triangle(host: Node3D, surface: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, lift: float, pumpkin: bool, depth: int) -> void:
	if depth > 0:
		var ab := (a + b) * 0.5
		var bc := (b + c) * 0.5
		var ca := (c + a) * 0.5
		_panel_triangle(host, surface, a, ab, ca, lift, pumpkin, depth - 1)
		_panel_triangle(host, surface, ab, b, bc, lift, pumpkin, depth - 1)
		_panel_triangle(host, surface, ca, bc, c, lift, pumpkin, depth - 1)
		_panel_triangle(host, surface, ab, bc, ca, lift, pumpkin, depth - 1)
	else:
		for point: Vector2 in [a, b, c]:
			var distance := lift + (_pumpkin_loft(host, point.x, point.y) if pumpkin else 0.0)
			surface.add_vertex(_fabric_point(host, point.x, point.y, distance))

static func _pocket(host: Node3D, parent: Node3D, angle: float, height: float, paint: String, lift: float, width: float) -> void:
	_panel(host, parent, [Vector2(angle - width, height), Vector2(angle + width, height), Vector2(angle + width * 0.88, height - 0.077), Vector2(angle, height - 0.097), Vector2(angle - width * 0.88, height - 0.077)], paint, lift)

static func _button(host: Node3D, parent: Node3D, angle: float, height: float, lift: float, diameter: float, paint: String) -> void:
	var button := Art.oval(parent, _fabric_point(host, angle, height, lift), Vector3(diameter, diameter, diameter * 0.48), paint)
	button.rotation.y = angle

static func _seam(host: Node3D, parent: Node3D, path: Array, lift: float, radius: float, paint: String) -> void:
	var points := PackedVector3Array()
	for point: Vector2 in path:
		points.append(_fabric_point(host, point.x, point.y, lift))
	_tube(parent, points, radius, paint)

static func _head_band(host: Node3D, parent: Node3D, paint := "67817d") -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 48
	for row in 4:
		var y := 1.455 + row * 0.012
		var polar := sqrt(1.0 - pow((y - 1.187) / 0.366, 2))
		var padding := 0.013 if row == 1 or row == 2 else 0.007
		for column in range(SIDES + 1):
			var a := TAU * column / SIDES
			if host.uses_stl:
				surface.add_vertex(host.stl_surface(a, y, padding))
			else:
				surface.add_vertex(Vector3(sin(a) * (0.419 * polar + padding), y,
					0.028 + cos(a) * (0.386 * polar + padding)))
	for row in 3:
		for column in SIDES:
			var base := row * (SIDES + 1) + column
			var upper := base + SIDES + 1
			for index: int in [base, upper, base + 1, base + 1, upper, upper + 1]:
				surface.add_index(index)
	surface.generate_normals()
	Art.piece(parent, surface.commit(), Vector3.ZERO, Vector3.ONE, paint)

static func _tube(parent: Node3D, knots: PackedVector3Array, radius: float, paint: String) -> void:
	var path := PackedVector3Array()
	for i in range(knots.size() - 1):
		for step in 5:
			path.append(knots[i].cubic_interpolate(knots[i + 1], knots[maxi(0, i - 1)], knots[mini(knots.size() - 1, i + 2)], step / 5.0))
	path.append(knots[-1])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 8
	for i in path.size():
		var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]).normalized()
		var right := tangent.cross(Vector3.FORWARD).normalized()
		var up := tangent.cross(right)
		for side in SIDES:
			var a := TAU * side / SIDES
			var normal := right * cos(a) + up * sin(a)
			surface.set_normal(normal)
			surface.add_vertex(path[i] + normal * radius)
	for i in range(path.size() - 1):
		for side in SIDES:
			var base := i * SIDES
			var next := (side + 1) % SIDES
			for index: int in [base + side, base + SIDES + side, base + next, base + next, base + SIDES + side, base + SIDES + next]:
				surface.add_index(index)
	Art.piece(parent, surface.commit(), Vector3.ZERO, Vector3.ONE, paint)
