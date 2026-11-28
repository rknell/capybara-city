extends SceneTree

# Export the resident in its actual neutral game pose for clothing authors.
const Resident = preload("res://scripts/resident.gd")

func _initialize() -> void:
	call_deferred("_export_doll")

func _export_doll() -> void:
	var doll := Resident.new()
	root.add_child(doll)
	doll.assemble("Base", "ffffff", "", Vector2i.ZERO, false)
	if not doll.uses_stl:
		printerr("Prepare the STL head before exporting the dressable doll.")
		quit(1)
		return
	doll.body.name = "Capybara"
	doll.clothing_mesh.free()
	doll.accessory_mesh.free()
	# glTF viewers do not share Godot's node visibility. Keep the neutral
	# expression, its muzzle morphs and the five moveable dressing pivots.
	_keep_visible(doll.body)
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	var result := gltf.append_from_scene(doll.body, state)
	var path := ProjectSettings.globalize_path("res://builds/stl-fit/capybara-doll.glb")
	if result == OK:
		result = gltf.write_to_filesystem(state, path)
	if result != OK:
		printerr("Doll export failed: ", error_string(result))
	else:
		print("Wrote ", path)
	quit(0 if result == OK else 1)

func _keep_visible(node: Node3D) -> void:
	for child: Node3D in node.get_children():
		if child.visible:
			_keep_visible(child)
		else:
			child.free()
