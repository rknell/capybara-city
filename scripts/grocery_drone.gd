extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const WALK_LIMIT_TILES := 30
const PICKUP_SECONDS := .95
const CRUISE_HEIGHT := 5.7
enum Stage { ARRIVING, LOADING, FLYING, DROPPING, READY }

var home: Node
var orders := {}
var paid: Array[String] = []
var bases := {}
var deployed := {}
var returns := {}
var call_captions := {}

func _init(life: Node) -> void:
	home = life

func sync_bases() -> void:
	bases.clear()
	for key: Vector4i in home.editor.pieces:
		var item: Array = home.editor.pieces[key]
		if item[0] != Editor.Facilities.DELIVERY_DRONE:
			continue
		var parked: Node3D = home.editor.nodes[key].get_node("Drone")
		bases[item[2]] = parked
		parked.visible = not deployed.has(item[2])

func nearest_base(at: Vector3) -> String:
	var best := INF
	var choice := ""
	for id: String in bases:
		if deployed.has(id):
			continue
		var dock: Node3D = bases[id]
		var distance := dock.global_position.distance_squared_to(at)
		if distance < best:
			best = distance
			choice = id
	return choice

func drop_spot(fridge: String, member: CharacterBody3D):
	var room = home.graph.fridge_rooms.get(fridge)
	var target: Dictionary = home.fridge_slot(fridge)
	if room == null or target.is_empty():
		return null
	var at := Editor.center(target.at)
	var best := INF
	var spot = null
	for entry: Vector2i in room.entrances:
		for step: Vector2i in Editor.STEPS:
			var outside := entry+step
			if room.cells.has(outside) or home.graph.room_at.has(outside) or not home.graph.paving.has(outside):
				continue
			if Editor.story_of(outside) != 0 or home.graph.edge(entry,outside) != "Door":
				continue
			var front := Editor.center(outside)
			var distance := at.distance_squared_to(front)
			if distance < best:
				best = distance
				spot = front
	if spot == null and not room.structures.is_empty() and Editor.story_of(target.at) > 0:
		return home.workplace_exit(room.structures[0],member)
	return spot

func dispatch(fridge: String, member: CharacterBody3D, sources: Array) -> bool:
	if bases.keys().all(func(id): return deployed.has(id)):
		return false
	if home.save_error or home.fridge_slot(fridge).is_empty() or not home.services_open():
		return false
	var front = drop_spot(fridge,member)
	if front == null:
		return false
	var walk_limit: float = WALK_LIMIT_TILES*Editor.STEP/home.Resident.WALK_SPEED
	var shortest_walk := INF
	for source: Dictionary in sources:
		var route: Array[Vector3] = home.routines[member].route_between(member.position,source.at)
		shortest_walk = minf(shortest_walk,home.walk_seconds(member.position,route))
	if shortest_walk == INF or shortest_walk < walk_limit or is_equal_approx(shortest_walk,walk_limit):
		return false
	var best := INF
	var order := {}
	for source: Dictionary in sources:
		var id: String = source.id
		if source.has("register"):
			var room = home.store(source.register)
			if room.structures.is_empty():
				continue
			id = room.structures[0]
		if not home.workplace_ready(id):
			continue
		var counter: Vector3 = home.service_target(id)
		var face: Vector3 = home.editor.nodes[home.stands[id].key].position if home.stands.has(id) else Editor.center(home.duty_slot(id).face)
		var loading_spot := counter.move_toward(Vector3(face.x,counter.y,face.z),.68)+Vector3.UP*.98
		var distance: float = loading_spot.distance_squared_to(front)
		if distance < best:
			best = distance
			order = {"member":member,"shop":id,"source":source,"counter":counter,"load":loading_spot}
	if order.is_empty():
		return false
	var base := nearest_base(order.load)
	if base.is_empty():
		return false
	var parked: Node3D = bases[base]
	var drone := Editor.FacilityArt.make_delivery_drone(home.get_parent())
	drone.global_transform = parked.global_transform
	parked.hide()
	deployed[base] = drone
	order.merge({"front":front,"graph":home.graph,"base":base,"stage":Stage.ARRIVING,
		"elapsed":0.0,"wait":0.0,"drone":drone,"start":drone.position,"facing":drone.rotation.y})
	orders[fridge] = order
	call_captions[member] = 1.7
	return true

func calls_attendant(id: String) -> bool:
	return orders.values().any(func(order): return order.stage <= Stage.LOADING and order.get("shop") == id)

func status(fridge: String) -> String:
	if not orders.has(fridge):
		return "Parcel at the door" if fridge in paid else ""
	return ["Drone heading to the grocer","Grocer loading the parcel","Groceries on the way",
		"Drone dropping off groceries","Parcel at the door"][orders[fridge].stage]

func ready(fridge: String) -> bool:
	return orders.has(fridge) and orders[fridge].stage == Stage.READY

func tick(delta: float) -> void:
	for member in call_captions.keys():
		call_captions[member] -= delta
		if call_captions[member] <= 0.0:
			call_captions.erase(member)
	for drone: Node3D in returns.keys():
		var flight: Dictionary = returns[drone]
		var parked: Node3D = bases.get(flight.base)
		flight.elapsed += delta
		spin(drone,delta)
		if parked != null and not fly(drone,flight.start,parked.global_position,flight.elapsed,flight.facing,parked.global_rotation.y):
			continue
		if parked != null:
			parked.show()
		drone.queue_free()
		deployed.erase(flight.base)
		returns.erase(drone)
	for fridge: String in orders.keys():
		var order: Dictionary = orders[fridge]
		var members: Array = home.refill_members(fridge)
		if members.is_empty() or home.fridge_slot(fridge).is_empty():
			clear_order(fridge)
			continue
		if order.member not in members:
			order.member = members.front()
		var front = drop_spot(fridge,order.member) if order.get("graph") != home.graph else order.get("front")
		order.graph = home.graph
		order.front = front
		if front == null:
			clear_order(fridge)
			continue
		if order.stage == Stage.READY:
			var parcel: Node3D = order.parcel
			if home.routines[order.member].timer <= 0 or home.routines[order.member].slot.get("drone_pickup") != fridge:
				parcel.position = parcel_ground(front)
			continue
		var drone: Node3D = order.drone
		order.elapsed += delta
		spin(drone,delta)
		if order.stage == Stage.ARRIVING or order.stage == Stage.LOADING:
			if not bases.has(order.base) or not home.workplace_ready(order.shop) or home.service_target(order.shop) != order.counter:
				clear_order(fridge)
				continue
			var counter_order: int = orders.values().find_custom(func(other):
				return other.stage <= Stage.LOADING and other.get("shop") == order.shop)
			if orders.keys()[counter_order] != fridge:
				order.elapsed = 0.0
				var parked: Node3D = bases[order.base]
				drone.global_transform = parked.global_transform
				order.start = drone.position
				order.facing = drone.rotation.y
				continue
			if order.stage == Stage.ARRIVING:
				if fly(drone,order.start,order.load,order.elapsed,order.facing):
					order.stage = Stage.LOADING
					order.elapsed = 0.0
				continue
			var register = null if home.stands.has(order.shop) else home.duty_slot(order.shop).key
			var worker: CharacterBody3D = home.serving_worker(order.shop,register)
			if worker == null or home.bakery_customer(order.shop) != null:
				order.wait += delta
				order.elapsed = 0.0
				if order.has("parcel"):
					order.parcel.hide()
				if order.wait >= 35.0:
					clear_order(fridge)
				continue
			load_parcel(fridge,order,worker)
			continue
		var ground := parcel_ground(front)
		var hover := ground+Vector3.UP*.68
		var t: float = order.elapsed
		if order.stage == Stage.FLYING:
			if fly(drone,order.load,hover,t):
				order.parcel.reparent(home.get_parent(),true)
				order.stage = Stage.DROPPING
				order.elapsed = 0.0
		else:
			var fall := clampf(t/.53,0.0,1.0)
			var bounce := maxf(0.0,sin((fall-.72)/.28*PI))*.065 if fall > .72 else 0.0
			order.parcel.position = hover.lerp(ground,minf(1.0,fall*fall*1.95))+Vector3.UP*bounce
			order.parcel.rotation.y = .35*fall
			if t >= .64:
				order.parcel.position = ground
				order.stage = Stage.READY
				return_to_base(order)

func fly(drone: Node3D, start: Vector3, end: Vector3, elapsed: float, facing := 0.0, landing := 0.0) -> bool:
	var height := maxf(CRUISE_HEIGHT,maxf(start.y,end.y)+2.0)
	var high_start := Vector3(start.x,height,start.z)
	var high_end := Vector3(end.x,height,end.z)
	var heading := high_end-high_start
	var leg := maxf(1.2,heading.length()/6.0)
	var up := smoothstep(0.0,1.0,elapsed)
	var across := smoothstep(1.0,1.0+leg,elapsed)
	var down := smoothstep(1.0+leg,2.25+leg,elapsed)
	drone.position = start.lerp(high_start,up).lerp(high_end,across).lerp(end,down)
	drone.rotation.y = lerp_angle(lerp_angle(facing,atan2(heading.x,heading.z),up),landing,down)
	drone.rotation.z = .16*sin(PI*across)
	return elapsed >= 2.25+leg

func load_parcel(fridge: String, order: Dictionary, worker: CharacterBody3D) -> void:
	var time: float = order.elapsed
	var drone: Node3D = order.drone
	drone.position = order.load+Vector3.UP*.035*sin(time*8.0)
	var direction := drone.position-worker.position
	worker.visual.rotation.y = atan2(direction.x,direction.z)
	worker.arms[0].rotation.x = -.8-.35*sin(minf(1.0,time/1.16)*PI)
	worker.arms[1].rotation.x = worker.arms[0].rotation.x
	worker.head_joint.rotation.x += .14*sin(minf(1.0,time/1.16)*PI)
	home.routines[worker].message = "Loading the grocery drone"
	if not order.has("parcel"):
		order.parcel = make_parcel()
	var parcel: Node3D = order.parcel
	parcel.show()
	var paws: Vector3 = worker.visual.to_global(Vector3(0,.60,.38))
	var reach := smoothstep(.17,1.12,time)
	parcel.position = paws.lerp(drone.position-Vector3.UP*.24,reach)+Vector3.UP*.15*sin(PI*reach)
	parcel.rotation.y = lerp_angle(worker.visual.rotation.y,0.0,reach)
	if time < 1.18:
		return
	var source: Dictionary = order.source
	paid.append(fridge)
	var bought: bool
	if source.has("register"):
		var products: Array[String] = [source.product]
		bought = home.checkout(order.member,source.register,products,home.duty_slot(order.shop).key)
	else:
		var previous: Dictionary = home.purchases.duplicate(true)
		home.stand_purchase(order.member)
		bought = home.save_state()
		if not bought:
			home.purchases = previous
	if not bought:
		paid.erase(fridge)
		clear_order(fridge)
		return
	parcel.reparent(drone,true)
	parcel.position = Vector3.DOWN*.24
	order.stage = Stage.FLYING
	order.elapsed = 0.0

func restore_parcel(fridge: String, member: CharacterBody3D) -> void:
	var front = drop_spot(fridge,member)
	if front == null:
		return
	var parcel := make_parcel()
	parcel.position = parcel_ground(front)
	orders[fridge] = {"stage":Stage.READY,"member":member,"parcel":parcel,"front":front,"graph":home.graph}

func parcel_ground(front: Vector3) -> Vector3:
	return front+Vector3(.25,.152,.18)

func animate_pickup(fridge: String, member: CharacterBody3D, progress: float) -> void:
	var order: Dictionary = orders[fridge]
	var ground := parcel_ground(order.front)
	var toward := ground-member.position
	member.visual.rotation.y = atan2(toward.x,toward.z)
	var bend := smoothstep(0.0,.44,progress)*(1.0-smoothstep(.55,1.0,progress))
	member.visual.position.y = -.22*bend
	member.visual.rotation.x = .48*bend
	for arm: Node3D in member.arms:
		arm.rotation.x = -.45-.58*bend
	var parcel: Node3D = order.parcel
	parcel.position = ground.lerp(member.visual.to_global(Vector3(.22,.42,.34)),smoothstep(.42,1.0,progress))
	parcel.rotation.y = lerp_angle(.35,member.visual.rotation.y,smoothstep(.42,1.0,progress))

func collect(fridge: String) -> Node3D:
	var parcel: Node3D = orders[fridge].parcel
	orders.erase(fridge)
	paid.erase(fridge)
	return parcel

func clear_order(fridge: String) -> void:
	var order: Dictionary = orders[fridge]
	if is_instance_valid(order.get("parcel")):
		order.parcel.queue_free()
	if order.has("drone"):
		return_to_base(order)
	orders.erase(fridge)

func return_to_base(order: Dictionary) -> void:
	var drone: Node3D = order.drone
	returns[drone] = {"base":order.base,"start":drone.position,"elapsed":0.0,"facing":drone.rotation.y}
	order.erase("drone")

func make_parcel() -> Node3D:
	var parcel := Node3D.new()
	parcel.name = "GroceryParcel"
	home.get_parent().add_child(parcel)
	Art.box(parcel,Vector3.ZERO,Vector3(.37,.30,.29),"d8a472")
	Art.box(parcel,Vector3.UP*.15,Vector3(.395,.045,.31),"ecc095")
	Art.box(parcel,Vector3.UP*.175,Vector3(.07,.012,.315),"fff0cc")
	Art.box(parcel,Vector3(0,.05,.148),Vector3(.07,.22,.012),"fff0cc")
	Art.oval(parcel,Vector3(.10,.05,.153),Vector3(.082,.082,.016),"dc7668")
	var leaf := Art.oval(parcel,Vector3(.128,.095,.157),Vector3(.054,.026,.014),"729956")
	leaf.rotation.z = .54
	return parcel

func spin(drone: Node3D, delta: float) -> void:
	for part: Node3D in drone.get_children():
		if part.has_meta("spin"):
			part.rotate_y(part.get_meta("spin")*delta*37.0)
