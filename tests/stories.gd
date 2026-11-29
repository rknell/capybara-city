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

	town.town_focus = editor.center(anchor)
	town._build_action("Build")
	town._build_action("Type:"+Editor.APARTMENTS)
	var pointer := town.camera.unproject_position(editor.center(anchor)+Vector3.UP*.06)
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
	town._build_action("Next story")
	town._build_action("Choose structure")
	town._build_action("Type:"+Facilities.OFFICE)
	town._build_action("Template")
	pointer = town.camera.unproject_position(editor.center(office)+Vector3.UP*.06)
	town._finish_placement(pointer,false)
	var office_id := town.structure_id
	check(not office_id.is_empty() and not home.facility_ready(office_id),"an upstairs office needs access and a worker")
	if office_id.is_empty():
		quit(1)
		return
	town._build_action(Editor.LIFT)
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
	town.pick_resident(resident)
	town.set_view(Town.View.PLAY)
	resident.position = editor.center(upper_lift)
	routine.queue.clear()
	routine.timer = 0
	check(town.interaction_label() == "Lift up","manual play offers lift controls on the landing")
	town.interact()
	check(resident.position == editor.center(office_lift),"manual play rides upstairs")
	town._use_lift(-1)
	check(resident.position == editor.center(upper_lift),"manual play rides downstairs")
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
	restored.free()
	town.free()
	for suffix: String in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Story and lift failures: ",failures)
	quit(failures)
