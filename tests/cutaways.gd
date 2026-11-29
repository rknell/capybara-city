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
	var id := editor.structure_template(Vector2i(1,1),Town.Facilities.HOME)
	editor.structure_template(Vector2i(9,1),Town.Facilities.HOME)
	editor.tool = "Table"
	editor.aim(editor.center(Vector2i(4,3)))
	editor.commit()
	editor.tool = "Wall"
	editor.aim(editor.center(Vector2i(-8,0))+Vector3(0,0,-.36))
	editor.commit()
	var front := Vector4i(0,1,4,3)
	var rear := Vector4i(0,1,1,3)
	var east := Vector4i(0,5,2,2)
	var west := Vector4i(0,1,2,2)
	var door := Vector4i(0,3,4,3)
	var window := Vector4i(0,2,1,3)
	var other_home := Vector4i(0,9,4,3)
	var lone_wall := Vector4i(0,-8,0,3)
	var wall: Node3D = editor.nodes[front]
	var mesh := wall.get_child(0) as MeshInstance3D
	var obstacle := wall.get_child(1) as StaticBody3D
	var original := mesh.transform
	var lintel: MeshInstance3D = editor.nodes[door].get_node("DoorLintel")
	var original_lintel := lintel.transform
	var before := FileAccess.get_sha256(editor.path)

	town.town_focus = editor.center(Vector2i(2,2))
	town._build_action("Build")
	town.use_structure(Town.Facilities.HOME,id)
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
	var wall_screen := town.camera.unproject_position(wall.position+Vector3.UP*.13)
	check(editor.pick(town.camera,wall_screen) == front,"the visible wall trim remains selectable")
	town._build_action("Walls")
	var hover := InputEventMouseMotion.new()
	hover.position = wall_screen
	for tool in ["Door","Window"]:
		town._build_action(tool)
		town._input(hover)
		check(editor.target == front and editor.pieces[front][0] == "Wall"
			and editor.preview.get_child_count() == 1,"%s previews on the hovered trim before a click" % tool)
		if editor.preview.get_child_count() == 1:
			var jamb: MeshInstance3D = editor.preview.get_child(0).get_child(0)
			check(jamb.transparency == 0.0 and jamb.material_override.albedo_color == Color("41e2ff"),
				"%s preview frame is opaque and highlighted" % tool)
	town._begin_build(wall_screen)
	town._finish_placement(wall_screen,false)
	check(editor.pieces[front][0] == "Window","a lowered wall can be edited using its visible trim")
	await process_frame
	await process_frame
	check(editor.lowered_walls.has(front) and editor.lowered_walls[front] == editor.nodes[front],"replacement window is lowered without a stale wall reference")
	town._build_action("Undo")
	await process_frame
	await process_frame
	check(editor.pieces[front][0] == "Wall" and editor.lowered_walls[front] == editor.nodes[front],
		"undo restores the wall and reapplies the current cutaway")

	town._rotate_view(4)
	await process_frame
	await process_frame
	mesh = editor.nodes[front].get_child(0)
	check(not editor.lowered_walls.has(front) and mesh.transform.is_equal_approx(original),"orbit restores the old foreground wall to full height")
	check(lintel.transform.is_equal_approx(original_lintel),"orbit restores the full-height door frame")
	check(editor.lowered_walls.has(rear) and editor.lowered_walls.has(west) and editor.lowered_walls.has(window),
		"orbit lowers the new foreground while keeping the window editable")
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
	check(editor.lowered_walls.has(lone_wall) and not editor.lowered_walls.has(front),"Follow clears a standalone foreground wall when the resident leaves the house")
	pip.position = editor.center(Vector2i(-16,7))
	await process_frame
	await process_frame
	check(editor.lowered_walls.is_empty(),"walls rise when the followed resident moves out of their sightline")
	pip.position = editor.center(Vector2i(2,2))
	await process_frame
	await process_frame
	town.set_view(Town.View.PLAY)
	await process_frame
	await process_frame
	check(editor.lowered_walls.is_empty(),"Play as uses full-height walls")
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	print("Wall cutaway failures: ",failures)
	quit(int(failures > 0))
