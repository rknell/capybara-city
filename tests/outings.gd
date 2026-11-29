extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
var path := "user://test-outings-%s" % OS.get_process_id()
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> Town:
	var town := Town.new()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	town.home.next_decision = 10000.0
	return town

func wait_for(condition: Callable, frames := 1000) -> bool:
	for frame in frames:
		if condition.call():
			return true
		await physics_frame
	return false

func run() -> void:
	var town := open_town()
	var editor := town.editor
	var home := town.home
	var first = home.routines[town.residents[0]]
	var second = home.routines[town.residents[1]]
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-27,7)))
	editor.extend_road(editor.center(Vector2i(30,7)))
	editor.commit()
	for i in 2:
		editor.structure_template(Vector2i(-24+i*6,1),Facilities.HOME)
	town._create_resident(town.home.free_beds()[0],"Chef","ecc38e",0,0)
	town._create_resident(town.home.free_beds()[0],"Waiter","f1d29e",0,0)
	var chef := town.residents[3]
	var waiter := town.residents[4]
	town.set_view(Town.View.TOWN)
	for worker in [chef,waiter]:
		var routine = home.routines[worker]
		for action in routine.queue.duplicate():
			routine.cancel(action)
	var cafe := editor.structure_template(Vector2i(-12,1),"Café")
	var restaurant := editor.structure_template(Vector2i(-6,1),Facilities.RESTAURANT)
	var cinema := editor.structure_template(Vector2i(0,1),Facilities.CINEMA)
	var sushi := editor.structure_template(Vector2i(8,0),Facilities.SUSHI)
	var grocery := editor.structure_template(Vector2i(24,1),Facilities.GROCERY)
	check(not cafe.is_empty() and not restaurant.is_empty() and not cinema.is_empty() and not sushi.is_empty(),"place outing venue templates")
	if failures > 0:
		quit(1)
		return
	var water := Vector2i(17,3)
	town._build_action("Build")
	town._build_action("Type:"+Facilities.OUTDOORS)
	town._build_action("Water")
	check(editor.tool == "Water","the outdoor build palette offers water")
	town.town_focus = editor.center(water)
	town._update_camera()
	var first_tile := town.camera.unproject_position(editor.center(water)+Vector3.UP*.06)
	var last_tile := town.camera.unproject_position(editor.center(water+Vector2i.ONE)+Vector3.UP*.06)
	town.mouse_button = MOUSE_BUTTON_LEFT
	town.mouse_start = first_tile
	town._begin_build(first_tile)
	town._build_drag(first_tile,last_tile)
	town._finish_placement(last_tile,true)
	town.mouse_button = MOUSE_BUTTON_NONE
	town._build_action("Done")
	check(home.graph.surface(water) == "Water" and home.graph.surface(water+Vector2i(1,1)) == "Water","paint one connected water area")
	check(home.town_route(editor.center(water-Vector2i.RIGHT),editor.center(water)).is_empty(),"water tiles block walking")
	check(home.can_visit(Facilities.FISHING,first.resident),"shore fishing needs no workers")
	town.use_structure("Café",cafe)
	check("Chair" in town.build_options("Furniture"),"the café catalog offers chairs")
	var cafe_layout := editor.pieces.duplicate()
	cafe_layout[Vector4i(0,-10,1,1)] = ["Chair",1]
	cafe_layout[Vector4i(0,-9,2,1)] = ["Chair",0]
	cafe_layout[Vector4i(0,-3,2,1)] = ["Chair",0]
	editor.apply(cafe_layout)
	check(home.assign_facility(grocery,waiter,true),"assign a grocer for ingredient trips")
	var register: int = home.graph.structure_rooms[grocery].register_id
	var food_fridges := {}
	for id in [cafe,restaurant]:
		check(home.assign_facility(id,chef,true),"assign someone to stock the venue")
		var kitchen = home.graph.structure_rooms[id]
		var food_fridge: String = kitchen.fridges.keys()[0]
		food_fridges[id] = food_fridge
		var food_key: Vector4i = kitchen.fridges[food_fridge].key
		check(home.food_stock(food_fridge) == 0 and not home.can_visit(id,first.resident),"a new venue starts with an empty fridge")
		editor.demolish(food_key)
		check(not home.facility_ready(id) and "○ Missing Fridge" in home.building_checklist(id,home.facility_type(id)),
			"a food fridge is required at " + home.facility_type(id))
		editor.undo()
		check(home.facility_ready(id) and home.dining_stock(id) == 0,"undo restores the empty fridge")
		var apples := home.product_stock(register,"Apples")
		if id == cafe:
			home.next_decision = 0.0
			home.decide(0.0)
			home.next_decision = 10000.0
			check(home.refill_assignee(food_fridge) == chef,"an empty venue fridge dispatches assigned staff")
		else:
			check(town._open_fridge(food_key) and not town.hud.refill_button.disabled,"a manager can request a grocery trip")
			town.hud.refill_button.pressed.emit()
			town._close_fridge()
		check(await wait_for(func(): return home.food_stock(food_fridge) == home.CAPACITY,2600),
			"staff bring groceries back to " + home.facility_type(id))
		check(home.product_stock(register,"Apples") == apples-1,"the refill buys stock through grocery checkout")
		for action in first.queue.duplicate():
			first.cancel(action)
		for action in second.queue.duplicate():
			second.cancel(action)
	check(home.assign_facility(restaurant,chef,true) and home.facility_ready(restaurant),"restaurant opens with a chef alone")
	check(home.assign_facility(restaurant,waiter,true) and home.restaurant_waiter(restaurant) == waiter,"assign optional waiter")
	check(home.assign_facility(restaurant,chef,false) and not home.facility_ready(restaurant),"a waiter keeps the role when the chef leaves")
	check(home.assign_facility(restaurant,chef,true),"restore the chef")
	var room = home.graph.structure_rooms[restaurant]
	check(room.slots.has(Facilities.DRINKS) and room.guest_seats.size() >= 2,"restaurant provides a drinks fridge and physical chairs")
	town.use_structure(Facilities.RESTAURANT,restaurant)
	check(Facilities.SERVICE_COUNTER in town.build_options("Appliances") and Facilities.BUS_CART in town.build_options("Furniture"),
		"restaurant catalog offers the service counter and bus cart")
	check(Facilities.SUSHI_ROBOT not in town.build_options("Appliances"),"the sushi robot belongs to the sushi train")
	check(Facilities.FERN in town.build_options("Furniture") and town.build_options("Outdoors").is_empty(),
		"the restaurant offers potted ferns in Furniture")
	town.use_structure(Facilities.OUTDOORS)
	check(Facilities.FERN in town.build_options("Outdoors") and Facilities.DELIVERY_DRONE in town.build_options("Outdoors"),
		"outdoor tools offer potted ferns and the delivery drone")
	town.use_structure(Facilities.RESTAURANT,restaurant)
	var counter := Vector4i(0,-5,1,1)
	check(room.slots.get(Facilities.SERVICE_COUNTER,{}).get("key") == counter,"restaurant template has a reachable service counter")
	editor.demolish(counter)
	check(not home.facility_ready(restaurant) and "○ Missing Service counter" in home.building_checklist(restaurant,Facilities.RESTAURANT),
		"a restaurant missing its service counter closes and explains why")
	editor.undo()
	check(home.facility_ready(restaurant),"restoring the service counter reopens the restaurant")
	var props := {Facilities.BUS_CART:Vector2i(-3,4),Facilities.DELIVERY_DRONE:Vector2i(-3,5)}
	for item: String in props:
		editor.tool = item
		editor.aim(editor.center(props[item]))
		editor.commit()
	check(editor.pieces.get(Vector4i(0,-3,4,1),[""])[0] == Facilities.BUS_CART,"place the bus cart")
	var drone := editor.nodes.get(Vector4i(0,-3,5,1)) as Node3D
	check(drone != null and drone.has_node("Drone"),"place the delivery drone with a hover pivot")
	if drone != null and drone.has_node("Drone"):
		var flyer := drone.get_node("Drone") as Node3D
		check(await wait_for(func(): return flyer.position.y > .96,90),"placed delivery drone hovers")
	var fridge: Vector4i = room.slots[Facilities.DRINKS].key
	editor.demolish(fridge)
	check(not home.facility_ready(restaurant),"a missing drinks fridge closes the restaurant")
	editor.undo()

	first.relocate(editor.center(Vector2i(-4,5)))
	second.relocate(editor.center(Vector2i(-5,5)))
	chef.position = editor.center(home.duty_slot(restaurant).at)
	waiter.position = editor.center(home.graph.structure_rooms[restaurant].waiter_slot.at)
	home.change_friendship(first.resident,second.resident,2)
	check(not home.start_friendly_visit(first,restaurant),"two hearts cannot reserve a joint dinner")
	home.change_friendship(first.resident,second.resident,1)
	home.set_food(food_fridges[restaurant],1)
	check(not home.start_friendly_visit(first,restaurant),"one portion cannot feed a pair")
	home.set_food(food_fridges[restaurant],2)
	first.needs.Hunger = 20.0
	first.choose_activity()
	check(first.outing_partner == second.resident and first.visit_id == restaurant,"a hungry resident prefers dining with a friend")
	check(await wait_for(func(): return first.resident.sitting and second.resident.sitting),"both friends sit down together")
	check(first.slot.group == second.slot.group and first.resident.position != second.resident.position,"friends occupy different chairs at the same table")
	check(await wait_for(func(): return home.routines[waiter].message == "Serving drinks at the table"),"waiter reaches the diners")
	check(await wait_for(func(): return first.visit_id.is_empty() and second.visit_id.is_empty()),"both diners finish together")
	check(first.needs.Hunger > 95 and second.needs.Hunger > 95,"the meal restores both residents' fullness")
	check(home.food_stock(food_fridges[restaurant]) == 0 and not home.can_visit(restaurant,first.resident),
		"dinner uses the last two portions and the restaurant stops accepting guests")
	check(home.save_state(),"save the waiter and friendship roles")

	town.use_structure(Facilities.SUSHI,sushi)
	check(Facilities.SUSHI_ROBOT in town.build_options("Appliances"),"the sushi train offers the optional delivery robot")
	var sushi_origin: Vector2i = editor.structures[sushi].cell
	var chair_cell := sushi_origin+Vector2i(2,2)
	var chair_key := Vector4i(0,chair_cell.x,chair_cell.y,1)
	var chair: Node3D = editor.nodes[chair_key]
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	for approach in [Vector2i.LEFT,Vector2i.DOWN]:
		var aisle := editor.center(chair_cell+approach)
		first.relocate(aisle)
		check(town.interaction_label() == "Sit in chair","Play as offers the belt-facing chair from the aisle without a chef")
		town.interact()
		check(first.resident.sitting and first.manual_seat == chair
			and first.resident.visual.basis.z.is_equal_approx(Vector3.FORWARD),"the seated resident faces the belt")
		if first.resident.sitting:
			town.interact()
			check(not first.resident.sitting and first.resident.position.is_equal_approx(aisle),"standing returns the resident to the aisle")
	town.set_view(Town.View.TOWN)
	var dock_cell: Vector2i = editor.structures[sushi].cell+Vector2i(0,3)
	var dock_key := Vector4i(0,dock_cell.x,dock_cell.y,1)
	town._build_action("Appliances")
	town._build_action(Facilities.SUSHI_ROBOT)
	editor.aim(editor.center(dock_cell))
	editor.commit()
	var dock := editor.nodes.get(dock_key) as Node3D
	var robot := dock.get_node_or_null("SushiRobot") as Node3D if dock != null else null
	check(robot != null,"place the sushi delivery robot")
	for id in [cafe,cinema,sushi]:
		check(home.assign_facility(id,chef,true) and home.facility_ready(id),"open "+home.facility_type(id))
		if not home.facility_ready(id):
			continue
		var target: Vector2i = editor.structures[id].cell
		first.relocate(editor.center(target+Vector2i(2,5)))
		second.relocate(editor.center(target+Vector2i(1,5)))
		chef.position = editor.center(home.duty_slot(id).at)
		check(home.start_friendly_visit(first,id),"reserve joint seats at "+home.facility_type(id))
		check(await wait_for(func(): return first.resident.sitting and second.resident.sitting),"friends sit together at "+home.facility_type(id))
		if id == cafe:
			check(first.slot.has("chair") and second.slot.has("chair") and first.slot.get("chair") != second.slot.get("chair"),
				"friends use separate chairs at the café table")
			var lifts := {}
			for frame in 190:
				for guest in [first,second]:
					if guest.food == null:
						continue
					for prop in ["CoffeeCup","CakeSlice"]:
						var item: Node3D = guest.food.get_node_or_null(prop)
						if item != null and item.position.y > .85:
							lifts[guest.resident.resident_id+prop] = true
				if lifts.size() == 4:
					break
				await physics_frame
			check(lifts.size() == 4 and first.message.begins_with("Chatting over coffee and cake"),
				"both café friends sip coffee and eat cake while chatting")
		if id == cinema:
			var screen: Vector2i = first.slot.group
			check(editor.nodes[Vector4i(0,screen.x,screen.y,1)].get_meta("screening",false),"cinema plays the animated short")
		if id == sushi and robot != null:
			var guest = first if not first.food.visible else second
			check(not guest.food.visible and robot.has_meta("delivery"),"the guest waits for the robot's sushi")
			check(await wait_for(func(): return robot.position.length() > .2),"the robot leaves its dock")
			check(await wait_for(func(): return guest.food.visible),"the robot delivers the guest's sushi")
			check(await wait_for(func(): return not robot.has_meta("delivery") and robot.position.is_zero_approx()),"the robot returns to its dock")
		first.cancel(first.FACILITY+id)
		check(first.visit_id.is_empty() and second.visit_id.is_empty() and not first.resident.sitting and not second.resident.sitting,"canceling a visit frees both seats")
		if id == cafe:
			check(home.food_stock(food_fridges[cafe]) == home.CAPACITY,"canceling a meal releases its reserved portions")
			check(first.food == null and second.food == null,"canceling the café outing clears both sets of refreshments")
			first.request(first.FACILITY+id)
			check(await wait_for(func(): return first.message == "Reading the newspaper" and first.resident.head_joint.rotation.x > .1),
				"a solo café guest sits and looks down to read")
			check(first.resident.sitting and first.food != null and first.food.name == &"Newspaper",
				"the solo café guest holds an open newspaper")
			check(await wait_for(func(): return first.visit_id.is_empty()),"the solo café visit finishes")
			check(first.food == null and not first.resident.sitting,"finishing the solo visit clears the newspaper and seat")
			check(home.food_stock(food_fridges[cafe]) == home.CAPACITY-1,"a solo café visit uses one portion")

	var track: Vector2i = editor.structures[sushi].cell+Vector2i(2,0)
	check(editor.sushi_loops.size() == 4 and editor.sushi_plates.get_child_count() == 4,"the sushi train has plates on its closed circuit")
	if editor.sushi_plates.get_child_count() > 0:
		var plate: Node3D = editor.sushi_plates.get_child(0)
		var start := plate.position
		check(await wait_for(func(): return plate.position.distance_to(start) > .1),"sushi plates move along the belt")
	editor.demolish(Vector4i(0,track.x,track.y,1))
	check(editor.sushi_loops.is_empty() and not home.facility_ready(sushi),"breaking the belt stops the train and closes the venue")
	editor.undo()
	check(home.facility_ready(sushi),"reconnecting the belt restores service")

	var widened := editor.pieces.duplicate()
	for z in 2:
		var middle := Vector4i(0,track.x+1,track.y+z,1)
		widened[middle+Vector4i(0,1,0,0)] = widened[middle]
		widened[middle] = [Facilities.TRACK[0],1]
	editor.apply(widened)
	check(editor.sushi_loops.size() == 6 and home.facility_ready(sushi),"straight pieces extend a custom working loop")
	var served_belt := Vector4i(0,track.x+1,track.y+1,1)
	check(not editor.nodes[served_belt].has_node("UnreachableWarning"),
		"a belt segment boxed in by track and a reachable chair has no warning")
	editor.demolish(Vector4i(0,track.x,track.y,1))
	check(editor.nodes[served_belt].has_node("UnreachableWarning"),
		"the boxed-in segment warns again when the loop breaks")
	editor.undo()
	editor.undo()

	first.relocate(editor.center(water+Vector2i(0,-1)))
	second.relocate(editor.center(water+Vector2i(1,-1)))
	check(home.start_friendly_visit(first,Facilities.FISHING),"friends reserve separate spots on the same shore")
	check(await wait_for(func(): return first.message.begins_with("Fishing with") and second.message.begins_with("Fishing with")),"friends begin fishing together")
	var next := editor.pieces.duplicate()
	for tile in [water,water+Vector2i.RIGHT,water+Vector2i.DOWN,water+Vector2i.ONE]:
		next.erase(Vector4i(0,tile.x,tile.y,0))
	editor.apply(next)
	check(first.visit_id.is_empty() and second.visit_id.is_empty() and not home.facility_ready(Facilities.FISHING),"removing the water releases both fishing spots")
	editor.undo()
	first.relocate(editor.center(water+Vector2i(0,-1)))
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	check(town.interaction_label() == "Fish from the shore","offer fishing in Play as")
	town.interact()
	check(await wait_for(func(): return first.message == "Fishing"),"Play as begins free solo fishing")
	check(await wait_for(func(): return first.visit_id.is_empty()),"solo fishing finishes")
	check(home.save_state(),"save the town")
	town.free()

	town = open_town()
	check(town.home.food_stock(food_fridges[cafe]) == town.home.CAPACITY-1
		and town.home.food_stock(food_fridges[restaurant]) == 0,"both fridges retain their own stock on reload")
	check(town.editor.sushi_loops.size() == 4 and town.home.can_visit(Facilities.FISHING,town.residents[0]),"the sushi circuit and water survive reload")
	check(town.editor.pieces.get(dock_key,[""])[0] == Facilities.SUSHI_ROBOT,"the sushi robot survives reload")
	check(town.home.restaurant_waiter(restaurant) != null,"waiter role survives reload")
	check(town.editor.pieces.get(counter,[""])[0] == Facilities.SERVICE_COUNTER
		and town.editor.pieces.get(Vector4i(0,-6,4,1),[""])[0] == Facilities.FERN,
		"the restaurant service counter and entrance fern survive reload")
	for item: String in props:
		var cell: Vector2i = props[item]
		check(town.editor.pieces.get(Vector4i(0,cell.x,cell.y,1),[""])[0] == item,item+" survives reload")
	check(town.home.are_friends(town.residents[0],town.residents[1]),"the outing threshold survives reload")
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Outing failures: ",failures)
	quit(failures)
