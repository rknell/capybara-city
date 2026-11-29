extends SceneTree

const Town = preload("res://scripts/town.gd")
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL ",detail)

func tap(at: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		root.push_input(event,true)

func run() -> void:
	var town := Town.new()
	var path := "user://creator-test-%s.cfg" % OS.get_process_id()
	town.wardrobe_save_path = path
	town.home.path = path+".home"
	town.editor.path = path+".plot"
	root.add_child(town)
	await process_frame
	await process_frame
	town.hud.creator_name.text_submitted.emit("Maple")
	check(not town.hud.creator.visible and town.residents.size() == 3 and not FileAccess.file_exists(path),
		"an empty island has no creator and cannot add a resident")
	town.editor.home_template(Vector2i(1,1))
	var first_bed_key: Vector4i = town.editor.pieces.keys().filter(func(key): return town.editor.pieces[key][0] == "Bed")[0]
	town._open_bed_picker(first_bed_key)
	check(not town.hud.bed_create_button.is_visible_in_tree() and not town.hud.bed_status.text.is_empty(),
		"a furnished home without road access explains why the bed is unavailable")
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(-25,7)))
	town.editor.extend_road(town.editor.center(Vector2i(24,7)))
	town.editor.commit()
	town.editor.home_template(Vector2i(7,1))
	check(town.home.free_beds().size() == 2,"both homes have a free bed")
	var other_bed: String = town.home.free_beds()[0]
	var bed_id: String = town.home.free_beds()[1]
	var bed_key: Vector4i = town.home.bed_plot(bed_id).bed_locations[bed_id]
	await open_creator(town,bed_key)
	check(town.hud.creator.visible and not town.hud.confirm_creation.disabled
		and town.hud.creator_home.text.ends_with("%d, %d" % [bed_key.y,bed_key.z]),"the free bed opens the creator and identifies the chosen bed")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape,true)
	town.hud.creator_name.text_submitted.emit("Maple")
	check(not town.hud.creator.visible and town.home.bed_owner(bed_id) == null and town.residents.size() == 3,
		"canceling leaves the chosen bed free")
	await open_creator(town,bed_key)
	town.editor.demolish(bed_key)
	town.hud.creator_name.text = "Maple"
	town.hud.creator_name.text_submitted.emit("Maple")
	check(town.residents.size() == 3 and town.home.free_beds() == [other_bed] and town.hud.confirm_creation.disabled,
		"submission rejects a removed bed even if another bed is free")
	town.hud.creator.hide()
	town.editor.undo()
	town._build_action("Build")
	await open_creator(town,bed_key)
	await process_frame
	await process_frame
	check(town.hud.creator_model.coat_color == "ecc38e" and not town.hud.creator_model.is_child,"preview starts with the default look")
	var random_button := town.hud.random_name_button.get_global_rect().get_center()
	tap(random_button)
	var first_suggestion := town.hud.creator_name.text
	tap(random_button)
	var next_suggestion := town.hud.creator_name.text
	check(not first_suggestion.is_empty() and not next_suggestion.is_empty() and first_suggestion != next_suggestion,"random name fills the editable field with a fresh suggestion")
	check(not town.residents.any(func(member): return member.resident_name.nocasecmp_to(next_suggestion) == 0),"random suggestion is available")
	town.hud.creator_name.text = " pIP "
	tap(town.hud.confirm_creation.get_global_rect().get_center())
	check(town.residents.size() == 3 and not town.hud.creator_error.text.is_empty(),"reject duplicate name")
	town.hud.creator_name.text = "  Maple  "
	var coat_button := town.hud.creation_buttons[0]
	for coat: String in ["Warm brown", "Cream", "Chestnut", "Cocoa", "Ash grey", "Charcoal", "Honey"]:
		tap(coat_button.get_global_rect().get_center())
		check(coat_button.text.begins_with(coat) and town.hud.creator_model.coat_color == town.Resident.COATS[coat],
			"creator previews %s" % coat)
	for step in 5:
		tap(coat_button.get_global_rect().get_center())
	for button in town.hud.creation_buttons.slice(1):
		tap(button.get_global_rect().get_center())
	var beanie := Town.Resident.extra_choices().find("Frog beanie")
	var extra_button := town.hud.creation_buttons[2]
	for step in range(1, town.hud._creation_choices(2).find("Frog beanie")):
		tap(extra_button.get_global_rect().get_center())
	var preview := town.hud.creator_model
	check(preview.coat_color == "a5afb4" and preview.clothes == 1 and preview.extra == beanie and preview.is_child
		and preview.accessory_mesh.get_child_count() > 0,"each appearance choice updates the child preview before Create")
	var clothes_button := town.hud.creation_buttons[1]
	var default_clothes := Town.Resident.default_clothes()
	var new_outfits := default_clothes.slice(6)
	check(new_outfits.size() == 20, "the creator has twenty additional default outfits")
	for label: String in default_clothes.slice(2):
		tap(clothes_button.get_global_rect().get_center())
		preview = town.hud.creator_model
		check(clothes_button.text.begins_with(label) and preview.outfit_name.begins_with(label)
			and preview.clothing_mesh.get_child_count() > 0, "the creator fits and previews " + label)
	for step in 2:
		tap(clothes_button.get_global_rect().get_center())
	town.wardrobe_save_path = path.path_join("missing-folder/wardrobe.cfg")
	tap(town.hud.confirm_creation.get_global_rect().get_center())
	var home_save := ConfigFile.new()
	check(town.residents.size() == 3 and bed_id in town.home.free_beds()
		and home_save.load(town.home.path) == OK and home_save.get_value("home","beds").is_empty(),
		"a failed wardrobe save leaves the resident unpublished and the bed available")
	town.wardrobe_save_path = path
	tap(town.hud.confirm_creation.get_global_rect().get_center())
	check(town.residents.size() == 4 and town.view == Town.View.DRESS and not town.building,
		"creating from a bed in Build opens the wardrobe")
	if town.residents.size() == 4:
		var maple := town.residents[3]
		check(maple.resident_name == "Maple" and maple.clothes == 1 and maple.extra == beanie and maple.coat_color == "a5afb4" and maple.is_child,"custom name and previewed appearance applied")
		check(town.home.bed_owner(bed_id) == maple and town.home.has_reachable_bed(maple),"creation reserves the bed and moves the capybara in")
		town._create_resident(bed_id,"Peaches","ecc38e",0,0)
		check(town.residents.size() == 4 and town.home.free_beds() == [other_bed],"creation never substitutes a different free bed")
		await process_frame
		tap(town.hud.wardrobe_categories["Coat"].get_global_rect().get_center())
		await process_frame
		var coat_cards: Array = town.hud.wardrobe_cards["Coat"]
		check(coat_cards[5].button_pressed and coat_cards[5].icon != null,"wardrobe shows the current coat with a preview")
		town.wardrobe_save_path = path.path_join("missing-folder/wardrobe.cfg")
		tap(coat_cards[3].get_global_rect().get_center())
		check(maple.coat_color == "a5afb4" and coat_cards[5].button_pressed and not coat_cards[3].button_pressed
			and not town.hud.wardrobe_error.text.is_empty(),"failed coat save keeps the equipped coat and explains the error")
		town.wardrobe_save_path = path
		var clothes_mesh := maple.clothing_mesh
		tap(town.hud.wardrobe_arrows[1].get_global_rect().get_center())
		await process_frame
		tap(coat_cards[6].get_global_rect().get_center())
		check(maple.coat_color == "5c555d" and maple.coat_material.get_shader_parameter("coat_color") == Color("5c555d")
			and coat_cards[6].button_pressed and maple.clothing_mesh == clothes_mesh and maple.extra == beanie
			and town.hud.resident_coat_icons[3].self_modulate == Color("5c555d") and town.hud.wardrobe_error.text.is_empty(),
			"changing an existing resident's coat updates the model and roster and keeps their clothes and extra")
		tap(town.hud.wardrobe_categories["Clothes"].get_global_rect().get_center())
		var clothes_cards: Array = town.hud.wardrobe_cards["Clothes"]
		for page in 4:
			tap(town.hud.wardrobe_arrows[1].get_global_rect().get_center())
			await process_frame
		var final_card: Button = clothes_cards.back()
		var final_outfit := Town.Resident.CLOTHES.find(new_outfits.back())
		check(final_card.is_visible_in_tree() and final_card.icon != null, "the final clothes page previews the last new outfit")
		tap(final_card.get_global_rect().get_center())
		check(maple.clothes == final_outfit and final_card.button_pressed and maple.extra == beanie,
			"a wardrobe card equips the new outfit and keeps the extra")
		var boba_hat := Town.Resident.extra_choices().find("Boba tea hat")
		town._wear_selected(true,boba_hat)
		var id := maple.resident_id
		town.set_view(Town.View.TOWN)
		town._open_bed_picker(bed_key)
		check(not town.hud.bed_create_button.is_visible_in_tree() and town.hud.bed_options.visible,
			"an occupied bed keeps the existing assignment options")
		town.free()

		var reloaded := Town.new()
		reloaded.wardrobe_save_path = path
		reloaded.home.path = path+".home"
		reloaded.editor.path = path+".plot"
		root.add_child(reloaded)
		check(reloaded.residents.size() == 4,"custom resident reloads")
		if reloaded.residents.size() == 4:
			var restored := reloaded.residents[3]
			check(restored.resident_id == id and restored.resident_name == "Maple" and restored.clothes == final_outfit
				and restored.extra == boba_hat and restored.coat_color == "5c555d","stable ID and edited appearance reload")
			check(reloaded.home.bed_owner(bed_id) == restored,"bed assignment reloads for custom resident")
		for x in [-23,-17,-11,-5,13,19]:
			reloaded.editor.home_template(Vector2i(x,1))
		for label in ["Peaches","Poppy","Biscuit","Honey","Mochi","Wren","Sandy"]:
			reloaded._create_resident(reloaded.home.free_beds()[0],label,"ecc38e",0,0)
		reloaded.set_view(Town.View.TOWN)
		reloaded.select_index(0)
		await process_frame
		await process_frame
		tap(reloaded.hud.residents_button.get_global_rect().get_center())
		await process_frame
		await process_frame
		var scroll := reloaded.hud.residents_scroll
		var first: Button = reloaded.hud.names.front()
		var last: Button = reloaded.hud.names.back()
		var clipped_at := last.get_global_rect().get_center()
		check(reloaded.hud.names.size() == 11 and reloaded.hud.names.all(func(row): return row.is_visible_in_tree()),
			"all residents have rows in the open list")
		check(not scroll.get_global_rect().has_point(clipped_at) and reloaded.hud.button_at(clipped_at) != last,
			"rows outside the scroll area cannot be tapped")
		var wheel := InputEventMouseButton.new()
		wheel.position = first.get_global_rect().get_center()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		root.push_input(wheel,true)
		check(scroll.scroll_vertical > 0,"mouse wheel scrolls over a resident row")
		scroll.scroll_vertical = 0
		await process_frame
		var press := InputEventScreenTouch.new()
		press.position = scroll.get_global_rect().get_center()
		press.pressed = true
		root.push_input(press,true)
		var swipe := InputEventScreenDrag.new()
		swipe.relative = Vector2(0,-scroll.size.y)
		swipe.position = press.position + swipe.relative
		root.push_input(swipe,true)
		var release := InputEventScreenTouch.new()
		release.position = swipe.position
		root.push_input(release,true)
		await process_frame
		check(scroll.scroll_vertical > 0 and reloaded.selected == reloaded.residents[0],
			"touch swipe scrolls without selecting a row")
		check(scroll.get_global_rect().has_point(last.get_global_rect().get_center()),"the final resident scrolls into view")
		tap(last.get_global_rect().get_center())
		check(reloaded.selected == reloaded.residents.back() and reloaded.hud.card.visible,
			"tapping the last resident opens their stats")
		reloaded.hud.show_residents(false)
		scroll.scroll_vertical = 0
		tap(reloaded.hud.residents_button.get_global_rect().get_center())
		await process_frame
		await process_frame
		check(scroll.get_global_rect().has_point(last.get_global_rect().get_center()),
			"reopening the list reveals the selected resident")
	for file in [path,path+".home",path+".plot"]:
		DirAccess.remove_absolute(file)
	print("Creator failures: ",failed)
	quit(int(failed != 0))

func open_creator(town: Town, bed: Vector4i) -> void:
	town._open_bed_picker(bed)
	await process_frame
	await process_frame
	tap(town.hud.bed_create_button.get_global_rect().get_center())
	await process_frame
	await process_frame
