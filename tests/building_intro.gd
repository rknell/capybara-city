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
	root.add_child(town)
	return town

func settle() -> void:
	for frame in 3:
		await physics_frame
		await process_frame

func click(at: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)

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
	check(hud.intro_panel.visible and not hud.makeup_prompt.visible and not town.building,
		"new cities offer a tutorial in Town")
	var build := hud.build_entry.get_child(0).get_child(2) as Button
	click(build.get_global_rect().get_center())
	await settle()
	var grocery: Button = hud.type_choices[town.Facilities.GROCERY]
	var grocery_button := grocery.get_global_rect().get_center()
	check(hud.type_panel.visible and hud.type_scroll.get_global_rect().has_point(grocery_button),
		"Build opens the normal picker with the grocery choice in view")
	tap(grocery_button)
	await settle()
	check(hud.intro_instruction.text.contains("Furnished template") and town.template.is_empty(),
		"choosing Grocery store explains furnished templates before placement")
	click(hud.template_button.get_global_rect().get_center())
	await settle()
	var point := town.editor.center(town.INTRO_GROCERY_SITE) + Vector3.UP*.06
	var site := town.camera.unproject_position(point)
	check(town.site_marker.visible and not hud.over_panel(site),"the suggested site is marked and unobstructed")
	var road := town.editor.center(Vector2i(9,7)) + Vector3.UP*.06
	click(town.camera.unproject_position(road))
	await settle()
	check(town.editor.structures.size() == 1 and town.site_marker.visible
		and hud.build_prompt_instruction.text.contains("clear tiles"),"invalid placement leaves the player on the same step")
	tap(site)
	await settle()
	check(not town.intro_grocery_built and town.build_preview_cell == town.INTRO_GROCERY_SITE,
		"first touch previews the grocery without completing the build")
	tap(site)
	await settle()
	var grocery_id: String = town.home.graph.structure_id(town.INTRO_GROCERY_SITE)
	check(town.intro_grocery_built and town.editor.structures.has(grocery_id)
		and town.home.graph.room_has_access(town.home.graph.structure_rooms[grocery_id]),
		"second touch builds the real store with walkable access")
	check(hud.intro_instruction.text.contains("Choose Done"),"the tutorial waits for the player to leave Build")
	click(hud.done_building.get_global_rect().get_center())
	await settle()
	check(hud.intro_next.visible and hud.intro_next.text == "Assign a worker","the tutorial continues to staffing")
	click(hud.intro_next.get_global_rect().get_center())
	await settle()
	check(hud.facility_panel.visible and town.inspected_facility == grocery_id,"the tutorial opens the new store's management panel")
	check(town.home.assign_facility(grocery_id,town.residents[0],true),"assign the first cashier")
	town._close_furniture()
	await settle()
	check(hud.intro_next.visible and hud.intro_next.text == "Order groceries","a staffed store directs the player to a real order")
	click(hud.intro_next.get_global_rect().get_center())
	await settle()
	var product := town.home.PRODUCTS[0] as String
	check(hud.grocery_panel.visible and town.residents[town.grocery_buyer] == town.residents[1],"the order opens with an eligible shopper")
	town._grocery_action(product)
	check(town.view == Town.View.FOLLOW and town.selected == town.residents[1],"the view follows the shopper")
	for frame in 2400:
		await physics_frame
		if town.wardrobe.get_value("tutorial","first_checkout","") == grocery_id:
			break
	town.set_view(Town.View.TOWN)
	await settle()
	check(hud.intro_title.text == "First customer served" and hud.intro_instruction.text.contains("refill their fridges"),
		"a completed checkout explains how farm deliveries and café shopping are linked")
	town.free()

	town = open_town(profile,false)
	await settle()
	hud = town.hud
	check(hud.intro_panel.visible and hud.intro_button.text == "Start playing","resuming an unfinished tutorial restores the final card")
	click(hud.intro_button.get_global_rect().get_center())
	await settle()
	check(not hud.intro_panel.visible and hud.makeup_prompt.visible,"finishing the tutorial restores the town prompt")
	town.free()
	town = open_town(profile,false)
	await settle()
	check(not town.hud.intro_panel.visible and town.editor.structures.has(grocery_id),
		"completed cities keep the grocery and do not repeat the tutorial")
	town.free()

	var skip_profile := profile.path_join("skip")
	town = open_town(skip_profile,true)
	await settle()
	tap(town.hud.intro_button.get_global_rect().get_center())
	await settle()
	check(not town.hud.intro_panel.visible and town.editor.structures.size() == 1,
		"Skip tutorial leaves the player in the starter town")
	town.free()
	town = open_town(skip_profile,false)
	await settle()
	check(not town.hud.intro_panel.visible,"a skipped tutorial stays dismissed")
	town.free()

	for folder: String in [skip_profile,profile]:
		for file: String in ["plots.cfg","home.cfg","wardrobe.cfg"]:
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	if failures == 0:
		print("PASS building intro")
	quit(failures)
