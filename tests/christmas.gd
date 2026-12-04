extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
const Christmas = Town.Christmas
var path := "user://test-christmas-%s" % OS.get_process_id()
var failures := 0
var month := 11

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> Town:
	var town := Town.new()
	town.editor.path = path+".plots"
	town.editor.calendar_month = func() -> int: return month
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	town.home.next_decision = 10000.0
	return town

func place(town: Town, item: String, at: Vector3) -> void:
	var screen := town.camera.unproject_position(at)
	town._build_action(item)
	town._begin_build(screen)
	town._finish_placement(screen,false)

func click(at: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)

func run() -> void:
	var town := open_town()
	var editor := town.editor
	var anchor := Vector2i(-4,0)
	check(town.build_options("Christmas").is_empty() and not town.christmas_parcel.visible,"no pack in a new town")
	check(not town.hud.creator_cards["Clothes"].any(func(card): return card.get_meta("choice_index") == town.Resident.CHRISTMAS_JUMPER),
		"the base wardrobe doesn't expose the jumper")
	town._build_action("Build")
	town._build_action("Type:"+Facilities.CLOTHES_SHOP)
	editor.furnished_templates_enabled = true
	town._build_action("Template")
	town._finish_placement(town.camera.unproject_position(editor.center(anchor)+Vector3.UP*.06),false)
	var shop := town.structure_id
	check(not shop.is_empty() and not town.christmas_parcel.visible,"an incomplete clothes shop template can't award the pack")
	town._build_action("Done")
	if shop.is_empty():
		quit(1)
		return
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-10,6)))
	editor.extend_road(editor.center(Vector2i(10,6)))
	editor.commit()
	check(town.christmas_parcel.visible,"a connected furnished clothes shop spawns the parcel before staffing")
	check(town.build_options("Christmas").is_empty(),"contents stay locked until opening the parcel")
	var saved_pieces := editor.pieces.duplicate()
	town.free()
	await process_frame
	var former_mall := ConfigFile.new()
	check(former_mall.load(path+".plots") == OK,"read the saved shop layout")
	var sites: Dictionary = former_mall.get_value("world","structures")
	sites[shop].type = Facilities.LEGACY_MALL
	former_mall.set_value("world","structures",sites)
	check(former_mall.save(path+".plots") == OK,"save the retired venue type in the fixture")
	town = open_town()
	editor = town.editor
	check(editor.save_ok and town.home.facility_type(shop) == Facilities.CLOTHES_SHOP and editor.pieces == saved_pieces,
		"saved malls keep their layout and venue ID when converted to clothes shops")
	check(town.christmas_parcel.visible,"the unopened gift survives reload")
	await physics_frame
	await physics_frame
	town.hud.christmas_find.pressed.emit()
	await physics_frame
	await physics_frame
	check(town.christmas_marker.visible,"the prompt locates the parcel and its world action")
	var parcel_screen := town.camera.unproject_position(town.christmas_parcel.position+Vector3.UP*.29)
	town._select_at(parcel_screen)
	check(town.build_options("Christmas") == Christmas.DECOR and not town.christmas_parcel.visible,"opening the parcel unlocks all four decorations once")

	var box := town.opening_parcel
	var lid := box.get_node("Lid") as Node3D
	var closed_height := lid.position.y
	var confetti := box.get_child(-1).get_child(0) as Node3D
	await create_timer(.30).timeout
	check(lid.position.y > closed_height+.03 and not confetti.visible and town.christmas_notice <= 0.0,"the lid rises before the ribbon burst and unlock notice")
	await create_timer(.30).timeout
	check(confetti.visible and town.christmas_notice > 0.0,"the ribbon burst and notice follow the opened lid")
	town._build_action("Build")
	town.use_structure(Facilities.OUTDOORS)
	await process_frame
	await process_frame
	var results := town.hud.palette_scroll
	var results_bounds := results.get_global_rect()
	var christmas_button: Button = town.hud.category_buttons["Christmas"]
	var christmas_at := christmas_button.get_global_rect().get_center()
	var all_button: Button = town.hud.category_buttons["All items"]
	var all_at := all_button.get_global_rect().get_center()
	var sidebar := town.hud.build_category_scroll
	check(results.get_v_scroll_bar().visible and sidebar.is_ancestor_of(christmas_button) and sidebar.is_ancestor_of(all_button),
		"the results and the full category list scroll independently")
	var zoom_before := town.zoom
	var wheel := InputEventMouseButton.new()
	wheel.position = results_bounds.get_center()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	root.push_input(wheel,true)
	check(results.scroll_vertical > 0 and town.zoom == zoom_before,"scrolling the catalogue doesn't zoom the town")
	var category_before := town.category
	var touch := InputEventScreenTouch.new()
	for swipe in 2:
		touch.position = results_bounds.get_center()+Vector2(0,results_bounds.size.y*.4)
		touch.pressed = true
		root.push_input(touch,true)
		var drag := InputEventScreenDrag.new()
		drag.relative = Vector2(0,-results_bounds.size.y*.8)
		drag.position = touch.position+drag.relative
		root.push_input(drag,true)
		touch.position = drag.position
		touch.pressed = false
		root.push_input(touch,true)
		await process_frame
	check(town.category == category_before and editor.tool.is_empty() and christmas_button.get_global_rect().get_center() == christmas_at
		and all_button.get_global_rect().get_center() == all_at,
		"swiping scrolls results without selecting a piece or moving the sidebar categories")
	wheel.position = sidebar.get_global_rect().get_center()
	for step in 8:
		root.push_input(wheel,true)
	await process_frame
	check(sidebar.scroll_vertical > 0 and sidebar.get_global_rect().has_point(christmas_button.get_global_rect().get_center())
		and all_button.get_global_rect().get_center().y < all_at.y,
		"scrolling categories moves All items and brings Christmas into view")
	for pressed in [true,false]:
		touch.position = christmas_button.get_global_rect().get_center()
		touch.pressed = pressed
		root.push_input(touch,true)
	check(town.category == "Christmas","tapping Christmas in the sidebar opens its catalogue")
	if town.category != "Christmas":
		quit(1)
		return
	var tree := anchor+Vector2i(5,1)
	var present := anchor+Vector2i(7,3)
	var present_key := Vector4i(0,present.x,present.y,1)
	var remaining_tree := anchor+Vector2i(6,3)
	var remaining_key := Vector4i(0,remaining_tree.x,remaining_tree.y,1)
	place(town,Christmas.TREE,editor.center(tree)+Vector3.UP*.06)
	place(town,Christmas.PRESENTS,editor.center(present)+Vector3.UP*.06)
	place(town,Christmas.TREE,editor.center(remaining_tree)+Vector3.UP*.06)
	check(editor.pieces.values().filter(func(item): return item[0] == Christmas.TREE).size() == 2,"build can place unlimited copies of the tree")
	town.use_structure(Facilities.CLOTHES_SHOP,shop)
	var wall := editor.edge_key(anchor+Vector2i(0,1),anchor+Vector2i(-1,1))
	var wreath_key := wall+Vector4i(0,0,0,2)
	editor.tool = Christmas.WREATH
	editor.aim_wall_decor(wall)
	editor.commit()
	var door := editor.edge_key(anchor+Vector2i(2,2),anchor+Vector2i(2,3))
	var lights_key := door+Vector4i(0,0,0,2)
	editor.tool = Christmas.LIGHTS
	editor.aim_wall_decor(door)
	editor.commit()
	check(editor.pieces.get(wreath_key,[""])[0] == Christmas.WREATH and editor.pieces.get(lights_key,[""])[0] == Christmas.LIGHTS,"wreath and lights mount without replacing the wall and doorway")
	check(town.home.graph.room_has_access(town.home.graph.structure_rooms[shop]),"the decorated doorway stays accessible")
	editor.demolish(wreath_key)
	check(not editor.pieces.has(wreath_key) and editor.pieces.has(wall),"removing wall decor preserves the perimeter")
	editor.undo()
	check(editor.pieces.has(wreath_key),"undo restores the wreath")
	town._build_action("Done")
	await process_frame
	var tree_model: Node3D = editor.nodes[remaining_key]
	var tree_bulbs := tree_model.get_children().filter(func(node):
		return node is MeshInstance3D and node.material_override is StandardMaterial3D and node.material_override.emission_enabled)
	check(tree_bulbs.size() == 12,"the tree has its own set of emissive bulbs")
	var sample: StandardMaterial3D = tree_bulbs[0].material_override
	var brightness := sample.emission_energy_multiplier
	for frame in 15:
		await process_frame
	check(not is_equal_approx(sample.emission_energy_multiplier,brightness),"the default twinkle changes the light")
	click(town.camera.unproject_position(tree_bulbs[0].global_position))
	check(town.hud.tree_light_panel.visible and town.tree_light_key == remaining_key,"clicking the tree lights opens their controls")
	if town.hud.tree_light_panel.visible:
		await process_frame
		click(town.hud.tree_light_buttons[0][2].get_global_rect().get_center())
		for pressed in [true,false]:
			touch.position = town.hud.tree_light_buttons[1][3].get_global_rect().get_center()
			touch.pressed = pressed
			root.push_input(touch,true)
		check(Christmas.light_settings(editor.pieces[remaining_key]) == Vector2i(2,3)
			and town.hud.tree_light_buttons[0][2].button_pressed and town.hud.tree_light_buttons[1][3].button_pressed,
			"pattern and colour can be changed independently through the HUD")
		var recoloured: Node3D = editor.nodes[remaining_key]
		check(recoloured.get_children().any(func(node):
			return (node is MeshInstance3D and node.material_override is StandardMaterial3D
				and node.material_override.emission == Color("8bbcff"))),"the chosen palette recolours the bulbs")
		var other_key := Vector4i(0,tree.x,tree.y,1)
		check(Christmas.light_settings(editor.pieces[other_key]) == Christmas.DEFAULT_LIGHTS,"one tree's settings leave the other tree's lights alone")

	var child := town.residents[2]
	town.pick_resident(child)
	town.set_view(Town.View.DRESS)
	town.hud.creator_cards["Clothes"].back().pressed.emit()
	town.hud.creator_categories["Extras"].pressed.emit()
	town.hud.creator_cards["Extras"].back().pressed.emit()
	town.hud.done.pressed.emit()
	check(child.is_child and child.clothing_mesh.get_child_count() > 0 and child.accessory_mesh.get_child_count() > 0,"both wearable meshes fit a child")
	town.set_view(Town.View.TOWN)
	var first = town.home.routines[town.residents[0]]
	var second = town.home.routines[town.residents[1]]
	town.pick_resident(first.resident)
	town.set_view(Town.View.PLAY)
	first.relocate(editor.center(tree+Vector2i.DOWN))
	check(town.interaction_label() == Facilities.TREE_POSE,"Play as offers a nearby tree pose")
	town.interact()
	await physics_frame
	await physics_frame
	check(first.visit_id == Facilities.TREE_POSE and first.timer > 0,"the manual pose starts")
	var raised_paw: Node3D = first.resident.arms[1]
	var start_paw: Vector3 = raised_paw.to_global(Vector3(.105,-.39,.065))
	for frame in 56: await physics_frame
	var held_paw := raised_paw.to_global(Vector3(.105,-.39,.065))
	check(held_paw.y > start_paw.y+.40 and absf(angle_difference(first.resident.visual.rotation.y,first.tree_pose_yaw)) < .03,"the solo resident turns and raises a paw for the picture")
	first.cancel(first.queue[0])
	check(raised_paw.scale.is_equal_approx(Vector3.ONE) and absf(raised_paw.rotation.z) < .01,"canceling the photo releases the waving paw")
	town.set_view(Town.View.TOWN)
	first.relocate(editor.center(tree+Vector2i.DOWN))
	second.relocate(editor.center(tree+Vector2i.RIGHT))
	town.home.change_friendship(first.resident,second.resident,3)
	check(town.home.find_friendly_outing(first) and first.outing_partner == second.resident,"friends choose to visit the tree together")
	for frame in 180:
		if first.timer > 0.0 and second.timer > 0.0:
			break
		await physics_frame
	check(first.timer > 0.0 and second.timer > 0.0 and first.slot.key == second.slot.key,"friends pose at the same tree")
	var tree_key := Vector4i(0,tree.x,tree.y,1)
	editor.demolish(tree_key)
	check(first.visit_id.is_empty() and second.visit_id.is_empty(),"removing a tree cancels the paired pose")
	for routine in town.home.routines.values():
		routine.chooses_own_activities = routine == first
	first.relocate(editor.center(present+Vector2i(0,3)))
	town.home.next_decision = 0.0
	await physics_frame
	await physics_frame
	check(first.visit_id == Facilities.PRESENT_SHAKE and not first.waypoints.is_empty(),"the daily decision sends a capybara to the present pile")
	var gift: Node3D = editor.nodes[present_key].get_node("InspectionGift")
	for frame in 340:
		if town.home.last_present_shake_day >= 0:
			break
		await physics_frame
	check(town.home.last_present_shake_day == floori(town.home.game_time/town.home.DAY) and not gift.visible
		and is_instance_valid(first.food) and first.food.global_position.y > gift.global_position.y+.2,
		"the capybara lifts and shakes the gift and records the day")
	for frame in 240:
		if first.visit_id != Facilities.PRESENT_SHAKE:
			break
		await physics_frame
	check(gift.visible and first.visit_id.is_empty(),"the gift returns to the pile")
	town.home.schedule_present_shake()
	check(first.visit_id.is_empty(),"the town does not schedule a second shake on the same day")
	town.free()
	await process_frame
	var legacy := ConfigFile.new()
	check(legacy.load(path+".plots") == OK,"read the saved layout")
	var legacy_pieces: Dictionary = legacy.get_value("world","pieces")
	legacy_pieces.merge(legacy.get_value("world","christmas"))
	legacy.set_value("world","pieces",legacy_pieces)
	legacy.erase_section_key("world","christmas")
	check(legacy.save(path+".plots") == OK,"simulate a save from before seasonal storage")
	town = open_town()
	child = town.residents[2]
	check(town.editor.christmas_unlocked and not town.christmas_parcel.visible,"the one-time reward survives reload")
	check(town.editor.pieces.has(wreath_key) and town.editor.pieces.has(lights_key),"wall decorations survive reload")
	check(child.clothes == Town.Resident.CHRISTMAS_JUMPER and child.extra == Town.Resident.SANTA_HAT,"the festive outfit survives reload")
	editor = town.editor
	check(Christmas.light_settings(editor.pieces[remaining_key]) == Vector2i(2,3),"the tree lights survive reload from a legacy layout")
	check(town.home.last_present_shake_day == floori(town.home.game_time/town.home.DAY),"reloading remembers the shake for the current day")
	town.home.game_time += town.home.DAY
	first = town.home.routines[town.residents[0]]
	first.relocate(editor.center(present+Vector2i.DOWN))
	for routine in town.home.routines.values():
		routine.chooses_own_activities = routine == first
	town.home.schedule_present_shake()
	check(first.visit_id == Facilities.PRESENT_SHAKE,"a new game day permits another inspection")
	editor.demolish(present_key)
	check(first.visit_id.is_empty() and not editor.nodes.has(present_key),"removing a present pile cancels its scheduled inspection")
	town._build_action("Build")
	town.use_structure(Facilities.OUTDOORS)
	town._build_action("Christmas")
	month = 12
	editor.refresh_christmas_season()
	check(town.build_options("Christmas") == Christmas.DECOR,"December still allows decorations")
	month = 1
	editor.refresh_christmas_season()
	check(town.build_options("Christmas").is_empty() and not town.hud.category_buttons["Christmas"].visible,"January closes the active Christmas palette")
	check(not editor.nodes.has(remaining_key) and not editor.occupied_cells.has(remaining_tree)
		and not editor.nodes.has(wreath_key) and not editor.nodes.has(lights_key),"off-season decorations leave the town and clear their footprints")
	check(not town.home.can_visit(Facilities.TREE_POSE,town.residents[0]),"the hidden tree has no pose interaction")
	editor.tool = Christmas.TREE
	editor.aim(editor.center(remaining_tree))
	editor.commit()
	check(not editor.pieces.has(remaining_key),"the editor blocks direct off-season placement")
	editor.tool = Facilities.FERN
	editor.aim(editor.center(remaining_tree))
	editor.commit()
	check(editor.pieces.get(remaining_key,[""])[0] == Facilities.FERN,"off-season building can reuse a decoration tile")
	town.free()
	await process_frame
	month = 10
	town = open_town()
	editor = town.editor
	check(town.build_options("Christmas").is_empty() and not editor.nodes.has(wreath_key),"the October reload keeps decorations stored")
	check(town.residents[2].clothes == Town.Resident.CHRISTMAS_JUMPER,"outfits still work off-season")
	month = 11
	editor.refresh_christmas_season()
	check(editor.nodes.has(wreath_key) and editor.nodes.has(lights_key) and town.build_options("Christmas") == Christmas.DECOR,
		"November restores the wall decorations and Build catalogue")
	check(editor.pieces[remaining_key][0] == Facilities.FERN,"a year-round piece takes priority over a stored decoration")
	editor.demolish(remaining_key)
	check(editor.pieces.get(remaining_key,[""])[0] == Christmas.TREE
		and Christmas.light_settings(editor.pieces[remaining_key]) == Vector2i(2,3),"the tree returns with its lights once its tile is clear")
	editor.undo()
	check(editor.pieces[remaining_key][0] == Facilities.FERN,"undo restores the year-round piece without discarding the tree")
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Christmas checks complete · %d failures" % failures)
	quit(int(failures > 0))
