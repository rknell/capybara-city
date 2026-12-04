extends SceneTree

const Town = preload("res://scripts/town.gd")
const Bus = preload("res://scripts/town_bus.gd")
const Depot := Town.Facilities.BUS_DEPOT
const DRIVER_ID := "custom-bus-driver"

var town: Town
var failures := 0
var save_prefix := "user://town-bus-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> void:
	town = Town.new()
	town.editor.path = save_prefix+".plots"
	town.home.path = save_prefix+".home"
	town.wardrobe_save_path = save_prefix+".wardrobe"
	root.add_child(town)
	town.set_physics_process(false)

func add_road(start: Vector2i, finish: Vector2i) -> void:
	var editor := town.editor
	editor.tool = "Road"
	editor.start_road(editor.center(start))
	editor.extend_road(editor.center(finish))
	editor.commit()

func run() -> void:
	open_town()
	var editor := town.editor
	var home := town.home
	var service := home.bus
	add_road(Vector2i(-25,11),Vector2i(24,11))
	add_road(Vector2i(5,11),Vector2i(5,21))
	add_road(Vector2i(-25,-10),Vector2i(-18,-10))
	town._build_action("Build")
	town.use_structure(Depot)
	check(town.template.is_empty() and not town.hud.template_button.visible and town.category == "Shape"
		and town.build_story == 0,"the structure picker starts manual depot placement")
	check(editor.structure_template(Vector2i(-22,5),Depot).is_empty(),"rejects a site away from the road")
	check(editor.commit_outdoor_shape(Depot,"",editor.rectangle_tiles(Rect2i(-22,5,3,3))).is_empty(),
		"drawn depot areas also require road access")
	var id := editor.commit_outdoor_shape(Depot,"",editor.rectangle_tiles(Rect2i(-20,7,3,3)))
	check(not home.facility_ready(id),"the depot needs a driver before opening")
	if not service.depots.has(id):
		quit(1)
		return
	var depot: Dictionary = service.depots[id]
	var yard: Dictionary = editor.outdoor_areas[id]
	var bay := editor.bus_bay(yard)
	check(yard.size() == 9 and bay.parking.all(func(tile): return yard.has(tile) and not editor.sidewalks.has(tile)),
		"the 3 × 3 depot parks the bus in two cells behind the sidewalk")
	check(home.graph.route(editor.center(Vector2i(-21,9)),editor.center(Vector2i(-17,9))).has(depot.bay)
		and bay.parking.all(func(tile): return not home.graph.nav.has_point(home.graph.id_at(tile))),
		"pedestrians can pass the parked bus and stay out of its bay")
	var old_yard := editor.rectangle_tiles(Rect2i(-15,8,3,2))
	var old_bay := editor.bus_bay(old_yard)
	check(not old_bay.is_empty() and old_bay.parking.all(func(tile): return tile.y == 8),
		"older 3 × 2 depots can park sideways behind the sidewalk")
	var route: Array = depot.route
	check(route.filter(func(point): return point.road == Vector2i(5,21)).size() == 2,
		"both laps serve the connected side street")
	check(not route.any(func(point): return point.road.y == -10),"stays on connected roads")
	check(town._open_facility(id) and "09:00 and 15:00" in town.hud.facility_status.text,
		"depot management shows the timetable")
	check(town.hud.facility_picker.caption.text == "Choose bus driver",
		"the depot opens the driver assignment picker")
	home.game_time = 9*home.HOUR
	service.tick(1.0/60,home.game_time-.01)
	check(depot.next == -1 and depot.pending == 0,"an unstaffed depot skips the departure")

	var pickup := Vector2i(-14,9)
	var finish := editor.center(Vector2i(16,9))
	for i in range(town.residents.size(),6):
		home.register_resident(town._spawn_resident("Bus%d" % i,"Guest %d" % i,Town.Resident.COATS["Honey"],
			Vector2i.ZERO,false,editor.center(pickup)))
	town.wardrobe.set_value(DRIVER_ID,"name","Hazel")
	town.wardrobe.set_value(DRIVER_ID,"coat",Town.Resident.COATS["Honey"])
	check(town._write_wardrobe(),"save the custom driver")
	var driver := town._spawn_resident(DRIVER_ID,"Hazel",Town.Resident.COATS["Honey"],Vector2i.ZERO,false,depot.bay)
	home.register_resident(driver)
	var cottage := editor.structure_template(Vector2i(-8,5),Town.Facilities.HOME)
	check(not cottage.is_empty(),"the driver has a roadside cottage")
	var beds: Array = home.graph.structure_rooms[cottage].beds.keys()
	check(not beds.is_empty() and home.assign_bed(driver,beds[0]),"the driver has a reachable bed")
	var driver_routine = home.routines[driver]
	for action: String in driver_routine.queue.duplicate():
		driver_routine.cancel(action)
	driver_routine.chooses_own_activities = false
	town._pick_workplace_resident(driver,false)
	check(home.facility_ready(id) and home.facility_worker(id) == driver and home.staff_limit(id) == 1,
		"the depot's picker assigns one adult driver")
	check(driver.uniform >= 0 and driver.workwear_choices().size() == 4,
		"the assigned driver has a default uniform and two workwear alternatives")
	depot = service.depots[id]
	route = depot.route
	for i in range(6):
		var guest := town.residents[i]
		guest.stand()
		guest.position = editor.center(pickup)
		var routine = home.routines[guest]
		var destination := finish if i < 5 else editor.center(Vector2i(-18,9))
		check(routine.route_to(destination,"Going somewhere"),"guest %d has a walking route" % i)

	driver.stand()
	driver.set_body_shape(Vector2(1.15,1.10))
	var driver_scale := driver.visual.global_basis.get_scale()
	driver.position = depot.bay+Vector3.RIGHT*editor.STEP
	home.game_time = 9*home.HOUR-2.0
	for frame in 120:
		await physics_frame
		service.tick(1.0/60,home.game_time)
		if driver.sitting:
			break
	check(driver.sitting and depot.driver == driver and depot.next == -1
		and driver.position.is_equal_approx(depot.bus.to_global(Bus.DRIVER_SEAT)),
		"the assigned driver walks to the depot and waits in the driver's seat")
	check(driver.visual.global_basis.get_scale().is_equal_approx(driver_scale),
		"the seated driver keeps their original size and body proportions")
	home.game_time = 9*home.HOUR-.01
	home.decide(.005)
	check(depot.next == -1,"the bus waits until departure")
	home.decide(.01)
	check(depot.next >= 0,"the bus leaves at 09:00 through the town clock")
	check(driver_routine.message == "Driving the town bus"
		and driver.position.is_equal_approx(depot.bus.to_global(Bus.DRIVER_SEAT)),"the driver moves with the bus")
	check(driver.visual.global_basis.get_scale().is_equal_approx(driver_scale),"driving preserves the driver's size")
	var loaded := false
	var slowed := false
	var saw_waiter := false
	var first_guest := town.residents[0]
	first_guest.wear_cape(Town.Resident.CAPE_CHOICES.find("Moonlight cape"))
	var cape = first_guest.clothing_mesh.get_node("CapeFabric")
	var cape_lifted := false
	var first_routine = home.routines[first_guest]
	for frame in 4800:
		var before: Vector3 = depot.bus.position
		var previous: float = home.game_time
		home.game_time += 1.0/60
		service.tick(1.0/60,previous)
		cape._physics_process(1.0/60)
		if first_guest.sitting and cape.speed > 5.0:
			cape_lifted = true
		var moved: float = before.distance_to(depot.bus.position)
		if not saw_waiter and first_routine.message == Bus.WAITING:
			saw_waiter = true
			var at := first_guest.position
			var destination: Vector3 = first_routine.waypoints.back()
			first_routine.tick(1.0/60,Vector3.ZERO)
			check(not first_guest.sitting and first_guest.position == at and first_guest.velocity == Vector3.ZERO
				and first_routine.waypoints.back() == destination and service.engaged(first_guest),
				"the guest pauses on the sidewalk with their walking route intact")
		if not loaded and depot.seats.is_empty() and depot.next >= 0 and route[depot.next].get("curb") == pickup:
			slowed = slowed or is_equal_approx(moved,Bus.CURB_SPEED/60)
		if not loaded and not depot.seats.is_empty():
			loaded = true
			check(depot.seats.size() == 4 and driver.sitting and not depot.seats.has(driver),
				"the driver carries four of five eligible guests in separate seats")
			check(first_guest.visual_base.scale.is_equal_approx(Vector3.ONE*Bus.PASSENGER_SCALE),
				"guests fit within the passenger seats")
			check(not service.engaged(town.residents[4]) and home.routines[town.residents[4]].message == "Going somewhere",
				"the fifth guest resumes walking when the bus fills up")
			check(not service.engaged(town.residents[5]),"the opposite-direction guest keeps walking")
			check(depot.seats.values().count(0) == 1 and depot.seats.values().count(3) == 1,"riders use distinct seats")
			check(home.routines[town.residents[0]].message == Bus.RIDING,"the rider's activity shows the bus journey")
		if depot.next == -1:
			break
	check(saw_waiter,"a guest at the curb starts waiting before the bus arrives")
	check(cape_lifted,"the moving bus lifts the seated passenger’s cape")
	check(loaded and slowed,"the bus slows at the curb and picks up guests")
	check(service.riders.is_empty() and depot.next == -1,"the bus drops everyone off and returns to the depot")
	check(not driver.sitting and service.drivers.is_empty(),"the driver gets off when the bus returns")
	check(driver.visual.global_basis.get_scale().is_equal_approx(driver_scale)
		and first_guest.visual_base.scale.is_equal_approx(Vector3.ONE),
		"the driver keeps their size and passengers return to full size when they get off")
	var welcomed := town.residents[0]
	var walking = home.routines[welcomed]
	check(not welcomed.sitting and welcomed.position.distance_to(finish) < 2.5
		and not walking.waypoints.is_empty() and walking.waypoints.back() == finish
		and walking.message == "Going somewhere","riders rejoin the original walk near their destination")
	service.tick(1.0/60,home.game_time)
	check(depot.next == -1,"the morning departure does not repeat")
	for i in range(1,6):
		home.routines[town.residents[i]].waypoints.clear()
		town.residents[i].position = finish
	first_guest.position = editor.center(pickup)-Vector3.RIGHT*.3
	var nearby_finish := editor.center(pickup+Vector2i(4,0))
	check(first_routine.route_to(nearby_finish,"Going somewhere"),"the guest's short walk passes a pickup curb")
	home.game_time = 15*home.HOUR
	service.tick(1.0/60,home.game_time-.02)
	check(depot.next >= 0,"the second trip leaves at 15:00")
	var approaching: int = depot.pickups[pickup][0]-5
	for frame in 300:
		if depot.next >= approaching:
			break
		var previous: float = home.game_time
		home.game_time += 1.0/60
		service.tick(1.0/60,previous)
	depot.dwell = 3.0
	check(service.find_ride(first_guest,pickup).is_empty(),"the guest skips a ride with too much extra travel time")
	depot.dwell = 0.0
	for frame in 20:
		await physics_frame
		var previous: float = home.game_time
		home.game_time += 1.0/60
		service.tick(1.0/60,previous)
		if first_routine.message == Bus.WAITING:
			break
		first_routine.walk_route(1.0/60)
	check(first_routine.message == Bus.WAITING,"the guest waits for the bus even when walking is faster")
	if service.engaged(first_guest):
		var deadline: float = service.waiting[first_guest].until
		depot.dwell = Bus.MAX_WAIT+1.0
		service.tick(1.0/60,home.game_time)
		home.game_time = deadline+.01
		service.tick(1.0/60,home.game_time-.01)
		check(not service.engaged(first_guest) and first_routine.message == "Going somewhere"
			and first_routine.waypoints.back() == nearby_finish,"a delayed bus releases the guest to finish their walk")
		depot.dwell = 0.0
		service.tick(1.0/60,home.game_time)
		check(not service.engaged(first_guest),"the guest does not immediately wait again at the same curb")
	check(home.assign_facility(id,driver,false),"the driver can be removed")
	service.tick(1.0/60,home.game_time)
	check(depot.next == -1 and not driver.sitting and not home.facility_ready(id),
		"removing the driver parks the bus")
	check(home.assign_facility(id,driver,true),"the driver can be reassigned")
	service.tick(1.0/60,home.game_time)
	check(depot.next == -1,"reassigning the driver does not repeat the departure")
	check(home.save_state(),"save the town after the second departure")
	town.free()
	open_town()
	home = town.home
	service = home.bus
	check(service.depots.has(id) and service.depots[id].next == -1 and home.facility_worker(id) != null
		and home.facility_worker(id).resident_id == DRIVER_ID,"the depot reloads parked with its assigned driver")
	home.decide(.02)
	check(service.depots[id].next == -1,"reload does not repeat a departure")
	var layout := town.editor.pieces.duplicate()
	for key: Vector4i in layout.keys():
		if key.w == 0 and key.z == 11 and key.y < -13:
			layout.erase(key)
	town.editor.apply(layout)
	check(not home.facility_ready(id),"removing road access suspends the service")
	town.editor.undo()
	check(home.facility_ready(id),"undo restores the service")
	town.free()
	for ext in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(save_prefix+ext)
	print("Town bus failures: ",failures)
	quit(0 if failures == 0 else 1)
