extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const TREES := ["Tree","Cherry blossom","Pine tree","Orange tree"]
const BEDS := ["Daisy border","Lavender bed","Tulip planter","Wildflower patch"]
const FOUNTAINS := ["Tiered fountain","Mosaic fountain","Lily fountain","Bamboo fountain"]
const HEDGE := "Clipped hedge"
const DECORATIONS := [HEDGE,"Birdhouse","Garden lantern","Capybara statue",Facilities.FERN]
const ITEMS := TREES + BEDS + FOUNTAINS + DECORATIONS
const WATER := "78c5ce"
const SPLASH := "c5eef0"
static var pine_tier := CylinderMesh.new()
static var round_mesh := CylinderMesh.new()
static var lantern_glass := StandardMaterial3D.new()

static func _static_init() -> void:
	pine_tier.height = 1.0
	pine_tier.top_radius = .12
	pine_tier.radial_segments = 16
	pine_tier.rings = 0
	round_mesh.height = 1.0
	round_mesh.radial_segments = 24
	round_mesh.rings = 0
	lantern_glass.albedo_color = Color("f8d48c")
	lantern_glass.emission_enabled = true
	lantern_glass.emission = Color("ffcb76")
	lantern_glass.emission_energy_multiplier = .35

static func disc(n: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return Art.piece(n,round_mesh,at,size,color)

static func draw(n: Node3D, item: String, animate: bool) -> void:
	if item in TREES:
		draw_tree(n,item)
	elif item in BEDS:
		draw_bed(n,item)
	elif item in FOUNTAINS:
		draw_fountain(n,item,animate)
	else:
		draw_decoration(n,item)

static func draw_tree(n: Node3D, item: String) -> void:
	if item == "Tree":
		Art.disc(n,Vector3(0,.49,0),Vector3(.23,.98,.23),"a97f66")
	else:
		disc(n,Vector3(0,.44,0),Vector3(.19,.93,.19),"a97f66")
	match item:
		"Tree":
			Art.oval(n,Vector3(0,1.17,0),Vector3(1.18,1.25,1.10),"83a877")
			Art.oval(n,Vector3(-.32,1.03,.18),Vector3(.70,.74,.70),"8eaf7c")
		"Cherry blossom":
			var fork := disc(n,Vector3(.19,.80,0),Vector3(.12,.54,.12),"a97f66")
			fork.rotation.z = -.64
			Art.oval(n,Vector3(-.22,1.18,.03),Vector3(.92,.68,.90),"eaa0b6")
			Art.oval(n,Vector3(.29,1.28,-.08),Vector3(.82,.61,.82),"f2b8c6")
			Art.oval(n,Vector3(-.05,1.53,-.11),Vector3(.79,.57,.75),"f8c9d2")
			Art.oval(n,Vector3(.13,1.09,.27),Vector3(.55,.40,.54),"f0adbf")
		"Pine tree":
			for tier in 3:
				var width := 1.10-tier*.23
				Art.piece(n,pine_tier,Vector3(0,.72+tier*.37,0),Vector3(width,.65,width),["527f69","649479","78a586"][tier])
		"Orange tree":
			Art.oval(n,Vector3(0,1.15,0),Vector3(1.02,.90,.95),"72955d")
			Art.oval(n,Vector3(.17,1.32,-.12),Vector3(.68,.69,.68),"86aa65")
			for fruit in [Vector3(-.33,1.27,.29),Vector3(-.13,1.02,.43),Vector3(.29,1.20,.37),
					Vector3(.42,1.39,-.06),Vector3(.04,1.62,.09),Vector3(-.31,1.24,-.32)]:
				Art.oval(n,fruit,Vector3(.16,.16,.16),"ed994c")

static func draw_bed(n: Node3D, item: String) -> void:
	var height := .09
	match item:
		"Daisy border":
			Art.box(n,Vector3(0,.025,0),Vector3(.69,.075,.46),"77604f")
			for side in [-1,1]:
				for index in range(-2,3):
					Art.oval(n,Vector3(index*.135,.055,side*.23),Vector3(.15,.12,.13),"d4c5b2")
		"Lavender bed":
			height = .18
			disc(n,Vector3(0,.063,0),Vector3(.68,.18,.65),"c68568")
			disc(n,Vector3(0,.155,0),Vector3(.70,.055,.67),"de9e7d")
			disc(n,Vector3(0,.183,0),Vector3(.62,.012,.59),"725648")
		"Tulip planter":
			height = .20
			Art.box(n,Vector3(0,.085,0),Vector3(.72,.22,.57),"bd8965")
			Art.box(n,Vector3(0,.198,0),Vector3(.63,.012,.48),"725648")
			for side in [-1,1]:
				Art.box(n,Vector3(0,.19,side*.26),Vector3(.74,.048,.06),"dea775")
		"Wildflower patch":
			Art.oval(n,Vector3(-.12,.005,.02),Vector3(.49,.11,.51),"7fa570")
			Art.oval(n,Vector3(.12,.015,-.05),Vector3(.50,.13,.47),"8fb477")
	var spots := [Vector2(-.23,.10),Vector2(-.14,-.13),Vector2(.02,.13),Vector2(.07,-.16),Vector2(.22,.06)]
	for i in spots.size():
		var base := Vector3(spots[i].x,height,spots[i].y)
		var stem := .11+(i%3)*.04
		disc(n,base+Vector3.UP*(stem/2),Vector3(.026,stem,.026),"5a874e")
		var leaf := Art.oval(n,base+Vector3(.035,stem*.38,0),Vector3(.10,.035,.047),"81a961")
		leaf.rotation.z = .55
		var bloom := base+Vector3.UP*stem
		match item:
			"Lavender bed":
				Art.oval(n,bloom+Vector3.UP*.035,Vector3(.068,.16,.073),["a68ac9","8d74b6"][i%2])
			"Tulip planter":
				Art.oval(n,bloom+Vector3.UP*.035,Vector3(.105,.10,.095),["d67580","e9a456","edb0ba"][i%3])
			_:
				var petals: String = "fff5dd" if item == "Daisy border" else ["e692af","d3ade0","f5d47b"][i%3]
				for petal in 4:
					var offset := Vector3(.043,0,0).rotated(Vector3.UP,petal*PI/2)
					Art.oval(n,bloom+offset,Vector3(.064,.025,.064),petals)
				Art.oval(n,bloom+Vector3.UP*.012,Vector3(.047,.031,.047),"e6ac53")

static func draw_fountain(n: Node3D, item: String, animate: bool) -> void:
	var stone := "d8c5ae"
	var spout := Vector3(0,.35,0)
	match item:
		"Tiered fountain":
			basin(n,Vector3(0,.09,0),.74,stone)
			disc(n,Vector3(0,.32,0),Vector3(.17,.39,.17),"bdab9d")
			basin(n,Vector3(0,.51,0),.43,stone)
			disc(n,Vector3(0,.65,0),Vector3(.11,.19,.11),stone)
			Art.oval(n,Vector3(0,.75,0),Vector3(.13,.10,.13),stone)
			spout.y = .79
			for side in [-1,1]:
				waterfall(n,Vector3(side*.19,.40,0),.42,animate)
		"Mosaic fountain":
			Art.box(n,Vector3(0,.072,0),Vector3(.72,.19,.72),"91babc")
			Art.box(n,Vector3(0,.171,0),Vector3(.63,.020,.63),WATER)
			for side in [-1,1]:
				Art.box(n,Vector3(0,.179,side*.34),Vector3(.74,.065,.063),"46868f")
				Art.box(n,Vector3(side*.34,.179,0),Vector3(.063,.065,.62),"46868f")
				for x in range(-2,3):
					Art.box(n,Vector3(x*.13,.116,side*.365),Vector3(.088,.063,.02),["f3dbb6","729bba"][posmod(x,2)])
			disc(n,Vector3(0,.22,0),Vector3(.18,.09,.18),"e9d7bd")
			spout.y = .27
		"Lily fountain":
			basin(n,Vector3(0,.09,0),.74,"a5b7a5")
			disc(n,Vector3(0,.205,0),Vector3(.29,.035,.29),"71966d")
			for petal in 6:
				var angle := petal*TAU/6
				var offset := Vector3(.13,.25,0).rotated(Vector3.UP,angle)
				var leaf := Art.oval(n,offset,Vector3(.21,.085,.12),"eeafd0")
				leaf.rotation.y = angle
			Art.oval(n,Vector3(0,.265,0),Vector3(.12,.09,.12),"f1cb77")
			spout.y = .31
		"Bamboo fountain":
			basin(n,Vector3(0,.09,.055),.67,"9d9994")
			for side in [-1,1]:
				disc(n,Vector3(side*.19,.31,-.20),Vector3(.092,.58,.092),"83985d")
				disc(n,Vector3(side*.19,.45,-.20),Vector3(.104,.03,.104),"a3b578")
			var beam := disc(n,Vector3(0,.53,-.20),Vector3(.09,.47,.09),"9aad6b")
			beam.rotation.z = PI/2
			var pipe := disc(n,Vector3(0,.52,-.08),Vector3(.10,.33,.10),"a3b578")
			pipe.rotation.x = PI*.57
			waterfall(n,Vector3(0,.32,.08),.30,animate)
			return
	Art.oval(n,spout+Vector3.UP*.07,Vector3(.046,.16,.046),SPLASH)
	var drop := Art.oval(n,spout+Vector3.UP*.18,Vector3(.043,.061,.043),SPLASH)
	if animate:
		var splash := n.create_tween().set_loops()
		splash.tween_property(drop,"position:y",spout.y+.25,.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		splash.tween_property(drop,"position:y",spout.y+.13,.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

static func basin(n: Node3D, at: Vector3, width: float, stone: String) -> void:
	disc(n,at,Vector3(width,.19,width),stone)
	disc(n,at+Vector3.UP*.096,Vector3(width*.86,.02,width*.86),WATER)
	Art.oval(n,at+Vector3(.10,.11,.06),Vector3(width*.27,.008,.035),SPLASH)

static func waterfall(n: Node3D, at: Vector3, height: float, animate: bool) -> void:
	Art.oval(n,at,Vector3(.026,height,.026),WATER)
	var drop := Art.oval(n,at+Vector3.UP*.04,Vector3(.034,.065,.034),SPLASH)
	if animate:
		var flow := n.create_tween().set_loops()
		flow.tween_property(drop,"position:y",at.y+height*.34,0)
		flow.tween_property(drop,"position:y",at.y-height*.34,.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

static func draw_hedge(n: Node3D, step: float, connections: Array) -> void:
	if not connections.has(true):
		Art.box(n,Vector3(0,.105,0),Vector3(.77,.24,.33),"668b5d")
		for x in [-.25,0,.25]:
			Art.oval(n,Vector3(x,.23,0),Vector3(.28,.33,.40),"7da66c")
		return
	var half_width := .165
	var reach := step/2-half_width
	Art.box(n,Vector3(0,.105,0),Vector3(half_width*2,.24,half_width*2),"668b5d")
	Art.oval(n,Vector3(0,.23,0),Vector3(.40,.33,.40),"7da66c")
	for side in connections.size():
		if connections[side]:
			var angle := -side*PI/2
			var direction := Vector3.FORWARD.rotated(Vector3.UP,angle)
			var base := Vector3.UP*.105+direction*(half_width+reach/2)
			Art.box(n,base,Vector3(half_width*2,.24,reach),"668b5d").rotation.y = angle
			Art.oval(n,Vector3.UP*.23+direction*(step*.325),Vector3(.40,.33,step*.65),"7da66c").rotation.y = angle

static func draw_decoration(n: Node3D, item: String) -> void:
	match item:
		Facilities.FERN:
			draw_fern(n)
		"Birdhouse":
			Art.box(n,Vector3(0,.32,0),Vector3(.09,.70,.09),"b18b69")
			Art.box(n,Vector3(0,.69,0),Vector3(.34,.34,.31),"e4b16c")
			for side in [-1,1]:
				var roof := Art.box(n,Vector3(side*.112,.875,0),Vector3(.29,.064,.39),"b86561")
				roof.rotation.z = -side*.49
			Art.oval(n,Vector3(0,.74,.158),Vector3(.111,.118,.022),"644f45")
			Art.box(n,Vector3(0,.63,.19),Vector3(.038,.035,.12),"b18b69")
		"Garden lantern":
			disc(n,Vector3(0,.045,0),Vector3(.30,.18,.30),"62736b")
			disc(n,Vector3(0,.30,0),Vector3(.068,.57,.068),"62736b")
			var glass := Art.box(n,Vector3(0,.66,0),Vector3(.22,.28,.22),"f8d48c")
			glass.material_override = lantern_glass
			for x in [-.11,.11]:
				for z in [-.11,.11]:
					Art.box(n,Vector3(x,.66,z),Vector3(.031,.31,.031),"596962")
			for y in [.51,.82]:
				disc(n,Vector3(0,y,0),Vector3(.34,.071,.34),"596962")
			Art.oval(n,Vector3(0,.87,0),Vector3(.16,.10,.16),"6f8278")
		"Capybara statue":
			disc(n,Vector3(0,.065,0),Vector3(.66,.18,.61),"a9a49b")
			for x in [-.13,.13]:
				Art.oval(n,Vector3(x,.20,.10),Vector3(.16,.13,.21),"d4bf9e")
				Art.oval(n,Vector3(x,.61,.03),Vector3(.10,.13,.078),"ccad88")
			Art.oval(n,Vector3(0,.31,-.07),Vector3(.43,.34,.47),"c6af91")
			Art.oval(n,Vector3(0,.48,.095),Vector3(.35,.32,.37),"dcc7a6")
			Art.oval(n,Vector3(0,.427,.246),Vector3(.29,.19,.185),"c6ab8d")
			for x in [-.112,.112]:
				Art.oval(n,Vector3(x,.508,.233),Vector3(.038,.04,.032),"957e6a")
			Art.oval(n,Vector3(0,.453,.334),Vector3(.083,.043,.024),"957e6a")

static func draw_fern(n: Node3D) -> void:
	disc(n,Vector3(0,.12,0),Vector3(.34,.25,.34),"ad6f59")
	disc(n,Vector3(0,.24,0),Vector3(.39,.065,.39),"d48f6d")
	disc(n,Vector3(0,.276,0),Vector3(.32,.012,.32),"645041")
	for i in 6:
		var angle := i*TAU/6
		var outward := Vector3.RIGHT.rotated(Vector3.UP,angle)
		var across := outward.cross(Vector3.UP)
		var peak := .22+(i%2)*.065
		var previous := Vector3.UP*.27
		for segment in range(1,6):
			var t := segment/5.0
			var point := outward*(.35*t)+Vector3.UP*(.27+peak*sin(t*2.2))
			var stem := Art.oval(n,previous.lerp(point,.5),Vector3(.022,.018,previous.distance_to(point)+.02),"5c874b")
			stem.rotation = Basis.looking_at(point-previous).get_euler()
			previous = point
			var width := .18-.11*t
			for side in [-1,1]:
				var tip: Vector3 = (across*side+outward*.56).normalized()
				var leaf := Art.oval(n,point+tip*width*.40,Vector3(width,.022,.047),["477d51","6fa660","83b76a"][(i+segment)%3])
				leaf.rotation.y = -atan2(tip.z,tip.x)
