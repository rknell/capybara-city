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

func run() -> void:
	var town := open_town()
	var editor := town.editor
	var anchor := Vector2i(-4,0)
	check(town.build_options("Christmas").is_empty() and not town.christmas_parcel.visible,"no pack in a new town")
	check(not town.hud.wardrobe_cards["Clothes"].any(func(card): return card.get_meta("choice_index") == town.Resident.CHRISTMAS_JUMPER),
		"the base wardrobe doesn't expose the jumper")
	town._build_action("Build")
	town._build_action("Type:"+Facilities.MALL)
	town._build_action("Template")
	town._finish_placement(town.camera.unproject_position(editor.center(anchor)+Vector3.UP*.06),false)
	var mall := town.structure_id
	check(not mall.is_empty() and not town.home.facility_ready(mall) and not town.christmas_parcel.visible,"an incomplete Mall template can't award the pack")
	town._build_action("Done")
	if mall.is_empty():
		quit(1)
		return
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-10,9)))
	editor.extend_road(editor.center(Vector2i(10,9)))
	editor.commit()
	check(town.home.facility_ready(mall) and town.christmas_parcel.visible,"a road connection opens the unstaffed mall and spawns the parcel")
	check(town.build_options("Christmas").is_empty(),"contents stay locked until opening the parcel")
	var visitor = town.home.routines[town.residents[0]]
	visitor.relocate(editor.center(anchor+Vector2i(5,1)))
	check(visitor.visit_facility(mall),"the open mall accepts a visitor without staff")
	await physics_frame
	await physics_frame
	check(visitor.timer > 0,"the mall visitor begins their activity without a service call")
	visitor.cancel(visitor.queue[0])
	town.free()
	await process_frame
	town = open_town()
	editor = town.editor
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

	town._build_action("Build")
	town.use_structure(Facilities.MALL,mall)
	town._build_action("Christmas")
	var tree := anchor+Vector2i(3,2)
	place(town,Christmas.TREE,editor.center(tree)+Vector3.UP*.06)
	place(town,Christmas.PRESENTS,editor.center(anchor+Vector2i(5,3))+Vector3.UP*.06)
	place(town,Christmas.TREE,editor.center(anchor+Vector2i(0,3))+Vector3.UP*.06)
	check(editor.pieces.values().filter(func(item): return item[0] == Christmas.TREE).size() == 2,"build can place unlimited copies of the tree")
	var wall := editor.edge_key(anchor+Vector2i(0,1),anchor+Vector2i(-1,1))
	var wreath_key := wall+Vector4i(0,0,0,2)
	editor.tool = Christmas.WREATH
	editor.aim_wall_decor(wall)
	editor.commit()
	var door := editor.edge_key(anchor+Vector2i(3,4),anchor+Vector2i(3,5))
	var lights_key := door+Vector4i(0,0,0,2)
	editor.tool = Christmas.LIGHTS
	editor.aim_wall_decor(door)
	editor.commit()
	check(editor.pieces.get(wreath_key,[""])[0] == Christmas.WREATH and editor.pieces.get(lights_key,[""])[0] == Christmas.LIGHTS,"wreath and lights mount without replacing the wall and doorway")
	check(town.home.facility_ready(mall),"the decorated doorway stays open")
	editor.demolish(wall)
	check(not editor.pieces.has(wreath_key),"removing a supporting wall removes its decoration")
	editor.undo()
	check(editor.pieces.has(wreath_key),"undo restores the wall and its wreath")
	town._build_action("Done")

	var child := town.residents[2]
	town.pick_resident(child)
	town.set_view(Town.View.DRESS)
	town._wear_selected(false,Town.Resident.CHRISTMAS_JUMPER)
	town._wear_selected(true,Town.Resident.SANTA_HAT)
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
	first.cancel(first.queue[0])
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
	var remaining_tree := anchor+Vector2i(0,3)
	var remaining_key := Vector4i(0,remaining_tree.x,remaining_tree.y,1)
	town._build_action("Build")
	town.use_structure(Facilities.MALL,mall)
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
	editor.tool = "Plant"
	editor.aim(editor.center(remaining_tree))
	editor.commit()
	check(editor.pieces.get(remaining_key,[""])[0] == "Plant","off-season building can reuse a decoration tile")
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
	check(editor.pieces[remaining_key][0] == "Plant","a year-round piece takes priority over a stored decoration")
	editor.demolish(remaining_key)
	check(editor.pieces.get(remaining_key,[""])[0] == Christmas.TREE,"the tree returns once its tile is clear")
	editor.undo()
	check(editor.pieces[remaining_key][0] == "Plant","undo restores the year-round piece without discarding the tree")
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Christmas checks complete · %d failures" % failures)
	quit(int(failures > 0))
