extends SceneTree

const Town = preload("res://scripts/town.gd")
const TOWN = preload("res://scenes/town.tscn")
const Editor = preload("res://scripts/plot_editor.gd")
const Signs = Editor.Signs
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = pressed
	root.push_input(event,true)

func tap(at: Vector2) -> void:
	touch(at,true)
	touch(at,false)

func swipe(from: Vector2, to: Vector2) -> void:
	touch(from,true)
	var drag := InputEventScreenDrag.new()
	drag.position = to
	root.push_input(drag,true)
	touch(to,false)

func button_text(panel: Control, label: String) -> Button:
	for node: Button in panel.find_children("*","Button",true,false):
		if node.text == label and node.is_visible_in_tree():
			return node
	return null

func check_chalkboards(town: Town) -> Array:
	var editor := town.editor
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-24,14)))
	editor.extend_road(editor.center(Vector2i(-10,14)))
	editor.commit()
	editor.tool = "Crosswalk"
	editor.aim(editor.center(Vector2i(-23,14)))
	editor.commit()
	var cafe := editor.structure_template(Vector2i(-20,8),Town.Facilities.CAFE)
	var board := Vector4i(0,-20,9,4)
	var frame := Vector4i(0,-16,11,1)
	check(not cafe.is_empty() and editor.pieces.get(board,[""])[0] == Signs.CHALKBOARD
		and editor.pieces.get(frame,[""])[0] == Signs.A_FRAME,"a new café has an interior chalkboard and a street A-frame")
	if not editor.nodes.has(board) or not editor.nodes.has(frame):
		return []
	check(editor.sidewalks.has(Vector2i(frame.y,frame.z+1)) and not editor.occupied_cells.has(Vector2i(-18,12)),
		"the default A-frame stands by the street and leaves the public sidewalk open")
	town._build_action("Build")
	town.use_structure(Town.Facilities.CAFE,cafe)
	check(Signs.CHALKBOARD in town.build_options("Signs") and Signs.A_FRAME in town.build_options("Signs"),
		"either chalk surface can be added to an existing café")
	town._build_action("Signs")
	town._build_action(Signs.A_FRAME)
	for tile: Vector2i in [Vector2i(-18,10),Vector2i(-18,14),Vector2i(-23,12)]:
		editor.aim(editor.center(tile))
		check(editor.target == editor.NONE,"street advertising leaves indoor floors, road lanes and crossings clear")
	editor.aim(editor.center(Vector2i(-17,12)))
	editor.commit()
	check(editor.pieces.get(Vector4i(0,-17,12,1),[""])[0] == Signs.A_FRAME,"a player can place another A-frame on the dry sidewalk")
	town._build_action("Done")
	await process_frame
	var modal := town.custom_sign_editor
	for key: Vector4i in [board,frame]:
		var faces := editor.nodes[key].get_children().filter(func(part): return part is MeshInstance3D and part.mesh is QuadMesh) as Array
		check(faces.size() == (1 if key == board else 2),"the wall has one drawing face and the street sign has two")
		if faces.is_empty():
			continue
		var face: MeshInstance3D = faces[0]
		town.camera.look_at_from_position(face.global_position+face.global_basis.z.normalized()*.3,face.global_position)
		tap(town.camera.unproject_position(face.global_position))
		check(modal.visible and town.custom_sign_key == key,"tap the chalk surface in Town to draw on it")
		if not modal.visible:
			continue
		await process_frame
		await process_frame
		button_text(modal.panel,"Wipe board").pressed.emit()
		button_text(modal.panel,"Rose" if key == board else "Mint").pressed.emit()
		var origin := modal.canvas.get_global_rect().position
		swipe(origin+Vector2(42,45),origin+Vector2(100,45))
		var chalk := modal.paint.get_pixel(70,45)
		check(not chalk.is_equal_approx(Signs.SLATE),"dragging coloured chalk leaves a visible continuous stroke")
		button_text(modal.panel,"Eraser").pressed.emit()
		tap(origin+Vector2(70,45))
		check(modal.paint.get_pixel(70,45).is_equal_approx(Signs.SLATE),"the eraser restores the slate")
		button_text(modal.panel,"Undo").pressed.emit()
		check(modal.paint.get_pixel(70,45).is_equal_approx(chalk),"undo restores the erased chalk stroke")
		button_text(modal.panel,"Save").pressed.emit()
		check(editor.pieces[key].size() == 3 and Signs.paint_image(editor.pieces[key][2].paint).get_pixel(70,45).is_equal_approx(chalk),
			"Save writes the painted pixels to the selected piece")
	if editor.pieces[board].size() == 3 and editor.pieces[frame].size() == 3:
		check(editor.pieces[board][2].paint != editor.pieces[frame][2].paint,"the wall and street sign keep separate artwork")
		var saved: Dictionary = editor.pieces[frame][2].duplicate(true)
		town._open_custom_sign(frame)
		button_text(modal.panel,"Wipe board").pressed.emit()
		button_text(modal.panel,"Cancel").pressed.emit()
		check(editor.pieces[frame][2] == saved,"cancelling a wipe preserves the saved advertisement")
	return [board,frame]

func run() -> void:
	var town: Town = TOWN.instantiate()
	var prefix := "user://custom-sign-test-%d" % OS.get_process_id()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	var editor := town.editor
	var wall := Vector4i(0,3,5,3)
	var second_wall := Vector4i(0,5,5,3)
	var third_wall := Vector4i(0,7,5,3)
	var wall_offset := Vector4i(0,0,0,2)
	var poster := wall+wall_offset
	var copy := second_wall+wall_offset
	var other_copy := third_wall+wall_offset
	var ground := Vector4i(0,5,7,1)
	var ground_copy := Vector4i(0,7,7,1)
	editor.apply({wall:["Wall",0],second_wall:["Wall",0],third_wall:["Wall",0]})
	town.town_focus = editor.center(Vector2i(5,6))
	town.zoom = 7
	town._build_action("Build")
	town.use_structure(Town.Facilities.OUTDOORS)
	town._build_action("Signs")
	check(town.build_options("Signs").has(Signs.CUSTOM_POSTER) and town.build_options("Signs").has(Signs.CUSTOM_GROUND),
		"both custom pieces are available in the Signs palette")
	town._build_action(Signs.CUSTOM_POSTER)
	await process_frame
	await process_frame
	var wall_at := town.camera.unproject_position(editor.nodes[wall].position+Vector3.UP*.59)
	tap(wall_at)
	check(editor.pieces.get(poster,[""])[0] == Signs.CUSTOM_POSTER,"place the wall poster by tapping a solid wall")
	if not editor.nodes.has(poster):
		finish(prefix)
		return
	var modal := town.custom_sign_editor
	var poster_face: Node3D = editor.nodes[poster].get_child(0)
	tap(town.camera.unproject_position(poster_face.global_position))
	check(modal.visible,"tap the poster in Build to open the editor")
	await process_frame
	await process_frame
	tap(button_text(modal.panel,"Text").get_global_rect().get_center())
	await process_frame
	tap(modal.caption.get_global_rect().get_center())
	for character in "Garden club":
		var key := InputEventKey.new()
		key.pressed = true
		key.unicode = character.unicode_at(0)
		root.push_input(key,true)
	check(modal.caption.text == "Garden club","typing enters a caption")
	check(modal.font_buttons.size() == 4,"four fonts are available")
	tap(button_text(modal.panel,"Script").get_global_rect().get_center())
	tap(button_text(modal.panel,"Larger").get_global_rect().get_center())
	tap(button_text(modal.panel,"Rotate right").get_global_rect().get_center())
	var old_center: Vector2 = modal.text_layers[0].center
	var new_center := old_center+Vector2(35,35)
	swipe(modal.canvas.get_global_rect().position+old_center,modal.canvas.get_global_rect().position+new_center)
	tap(button_text(modal.panel,"Add text").get_global_rect().get_center())
	modal.caption.text = "All welcome"
	modal.caption.text_changed.emit(modal.caption.text)
	tap(button_text(modal.panel,"Serif").get_global_rect().get_center())
	tap(button_text(modal.panel,"Pencil").get_global_rect().get_center())
	await process_frame
	var origin := modal.canvas.get_global_rect().position
	swipe(origin+Vector2(192,128),origin+Vector2(252,128))
	check(modal.paint.get_pixel(216,128).is_equal_approx(Signs.CAPTION_COLOR),"pencil connects the drag samples")
	tap(button_text(modal.panel,"Fill").get_global_rect().get_center())
	tap(button_text(modal.panel,"Leaf").get_global_rect().get_center())
	tap(origin+Vector2(10,10))
	tap(origin+Vector2(10,10))
	var filled := modal.paint.get_pixel(10,10)
	check(filled.is_equal_approx(Color(modal.INKS.Leaf)) and modal.paint.get_pixel(216,128).is_equal_approx(Signs.CAPTION_COLOR),
		"fill replaces the connected colour and preserves pencil marks")
	tap(button_text(modal.panel,"Spray Paint").get_global_rect().get_center())
	tap(button_text(modal.panel,"Blue").get_global_rect().get_center())
	modal.spray_random.seed = 28
	swipe(origin+Vector2(65,171),origin+Vector2(111,171))
	var speckles := 0
	for y in range(155,187):
		for x in range(50,126):
			if not modal.paint.get_pixel(x,y).is_equal_approx(filled):
				speckles += 1
	check(speckles > 20 and speckles < 1300,"spray makes scattered paint along the stroke")
	tap(button_text(modal.panel,"Stickers").get_global_rect().get_center())
	await process_frame
	origin = modal.canvas.get_global_rect().position
	check(modal.stickers.size() == 20 and modal.stickers.all(func(stamp): return stamp.get_used_rect().has_area()),
		"the sticker picker has 20 usable decals")
	tap(modal.sticker_panel.get_child(19).get_global_rect().get_center())
	tap(origin+Vector2(300,190))
	check(modal.sticker == 19 and not modal.paint.get_pixel(300,190).is_equal_approx(filled),"stamp the chosen sticker")
	tap(origin+Vector2(4,250))
	tap(button_text(modal.panel,"Pencil").get_global_rect().get_center())
	await process_frame
	origin = modal.canvas.get_global_rect().position
	tap(origin+Vector2(300,190))
	check(modal.paint.get_pixel(300,190).is_equal_approx(Color(modal.INKS.Blue)),"pencil paints over the sticker")
	tap(button_text(modal.panel,"Duplicate").get_global_rect().get_center())
	var original: Array = editor.pieces[poster]
	var design: Dictionary = original[2] if original.size() == 3 else {}
	var saved_layers: Array = design.get("text_layers",[])
	check(saved_layers.size() == 2 and saved_layers[0] == {"text":"Garden club","font":3,"size":36,"angle":15,"center":new_center}
		and saved_layers[1].text == "All welcome" and saved_layers[1].font == 1,
		"Duplicate saves both editable text objects with their fonts and transforms on the original")
	var painted := Signs.paint_image(design.get("paint",PackedByteArray()))
	check(not painted.get_pixel(216,128).is_equal_approx(Signs.PAPER),"the drag painted between samples")
	var poster_labels := editor.nodes[poster].find_children("*","Label3D",true,false) as Array
	check(poster_labels.size() == 2 and poster_labels[0].text == "Garden club" and poster_labels[0].font == Signs.text_font(3),
		"both text objects appear on the mounted poster using the chosen fonts")
	await process_frame
	await process_frame
	tap(town.camera.unproject_position(editor.nodes[second_wall].position+Vector3.UP*.59))
	check(editor.pieces.get(copy,[]).slice(2) == [design],"place the same artwork with Duplicate")
	town._build_action("Eyedropper")
	poster_face = editor.nodes[poster].get_child(0)
	tap(town.camera.unproject_position(poster_face.global_position))
	check(town.category == "Signs" and editor.tool == Signs.CUSTOM_POSTER and editor.custom_sign_copy == design,
		"the eyedropper samples a wall decoration with its artwork")
	tap(town.camera.unproject_position(editor.nodes[third_wall].position+Vector3.UP*.59))
	check(editor.pieces.get(other_copy,[]).slice(2) == [design],"place the sampled artwork on another wall")

	town._build_action(Signs.CUSTOM_GROUND)
	var ground_at := town.camera.unproject_position(editor.center(Vector2i(ground.y,ground.z))+Vector3.UP*.06)
	tap(ground_at)
	check(editor.pieces.get(ground,[""])[0] == Signs.CUSTOM_GROUND,"place the freestanding sign on a clear tile")
	if not editor.nodes.has(ground):
		finish(prefix)
		return
	var legacy := {"text":"Meet here","paint":PackedByteArray()}
	editor.save_custom_sign(ground,legacy)
	town._build_action("Done")
	await process_frame
	await process_frame
	var print_face := editor.nodes[poster].get_child(1) as MeshInstance3D
	var artwork_center := print_face.global_position
	town.camera.look_at_from_position(artwork_center + print_face.global_basis.z*.5,artwork_center)
	var poster_at := town.camera.unproject_position(artwork_center)
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = poster_at
		click.pressed = pressed
		root.push_input(click,true)
	var preview := town.poster_image.get_child(0) as SubViewport if town.poster_image.get_child_count() else null
	check(town.poster_modal.visible and not modal.visible and preview != null
		and preview.find_children("*","Label3D",true,false).size() == 2,"click a custom poster to view its saved artwork and lettering")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape,true)
	check(not town.poster_modal.visible and editor.pieces[poster][2] == design,"Escape closes the close-up without editing the poster")
	await process_frame
	tap(town.camera.unproject_position(editor.nodes[ground].position+Vector3.UP*.63))
	check(modal.visible and town.custom_sign_key == ground,"tap a freestanding sign in Town to open it")
	check(modal.text_layers.size() == 1 and modal.text_layers[0].text == "Meet here","legacy signs load with editable text")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	await process_frame
	mouse.position = modal.canvas.get_global_rect().get_center()
	root.push_input(mouse,true)
	mouse = mouse.duplicate()
	mouse.pressed = false
	root.push_input(mouse,true)
	button_text(modal.panel,"Duplicate").pressed.emit()
	await process_frame
	await process_frame
	tap(town.camera.unproject_position(editor.center(Vector2i(ground_copy.y,ground_copy.z))+Vector3.UP*.06))
	var ground_design: Array = editor.pieces.get(ground,[])
	check(ground_design.size() == 3 and ground_design[2].text_layers[0].text == "Meet here" and not ground_design[2].paint.is_empty()
		and editor.pieces.get(ground_copy) == ground_design,"copy the ground sign with its mouse drawing")

	town._build_action("Done")
	if editor.nodes.has(copy):
		check(town._open_custom_sign(copy),"reopen a copy for editing")
		button_text(modal.panel,"Text").pressed.emit()
		check(modal.text_layers == saved_layers,"font and transforms remain editable after reopening")
		modal.caption.text = "Different message"
		modal.caption.text_changed.emit(modal.caption.text)
		button_text(modal.panel,"Save").pressed.emit()
		check(editor.pieces[copy][2].text_layers[1].text == "Different message" and editor.pieces[poster][2] == design,
			"edits to a copy leave the original artwork intact")
		town._open_custom_sign(copy)
		modal.caption.text = "Discard this"
		button_text(modal.panel,"Cancel").pressed.emit()
		check(editor.pieces[copy][2].text_layers[1].text == "Different message","Cancel discards the draft")
	editor.demolish(wall)
	check(not editor.pieces.has(poster),"demolishing the supporting wall removes its poster")
	editor.undo()
	var chalk_keys := await check_chalkboards(town)
	var reopened := Editor.new()
	reopened.path = editor.path
	root.add_child(reopened)
	for key in [poster,copy,other_copy,ground,ground_copy] + chalk_keys:
		check(reopened.save_ok and reopened.pieces.has(key) and reopened.pieces.get(key) == editor.pieces.get(key),
			"reload preserves text and drawing at %s" % str(key))
	finish(prefix)

func finish(prefix: String) -> void:
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	print("Custom sign failures: ",failures)
	quit(failures)
