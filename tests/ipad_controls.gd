extends SceneTree

const TOWN := preload("res://scenes/town.tscn")
const Town = preload("res://scripts/town.gd")
const Facilities = preload("res://scripts/facilities.gd")

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL " + description)

func touch(index: int, at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event,true)

func drag(index: int, start: Vector2, end: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = end
	event.relative = end-start
	root.push_input(event,true)

func tap(button: Button, index := 0) -> void:
	var at := button.get_global_rect().get_center()
	touch(index,at,true)
	touch(index,at,false)

func search(field: LineEdit, query: String) -> void:
	var at := field.get_global_rect().get_center()
	touch(0,at,true)
	touch(0,at,false)
	check(field.has_focus(),"tapping the search field focuses it")
	field.text = query
	field.text_changed.emit(query)

func run() -> void:
	var town := TOWN.instantiate() as Town
	var path := "user://ipad-controls-%d" % OS.get_process_id()
	town.editor.path = path+".plots"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	town.touch_layout = true
	root.add_child(town)
	await process_frame
	town.set_process(false)
	town._build_action("Build")
	await process_frame
	await process_frame
	var hud := town.hud
	search(hud.type_search,"  OUTDOOR  ")
	check(hud.type_choices[Facilities.OUTDOORS].visible and not hud.type_choices[Facilities.HOME].visible,
		"building type search matches partial names regardless of case and surrounding spaces")
	tap(hud.assign_room_button)
	check(not hud.type_choices[Facilities.OUTDOORS].visible and hud.type_empty.visible,
		"building type search respects room assignment eligibility")
	tap(hud.assign_room_button)
	await process_frame
	tap(hud.type_choices[Facilities.OUTDOORS])
	check(not hud.type_panel.visible and hud.type_search.text.is_empty(),"a filtered type can be picked and the search resets")
	await process_frame
	search(hud.catalog_search,"not a build item")
	check(hud.catalog_empty.visible and hud.palette_options.is_empty(),"build search shows when there are no matches")
	search(hud.catalog_search,"cRoSsWaLk")
	check(hud.palette_options == ["Crosswalk"],"build search finds items outside the selected category")
	hud.set_process(false)
	hud._layout_touch_hud(roundi(root.size.y*.43))
	await process_frame
	await process_frame
	check(hud.surface.get_global_rect().encloses(hud.catalog_search.get_global_rect()),
		"the keyboard leaves build search in view")
	hud._layout_touch_hud(0)
	hud.set_process(true)
	await process_frame
	await process_frame
	var clear_at := Vector2(hud.catalog_search.get_global_rect().end.x-12,hud.catalog_search.get_global_rect().get_center().y)
	touch(0,clear_at,true)
	touch(0,clear_at,false)
	check(hud.catalog_search.text.is_empty() and not hud.catalog_empty.visible and "Crosswalk" not in hud.palette_options,
		"clearing build search restores the original browse view")
	search(hud.catalog_search,"crosswalk")
	await process_frame
	await process_frame
	tap(hud.choices["Crosswalk"])
	check(town.category == "Street" and town.editor.tool == "Crosswalk","a search result selects the right placement tool")
	town._build_action("Done")
	town._build_action("Build")
	town.use_structure(Facilities.OUTDOORS)
	var source := Vector4i(0,-2,0,1)
	var destination := Vector4i(0,1,0,1)
	var neighbor := Vector4i(0,4,0,1)
	var bench: String = Facilities.BENCHES[0]
	town.editor.apply({source:[bench,0],neighbor:[bench,0]})
	var bench_id: String = town.editor.pieces[source][2]
	var focus := town.editor.center(Vector2i(0,3))
	town.camera.look_at_from_position(focus+Vector3.UP*13,focus,Vector3.FORWARD)
	await process_frame
	await process_frame
	var origin := town.camera.unproject_position(town.editor.center(Vector2i(source.y,source.z)))
	var target := town.camera.unproject_position(town.editor.center(Vector2i(destination.y,destination.z)))
	var other := town.camera.unproject_position(town.editor.center(Vector2i(neighbor.y,neighbor.z)))
	var rotate: Button = town.hud.edit_buttons["Rotate"]
	check(not town.hud.over_panel(origin) and not town.hud.over_panel(target),"build fixture is above the catalogue")
	check(town.hud.build_pan_button.is_visible_in_tree() and town.hud.build_clear_button.is_visible_in_tree(),
		"Pan and Clear tool are visible in the iPad workshop")

	touch(0,origin,true)
	touch(0,origin,false)
	check(town.selected_build_piece == source and not rotate.disabled,"a placed bench enables Rotate with no catalogue item selected")
	tap(rotate)
	check(town.editor.pieces.get(source,[]) == [bench,1,bench_id],"tap Rotate turns the selected bench in place")

	touch(0,origin,true)
	drag(0,origin,target)
	await process_frame
	tap(rotate,1)
	check(town.editor.turns == 2 and town.editor.pieces.get(source,[]) == [bench,1,bench_id] and town.build_finger == 0,
		"a second finger rotates the live move preview without committing it")
	touch(0,target,false)
	await process_frame
	await process_frame
	check(town.hud.build_review.is_visible_in_tree() and not town.editor.pieces.has(destination),
		"lifting the drag leaves an uncommitted move and a visible Place button")
	tap(rotate)
	tap(town.hud.build_confirm)
	check(town.editor.pieces.get(destination,[]) == [bench,3,bench_id] and not town.editor.pieces.has(source),
		"Rotate updates the pending destination and Place commits its angle")

	var layout := town.editor.pieces.duplicate(true)
	touch(0,target,true)
	drag(0,target,origin)
	touch(1,other,true)
	drag(1,other,other+Vector2(40,0))
	touch(1,other+Vector2(40,0),false)
	touch(0,origin,false)
	check(town.editor.pieces == layout and not town.hud.build_review.visible,"a world pinch leaves the committed layout intact")

	town._build_action("Demolish")
	await process_frame
	touch(0,target,true)
	drag(0,target,other)
	touch(0,other,false)
	await process_frame
	await process_frame
	check(town.editor.pieces == layout and town.hud.build_confirm.text == "Demolish 2",
		"dragging a demolition area shows its count before removing any piece")
	tap(town.hud.build_review.get_child(0) as Button)
	check(town.editor.pieces == layout and not town.hud.build_review.visible,"Cancel clears the demolition preview")
	await process_frame
	touch(0,target,true)
	drag(0,target,other)
	touch(0,other,false)
	town.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(town.editor.pieces == layout and not town.hud.build_review.visible,"backgrounding cancels the pending edit")

	await process_frame
	touch(0,target,true)
	drag(0,target,other)
	touch(0,other,false)
	await process_frame
	await process_frame
	tap(town.hud.build_confirm)
	check(town.editor.pieces.is_empty(),"confirming area demolition removes the outlined pieces")
	await process_frame
	tap(town.hud.edit_buttons["Undo"] as Button)
	check(town.editor.pieces == layout,"one Undo restores the entire demolition stroke")

	await process_frame
	touch(0,target,true)
	tap(town.hud.done_building,1)
	touch(0,target,false)
	check(not town.building and town.editor.pieces == layout,"Done works with another finger down and the world release cannot demolish")
	await process_frame

	town._open_postcard()
	await process_frame
	await process_frame
	var postcard := town.postcard
	var first := Vector2(450,240)
	var second := Vector2(650,240)
	var distance := postcard.distance
	var angle := postcard.angle
	touch(0,first,true)
	touch(1,second,true)
	drag(1,second,second+Vector2(80,0))
	touch(1,second+Vector2(80,0),false)
	touch(0,first,false)
	check(postcard.distance < distance and is_equal_approx(postcard.angle,angle),"Postcard pinches to zoom without orbiting")
	var panel_point := postcard.feedback.get_global_rect().get_center()
	touch(0,panel_point,true)
	drag(0,panel_point,first)
	touch(0,first,false)
	check(is_equal_approx(postcard.angle,angle),"a gesture starting in the postcard panel cannot move the camera")
	postcard.leave()

	town.hud.open_creator([],"test-bed",Vector2i.ZERO)
	town.hud.set_process(false)
	var full_height := town.hud.surface.size.y
	town.hud._layout_touch_hud(roundi(root.size.y*.43))
	await process_frame
	await process_frame
	var available := town.hud.surface.get_global_rect()
	check(available.size.y < full_height and available.encloses(town.hud.creator.get_global_rect()) \
		and available.encloses(town.hud.creator_name.get_global_rect()) \
		and available.encloses(town.hud.confirm_creation.get_global_rect()),"the keyboard leaves the creator name and Create button in view")
	town.hud._layout_touch_hud(0)
	await process_frame
	check(is_equal_approx(town.hud.surface.size.y,full_height),"dismissing the keyboard restores the full-height HUD")

	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	town.free()
	print("iPad control failures: %d" % failures)
	quit(1 if failures else 0)
