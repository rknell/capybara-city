extends TextureRect

const Plush = preload("res://scripts/arcade_plush.gd")
const Art = Plush.Art
const CHUTE := Vector2(480,271)
const NEAR_CHUTE := Vector2(397,271)
const FLOOR_Y := .10
const PLUSH_Y := FLOOR_Y+.19
const RAIL_Y := 2.25
const HOOK_Y := 1.85
const REACH_Y := .59

var viewport := SubViewport.new()
var camera := Camera3D.new()
var machine := Node3D.new()
var carriage: Node3D
var crossbar: Node3D
var cable: MeshInstance3D
var grip: Node3D
var jaws: Array[Node3D] = []
var toys: Array[Node3D] = []
var moved_toys := {}
var reticle: MeshInstance3D

func assemble(board: Control) -> void:
	board.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	viewport.size = Vector2i(840,528)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	viewport.add_child(machine)
	texture = viewport.get_texture()
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("201b35")
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("f7e5ff")
	sky.environment.ambient_light_energy = .72
	machine.add_child(sky)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-57,-30,0)
	light.light_energy = 1.05
	light.shadow_enabled = true
	machine.add_child(light)
	machine.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.62
	camera.position = Vector3(3.4,4.32,7.4)
	camera.look_at(Vector3(0,.99,.07))
	camera.make_current()
	build_machine()
	for prize: Array in Plush.PRIZES:
		var toy := Plush.build(machine,toy_rest(prize[1]),.45,prize[0])
		toy.rotation.y = sin(toys.size()*2.1)*.73
		toy.rotation.z = sin(toys.size()*1.7)*.20
		toys.append(toy)

func reset_toys() -> void:
	moved_toys.clear()
	for toy in toys:
		toy.show()

func build_machine() -> void:
	Art.box(machine,Vector3(0,-.66,.09),Vector3(46,.09,46),"2d2541")
	Art.box(machine,Vector3(0,-.28,.18),Vector3(3.76,.65,2.52),"765581")
	Art.box(machine,Vector3(0,.04,-.19),Vector3(3.58,.12,1.68),"a5739a")
	Art.box(machine,Vector3(-.38,.04,.88),Vector3(2.82,.12,.49),"a5739a")
	Art.box(machine,Vector3(1.70,.04,.88),Vector3(.18,.12,.49),"a5739a")
	var chute := world_at(CHUTE)
	Art.box(machine,Vector3(-.57,-.025,1.30),Vector3(1.53,.16,.32),"d7a7b4")
	Art.disc(machine,Vector3(-1.02,.065,1.32),Vector3(.22,.035,.19),"533f60")
	Art.disc(machine,Vector3(-1.02,.147,1.32),Vector3(.054,.16,.054),"62768a")
	Art.oval(machine,Vector3(-1.02,.238,1.32),Vector3.ONE*.13,"e1aa71")
	Art.disc(machine,Vector3(-.18,.074,1.32),Vector3(.18,.06,.16),"f4c478")
	Art.box(machine,Vector3(-.54,.063,1.32),Vector3(.21,.018,.12),"a4bacc")
	Art.box(machine,Vector3(-.54,.073,1.32),Vector3(.14,.008,.027),"473f60")
	Art.box(machine,Vector3(chute.x,-.23,1.462),Vector3(.61,.30,.055),"302840")
	for x in [-1.78,1.78]:
		for z in [-1.04,1.14]:
			Art.box(machine,Vector3(x,1.19,z),Vector3(.07,2.34,.07),"d8a8c7")
		Art.box(machine,Vector3(x,RAIL_Y,.05),Vector3(.048,.042,2.15),"a4bacc")
	Art.box(machine,Vector3(0,1.21,-1.06),Vector3(3.55,2.32,.055),"524467")
	for z in [-1.05,1.15]:
		Art.box(machine,Vector3(0,2.38,z),Vector3(3.74,.15,.15),"9c71a6")
	for x in [-1.79,1.79]:
		Art.box(machine,Vector3(x,2.38,.05),Vector3(.15,.15,2.14),"9c71a6")
	glass(Vector3(0,2.416,.05),Vector3(3.52,.016,2.06))
	Art.box(machine,Vector3(0,2.318,1.233),Vector3(3.52,.027,.030),"fedca4")
	var marquee := Label3D.new()
	marquee.text = "P L U S H   C L A W"
	marquee.font_size = 44
	marquee.pixel_size = .0027
	marquee.modulate = Color("fff0cd")
	marquee.outline_size = 0
	marquee.position = Vector3(0,2.385,1.229)
	machine.add_child(marquee)
	for x in [-1.79,1.79]:
		glass(Vector3(x,1.197,.04),Vector3(.012,2.21,2.12))
	glass(Vector3(0,1.197,1.145),Vector3(3.50,2.21,.012))
	for z in [-.98,1.11]:
		Art.box(machine,Vector3(0,.12,z),Vector3(3.52,.045,.032),"edb5c3")
	crossbar = Art.box(machine,Vector3(0,RAIL_Y,0),Vector3(3.57,.043,.056),"b8c7d1")
	carriage = Art.box(machine,Vector3.ZERO,Vector3(.27,.14,.22),"8b647f")
	cable = Art.disc(machine,Vector3.ZERO,Vector3.ONE,"473f60")
	grip = Node3D.new()
	machine.add_child(grip)
	Art.disc(grip,Vector3.ZERO,Vector3(.29,.13,.29),"e8c1a8")
	for index in 3:
		var jaw := Node3D.new()
		grip.add_child(jaw)
		jaw.rotation.y = index*TAU/3
		var finger := Node3D.new()
		finger.position.z = .10
		jaw.add_child(finger)
		Art.box(finger,Vector3(0,-.095,.04),Vector3(.042,.21,.052),"a8c8cc").rotation.x = -.37
		Art.box(finger,Vector3(0,-.212,.021),Vector3(.043,.13,.055),"d4e7e7").rotation.x = .71
		jaws.append(finger)
	var ring := TorusMesh.new()
	ring.inner_radius = .075
	ring.outer_radius = .105
	reticle = MeshInstance3D.new()
	reticle.mesh = ring
	reticle.material_override = Art.material("ffde8a")
	machine.add_child(reticle)

func glass(at: Vector3, size_: Vector3) -> void:
	var pane := Art.box(machine,at,size_,"c6dbf9")
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish := StandardMaterial3D.new()
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.albedo_color = Color(.61,.76,.95,.09)
	finish.roughness = .15
	pane.material_override = finish

func point_on_bed(at: Vector2) -> Vector2:
	var pixels := at*Vector2(viewport.size)/size
	var ray := camera.project_ray_normal(pixels)
	var start := camera.project_ray_origin(pixels)
	var point: Vector3 = Plane(Vector3.UP,PLUSH_Y).intersects_ray(start,ray)
	return Plush.BED.position+Vector2((point.x+1.67)/3.34,(point.z+.97)/1.94)*Plush.BED.size

func world_at(at: Vector2) -> Vector3:
	var unit := (at-Plush.BED.position)/Plush.BED.size
	return Vector3(lerpf(-1.67,1.67,unit.x),FLOOR_Y,lerpf(-.97,.97,unit.y))

func toy_rest(at: Vector2) -> Vector3:
	var point := world_at(at)
	point.y = PLUSH_Y
	return point

func pose(at: Vector2, depth: float, closed: bool, caught: int, falling := -1.0, delivered := false) -> void:
	var point := world_at(at)
	crossbar.position.z = point.z
	carriage.position = Vector3(point.x,RAIL_Y,point.z)
	grip.position = Vector3(point.x,lerpf(HOOK_Y,REACH_Y,depth),point.z)
	cable.position = (grip.position+carriage.position)*.5
	cable.scale = Vector3(.026,carriage.position.y-grip.position.y,.026)
	reticle.position = point+Vector3.UP*.019
	for jaw in jaws:
		jaw.rotation.x = -.38 if closed else -.80
	for index in toys.size():
		var prize_at: Vector2 = moved_toys.get(index,Plush.PRIZES[index][1])
		var rest := toy_rest(prize_at)
		var toy := toys[index]
		if index != caught:
			toy.position = rest
		elif falling >= 0.0:
			var landing := rest
			if delivered:
				landing.y = -.32
			toy.position = (grip.position-Vector3.UP*.30).lerp(landing,falling*falling)
		else:
			toy.position = grip.position-Vector3.UP*.30
