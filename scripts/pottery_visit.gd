extends RefCounted

const Bins = preload("res://scripts/bin_art.gd")
const Art = preload("res://scripts/toy_art.gd")
const F = preload("res://scripts/facilities.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const SHAPES := ["pot","vase","cup","plate","capybara statue"]
# Radius and height, from the underside through the rim to the centre of the well.
const CERAMIC_PROFILES := {
	"plate": [Vector2(0,.011),Vector2(.069,.011),Vector2(.075,.003),Vector2(.083,.003),
		Vector2(.087,.014),Vector2(.102,.019),Vector2(.124,.029),Vector2(.151,.043),
		Vector2(.157,.049),Vector2(.154,.054),Vector2(.147,.055),Vector2(.142,.053),
		Vector2(.128,.047),Vector2(.111,.038),Vector2(.109,.037),Vector2(.101,.031),
		Vector2(.086,.026),Vector2(.067,.024),Vector2(0,.024)],
	"cup": [Vector2(0,.005),Vector2(.040,.005),Vector2(.047,.011),Vector2(.049,.021),
		Vector2(.048,.024),Vector2(.061,.045),Vector2(.068,.076),Vector2(.071,.115),
		Vector2(.073,.143),Vector2(.072,.148),Vector2(.065,.148),Vector2(.062,.142),
		Vector2(.060,.112),Vector2(.056,.077),Vector2(.046,.043),Vector2(.033,.029),Vector2(0,.027)],
	"pot": [Vector2(0,.004),Vector2(.066,.004),Vector2(.077,.011),Vector2(.088,.025),
		Vector2(.108,.050),Vector2(.117,.092),Vector2(.112,.131),Vector2(.099,.151),
		Vector2(.090,.160),Vector2(.096,.167),Vector2(.097,.179),Vector2(.091,.184),
		Vector2(.076,.183),Vector2(.073,.176),Vector2(.077,.153),Vector2(.085,.125),
		Vector2(.092,.086),Vector2(.084,.050),Vector2(.053,.023),Vector2(0,.022)],
	"vase": [Vector2(0,.004),Vector2(.053,.004),Vector2(.061,.011),Vector2(.063,.028),
		Vector2(.082,.051),Vector2(.096,.091),Vector2(.097,.128),Vector2(.084,.158),
		Vector2(.063,.179),Vector2(.044,.205),Vector2(.040,.245),Vector2(.050,.263),
		Vector2(.048,.270),Vector2(.039,.272),Vector2(.034,.266),Vector2(.031,.242),
		Vector2(.032,.204),Vector2(.045,.174),Vector2(.067,.144),Vector2(.074,.100),
		Vector2(.060,.052),Vector2(.034,.023),Vector2(0,.022)],
}
const ATTEMPT_SECONDS := 1.55
const HOLD := Vector3(0,.64,.45)
enum Step { WAIT_CLAY, PICK_UP, SHAPE, WAIT_KILN, FIRE, WAIT_BIN, DISCARD, WAIT_DELIVERY, DELIVER, COLLECT_SHELVED }

var step := Step.WAIT_CLAY
var failures := 0
var shape := ""
var wheel: Dictionary
var elapsed := 0.0
var prop: Node3D
var clay_stock: Node3D
var door: Node3D
var destination := ""
var destination_site := ""
var orders: Array = []
var outcome := ""

func _init(target: Dictionary) -> void:
	wheel = target
	if not wheel.is_empty():
		failures = randi_range(2,5)
		shape = SHAPES.pick_random()

func begin_pickup(routine) -> bool:
	var home = routine.home
	var pending: Array = home.leisure.pottery_orders.get(routine.resident.resident_id,[])
	for entry: Dictionary in pending:
		if home.closed_shops.has(entry.studio):
			continue
		var shelf: Dictionary = home.leisure.pottery_shelf(entry)
		if shelf.is_empty() or home.service_slot_taken(routine.resident,shelf,F.POTTERY):
			continue
		if closest_counter(routine,Editor.center(shelf.at)).is_empty():
			continue
		if go(routine,shelf,Step.COLLECT_SHELVED,"Returning to the pottery shelf"):
			orders = pending.filter(func(dish: Dictionary):
				return dish.studio == entry.studio and home.leisure.pottery_shelf(dish).get("key") == shelf.key)
			shape = entry.shape
			return true
	return false

func tick(routine, delta: float) -> void:
	var home = routine.home
	routine.resident.visual_base.position.y = home.editor.walking_rise(routine.resident.position)
	if not destination_site.is_empty() and not home.leisure.pottery_counter_open(destination_site):
		if orders.is_empty():
			carry(routine.resident)
			stage_on_shelf(routine)
		else:
			routine.finish(false)
		return
	if not routine.waypoints.is_empty() and routine.walk_route(delta):
		if is_instance_valid(prop):
			hold_pottery(routine.resident)
		return
	var resident: CharacterBody3D = routine.resident
	resident.walk(Vector3.ZERO,delta)
	var room = home.graph.structure_rooms.get(routine.visit_id)
	var fixture: Node3D = home.editor.nodes[routine.slot.key]
	var toward := Editor.center(routine.slot.face)-resident.position
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	elapsed += delta
	match step:
		Step.WAIT_CLAY:
			if not go_to_fixture(routine,room,"Pottery worktable",Step.PICK_UP,"Going to the clay box"):
				routine.message = "Waiting to collect clay"
		Step.PICK_UP:
			routine.message = "Taking clay from the box"
			if not is_instance_valid(prop):
				clay_stock = fixture.get_node("ClayBox/ClayPickup")
				clay_stock.hide()
				make_prop(resident.visual,"clay")
			var lift := smoothstep(.18,.78,elapsed)
			prop.position = resident.visual.to_local(clay_stock.global_position).lerp(HOLD,lift)
			prop.scale = Vector3.ONE * lerpf(.65,1.0,lift)
			hold_pottery(resident)
			if elapsed >= .85:
				clay_stock.show()
				clay_stock = null
				if not go(routine,wheel,Step.SHAPE,"Carrying clay to the wheel"):
					routine.finish(false)
		Step.SHAPE:
			shape_clay(routine,fixture,delta)
		Step.WAIT_KILN:
			hold_pottery(resident)
			if not go_to_fixture(routine,room,"Kiln",Step.FIRE,"Carrying the %s to the kiln" % shape):
				routine.message = "Waiting for the kiln"
		Step.FIRE:
			fire(routine,fixture)
		Step.WAIT_BIN:
			hold_pottery(resident)
			if not go_to_fixture(routine,room,F.CINEMA_BIN,Step.DISCARD,"Carrying the shards to the bin"):
				if room.service_slots.get(F.CINEMA_BIN,[]).is_empty():
					go_to_fixture(routine,room,"Pottery worktable",Step.DISCARD,"Carrying the shards to the bin")
				else:
					routine.message = "Waiting to use the bin"
		Step.WAIT_DELIVERY:
			hold_pottery(resident)
			start_delivery(routine)
		Step.DISCARD, Step.DELIVER:
			drop(routine,fixture)
		Step.COLLECT_SHELVED:
			collect_shelved(routine,fixture)

func go(routine, target: Dictionary, next: Step, message: String) -> bool:
	if not routine.route_to_slot(target,message):
		return false
	step = next
	elapsed = 0.0
	return true

func go_to_fixture(routine, room, kind: String, next: Step, message: String) -> bool:
	var options: Array = room.service_slots.get(kind,[])
	for target: Dictionary in options:
		if options.size() > 1 and target.at == room.work_slot.get("at"):
			continue
		if not routine.home.service_slot_taken(routine.resident,target,F.POTTERY) and go(routine,target,next,message):
			return true
	return false

func hold_pottery(resident: CharacterBody3D, height := .015) -> void:
	if not is_instance_valid(prop): return
	var width := .24 if orders.size() > 1 else (.16 if shape == "plate" else .12)
	for paw: Node3D in resident.arms:
		var edge: Vector3 = resident.visual.global_basis.x*signf(paw.position.x)*width
		resident.pose_reaching_paw(paw,prop.global_position+edge+Vector3.UP*height,1.0,2.65)

func pose_paws(resident: CharacterBody3D, pitch: float) -> void:
	for arm: Node3D in resident.arms:
		arm.rotation.x = pitch

func shape_clay(routine, fixture: Node3D, delta: float) -> void:
	var wheel_top: Node3D = fixture.get_node("Turntable")
	var resident: CharacterBody3D = routine.resident
	var clay_at := wheel_top.to_global(Vector3.UP*.046)
	if elapsed < .47:
		prop.global_position = resident.visual.to_global(HOLD).lerp(clay_at,smoothstep(.03,.46,elapsed))
		hold_pottery(resident)
		return
	var shaping := elapsed-.47
	var attempt := floori(shaping/ATTEMPT_SECONDS)
	var phase := fposmod(shaping,ATTEMPT_SECONDS)/ATTEMPT_SECONDS
	if attempt >= failures and prop.name != &"FinishedShape":
		make_prop(wheel_top,shape)
		prop.name = "FinishedShape"
		prop.position = Vector3.UP*.046
	if attempt > failures:
		var lift := smoothstep(0.0,.48,shaping-(failures+1)*ATTEMPT_SECONDS)
		prop.global_position = clay_at.lerp(resident.visual.to_global(HOLD),lift)
		hold_pottery(resident)
		if lift < 1.0: return
		carry(resident)
		step = Step.WAIT_KILN
		return
	if prop.get_parent() != wheel_top:
		prop.reparent(wheel_top,false)
		prop.position = Vector3.UP*.046
	wheel_top.rotation.y += delta*6.0
	resident.head_joint.rotation.x += .22
	hold_pottery(resident,.015+.027*sin(phase*PI))
	if attempt < failures:
		var rise := smoothstep(.02,.57,phase)
		var slump := smoothstep(.57,.83,phase)
		prop.scale = Vector3(lerpf(1.0,.77,rise)+slump*.70,1.0+rise*.83-slump*1.24,1.0)
		prop.rotation.z = sin(phase*18.0)*.42*slump
		routine.message = ("The clay collapsed! " if phase >= .65 else "Shaping the clay ") + "(%d/%d)" % [attempt+1,failures]
	else:
		prop.scale = Vector3.ONE * lerpf(.7,1.0,smoothstep(0.0,.65,phase))
		routine.message = "Made a " + shape

func fire(routine, kiln: Node3D) -> void:
	var resident: CharacterBody3D = routine.resident
	var shelf: Node3D = kiln.get_node("KilnShelf")
	var dishes := shape in ["cup","plate"]
	door = kiln.get_node("KilnDoor")
	var glow: Node3D = door.get_node("KilnGlow")
	door.rotation.y = -1.4*maxf(smoothstep(.0,.18,elapsed)*(1.0-smoothstep(.78,1.14,elapsed)),smoothstep(3.45,3.79,elapsed))
	glow.visible = elapsed >= 1.08 and elapsed < 3.55
	if elapsed < .77:
		routine.message = "Loading the %s into the kiln" % shape
		prop.position = HOLD.lerp(resident.visual.to_local(shelf.global_position),smoothstep(.13,.77,elapsed))
		hold_pottery(resident)
		return
	if prop.get_parent() == resident.visual:
		prop.reparent(shelf,false)
		prop.position = Vector3.ZERO
		prop.rotation = Vector3.ZERO
		prop.scale = Vector3.ONE
	if elapsed < 3.79:
		for arm: Node3D in resident.arms:
			arm.basis = Basis.IDENTITY
		pose_paws(resident,-.15)
		routine.message = "Firing the " + shape
		return
	if prop.name != &"FiredPottery":
		make_prop(shelf,shape if dishes else "shards",true)
		prop.name = "FiredPottery"
	routine.message = ("The %s is fired" if dishes else "The %s exploded in the kiln!") % shape
	if not dishes:
		var burst := smoothstep(3.79,4.25,elapsed)
		var flinch := sin(burst*PI)
		resident.head_joint.rotation.x -= .35*flinch
		pose_paws(resident,-1.35*flinch)
		for i in prop.get_child_count():
			var shard: Node3D = prop.get_child(i)
			var angle := i*TAU/prop.get_child_count()
			shard.position = Vector3(cos(angle)*burst*.34,flinch*.34,.07+sin(angle)*burst*.15)
			shard.rotation.z = angle+burst*3.0
	if elapsed < 4.48: return
	var withdraw := smoothstep(4.48,5.04,elapsed)
	prop.global_position = shelf.global_position.lerp(resident.visual.to_global(HOLD),withdraw)
	hold_pottery(resident)
	door.rotation.y = -1.4*(1.0-smoothstep(4.94,5.18,elapsed))
	if elapsed < 5.18: return
	close_kiln()
	if dishes:
		carry(resident)
		step = Step.WAIT_DELIVERY
		start_delivery(routine)
	else:
		make_prop(resident.visual,"shards")
		prop.position = HOLD
		step = Step.WAIT_BIN

func closest_counter(routine, origin: Vector3) -> Dictionary:
	var home = routine.home
	var best := INF
	var counter := {}
	for id: String in home.graph.structure_rooms:
		var type: String = home.facility_type(id)
		if type not in [F.CAFE,F.RESTAURANT,F.SUSHI] or not home.leisure.pottery_counter_open(id):
			continue
		var worker: CharacterBody3D = home.facility_worker(id)
		if not home.leisure.pottery_dropoff(id).is_empty():
			continue
		if home.routines.values().any(func(other):
			return other != routine and other.pottery != null and other.pottery.destination_site == id):
			continue
		var room = home.graph.structure_rooms[id]
		var tables: Array = room.service_slots.get(F.SERVICE_COUNTER,[])
		if type == F.CAFE:
			tables = [room.cafe_counter]
		elif type == F.SUSHI:
			tables = room.service_slots.get(F.TRACK[0],[]) + room.service_slots.get(F.TRACK[1],[])
		for target: Dictionary in tables:
			if target.is_empty():
				continue
			var route = routine.route_between(origin,Editor.center(target.at))
			if route.is_empty():
				continue
			var distance: float = home.walk_seconds(origin,route)
			if distance < best:
				var staff: Dictionary = room.work_slot if type == F.CAFE else target
				if type != F.CAFE:
					for side: Dictionary in tables:
						if side.key == target.key and side.at != target.at:
							staff = side
							if side.at-target.face == target.face-target.at:
								break
				var start: Vector3 = worker.sit_anchor if worker.sitting else worker.position
				if home.town_route(start,Editor.center(staff.at),worker).is_empty():
					continue
				best = distance
				counter = target.merged({"site":id,"venue":type,"staff":staff})
	return counter

func route_to_counter(routine) -> bool:
	var counter := closest_counter(routine,routine.resident.position)
	var load := "pottery tray" if orders.size() > 1 else shape
	if counter.is_empty() or not go(routine,counter,Step.DELIVER,"Taking the %s to the %s" % [load,counter.venue]):
		return false
	destination = counter.venue
	destination_site = counter.site
	return true

func start_delivery(routine) -> void:
	if route_to_counter(routine):
		return
	stage_on_shelf(routine)

func stage_on_shelf(routine) -> void:
	destination = ""
	destination_site = ""
	step = Step.WAIT_DELIVERY
	routine.waypoints.clear()
	var studio = routine.home.graph.structure_rooms[routine.visit_id]
	if not go_to_fixture(routine,studio,"Pottery shelf",Step.DELIVER,"Taking the %s to the pottery shelf" % shape):
		routine.message = "Waiting to set down the " + shape

static func shelf_position(kind: String, index := 0) -> Vector3:
	return Vector3(-.17 if kind == "cup" else .13,[.52,.86,.19][index],.075)

func collect_shelved(routine, fixture: Node3D) -> void:
	var resident: CharacterBody3D = routine.resident
	var home = routine.home
	if not is_instance_valid(prop):
		if closest_counter(routine,resident.position).is_empty():
			routine.finish(false)
			return
		home.leisure.pottery_pickups[resident.resident_id] = orders
		home.leisure.sync_pottery()
		if orders.size() > 1:
			make_delivery_tray(resident.visual)
		else:
			make_prop(resident.visual,shape,true)
	var load := "dishes" if orders.size() > 1 else shape
	routine.message = "Picking up the %s from the pottery shelf" % load
	var lift := smoothstep(.14,.85,elapsed)
	var source := Vector3(0,.52,.12) if orders.size() > 1 else shelf_position(shape)
	prop.position = resident.visual.to_local(fixture.to_global(source)).lerp(HOLD,lift)
	hold_pottery(resident)
	if elapsed >= .92 and not route_to_counter(routine):
		routine.finish(false)

func make_delivery_tray(parent: Node3D) -> void:
	prop = Node3D.new()
	parent.add_child(prop)
	Art.box(prop,Vector3(0,.017,0),Vector3(.58,.034,.34),"997256")
	for side in [-1,1]:
		Art.box(prop,Vector3(side*.28,.048,0),Vector3(.019,.032,.34),"c49772")
	for kind in ["plate","cup"]:
		var count := orders.filter(func(dish: Dictionary): return dish.shape == kind).size()
		# shortcut: Show a representative stack for large batches while delivering every queued dish.
		for index in mini(count,5):
			var dish := create_prop(prop,kind,true)
			dish.name = kind.capitalize()+str(index)
			var x := -.11 if kind == "plate" else .14
			var y := .034+index*.018 if kind == "plate" else .034+floori(index*.5)*.095
			var z := 0.0 if kind == "plate" else (.077 if index%2 == 0 else -.091)
			dish.position = Vector3(x,y,z)

func drop(routine, fixture: Node3D) -> void:
	var resident: CharacterBody3D = routine.resident
	var home = routine.home
	var drop_target: Vector3
	if step == Step.DISCARD:
		var bin := fixture.get_node_or_null("BinOpening") as Node3D
		if bin == null:
			if not fixture.has_node("ShardBin"):
				var bucket := Art.disc(fixture,Vector3(.23,.85,.09),Vector3(.21,.17,.21),"3b756f")
				bucket.name = "ShardBin"
				Art.disc(fixture,Vector3(.23,.936,.09),Vector3(.18,.006,.18),"263a38")
			drop_target = fixture.to_global(Vector3(.23,.94,.09))
		else:
			drop_target = bin.global_position
		routine.message = "Putting the broken clay in the bin"
	else:
		var top := .68 if destination == F.CAFE else .7325
		var on_shelf := destination.is_empty()
		var batch := orders.size() > 1
		var toward := Editor.center(routine.slot.at)-Editor.center(routine.slot.face)
		drop_target = fixture.to_global(shelf_position(shape)) if on_shelf else fixture.global_position+Vector3.UP*top+toward.normalized()*.18
		if destination == F.CAFE:
			drop_target -= fixture.global_basis.x*.18
		routine.message = "Leaving the %s on the %s" % ["pottery tray" if batch else shape,"pottery shelf" if on_shelf else "counter"]
	var progress := smoothstep(.08,.88,elapsed)
	var reach: Vector3 = resident.visual.to_local(drop_target)
	prop.position = HOLD.lerp(reach,progress)+Vector3.UP*sin(progress*PI)*.13
	hold_pottery(resident)
	if elapsed < .92:
		return
	if step == Step.DELIVER and destination.is_empty():
		routine.home.leisure.stage_pottery(resident,routine.visit_id,routine.slot.key,shape)
		outcome = "Left the %s on the pottery shelf" % shape
	elif step == Step.DELIVER:
		var batch := orders.size() > 1
		prop.reparent(fixture)
		prop.name = "PotteryTray" if batch else "Pottery" + shape.capitalize()
		prop.global_position = drop_target
		prop.global_rotation = fixture.global_rotation
		home.leisure.pottery_dropoffs[destination_site] = {
			"prop":prop,"staff":routine.slot.staff,"courier":resident,"rest":prop.position,"elapsed":0.0}
		prop = null
		outcome = ("Delivered %d dishes to the %s" % [orders.size(),destination] if orders.size() > 1
			else "Delivered a %s to the %s" % [shape,destination])
	else:
		if fixture.has_node("BinOpening"):
			Bins.open(fixture)
		home.recycling.record_waste(home.recycling.property_ids.get(home.graph.structure_rooms[routine.visit_id],""))
		outcome = "The %s exploded. The shards are in the bin." % shape
	routine.finish(true)
	if (not destination_site.is_empty() and routine.queue.is_empty()
			and home.facility_worker(destination_site) != resident):
		var exit = home.workplace_exit(destination_site,resident)
		if exit is Vector3:
			routine.route_to(exit,outcome)

func carry(resident: CharacterBody3D) -> void:
	prop.reparent(resident.visual,false)
	prop.position = HOLD
	prop.rotation = Vector3.ZERO
	prop.scale = Vector3.ONE

func make_prop(parent: Node3D, kind: String, fired := false) -> void:
	clear_prop()
	prop = create_prop(parent,kind,fired)

static func create_prop(parent: Node3D, kind: String, fired: bool) -> Node3D:
	var prop := Node3D.new()
	parent.add_child(prop)
	var clay := ("f5cd9b" if kind == "plate" else "7ebdba") if fired and kind != "shards" else "c98267"
	match kind:
		"clay":
			Art.oval(prop,Vector3(0,.067,0),Vector3(.23,.17,.20),clay)
		"plate","pot","vase","cup":
			sculpt_ceramic(prop,kind,fired)
			if kind == "cup":
				var loop := TorusMesh.new()
				loop.inner_radius = .027
				loop.outer_radius = .047
				Art.piece(prop,loop,Vector3(.085,.087,0),Vector3(.92,1.11,1),clay).rotation.x = PI/2
		"capybara statue":
			Art.oval(prop,Vector3(0,.012,.004),Vector3(.209,.024,.323),"a86856")
			Art.oval(prop,Vector3(0,.10,-.025),Vector3(.15,.17,.23),clay)
			Art.oval(prop,Vector3(0,.165,.068),Vector3(.125,.138,.13),clay)
			Art.oval(prop,Vector3(0,.135,.127),Vector3(.115,.074,.10),clay)
			for side in [-1,1]:
				Art.oval(prop,Vector3(side*.048,.233,.046),Vector3(.036,.045,.024),clay)
				Art.oval(prop,Vector3(side*.048,.237,.056),Vector3(.019,.027,.012),"a25f50")
				Art.oval(prop,Vector3(side*.054,.167,.098),Vector3(.014,.018,.014),"774c42")
				Art.oval(prop,Vector3(side*.021,.148,.169),Vector3(.02,.011,.009),"885149")
				for z in [-.082,.048]:
					Art.oval(prop,Vector3(side*.047,.029,z),Vector3(.057,.059,.065),clay)
		"shards":
			for i in 7:
				var angle := i*TAU/7.0
				var shard := Art.box(prop,Vector3(cos(angle)*.07,.026,sin(angle)*.06),Vector3(.047,.031,.061),clay)
				shard.rotation = Vector3(angle*.5,angle,angle*.3)

	return prop

static func sculpt_ceramic(parent: Node3D, kind: String, fired: bool) -> void:
	const SEGMENTS := 48
	var profile: Array = CERAMIC_PROFILES[kind]
	var ceramic := SurfaceTool.new()
	ceramic.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in profile.size():
		var point: Vector2 = profile[row]
		var before: Vector2 = profile[maxi(0,row-1)]
		var after: Vector2 = profile[mini(row+1,profile.size()-1)]
		var tangent := (after-before).normalized()
		var paint := Color("cd856d").lerp(Color("985746"),.24 if tangent.x < 0 else 0.0)
		if fired and kind == "plate":
			paint = Color("266477") if row in [9,10,13,14] else Color("fff0d6")
		elif fired:
			paint = Color("a8d8d2") if row in [8,9,10,11] else Color("59a69e")
		for i in SEGMENTS:
			var angle := i*TAU/SEGMENTS
			var radial := Vector3(sin(angle),0,cos(angle))
			ceramic.set_color(paint)
			ceramic.set_normal((radial*tangent.y-Vector3.UP*tangent.x).normalized())
			ceramic.add_vertex(radial*point.x+Vector3.UP*point.y)
	for row in profile.size()-1:
		for i in SEGMENTS:
			var at := row*SEGMENTS+i
			var next := row*SEGMENTS+(i+1)%SEGMENTS
			if profile[row].x > 0:
				for index in [at,at+SEGMENTS,next]:
					ceramic.add_index(index)
			if profile[row+1].x > 0:
				for index in [next,at+SEGMENTS,next+SEGMENTS]:
					ceramic.add_index(index)
	var mesh := Art.piece(parent,ceramic.commit(),Vector3.ZERO,Vector3.ONE,"ffffff")
	mesh.name = "Ceramic"
	var glaze := StandardMaterial3D.new()
	glaze.vertex_color_use_as_albedo = true
	glaze.vertex_color_is_srgb = true
	glaze.roughness = .34 if fired else .86
	mesh.material_override = glaze

func close_kiln() -> void:
	if is_instance_valid(door):
		door.rotation.y = 0.0
		door.get_node("KilnGlow").hide()
	door = null

func clear_prop() -> void:
	if is_instance_valid(prop):
		prop.hide()
		prop.queue_free()
	prop = null

func stop() -> void:
	if is_instance_valid(clay_stock):
		clay_stock.show()
	close_kiln()
	clear_prop()
