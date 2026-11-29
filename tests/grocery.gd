extends SceneTree

const Town = preload("res://scripts/town.gd")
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
	check(shop.grocery_problem.is_empty(),"grocery template ready · "+shop.grocery_problem)
	var home = town.home.graph.room_at[home_cell]
	check(home.problem.is_empty() and home.beds.size() == 1,"either side of town supports housing")
	var buyer := town.residents[0]
	var owner := town.residents[1]
	town.home.move_in(owner)
	check(town.home.bed_plot(town.home.households[owner].bed_id) == home,"resident can be housed on either side of town")
	town.select_index(0)
	check(town._open_grocery(shop.slots["Register"].key),"register opens grocery menu")
	check(town.hud.grocery_choices.size() == 13 and town.home.CHILLED.size() == 3
		and town.home.Facilities.CROPS.all(func(crop): return town.hud.grocery_choices.has(crop)),
		"grocery menu includes all six crops alongside shelf and chilled staples")

	var routine = town.home.routines[buyer]
	for product in ["Milk","Apples"]:
		town._grocery_action(product)
		var stages := {}
		for frame in 1450:
			await physics_frame
			stages[routine.shopping_step] = true
			if routine.checkout_plot < 0:
				break
		check(stages.has(1) and stages.has(2) and stages.has(3),"grocery route includes pickup, checkout and trolley return for "+product)
		check(town.home.product_stock(market,product) == 5,"checkout reduces stock for "+product+" · "+str(buyer.position)+" · "+routine.message)
		check(town.home.purchases.get(buyer.resident_id,{}).get(product,0) == 1,"purchase added to buyer's groceries")
	check(town.home.visitors_today(town.home.grocery_venue_id(shop)) == 1,"two trips by the same shopper count as one visitor")
	var till: Vector4i = shop.slots["Register"].key
	town.editor.demolish(till)
	check(town.home.store(market) == null,"removing checkout prevents purchases")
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
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Grocery failures: ",failures)
	quit(int(failures > 0))
