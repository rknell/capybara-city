extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
const MAIN = preload("res://scenes/town.tscn")

var failures := 0
var town: Town
var save_prefix := "user://prototype-test-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + detail)

func open_town() -> void:
	town = MAIN.instantiate()
	town.editor.path = save_prefix+".plots"
	town.home.path = save_prefix+".home"
	town.wardrobe_save_path = save_prefix+".wardrobe"
	root.add_child(town)

func tap(button: Button) -> void:
	await process_frame
	await process_frame
	if not button.is_visible_in_tree() or button.disabled:
		check(false,"tap enabled button · "+button.text)
		return
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = button.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event,true)

func place(tool: String, cell: Vector2i, offset := Vector3.ZERO) -> void:
	town.editor.tool = tool
	town.editor.aim(town.editor.center(cell)+offset)
	town.editor.commit()

func wait_for(condition: Callable, frames: int) -> bool:
	for frame in frames:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

func walk_to(target: Vector3) -> void:
	for frame in 180:
		var step := target-town.selected.position
		if step.length() < .075:
			break
		var direction := step.limit_length(.22)/.22
		var input := direction.rotated(Vector3.UP,-town.yaw)
		town.stick = Vector2(input.x,input.z)
		await physics_frame
	town.stick = Vector2.ZERO

func run() -> void:
	open_town()
	var editor := town.editor
	var home := town.home
	# Keep this directed playthrough independent of the free-time friendship fixture.
	for resident in town.residents:
		home.routines[resident].social_cooldown = INF
	check(town.residents.size() == 3 and editor.pieces.is_empty() and home.households.is_empty()
		and town.camera.projection == Camera3D.PROJECTION_ORTHOGONAL,"fresh main scene opens overhead on an empty island")

	town._build_action("Build")
	town.use_structure(Facilities.OUTDOORS)
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-16,8)))
	editor.extend_road(editor.center(Vector2i(19,8)))
	editor.commit()
	var anchor := Vector2i(-5,1)
	town.use_structure(Facilities.HOME)
	var first := town.camera.unproject_position(editor.center(anchor))
	var last := town.camera.unproject_position(editor.center(Vector2i(0,4)))
	town.tap_start = first
	town._begin_build(first)
	town._finish_placement(last,true)
	town._build_action("Use shape")
	var house := town.structure_id
	check(not house.is_empty() and editor.building_shape(house,0).size() == 24,
		"confirming the custom home outline creates its walls and flooring")
	var door := editor.edge_key(Vector2i(-2,4),Vector2i(-2,5))
	var door_at := town.camera.unproject_position(editor.venue_edge_point(door))
	town._begin_build(door_at)
	town._finish_placement(door_at,false)
	check(town.entrance_step == "Path" and editor.pieces.get(door,[""])[0] == "Door",
		"tapping the chosen exterior wall places the door and opens the path tool")
	var sidewalk_at := town.camera.unproject_position(editor.center(Vector2i(-2,6)))
	town._begin_build(sidewalk_at)
	town._finish_placement(sidewalk_at,false)
	check(town.category == "Required" and town.entrance_step.is_empty() and home.graph.paving.has(Vector2i(-2,5)),
		"tapping the sidewalk connects the front door and opens Required")
	place("Window",Vector2i(-4,1),Vector3(0,0,-.36))
	town._build_action("Floor")
	town._build_action("Tile floor")
	editor.paint_area(editor.center(anchor),editor.center(Vector2i(0,4)))
	editor.commit()
	place("Bed",Vector2i(-5,1))
	place("Retro fridge",Vector2i(0,1))
	check(not home.facility_ready(house) and home.free_beds().is_empty()
		and "○ Missing Bathtub" in home.building_checklist(house,Facilities.HOME),"a furnished home without a bathtub cannot accept move-ins")
	place("Terrazzo tub",Vector2i(-5,3))
	place(Facilities.FERN,Vector2i(-4,3))
	place(Facilities.FERN,Vector2i(-5,4))
	check(not home.facility_ready(house) and "! Unreachable Bathtub" in home.building_checklist(house,Facilities.HOME),
		"an installed bathtub needs a clear approach")
	var tub_key := Vector4i(0,-5,3,1)
	var tub: Node3D = editor.nodes[tub_key]
	var warning := tub.get_node_or_null("UnreachableWarning") as Label3D
	check(warning != null and warning.text == "!" and warning.position.y > 0,
		"the exclamation mark is attached above the blocked bathtub")
	town.use_structure(Facilities.OUTDOORS)
	editor.demolish(Vector4i(0,-2,5,0))
	var checklist := home.building_checklist(house,Facilities.HOME)
	check("○ Connect the door to a road or sidewalk" in checklist
		and "! Unreachable Bathtub" in checklist and not tub.has_node("UnreachableWarning"),
		"disconnected access keeps path and fixture requirements in the checklist")
	editor.undo()
	check(tub.has_node("UnreachableWarning"),"restoring access reveals the still-blocked bathtub")
	town.use_structure(Facilities.HOME,house)
	editor.undo()
	editor.undo()
	check(not tub.has_node("UnreachableWarning"),"clearing the approach removes the bathtub warning")
	place("Table",Vector2i(-3,1))
	place("Chair",Vector2i(-2,1))
	var count := editor.pieces.size()
	editor.tool = Facilities.FERN
	editor.aim(editor.center(Vector2i(-5,1)))
	check(editor.target == editor.NONE and editor.status.contains("occupied by"),"overlapping furniture gives blocked-placement feedback")
	editor.commit()
	check(editor.pieces.size() == count,"a blocked preview commits no edit")
	var plant := Vector4i(0,-5,4,1)
	place(Facilities.FERN,Vector2i(plant.y,plant.z))
	town._build_action("Undo")
	check(not editor.pieces.has(plant),"Undo removes the last furnishing")
	place(Facilities.FERN,Vector2i(-5,4))
	place(Facilities.FERN,Vector2i(0,4))
	town._build_action("Furniture")
	check(town.hud.palette_options.has(Facilities.FERN) and editor.pieces.values().filter(func(piece): return piece[0] == Facilities.FERN).size() == 2,
		"two ferns can be placed and the catalogue still offers Potted fern")
	check(home.facility_ready(house) and editor.pieces[Vector4i(0,-4,1,3)][0] == "Window",
		"hand-built furnished home has a door, window, finishes and a reachable bed, fridge and bathtub")
	town._build_action("Done")

	var bed_key := Vector4i(0,-5,1,1)
	var bed_node: Node3D = editor.nodes[bed_key]
	town.town_focus = bed_node.position
	town._update_camera()
	var bed_screen := town.camera.unproject_position(bed_node.position + Vector3(0,.37,.42))
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = bed_screen
		event.pressed = pressed
		root.push_input(event,true)
	check(town.bed_picker_id == editor.pieces[bed_key][2],"tapping the new bed opens its assignment panel")
	await tap(town.hud.bed_create_button)
	town.hud.creator_name.text = "Maple"
	await tap(town.hud.creator_categories["Fur"])
	var chosen_fur := Color("c49267")
	town.hud.creator_sliders["Hue"].value = chosen_fur.h
	town.hud.creator_sliders["Saturation"].value = chosen_fur.s
	town.hud.creator_sliders["Brightness"].value = chosen_fur.v
	await tap(town.hud.creator_categories["Clothes"])
	await tap(town.hud.creator_cards["Clothes"][1])
	await tap(town.hud.confirm_creation)
	if town.residents.size() != 4:
		check(false,"create fourth resident through the resident form")
		cleanup()
		return
	var maple := town.residents[3]
	var clover := town.residents[1]
	var artist := town.residents[0]
	var appearance := [maple.resident_id,maple.coat_color,maple.clothes,maple.extra]
	check(town.view == Town.View.TOWN and appearance[1] == "c49267" and appearance[2] == 1,
		"named fourth resident gets the selected coat and outfit and returns to town")
	var routine = home.routines[maple]
	routine.social_cooldown = INF
	var bed_id: String = routine.bed_id
	check(not bed_id.is_empty() and home.bed_owner(bed_id) == maple and not routine.waypoints.is_empty(),"creation moves Maple in and starts the home route")
	town._update_town_prompt(1.0)
	check(town.hud.makeup_prompt.visible and town.hud.mayor_appoint.visible,"Town offers a mayor appointment")

	editor.demolish(Vector4i(0,-2,5,0))
	check(not home.facility_ready(house) and not routine.issue().is_empty() and home.bed_owner(bed_id) == maple,
		"deleting the path interrupts active care, shows feedback and keeps the assignment")
	await physics_frame
	await process_frame
	check(town.hud.alert_box.visible and "Connect the door to a road or sidewalk" in town.hud.alert_label.text
		and "Can’t reach their bed" not in town.hud.alert_label.text,"resident card shows how to reconnect the home")
	place("Sage wall",Vector2i(-2,4),Vector3(0,0,.36))
	place("Door",Vector2i(-1,4),Vector3(0,0,.36))
	place("Path",Vector2i(-1,5))
	place("Path",Vector2i(-1,6))
	check(home.facility_ready(house) and home.graph.structure_rooms[house].entrances.has(Vector2i(-1,4)),
		"the relocated door and new path restore access")
	check(await wait_for(func(): return routine.message == "Sleeping in bed",1000),"resident reroutes to the assigned bed through the repaired entrance")
	await wait_for(func(): return routine.queue.is_empty(),400)

	await tap(town.hud.home_buttons["Eat"])
	await tap(town.hud.home_buttons["Sleep"])
	check(routine.queue.slice(0,2) == ["Eat","Sleep"] and town.hud.queue_status.text.contains("To-do list · Eat → Sleep"),
		"overhead commands visibly queue a meal followed by sleep")
	await tap(town.hud.play)
	var fridge: Dictionary = home.graph.structure_rooms[house].slots["Fridge"]
	var before := maple.position
	var route: Array[Vector3] = home.town_route(maple.position,editor.center(fridge.at))
	for point in route:
		await walk_to(point)
	check(maple.position.distance_to(before) > .4 and "Sleep" in routine.queue and town.view == Town.View.PLAY,
		"third-person steering moves Maple and preserves the queued sleep")
	if town.interaction_label() == "Eat from fridge":
		await tap(town.hud.action)
	check(routine.message == "Taking food to the table" or routine.message == "Eating from the fridge",
		"the third-person fridge action starts a meal")
	town.set_view(Town.View.TOWN)
	check(await wait_for(func(): return routine.message == "Sleeping in bed",800),"leaving direct control lets Maple finish the meal and continue the queue")
	await wait_for(func(): return routine.queue.is_empty(),400)

	place("Bench",Vector2i(0,5))
	check(await wait_for(func(): return not town.hud.chat_button.disabled,1200),"Maple and a neighbor are available to chat")
	await tap(town.hud.chat_button)
	if clover in town.chat_guest_list and town.hud.chat_picker.visible:
		await tap(town.hud.chat_picker.rows[town.chat_guest_list.find(clover)])
	await tap(town.hud.chat_choices["Nice"])
	check(await wait_for(func(): return home.friendship_hearts(maple,clover) == 1,1800),"Maple and Clover complete Chat and gain a shared heart")
	check(town.hud.friendship_portraits.get_child(0).text.contains("Clover"),"Maple's card shows Clover")
	town.select_index(1)
	check(town.hud.friendship_portraits.get_child(0).text.contains("Maple"),"Clover's card shows Maple")
	home.change_friendship(maple,clover,2)
	var bench_start: float = home.game_time
	check(await wait_for(func(): return (maple.sitting and clover.sitting
		and routine.chat_bench != null and routine.chat_bench == home.routines[clover].chat_bench),5400),
		"friends choose to share a bench in the same town without a sit command")
	print("Shared bench after %.1f simulated seconds" % (home.game_time-bench_start))

	editor.structure_template(Vector2i(-12,1),Facilities.HOME)
	home.move_in(artist)
	check(home.has_reachable_bed(artist),"build an accessible home for the makeup artist before assigning the job")
	town._build_action("Build")
	town.use_structure(Facilities.MAKEUP)
	var shop := editor.structure_template(Vector2i(4,1),Facilities.MAKEUP)
	town.use_structure(Facilities.MAKEUP,shop)
	town._build_action("Done")
	town.select_index(0)
	check(town._open_facility(shop),"open the constructed makeup shop's management panel")
	await tap(town.hud.facility_picker.rows[0])
	town._close_furniture()
	check(home.facility_worker(shop) == artist and home.facility_ready(shop),"staff the makeup shop for on-demand visits")
	check(await wait_for(func(): return (maple.has_blush and clover.has_blush
		and home.location_at(maple.position) == null and home.location_at(clover.position) == null),7200),
		"Maple and Clover autonomously leave wearing blush outside the shop")

	var saved_layout := editor.pieces.duplicate(true)
	var saved_sites := editor.structures.duplicate(true)
	check(home.save_state(),"checkpoint the same town")
	town.free()
	open_town()
	maple = town.residents[3]
	clover = town.residents[1]
	check(town.editor.pieces == saved_layout and town.editor.structures == saved_sites,"the home, shop and furnishings reload together")
	check([maple.resident_id,maple.coat_color,maple.clothes,maple.extra] == appearance and maple.resident_name == "Maple"
		and town.home.bed_owner(bed_id) == maple,"Maple's identity, look and bed survive restart")
	check(town.home.friendship_hearts(maple,clover) == 3 and maple.head_space.has_node("Blush") and clover.head_space.has_node("Blush"),
		"friendship and visible blush survive together in the same save")
	check(town.home.facility_ready(shop) and town.home.facility_worker(shop) == town.residents[0],"shop and worker survive in that save")
	cleanup()

func cleanup() -> void:
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(save_prefix+suffix)
	print("Prototype failures: ",failures)
	quit(int(failures > 0))
