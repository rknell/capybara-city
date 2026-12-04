extends SceneTree

const Town = preload("res://scripts/town.gd")
const Routine = preload("res://scripts/home_routine.gd")

var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",description)

func run() -> void:
	var town := Town.new()
	var suffix := str(OS.get_process_id())
	town.editor.path = "user://needs-layout-"+suffix+".cfg"
	town.home.path = "user://needs-home-"+suffix+".cfg"
	town.wardrobe_save_path = "user://needs-wardrobe-"+suffix+".cfg"
	var wardrobe := ConfigFile.new()
	wardrobe.set_value("Bean","child",false)
	check(wardrobe.save(town.wardrobe_save_path) == OK,"set up Bean as an adult shop worker")
	root.add_child(town)
	await physics_frame
	var hungry: Routine = town.home.routines[town.residents[1]]
	var starter_fullness: float = hungry.needs.Hunger
	hungry.needs.Hunger = 5.0
	hungry.choose_activity()
	hungry.record_activity()
	check(hungry.activity_history.back().detail.contains("No reachable meal"),"activity history explains why a hungry resident cannot eat")
	hungry.needs.Hunger = starter_fullness
	var home_cell := Vector2i(1,1)
	var work_cell := Vector2i(9,1)
	var west_shop := Vector2i(-7,1)
	var east_shop := Vector2i(17,1)
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(-16,8)))
	town.editor.extend_road(town.editor.center(Vector2i(30,8)))
	town.editor.commit()
	town.editor.home_template(home_cell)
	town.editor.home_template(west_shop,true)
	town.editor.home_template(east_shop,true)
	var west_pickup := grocery_pickup(town,west_shop)
	var east_pickup := grocery_pickup(town,east_shop)
	town.select_index(0)
	town.hud.home_buttons["Move in"].pressed.emit()
	town.hud.bed_options.rows[0].pressed.emit()
	var member := town.residents[0]
	var routine: Routine = town.home.routines[member]
	var id: String = town.home.graph.room_at[home_cell].fridges.keys()[0]
	var fridge: Dictionary = town.home.fridge_slot(id)
	check(town.home.food_stock(id) == 4,"a new fridge starts with four portions")
	routine.needs.Hunger = 20.0
	town._open_residents()
	check(town.hud.need_trends["Hunger"].text == "<","fullness still falls while walking to the fridge")
	var saw_recovery := false
	for frame in 900:
		await physics_frame
		if routine.message == "Eating from the fridge":
			saw_recovery = saw_recovery or (town.hud.need_trends["Hunger"].text == ">>>" and town.hud.need_trends["Hygiene"].text == "<" and town.hud.happiness_trends[0].text.begins_with(">"))
		if routine.message == "Sleeping in bed":
			break
	check(saw_recovery,"eating marks fast fullness recovery and a rising happiness trend")
	await physics_frame
	check(town.hud.need_trends["Hunger"].text == "<" and town.hud.need_trends["Tiredness"].text.begins_with(">"),"after the meal only the active sleep need recovers")
	await process_frame
	tap(town.hud.activity_button.get_global_rect().get_center())
	await physics_frame
	await physics_frame
	var history := town.hud.activity_log.text
	check(town.hud.activity_page.is_visible_in_tree() and not town.hud.stats_page.is_visible_in_tree(),"Activities opens from the resident stats")
	check(history.contains("Sleeping in bed (ongoing)") and history.contains("Eating from the fridge")
		and history.contains(" Fullness") and history.find("Sleeping in bed") < history.find("Eating from the fridge"),
		"the latest activity comes first and a finished meal shows its fullness gain")
	await process_frame
	tap(town.hud.activity_button.get_global_rect().get_center())
	check(town.hud.stats_page.is_visible_in_tree(),"Back to stats returns to the need meters")
	town.hud.show_residents(false)
	check(town.home.food_stock(id) == 3,"a completed meal consumes exactly one portion")
	check(routine.message == "Sleeping in bed","move-in sleep follows the meal")

	var node: Node3D = town.editor.nodes[fridge.key]
	await process_frame
	tap(town.camera.unproject_position(node.position+Vector3(0,.55,.2)))
	check(town.hud.fridge_panel.visible and town.hud.fridge_status.text.begins_with("3 / 6"),"tapping the fridge shows its own stock")
	await process_frame
	tap(town.hud.refill_button.get_global_rect().get_center())
	check(routine.message == "Sleeping in bed" and routine.queue == ["Sleep",Routine.refill_action(id)],"refill waits for the active task")
	check(town.home.request_refill(id) == member and routine.queue.size() == 2,"repeat requests reuse the same assignee")
	town.select_index(1)
	await process_frame
	tap(town.camera.unproject_position(node.position+Vector3(0,.55,.2)))
	await process_frame
	var assignee := town.hud.fridge_assignee_reference
	check(assignee.is_visible_in_tree() and assignee.icon != null and assignee.text.begins_with(member.resident_name + " will refill"),"fridge shows the assigned resident's portrait")
	tap(assignee.get_global_rect().get_center())
	check(town.selected == member and town.view == Town.View.FOLLOW and not town.hud.fridge_panel.visible,"tapping the portrait opens the assignee's profile and follows them")
	check(town.hud.queue_status.text == "Sleeping in bed\nTo-do list · Sleep → Refill fridge","profile shows the current activity and ordered to-do list")
	var market_seen := false
	for frame in 1600:
		await physics_frame
		market_seen = market_seen or (not routine.groceries and not routine.waypoints.is_empty() and routine.waypoints.back().is_equal_approx(west_pickup))
		if town.home.food_stock(id) == 6:
			break
	check(market_seen and town.home.food_stock(id) == 6,"resident walks to the closest grocer and returns to refill")
	town._open_fridge(fridge.key)
	check(not assignee.is_visible_in_tree(),"a completed refill hides the assignment portrait")
	town._close_fridge()
	town.set_view(Town.View.TOWN)

	var cart := Vector4i(0,-2,4,1)
	town.editor.tool = "Fast food cart"
	town.editor.aim(town.editor.center(Vector2i(cart.y,cart.z)))
	town.editor.commit()
	var cart_id: String = town.editor.pieces[cart][2]
	town.editor.structure_template(Vector2i(-14,1),Town.Facilities.HOME)
	town.home.move_in(town.residents[1])
	for action: String in town.home.routines[town.residents[1]].queue.duplicate():
		town.home.routines[town.residents[1]].cancel(action)
	check(town.home.assign_stand(cart_id,town.residents[1]),"assign a food cart worker")
	town.home.game_time = 23.0*town.home.HOUR
	check(not town.home.workplace_ready(cart_id),"staffed food carts close in the evening")
	town.home.game_time = town.home.SHOP_OPEN
	town.home.set_food(id,0)
	routine.needs.Hunger = 0
	town.home.next_decision = 0
	await physics_frame
	await physics_frame
	check(routine.queue == ["Eat",Routine.refill_action(id)],"an empty fridge queues a food cart meal and one restock")
	for frame in 1300:
		await physics_frame
		if routine.needs.Hunger >= 99.0:
			break
	check(routine.needs.Hunger >= 99.0 and town.home.food_stock(id) == 0,"a food cart meal satisfies hunger before the refill")
	for frame in 1400:
		await physics_frame
		if town.home.food_stock(id) == 6:
			break
	check(town.home.food_stock(id) == 6,"empty fridge is automatically replenished")
	town.home.assign_stand(cart_id,null)

	town.editor.home_template(work_cell)
	var work_id: String = town.home.graph.room_at[work_cell].fridges.keys()[0]
	var worker := town.residents[2]
	town.select_index(2)
	town._home_action("Work")
	check(town.hud.work_button.disabled and worker not in town.home.workers,"legacy shop duty also requires a reachable assigned bed")
	var worker_home_id := town.editor.structure_template(Vector2i(24,1),Town.Facilities.HOME)
	var worker_bed: String = town.home.graph.structure_rooms[worker_home_id].beds.keys()[0]
	check(town.home.assign_bed(worker,worker_bed),"assign a bed in a separate home from the shop")
	town._home_action("Work")
	var worker_routine: Routine = town.home.routines[worker]
	for queued in worker_routine.queue.duplicate():
		worker_routine.cancel(queued)
	worker_routine.needs.Hunger = 90.0
	worker.position = town.editor.center(work_cell+Vector2i(2,5))
	town.home.set_food(work_id,1)
	town.home.next_decision = 0
	await physics_frame
	await physics_frame
	check(town.home.refill_assignee(work_id) == worker,"a low workplace fridge dispatches its assigned worker")
	var east_shop_seen := false
	for frame in 1800:
		await physics_frame
		east_shop_seen = east_shop_seen or (not worker_routine.groceries and not worker_routine.waypoints.is_empty() and worker_routine.waypoints.back().is_equal_approx(east_pickup))
		if town.home.food_stock(work_id) == 6:
			break
	check(east_shop_seen and town.home.food_stock(work_id) == 6,"worker uses the closer market and returns groceries to the shop")
	var old_key: Vector4i = town.home.fridge_slot(work_id).key
	town.editor.grab(old_key)
	town.editor.aim(town.editor.center(Vector2i(12,3)))
	town.editor.commit()
	check(town.home.fridge_slot(work_id).get("key") == Vector4i(0,12,3,1) and town.home.food_stock(work_id) == 6,"moving a fridge preserves its stock")

	var other: Routine = town.home.routines[town.residents[1]]
	for actor in [routine,other]:
		for queued in actor.queue.duplicate():
			actor.cancel(queued)
		for need in actor.needs:
			actor.needs[need] = 85.0
		actor.retry = 0.0
	routine.needs.Friendship = 2.0
	var expected_happiness := (85.0*(routine.needs.size()-1)+2.0)/routine.needs.size()
	check(is_equal_approx(routine.happiness(),expected_happiness),"happiness averages all needs")
	routine.choose_activity()
	town = reopen(town)
	routine = town.home.routines[town.residents[0]]
	other = town.home.routines[town.residents[1]]
	worker = town.residents[2]
	check(routine.chat_partner == other.resident and other.chat_partner == routine.resident,"pending chat restores both participants")
	for frame in 1500:
		await physics_frame
		if routine.needs.Friendship > 95:
			break
	check(routine.needs.Friendship > 95 and other.needs.Friendship > 95,"a completed chat meets both residents' friendship need")
	routine.needs.Hygiene = 0
	routine.needs.Boredom = 0
	for frame in 1800:
		await physics_frame
		if routine.needs.Hygiene > 90 and routine.needs.Boredom > 90:
			break
	check(routine.needs.Hygiene > 90 and routine.needs.Boredom > 90,"washing and playing meet their corresponding needs")

	worker_routine = town.home.routines[worker]
	worker_routine.needs.Hunger = 20.0
	for queued in worker_routine.queue.duplicate():
		worker_routine.cancel(queued)
	town.home.set_food(work_id,6)
	var worker_home = town.home.bed_plot(worker_routine.bed_id)
	town.home.set_food(worker_home.fridges.keys()[0],0)
	worker.position = town.editor.center(work_cell+Vector2i(2,5))
	worker_routine.request("Eat")
	for frame in 1000:
		await physics_frame
		if town.home.food_stock(work_id) == 5 and "Eat" not in worker_routine.queue:
			break
	check(town.home.food_stock(work_id) == 5 and town.home.food_stock(id) == 6,"workers use and deplete their own fridge independently")

	town = await resume_grocery_trip(town,id)
	check(town.home.food_stock(work_id) == 5,"workplace stock survives reload")
	check(town.residents[2] in town.home.workers,"work assignment survives reload")
	var reloaded_routine: Routine = town.home.routines[town.residents[0]]
	check(reloaded_routine.activity_history.size() > 1,"activity history survives a town reload")
	town.home.game_time += town.home.DAY
	reloaded_routine.record_activity()
	check(reloaded_routine.activity_history.size() <= 2,"activities that finished outside the last day expire")
	town = reopen_legacy_save(town,id)
	wardrobe.set_value("Bean","child",true)
	check(wardrobe.save(town.wardrobe_save_path) == OK,"restore Bean as a child")
	town = reopen(town,false)
	var child := town.residents[2]
	check(town.home.assign_bed(child,worker_bed) and town.home.has_reachable_bed(child)
		and town.home.has_workplace(),"give the child a reachable bed and an available shop")
	town.select_index(2)
	town._home_action("Work")
	check(not town.hud.work_button.visible and child not in town.home.workers,"children are never offered shop duty")
	DirAccess.remove_absolute(town.home.path)
	DirAccess.remove_absolute(town.editor.path)
	DirAccess.remove_absolute(town.wardrobe_save_path)
	print("Needs failures: ",errors)
	quit(int(errors > 0))

func grocery_pickup(town: Town, cell: Vector2i) -> Vector3:
	var shop = town.home.graph.room_at[cell]
	check(shop.grocery_problem.is_empty(),"the grocery fixture is open and reachable")
	return town.editor.center(shop.slots["Trolley return"].at)

func resume_grocery_trip(town: Town, id: String) -> Town:
	var profile: Routine = town.home.routines[town.residents[0]]
	var action := Routine.refill_action(id)
	for queued in profile.queue.duplicate():
		profile.cancel(queued)
	town.home.set_food(id,4)
	town.home.request_refill(id)
	profile.request("Sleep")
	var departure: Vector3 = profile.resident.position
	for frame in 300:
		await physics_frame
		if profile.resident.position.distance_to(departure) > .5 and profile.message.begins_with("Walking to "):
			break
	check(profile.resident.position.distance_to(departure) > .5 and not profile.groceries,"resident is on the outbound leg")
	var shop_id := profile.checkout_plot
	var product := profile.refill_product
	var initial_stock := town.home.product_stock(shop_id,product)
	var expected_needs := profile.needs.duplicate()
	var expected_position: Vector3 = profile.resident.position
	town = reopen(town)
	profile = town.home.routines[town.residents[0]]
	var same_needs := expected_needs.keys().all(func(need): return is_equal_approx(expected_needs[need],profile.needs[need]))
	check(same_needs and profile.resident.position.is_equal_approx(expected_position),"closing preserves all needs and the trip position")
	check(profile.queue == [action,"Sleep"] and not profile.groceries,"outbound refill and following task reload in order")
	check(profile.checkout_plot == shop_id and not product.is_empty(),"outbound refill retains the selected shop and product")
	for frame in 1500:
		await physics_frame
		if profile.shopping_step == 3:
			break
	check(profile.shopping_step == 3 and town.home.product_stock(shop_id,product) == initial_stock-1,"checkout charges once before the trolley return")
	town = reopen(town,false)
	profile = town.home.routines[town.residents[0]]
	check(profile.shopping_step == 3 and town.home.product_stock(shop_id,product) == initial_stock-1,"checkout and trolley return are checkpointed together")
	for frame in 1500:
		await physics_frame
		if profile.groceries:
			break
	check(profile.groceries and town.home.food_stock(id) == 4,"resident buys groceries after resuming the outbound trip")
	town = reopen(town)
	profile = town.home.routines[town.residents[0]]
	check(profile.groceries and profile.message == "Bringing groceries to the fridge","return leg reloads with groceries in hand")
	var visited_store_again := false
	for frame in 1500:
		await physics_frame
		visited_store_again = visited_store_again or profile.message == "Buying groceries"
		if town.home.food_stock(id) == 6:
			break
	check(not visited_store_again and town.home.food_stock(id) == 6 and profile.queue == ["Sleep"],"resident delivers once, then continues their queue")
	check(town.home.product_stock(shop_id,product) == initial_stock-1,"reloading either return leg does not charge again")
	var checkpoint := ConfigFile.new()
	check(checkpoint.load(town.home.path) == OK,"completed refill is checkpointed")
	var saved: Dictionary = checkpoint.get_value("home","routines",{})
	check(checkpoint.get_value("home","food",{}).get(id) == 6 and saved.get(profile.resident.resident_id,{}).get("queue") == ["Sleep"],"saved stock and queue agree after delivery")
	return town

func reopen_legacy_save(town: Town, fridge_id: String) -> Town:
	var bed: String = town.home.households[town.residents[0]].bed_id
	var cfg := ConfigFile.new()
	cfg.set_value("home","beds",{"Pip":bed})
	cfg.set_value("home","food",{fridge_id:2})
	check(cfg.save(town.home.path) == OK,"write a household save without resident snapshots")
	town = reopen(town,false)
	var routine: Routine = town.home.routines[town.residents[0]]
	check(routine.bed_id == bed and routine.queue == ["Eat","Sleep"] and town.home.food_stock(fridge_id) == 2,"older saves load assignments and stock with the original starting routine")
	check(routine.activity_history.is_empty(),"older saves start with an empty activity history")
	return town

func reopen(town: Town, save_on_close := true) -> Town:
	if save_on_close:
		town.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var reloaded := Town.new()
	reloaded.editor.path = town.editor.path
	reloaded.home.path = town.home.path
	reloaded.wardrobe_save_path = town.wardrobe_save_path
	# Remove the old world's colliders before checking the save.
	root.remove_child(town)
	town.queue_free()
	root.add_child(reloaded)
	return reloaded

func tap(at: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		root.push_input(event,true)
