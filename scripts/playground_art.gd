extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const HEIGHTS := {"Slide":1.74,"Enclosed slide":2.0,"Swings":1.83,"Flying fox":2.20,"Seesaw":.60}
const HIGH_CHUTE := Vector3(0,1.02,-.20)
const LOW_CHUTE := Vector3(0,.16,.99)
const CABLE_START := Vector3(0,2.05,-.26)
const CABLE_END := Vector3(0,1.28,1.87)
const SWING_PIVOT := Vector3(0,1.70,0)
const SWING_SEAT := Vector3(0,-1.14,0)
const SEESAW_PIVOT := Vector3(.4,.35,0)

static var tube := make_tube()

static func footprint(item: String) -> Vector2i:
	match item:
		"Flying fox":
			return Vector2i(1,3)
		"Swings","Seesaw":
			return Vector2i(2,1)
	return Vector2i(1,2)

static func bar(parent: Node3D, start: Vector3, end: Vector3, width: float, depth: float, color: String) -> MeshInstance3D:
	var part := Art.box(parent,(start+end)*.5,Vector3(width,start.distance_to(end),depth),color)
	part.quaternion = Quaternion(Vector3.UP,(end-start).normalized())
	return part

static func make_tube() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 24:
		var a := Vector3(cos(TAU*index/24),0,sin(TAU*index/24))
		var b := Vector3(cos(TAU*(index+1)/24),0,sin(TAU*(index+1)/24))
		var outer_a := a*.35
		var outer_b := b*.35
		var inner_a := a*.312
		var inner_b := b*.312
		var top := Vector3.UP
		for vertex: Vector3 in [
			outer_a,outer_b,outer_b+top,outer_a,outer_b+top,outer_a+top,
			inner_a,inner_b+top,inner_b,inner_a,inner_a+top,inner_b+top,
			outer_a,inner_b,outer_b,outer_a,inner_a,inner_b,
			outer_a+top,outer_b+top,inner_b+top,outer_a+top,inner_b+top,inner_a+top,
		]:
			surface.add_vertex(vertex)
	surface.generate_normals()
	return surface.commit()

static func draw(parent: Node3D, item: String) -> void:
	match item:
		"Slide","Enclosed slide":
			var enclosed := item == "Enclosed slide"
			var lift := Vector3.UP*.20 if enclosed else Vector3.ZERO
			var top := HIGH_CHUTE+lift
			var color := "79bdb4" if enclosed else "ecab52"
			for x in [-.26,.26]:
				Art.box(parent,Vector3(x,(top.y+.45)*.5,-.27),Vector3(.06,top.y+.45,.07),"bc8067")
			for y in range(1,6 if enclosed else 5):
				Art.box(parent,Vector3(0,y*.23,-.30),Vector3(.50,.043,.11),"e8bd80")
			Art.box(parent,top+Vector3(0,-.036,-.07),Vector3(.55,.07,.22),"e8bd80")
			if enclosed:
				var direction := top-LOW_CHUTE
				for section in 5:
					var size := Vector3(1,direction.length()/5,1)
					var at := LOW_CHUTE+direction*(section/5.0)+Vector3.UP*.25
					var shell := Art.piece(parent,tube,at,size,color if section%2 == 0 else "a2d2c1")
					shell.quaternion = Quaternion(Vector3.UP,direction.normalized())
			else:
				bar(parent,LOW_CHUTE,top,.53,.06,color)
				for x in [-.26,.26]:
					var rim := Vector3(x,.075,0)
					bar(parent,LOW_CHUTE+rim,top+rim,.047,.14,"e58350")
			Art.box(parent,LOW_CHUTE+Vector3(0,-.025,.085),Vector3(.54,.06,.20),color)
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
				for side in [-.18,.18]:
					Art.box(swing,Vector3(side,-.55,0),Vector3(.024,1.10,.024),"f4d286")
				Art.box(swing,SWING_SEAT,Vector3(.44,.09,.27),"85b47d")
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
			Art.box(trolley,Vector3(0,-.32,0),Vector3(.038,.64,.038),"bd745e")
			Art.disc(trolley,Vector3(0,-.67,0),Vector3(.36,.075,.33),"efba62")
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

static func ride(parent: Node3D, item: String, elapsed: float, duration: float, side: float) -> Vector3:
	match item:
		"Slide","Enclosed slide":
			var top := HIGH_CHUTE+Vector3.UP*.20 if item == "Enclosed slide" else HIGH_CHUTE
			var climb := smoothstep(0.0,1.25,elapsed)
			var descent := pow(smoothstep(1.30,duration-.25,elapsed),1.5)
			var start := Vector3(0,.04,-.32).lerp(top+Vector3.UP*.06,climb)
			return parent.to_global(start.lerp(LOW_CHUTE+Vector3(0,.06,.13),descent))
		"Swings":
			var swing: Node3D = parent.get_node("Swing" if side < 0 else "SecondSwing")
			swing.rotation.x = .48*sin(elapsed*4.8)
			return swing.to_global(SWING_SEAT+Vector3.UP*.08)
		"Flying fox":
			var trolley: Node3D = parent.get_node("Trolley")
			trolley.position = CABLE_START.lerp(CABLE_END,smoothstep(.4,duration-.16,elapsed))
			return trolley.to_global(Vector3.DOWN*.61)
		"Seesaw":
			var board: Node3D = parent.get_node("Board")
			board.rotation.z = .36*sin(elapsed*4.8)
			return board.to_global(Vector3(side*.56,.10,0))
	return parent.global_position

static func reset(parent: Node3D, item: String) -> void:
	match item:
		"Swings":
			parent.get_node("Swing").rotation.x = 0.0
			parent.get_node("SecondSwing").rotation.x = 0.0
		"Flying fox":
			parent.get_node("Trolley").position = CABLE_START
		"Seesaw":
			parent.get_node("Board").rotation.z = 0.0
