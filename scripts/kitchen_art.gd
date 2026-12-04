extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const SECONDS := 5.4
const MODEL_BASE := .56
const DISH := {"Stand mixer":"batter","Toaster":"toast","Home oven":"cookies","Air fryer":"potato bites","Microwave":"a warm bun"}

static var rounded_shell: ArrayMesh

var appliance: Node3D
var animated: Node3D
var prop: Node3D
var rest := Vector3.ZERO
var kind := ""

static func shell_mesh() -> ArrayMesh:
	if rounded_shell == null:
		var box := BoxMesh.new()
		box.subdivide_width = 9
		box.subdivide_height = 9
		box.subdivide_depth = 9
		var arrays := box.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var core := Vector3.ONE*.32
		for i in vertices.size():
			var inside := vertices[i].clamp(-core,core)
			normals[i] = (vertices[i]-inside).normalized()
			vertices[i] = inside + normals[i]*.18
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		rounded_shell = ArrayMesh.new()
		rounded_shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return rounded_shell

static func bite(parent: Node3D, item: String) -> Node3D:
	match item:
		"Stand mixer":
			var spoon := Art.box(parent,Vector3.ZERO,Vector3(.042,.025,.16),"a68c7e")
			Art.oval(spoon,Vector3(0,.3,.43),Vector3(1.8,1.7,.57),"f7dea5")
			return spoon
		"Toaster":
			var toast := Art.box(parent,Vector3.ZERO,Vector3(.16,.16,.05),"b97c4e")
			toast.rotation.x = -.78
			Art.box(toast,Vector3(0,0,.5),Vector3(.84,.80,.15),"e7b86d")
			return toast
		"Home oven":
			return Art.oval(parent,Vector3.ZERO,Vector3(.13,.054,.13),"c88950")
		"Microwave":
			return Art.oval(parent,Vector3.ZERO,Vector3(.14,.085,.13),"eac28b")
		_:
			return Art.oval(parent,Vector3.ZERO,Vector3(.12,.067,.10),"e8b456")

static func draw(parent: Node3D, item: String) -> void:
	if item == "Home oven":
		parent.scale.y = .66
		Art.box(parent,Vector3(0,.31,-.052),Vector3(.71,.62,.46),"655b5d")
		Art.box(parent,Vector3(0,.623,0),Vector3(.74,.11,.63),"ead9c9")
		Art.box(parent,Vector3(0,.32,.186),Vector3(.59,.39,.035),"383139")
		var door := Art.box(parent,Vector3(0,.331,.235),Vector3(.62,.39,.073),"737587")
		door.name = "MovingPart"
		Art.box(door,Vector3(0,-.055,.52),Vector3(.76,.56,.065),"42434c")
		Art.box(door,Vector3(0,.355,.68),Vector3(.68,.12,.42),"dec3ad")
		for x in [-.23,0,.23]:
			Art.oval(parent,Vector3(x,.618,.322),Vector3(.072,.078,.035),"9c7060")
		for x in [-.20,-.10,0,.10,.20]:
			Art.box(parent,Vector3(x,.679,-.126),Vector3(.064,.006,.058),"a0918b")
		return
	match item:
		"Stand mixer":
			Art.oval(parent,Vector3(-.02,.61,.02),Vector3(.46,.12,.39),"ae6b83")
			Art.box(parent,Vector3(-.17,.758,-.015),Vector3(.12,.34,.16),"c67c93")
			Art.oval(parent,Vector3(-.025,.909,-.015),Vector3(.44,.16,.25),"ce8aa0")
			Art.oval(parent,Vector3(.066,.663,.012),Vector3(.27,.19,.26),"b7cbd0")
			Art.oval(parent,Vector3(.071,.76,.015),Vector3(.079,.185,.055),"edf0ed").name = "MovingPart"
		"Toaster":
			Art.oval(parent,Vector3(0,.701,0),Vector3(.48,.30,.37),"b56d5e")
			Art.box(parent,Vector3(0,.764,0),Vector3(.44,.11,.32),"db9178")
			for x in [-.085,.085]:
				Art.box(parent,Vector3(x,.824,0),Vector3(.057,.012,.246),"473c3c")
			Art.box(parent,Vector3(.196,.745,.180),Vector3(.075,.045,.040),"eee0c7").name = "MovingPart"
			Art.oval(parent,Vector3(-.17,.683,.175),Vector3(.064,.064,.033),"eedcb9")
		"Air fryer":
			Art.piece(parent,shell_mesh(),Vector3(0,.82,-.075),Vector3(.53,.51,.40),"2e2b34")
			Art.piece(parent,shell_mesh(),Vector3(0,.906,.007),Vector3(.53,.23,.39),"35323e")
			Art.piece(parent,shell_mesh(),Vector3(0,.887,.195),Vector3(.35,.12,.04),"171722")
			var display := Label3D.new()
			display.text = "180°"
			display.font_size = 32
			display.outline_size = 0
			display.pixel_size = .0013
			display.modulate = Color("ffbc78")
			display.position = Vector3(0,.903,.217)
			parent.add_child(display)
			for x in [-.12,-.06,.06,.12]:
				Art.oval(parent,Vector3(x,.851,.217),Vector3(.021,.012,.009),"f2ae79")
			var basket := Node3D.new()
			basket.name = "MovingPart"
			basket.position = Vector3(0,.701,.13)
			parent.add_child(basket)
			Art.box(basket,Vector3(0,-.069,-.063),Vector3(.40,.041,.30),"1d1c25")
			for x in [-.195,.195]:
				Art.box(basket,Vector3(x,-.012,-.063),Vector3(.025,.12,.30),"26242e")
			Art.piece(basket,shell_mesh(),Vector3(0,.003,.008),Vector3(.51,.235,.18),"201f29")
			Art.piece(basket,shell_mesh(),Vector3(0,-.007,.124),Vector3(.090,.177,.100),"51515f")
			Art.piece(basket,shell_mesh(),Vector3(0,.027,.174),Vector3(.048,.082,.022),"b1adb6")
		"Microwave":
			Art.box(parent,Vector3(0,.73,-.04),Vector3(.71,.34,.43),"e6d5c8")
			Art.box(parent,Vector3(-.09,.733,.178),Vector3(.49,.25,.013),"423640")
			Art.box(parent,Vector3(.265,.73,.187),Vector3(.14,.29,.041),"857277")
			Art.box(parent,Vector3(.265,.823,.213),Vector3(.105,.047,.012),"3e4049")
			for x in [.24,.29]:
				Art.box(parent,Vector3(x,.823,.221),Vector3(.030,.008,.005),"b9e8cc")
				for y in [.748,.715]:
					Art.oval(parent,Vector3(x,y,.217),Vector3(.027,.017,.013),"dabbac")
			Art.oval(parent,Vector3(.265,.654,.221),Vector3(.061,.047,.028),"efe1d2")
			var hinge := Node3D.new()
			hinge.name = "MovingPart"
			hinge.position = Vector3(-.344,.73,.198)
			parent.add_child(hinge)
			Art.box(hinge,Vector3(.255,0,.013),Vector3(.51,.297,.046),"b69591")
			Art.box(hinge,Vector3(.237,.012,.039),Vector3(.414,.217,.013),"514652")
			Art.box(hinge,Vector3(.439,0,.064),Vector3(.031,.16,.031),"f1ded0")
	for part: Node3D in parent.get_children():
		part.position.y -= MODEL_BASE

func begin(node: Node3D, item: String) -> void:
	appliance = node
	animated = node.get_node("MovingPart")
	rest = animated.position
	kind = item
	prop = Node3D.new()
	node.add_child(prop)
	match kind:
		"Stand mixer":
			for i in 4:
				Art.oval(prop,Vector3(cos(i*TAU/4)*.07,0,sin(i*TAU/4)*.07),Vector3(.065,.034,.065),"f7dea5")
		"Toaster":
			for x in [-.085,.085]:
				Art.box(prop,Vector3(x,0,0),Vector3(.051,.151,.20),"b97c4e")
				Art.box(prop,Vector3(x+.026,0,0),Vector3(.009,.126,.174),"e7b86d")
		"Home oven","Air fryer":
			Art.box(prop,Vector3.ZERO,Vector3(.37,.025,.27),"a68c7e")
			var cookie := kind == "Home oven"
			for i in 4:
				Art.oval(prop,Vector3((i%2-.5)*.16,.029,(i/2-.5)*.11),Vector3(.098,.05,.086),"c88950" if cookie else "e8b456")
		"Microwave":
			Art.disc(prop,Vector3.ZERO,Vector3(.23,.019,.22),"fff0df")
			Art.oval(prop,Vector3.UP*.044,Vector3(.16,.082,.14),"eac28b")
func pose(elapsed: float) -> String:
	var opening := smoothstep(.12,.75,elapsed)*(1.0-smoothstep(1.12,1.61,elapsed)) + smoothstep(3.62,4.16,elapsed)*(1.0-smoothstep(4.93,5.38,elapsed))
	match kind:
		"Stand mixer":
			prop.show()
			var running := smoothstep(.55,1.1,elapsed)*(1.0-smoothstep(4.08,4.76,elapsed))
			animated.rotation.y = elapsed*18.0
			animated.position = rest + Vector3(sin(elapsed*18.0)*.033,-.045,cos(elapsed*18.0)*.033)*running
			prop.position = Vector3(.066,.735-MODEL_BASE,.012)
			prop.rotation.y = elapsed*8.0
			return "Whisking batter" if elapsed < 4.6 else "Checking the batter"
		"Toaster":
			var down := smoothstep(.48,1.12,elapsed)*(1.0-smoothstep(3.84,3.97,elapsed))
			var pop := smoothstep(3.84,3.98,elapsed)*(1.0-smoothstep(3.99,4.42,elapsed))
			animated.position = rest - Vector3.UP*.08*down
			prop.position = Vector3(0,.91-MODEL_BASE-.105*down+.17*pop,0)
			prop.visible = down < .93
			return "Waiting for toast" if elapsed < 3.84 else "Toast popped up!"
		"Home oven":
			animated.rotation.x = opening*1.35
			animated.position = rest + Vector3(0,-.193*(1.0-cos(animated.rotation.x)),.193*sin(animated.rotation.x))
			prop.position = Vector3(0,.286,.132+.26*opening)
			prop.visible = opening > .32
			return "Sliding in the cookie tray" if elapsed < 1.5 else ("Baking cookies" if elapsed < 3.9 else "Taking out the cookies")
		"Air fryer":
			animated.position = rest + Vector3(0,sin(elapsed*21.0)*.034*opening,.235*opening)
			prop.position = animated.position + Vector3(0,.066,-.005)
			prop.visible = opening > .28
			return "Loading the fryer basket" if elapsed < 1.5 else ("Air-frying potato bites" if elapsed < 3.9 else "Giving the basket a shake")
		"Microwave":
			animated.rotation.y = -opening*1.83
			prop.position = Vector3(-.09,.69-MODEL_BASE,.15+.17*opening)
			prop.visible = opening > .32
			return "Putting the bun in" if elapsed < 1.5 else ("Warming a bun" if elapsed < 3.9 else "Taking out the warm bun")
	return ""

func handhold() -> Vector3:
	match kind:
		"Home oven": return animated.to_global(Vector3(0,.355,.68))
		"Air fryer": return animated.to_global(Vector3(0,.027,.174))
		"Microwave": return animated.to_global(Vector3(.439,0,.064))
		"Stand mixer": return appliance.to_global(Vector3(.05,.72-MODEL_BASE,.13))
	return animated.global_position

func stop() -> void:
	if is_instance_valid(animated):
		animated.position = rest
		animated.rotation = Vector3.ZERO
	if is_instance_valid(prop):
		prop.hide()
		prop.queue_free()
