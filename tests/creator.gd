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
	check(not shows_assignment_hint(town,first_bed_key),"an unreachable bed hides the assignment hint")
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(-25,7)))
	town.editor.extend_road(town.editor.center(Vector2i(24,7)))
	town.editor.commit()
	town.editor.home_template(Vector2i(7,1))
	check(town.home.free_beds().size() == 2,"both homes have a free bed")
	var other_bed: String = town.home.free_beds()[0]
	var bed_id: String = town.home.free_beds()[1]
	var bed_key: Vector4i = town.home.bed_plot(bed_id).bed_locations[bed_id]
	var other_key: Vector4i = town.home.bed_plot(other_bed).bed_locations[other_bed]
	check(shows_assignment_hint(town,bed_key) and shows_assignment_hint(town,other_key),
		"both assignable beds show the capybara plus hint")
	await open_creator(town,bed_key)
	check(town.hud.creator.visible and not town.hud.confirm_creation.disabled
		and town.hud.creator_home.text.ends_with("%d, %d" % [bed_key.y,bed_key.z]),"the free bed opens the creator and identifies the chosen bed")
	town.hud.creator_categories["Fur"].pressed.emit()
	town.hud.creator_pattern_button.pressed.emit()
	await process_frame
	var sun_button := town.hud.creator_pattern_buttons[Town.Resident.NEON_SUN_FUR]
	town.hud.creator_scroll.ensure_control_visible(sun_button)
	await process_frame
	tap(sun_button.get_global_rect().get_center())
	var sun := town.hud.creator_model
	check(sun_button.text == "Neon Sun" and sun.fur_pattern == Town.Resident.NEON_SUN_FUR
		and town.hud.creator_fur_slots[2].is_visible_in_tree()
		and town.hud.creator_view.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE,
		"Neon Sun previews continuously and exposes both colour accents")
	check(sun.coat_color == Town.Resident.COATS["Honey"]
		and sun.fur_accents == PackedColorArray(Town.Resident.NEON_SUN_ACCENTS),
		"Neon Sun keeps the base coat and starts with its warm palette")
	town.hud.creator_fur_slots[2].pressed.emit()
	town.hud.creator_fur_presets["Chestnut"].pressed.emit()
	var sun_accents := PackedColorArray([Town.Resident.NEON_SUN_ACCENTS[0], Color(Town.Resident.COATS["Chestnut"])])
	town.hud.creator_pattern_buttons[Town.Resident.ELECTRIC_FUR].pressed.emit()
	check(sun.fur_accents == PackedColorArray(Town.Resident.DEFAULT_FUR_ACCENTS),
		"switching from Neon Sun restores the other patterns' palette")
	sun_button.pressed.emit()
	check(sun.fur_accents == sun_accents, "returning to Neon Sun keeps the edited sun palette")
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
	var resident := town.residents[2]
	var original_name := resident.resident_name
	resident.resident_name = "mApLe"
	await open_creator(town,bed_key)
	await process_frame
	await process_frame
	check(town.hud.creator_model.coat_color == "ecc38e" and not town.hud.creator_model.is_child,"preview starts with the default look")
	var random_button := town.hud.random_name_button.get_global_rect().get_center()
	var unavailable := ["maple"]
	for index in Town.HUD.CREATOR_NAMES.size() + 2:
		tap(random_button)
		var suggestion := town.hud.creator_name.text
		check(not suggestion.is_empty() and suggestion.to_lower() not in unavailable,"each random capybara name is available and new")
		check((suggestion in Town.HUD.CREATOR_NAMES) == (index < Town.HUD.CREATOR_NAMES.size() - 1),
			"random names use the remaining base names before adding a suffix")
		unavailable.append(suggestion.to_lower())
	resident.resident_name = original_name
	town.hud.creator_name.text = " pIP "
	tap(town.hud.confirm_creation.get_global_rect().get_center())
	check(town.residents.size() == 3 and not town.hud.creator_error.text.is_empty(),"reject duplicate name")
	town.hud.creator_name.text = "  Maple  "
	var creator_clothes: Array = town.hud.creator_cards["Clothes"]
	var default_clothes := Town.Resident.default_clothes()
	check("Blossom cardigan" in default_clothes and creator_clothes.size() == default_clothes.size(),
		"the creator grid contains every default outfit")
	var labels := creator_clothes.map(func(card): return card.text)
	for styles: Dictionary in Town.Resident.Wardrobe.WORKWEAR.values():
		for label: String in styles:
			check(labels.count(label) == 1,"one Clothes card for " + label)
	for label: String in Town.Resident.LEGACY_CLOTHES.slice(1, Town.Resident.CHRISTMAS_JUMPER):
		check(labels.count(label) == 1,"one Clothes card for " + label)
	for label: String in Town.Resident.Wardrobe.FORMAL:
		check(labels.count(label) == 1,"one Clothes card for " + label)
	var first_retired := Town.Resident.CLOTHES.find("Forest cape") + 1
	for index in range(first_retired,first_retired+8):
		town.hud.creator_model.wear(false,index)
		check(town.hud.creator_model.clothes == 0,"retired clothing slots equip None")
	check("" not in labels and Town.Resident.CLOTHES[first_retired+8] == "Floppy puppy onesie",
		"retired slots stay hidden and later saved outfits keep their indices")
	for label: String in Town.Resident.Wardrobe.ANIMAL_SUITS:
		check(labels.count(label) == 1,"one animal onesie card for " + label)
		var model := town.hud.creator_model
		model.wear(false,Town.Resident.CLOTHES.find(label))
		await process_frame
		check(model.head_space.get_node_or_null("AnimalHood") != null and not model.ears[0].visible,
			label + " mounts its hood on the animated head")
		if label in ["Floppy puppy onesie","Lop-eared bunny onesie"]:
			check(model.floppy_ears.size() == 2,label + " has two ear hinges")
			var start := model.position
			for mode in ["walking","seated on the bus","on the e-scooter"]:
				model.sitting = mode == "seated on the bus"
				model.riding_scooter = mode == "on the e-scooter"
				for step in 10:
					model.position.x += model.WALK_SPEED / 60.0
					await physics_frame
				for hinge in model.floppy_ears:
					check(hinge.rotation.length() > .05,label + " ears swing while " + mode)
				for step in 40:
					await physics_frame
				for hinge in model.floppy_ears:
					check(hinge.rotation.length() < .001,label + " ears settle at rest")
			model.sitting = false
			model.riding_scooter = false
			model.position = start
		model.wear(false,0)
		check(model.floppy_ears.is_empty(),"removing the hood clears the ear hinges")
		await process_frame
		check(model.head_space.get_node_or_null("AnimalHood") == null and model.ears[0].visible,
			"changing out of " + label + " removes the hood and restores the ears")
	var scroll_area := town.hud.creator_scroll
	var final_creator_card: Button = creator_clothes.back()
	var final_outfit := Town.Resident.CLOTHES.find(final_creator_card.text)
	var clipped_card_at := final_creator_card.get_global_rect().get_center()
	check(not scroll_area.get_global_rect().has_point(clipped_card_at) and town.hud.button_at(clipped_card_at) != final_creator_card,
		"clipped creator cards cannot be tapped")
	var press_scroll := InputEventScreenTouch.new()
	press_scroll.position = creator_clothes[0].get_global_rect().get_center()
	press_scroll.pressed = true
	root.push_input(press_scroll,true)
	var swipe_catalog := InputEventScreenDrag.new()
	swipe_catalog.relative = Vector2(0,-scroll_area.get_v_scroll_bar().max_value)
	swipe_catalog.position = press_scroll.position + swipe_catalog.relative
	root.push_input(swipe_catalog,true)
	var release_scroll := InputEventScreenTouch.new()
	release_scroll.position = swipe_catalog.position
	root.push_input(release_scroll,true)
	await process_frame
	check(scroll_area.scroll_vertical > 0 and town.hud.creator_model.clothes == 0
		and scroll_area.get_global_rect().has_point(final_creator_card.get_global_rect().get_center()),
		"swiping reveals later outfits without selecting one")
	for frame in 120:
		if final_creator_card.icon != null:
			break
		await process_frame
	tap(final_creator_card.get_global_rect().get_center())
	check(final_creator_card.button_pressed and final_creator_card.icon != null
		and town.hud.creator_model.clothes == final_outfit
		and town.hud.creator_model.clothing_mesh.get_child_count() > 0,
		"a late outfit card has a thumbnail and updates the live preview")
	town.hud.creator_categories["Capes"].pressed.emit()
	var cape_cards: Array = town.hud.creator_cards["Capes"]
	cape_cards[2].pressed.emit()
	check(town.hud.creator_model.clothes == final_outfit and town.hud.creator_model.cape == 2
		and town.hud.creator_model.clothing_mesh.has_node("CapeFabric"),"a cape layers over the selected outfit")
	cape_cards[0].pressed.emit()
	check(town.hud.creator_model.clothes == final_outfit and not town.hud.creator_model.clothing_mesh.has_node("CapeFabric"),
		"removing a cape keeps the outfit")
	cape_cards[2].pressed.emit()
	tap(town.hud.creator_categories["Fur"].get_global_rect().get_center())
	await process_frame
	var cocoa := Town.Resident.COATS["Cocoa"] as String
	var cocoa_chip := town.hud.creator_fur_presets["Cocoa"]
	tap(cocoa_chip.get_global_rect().get_center())
	check(town.hud.creator_model.coat_color == cocoa and cocoa_chip.button_pressed and town.hud.recent_fur.is_empty(),
		"fur presets apply exactly and an unsaved choice does not enter recents")
	var sliders: Dictionary = town.hud.creator_sliders
	var custom_fur := Color.from_hsv(.6,.35,.7).to_html(false)
	sliders["Saturation"].value = .35
	sliders["Brightness"].value = .7
	var hue_rect: Rect2 = sliders["Hue"].get_global_rect()
	tap(hue_rect.position + hue_rect.size * Vector2(.6,.5))
	check(town.hud.creator_model.coat_color == custom_fur and town.hud.creator_fur_swatch.color.to_html(false) == custom_fur,
		"the fur sliders update the swatch and model")
	var pattern_button := town.hud.creator_pattern_button
	var patterns := town.hud.creator_pattern_buttons
	var fur_slots := town.hud.creator_fur_slots
	check(patterns.size() == Town.Resident.FUR_PATTERNS.size() and not fur_slots[0].is_visible_in_tree(),
		"the menu includes every fur pattern and Solid uses one colour")
	tap(pattern_button.get_global_rect().get_center())
	await process_frame
	tap(patterns[1].get_global_rect().get_center())
	check(town.hud.creator_model.fur_pattern == 1 and fur_slots[1].is_visible_in_tree()
		and not fur_slots[2].is_visible_in_tree(), "Tiger stripes exposes two colours")
	tap(pattern_button.get_global_rect().get_center())
	await process_frame
	tap(patterns[2].get_global_rect().get_center())
	await process_frame
	check(town.hud.creator_model.fur_pattern == 2 and fur_slots[2].is_visible_in_tree(),
		"Leopard rosettes exposes a third colour")
	tap(fur_slots[1].get_global_rect().get_center())
	tap(town.hud.creator_fur_presets["Ash grey"].get_global_rect().get_center())
	tap(fur_slots[2].get_global_rect().get_center())
	sliders["Hue"].value = .37
	sliders["Saturation"].value = .58
	var custom_accents := PackedColorArray([Color(Town.Resident.COATS["Ash grey"]), town.hud.creator_fur_swatch.color])
	var recent_accents := PackedStringArray([custom_accents[1].to_html(false),custom_accents[0].to_html(false)])
	check(town.hud.creator_model.coat_color == custom_fur and town.hud.creator_model.fur_accents == custom_accents
		and custom_accents[1] != Town.Resident.DEFAULT_FUR_ACCENTS[1], "each colour edits independently in the live preview")
	tap(town.hud.creator_categories["Body"].get_global_rect().get_center())
	await process_frame
	tap(town.hud.creator_cards["Body"][1].get_global_rect().get_center())
	sliders["Width"].value = 1.12
	var height_rect: Rect2 = sliders["Height"].get_global_rect()
	press_scroll.position = height_rect.get_center()
	root.push_input(press_scroll,true)
	swipe_catalog.relative = Vector2(height_rect.size.x,0)
	swipe_catalog.position = press_scroll.position + swipe_catalog.relative
	root.push_input(swipe_catalog,true)
	release_scroll.position = swipe_catalog.position
	root.push_input(release_scroll,true)
	var custom_shape := Vector2(1.12,Town.Resident.BODY_SHAPE_MAX)
	check(town.hud.creator_model.body_shape.is_equal_approx(custom_shape)
		and scroll_area.scroll_vertical == 0,"dragging a body slider updates the model without scrolling")
	tap(town.hud.creator_categories["Extras"].get_global_rect().get_center())
	await process_frame
	var beanie := Town.Resident.extra_choices().find("Frog beanie")
	var beanie_card: Button = town.hud.creator_cards["Extras"].filter(func(choice): return choice.get_meta("choice_index") == beanie)[0]
	scroll_area.ensure_control_visible(beanie_card)
	await process_frame
	tap(beanie_card.get_global_rect().get_center())
	tap(town.hud.creator_categories["Clothes"].get_global_rect().get_center())
	await process_frame
	check(final_creator_card.button_pressed and scroll_area.scroll_vertical == 0,"returning to Clothes keeps the selected card")
	tap(creator_clothes[1].get_global_rect().get_center())
	var preview := town.hud.creator_model
	check(preview.coat_color == custom_fur and preview.fur_pattern == 2 and preview.fur_accents == custom_accents
		and preview.body_shape.is_equal_approx(custom_shape)
		and preview.visual.scale.is_equal_approx(Vector3(custom_shape.x,custom_shape.y,custom_shape.x)*.77)
		and preview.clothes == 1 and preview.extra == beanie and preview.is_child
		and preview.accessory_mesh.get_child_count() > 0,"all selected appearance choices combine in the child preview")
	tap(town.hud.creator_categories["Expression"].get_global_rect().get_center())
	await process_frame
	tap(town.hud.creator_cards["Expression"][1].get_global_rect().get_center())
	var shoes := Town.Resident.Shoes
	var shoe_cards: Array = town.hud.creator_cards["Shoes"]
	tap(town.hud.creator_categories["Shoes"].get_global_rect().get_center())
	await process_frame
	tap(shoe_cards[shoes.CROCS].get_global_rect().get_center())
	await process_frame
	tap(town.hud.creator_charm_buttons[2].get_global_rect().get_center())
	tap(town.hud.creator_charm_slots[2].get_global_rect().get_center())
	tap(town.hud.creator_charm_buttons[5].get_global_rect().get_center())
	var croc_charms := Vector3i(2,0,5)
	check(shoe_cards.size() == 19 and town.hud.creator_charm_options.is_visible_in_tree()
		and town.hud.creator_model.shoes == shoes.CROCS and town.hud.creator_model.croc_charms == croc_charms,
		"the Shoes tab previews three configurable charm positions on Crocs")
	for mount in town.hud.creator_model.shoe_mounts:
		check(mount.get_parent().get_parent() in town.hud.creator_model.legs
			and mount.has_node("Daisy") and mount.has_node("Frog"),
			"both animated feet show the selected Croc charms")
	town.wardrobe_save_path = path.path_join("missing-folder/wardrobe.cfg")
	tap(town.hud.confirm_creation.get_global_rect().get_center())
	var home_save := ConfigFile.new()
	check(town.residents.size() == 3 and bed_id in town.home.free_beds()
		and town.hud.recent_fur.is_empty()
		and home_save.load(town.home.path) == OK and home_save.get_value("home","beds").is_empty(),
		"a failed wardrobe save leaves the resident unpublished and the bed available")
	town.wardrobe_save_path = path
	tap(town.hud.confirm_creation.get_global_rect().get_center())
	check(town.residents.size() == 4 and town.view == Town.View.TOWN and not town.building and not town.hud.creator.visible,
		"creating from a bed in Build returns to town without reopening the editor")
	if town.residents.size() == 4:
		var maple := town.residents[3]
		check(maple.resident_name == "Maple" and maple.clothes == 1 and maple.extra == beanie
			and maple.coat_color == custom_fur and maple.body_shape.is_equal_approx(custom_shape) and maple.is_child,
			"custom name and previewed appearance applied")
		check(maple.fur_pattern == 2 and maple.fur_accents == custom_accents and town.residents[0].fur_pattern == 0,
			"creation applies the pattern and both accents, and older residents default to Solid")
		check(maple.shoes == shoes.CROCS and maple.croc_charms == croc_charms
			and town.residents[0].shoes == shoes.BARE,"creation saves footwear and older residents default to bare paws")
		maple.wear_swimsuit(true)
		check(not maple.shoe_mounts[0].visible and maple.shoes == shoes.CROCS,"swimwear temporarily hides the shoes")
		maple.wear_swimsuit(false)
		check(maple.shoe_mounts[0].visible,"the selected shoes return after swimming")
		check(town.home.bed_owner(bed_id) == maple and town.home.has_reachable_bed(maple),"creation reserves the bed and moves the capybara in")
		check(not shows_assignment_hint(town,bed_key) and shows_assignment_hint(town,other_key),
			"creating a capybara hides the hint on the newly assigned bed")
		town._create_resident(bed_id,"Peaches","ecc38e",0,0)
		check(town.residents.size() == 4 and town.home.free_beds() == [other_bed],"creation never substitutes a different free bed")
		town.set_view(Town.View.DRESS)
		check(town.hud.creator.visible and town.hud.creator_model.coat_color == custom_fur and town.hud.creator_model.expression == 1
			and town.hud.creator_model.fur_pattern == 2 and town.hud.creator_model.fur_accents == custom_accents
			and town.hud.creator_model.body_shape.is_equal_approx(custom_shape) and not town.hud.creator_name.is_visible_in_tree(),
			"Dress opens the same editor populated with the new resident")
		town.hud.creator_categories["Shoes"].pressed.emit()
		shoe_cards[shoes.BARE].pressed.emit()
		check(not town.hud.creator_charm_options.visible and town.hud.creator_model.shoes == shoes.BARE
			and maple.shoes == shoes.CROCS,"changing shoes in a draft leaves the resident wearing their saved pair")
		await process_frame
		tap(town.hud.creator_categories["Fur"].get_global_rect().get_center())
		await process_frame
		sliders["Saturation"].value = .9
		patterns[1].pressed.emit()
		fur_slots[1].pressed.emit()
		cocoa_chip.pressed.emit()
		town.wardrobe_save_path = path.path_join("missing-folder/wardrobe.cfg")
		tap(town.hud.done.get_global_rect().get_center())
		check(maple.coat_color == custom_fur and town.hud.creator_model.coat_color != custom_fur
			and town.wardrobe.get_value(maple.resident_id,"coat") == custom_fur
			and maple.fur_pattern == 2 and maple.fur_accents == custom_accents
			and town.wardrobe.get_value(maple.resident_id,"fur_pattern") == 2
			and town.wardrobe.get_value(maple.resident_id,"fur_accents") == custom_accents
			and town.hud.recent_fur == PackedStringArray([custom_fur]) + recent_accents
			and town.hud.creator.visible and not town.hud.creator_error.text.is_empty(),
			"a failed save keeps the resident unchanged and leaves the draft open")
		town.wardrobe_save_path = path
		root.push_input(escape,true)
		check(not town.hud.creator.visible and maple.coat_color == custom_fur and town.view == Town.View.TOWN,
			"Escape discards the draft and returns to the previous view")
		town.set_view(Town.View.DRESS)
		await process_frame
		await process_frame
		var workwear_card: Button = creator_clothes.filter(func(card): return card.text == "Lilac clinic coat")[0]
		workwear_card.pressed.emit()
		check(town.hud.creator_model.outfit_name.begins_with("Lilac clinic coat")
			and town.hud.creator_model.clothing_mesh.get_child_count() > 0 and maple.clothes == 1,
			"an unassigned resident can preview a workwear variant from Clothes")
		scroll_area.ensure_control_visible(final_creator_card)
		await process_frame
		tap(final_creator_card.get_global_rect().get_center())
		check(town.hud.creator_model.clothes == final_outfit and final_creator_card.button_pressed
			and town.hud.creator_model.extra == beanie and maple.clothes == 1,
			"a Dress card previews the new outfit and keeps the extra until saved")
		var boba_hat := Town.Resident.extra_choices().find("Boba tea hat")
		tap(town.hud.creator_categories["Extras"].get_global_rect().get_center())
		await process_frame
		await process_frame
		var boba_card: Button = town.hud.creator_cards["Extras"].filter(func(choice): return choice.get_meta("choice_index") == boba_hat)[0]
		scroll_area.ensure_control_visible(boba_card)
		await process_frame
		tap(boba_card.get_global_rect().get_center())
		town.hud.creator_categories["Shoes"].pressed.emit()
		shoe_cards[shoes.GUMBOOTS].pressed.emit()
		tap(town.hud.done.get_global_rect().get_center())
		check(maple.clothes == final_outfit and maple.extra == boba_hat and maple.coat_color == custom_fur
			and maple.shoes == shoes.GUMBOOTS and maple.croc_charms == croc_charms
			and not town.hud.creator.visible,"Save changes applies the outfit and keeps the Croc charms for later")
		town.set_view(Town.View.DRESS)
		town.hud.creator_categories["Fur"].pressed.emit()
		cocoa_chip.pressed.emit()
		town.hud.done.pressed.emit()
		check(town.hud.recent_fur == PackedStringArray([cocoa,custom_fur]) + recent_accents,
			"a saved preset goes to the front of recents")
		town.set_view(Town.View.DRESS)
		town.hud.creator_categories["Fur"].pressed.emit()
		await process_frame
		tap(town.hud.creator_recent_buttons[1].get_global_rect().get_center())
		tap(town.hud.done.get_global_rect().get_center())
		check(maple.coat_color == custom_fur and town.hud.recent_fur == PackedStringArray([custom_fur,cocoa]) + recent_accents,
			"choosing a recent colour reuses it and moves it to the front without duplication")
		var portrait := town.hud.resident_portrait(maple)
		town.set_view(Town.View.DRESS)
		town.hud.creator_categories["Fur"].pressed.emit()
		pattern_button.pressed.emit()
		await process_frame
		var electric := Town.Resident.ELECTRIC_FUR
		check(patterns[electric].text == "Electric", "the Electric wardrobe index matches its button")
		scroll_area.ensure_control_visible(patterns[electric])
		await process_frame
		tap(patterns[electric].get_global_rect().get_center())
		check(town.hud.creator_model.fur_pattern == electric and fur_slots[2].is_visible_in_tree()
			and town.hud.creator_view.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE,
			"Electric previews animated lightning and exposes both accent colours")
		town.hud.done.pressed.emit()
		check(maple.fur_pattern == electric and maple.fur_accents == custom_accents and town.hud.resident_portrait(maple) != portrait,
			"a pattern-only edit saves and refreshes the portrait")
		town.set_view(Town.View.DRESS)
		town.hud.creator_categories["Fur"].pressed.emit()
		fur_slots[1].pressed.emit()
		cocoa_chip.pressed.emit()
		town.hud.done.pressed.emit()
		custom_accents[0] = Color(cocoa)
		check(maple.fur_pattern == electric and maple.coat_color == custom_fur and maple.fur_accents == custom_accents,
			"an accent-only edit saves and keeps the other colours")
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
		check(not shows_assignment_hint(reloaded,bed_key) and shows_assignment_hint(reloaded,other_key),
			"bed assignment hints reflect saved owners")
		check(reloaded.hud.recent_fur == PackedStringArray([cocoa,custom_fur]) + recent_accents,
			"recent fur colours survive reopening the town")
		if reloaded.residents.size() == 4:
			var restored := reloaded.residents[3]
			check(restored.resident_id == id and restored.resident_name == "Maple" and restored.clothes == final_outfit
				and restored.cape == 2 and restored.extra == boba_hat and restored.coat_color == custom_fur and restored.expression == 1
				and restored.body_shape.is_equal_approx(custom_shape),"stable ID, custom fur, body shape and edited outfit reload")
			check(restored.fur_pattern == electric and restored.fur_accents == custom_accents,
				"the Electric pattern and its palette survive reopening the town")
			check(restored.shoes == shoes.GUMBOOTS and restored.croc_charms == croc_charms
				and restored.shoe_mounts[0].get_child_count() > 0,"the chosen shoes and saved charm arrangement reload")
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

func shows_assignment_hint(town: Town, bed: Vector4i) -> bool:
	var hint := town.editor.nodes[bed].get_node_or_null("BedAssignmentHint") as Sprite3D
	return hint != null and hint.visible

func open_creator(town: Town, bed: Vector4i) -> void:
	town._open_bed_picker(bed)
	await process_frame
	await process_frame
	tap(town.hud.bed_create_button.get_global_rect().get_center())
	await process_frame
	await process_frame
