extends RefCounted

const Landscape = preload("res://scripts/landscape_art.gd")
const Art = preload("res://scripts/toy_art.gd")
const HEIGHTS := {"Slide":1.74,"Swings":1.83,"Flying fox":2.20,"Seesaw":.60,
	"Stepping stones":.16,"Capybara spring rider":.75,"Balance beam":.29,"Merry-go-round":.60,"Sandpit":.85}
const HIGH_CHUTE := Vector3(0,1.02,-.20)
const LOW_CHUTE := Vector3(0,.16,.99)
const CABLE_START := Vector3(0,2.05,-.26)
const CABLE_END := Vector3(0,1.28,1.87)
const SWING_PIVOT := Vector3(0,1.70,0)
const SWING_ROPE_X := .30
const SWING_SEAT := Vector3(0,-1.14,0)
const SEESAW_PIVOT := Vector3(.4,.35,0)

const STONE_POINTS := [Vector3(0,.02,-.27),Vector3(-.08,.12,.04),Vector3(.08,.16,.40),Vector3(-.07,.12,.77)]
const BEAM_HEIGHT := .29
const SPRING_PIVOT := Vector3(0,.21,0)
const ROUNDABOUT_CENTER := Vector3(.4,.20,.4)
const TRUCK_CENTER := Vector3(.4,.06,.4)
const TRUCK_RADIUS := .29
const TRUCK_WHEEL_RADIUS := .106
const TRUCK_SEAT := Vector3(0,.36,-.06)

static func footprint(item: String) -> Vector2i:
	match item:
		"Flying fox":
			return Vector2i(1,3)
		"Swings","Seesaw":
			return Vector2i(2,1)
		"Capybara spring rider":
			return Vector2i.ONE
		"Merry-go-round","Sandpit":
			return Vector2i(2,2)
	return Vector2i(1,2)

static func bar(parent: Node3D, start: Vector3, end: Vector3, width: float, depth: float, color: String) -> MeshInstance3D:
	var part := Art.box(parent,(start+end)*.5,Vector3(width,start.distance_to(end),depth),color)
	part.quaternion = Quaternion(Vector3.UP,(end-start).normalized())
	return part

static func draw(parent: Node3D, item: String) -> void:
	match item:
		"Slide":
			for x in [-.26,.26]:
				Art.box(parent,Vector3(x,(HIGH_CHUTE.y+.45)*.5,-.27),Vector3(.06,HIGH_CHUTE.y+.45,.07),"bc8067")
			for y in range(1,5):
				Art.box(parent,Vector3(0,y*.23,-.30),Vector3(.50,.043,.11),"e8bd80")
			Art.box(parent,HIGH_CHUTE+Vector3(0,-.036,-.07),Vector3(.55,.07,.22),"e8bd80")
			bar(parent,LOW_CHUTE,HIGH_CHUTE,.53,.06,"ecab52")
			for x in [-.26,.26]:
				var rim := Vector3(x,.075,0)
				bar(parent,LOW_CHUTE+rim,HIGH_CHUTE+rim,.047,.14,"e58350")
			Art.box(parent,LOW_CHUTE+Vector3(0,-.025,.085),Vector3(.54,.06,.20),"ecab52")
		"Stepping stones":
			for index in range(1,STONE_POINTS.size()):
				var point: Vector3 = STONE_POINTS[index]
				var color: String = ["81b8a2","edb866","b191bc"][index-1]
				Art.disc(parent,point-Vector3.UP*point.y*.5,Vector3(.43,point.y,.30),color)
				for x in [-.04,.04]:
					Art.oval(parent,point+Vector3(x,0,.02),Vector3(.055,.016,.062),"f7e7bd")
		"Balance beam":
			for z in [.02,.77]:
				Art.box(parent,Vector3(0,.11,z),Vector3(.46,.22,.18),"9e755f")
			Art.disc(parent,Vector3(0,BEAM_HEIGHT-.13,.4),Vector3(.26,1.38,.26),"bb8b66").rotation.x = PI/2
			for z in [-.29,1.09]:
				Art.disc(parent,Vector3(0,.16,z),Vector3(.19,.012,.19),"e1b883").rotation.x = PI/2
		"Capybara spring rider":
			Art.disc(parent,Vector3(0,.035,0),Vector3(.42,.07,.43),"83b2aa")
			var spring := Node3D.new()
			spring.name = "SpringRider"
			spring.position = SPRING_PIVOT
			parent.add_child(spring)
			for segment in 16:
				var angle := segment*TAU/8.0
				var next := (segment+1)*TAU/8.0
				var start := Vector3(.10*cos(angle),-.15+segment*.018,.10*sin(angle))
				var end := Vector3(.10*cos(next),-.15+(segment+1)*.018,.10*sin(next))
				bar(spring,start,end,.047,.047,"557e87")
			Art.piece(spring,Landscape.foliage,Vector3(0,.16,-.075),Vector3(.56,.37,.66),"bf8760")
			Art.piece(spring,Landscape.foliage,Vector3(0,.32,.22),Vector3(.42,.36,.36),"d49d70")
			Art.piece(spring,Landscape.foliage,Vector3(0,.26,.33),Vector3(.36,.20,.25),"e7b983")
			Art.oval(spring,Vector3(0,.30,.446),Vector3(.11,.05,.035),"715245")
			for side in [-1,1]:
				Art.oval(spring,Vector3(side*.14,.47,.15),Vector3(.11,.11,.084),"ae724e")
				Art.oval(spring,Vector3(side*.185,.36,.314),Vector3(.032,.034,.033),"503c36")
			Art.piece(spring,Landscape.foliage,Vector3(0,.329,-.12),Vector3(.49,.093,.38),"a95752")
			Art.piece(spring,Landscape.foliage,Vector3(0,.362,-.12),Vector3(.45,.075,.36),"e78b75")
			Art.box(spring,Vector3(0,.48,.26),Vector3(.50,.047,.047),"649f9d")
			for side in [-1,1]:
				Art.oval(spring,Vector3(side*.246,.48,.26),Vector3(.092,.072,.070),"8ebfac")
		"Merry-go-round":
			Art.disc(parent,Vector3(.4,.09,.4),Vector3(.46,.18,.46),"8a6e82")
			var platform := Node3D.new()
			platform.name = "Roundabout"
			platform.position = ROUNDABOUT_CENTER
			parent.add_child(platform)
			Art.disc(platform,Vector3.ZERO,Vector3(1.46,.13,1.46),"67acac")
			Art.disc(platform,Vector3(0,.067,0),Vector3(1.35,.024,1.35),"92cabb")
			Art.disc(platform,Vector3(0,.19,0),Vector3(.10,.29,.10),"dfab68")
			Art.oval(platform,Vector3(0,.355,0),Vector3(.18,.14,.18),"f0cb7c")
			for side in [-1,1]:
				Art.oval(platform,Vector3(side*.42,.135,0),Vector3(.43,.14,.43),"e48875")
				Art.box(platform,Vector3(side*.42,.36,side*.21),Vector3(.044,.51,.044),"649f9d")
				Art.box(platform,Vector3(side*.42,.62,side*.21),Vector3(.36,.045,.045),"d9b683")
				Art.box(platform,Vector3(side*.42,.255,-side*.22),Vector3(.34,.20,.063),"ce735e")
		"Sandpit":
			draw_sandpit(parent)
		"Swings":
			for x in [-.31,1.11]:
				var top := Vector3(x,1.70,0)
				for z in [-.33,.33]:
					bar(parent,Vector3(x,.01,z),top,.067,.067,"b57ca7")
			Art.box(parent,Vector3(.4,1.72,0),Vector3(1.53,.09,.09),"985d8f")
			for x in [0,.8]:
				var swing := Node3D.new()
				swing.name = "Swing" if x == 0 else "SecondSwing"
				swing.position = SWING_PIVOT+Vector3.RIGHT*x
				parent.add_child(swing)
				for side in [-SWING_ROPE_X,SWING_ROPE_X]:
					Art.box(swing,Vector3(side,-.55,0),Vector3(.024,1.10,.024),"f4d286")
				Art.box(swing,SWING_SEAT,Vector3(.66,.09,.29),"85b47d")
		"Flying fox":
			for end in [CABLE_START,CABLE_END]:
				for x in [-.29,.29]:
					Art.box(parent,Vector3(x,end.y*.5,end.z),Vector3(.067,end.y,.067),"6e9baf")
				Art.box(parent,end,Vector3(.66,.10,.085),"58859b")
			for y in [.24,.48,.72,.96]:
				Art.box(parent,Vector3(0,y,-.26),Vector3(.52,.065,.14),"e2b678")
			bar(parent,CABLE_END,CABLE_START,.022,.022,"435765")
			var trolley := Node3D.new()
			trolley.name = "Trolley"
			trolley.position = CABLE_START
			parent.add_child(trolley)
			Art.oval(trolley,Vector3.ZERO,Vector3(.13,.12,.13),"efba62")
			Art.box(trolley,Vector3(0,-.08,.04),Vector3(.36,.055,.07),"bd745e")
			Art.box(trolley,Vector3(0,-.52,0),Vector3(.038,1.04,.038),"bd745e")
			Art.disc(trolley,Vector3(0,-1.07,0),Vector3(.36,.075,.33),"efba62")
		"Seesaw":
			Art.box(parent,Vector3(.4,.10,0),Vector3(.34,.19,.48),"dbab78")
			Art.disc(parent,SEESAW_PIVOT,Vector3(.34,.43,.28),"8eb784").rotation.x = PI/2
			var board := Node3D.new()
			board.name = "Board"
			board.position = SEESAW_PIVOT
			parent.add_child(board)
			Art.box(board,Vector3.ZERO,Vector3(1.45,.075,.28),"e68d79")
			for side in [-1,1]:
				Art.box(board,Vector3(side*.56,.047,0),Vector3(.29,.056,.31),"edb866")
				Art.box(board,Vector3(side*.36,.15,0),Vector3(.035,.27,.04),"ba7466")
				Art.box(board,Vector3(side*.36,.29,0),Vector3(.045,.048,.20),"ba7466")

static func draw_sandpit(parent: Node3D) -> void:
	Art.box(parent,Vector3(.4,.028,.4),Vector3(1.55,.055,1.55),"e6c586")
	for edge in [-.345,1.145]:
		Art.box(parent,Vector3(edge,.055,.4),Vector3(.075,.11,1.55),"be8058")
		Art.box(parent,Vector3(.4,.055,edge),Vector3(1.42,.11,.075),"d09668")
	var truck := Node3D.new()
	truck.name = "Truck"
	truck.scale.z = .87
	parent.add_child(truck)
	Art.box(truck,Vector3(0,.15,.02),Vector3(.48,.085,.83),"436f7c")
	Art.box(truck,Vector3(0,.27,.35),Vector3(.51,.22,.23),"e8ac4c")
	Art.box(truck,Vector3(0,.252,.469),Vector3(.22,.073,.018),"6b655d")
	Art.box(truck,Vector3(0,.27,-.05),Vector3(.43,.15,.27),"ba673e")
	Art.box(truck,Vector3(0,.37,-.29),Vector3(.46,.18,.06),"d08a43")
	Art.box(truck,Vector3(0,.24,-.39),Vector3(.50,.083,.20),"e8ac4c")
	Art.box(truck,Vector3(0,.295,-.49),Vector3(.50,.11,.044),"cf873c")
	bar(truck,Vector3(0,.35,.36),Vector3(0,.76,.31),.045,.045,"52545a")
	Art.disc(truck,Vector3(0,.77,.31),Vector3(.44,.044,.20),"52545a").rotation.x = -.45
	Art.disc(truck,Vector3(0,.795,.30),Vector3(.10,.021,.07),"e3bf75").rotation.x = -.45
	var wheels := Node3D.new()
	wheels.name = "Wheels"
	truck.add_child(wheels)
	for side in [-1,1]:
		Art.box(truck,Vector3(side*.23,.295,-.39),Vector3(.046,.11,.20),"e8ac4c")
		Art.oval(truck,Vector3(side*.176,.29,.471),Vector3(.105,.082,.027),"fff1ad")
		for z in [-.30,.31]:
			var wheel := Node3D.new()
			wheel.position = Vector3(side*.254,TRUCK_WHEEL_RADIUS,z)
			wheels.add_child(wheel)
			Art.disc(wheel,Vector3.ZERO,Vector3(.212,.12,.212),"49464b").rotation.z = PI/2
			Art.disc(wheel,Vector3(side*.063,0,0),Vector3(.128,.02,.128),"e3bf75").rotation.z = PI/2
			Art.oval(wheel,Vector3(side*.075,.03,0),Vector3(.014,.03,.03),"77634c")
	drive_truck(truck,0.0)

static func drive_truck(truck: Node3D, angle: float) -> void:
	truck.position = TRUCK_CENTER + Vector3(sin(angle),0,-cos(angle))*TRUCK_RADIUS
	truck.rotation.y = PI/2-angle
	for wheel: Node3D in truck.get_node("Wheels").get_children():
		wheel.rotation.x = angle*(TRUCK_RADIUS+wheel.position.x)/TRUCK_WHEEL_RADIUS

static func roundabout_side(parent: Node3D, face: Vector3) -> float:
	return -1.0 if parent.to_local(face).x < ROUNDABOUT_CENTER.x else 1.0

static func ride(parent: Node3D, item: String, elapsed: float, duration: float, side: float) -> Vector3:
	match item:
		"Slide":
			var top := HIGH_CHUTE
			var climb := smoothstep(0.0,1.25,elapsed)
			var descent := pow(smoothstep(1.30,duration-.25,elapsed),1.5)
			var start := Vector3(0,.04,-.32).lerp(top+Vector3.UP*.06,climb)
			return parent.to_global(start.lerp(LOW_CHUTE+Vector3(0,.06,.13),descent))
		"Stepping stones":
			var progress := 3.0*clampf(elapsed/(duration*.92),0.0,1.0)
			var hop := mini(floori(progress),2)
			var step := smoothstep(.13,.77,progress-hop)
			var start: Vector3 = STONE_POINTS[hop]
			var end: Vector3 = STONE_POINTS[hop+1]
			return parent.to_global(start.lerp(end,step)+Vector3.UP*sin(PI*step)*.24)
		"Balance beam":
			var progress := clampf(elapsed/duration,0.0,1.0)
			var stride := .035*absf(sin(TAU*progress*6.0))
			var z := -.19+.59*smoothstep(0.0,.42,progress)+.52*smoothstep(.55,.87,progress)
			var height := BEAM_HEIGHT+stride*(1.0-smoothstep(.79,.86,progress))
			if progress > .86:
				var jump := smoothstep(.86,.99,progress)
				height = lerpf(BEAM_HEIGHT,.02,jump)+sin(PI*jump)*.20
				z += .27*jump
			return parent.to_global(Vector3(0,height,z))
		"Capybara spring rider":
			var spring: Node3D = parent.get_node("SpringRider")
			spring.rotation.x = .20*sin(elapsed*TAU*1.45)*(1.0-smoothstep(duration-.75,duration,elapsed))
			return spring.to_global(Vector3(0,.50,-.11))
		"Merry-go-round":
			var platform: Node3D = parent.get_node("Roundabout")
			platform.rotation.y = TAU*smoothstep(0.0,duration,elapsed)
			return platform.to_global(Vector3(side*.42,.29,0))
		"Sandpit":
			var truck: Node3D = parent.get_node("Truck")
			drive_truck(truck,TAU*smoothstep(0.0,duration,elapsed))
			return truck.to_global(TRUCK_SEAT)
		"Swings":
			var swing: Node3D = parent.get_node("Swing" if side < 0 else "SecondSwing")
			swing.rotation.x = .48*sin(elapsed*4.8)*(1.0-smoothstep(duration-.65,duration,elapsed))
			return swing.to_global(SWING_SEAT+Vector3.UP*.08)
		"Flying fox":
			var trolley: Node3D = parent.get_node("Trolley")
			trolley.position = CABLE_START.lerp(CABLE_END,smoothstep(.68,duration-.58,elapsed))
			return trolley.to_global(Vector3.DOWN*1.01)
		"Seesaw":
			var board: Node3D = parent.get_node("Board")
			board.rotation.z = .36*sin(elapsed*4.8)*smoothstep(.15,.56,elapsed)*(1.0-smoothstep(duration-.72,duration-.32,elapsed))
			return board.to_global(Vector3(side*.56,.10,0))
	return parent.global_position

static func reset(parent: Node3D, item: String) -> void:
	match item:
		"Capybara spring rider":
			parent.get_node("SpringRider").rotation.x = 0.0
		"Merry-go-round":
			parent.get_node("Roundabout").rotation.y = 0.0
		"Sandpit":
			drive_truck(parent.get_node("Truck"),0.0)
		"Swings":
			parent.get_node("Swing").rotation.x = 0.0
			parent.get_node("SecondSwing").rotation.x = 0.0
		"Flying fox":
			parent.get_node("Trolley").position = CABLE_START
		"Seesaw":
			parent.get_node("Board").rotation.z = 0.0
