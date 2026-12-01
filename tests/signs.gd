extends SceneTree

const Town = preload("res://scripts/town.gd")
const TOWN = preload("res://scenes/town.tscn")
const Editor = preload("res://scripts/plot_editor.gd")
const Signs = Editor.EntranceSigns
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func click(at: Vector2, touch: bool) -> void:
	for pressed: bool in [true,false]:
		if touch:
			var event := InputEventScreenTouch.new()
			event.position = at
			event.pressed = pressed
			root.push_input(event,true)
		else:
			var event := InputEventMouseButton.new()
			event.position = at
			event.pressed = pressed
			event.button_index = MOUSE_BUTTON_LEFT
			root.push_input(event,true)

func press_key(keycode: Key, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.unicode = unicode
	event.pressed = true
	root.push_input(event,true)

func run() -> void:
	var town: Town = TOWN.instantiate()
	var prefix := "user://sign-test-%d" % OS.get_process_id()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	var editor := town.editor
	check(not town.hud.town_story_panel.visible,"a single-story town hides the story selector by default")
	var legacy_options: Array = Signs.options_by_venue[Town.Facilities.LEGACY_MALL]
	check(Signs.designs.size()-legacy_options.size() == (Town.Facilities.TYPES.size()+2)*3,
		"three designs per active venue, apartment block and fishing pond")
	check(Signs.placards.size() == Signs.designs.size(),"a placard for every freestanding design")
	for venue: String in Town.Facilities.TYPES.keys() + [Editor.APARTMENTS,Editor.Signs.FISHING_POND]:
		var options: Array = Signs.options_by_venue.get(venue,[])
		check(options.size() == 3,"three options for " + venue)
		for option: String in options:
			var model := Node3D.new()
			Signs.draw(model,option)
			var labels := model.find_children("*","Label3D",true,false)
			check(labels.size() == 2 and labels[0].text.replace("\n"," ").nocasecmp_to(venue) == 0
				and labels[1].text == labels[0].text,"venue name on both faces of " + option)
			model.free()
			var mounted := Node3D.new()
			var placard: String = option + Signs.PLACARD_SUFFIX
			var artwork: String = Signs.placards.get(placard,"")
			check(artwork == option,"placard uses the original design for " + option)
			Signs.draw(mounted,artwork,1)
			var mounted_labels := mounted.find_children("*","Label3D",true,false)
			check(mounted_labels.size() == 1 and mounted_labels[0].position.z < 0
				and is_equal_approx(mounted.get_child(0).position.y,.59),"single wall-mounted face with no posts for " + option)
			mounted.free()
		var silhouettes := {}
		for option: String in options:
			silhouettes[Signs.designs[option].shape] = true
		check(silhouettes.size() == 3,venue + " has three different silhouettes")
	for key: String in Signs.CUTS:
		var points := PackedVector2Array()
		var cut: Array = Signs.CUTS[key]
		for i in range(0,cut.size(),2):
			points.append(Vector2(cut[i],cut[i+1]))
		check(Geometry2D.triangulate_polygon(points).size() == (points.size()-2)*3,"closed board silhouette for " + key)

	var police_id := editor.structure_template(Vector2i(2,2),Town.Facilities.POLICE)
	var old_home := editor.structure_template(Vector2i(-8,2),Town.Facilities.HOME)
	var police: Array = Signs.options_by_venue[Town.Facilities.POLICE]
	var path_tile := Vector2i(4,5)
	var at := Vector2i(5,5)
	var sign_key := Vector4i(0,at.x,at.y,1)
	town.town_focus = editor.center(at)
	town.zoom = 7.0
	town._build_action("Build")
	town.use_structure(Town.Facilities.POLICE,police_id)
	town._build_action("Signs")
	await process_frame
	await process_frame
	check(police.all(func(option): return town.hud.choices[option].visible),"three police signs are visible in the catalogue")
	check(town.home.graph.structure_id(at).is_empty(),"the entrance tile beside the path is outside the station's footprint")
	town._build_action(police[0])
	editor.aim(editor.center(path_tile))
	check(editor.target == editor.NONE,"signs cannot cover the entrance path")
	editor.aim(editor.center(Vector2i(4,3)))
	check(editor.target == editor.NONE,"entrance signs cannot be placed indoors")
	var screen := town.camera.unproject_position(editor.center(at)+Vector3.UP*.06)
	town._build_action("Rotate")
	town._begin_build(screen)
	town._finish_placement(screen,false)
	check(editor.pieces.get(sign_key) == [police[0],1],"place a rotated freestanding sign beside an existing path from the build catalogue")
	if editor.nodes.has(sign_key):
		editor.tool = "Path"
		editor.aim(editor.center(at))
		check(editor.target == editor.NONE,"path painting also keeps the sign off the walkway")
		town._build_action(police[1])
		var front := town.camera.unproject_position(editor.nodes[sign_key].position+Vector3.UP*.80)
		town._begin_build(front)
		town._finish_placement(front,false)
		check(editor.pieces.get(sign_key) == [police[1],1],"swap entrance sign design in place")
		town._build_action("Undo")
		check(editor.pieces.get(sign_key) == [police[0],1],"undo restores previous entrance sign design")
		editor.grab(sign_key)
		editor.aim(editor.center(at+Vector2i.DOWN))
		editor.commit()
		var moved := sign_key+Vector4i(0,0,1,0)
		check(not editor.pieces.has(sign_key) and editor.pieces.get(moved) == [police[0],1],"move the sign along the entrance path")
		editor.undo()

	var wall := Vector4i(0,2,5,3)
	var placard_key := wall+Vector4i(0,0,0,2)
	var police_placard: String = police[0] + Signs.PLACARD_SUFFIX
	town.hud._filter_palette("Placards")
	check(town.hud.choices[police_placard].visible and not town.hud.choices[police[0]].visible,
		"the Placards filter selects the matching wall version")
	town._build_action(police_placard)
	screen = town.camera.unproject_position(editor.nodes[wall].position+Vector3(0,.56,.045))
	town._begin_build(screen)
	town._finish_placement(screen,false)
	check(editor.pieces.get(placard_key) == [police_placard,0] and editor.pieces.get(sign_key) == [police[0],1],
		"place a placard on the exterior wall alongside the freestanding version")
	editor.grab(placard_key)
	editor.rotate_in_place()
	check(editor.pieces.get(placard_key) == [police_placard,1],"rotate a placed placard to the other wall face")
	editor.undo()
	editor.demolish(placard_key)
	check(not editor.pieces.has(placard_key) and editor.pieces.has(wall),"removing wall decor preserves the perimeter")
	editor.undo()
	var second_wall := wall+Vector4i(0,1,0,0)
	editor.grab(placard_key)
	editor.aim_wall_decor(second_wall)
	editor.commit()
	check(not editor.pieces.has(placard_key) and editor.pieces.get(second_wall+Vector4i(0,0,0,2)) == [police_placard,0],
		"move the placard to another wall")
	editor.undo()
	town.set_build_story(1)
	check(police_placard in town.build_options("Signs") and police[0] not in town.build_options("Signs"),
		"placards are available upstairs")
	town.set_build_story(0)

	town.use_structure(Town.Facilities.HOME,old_home)
	var slot := Vector4i(0,-6,5,5)
	var legacy: String = Editor.Signs.options_by_venue[Town.Facilities.HOME][0]
	editor.tool = legacy
	editor.aim_wall_decor(slot-Vector4i(0,0,0,2))
	editor.commit()
	var apartment_sign: String = Signs.options_by_venue[Editor.APARTMENTS][2]
	check(apartment_sign not in town.build_options("Signs"),"the default home catalogue hides apartment signs")
	editor.multi_story_building_enabled = true
	check(apartment_sign in town.build_options("Signs"),"the multi-story home catalogue includes apartment signs")
	editor.multi_story_building_enabled = false
	town.use_structure(Town.Facilities.OUTDOORS)
	town._build_action("Signs")
	check(Signs.options_by_venue[Editor.Signs.FISHING_POND].all(func(option): return option in town.build_options("Signs")),"fishing pond signs are in Outdoor space")
	editor.tool = "Water"
	editor.aim(editor.center(Vector2i(-12,-4)))
	editor.commit()
	editor.tool = Signs.options_by_venue[Editor.Signs.FISHING_POND][0]
	editor.aim(editor.center(Vector2i(-12,-4)))
	check(editor.target == editor.NONE,"freestanding signs reject water")

	var reopened := Editor.new()
	reopened.path = editor.path
	root.add_child(reopened)
	check(reopened.save_ok and reopened.pieces.get(sign_key) == [police[0],1]
		and reopened.pieces.get(slot) == [legacy,0] and reopened.pieces.get(placard_key) == [police_placard,0],
		"freestanding signs, new placards and existing wall signs reload")
	reopened.free()

	var boutique: String = Signs.options_by_venue["Clothes shop"][0]
	var layout := editor.pieces.duplicate()
	layout[sign_key] = [boutique,0]
	editor.apply(layout)
	town._build_action("Done")
	await process_frame
	await process_frame
	var labels: Array[Node] = editor.nodes[sign_key].find_children("*","Label3D",true,false)
	var front_label: Label3D = labels[1]
	var label_at := town.camera.unproject_position(front_label.global_position)
	click(label_at,false)
	check(town.sign_text_modal.visible and town.sign_text_field.text == "Clothes shop","click the original lettering to edit it")
	for character in "Button & Bow":
		press_key(KEY_NONE,character.unicode_at(0))
	check(town.sign_text_field.text == "Button & Bow","typing replaces the selected sign text")
	press_key(KEY_ENTER)
	check(not town.sign_text_modal.visible and editor.pieces[sign_key] == [boutique,0,"Button & Bow"],"Enter saves the edited sign")
	check(editor.nodes[sign_key].find_children("*","Label3D",true,false).all(func(label): return label.text == "Button & Bow"),"both sides show the new text")
	click(label_at,true)
	check(town.sign_text_modal.visible and town.sign_text_field.text == "Button & Bow","tapping opens the saved text")
	town.sign_text_field.text = "Unsaved name"
	press_key(KEY_ESCAPE)
	check(not town.sign_text_modal.visible and editor.pieces[sign_key][2] == "Button & Bow","Escape discards the draft")

	var placard_label: Label3D = editor.nodes[placard_key].find_children("*","Label3D",true,false)[0]
	click(town.camera.unproject_position(placard_label.global_position),true)
	check(town.sign_text_modal.visible and town.sign_text_key == placard_key,"tap the wall placard to edit its own text")
	town.sign_text_field.text = "Town Watch"
	await process_frame
	for button: Button in town.sign_text_modal.find_children("*","Button",true,false):
		if button.text == "Save":
			click(button.get_global_rect().get_center(),true)
	check(not town.sign_text_modal.visible and editor.pieces[placard_key] == [police_placard,0,"Town Watch"],"tap Save to rename a placard")

	town._build_action("Build")
	town.use_structure(Town.Facilities.POLICE,police_id)
	town._build_action("Signs")
	await process_frame
	await process_frame
	placard_label = editor.nodes[placard_key].find_children("*","Label3D",true,false)[0]
	click(town.camera.unproject_position(placard_label.global_position),true)
	check(town.sign_text_modal.visible and town.sign_text_field.text == "Town Watch","edit a placed placard from Build → Signs")
	press_key(KEY_ESCAPE)
	town._build_action("Done")
	check(editor.save_sign_text(slot,"Rose Cottage"),"rename an older wall sign")
	var legacy_label: Label3D = editor.nodes[slot].find_children("*","Label3D",true,false)[0]
	check(legacy_label.text == "Rose Cottage","older wall sign renders the custom text")

	reopened = Editor.new()
	reopened.path = editor.path
	root.add_child(reopened)
	check(reopened.save_ok and reopened.pieces.get(sign_key) == [boutique,0,"Button & Bow"]
		and reopened.pieces.get(placard_key) == [police_placard,0,"Town Watch"]
		and reopened.pieces.get(slot) == [legacy,0,"Rose Cottage"],
		"edited lettering reloads independently for each sign")
	check(editor.save_sign_text(sign_key," ") and editor.pieces.get(sign_key) == [boutique,0],"blank text restores the default")
	editor.undo()
	check(editor.pieces.get(sign_key) == [boutique,0,"Button & Bow"],"undo restores custom lettering")
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	print("Sign failures: ",failures)
	quit(failures)
