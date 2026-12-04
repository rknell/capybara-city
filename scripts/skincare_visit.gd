extends Node3D

const Art = preload("res://scripts/toy_art.gd")
const Face = preload("res://scripts/face_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Resident = preload("res://scripts/resident.gd")

enum { FACIAL, POP, MASK, PATCHES, SERUM }
const SECONDS := [4.5,4.6,5.3,4.6,5.0]
const ACTIONS := ["Having a bubbly facial","Popping pimples","Brushing on a face mask",
	"Wearing cream eye patches","Patting in serum"]
const SEAT := Vector3(-.075,.35,.02)
const COLORS := ["87c7ab","e9a89c","bca4df","8ec7d8","eeb981"]
const POP_POINTS := [Vector2(-.247,1.238),Vector2(.211,1.258),Vector2(.12,1.435)]
const ATTENDANT_STEP := .22
const PRODUCTS := ["cleanser","face cream","serum"]
const VANITY_TOP := .68

var resident: CharacterBody3D
var attendant: Resident
var attendant_side: float
var attendant_offset: Vector3
var attendant_facing: float
var step: int
var previous_expression: int
var pieces: Array[Node3D] = []
var bursts: Array[Node3D] = []
var tool: Node3D

static func product(parent: Node3D, at: Vector3, index: int) -> Node3D:
	var bottle := Node3D.new()
	parent.add_child(bottle)
	bottle.position = at
	var color: String = ["93c9b5","d9b2da","dfa266"][index]
	var height: float = [.17,.075,.125][index]
	var width: float = [.105,.144,.088][index]
	Art.disc(bottle,Vector3.UP*height*.5,Vector3(width,height*.5,width),color)
	Art.box(bottle,Vector3(0,height*.45,width*.48),Vector3(width*.59,.039,.009),"fff2da")
	Art.disc(bottle,Vector3.UP*(height+.015),Vector3(width*(1.03 if index == 1 else .65),.015,width*(1.03 if index == 1 else .65)),"f8ebd7")
	if index == 0:
		Art.box(bottle,Vector3(0,.214,.015),Vector3(.048,.021,.076),"fff4e4")
	elif index == 2:
		Art.oval(bottle,Vector3.UP*.170,Vector3(.041,.067,.041),"ac766b")
	return bottle

static func shelf_spot(index: int) -> Vector3:
	return Vector3((index-1)*.205,.705,.13)

static func vanity_spot(index: int) -> Vector3:
	return Vector3(.23,VANITY_TOP,-.12+.15*index)

static func draw_shelf(parent: Node3D) -> void:
	for x in [-.34,.34]:
		Art.box(parent,Vector3(x,.62,-.05),Vector3(.065,1.24,.48),"a28fb3")
	Art.box(parent,Vector3(0,.62,-.26),Vector3(.67,1.16,.055),"c9b5d0")
	for y in [.28,.67,1.06]:
		Art.box(parent,Vector3(0,y,-.035),Vector3(.74,.07,.50),"ead8eb")
	for index in PRODUCTS.size():
		product(parent,shelf_spot(index)-Vector3.BACK*.20,index)
		var display := product(parent,shelf_spot(index),index)
		display.name = "Product%d" % index
		product(parent,Vector3((index-1)*.205,.315,.08),(index+1)%PRODUCTS.size())
	Art.box(parent,Vector3(0,1.12,.185),Vector3(.56,.12,.06),"c9a4ca")

static func draw_vanity(parent: Node3D, style: int) -> void:
	var cabinet: String = ["c18c62","82a997","d593a3"][style]
	var front: String = ["dfae7c","a3c4ac","eab0ba"][style]
	var trim: String = ["a6784e","d8b667","c88763"][style]
	Art.box(parent,Vector3(0,.34,0),Vector3(.64,.57,.49),cabinet)
	for x in [-.255,.255]:
		for z in [-.177,.177]:
			Art.box(parent,Vector3(x,.055,z),Vector3(.075,.11,.075),trim)
	Art.box(parent,Vector3(0,VANITY_TOP-.034,0),Vector3(.72,.068,.57),"fff0dd")
	for y in [.23,.46]:
		Art.box(parent,Vector3(0,y,.251),Vector3(.55,.184,.038),front)
		Art.box(parent,Vector3(0,y+.025,.281),Vector3(.13,.020,.026),trim)
	Art.oval(parent,Vector3(-.101,.687,-.01),Vector3(.37,.057,.31),"f6f2e9")
	Art.oval(parent,Vector3(-.101,.709,-.01),Vector3(.28,.013,.22),"9fc7ce")
	Art.disc(parent,Vector3(-.10,.749,-.177),Vector3(.046,.071,.046),trim)
	Art.box(parent,Vector3(-.10,.81,-.149),Vector3(.046,.033,.11),trim)
	Art.box(parent,Vector3(0,.84,-.241),Vector3(.045,.32,.04),trim)
	if style == 0:
		Art.box(parent,Vector3(0,1.05,-.235),Vector3(.54,.44,.062),trim)
		Art.box(parent,Vector3(0,1.05,-.198),Vector3(.47,.37,.025),"c5e3e5")
	else:
		var mirror_size := Vector3(.45,.48,.065) if style == 1 else Vector3(.55,.39,.065)
		Art.oval(parent,Vector3(0,1.06,-.235),mirror_size,trim)
		Art.oval(parent,Vector3(0,1.06,-.201),mirror_size-Vector3(.056,.056,.034),"c5e3e5")
	var products := Node3D.new()
	products.name = "StoredProducts"
	parent.add_child(products)

static func draw_station(parent: Node3D, kind: String) -> void:
	var index: int = Facilities.SKINCARE_STATIONS.find(kind)
	var color: String = COLORS[index]
	Art.disc(parent,Vector3(SEAT.x,.042,-.035),Vector3(.51,.042,.51),"bf9271")
	Art.disc(parent,Vector3(SEAT.x,.188,-.035),Vector3(.18,.151,.18),"e6c198")
	Art.oval(parent,Vector3(SEAT.x,.346,.004),Vector3(.53,.16,.48),color)
	Art.oval(parent,Vector3(SEAT.x,.579,-.187),Vector3(.52,.53,.16),color).rotation.x = -.16
	Art.oval(parent,Vector3(SEAT.x,.642,-.106),Vector3(.38,.29,.062),"fff0d6")
	for x: float in [-.292,.142]:
		Art.oval(parent,Vector3(x,.475,.012),Vector3(.085,.107,.30),color)
	Art.disc(parent,Vector3(.274,.317,-.07),Vector3(.073,.29,.073),"aa7862")
	var tray := Node3D.new()
	parent.add_child(tray)
	tray.position = Vector3(.264,.635,-.07)
	Art.oval(tray,Vector3(0,-.017,0),Vector3(.24,.080,.37),"fff3da")
	match index:
		FACIAL:
			Art.oval(tray,Vector3(0,.021,-.071),Vector3(.18,.086,.19),"578e99")
			Art.oval(tray,Vector3(0,.061,-.071),Vector3(.153,.018,.157),"b5eeed")
			Art.disc(tray,Vector3(0,.061,.097),Vector3(.082,.049,.083),"e5a8b7")
			Art.box(tray,Vector3(.013,.116,.097),Vector3(.075,.024,.042),"fff4df")
		POP:
			Art.box(tray,Vector3(0,.033,.055),Vector3(.134,.053,.179),"fff9ed")
			Art.box(tray,Vector3(.035,.151,-.095),Vector3(.037,.286,.035),"c78282")
			Art.oval(tray,Vector3(-.018,.291,-.088),Vector3(.196,.224,.049),"bd8283")
			Art.oval(tray,Vector3(-.018,.291,-.057),Vector3(.15,.176,.023),"d5f5fc")
		MASK:
			Art.disc(tray,Vector3(0,.050,-.055),Vector3(.148,.038,.15),"9473ad")
			Art.disc(tray,Vector3(0,.092,-.055),Vector3(.129,.009,.13),"9bd6ad")
			brush(tray,Vector3(.045,.037,.085)).rotation.x = PI/2
		PATCHES:
			Art.box(tray,Vector3(0,.03,.069),Vector3(.155,.049,.126),"e3dbf6")
			Art.disc(tray,Vector3(0,.041,-.084),Vector3(.168,.035,.16),"76afc0")
			Art.disc(tray,Vector3(0,.083,-.084),Vector3(.157,.012,.15),"f9eee1")
		SERUM:
			Art.disc(tray,Vector3(0,.073,-.056),Vector3(.125,.061,.125),"ce8b50")
			Art.disc(tray,Vector3(0,.077,-.056),Vector3(.127,.027,.127),"fff1d7")
			Art.disc(tray,Vector3(0,.144,-.056),Vector3(.081,.019,.081),"ba7756")
			Art.oval(tray,Vector3(0,.182,-.056),Vector3(.069,.087,.069),"e29d83")
			Art.box(tray,Vector3(0,.036,.105),Vector3(.111,.072,.105),"e8b5c2")

static func brush(parent: Node3D, at: Vector3) -> Node3D:
	var wand := Node3D.new()
	parent.add_child(wand)
	wand.position = at
	Art.oval(wand,Vector3(0,.017,0),Vector3(.037,.16,.037),"f5c3a0")
	Art.oval(wand,Vector3(0,-.075,0),Vector3(.066,.081,.038),"9bd6ad")
	return wand

static func sparkle(parent: Node3D, at: Vector3, color: String) -> Node3D:
	var star := Node3D.new()
	parent.add_child(star)
	star.position = at
	Art.oval(star,Vector3.ZERO,Vector3(.017,.117,.014),color)
	Art.oval(star,Vector3.ZERO,Vector3(.090,.016,.014),color)
	star.hide()
	return star

func begin(customer: CharacterBody3D, worker: Resident, index: int, station: Node3D, staff_side: float) -> void:
	name = "SkincareTreatment"
	resident = customer
	step = index
	previous_expression = resident.expression
	resident.head_space.add_child(self)
	attendant = worker
	attendant_side = staff_side
	var spacing: float = .55*(resident.visual.scale.x+attendant.visual.scale.x)
	var stance := Vector3(staff_side*spacing,0,.57 if staff_side != 0.0 else spacing+.12)
	var stand_at := station.to_global(Vector3(SEAT.x,0,SEAT.z)+stance)
	attendant_offset = attendant.to_local(stand_at + Vector3.UP*ATTENDANT_STEP)
	attendant_facing = station.global_rotation.y + (-staff_side*.84 if staff_side != 0.0 else PI*.65)
	attendant.visual.position = attendant_offset
	attendant.visual.rotation.y = attendant_facing
	var footstool := Node3D.new()
	add_child(footstool)
	footstool.top_level = true
	footstool.global_position = stand_at
	Art.disc(footstool,Vector3.UP*.085,Vector3(.47,.085,.42),"be937e")
	Art.disc(footstool,Vector3.UP*(ATTENDANT_STEP-.029),Vector3(.55,.029,.48),"e3c1a7")
	resident.set_expression([5,8,0,5,1][step])
	match step:
		FACIAL:
			for i in 8:
				var size := .062 + .014*(i % 3)
				var bubble := Art.oval(self,Vector3.ZERO,Vector3.ONE*size,["c2ecdf","d3eff7","f1dbf3"][i % 3])
				Art.oval(bubble,Vector3(-.16,.18,.38),Vector3(.24,.24,.14),"fffaf0")
				pieces.append(bubble)
		POP:
			for point: Vector2 in POP_POINTS:
				var bump := Node3D.new()
				add_child(bump)
				bump.position = resident.head_point(point.x,point.y)
				Art.oval(bump,Vector3(0,0,.012),Vector3(.069,.066,.052),"dd9790")
				Art.oval(bump,Vector3(0,.014,.039),Vector3(.023,.021,.013),"f7c8b2")
				pieces.append(bump)
				bursts.append(sparkle(self,bump.position + Vector3.BACK*.081,"ffeaba"))
		MASK:
			tool = brush(self,Vector3.ZERO)
		PATCHES:
			for side: float in [-1.0,1.0]:
				var patch := Node3D.new()
				add_child(patch)
				var center: Vector3 = resident.head_point(side*.30,1.23)
				Face._stroke(resident,patch,side,Vector2(.208,1.254),Vector2(.25,1.186),
					Vector2(.337,1.188),Vector2(.397,1.265),.044,"fff0d1",center - Vector3.BACK*.008)
				pieces.append(patch)
		SERUM:
			tool = Node3D.new()
			add_child(tool)
			Art.oval(tool,Vector3(0,.059,0),Vector3(.098,.106,.09),"dc9785")
			Art.disc(tool,Vector3(0,0,0),Vector3(.108,.018,.098),"bb7854")
			Art.oval(tool,Vector3(0,-.094,0),Vector3(.040,.182,.040),"fff1b2")
			for side: float in [-1.0,0.0,1.0]:
				pieces.append(Art.oval(self,Vector3.ZERO,Vector3(.049,.083,.049),"ffd992"))
				bursts.append(sparkle(self,Vector3(side*.346,1.32+.13*(1.0-absf(side)),.34),"fff3bf"))
	for piece: Node3D in pieces:
		piece.visible = step == POP
	if tool != null:
		tool.hide()

func pose(routine: RefCounted, elapsed: float, delta: float) -> void:
	for arm: Node3D in attendant.arms:
		arm.basis = Basis.IDENTITY
	attendant.animate_walk(false,delta)
	attendant.visual.position = attendant_offset
	attendant.visual.rotation.y = attendant_facing
	attendant.head_joint.rotation.x += .13
	match step:
		FACIAL:
			var massage := smoothstep(.35,.85,elapsed)*(1.0-smoothstep(2.75,3.30,elapsed))
			for i in 2:
				var side := float(i*2-1)
				var angle := elapsed*7.0 + i*PI
				reach(routine,i,resident.head_point(side*(.27+.055*cos(angle)),1.23+.058*sin(angle))+Vector3.BACK*.038,massage)
			resident.head_joint.rotation.x -= .095*massage
			for i in pieces.size():
				var rise := clampf((elapsed-.36-i*.29)/1.23,0.0,1.0)
				var bubble := pieces[i]
				bubble.visible = rise > 0.0 and rise < 1.0
				bubble.position = Vector3((i % 2*2-1)*(.22+.18*rise)+.055*sin(rise*TAU),1.18+.55*rise,.40)
		POP:
			var surprised := false
			for i in pieces.size():
				var time := elapsed-i*1.03
				var squeeze := smoothstep(.28,.84,time)*(1.0-smoothstep(.92,1.23,time))
				var bump := pieces[i]
				bump.scale = Vector3(1.0+.21*squeeze,1.0-.50*squeeze,1.0-.46*squeeze)
				bump.visible = time < .92
				if squeeze > 0.0:
					reach(routine,0 if i == 0 else 1,bump.position + Vector3.BACK*.065,squeeze)
				var flick := smoothstep(.91,1.02,time)*(1.0-smoothstep(1.12,1.45,time))
				show_spark(bursts[i],flick,time)
				surprised = surprised or (time >= .91 and time < 1.19)
			var expression := 2 if surprised else (1 if elapsed > 3.22 else 8)
			if resident.expression != expression:
				resident.set_expression(expression)
		MASK:
			var brush_on := smoothstep(.36,2.30,elapsed)
			var rinse := smoothstep(3.92,4.87,elapsed)
			resident.set_face_mask(brush_on*(1.0-rinse))
			tool.visible = elapsed > .25 and elapsed < 2.65
			tool.rotation.z = -.55+.48*cos(elapsed*6.2)
			var stroke: Vector3 = resident.head_point(lerpf(-.29,.30,brush_on),1.29+.18*absf(sin(elapsed*6.2)))
			tool.position = stroke+Vector3.BACK*.020-tool.basis*Vector3(0,-.075,0)
			reach(routine,1,tool.position+tool.basis*Vector3.UP*.065,
				smoothstep(.23,.49,elapsed)*(1.0-smoothstep(2.30,2.72,elapsed)))
		PATCHES:
			for i in pieces.size():
				var side := float(i*2-1)
				var time := elapsed-i*.34
				var settle := smoothstep(.35,.97,time)
				var peel := smoothstep(3.06,3.77,time)
				var center: Vector3 = resident.head_point(side*.30,1.23)
				var patch := pieces[i]
				patch.position = center + Vector3(side*(.125*(1.0-settle)+.13*peel),-.20*(1.0-settle)+.16*peel,.20*(1.0-settle+peel))
				patch.rotation.z = side*(.65*(1.0-settle)-.57*peel)
				patch.visible = settle > 0.0 and peel < 1.0
				var press := smoothstep(.30,.82,time)*(1.0-smoothstep(1.03,1.50,time))
				var lift := smoothstep(2.92,3.29,time)*(1.0-smoothstep(3.48,3.80,time))
				reach(routine,i,patch.position+Vector3.BACK*.07,maxf(press,lift))
			resident.head_joint.rotation.x -= .14*smoothstep(1.03,1.72,elapsed)*(1.0-smoothstep(3.0,3.57,elapsed))
		SERUM:
			var side := lerpf(-1.0,1.0,smoothstep(.74,2.37,elapsed))
			tool.visible = elapsed > .23 and elapsed < 2.73
			tool.position = resident.head_point(side*.28,1.39)+Vector3(0,.30,.030)
			tool.rotation.z = .18*sin(elapsed*5.2)
			reach(routine,1,tool.position+Vector3.UP*.061,
				smoothstep(.20,.40,elapsed)*(1.0-smoothstep(2.43,2.75,elapsed)))
			for i in pieces.size():
				var start := .66 + i*.65
				var fall := clampf((elapsed-start)/.60,0.0,1.0)
				var landing: Vector3 = resident.head_point((i-1)*.27,1.39)+Vector3.BACK*.018
				pieces[i].position = (tool.position-Vector3.UP*.18).lerp(landing,fall*fall)
				pieces[i].visible = fall > 0 and fall < 1.0
				var shine := smoothstep(2.98,3.28,elapsed-i*.19)*(1.0-smoothstep(3.44,4.24,elapsed-i*.19))
				show_spark(bursts[i],shine,elapsed+i*.58)
			for i in 2:
				var pat := smoothstep(2.73,2.99,elapsed)*(1.0-smoothstep(3.94,4.40,elapsed))
				pat *= .67+.33*cos(elapsed*13.0+i*PI)
				reach(routine,i,Vector3((i*2-1)*.27,1.23,.39),pat)

func reach(routine: RefCounted, paw: int, at: Vector3, amount: float) -> void:
	if amount > 0.0:
		var arm: Node3D = attendant.arms[paw if attendant_side < 0.0 else 1-paw]
		routine.pose_reaching_paw(arm,to_global(at),amount,3.15)

func show_spark(star: Node3D, amount: float, time: float) -> void:
	star.visible = amount > .01
	star.scale = Vector3.ONE*maxf(.01,amount)
	star.rotation.z = time*2.7

func stop() -> void:
	if step == MASK:
		resident.set_face_mask(0.0)
	attendant.visual.position = Vector3.ZERO
	attendant.head_joint.rotation = Vector3.ZERO
	for arm: Node3D in attendant.arms:
		arm.basis = Basis.IDENTITY
	resident.head_joint.rotation.x = 0.0
	resident.set_expression(previous_expression)
	get_parent().remove_child(self)
	queue_free()
