extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const MINT := "83c8a6"
const GREEN := "39766a"
const CREAM := "fff0c8"
const PEACH := "f4a188"

static func roller_door(parent: Node3D, section: int) -> void:
	var sides := [-1,1] if section < 0 else [-1 if section == 0 else 1]
	for x: int in sides:
		Art.box(parent,Vector3(x*.367,.54,0),Vector3(.065,1.08,.15),GREEN)
	Art.box(parent,Vector3(0,1.085,0),Vector3(.8,.15,.18),GREEN)
	var curtain := Node3D.new()
	curtain.name = "Curtain"
	curtain.position.y = 1.04
	parent.add_child(curtain)
	var width := .69 if section < 0 else .748
	var center := 0.0 if section < 0 else (.026 if section == 0 else -.026)
	for row in 12:
		var at := Vector3(center,-.047-.086*row,0)
		Art.box(curtain,at,Vector3(width,.083,.058),MINT if row%2 == 0 else "70af96")
		Art.box(curtain,at+Vector3.UP*.031,Vector3(width,.012,.065),"a7d9b8")
	Art.box(curtain,Vector3(center,-.97,0),Vector3(width,.045,.075),CREAM)
	for side in [-1,1]:
		if section != 1:
			var sign_ := Label3D.new()
			sign_.text = "RECYCLING"
			sign_.font_size = 48
			sign_.pixel_size = .0021 if section == 0 else .00165
			sign_.outline_size = 0
			sign_.modulate = Color(CREAM)
			sign_.position = Vector3(.40 if section == 0 else 0.0,1.088,.095*side)
			sign_.rotation.y = PI if side < 0 else 0.0
			parent.add_child(sign_)
		for x: int in sides:
			Art.oval(parent,Vector3(x*.34,1.083,.098*side),Vector3(.061,.061,.045),"ffcb7f")

static func compost_machine(parent: Node3D) -> void:
	Art.box(parent,Vector3(0,.075,0),Vector3(.61,.15,.55),GREEN)
	Art.oval(parent,Vector3(0,.43,-.02),Vector3(.66,.74,.57),MINT)
	Art.box(parent,Vector3(0,.40,.20),Vector3(.53,.53,.15),MINT)
	Art.disc(parent,Vector3(0,.44,.28),Vector3(.33,.053,.33),GREEN).rotation.x = PI/2
	Art.disc(parent,Vector3(0,.44,.313),Vector3(.24,.025,.24),"a5d3cb").rotation.x = PI/2
	Art.box(parent,Vector3(0,.15,.26),Vector3(.29,.12,.18),CREAM)
	for x in [-.18,-.03,.12]:
		Art.oval(parent,Vector3(x,.66,.276),Vector3(.055,.055,.038),PEACH if x < 0 else CREAM)
	Art.disc(parent,Vector3(.17,1.04,-.14),Vector3(.165,.78,.165),GREEN)
	Art.disc(parent,Vector3(.17,1.43,-.14),Vector3(.24,.088,.24),MINT)
	Art.disc(parent,Vector3(.17,1.475,-.14),Vector3(.146,.012,.146),"294842")
	var bay := Node3D.new()
	bay.name = "CompostBay"
	parent.add_child(bay)
	Art.box(bay,Vector3(0,.035,.32),Vector3(.58,.07,.36),"896351")
	Art.box(bay,Vector3(0,.078,.49),Vector3(.58,.08,.035),"b88660")
	for side in [-1,1]:
		Art.box(bay,Vector3(side*.275,.078,.34),Vector3(.035,.08,.30),"b88660")
	var pile := Node3D.new()
	pile.name = "CompostPile"
	pile.position = Vector3(0,.072,.34)
	bay.add_child(pile)
	compost(pile)
	pile.hide()

static func kart(parent: Node3D) -> Node3D:
	var truck := Node3D.new()
	truck.name = "RecyclingKart"
	parent.add_child(truck)
	Art.oval(truck,Vector3(0,.125,.012),Vector3(.53,.185,.77),GREEN)
	Art.box(truck,Vector3(0,.19,.02),Vector3(.46,.08,.61),MINT)
	# The open cab leaves the collector and the load visible from town view.
	Art.oval(truck,Vector3(0,.222,.246),Vector3(.49,.275,.26),MINT)
	Art.oval(truck,Vector3(0,.204,.357),Vector3(.29,.127,.082),CREAM)
	Art.oval(truck,Vector3(0,.23,.397),Vector3(.064,.034,.015),"5b4944")
	Art.oval(truck,Vector3(0,.191,.394),Vector3(.035,.013,.016),"5b4944")
	Art.oval(truck,Vector3(0,.124,.361),Vector3(.47,.049,.082),CREAM)
	Art.box(truck,Vector3(0,.244,.025),Vector3(.224,.12,.09),"dba477")
	Art.box(truck,Vector3(0,.348,-.011),Vector3(.22,.154,.052),"dba477")
	Art.disc(truck,Vector3(0,.392,.196),Vector3(.115,.023,.115),GREEN).rotation.x = -.47
	for side in [-1,1]:
		Art.oval(truck,Vector3(side*.163,.235,.349),Vector3(.111,.095,.053),GREEN)
		Art.oval(truck,Vector3(side*.163,.235,.378),Vector3(.077,.070,.024),CREAM)
		Art.oval(truck,Vector3(side*.101,.203,.393),Vector3(.041,.021,.016),PEACH)
		Art.box(truck,Vector3(side*.213,.328,.18),Vector3(.075,.028,.027),GREEN)
		Art.oval(truck,Vector3(side*.255,.351,.18),Vector3(.073,.101,.057),CREAM).rotation.z = -.32*side
		Art.oval(truck,Vector3(side*.255,.351,.148),Vector3(.047,.066,.017),PEACH).rotation.z = -.32*side
		Art.box(truck,Vector3(side*.203,.28,-.185),Vector3(.069,.14,.296),MINT)
		Art.box(truck,Vector3(side*.215,.343,-.185),Vector3(.063,.024,.305),CREAM)
		Art.oval(truck,Vector3(side*.24,.278,-.197),Vector3(.009,.061,.109),GREEN)
		for i in 5:
			var angle := i*TAU/5
			var petal := Vector3(side*.247,.278+cos(angle)*.018,-.197+sin(angle)*.018)
			Art.oval(truck,petal,Vector3(.012,.019,.019),CREAM)
		Art.oval(truck,Vector3(side*.254,.278,-.197),Vector3(.012,.019,.019),PEACH)
		for z in [-.235,.235]:
			Art.oval(truck,Vector3(side*.21,.133,z),Vector3(.143,.255,.251),MINT)
			add_wheel(truck,side,z)
	Art.box(truck,Vector3(0,.235,-.182),Vector3(.37,.052,.28),GREEN)
	var tailgate := Node3D.new()
	tailgate.name = "Tailgate"
	tailgate.position = Vector3(0,.243,-.333)
	truck.add_child(tailgate)
	Art.box(tailgate,Vector3.UP*.053,Vector3(.432,.112,.055),MINT)
	Art.box(tailgate,Vector3(0,.103,0),Vector3(.432,.020,.065),CREAM)
	for x in [-.166,.166]:
		Art.oval(tailgate,Vector3(x,.055,-.029),Vector3(.064,.042,.025),PEACH)
	leaf(tailgate,Vector3(0,.062,-.031),.6)
	var cargo := Node3D.new()
	cargo.name = "Cargo"
	truck.add_child(cargo)
	return truck

static func trailer(truck: Node3D) -> Node3D:
	Art.box(truck,Vector3(0,.15,-.38),Vector3(.062,.05,.20),GREEN)
	Art.oval(truck,Vector3(0,.184,-.45),Vector3(.082,.057,.082),CREAM)
	var wagon := Node3D.new()
	wagon.name = "TrashTrailer"
	wagon.position.z = -.66
	truck.add_child(wagon)
	Art.box(wagon,Vector3(0,.15,0),Vector3(.064,.045,.41),GREEN)
	Art.oval(wagon,Vector3(0,.153,-.025),Vector3(.49,.150,.50),GREEN)
	Art.box(wagon,Vector3(0,.233,0),Vector3(.418,.043,.462),GREEN)
	Art.box(wagon,Vector3(0,.287,.216),Vector3(.48,.148,.054),MINT)
	Art.box(wagon,Vector3(0,.364,.216),Vector3(.487,.035,.062),CREAM)
	for side in [-1,1]:
		Art.box(wagon,Vector3(side*.218,.288,0),Vector3(.059,.15,.43),MINT)
		Art.box(wagon,Vector3(side*.237,.365,0),Vector3(.059,.035,.48),CREAM)
		Art.oval(wagon,Vector3(side*.248,.287,0),Vector3(.025,.121,.195),GREEN)
		Art.oval(wagon,Vector3(side*.262,.291,-.017),Vector3(.014,.055,.101),CREAM).rotation.x = .4
		Art.oval(wagon,Vector3(side*.264,.287,.031),Vector3(.015,.046,.084),CREAM).rotation.x = -.51
		Art.oval(wagon,Vector3(side*.229,.129,-.015),Vector3(.145,.230,.257),MINT)
		add_wheel(wagon,side,-.015)
	var tailgate := Node3D.new()
	tailgate.name = "Tailgate"
	tailgate.position = Vector3(0,.231,-.224)
	wagon.add_child(tailgate)
	Art.box(tailgate,Vector3.UP*.059,Vector3(.48,.127,.054),MINT)
	Art.box(tailgate,Vector3.UP*.127,Vector3(.481,.029,.063),CREAM)
	for x in [-.18,.18]:
		Art.oval(tailgate,Vector3(x,.065,-.033),Vector3(.069,.048,.024),PEACH)
	leaf(tailgate,Vector3(0,.061,-.031),.64)
	var cargo := Node3D.new()
	cargo.name = "Cargo"
	wagon.add_child(cargo)
	return wagon

static func add_wheel(parent: Node3D, side: int, z: float) -> void:
	var wheel := Node3D.new()
	wheel.position = Vector3(side*.235,.098,z)
	wheel.add_to_group("recycling_wheel")
	parent.add_child(wheel)
	Art.disc(wheel,Vector3.ZERO,Vector3(.196,.052,.196),"464459").rotation.z = PI/2
	Art.disc(wheel,Vector3(side*.052,0,0),Vector3(.121,.009,.121),CREAM).rotation.z = PI/2
	Art.disc(wheel,Vector3(side*.061,0,0),Vector3(.054,.008,.054),PEACH).rotation.z = PI/2
	for i in 3:
		var at := Vector3(.062*side,cos(i*TAU/3)*.041,sin(i*TAU/3)*.041)
		Art.oval(wheel,at,Vector3(.014,.014,.014),"be865a")

static func leaf(parent: Node3D, at: Vector3, size: float) -> void:
	Art.oval(parent,at,Vector3(.089,.143,.018)*size,GREEN).rotation.z = -.48
	Art.box(parent,at+Vector3(0,0,-.01)*size,Vector3(.01,.111,.012)*size,"b8db9a").rotation.z = -.48

static func rubbish_bag(parent: Node3D, at: Vector3, size := 1.0) -> Node3D:
	var bag := Node3D.new()
	bag.position = at
	bag.scale = Vector3.ONE*size
	parent.add_child(bag)
	Art.oval(bag,Vector3(0,.112,0),Vector3(.234,.222,.198),"55526a")
	Art.oval(bag,Vector3(-.055,.084,.022),Vector3(.135,.139,.15),"5e5a73")
	Art.oval(bag,Vector3(.011,.223,0),Vector3(.083,.058,.067),"746d86")
	Art.box(bag,Vector3(.012,.206,0),Vector3(.089,.025,.029),PEACH).rotation.z = -.24
	return bag

static func compost_bin(parent: Node3D) -> Node3D:
	var bin_ := Node3D.new()
	bin_.name = "CompostBin"
	parent.add_child(bin_)
	Art.box(bin_,Vector3(0,.052,0),Vector3(.52,.104,.38),"896351")
	for side in [-1,1]:
		Art.box(bin_,Vector3(side*.243,.136,0),Vector3(.041,.17,.38),"b88660")
		for z in [-.155,.155]:
			Art.box(bin_,Vector3(side*.245,.135,z),Vector3(.056,.23,.053),"93634c")
	Art.box(bin_,Vector3(0,.160,-.169),Vector3(.51,.17,.04),"b88660")
	Art.box(bin_,Vector3(0,.102,.169),Vector3(.51,.09,.04),"b88660")
	var pile := Node3D.new()
	pile.name = "CompostPile"
	pile.position.y = .105
	bin_.add_child(pile)
	compost(pile)
	return bin_

static func compost(parent: Node3D) -> void:
	Art.oval(parent,Vector3(0,.061,0),Vector3(.50,.12,.26),"7b4e39")
	Art.oval(parent,Vector3(-.06,.10,.009),Vector3(.33,.16,.225),"956346").rotation.z = .19
	Art.oval(parent,Vector3(.10,.072,-.012),Vector3(.30,.129,.215),"885239")
	for i in 11:
		var angle := i*2.4
		var fleck := Vector3(cos(angle)*.20,.09+float(i%4)*.018,sin(angle)*.102)
		Art.oval(parent,fleck,Vector3(.048,.024,.025),["c59161","a98055","7e8952"][i%3]).rotation.y = angle

static func wheelbarrow(parent: Node3D) -> Node3D:
	var cart := Node3D.new()
	cart.name = "CompostWheelbarrow"
	parent.add_child(cart)
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position = Vector3(0,.13,.22)
	cart.add_child(wheel)
	Art.disc(wheel,Vector3.ZERO,Vector3(.24,.076,.24),"464459").rotation.z = PI/2
	for side in [-1,1]:
		Art.disc(wheel,Vector3(side*.043,0,0),Vector3(.126,.012,.126),CREAM).rotation.z = PI/2
		Art.oval(wheel,Vector3(side*.052,.035,0),Vector3(.019,.035,.025),PEACH)
	var tray := Node3D.new()
	tray.name = "Tray"
	tray.position = wheel.position
	cart.add_child(tray)
	Art.box(tray,Vector3(0,.115,-.218),Vector3(.32,.039,.37),GREEN)
	for side in [-1,1]:
		Art.box(tray,Vector3(side*.17,.167,-.218),Vector3(.036,.11,.40),MINT).rotation.z = -side*.23
		Art.box(tray,Vector3(side*.113,.086,-.29),Vector3(.033,.036,.66),"c38e68").rotation.x = .23
		Art.box(tray,Vector3(side*.113,-.01,-.35),Vector3(.033,.22,.035),GREEN).rotation.x = -.24
		Art.oval(tray,Vector3(side*.113,.158,-.62),Vector3(.047,.047,.13),CREAM)
	for side in [-1,1]:
		Art.box(tray,Vector3(0,.168,-.218+side*.19),Vector3(.36,.105,.038),MINT).rotation.x = side*.23
	var load_ := Node3D.new()
	load_.name = "Load"
	load_.position = Vector3(0,.135,-.218)
	load_.scale = Vector3(.61,.68,1.17)
	tray.add_child(load_)
	compost(load_)
	load_.hide()
	return cart
