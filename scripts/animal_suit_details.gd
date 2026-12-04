extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Fit = preload("res://scripts/stl_wardrobe_fit.gd")
const Motion = preload("res://scripts/onesie_motion.gd")

static func build(host: Node3D, garment: Node3D, hood: Node3D, shell: Node3D, label: String, palette: Array, tail_at: Vector3) -> void:
	var fleece: String = palette[0]
	var lining: String = palette[1]
	var detail: String = palette[2]
	var motion := Motion.new()
	motion.name = "OnesieMotion"
	motion.wearer = host
	garment.add_child(motion)
	match label:
		"Highland cow onesie":
			# Broad low ears, swept horns and a tousled fringe read at town scale.
			Art.oval(hood,Vector3(0,1.72,-.06),Vector3(.67,.40,.51),fleece)
			for side: float in [-1,1]:
				var ear := motion.hinge(hood,"HighlandEar",Vector3(side*.30,1.68,-.13),Vector3(.38,.25,.62))
				Art.oval(ear,Vector3(side*.15,-.035,0),Vector3(.47,.24,.19),fleece).rotation.z = side*.16
				Art.oval(ear,Vector3(side*.17,-.03,.073),Vector3(.30,.135,.055),"d89a7d").rotation.z = side*.16
				for i in 3:
					Art.oval(ear,Vector3(side*(.22+i*.047),-.08,.014),Vector3(.13,.13,.14),"cb8b51")
				var horn_points := PackedVector3Array()
				for i in 13:
					horn_points.append(Vector3(side*.25,1.80,-.17).bezier_interpolate(
						Vector3(side*.43,1.79,-.16),Vector3(side*.60,1.85,-.14),Vector3(side*.57,2.075,-.12),i/12.0))
				var horn := _tapered_curve(hood,horn_points,.075,.022,"f1dfb8")
				horn.name = "HighlandHornL" if side < 0 else "HighlandHornR"
				Art.oval(hood,horn_points[-1],Vector3.ONE*.047,"f1dfb8")
				Art.oval(hood,Vector3(side*.25,1.79,-.17),Vector3(.19,.15,.17),"a6663e")
				# Small glossy eyes peep out beneath the asymmetrical bangs.
				Art.oval(hood,Vector3(side*.185,1.77,.172),Vector3(.12,.145,.07),detail)
				Art.oval(hood,Vector3(side*.185,1.77,.199),Vector3(.082,.108,.047),"30272b")
				Art.oval(hood,Vector3(side*.185-.018,1.795,.221),Vector3.ONE*.025,"fff5db")
				Art.oval(hood,Vector3(side*.255,1.64,.13),Vector3(.24,.23,.23),"cd8c54")
				Art.oval(hood,Vector3(side*.245,1.65,.234),Vector3(.10,.055,.026),"d99b83")
			var muzzle := motion.hinge(hood,"HighlandMuzzle",Vector3(0,1.635,.245),Vector3(.10,.10,.12))
			Art.oval(muzzle,Vector3.ZERO,Vector3(.43,.225,.255),lining)
			for side: float in [-1,1]:
				Art.oval(muzzle,Vector3(side*.095,.023,.119),Vector3(.052,.073,.018),"9b6c50").rotation.z = -side*.32
			for i in 5:
				var x := (i-2)*.023
				Art.oval(muzzle,Vector3(x,-.043+.70*x*x,.125),Vector3(.034,.011,.012),"ad7e59")
			# Uneven crown tufts soften the fringe's roots into a tousled silhouette.
			for i in 5:
				var crown := motion.hinge(hood,"HighlandCrownTuft",Vector3((i-2)*.09,1.88+(.025 if i%2 else 0.0),-.035),Vector3(.26,.12,.30))
				Art.oval(crown,Vector3(.025,.025,.015),Vector3(.21,.17+.035*sin(i*1.9),.22),"c98a50").rotation.z = (i-2)*.23
			# Thick sculpted locks overlap, instead of reading as an upright comb.
			for i in 7:
				var fringe := motion.hinge(hood,"HighlandFringe",Vector3((i-3)*.073,1.91,.12),Vector3(.40,.17,.32))
				var length := .27 + .07*sin(i*1.8) + (.045 if i < 3 else 0.0)
				var hair := "ce9259" if i%3 else "bd7d45"
				Art.oval(fringe,Vector3(.01,-length*.40,.05),Vector3(.155,length,.16),hair).rotation.z = (i-3)*.075
				Art.oval(fringe,Vector3(.015,-length*.78,.085),Vector3(.105,.135,.13),hair)
			# Soft shoulder shag makes the fleece feel as fluffy as the hood.
			for side: float in [-1,1]:
				for i in 3:
					var shag := motion.hinge(garment,"HighlandShoulderShag",Vector3(side*(.33+i*.045),.82-i*.035,-.09),Vector3(.22,.12,.28))
					Art.oval(shag,Vector3(side*.035,-.06,.01),Vector3(.12,.22,.16),"c4854e").rotation.z = side*.38
			var bell_at: Vector3 = shell.transform * Fit.fabric_point(host,0,.70,.105,false)
			var bell := motion.hinge(garment,"HighlandCowbell",bell_at,Vector3(.48,.18,.35))
			Art.oval(bell,Vector3(0,-.035,.005),Vector3(.13,.15,.09),"e6b552")
			Art.oval(bell,Vector3(0,-.09,.008),Vector3(.14,.025,.095),"a57638")
			Art.oval(bell,Vector3(0,-.109,.018),Vector3.ONE*.035,"f4d18b")
			Art.oval(garment,tail_at,Vector3(.115,.115,.10),fleece)
			var tail := motion.hinge(garment,"HighlandTail",tail_at,Vector3(.35,.55,.58))
			var tail_points := PackedVector3Array([Vector3.ZERO,Vector3(.02,-.10,-.06),Vector3(.05,-.22,-.11),Vector3(.09,-.32,-.10)])
			_tapered_curve(tail,tail_points,.035,.025,fleece)
			Art.oval(tail,tail_points[-1],Vector3(.16,.19,.16),detail)
			for i in 3:
				Art.oval(tail,tail_points[-1]+Vector3((i-1)*.035,-.06,0),Vector3(.07,.14,.08),detail).rotation.z = (i-1)*.22
			if host.shoes == 0:
				for side: float in [-1,1]:
					var hoof := Node3D.new()
					hoof.name = "HighlandHoof"
					host.legs[0 if side < 0 else 1].get_child(0).add_child(hoof)
					hoof.position.x = side*.186
					garment.tree_exiting.connect(hoof.queue_free,CONNECT_ONE_SHOT)
					Art.oval(hoof,Vector3(0,.095,.035),Vector3(.29,.15,.28),fleece)
					for toe: float in [-1,1]:
						Art.oval(hoof,Vector3(toe*.073,.055,.12),Vector3(.139,.115,.27),detail)
		"Axolotl onesie":
			for side: float in [-1,1]:
				for i in 3:
					var gill := motion.hinge(hood,"FeatheryGill",Vector3(side*.32,1.38+i*.14,-.10),Vector3(.30,.25,.42))
					Art.oval(gill,Vector3(side*.16,.035,0),Vector3(.38,.10,.10),detail).rotation.z = side*(i-1)*.42
					for tip in 3:
						Art.oval(gill,Vector3(side*(.13+tip*.065),.09,0),Vector3(.055,.13,.055),detail)
			var tail := _tail(motion,garment,tail_at,fleece,.43,.12)
			Art.oval(tail,Vector3(0,.25,-.09),Vector3(.08,.48,.28),detail)
		"Tardigrade onesie":
			for side: float in [-1,1]:
				for i in 3:
					var leg := motion.hinge(garment,"WaterBearLeg",Vector3(side*.40,.36+i*.17,-.18),Vector3(.42,.18,.30))
					Art.oval(leg,Vector3(side*.13,-.06,0),Vector3(.28,.15,.17),fleece)
					for claw in 3:
						Art.oval(leg,Vector3(side*.24,-.09,(claw-1)*.045),Vector3(.07,.07,.035),lining)
			for i in 3:
				Art.oval(hood,Vector3(0,1.60,-.17-i*.12),Vector3(.48,.15,.13),detail)
		"Red panda onesie":
			_ears(motion,hood,fleece,lining,Vector3(.26,.27,.16))
			var tail := _tail(motion,garment,tail_at,detail,.66,.23)
			for i in 4:
				Art.oval(tail,Vector3(0,.12+i*.15,-.036-i*.045),Vector3(.25,.095,.25),fleece)
		"Otter onesie":
			_ears(motion,hood,fleece,detail,Vector3(.20,.22,.14))
			_tail(motion,garment,tail_at,fleece,.48,.18)
			Art.oval(hood,Vector3(0,1.66,.12),Vector3(.22,.09,.12),lining)
		"Frog onesie":
			for side: float in [-1,1]:
				Art.oval(hood,Vector3(side*.24,1.62,-.03),Vector3(.30,.20,.23),fleece)
				var eye := motion.hinge(hood,"GooglyEye",Vector3(side*.24,1.65,-.03),Vector3(.30,.20,.38))
				Art.oval(eye,Vector3(0,.09,0),Vector3(.32,.34,.25),fleece)
				Art.oval(eye,Vector3(0,.11,.105),Vector3(.245,.255,.10),"fffbea")
				# The pupils lag independently inside the stuffed eye sockets.
				var pupil := motion.hinge(eye,"WobblyPupil",Vector3(0,.11,.16),Vector3(.65,.50,.60))
				Art.oval(pupil,Vector3(0,-.015,0),Vector3(.105,.135,.055),"253b31")
				Art.oval(pupil,Vector3(-.021,.015,.026),Vector3.ONE*.027,"ffffff")
				var foot := motion.hinge(garment,"WebbedFrogFoot",Vector3(side*.23,.19,.14),Vector3(.20,.15,.30))
				for toe in 3:
					Art.oval(foot,Vector3((toe-1)*.065,-.035,.08),Vector3(.085,.06,.19),detail)
		"Alpaca onesie":
			_ears(motion,hood,fleece,detail,Vector3(.16,.48,.14))
			for i in 5:
				Art.oval(hood,Vector3((i-2)*.095,1.70,.01),Vector3(.17,.18,.18),lining)
			var tail := motion.hinge(garment,"PomPomTail",tail_at)
			Art.oval(tail,Vector3(0,.08,-.06),Vector3(.25,.25,.25),lining)
		"Fennec fox onesie":
			for side: float in [-1,1]:
				# The broad sewn base overlaps the hood; only the upper ear flops.
				var base := Vector3(side*.28,1.55,-.12)
				Art.oval(hood,base,Vector3(.29,.20,.23),fleece)
				var ear := motion.hinge(hood,"FennecEar",base,Vector3(.30,.15,.32))
				var shape := CylinderMesh.new()
				shape.top_radius = .009
				shape.bottom_radius = .155
				shape.height = .60
				shape.radial_segments = 24
				Art.piece(ear,shape,Vector3(0,.24,0),Vector3(1,1,.65),fleece)
				# A flush triangular lining follows the front surface of the cone.
				var surface := SurfaceTool.new()
				surface.begin(Mesh.PRIMITIVE_TRIANGLES)
				for point: Vector3 in [Vector3(-.10,.025,.083),Vector3(0,.48,.018),Vector3(.10,.025,.083)]:
					surface.add_vertex(point)
				surface.generate_normals()
				var lining_mesh := Art.piece(ear,surface.commit(),Vector3.ZERO,Vector3.ONE,detail)
				var material := Art.material(detail).duplicate() as StandardMaterial3D
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				lining_mesh.material_override = material
			var tail := _tail(motion,garment,tail_at,fleece,.42,.19)
			Art.oval(tail,Vector3(0,.40,-.12),Vector3(.17,.16,.17),lining)
		"Possum onesie":
			_ears(motion,hood,fleece,detail,Vector3(.30,.32,.14))
			var tail := motion.hinge(garment,"CurledPossumTail",tail_at,Vector3(.30,.52,.32))
			for i in 16:
				var a := i/15.0*PI*1.7
				Art.oval(tail,Vector3(.16*(1-cos(a)),.06+i*.022,-.12*sin(a)),Vector3.ONE*.09,detail)
		"Seal onesie":
			var muzzle := motion.hinge(hood,"SealMuzzle",Vector3(0,1.64,.12),Vector3(.10,.10,.12))
			for side: float in [-1,1]:
				Art.oval(muzzle,Vector3(side*.09,0,.02),Vector3(.22,.14,.16),lining)
				for i in 3:
					var whisker := motion.hinge(muzzle,"SealWhisker",Vector3(side*.12,-.015,.10),Vector3(.22,.22,.34))
					var tip := Vector3(side*.28,(i-1)*.065,.035)
					_rod(whisker,Vector3.ZERO,tip,.012,"46576b")
			Art.oval(muzzle,Vector3(0,.045,.12),Vector3(.24,.17,.16),"344253")
			_flippers(motion,garment,fleece)
			var tail := motion.hinge(garment,"SplitSealTail",tail_at)
			for side: float in [-1,1]:
				Art.oval(tail,Vector3(side*.12,.06,-.10),Vector3(.27,.10,.32),detail).rotation.y = side*.45
		"Dumbo octopus onesie":
			_ears(motion,hood,fleece,lining,Vector3(.40,.22,.10),true)
			for i in 8:
				var a := TAU*i/8.0
				var tentacle := motion.hinge(garment,"PlushTentacle",Vector3(sin(a)*.37,.31,cos(a)*.31),Vector3(.38,.25,.35))
				Art.oval(tentacle,Vector3(sin(a)*.10,-.11,cos(a)*.10),Vector3(.14,.30,.14),fleece)
				for dot in 3:
					Art.oval(tentacle,Vector3(sin(a)*.10,-.04-dot*.07,cos(a)*.10+.065),Vector3(.055,.045,.02),lining)
		"Ulysses butterfly onesie":
			for side: float in [-1,1]:
				var wing := motion.hinge(garment,"UlyssesWing",Vector3(side*.16,.84,-.36),Vector3(.08,.55,.12))
				for upper: bool in [true,false]:
					var at := Vector3(side*(.35 if upper else .27),.17 if upper else -.23,0)
					var size := Vector3(.83,.64,.085) if upper else Vector3(.59,.48,.085)
					Art.oval(wing,at,size,fleece).rotation.z = side*(-.42 if upper else .35)
					for face: float in [-1,1]:
						Art.oval(wing,at+Vector3(0,0,face*.033),size*Vector3(.78,.77,.70),detail).rotation.z = side*(-.42 if upper else .35)
				var antenna := motion.hinge(hood,"ClubbedAntenna",Vector3(side*.16,1.71,-.05))
				Art.oval(antenna,Vector3(side*.035,.14,0),Vector3(.035,.30,.035),fleece)
				Art.oval(antenna,Vector3(side*.07,.28,0),Vector3(.07,.09,.07),detail)
		"Pangolin onesie":
			_ears(motion,hood,fleece,lining,Vector3(.14,.16,.10))
			for row in 4:
				var height := .38+row*.095
				var origin: Vector3 = shell.transform * Fit.fabric_point(host,PI,height,.08,false)
				var scales := motion.hinge(garment,"SoftScaleRow",origin,Vector3(.14,.08,.08))
				for col in 5:
					var at: Vector3 = shell.transform * Fit.fabric_point(host,PI+(col-2)*.28,height,.08,false)
					Art.oval(scales,at-origin,Vector3(.19,.19,.10),detail if row%2 else fleece)
			var tail := _tail(motion,garment,tail_at,fleece,.57,.15)
			for i in 5:
				Art.oval(tail,Vector3(0,.10+i*.10,-.055-i*.03),Vector3(.19-i*.018,.15,.12),detail)
		"Call duck onesie":
			# A round, short-necked call-duck head forms the hood's crown.
			Art.oval(hood,Vector3(0,1.71,-.055),Vector3(.69,.48,.53),lining)
			for side: float in [-1,1]:
				Art.oval(hood,Vector3(side*.265,1.64,.07),Vector3(.25,.25,.27),lining)
				Art.oval(hood,Vector3(side*.285,1.65,.188),Vector3(.11,.055,.035),"f4c8ad")
				var eye := motion.hinge(hood,"DuckEye",Vector3(side*.22,1.79,.155),Vector3(.09,.08,.12))
				Art.oval(eye,Vector3.ZERO,Vector3(.175,.20,.105),"fffdf5")
				Art.oval(eye,Vector3(-side*.014,-.01,.047),Vector3(.105,.135,.065),"263037")
				Art.oval(eye,Vector3(-side*.025,.024,.075),Vector3.ONE*.034,"ffffff")
			var bill := motion.hinge(hood,"DuckBill",Vector3(0,1.645,.25),Vector3(.16,.10,.14))
			Art.oval(bill,Vector3(0,-.018,.085),Vector3(.44,.025,.32),"ad6936")
			Art.oval(bill,Vector3(0,.025,.055),Vector3(.48,.13,.38),detail)
			Art.oval(bill,Vector3(0,-.048,.065),Vector3(.41,.065,.32),"df8e35")
			for side: float in [-1,1]:
				Art.oval(bill,Vector3(side*.086,.083,.11),Vector3(.033,.012,.045),"a86635")
			var tuft := motion.hinge(hood,"DuckCrownTuft",Vector3(0,1.91,-.09),Vector3(.38,.22,.40))
			for i in 3:
				Art.oval(tuft,Vector3((i-1)*.06,.045,-.02),Vector3(.10,.22-i*.025,.13),lining).rotation.x = -.55
			for side: float in [-1,1]:
				var wing := motion.hinge(garment,"DuckWing",Vector3(side*.41,.74,-.10),Vector3(.35,.35,.67))
				Art.oval(wing,Vector3(side*.115,-.12,-.015),Vector3(.31,.43,.22),fleece).rotation.z = side*.24
				for feather in 3:
					Art.oval(wing,Vector3(side*(.17+feather*.018),-.12-feather*.065,.06),Vector3(.20,.24,.11),lining).rotation.z = side*(.25+feather*.12)
			var tail := motion.hinge(garment,"DuckTailFeathers",tail_at,Vector3(.42,.65,.48))
			for i in 5:
				var feather := Art.oval(tail,Vector3((i-2)*.067,.13,-.115),Vector3(.15,.36-abs(i-2)*.035,.21),lining)
				feather.rotation.z = -(i-2)*.23
				feather.rotation.x = -.50
			# Costume slippers follow the actual hip joints, so they paddle as it walks.
			if host.shoes == 0:
				for side: float in [-1,1]:
					var slipper := Node3D.new()
					slipper.name = "DuckSlipper"
					host.legs[0 if side < 0 else 1].get_child(0).add_child(slipper)
					slipper.position.x = side*.186
					garment.tree_exiting.connect(slipper.queue_free,CONNECT_ONE_SHOT)
					Art.oval(slipper,Vector3(0,.095,.035),Vector3(.29,.16,.29),detail)
					Art.oval(slipper,Vector3(0,.045,.15),Vector3(.36,.085,.35),"df8e35")
					for toe in 3:
						Art.oval(slipper,Vector3((toe-1)*.105,.055,.21),Vector3(.15,.08,.25),detail).rotation.y = (toe-1)*.22

static func _ears(motion: Node3D, hood: Node3D, fleece: String, inner: String, size: Vector3, sideways := false) -> void:
	for side: float in [-1,1]:
		var ear: Node3D = motion.hinge(hood,"SoftEar",Vector3(side*.32,1.59,-.14),Vector3(.38,.15,.36))
		var center := Vector3(side*.12,0,0) if sideways else Vector3(side*.035,size.y*.33,0)
		Art.oval(ear,center,size,fleece)
		Art.oval(ear,center+Vector3(0,0,size.z*.40),size*Vector3(.63,.70,.30),inner)

static func _tail(motion: Node3D, garment: Node3D, at: Vector3, paint: String, length: float, width: float) -> Node3D:
	var tail: Node3D = motion.hinge(garment,"WagglyTail",at,Vector3(.25,.50,.42))
	Art.oval(tail,Vector3(0,length*.48,-length*.15),Vector3(width,length,width),paint).rotation.x = -.30
	return tail

static func _flippers(motion: Node3D, garment: Node3D, paint: String) -> void:
	for side: float in [-1,1]:
		var flipper: Node3D = motion.hinge(garment,"SoftFlipper",Vector3(side*.40,.70,-.13),Vector3(.30,.20,.45))
		Art.oval(flipper,Vector3(side*.09,-.13,0),Vector3(.25,.40,.10),paint).rotation.z = side*.40

static func _rod(parent: Node3D, start: Vector3, end: Vector3, radius: float, paint: String) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius*.55
	shape.bottom_radius = radius
	shape.height = start.distance_to(end)
	shape.radial_segments = 8
	var piece := Art.piece(parent,shape,(start+end)*.5,Vector3.ONE,paint)
	piece.basis = Basis(Quaternion(Vector3.UP,(end-start).normalized()))

# Smooth swept plush pieces: useful for curved horns, drooping locks and tails.
static func _tapered_curve(parent: Node3D, points: PackedVector3Array, root_radius: float, tip_radius: float, paint: String, depth := 1.0) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 12
	for i in points.size():
		var t := float(i)/(points.size()-1)
		var tangent := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var right := tangent.cross(Vector3.FORWARD).normalized()
		var outward := right.cross(tangent).normalized()
		var radius := lerpf(root_radius,tip_radius,pow(t,1.7))
		for j in SIDES:
			var a := TAU*j/SIDES
			surface.add_vertex(points[i]+right*cos(a)*radius+outward*sin(a)*radius*depth)
	for i in points.size()-1:
		for j in SIDES:
			var a := i*SIDES+j
			var b := i*SIDES+(j+1)%SIDES
			for index: int in [a,a+SIDES,b,b,a+SIDES,b+SIDES]:
				surface.add_index(index)
	for j in range(1,SIDES-1):
		surface.add_index(0)
		surface.add_index(j)
		surface.add_index(j+1)
		var end := (points.size()-1)*SIDES
		surface.add_index(end)
		surface.add_index(end+j+1)
		surface.add_index(end+j)
	surface.generate_normals()
	return Art.piece(parent,surface.commit(),Vector3.ZERO,Vector3.ONE,paint)
