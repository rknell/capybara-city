extends CharacterBody3D

const DollBody = preload("res://assets/characters/doll_body.glb")
const DollHead = preload("res://assets/characters/capybara-head.glb")
const FaceArt = preload("res://scripts/face_art.gd")
const Wardrobe = preload("res://scripts/wardrobe_art.gd")
const CoatShader = preload("res://scripts/resident_coat.gdshader")
const MAKEUP_SIZE := 384
const MAKEUP_WIDTH := 1.02
const MAKEUP_TOP_LEFT := Vector2(-.51,1.69)
const COATS := {
	"Honey": "ecc38e",
	"Warm brown": "c49267",
	"Cream": "fff4d8",
	"Chestnut": "ac6048",
	"Cocoa": "7d5346",
	"Ash grey": "a5afb4",
	"Charcoal": "5c555d",
}
const WALK_SPEED := 3.3
const LEGACY_CLOTHES := ["None", "Bakery apron", "Blue overalls", "Doctor’s coat", "Police uniform", "Pumpkin costume", "Grocer’s apron", "Shop vest", "Chef’s jacket", "Teacher’s cardigan", "Trainer’s top", "School uniform", "Barista apron", "Christmas jumper"]
const EXPRESSIONS := ["Calm", "Happy", "Surprised", "Angry", "Annoyed", "Sleepy", "Sad"]
const CHRISTMAS_JUMPER := 13
const SANTA_HAT := 7
const EXTRAS := ["None", "Garden scarf", "Doctor’s mirror", "Police cap", "Pumpkin stem", "Folded towel"]
const FIRST_HAT := Wardrobe.FIRST_HAT
const STETHOSCOPE := "Duck stethoscope"
const Clinic = preload("res://scripts/clinic_art.gd")

static var CLOTHES := LEGACY_CLOTHES + Wardrobe.CASUAL.keys()
static var head_skin: TriangleMesh
static var doll_torso_skin: TriangleMesh
static var doll_sections: Dictionary[float, Vector2] = {}

var resident_name := ""
var resident_id := ""
var coat_color := ""
var coat_material: ShaderMaterial
var outfit_name := ""
var is_child := false
var clothes := 0
var extra := 0
var wearing_casual := false
var uniform := -1
var uniform_extra := -1
var uniform_role := ""
var uniform_style := ""
var workwear_preferences := {}
var clothing_mesh: Node3D
var accessory_mesh: Node3D
var visual: Node3D
var body: Node3D
var head_joint: Node3D
var head_space: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var rest_phase := 0.0
var blink_clock := 0.0
var expression := 0
var faces: Array[Node3D] = []
var eyes: Array[MeshInstance3D] = []
var has_blush := false
var clinic_sticker := 0
var makeup_image: Image
var makeup_texture: ImageTexture
var makeup_material: ShaderMaterial
var sitting := false
var sit_anchor := Vector3.ZERO
var sit_target := Vector3.ZERO
var sit_duration := 0.0
var sit_elapsed := 0.0
var sit_start_yaw := 0.0
var sit_end_yaw := 0.0

func assemble(label: String, coat: String, _muzzle: String, outfit: Vector2i, child: bool) -> void:
	resident_name = label
	if resident_id.is_empty():
		resident_id = label
	is_child = child
	var size := 0.77 if is_child else 1.0
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 3
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.56 * size
	capsule.radius = 0.32 * size
	collider.shape = capsule
	collider.position.y = 0.79 * size
	add_child(collider)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * size
	add_child(visual)
	body = DollBody.instantiate()
	if doll_torso_skin == null:
		doll_torso_skin = body.get_node("Torso").mesh.generate_triangle_mesh()
	var head := DollHead.instantiate()
	for part in head.get_children():
		part.owner = null
		part.reparent(body, false)
	head.free()
	if head_skin == null:
		head_skin = body.get_node("Head").mesh.generate_triangle_mesh()
	visual.add_child(body)
	coat_material = ShaderMaterial.new()
	coat_material.shader = CoatShader
	set_coat_color(coat)
	for mesh: MeshInstance3D in body.get_children():
		mesh.material_override = coat_material
	head_joint = _joint("HeadPivot", Vector3(0, 0.887, -0.05), ["Head", "EarL", "EarR"])
	head_joint.scale = Vector3.ONE * 0.96
	head_space = head_joint.get_child(0)
	for side: int in [-1, 1]:
		var suffix := "R" if side < 0 else "L"
		var shoulder := Vector3(side * 0.287, 0.737, -0.007)
		var hip := Vector3(side * 0.152, 0.361, -0.024)
		arms.append(_joint("Shoulder" + suffix, shoulder, ["Forepaw" + suffix]))
		legs.append(_joint("Hip" + suffix, hip, ["Haunch" + suffix]))
	FaceArt.build(self, head_space)
	blink_clock = float(absi(hash(label)) % 100) * 0.028
	set_expression(0)
	clothes = outfit.x
	extra = outfit.y
	_update_outfit()

func set_coat_color(coat: String) -> void:
	var color := Color(coat)
	# Older saves store the original Cream swatch as a hex color.
	if color == Color("f4e5cb"):
		coat = COATS["Cream"]
		color = Color(coat)
	coat_color = coat
	coat_material.set_shader_parameter("coat_color", color)
	if makeup_material != null:
		makeup_material.set_shader_parameter("coat_color",color)

func _joint(label: String, at: Vector3, parts: Array) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = at
	body.add_child(pivot)
	var rest_coordinates := Node3D.new()
	rest_coordinates.name = "Rest"
	rest_coordinates.position = -at
	pivot.add_child(rest_coordinates)
	for part_name: String in parts:
		var part := body.get_node(part_name)
		part.reparent(rest_coordinates, false)
	return pivot

# Surface positions are sampled from the exported head, so the eyelids and
# mouth follow the cheeks even where their curvature changes sharply.
func head_point(x: float, y: float) -> Vector3:
	var hit := head_skin.intersect_ray(Vector3(x, y, 1.1), Vector3.FORWARD)
	return hit.position

# Fit the headband to the actual skull cross section.
func head_surface(angle: float, y: float, lift: float) -> Vector3:
	var center := Vector3(0, y, 0.028)
	var direction := Vector3(sin(angle), 0, cos(angle))
	var hit := head_skin.intersect_ray(center + direction * 1.2, -direction)
	return hit.position + direction * lift

func _surface(angle: float, height: float, lift := 0.0) -> Vector3:
	var radii := _doll_section(height)
	return Vector3(sin(angle) * (radii.x + lift), height, cos(angle) * (radii.y + lift) - 0.020)

# The torso is lofted from ellipses. Measure each distinct pattern height once.
# Sample just off-axis to avoid rays falling precisely along a triangle seam.
static func _doll_section(height: float) -> Vector2:
	var h := clampf(height, 0.280, 1.025)
	if not doll_sections.has(h):
		var side := doll_torso_skin.intersect_ray(Vector3(0.8, h, -0.0193), Vector3.LEFT)
		var front := doll_torso_skin.intersect_ray(Vector3(0.0007, h, 0.8), Vector3.FORWARD)
		doll_sections[h] = Vector2(side.position.x, front.position.z + 0.020)
	return doll_sections[h]

static func extra_choices() -> Array:
	return EXTRAS + ["Orange", "Santa hat"] + Wardrobe.HATS + [STETHOSCOPE]

func set_expression(index: int) -> void:
	if index < 0 or index >= faces.size():
		return
	expression = index
	for pose in faces.size():
		faces[pose].visible = pose == expression
	_update_eyes()

func apply_blush() -> void:
	if has_blush:
		return
	has_blush = true
	var cheeks := Node3D.new()
	cheeks.name = "Blush"
	head_space.add_child(cheeks)
	cheeks.visible = makeup_texture == null
	for side: float in [-1.0,1.0]:
		FaceArt.blush(self,cheeks,blush_center(side))

func blush_center(side: float) -> Vector2:
	return Vector2(side * 0.317, 1.219)

func set_makeup(image: Image) -> void:
	makeup_image = image
	if makeup_texture != null:
		makeup_texture.update(image)
		return
	makeup_texture = ImageTexture.create_from_image(image)
	makeup_material = coat_material.duplicate()
	makeup_material.set_shader_parameter("has_makeup",true)
	makeup_material.set_shader_parameter("makeup",makeup_texture)
	makeup_material.set_shader_parameter("makeup_top_left",MAKEUP_TOP_LEFT)
	makeup_material.set_shader_parameter("makeup_width",MAKEUP_WIDTH)
	head_space.get_node("Head").material_override = makeup_material
	var blush := head_space.get_node_or_null("Blush")
	if blush != null:
		blush.hide()

func _update_eyes() -> void:
	var blink := clampf(absf(fmod(blink_clock, 3.9) - 3.65) / 0.13, 0.12, 1.0)
	FaceArt.update(self, blink)

func wear(accessory: bool, index: int) -> void:
	var options := extra_choices() if accessory else CLOTHES
	if index < 0 or index >= options.size() or options[index] == "":
		return
	if accessory:
		extra = index
	else:
		clothes = index
	_update_outfit()

static func default_clothes() -> Array:
	return CLOTHES.slice(0,6) + CLOTHES.slice(LEGACY_CLOTHES.size())

func workwear_choices() -> Array:
	if uniform_role.is_empty():
		return []
	return [CLOTHES[uniform]] + Wardrobe.WORKWEAR[uniform_role].keys()

func wear_uniform(index: int, hat := -1, role := "", style := "") -> void:
	if uniform == index and uniform_extra == hat and uniform_role == role and uniform_style == style:
		return
	uniform = index
	uniform_extra = hat
	uniform_role = role
	uniform_style = style
	_update_outfit()

func preview_casual(enabled: bool) -> void:
	if wearing_casual != enabled:
		wearing_casual = enabled
		_update_outfit()

func _update_outfit() -> void:
	var wearing_uniform := uniform >= 0 and not wearing_casual
	var shirt := uniform if wearing_uniform else clothes
	var style := uniform_style if wearing_uniform else ""
	var accessory := maxi(0,uniform_extra) if wearing_uniform else extra
	for old in [clothing_mesh,accessory_mesh]:
		if old != null:
			old.get_parent().remove_child(old)
			old.queue_free()
	clothing_mesh = Node3D.new()
	body.add_child(clothing_mesh)
	if style.is_empty():
		Wardrobe.build_clothes(self,clothing_mesh,shirt,CLOTHES[shirt])
	else:
		Wardrobe.build_workwear(self,clothing_mesh,uniform_role,style)
	accessory_mesh = Node3D.new()
	var accessory_name: String = extra_choices()[accessory]
	var stethoscope := accessory_name == STETHOSCOPE
	var mount := head_space if accessory >= 2 and not stethoscope else body
	mount.add_child(accessory_mesh)
	if stethoscope:
		Wardrobe.build_stethoscope(self,accessory_mesh)
	else:
		Wardrobe.build_extra(self,accessory_mesh,accessory)
	if shirt == 3 and not stethoscope:
		Wardrobe.build_stethoscope(self,clothing_mesh)
	if clinic_sticker > 0:
		var at := Wardrobe._fabric_point(self,-.43,.57,.09)
		Clinic.sticker(clothing_mesh,at,.15,clinic_sticker)
	var worn: Array[String] = []
	if shirt != 0:
		worn.append(CLOTHES[shirt] if style.is_empty() else style)
	if accessory != 0 and not accessory_name.is_empty():
		worn.append(accessory_name)
	outfit_name = "  ·  ".join(worn) if not worn.is_empty() else "No clothes or extras"

func set_clinic_sticker(index: int) -> void:
	if clinic_sticker != index and index >= 0 and index <= Clinic.STICKERS.size():
		clinic_sticker = index
		_update_outfit()

func walk(direction: Vector3, delta: float) -> void:
	if sitting and direction.length_squared() > 0.01:
		stand()
	velocity = direction * WALK_SPEED
	if not sitting:
		move_and_slide()
		if direction.length_squared() > 0.01:
			visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), minf(delta * 12.0, 1.0))
	var moving := direction.length_squared() > 0.01 and get_real_velocity().length_squared() > 0.01
	blink_clock += delta
	_update_eyes()
	rest_phase += delta * (11.0 if moving else 2.1)
	var wave := sin(rest_phase)
	var seated := float(sitting)
	if sitting and sit_elapsed < sit_duration:
		sit_elapsed = minf(sit_elapsed + delta,sit_duration)
		seated = smoothstep(0.0,sit_duration,sit_elapsed)
		position = sit_anchor.lerp(sit_target,seated)
		visual.rotation.y = lerp_angle(sit_start_yaw,sit_end_yaw,seated)
	var seated_height := 0.135 - 0.25 * visual.scale.y
	visual.position.y = lerpf(0.044 * absf(wave) if moving else 0.0,seated_height,seated)
	body.rotation.x = lerpf(0.048 if moving else 0.0,-0.055,seated)
	body.rotation.z = wave * (0.043 if moving else 0.005)
	head_joint.rotation.x = lerpf(sin(rest_phase * 0.75) * 0.017,-0.045,seated)
	head_joint.rotation.y = sin(rest_phase * 0.40) * (0.022 if moving else 0.039)
	for index in legs.size():
		var stride := wave * (1.0 if index == 0 else -1.0) if moving else 0.0
		legs[index].position.y = lerpf(0.361,0.348,seated)
		legs[index].rotation.x = lerpf(stride * 0.33,-1.25,seated)
		legs[index].rotation.y = (-0.15 if index == 0 else 0.15) * seated
		arms[index].rotation.x = lerpf(-stride * 0.23,-0.16,seated)

func sit(at: Vector3, duration := 0.0, facing := 0.0) -> void:
	sit_anchor = position
	sit_target = at
	sit_duration = duration
	sit_elapsed = 0.0
	if duration <= 0.0:
		position = at
		visual.rotation.y = facing
	else:
		sit_start_yaw = visual.rotation.y
		sit_end_yaw = facing
	sitting = true

func stand() -> void:
	if sitting:
		position = sit_anchor
		sitting = false
