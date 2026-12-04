extends SceneTree

const Town = preload("res://scripts/town.gd")
const TOWN = preload("res://scenes/town.tscn")

var failures := 0
var profile := "user://building-intro-test-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town(folder: String, starting_new: bool) -> Town:
	DirAccess.make_dir_recursive_absolute(folder)
	var town: Town = TOWN.instantiate()
	town.city_name = "Peachwater"
	town.editor.path = folder.path_join("plots.cfg")
	town.home.path = folder.path_join("home.cfg")
	town.wardrobe_save_path = folder.path_join("wardrobe.cfg")
	town.starting_new = starting_new
	if "--touch" in OS.get_cmdline_user_args():
		town.touch_layout = true
	root.add_child(town)
	return town

func settle() -> void:
	for frame in 3:
		await physics_frame
		await process_frame

func click(at: Vector2) -> void:
	mouse_button(at,true)
	mouse_button(at,false)

func mouse_button(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	root.push_input(event,true)

func tile_at(town: Town, cell: Vector2i) -> Vector2:
	return town.camera.unproject_position(town.editor.center(cell)+Vector3.UP*.06)

func tap(at: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		root.push_input(event,true)

func run() -> void:
	var town := open_town(profile,true)
	await settle()
	var hud := town.hud
	var anchor := town.INTRO_HOME_SITE
	var planted_tree := Vector4i(0,anchor.x+1,anchor.y+1,1)
	var planted_flowers := Vector4i(0,anchor.x+1,anchor.y+3,1)
	for planting in [[planted_tree,"Pine tree"],[planted_flowers,"Lavender bed"]]:
		var key: Vector4i = planting[0]
		town.editor.tool = planting[1]
		town.editor.aim(town.editor.center(Vector2i(key.y,key.z)))
		town.editor.commit()
		check(town.editor.pieces.get(key,[""])[0] == planting[1],"plant landscaping on the home or path site")
	var bean := town.residents[2]
	check(bean.resident_id == "Bean" and not town.home.has_reachable_bed(bean)
		and town.home.has_reachable_bed(town.residents[0]),"Bean needs a bed and Pip starts housed")
	check(hud.intro_panel.visible and hud.intro_instruction.text.contains("%s needs a bed" % bean.resident_name),
		"the tutorial introduces Bean’s goal")
	var build := hud.build_entry.get_child(0).get_child(2) as Button
	click(build.get_global_rect().get_center())
	await settle()
	var home_button: Button = hud.type_choices[town.Facilities.HOME]
	var home_at := home_button.get_global_rect().get_center()
	check(hud.type_panel.visible and home_button.get_index() == 0
		and hud.type_scroll.get_global_rect().has_point(home_at),"Home is first and visible when Build opens")
	tap(home_at)
	await settle()
	var start := tile_at(town,anchor)
	var end := tile_at(town,anchor+Vector2i(3,2))
	check(town.site_marker.visible and not hud.over_panel(start) and not hud.over_panel(end)
		and not hud.template_button.visible,"the home site is unobstructed and the tutorial uses the shape tool")
	mouse_button(start,true)
	var drag := InputEventMouseMotion.new()
	drag.position = end
	drag.relative = end-start
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag,true)
	mouse_button(end,false)
	await settle()
	check(town.shape_draft.tiles.size() == 12 and town.editor.structures.size() == 1,"dragging drafts a room before saving")
	click(hud.shape_buttons["Use shape"].get_global_rect().get_center())
	await settle()
	var house_id := town.structure_id
	check(town.entrance_step == "Door" and town.editor.building_shape(house_id,0).size() == 12
		and town._intro_bed_key() == town.editor.NONE,"Save shape builds an empty shell and starts the door step")
	check(not town.editor.pieces.has(planted_tree) and town.editor.pieces.has(planted_flowers),
		"building clears the planted tree and leaves the flower bed outside")

	town.free()
	town = open_town(profile,false)
	await settle()
	hud = town.hud
	bean = town.residents[2]
	check(hud.intro_next.visible and hud.intro_next.text == "Continue building","an unfinished home can be reopened")
	click(hud.intro_next.get_global_rect().get_center())
	await settle()
	check(town.structure_id == house_id and town.entrance_step == "Door","continuing restores the door step")
	var door := Vector4i(0,anchor.x+1,anchor.y+3,3)
	tap(town.camera.unproject_position(town.editor.venue_edge_point(door)))
	await settle()
	check(town.entrance_step == "Path","placing a front door opens the path step")
	tap(tile_at(town,Vector2i(anchor.x+1,5)))
	await settle()
	check(town.category == "Required" and town.home.graph.room_has_access(town.home.graph.structure_rooms[house_id]),
		"connecting the sidewalk opens the required furnishings")
	check(not town.editor.pieces.has(planted_flowers),"the guided entrance path clears the planted flower bed")

	for fixture in [
		["Bed","Bed",Vector2i(0,0)],
		["Fridge","Fridge",Vector2i(3,0)],
		[town.Facilities.BATHTUB,town.Facilities.BATHTUBS[0],Vector2i(0,2)],
	]:
		if hud.requirements_back.visible:
			click(hud.requirements_back.get_global_rect().get_center())
			await settle()
		var requirement: Button = hud.choices[hud.REQUIREMENT_PREFIX+fixture[0]]
		click(requirement.get_global_rect().get_center())
		await settle()
		var item: Button = hud.choices[fixture[1]]
		click(item.get_global_rect().get_center())
		await settle()
		tap(tile_at(town,anchor+fixture[2]))
		await settle()
		var cell: Vector2i = anchor+fixture[2]
		check(town.editor.pieces.get(Vector4i(0,cell.x,cell.y,1),[""])[0] == fixture[1],
			"the player places "+fixture[1]+" through the Required catalogue")
	check(hud.intro_next.visible and hud.intro_next.text == "Assign bed" and not town.home.has_reachable_bed(bean),
		"the home still needs the player to assign the bed")
	click(hud.intro_next.get_global_rect().get_center())
	await settle()
	var bean_button: Button = hud.bed_options.buttons_by_target.get(bean)
	check(bean_button != null and bean_button.is_visible_in_tree(),"Assign bed opens the normal picker with Bean")
	if bean_button != null:
		tap(bean_button.get_global_rect().get_center())
		await settle()
	check(town.home.has_reachable_bed(bean) and not town.building and hud.intro_title.text == "%s has a home!" % bean.resident_name
		and hud.intro_instruction.text.contains("Build more places"),"assigning Bean the bed ends with an invitation to explore")
	town.free()

	town = open_town(profile,false)
	await settle()
	hud = town.hud
	check(hud.intro_button.text == "Start exploring" and town.home.has_reachable_bed(town.residents[2]),
		"resuming keeps Bean’s bed and restores the final card")
	click(hud.intro_button.get_global_rect().get_center())
	await settle()
	check(not hud.intro_panel.visible and hud.makeup_prompt.visible,"finishing the tutorial restores the town prompt")
	town.free()
	town = open_town(profile,false)
	await settle()
	check(not town.hud.intro_panel.visible and town.editor.structures.has(house_id),
		"completed cities keep the house and do not repeat the tutorial")
	hud = town.hud
	town._edit_structure(house_id)
	await settle()
	hud.palette_scroll.scroll_vertical = 150
	check(hud.palette_scroll.scroll_vertical > 0,"the full home catalogue can scroll")
	town._edit_structure(house_id)
	await settle()
	check(hud.catalog_area == "All rooms" and hud.category_buttons["All items"].button_pressed
		and hud.palette_scroll.scroll_vertical == 0,"reopening a completed home resets to All rooms and All items at the top")
	town.free()

	var skip_profile := profile.path_join("skip")
	town = open_town(skip_profile,true)
	await settle()
	town.hud.build_action.emit("Build")
	town.hud.build_action.emit("Type:"+town.Facilities.HOME)
	await settle()
	tap(town.hud.intro_button.get_global_rect().get_center())
	await settle()
	check(not town.hud.intro_panel.visible and town.category == "Shape" and town.editor.structures.size() == 1,
		"skipping restores the normal Home tools without building anything")
	town.free()
	town = open_town(skip_profile,false)
	await settle()
	check(not town.hud.intro_panel.visible,"a skipped tutorial stays dismissed")
	town.free()

	var wardrobe := ConfigFile.new()
	var wardrobe_path := skip_profile.path_join("wardrobe.cfg")
	check(wardrobe.load(wardrobe_path) == OK,"the tutorial choice is saved")
	wardrobe.erase_section_key("tutorial","bean_home_pending")
	wardrobe.set_value("tutorial","building_pending",true)
	check(wardrobe.save(wardrobe_path) == OK,"write a city with the previous tutorial pending")
	town = open_town(skip_profile,false)
	await settle()
	check(town.hud.intro_panel.visible and town.hud.intro_instruction.text.contains("%s needs a bed" % town.residents[2].resident_name),
		"cities with an unfinished grocery tutorial now get Bean’s tutorial")
	town.free()

	for folder: String in [skip_profile,profile]:
		for file: String in ["plots.cfg","home.cfg","wardrobe.cfg"]:
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	if failures == 0:
		print("PASS building intro")
	quit(failures)
