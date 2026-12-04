extends RefCounted

const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Editor.Facilities
const Art = preload("res://scripts/toy_art.gd")
const ClothesVisit = preload("res://scripts/clothes_visit.gd")
const SWIM_SECONDS := 7.0
const CHANGE_SECONDS := 1.5
const DRY_SECONDS := 2.0
const STEP_IN_SECONDS := .85
const MAX_SWIM_TILES := 4

enum Stage { TO_BOOTH, CHANGE_IN, TO_POOL, ENTER, SWIM, EXIT, TO_TOWEL, DRY, RETURN_TO_BOOTH, CHANGE_OUT, DONE }

var stage := Stage.TO_BOOTH
var elapsed := 0.0
var booth := {}
var changing_door: Node3D
var rack := {}
var swim_tiles: Array[Vector2i] = []
var towel_roll: Node3D
var camera_stage := -1
var camera_angle := 0.0
var cloth: Node3D
var wake: MeshInstance3D

func place(routine, kind: String) -> Dictionary:
	var room = routine.home.graph.structure_rooms[routine.visit_id]
	var bank := Editor.center(routine.slot.at)
	var best := {}
	var distance := INF
	for option: Dictionary in room.service_slots.get(kind,[]):
		var at := Editor.center(option.at)
		if routine.route_between(bank,at).is_empty() or routine.route_between(routine.resident.position,at).is_empty():
			continue
		var cost: float = routine.resident.position.distance_squared_to(at)
		var partner = routine.home.routines.get(routine.outing_partner)
		if partner != null and partner.springs != null:
			var other: Dictionary = partner.springs.booth if kind == Facilities.FITTING_BOOTH else partner.springs.rack
			if option.at == other.get("at"):
				cost += 100.0
		if cost < distance:
			distance = cost
			best = option
	return best

func travel(routine, next: Stage, tile: Vector2i, caption: String) -> void:
	stage = next
	elapsed = 0.0
	if not routine.route_to(Editor.center(tile),caption):
		routine.finish(false)

func still_valid(routine) -> bool:
	if not routine.home.can_visit(routine.visit_id,routine.resident):
		return false
	var room = routine.home.graph.structure_rooms[routine.visit_id]
	var pool: Dictionary = routine.slot.duplicate()
	pool.erase("activity")
	if (pool not in room.service_slots.get(Facilities.WARM_POOL,[])
			or not booth.is_empty() and booth not in room.service_slots.get(Facilities.FITTING_BOOTH,[])
			or not rack.is_empty() and rack not in room.service_slots.get(Facilities.TOWEL_RACK,[])):
		return false
	for index in range(1,swim_tiles.size()):
		if not can_swim_to(routine,swim_tiles[index-1],swim_tiles[index]):
			return false
	return true

func can_swim_to(routine, from: Vector2i, tile: Vector2i) -> bool:
	var graph = routine.home.graph
	var room = graph.structure_rooms[routine.visit_id]
	return (room.cells.has(tile) and graph.surface(tile) == Facilities.WARM_POOL
		and not graph.pieces.has(Editor.edge_key(from,tile)))

func plan_swim(routine) -> void:
	var entry: Vector2i = routine.slot.face
	var reserved := {}
	for other in routine.home.routines.values():
		if other == routine or other.visit_id != routine.visit_id or other.slot.is_empty():
			continue
		reserved[other.slot.face] = true
		if other.springs != null:
			for tile: Vector2i in other.springs.swim_tiles:
				reserved[tile] = true
	swim_tiles = [entry]
	while swim_tiles.size() < MAX_SWIM_TILES:
		var from: Vector2i = swim_tiles.back()
		var options: Array[Vector2i] = []
		for step: Vector2i in Editor.STEPS:
			var next := from+step
			if not reserved.has(next) and next not in swim_tiles and can_swim_to(routine,from,next):
				options.append(next)
		if options.is_empty():
			break
		swim_tiles.append(options.pick_random())
	if swim_tiles.size() > 2 and Vector2(swim_tiles.back()-entry).length_squared() == 1.0 and can_swim_to(routine,swim_tiles.back(),entry):
		swim_tiles.append(entry)
	else:
		for index in range(swim_tiles.size()-2,-1,-1):
			swim_tiles.append(swim_tiles[index])

func face(routine, at: Vector3, delta: float) -> void:
	var toward: Vector3 = at-routine.resident.position
	if toward.length_squared() > .001:
		var visual: Node3D = routine.resident.visual
		visual.rotation.y = lerp_angle(visual.rotation.y,atan2(toward.x,toward.z),minf(1.0,delta*9.0))

func pose_water(routine, depth: float, time: float) -> void:
	var resident = routine.resident
	resident.visual.position.y = (-.83 + .027*sin(time*6.0))*resident.visual.scale.y*depth
	resident.body.rotation.x = .14*depth
	for i in 2:
		var stroke := sin(time*8.0 + i*PI)
		resident.arms[i].rotation.x = lerpf(-.18,-.72+.48*stroke,depth)
		resident.arms[i].rotation.z = (i*2-1)*(.28+.16*stroke)*depth
		resident.arms[i].rotation.y = (i*2-1)*.28*cos(time*8.0+i*PI)*depth
		resident.legs[i].rotation.x = (-.36+.26*stroke)*depth
	resident.head_joint.rotation.y += .14*sin(time*4.0)*depth
	wake.visible = depth > .58
	var pulse := fposmod(time*1.15,1.0)
	wake.scale = Vector3.ONE*(.74+.4*pulse)
	wake.transparency = .3+.68*pulse

func begin_cloth(routine) -> void:
	cloth = Art.box(routine.resident.visual,Vector3.ZERO,Vector3(.54,.34,.036),"fff0dc")
	var shelf: Node3D = routine.home.editor.nodes[rack.key]
	var distance := INF
	for roll: Node3D in shelf.get_children():
		if not roll.is_in_group("spring_towels") or not roll.visible: continue
		var reach: float = roll.global_position.distance_to(routine.mouth_position())
		if reach < distance:
			distance = reach
			towel_roll = roll
	if is_instance_valid(towel_roll):
		towel_roll.hide()
		cloth.global_position = towel_roll.global_position
	for side: float in [-1.0,1.0]:
		Art.box(cloth,Vector3(0,side*.37,.52),Vector3(.99,.09,.10),"aad5c8")

func pose_cloth(routine, progress: float) -> void:
	var resident = routine.resident
	var rub := sin(elapsed*12.0)*sin(progress*PI)
	var retreat: Vector3 = -resident.visual.global_basis.z*.24*smoothstep(.14,.37,progress)*(1.0-smoothstep(.70,.91,progress))
	resident.visual.position.x = retreat.x
	resident.visual.position.z = retreat.z
	var cheek: Vector3 = routine.mouth_position()+resident.visual.global_basis*Vector3(.10*rub,.035,.092)
	var rack_at: Vector3 = towel_roll.global_position if is_instance_valid(towel_roll) else routine.home.editor.nodes[rack.key].to_global(Vector3(0,.67,.13))
	var unfold := smoothstep(.03,.31,progress)*(1.0-smoothstep(.72,.98,progress))
	var size: Vector3 = Vector3(.16,.18,.14).lerp(Vector3(.50,.28,.045),unfold)
	cloth.scale = size
	cloth.rotation.z = rub*.25
	cloth.global_position = rack_at.lerp(cheek,unfold)+Vector3.UP*.12*sin(unfold*PI)
	for paw: Node3D in resident.arms:
		var grip := cloth.to_global(Vector3(signf(paw.position.x)*.40,.20,.20))
		routine.pose_reaching_paw(paw,grip,smoothstep(.0,.12,progress)*(1.0-smoothstep(.89,1.0,progress)),2.5)
	resident.head_joint.rotation.x += .12*unfold

func remove_cloth(routine) -> void:
	if is_instance_valid(towel_roll):
		towel_roll.show()
		routine.resident.visual.position.x = 0
		routine.resident.visual.position.z = 0
	towel_roll = null
	if is_instance_valid(cloth):
		cloth.free()
		cloth = null
	for arm: Node3D in routine.resident.arms:
		arm.basis = Basis.IDENTITY

func tick(routine, delta: float) -> void:
	var resident = routine.resident
	if booth.is_empty():
		booth = place(routine,Facilities.FITTING_BOOTH)
		rack = place(routine,Facilities.TOWEL_RACK)
		if booth.is_empty() or rack.is_empty():
			routine.finish(false)
			return
		routine.home.record_visitor(routine.visit_id,resident)
		travel(routine,Stage.TO_BOOTH,booth.at,"Heading to the changing booth")
		return
	if not routine.waypoints.is_empty() and routine.walk_route(delta):
		return
	resident.walk(Vector3.ZERO,delta)
	elapsed += delta
	var bank := Editor.center(routine.slot.at)
	var water := Editor.center(routine.slot.face)
	match stage:
		Stage.TO_BOOTH, Stage.RETURN_TO_BOOTH:
			stage = Stage.CHANGE_IN if stage == Stage.TO_BOOTH else Stage.CHANGE_OUT
			routine.message = "Changing into a swimsuit" if stage == Stage.CHANGE_IN else "Changing back into clothes"
			elapsed = 0.0
		Stage.CHANGE_IN, Stage.CHANGE_OUT:
			var fixture: Node3D = routine.home.editor.nodes[booth.key]
			if changing_door == null and fixture.has_meta("springs_changing"):
				elapsed = 0.0
				return
			changing_door = fixture
			fixture.set_meta("springs_changing",true)
			var progress := clampf(elapsed/CHANGE_SECONDS,0,1)
			ClothesVisit.pose_booth(resident,fixture,progress,delta)
			if progress >= .52:
				resident.wear_swimsuit(stage == Stage.CHANGE_IN)
			if elapsed >= CHANGE_SECONDS:
				release_booth(resident)
				if stage == Stage.CHANGE_IN:
					travel(routine,Stage.TO_POOL,routine.slot.at,"Walking to the warm pool")
				else:
					stage = Stage.DONE
					routine.message = "Finished swimming"
		Stage.TO_POOL:
			resident.position = bank
			resident.sit(bank,0.0,resident.visual.rotation.y)
			var ring := TorusMesh.new()
			ring.inner_radius = .32
			ring.outer_radius = .34
			ring.rings = 24
			ring.ring_segments = 6
			wake = MeshInstance3D.new()
			wake.mesh = ring
			wake.material_override = Art.material("b8e2d8")
			wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			resident.add_child(wake)
			wake.position.y = Editor.WARM_WATER_SURFACE+.009
			wake.hide()
			stage = Stage.ENTER
			elapsed = 0.0
			routine.message = "Getting into the warm pool"
		Stage.ENTER, Stage.EXIT:
			var entering := stage == Stage.ENTER
			var progress := smoothstep(0,STEP_IN_SECONDS,elapsed)
			var wet := progress if entering else 1.0-progress
			face(routine,water if entering else bank,delta)
			resident.position = bank.lerp(water,wet)
			pose_water(routine,smoothstep(.37,1.0,wet),elapsed)
			var step := sin(PI*progress)
			resident.visual.position.y += .17*step
			resident.legs[0].rotation.x -= .66*step
			resident.legs[1].rotation.x -= .58*sin(PI*clampf((progress-.32)/.68,0.0,1.0))
			if elapsed >= STEP_IN_SECONDS:
				if entering:
					plan_swim(routine)
					stage = Stage.SWIM
					elapsed = 0.0
					routine.message = "Swimming in the hot springs"
				else:
					wake.free()
					wake = null
					resident.stand()
					remove_cloth(routine)
					travel(routine,Stage.TO_TOWEL,rack.at,"Walking to the towel rack")
		Stage.SWIM:
			var progress := clampf(elapsed/SWIM_SECONDS,0.0,1.0)
			if swim_tiles.size() > 1:
				var segment := progress*(swim_tiles.size()-1)
				var index := mini(floori(segment),swim_tiles.size()-2)
				var from := Editor.center(swim_tiles[index])
				var to := Editor.center(swim_tiles[index+1])
				resident.position = from.lerp(to,segment-index)
				face(routine,resident.position+to-from,delta)
			else:
				var angle := progress*TAU*2.0
				resident.position = water+Vector3(sin(angle),0,1.0-cos(angle))*.07
				face(routine,resident.position+Vector3(cos(angle),0,sin(angle)),delta)
			pose_water(routine,1.0,elapsed)
			if progress >= 1.0:
				stage = Stage.EXIT
				elapsed = 0.0
				swim_tiles.clear()
				routine.message = "Getting out of the warm pool"
		Stage.TO_TOWEL:
			stage = Stage.DRY
			elapsed = 0.0
			routine.message = "Toweling off"
			begin_cloth(routine)
		Stage.DRY:
			face(routine,Editor.center(rack.face),delta)
			pose_cloth(routine,clampf(elapsed/DRY_SECONDS,0,1))
			if elapsed >= DRY_SECONDS:
				remove_cloth(routine)
				travel(routine,Stage.RETURN_TO_BOOTH,booth.at,"Returning to the changing booth")
		Stage.DONE:
			var partner = routine.home.routines.get(routine.outing_partner)
			if partner == null or (partner.springs != null and partner.springs.stage == Stage.DONE):
				routine.finish(true)

func release_booth(resident) -> void:
	if is_instance_valid(changing_door):
		changing_door.remove_meta("springs_changing")
	ClothesVisit.leave_booth(resident,changing_door)
	changing_door = null

func stop(routine) -> void:
	if stage in [Stage.CHANGE_IN,Stage.CHANGE_OUT]:
		release_booth(routine.resident)
	if is_instance_valid(wake):
		wake.free()
		var resident = routine.resident
		resident.stand()
		var graph = routine.home.graph
		if not graph.nav.has_point(graph.id_at(routine.slot.at)):
			resident.position = routine.home.outdoor_spot(resident.position)
		resident.reset_physics_interpolation()
	remove_cloth(routine)
	routine.resident.wear_swimsuit(false)
