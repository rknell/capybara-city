extends SceneTree

const Town = preload("res://scripts/town.gd")
const Routine = preload("res://scripts/home_routine.gd")
const Drone = preload("res://scripts/grocery_drone.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	var town := Town.new()
	var path := "user://test-drone-%s" % OS.get_process_id()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(-18,8)))
	town.editor.extend_road(town.editor.center(Vector2i(20,8)))
	town.editor.commit()
	var grocery := town.editor.structure_template(Vector2i(1,1),Town.Facilities.GROCERY)
	var venue := Town.Facilities.RESTAURANT if "restaurant" in OS.get_cmdline_user_args() else Town.Facilities.CAFE
	var business := town.editor.structure_template(Vector2i(9,1),venue)
	town.editor.home_template(Vector2i(-7,1))
	town.editor.home_template(Vector2i(-14,1))
	var attendant := town.residents[0]
	var worker := town.residents[1]
	town.home.move_in(attendant)
	town.home.move_in(worker)
	check(town.home.assign_facility(grocery,attendant,true),"assign the grocery attendant")
	check(town.home.assign_facility(business,worker,true),"assign the business worker")
	town.home.game_time = 12.0*town.home.HOUR
	town.home.unlock_shop(grocery)
	town.home.unlock_shop(business)
	var routine: Routine = town.home.routines[worker]
	var grocer: Routine = town.home.routines[attendant]
	for actor in [routine,grocer]:
		for action in actor.queue.duplicate():
			actor.cancel(action)
		actor.chooses_own_activities = false
	for need in routine.needs:
		routine.needs[need] = 20.0
	var id: String = town.home.graph.structure_rooms[business].fridges.keys()[0]
	var register: int = town.home.graph.structure_rooms[grocery].register_id
	attendant.position = town.home.service_target(grocery)
	routine.request("Sleep")
	var short_walk := town.editor.center(Vector2i(18,8))
	var long_walk := town.editor.center(Vector2i(17,8))
	var shop: Vector3 = town.home.grocery_sources(worker)[0].at
	var seconds_per_tile: float = town.editor.STEP/Town.Resident.WALK_SPEED
	check(is_equal_approx(town.home.walk_seconds(short_walk,routine.route_between(short_walk,shop))/seconds_per_tile,30.0),
		"the boundary fixture is a 30-tile route to the grocer")
	check(is_equal_approx(town.home.walk_seconds(long_walk,routine.route_between(long_walk,shop))/seconds_per_tile,31.0),
		"the long fixture is a 31-tile route to the grocer")
	worker.position = long_walk
	var refill := Routine.refill_action(id)
	check(town.home.request_refill(id) == worker and town.home.grocery_drone.orders.is_empty() and refill in routine.queue,
		"without a placed drone base the worker uses the usual grocery errand")
	routine.cancel(refill)
	var base_cell := Vector2i(-1,10)
	var base_key := Vector4i(0,base_cell.x,base_cell.y,1)
	town.editor.tool = Town.Facilities.DELIVERY_DRONE
	town.editor.aim(town.editor.center(base_cell))
	town.editor.commit()
	var base: Node3D = town.editor.nodes.get(base_key)
	if base == null:
		check(false,"place a delivery drone using the Street build item")
		quit(1)
		return
	var parked := base.get_node("Drone") as Node3D
	check(parked.visible,"the drone starts at its base")
	worker.position = short_walk
	check(town.home.request_refill(id) == worker and town.home.grocery_drone.orders.is_empty() and refill in routine.queue,
		"a 30-tile grocery walk stays on foot even with a drone and low happiness")
	routine.cancel(refill)
	for need in routine.needs:
		routine.needs[need] = 85.0
	worker.position = long_walk
	check(town.home.request_refill(id) == worker,"a happy worker with a 31-tile walk calls the drone")
	var in_flight: Node3D = town.home.grocery_drone.orders.get(id,{}).get("drone")
	check(in_flight != null and in_flight.global_position.is_equal_approx(parked.global_position) and not parked.visible,
		"the dispatched drone starts at the placed base and leaves the pad empty")
	check(town.home.request_refill(id) == worker and town.home.grocery_drone.orders.size() == 1,"repeat requests keep one order")
	check(routine.queue == ["Sleep"],"dispatch leaves the worker free to meet their needs")
	var source: String = town.home.grocery_drone.orders.get(id,{}).get("source",{}).get("product","Apples")
	var initial := town.home.product_stock(register,source)
	var saw_loading := false
	var saw_flight := false
	var saw_doorstep := false
	var saw_pickup := false
	var saw_carry := false
	var saw_return := false
	var paid_save := ""
	for frame in 3600:
		await physics_frame
		saw_loading = saw_loading or grocer.message == "Loading the grocery drone"
		var order: Dictionary = town.home.grocery_drone.orders.get(id,{})
		saw_flight = saw_flight or order.get("stage") == Drone.Stage.FLYING
		saw_return = saw_return or (saw_doorstep and not town.home.grocery_drone.returns.is_empty() and not parked.visible)
		if order.get("stage") == Drone.Stage.READY and not saw_doorstep:
			var front: Vector3 = order.front
			check(not town.home.graph.room_at.has(town.editor.cell_at(front)),"parcel lands outside the business")
			check(town.home.food_stock(id) == 0,"drop-off leaves the fridge empty until someone collects the parcel")
			var cfg := ConfigFile.new()
			check(cfg.load(town.home.path) == OK and id in cfg.get_value("grocery","doorstep_parcels",[]),"paid parcel is checkpointed")
			paid_save = FileAccess.get_file_as_string(town.home.path)
			saw_doorstep = true
		saw_pickup = saw_pickup or routine.message == "Picking up the grocery parcel"
		saw_carry = saw_carry or (routine.groceries and routine.grocery_bag.name == &"GroceryParcel")
		if town.home.food_stock(id) == town.home.CAPACITY and parked.visible:
			break
	check(saw_return and parked.visible and town.home.grocery_drone.deployed.is_empty(),
		"the drone flies back to the original pad and becomes available again")
	check(saw_loading and saw_flight and saw_doorstep and saw_pickup and saw_carry,"attendant loads the drone, which flies, drops off its parcel, and the resident carries it inside")
	check(town.home.food_stock(id) == town.home.CAPACITY,"collecting and unpacking fills the business fridge")
	check(town.home.product_stock(register,source) == initial-1,"the drone purchases one grocery item")
	check(id not in town.home.grocery_drone.paid,"the completed parcel is cleared")
	worker.position = short_walk
	town.home.set_food(id,1)
	check(town.home.request_refill(id) == worker and not town.home.grocery_drone.orders.has(id)
		and refill in routine.queue,"the existing grocery errand still works at the walking limit")
	town.queue_free()
	await process_frame
	if not paid_save.is_empty():
		var file := FileAccess.open(path+".home",FileAccess.WRITE)
		file.store_string(paid_save)
		file.close()
		var layout := ConfigFile.new()
		check(layout.load(path+".plots") == OK,"save the placed drone with the town")
		var pieces: Dictionary = layout.get_value("world","pieces",{})
		pieces[base_key] = [Town.Facilities.DELIVERY_DRONE,0]
		layout.set_value("world","pieces",pieces)
		check(layout.save(path+".plots") == OK,"write a drone item from a pre-delivery save")
		town = Town.new()
		town.editor.path = path+".plots"
		town.home.path = path+".home"
		town.wardrobe_save_path = path+".wardrobe"
		root.add_child(town)
		check(town.home.grocery_drone.bases.size() == 1,"a previously placed drone becomes a working base after reload")
		town.home.routines[town.residents[1]].chooses_own_activities = false
		town.home.request_refill(id)
		check(town.home.grocery_drone.ready(id),"a paid delivery reloads as a parcel at the door")
		for frame in 3600:
			await physics_frame
			if town.home.food_stock(id) == town.home.CAPACITY:
				break
		check(town.home.food_stock(id) == town.home.CAPACITY,"the restored parcel can still refill the fridge")
		check(town.home.product_stock(register,source) == initial-1,"reloading preserves the single purchase")
		town.queue_free()
		await process_frame
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Grocery drone failures: ",failures)
	quit(int(failures > 0))
