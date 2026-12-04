extends SceneTree

const Town = preload("res://scripts/town.gd")
const TOWN = preload("res://scenes/town.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	var town: Town = TOWN.instantiate()
	var prefix := "user://cutaway-test-%d" % OS.get_process_id()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	var editor := town.editor
	var id := editor.structure_template(Vector2i(1,1),Town.Facilities.CAFE)
	editor.structure_template(Vector2i(9,1),Town.Facilities.HOME)
	editor.tool = "Wall"
	editor.aim(editor.center(Vector2i(-8,0))+Vector3(0,0,-.36))
	editor.commit()
	var front := Vector4i(0,1,5,3)
	var rear := Vector4i(0,1,1,3)
	var east := Vector4i(0,5,2,2)
	var west := Vector4i(0,1,2,2)
	var door := Vector4i(0,3,5,3)
	var window := Vector4i(0,2,1,3)
	var other_home := Vector4i(0,9,4,3)
	var lone_wall := Vector4i(0,-8,0,3)
	var front_finish: String = editor.pieces[front][0]
	var wall: Node3D = editor.nodes[front]
	var mesh := wall.get_child(0) as MeshInstance3D
	var obstacle := wall.get_child(1) as StaticBody3D
	var original := mesh.transform
	var lintel: MeshInstance3D = editor.nodes[door].get_node("DoorLintel")
	var original_lintel := lintel.transform
	var before := FileAccess.get_sha256(editor.path)

	town.town_focus = editor.center(Vector2i(2,2))
	town._build_action("Build")
	town.use_structure(Town.Facilities.CAFE,id)
	await process_frame
	await process_frame
	check(editor.lowered_walls.has(front) and editor.lowered_walls.has(east) and editor.lowered_walls.has(door),
		"Build lowers the near-side walls and door frame")
	check(not editor.lowered_walls.has(rear) and not editor.lowered_walls.has(west) and not editor.lowered_walls.has(other_home),
		"Build leaves back walls and the neighboring home upright")
	check(mesh.scale.y < original.basis.get_scale().y*.25,"cutaway meshes are visibly lower")
	var threshold_screen := town.camera.unproject_position(lintel.global_position)
	check(lintel.position.y < .04 and lintel.scale.z > original_lintel.basis.get_scale().z
		and editor.pick(town.camera,threshold_screen) == door,"the cutaway doorway has a selectable floor-level threshold")
	check(FileAccess.get_sha256(editor.path) == before,"camera cutaway does not write the layout")
	await physics_frame
	var ray := PhysicsRayQueryParameters3D.create(wall.position+Vector3(0,.65,.32),wall.position+Vector3(0,.65,-.32),1)
	var hit := town.get_world_3d().direct_space_state.intersect_ray(ray)
	check(hit.get("collider") == obstacle,"the lowered wall still collides above its visible trim")

	var table_key := Vector4i(0,4,3,1)
	var table: Node3D = editor.nodes[table_key]
	var table_screen := town.camera.unproject_position(table.position+Vector3.UP*.57)
	check(editor.pick(town.camera,table_screen) == table_key,"furniture is selectable through the newly exposed space")
	var moved_table := table_key-Vector4i(0,0,1,0)
	var moved_screen := town.camera.unproject_position(table.position+Vector3.UP*.57-Vector3.BACK*editor.STEP)
	var table_item: Array = editor.pieces[table_key].duplicate()
	var floor_tool := editor.tool
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = table_screen
	mouse.pressed = true
	town._input(mouse)
	mouse.pressed = false
	town._input(mouse)
	check(editor.highlighted == table_key and editor.pieces[table_key] == table_item,"a click selects the table before moving it")
	mouse.pressed = true
	town._input(mouse)
	var motion := InputEventMouseMotion.new()
	motion.position = town.camera.unproject_position(table.position+Vector3.UP*.57-Vector3.RIGHT*editor.STEP)
	town._input(motion)
	check(editor.moving and editor.target == editor.NONE,"an occupied square blocks the drag preview")
	motion.position = moved_screen
	town._input(motion)
	check(editor.moving and editor.target == moved_table,"dragging the selected table previews a move")
	mouse.position = moved_screen
	mouse.pressed = false
	town._input(mouse)
	check(editor.pieces.get(moved_table,[]) == table_item and not editor.pieces.has(table_key),
		"dropping the selected table moves it without using Move")
	check(town.category == "Floor" and editor.tool == floor_tool and not editor.moving,"moving retains the active flooring tool")
	var touch := InputEventScreenTouch.new()
	touch.position = moved_screen
	touch.pressed = true
	town._input(touch)
	var swipe := InputEventScreenDrag.new()
	swipe.position = table_screen
	swipe.relative = table_screen-moved_screen
	town._input(swipe)
	touch.position = table_screen
	touch.pressed = false
	town._input(touch)
	check(editor.pieces.get(table_key,[]) == table_item and not editor.pieces.has(moved_table),
		"touch can drag the same selection back")
	town._build_action("Undo")
	check(editor.pieces.get(moved_table,[]) == table_item,"undo restores the table's previous position")
	town._build_action("Undo")
	await process_frame
	var espresso_key := Vector4i(0,1,1,1)
	var espresso: Node3D = editor.nodes[espresso_key]
	var espresso_top := espresso.to_global(Vector3(0,1.274,-.015))
	var espresso_screen := town.camera.unproject_position(espresso_top)
	var moved_espresso := espresso_key+Vector4i(0,0,1,0)
	var moved_espresso_screen := town.camera.unproject_position(espresso_top+Vector3.BACK*editor.STEP)
	town._build_action("Move")
	town._begin_build(espresso_screen)
	check(editor.source_key == espresso_key,"Move grabs the espresso machine through its visible top")
	town._drop_build_piece(espresso_screen,moved_espresso_screen)
	check(editor.pieces.get(moved_espresso,[""])[0] == Town.Facilities.ESPRESSO_MACHINE
		and not editor.pieces.has(espresso_key),"dragging moves the espresso machine")
	town._build_action("Demolish")
	town._begin_build(moved_espresso_screen)
	town._finish_placement(moved_espresso_screen,false)
	check(not editor.pieces.has(moved_espresso),"clicking the moved espresso machine demolishes it")
	town._build_action("Undo")
	town._build_action("Undo")
	await process_frame
	var wall_screen := town.camera.unproject_position(wall.position+Vector3.UP*.13)
	check(editor.pick(town.camera,wall_screen) == front,"the visible wall trim remains selectable")
	town._build_action("Walls")
	var hover := InputEventMouseMotion.new()
	hover.position = wall_screen
	for tool in ["Door","Window"]:
		town._build_action(tool)
		town._input(hover)
		var previews := 3 if tool == "Door" else 1 # The door also shows a passage arrow on each side.
		check(editor.target == front and editor.pieces[front][0] == front_finish
			and editor.preview.get_child_count() == previews,"%s previews on the hovered trim before a click" % tool)
		if editor.preview.get_child_count() == previews:
			var jamb: MeshInstance3D = editor.preview.get_child(0).get_child(0)
			check(jamb.transparency == 0.0 and jamb.material_override.albedo_color == Color("41e2ff"),
				"%s preview frame is opaque and highlighted" % tool)
	town._begin_build(wall_screen)
	town._finish_placement(wall_screen,false)
	check(editor.pieces[front][0] == "Window","a lowered wall can be edited using its visible trim")
	await process_frame
	await process_frame
	check(editor.lowered_walls.has(front) and editor.lowered_walls[front] == editor.nodes[front],"replacement window is lowered without a stale wall reference")
	var plain_window: Array = editor.pieces[front]
	town._build_action("Linen drape window")
	town._input(hover)
	check(editor.target == front,"the draped window previews on the existing window")
	town._begin_build(wall_screen)
	town._finish_placement(wall_screen,false)
	check(editor.pieces[front] == ["Linen drape window",plain_window[1],plain_window[2]],
		"placing a draped window keeps the existing edge and both finishes")
	town._build_action("Undo")
	check(editor.pieces[front] == plain_window,"undo restores the original window style")
	town._build_action("Undo")
	await process_frame
	await process_frame
	check(editor.pieces[front][0] == front_finish and editor.lowered_walls[front] == editor.nodes[front],
		"undo restores the wall and reapplies the current cutaway")

	town._rotate_view(4)
	await process_frame
	await process_frame
	mesh = editor.nodes[front].get_child(0)
	check(not editor.lowered_walls.has(front) and mesh.transform.is_equal_approx(original),"orbit restores the old foreground wall to full height")
	check(lintel.transform.is_equal_approx(original_lintel),"orbit restores the full-height door frame")
	check(editor.lowered_walls.has(rear) and editor.lowered_walls.has(west) and editor.lowered_walls.has(window),
		"orbit lowers the new foreground while keeping the window editable")

	var wall_options := town.build_options("Walls")
	check(editor.CAFE_POSTERS.size() == 8 and editor.CAFE_POSTERS.all(func(poster): return poster in wall_options),
		"the café wall catalogue offers all eight French capybara posters")
	check(not editor.MOVIE_POSTERS.any(func(poster): return poster in wall_options),
		"the café wall catalogue leaves movie posters to the cinema")
	var poster: String = editor.CAFE_POSTERS[0]
	var poster_slot := rear+Vector4i(0,0,0,2)
	town._build_action(poster)
	await process_frame
	await process_frame
	check(not editor.lowered_walls.has(rear),"the poster tool raises the foreground wall")
	var rear_wall: Node3D = editor.nodes[rear]
	var rear_screen := town.camera.unproject_position(rear_wall.position+Vector3.UP*.59)
	hover.position = rear_screen
	town._input(hover)
	check(editor.target == poster_slot and editor.wall_decor_turn() == 1,"the poster previews on the camera-facing side of the rear wall")
	town._begin_build(rear_screen)
	town._finish_placement(rear_screen,false)
	await process_frame
	await process_frame
	check(editor.pieces.get(poster_slot) == [poster,1] and editor.nodes[poster_slot].visible,
		"the poster faces the camera on the first click and remains visible")
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	right_click.position = rear_screen
	town._input(right_click)
	right_click.pressed = false
	town._input(right_click)
	check(editor.target == poster_slot and editor.wall_decor_turn() == 0,"right-click still previews the opposite face")
	town._build_action("Move")
	await process_frame
	await process_frame
	check(editor.pick(town.camera,rear_screen,0) == poster_slot,"the poster stays selectable in Move")
	town._build_action("Undo")

	town._build_action("Done")
	await process_frame
	await process_frame
	check(editor.lowered_walls.is_empty(),"leaving Build restores full wall height")

	town.overhead_angle = 0.0
	town.select_index(0)
	var pip := town.residents[0]
	pip.position = editor.center(Vector2i(2,2))
	town.set_view(Town.View.FOLLOW)
	await process_frame
	await process_frame
	check(editor.lowered_walls.has(front) and not editor.lowered_walls.has(rear),"Follow shows the room occupied by the resident")
	var standalone: Node3D = editor.nodes[lone_wall]
	pip.position = standalone.position+Vector3(0,-.06,-.32)
	await process_frame
	await process_frame
	check(editor.lowered_walls.has(lone_wall) and not editor.lowered_walls.has(front),"Follow clears the room cutaway when the resident leaves the café")
	pip.position = editor.center(Vector2i(-16,7))
	await process_frame
	await process_frame
	check(editor.lowered_walls.is_empty(),"walls rise when the followed resident moves out of their sightline")
	pip.position = standalone.position+Vector3(0,0,-.30)
	town.set_view(Town.View.DRESS)
	await physics_frame
	await process_frame
	await process_frame
	check(town.hud.creator.visible and town.hud.creator_view.get_world_3d() != town.get_world_3d()
		and editor.lowered_walls.has(lone_wall),"Dress previews the resident independently of foreground walls")
	var café_tile := Vector2i(2,2)
	var lamp_key := Vector4i(0,café_tile.x,café_tile.y,editor.CEILING_LAYER)
	var layout := editor.pieces.duplicate()
	layout[lamp_key] = ["Pendant light",0]
	editor.apply(layout)
	var lamp: Node3D = editor.nodes[lamp_key]
	var normal_lamp_height := lamp.position.y
	pip.position = editor.center(café_tile)
	await process_frame
	await process_frame
	town.set_view(Town.View.PLAY)
	await process_frame
	await process_frame
	check(editor.lowered_walls.is_empty(),"Play as uses full-height walls")
	check(editor.play_ceilings.is_visible_in_tree(),"Play as enables indoor ceilings")
	check(editor.play_wall_tops[0].is_visible_in_tree() and editor.play_wall_tops[0].get_child_count() > 0,
		"the indoor walls extend to meet the ceiling")
	var ceiling := editor.ceiling_y(café_tile)
	check(ceiling > editor.STORY_HEIGHT+.70 and editor.ceiling_y(Vector2i(9,1)) > editor.STORY_HEIGHT+.70,
		"the café and cottage have generous ceiling height above the usual story")
	var beam_rows: Array[float] = []
	for beam: MeshInstance3D in editor.play_wall_tops[0].get_children():
		if beam.mesh == editor.Cottage.ceiling_beam and absf(beam.position.x-editor.center(café_tile).x) < editor.STEP:
			beam_rows.append(beam.position.z)
	beam_rows.sort()
	check(beam_rows.size() == 4 and is_equal_approx(beam_rows[1]-beam_rows[0],editor.STEP),
		"the café's rounded timber beams run one tile apart")
	check(is_equal_approx(lamp.position.y,ceiling-.04),"the pendant hangs from the raised ceiling")
	if DisplayServer.get_name() != "headless":
		var ceilings := editor.play_ceilings.multimesh
		var ceiling_cells := {}
		var cells := editor.play_ceiling_heights.keys()
		for i in ceilings.instance_count:
			var tile := ceilings.get_instance_transform(i)
			var cell: Vector2i = cells[i]
			ceiling_cells[cell] = tile.basis.y.y < 0.0 and is_equal_approx(tile.origin.y,editor.ceiling_y(cell)) \
				and editor.cell_at(Vector3(tile.origin.x,editor.center(cell).y,tile.origin.z)) == cell
		check(ceiling_cells.get(Vector2i(2,2),false) and ceiling_cells.get(Vector2i(9,1),false)
			and ceiling_cells.size() == editor.roof_for_cell.size(),
			"the café and home have downward-facing ceilings over their roof footprints")
	check(pip.visible and editor.nodes[table_key].visible,"indoor ceilings keep residents and furniture visible")
	var cottage_roof: Node3D = editor.roof_for_cell[Vector2i(9,1)]
	check(cottage_roof.is_visible_in_tree() and cottage_roof.position.y-.30 > editor.ceiling_y(Vector2i(9,1)),
		"Play as displays the exterior roof above the high ceiling")
	town.yaw = 0.0
	town.pitch = 1.03
	town._update_camera()
	check(town.camera.position.y < editor.ceiling_y(Vector2i(2,2)),"the Play as camera stays under the café ceiling when tilted")
	var camera_floor := Vector3(town.camera.position.x,pip.position.y,town.camera.position.z)
	check(editor.roof_for_cell.has(editor.cell_at(camera_floor)),"the indoor camera stays on the room side of the wall")
	pip.position = editor.center(Vector2i(3,3))
	town.pitch = .26
	town._update_camera()
	camera_floor = Vector3(town.camera.position.x,pip.position.y,town.camera.position.z)
	check(editor.roof_for_cell.has(editor.cell_at(camera_floor)),"the indoor camera stays inside when backed up to the doorway")
	pip.position = editor.center(Vector2i(3,4))
	town._update_camera()
	var near_reach := town.play_camera_reach
	pip.position.z -= .40
	town._update_camera(1.0/60.0)
	var first_reach := town.play_camera_reach
	for step in 30:
		town._update_camera(1.0/60.0)
	check(first_reach > near_reach and town.play_camera_reach > first_reach+.20,
		"the camera eases back out when walking away from a doorway")
	pip.position = editor.center(Vector2i(-16,7))
	town.pitch = 1.03
	town._update_camera()
	town._update_cutaways()
	check(town.camera.position.y > editor.CEILING_SURFACE and not editor.roof_for_cell.has(editor.cell_at(pip.position)),
		"outdoors has open sky and restores the full camera tilt")
	check(cottage_roof.is_visible_in_tree() and editor.roofs.visible and not editor.roofs_visible and pip.visible,
		"the cottage roof remains visible outside without switching to the overhead cutaway")
	town.set_view(Town.View.FOLLOW)
	check(not editor.play_ceilings.is_visible_in_tree() and not editor.play_wall_tops[0].is_visible_in_tree(),
		"Follow opens the ceiling again")
	check(not cottage_roof.is_visible_in_tree() and is_equal_approx(cottage_roof.position.y,cottage_roof.get_meta("town_height")),
		"Follow restores the original overview roof geometry")
	check(is_equal_approx(lamp.position.y,normal_lamp_height),"Follow restores the normal lighting fixture height")
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	print("Wall cutaway failures: ",failures)
	quit(int(failures > 0))
