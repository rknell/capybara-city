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
	var shelf_seen := false
	var fridge_seen := false
	var fridge_waited := false
	for frame in 1200:
		await physics_frame
		shelf_seen = shelf_seen or routine.restock_fixture == "Grocery shelf"
		fridge_seen = fridge_seen or routine.restock_fixture == "Fridge"
		if town.home.product_stock(register,"Apples") == 6 and town.home.product_stock(register,"Milk") == 0:
			fridge_waited = true
		if town.home.product_stock(register,"Milk") == 6:
			break
	check(shelf_seen and fridge_seen and fridge_waited,"worker walks to and fills each section separately")
	check(town.home.product_stock(register,"Apples") == 6 and town.home.product_stock(register,"Milk") == 6,"both sections refill automatically")
	check(town.home.product_stock(other_register,"Apples") == 0 and town.home.product_stock(other_register,"Milk") == 0,"unassigned store stock is untouched")
	check(routine.restock_register < 0 and routine.work_id.is_empty(),"after restocking the worker is free for other activities")
	var cfg := ConfigFile.new()
	check(cfg.load(town.home.path) == OK and cfg.get_value("grocery","stock",{}).get(register,{}).is_empty(),"restock saves shop inventory")
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Restock failures: ",failures)
	quit(int(failures > 0))
