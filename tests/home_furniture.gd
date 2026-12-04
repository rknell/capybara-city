extends SceneTree

const Town = preload("res://scripts/town.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Town.Facilities
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(result: bool, description: String) -> void:
	if not result:
		failures += 1
		printerr("FAIL ",description)

func run() -> void:
	var town := Town.new()
	town.editor.multi_story_building_enabled = true
	var prefix := "user://home-furniture-%d" % OS.get_process_id()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	await physics_frame
	var editor := town.editor
	var home := town.home
	home.next_decision = INF
	var host := town.residents[0]
	var guest := town.residents[1]
	var first = home.routines[host]
	var second = home.routines[guest]
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-6,8)))
	editor.extend_road(editor.center(Vector2i(18,8)))
	editor.commit()
	var couch := Vector4i(0,2,1,1)
	var screen := Vector4i(0,2,4,1)
	var kitchen_cells := {}
	var layout: Dictionary = editor.pieces.duplicate()
	for x in range(1,7):
		for z in range(1,5):
			layout[Vector4i(0,x,z,0)] = ["Oak floor",0]
		layout[Vector4i(0,x,1,3)] = ["Wall",0]
		layout[Vector4i(0,x,5,3)] = ["Door" if x == 4 else "Wall",0]
	for z in range(1,5):
		for x in [1,7]:
			layout[Vector4i(0,x,z,2)] = ["Wall",0]
	layout[Vector4i(0,4,5,0)] = ["Path",0]
	layout[couch] = ["Velvet couch",0]
	layout[screen] = [Facilities.TV,2]
	layout[Vector4i(0,1,1,1)] = ["Bed",0,editor.new_piece_id()]
	layout[Vector4i(0,6,1,1)] = ["Country fridge",0,editor.new_piece_id()]
	layout[Vector4i(0,1,4,1)] = ["Stone soaking tub",0]
	for index in Facilities.KITCHEN_APPLIANCES.size():
		var key := Vector4i(0,8+index*2,2,1)
		var appliance: String = Facilities.KITCHEN_APPLIANCES[index]
		kitchen_cells[appliance] = key+editor.COUNTERTOP_OFFSET
		layout[key] = [Facilities.COUNTERS[index],0]
	var first_bench := Vector4i(0,8,2,1)
	var corner := Vector4i(0,8,1,1)
	layout[corner] = [Facilities.COUNTERS[2],1]
	layout[Vector4i(0,9,2,1)] = [Facilities.COUNTERS[4],0]
	editor.apply(layout)
	check(editor.rendered_piece(first_bench)[2] == [true,true,false,false],"mixed bench styles join into a corner worktop")
	var divider := Vector4i(0,8,2,3)
	layout[divider] = ["Wall",0]
	editor.apply(layout)
	check(editor.rendered_piece(first_bench)[2] == [false,true,false,false],"a wall separates neighboring worktops")
	editor.undo()
	editor.tool = "Air fryer"
	editor.aim(editor.center(Vector2i(8,4)))
	check(editor.target == editor.NONE and editor.status.contains("kitchen bench"),"an appliance needs a kitchen bench")
	town.set_view(Town.View.TOWN)
	town.town_focus = editor.center(Vector2i(first_bench.y,first_bench.z))
	town._update_camera()
	var worktop: Vector3 = editor.nodes[first_bench].position+Vector3.UP*editor.HomeArt.COUNTER_HEIGHT
	for appliance: String in kitchen_cells:
		var key: Vector4i = kitchen_cells[appliance]
		editor.tool = appliance
		editor.turns = 0
		if key == first_bench+editor.COUNTERTOP_OFFSET:
			town._aim_build(town.camera.unproject_position(worktop))
		else:
			editor.aim(editor.center(Vector2i(key.y,key.z)))
		editor.commit()
		check(editor.pieces.get(key,[""])[0] == appliance,"the appliance attaches to the bench · "+appliance)
	town.set_view(Town.View.PLAY)
	var mixer := first_bench+editor.COUNTERTOP_OFFSET
	editor.tool = "Toaster"
	editor.aim(editor.center(Vector2i(first_bench.y,first_bench.z)))
	check(editor.target == editor.NONE and editor.status.contains("already has"),"one appliance fits on each worktop")
	editor.grab(mixer)
	editor.aim(editor.center(Vector2i(corner.y,corner.z)))
	editor.commit()
	check(editor.pieces.get(corner+editor.COUNTERTOP_OFFSET,[]) == ["Stand mixer",1] and not editor.pieces.has(mixer),
		"an appliance can move to another bench and face its front")
	editor.undo()
	var moved_bench := Vector4i(0,8,4,1)
	editor.grab(first_bench)
	editor.rotate_in_place()
	check(editor.pieces[mixer][1] == 1,"rotating a worktop rotates the attached appliance")
	editor.update_story_visibility()
	check(editor.nodes[first_bench].visible and editor.nodes[mixer].visible,
		"the worktop and appliance stay visible after rotating in place")
	editor.aim(editor.center(Vector2i(corner.y,corner.z)))
	check(editor.target == Editor.NONE and editor.nodes[first_bench].visible and editor.nodes[mixer].visible,
		"a blocked destination leaves the worktop and appliance visible")
	editor.aim(editor.center(Vector2i(moved_bench.y,moved_bench.z)))
	check(not editor.nodes[first_bench].visible and not editor.nodes[mixer].visible,
		"a valid move preview replaces both the worktop and appliance")
	editor.commit()
	check(editor.pieces.get(moved_bench+editor.COUNTERTOP_OFFSET,[]) == ["Stand mixer",1] and not editor.pieces.has(mixer),
		"moving a kitchen bench carries its appliance")
	editor.demolish(moved_bench)
	check(not editor.pieces.has(moved_bench+editor.COUNTERTOP_OFFSET),"deleting a kitchen bench removes its appliance")
	editor.undo()
	editor.undo()
	editor.undo()
	check(editor.pieces.get(mixer,[]) == ["Stand mixer",0] and editor.rendered_piece(first_bench)[2] == [true,true,false,false],
		"undo restores the appliance and the connected worktop")
	var second_screen := Vector4i(0,3,4,1)
	var second_tile := Vector2i(3,4)
	var divided := editor.pieces.duplicate()
	divided[Vector4i(0,3,4,2)] = ["Wall",0]
	editor.apply(divided)
	editor.tool = Facilities.TVS[2]
	editor.turns = 2
	editor.aim(editor.center(second_tile))
	editor.commit()
	check(editor.pieces.has(screen) and editor.pieces.has(second_screen),"a wall keeps two TVs separate")
	editor.undo()
	editor.undo()
	editor.tool = Facilities.TVS[2]
	editor.turns = 1
	editor.aim(editor.center(second_tile))
	editor.commit()
	check(editor.pieces.has(screen) and editor.pieces.has(second_screen),"TVs facing different ways stay separate")
	editor.grab(second_screen)
	editor.rotate_in_place()
	check(not editor.pieces.has(screen) and Editor.wide_tv(editor.pieces[second_screen]),"turning a TV to match its neighbor merges the pair")
	editor.undo()
	check(editor.pieces[screen] == [Facilities.TV,2] and editor.pieces[second_screen] == [Facilities.TVS[2],1],
		"undo restores both TVs and their original styles and directions")
	editor.undo()
	editor.tool = Facilities.TVS[2]
	editor.turns = 2
	editor.aim(editor.center(second_tile))
	editor.commit()
	check(not editor.pieces.has(screen) and Editor.wide_tv(editor.pieces[second_screen])
		and editor.occupied_cells[Vector2i(2,4)] == second_screen,"placing side-by-side TVs creates one piece across both tiles")
	var moved_screen := Vector4i(0,4,3,1)
	editor.grab(second_screen)
	editor.aim(editor.center(Vector2i(4,3)))
	editor.commit()
	editor.grab(moved_screen)
	editor.rotate_in_place()
	check(not editor.pieces.has(second_screen) and editor.pieces[moved_screen][1] == 3
		and editor.occupied_cells[Vector2i(4,4)] == moved_screen,"the larger TV moves and rotates as one piece")
	editor.undo()
	editor.undo()
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces == editor.pieces and reloaded.nodes[second_screen].get_meta("movie_width",1.0) > 1.0,
		"worktop appliances, bench layouts and the larger TV reload")
	reloaded.free()
	check(home.graph.rooms[0].problem.is_empty(),"the new fridge and tub satisfy home requirements")
	check(home.assign_bed(host,home.graph.rooms[0].beds.keys()[0]),"assign the movie and meal host a bed")
	var bed_key := Vector4i(0,1,1,1)
	var bed_id: String = first.bed_id
	for style: String in Facilities.BED_VARIANTS + [Facilities.BLUE_IRON_BED]:
		editor.replace_style(bed_key,style)
		check(editor.pieces[bed_key] == [style,0,bed_id] and home.bed_owner(bed_id) == host
			and home.can_assign_bed(bed_id) and editor.occupied_cells[Vector2i(1,2)] == bed_key,
			"restyling preserves the bed reservation, footprint and access · "+style)
	var bedding_model: Node3D = editor.nodes[bed_key]
	check(town.hud.bedding_choices.size() == 12 and editor.set_bedding(bed_key,"Ivory")
		and editor.nodes[bed_key] == bedding_model and not editor.set_bedding(bed_key,"Unknown sheet"),
		"the picker offers eleven new sets and the frame default, and validates bedding changes")
	editor.replace_style(bed_key,"Bed")
	check(editor.pieces[bed_key] == ["Bed",0,bed_id,"Ivory"],"bedding follows a frame style change")
	editor.undo()
	check(editor.set_bedding(bed_key,""),"frame default clears the saved bedding")
	editor.undo()
	var bedroom_reload := Editor.new()
	bedroom_reload.path = editor.path
	root.add_child(bedroom_reload)
	check(bedroom_reload.pieces.get(bed_key,[]) == [Facilities.BLUE_IRON_BED,0,bed_id,"Ivory"],
		"undo and reload restore the retired Blue iron bed, its sheets, and its original bed ID")
	bedroom_reload.free()
	first.cancel("Eat")
	first.cancel("Sleep")
	host.position = editor.center(Vector2i(2,2))
	host.visual.rotation.y = PI
	guest.position = editor.center(Vector2i(4,5))
	check(town.interaction_label() == "Sit on couch","a couch has a regular sitting action")
	home.change_friendship(host,guest,home.MAX_HEARTS)
	check(town.interaction_label() == "Invite a friend for movie night","a couch facing the TV offers an invitation")
	town.interact()
	for frame in 420:
		if host.sitting and guest.sitting:
			break
		await physics_frame
	check(host.sitting and guest.sitting and host.position.distance_to(guest.position) > .65,
		"the invited friend walks over and occupies the other cushion")
	check(first.message == "Watching a movie with "+guest.resident_name and is_instance_valid(first.food) and is_instance_valid(second.food),
		"both viewers watch the film and get popcorn")
	var boat: Node3D = editor.nodes[second_screen].get_node("MovieBoat")
	var movie_start := -.26 * float(editor.nodes[second_screen].get_meta("movie_width"))
	var kernels_at_mouth := {}
	for frame in 210:
		await physics_frame
		for viewer in [first,second]:
			if not is_instance_valid(viewer.food): continue
			var kernel: Node3D = viewer.food.get_node("SharedKernel")
			if kernel.visible and kernel.global_position.distance_to(viewer.mouth_position()) < .04:
				kernels_at_mouth[viewer.resident] = true
		if kernels_at_mouth.size() == 2: break
	check(kernels_at_mouth.size() == 2,"both friends take a visible kernel to the mouth")
	check(boat.position.x > movie_start,"the larger television animates during the movie")
	town.interact()
	check(not host.sitting and not guest.sitting and not editor.nodes[second_screen].get_meta("screening",false)
		and is_equal_approx(boat.position.x,movie_start),
		"leaving movie night stops playback and frees both cushions")
	second.next_outing.clear()
	host.visual.rotation.y = PI
	town.interact()
	for frame in 120:
		if host.sitting and guest.sitting:
			break
		await physics_frame
	check(host.sitting and guest.sitting,"the couch supports a second screening")
	var single_screen := editor.pieces.duplicate()
	single_screen[second_screen] = [Facilities.TV,2]
	editor.apply(single_screen)
	editor.undo()
	check(host.sitting and guest.sitting and editor.nodes[second_screen].get_meta("screening",false),
		"the movie keeps playing when an edit changes the screen size in place")
	editor.demolish(second_screen)
	check(not host.sitting and not guest.sitting and first.outing_partner == null and second.outing_partner == null,
		"removing the television releases both viewers")
	for style in Facilities.TVS.slice(1):
		var furnished := editor.pieces.duplicate()
		furnished[screen] = [style,2]
		editor.apply(furnished)
		check(home.graph.movie_seats.size() == 2 and editor.nodes[screen].has_node("MovieBoat") and editor.nodes[screen].has_node("MovieSail"),
			"movie night recognizes "+style)
	editor.demolish(screen)

	town.set_view(Town.View.TOWN)
	var room = home.graph.rooms[0]
	var meal_id := home.home_meal_id(host)
	var fridge: String = room.fridges.keys()[0]
	var blocked := editor.pieces.duplicate()
	blocked[Vector4i(0,3,2,1)] = [Facilities.FERN,0]
	editor.apply(blocked)
	check(not home.start_friendly_visit(first,meal_id),"one reachable cushion cannot seat two friends")
	editor.undo()
	home.set_food(fridge,1)
	check(not home.start_friendly_visit(first,meal_id),"the host needs two portions")
	home.set_food(fridge,4)
	town.hud.home_buttons["Invite a friend to eat"].pressed.emit()
	check(first.visit_id == meal_id and second.visit_id == meal_id,"the resident card invites a friend to the host’s home")
	for frame in 420:
		if host.sitting and guest.sitting:
			break
		await physics_frame
	check(host.sitting and guest.sitting and host.position.distance_to(guest.position) > .65,
		"both friends eat on separate cushions without a TV")
	var couch_bites := {}
	for frame in 360:
		for diner in [first,second]:
			if not is_instance_valid(diner.food): continue
			var bite := diner.food.get_node_or_null("Serving") as Node3D
			if bite != null and bite.visible and bite.global_position.distance_to(diner.mouth_position()) < .035 and not couch_bites.has(diner):
				couch_bites[diner] = frame
		if first.visit_id.is_empty():
			break
		await physics_frame
	check(couch_bites.size() == 2 and absi(couch_bites[first]-couch_bites[second]) > 5,"the two couch diners lift their portions on different beats")
	check(first.visit_id.is_empty() and second.visit_id.is_empty() and first.needs.Hunger > 95 and second.needs.Hunger > 95
		and first.needs.Friendship > 95 and second.needs.Friendship > 95 and home.food_stock(fridge) == 2,
		"both friends finish together and use exactly two portions")

	var chairs := editor.pieces.duplicate()
	chairs.erase(couch)
	chairs[couch] = ["Spindle chair",0]
	editor.apply(chairs)
	first.next_outing.clear()
	second.next_outing.clear()
	check(not home.start_friendly_visit(first,meal_id),"different approaches to a single chair still count as one seat")
	var second_chair := Vector4i(0,4,1,1)
	var meal_table := Vector4i(0,3,1,1)
	chairs[second_chair] = ["Chair",0]
	chairs[meal_table] = ["Round oak table",0]
	editor.apply(chairs)
	first.needs.Hunger = 20.0
	first.choose_activity()
	check(first.visit_id == meal_id and second.visit_id == meal_id and first.slot.key != second.slot.key,
		"a hungry host can invite a friend when they have two chairs")
	for frame in 420:
		if host.sitting and guest.sitting:
			break
		await physics_frame
	check(host.sitting and guest.sitting and host.position.distance_to(guest.position) > .65,
		"the friends sit in separate chairs")
	var tabletop: Node3D = editor.nodes[meal_table]
	for frame in 45:
		await physics_frame
	check(is_instance_valid(first.home_plate) and is_instance_valid(second.home_plate)
		and first.home_plate.get_parent() == tabletop and second.home_plate.get_parent() == tabletop
		and first.home_plate.position.distance_to(second.home_plate.position) > .24
		and is_equal_approx(first.home_plate.position.y,Editor.surface_height("Round oak table")),
		"both friends set their own plates on the tabletop")
	var diners_who_ate := {}
	var both_finished := false
	for frame in 360:
		for diner in [first,second]:
			if is_instance_valid(diner.food) and diner.food.visible and diner.food.global_position.distance_to(diner.mouth_position()) < .035:
				diners_who_ate[diner] = true
		if is_instance_valid(first.home_plate) and is_instance_valid(second.home_plate) and not first.food.visible and not second.food.visible:
			both_finished = true
			break
		await physics_frame
	check(diners_who_ate.size() == 2 and both_finished,"both invited diners take a bite and leave empty plates")
	editor.demolish(second_chair)
	check(first.visit_id.is_empty() and second.visit_id.is_empty() and not host.sitting and not guest.sitting
		and first.home_plate == null and second.home_plate == null and home.food_stock(fridge) == 2,
		"removing an occupied chair clears both plates before spending food")

	home.leisure.add(host,"produce",1)
	first.request("Eat")
	var bite_lifted := false
	var solo_empty_plate := false
	for frame in 420:
		await physics_frame
		if is_instance_valid(first.home_plate) and first.home_plate.get_parent() == tabletop:
			if first.food.visible and first.food.global_position.distance_to(first.mouth_position()) < .035:
				bite_lifted = true
			if not first.food.visible: solo_empty_plate = true
		if first.queue.is_empty():
			break
	check(bite_lifted and solo_empty_plate and first.home_plate == null and home.leisure.count(host,"produce") == 0,
		"a solo resident lifts food from their plate and clears it after eating")
	editor.demolish(meal_table)
	town.set_view(Town.View.PLAY)

	for appliance: String in Facilities.KITCHEN_APPLIANCES:
		var key: Vector4i = kitchen_cells[appliance]
		host.position = editor.center(Vector2i(key.y,key.z+1))
		first.needs.Hunger = 51
		var moving: Node3D = editor.nodes[key].get_node("MovingPart")
		var rest := moving.position
		check(town.interaction_label() == Facilities.KITCHEN_USE[appliance],"the appliance offers its own action · "+appliance)
		town.interact()
		check(first.kitchen != null and first.snapshot().queue.is_empty(),"the appliance starts as a temporary activity · "+appliance)
		var moved := false
		var toast_popped := false
		var tasted := false
		var hand_met_appliance := false
		var dish_in_paw := false
		for frame in 430:
			await physics_frame
			moved = moved or moving.position.distance_to(rest) > .025 or moving.rotation.length() > .10
			toast_popped = toast_popped or first.message == "Toast popped up!"
			if first.kitchen != null:
				var left := host.arms[0].to_global(Vector3(-.105,-.39,.065))
				hand_met_appliance = hand_met_appliance or left.distance_to(first.kitchen.handhold()) < .045
				var right := host.arms[1].to_global(Vector3(.105,-.39,.065))
				if is_instance_valid(first.food) and first.food.visible:
					dish_in_paw = dish_in_paw or right.distance_to(first.food.global_position) < .045
					tasted = tasted or (first.message.begins_with("Tasting ") and first.food.global_position.distance_to(first.mouth_position()) < .035)
		check(hand_met_appliance and dish_in_paw,"the paws touch the appliance and the dish · "+appliance)
		check(moved and (appliance != "Toaster" or toast_popped),"the appliance animates its moving part · "+appliance)
		check(tasted and first.kitchen == null and moving.position == rest and moving.rotation.is_zero_approx()
			and first.needs.Hunger > 69 and first.needs.Hunger < 75,
			"the resident takes a bite and gains the same partial fullness · "+appliance)
		town.interact()
		var fullness: float = first.needs.Hunger
		editor.demolish(key)
		check(first.kitchen == null and first.queue.is_empty() and first.needs.Hunger == fullness,
			"removing the appliance cancels its animation and reward · "+appliance)
		check(editor.pieces.has(key-editor.COUNTERTOP_OFFSET),"removing an appliance leaves the bench · "+appliance)

	var bench := Vector4i(0,6,3,1)
	var toaster := bench + editor.COUNTERTOP_OFFSET
	var kitchen_layout: Dictionary = editor.pieces.duplicate()
	kitchen_layout[bench] = [Facilities.COUNTERS[0],3]
	kitchen_layout[toaster] = ["Toaster",3]
	editor.apply(kitchen_layout)
	var fridge_slot := home.fridge_slot(fridge)
	host.position = editor.center(fridge_slot.at)
	first.needs.Hunger = 10.0
	check(town.interaction_label() == "Eat from fridge","a fridge starts the cook-and-eat routine in Play as")
	town.interact()
	for frame in 300:
		if first.kitchen != null:
			break
		await physics_frame
	check(first.kitchen != null and first.kitchen.kind == "Toaster" and first.cook_slot.at == Vector2i(5,3)
		and home.food_stock(fridge) == 2,"the resident walks to the rotated toaster before eating")
	editor.demolish(toaster)
	check(first.kitchen == null and first.queue.is_empty() and first.needs.Hunger <= 10.0
		and home.food_stock(fridge) == 2,"interrupted meal prep releases both fixtures without spending a portion")
	editor.undo()
	kitchen_layout[meal_table] = ["Round oak table",0]
	editor.apply(kitchen_layout)
	host.position = editor.center(fridge_slot.at)
	first.needs.Hunger = 10.0
	town.set_view(Town.View.TOWN)
	first.choose_activity()
	var cooked := false
	var ate := false
	for frame in 900:
		await physics_frame
		cooked = cooked or first.kitchen != null
		ate = ate or (first.message == "Eating toast" and first.needs.Hunger > 45 and first.needs.Hunger < 56
			and is_instance_valid(first.home_plate) and first.home_plate.get_parent() == editor.nodes[meal_table])
		if first.queue.is_empty():
			break
	check(cooked and ate and first.needs.Hunger >= 99.0 and home.food_stock(fridge) == 1,
		"a hungry resident cooks toast, eats it from a plate and finishes one portion at full hunger")
	kitchen_layout.erase(meal_table)
	var oven_bench := Vector4i(0,1,3,1)
	kitchen_layout[oven_bench] = [Facilities.COUNTERS[1],1]
	kitchen_layout[oven_bench+editor.COUNTERTOP_OFFSET] = ["Home oven",1]
	editor.apply(kitchen_layout)
	host.position = editor.center(fridge_slot.at)
	first.request("Eat")
	for frame in 300:
		if first.kitchen != null:
			break
		await physics_frame
	check(first.kitchen != null and first.kitchen.kind == "Home oven","successive meals rotate through available appliances")
	first.cancel("Eat")
	var legacy := ConfigFile.new()
	var old_sink := first_bench+Vector4i(0,1,0,0)
	var old_farmhouse := old_sink+Vector4i(0,1,0,0)
	legacy.set_value("world","pieces",{
		first_bench:["Air fryer",3],old_sink:["Stone kitchen sink",2],old_farmhouse:[Facilities.FARMHOUSE_SINK,1],
	})
	legacy.save(prefix+".legacy")
	var migrated := Editor.new()
	migrated.path = prefix+".legacy"
	root.add_child(migrated)
	check(migrated.pieces.get(first_bench,[]) == [Facilities.COUNTERS[0],3] and migrated.pieces.get(mixer,[]) == ["Air fryer",3],
		"an older floor appliance gets a matching support without losing its position or rotation")
	check(migrated.pieces.get(old_sink,[]) == [Facilities.COUNTERS[0],2]
		and migrated.pieces.get(old_sink+Editor.COUNTERTOP_OFFSET,[]) == ["Stone kitchen sink",2]
		and migrated.pieces.get(old_farmhouse,[]) == [Facilities.FARMHOUSE_SINK,1],
		"older countertop sinks get a counter beneath them and farmhouse sinks stay freestanding")
	migrated.free()
	check_sink_placement(town)
	check_fern_placement(town)
	await check_build_catalog(town)
	check_tables_and_chairs(town)
	check_home_decor_placement(town.editor)
	await check_spa_capacity(town)
	for ext in [".plots",".home",".wardrobe",".legacy"]:
		DirAccess.remove_absolute(prefix+ext)
	print("Home furniture failures: ",failures)
	quit(int(failures > 0))

func check_spa_capacity(town: Town) -> void:
	var editor := town.editor
	var home := town.home
	town._build_action("Done")
	var layout := {}
	for x in range(1,9):
		for z in range(1,7):
			layout[Vector4i(0,x,z,0)] = ["Oak floor",0]
		layout[Vector4i(0,x,1,3)] = ["Wall",0]
		layout[Vector4i(0,x,7,3)] = ["Door" if x == 4 else "Wall",0]
	for z in range(1,7):
		for x in [1,9]:
			layout[Vector4i(0,x,z,2)] = ["Wall",0]
	for z in range(7,10):
		layout[Vector4i(0,4,z,0)] = ["Path",0]
	layout[Vector4i(0,4,10,0)] = ["Road",1]
	layout[Vector4i(0,8,6,1)] = ["Fridge",0,editor.new_piece_id()]
	var beds: Array[String] = []
	for x in [1,2,5,6,8]:
		beds.append(editor.new_piece_id())
		layout[Vector4i(0,x,1,1)] = ["Bed",0,beds.back()]
	editor.apply(layout,false,{})
	var spa := Vector4i(0,4,3,1)
	editor.tool = Facilities.SPA_TUB
	editor.turns = 0
	editor.aim(editor.center(Vector2i(4,3)))
	editor.commit()
	var approaches: Array = home.graph.rooms[0].service_slots.get(Facilities.BATHTUB,[])
	check(editor.cells(spa,editor.pieces.get(spa,["",0])).size() == 4 and approaches.size() >= 4,
		"the spa occupies two by two tiles and has reachable approaches")
	if approaches.size() < 4:
		return
	while town.residents.size() < 5:
		var index := town.residents.size()
		var extra := town._spawn_resident("spa-test-%d" % index,"Spa guest","b98563",Vector2i.ZERO,false,Vector3.ZERO)
		home.register_resident(extra)
	var steam := []
	var positions := {}
	for index in 5:
		var guest := town.residents[index]
		var routine = home.routines[guest]
		routine.bed_id = beds[index]
		var approach: Dictionary = approaches[index%4]
		guest.position = editor.center(approach.at)
		routine.use_nearby("Wash",approach)
		if index < 4:
			check(routine.bath_seat == index and is_instance_valid(routine.bath_steam),"the spa assigns an individual seat and steam")
			steam.append(routine.bath_steam)
		else:
			check(routine.bath_seat < 0,"the spa rejects a fifth capybara")
	for frame in 58: await physics_frame
	var spa_center: Vector3 = editor.nodes[spa].global_position
	for i in 4:
		var guest := town.residents[i]
		var toward := spa_center-guest.visual.global_position
		toward.y = 0
		check(guest.visual.global_basis.z.normalized().dot(toward.normalized()) > .96,"spa guests face into the tub")
		for occupied: Vector3 in positions:
			check(guest.visual.global_position.distance_to(occupied) > .74,"neighboring spa seats have room between them")
		positions[guest.visual.global_position] = true
	check(positions.size() == 4,"four capybaras have distinct soaking positions")
	home.routines[town.residents[0]].cancel("Wash")
	if steam.all(is_instance_valid):
		check(not steam[0].emitting and steam[1].emitting,"leaving turns off steam for only that seat")
	var last = home.routines[town.residents[4]]
	last.use_nearby("Wash",approaches[0])
	check(last.bath_seat == 0,"the next capybara can take the vacated seat")
	editor.demolish(spa)
	check(town.residents.all(func(guest): return home.routines[guest].bath_seat < 0),
		"removing an occupied spa releases every capybara")

func check_build_catalog(town: Town) -> void:
	var house := town.editor.structure_template(Vector2i(-25,-18),Facilities.HOME)
	var grocery := town.editor.structure_template(Vector2i(-15,-18),Facilities.GROCERY)
	var cafe := town.editor.structure_template(Vector2i(-5,-18),Facilities.CAFE)
	var cinema := town.editor.structure_template(Vector2i(8,-18),Facilities.CINEMA)
	var farm := town.editor.structure_template(Vector2i(-23,12),Facilities.FARM)
	town._build_action("Build")
	var hud := town.hud
	var outdoor_filters := {
		"Trees": Editor.Landscape.TREES,
		"Garden beds": Editor.Landscape.BEDS,
		"Fountains": Editor.Landscape.FOUNTAINS,
		"Accessories": ["Clipped hedge","Birdhouse","Capybara statue",Facilities.FERN] + Facilities.BENCHES,
		"Lighting": ["Garden lantern"] + Facilities.LIGHTS,
	}
	for label: String in ["Appliances","Furniture"]:
		check(not hud.category_buttons[label].is_visible_in_tree() and town.build_options(label).is_empty(),
			label+" is absent in Outdoor space")
	for label: String in outdoor_filters:
		check(hud.palette_filter_buttons[label].is_visible_in_tree(),label+" is shown under Outdoors")
		hud.palette_filter_buttons[label].pressed.emit()
		check(hud.palette_options == outdoor_filters[label],label+" shows its own items")
	hud.palette_filter_buttons["All"].pressed.emit()
	check(hud.palette_options == town.build_options("Outdoors"),"All restores the full Outdoors list")
	town._build_action("Street")
	hud.palette_filter_buttons["Roads"].pressed.emit()
	town._build_action("Crosswalk")
	check(hud.palette_options == ["Road","Crosswalk"] and town.editor.tool == "Crosswalk",
		"Crosswalk can be selected in the Street roads filter")
	for type: String in Facilities.TYPES.keys() + [Editor.BLANK_ROOM]:
		town.use_structure(type)
		var floor_styles := town.build_options("Floor").filter(func(item): return item in Facilities.RUG_STYLES)
		var expected: Array = [] if type in Facilities.OUTDOOR_VENUES else Facilities.RUG_STYLES
		check(floor_styles == expected,"the Floor catalog offers rugs and runners for indoor buildings · "+type)
	town.use_structure(Facilities.HOME,house)
	town._build_action("Floor")
	for label: String in ["Paths","Flooring"]:
		check(hud.palette_filter_buttons[label].is_visible_in_tree(),label+" is shown under Floor")
		hud.palette_filter_buttons[label].pressed.emit()
		check(hud.palette_options == Editor.BUILD_GROUPS["Floor"][label].filter(func(item): return item in town.build_options("Floor")),
			label+" shows its own items")
	check(not hud.palette_filter_buttons["Lifts"].visible and not Editor.LIFT in town.build_options("Floor"),
		"the Floor palette has no lift tools")
	town._build_action("Next story")
	var upstairs := {}
	for tile: Vector2i in town.editor.building_shape(house,0):
		upstairs[tile+Editor.STORY_OFFSET] = true
	town.editor.commit_building_shape(Facilities.HOME,house,upstairs,1)
	town.use_structure(Facilities.HOME,house)
	town.set_build_story(1)
	town._build_action("Floor")
	check(not hud.palette_filter_buttons["Paths"].visible and "Path" not in hud.palette_options,
		"the upper-story Floor palette hides paths")
	town._build_action("Appliances")
	check(hud.palette_filter_buttons["Lifts"].is_visible_in_tree(),"Appliances offers the Lifts filter upstairs")
	hud.palette_filter_buttons["Lifts"].pressed.emit()
	check(hud.palette_options == Editor.LIFTS and town.editor.tool.is_empty(),"Lifts shows both lift types without activating one")
	town._build_action("Previous story")
	await process_frame
	var build_bounds := hud.build_panel.get_global_rect()
	town._build_action("Walls")
	var wall_order := ["Door","Window"] + Editor.WALL_FINISHES + Editor.WINDOWS.slice(1)
	check(hud.palette_options.slice(0,wall_order.size()) == wall_order,
		"Walls opens with the three basic pieces before wall finishes and window styles")
	await process_frame
	check(hud.build_panel.get_global_rect() == build_bounds and hud.palette_scroll.is_ancestor_of(hud.palette_filter_buttons["Paint"]),
		"Walls puts its filters inside the item list and leaves the panel size alone")
	hud.palette_scroll.scroll_vertical = int(hud.palette_scroll.get_v_scroll_bar().max_value)
	await process_frame
	check(hud.palette_scroll.scroll_vertical > 0 and not hud.palette_scroll.get_global_rect().has_point(
		hud.palette_filter_buttons["Paint"].get_global_rect().get_center()),"Wall filters scroll away with the item list")
	hud.category_buttons["Walls"].pressed.emit()
	check(hud.palette_scroll.scroll_vertical == 0 and hud.choices["Door"].is_visible_in_tree() and hud.choices["Window"].is_visible_in_tree()
		and hud.choices["Wall"].is_visible_in_tree(),"clicking Walls again returns to the basic pieces")
	var wall_filters := {
		"Doors":Editor.Cottage.DOORS + Editor.PASSAGEWAYS, "Windows":Editor.WINDOWS, "Wall finishes":Editor.WALL_FINISHES,
		"Exterior lights":Editor.Cottage.LIGHTS,
		"Paint":Editor.PAINTED_WALLS, "Wallpaper":Editor.PATTERNS, "Tile":Editor.TILED_WALLS,
		"Wood":Editor.WOOD_WALLS, "Brick & Stone":Editor.MASONRY_WALLS,
		"Plaster & Siding":Editor.SIDING_WALLS, "Half Walls & Features":Editor.FEATURE_WALLS
	}
	for label: String in wall_filters:
		check(hud.palette_filter_buttons[label].is_visible_in_tree(),label+" is shown under Walls")
		hud.palette_filter_buttons[label].pressed.emit()
		check(hud.palette_options == wall_filters[label] and town.editor.tool.is_empty(),
			label+" shows its own items for selection")
	hud.palette_filter_buttons["All"].pressed.emit()
	check(hud.palette_options == town.build_options("Walls"),"All restores the full Walls list")
	town._build_action("Furniture")
	var furniture := town.build_options("Furniture")
	var appliances := town.build_options("Appliances")
	check((Facilities.TVS + town.editor.LIGHTING).all(
		func(item): return item in appliances and item not in furniture),
		"home TVs and lights are only in Appliances")
	check(Facilities.RUGS.all(func(item): return item in town.build_options("Floor") and item not in furniture)
		and Facilities.SINKS.all(func(item): return item in appliances),"the home catalog groups rugs under Floor and sinks under Appliances")
	check(Facilities.COUNTERS.all(func(item): return item in furniture and item not in appliances),
		"all kitchen counter styles are exclusive to Furniture")
	check(hud.choices["Bed"].is_visible_in_tree() and hud.choices[Facilities.BATHTUBS[0]].is_visible_in_tree(),
		"Furniture offers the bed and bathtub styles")
	hud.palette_filter_buttons["Beds & wardrobes"].pressed.emit()
	check(hud.palette_options == ["Bed"] + Facilities.BED_VARIANTS + Facilities.WARDROBES
		and Facilities.BLUE_IRON_BED not in furniture,
		"Beds & wardrobes offers every current bed style and hides the retired Blue iron bed")
	check(Facilities.BED_VARIANTS.all(func(item): return hud.choices[item].is_visible_in_tree()),
		"Beds & wardrobes shows every current bed style in the scrolling list")
	await process_frame
	var baths: Button = hud.palette_filter_buttons["Baths"]
	for pressed: bool in [true,false]:
		var touch := InputEventScreenTouch.new()
		touch.position = baths.get_global_rect().get_center()
		touch.pressed = pressed
		root.push_input(touch,true)
	var bath_furniture := Facilities.BATHTUBS + Facilities.VANITIES + [Facilities.LAUNDRY_BASKET]
	check(hud.palette_options == bath_furniture and town.editor.tool.is_empty() and hud.choices[Facilities.SPA_TUB].is_visible_in_tree(),
		"tapping Baths shows tubs, vanities and the laundry basket")
	town._build_action(Facilities.BATHTUBS[-1])
	check(hud.palette_options == bath_furniture and town.editor.tool == Facilities.BATHTUBS[-1],
		"choosing a tub keeps the Baths filter active")
	hud.palette_filter_buttons["All"].pressed.emit()
	check(hud.palette_options == furniture and town.editor.tool == Facilities.BATHTUBS[-1],
		"All restores the full Furniture list and keeps the selected tub")
	hud.palette_filter_buttons["Seating & tables"].pressed.emit()
	check(town.editor.tool.is_empty() and (Facilities.TABLE_VARIANTS + Facilities.CHAIR_VARIANTS).all(func(item): return item in hud.palette_options),
		"Seating & tables clears the tub and shows every table and chair")
	hud.palette_filter_buttons["Kitchen counters"].pressed.emit()
	check(hud.palette_options == Facilities.COUNTERS, "Kitchen counters shows every counter style")
	hud.palette_filter_buttons["Decor"].pressed.emit()
	check(Facilities.HOME_DECOR.size() == 7 and hud.palette_options == Editor.DECOR,
		"Decor shows the existing pieces and all seven home additions")
	for item: String in Facilities.HOME_DECOR:
		var button: Button = hud.choices[item]
		hud.reveal_catalog_tool(item)
		check(button.is_visible_in_tree() and button.icon != null,"Decor shows a preview for "+item)
	hud.reveal_catalog_tool(Facilities.VENUS)
	hud.choices[Facilities.VENUS].pressed.emit()
	check(town.editor.tool == Facilities.VENUS,"the Capybara Venus de Milo can be selected from Decor")
	town._build_action("Appliances")
	hud.palette_filter_buttons["TVs"].pressed.emit()
	check(hud.palette_options == Facilities.TVS and town.editor.tool.is_empty(),
		"the TVs filter shows the available televisions")
	await process_frame
	var lighting: Button = hud.palette_filter_buttons["Lighting"]
	check(hud.palette_scroll.is_ancestor_of(lighting)
		and hud.palette_scroll.get_global_rect().has_point(lighting.get_global_rect().get_center()),
		"Lighting is reachable at the top of the Appliances item list")
	lighting.pressed.emit()
	check(hud.palette_options == town.editor.LIGHTING,"Lighting includes all lamps and light fixtures")
	town.use_structure(Facilities.GROCERY,grocery)
	town._build_action("Appliances")
	check(not hud.palette_filter_buttons["TVs"].visible and hud.palette_filter_buttons["Lighting"].is_visible_in_tree(),
		"the grocery palette offers Lighting and hides the unavailable TVs filter")
	town.use_structure(Facilities.HOME,house)
	hud.category_buttons["Appliances"].pressed.emit()
	check(hud.catalog_area == "All rooms" and hud.palette_options == appliances,
		"All rooms with Appliances shows all available home appliances")
	hud.palette_filter_buttons["Kitchen"].pressed.emit()
	check(hud.palette_options == Facilities.BINS + Editor.KITCHEN and not hud.palette_filter_buttons["Bins"].visible,
		"the Kitchen appliance filter includes all bin styles at home")
	hud.catalog_area_buttons["Kitchen"].pressed.emit()
	check(hud.palette_options == Facilities.BINS + Editor.KITCHEN and not hud.choices[Facilities.TV].visible,
		"Kitchen with Appliances shows kitchen appliances and rubbish bins")
	hud.category_buttons["Furniture"].pressed.emit()
	check(hud.catalog_area == "Kitchen" and Facilities.COUNTERS.all(func(item): return item in hud.palette_options)
		and "Bed" not in hud.palette_options,"changing item type keeps Kitchen selected")
	hud.category_buttons["All items"].pressed.emit()
	check(hud.palette_options.has("Fridge") and hud.palette_options.has(Facilities.COUNTERS[0])
		and not hud.palette_options.has("Bed"),"Kitchen with All items combines matching categories")
	hud.choices["Fridge"].pressed.emit()
	check(town.category == "Appliances" and town.editor.tool == "Fridge" and hud.catalog_all_items,
		"selecting a mixed result uses the real placement category and keeps the browse view")
	hud.catalog_area_buttons["Bathroom"].pressed.emit()
	check(town.editor.tool.is_empty() and Facilities.BATHTUBS.all(func(item): return item in hud.palette_options),
		"switching away from a selected item disarms it")
	hud.category_buttons["Appliances"].pressed.emit()
	check(hud.palette_options.is_empty() and hud.catalog_show_all.is_visible_in_tree(),
		"an empty intersection offers a way back to all rooms")
	hud.catalog_show_all.pressed.emit()
	check(hud.palette_options == appliances and hud.catalog_area == "All rooms","the empty-state shortcut restores appliances")
	hud.catalog_area_buttons["Kitchen"].pressed.emit()
	hud.category_buttons["Required"].pressed.emit()
	check(town.category == "Required" and hud.palette_options.has(town.HUD.REQUIREMENT_PREFIX+"Bed"),
		"the Required shortcut ignores the Kitchen filter")
	hud.category_buttons["All items"].pressed.emit()
	hud.catalog_area_buttons["All rooms"].pressed.emit()
	check(hud.palette_options.size() == hud.palette_item_categories.size()
		and hud.palette_options.has("Bed"),"All items includes the full catalogue with each item shown once")

	hud.catalog_area_buttons["Kitchen"].pressed.emit()
	town._edit_structure(cafe)
	check(hud.catalog_area == "All areas" and hud.category_buttons["Required"].button_pressed
		and hud.palette_scroll.scroll_vertical == 0,
		"opening an incomplete café resets to the top of Required regardless of the last building's filter")
	check(hud.catalog_area_buttons["Venue items"].is_visible_in_tree()
		and hud.catalog_area_buttons["Venue items"].text == "Café items"
		and hud.catalog_area_buttons["Shared items"].is_visible_in_tree(),
		"Required keeps the named café filter and the shared filter in view")
	hud.catalog_area_buttons["Venue items"].pressed.emit()
	check(hud.category_buttons["All items"].button_pressed and hud.catalog_area == "Venue items"
		and Facilities.ESPRESSO_MACHINE in hud.palette_options and "Fridge" not in hud.palette_options,
		"Venue items leaves Required and browses specialised items across categories")
	hud.category_buttons["Required"].pressed.emit()
	hud.catalog_area_buttons["Shared items"].pressed.emit()
	check(hud.category_buttons["All items"].button_pressed and hud.catalog_area == "Shared items"
		and "Fridge" in hud.palette_options and Facilities.ESPRESSO_MACHINE not in hud.palette_options,
		"Shared items leaves Required and browses shared items across categories")
	hud.category_buttons["Required"].pressed.emit()
	hud.catalog_area_buttons["Shared items"].pressed.emit()
	check(hud.category_buttons["All items"].button_pressed,
		"pressing the already selected area also leaves Required")
	hud.category_buttons["Appliances"].pressed.emit()
	hud.catalog_area_buttons["Venue items"].pressed.emit()
	check(Facilities.ESPRESSO_MACHINE in hud.palette_options and "Fridge" not in hud.palette_options,
		"the café separates specialist equipment from shared appliances")
	hud.catalog_area_buttons["Shared items"].pressed.emit()
	check("Fridge" in hud.palette_options and Facilities.ESPRESSO_MACHINE not in hud.palette_options,
		"the shared café filter includes ordinary fridges")
	hud.palette_filter_buttons["Bins"].pressed.emit()
	check(hud.palette_options == Facilities.BINS,"the café offers all bin styles under shared appliances")
	hud.catalog_area_buttons["Service counter"].pressed.emit()
	check("Fridge" in hud.palette_options and Facilities.ESPRESSO_MACHINE in hud.palette_options,
		"the café service area combines shared and specialised items")
	town.use_structure(Facilities.CINEMA,cinema)
	check(hud.catalog_area_buttons["Venue items"].text == "Cinema items",
		"switching venues renames the venue items filter")
	hud.category_buttons["Furniture"].pressed.emit()
	hud.catalog_area_buttons["Screening room"].pressed.emit()
	check("Cinema seat" in hud.palette_options and not hud.catalog_area_buttons["Service counter"].visible,
		"changing venues exposes the cinema areas and discards the café area")
	town.use_structure(Facilities.FARM,farm)
	town._build_action("Facilities")
	hud.catalog_area_buttons["Venue items"].pressed.emit()
	check(Facilities.CROP_BED in hud.palette_options and Facilities.SCARECROW in hud.palette_options
		and "Bench" not in hud.palette_options,"the saved farm separates crop equipment from shared amenities")
	hud.catalog_area_buttons["All areas"].pressed.emit()
	hud.palette_filter_buttons["Park amenities"].pressed.emit()
	check(hud.palette_options == Facilities.BENCHES + [Facilities.DRINKING_FOUNTAIN] + Facilities.BINS,
		"outdoor bins appear alongside benches and drinking fountains")
	hud.palette_filter_buttons["Crops"].pressed.emit()
	check(hud.palette_options == [Facilities.CROP_BED], "the farm keeps a dedicated Crops filter under Facilities")
	town._build_action("Floor")
	check(hud.palette_options == town.build_options("Floor") and "Path" in hud.palette_options and "Mud" in hud.palette_options,
		"farm Ground offers paths and terrain finishes")
	town._build_action("Outdoors")
	check(hud.palette_filter_buttons["Trees"].is_visible_in_tree() and not hud.category_buttons["Street"].visible,
		"farm Outdoors offers landscaping and hides the Street tab")
	hud.palette_filter_buttons["Accessories"].pressed.emit()
	check(hud.palette_options == outdoor_filters["Accessories"],"farms offer outdoor accessories too")
	town._build_action("Done")

func check_sink_placement(town: Town) -> void:
	var editor := town.editor
	var counter := Vector4i(0,18,-6,1)
	var clear_tile := Vector4i(0,20,-6,1)
	var next_counter := Vector4i(0,22,-6,1)
	var offset := Editor.COUNTERTOP_OFFSET
	var layout := editor.pieces.duplicate()
	layout[counter] = [Facilities.COUNTERS[1],1]
	layout[next_counter] = [Facilities.COUNTERS[4],2]
	editor.apply(layout)
	var clear_spot := Editor.center(Vector2i(clear_tile.y,clear_tile.z))
	for sink: String in Facilities.COUNTERTOP_SINKS:
		editor.tool = sink
		editor.aim(clear_spot)
		editor.commit()
		check(editor.target == Editor.NONE and not editor.pieces.has(clear_tile)
			and editor.status.contains("kitchen counter"),sink+" requires a kitchen counter")
	editor.tool = Facilities.FARMHOUSE_SINK
	editor.turns = 0
	editor.aim(clear_spot)
	editor.commit()
	check(editor.pieces.get(clear_tile,[]) == [Facilities.FARMHOUSE_SINK,0],"the farmhouse sink stands on a clear tile")

	town.set_view(Town.View.TOWN)
	town.town_focus = Editor.center(Vector2i(counter.y,counter.z))
	town._update_camera()
	var top: Vector3 = editor.nodes[counter].position+Vector3.UP*Editor.HomeArt.COUNTER_HEIGHT
	editor.tool = "Stainless double sink"
	town._aim_build(town.camera.unproject_position(top))
	check(editor.target == counter+offset and is_equal_approx(editor.preview.get_child(0).position.y,top.y),
		"aiming at a worktop previews the sink at countertop height")
	editor.commit()
	check(editor.pieces.get(counter+offset,[]) == ["Stainless double sink",1],"the mounted sink follows the counter's rotation")
	editor.tool = "Stone kitchen sink"
	town._aim_build(town.camera.unproject_position(top))
	check(editor.target == Editor.NONE and editor.status.contains("already has"),"a mounted sink takes the countertop slot")
	editor.grab(counter+offset)
	var next_top: Vector3 = editor.nodes[next_counter].position+Vector3.UP*Editor.HomeArt.COUNTER_HEIGHT
	town._move_to(town.camera.unproject_position(top),town.camera.unproject_position(next_top))
	editor.commit()
	check(editor.pieces.get(next_counter+offset,[]) == ["Stainless double sink",2] and not editor.pieces.has(counter+offset),
		"a mounted sink can move between counters")
	editor.tool = "Stone kitchen sink"
	town._aim_build(town.camera.unproject_position(top))
	editor.commit()
	editor.demolish(counter)
	check(not editor.pieces.has(counter+offset),"demolishing a counter removes its sink")
	editor.undo()
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces.get(counter+offset,[]) == ["Stone kitchen sink",1],"undo restores the stone sink and it survives reload")
	reloaded.free()

func check_home_decor_placement(editor: Editor) -> void:
	var expected := {}
	for index in Facilities.HOME_DECOR.size():
		var cell := Vector2i(18+index,-17)
		var key := Vector4i(0,cell.x,cell.y,1)
		var item: String = Facilities.HOME_DECOR[index]
		editor.tool = item
		editor.turns = index%4
		editor.aim(Editor.center(cell))
		editor.commit()
		expected[key] = [item,index%4]
		check(editor.pieces.get(key,[]) == expected[key]
			and not editor.nodes[key].find_children("*","MeshInstance3D",true,false).is_empty(),
			item+" places with its model and selected rotation")
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	for key: Vector4i in expected:
		check(reloaded.pieces.get(key,[]) == expected[key],str(expected[key][0])+" survives reload")
	reloaded.free()

func check_fern_placement(town: Town) -> void:
	var editor := town.editor
	var side_table := Vector4i(0,18,-10,1)
	var dining_table := Vector4i(0,20,-10,1)
	var floor := Vector4i(0,22,-10,1)
	var offset := Editor.COUNTERTOP_OFFSET
	var side_spot := Editor.center(Vector2i(side_table.y,side_table.z))
	var dining_spot := Editor.center(Vector2i(dining_table.y,dining_table.z))
	var floor_spot := Editor.center(Vector2i(floor.y,floor.z))
	town.structure_type = Facilities.HOME
	check(Facilities.SIDE_TABLE in town.build_options("Furniture"),"side tables appear in Home furniture")
	editor.turns = 0
	editor.tool = Facilities.SIDE_TABLE
	editor.aim(side_spot)
	editor.commit()
	editor.tool = "Dining table"
	editor.aim(dining_spot)
	editor.commit()
	editor.tool = "Toaster"
	editor.aim(side_spot)
	check(editor.target == Editor.NONE,"kitchen appliances still require kitchen benches")

	town.set_view(Town.View.TOWN)
	town.town_focus = side_spot
	town._update_camera()
	var top: Vector3 = editor.nodes[side_table].position+Vector3.UP*Editor.surface_height(Facilities.SIDE_TABLE)
	editor.tool = Facilities.FERN
	town._aim_build(town.camera.unproject_position(top))
	check(editor.target == side_table+offset and is_equal_approx(editor.preview.get_child(0).position.y,top.y),
		"aiming at the side table previews a fern at tabletop height")
	editor.commit()
	editor.aim(side_spot)
	check(editor.target == Editor.NONE and editor.status.contains("already has"),"a tabletop has one attachment slot")
	editor.grab(side_table+offset)
	var dining_top := dining_spot+Vector3.UP*(.06+Editor.surface_height("Dining table"))
	town._move_to(town.camera.unproject_position(top),town.camera.unproject_position(dining_top))
	editor.commit()
	check(not editor.pieces.has(side_table+offset) and editor.pieces.get(dining_table+offset,[""])[0] == Facilities.FERN,
		"a fern can move between tabletops")
	var access := Vector2i(dining_table.y,dining_table.z+1)
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	town.residents[0].position = Editor.center(access)
	town.residents[0].visual.rotation.y = PI
	check(town.interaction_label() == "Sit at dining table","a fern leaves the table available for seated interactions")
	editor.grab(dining_table)
	editor.rotate_in_place()
	editor.aim(floor_spot)
	editor.commit()
	check(editor.pieces.get(floor+offset,[]) == [Facilities.FERN,1],"rotating and moving a table carries its fern")
	editor.demolish(floor)
	check(not editor.pieces.has(floor+offset),"demolishing the table removes its fern")
	editor.undo()
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces.get(floor+offset,[]) == [Facilities.FERN,1],"undo restores the fern and it survives reload")
	reloaded.free()
	editor.grab(floor+offset)
	editor.aim(dining_spot)
	editor.commit()
	check(editor.pieces.get(dining_table,[]) == [Facilities.FERN,1] and not editor.pieces.has(floor+offset),
		"moving a fern off a table places it on clear ground")
	town.set_view(Town.View.TOWN)
	town.town_focus = side_spot
	town._update_camera()
	editor.grab(dining_table)
	town._move_to(town.camera.unproject_position(floor_spot),town.camera.unproject_position(top))
	editor.commit()
	check(editor.pieces.get(side_table+offset,[]) == [Facilities.FERN,1] and not editor.pieces.has(dining_table),
		"dragging an existing ground fern onto a side table attaches it")

func check_tables_and_chairs(town: Town) -> void:
	var editor := town.editor
	var expected := {}
	for index in Facilities.TABLE_VARIANTS.size():
		var table := Vector2i(18+index*2,-14)
		var chair := table+Vector2i.UP
		var table_key := Vector4i(0,table.x,table.y,1)
		var chair_key := Vector4i(0,chair.x,chair.y,1)
		expected[table_key] = [Facilities.TABLE_VARIANTS[index],0]
		expected[chair_key] = [Facilities.CHAIR_VARIANTS[index],0]
		for key: Vector4i in [table_key,chair_key]:
			editor.tool = expected[key][0]
			editor.turns = 0
			editor.aim(Editor.center(Vector2i(key.y,key.z)))
			editor.commit()
			check(editor.pieces.get(key,[]) == expected[key]
				and not editor.nodes[key].find_children("*","MeshInstance3D",false,false).is_empty(),
				"the furniture places with its model · "+editor.tool)
		check(town.home.graph.table_at_chair(chair,0) == table_key,"the chair pairs with "+Facilities.TABLE_VARIANTS[index])
		editor.tool = Facilities.FERN
		editor.aim(Editor.center(table))
		var top: float = editor.nodes[table_key].position.y+Editor.surface_height(Facilities.TABLE_VARIANTS[index])
		check(editor.target == table_key+Editor.COUNTERTOP_OFFSET
			and is_equal_approx(editor.preview.get_child(0).position.y,top),
			"the table supports a fern at tabletop height · "+Facilities.TABLE_VARIANTS[index])
		editor.commit()
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	for key: Vector4i in expected:
		check(reloaded.pieces.get(key,[]) == expected[key],"the furniture survives reload · "+str(expected[key][0]))
	reloaded.free()
