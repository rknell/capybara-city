extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const CORNER := Vector3(.24,0,.23)
static var shell := CylinderMesh.new()
static var rim := TorusMesh.new()
static var cap := CylinderMesh.new()

static func _static_init() -> void:
	shell.top_radius = .5
	shell.bottom_radius = .41
	shell.height = 1.0
	shell.radial_segments = 12
	shell.rings = 0
	cap.height = 1.0
	cap.radial_segments = 12
	cap.rings = 0
	rim.inner_radius = .115
	rim.outer_radius = .159
	rim.rings = 12
	rim.ring_segments = 6

static func draw(bin: Node3D, item: String) -> void:
	var swing := item == Facilities.SWING_BIN
	var metal := item == Facilities.METAL_BIN
	var body := "bc6856" if swing else ("8a9a9f" if metal else "50877b")
	var trim := "e29271" if swing else ("bdc9c6" if metal else "8bc2a2")
	Art.piece(bin,shell,CORNER+Vector3.UP*.25,Vector3(.30,.50,.30),body)
	Art.piece(bin,cap,CORNER+Vector3.UP*.032,Vector3(.263,.050,.263),"4e5252" if metal else body)
	if metal:
		for i in 10:
			var angle := i*TAU/10
			var rail := Art.oval(bin,CORNER+Vector3(0,.261,-.136).rotated(Vector3.UP,angle),Vector3(.025,.38,.030),"a7b6b7")
			rail.rotation.y = angle
	elif swing:
		Art.piece(bin,cap,CORNER+Vector3(0,.535,.042),Vector3(.268,.074,.221),body)
	else:
		Art.box(bin,CORNER+Vector3(0,.056,-.149),Vector3(.099,.034,.063),"e8c080")
	if not metal:
		Art.piece(bin,cap,CORNER+Vector3(0,.30,-.143),Vector3(.089,.013,.089),"f2d69b").rotation.x = PI/2
		for dot: Vector2 in [Vector2(-.020,-.002),Vector2(.020,-.002),Vector2(0,.019)]:
			Art.oval(bin,CORNER+Vector3(dot.x,.30+dot.y,-.153),Vector3(.016,.018,.008),body)
		Art.oval(bin,CORNER+Vector3(0,.282,-.153),Vector3(.031,.020,.008),body)

	var mouth := CORNER+Vector3(0,.542,-.015 if swing else 0.0)
	var tilt := -.72 if swing else 0.0
	Art.piece(bin,rim,mouth,Vector3.ONE,trim).rotation.x = tilt
	var opening := Art.piece(bin,cap,mouth+Vector3.DOWN*.026,Vector3(.236,.012,.236),"2c3638")
	opening.name = "BinOpening"
	opening.rotation.x = tilt

	var door := Node3D.new()
	door.name = "BinDoor"
	var reach := .107 if swing else .140
	var setback := Vector3.BACK*reach
	door.position = mouth+setback.rotated(Vector3.RIGHT,tilt)
	door.rotation.x = tilt
	door.set_meta("closed_angle",tilt)
	door.set_meta("travel",-1.39 if swing else 1.53)
	bin.add_child(door)
	var lid_size := .226 if swing else .307
	Art.piece(door,cap,-setback,Vector3(lid_size,.030,lid_size),"aa5d51" if swing else trim)
	if swing:
		Art.box(door,Vector3(0,.017,-reach-.047),Vector3(.084,.012,.019),"f2d69b")
	elif metal:
		Art.box(door,Vector3(0,.034,-reach),Vector3(.077,.037,.041),"637475")
		Art.box(door,Vector3(0,.055,-reach),Vector3(.107,.024,.043),trim)
	else:
		Art.piece(door,cap,Vector3(0,.018,-reach),Vector3(.250,.017,.250),"a2d0ae")

static func open(bin: Node3D) -> void:
	var door := bin.get_node("BinDoor") as Node3D
	if door.has_meta("motion"):
		var previous: Tween = door.get_meta("motion")
		previous.kill()
	var closed: float = door.get_meta("closed_angle")
	var travel: float = door.get_meta("travel")
	var motion := door.create_tween()
	door.set_meta("motion",motion)
	motion.tween_property(door,"rotation:x",closed+travel,.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_interval(.27)
	motion.tween_property(door,"rotation:x",closed,.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_callback(door.remove_meta.bind("motion"))

static func drop_bag(bin: Node3D, bag: Node3D) -> void:
	open(bin)
	var opening := bin.get_node("BinOpening") as MeshInstance3D
	bag.reparent(bin,true)
	for mesh: MeshInstance3D in bag.find_children("*","MeshInstance3D",true,false):
		mesh.layers = opening.layers
	bag.position = opening.position+Vector3.UP*.13
	var fall := bag.create_tween()
	fall.tween_property(bag,"position",opening.position+Vector3.DOWN*.12,.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(bag.queue_free)
