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
	editor.aim(editor.center(Vector2i(moved_bench.y,moved_bench.z)))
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
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces == editor.pieces,"worktop appliances and bench layouts reload")
	reloaded.free()
	check(home.graph.rooms[0].problem.is_empty(),"the new fridge and tub satisfy home requirements")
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
	for frame in 30:
		await physics_frame
	check(editor.nodes[screen].get_node("MovieBoat").position.x > -.26,"the television animates during the movie")
	town.interact()
	check(not host.sitting and not guest.sitting and not editor.nodes[screen].get_meta("screening",false),
		"leaving movie night stops playback and frees both cushions")
	second.next_outing.clear()
	host.visual.rotation.y = PI
	town.interact()
	for frame in 120:
		if host.sitting and guest.sitting:
			break
		await physics_frame
	check(host.sitting and guest.sitting,"the couch supports a second screening")
	editor.demolish(screen)
	check(not host.sitting and not guest.sitting and first.outing_partner == null and second.outing_partner == null,
		"removing the television releases both viewers")
	town.structure_type = Facilities.HOME
	var furniture := town.build_options("Furniture")
	var appliances := town.build_options("Appliances")
	check((Facilities.TVS+Facilities.RUGS).all(func(item): return item in furniture)
		and Facilities.SINKS.all(func(item): return item in appliances),"Home catalog includes all TVs, rugs and sinks")
	for style in Facilities.TVS.slice(1):
		var furnished := editor.pieces.duplicate()
		furnished[screen] = [style,2]
		editor.apply(furnished)
		check(home.graph.movie_seats.size() == 2 and editor.nodes[screen].has_node("MovieBoat") and editor.nodes[screen].has_node("MovieSail"),
			"movie night recognizes "+style)
	editor.demolish(screen)

	town.set_view(Town.View.TOWN)
	var room = home.graph.rooms[0]
	check(home.assign_bed(host,room.beds.keys()[0]),"assign the home meal host a bed")
	first.cancel("Eat")
	first.cancel("Sleep")
	var meal_id := home.home_meal_id(host)
	var fridge: String = room.fridges.keys()[0]
	var blocked := editor.pieces.duplicate()
	blocked[Vector4i(0,3,2,1)] = ["Plant",0]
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
	for frame in 360:
		if first.visit_id.is_empty():
			break
		await physics_frame
	check(first.visit_id.is_empty() and second.visit_id.is_empty() and first.needs.Hunger > 95 and second.needs.Hunger > 95
		and first.needs.Friendship > 95 and second.needs.Friendship > 95 and home.food_stock(fridge) == 2,
		"both friends finish together and use exactly two portions")

	var chairs := editor.pieces.duplicate()
	chairs.erase(couch)
	chairs[couch] = ["Chair",0]
	editor.apply(chairs)
	first.next_outing.clear()
	second.next_outing.clear()
	check(not home.start_friendly_visit(first,meal_id),"different approaches to a single chair still count as one seat")
	var second_chair := Vector4i(0,3,1,1)
	chairs[second_chair] = ["Chair",0]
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
	editor.demolish(second_chair)
	check(first.visit_id.is_empty() and second.visit_id.is_empty() and not host.sitting and not guest.sitting
		and home.food_stock(fridge) == 2,"removing an occupied chair cancels both visits before spending food")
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
		for frame in 430:
			await physics_frame
			moved = moved or moving.position.distance_to(rest) > .025 or moving.rotation.length() > .10
			toast_popped = toast_popped or first.message == "Toast popped up!"
			tasted = tasted or (first.message.begins_with("Tasting ") and is_instance_valid(first.food))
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
	host.position = editor.center(fridge_slot.at)
	first.needs.Hunger = 10.0
	town.set_view(Town.View.TOWN)
	first.choose_activity()
	var cooked := false
	var ate := false
	for frame in 900:
		await physics_frame
		cooked = cooked or first.kitchen != null
		ate = ate or (first.message == "Eating toast" and first.needs.Hunger > 45 and first.needs.Hunger < 56)
		if first.queue.is_empty():
			break
	check(cooked and ate and first.needs.Hunger >= 99.0 and home.food_stock(fridge) == 1,
		"a hungry resident cooks on their own and finishes one portion at full hunger")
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
	legacy.set_value("world","pieces",{first_bench:["Air fryer",3]})
	legacy.save(prefix+".legacy")
	var migrated := Editor.new()
	migrated.path = prefix+".legacy"
	root.add_child(migrated)
	check(migrated.pieces.get(first_bench,[]) == [Facilities.COUNTERS[0],3] and migrated.pieces.get(mixer,[]) == ["Air fryer",3],
		"an older floor appliance gets a matching support without losing its position or rotation")
	migrated.free()
	check_fern_placement(town)
	for ext in [".plots",".home",".wardrobe",".legacy"]:
		DirAccess.remove_absolute(prefix+ext)
	print("Home furniture failures: ",failures)
	quit(int(failures > 0))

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
	town._move_to(town.camera.unproject_position(dining_top))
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
	town._move_to(town.camera.unproject_position(top))
	editor.commit()
	check(editor.pieces.get(side_table+offset,[]) == [Facilities.FERN,1] and not editor.pieces.has(dining_table),
		"dragging an existing ground fern onto a side table attaches it")
