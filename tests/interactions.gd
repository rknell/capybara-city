extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
const Routine = preload("res://scripts/home_routine.gd")
var errors := 0
var town: Town

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",description)

func press_e() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	root.push_input(event,true)

func approach(tile: Vector2i) -> void:
	town.selected.position = town.editor.center(tile)

func run() -> void:
	town = Town.new()
	var path := "user://interaction-test-"+str(OS.get_process_id())
	town.editor.path = path+".plots"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	await physics_frame

	var chair := Vector4i(0,-7,10,1)
	var blocked_edge := Vector4i(0,-7,11,3)
	var bed := Vector4i(0,-4,10,1)
	var fridge := Vector4i(0,0,10,1)
	var tree_key := Vector4i(0,15,10,1)
	var tree_fence := Vector4i(0,15,11,3)
	town.editor.apply({
		chair:["Chair",0],
		blocked_edge:["Wall",0],
		bed:["Bed",1,"test-bed"],
		fridge:["Futuristic fridge",0,"test-fridge"],
		Vector4i(0,3,10,1):["Trolley return",0],
		Vector4i(0,6,10,1):["Mirror",0],
		Vector4i(0,9,10,1):["Exercise mat",0],
		Vector4i(0,12,10,1):[Facilities.FERN,0],
		tree_key:["Orange tree",0],
		tree_fence:["Picket fence",0],
		Vector4i(0,18,10,1):["Slide",1],
	})
	town.select_index(0)
	await move_resident()
	town.set_view(Town.View.PLAY)
	var routine: Routine = town.home.routines[town.selected]

	approach(Vector2i(-7,11))
	check(town.interaction_label().is_empty(),"a wall blocks the chair interaction")
	town.editor.demolish(blocked_edge)
	check(town.interaction_label() == "Sit in chair","the chair shows its own action")
	var standing := town.selected.position
	press_e()
	await physics_frame
	check(town.selected.sitting and town.interaction_label() == "Stand up","E seats the resident and offers Stand up")
	press_e()
	check(not town.selected.sitting and town.selected.position == standing,"E stands at the original spot")
	press_e()
	town.editor.demolish(chair)
	check(not town.selected.sitting,"removing an occupied chair releases the resident")

	approach(Vector2i(-3,11))
	routine.request("Play")
	press_e()
	check(routine.queue == ["Sleep","Play"] and routine.message == "Sleeping in bed","E uses the unassigned bed from its rotated footprint and keeps the queue")
	check(routine.snapshot().queue == ["Play"],"the direct pose leaves the queued activity in the save")
	check(town.interaction_label() == "Wake up","a sleeping resident can wake early")
	press_e()
	check(routine.queue == ["Play"] and routine.timer == 0,"waking resumes the queued action")
	routine.cancel("Play")
	town.home.households[town.residents[1]] = town.home.routines[town.residents[1]]
	town.home.routines[town.residents[1]].bed_id = "test-bed"
	check(town.interaction_label().is_empty(),"another resident’s reserved bed is unavailable")

	approach(Vector2i(0,11))
	routine.needs.Hunger = 44
	press_e()
	check(routine.message == "Finding a place to eat" and town.interaction_label() == "Cancel meal","E picks up food from the nearby fridge")
	press_e()
	check(town.home.food_stock("test-fridge") == 4 and town.home.fridge_users.is_empty(),"stopping a meal releases the fridge and preserves stock")
	press_e()
	var ate_away_from_fridge := false
	for frame in 240:
		await physics_frame
		if routine.message == "Eating from the fridge":
			ate_away_from_fridge = town.selected.sitting and town.editor.cell_at(town.selected.position) != Vector2i(0,11)
		if town.home.food_stock("test-fridge") == 3:
			break
	check(ate_away_from_fridge,"without a meal seat, the resident carries food away from the fridge and sits to eat")
	check(town.home.food_stock("test-fridge") == 3 and routine.needs.Hunger > 99,"finishing a meal consumes one portion and restores hunger")
	town.home.set_food("test-fridge",0)
	approach(Vector2i(0,11))
	press_e()
	check(town.hud.fridge_panel.visible and town.hud.fridge_status.text.begins_with("0 / 6"),"E shows the stock of an empty fridge")
	town._close_furniture()

	approach(Vector2i(3,11))
	town.hud.interacted.emit()
	check(routine.has_trolley(),"the on-screen action borrows a trolley")
	var trolley := routine.trolley
	approach(Vector2i(4,11))
	await physics_frame
	check(trolley.get_parent() == town.selected.visual and routine.has_trolley(),"the trolley follows the resident between fixtures")
	approach(Vector2i(3,11))
	press_e()
	check(not routine.has_trolley(),"E returns the trolley")

	approach(Vector2i(6,11))
	press_e()
	check(town.view == Town.View.DRESS and town.hud.creator.visible,"E at a mirror opens the wardrobe")
	var preview_head := town.hud.creator_model.head_joint
	var rest := preview_head.rotation
	for frame in 20: await physics_frame
	check(preview_head.rotation.distance_to(rest) > .20,"the wardrobe preview glances at the outfit")
	for frame in 36: await physics_frame
	check(preview_head.rotation.distance_to(rest) < .03,"the preview returns its gaze")
	town.set_view(Town.View.PLAY)
	approach(Vector2i(9,11))
	routine.needs.Fitness = 30
	press_e()
	check(routine.message == "Working out","the exercise mat starts an independent workout")
	var jumps := 0
	var airborne := false
	for frame in 245:
		await physics_frame
		var raised: bool = town.selected.visual.position.y > .18
		if raised and not airborne: jumps += 1
		airborne = raised
	check(jumps == 2 and not airborne,"the resident performs two star jumps and lands")
	check(routine.needs.Fitness > 99,"finishing a workout restores fitness")

	approach(Vector2i(12,11))
	check(town.interaction_label() == "Water fern","an accessible fern offers watering")
	press_e()
	check(routine.message == "Watering the fern" and is_instance_valid(routine.food),"fern interaction uses a watering prop")
	var fern: Node3D = town.editor.nodes[Vector4i(0,12,10,1)]
	var poured := false
	for frame in 95:
		await physics_frame
		var drop := routine.food.get_node("Drop3") as Node3D
		var landing := fern.to_local(drop.global_position)
		if drop.visible and landing.y < .35 and Vector2(landing.x,landing.z).length() < .16:
			poured = true
	check(poured and fern.get_node("WateredLeaf").rotation.z > 0.0,"fern watering lands inside the pot and bends a leaf")
	press_e()
	check(routine.timer == 0.0 and routine.food == null,"canceling watering clears the prop")

	approach(Vector2i(15,11))
	check(town.interaction_label() != Facilities.PICK_ORANGES,"a fence blocks orange picking")
	town.editor.demolish(tree_fence)
	check(town.interaction_label() == Facilities.PICK_ORANGES,"an accessible orange tree offers picking")
	town.selected.wear(true,Town.Resident.extra_choices().find("Orange"))
	press_e()
	check(routine.message == "Picking oranges" and town.interaction_label() == "Stop picking","E starts the picking animation")
	press_e()
	await physics_frame
	check(town.selected.accessory_mesh.visible and routine.food == null,"canceling picking restores the wardrobe orange")
	check(town.home.leisure.count(town.selected,"oranges") == 0,"canceling picking yields no oranges")
	check(town.home.orange_tree_total(tree_key) == 0,"canceling picking leaves the tree total at zero")
	town.hud.interacted.emit()
	var pile: Node3D = routine.food
	check(is_instance_valid(pile) and town.selected.head_space.is_ancestor_of(pile)
		and pile.get_child_count() == 5 and pile.get_children().all(func(fruit): return not fruit.visible),
		"picking starts with space for five oranges on the head")
	check(town.selected.position.distance_to(town.editor.center(Vector2i(tree_key.y,tree_key.z))) > 1.0,
		"the picker stands clear of the orange canopy")
	var counts: Array[int] = []
	var in_paw := {}
	for frame in 200:
		await physics_frame
		var progress: float = (1.0-routine.timer/routine.ORANGE_PICK_SECONDS)*5.0
		var i := floori(progress)
		if i < 5 and fposmod(progress,1.0) > .36 and fposmod(progress,1.0) < .48:
			var side := -1.0 if routine.FacilityArt.PILE_ORANGES[i].x < 0 else 1.0
			var paw: Node3D = town.selected.arms[0 if side < 0 else 1]
			if pile.get_child(i).global_position.distance_to(paw.to_global(Vector3(side*.105,-.39,.065))) < .065:
				in_paw[i] = true
		var count := pile.get_children().filter(func(fruit): return fruit.visible).size()
		if counts.is_empty() or counts.back() != count:
			counts.append(count)
		if routine.timer <= 0:
			break
	check(in_paw.size() == 5,"each picked orange passes through the reaching paw")
	check(counts == [0,1,2,3,4,5] and pile == routine.picked_orange_pile,"the resident adds one orange at a time to the pile")
	check(pile.get_child(4).position.is_equal_approx(Vector3(0,.107,0))
		and pile.get_children().slice(0,4).all(func(fruit): return (is_zero_approx(fruit.position.y)
			and is_equal_approx(fruit.position.length(),Vector2(.080,.080).length()))),
		"the fifth orange rests over the center of four level base oranges")
	check(town.home.leisure.details(town.selected) == "5 oranges","finishing picking puts oranges on the resident card")
	check(town.home.orange_tree_total(tree_key) == 5,"finishing picking counts the fruit on that tree")
	var picked_at := town.selected.position
	town.yaw = 0.0
	town.stick = Vector2.LEFT
	for frame in 12:
		await physics_frame
	town.stick = Vector2.ZERO
	check(town.selected.position.distance_to(picked_at) > .1 and routine.picked_orange_pile == pile
		and town.selected.head_space.is_ancestor_of(pile) and not town.selected.accessory_mesh.visible,
		"manual walking keeps the harvested oranges on the moving head with the wardrobe orange tucked away")
	var saved := ConfigFile.new()
	check(town.home.save_state() and saved.load(town.home.path) == OK,"save the harvest")
	var restored := preload("res://scripts/leisure_activities.gd").new(town.home)
	restored.restore(saved.get_value("venues","leisure",{}))
	check(restored.count(town.selected,"oranges") == 5 and restored.count(town.residents[1],"oranges") == 0,
		"picked oranges survive reload for the right resident")
	var tree_id: String = town.editor.pieces[tree_key][2]
	check(saved.get_value("garden","orange_harvests",{}).get(tree_id,0) == 5,"the tree's harvest count is saved")

	town.home.set_food("test-fridge",5)
	approach(Vector2i(0,11))
	await physics_frame
	check(pile == routine.picked_orange_pile and town.interaction_label() == Routine.DROP_ORANGES,
		"the oranges stay on the head until the resident uses the fridge")
	var top: Node3D = pile.get_child(4)
	var resting_place := top.position
	var door: Node3D = town.editor.nodes[fridge].get_node("FridgeDoor")
	press_e()
	for frame in 30:
		await physics_frame
	check(door.rotation.y < -2 and top.position.distance_to(resting_place) > .1,"the top orange moves off the head toward the fridge")
	press_e()
	await physics_frame
	check(town.home.food_stock("test-fridge") == 5 and routine.picked_orange_pile == pile
		and is_zero_approx(door.rotation.y) and top.position.is_equal_approx(resting_place) and pile.get_children().all(func(fruit): return fruit.visible),
		"canceling drop-off returns all five oranges to the head")
	press_e()
	var reached_shelf := false
	for frame in 100:
		await physics_frame
		if top.visible and door.rotation.y < -1 and top.global_position.distance_to(town.editor.nodes[fridge].to_global(Vector3(.12,.66,.19))) < .045:
			reached_shelf = true
		if routine.timer <= 0:
			break
	check(reached_shelf and is_zero_approx(door.rotation.y),"the fruit lands on the shelf before the door closes")
	check(town.home.food_stock("test-fridge") == 6 and town.home.leisure.count(town.selected,"oranges") == 4
		and routine.picked_orange_pile == pile and pile.get_child(0).visible and pile.get_child(1).visible
		and pile.get_child(2).visible and pile.get_child(3).visible and not top.visible,"a fridge with one free space takes one orange and leaves four on the head")

	town.set_view(Town.View.TOWN)
	town.town_focus = town.editor.center(Vector2i(15,10))+Vector3.UP*1.2
	town._update_camera()
	await process_frame
	var tree: Node3D = town.editor.nodes[tree_key]
	var point := town.camera.unproject_position(tree.to_global(Vector3(0,1.32,0)))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = point
	click.pressed = true
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)
	check(town.hud.orange_tree_panel.visible and town.hud.orange_tree_status.text == "5 oranges harvested",
		"clicking the canopy shows the correct total")
	var bird := tree.get_node_or_null("TreeBird") as Node3D
	check(bird != null and bird.visible,"clicking the tree releases a bird")
	if bird != null:
		var start := bird.position
		await create_timer(.35).timeout
		check(bird.position.distance_to(start) > .4,"the bird flies out of the canopy")
		await create_timer(1.0).timeout
		check(not is_instance_valid(bird),"the bird is removed after its flight")
	town.set_view(Town.View.PLAY)
	approach(Vector2i(15,11))
	town.yaw = 0.0
	town._update_camera()
	point = town.camera.unproject_position(tree.to_global(Vector3(0,1.48,0)))
	for pressed in [true,false]:
		var tap := InputEventScreenTouch.new()
		tap.position = point
		tap.pressed = pressed
		root.push_input(tap,true)
	check(town.hud.orange_tree_panel.visible and town.hud.orange_tree_status.text == "5 oranges harvested",
		"tapping the canopy while playing shows the tree's total")
	town._close_furniture()

	approach(Vector2i(19,11))
	routine.retry = .9
	check(town.interaction_label() == "Go down the slide","a standalone rotated slide can be used immediately after walking")
	press_e()
	for frame in 30:
		await physics_frame
		if town.selected.sitting:
			break
	check(town.selected.sitting and routine.slot.get("activity") == "Slide","E rides the standalone slide")
	press_e()
	check(not town.selected.sitting and routine.visit_id.is_empty(),"E dismounts the slide")

	await shop_with_trolley(routine)

	var destination := Vector2i(16,10)
	var moved_tree := Vector4i(0,destination.x,destination.y,1)
	town.editor.grab(tree_key)
	town.editor.aim(town.editor.center(destination))
	town.editor.commit()
	check(town.home.orange_tree_total(tree_key) == 0 and town.home.orange_tree_total(moved_tree) == 5,
		"the harvest total follows the tree when moved")
	town.queue_free()
	await process_frame
	var reloaded := Town.new()
	reloaded.editor.path = path+".plots"
	reloaded.home.path = path+".home"
	reloaded.wardrobe_save_path = path+".wardrobe"
	root.add_child(reloaded)
	check(reloaded.home.orange_tree_total(moved_tree) == 5,"a reloaded town restores the tree's total")
	check(reloaded.home.food_stock("test-fridge") == 6 and reloaded.home.leisure.count(reloaded.residents[0],"oranges") == 0,
		"reloading preserves the delivered food and empty inventory")

	for extension in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Interaction failures: ",errors)
	quit(int(errors > 0))

func move_resident() -> void:
	var resident := town.selected
	var origin := resident.position
	var routine: Routine = town.home.routines[resident]
	routine.request("Play")
	town.hud.location_buttons["Pick up"].pressed.emit()
	for frame in 10:
		await physics_frame
	check(town.carried == resident and resident.position == origin,"picking up pauses the resident at their saved position")
	var occupied := town.editor.center(Vector2i(-7,10))
	town._select_at(town.camera.unproject_position(occupied + Vector3.UP*.06))
	check(town.carried == resident and resident.position == origin,"a drop on furniture keeps the resident held")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape,true)
	check(town.carried == null and resident.position == origin and routine.queue == ["Play"],"Escape cancels pickup and preserves the routine")
	town.hud.location_buttons["Pick up"].pressed.emit()
	var target := town.editor.center(Vector2i(-8,12))
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = town.camera.unproject_position(target + Vector3.UP*.06)
		event.pressed = pressed
		root.push_input(event,true)
	check(town.carried == null and resident.position == target and routine.queue == ["Play"],"a touch drops the resident on clear ground and keeps their queue")
	routine.cancel("Play")
	await physics_frame
	await process_frame
	var saved := ConfigFile.new()
	check(saved.load(town.home.path) == OK and saved.get_value("home","routines",{}).get(resident.resident_id,{}).get("position") == target,
		"the dropped position is written to the town save")

func shop_with_trolley(routine: Routine) -> void:
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(1,7)))
	town.editor.extend_road(town.editor.center(Vector2i(13,7)))
	town.editor.commit()
	var anchor := Vector2i(1,1)
	town.editor.home_template(anchor,true)
	var shop = town.home.graph.room_at[anchor]
	var display: Dictionary = town.home.grocery_product_slots(shop,Facilities.ORANGES).front()
	approach(display.at)
	check(town.interaction_label() == Routine.DROP_ORANGES,"the produce display accepts the remaining oranges")
	press_e()
	for frame in 260:
		await physics_frame
		if routine.timer <= 0:
			break
	check(town.home.product_stock(shop.register_id,Facilities.ORANGES) == 4 and routine.picked_orange_pile == null,
		"grocery drop-off stocks the display and clears the pile from the head")
	await physics_frame
	check(town.selected.accessory_mesh.visible,"the wardrobe orange returns after the last delivery")
	approach(shop.slots["Trolley return"].at)
	press_e()
	check(routine.has_trolley(),"the shop trolley can be borrowed before picking a product")
	var trolley := routine.trolley
	approach(shop.slots["Grocery shelf"].at)
	press_e()
	check(town.hud.grocery_panel.visible and town.residents[town.grocery_buyer] == town.selected,"E at the shelf opens the selected resident’s shopping panel")
	town._grocery_action("Apples")
	town._close_furniture()
	for frame in 1000:
		await physics_frame
		if routine.shopping_step == 1:
			check(routine.trolley == trolley,"the shopping trip reuses the borrowed trolley")
			break
	for frame in 1000:
		await physics_frame
		if routine.checkout_plot < 0:
			break
	check(not routine.has_trolley() and town.home.product_stock(shop.register_id,"Apples") == 5,"checkout charges once and returns the trolley")
