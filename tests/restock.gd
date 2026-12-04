extends SceneTree

const Town = preload("res://scripts/town.gd")
const Grocery := "Grocery store"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	var town := Town.new()
	var path := "user://test-stock-%s" % OS.get_process_id()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(-8,8)))
	town.editor.extend_road(town.editor.center(Vector2i(20,8)))
	town.editor.commit()
	var staffed := town.editor.structure_template(Vector2i(1,1),Grocery)
	var other := town.editor.structure_template(Vector2i(9,1),Grocery)
	var room = town.home.graph.structure_rooms[staffed]
	var register: int = room.register_id
	var other_register: int = town.home.graph.structure_rooms[other].register_id
	var worker := town.residents[0]
	town.editor.home_template(Vector2i(-6,1))
	town.home.move_in(worker)
	check(town.home.assign_facility(staffed,worker,true),"assign a worker to the first grocery")
	var routine = town.home.routines[worker]
	town.home.game_time = 17.0*town.home.HOUR
	town.home.grocery_stock[register] = {"Apples":1,"Milk":0}
	town.home.grocery_stock[other_register] = {"Apples":0,"Milk":0}
	var produce_seen := false
	var fridge_seen := false
	var fridge_waited := false
	for frame in 1200:
		await physics_frame
		produce_seen = produce_seen or routine.restock_fixture == Town.Facilities.PRODUCE_DISPLAY
		fridge_seen = fridge_seen or routine.restock_fixture == "Fridge"
		if town.home.product_stock(register,"Apples") == 6 and town.home.product_stock(register,"Milk") == 0:
			fridge_waited = true
		if town.home.product_stock(register,"Milk") == 6:
			break
	check(produce_seen and fridge_seen and fridge_waited,"worker walks to and fills the produce display and glass fridge separately")
	check(town.home.product_stock(register,"Apples") == 6 and town.home.product_stock(register,"Milk") == 6,"both sections refill automatically")
	check(town.home.product_stock(other_register,"Apples") == 0 and town.home.product_stock(other_register,"Milk") == 0,"unassigned store stock is untouched")
	check(routine.restock_register < 0 and routine.work_id.is_empty(),"after restocking the worker is free for other activities")
	var cfg := ConfigFile.new()
	check(cfg.load(town.home.path) == OK and cfg.get_value("grocery","stock",{}).get(register,{}).is_empty(),"restock saves shop inventory")
	var oranges := Town.Facilities.ORANGES
	var tree: String = town.editor.Landscape.ORANGE_TREE
	town.home.restock_grocery(register)
	check(town.home.product_stock(register,oranges) == 0,"ordinary restocking leaves oranges out of stock")
	var blocked := Vector2i(6,4)
	var layout := town.editor.pieces.duplicate()
	layout[Vector4i(0,blocked.x,blocked.y,1)] = [tree,0]
	for step: Vector2i in town.editor.STEPS:
		layout[town.editor.edge_key(blocked,blocked+step)] = [town.editor.FENCES[0],0]
	town.editor.apply(layout)
	for frame in 90:
		await physics_frame
	check(routine.orange_tree.is_empty() and town.home.product_stock(register,oranges) == 0,"a fenced-off tree cannot supply the grocery")
	var reachable := Vector2i(7,5)
	var tree_key := Vector4i(0,reachable.x,reachable.y,1)
	town.editor.tool = tree
	town.editor.aim(town.editor.center(reachable))
	town.editor.commit()
	check(town.editor.pieces.get(tree_key,[]).has(tree),"plant an orange tree with space around it")
	var picking := false
	var pile: Node3D
	for frame in 1100:
		await physics_frame
		if routine.message == "Picking oranges":
			picking = routine.orange_tree.get("key") == tree_key and is_instance_valid(routine.orange_pile)
			pile = routine.orange_pile
		if routine.message == "Delivering oranges to the grocery store":
			break
	check(picking and is_instance_valid(pile) and pile == routine.orange_pile and worker.head_space.is_ancestor_of(pile)
		and pile.get_child_count() == town.home.ORANGE_HARVEST_SIZE and pile.get_children().all(func(fruit): return fruit.visible)
		and town.home.product_stock(register,oranges) == 0,
		"the grocer picks from the reachable tree and carries all five oranges on their head to the store")
	check(town.home.orange_tree_total(tree_key) == town.home.ORANGE_HARVEST_SIZE,
		"the tree counts the harvest before delivery")
	town.editor.demolish(tree_key)
	check(routine.orange_pile == null and town.home.product_stock(register,oranges) == 0,"a layout edit clears an undelivered pile")
	town.editor.undo()
	for frame in 1700:
		await physics_frame
		if town.home.product_stock(register,oranges) > 0:
			break
	check(town.home.product_stock(register,oranges) == town.home.ORANGE_HARVEST_SIZE and town.home.product_stock(other_register,oranges) == 0,
		"the harvest stocks only the grocer's store")
	check(routine.orange_pile == null,"the grocer clears the pile after delivery")
	check(town.home.orange_tree_total(tree_key) == 2*town.home.ORANGE_HARVEST_SIZE,
		"undoing removal restores the tree's history and delivery does not count an extra harvest")
	check(town.home.orange_tree_total(Vector4i(0,blocked.x,blocked.y,1)) == 0,
		"the harvest leaves other trees' totals alone")
	town.home.restock_grocery(register)
	check(cfg.load(town.home.path) == OK and cfg.get_value("grocery","stock",{}).get(register,{}).get(oranges) == town.home.ORANGE_HARVEST_SIZE,
		"the harvest saves and survives ordinary restocking")
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Restock failures: ",failures)
	quit(int(failures > 0))
