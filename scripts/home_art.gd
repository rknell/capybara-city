extends RefCounted

const Landscape = preload("res://scripts/landscape_art.gd")
const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const FacilityArt = preload("res://scripts/facility_art.gd")
const Kitchen = preload("res://scripts/kitchen_art.gd")
const COUNTER_HEIGHT := .61
const PLAIN_SHEETS := ["Ivory","Sage","Sky blue","Blush","Lilac"]
const BEDSPREADS := ["Space","Superhero capybara","Princess capybara","Dugong","Dragon","Flowers"]
const BEDDING_COLORS := {
	"Ivory":"f0e4ce","Sage":"93ab8b","Sky blue":"8dbacf","Blush":"dda8ad","Lilac":"b4a0ce",
	"Space":"455184","Superhero capybara":"43859d","Princess capybara":"d88db2",
	"Dugong":"70bdbf","Dragon":"8ca286","Flowers":"88a483",
}
const BEDSPREAD_PRINTS = preload("res://assets/plot/bedspread-prints.svg")
const RAINBOW_COLORS := ["e68b94","edb879","f3d690","9fc59f","98b9df"]
const BED_PALETTES := {
	"Oak spindle bed": ["bb8e62","a8b786"],
	"Rose upholstered bed": ["bc828a","e2a4a4"],
	Facilities.BLUE_IRON_BED: ["57738a","8dadc7"],
	"Lavender quilt bed": ["e4d4ba","b8a2d3"],
	Facilities.FOUR_POSTER: ["765447","c27e68"],
	Facilities.PRINCESS_BED: ["ebbc9a","e596ba"],
	Facilities.RACECAR_BED: ["ce5245","506c89"],
	Facilities.BUNK_BED: ["729688","e7b370"],
	Facilities.MUSHROOM_BUNK: ["b98b67","8da778"],
	Facilities.ROCKET_BUNK: ["466888","496f9a"],
	Facilities.SANDCASTLE_BUNK: ["d4a573","70b5b6"],
	Facilities.RAINBOW_BUNK: ["a08ac1","eeb4c5"],
	Facilities.CLOUD_BED: ["e0e5f7","a5b6e6"],
	Facilities.TREEHOUSE_BED: ["ac7b54","a6b77d"],
	Facilities.BOAT_BED: ["507f85","80c3b9"],
}

static var cylinder := CylinderMesh.new()
static var pennant := PrismMesh.new()
static var furniture_leg := CylinderMesh.new()
static var bedding_swatches: Dictionary[String, Texture2D] = {}
static var bedspread_materials: Dictionary[String, StandardMaterial3D] = {}
static var bedspread_top := QuadMesh.new()
static var rainbow_arch: ArrayMesh

static func _static_init() -> void:
	cylinder.height = 1.0
	cylinder.radial_segments = 24
	cylinder.rings = 1
	furniture_leg.height = 1.0
	furniture_leg.top_radius = .5
	furniture_leg.bottom_radius = .32
	furniture_leg.radial_segments = 16
	furniture_leg.rings = 0
	bedspread_top.size = Vector2(.716,1.026)

static func disc(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return Art.piece(parent,cylinder,at,size,color)

static func bedding_swatch(bedding: String) -> Texture2D:
	if not bedding_swatches.has(bedding):
		var index := BEDSPREADS.find(bedding)
		var image: Image
		if index < 0:
			image = Image.create_empty(24,24,false,Image.FORMAT_RGB8)
			image.fill(Color(BEDDING_COLORS[bedding]))
		else:
			var tile := Vector2i(240,360)
			image = BEDSPREAD_PRINTS.get_image().get_region(Rect2i(Vector2i(index%3,index/3)*tile,tile))
			image.generate_mipmaps()
		bedding_swatches[bedding] = ImageTexture.create_from_image(image)
	return bedding_swatches[bedding]

static func draw_bedding(parent: Node3D, bedding: String) -> void:
	var color := Color(BEDDING_COLORS[bedding])
	Art.box(parent,Vector3(0,.407,.58),Vector3(.73,.055,1.10),color.to_html(false))
	var trim := color.lightened(.36).to_html(false)
	Art.box(parent,Vector3(0,.433,.083),Vector3(.735,.025,.11),trim)
	Art.oval(parent,Vector3(0,.438,-.12),Vector3(.54,.14,.31),trim)
	if bedding in BEDSPREADS:
		if not bedspread_materials.has(bedding):
			var cloth := StandardMaterial3D.new()
			cloth.albedo_texture = bedding_swatch(bedding)
			cloth.roughness = .96
			bedspread_materials[bedding] = cloth
		var print_face := MeshInstance3D.new()
		print_face.mesh = bedspread_top
		print_face.rotation.x = -PI/2
		print_face.position = Vector3(0,.436,.615)
		print_face.material_override = bedspread_materials[bedding]
		parent.add_child(print_face)

static func draw_decor(parent: Node3D, item: String) -> void:
	match item:
		Facilities.VENUS:
			var marble := "f0e6d6"
			Art.box(parent,Vector3(0,.05,0),Vector3(.49,.10,.43),"a19b9d")
			Art.box(parent,Vector3(0,.19,0),Vector3(.36,.18,.33),"d4c8ba")
			Art.box(parent,Vector3(0,.29,0),Vector3(.45,.06,.39),marble)
			Art.oval(parent,Vector3(.012,.54,0),Vector3(.30,.56,.24),"dcd0c2").rotation.z = -.12
			for fold in range(4):
				Art.oval(parent,Vector3(-.10+fold*.062,.52,.082),Vector3(.083,.43,.10),marble).rotation.z = -.15+fold*.075
			Art.oval(parent,Vector3(0,.698,.034),Vector3(.31,.09,.245),"e8ddce").rotation.z = -.33
			Art.oval(parent,Vector3(-.036,.787,-.01),Vector3(.24,.26,.21),marble).rotation.z = .13
			Art.oval(parent,Vector3(-.048,.908,0),Vector3(.13,.16,.145),marble)
			var head := Node3D.new()
			head.position = Vector3(-.055,1.018,0)
			head.rotation.y = .24
			parent.add_child(head)
			Art.oval(head,Vector3.ZERO,Vector3(.28,.235,.30),marble)
			Art.oval(head,Vector3(0,-.034,.10),Vector3(.218,.148,.188),"e7dbca")
			Art.oval(head,Vector3(0,-.059,.183),Vector3(.101,.049,.029),"b9aa9b")
			for side in [-1,1]:
				Art.oval(head,Vector3(side*.104,.108,-.046),Vector3(.065,.082,.060),marble)
				Art.oval(head,Vector3(side*.113,.032,.078),Vector3(.030,.023,.024),"9b8d80")
		"Grandfather clock":
			Art.box(parent,Vector3(0,.57,0),Vector3(.31,1.06,.22),"805648")
			Art.box(parent,Vector3(0,.06,0),Vector3(.41,.12,.30),"5c403a")
			Art.oval(parent,Vector3(0,1.051,0),Vector3(.38,.30,.226),"805648")
			disc(parent,Vector3(0,.968,.117),Vector3(.27,.024,.27),"e2b775").rotation.x = PI/2
			disc(parent,Vector3(0,.968,.132),Vector3(.226,.012,.226),"f7e5ba").rotation.x = PI/2
			Art.box(parent,Vector3(0,1.001,.145),Vector3(.013,.073,.01),"5c403a")
			Art.box(parent,Vector3(.026,.953,.145),Vector3(.064,.013,.01),"5c403a").rotation.z = -.53
			Art.box(parent,Vector3(0,.47,.115),Vector3(.211,.55,.02),"584842")
			Art.box(parent,Vector3(0,.51,.131),Vector3(.017,.41,.016),"d8aa68")
			Art.oval(parent,Vector3(0,.34,.137),Vector3(.117,.117,.038),"e2b775")
		"Folding screen":
			for side in [-1,0,1]:
				var panel := Node3D.new()
				panel.position = Vector3(side*.228,0,.062*absf(side))
				panel.rotation.y = -side*.48
				parent.add_child(panel)
				Art.box(panel,Vector3(0,.60,0),Vector3(.246,.99,.041),"966658")
				Art.box(panel,Vector3(0,.60,.022),Vector3(.205,.90,.015),"e6c8ae")
				for x in [-.11,.11]:
					Art.box(panel,Vector3(x,.55,0),Vector3(.026,1.1,.046),"966658")
				for y in [.33,.59,.85]:
					Art.oval(panel,Vector3(0,y,.033),Vector3(.107,.16,.014),"81a6a0").rotation.z = .50
		"Blue porcelain vase":
			Art.oval(parent,Vector3(0,.245,0),Vector3(.39,.48,.39),"f8edd8")
			disc(parent,Vector3(0,.039,0),Vector3(.23,.078,.23),"4566a3")
			disc(parent,Vector3(0,.475,0),Vector3(.192,.17,.192),"f8edd8")
			disc(parent,Vector3(0,.563,0),Vector3(.24,.037,.24),"4566a3")
			disc(parent,Vector3(0,.583,0),Vector3(.16,.006,.16),"35496b")
			for index in 8:
				var angle := index*TAU/8
				var motif := Art.oval(parent,Vector3(sin(angle)*.19,.265,cos(angle)*.19),Vector3(.074,.12,.02),"6389ba")
				motif.rotation.y = angle
		"Blanket basket":
			disc(parent,Vector3(0,.132,0),Vector3(.46,.264,.38),"b77e53")
			for y in [.04,.10,.16,.22,.27]:
				disc(parent,Vector3(0,y,0),Vector3(.48,.027,.398),"d8aa73")
			for x in [-.12,0,.12]:
				var color := "b7a1c7" if x == 0 else "719c91"
				Art.oval(parent,Vector3(x,.279,0),Vector3(.145,.151,.29),color).rotation.z = -.24
			Art.box(parent,Vector3(.088,.261,.161),Vector3(.137,.055,.17),"719c91").rotation.x = .57
		"Bonsai stand":
			Art.box(parent,Vector3(0,.342,0),Vector3(.45,.055,.34),"875a4a")
			for x in [-.17,.17]:
				for z in [-.13,.13]:
					Art.box(parent,Vector3(x,.17,z),Vector3(.058,.34,.058),"875a4a")
			Art.box(parent,Vector3(0,.407,0),Vector3(.36,.083,.25),"597b76")
			Art.box(parent,Vector3(0,.446,0),Vector3(.30,.014,.20),"78634f")
			Art.oval(parent,Vector3(-.036,.552,0),Vector3(.085,.24,.076),"7a5b46").rotation.z = -.32
			Art.oval(parent,Vector3(.048,.626,0),Vector3(.22,.06,.063),"7a5b46").rotation.z = .42
			Art.oval(parent,Vector3(-.109,.683,0),Vector3(.25,.12,.21),"658c72")
			Art.oval(parent,Vector3(.147,.686,.015),Vector3(.21,.105,.20),"7c9c6b")
			Art.oval(parent,Vector3(.021,.761,-.047),Vector3(.23,.13,.21),"96ac77")
		"Record cabinet":
			for x in [-.23,.23]:
				for z in [-.13,.13]:
					Art.box(parent,Vector3(x,.071,z),Vector3(.057,.142,.057),"7e5349")
			Art.box(parent,Vector3(0,.337,0),Vector3(.62,.409,.355),"a46c52")
			Art.box(parent,Vector3(.122,.33,.181),Vector3(.294,.276,.016),"6f4a42")
			for index in 6:
				var color: String = ["c98569","87aaa1","efcd8c"][index%3]
				Art.box(parent,Vector3(.032+index*.04,.33,.196),Vector3(.027,.231,.026),color).rotation.z = -.13
			Art.box(parent,Vector3(-.16,.33,.185),Vector3(.225,.309,.03),"d0986c")
			Art.oval(parent,Vector3(-.078,.33,.205),Vector3(.033,.033,.029),"e9c08a")
			Art.box(parent,Vector3(0,.566,0),Vector3(.349,.054,.275),"be8b6b")
			disc(parent,Vector3(-.045,.605,0),Vector3(.225,.024,.225),"3b3540")
			disc(parent,Vector3(-.045,.619,0),Vector3(.07,.007,.07),"d6857a")
			Art.box(parent,Vector3(.113,.618,.008),Vector3(.016,.018,.155),"e1bd9a").rotation.y = -.37

static func draw_bed(parent: Node3D, item: String, bedding: String) -> void:
	if item == "Bed":
		Art.box(parent,Vector3(0,.17,.40),Vector3(.74,.26,1.53),"b88a65")
		if bedding.is_empty():
			Art.box(parent,Vector3(0,.35,.46),Vector3(.72,.16,1.38),"88b7a4")
			Art.oval(parent,Vector3(0,.43,-.12),Vector3(.57,.16,.33),"fff1d4")
		else:
			Art.box(parent,Vector3(0,.35,.40),Vector3(.71,.14,1.43),"fff0df")
			draw_bedding(parent,bedding)
		return
	var frame: String = BED_PALETTES[item][0]
	var duvet: String = BED_PALETTES[item][1]
	for x in [-.29,.29]:
		for z in [-.26,1.04]:
			Art.box(parent,Vector3(x,.08,z),Vector3(.075,.16,.075),frame)
	Art.box(parent,Vector3(0,.20,.40),Vector3(.73,.17,1.50),frame)
	Art.box(parent,Vector3(0,.35,.40),Vector3(.71,.14,1.43),"fff0df")
	if bedding.is_empty():
		Art.box(parent,Vector3(0,.407,.58),Vector3(.73,.055,1.10),duvet)
		Art.box(parent,Vector3(0,.433,.14),Vector3(.735,.025,.12),Color(duvet).lightened(.22).to_html(false))
		Art.oval(parent,Vector3(0,.437,-.12),Vector3(.54,.14,.31),"fff8e9")
	else:
		draw_bedding(parent,bedding)

	match item:
		"Oak spindle bed":
			Art.box(parent,Vector3(0,.69,-.32),Vector3(.74,.075,.085),frame)
			for x in [-.32,-.18,0.0,.18,.32]:
				Art.disc(parent,Vector3(x,.46,-.32),Vector3(.050,.46,.050),frame)
		"Rose upholstered bed":
			for x in [-.24,-.12,0.0,.12,.24]:
				Art.box(parent,Vector3(x,.45,-.32),Vector3(.115,.52,.12),frame)
				Art.oval(parent,Vector3(x,.71,-.32),Vector3(.115,.13,.12),frame)
		Facilities.BLUE_IRON_BED:
			for end in [Vector2(-.32,.72),Vector2(1.12,.41)]:
				Art.box(parent,Vector3(0,end.y-.065,end.x),Vector3(.68,.026,.029),frame)
				for x in [-.33,-.16,0.0,.16,.33]:
					Art.disc(parent,Vector3(x,end.y*.48,end.x),Vector3(.038,end.y*.96,.038),frame)
				for x in [-.33,.33]:
					Art.oval(parent,Vector3(x,end.y,end.x),Vector3(.073,.075,.073),"c7b58c")
		"Lavender quilt bed":
			if bedding.is_empty():
				for row in range(4):
					for column in range(4):
						var patch: String = ["c8b1e0","d9bfde","aa94c9","e4cbd9"][(row+column*3)%4]
						Art.box(parent,Vector3(-.255+column*.17,.435,.27+row*.22),Vector3(.16,.014,.21),patch)
		Facilities.FOUR_POSTER:
			Art.box(parent,Vector3(0,.54,-.32),Vector3(.65,.26,.065),frame)
			for x in [-.33,.33]:
				Art.box(parent,Vector3(x,1.24,.40),Vector3(.045,.055,1.44),frame)
				for z in [-.32,1.12]:
					Art.box(parent,Vector3(x,.63,z),Vector3(.064,1.26,.064),frame)
					Art.oval(parent,Vector3(x,1.29,z),Vector3(.095,.10,.095),frame)
			for z in [-.32,1.12]:
				Art.box(parent,Vector3(0,1.24,z),Vector3(.67,.055,.045),frame)
		Facilities.PRINCESS_BED:
			Art.oval(parent,Vector3(0,.58,-.32),Vector3(.74,.75,.15),frame)
			Art.oval(parent,Vector3(0,.58,-.25),Vector3(.64,.62,.10),"cb759e")
			for point in [Vector2(-.18,.55),Vector2(0,.48),Vector2(.18,.55),Vector2(0,.70)]:
				Art.oval(parent,Vector3(point.x,point.y,-.20),Vector3(.045,.045,.025),"f9dbae")
			Art.box(parent,Vector3(0,.915,-.28),Vector3(.22,.045,.08),frame)
			for x in [-.09,0.0,.09]:
				var height := .13-absf(x)*.65
				Art.box(parent,Vector3(x,.91+height/2,-.28),Vector3(.033,height,.06),frame).rotation.z = -x*3
				Art.oval(parent,Vector3(x*1.15,.91+height,-.28),Vector3(.059,.06,.059),frame)
			Art.oval(parent,Vector3(0,.30,1.105),Vector3(.72,.30,.13),frame)
		Facilities.RACECAR_BED:
			Art.oval(parent,Vector3(0,.21,.42),Vector3(.80,.36,1.55),frame)
			Art.box(parent,Vector3(0,.24,1.11),Vector3(.60,.20,.137),frame)
			Art.box(parent,Vector3(0,.12,1.15),Vector3(.62,.05,.075),"f3b479")
			Art.box(parent,Vector3(0,.23,1.181),Vector3(.23,.065,.022),"413a42")
			for x in [-.32,.32]:
				Art.box(parent,Vector3(x,.34,.39),Vector3(.11,.105,1.45),frame)
				Art.box(parent,Vector3(x,.385,-.27),Vector3(.09,.22,.12),frame)
				Art.oval(parent,Vector3(x*.73,.275,1.167),Vector3(.124,.087,.048),"fff0bc")
				for z in [-.19,.98]:
					Art.disc(parent,Vector3(x*1.1,.14,z),Vector3(.27,.084,.27),"413a42").rotation.z = PI/2
					Art.disc(parent,Vector3(x*1.2,.14,z),Vector3(.133,.025,.133),"ded2bf").rotation.z = PI/2
			Art.box(parent,Vector3(0,.51,-.30),Vector3(.73,.063,.19),frame)
			Art.box(parent,Vector3(0,.328,1.157),Vector3(.094,.035,.08),"fff0bc")
		var bunk when bunk in Facilities.BUNK_BEDS:
			for x in [-.33,.33]:
				for z in [-.32,1.11]:
					Art.box(parent,Vector3(x,.66,z),Vector3(.07,1.32,.07),frame)
				Art.box(parent,Vector3(x,1.275,.39),Vector3(.045,.066,1.42),frame)
				Art.box(parent,Vector3(x,1.13,.39),Vector3(.045,.049,1.42),frame)
			for z in [-.32,1.11]:
				Art.box(parent,Vector3(0,1.20,z),Vector3(.66,.17,.052),frame)
			Art.box(parent,Vector3(0,.97,.40),Vector3(.73,.11,1.50),frame)
			Art.box(parent,Vector3(0,1.06,.40),Vector3(.65,.11,1.39),"fff0df")
			var upper_duvet := "b2c4dc" if bunk == Facilities.BUNK_BED else Color(duvet).lightened(.22).to_html(false)
			Art.box(parent,Vector3(0,1.113,.57),Vector3(.63,.055,1.02),upper_duvet)
			Art.oval(parent,Vector3(0,1.128,-.17),Vector3(.49,.10,.28),"fff8e9")
			var ladder := FacilityArt.hinge(parent,Vector3(.155,0,1.15),"BunkLadder")
			for x in [-.135,.135]:
				Art.box(ladder,Vector3(x,.62,-.006),Vector3(.039,1.24,.051),"d0aa7b")
			for height in [.23,.43,.63,.83,1.03]:
				Art.box(ladder,Vector3(0,height,0),Vector3(.27,.041,.053),"d0aa7b")
			draw_bunk_details(parent,bunk,frame)
		Facilities.CLOUD_BED:
			Art.oval(parent,Vector3(0,.65,-.31),Vector3(.73,.72,.15),"b3c0ec")
			for puff in [Vector3(-.23,.63,.28),Vector3(.21,.65,.32),Vector3(0,.51,.42)]:
				Art.oval(parent,Vector3(puff.x,puff.y,-.24),Vector3(puff.z,puff.z*.75,.17),"f7f4fa")
			disc(parent,Vector3(-.055,.82,-.235),Vector3(.265,.013,.265),"f8d692").rotation.x = PI/2
			disc(parent,Vector3(.023,.866,-.225),Vector3(.215,.009,.215),"b3c0ec").rotation.x = PI/2
			for x in [-.28,.0,.28]:
				Art.oval(parent,Vector3(x,.18,1.06),Vector3(.25,.25,.24),"f7f4fa")
			for x in [-.31,.31]:
				for z in [.10,.44,.78]:
					Art.oval(parent,Vector3(x,.17,z),Vector3(.18,.23,.43),"f7f4fa")
		Facilities.TREEHOUSE_BED:
			for x in [-.325,.325]:
				Art.box(parent,Vector3(x,.48,-.32),Vector3(.075,.96,.086),frame)
				Art.box(parent,Vector3(x*.56,1.076,-.13),Vector3(.46,.065,.48),"738f61").rotation.z = -signf(x)*.55
			Art.box(parent,Vector3(0,.67,-.35),Vector3(.64,.47,.07),"ce9b6a")
			Art.box(parent,Vector3(0,.75,-.303),Vector3(.25,.24,.026),"f1d29a")
			Art.box(parent,Vector3(0,.75,-.283),Vector3(.187,.176,.022),"7c9a80")
			Art.box(parent,Vector3(0,.75,-.267),Vector3(.023,.176,.025),frame)
			Art.box(parent,Vector3(0,.75,-.267),Vector3(.187,.022,.025),frame)
			Art.box(parent,Vector3(0,.29,1.07),Vector3(.66,.18,.09),frame)
			for x in [-.31,.31]:
				for z in [.77,.94,1.09]:
					Art.oval(parent,Vector3(x,.32,z),Vector3(.10,.058,.15),"96ad68").rotation.y = z*2.2
			for leaf in [Vector2(-.30,.92),Vector2(-.25,.83),Vector2(-.31,.75),Vector2(.31,1.01)]:
				Art.oval(parent,Vector3(leaf.x,leaf.y,-.076),Vector3(.12,.055,.083),"9cb778").rotation.z = -leaf.x*2
		Facilities.BOAT_BED:
			Art.oval(parent,Vector3(0,.21,.42),Vector3(.79,.38,1.56),frame)
			Art.oval(parent,Vector3(0,.31,1.058),Vector3(.71,.21,.285),"bf9261")
			Art.oval(parent,Vector3(0,.56,-.30),Vector3(.65,.40,.14),"bf9261")
			for x in [-.36,.36]:
				Art.box(parent,Vector3(x,.335,.40),Vector3(.068,.06,1.39),"ddbb86")
				for z in [.25,.69]:
					disc(parent,Vector3(x,.23,z),Vector3(.100,.067,.100),"e8ba71").rotation.z = PI/2
					disc(parent,Vector3(x*1.10,.23,z),Vector3(.062,.018,.062),"34575f").rotation.z = PI/2
			disc(parent,Vector3(-.25,.67,-.32),Vector3(.041,.57,.041),"c59a67")
			Art.oval(parent,Vector3(-.25,.96,-.32),Vector3(.059,.065,.059),"ebc484")
			Art.piece(parent,pennant,Vector3(-.12,.87,-.32),Vector3(.118,.24,.023),"d97963").rotation.z = -PI/2

static func draw_bunk_details(parent: Node3D, style: String, frame: String) -> void:
	match style:
		Facilities.MUSHROOM_BUNK:
			for x in [-.25,.25]:
				for z in [-.275,1.075]:
					Art.oval(parent,Vector3(x,1.33,z),Vector3(.25,.15,.25),"f8dfb9")
					Art.oval(parent,Vector3(x,1.405,z),Vector3(.30,.21,.25),"cb665d")
					for spot in [Vector3(-.081,.034,.098),Vector3(.067,.064,.083),Vector3(.006,.094,-.024)]:
						Art.oval(parent,Vector3(x,1.405,z)+spot,Vector3(.062,.042,.053),"fff1d4")
			for x in [-.35,.35]:
				for z in [.14,.39,.64]:
					Art.oval(parent,Vector3(x,1.265,z),Vector3(.045,.087,.18),"81a36f").rotation.x = -.45
		Facilities.ROCKET_BUNK:
			for x in [-.32,.32]:
				Art.oval(parent,Vector3(x*.94,1.26,-.29),Vector3(.20,.75,.22),"ece5da")
				Art.oval(parent,Vector3(x*.94,1.52,-.29),Vector3(.16,.24,.18),"de735a")
				Art.piece(parent,pennant,Vector3(x,.94,-.13),Vector3(.28,.38,.10),"de735a").rotation.y = PI/2
				Art.box(parent,Vector3(x*1.07,.986,.49),Vector3(.066,.077,1.16),"de735a")
				for z in [.27,.76]:
					disc(parent,Vector3(x*1.10,1.21,z),Vector3(.157,.054,.157),"e9cc90").rotation.z = PI/2
					disc(parent,Vector3(x*1.19,1.21,z),Vector3(.111,.025,.111),"8ad6de").rotation.z = PI/2
			Art.box(parent,Vector3(0,1.22,1.143),Vector3(.24,.075,.024),"ece5da")
		Facilities.SANDCASTLE_BUNK:
			for x in [-.32,.32]:
				for z in [-.30,1.10]:
					disc(parent,Vector3(x*.94,.76,z),Vector3(.155,1.52,.155),frame)
					disc(parent,Vector3(x*.94,1.44,z),Vector3(.20,.12,.20),"efd09a")
					for merlon in [Vector2(-.065,-.057),Vector2(.065,-.057),Vector2(-.065,.057),Vector2(.065,.057)]:
						Art.box(parent,Vector3(x*.94+merlon.x,1.52,z+merlon.y),Vector3(.063,.10,.063),"efd09a")
				Art.box(parent,Vector3(x,1.19,.39),Vector3(.062,.145,1.33),frame)
				for z in [-.12,.13,.38,.63,.88]:
					Art.box(parent,Vector3(x,1.30,z),Vector3(.066,.09,.13),"efd09a")
			Art.box(parent,Vector3(0,1.24,1.142),Vector3(.185,.10,.024),"9a6a4c")
			Art.oval(parent,Vector3(0,1.29,1.142),Vector3(.185,.18,.024),"9a6a4c")
		Facilities.RAINBOW_BUNK:
			if rainbow_arch == null:
				rainbow_arch = build_rainbow_arch()
			for z in [-.33,1.12]:
				var arch := MeshInstance3D.new()
				arch.mesh = rainbow_arch
				arch.position = Vector3(0,1.30,z)
				parent.add_child(arch)
				for x in [-.23,.23]:
					for puff in range(3):
						Art.oval(parent,Vector3(x+(puff-1)*.07,1.29+.041*(puff%2),z),Vector3(.145,.13,.14),"fff4e8")
			for x in [-.33,.33]:
				for stripe in RAINBOW_COLORS.size():
					Art.box(parent,Vector3(x,1.265,stripe*.195),Vector3(.057,.078,.19),RAINBOW_COLORS[stripe])

static func build_rainbow_arch() -> ArrayMesh:
	var arch := ArrayMesh.new()
	for stripe in RAINBOW_COLORS.size():
		var band := SurfaceTool.new()
		band.begin(Mesh.PRIMITIVE_TRIANGLES)
		band.set_smooth_group(-1)
		var radius := .29-stripe*.038
		var previous := PackedVector3Array()
		for step in range(25):
			var angle := step*PI/24.0
			var radial := Vector3(cos(angle),sin(angle),0)
			var outer := radial*radius
			var inner := radial*(radius-.038)
			var depth := Vector3.BACK*.0275
			var edge := PackedVector3Array([outer+depth,inner+depth,inner-depth,outer-depth])
			if step > 0:
				for face in range(4):
					var next := (face+1)%4
					band.add_triangle_fan(PackedVector3Array([previous[face],previous[next],edge[next],edge[face]]))
			previous = edge
		band.generate_normals()
		band.set_material(Art.material(RAINBOW_COLORS[stripe]))
		band.commit(arch)
	return arch

static func draw(parent: Node3D, item: String, placed: bool, connections := []) -> void:
	match item:
		var decor when decor in Facilities.HOME_DECOR:
			draw_decor(parent,decor)
		var table when table in Facilities.TABLE_VARIANTS:
			draw_table(parent,table)
		var chair when chair in Facilities.CHAIR_VARIANTS:
			draw_chair(parent,chair)
		Facilities.SPA_TUB:
			draw_spa_tub(parent)
		var tub when tub in Facilities.BATHTUBS:
			var basin := FacilityArt.hinge(parent,Vector3.ZERO,"Basin")
			basin.scale = Vector3(1.19,1.28,1.19)
			draw_tub(basin,Facilities.BATHTUBS.find(tub))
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
		Facilities.LAUNDRY_BASKET:
			draw_laundry_basket(parent,placed)
		var wardrobe when wardrobe in Facilities.WARDROBES:
			draw_wardrobe(parent,Facilities.WARDROBES.find(wardrobe))
		var tv when tv in Facilities.TVS:
			draw_tv(parent,Facilities.TVS.find(tv))
		"Retro fridge":
			fridge_cabinet(parent,.62,1.10,.52,-.025,"a34b42")
			disc(parent,Vector3(0,1.09,-.025),Vector3(.62,.15,.52),"a34b42")
			var front := fridge_front(parent)
			Art.box(front,Vector3(0,.47,.24),Vector3(.59,.78,.10),"e47e68")
			Art.box(front,Vector3(0,.99,.24),Vector3(.59,.22,.10),"e47e68")
			for y in [.76,.96]:
				var handle := Art.oval(front,Vector3(.10,y,.30),Vector3(.28,.065,.075),"fff2d6")
				if y < .8: handle.name = "Handle"
			Art.box(parent,Vector3(0,.047,0),Vector3(.56,.085,.48),"665255")
		"Futuristic fridge":
			fridge_cabinet(parent,.64,1.18,.54,-.02,"434763")
			var front := fridge_front(parent)
			for x in [-.151,.151]:
				Art.box(front,Vector3(x,.62,.255),Vector3(.275,1.02,.085),"75829e")
			Art.box(front,Vector3(0,.60,.299),Vector3(.015,1.0,.01),"a4eced")
			Art.box(front,Vector3(.14,.79,.302),Vector3(.16,.23,.016),"293246")
			Art.box(front,Vector3(.22,.60,.323),Vector3(.032,.19,.040),"bddcdb").name = "Handle"
			for y in [.76,.81,.86]:
				Art.box(front,Vector3(.14,y,.313),Vector3(.095,.018,.008),"8ce5e6")
		Facilities.GLASS_DOOR_FRIDGE:
			Art.box(parent,Vector3(0,.57,-.251),Vector3(.64,1.14,.088),"33585f")
			Art.box(parent,Vector3(0,.58,-.199),Vector3(.53,.93,.025),"8bb5ae")
			for x in [-.295,.295]:
				Art.box(parent,Vector3(x,.57,0),Vector3(.05,1.14,.59),"33585f")
			Art.box(parent,Vector3(0,.070,0),Vector3(.58,.14,.59),"33585f")
			Art.box(parent,Vector3(0,1.10,0),Vector3(.58,.08,.59),"33585f")
			Art.box(parent,Vector3(0,1.051,.02),Vector3(.50,.012,.40),"d1ece2")
			for row in 3:
				var shelf := .26+.245*row
				Art.box(parent,Vector3(0,shelf,0),Vector3(.55,.025,.48),"bad8ce")
				for column in 3:
					var x := -.16+.16*column
					var height := .091+.024*((row+column)%3)
					var color: String = ["c39a66","eee4c9","8cad79"][(row+column)%3]
					Art.box(parent,Vector3(x,shelf+.013+height/2,.10),Vector3(.076,height,.064),color)
			var front := fridge_front(parent)
			for x in [-.28,.28]:
				Art.box(front,Vector3(x,.60,.306),Vector3(.04,.99,.036),"527477")
			for y in [.122,1.075]:
				Art.box(front,Vector3(0,y,.306),Vector3(.56,.038,.036),"527477")
			var pane := Art.box(front,Vector3(0,.60,.308),Vector3(.52,.92,.012),"a0d4cf")
			var glass := Art.material("a0d4cf").duplicate() as StandardMaterial3D
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color.a = .25
			glass.roughness = .22
			pane.material_override = glass
			Art.box(front,Vector3(.255,.63,.347),Vector3(.026,.24,.032),"d1c59e").name = "Handle"
		"Country fridge":
			fridge_cabinet(parent,.65,1.12,.59,0,"738466")
			var front := fridge_front(parent)
			for y in [.33,.83]:
				Art.box(front,Vector3(0,y,.305),Vector3(.54,.44,.038),"9aa780")
				Art.box(front,Vector3(0,y,.328),Vector3(.44,.34,.018),"859778")
				var knob := Art.oval(front,Vector3(.18,y+.12,.357),Vector3(.065,.065,.057),"e6bb7d")
				if y < .5: knob.name = "Handle"
		var light when light in Facilities.LAMPS + Facilities.LIGHTS:
			draw_light(parent,light,placed)
		var light when light in Facilities.CEILING_LIGHTS:
			draw_ceiling_light(parent,light,placed)

static func fridge_cabinet(parent: Node3D, width: float, height: float, depth: float, center_z: float, color: String) -> void:
	var back := center_z-depth*.5
	Art.box(parent,Vector3(0,height*.5,back+.035),Vector3(width,height,.07),color)
	for side in [-1,1]:
		Art.box(parent,Vector3(side*(width*.5-.025),height*.5,center_z),Vector3(.05,height,depth),color)
	for y in [.035,height-.035]:
		Art.box(parent,Vector3(0,y,center_z),Vector3(width,.07,depth),color)
	for y in [.35,.62,.88]:
		Art.box(parent,Vector3(0,y,center_z),Vector3(width-.10,.025,depth-.025),"dae6d9")

static func fridge_front(parent: Node3D) -> Node3D:
	var pivot := FacilityArt.hinge(parent,Vector3(-.30,0,.25),"FridgeDoor")
	return FacilityArt.hinge(pivot,-pivot.position,"Front")

static func draw_table(parent: Node3D, item: String) -> void:
	var top: float = Facilities.TABLETOP_HEIGHTS["Table"]
	match item:
		"Table":
			for x in [-.25,.25]:
				for z in [-.22,.22]:
					Art.piece(parent,furniture_leg,Vector3(x,(top-.06)/2,z),Vector3(.088,top-.06,.088),"bb8e62")
				Art.box(parent,Vector3(x,top-.099,0),Vector3(.05,.081,.46),"c39669")
			for z in [-.22,.22]:
				Art.box(parent,Vector3(0,top-.099,z),Vector3(.52,.081,.05),"c39669")
			Art.box(parent,Vector3(0,top-.048,0),Vector3(.68,.034,.64),"cfa476")
			Art.box(parent,Vector3(0,top-.016,0),Vector3(.672,.032,.206),"e5bc8f")
			for z in [-.207,.207]:
				Art.box(parent,Vector3(0,top-.016,z),Vector3(.672,.032,.206),"e2b688")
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
	if item == "Chair":
		for x in [-.196,.196]:
			for z in [-.193,.166]:
				Art.piece(parent,furniture_leg,Vector3(x,.155,z),Vector3(.074,.31,.074),"bb8e62")
			Art.box(parent,Vector3(x,.185,-.014),Vector3(.038,.034,.36),"c39669")
			Art.piece(parent,cylinder,Vector3(x,.515,-.248),Vector3(.061,.40,.061),"bb8e62").rotation.x = -.27
		Art.box(parent,Vector3(0,.317,-.012),Vector3(.52,.066,.46),"d5aa7e")
		Art.oval(parent,Vector3(0,.353,-.012),Vector3(.50,.054,.446),"b4bea2")
		Art.oval(parent,Vector3(0,.700,-.286),Vector3(.55,.16,.116),"ddb185")
		for x in [-.164,.164]:
			Art.oval(parent,Vector3(x,.700,-.241),Vector3(.042,.042,.024),"efce9f")
		return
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

static func draw_laundry_basket(parent: Node3D, placed: bool) -> void:
	Art.box(parent,Vector3(0,.047,0),Vector3(.43,.08,.34),"a66e50")
	for side in [-1,1]:
		Art.box(parent,Vector3(side*.218,.22,0),Vector3(.042,.36,.37),"c48e62")
		Art.box(parent,Vector3(0,.22,side*.174),Vector3(.44,.36,.042),"c48e62")
		Art.box(parent,Vector3(side*.218,.40,0),Vector3(.058,.046,.404),"e4b88b")
		Art.box(parent,Vector3(0,.40,side*.174),Vector3(.48,.046,.058),"e4b88b")
		for y in [.11,.18,.25,.32]:
			Art.box(parent,Vector3(0,y,side*.197),Vector3(.44,.018,.012),"ddb082")
			Art.box(parent,Vector3(side*.241,y,0),Vector3(.012,.018,.37),"ddb082")
		Art.box(parent,Vector3(side*.25,.35,0),Vector3(.014,.047,.13),"936247")
	var clothes := basket_clothes(parent,Vector3(0,.35,0))
	for garment: Node3D in clothes.get_children():
		garment.visible = not placed

static func basket_clothes(parent: Node3D, at: Vector3) -> Node3D:
	var clothes := Node3D.new()
	clothes.name = "BasketClothes"
	parent.add_child(clothes)
	clothes.position = at
	for i in Facilities.LAUNDRY_CAPACITY:
		Art.oval(clothes,Vector3((i-1)*.10,i*.036,(i%2)*.09-.04),
			Vector3(.24,.115,.20),["b3c7df","daa1ad","f1d2a0"][i])
	return clothes

static func draw_laundry_appliance(parent: Node3D, dryer: bool) -> void:
	var accent := "e6ae86" if dryer else "91bfb7"
	Art.box(parent,Vector3(0,.04,0),Vector3(.57,.08,.50),"746675")
	Art.box(parent,Vector3(0,.42,0),Vector3(.66,.73,.57),"f4e8dc" if dryer else "edf2e9")
	Art.box(parent,Vector3(0,.70,.292),Vector3(.61,.12,.035),accent)
	Art.oval(parent,Vector3(.23,.70,.321),Vector3(.095,.095,.046),"f7f3e9")
	Art.box(parent,Vector3(-.17,.70,.315),Vector3(.19,.041,.02),"695965" if dryer else "465f66")
	Art.oval(parent,Vector3(0,.365,.298),Vector3(.45,.45,.07),"38494d")
	Art.oval(parent,Vector3(0,.365,.334),Vector3(.36,.36,.065),"584c5b" if dryer else "416069")
	var drum := Node3D.new()
	drum.name = "LaundryDrum"
	parent.add_child(drum)
	drum.position = Vector3(0,.365,.365)
	Art.oval(drum,Vector3(-.07,.065,0),Vector3(.16,.068,.016),"b7a2ad" if dryer else "a5cecd")
	Art.oval(drum,Vector3(.058,-.068,0),Vector3(.12,.08,.014),"dca878" if dryer else "82a6bf")
	var door := FacilityArt.hinge(parent,Vector3(-.217,.365,.37),"LaundryDoor")
	var rim := TorusMesh.new()
	rim.inner_radius = .179
	rim.outer_radius = .237
	rim.rings = 24
	rim.ring_segments = 8
	Art.piece(door,rim,Vector3(.217,0,.014),Vector3(1,.43,1),accent).rotation.x = PI/2
	Art.box(door,Vector3(.422,.005,.03),Vector3(.065,.10,.045),"fff1df").name = "Handle"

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

static func laundry_shirt(parent: Node3D, at: Vector3, color := "d68fa6") -> Node3D:
	var shirt := Node3D.new()
	parent.add_child(shirt)
	shirt.position = at
	Art.box(shirt,Vector3(0,-.155,0),Vector3(.23,.20,.045),color)
	Art.box(shirt,Vector3(0,-.065,0),Vector3(.145,.023,.05),"efbdc9")
	Art.box(shirt,Vector3(0,-.024,0),Vector3(.024,.065,.024),"e5c79f")
	Art.box(shirt,Vector3(.018,.009,0),Vector3(.058,.017,.024),"e5c79f")
	for side in [-1,1]:
		var sleeve := Art.box(shirt,Vector3(side*.137,-.105,0),Vector3(.102,.075,.048),color)
		sleeve.rotation.z = -side*.42
		var hanger := Art.box(shirt,Vector3(side*.060,-.046,0),Vector3(.132,.016,.020),"e5c79f")
		hanger.rotation.z = -side*.34
	return shirt

static func folded_clothes(parent: Node3D, at: Vector3, colors := ["9da7cf","e5b38c","d68fa6"]) -> Node3D:
	var pile := Node3D.new()
	parent.add_child(pile)
	pile.position = at
	for layer in 3:
		var cloth := Art.box(pile,Vector3(.022*(layer-1),.032+.051*layer,0),Vector3(.32-.03*layer,.053,.25-.025*layer),
			colors[layer])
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

static func draw_shag_rug(parent: Node3D, size: Vector2, colour: Color, ghost: bool) -> void:
	Art.box(parent,Vector3.UP*.040,Vector3(size.x,.058,size.y),colour.darkened(.15).to_html(false))
	if ghost:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var grid := Vector2i((size/.035).floor()).clamp(Vector2i.ONE,Vector2i(72,72))
	var tuft := SphereMesh.new()
	tuft.radial_segments = 5
	tuft.rings = 3
	var fibres := MultiMesh.new()
	fibres.transform_format = MultiMesh.TRANSFORM_3D
	fibres.use_colors = true
	fibres.mesh = tuft
	fibres.instance_count = grid.x*grid.y
	for z in grid.y:
		for x in grid.x:
			var offset := (Vector2(x+rng.randf_range(.20,.80),z+rng.randf_range(.20,.80))/Vector2(grid)-Vector2(.5,.5)) * size
			var height := rng.randf_range(.055,.100)
			var lean := Basis.from_euler(Vector3(rng.randf_range(-.90,.90),0,rng.randf_range(-.90,.90)))
			var shape := Basis.from_scale(Vector3(.031,height,.027))
			var index := z*grid.x+x
			fibres.set_instance_transform(index,Transform3D(lean*shape,Vector3(offset.x,.067+height*.16,offset.y)))
			fibres.set_instance_color(index,colour.lerp(Color.WHITE,rng.randf_range(.02,.15)).darkened(rng.randf_range(0,.18)))
	var pile := MultiMeshInstance3D.new()
	var wool := StandardMaterial3D.new()
	wool.vertex_color_use_as_albedo = true
	pile.material_override = wool
	pile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pile.multimesh = fibres
	parent.add_child(pile)

static func draw_runner(parent: Node3D, item: String, size: Vector2) -> void:
	var style := Facilities.RUNNERS.find(item)
	var edge: String = ["866449","a34d36","2b415d","4d624a","8f4a62"][style]
	var field: String = ["c5a582","cb745a","4f7394","a9b78a","bf748c"][style]
	var accent: String = ["ecd8b4","f2bf8d","f2d8a5","e3e3b7","f6d6cf"][style]
	Art.box(parent,Vector3.UP*.027,Vector3(size.x,.010,size.y),edge)
	Art.box(parent,Vector3.UP*.034,Vector3(size.x*.93,.006,size.y*.96),accent)
	Art.box(parent,Vector3.UP*.039,Vector3(size.x*.87,.006,size.y*.92),field)
	var rows := clampi(roundi(size.y/size.x*2),3,12)
	var motif := minf(size.x,size.y/rows)
	for row in rows:
		var z := ((row+.5)/rows-.5)*size.y*.86
		match style:
			0:
				for side in [-1,1]:
					Art.box(parent,Vector3(side*size.x*.15,.044,z),Vector3(motif*.40,.005,motif*.07),accent).rotation.y = side*PI/4
			1:
				for offset in [-.12,.12]:
					Art.box(parent,Vector3(0,.044,z+offset*motif),Vector3(size.x*.87,.005,motif*.075),accent)
			2:
				Art.box(parent,Vector3(0,.044,z),Vector3(motif*.44,.005,motif*.44),accent).rotation.y = PI/4
				Art.box(parent,Vector3(0,.048,z),Vector3(motif*.24,.005,motif*.24),edge).rotation.y = PI/4
			3:
				for column in 4:
					if (row+column)%2 == 0:
						Art.box(parent,Vector3((column-1.5)*size.x*.21,.044,z),Vector3(size.x*.21,.005,size.y*.86/rows),accent)
			4:
				for petal in 5:
					var angle := TAU*petal/5
					var offset := Vector3(cos(angle),0,sin(angle))*motif*.17
					disc(parent,Vector3(0,.044,z)+offset,Vector3(motif*.17,.005,motif*.17),accent)
				disc(parent,Vector3(0,.048,z),Vector3(motif*.14,.005,motif*.14),"e6b682")

static func draw_tub(parent: Node3D, style: int) -> void:
	match style:
		0:
			for x in [-.22,.22]:
				for z in [-.23,.23]:
					Art.oval(parent,Vector3(x,.08,z),Vector3(.13,.16,.13),"b78e58")
			Art.oval(parent,Vector3(0,.25,0),Vector3(.71,.37,.76),"f1e4d5")
			disc(parent,Vector3(0,.314,0),Vector3(.73,.085,.76),"fff5e7")
			disc(parent,Vector3(0,.36,0),Vector3(.59,.018,.64),"91c9d1").name = "WaterSurface"
		1:
			disc(parent,Vector3(0,.205,0),Vector3(.72,.41,.72),"b57546")
			for band in [.09,.31]:
				disc(parent,Vector3(0,band,0),Vector3(.735,.038,.735),"775952")
			for i in range(12):
				var angle := TAU*i/12
				var seam := Art.box(parent,Vector3(.355*cos(angle),.201,.355*sin(angle)),Vector3(.014,.18,.014),"d49a67")
				seam.rotation.y = -angle
			disc(parent,Vector3(0,.411,0),Vector3(.72,.033,.72),"e4b884")
			disc(parent,Vector3(0,.433,0),Vector3(.60,.014,.60),"81bfc5").name = "WaterSurface"
		3:
			for x in [-.23,.23]:
				Art.box(parent,Vector3(x,.047,0),Vector3(.08,.094,.44),"665250")
			Art.oval(parent,Vector3(0,.23,0),Vector3(.71,.38,.75),"b56d56")
			disc(parent,Vector3(0,.332,0),Vector3(.74,.046,.76),"dc9d77")
			disc(parent,Vector3(0,.36,0),Vector3(.61,.016,.64),"9acbd0").name = "WaterSurface"
		4:
			disc(parent,Vector3(0,.197,0),Vector3(.73,.39,.73),"7b8286")
			disc(parent,Vector3(0,.369,0),Vector3(.75,.075,.75),"a2aaa7")
			disc(parent,Vector3(0,.414,0),Vector3(.54,.016,.54),"87babf").name = "WaterSurface"
		_:
			Art.box(parent,Vector3(0,.15,0),Vector3(.68,.30,.73),"be9f9c")
			Art.box(parent,Vector3(0,.31,0),Vector3(.74,.068,.76),"ecd6ca")
			Art.box(parent,Vector3(0,.348,0),Vector3(.59,.014,.62),"9eced4").name = "WaterSurface"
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

const SPA_SEATS := [Vector3(-.35,0,-.35),Vector3(.35,0,-.35),Vector3(-.35,0,.35),Vector3(.35,0,.35)]

static func draw_spa_tub(parent: Node3D) -> void:
	disc(parent,Vector3.UP*.055,Vector3(1.44,.11,1.44),"604946")
	disc(parent,Vector3.UP*.245,Vector3(1.51,.40,1.51),"94654f")
	for index in 24:
		var angle := index*TAU/24
		var slat := Art.box(parent,Vector3(.751*sin(angle),.233,.751*cos(angle)),Vector3(.022,.30,.012),"805344")
		slat.rotation.y = angle
	disc(parent,Vector3.UP*.439,Vector3(1.33,.020,1.33),"79c9cd").name = "WaterSurface"
	var rim := TorusMesh.new()
	rim.inner_radius = .625
	rim.outer_radius = .784
	rim.rings = 36
	rim.ring_segments = 12
	Art.piece(parent,rim,Vector3.UP*.455,Vector3(1,.50,1),"f5e5d7")
	for seat: Vector3 in SPA_SEATS:
		Art.oval(parent,seat*1.18+Vector3.UP*.447,Vector3(.27,.055,.23),"acd6d5")
		for side in [-1,1]:
			var ripple := Art.disc(parent,seat*.58+Vector3(side*.061,.451,.027*side),Vector3(.071,.005,.052),"b8e1e0")
			ripple.scale.x *= absf(side+.22)
	Art.box(parent,Vector3(0,.475,-.697),Vector3(.21,.025,.073),"504653")
	for x in [-.048,0.0,.048]:
		Art.oval(parent,Vector3(x,.491,-.697),Vector3(.021,.012,.017),"f5bb86")

static func start_bath_steam(tub: Node3D, spa_seat := -1) -> CPUParticles3D:
	var steam_name := "BathSteam" if spa_seat < 0 else "BathSteam%d" % spa_seat
	var steam := tub.get_node_or_null(steam_name) as CPUParticles3D
	if steam == null:
		var at: Vector3 = Vector3(0,.43,.08) if spa_seat < 0 else SPA_SEATS[spa_seat]*.8+Vector3.UP*.49
		steam = FacilityArt.puff_particles(at,Vector2(.17,.19),1.6,14 if spa_seat < 0 else 8)
		steam.name = steam_name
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
		"Window":"b88a65",
		"Circle window":"aa7650","Square window":"849b82","Arch window":"b48b64",
		"Picture window":"ddbf96","Diamond window":"927994",
		"Linen drape window":"a77c60","Rose drape window":"926779","Frosted privacy window":"8da7a4"
	}[style]
	var glass := "add4d5"
	var at := Vector3(0,.75,0)
	match style:
		"Window":
			Art.box(parent,Vector3(0,.68,0),Vector3(.76,.85,.13),frame)
			Art.box(parent,Vector3(0,.68,0),Vector3(.69,.78,.146),glass)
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
		"Linen drape window","Rose drape window":
			var linen := style == "Linen drape window"
			var folds := ["d0ac82","e9d2ad","f8e8cd"] if linen else ["ac687c","cb8598","e6a9b7"]
			Art.box(parent,at,Vector3(.70,.67,.13),frame)
			Art.box(parent,at,Vector3(.60,.57,.146),glass)
			Art.box(parent,at,Vector3(.028,.57,.16),frame)
			for side in [-1,1]:
				Art.box(parent,at+Vector3(0,.245,side*.082),Vector3(.63,.026,.028),frame)
				for panel in [-1,1]:
					for fold in folds.size():
						var x: float = panel*(.248-fold*.047)
						var drape := Art.box(parent,at+Vector3(x,-.016,side*(.091+fold*.006)),
							Vector3(.057,.49,.026),folds[fold])
						drape.rotation.z = panel*(.02+fold*.09)
					Art.box(parent,at+Vector3(panel*.227,-.075,side*.114),
						Vector3(.148,.030,.025),"b38d63" if linen else "f0c894").rotation.z = panel*.10
		"Frosted privacy window":
			Art.box(parent,at,Vector3(.54,.60,.13),frame)
			Art.box(parent,at,Vector3(.44,.50,.146),"dcebe8")
			for band in range(7):
				Art.box(parent,at+Vector3(0,(band-3)*.067,0),Vector3(.44,.016,.150),"c6dbda")
			Art.box(parent,at,Vector3(.46,.027,.167),frame)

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
		"Mushroom lamp":
			bulb.y = .78
			disc(parent,Vector3.UP*.040,Vector3(.35,.080,.35),"b48766")
			Art.piece(parent,Landscape.foliage,Vector3.UP*.377,Vector3(.16,.71,.16),"dec4a0")
			Art.oval(parent,bulb,Vector3(.45,.12,.45),warm)
			var cap := bulb+Vector3.UP*.068
			Art.piece(parent,Landscape.foliage,cap,Vector3(.55,.243,.52),"c7745d")
			for i in 5:
				var angle := i*TAU/5+.25
				var at := cap+Vector3(.16,.087+float(i%2)*.014,0).rotated(Vector3.UP,angle)
				Art.oval(parent,at,Vector3(.093-float(i%2)*.024,.028,.064),"f1d6a5").rotation = Vector3(0,angle,-.30)
			Art.oval(parent,cap+Vector3(-.034,.115,-.021),Vector3(.091,.022,.070),"f1d6a5")
		"Tripod lamp","Reading lamp":
			bulb.y = .99
			if item == "Tripod lamp":
				for i in 3:
					var angle := i*TAU/3
					var leg := Art.box(parent,Vector3(.10*cos(angle),.44,.10*sin(angle)),Vector3(.04,.90,.04),"a37354")
					leg.rotation = Vector3(-.23*sin(angle),0,.23*cos(angle))
			else:
				disc(parent,Vector3(0,.033,0),Vector3(.38,.066,.38),"66645f")
				disc(parent,Vector3(0,bulb.y*.50,0),Vector3(.075,bulb.y,.075),"7c756f")
			Art.oval(parent,bulb,Vector3(.43,.14,.43),warm)
			Art.oval(parent,bulb+Vector3.UP*.053,Vector3(.53,.22,.51),"d8b794" if item == "Tripod lamp" else "718eac")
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
		add_light_glow(parent,bulb + Vector3.UP*.13,warm)

static func draw_ceiling_light(parent: Node3D, item: String, placed: bool) -> void:
	var warm := "fff0bd"
	match item:
		"Flush mount":
			disc(parent,Vector3(0,-.035,0),Vector3(.49,.07,.49),"bc9466")
			Art.oval(parent,Vector3(0,-.086,0),Vector3(.41,.14,.41),warm)
		"Pendant light":
			disc(parent,Vector3(0,-.025,0),Vector3(.18,.05,.18),"84614d")
			disc(parent,Vector3(0,-.11,0),Vector3(.035,.18,.035),"84614d")
			Art.oval(parent,Vector3(0,-.235,0),Vector3(.44,.16,.44),"789b90")
			Art.oval(parent,Vector3(0,-.302,0),Vector3(.36,.065,.36),warm)
		"Track lights":
			Art.box(parent,Vector3(0,-.031,0),Vector3(.63,.062,.11),"58636b")
			for i in [-1,0,1]:
				var head := Vector3(i*.20,-.113,0)
				disc(parent,head,Vector3(.13,.11,.13),"74838a").rotation.z = i*.26
				disc(parent,head + Vector3(i*.014,-.052,0),Vector3(.105,.025,.105),warm).rotation.z = i*.26
	if placed:
		add_light_glow(parent,Vector3.DOWN*.38,warm)

static func add_light_glow(parent: Node3D, at: Vector3, tint: String) -> void:
	var glow := OmniLight3D.new()
	glow.name = &"LampGlow"
	glow.position = at
	glow.light_color = Color(tint)
	glow.light_energy = 1.55
	glow.omni_range = 3.0
	glow.omni_attenuation = 1.5
	parent.add_child(glow)
