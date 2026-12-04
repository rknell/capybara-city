extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
const Routine = preload("res://scripts/home_routine.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	var town := Town.new()
	var path := "user://test-grocery-%s" % OS.get_process_id()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	var side := int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 0
	var market_cell := Vector2i(1+8*side,1)
	var home_cell := Vector2i(9-8*side,1)
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(1,7)))
	town.editor.extend_road(town.editor.center(Vector2i(13,7)))
	town.editor.commit()
	town.editor.home_template(market_cell,true)
	town.editor.home_template(home_cell)
	var shop = town.home.graph.room_at[market_cell]
	var market: int = shop.register_id
	town.home.grocery_stock[market] = {Facilities.ORANGES:3}
	check(shop.grocery_problem.is_empty(),"grocery template ready · "+shop.grocery_problem)
	var produce: Array = shop.service_slots[Facilities.PRODUCE_DISPLAY]
	check(produce.size() == 4 and town.editor.STEPS.all(func(step):
		return produce.any(func(option): return option.at - option.face == step)),
		"the produce island has a reachable aisle on all four sides")
	var home = town.home.graph.room_at[home_cell]
	check(home.problem.is_empty() and home.beds.size() == 1,"either side of town supports housing")
	var buyer := town.residents[0]
	var owner := town.residents[1]
	town.home.move_in(owner)
	check(town.home.bed_plot(town.home.households[owner].bed_id) == home,"resident can be housed on either side of town")
	town.select_index(0)
	check(town._open_grocery(shop.slots["Register"].key),"register opens grocery menu")
	check(town.hud.grocery_choices.size() == 16 and town.home.CHILLED.size() == 3
		and (Facilities.CROPS + [Facilities.ORANGES]).all(func(crop): return town.hud.grocery_choices.has(crop)),
		"grocery menu includes oranges and all six crops alongside shelf and chilled staples")
	for display: String in Facilities.GROCERY_DISPLAYS:
		check(shop.slots.has(display) and town._open_grocery(shop.slots[display].key),"shop from the "+display.to_lower())
	check(town.hud.grocery_choices["Chicken"].visible and town.hud.grocery_choices["Sausages"].visible,
		"the butcher offers its own groceries")

	var routine = town.home.routines[buyer]
	var departments := {"Milk":Facilities.GLASS_FRIDGE,"Apples":Facilities.PRODUCE_DISPLAY,
		"Bread":"Grocery shelf","Sausages":Facilities.BUTCHER_COUNTER,Facilities.ORANGES:Facilities.PRODUCE_DISPLAY}
	for product: String in departments:
		var stock := town.home.product_stock(market,product)
		town._grocery_action(product)
		var stages := {}
		var visited := {}
		var pickup := ""
		var bay_start := Vector3.INF
		var pulled := false
		var pushing := false
		var scanned := false
		var packed := false
		var bay_return := Vector3.INF
		var parked := false
		for frame in 1450:
			await physics_frame
			stages[routine.shopping_step] = true
			if routine.has_trolley():
				var cart: Node3D = routine.trolley
				if routine.shopping_step == 0 and routine.timer > .85:
					bay_start = cart.global_position
				elif routine.shopping_step == 0 and routine.timer > 0 and routine.timer < .14 and bay_start.is_finite():
					pulled = pulled or cart.global_position.distance_to(bay_start) > .08
				elif routine.shopping_step == 1 and not routine.waypoints.is_empty():
					var left := cart.to_global(Vector3(-.15,.39,-.21))
					var right := cart.to_global(Vector3(.15,.39,-.21))
					pushing = pushing or (buyer.arms[0].to_global(Vector3(-.105,-.39,.065)).distance_to(left) < .03
						and buyer.arms[1].to_global(Vector3(.105,-.39,.065)).distance_to(right) < .03)
				elif routine.shopping_step == 2 and routine.timer > .61 and routine.timer < .66:
					var scanner: Vector3 = town.editor.nodes[routine.slot.key].to_global(Vector3(-.18,.73,.06))
					scanned = scanned or routine.trolley_basket.get_child(0).global_position.distance_to(scanner) < .045
				elif routine.shopping_step == 2 and routine.timer > 0 and routine.timer < .09:
					var bag := cart.get_node_or_null("CheckoutBag") as Node3D
					packed = packed or (bag != null and bag.position.distance_to(Vector3(0,.29,.07)) < .05)
				elif routine.shopping_step == 3 and routine.timer > .86:
					bay_return = cart.global_position
				elif routine.shopping_step == 3 and routine.timer > 0 and routine.timer < .12 and bay_return.is_finite():
					parked = parked or cart.global_position.distance_to(bay_return) > .08
			if routine.shopping_step == 1 and routine.timer > 0 and routine.slot.has("key"):
				visited[routine.slot.key] = true
				if routine.message.begins_with("Picking up"):
					pickup = town.editor.pieces[routine.slot.key][0]
			if routine.checkout_plot < 0:
				break
		check(pulled and pushing and parked,"the trolley rolls out, stays in both paws, and rolls back for "+product)
		check(scanned and packed,"the first item crosses the scanner and the bag settles in the basket for "+product)
		check(stages.has(1) and stages.has(2) and stages.has(3),"grocery route includes pickup, checkout and trolley return for "+product)
		check(visited.size() in range(2,9) and pickup == departments[product],"browse displays before buying "+product+" from its department")
		check(town.home.product_stock(market,product) == stock-1,"checkout reduces stock for "+product+" · "+str(buyer.position)+" · "+routine.message)
		check(town.home.purchases.get(buyer.resident_id,{}).get(product,0) == 1,"purchase added to buyer's groceries")
	var order := ["Rice","Yogurt","Oats"]
	town._grocery_action(order[0])
	var fills: Array[int] = []
	var pickups: Array[String] = []
	for frame in 2100:
		await physics_frame
		if not routine.has_trolley():
			if routine.checkout_plot < 0:
				break
			continue
		var count: int = routine.trolley_basket.get_child_count()
		if count not in fills:
			fills.append(count)
		if is_instance_valid(routine.grocery_pickup):
			var product := String(routine.grocery_pickup.name)
			if product not in pickups:
				pickups.append(product)
				check(town.home.product_stock(market,product) == 6,"taking "+product+" leaves stock until checkout")
				if product == order[0]:
					town._grocery_action(order[1])
					town._grocery_action(order[2])
	check(fills == [0,1,2,3] and pickups == order,
		"the trolley fills with each selected item in pickup order · %s · %s · %s" % [fills,pickups,routine.message])
	check(not routine.has_trolley() and order.all(func(product):
		return town.home.product_stock(market,product) == 5 and town.home.purchases[buyer.resident_id].get(product) == 1),
		"checkout buys the whole trolley and returns it")
	check(town.home.visitors_today(town.home.grocery_venue_id(shop)) == 1,"multiple trips by the same shopper count as one visitor")
	var legacy := town.editor.pieces.duplicate()
	for display: String in Facilities.GROCERY_DISPLAYS:
		var key: Vector4i = shop.slots[display].key
		legacy.erase(key)
		if display == Facilities.GLASS_FRIDGE:
			legacy[key] = ["Fridge",0,town.editor.new_piece_id()]
	town.editor.apply(legacy)
	var old_shop = town.home.store(market)
	check(old_shop.grocery_problem.is_empty()
		and town.home.grocery_product_slots(old_shop,"Bread")[0].key == old_shop.slots["Grocery shelf"].key
		and town.home.grocery_product_slots(old_shop,Facilities.ORANGES)[0].key == old_shop.slots["Grocery shelf"].key
		and town.home.grocery_product_slots(old_shop,"Milk")[0].key == old_shop.slots["Fridge"].key
		and town.home.grocery_product_slots(old_shop,"Sausages").is_empty(),
		"legacy shelves and fridges still supply groceries")
	town.editor.undo()
	shop = town.home.store(market)
	check_larger_store(town,market_cell,market,routine)
	town.editor.undo()
	shop = town.home.store(market)
	var till: Vector4i = shop.slots["Register"].key
	town.editor.demolish(till)
	check(town.home.store(market) == null,"removing checkout prevents purchases")
	var owner_routine: Routine = town.home.routines[owner]
	for action: String in owner_routine.queue.duplicate():
		owner_routine.cancel(action)
	var refill := Routine.refill_action(home.fridges.keys()[0])
	var daytime := town.home.game_time
	var warning := "Needs a reachable grocer with stock."
	owner_routine.request(refill)
	check(owner_routine.issue().contains(warning),"an unavailable grocer raises a refill warning during opening hours")
	town.home.game_time = town.home.CLOSING
	owner_routine.record_activity()
	check(not owner_routine.issue().contains(warning),"closing clears the daytime refill warning")
	owner_routine.request(refill)
	check(not owner_routine.issue().contains(warning),"a refill after closing does not warn even without a configured grocer")
	town.home.game_time = daytime
	town.editor.undo()
	check(town.home.store(market).grocery_problem.is_empty(),"undo restores checkout")
	town.free()

	var reloaded := Town.new()
	reloaded.home.path = path+".home"
	reloaded.editor.path = path+".plots"
	reloaded.wardrobe_save_path = path+".wardrobe"
	root.add_child(reloaded)
	check(reloaded.home.product_stock(market,"Milk") == 5,"stock persists across restart")
	check(reloaded.home.purchases.get("Pip",{}).get("Apples",0) == 1,"purchase persists across restart")
	check(reloaded.home.product_stock(market,Facilities.ORANGES) == 2
		and reloaded.home.purchases.get("Pip",{}).get(Facilities.ORANGES,0) == 1,"orange stock and purchases persist across restart")
	var reload_owner := reloaded.residents[1]
	var household = reloaded.home.households[reload_owner]
	for action in household.queue.duplicate():
		household.cancel(action)
	var fridge: String = reloaded.home.bed_plot(household.bed_id).fridges.keys()[0]
	reloaded.home.set_food(fridge,1)
	var inventory := {}
	for product: String in reloaded.home.PRODUCTS:
		inventory[product] = 0
	reloaded.home.grocery_stock[market] = inventory
	reloaded.home.next_decision = 0
	for frame in 120:
		await physics_frame
	check(reloaded.home.refill_assignee(fridge) == null and reloaded.home.food_stock(fridge) == 1,"sold-out store leaves the fridge unchanged")
	inventory["Milk"] = 2
	for frame in 2300:
		await physics_frame
		if reloaded.home.food_stock(fridge) == reloaded.home.CAPACITY:
			break
	check(reloaded.home.food_stock(fridge) == reloaded.home.CAPACITY,"restocked store lets the resident refill automatically")
	check(reloaded.home.product_stock(market,"Milk") == 1,"refill buys the available chilled product at checkout")
	check(reloaded.home.visitors_today(reloaded.home.grocery_venue_id(reloaded.home.store(market))) == 2,"the refill shopper is a second visitor")
	await check_bakery(reloaded,market_cell,market,reload_owner)
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Grocery failures: ",failures)
	quit(int(failures > 0))

func check_bakery(town: Town, market_cell: Vector2i, register: int, worker: CharacterBody3D) -> void:
	var home := town.home
	var id := town.editor.designate(Facilities.GROCERY,market_cell)
	check(home.assign_facility(id,worker,true),"assign an attendant to the grocery")
	var shop := home.store(register)
	var bakery: Dictionary = home.grocery_product_slots(shop,"Bread")[0]
	check(bakery.has("back") and bakery.at+bakery.back == 2*bakery.face,"the bakery cart has opposite customer and grocer spots")
	if not bakery.has("back"):
		return
	home.grocery_stock[register]["Bread"] = 6
	var visitor := town.residents[0]
	var guest = home.routines[visitor]
	home.routines[worker].relocate(town.editor.center(market_cell+Vector2i(2,5)))
	guest.relocate(town.editor.center(market_cell+Vector2i(3,5)))
	guest.buy(register,"Bread")
	var waited := false
	var handed_over := false
	var stowed := false
	for frame in 1700:
		await physics_frame
		waited = waited or (guest.bakery_waiting and town.editor.cell_at(worker.position) != bakery.back)
		if is_instance_valid(guest.bakery_loaf) and not handed_over:
			handed_over = true
			check(town.editor.cell_at(worker.position) == bakery.back and town.editor.cell_at(visitor.position) == bakery.at,
				"the grocer and shopper face each other across the cart")
			check(home.product_stock(register,"Bread") == 6,"the loaf is handed over before checkout")
		if guest.has_trolley() and guest.trolley_basket.has_node("Bread"):
			stowed = true
		if guest.checkout_plot < 0:
			break
	check(waited and handed_over and stowed and home.product_stock(register,"Bread") == 5,
		"the shopper waits for the grocer, puts the loaf in the trolley, and pays at checkout")

func check_larger_store(town: Town, market_cell: Vector2i, register: int, routine) -> void:
	var layout := town.editor.pieces.duplicate()
	for x in 4:
		for z in range(-3,0):
			layout[Vector4i(0,market_cell.x+x,market_cell.y+z,0)] = ["Oak floor",0]
		layout[Vector4i(0,market_cell.x+x,market_cell.y-3,3)] = ["Wall",0]
		layout[Vector4i(0,market_cell.x+x,market_cell.y-3,1)] = ["Grocery shelf",0]
	for z in range(-3,0):
		for x in [0,4]:
			layout[Vector4i(0,market_cell.x+x,market_cell.y+z,2)] = ["Wall",0]
	layout[Vector4i(0,market_cell.x+1,market_cell.y,3)] = ["Door",0]
	layout.erase(Vector4i(0,market_cell.x+1,market_cell.y,1))
	layout[Vector4i(0,market_cell.x,market_cell.y-1,1)] = [Facilities.BAKERY_COUNTER,1]
	town.editor.apply(layout)
	var shop = town.home.store(register)
	var shelves := {}
	for option: Dictionary in shop.service_slots["Grocery shelf"]:
		shelves[option.key] = true
	check(shelves.size() == 5,"the expanded store has nine browsable fixtures")
	var routes := {}
	var longest := 0
	for roll in 32:
		seed(roll)
		routine.shopping_stops.clear()
		check(routine.plan_grocery_stops(shop,"Milk"),"plan a trip through the expanded store")
		var stops: Array = routine.shopping_stops
		check(stops.size() in range(2,9) and stops.all(func(key): return stops.count(key) == 1),
			"trips stop at up to eight distinct displays")
		routes[str(stops)] = true
		longest = maxi(longest,stops.size())
	check(routes.size() > 1 and longest == 8,"large stores support varied routes including the full eight stops")
	routine.shopping_stops.clear()
	routine.relocate(routine.resident.position)
