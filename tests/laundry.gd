extends SceneTree

const Town = preload("res://scripts/town.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Town.Facilities
const Routine = preload("res://scripts/home_routine.gd")
const WASHER := Vector2i(2,1)
const DRYER := Vector2i(5,2)
const WARDROBE := Vector2i(6,4)
const BASKET := Vector2i(1,3)

var prefix := "user://laundry-%d" % OS.get_process_id()
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(result: bool, description: String) -> void:
	if not result:
		failures += 1
		printerr("FAIL ",description)

func open_town() -> Town:
	var town := Town.new()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	town.home.next_decision = INF
	return town

func place(editor: Editor, item: String, cell: Vector2i, turns: int) -> void:
	editor.tool = item
	editor.turns = turns
	editor.aim(Editor.center(cell))
	check(editor.target == Vector4i(0,cell.x,cell.y,1),item+" can be placed directly on the floor")
	editor.commit()

func run() -> void:
	var town := open_town()
	var editor := town.editor
	var home := town.home
	town.structure_type = Facilities.HOME
	for item: String in Facilities.LAUNDRY_APPLIANCES:
		check(item in town.build_options("Appliances"),item+" is available under Home appliances")
	for item: String in Facilities.WARDROBES:
		check(item in town.build_options("Furniture"),item+" is available under Home furniture")
	check(Facilities.LAUNDRY_BASKET in town.build_options("Furniture"),"the laundry basket is available under Home furniture")
	town.structure_type = Facilities.GROCERY
	check(Facilities.WASHER not in town.build_options("Appliances"),"the washer is specific to homes")

	editor.tool = "Road"
	editor.start_road(Editor.center(Vector2i(-6,8)))
	editor.extend_road(Editor.center(Vector2i(18,8)))
	editor.commit()
	var layout := editor.pieces.duplicate()
	for x in range(1,7):
		for z in range(1,5):
			layout[Vector4i(0,x,z,0)] = ["Oak floor",0]
		layout[Vector4i(0,x,1,3)] = ["Wall",0]
		layout[Vector4i(0,x,5,3)] = ["Door" if x == 4 else "Wall",0]
	for z in range(1,5):
		for x in [1,7]:
			layout[Vector4i(0,x,z,2)] = ["Wall",0]
	layout[Vector4i(0,4,5,0)] = ["Path",0]
	var bed := editor.new_piece_id()
	var second_bed := editor.new_piece_id()
	layout[Vector4i(0,1,1,1)] = ["Bed",0,bed]
	layout[Vector4i(0,5,3,1)] = ["Bed",1,second_bed]
	layout[Vector4i(0,6,1,1)] = ["Fridge",0,editor.new_piece_id()]
	layout[Vector4i(0,1,4,1)] = [Facilities.BATHTUBS[0],0]
	editor.apply(layout)
	place(editor,Facilities.WASHER,WASHER,1)
	place(editor,Facilities.DRYER,DRYER,2)
	place(editor,Facilities.WARDROBES[1],WARDROBE,3)

	var host := town.residents[0]
	var routine: Routine = home.routines[host]
	check(home.assign_bed(host,bed),"the furnished home has an assignable bed")
	routine.cancel("Eat")
	routine.cancel("Sleep")
	var housemate: Routine = home.routines[town.residents[1]]
	check(home.assign_bed(housemate.resident,second_bed),"the second resident shares the same home")
	housemate.cancel("Eat")
	housemate.cancel("Sleep")
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	host.position = Editor.center(WASHER+Vector2i.RIGHT)
	check(not routine.can_do_laundry(),"appliances alone do not start laundry")
	place(editor,Facilities.LAUNDRY_BASKET,BASKET,1)
	var basket_key := Vector4i(0,BASKET.x,BASKET.y,1)
	var basket_id: String = editor.pieces[basket_key][2]
	var clothes: Node3D = editor.nodes[basket_key].get_node("BasketClothes")
	home.collect_daily_laundry()
	home.collect_daily_laundry()
	check(home.laundry_baskets.get(basket_id,0) == 2 and clothes.get_child(1).visible
		and not clothes.get_child(2).visible,"both residents contribute once and the basket looks partly full")
	routine.request(Routine.LAUNDRY)
	check(routine.queue.is_empty() and town.interaction_label() != "Do laundry","a partial basket cannot start laundry")
	home.game_time += home.DAY
	home.collect_daily_laundry()
	check(town.interaction_label() == "Do laundry","the rotated washer offers laundry in Play as")
	town.interact()
	housemate.request(Routine.LAUNDRY)
	check(Routine.LAUNDRY in routine.queue and Routine.LAUNDRY not in housemate.queue,"only one resident can claim the household load")
	var basket_front := Editor.center(BASKET+Vector2i.RIGHT)
	var washer_front := Editor.center(WASHER+Vector2i.RIGHT)
	check(home.laundry_baskets.get(basket_id,0) == Facilities.LAUNDRY_CAPACITY and not routine.laundry_collected,
		"starting at the washer leaves the clothes in the basket")
	var seen: Array[String] = []
	for frame in 500:
		await physics_frame
		if routine.timer > 0.0 and routine.message not in seen:
			seen.append(routine.message)
		if routine.laundry_collected:
			break
	check(host.position.distance_to(basket_front) < .12 and routine.laundry_collected
		and home.laundry_baskets.get(basket_id,0) == 0 and not clothes.get_child(0).visible,
		"the resident reaches the rotated basket and collects the clothes there")
	home.collect_daily_laundry()
	var carried := false
	var open_doors := {}
	var folded := {}
	var wet_carry := false
	var washer: Node3D = editor.nodes[Vector4i(0,WASHER.x,WASHER.y,1)].get_node("LaundryDoor")
	var dryer: Node3D = editor.nodes[Vector4i(0,DRYER.x,DRYER.y,1)].get_node("LaundryDoor")
	var drum: Node3D = editor.nodes[Vector4i(0,WASHER.x,WASHER.y,1)].get_node("LaundryDrum")
	for frame in 1200:
		await physics_frame
		for door: Node3D in [washer,dryer]:
			if door.rotation.y < -1.5 and is_instance_valid(routine.food) and routine.food.visible:
				open_doors[door] = true
		if routine.message == "Taking laundry to the dryer" and not routine.waypoints.is_empty() and is_instance_valid(routine.food):
			wet_carry = wet_carry or routine.food.is_visible_in_tree()
		if routine.message == "Folding clothes" and is_instance_valid(routine.food):
			if routine.food.rotation.z > .18: folded["width"] = true
			if routine.food.rotation.x > .18: folded["depth"] = true
			if routine.timer < .18:
				var paw: Node3D = host.arms[1]
				if paw.to_global(Vector3(signf(paw.position.x)*.105,-.39,.065)).distance_to(routine.food.to_global(Vector3(.12,.07,.04))) < .045:
					folded["seam"] = true
		if host.position.distance_to(basket_front) > .25 and host.position.distance_to(washer_front) > .25:
			var bundle := host.visual.get_node_or_null("BasketClothes") as Node3D
			carried = carried or (bundle != null and bundle.is_visible_in_tree())
		if routine.timer > 0.0 and routine.message not in seen:
			seen.append(routine.message)
			if routine.message == "Loading the washer":
				check(carried and host.position.distance_to(washer_front) < .12 and is_zero_approx(drum.rotation.z),
					"the resident carries the clothes to the washer before the drum starts")
			if routine.message == "Washing clothes":
				check(not is_instance_valid(routine.food) or not routine.food.is_visible_in_tree(),
					"the resident lets go of the clothes before washing")
		if routine.queue.is_empty():
			break
	check(open_doors.size() == 2 and is_zero_approx(washer.rotation.y) and is_zero_approx(dryer.rotation.y),"both machine doors open for the bundle and close after use")
	check(wet_carry and folded.size() == 3,"the wet bundle travels to the dryer and the resident folds both axes and smooths the seam")
	check(seen == ["Picking up clothes","Loading the washer","Washing clothes","Drying clothes","Folding clothes","Putting clothes away"],
		"the resident collects and loads the clothes before washing, drying, folding and putting them away")
	check(routine.message == "Clothes put away" and home.laundry_piles.is_empty(),"a reachable wardrobe takes the folded clothes")
	check(home.laundry_baskets.get(basket_id,0) == 1 and clothes.get_child(0).visible and not housemate.can_do_laundry(),
		"the wash leaves clothes added to the basket after pickup for a future load")

	# Block just the wardrobe's front, leaving the washer and dryer reachable.
	place(editor,"Chair",WARDROBE+Vector2i.LEFT,0)
	town.set_view(Town.View.TOWN)
	home.collect_daily_laundry()
	home.game_time = 2.0*home.DAY+home.MORNING+Routine.MORNING_WINDOW
	home.collect_daily_laundry()
	routine.choose_activity()
	check(routine.queue.has(Routine.LAUNDRY),"a resident with free time starts laundry on a new day")
	for frame in 500:
		await physics_frame
		if routine.message == "Taking laundry to the washer" and host.position.distance_to(basket_front) > .25:
			break
	routine.cancel(Routine.LAUNDRY)
	check(routine.queue.is_empty() and routine.laundry_collected and home.laundry_baskets.get(basket_id,0) == 0
		and home.save_state(),"interrupting the trip to the washer preserves the collected load")
	town.free()
	town = open_town()
	editor = town.editor
	home = town.home
	host = town.residents[0]
	routine = home.routines[host]
	check(routine.laundry_collected and routine.can_do_laundry() and home.laundry_baskets.get(basket_id,0) == 0,
		"reloading keeps the collected load available without a second full basket")
	routine.choose_activity()
	for frame in 750:
		await physics_frame
		if routine.laundry_step == Routine.LaundryStep.DRY:
			break
	check(routine.laundry_step == Routine.LaundryStep.DRY,"washing finishes before the interruption")
	var dryer_key := Vector4i(0,DRYER.x,DRYER.y,1)
	editor.demolish(dryer_key)
	check(routine.queue.is_empty() and routine.laundry_step == Routine.LaundryStep.DRY,"removing the dryer preserves the washed load")
	home.game_time += home.DAY
	home.collect_daily_laundry()
	var saved_fill: int = home.laundry_baskets[basket_id]
	check(home.save_state(),"the interrupted load can be saved")
	town.free()

	town = open_town()
	editor = town.editor
	home = town.home
	host = town.residents[0]
	routine = home.routines[host]
	check(routine.laundry_step == Routine.LaundryStep.DRY,"reloading preserves the washed load")
	home.collect_daily_laundry()
	check(home.laundry_baskets.get(basket_id,0) == saved_fill and saved_fill == 2
		and editor.nodes[basket_key].get_node("BasketClothes").get_child(1).visible,
		"reloading preserves basket fill, appearance, and daily contributions")
	place(editor,Facilities.DRYER,DRYER,2)
	routine.choose_activity()
	for frame in 1200:
		await physics_frame
		if routine.queue.is_empty():
			break
	check(routine.message == "Folded clothes left on the floor" and home.laundry_piles.size() == 1
		and home.laundry_layer.get_child_count() == 1,"an inaccessible wardrobe leaves a visible pile on the floor")
	check(home.save_state(),"the floor pile can be saved")
	town.free()

	town = open_town()
	editor = town.editor
	home = town.home
	host = town.residents[0]
	routine = home.routines[host]
	check(home.laundry_piles.size() == 1 and home.laundry_layer.get_child_count() == 1,"the floor pile survives reload")
	var blocked_hint: Callable = home.laundry_layer.get_child(0).get_meta("loose_item_hint")
	check(blocked_hint.call().contains("Clear a path"),"the reloaded laundry pile explains how to reach a blocked wardrobe")
	var wardrobe_key := Vector4i(0,WARDROBE.x,WARDROBE.y,1)
	editor.demolish(wardrobe_key)
	editor.demolish(Vector4i(0,WARDROBE.x-1,WARDROBE.y,1))
	editor.demolish(dryer_key)
	editor.demolish(Vector4i(0,WASHER.x,WASHER.y,1))
	routine.choose_activity()
	check(routine.queue.is_empty(),"the resident leaves the pile until a wardrobe is added")
	var missing_hint: Callable = home.laundry_layer.get_child(0).get_meta("loose_item_hint")
	check(missing_hint.call().contains("Add a reachable wardrobe"),"clean laundry explains which fixture to add")
	place(editor,Facilities.WARDROBES[0],WARDROBE,3)
	var ready_hint: Callable = home.laundry_layer.get_child(0).get_meta("loose_item_hint")
	check(ready_hint.call().contains("A resident can put it away"),"a reachable wardrobe updates the clean laundry guidance")
	home.next_decision = 0.0
	var saw_pickup := false
	for frame in 750:
		await physics_frame
		saw_pickup = saw_pickup or routine.message == "Picking up clothes"
		if routine.floor_laundry_carried and routine.held_shirt != null and routine.held_shirt.visible:
			break
	check(saw_pickup and routine.floor_laundry_carried and home.laundry_layer.get_child_count() == 0
		and is_instance_valid(routine.held_shirt) and routine.held_shirt.visible,"adding a wardrobe starts pickup and the hanging animation")
	editor.demolish(wardrobe_key)
	check(routine.queue.is_empty() and home.laundry_piles.size() == 1 and home.laundry_layer.get_child_count() == 1,
		"removing the wardrobe mid-animation leaves the clothes available for another attempt")
	place(editor,Facilities.WARDROBES[2],WARDROBE,3)
	var wardrobe: Node3D = editor.nodes[wardrobe_key]
	var drawer: Node3D = wardrobe.get_node("ClothesDrawer")
	var saw_hung_shirt := false
	var saw_filled_drawer := false
	for frame in 750:
		await physics_frame
		saw_hung_shirt = saw_hung_shirt or (wardrobe.get_node("LeftDoor").rotation.y < -.5 and wardrobe.get_node("HangingClothes").visible)
		saw_filled_drawer = saw_filled_drawer or (drawer.position.z > .15 and drawer.get_node("DrawerClothes").visible)
		if home.laundry_piles.is_empty():
			break
	check(saw_hung_shirt and saw_filled_drawer and is_zero_approx(drawer.position.z),
		"the resident hangs a shirt and puts folded clothes into a drawer before closing it")
	check(home.laundry_piles.is_empty() and home.laundry_layer.get_child_count() == 0 and home.save_state(),
		"putting away the clothes clears the visible pile and saves its removal")
	town.free()

	town = open_town()
	check(town.home.laundry_piles.is_empty(),"the collected pile stays gone on reload")
	town.free()
	for ext in [".plots",".home",".wardrobe"]:
		if FileAccess.file_exists(prefix+ext):
			DirAccess.remove_absolute(prefix+ext)
	print("Laundry failures: ",failures)
	quit(int(failures > 0))
