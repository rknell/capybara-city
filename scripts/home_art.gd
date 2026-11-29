extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const FacilityArt = preload("res://scripts/facility_art.gd")
const Kitchen = preload("res://scripts/kitchen_art.gd")
const COUNTER_HEIGHT := .61

static var cylinder := CylinderMesh.new()

static func _static_init() -> void:
	cylinder.height = 1.0
	cylinder.radial_segments = 24
	cylinder.rings = 1

static func disc(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return Art.piece(parent,cylinder,at,size,color)

static func draw(parent: Node3D, item: String, placed: bool, connections := []) -> void:
	match item:
		var table when table in Facilities.TABLE_VARIANTS:
			draw_table(parent,table)
		var chair when chair in Facilities.CHAIR_VARIANTS:
			draw_chair(parent,chair)
		var tub when tub in Facilities.BATHTUBS:
			draw_tub(parent,Facilities.BATHTUBS.find(tub))
		var counter when counter in Facilities.COUNTERS:
			draw_counter(parent,Facilities.COUNTERS.find(counter),connections)
		var sink when sink in Facilities.SINKS:
			draw_sink(parent,Facilities.SINKS.find(sink))
		var couch when couch in Facilities.COUCHES:
			draw_couch(parent,Facilities.COUCHES.find(couch))
		var appliance when appliance in Facilities.KITCHEN_APPLIANCES:
			Kitchen.draw(parent,appliance)
		Facilities.WASHER, Facilities.DRYER:
			draw_laundry_appliance(parent,item == Facilities.DRYER)
		var wardrobe when wardrobe in Facilities.WARDROBES:
			draw_wardrobe(parent,Facilities.WARDROBES.find(wardrobe))
		var tv when tv in Facilities.TVS:
			draw_tv(parent,Facilities.TVS.find(tv))
		"Retro fridge":
			Art.box(parent,Vector3(0,.57,-.025),Vector3(.62,1.06,.52),"a34b42")
			disc(parent,Vector3(0,1.09,-.025),Vector3(.62,.15,.52),"a34b42")
			Art.box(parent,Vector3(0,.47,.24),Vector3(.59,.78,.10),"e47e68")
			Art.box(parent,Vector3(0,.99,.24),Vector3(.59,.22,.10),"e47e68")
			for y in [.76,.96]:
				Art.oval(parent,Vector3(.10,y,.30),Vector3(.28,.065,.075),"fff2d6")
			Art.box(parent,Vector3(0,.047,0),Vector3(.56,.085,.48),"665255")
		"Futuristic fridge":
			Art.box(parent,Vector3(0,.59,-.02),Vector3(.64,1.18,.54),"434763")
			for x in [-.151,.151]:
				Art.box(parent,Vector3(x,.62,.255),Vector3(.275,1.02,.085),"75829e")
			Art.box(parent,Vector3(0,.60,.299),Vector3(.015,1.0,.01),"a4eced")
			Art.box(parent,Vector3(.14,.79,.302),Vector3(.16,.23,.016),"293246")
			for y in [.76,.81,.86]:
				Art.box(parent,Vector3(.14,y,.313),Vector3(.095,.018,.008),"8ce5e6")
		"Glass-door fridge":
			Art.box(parent,Vector3(0,.57,0),Vector3(.64,1.14,.59),"33585f")
			Art.box(parent,Vector3(0,.64,.303),Vector3(.53,.86,.016),"579497")
			for y in [.34,.57,.80]:
				Art.box(parent,Vector3(0,y,.319),Vector3(.48,.025,.018),"afe1d9")
				for x in [-.16,0,.16]:
					Art.box(parent,Vector3(x,y+.075,.328),Vector3(.085,.12,.018),"b7d6ae" if x == 0 else "ddad83")
		"Country fridge":
			Art.box(parent,Vector3(0,.56,0),Vector3(.65,1.12,.59),"738466")
			for y in [.33,.83]:
				Art.box(parent,Vector3(0,y,.305),Vector3(.54,.44,.038),"9aa780")
				Art.box(parent,Vector3(0,y,.328),Vector3(.44,.34,.018),"859778")
				Art.oval(parent,Vector3(.18,y+.12,.357),Vector3(.065,.065,.057),"e6bb7d")
		var light when light in Facilities.LAMPS + Facilities.LIGHTS:
			draw_light(parent,light,placed)

static func draw_table(parent: Node3D, item: String) -> void:
	var top: float = Facilities.TABLETOP_HEIGHTS["Table"]
	match item:
		"Round oak table":
			disc(parent,Vector3(0,.041,0),Vector3(.42,.082,.42),"9c6446")
			disc(parent,Vector3(0,.29,0),Vector3(.13,.55,.13),"ad7651")
			disc(parent,Vector3(0,top-.045,0),Vector3(.68,.09,.68),"d6a473")
		"Farmhouse table":
			for x in [-.25,.25]:
				for z in [-.21,.21]:
					Art.box(parent,Vector3(x,.28,z),Vector3(.085,.56,.085),"ece1c9")
				Art.box(parent,Vector3(x,.16,0),Vector3(.07,.065,.44),"ece1c9")
			Art.box(parent,Vector3(0,.16,0),Vector3(.48,.065,.075),"ece1c9")
			for z in [-.213,0.0,.213]:
				Art.box(parent,Vector3(0,top-.035,z),Vector3(.72,.07,.21),"af7958")
		"Terrazzo table":
			for x in [-.21,.21]:
				Art.box(parent,Vector3(x,.28,0),Vector3(.13,.56,.39),"b97f71")
			disc(parent,Vector3(0,top-.04,0),Vector3(.69,.08,.55),"f2e1d0")
			var chips := [Vector2(-.20,-.07),Vector2(-.11,.14),Vector2(-.07,-.15),
				Vector2(.06,.08),Vector2(.12,-.10),Vector2(.23,.04),Vector2(.02,-.18)]
			for i in chips.size():
				var chip: Vector2 = chips[i]
				var color: String = ["cd8d7b","819e91","c5a16c"][i%3]
				Art.box(parent,Vector3(chip.x,top,chip.y),Vector3(.057,.002,.037),color).rotation.y = i*.49
		"Bistro table":
			disc(parent,Vector3(0,.034,0),Vector3(.37,.068,.37),"405a53")
			disc(parent,Vector3(0,.30,0),Vector3(.072,.53,.072),"405a53")
			disc(parent,Vector3(0,top-.04,0),Vector3(.62,.066,.62),"bd9252")
			disc(parent,Vector3(0,top-.014,0),Vector3(.58,.028,.58),"739d88")
		"Glass-top table":
			for x in [-.25,.25]:
				for z in [-.19,.19]:
					Art.box(parent,Vector3(x,.29,z),Vector3(.047,.58,.047),"617682")
				Art.box(parent,Vector3(x,.547,0),Vector3(.048,.047,.44),"617682")
			var glass := Art.box(parent,Vector3(0,top-.023,0),Vector3(.69,.046,.56),"a9d6d8")
			var material := Art.material("a9d6d8").duplicate() as StandardMaterial3D
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color.a = .58
			material.roughness = .24
			glass.material_override = material

static func draw_chair(parent: Node3D, item: String) -> void:
	var style := Facilities.CHAIR_VARIANTS.find(item)
	var frame: String = ["a97249","b58757","825953","435e54","a68a65"][style]
	var seat: String = ["d6a473","e4c389","c8849e","7da28f","e7d5af"][style]
	for x in [-.19,.19]:
		for z in [-.17,.17]:
			Art.box(parent,Vector3(x,.15,z),Vector3(.052,.30,.052),frame)
		Art.box(parent,Vector3(x,.535,-.196),Vector3(.052,.47,.052),frame)
	if item == "Bistro chair":
		disc(parent,Vector3(0,.325,0),Vector3(.48,.07,.46),seat)
	else:
		Art.box(parent,Vector3(0,.325,0),Vector3(.49,.07,.43),seat)
	match item:
		"Spindle chair":
			Art.box(parent,Vector3(0,.755,-.196),Vector3(.48,.075,.075),frame)
			for x in [-.105,0.0,.105]:
				disc(parent,Vector3(x,.55,-.196),Vector3(.033,.36,.033),frame)
		"Rattan chair":
			Art.box(parent,Vector3(0,.585,-.208),Vector3(.43,.34,.055),seat)
			for i in 6:
				var inset := -.15+i*.06
				Art.box(parent,Vector3(inset,.585,-.176),Vector3(.018,.32,.016),"b58757")
				Art.box(parent,Vector3(0,.585+inset,-.166),Vector3(.40,.016,.014),"efd29f")
		"Velvet chair":
			Art.oval(parent,Vector3(0,.586,-.19),Vector3(.49,.43,.16),seat)
			for x in [-.10,.10]:
				Art.oval(parent,Vector3(x,.60,-.123),Vector3(.042,.043,.035),"a6647d")
		"Bistro chair":
			Art.oval(parent,Vector3(0,.679,-.196),Vector3(.48,.17,.09),seat)
			Art.box(parent,Vector3(0,.48,-.196),Vector3(.40,.042,.045),frame)
		"Ladderback chair":
			for y in [.49,.62,.75]:
				Art.box(parent,Vector3(0,y,-.196),Vector3(.43,.063,.055),frame)

static func draw_laundry_appliance(parent: Node3D, dryer: bool) -> void:
	var accent := "e6ae86" if dryer else "91bfb7"
	Art.box(parent,Vector3(0,.04,0),Vector3(.57,.08,.50),"746675")
	Art.box(parent,Vector3(0,.42,0),Vector3(.66,.73,.57),"f4e8dc" if dryer else "edf2e9")
	Art.box(parent,Vector3(0,.70,.292),Vector3(.61,.12,.035),accent)
	Art.oval(parent,Vector3(.23,.70,.321),Vector3(.095,.095,.046),"f7f3e9")
	Art.box(parent,Vector3(-.17,.70,.315),Vector3(.19,.041,.02),"695965" if dryer else "465f66")
	Art.oval(parent,Vector3(0,.365,.298),Vector3(.47,.47,.09),accent)
	Art.oval(parent,Vector3(0,.365,.334),Vector3(.36,.36,.065),"584c5b" if dryer else "416069")
	var drum := Node3D.new()
	drum.name = "LaundryDrum"
	parent.add_child(drum)
	drum.position = Vector3(0,.365,.365)
	Art.oval(drum,Vector3(-.07,.065,0),Vector3(.16,.068,.016),"b7a2ad" if dryer else "a5cecd")
	Art.oval(drum,Vector3(.058,-.068,0),Vector3(.12,.08,.014),"dca878" if dryer else "82a6bf")
	Art.box(parent,Vector3(.205,.37,.352),Vector3(.065,.10,.045),"fff1df")

static func draw_wardrobe(parent: Node3D, style: int) -> void:
	var frame: String = ["9e6b4d","617d68","a26c75"][style]
	var door: String = ["d4a579","92ad89","d7a0a4"][style]
	var panel: String = ["bc875d","7d9878","bc828b"][style]
	Art.box(parent,Vector3(0,.65,-.258),Vector3(.65,1.22,.07),frame)
	for x in [-.295,.295]:
		Art.box(parent,Vector3(x,.65,-.015),Vector3(.06,1.22,.53),frame)
	Art.box(parent,Vector3(0,.55,-.03),Vector3(.59,.038,.45),frame)
	for y in [.075,1.28]:
		Art.box(parent,Vector3(0,y,0),Vector3(.72,.095,.60),frame)
	Art.box(parent,Vector3(0,1.10,.035),Vector3(.58,.025,.025),"e5c79f")
	var hanging := laundry_shirt(parent,Vector3(-.08,1.10,.035))
	hanging.name = "HangingClothes"
	hanging.hide()
	Art.box(parent,Vector3(0,.22,.244),Vector3(.57,.18,.10),door)
	Art.oval(parent,Vector3(0,.22,.305),Vector3(.12,.032,.036),"f2ce98")
	var drawer := Node3D.new()
	drawer.name = "ClothesDrawer"
	parent.add_child(drawer)
	Art.box(drawer,Vector3(0,.34,.024),Vector3(.56,.035,.47),frame)
	for x in [-.266,.266]:
		Art.box(drawer,Vector3(x,.395,.015),Vector3(.025,.10,.44),panel)
	Art.box(drawer,Vector3(0,.395,-.193),Vector3(.56,.10,.035),panel)
	Art.box(drawer,Vector3(0,.425,.244),Vector3(.57,.19,.10),door)
	Art.oval(drawer,Vector3(0,.425,.305),Vector3(.12,.032,.036),"f2ce98")
	var folded := folded_clothes(drawer,Vector3(0,.36,.06))
	folded.name = "DrawerClothes"
	folded.hide()
	for side in [-1,1]:
		var hinge := Node3D.new()
		hinge.name = "LeftDoor" if side == -1 else "RightDoor"
		parent.add_child(hinge)
		hinge.position = Vector3(side*.292,0,.263)
		Art.box(hinge,Vector3(-side*.143,.88,0),Vector3(.283,.66,.06),door)
		Art.box(hinge,Vector3(-side*.143,.895,.035),Vector3(.215,.51,.018),panel)
		Art.oval(hinge,Vector3(-side*.244,.72,.059),Vector3(.048,.05,.038),"f2ce98")

static func laundry_shirt(parent: Node3D, at: Vector3) -> Node3D:
	var shirt := Node3D.new()
	parent.add_child(shirt)
	shirt.position = at
	Art.box(shirt,Vector3(0,-.155,0),Vector3(.23,.20,.045),"d68fa6")
	Art.box(shirt,Vector3(0,-.065,0),Vector3(.145,.023,.05),"efbdc9")
	Art.box(shirt,Vector3(0,-.024,0),Vector3(.024,.065,.024),"e5c79f")
	Art.box(shirt,Vector3(.018,.009,0),Vector3(.058,.017,.024),"e5c79f")
	for side in [-1,1]:
		var sleeve := Art.box(shirt,Vector3(side*.137,-.105,0),Vector3(.102,.075,.048),"d68fa6")
		sleeve.rotation.z = -side*.42
		var hanger := Art.box(shirt,Vector3(side*.060,-.046,0),Vector3(.132,.016,.020),"e5c79f")
		hanger.rotation.z = -side*.34
	return shirt

static func folded_clothes(parent: Node3D, at: Vector3) -> Node3D:
	var pile := Node3D.new()
	parent.add_child(pile)
	pile.position = at
	for layer in 3:
		var cloth := Art.box(pile,Vector3(.022*(layer-1),.032+.051*layer,0),Vector3(.32-.03*layer,.053,.25-.025*layer),
			["9da7cf","e5b38c","d68fa6"][layer])
		cloth.rotation.y = .13*(layer-1)
	return pile

static func draw_sink(parent: Node3D, style: int) -> void:
	var rim: String = ["fff2df","b8c3c7","8c8c84"][style]
	var basin: String = ["cdc6b9","84999e","666e69"][style]
	var metal: String = ["c49657","d3dcde","4d5152"][style]
	if style == 0:
		Art.box(parent,Vector3(0,.04,0),Vector3(.64,.08,.48),"655657")
		Art.box(parent,Vector3(0,.27,-.012),Vector3(.70,.40,.54),"79a18b")
		for x in [-.165,.165]:
			Art.box(parent,Vector3(x,.27,.266),Vector3(.31,.35,.055),"a4c4aa")
			Art.box(parent,Vector3(x*.44,.36,.305),Vector3(.055,.035,.03),metal)
	Art.box(parent,Vector3(0,.49,0),Vector3(.66,.055,.52),basin)
	for x in [-.336,.336]:
		Art.box(parent,Vector3(x,.54,0),Vector3(.078,.14,.62),rim)
	Art.box(parent,Vector3(0,.54,-.23),Vector3(.60,.14,.16),rim)
	Art.box(parent,Vector3(0,.54,.254),Vector3(.60,.14,.112),rim)
	if style == 0:
		Art.box(parent,Vector3(0,.511,.295),Vector3(.63,.194,.045),rim)
	var drains := [-.15,.15] if style == 1 else [0.0]
	if style == 1:
		Art.box(parent,Vector3(0,.557,.024),Vector3(.032,.106,.35),rim)
	for x in drains:
		disc(parent,Vector3(x,.521,.075),Vector3(.068,.009,.068),metal)
		disc(parent,Vector3(x,.527,.075),Vector3(.032,.006,.032),"474b50")
	var tap_x := .235 if style == 2 else 0.0
	disc(parent,Vector3(tap_x,.625,-.24),Vector3(.10,.03,.10),metal)
	disc(parent,Vector3(tap_x,.706,-.24),Vector3(.047,.18,.047),metal)
	Art.box(parent,Vector3(tap_x,.795,-.173),Vector3(.049,.043,.17),metal)
	disc(parent,Vector3(tap_x,.778,-.095),Vector3(.047,.057,.047),metal)
	Art.box(parent,Vector3(tap_x-.071,.65,-.24),Vector3(.09,.024,.031),metal)
	if style != 0:
		for part: MeshInstance3D in parent.get_children():
			part.position.y -= .47

static func draw_tv(parent: Node3D, style: int) -> void:
	if style == 0:
		FacilityArt.draw_movie_picture(parent)
		for part: Node3D in parent.get_children():
			part.position.y *= .79
			part.scale.y *= .79
		Art.box(parent,Vector3(0,.91*.79,.03),Vector3(.79,.62*.79,.13),"4e435a")
		Art.box(parent,Vector3(0,.39,-.03),Vector3(.13,.25,.17),"4e435a")
		Art.box(parent,Vector3(0,.14,0),Vector3(.73,.28,.53),"a87a60")
		return
	FacilityArt.draw_movie_picture(parent)
	var screen_center := .58 if style == 1 else .73
	var screen_z := .259 if style == 1 else .084
	for part: Node3D in parent.get_children():
		part.position.y = (part.position.y-.91)*.63+screen_center
		part.position.z += screen_z-.105
		part.scale.y *= .63
	if style == 1:
		Art.box(parent,Vector3(0,.52,.035),Vector3(.79,.55,.40),"b97852")
		Art.box(parent,Vector3(0,.58,.238),Vector3(.75,.36,.026),"f3d2a3")
		for x in [-.25,.25]:
			Art.box(parent,Vector3(x,.129,.04),Vector3(.09,.26,.29),"614740").rotation.z = -.18*signf(x)
		for x in [.22,.30]:
			Art.oval(parent,Vector3(x,.355,.246),Vector3(.058,.058,.039),"edbf81")
		for i in 5:
			Art.box(parent,Vector3(-.30+i*.045,.356,.239),Vector3(.025,.048,.015),"74473d")
	else:
		Art.box(parent,Vector3(0,.155,0),Vector3(.75,.31,.49),"6e797c")
		Art.box(parent,Vector3(0,.189,.248),Vector3(.66,.14,.025),"a9c0b9")
		Art.box(parent,Vector3(0,.407,-.022),Vector3(.095,.218,.12),"424953")
		Art.box(parent,Vector3(0,.73,.021),Vector3(.77,.38,.101),"333c49")
		Art.oval(parent,Vector3(.30,.556,.074),Vector3(.029,.018,.012),"a6ead7")

static func draw_rug(parent: Node3D, item: String, size: Vector2) -> void:
	var style := Facilities.RUGS.find(item)
	var edge: String = ["916343","607b50","a55773","344e6d","53614b"][style]
	var field: String = ["c89d67","93ae73","d9869f","6d9db6","89966a"][style]
	var accent: String = ["e6c38d","fbecd2","f6c7d0","e0c29a","e4ce9c"][style]
	var oval := Vector3(size.x,0,size.y)
	disc(parent,Vector3.UP*.027,oval+Vector3.UP*.010,edge)
	disc(parent,Vector3.UP*.033,oval*.94+Vector3.UP*.007,accent)
	disc(parent,Vector3.UP*.038,oval*.88+Vector3.UP*.006,field)
	match style:
		0:
			for i in range(1,9):
				var band := .88-i*.087
				disc(parent,Vector3.UP*(.039+i*.0015),oval*band+Vector3.UP*.006,accent if i%2 == 1 else field)
		1:
			for i in 8:
				var angle := i*TAU/8
				var petal := Vector3(cos(angle),0,sin(angle))*.53
				disc(parent,petal+Vector3.UP*.043,Vector3(.78,.005,.35),accent).rotation.y = -angle
			disc(parent,Vector3.UP*.047,Vector3(.61,.008,.61),"d9a33f")
		2:
			for i in 16:
				var angle := i*TAU/16
				var petal := Vector3(cos(angle),0,sin(angle))*size.x*.36
				disc(parent,petal+Vector3.UP*.043,Vector3(.40,.005,.40),accent)
			disc(parent,Vector3.UP*.045,oval*.60+Vector3.UP*.006,edge)
			disc(parent,Vector3.UP*.048,oval*.54+Vector3.UP*.005,"e8a4b8")
		3:
			for z in [-size.y*.24,size.y*.24]:
				Art.box(parent,Vector3(0,.044,z),Vector3(.35,.006,.35),accent).rotation.y = PI/4
			disc(parent,Vector3.UP*.046,Vector3(size.x*.52,.008,size.y*.37),edge)
			disc(parent,Vector3.UP*.051,Vector3(size.x*.45,.006,size.y*.32),accent)
			Art.box(parent,Vector3.UP*.056,Vector3(.63,.006,.63),field).rotation.y = PI/4
		4:
			for i in range(-3,4):
				var fraction := i*.22
				var width := size.x*.81*sqrt(1.0-fraction*fraction)
				Art.box(parent,Vector3(0,.044,fraction*size.y*.42),Vector3(width,.006,.105 if i%2 == 0 else .057),accent)

static func draw_tub(parent: Node3D, style: int) -> void:
	match style:
		0:
			for x in [-.22,.22]:
				for z in [-.23,.23]:
					Art.oval(parent,Vector3(x,.08,z),Vector3(.13,.16,.13),"b78e58")
			Art.oval(parent,Vector3(0,.25,0),Vector3(.71,.37,.76),"f1e4d5")
			disc(parent,Vector3(0,.314,0),Vector3(.73,.085,.76),"fff5e7")
			disc(parent,Vector3(0,.36,0),Vector3(.59,.018,.64),"91c9d1")
		1:
			disc(parent,Vector3(0,.205,0),Vector3(.72,.41,.72),"b57546")
			for band in [.09,.31]:
				disc(parent,Vector3(0,band,0),Vector3(.735,.038,.735),"775952")
			for i in range(12):
				var angle := TAU*i/12
				var seam := Art.box(parent,Vector3(.355*cos(angle),.201,.355*sin(angle)),Vector3(.014,.18,.014),"d49a67")
				seam.rotation.y = -angle
			disc(parent,Vector3(0,.411,0),Vector3(.72,.033,.72),"e4b884")
			disc(parent,Vector3(0,.433,0),Vector3(.60,.014,.60),"81bfc5")
		3:
			for x in [-.23,.23]:
				Art.box(parent,Vector3(x,.047,0),Vector3(.08,.094,.44),"665250")
			Art.oval(parent,Vector3(0,.23,0),Vector3(.71,.38,.75),"b56d56")
			disc(parent,Vector3(0,.332,0),Vector3(.74,.046,.76),"dc9d77")
			disc(parent,Vector3(0,.36,0),Vector3(.61,.016,.64),"9acbd0")
		4:
			disc(parent,Vector3(0,.197,0),Vector3(.73,.39,.73),"7b8286")
			disc(parent,Vector3(0,.369,0),Vector3(.75,.075,.75),"a2aaa7")
			disc(parent,Vector3(0,.414,0),Vector3(.54,.016,.54),"87babf")
		_:
			Art.box(parent,Vector3(0,.15,0),Vector3(.68,.30,.73),"be9f9c")
			Art.box(parent,Vector3(0,.31,0),Vector3(.74,.068,.76),"ecd6ca")
			Art.box(parent,Vector3(0,.348,0),Vector3(.59,.014,.62),"9eced4")
			for i in range(8):
				var x := -.27 + float(i % 4)*.17
				var y := .09 + .10 * floorf(i/4.0) + .022*(i%3)
				var color: String = ["9b797e","ead1bc","8f929a"][i%3]
				Art.oval(parent,Vector3(x,y,.365),Vector3(.055,.038,.012),color)
	var rim: float = [.35,.43,.35,.36,.41][style]
	disc(parent,Vector3(0,rim+.065,-.30),Vector3(.06,.13,.06),"ba965d")
	Art.box(parent,Vector3(0,rim+.124,-.258),Vector3(.06,.04,.12),"ba965d")
	for x in [-.11,.11]:
		Art.oval(parent,Vector3(x,rim+.026,-.29),Vector3(.064,.058,.066),"ba965d")

static func start_bath_steam(tub: Node3D) -> CPUParticles3D:
	var steam := tub.get_node_or_null("BathSteam") as CPUParticles3D
	if steam == null:
		steam = FacilityArt.puff_particles(Vector3(0,.43,.08),Vector2(.17,.19),1.6,14)
		steam.name = "BathSteam"
		steam.emission_sphere_radius = .15
		steam.direction = Vector3.UP
		steam.spread = 19.0
		steam.initial_velocity_min = .33
		steam.initial_velocity_max = .47
		steam.gravity = Vector3(.04,.12,0)
		steam.color_ramp.offsets = PackedFloat32Array([0.0,.16,.55,1.0])
		steam.color_ramp.colors = PackedColorArray([Color("fffcf700"),Color("fffcf78f"),Color("fffcf769"),Color("fffcf700")])
		steam.scale_amount_curve.max_value = 2.1
		steam.scale_amount_curve.add_point(Vector2(0,.5))
		steam.scale_amount_curve.add_point(Vector2(1,2.1))
		tub.add_child(steam)
	steam.emitting = true
	return steam

static func draw_counter(parent: Node3D, style: int, connections: Array) -> void:
	var cabinet: String = ["b2855c","83b6a2","515975","94694b","6c6265"][style]
	var front: String = ["d0a174","a4cbb5","697590","bb8251","908087"][style]
	var worktop: String = ["edc79f","fff0db","a4a9b6","d9a36b","e8dfda"][style]
	Art.box(parent,Vector3(0,.045,0),Vector3(.65,.09,.49),"66585c")
	Art.box(parent,Vector3(0,.29,-.018),Vector3(.70,.46,.52),cabinet)
	var minimum := Vector2(-.375,-.31)
	var maximum := Vector2(.375,.31)
	if not connections.is_empty():
		minimum.x = -.40 if connections[3] else minimum.x
		minimum.y = -.40 if connections[0] else minimum.y
		maximum.x = .40 if connections[1] else maximum.x
		maximum.y = .40 if connections[2] else maximum.y
	var center := (minimum+maximum)/2
	var size := maximum-minimum
	Art.box(parent,Vector3(center.x,COUNTER_HEIGHT-.045,center.y),Vector3(size.x,.09,size.y),worktop)
	if style == 1:
		for x in [-.167,.167]:
			Art.box(parent,Vector3(x,.30,.254),Vector3(.31,.39,.05),front)
			Art.oval(parent,Vector3(x*.39,.37,.285),Vector3(.05,.05,.035),"ca9f65")
	else:
		for y in [.17,.31,.45]:
			Art.box(parent,Vector3(0,y,.254),Vector3(.65,.125,.05),front)
			Art.box(parent,Vector3(0,y+.02,.284),Vector3(.20,.027,.023),"f4d8ac" if style == 0 else "b6d0d6")
	if style == 3:
		for x in [-.25,-.08,.09,.26]:
			Art.box(parent,Vector3(x,.612,0),Vector3(.012,.004,.60),"a26a48")
	if style == 4:
		for i in 3:
			Art.box(parent,Vector3(-.16+.15*i,.612,.03-.06*i),Vector3(.26,.003,.012),"afa1ac").rotation.y = .34+i*.23

static func draw_couch(parent: Node3D, style: int) -> void:
	var frame: String = ["927260","68485f","566775","ab7c55","684842"][style]
	var fabric: String = ["8aa891","ac729e","7f9eb0","f2d6ac","dd8d68"][style]
	for x in [-.21,1.01]:
		Art.box(parent,Vector3(x,.049,0),Vector3(.085,.098,.41),frame)
	Art.box(parent,Vector3(.4,.19,0),Vector3(1.49,.21,.55),frame)
	for x in [.025,.775]:
		Art.box(parent,Vector3(x,.327,.015),Vector3(.71,.13,.48),fabric)
		Art.box(parent,Vector3(x,.53,-.20),Vector3(.73,.44,.16),fabric).rotation.x = -.1
		if style in [1,4]:
			for button in [-.20,0,.20]:
				Art.oval(parent,Vector3(x+button,.57,-.113),Vector3(.055,.055,.025),frame)
		if style in [0,3]:
			Art.box(parent,Vector3(x+(-.15 if x < .4 else .15),.472,-.095),Vector3(.25,.23,.112),"e8b97c" if style == 0 else "83a89d").rotation.z = .16
	for x in [-.279,1.079]:
		Art.box(parent,Vector3(x,.382,.015),Vector3(.137,.25,.53),fabric if style != 3 else frame)
		if style == 3:
			for z in [-.18,0,.18]:
				Art.box(parent,Vector3(x,.30,z),Vector3(.147,.031,.038),"e0ad77")

static func draw_window(parent: Node3D, style: String, ghost: bool) -> void:
	var frame: String = "41e2ff" if ghost else {
		"Circle window":"aa7650","Square window":"849b82","Arch window":"b48b64",
		"Picture window":"ddbf96","Diamond window":"927994"
	}[style]
	var glass := "add4d5"
	Art.box(parent,Vector3(0,.58,0),Vector3(.8,1.16,.09),"edbc99").transparency = .55 if ghost else 0.0
	var at := Vector3(0,.75,0)
	match style:
		"Circle window":
			disc(parent,at,Vector3(.65,.126,.65),frame).rotation.x = PI/2
			disc(parent,at,Vector3(.53,.142,.53),glass).rotation.x = PI/2
			Art.box(parent,at,Vector3(.035,.53,.156),frame)
		"Square window":
			Art.box(parent,at,Vector3(.64,.64,.13),frame)
			Art.box(parent,at,Vector3(.52,.52,.146),glass)
			Art.box(parent,at,Vector3(.52,.035,.16),frame)
			Art.box(parent,at,Vector3(.035,.52,.16),frame)
		"Arch window":
			var spring := Vector3(0,.79,0)
			disc(parent,spring,Vector3(.62,.124,.62),frame).rotation.x = PI/2
			Art.box(parent,Vector3(0,.59,0),Vector3(.62,.40,.126),frame)
			disc(parent,spring,Vector3(.50,.144,.50),glass).rotation.x = PI/2
			Art.box(parent,Vector3(0,.62,0),Vector3(.50,.34,.146),glass)
			Art.box(parent,spring,Vector3(.50,.03,.16),frame)
		"Picture window":
			Art.box(parent,at,Vector3(.75,.53,.13),frame)
			Art.box(parent,at,Vector3(.65,.43,.146),glass)
			for side in [-1,1]:
				Art.box(parent,at+Vector3(side*.20,0,0),Vector3(.026,.43,.16),frame)
			Art.box(parent,at-Vector3.UP*.27,Vector3(.77,.055,.19),frame)
		"Diamond window":
			Art.box(parent,at,Vector3(.47,.47,.13),frame).rotation.z = PI/4
			Art.box(parent,at,Vector3(.38,.38,.146),glass).rotation.z = PI/4
			Art.box(parent,at,Vector3(.52,.028,.16),frame)

static func draw_light(parent: Node3D, item: String, placed: bool) -> void:
	var bulb := Vector3(0,.35,0)
	var warm := "fff0bd"
	match item:
		"Pleated floor lamp":
			bulb.y = .97
			disc(parent,Vector3(0,.037,0),Vector3(.41,.074,.41),"ac794e")
			disc(parent,Vector3(0,.48,0),Vector3(.055,.91,.055),"ba915c")
			var shade := CylinderMesh.new()
			shade.top_radius = .115
			shade.bottom_radius = .26
			shade.height = .29
			shade.radial_segments = 10
			Art.piece(parent,shade,bulb,Vector3.ONE,"ead3a4")
			disc(parent,bulb-Vector3.UP*.15,Vector3(.47,.035,.47),warm)
		"Arc floor lamp":
			bulb = Vector3(.16,.94,0)
			disc(parent,Vector3(-.19,.045,0),Vector3(.37,.09,.37),"505d64")
			disc(parent,Vector3(-.19,.52,0),Vector3(.044,.92,.044),"728488")
			for i in range(6):
				var a := PI*i/12
				var b := PI*(i+1)/12
				var from := Vector2(.16-.35*cos(a),.97+.24*sin(a))
				var to := Vector2(.16-.35*cos(b),.97+.24*sin(b))
				var middle := (from+to)/2
				Art.box(parent,Vector3(middle.x,middle.y,0),Vector3(from.distance_to(to)+.01,.045,.045),"728488").rotation.z = (to-from).angle()
			disc(parent,Vector3(.16,1.11,0),Vector3(.044,.20,.044),"728488")
			Art.oval(parent,Vector3(.16,1.00,0),Vector3(.40,.21,.40),"729a92")
			Art.oval(parent,bulb,Vector3(.32,.11,.32),warm)
		"Globe light":
			bulb.y = .26
			disc(parent,Vector3(0,.049,0),Vector3(.51,.098,.51),"c38d69")
			disc(parent,Vector3(0,.109,0),Vector3(.38,.055,.38),"9e6c51")
			Art.oval(parent,bulb,Vector3(.42,.37,.42),warm)
		"Paper lantern light":
			bulb.y = .35
			Art.box(parent,Vector3(0,.052,0),Vector3(.48,.104,.48),"695b68")
			Art.oval(parent,bulb,Vector3(.51,.53,.51),"ffe2af")
			for y in [-.16,-.08,0,.08,.16]:
				var width: float = .51 * sqrt(1.0-pow(y/.265,2)) + .013
				disc(parent,bulb+Vector3.UP*y,Vector3(width,.014,width),"deab82")
			disc(parent,Vector3(0,.619,0),Vector3(.16,.046,.16),"8b6a65")
		"Tripod lamp","Mushroom lamp","Reading lamp":
			bulb.y = .99 if item != "Mushroom lamp" else .78
			if item == "Tripod lamp":
				for i in 3:
					var angle := i*TAU/3
					var leg := Art.box(parent,Vector3(.10*cos(angle),.44,.10*sin(angle)),Vector3(.04,.90,.04),"a37354")
					leg.rotation = Vector3(-.23*sin(angle),0,.23*cos(angle))
			else:
				disc(parent,Vector3(0,.033,0),Vector3(.38,.066,.38),"66645f")
				disc(parent,Vector3(0,bulb.y*.50,0),Vector3(.075,bulb.y,.075),"7c756f")
			Art.oval(parent,bulb,Vector3(.43,.14,.43),warm)
			Art.oval(parent,bulb+Vector3.UP*.053,Vector3(.53,.22,.51),"bc8771" if item == "Mushroom lamp" else ("d8b794" if item == "Tripod lamp" else "718eac"))
		"Glass lantern","Star light","Bamboo light":
			disc(parent,Vector3(0,.047,0),Vector3(.45,.094,.45),"8b6952")
			if item == "Star light":
				bulb.y = .31
				for i in 5:
					var point := Art.oval(parent,bulb,Vector3(.115,.34,.12),"ffd483")
					point.rotation.z = i*TAU/5
					point.position += Vector3(-sin(point.rotation.z),cos(point.rotation.z),0)*.078
			else:
				Art.oval(parent,bulb,Vector3(.34,.48,.34),warm)
				var slats := 4 if item == "Glass lantern" else 10
				for i in slats:
					var angle := i*TAU/slats
					Art.box(parent,Vector3(cos(angle)*.19,.34,sin(angle)*.19),Vector3(.035,.53,.035),"766360" if item == "Glass lantern" else "cc9862")
				disc(parent,Vector3(0,.607,0),Vector3(.43,.054,.43),"927653")
	if placed:
		var glow := OmniLight3D.new()
		glow.name = &"LampGlow"
		glow.position = bulb + Vector3.UP*.13
		glow.light_color = Color(warm)
		glow.light_energy = 1.55
		glow.omni_range = 3.0
		glow.omni_attenuation = 1.5
		parent.add_child(glow)
