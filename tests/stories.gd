extends SceneTree

const Town = preload("res://scripts/town.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Town.Facilities
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, detail: String) -> void:
	if not condition:
		printerr("FAIL ",detail)
		failures += 1

func run() -> void:
	var town := Town.new()
	town.editor.multi_story_building_enabled = true
	var path := "user://stories-test-%d" % OS.get_process_id()
	town.editor.path = path+".plots"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	await process_frame
	town.set_physics_process(false)
	var editor := town.editor
	var home := town.home
	var anchor := Vector2i(1,1)
	var upper := anchor+Editor.STORY_OFFSET
	var office := upper+Editor.STORY_OFFSET
	var lift := anchor+Vector2i(2,1)
	var upper_lift := lift+Editor.STORY_OFFSET
	var office_lift := lift+2*Editor.STORY_OFFSET

	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(1,8)))
	editor.extend_road(editor.center(Vector2i(13,8)))
	editor.commit()
	editor.tool = "Oak floor"
	editor.aim(editor.center(upper))
	check(editor.target == Editor.NONE,"unsupported upper floor is rejected")
	check_roof_building(town,anchor+Vector2i(10,0))
	await check_room_types(town,Vector2i(8,1))

	town.town_focus = editor.center(anchor)
	town._build_action("Build")
	check(not town.hud.type_choices[Editor.APARTMENTS].visible,"apartments stay hidden when only story tools are enabled")
	town._build_action("Type:"+Editor.APARTMENTS)
	check(town.hud.type_panel.visible and town.template.is_empty(),"the disabled apartment action leaves the picker open")
	editor.furnished_templates_enabled = true
	town._build_action("Choose structure")
	town._build_action("Choose structure")
	var before_apartments := editor.pieces
	var sites_before_apartments := editor.structures
	town.hud.type_choices[Editor.APARTMENTS].pressed.emit()
	check(town.hud.shape_buttons["Cancel shape"].text == "Back","apartment template offers a way back to the picker")
	town.hud.shape_buttons["Cancel shape"].pressed.emit()
	check(town.hud.type_panel.visible,"Back returns to the structure picker")
	town.hud.type_choices[Editor.APARTMENTS].pressed.emit()
	town._build_action("Rotate")
	town._build_action("Rotate")
	await process_frame
	var pointer := town.camera.unproject_position(editor.center(anchor)+Vector3.UP*.06)
	town._finish_placement(pointer,false)
	var rotated_home := town.structure_id
	check(town.entrance_step == "Path" and town.hud.path_later.visible and town.doorstep == anchor+Vector2i(1,-1),
		"an apartment facing away from the road opens the path guide at its rotated entrance")
	check(not home.facility_ready(rotated_home),"the apartment needs a sidewalk connection")
	var sidewalk := anchor+Vector2i(0,5)
	await process_frame
	var sidewalk_pointer := town.camera.unproject_position(editor.center(sidewalk)+Vector3.UP*.06)
	town._finish_placement(sidewalk_pointer,false)
	check(town.entrance_step.is_empty() and home.facility_ready(rotated_home) and home.free_beds().size() == 2,
		"connecting the path makes both apartments move-in ready")
	town._build_action("Undo")
	check(not home.facility_ready(rotated_home) and editor.structures.has(rotated_home),"undoing the path keeps the apartment block")
	town._build_action("Undo")
	check(editor.pieces == before_apartments and editor.structures == sites_before_apartments,
		"undoing the apartment placement also removes the upper home and both lifts")
	town._build_action("Type:"+Editor.APARTMENTS)
	town._finish_placement(pointer,false)
	check(town.entrance_step.is_empty(),"an apartment with existing sidewalk access skips the path guide")
	town._build_action("Undo")
	check(editor.pieces == before_apartments and editor.structures == sites_before_apartments,
		"undoing the apartment template from its ground floor removes both homes and their shared lifts")
	if editor.structures == sites_before_apartments:
		town._build_action("Type:"+Editor.APARTMENTS)
		town._finish_placement(pointer,false)
	var ground_id := town.structure_id
	var upper_id: String = home.graph.structure_id(upper)
	check(not ground_id.is_empty() and not upper_id.is_empty() and ground_id != upper_id,"apartment template creates two separate homes")
	if ground_id.is_empty() or upper_id.is_empty():
		quit(1)
		return
	check(home.facility_ready(ground_id) and home.facility_ready(upper_id) and home.free_beds().size() == 2,"both apartments are ready for residents")
	var upper_room = home.graph.structure_rooms[upper_id]
	var upper_bed: String = upper_room.beds.keys()[0]
	var upper_access: Vector3 = editor.center(upper_room.beds[upper_bed].at)
	var resident := town.residents[0]
	check(home.assign_bed(resident,upper_bed),"assign a resident to the upstairs apartment")

	town._build_action("Next story")
	check(town.hud.story_label.text == "Story 2" and editor.visible_story == 1,"build controls switch editing and visibility to story two")
	town._build_action("Choose structure")
	town._build_action("Type:"+Facilities.OFFICE)
	town._build_action("Next story")
	var checklist := home.building_checklist("",Facilities.OFFICE,town.build_story)
	check("○ Connect this story to a road entrance with lifts" in checklist
		and "○ Missing Office desk" in checklist and "○ Assign an office worker" in checklist,
		"the upstairs draft shows lift access, equipment and staffing together")
	town._build_action("Template")
	pointer = town.camera.unproject_position(editor.center(office)+Vector3.UP*.06)
	town._finish_placement(pointer,false)
	var office_id := town.structure_id
	check(not office_id.is_empty() and not home.facility_ready(office_id),"an upstairs office needs access and a worker")
	if office_id.is_empty():
		quit(1)
		return
	town._build_action("Appliances")
	town.hud.palette_filter_buttons["Lifts"].pressed.emit()
	town._build_action(Editor.LIFT)
	await process_frame
	pointer = town.camera.unproject_position(editor.center(office_lift)+Vector3.UP*.06)
	town._begin_build(pointer)
	town._finish_placement(pointer,false)
	check(home.assign_facility(office_id,resident,true) and home.facility_ready(office_id),"office opens after installing a matching lift and assigning a worker")
	var desk: Vector3 = editor.center(home.graph.structure_rooms[office_id].work_slot.at)
	var route: Array[Vector3] = home.town_route(editor.center(lift),desk)
	check(editor.center(upper_lift) in route and editor.center(office_lift) in route,"office route stops on each story")
	var routine = home.routines[resident]
	resident.position = editor.center(lift)
	routine.waypoints = route.duplicate()
	for frame in 240:
		await physics_frame
		if not routine.walk_route(1.0/60.0):
			break
	check(resident.position.distance_to(desk) < .09,"a resident can follow a route to an upstairs office")

	town._build_action("Done")
	var office_floor := Vector4i(0,office.x,office.y,0)
	var upstairs_floor := Vector4i(0,upper.x,upper.y,0)
	check(town.hud.town_story_controls.is_visible_in_tree() and town.hud.town_story_all.button_pressed,
		"Town starts in All with the story selector visible")
	town.town_focus = editor.center(anchor+Vector2i.ONE)
	await process_frame
	var touch := InputEventScreenTouch.new()
	touch.position = town.hud.town_story_up.get_global_rect().get_center()
	touch.pressed = true
	root.push_input(touch,true)
	touch.pressed = false
	root.push_input(touch,true)
	check(town.hud.town_story_readout.text == "Story 1" and not editor.nodes[office_floor].visible
		and not editor.nodes[upstairs_floor].visible,"Town story one hides both upper floors")
	check(not editor.lowered_walls.is_empty(),"Town lowers walls around the room in focus")
	town.hud.town_story_up.pressed.emit()
	check(editor.nodes[upstairs_floor].visible and not editor.nodes[office_floor].visible,
		"Town story two reveals the second floor and hides the third")
	town.hud.town_story_all.pressed.emit()
	check(editor.nodes[office_floor].visible and editor.visible_story == -1,"All restores the full building")
	town.hud.town_story_up.pressed.emit()
	town.pick_resident(resident)
	resident.position = editor.center(upper_lift)
	town.set_view(Town.View.FOLLOW)
	check(editor.visible_story == 1 and not town.hud.town_story_controls.is_visible_in_tree(),
		"Follow uses the resident's story and hides the Town selector")
	resident.position = editor.center(office_lift)
	town._process(0.0)
	check(editor.nodes[office_floor].visible and editor.visible_story == 2,"Follow tracks a resident changing stories")
	town.set_view(Town.View.TOWN)
	check(editor.visible_story == 0,"returning to Town restores its selected story")
	resident.position = editor.center(upper_lift)
	town.set_view(Town.View.PLAY)
	check(not editor.nodes[office_floor].visible,"Play as starts on the resident's story")
	routine.queue.clear()
	routine.timer = 0
	check(town.interaction_label() == "Lift up","manual play offers lift controls on the landing")
	town.interact()
	check(resident.position == editor.center(office_lift) and editor.nodes[office_floor].visible,"manual play rides upstairs and shows that story")
	var up: Node3D = town.lift_platform
	var departure_y := up.global_position.y
	await create_timer(.40).timeout
	check(up.global_position.y > departure_y+.1 and up.global_position.y < resident.position.y-.1,
		"the platform and rider travel between floors together")
	town._use_lift(-1)
	check(town.lift_platform != up and not up.visible,"reversing the ride replaces the moving platform")
	check(resident.position == editor.center(upper_lift) and not editor.nodes[office_floor].visible,"manual play rides downstairs and hides the story above")
	check(town.constrain_street_step(editor.center(upper),editor.center(upper+Vector2i.LEFT)) == editor.center(upper),"manual play cannot walk off an upper floor")

	var layout := editor.pieces.duplicate()
	editor.demolish(Vector4i(0,anchor.x,anchor.y,0))
	check(editor.pieces == layout,"upper flooring protects its support from demolition")
	editor.demolish(Vector4i(0,office_lift.x,office_lift.y,1))
	check(home.town_route(upper_access,desk).is_empty(),"removing a landing disconnects the office")
	editor.undo()
	check(editor.pieces == layout and not home.town_route(upper_access,desk).is_empty(),"undo restores the complete lift route")

	var next := editor.pieces.duplicate()
	var sites := editor.structures.duplicate()
	sites.erase(upper_id)
	next.erase(Vector4i(0,anchor.x,anchor.y,1))
	next.erase(Vector4i(0,upper.x+3,upper.y,1))
	next.erase(Vector4i(0,upper.x,upper.y+2,1))
	for tile: Vector2i in [lift,upper_lift]:
		next[Vector4i(0,tile.x,tile.y,1)] = [Editor.PRIVATE_LIFT,0]
	editor.apply(next,false,sites)
	check(home.graph.room_at[anchor] == home.graph.room_at[upper],"private lifts combine both stories into one household")
	check(home.bed_plot(upper_bed) == home.graph.structure_rooms[ground_id] and home.facility_ready(ground_id),
		"one household can use a bed upstairs and a fridge and bathtub downstairs")
	check(not home.facility_ready(office_id),"different lift types keep separate shafts disconnected")
	editor.undo()
	home.save_state()
	var restored := Town.new()
	restored.editor.path = editor.path
	restored.home.path = home.path
	restored.wardrobe_save_path = town.wardrobe_save_path
	root.add_child(restored)
	restored.set_physics_process(false)
	check(restored.editor.pieces == layout and restored.editor.structures == editor.structures,"stories, lift pieces and structure types survive reload")
	check(restored.home.has_reachable_bed(restored.residents[0]) and restored.home.facility_ready(office_id),"bed and office assignments survive reload")
	check(restored.hud.town_story_panel.is_visible_in_tree(),"saved upper floors can still be inspected with building parked")
	restored._build_action("Build")
	check(not restored.hud.story_up.visible and not restored.hud.story_down.visible and not restored.hud.story_label.visible,
		"parked story construction controls are hidden")
	check(not restored.hud.type_choices[Editor.APARTMENTS].visible and not restored.hud.type_choices[Facilities.SHARED_LOBBY].visible,
		"parked templates are hidden from the structure picker")
	restored._build_action("Assign room type")
	check(not restored.hud.type_choices[Facilities.SHARED_LOBBY].visible,"shared lobbies are hidden in room assignment")
	restored._build_action("Assign room type")
	restored._build_action("Type:"+Facilities.HOME)
	restored._build_action("Next story")
	restored._build_action("Type:"+Editor.APARTMENTS)
	check(restored.structure_type == Facilities.HOME and restored.build_story == 0 and restored.template.is_empty()
		and not restored.build_options("Appliances").any(func(piece): return piece in Editor.LIFTS),
		"parked build actions cannot add stories, apartment templates or lifts")
	restored.free()
	town.free()
	for suffix: String in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Story and lift failures: ",failures)
	quit(failures)

func place_from_above(town: Town, cell: Vector2i) -> void:
	var point := Editor.center(cell)+Vector3.UP*.06
	town.camera.look_at_from_position(point+Vector3.UP*8,point,Vector3.FORWARD)
	town._finish_placement(town.camera.unproject_position(point),false)

func draw_shape(town: Town, first: Vector2i, last: Vector2i) -> void:
	var start := town.camera.unproject_position(Editor.center(first)+Vector3.UP*.06)
	var end := town.camera.unproject_position(Editor.center(last)+Vector3.UP*.06)
	town._shape_stroke(start,end,false,true)
	town._build_action("Use shape")
	if town.entrance_step == "Door":
		var edge: Vector4i = town.entrance_doorways.keys().back()
		var door_at := town.camera.unproject_position(town.editor.venue_edge_point(edge))
		town._finish_placement(door_at,false)
		town._build_action("Finish entrance")

func check_roof_building(town: Town, anchor: Vector2i) -> void:
	var editor := town.editor
	var upper := anchor+Editor.STORY_OFFSET
	var third := upper+Editor.STORY_OFFSET
	var before := editor.pieces.duplicate()
	var before_history := editor.history.size()
	town.town_focus = editor.center(anchor)
	town._build_action("Build")
	town.use_structure(Facilities.HOME)
	town._build_action("Next story")
	check(town.build_story == 0,"an empty plot cannot support an upper story")
	draw_shape(town,anchor,anchor+Vector2i(2,2))
	var house := town.structure_id
	check(not house.is_empty(),"the new ground-floor shape owns its walls and floor")
	town._build_action("Next story")
	check(town.build_story == 1 and not editor.floor_at(editor.pieces,upper)
		and town.category == "Shape","visiting the upper story opens a draft without placing floors")
	var unsupported := upper+Vector2i(3,0)
	check(not editor.floor_at(editor.pieces,unsupported),"roof flooring stops at the previous outline")
	town._build_action("Next story")
	check(town.build_story == 1,"a roof alone cannot support a third story")
	draw_shape(town,upper,unsupported+Vector2i.DOWN)
	check(town.category == "Shape" and editor.building_shape(house,1).is_empty(),"an overhanging upper shape stays unbuilt")
	draw_shape(town,upper,upper+Vector2i.ONE)
	check(editor.building_shape(house,1).size() == 4 and town.build_story == 1,"the upper floor keeps the household id and story")
	check(editor.ceiling_y(anchor) < editor.center(upper).y and editor.ceiling_y(anchor+Vector2i(2,2)) < editor.center(upper).y,
		"a room below a partial upper floor keeps its ceiling below the floor above")
	check(editor.ceiling_y(upper) > editor.center(upper).y+editor.STORY_HEIGHT+.65,
		"the top story has a tall ceiling")
	town._build_action("Redraw shape")
	draw_shape(town,upper+Vector2i(2,0),upper+Vector2i(2,1))
	check(editor.building_shape(house,1).size() == 6,"an upper room can expand onto unused roof flooring")
	town._build_action("Undo")
	check(editor.building_shape(house,1).size() == 4,"undo restores the previous upper outline")
	town._build_action("Next story")
	check(town.build_story == 2 and editor.shape_error(house,{third:true},2).is_empty()
		and not editor.shape_error(house,{third+Vector2i(2,2):true},2).is_empty(),"story three follows the smaller outline on story two")
	var supporting_edge := Editor.edge_key(upper,upper+Vector2i.LEFT)
	editor.demolish(supporting_edge)
	check(editor.pieces.has(supporting_edge),"demolition preserves walls supporting the roof above")
	town._build_action("Done")
	while editor.history.size() > before_history:
		editor.undo()
	check(editor.pieces == before,"undo restores the layout before the roofs were built")

func check_room_types(town: Town, anchor: Vector2i) -> void:
	var editor := town.editor
	var before := editor.pieces
	var before_sites := editor.structures
	var before_history := editor.history.size()
	town.town_focus = editor.center(anchor+Vector2i.ONE)
	town._build_action("Build")
	check(not town.hud.type_choices.has(Editor.BLANK_ROOM) and not town.hud.type_choices.has(Facilities.LEGACY_MALL),
		"the build picker omits both retired building types")
	town.hud.type_choices["Doctor"].pressed.emit()
	draw_shape(town,anchor,anchor+Vector2i(3,2))
	var doctor := town.structure_id
	var floor_pieces := editor.pieces
	var inside := town.camera.unproject_position(editor.center(anchor)+Vector3.UP*.06)
	check(town.home.facility_type(doctor) == "Doctor","the new shape uses the chosen building type")
	check("○ Missing Exam table" in town.home.building_checklist(doctor,"Doctor"),"the surgery applies the doctor's equipment requirements")
	town._build_action("Choose structure")
	town.hud.assign_room_button.pressed.emit()
	town.hud.type_choices[Facilities.OFFICE].pressed.emit()
	var outside := town.camera.unproject_position(editor.center(anchor+Vector2i.LEFT)+Vector3.UP*.06)
	town._finish_placement(outside,false)
	check(town.home.facility_type(doctor) == "Doctor" and town.room_assignment_type == Facilities.OFFICE,
		"assignment waits for a tap inside an enclosed room")
	town._finish_placement(inside,false)
	check(town.structure_id == doctor and town.home.facility_type(doctor) == Facilities.OFFICE and editor.pieces == floor_pieces,
		"assigning a different type updates the same room without replacing its pieces")
	town._build_action("Undo")
	check(town.structure_type == "Doctor" and town.home.facility_type(doctor) == "Doctor","undo restores the prior building type and tools")
	town._build_action("Next story")
	town._build_action("Choose structure")
	town.hud.type_choices[Facilities.HOME].pressed.emit()
	var upper := anchor+Editor.STORY_OFFSET
	draw_shape(town,upper,upper+Vector2i(3,2))
	var house := town.structure_id
	check(town.home.facility_type(house) == Facilities.HOME and house != doctor and town.home.graph.structure_id(anchor) == doctor,
		"the home upstairs and the surgery downstairs keep separate types")
	check("○ Missing Bed" in town.home.building_checklist(house,Facilities.HOME,1),"the upper home applies household requirements")
	town._build_action("Done")
	var pieces := editor.pieces.duplicate()
	for tile: Vector2i in [anchor+Vector2i(2,1),upper+Vector2i(2,1)]:
		pieces[Vector4i(0,tile.x,tile.y,1)] = [Editor.LIFT,0]
	var door := Editor.edge_key(anchor+Vector2i(2,2),anchor+Vector2i(2,3))
	pieces[door] = ["Door",0]
	for step in [3,4]:
		pieces[Vector4i(0,anchor.x+2,anchor.y+step,0)] = ["Path",0]
	editor.apply(pieces)
	check(town.home.graph.structure_rooms.has(house) and town.home.graph.room_has_access(town.home.graph.structure_rooms[house]),
		"the home can reach the road through a shared lift and the surgery's entrance")
	var side := anchor+Vector2i(4,0)
	editor.tool = "Wall"
	editor.draw_wall_run(editor.center(side),editor.center(side+Vector2i.ONE))
	editor.commit()
	pieces = editor.pieces.duplicate()
	pieces[Editor.edge_key(side,side+Vector2i.LEFT)] = ["Door",0]
	editor.apply(pieces)
	var office := editor.assign_room_type(Facilities.OFFICE,side)
	check(town.home.graph.structure_rooms.has(office) and town.home.graph.room_at[side] != town.home.graph.room_at[anchor]
		and town.home.graph.room_has_access(town.home.graph.structure_rooms[office]),
		"rooms joined by a door keep separate types and can share a road entrance")
	var lobby := anchor+Vector2i(3,1)
	pieces = editor.pieces.duplicate()
	for z in range(3):
		var tile := anchor+Vector2i(3,z)
		pieces[Editor.edge_key(tile,tile+Vector2i.LEFT)] = ["Wall",0]
		pieces[Editor.edge_key(tile,tile+Vector2i.RIGHT)] = ["Wall",0]
	var lobby_front := lobby+Vector2i.DOWN
	pieces[Editor.edge_key(lobby_front,lobby_front+Vector2i.DOWN)] = ["Door",0]
	for z in [3,4]:
		pieces[Vector4i(0,lobby.x,anchor.y+z,0)] = ["Path",0]
	for tile: Vector2i in [anchor+Vector2i(2,1),upper+Vector2i(2,1)]:
		pieces.erase(Vector4i(0,tile.x,tile.y,1))
	editor.apply(pieces)
	town.town_focus = editor.center(lobby)
	town._build_action("Build")
	var sites_before_lobby := editor.structures
	town.hud.assign_room_button.pressed.emit()
	town.hud.type_choices[Facilities.SHARED_LOBBY].pressed.emit()
	await process_frame
	place_from_above(town,lobby)
	var lobby_id := town.structure_id
	town.use_structure(Facilities.OFFICE,office)
	town._build_action("Undo")
	check(editor.structures.has(lobby_id),"an unrelated office cannot undo the surgery's lobby assignment")
	town.use_structure(Facilities.SHARED_LOBBY,lobby_id)
	town._build_action("Undo")
	check(editor.structures == sites_before_lobby and editor.pieces == pieces and town.structure_id == doctor
		and town.home.graph.structure_id(lobby) == doctor,
		"undoing the lobby assignment restores the full surgery footprint and keeps all its furnishings")
	if editor.structures == sites_before_lobby:
		town._build_action("Choose structure")
		town.hud.assign_room_button.pressed.emit()
		town.hud.type_choices[Facilities.SHARED_LOBBY].pressed.emit()
		place_from_above(town,lobby)
		lobby_id = town.structure_id
	check(town.home.facility_type(lobby_id) == Facilities.SHARED_LOBBY and town.home.facility_type(doctor) == "Doctor",
		"the lobby is assigned separately from the surgery")
	check("○ Connect matching shared lifts" in town.home.building_checklist(lobby_id,Facilities.SHARED_LOBBY),
		"the lobby checklist calls for a connected lift")
	town._build_action("Done")
	pieces = editor.pieces.duplicate()
	var lobby_up := lobby+Editor.STORY_OFFSET
	for tile: Vector2i in [lobby,lobby_up]:
		pieces[Vector4i(0,tile.x,tile.y,1)] = [Editor.LIFT,0]
	editor.apply(pieces)
	var route := town.home.town_route(editor.center(lobby+Vector2i(0,3)),editor.center(upper))
	check(editor.center(lobby) in route and editor.center(lobby_up) in route
		and route.all(func(point): return town.home.graph.structure_id(editor.cell_at(point)) != doctor),
		"the route from the sidewalk to the upstairs home uses the lobby and bypasses the surgery")
	check(town.home.facility_configured(lobby_id) and town.home.graph.room_has_access(town.home.graph.structure_rooms[house]),
		"the connected lobby gives the upstairs home road access")
	pieces = editor.pieces.duplicate()
	pieces[door] = ["Wall",0]
	editor.apply(pieces)
	check(town.home.town_route(editor.center(lobby+Vector2i(0,3)),editor.center(upper)) == route,
		"closing the surgery entrance leaves the home's route intact")
	while editor.history.size() > before_history:
		editor.undo()
	check(editor.pieces == before and editor.structures == before_sites,"undo restores the layout before the mixed-use building")
	var lobby_template := editor.structure_template(anchor,Facilities.SHARED_LOBBY)
	check(town.home.facility_type(lobby_template) == Facilities.SHARED_LOBBY and Editor.lift_at(editor.pieces,anchor+Vector2i.RIGHT) == Editor.LIFT,
		"the lobby template places the ground-floor lift")
	editor.undo()
