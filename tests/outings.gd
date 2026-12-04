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

func check_square_cafe(town: Town, barista: CharacterBody3D) -> void:
	var editor := town.editor
	var home := town.home
	var anchor := Vector2i(16,-1)
	var layout := editor.pieces.duplicate()
	var placed := editor.place_template(layout,anchor,Facilities.CAFE,0,{},Vector2i(6,6))
	check(placed,"place the larger café for testing four guests")
	if not placed:
		town.free()
		finish()
		return
	var id := editor.new_piece_id()
	var sites := editor.structures.duplicate()
	sites[id] = {"type":Facilities.CAFE,"cell":anchor}
	for tile in [Vector2i(1,0),Vector2i(3,0),Vector2i(2,2),Vector2i(3,2),Vector2i(3,3)]:
		layout.erase(Vector4i(0,anchor.x+tile.x,anchor.y+tile.y,1))
	var chair_keys := {}
	var chairs := {Vector2i(3,2):0,Vector2i(5,3):3,Vector2i(4,5):2,Vector2i(2,4):1}
	for tile: Vector2i in chairs:
		var key := Vector4i(0,anchor.x+tile.x,anchor.y+tile.y,1)
		layout[key] = [Facilities.BISTRO_CHAIR,chairs[tile]]
		chair_keys[key] = true
	editor.apply(layout,false,sites)
	var table := anchor+Vector2i(4,4)
	var table_key := Vector4i(0,table.x,table.y,1)
	editor.tool = Facilities.SQUARE_CAFE_TABLE
	editor.turns = 0
	editor.aim(editor.center(table))
	check(editor.target == editor.NONE,"the square table cannot cover a chair on a second tile")
	editor.turns = 2
	editor.aim(editor.center(table))
	editor.commit()
	check([Vector2i.ZERO,Vector2i.UP,Vector2i.LEFT,Vector2i(-1,-1)].all(
		func(offset): return editor.occupied_cells.get(table+offset) == table_key),
		"the rotated square table occupies all four tiles")
	check(home.assign_facility(id,barista,true),"assign a barista to the café with just the four required fixture types")
	var guests := town.residents.filter(func(member): return member != barista)
	var claimed := {}
	for member: CharacterBody3D in guests:
		var seat := home.visit_slot(id,member)
		check(seat.get("key") == table_key and chair_keys.has(seat.get("chair")), "the square café offers each guest a chair")
		if seat.is_empty():
			continue
		var routine = home.routines[member]
		routine.start_outing(id,seat)
		claimed[routine.slot.get("chair")] = true
	check(claimed.size() == 4 and not claimed.has(null),"four capybaras can reserve distinct chairs at one square table")
	var served := await wait_for(func(): return guests.any(func(member):
		return home.routines[member].cafe_order == "coffee" and member.sitting),1600)
	check(served,"a guest can get coffee and sit at the square table without a fridge")
	check(editor.pieces.get(table_key,[""])[0] == Facilities.SQUARE_CAFE_TABLE,"save the square table in the café layout")
	town.free()
	var reopened := open_town()
	check(reopened.editor.save_ok and reopened.editor.occupied_cells.get(table+Vector2i(-1,-1)) == table_key,
		"the square table keeps its diagonal tile after reload")
	reopened.free()
	finish()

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
	if "square-cafe" in OS.get_cmdline_user_args():
		await check_square_cafe(town,chef)
		return
	var cinema_screen := Vector4i(0,2,1,1)
	var next_screen := cinema_screen + Vector4i(0,1,0,0)
	var snack_stand := Vector4i(0,0,3,1)
	var cinema_bin := Vector4i(0,1,3,1)
	var cinema_exit := Vector2i(cinema_bin.y,cinema_bin.z)
	check(editor.pieces.get(snack_stand,[""])[0] == Facilities.CINEMA_SNACK_STAND,"the cinema template includes self-serve concessions")
	check(editor.pieces.get(cinema_bin,[""])[0] == Facilities.CINEMA_BIN,"the cinema template puts a rubbish bin at the exit")
	var cinema_picture: MeshInstance3D = editor.nodes[cinema_screen].get_node("CinemaPicture")
	check(cinema_picture.mesh.size.x > editor.STEP and not editor.nodes[next_screen].has_node("CinemaPicture"),
		"adjacent cinema panels play one animation across both tiles")
	var shorts = cinema_picture.get_node("Viewport/Shorts")
	var previous := -1
	for _round in 2:
		var shown := {}
		for _poster in editor.MOVIE_POSTERS:
			editor.FacilityArt.play_movie(editor.nodes[cinema_screen],10.0)
			var film: int = shorts.film
			check(film != previous and not shown.has(film),"screenings shuffle without repeats")
			shown[film] = true
			previous = film
			editor.FacilityArt.play_movie(editor.nodes[cinema_screen],10.0)
			check(shorts.film == film,"another viewer joins the current film")
			editor.FacilityArt.stop_movie(editor.nodes[cinema_screen])
		check(shown.size() == editor.MOVIE_POSTERS.size(),"a round screens a short for each poster")
	var looping_screen: Node3D = editor.nodes[cinema_screen]
	editor.FacilityArt.play_movie(looping_screen,.12)
	check(await wait_for(func(): return shorts.elapsed >= .07,40),"a short advances on its first loop")
	var looping_film: int = shorts.film
	check(await wait_for(func(): return shorts.elapsed < .05,40)
		and cinema_picture.visible and shorts.film == looping_film,"the same short loops without blanking the screen")
	editor.FacilityArt.stop_movie(looping_screen)
	editor.demolish(next_screen)
	cinema_picture = editor.nodes[cinema_screen].get_node("CinemaPicture")
	check(cinema_picture.mesh.size.x < editor.STEP,"removing a panel shrinks the screen")
	editor.tool = "Movie screen"
	editor.turns = 2
	editor.aim(editor.center(Vector2i(next_screen.y,next_screen.z)))
	editor.commit()
	check(editor.nodes[next_screen].has_node("CinemaPicture"),"opposite-facing panels play independently")
	editor.undo()
	editor.undo()
	check(not editor.nodes[next_screen].has_node("CinemaPicture"),"undo reconnects the two panels")
	town.use_structure(Facilities.CINEMA,cinema)
	check(Facilities.CINEMA_SNACK_STAND in town.build_options("Appliances"),"offer the concession stand in venue equipment")
	check(Facilities.CINEMA_BIN in town.build_options("Appliances"),"offer a rubbish bin for existing cinemas")
	var poster_options := town.build_options("Walls")
	check(editor.MOVIE_POSTERS.size() == 10 and editor.MOVIE_POSTERS.all(func(poster): return poster in poster_options),
		"the cinema wall catalogue offers all ten movie posters")
	var poster_key := Vector4i(0,3,1,5)
	editor.tool = editor.MOVIE_POSTERS[0]
	editor.aim_wall_decor(poster_key-Vector4i(0,0,0,2))
	editor.commit()
	check(editor.pieces.get(poster_key,[""])[0] == editor.MOVIE_POSTERS[0],"hang a movie poster on a solid wall")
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
	var cafe_furniture := town.build_options("Furniture")
	town.hud.show_tools("Furniture",cafe_furniture,"")
	var seating: Array = town.hud.palette_groups.get("Seating & tables",[])
	check(Facilities.BISTRO_CHAIR in seating and Facilities.SQUARE_CAFE_TABLE in seating and Facilities.LONG_CAFE_TABLE not in seating,
		"the café offers the square table and bistro chair under Seating & tables")
	town._build_action("Required")
	var required_prefix := Town.HUD.REQUIREMENT_PREFIX
	check(town.hud.palette_options == [Facilities.ESPRESSO_MACHINE,"Register",required_prefix+"Café table",required_prefix+"Chair"],
		"the café opens style pickers for tables and chairs only")
	town.hud.choices[required_prefix+"Café table"].pressed.emit()
	check(town.hud.palette_options == Facilities.CAFE_TABLE_STYLES + [Facilities.SQUARE_CAFE_TABLE]
		and editor.tool.is_empty(),"the café table requirement offers all placeable café tables")
	check(Facilities.CAKE_DISPLAY in town.build_options("Appliances"),"the café catalog offers the cake display")
	var cafe_room = home.graph.structure_rooms[cafe]
	var display_key: Vector4i = cafe_room.slots[Facilities.CAKE_DISPLAY].key
	check(editor.cells(display_key,editor.pieces[display_key]).size() == 2,"the café template includes a two-tile cake display")
	check(editor.pieces[cafe_room.cafe_counter.key][0] == "Register" and cafe_room.register_id == -1,
		"the café register has a customer side and stays out of grocery checkout")
	var chairs: Array = cafe_room.service_slots["Café table"].filter(func(seat): return seat.has("chair"))
	check(editor.pieces[cafe_room.slots["Fridge"].key][0] == Facilities.GLASS_DOOR_FRIDGE
		and not chairs.is_empty() and chairs.all(func(seat): return editor.pieces[seat.chair][0] == Facilities.BISTRO_CHAIR),
		"the café template uses a glass-door fridge and bistro chairs")
	var without_chairs := editor.pieces.duplicate()
	for seat: Dictionary in chairs:
		without_chairs.erase(seat.chair)
	editor.apply(without_chairs)
	check(home.graph.structure_rooms[cafe].cafe_counter.is_empty(),"a café table without chairs cannot accept orders")
	editor.undo()
	var without_register := editor.pieces.duplicate()
	without_register.erase(cafe_room.cafe_counter.key)
	editor.apply(without_register)
	check(home.graph.structure_rooms[cafe].cafe_counter.is_empty()
		and "○ Missing Register" in home.building_checklist(cafe,Facilities.CAFE),
		"a café without a register cannot accept orders")
	editor.undo()

	var cafe_table: Vector4i = chairs[0].key
	var table_tile := Vector2i(cafe_table.y,cafe_table.z)
	var far_tile := table_tile + Vector2i.UP
	var cafe_layout := editor.pieces.duplicate()
	cafe_layout.erase(cafe_table)
	var old_fridge: Vector4i = cafe_room.slots["Fridge"].key
	cafe_layout[cafe_table - Vector4i(0,1,0,0)] = cafe_layout[old_fridge]
	cafe_layout.erase(old_fridge)
	cafe_layout[cafe_table - Vector4i(0,1,1,0)] = ["Chair",1]
	editor.apply(cafe_layout)
	editor.tool = Facilities.LONG_CAFE_TABLE
	editor.turns = 0
	editor.aim(editor.center(table_tile))
	check(editor.target == editor.NONE,"the long café table cannot overlap a chair on its second tile")
	editor.turns = 2
	editor.aim(editor.center(table_tile))
	editor.commit()
	check(editor.occupied_cells.get(far_tile) == cafe_table,"the rotated café table occupies its second tile")
	var table_slots: Array = home.graph.structure_rooms[cafe].service_slots.get("Café table",[])
	check([table_tile,far_tile].all(func(tile):
		return table_slots.any(func(seat): return seat.has("chair") and seat.key == cafe_table and seat.face == tile)),
		"chairs beside both halves of the long café table can be reserved")
	check(home.assign_facility(grocery,waiter,true),"assign a grocer for ingredient trips")
	var register: int = home.graph.structure_rooms[grocery].register_id
	home.grocery_stock[register] = {"Tomatoes":3,"Lettuce":3}
	home.purchases[chef.resident_id] = {"Apples":1,"Carrots":1}
	var layout := editor.pieces.duplicate()
	layout[Vector4i(0,-3,2,1)] = ["Chair",0]
	editor.apply(layout)
	var food_fridges := {}
	for id in [cafe,restaurant]:
		if id == restaurant:
			home.game_time = home.RESTAURANT_OPEN
			home.decide(0.0)
		check(home.assign_facility(id,chef,true),"assign someone to stock the venue")
		var kitchen = home.graph.structure_rooms[id]
		var food_fridge: String = kitchen.fridges.keys()[0]
		food_fridges[id] = food_fridge
		var food_key: Vector4i = kitchen.fridges[food_fridge].key
		check(home.food_stock(food_fridge) == 0 and not home.can_visit(id,first.resident),"a new venue starts with an empty fridge")
		editor.demolish(food_key)
		if id == cafe:
			check(home.facility_ready(id) and not home.visit_slot(id,first.resident).is_empty(),
				"a café can take coffee orders without a fridge")
		else:
			check(not home.facility_ready(id) and "○ Missing Fridge" in home.building_checklist(id,Facilities.RESTAURANT),
				"a food fridge is required at the restaurant")
		editor.undo()
		check(home.facility_ready(id) and home.dining_stock(id) == 0,"undo restores the empty fridge")
		var product := "Tomatoes" if id == cafe else "Lettuce"
		var before := home.product_stock(register,product)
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
		check(home.product_stock(register,product) == before-1,"the refill buys "+product+" through grocery checkout")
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
	check(Facilities.FERN in town.build_options("Furniture") and town.build_options("Outdoors") == [town.editor.GARDEN_LANTERN] + Facilities.BENCHES,
		"the restaurant offers potted ferns in Furniture and a lantern for its exterior")
	town.use_structure(Facilities.OUTDOORS)
	check(Facilities.FERN in town.build_options("Outdoors") and Facilities.DELIVERY_DRONE in town.build_options("Street"),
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
		if id == cinema:
			home.routines[chef].being_carried = true
		if id == cafe:
			home.routines[chef].being_carried = true
			first.needs.Hunger = 35.0
			second.needs.Hunger = 35.0
		var previous_hearts: int = home.friendship_hearts(first.resident,second.resident)
		check(home.start_friendly_visit(first,id),"reserve joint seats at "+home.facility_type(id))
		if id == cafe:
			var cafe_register: Dictionary = home.graph.structure_rooms[cafe].cafe_counter
			var overflow = home.routines[waiter]
			check(home.visit_slot(cafe,waiter).is_empty() and not overflow.visit_facility(cafe),
				"reserved seats keep a third resident from entering the café")
			check(await wait_for(func():
				return (home.counter_lines.get(cafe_register.key,[]).size() == 2
					and first.waypoints.is_empty() and second.waypoints.is_empty())),
				"both café guests join the physical queue")
			var line: Array = home.counter_lines.get(cafe_register.key,[]).duplicate()
			if line.size() == 2:
				check(line[0].service_call == cafe and line[1].service_call.is_empty()
					and line[0].resident.position.distance_to(line[1].resident.position) >= .64,
					"only the front guest calls the barista")
			var barista = home.routines[chef]
			var machine_key: Vector4i = home.graph.structure_rooms[cafe].espresso_slot.key
			var machine_steam: CPUParticles3D = editor.nodes[machine_key].get_node("MachineSteam")
			check(not machine_steam.emitting,"the espresso machine is idle before the barista arrives")
			barista.being_carried = false
			var served := []
			var beats := {}
			check(await wait_for(func():
				if machine_steam.emitting and barista.message == "Making espresso":
					var guest = line[served.size()]
					if guest.message == "Waiting for coffee" and guest.cafe_order.is_empty():
						beats[guest.resident.resident_id] = true
				if barista.message == "Fetching a slice of cake":
					beats["fetch"] = true
				if barista.message == "Handing over cake" and barista.cafe_work.get("elapsed",0.0) > .35:
					beats["handoff"] = is_instance_valid(barista.cafe_work_prop)
				for guest in [first,second]:
					if guest.cafe_order == "cake" and guest not in served:
						served.append(guest)
				return served.size() == 2),
				"both customers collect cake")
			check(served == line and beats.get("fetch",false) and beats.get("handoff",false),
				"the barista fetches cake and hands it to each guest in queue order")
			check(line.all(func(guest): return beats.has(guest.resident.resident_id)) and not machine_steam.emitting,
				"the machine steams while each customer waits and stops emitting between orders")
		if id == cinema:
			var tickets := {}
			var counter_at: Vector3 = editor.center(home.cinema_ticket_slot(id).at)
			var line_key: Vector4i = home.cinema_ticket_slot(id).key
			check(await wait_for(func():
				return (home.counter_lines.get(line_key,[]).size() == 2 and first.waypoints.is_empty()
					and second.waypoints.is_empty() and home.serving_worker(id) == null)),
				"both guests line up while the ticket attendant is unavailable")
			var line: Array = home.counter_lines.get(line_key,[]).duplicate()
			var doorway := Vector2i(1,4)
			var ticket_path := home.cinema_queue_path(id,counter_at,[home.duty_slot(id).at])
			var spots := home.counter_line_spots(line_key,counter_at,6,[home.duty_slot(id).at],ticket_path)
			check(not ticket_path.is_empty() and editor.cell_at(ticket_path.back()) == doorway
				and spots.size() == 6 and editor.cell_at(spots.back()).y > doorway.y
				and spots[1].distance_to(spots[0]) >= editor.STEP*2.0-.01,
				"the queue follows the route to the entrance and can extend outside")
			if line.size() == 2:
				var door_position: Vector3 = ticket_path[-2].lerp(ticket_path[-1],.5)
				for guest in line:
					var toward_door: Vector3 = door_position-guest.resident.position
					var facing: Vector3 = guest.resident.visual.basis.z
					check(facing.normalized().dot(toward_door.normalized()) > .95,"waiting customers face the cinema entrance")
				check(line[0].resident.position.distance_to(counter_at) < .12
					and line[1].resident.position.distance_to(line[0].resident.position) > .64,
					"the next guest waits a full spot behind the front of the line")
			home.routines[chef].being_carried = false
			var auditorium: Array = home.graph.enclosed[Vector2i(cinema_screen.y,cinema_screen.z)]
			check(editor.cell_at(counter_at) not in auditorium,"the cinema ticket counter is in the lobby")
			check(await wait_for(func():
				for guest in [first,second]:
					if guest.collecting_ticket:
						check(editor.cell_at(guest.resident.position) not in auditorium,"visit the lobby before entering the auditorium")
					if guest.food != null and guest.food.name == &"CinemaTicket" and not guest.resident.sitting:
						if not tickets.has(guest.resident):
							check(guest.resident.position.distance_to(counter_at) < .15,"collect a ticket at the counter")
							tickets[guest.resident] = false
						elif guest.resident.position.distance_to(counter_at) > .20:
							tickets[guest.resident] = true
				return tickets.size() == 2 and not tickets.values().has(false)),
				"both friends carry their own ticket from the counter toward their seats")
			check(line.size() == 2 and tickets.keys() == [line[0].resident,line[1].resident],
				"the next guest moves up and collects their ticket in queue order")
		check(await wait_for(func(): return first.resident.sitting and second.resident.sitting),"friends sit together at "+home.facility_type(id))
		var cinema_seat: Dictionary = first.slot.duplicate() if id == cinema else {}
		if id == cafe:
			check(first.slot.has("chair") and second.slot.has("chair") and first.slot.get("chair") != second.slot.get("chair"),
				"friends use separate chairs at the café table")
			var lifts := {}
			var table_key: Vector4i = first.slot.key
			check(await wait_for(func():
				for guest in [first,second]:
					if guest.food == null:
						continue
					for prop in ["CoffeeCup","CakeSlice"]:
						var item: Node3D = guest.food.get_node_or_null(prop)
						if item != null and item.position.y > .85 and (prop != "CoffeeCup" or item.get_node("CupSteam").emitting):
							lifts[guest.resident.resident_id+prop] = true
				return lifts.size() == 4 and is_instance_valid(first.cake_crumbs) and is_instance_valid(second.cake_crumbs),
				320),"both café friends sip steaming coffee, lift cake and get crumbs on their mouths")
			check(home.cafe_spills.has(table_key) and editor.nodes[table_key].has_node("CoffeeSpill"),
				"the pair spills coffee on the table")
			var spill_save := ConfigFile.new()
			check(home.save_state() and spill_save.load(home.path) == OK
				and table_key in spill_save.get_value("venues","cafe_spills",[]),"the uncleaned spill is saved")
			check(await wait_for(func(): return first.visit_id.is_empty() and second.visit_id.is_empty()),
				"both café friends finish the visit")
			check(home.friendship_hearts(first.resident,second.resident) == previous_hearts+1,
				"they gain a friendship heart")
			check(home.visit_slot(cafe,first.resident).is_empty(),"the spilled-on table stays unavailable after the guests leave")
			var cleaned := {}
			check(await wait_for(func():
				if home.routines[chef].message == "Wiping up spilled coffee":
					cleaned["wiped"] = true
					if chef.visual.position.slide(Vector3.UP).length() > .56:
						cleaned["drifted"] = true
				return not home.cafe_spills.has(table_key)) and cleaned.has("wiped") and not cleaned.has("drifted"),
				"the assigned barista wipes the spill before opening the seats")
		if id == cinema:
			var recliner: Node3D = editor.nodes[cinema_seat.key]
			var footrest: Node3D = recliner.get_node("ReclinerFootrest")
			var back: Node3D = recliner.get_node("ReclinerBack")
			var guest: Town.Resident = first.resident
			check(await wait_for(func(): return footrest.rotation.x < -.25 and footrest.rotation.x > -1.4,45),
				"the cinema footrest lifts through a visible transition")
			var rising_paw := guest.legs[0].to_global(Vector3(0,-.34,.03)).y
			check(await wait_for(func(): return footrest.rotation.x < -1.65,65)
				and back.rotation.x < -.27 and guest.body.rotation.x < -.27
				and guest.legs[0].to_global(Vector3(0,-.34,.03)).y > rising_paw+.03,
				"the guest leans back and raises their feet with the recliner")
			var screen: Vector2i = first.slot.group
			var joined_screen: Node3D = editor.nodes[Vector4i(0,screen.x,screen.y,1)]
			check(joined_screen.get_children().all(func(part): return not part is MeshInstance3D or part.position.y >= .75),
				"the picture has no upright support bars")
			var glow: SpotLight3D = joined_screen.get_node("CinemaGlow")
			var initial_glow := glow.light_energy
			check(joined_screen.get_meta("screening",false),"cinema plays the animated short")
			check(glow.visible,"the cinema glow switches on when the movie starts")
			check(await wait_for(func(): return absf(glow.light_energy-initial_glow) > .1,120),"the cinema glow pulses during the movie")
			check(first.slot.group == second.slot.group and not first.resident.arms[1].has_node("CinemaTicket")
				and not second.resident.arms[1].has_node("CinemaTicket"),"friends put away their tickets and watch the same screen")
			var picture: MeshInstance3D = joined_screen.get_node("CinemaPicture")
			var short = picture.get_node("Viewport/Shorts")
			check(picture.visible and await wait_for(func(): return short.elapsed > 1.0,120),
				"the cinema picture advances as both residents watch")
		if id == sushi and robot != null:
			var guest = first if not first.food.visible else second
			check(not guest.food.visible and robot.has_meta("delivery"),"the guest waits for the robot's sushi")
			check(await wait_for(func(): return robot.position.length() > .2),"the robot leaves its dock")
			check(await wait_for(func(): return guest.food.visible),"the robot delivers the guest's sushi")
			check(await wait_for(func(): return not robot.has_meta("delivery") and robot.position.is_zero_approx()),"the robot returns to its dock")
		first.cancel(first.FACILITY+id)
		check(first.visit_id.is_empty() and second.visit_id.is_empty() and not first.resident.sitting and not second.resident.sitting,"canceling a visit frees both seats")
		if id == cinema:
			var footrest: Node3D = editor.nodes[cinema_seat.key].get_node("ReclinerFootrest")
			var guest: Town.Resident = first.resident
			check(guest.leaving_cinema_chair and home.service_slot_taken(waiter,cinema_seat,Facilities.CINEMA),
				"the recliner stays reserved while the guest gets up")
			var raised_paw := guest.legs[0].to_global(Vector3(0,-.34,.03)).y
			check(await wait_for(func(): return footrest.rotation.x > -.72 and footrest.rotation.x < -.4,45)
				and guest.legs[0].to_global(Vector3(0,-.34,.03)).y < raised_paw-.02,
				"the footrest and paws lower together before the guest stands")
			check(await wait_for(func(): return not guest.leaving_cinema_chair,65)
				and is_zero_approx(footrest.rotation.x) and guest.visual.position.is_zero_approx()
				and not home.service_slot_taken(waiter,cinema_seat,Facilities.CINEMA),
				"the guest stands in the aisle and the upright seat is available again")
			check(not editor.nodes[cinema_screen].get_node("CinemaGlow").visible,"the cinema glow turns off when everyone leaves")
			check(not editor.nodes[cinema_screen].get_node("CinemaPicture").visible,"the picture goes dark when the screening ends")
			var counter_at: Vector3 = editor.center(home.cinema_ticket_slot(id).at)
			for snack_seed in [0,7,9,2]:
				if snack_seed == 0:
					editor.demolish(cinema_bin)
				elif snack_seed == 7:
					editor.undo()
					check(home.cinema_rubbish.has(cinema_exit),"restoring the bin leaves the pile until the attendant collects it")
					check(await wait_for(func(): return not home.cinema_rubbish.has(cinema_exit)),
						"the attendant puts the old rubbish in the restored bin")
				first.relocate(editor.center(target+Vector2i(1,3)))
				first.request(first.FACILITY+id)
				var at_counter := await wait_for(func():
					return (first.collecting_ticket and first.resident.position.distance_to(counter_at) < .07
						and home.serving_worker(id) != null))
				check(at_counter,"a solo guest reaches the staffed ticket counter")
				if not at_counter:
					continue
				seed(snack_seed)
				first.begin_use()
				check(first.food != null and first.food.name == &"CinemaTicket","the guest receives a ticket before refreshments")
				var ticket: Node3D = first.food
				if ticket != null:
					var offer_end := ticket.to_global(Vector3(-.14,-.09,-.056))
					var worker_paw := chef.arms[0].to_global(Vector3(-.105,-.39,.065))
					check(worker_paw.distance_to(offer_end) < .10,"the attendant offers the ticket by its edge")
					check(await wait_for(func():
						return first.collecting_ticket and first.timer < .12 and first.timer > .04,55),
						"the same ticket crosses the counter before the guest walks away")
					var hand: Vector3 = first.resident.arms[1].to_global(Vector3(.105,-.39,.065))
					check(hand.distance_to(ticket.to_global(Vector3(.14,-.09,-.056))) < .07,"the guest grips the other edge")
				if snack_seed != 2:
					check(not first.cinema_snack_stop.is_empty(),"the guest chooses the reachable self-serve stand")
					if first.cinema_snack_stop.is_empty():
						first.cancel(first.FACILITY+id)
						continue
					var stop_at: Vector3 = editor.center(first.cinema_snack_stop.at)
					var serving := {}
					check(await wait_for(func():
						if is_instance_valid(first.cinema_serving_prop) and first.resident.position.distance_to(stop_at) < .15:
							serving[first.message] = serving.get(first.message,0)+1
						return (is_instance_valid(first.cinema_refreshments)
							and first.resident.position.distance_to(stop_at) > .15 and not first.resident.sitting)),
						"the guest carries refreshments away from the stand")
					check(serving.get("Scooping popcorn",0) > 100 if snack_seed != 7 else not serving.has("Scooping popcorn"),
						"popcorn orders show an extended scooping animation")
					check(serving.get("Filling a drink",0) > 100 if snack_seed != 0 else not serving.has("Filling a drink"),
						"drink orders show an extended filling animation")
					var snacks: Node3D = first.cinema_refreshments
					check(snacks != null and snacks.has_node("Popcorn") == (snack_seed != 7)
						and snacks.has_node("SoftDrink") == (snack_seed != 0),"the guest carries popcorn, a drink, or both")
					check(await wait_for(func(): return first.resident.sitting) and first.cinema_refreshments == snacks,
						"the guest brings their refreshments into the auditorium and keeps them at their seat")
					var poses := {}
					var pile: Node3D
					var spill_counts := {}
					var airborne := false
					var watching_frames := 0
					while first.resident.sitting and watching_frames < 620:
						var bite: Node3D = snacks.get_node_or_null("PopcornBite")
						var cup: Node3D = snacks.get_node_or_null("SoftDrink")
						if bite != null and bite.visible:
							var mouth: Vector3 = first.resident.head_space.to_global(first.resident.head_point(.025,1.015))
							poses["bite"] = poses.get("bite",false) or bite.global_position.distance_to(mouth) < .09
						if cup != null:
							poses["sip"] = poses.get("sip",false) or cup.rotation.x < -.4
						if is_instance_valid(first.cinema_spill):
							pile = first.cinema_spill
							spill_counts[pile.get_child_count()-1] = true
							for child in pile.get_children():
								if child is RigidBody3D and child.position.y > .22 and child.linear_velocity.length() > .3:
									airborne = true
						if watching_frames >= 240 and snack_seed == 7:
							break
						watching_frames += 1
						await physics_frame
					check(poses.get("bite",false) == (snack_seed != 7) and poses.get("sip",false) == (snack_seed != 0),
						"seated guests lift their ordered snacks and drinks to their mouth")
					check(is_instance_valid(pile) == (snack_seed != 7),"only popcorn orders spill kernels")
					if snack_seed != 7 and is_instance_valid(pile):
						check(spill_counts.has(3) and spill_counts.has(6) and spill_counts.has(9) and airborne,
							"physical kernels fall in three separate drops during the movie")
						check(first.resident.leaving_cinema_chair,"the guest gets up when the film ends")
						check(not first.resident.sitting and pile.get_child_count() == 10
							and absf((pile.get_child(1) as Node3D).position.y-.076) < .08,
							"the kernels land on the floor and remain there after the film")
						var aisle_cells := {}
						var dropoff := {}
						var suction := {}
						var pile_id := pile.get_instance_id()
						var sweeping_room: Array = home.graph.enclosed.get(pile.get_meta("aisle"),[])
						check(await wait_for(func():
							var tile := editor.cell_at(chef.position)
							if home.routines[chef].message == "Vacuuming the aisles" and tile in sweeping_room and is_instance_valid(home.routines[chef].cinema_vacuum):
								aisle_cells[tile] = true
							if first.message in ["Leaving empties by the exit","Putting empties in the bin"]:
								dropoff[first.message] = true
							var current_pile := instance_from_id(pile_id) as Node3D
							if current_pile != null and current_pile.get_children().any(func(child): return child.has_meta("suction")):
								suction["seen"] = true
							return not suction.is_empty() and not dropoff.is_empty() and aisle_cells.size() >= 2),
							"the attendant vacuums while the guest disposes of their empties")
						check(aisle_cells.size() >= 2,"the attendant pushes the vacuum through multiple aisle tiles")
						check(dropoff.has("Leaving empties by the exit" if snack_seed == 0 else "Putting empties in the bin"),
							"guests use a bin when present and leave rubbish by the door otherwise")
						check(await wait_for(func(): return not is_instance_id_valid(pile_id) and home.cinema_spills.is_empty()),
							"vacuuming clears the theatre floor")
						var has_litter: bool = editor.nodes[Vector4i(0,cinema_exit.x,cinema_exit.y,0)].has_node("CinemaRubbish")
						check(has_litter == (snack_seed == 0) and home.cinema_rubbish.get(cinema_exit,[]) == (["popcorn"] if snack_seed == 0 else []),
							"rubbish is left by the exit only while there is no bin")
				else:
					check(await wait_for(func(): return first.resident.sitting)
						and first.cinema_refreshments == null,"the guest can go straight to the movie without snacks")
					var solo_guest: Town.Resident = first.resident
					check(await wait_for(func(): return solo_guest.sit_elapsed > .48,60),
						"the solo guest starts reclining")
					first.tick(1.0/60.0,Vector3.RIGHT)
					check(solo_guest.leaving_cinema_chair and solo_guest.sit_elapsed < .55
						and solo_guest.position.is_equal_approx(solo_guest.sit_anchor),
						"steering during a recline starts the reverse animation in place")
				first.cancel(first.FACILITY+id)
				check(first.food == null and first.cinema_refreshments == null and first.visit_id.is_empty(),"canceling clears the ticket and snacks")
		if id == cafe:
			check(home.food_stock(food_fridges[cafe]) == home.CAPACITY-2,"a pair uses two portions")
			first.needs.Hunger = 35.0
			first.request(first.FACILITY+id)
			check(await wait_for(func(): return first.resident.sitting and first.food != null and first.food.has_node("Newspaper")),
				"a solo café guest sits with an open newspaper")
			check(await wait_for(func(): return first.food != null and first.food.get_node("CoffeeCup").position.y > .85,180),
				"the solo reader also sips coffee")
			check(await wait_for(func(): return is_instance_valid(first.cake_crumbs),200),
				"the solo reader eats the cake they ordered")
			check(await wait_for(func(): return first.visit_id.is_empty()),"the solo café visit finishes")
			check(first.food == null and not first.resident.sitting and is_instance_valid(first.cake_crumbs),
				"finishing the solo visit clears the seat and leaves a few crumbs on the guest")
			check(home.food_stock(food_fridges[cafe]) == home.CAPACITY-3,"a solo café visit uses one portion")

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
	for caught in [false,true]:
		if caught:
			town.interact()
			check(await wait_for(func(): return first.message == "Fishing"),"repeat the shore visit")
		var rod: Node3D = first.food
		rod.set_meta("caught",caught)
		var bob := rod.get_node("Float") as Node3D
		var fish := rod.get_node("Fish") as Node3D
		check(await wait_for(func(): return first.timer < 4.5),"the float settles after casting")
		var bank: Vector3 = editor.center(first.slot.face)
		check(Vector2(bob.global_position.x-bank.x,bob.global_position.z-bank.z).length() < .42
			and absf(bob.global_position.y-bank.y) < .25,"the float settles on the water near the bank")
		check(await wait_for(func(): return first.timer < 1.10),"the resident reels in")
		check(fish.visible == caught and (not caught or fish.global_position.distance_to(bob.global_position) < .22),
			"the hook returns with the chosen catch")
		check(await wait_for(func(): return first.visit_id.is_empty()),"solo fishing finishes")
	editor.demolish(cinema_bin)
	home.leave_cinema_rubbish(cinema_exit,"popcorn")
	var rubbish_floor: Node3D = editor.nodes[Vector4i(0,cinema_exit.x,cinema_exit.y,0)]
	var rubbish := rubbish_floor.get_node_or_null("CinemaRubbish") as Node3D
	check(rubbish != null and not rubbish.has_node("Flies"),"a first discarded tub makes a small pile")
	if rubbish != null:
		var litter_hint: Callable = rubbish.get_meta("loose_item_hint")
		check(litter_hint.call().contains("Add a reachable rubbish bin"),
			"cinema litter explains how to let the attendant clear it")
		home.leave_cinema_rubbish(cinema_exit,"drink")
		var objects := rubbish.get_children().filter(func(child): return child is RigidBody3D)
		var dropped: RigidBody3D = objects.back()
		var release_height := dropped.position.y
		check(await wait_for(func(): return dropped.position.y < release_height-.15 and not dropped.freeze),
			"a discarded cup falls under gravity into the pile")
		var tip_directions := {}
		for i in 20:
			home.leave_cinema_rubbish(cinema_exit,["popcorn","drink","both"][i%3])
			var falling: Array = rubbish.get_children().filter(func(child): return child is RigidBody3D)
			var velocity: Vector3 = falling.back().angular_velocity
			tip_directions[Vector2i(signf(velocity.x),signf(velocity.z))] = true
			await physics_frame
		check(tip_directions.size() == 4,"cups and tubs can tip in all four directions")
		var tiles: Array = rubbish.get_meta("tiles")
		var used_tiles := {}
		for child in rubbish.get_children():
			if child is RigidBody3D:
				used_tiles[editor.cell_at(child.global_position)] = true
		check(rubbish.has_node("Flies") and tiles.size() == 4 and tiles.all(func(tile): return used_tiles.has(tile)),
			"accumulated rubbish grows across a clear two-by-two area and attracts flies")
	var saved_rubbish: Array = home.cinema_rubbish.get(cinema_exit,[]).duplicate()
	var espresso_key: Vector4i = home.graph.structure_rooms[cafe].espresso_slot.key
	check(home.save_state(),"save the town")
	town.free()

	var legacy_plots := ConfigFile.new()
	check(legacy_plots.load(path+".plots") == OK,"open the saved café layout")
	var saved_pieces: Dictionary = legacy_plots.get_value("world","pieces")
	saved_pieces[espresso_key][0] = "Coffee counter"
	legacy_plots.set_value("world","pieces",saved_pieces)
	check(legacy_plots.save(path+".plots") == OK,"write the earlier coffee counter format")
	town = open_town()
	check(town.editor.save_ok and town.editor.pieces[espresso_key][0] == Facilities.ESPRESSO_MACHINE
		and town.home.graph.structure_rooms[cafe].espresso_slot.key == espresso_key,
		"an older save gets a working espresso machine in the original spot")
	check(town.editor.pieces.get(cafe_table,[""])[0] == Facilities.LONG_CAFE_TABLE
		and town.editor.occupied_cells.get(far_tile) == cafe_table,"the long café table keeps its footprint on reload")
	check(town.home.food_stock(food_fridges[cafe]) == town.home.CAPACITY-3
		and town.home.food_stock(food_fridges[restaurant]) == 0,"both fridges retain their own stock on reload")
	check(town.editor.sushi_loops.size() == 4 and town.home.can_visit(Facilities.FISHING,town.residents[0]),"the sushi circuit and water survive reload")
	check(town.editor.pieces.get(dock_key,[""])[0] == Facilities.SUSHI_ROBOT,"the sushi robot survives reload")
	check(town.editor.pieces.get(poster_key,[""])[0] == town.editor.MOVIE_POSTERS[0]
		and not town.editor.nodes[next_screen].has_node("CinemaPicture"),"the poster and joined cinema panels survive reload")
	check(town.editor.pieces.get(snack_stand,[""])[0] == Facilities.CINEMA_SNACK_STAND,"the concession stand survives reload")
	check(not town.editor.pieces.has(cinema_bin) and town.home.cinema_rubbish.get(cinema_exit) == saved_rubbish,
		"uncollected rubbish survives reload without a bin")
	check(town.home.restaurant_waiter(restaurant) != null,"waiter role survives reload")
	check(town.editor.pieces.get(counter,[""])[0] == Facilities.SERVICE_COUNTER
		and town.editor.pieces.get(Vector4i(0,-6,4,1),[""])[0] == Facilities.FERN,
		"the restaurant service counter and entrance fern survive reload")
	for item: String in props:
		var cell: Vector2i = props[item]
		check(town.editor.pieces.get(Vector4i(0,cell.x,cell.y,1),[""])[0] == item,item+" survives reload")
	check(town.home.are_friends(town.residents[0],town.residents[1]),"the outing threshold survives reload")
	town.use_structure(Facilities.CINEMA,cinema)
	var floor_key := Vector4i(0,cinema_exit.x,cinema_exit.y,0)
	var old_pile: Node3D = town.editor.nodes[floor_key].get_node("CinemaRubbish")
	var old_pile_id := old_pile.get_instance_id()
	town.editor.tool = Facilities.CINEMA_BIN
	town.editor.turns = 0
	town.editor.aim(town.editor.center(cinema_exit))
	town.editor.commit()
	check(town.editor.pieces.get(cinema_bin,[""])[0] == Facilities.CINEMA_BIN
		and town.home.cinema_rubbish.get(cinema_exit) == saved_rubbish
		and town.editor.nodes[floor_key].get_node_or_null("CinemaRubbish") == old_pile,
		"placing a reachable bin leaves the pile where it was")
	var attendant: CharacterBody3D = town.residents[3]
	check(town.home.assign_facility(cinema,attendant,true),"assign a cinema attendant to clear the old rubbish")
	var worker = town.home.routines[attendant]
	worker.relocate(town.home.service_target(cinema))
	worker.request("Play")
	check(not town.home.cinema_rubbish_collection(cinema).is_empty() and town.home.called_worker(cinema) == null,
		"cinema cleanup waits while its attendant has an activity queued")
	worker.cancel("Play")
	check(await wait_for(func(): return worker.message == "Carrying rubbish to the bin" and is_instance_valid(worker.cinema_refreshments)),
		"the attendant visibly carries rubbish from the pile to the bin")
	check(town.home.cinema_rubbish.get(cinema_exit,[]).size() == saved_rubbish.size(),
		"rubbish remains in the save until the attendant puts it in the bin")
	town.editor.demolish(cinema_bin)
	var returned: Array = town.home.cinema_rubbish_pieces(cinema_exit,saved_rubbish.size()-1)
	check(not returned.is_empty() and returned.all(func(piece): return piece.visible) and worker.cinema_refreshments == null,
		"removing the bin during collection returns the carried rubbish to the same pile")
	town.editor.undo()
	check(await wait_for(func():
		return town.home.cinema_rubbish.get(cinema_exit,[]).size() < saved_rubbish.size()),
		"the attendant resumes and empties the first load into the bin")
	check(is_instance_id_valid(old_pile_id) and town.home.save_state(),"save the remaining rubbish partway through cleanup")
	town.free()
	town = open_town()
	check(town.home.cinema_rubbish.get(cinema_exit,[]).size() == saved_rubbish.size()-1
		and town.editor.nodes[floor_key].has_node("CinemaRubbish"),
		"reloading preserves the uncollected rubbish even when the bin is installed")
	check(await wait_for(func(): return not town.home.cinema_rubbish.has(cinema_exit),5500)
		and not town.editor.nodes[floor_key].has_node("CinemaRubbish"),
		"the assigned attendant finishes collecting the remaining rubbish after reload")
	attendant = town.residents[3]
	town.home.game_time = town.home.CLOSING
	town.home.decide(0.0)
	check(town.home.facility_ready(cinema) and attendant.uniform >= 0 and not attendant.wearing_casual,
		"the cinema attendant stays in workwear during evening business hours")
	town.home.game_time = town.home.DAY
	town.home.decide(0.0)
	check(not town.home.facility_ready(cinema) and attendant.wearing_casual,
		"the cinema attendant changes into casual clothes at midnight")
	home = town.home
	home.game_time = 0.0
	home.decide(0.0)
	home.decide(home.NIGHT_SECONDS)
	check(home.game_time == 7.0*home.HOUR and not home.closed_shops.has(cafe) and home.closed_shops.has(grocery),
		"the café unlocks at 07:00 while the grocery stays closed")
	home.decide(1.0)
	check(home.game_time == 7.0*home.HOUR+1.0,"the early café hour runs at daytime speed")
	home.game_time = 11.0*home.HOUR-1.0
	home.decide(0.0)
	check(home.closed_shops.has(restaurant),"the restaurant is locked before 11:00")
	home.decide(1.0)
	check(not home.closed_shops.has(restaurant),"the restaurant unlocks at 11:00")
	home.game_time = 15.0*home.HOUR-1.0
	home.decide(0.0)
	check(not home.closed_shops.has(cafe),"the café remains open through 14:59")
	home.decide(1.0)
	var barista := town.residents[3]
	check(home.assign_facility(cafe,barista,true),"staff the café so its hours appear in the visit panel")
	check(home.closed_shops.has(cafe) and town._open_facility(cafe,town.residents[0])
		and "07:00–15:00" in town.hud.facility_status.text and town.hud.facility_visit.disabled,
		"the café locks at 15:00 and shows its hours")
	home.game_time = 20.5*home.HOUR-1.0
	home.decide(0.0)
	check(not home.closed_shops.has(restaurant) and is_equal_approx(home.seconds_until_service_end(restaurant),.25),
		"restaurant last call uses the 20:30 closing time")
	home.decide(.25)
	check(home.closed_shops.has(restaurant) and not home.closed_shops.has(cinema)
		and town._open_facility(restaurant,town.residents[0]) and "11:00–20:30" in town.hud.facility_status.text
		and town.hud.facility_visit.disabled,"the restaurant locks at 20:30 and the cinema stays open")
	var delivery = home.routines[barista]
	var fridge_id: String = food_fridges[cafe]
	home.game_time = home.DAY+10.0*home.HOUR
	home.update_shop_locks()
	check(home.assign_facility(cafe,barista,true) and home.assign_facility(grocery,town.residents[4],true),
		"staff the café and grocery for a refill")
	for action in delivery.queue.duplicate():
		delivery.cancel(action)
	home.set_food(fridge_id,0)
	home.unlock_shop(grocery)
	check(home.closed_shops.has(cafe) and not home.grocery_sources(barista).is_empty()
		and home.request_refill(fridge_id) == null,"a locked café waits to send staff shopping")
	home.unlock_shop(cafe)
	check(home.request_refill(fridge_id) == barista and await wait_for(func(): return delivery.groceries,2600),
		"the barista checks out and carries the paid groceries")
	var purchases: Dictionary = home.purchases.get(barista.resident_id,{}).duplicate()
	home.game_time += home.DAY
	home.update_shop_locks()
	check(home.closed_shops.has(cafe) and home.save_state(),"save a paid delivery while the café is locked on the next day")
	town.free()
	town = open_town()
	home = town.home
	barista = town.residents[3]
	delivery = home.routines[barista]
	check(delivery.groceries and home.refill_assignee(fridge_id) == barista,"reload the bag and its destination")
	check(await wait_for(func(): return home.food_stock(fridge_id) == home.CAPACITY,2600)
		and home.shop_open_day.get(cafe) == 2 and not delivery.groceries
		and home.purchases.get(barista.resident_id,{}) == purchases,
		"the returning barista unlocks the café and fills the fridge without paying twice")
	town.free()
	finish()

func finish() -> void:
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Outing failures: ",failures)
	quit(failures)
