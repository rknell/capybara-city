extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const SECONDS := 5.4
const MODEL_BASE := .56
const DISH := {"Stand mixer":"batter","Toaster":"toast","Home oven":"cookies","Air fryer":"potato bites"}

var appliance: Node3D
var animated: Node3D
var prop: Node3D
var rest := Vector3.ZERO
var kind := ""

static func bite(parent: Node3D, item: String) -> Node3D:
	match item:
		"Stand mixer":
			var spoon := Art.box(parent,Vector3.ZERO,Vector3(.042,.025,.16),"a68c7e")
			Art.oval(spoon,Vector3(0,.3,.43),Vector3(1.8,1.7,.57),"f7dea5")
			return spoon
		"Toaster":
			var toast := Art.box(parent,Vector3.ZERO,Vector3(.12,.12,.043),"b97c4e")
			Art.box(toast,Vector3(0,0,.5),Vector3(.84,.80,.15),"e7b86d")
			return toast
		"Home oven":
			return Art.oval(parent,Vector3.ZERO,Vector3(.13,.054,.13),"c88950")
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
			Art.oval(parent,Vector3(0,.746,-.033),Vector3(.49,.42,.43),"526d69")
			var drawer := Art.box(parent,Vector3(0,.676,.128),Vector3(.354,.23,.153),"374c4f")
			drawer.name = "MovingPart"
			Art.box(drawer,Vector3(0,.15,.62),Vector3(.31,.16,.40),"8aa49b")
			Art.box(parent,Vector3(0,.805,.166),Vector3(.22,.052,.025),"293a3d")
			for x in [-.061,0,.061]:
				Art.oval(parent,Vector3(x,.812,.185),Vector3(.025,.018,.014),"94d2b6")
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
func pose(elapsed: float) -> String:
	var opening := smoothstep(.12,.75,elapsed)*(1.0-smoothstep(1.12,1.61,elapsed)) + smoothstep(3.62,4.16,elapsed)*(1.0-smoothstep(4.93,5.38,elapsed))
	match kind:
		"Stand mixer":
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
	return ""

func stop() -> void:
	if is_instance_valid(animated):
		animated.position = rest
		animated.rotation = Vector3.ZERO
	if is_instance_valid(prop):
		prop.hide()
		prop.queue_free()
