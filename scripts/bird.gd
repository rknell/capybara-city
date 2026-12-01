extends Node3D

const Art = preload("res://scripts/toy_art.gd")
const PERCHES := {
	"Tree": Vector3(0,1.795,0),
	"Cherry blossom": Vector3(-.05,1.905,-.11),
	"Pine tree": Vector3(0,1.785,0),
	"Orange tree": Vector3(.17,1.66,-.12),
	"Bench": Vector3(.4,.69,-.22),
	"Clipped hedge": Vector3(0,.38,0),
	"Garden lantern": Vector3(0,.90,0),
	"Capybara statue": Vector3(0,.63,.10),
	"Tiered fountain": Vector3(0,.605,.195),
	"Mosaic fountain": Vector3(.23,.212,.34),
	"Lily fountain": Vector3(0,.185,.35),
	"Bamboo fountain": Vector3(0,.575,-.20),
}
const ENTRANCE := Vector3(0,.655,.13)
const OUTSIDE := Vector3(0,.99,.58)
const TREE_FLIGHT_SCALE := 1.45
enum Phase { NESTING, LEAVING, FLYING, PERCHING, RETURNING, ENTERING }

var index := 0
var perches: Dictionary[Node3D, Vector3]
var target: WeakRef
var last_perch: Node3D
var phase := Phase.NESTING
var elapsed := 0.0
var duration := 0.0
var origin := Vector3.ZERO
var destination := Vector3.ZERO
var arc_height := 0.0
var wings: Array[Node3D] = []
var flight_allowed := true
var tree_escape := false
var twig: Node3D
var trips := 0

func _ready() -> void:
	var plumage := "477f9a" if index == 0 else "b96e49"
	Art.oval(self,Vector3(0,.08,0),Vector3(.17,.18,.23),plumage)
	Art.oval(self,Vector3(0,.074,.05),Vector3(.14,.145,.16),"f4dcad")
	Art.oval(self,Vector3(0,.17,.079),Vector3(.145,.143,.145),plumage)
	Art.oval(self,Vector3(0,.153,.155),Vector3(.045,.037,.071),"edac57")
	twig = Node3D.new()
	twig.name = "NestTwig"
	twig.position = Vector3(0,.146,.185)
	add_child(twig)
	Art.box(twig,Vector3.ZERO,Vector3(.19,.014,.017),"8d674e").rotation.z = .16
	Art.box(twig,Vector3(.053,.018,0),Vector3(.091,.011,.014),"9d7952").rotation.z = .52
	twig.hide()
	var tail := Art.oval(self,Vector3(0,.095,-.121),Vector3(.093,.039,.16),plumage)
	tail.rotation.x = .28
	for side in [-1,1]:
		Art.oval(self,Vector3(side*.058,.188,.114),Vector3(.027,.030,.022),"343141")
		Art.oval(self,Vector3(side*.034,.014,.028),Vector3(.029,.026,.06),"ae774d")
		var wing := Node3D.new()
		wing.position = Vector3(side*.056,.105,-.025)
		add_child(wing)
		var feathers := Art.oval(wing,Vector3(side*.075,0,-.035),Vector3(.176,.040,.116),plumage)
		feathers.rotation.y = side*.32
		wings.append(wing)
	rest_at_home(1.0+index*2.1+randf_range(0,.6))

func _process(delta: float) -> void:
	if phase == Phase.NESTING and not flight_allowed:
		return
	if target != null:
		var perch := target.get_ref() as Node3D
		if perch == null or not perches.has(perch) or not perch.is_visible_in_tree():
			return_home()
	elapsed += delta
	if phase not in [Phase.NESTING,Phase.PERCHING]:
		var progress := minf(elapsed/duration,1.0)
		var at := origin.lerp(destination,progress)
		at.y += arc_height*sin(PI*progress)
		position = at
		if tree_escape:
			scale = Vector3.ONE*lerpf(TREE_FLIGHT_SCALE,.05,smoothstep(.65,1.0,progress))
		elif phase == Phase.LEAVING:
			scale = Vector3.ONE*lerpf(.30,1.0,progress)
		elif phase == Phase.ENTERING:
			scale = Vector3.ONE*lerpf(1.0,.30,progress)
		pose_wings(sin(elapsed*TAU*8.0)*.75)
	if elapsed < duration:
		return
	if tree_escape:
		queue_free()
		return
	match phase:
		Phase.NESTING:
			show()
			fly_to(Phase.LEAVING,OUTSIDE,.36,.06)
		Phase.LEAVING:
			visit_perch()
		Phase.FLYING:
			if target != null:
				phase = Phase.PERCHING
				elapsed = 0.0
				duration = randf_range(1.8,3.0)
				pose_wings(-1.24)
			else:
				return_home()
		Phase.PERCHING:
			return_home()
		Phase.RETURNING:
			fly_to(Phase.ENTERING,ENTRANCE,.40,.04)
		Phase.ENTERING:
			rest_at_home(randf_range(1.6,3.7))

func flee_tree(direction: Vector3) -> void:
	tree_escape = true
	position = Vector3(0,1.41,0)
	scale = Vector3.ONE*TREE_FLIGHT_SCALE
	show()
	fly_to(Phase.FLYING,position+direction*3.8+Vector3.UP*1.8,1.25,.35)

func set_flight_allowed(allowed: bool) -> void:
	if flight_allowed == allowed:
		return
	flight_allowed = allowed
	if allowed and phase == Phase.NESTING:
		elapsed = 0.0
		duration = .12+index*.42
	elif not allowed and phase in [Phase.LEAVING,Phase.FLYING,Phase.PERCHING]:
		return_home()

func visit_perch() -> void:
	var house := get_parent_node_3d()
	var nearby: Array[Node3D] = []
	var closest: Node3D
	var closest_distance := INF
	for perch: Node3D in perches:
		if not perch.is_visible_in_tree():
			continue
		var distance := house.global_position.distance_to(perch.global_position)
		if distance < closest_distance:
			closest = perch
			closest_distance = distance
		if distance <= 12.0:
			nearby.append(perch)
	if nearby.size() > 1 and is_instance_valid(last_perch):
		nearby.erase(last_perch)
	var perch: Node3D = nearby.pick_random() if not nearby.is_empty() else closest
	last_perch = perch
	var landing := Vector3((index*2-1)*1.4,1.6,2.2)
	if perch != null:
		target = weakref(perch)
		var spot := perches[perch]+Vector3.RIGHT*(index*2-1)*.07
		landing = house.to_local(perch.to_global(spot))
	commute(Phase.FLYING,landing)

func return_home() -> void:
	if phase == Phase.PERCHING:
		trips += 1
		twig.visible = trips%3 == 1
	target = null
	commute(Phase.RETURNING,OUTSIDE)

func commute(next: Phase, at: Vector3) -> void:
	var distance := position.distance_to(at)
	fly_to(next,at,clampf(distance/3.5,1.05,18.0),clampf(distance*.24,.75,3.5))

func fly_to(next: Phase, at: Vector3, seconds: float, lift: float) -> void:
	phase = next
	elapsed = 0.0
	duration = seconds
	origin = position
	destination = at
	arc_height = lift
	var heading := at-position
	if Vector2(heading.x,heading.z).length_squared() > .0001:
		rotation.y = atan2(heading.x,heading.z)

func pose_wings(angle: float) -> void:
	wings[0].rotation.z = -angle
	wings[1].rotation.z = angle

func rest_at_home(seconds: float) -> void:
	twig.hide()
	hide()
	position = ENTRANCE
	scale = Vector3.ONE*.30
	phase = Phase.NESTING
	elapsed = 0.0
	duration = seconds
