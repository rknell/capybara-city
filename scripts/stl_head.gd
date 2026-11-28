extends RefCounted

# The supplied print is prepared locally. The GLB sits beside a local build
# so the original game can still run without the optional model.
const Art = preload("res://scripts/toy_art.gd")
const FaceArt = preload("res://scripts/face_art.gd")
const LOCAL_HEAD := "stl-fit/capybara-head.glb"
static var prepared: PackedScene
static var checked := false
static var skin: TriangleMesh

static func scene() -> PackedScene:
	if checked:
		return prepared
	checked = true
	if OS.get_cmdline_user_args().has("--original-sculpt"):
		return null
	var folder := OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor"):
		folder = ProjectSettings.globalize_path("res://builds")
	var path := folder.path_join(LOCAL_HEAD)
	if not FileAccess.file_exists(path):
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_warning("Couldn't load the locally prepared capybara head.")
		return null
	var head := doc.generate_scene(state)
	if head == null:
		return null
	for part in ["Skull", "Muzzle", "EyesL", "EyesR", "EarL", "EarR", "Fruit"]:
		if not head.get_node_or_null(part) is MeshInstance3D:
			push_warning("Incomplete capybara head: missing " + part)
			head.free()
			return null
	var packed := PackedScene.new()
	if packed.pack(head) == OK:
		prepared = packed
	head.free()
	return prepared

static func attach(resident, head_scene: PackedScene) -> void:
	var imported := head_scene.instantiate()
	# GLB vertices are authored in the doll's rest coordinates.
	for part in imported.get_children():
		part.owner = null
		part.reparent(resident.body, false)
	imported.free()
	if skin == null:
		skin = resident.body.get_node("Skull").mesh.generate_triangle_mesh()
	var fruit: MeshInstance3D = resident.body.get_node("Fruit")
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.86
	fruit.material_override = paint
	fruit.hide()

static func build_face(resident) -> void:
	FaceArt.build_pose_groups(resident, resident.head_space)
	for side: float in [-1.0, 1.0]:
		# Centre the movable eyelids on the native print's eye landmarks.
		var suffix := "R" if side < 0 else "L"
		var marker: MeshInstance3D = resident.head_space.get_node("Eyes" + suffix)
		var eye_y := marker.get_aabb().get_center().y
		marker.hide()
		var point := Vector2(side * 0.339, eye_y)
		var calm := FaceArt._oval_on_skin(resident, resident.faces[0], point,
			Vector3(0.084, 0.044, 0.025), "382b26")
		calm.name = "Eye" + suffix
		var lid := FaceArt._stroke(resident, resident.faces[0], side, Vector2(0.315, eye_y + 0.002),
			Vector2(0.329, eye_y + 0.024), Vector2(0.351, eye_y + 0.024),
			Vector2(0.365, eye_y + 0.006), 0.005, "5d4033")
		lid.name = "Lid" + suffix
		var surprised := FaceArt._oval_on_skin(resident, resident.faces[2], point,
			Vector3(0.080, 0.082, 0.032), "382b26")
		for eye: MeshInstance3D in [calm, surprised]:
			var glint := Art.oval(eye, Vector3(-0.14, 0.17, 0.43),
				Vector3(0.14, 0.16, 0.10), "e6cdb0")
			glint.name = "Catchlight" + suffix
			glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			resident.eyes.append(eye)
		FaceArt._stroke(resident, resident.faces[1], side, Vector2(0.311, eye_y - 0.003),
			Vector2(0.327, eye_y + 0.028), Vector2(0.365, eye_y + 0.032),
			Vector2(0.378, eye_y + 0.004), 0.011, "372820")
		FaceArt._stroke(resident, resident.faces[2], side, Vector2(.326,1.347), Vector2(.342,1.368),
			Vector2(.354,1.368), Vector2(.368,1.350), 0.006, "71503b")
		FaceArt.build_mood_eyes(resident, side, Vector2(0.339, eye_y))

static func set_mouth(resident, expression: int) -> void:
	var muzzle: MeshInstance3D = resident.head_space.get_node("Muzzle")
	for index in muzzle.get_blend_shape_count():
		var label: StringName = muzzle.mesh.get_blend_shape_name(index)
		muzzle.set_blend_shape_value(index, 1.0 if label == resident.EXPRESSIONS[expression] else 0.0)

static func update_eyes(resident, blink: float) -> void:
	for eye: MeshInstance3D in resident.eyes:
		var calm: bool = eye.get_parent() == resident.faces[0]
		eye.visible = (resident.expression == 0) if calm else (resident.expression == 2)
		eye.scale.y = (0.044 if calm else 0.082) * blink
