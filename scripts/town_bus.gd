extends RefCounted

const Editor = preload("res://scripts/plot_editor.gd")
const Art = preload("res://scripts/toy_art.gd")
const CAPACITY := 4
const DEPARTURES := [9,15]
const LAPS_PER_TRIP := 2
const REPORT_TIME := 20.0
const DRIVER_SEAT := Vector3(0,.415,.17)
const PASSENGER_SCALE := .33
const SPEED := 5.4
const CURB_SPEED := 2.0
const BOARDING_TIME := .65
const HAIL_DISTANCE := .15
const MAX_WAIT := 6.0
const EXTRA_RIDE_TIME := 2.0
const WAITING := "Waiting for the town bus"
const RIDING := "Riding the town bus"

var home: Node
var layer := Node3D.new()
var depots := {}
var waiting := {}
var riders := {}
var drivers := {}

func setup(city: Node) -> void:
	home = city
	layer.name = "TownBusService"
	home.add_child(layer)

func refresh() -> void:
	for guest: CharacterBody3D in waiting.keys():
		dismount(guest)
	for driver: CharacterBody3D in drivers.keys():
		dismount(driver)
	for guest: CharacterBody3D in riders.keys():
		dismount(guest)
	home.editor.clear(layer)
	depots.clear()
	var stops := {}
	for stop: Dictionary in home.recycling.stops:
		stops.get_or_add(stop.road,{})[stop.shoulder] = stop.curb
	for id: String in home.editor.outdoor_areas:
		if home.facility_type(id) != Editor.Facilities.BUS_DEPOT:
			continue
		var bay: Dictionary = home.editor.bus_bay(home.editor.outdoor_areas[id])
		if bay.is_empty():
			continue
		var direction := Vector3(bay.direction.x,0,bay.direction.y)
		var parking := Editor.center(bay.parking[0]).lerp(Editor.center(bay.parking[1]),.5)-direction*.15
		var depot := Node3D.new()
		layer.add_child(depot)
		depot.position = parking
		depot.rotation.y = atan2(bay.direction.x,bay.direction.y)
		draw_depot(depot)
		var bus := Node3D.new()
		layer.add_child(bus)
		var wheels := draw_bus(bus)
		var park := parking+Vector3.UP*.07
		bus.position = park
		bus.rotation.y = depot.rotation.y
		var route := make_route(bay,stops,park)
		var pickups := {}
		for i in route.size():
			var curb: Variant = route[i].get("curb")
			if curb != null:
				pickups.get_or_add(curb,[]).append(i)
		depots[id] = {"bus":bus,"wheels":wheels,"park":park,"yaw":depot.rotation.y,"bay":Editor.center(bay.bay),
			"route":route,"pickups":pickups,"next":-1,"pending":0,"dwell":0.0,"seats":{},"driver":null,"retry_at":0.0}

func make_route(bay: Dictionary, stops: Dictionary, park: Vector3) -> Array[Dictionary]:
	var roads: AStar2D = home.recycling.roads
	var start: int = home.graph.id_at(bay.road)
	# Walk a spanning tree of the road network, retracing branches to reach both kerbs.
	var seen := {start:true}
	var stack := [start]
	var tour := [start]
	while not stack.is_empty():
		var current: int = stack.back()
		var next := -1
		for neighbor: int in roads.get_point_connections(current):
			if not seen.has(neighbor):
				next = neighbor
				break
		if next >= 0:
			seen[next] = true
			stack.append(next)
			tour.append(next)
		else:
			stack.pop_back()
			if not stack.is_empty():
				tour.append(stack.back())
	var height := Vector3.UP*.08
	var entrance: Vector3 = Editor.center(bay.bay)+height
	var driveway: Vector3 = Editor.center(bay.parking[0])+height
	var route: Array[Dictionary] = [
		{"at":driveway,"road":bay.parking[0]},
		{"at":entrance,"road":bay.bay},
		{"at":Editor.center(bay.shoulder)+height,"road":bay.shoulder},
		{"at":Editor.center(bay.road)+height,"road":bay.road},
	]
	for _lap in LAPS_PER_TRIP:
		for i in range(1,tour.size()):
			var tile := Vector2i(roads.get_point_position(tour[i]))
			var direction := tile-Vector2i(roads.get_point_position(tour[i-1]))
			var offset: Vector3 = home.recycling.lane_offset(tile,direction)
			var side := Vector2i(signf(offset.x),signf(offset.z))
			var at := Editor.center(tile)+height+offset
			var curb: Variant = stops.get(tile,{}).get(tile+side)
			route.append({"at":at,"road":tile,"curb":curb})
	route.append({"at":Editor.center(bay.road)+height,"road":bay.road})
	route.append({"at":Editor.center(bay.shoulder)+height,"road":bay.shoulder,"reverse":true})
	route.append({"at":entrance,"road":bay.bay,"reverse":true})
	route.append({"at":driveway,"road":bay.parking[0],"reverse":true})
	route.append({"at":park,"road":bay.parking[1],"reverse":true})
	var previous := park
	var distance := 0.0
	for point: Dictionary in route:
		distance += previous.distance_to(point.at)
		point.distance = distance
		previous = point.at
	return route

func status(id: String) -> String:
	if not depots.has(id):
		return "Needs a clear bay directly beside a straight road"
	var depot: Dictionary = depots[id]
	var driver: CharacterBody3D = home.facility_worker(id)
	var state := "Parked" if depot.next < 0 else "On route"
	if driver == null:
		state = "Assign a bus driver"
	elif depot.next < 0 and depot.pending > 0:
		state = "Waiting for " + driver.resident_name
	return "%s · %d/%d guests\nDaily departures · %02d:00 and %02d:00\n%d laps per departure" % [
		state,depot.seats.size(),CAPACITY,DEPARTURES[0],DEPARTURES[1],LAPS_PER_TRIP]

func engaged(resident: CharacterBody3D) -> bool:
	return riders.has(resident) or drivers.has(resident) or waiting.get(resident,{}).get("pickup",-1) >= 0

func tick(delta: float, previous_time: float) -> void:
	if depots.is_empty():
		return
	dismount(home.controlled)
	var day_start: float = floorf(home.game_time/home.DAY)*home.DAY
	var departures := 0
	var reporting := false
	for hour: int in DEPARTURES:
		var departure: float = day_start+hour*home.HOUR
		if previous_time < departure and home.game_time >= departure:
			departures += 1
		reporting = reporting or (home.game_time >= departure-REPORT_TIME and home.game_time < departure)
	for id: String in depots:
		var depot: Dictionary = depots[id]
		var worker: CharacterBody3D = home.facility_worker(id)
		if depot.driver != null and depot.driver != worker:
			dismount(depot.driver)
		if worker == null or previous_time < day_start:
			depot.pending = 0
		if worker == null:
			continue
		depot.pending += departures
		if depot.next < 0:
			if not reporting and depot.pending == 0:
				if depot.driver != null:
					dismount(depot.driver)
				continue
			if not prepare_driver(depot,worker,delta) or depot.pending == 0:
				continue
			depot.pending -= 1
			depot.next = 0
			home.routines[worker].message = "Driving the town bus"
		drive(depot,delta)
	update_waiters(delta)

func prepare_driver(depot: Dictionary, worker: CharacterBody3D, delta: float) -> bool:
	var routine = home.routines[worker]
	if depot.driver == null:
		if (home.is_player_controlled(worker) or worker.sitting or home.game_time < depot.retry_at
				or not routine.queue.is_empty() or routine.has_trolley() or not routine.can_chat_in_place()
				or not home.available_for_service(worker)):
			return false
		if not routine.route_to(depot.bay,"Walking to the bus depot"):
			depot.retry_at = home.game_time+1.0
			return false
		depot.driver = worker
		drivers[worker] = depot
	if worker.sitting:
		pose_driver(depot,delta)
		return true
	if routine.walk_route(delta):
		return false
	if worker.position.distance_to(depot.bay) > .15:
		dismount(worker)
		return false
	worker.velocity = Vector3.ZERO
	worker.sit(depot.bus.to_global(DRIVER_SEAT),0.0,depot.bus.rotation.y)
	pose_driver(depot,0.0)
	worker.reset_physics_interpolation()
	routine.message = "Waiting to drive the town bus"
	return true

func pose_driver(depot: Dictionary, delta: float) -> void:
	var worker: CharacterBody3D = depot.driver
	worker.position = depot.bus.to_global(DRIVER_SEAT)
	worker.visual.rotation.y = depot.bus.rotation.y
	worker.animate_walk(false,delta)
	for arm: Node3D in worker.arms:
		arm.rotation.x = -.97
		arm.rotation.z = -signf(arm.position.x)*.46

func drive(depot: Dictionary, delta: float) -> void:
	var bus: Node3D = depot.bus
	if depot.dwell > 0.0:
		depot.dwell -= delta
		pose_driver(depot,delta)
		for guest: CharacterBody3D in depot.seats:
			guest.animate_walk(false,delta)
		return
	var index: int = depot.next
	var point: Dictionary = depot.route[index]
	var movement: Vector3 = point.at-bus.position
	if home.recycling.crossing_busy(null,point.road) or home.recycling.crossing_busy(null,Editor.cell_at(bus.position)):
		return
	var guests: Array[CharacterBody3D] = []
	var curb: Variant = point.get("curb")
	var dropping_off: bool = depot.seats.keys().any(func(guest): return riders[guest].drop == index)
	var close_to_curb: bool = curb != null and movement.length() < .24
	if close_to_curb and not dropping_off and depot.seats.size() < CAPACITY:
		guests = waiting_at(depot,index)
	var speed := CURB_SPEED if close_to_curb and (dropping_off or not guests.is_empty()) else SPEED
	var distance := minf(speed*delta,movement.length())
	if distance > 0.0:
		var reversing: bool = point.get("reverse",false)
		var yaw := atan2(movement.x,movement.z)+(PI if reversing else 0.0)
		bus.rotation.y = rotate_toward(bus.rotation.y,yaw,delta*14.0)
		bus.position = bus.position.move_toward(point.at,distance)
		pose_driver(depot,delta)
		var wheel_turn := distance/.14 if reversing else -distance/.14
		for wheel: Node3D in depot.wheels:
			wheel.rotate_object_local(Vector3.UP,wheel_turn)
		for guest: CharacterBody3D in depot.seats:
			guest.position = bus.to_global(seat_at(depot.seats[guest]))
			guest.visual.rotation.y = bus.rotation.y
			guest.animate_walk(false,delta)
	if not bus.position.is_equal_approx(point.at):
		return
	if curb != null:
		if dropping_off:
			for guest: CharacterBody3D in depot.seats.keys():
				if riders[guest].drop == index:
					dismount(guest,curb)
			depot.dwell = BOARDING_TIME
		if depot.seats.size() < CAPACITY:
			if dropping_off:
				guests = waiting_at(depot,index)
			for guest: CharacterBody3D in guests:
				if depot.seats.size() == CAPACITY:
					break
				board(guest,depot)
	depot.next += 1
	if depot.next == depot.route.size():
		depot.next = -1
		dismount(depot.driver)

func waiting_at(depot: Dictionary, index: int) -> Array[CharacterBody3D]:
	var guests: Array[CharacterBody3D] = []
	for guest: CharacterBody3D in waiting:
		var wait: Dictionary = waiting[guest]
		if (wait.pickup == index and is_same(wait.depot,depot) and home.game_time < wait.until
				and still_at_curb(guest,wait) and home.available_for_service(guest)):
			guests.append(guest)
	return guests

func still_at_curb(guest: CharacterBody3D, wait: Dictionary) -> bool:
	if not is_instance_valid(guest) or guest.sitting or not guest.visible:
		return false
	var routine = home.routines[guest]
	return guest.position.distance_squared_to(Editor.center(wait.curb)) <= HAIL_DISTANCE*HAIL_DISTANCE \
		and is_same(routine.waypoints,wait.waypoints) and routine.waypoints.size() == wait.steps

func update_waiters(delta: float) -> void:
	for guest: CharacterBody3D in waiting.keys():
		var wait: Dictionary = waiting[guest]
		if not still_at_curb(guest,wait):
			dismount(guest)
		elif wait.pickup >= 0:
			if (home.game_time >= wait.until or wait.depot.next < 0 or wait.depot.next > wait.pickup
					or not home.available_for_service(guest)):
				release_waiter(guest)
			else:
				guest.animate_walk(false,delta)
	if not depots.values().any(func(depot): return depot.next >= 0):
		return
	for guest: CharacterBody3D in home.routines:
		var routine = home.routines[guest]
		if (home.is_player_controlled(guest) or waiting.has(guest) or guest.sitting or not guest.visible
				or routine.waypoints.is_empty() or not routine.can_chat_in_place() or routine.has_trolley()
				or not home.available_for_service(guest)):
			continue
		var curb := Editor.cell_at(guest.position)
		if guest.position.distance_squared_to(Editor.center(curb)) > HAIL_DISTANCE*HAIL_DISTANCE:
			continue
		var wait := find_ride(guest,curb)
		if wait.is_empty():
			continue
		wait.merge({"curb":curb,"waypoints":routine.waypoints,"steps":routine.waypoints.size(),"message":routine.message,
			"until":home.game_time+wait.patience})
		waiting[guest] = wait
		guest.velocity = Vector3.ZERO
		var toward: Vector3 = wait.depot.route[wait.pickup].at-guest.position
		guest.visual.rotation.y = atan2(toward.x,toward.z)
		guest.animate_walk(false,delta)
		routine.message = WAITING

func find_ride(guest: CharacterBody3D, curb: Vector2i) -> Dictionary:
	if not depots.values().any(func(depot): return depot.next >= 0 and depot.pickups.has(curb)):
		return {}
	var routine = home.routines[guest]
	var distance := 0.0
	var previous := guest.position
	var walking := {}
	for i in routine.waypoints.size():
		var point: Vector3 = routine.waypoints[i]
		distance += point.distance_to(previous)
		previous = point
		# Only drop at a waypoint on the guest's existing walk, preserving its approach to the destination.
		if is_equal_approx(point.y,0.0):
			var cell := Editor.cell_at(point)
			if point.is_equal_approx(Editor.center(cell)) and cell != curb and not walking.has(cell):
				walking[cell] = {"index":i,"seconds":distance/guest.WALK_SPEED}
	var best := EXTRA_RIDE_TIME
	var wait := {}
	for depot: Dictionary in depots.values():
		if depot.next < 0 or not depot.pickups.has(curb):
			continue
		var route: Array = depot.route
		var next: Dictionary = route[depot.next]
		var progress: float = next.distance-depot.bus.position.distance_to(next.at)
		for pickup: int in depot.pickups[curb]:
			if pickup < depot.next:
				continue
			var eta: float = (route[pickup].distance-progress)/SPEED+maxf(0.0,depot.dwell)
			if eta >= MAX_WAIT:
				break
			if depot.seats.size() == CAPACITY and not depot.seats.keys().any(func(rider): return riders[rider].drop <= pickup):
				continue
			for drop in range(pickup+1,route.size()):
				var point: Dictionary = route[drop]
				if not walking.has(point.get("curb")):
					continue
				var ride: float = (point.distance-route[pickup].distance)/SPEED+BOARDING_TIME*2.0
				var extra: float = ride+eta-walking[point.curb].seconds
				if extra >= best:
					continue
				best = extra
				wait = {"depot":depot,"pickup":pickup,"drop":drop,"rejoin":walking[point.curb].index,
					"patience":minf(MAX_WAIT,walking[point.curb].seconds+EXTRA_RIDE_TIME-ride)}
	return wait

func board(guest: CharacterBody3D, depot: Dictionary) -> void:
	var wait: Dictionary = waiting[guest]
	var routine = home.routines[guest]
	for seat in CAPACITY:
		if seat in depot.seats.values():
			continue
		depot.seats[guest] = seat
		riders[guest] = {"depot":depot,"drop":wait.drop,"rejoin":wait.rejoin,"message":wait.message}
		waiting.erase(guest)
		guest.velocity = Vector3.ZERO
		guest.visual_base.scale = Vector3.ONE * PASSENGER_SCALE
		guest.sit(depot.bus.to_global(seat_at(seat)),.28,depot.bus.rotation.y)
		routine.message = RIDING
		depot.dwell = BOARDING_TIME
		return

func release_waiter(guest: CharacterBody3D) -> void:
	var wait: Dictionary = waiting[guest]
	# Let the guest leave this curb before they consider another ride.
	wait.pickup = -1
	if is_instance_valid(guest) and home.routines[guest].message == WAITING:
		home.routines[guest].message = wait.message

func dismount(guest: CharacterBody3D, curb = null) -> void:
	if waiting.has(guest):
		release_waiter(guest)
		waiting.erase(guest)
		return
	if drivers.has(guest):
		var depot: Dictionary = drivers[guest]
		drivers.erase(guest)
		depot.driver = null
		for passenger: CharacterBody3D in depot.seats.keys():
			dismount(passenger)
		depot.next = -1
		depot.dwell = 0.0
		depot.bus.position = depot.park
		depot.bus.rotation.y = depot.yaw
		depot.bus.reset_physics_interpolation()
		for arm: Node3D in guest.arms:
			arm.rotation.z = 0.0
		guest.stand()
		guest.reset_physics_interpolation()
		home.routines[guest].waypoints.clear()
		home.routines[guest].message = "Free time"
		return
	if not riders.has(guest):
		return
	var ride: Dictionary = riders[guest]
	ride.depot.seats.erase(guest)
	riders.erase(guest)
	if not is_instance_valid(guest):
		return
	guest.visual_base.scale = Vector3.ONE
	guest.stand()
	var routine = home.routines[guest]
	if curb != null:
		guest.position = Editor.center(curb)
		routine.waypoints = routine.waypoints.slice(ride.rejoin)
	guest.reset_physics_interpolation()
	if routine.message == RIDING:
		routine.message = ride.message

static func seat_at(index: int) -> Vector3:
	return Vector3(-.34 if index%2 == 0 else .34,.22,-.31 if index < 2 else -.75)

static func draw_depot(depot: Node3D) -> void:
	Art.box(depot,Vector3(0,.038,0),Vector3(1.56,.025,2.10),"bcb4a9")
	for x in [-.75,.75]:
		Art.box(depot,Vector3(x,.057,0),Vector3(.028,.008,2.08),"fff1c6")
		Art.box(depot,Vector3(x,1.02,-.92),Vector3(.065,1.99,.065),"395d64")
	Art.box(depot,Vector3(0,2.02,-.92),Vector3(1.56,.18,.10),"395d64")
	sign_text(depot,"BUS DEPOT",Vector3(0,2.02,-.862),.0034)

static func draw_bus(bus: Node3D) -> Array[Node3D]:
	Art.box(bus,Vector3(0,.15,0),Vector3(1.39,.16,2.06),"28535b")
	Art.box(bus,Vector3(0,.212,0),Vector3(1.43,.07,2.08),"f6b95d")
	Art.box(bus,Vector3(0,.58,1.01),Vector3(1.41,.42,.12),"f6b95d")
	Art.box(bus,Vector3(0,.81,1.01),Vector3(1.39,.12,.13),"395d64")
	Art.box(bus,Vector3(0,.51,-1.00),Vector3(1.41,.30,.10),"f6b95d")
	Art.box(bus,Vector3(0,1.21,-.75),Vector3(1.49,.075,.61),"ffe4a6")
	sign_text(bus,"TOWN BUS",Vector3(0,.81,1.08),.0033)

	# The taller windscreen and open cab keep the full-size driver visible.
	var windscreen := Art.box(bus,Vector3(0,1.20,1.029),Vector3(1.31,.68,.012),"b9e5e837")
	var glass: StandardMaterial3D = windscreen.material_override.duplicate()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	windscreen.material_override = glass
	windscreen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Art.box(bus,Vector3(0,1.55,1.029),Vector3(1.40,.046,.046),"395d64")

	Art.box(bus,DRIVER_SEAT+Vector3(0,.025,0),Vector3(.72,.075,.42),"395d64")
	Art.box(bus,Vector3(0,.323,DRIVER_SEAT.z),Vector3(.35,.17,.27),"28535b")
	Art.box(bus,DRIVER_SEAT+Vector3(0,.20,-.22),Vector3(.72,.36,.055),"395d64")
	var steering := TorusMesh.new()
	steering.inner_radius = .30
	steering.outer_radius = .33
	var wheel_mount := Node3D.new()
	bus.add_child(wheel_mount)
	wheel_mount.position = Vector3(0,.98,.59)
	wheel_mount.rotation.x = -.64
	Art.box(bus,Vector3(0,.875,.81),Vector3(.055,.055,.49),"28535b").rotation.x = .45
	Art.piece(wheel_mount,steering,Vector3.ZERO,Vector3.ONE,"28535b")
	Art.box(wheel_mount,Vector3.ZERO,Vector3(.59,.032,.035),"28535b")
	Art.disc(wheel_mount,Vector3.ZERO,Vector3(.12,.05,.12),"28535b")
	for seat in [seat_at(0),seat_at(2)]:
		Art.box(bus,Vector3(0,.245,seat.z),Vector3(1.32,.07,.29),"395d64")
		Art.box(bus,Vector3(0,.38,seat.z-.175),Vector3(1.32,.26,.05),"395d64")
	var wheels: Array[Node3D] = []
	for side in [-1,1]:
		Art.box(bus,Vector3(side*.50,.48,1.08),Vector3(.17,.12,.027),"fff2d0")
		Art.box(bus,Vector3(side*.50,.43,-1.06),Vector3(.13,.09,.027),"cf634e")
		Art.box(bus,Vector3(side*.69,.48,0),Vector3(.055,.26,1.97),"f6b95d")
		Art.box(bus,Vector3(side*.69,.62,0),Vector3(.06,.032,1.97),"ffe4a6")
		Art.box(bus,Vector3(side*.679,1.20,1.029),Vector3(.055,.72,.055),"395d64")
		for end in [-.95,-.45]:
			Art.box(bus,Vector3(side*.69,.89,end),Vector3(.055,.60,.055),"28535b")
		for end in [-1,1]:
			var wheel := Node3D.new()
			bus.add_child(wheel)
			wheel.position = Vector3(side*.69,.105,end*.65)
			wheel.rotation.z = PI/2
			Art.disc(wheel,Vector3.ZERO,Vector3(.34,.085,.34),"363530")
			Art.disc(wheel,Vector3(0,-side*.070,0),Vector3(.19,.014,.19),"e4d5b3")
			Art.box(wheel,Vector3(0,-side*.08,0),Vector3(.14,.014,.032),"6c7973")
			wheels.append(wheel)
	return wheels

static func sign_text(parent: Node3D, label: String, at: Vector3, pixel_size: float) -> void:
	var sign_ := Label3D.new()
	sign_.text = label
	sign_.font_size = 40
	sign_.pixel_size = pixel_size
	sign_.outline_size = 0
	sign_.modulate = Color("fff1c6")
	sign_.position = at
	parent.add_child(sign_)
