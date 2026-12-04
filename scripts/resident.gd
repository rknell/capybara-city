extends CharacterBody3D

const DollBody = preload("res://assets/characters/doll_body.glb")
const DollHead = preload("res://assets/characters/capybara-head.glb")
const FaceArt = preload("res://scripts/face_art.gd")
const Wardrobe = preload("res://scripts/wardrobe_art.gd")
const Shoes = preload("res://scripts/shoe_art.gd")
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
# The indices are saved and match the coat shader.
const FUR_PATTERNS := [
	["Solid", 1],
	["Tiger stripes", 2],
	["Leopard rosettes", 3],
	["Dalmatian spots", 2],
	["Giraffe patches", 2],
	["Zebra stripes", 2],
	["Calico patches", 3],
	["Tuxedo", 2],
	["Socks", 2],
	["Dorsal stripe", 2],
	["Masked face", 3],
	["Speckled", 2],
	["Marbled", 3],
	["Brindle", 3],
	["Panda", 3],
	["Electric", 3],
	["Neon Sun", 3],
]
const ELECTRIC_FUR := 15
const NEON_SUN_FUR := 16
const NEON_SUN_ACCENTS := [Color("ff792c"), Color("ffe55c")]
const DEFAULT_FUR_ACCENTS := [Color("594038"), Color("fff0d8")]
const WALK_SPEED := 3.3
const SCOOTER_SPEED := 5.8
const SCOOTER_DECK_HEIGHT := .19
const HIP_HEIGHT := 0.361
const HIP_SPACING := 0.152
const LEG_DROP := 0.075
const CINEMA_SIT_DOWN_SECONDS := .36
const REST_ARM_PITCH := -0.50
const REST_HEAD_YAW := 0.18
const STICKER_WRIST_POSITION := Vector3(-.4584,.3926,.2168)
const STICKER_WRIST_ROTATION := Vector3(.384,-.619,0)
const FOREPAW_ELBOW := Vector3(.372,.550,.051)
const BODY_SHAPE_MIN := 0.85
const BODY_SHAPE_MAX := 1.15
const OUTFIT_SCENARIOS := ["Casual","Work","Swim","Sport","Formal","Exercise"]
const LEGACY_CLOTHES := ["None", "Bakery apron", "Blue overalls", "Doctor’s coat", "Police uniform", "Pumpkin costume", "Grocer’s apron", "Shop vest", "Chef’s jacket", "Teacher’s cardigan", "Trainer’s top", "School uniform", "Barista apron", "Christmas jumper"]
const EXPRESSIONS := ["Calm", "Happy", "Surprised", "Angry", "Annoyed", "Sleepy", "Sad", "Winking", "Worried", "Laughing", "Proud"]
const CHRISTMAS_JUMPER := 13
const SANTA_HAT := 7
const EXTRAS := ["None", "Garden scarf", "Doctor’s mirror", "Police cap", "Pumpkin stem", "Folded towel"]
const FIRST_HAT := Wardrobe.FIRST_HAT
const STETHOSCOPE := "Duck stethoscope"
const Clinic = preload("res://scripts/clinic_art.gd")

# Saved clothes once had three cape outfits and eight retired styles before the onesies.
const LEGACY_CAPES := ["Cherry cape","Moonlight cape","Forest cape"]
static var CAPE_CHOICES := ["None"] + Wardrobe.CAPES.keys()
static var CLOTHES := _saved_clothes_list()

static func _saved_clothes_list() -> Array:
	var clothes_list := LEGACY_CLOTHES + Wardrobe.CATALOG.keys()
	var start := clothes_list.find("Floppy puppy onesie")
	for label in LEGACY_CAPES:
		clothes_list.insert(start,label)
		start += 1
	for slot in 8:
		clothes_list.insert(start,"")
	return clothes_list
static var head_skin: TriangleMesh
static var doll_torso_skin: TriangleMesh
static var doll_sections: Dictionary[float, Vector2] = {}

var resident_name := ""
var resident_id := ""
var coat_color := ""
var fur_pattern := 0
var fur_accents := PackedColorArray(DEFAULT_FUR_ACCENTS)
var coat_material: ShaderMaterial
var outfit_name := ""
var is_child := false
var body_shape := Vector2.ONE
var clothes := 0
var scenario_outfits := {}
var active_scenario := ""
var extra := 0
var cape := 0
var shoes := Shoes.BARE
var croc_charms := Vector3i.ZERO
var wearing_casual := false
var fitting_outfit := -1
var wearing_swimsuit := false
var sports_jersey := ""
var uniform := -1
var uniform_extra := -1
var uniform_role := ""
const NO_WORKWEAR := "None"
var uniform_style := ""
var workwear_preferences := {}
var clothing_mesh: Node3D
var accessory_mesh: Node3D
var visual_base := Node3D.new()
var seat_motion := Node3D.new()
var cosmetic_clearance := Node3D.new()
var visual: Node3D
var body: Node3D
var head_joint: Node3D
var head_space: Node3D
var orange_pile_mount := Node3D.new()
var ears: Array[Node3D] = []
var floppy_ears: Array[Node3D] = []
var ear_last_position := Vector3.INF
var ear_phase := 0.0
var legs: Array[Node3D] = []
var shoe_mounts: Array[Node3D] = []
var arms: Array[Node3D] = []
var sleeping_paw: Node3D
var resting_paw_basis: Basis
var sleeping_heart: Label3D
var rest_phase := 0.0
var blink_clock := 0.0
var expression := 0
var faces: Array[Node3D] = []
var eyes: Array[MeshInstance3D] = []
var has_blush := false
var clinic_sticker := 0
var clinic_sticker_mesh: Node3D
var clinic_sticker_wrist := Node3D.new()
var makeup_image: Image
var makeup_texture: ImageTexture
var face_material: ShaderMaterial
var sitting := false
var walked_this_tick := false
var muddy_steps := 0
var muddy_distance := 0.0
var muddy_left := false
var riding_scooter := false
var sit_anchor := Vector3.ZERO
var sit_target := Vector3.ZERO
var sit_duration := 0.0
var sit_elapsed := 0.0
var sit_start_yaw := 0.0
var reach_gesture: Tween
var scooter_phase := 0.0
var scooter_heading := 0.0
var scooter_lean := 0.0
var perch_transition: Tween
var perched := false
var perch_amount := 0.0
var bunk_ladder: Node3D
var sit_end_yaw := 0.0
var cinema_chair: Node3D
var leaving_cinema_chair := false

func assemble(label: String, coat: String, _muzzle: String, outfit: Vector2i, child: bool) -> void:
	resident_name = label
	if resident_id.is_empty():
		resident_id = label
	is_child = child
	var size := 0.77 if is_child else 1.0
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	# Low obstacles can otherwise push the capsule up during a horizontal walk.
	axis_lock_linear_y = true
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
	add_child(visual_base)
	cosmetic_clearance.name = "CosmeticClearance"
	visual_base.add_child(seat_motion)
	seat_motion.add_child(cosmetic_clearance)
	cosmetic_clearance.add_child(visual)
	body = DollBody.instantiate()
	body.position.y = -LEG_DROP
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
	coat_material.set_shader_parameter("clay_grain", preload("res://assets/characters/clay-grain.tres"))
	set_coat_color(coat)
	for mesh: MeshInstance3D in body.get_children():
		mesh.material_override = coat_material
	head_joint = _joint("HeadPivot", Vector3(0, 0.887, -0.05), ["Head", "EarL", "EarR"])
	head_joint.scale = Vector3.ONE * 0.93
	head_joint.position += Vector3(0,-.095,.139)
	head_joint.rotation.y = REST_HEAD_YAW
	head_space = head_joint.get_child(0)
	# Keep the lifted snout underneath the animated head turns and nods.
	head_space.transform = head_space.transform.rotated(Vector3.RIGHT, deg_to_rad(-9.0))
	orange_pile_mount.name = "OrangePileMount"
	orange_pile_mount.position = Vector3(0,1.545,.09)
	head_space.add_child(orange_pile_mount)
	orange_pile_mount.child_order_changed.connect(_update_headwear_visibility)
	for side: int in [-1, 1]:
		var suffix := "R" if side < 0 else "L"
		var ear := head_space.get_node("Ear"+suffix) as Node3D
		var ear_root := Node3D.new()
		ear_root.name = "EarPivot"+suffix
		ear_root.position = Vector3(side*.305,1.456,-.164)
		head_space.add_child(ear_root)
		ear.reparent(ear_root,false)
		ear.position -= ear_root.position
		ears.append(ear_root)
		var shoulder := Vector3(side * 0.287, 0.737, -0.007)
		var hip := Vector3(side * HIP_SPACING, HIP_HEIGHT, -0.024)
		var arm := _joint("Shoulder" + suffix, shoulder, ["Forepaw" + suffix])
		# The shoulder sockets sit outside the rounded ribcage.
		arm.position += Vector3(side * .059,.023,-.025)
		# Shorten the sleeve toward the palm while keeping the grip in rig coordinates.
		var arm_rest := arm.get_child(0) as Node3D
		arm_rest.scale.y = .80
		arm_rest.position.y += .347 * (1.0 - arm_rest.scale.y)
		arm.rotation.x = REST_ARM_PITCH
		arms.append(arm)
		var leg := _joint("Hip" + suffix, hip, ["Haunch" + suffix])
		leg.scale.y = (HIP_HEIGHT - LEG_DROP) / HIP_HEIGHT
		legs.append(leg)
		var shoe_mount := Node3D.new()
		shoe_mount.name = "Footwear"
		shoe_mount.position.x = side * .186
		leg.get_child(0).add_child(shoe_mount)
		shoe_mounts.append(shoe_mount)
	clinic_sticker_wrist.name = "StickerWrist"
	arms[0].get_child(0).add_child(clinic_sticker_wrist)
	# Place it on the outer wrist below the long-sleeve cuff.
	clinic_sticker_wrist.position = STICKER_WRIST_POSITION
	clinic_sticker_wrist.rotation = STICKER_WRIST_ROTATION
	FaceArt.build(self, head_space)
	blink_clock = float(absi(hash(label)) % 100) * 0.028
	set_expression(0)
	cape = legacy_cape(outfit.x)
	clothes = _current_clothes_index(outfit.x)
	extra = outfit.y
	_update_outfit()

func set_coat_color(coat: String) -> void:
	coat_color = coat
	var color := Color(coat)
	coat_material.set_shader_parameter("coat_color", color)
	if face_material != null:
		face_material.set_shader_parameter("coat_color",color)

func set_fur_pattern(pattern: int, accents: PackedColorArray) -> void:
	fur_pattern = clampi(pattern, 0, FUR_PATTERNS.size() - 1)
	fur_accents = accents.duplicate()
	for material: ShaderMaterial in [coat_material, face_material]:
		if material == null:
			continue
		material.set_shader_parameter("fur_pattern", fur_pattern)
		material.set_shader_parameter("fur_markings", fur_accents[0])
		material.set_shader_parameter("fur_accent", fur_accents[1])

func fur_colours() -> PackedColorArray:
	return PackedColorArray([Color(coat_color), fur_accents[0], fur_accents[1]])

func has_animated_fur() -> bool:
	return fur_pattern == ELECTRIC_FUR or fur_pattern == NEON_SUN_FUR

func set_body_shape(shape: Vector2) -> void:
	var previous_proportions := body_proportions()
	body_shape = shape.clampf(BODY_SHAPE_MIN,BODY_SHAPE_MAX) if shape.is_finite() else Vector2.ONE
	visual.scale *= body_proportions() / previous_proportions

func body_proportions() -> Vector3:
	return Vector3(body_shape.x,body_shape.y,body_shape.x)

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
	var material := _face_shader()
	material.set_shader_parameter("has_makeup",true)
	material.set_shader_parameter("makeup",makeup_texture)
	material.set_shader_parameter("makeup_top_left",MAKEUP_TOP_LEFT)
	material.set_shader_parameter("makeup_width",MAKEUP_WIDTH)
	var blush := head_space.get_node_or_null("Blush")
	if blush != null:
		blush.hide()

func _face_shader() -> ShaderMaterial:
	if face_material == null:
		face_material = coat_material.duplicate()
		head_space.get_node("Head").material_override = face_material
	return face_material

func set_skin_glow(enabled: bool) -> void:
	_face_shader().set_shader_parameter("skin_glow",float(enabled))

func set_face_mask(coverage: float) -> void:
	_face_shader().set_shader_parameter("face_mask",coverage)

func _update_eyes() -> void:
	var blink := clampf(absf(fmod(blink_clock, 3.9) - 3.65) / 0.13, 0.12, 1.0)
	FaceArt.update(self, blink)

func wear(accessory: bool, index: int) -> void:
	var options := extra_choices() if accessory else CLOTHES
	if index < 0 or index >= options.size() or (accessory and options[index] == ""):
		return
	if accessory:
		extra = index
	else:
		clothes = _current_clothes_index(index)
	_update_outfit()

static func legacy_cape(index: int) -> int:
	return maxi(0,CAPE_CHOICES.find(CLOTHES[index]))

static func _current_clothes_index(index: int) -> int:
	return 0 if CLOTHES[index] == "" or legacy_cape(index) > 0 else index

static func default_clothes() -> Array:
	var choices := CLOTHES.slice(0,CHRISTMAS_JUMPER) + CLOTHES.slice(CHRISTMAS_JUMPER+1)
	return choices.filter(func(label): return (label != "" and label not in LEGACY_CAPES and label not in Wardrobe.SWIM
			and label not in Wardrobe.SPORT and label not in Wardrobe.EXERCISE))

static func scenario_choices(scenario: String) -> Array:
	match scenario:
		"Casual": return default_clothes()
		"Work":
			var labels := LEGACY_CLOTHES.slice(1,CHRISTMAS_JUMPER)
			labels.erase("Pumpkin costume")
			for designs: Dictionary in Wardrobe.WORKWEAR.values():
				for label: String in designs:
					if label not in labels:
						labels.append(label)
			return labels
		"Swim": return Wardrobe.SWIM.keys()
		"Sport": return Wardrobe.SPORT.keys()
		"Formal": return Wardrobe.FORMAL.keys()
		"Exercise": return Wardrobe.EXERCISE.keys()
	return []

func set_scenario_outfits(saved: Variant) -> void:
	scenario_outfits = {}
	if saved is Dictionary:
		for scenario: String in OUTFIT_SCENARIOS:
			var index: Variant = saved.get(scenario)
			if scenario != "Casual" and index is int and index in range(CLOTHES.size()) and CLOTHES[index] in scenario_choices(scenario):
				scenario_outfits[scenario] = index
	_update_outfit()

func wear_scenario(scenario: String) -> void:
	if active_scenario != scenario:
		active_scenario = scenario
		_update_outfit()

func workwear_choices() -> Array:
	if uniform_role.is_empty():
		return []
	return [CLOTHES[uniform]] + Wardrobe.WORKWEAR[uniform_role].keys() + [NO_WORKWEAR]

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

func preview_fitting_outfit(index: int) -> void:
	if fitting_outfit != index:
		fitting_outfit = index
		_update_outfit()

func wear_swimsuit(enabled: bool) -> void:
	if wearing_swimsuit != enabled:
		wearing_swimsuit = enabled
		_update_outfit()

func wear_cape(index: int) -> void:
	if index >= 0 and index < CAPE_CHOICES.size() and cape != index:
		cape = index
		_update_outfit()

func wear_shoes(style: int, charms: Vector3i) -> void:
	style = style if style >= 0 and style < Shoes.STYLES.size() else Shoes.BARE
	for slot in 3:
		if charms[slot] < 0 or charms[slot] >= Shoes.CHARMS.size():
			charms[slot] = 0
	if shoes == style and croc_charms == charms:
		return
	var rebuild := shoes != style or style == Shoes.CROCS
	shoes = style
	croc_charms = charms
	if rebuild:
		for mount in shoe_mounts:
			for part in mount.get_children():
				mount.remove_child(part)
				part.queue_free()
			if shoes != Shoes.BARE:
				Shoes.build(mount,shoes,croc_charms)
	_update_outfit()

func wear_jersey(color: String) -> void:
	if sports_jersey != color:
		sports_jersey = color
		_update_outfit()

func _update_outfit() -> void:
	set_physics_process(false)
	floppy_ears.clear()
	ear_last_position = Vector3.INF
	for mount in shoe_mounts:
		mount.visible = not wearing_swimsuit
	var scenario: String = "Swim" if wearing_swimsuit else active_scenario
	var chosen: int = scenario_outfits.get(scenario,-1)
	var wearing_uniform := (uniform >= 0 and uniform_style != NO_WORKWEAR and not wearing_casual
		and fitting_outfit < 0 and scenario.is_empty())
	var shirt := clothes
	if fitting_outfit >= 0:
		shirt = fitting_outfit
	elif chosen >= 0:
		shirt = chosen
	elif wearing_uniform:
		shirt = scenario_outfits.get("Work",uniform) if uniform_style.is_empty() else uniform
	var swim_design: Array = Wardrobe.SWIM.get(CLOTHES[shirt],Wardrobe.SWIM["Teal swimsuit"])
	var style := uniform_style if wearing_uniform else ""
	var hooded := not wearing_swimsuit and sports_jersey.is_empty() and style.is_empty() and Wardrobe.ANIMAL_SUITS.has(CLOTHES[shirt])
	for ear in ears:
		ear.visible = not hooded
	var accessory := maxi(0,uniform_extra) if wearing_uniform else extra
	for old in [clothing_mesh,accessory_mesh]:
		if old != null:
			old.get_parent().remove_child(old)
			old.queue_free()
	clothing_mesh = Node3D.new()
	body.add_child(clothing_mesh)
	accessory_mesh = Node3D.new()
	var cape_label: String = CAPE_CHOICES[cape]
	if cape > 0:
		var base_outfit: String = CLOTHES[shirt] if not wearing_swimsuit and sports_jersey.is_empty() and style.is_empty() else ""
		Wardrobe.build_cape(self,clothing_mesh,Wardrobe.CAPES[cape_label],base_outfit)
	if wearing_swimsuit:
		body.add_child(accessory_mesh)
		Wardrobe.build_swimsuit(self,clothing_mesh,swim_design)
		outfit_name = CLOTHES[chosen] if chosen >= 0 else "Swimsuit"
		if cape > 0:
			outfit_name += "  ·  " + cape_label
		return
	if not sports_jersey.is_empty():
		body.add_child(accessory_mesh)
		var design: Array = Wardrobe.SPORT.get(CLOTHES[shirt],[])
		if not design.is_empty():
			Wardrobe.build_workwear(self,clothing_mesh,["sport",sports_jersey,design[2]])
		else:
			Wardrobe.build_sports_jersey(self,clothing_mesh,sports_jersey)
		outfit_name = "Team jersey"
		if cape > 0:
			outfit_name += "  ·  " + cape_label
		if shoes != Shoes.BARE:
			outfit_name += "  ·  " + Shoes.STYLES[shoes]
		return
	if style.is_empty():
		Wardrobe.build_clothes(self,clothing_mesh,shirt,CLOTHES[shirt])
		set_physics_process(not floppy_ears.is_empty())
	else:
		Wardrobe.build_workwear(self,clothing_mesh,Wardrobe.WORKWEAR[uniform_role][style])
	var accessory_name: String = extra_choices()[accessory]
	var stethoscope := accessory_name == STETHOSCOPE
	var mount := head_space if accessory >= 2 and not stethoscope else body
	mount.add_child(accessory_mesh)
	if mount == head_space and accessory > 2:
		accessory_mesh.name = "Headwear"
		_update_headwear_visibility()
	if stethoscope:
		Wardrobe.build_stethoscope(self,accessory_mesh)
	else:
		Wardrobe.build_extra(self,accessory_mesh,accessory)
	if shirt == 3 and not stethoscope:
		Wardrobe.build_stethoscope(self,clothing_mesh)
	var worn: Array[String] = []
	if shirt != 0:
		worn.append(CLOTHES[shirt] if style.is_empty() else style)
	if cape > 0:
		worn.append(cape_label)
	if accessory != 0 and not accessory_name.is_empty():
		worn.append(accessory_name)
	if shoes != Shoes.BARE:
		worn.append(Shoes.STYLES[shoes])
	if clinic_sticker > 0:
		worn.append(Clinic.STICKERS[clinic_sticker-1] + " sticker")
	outfit_name = "  ·  ".join(worn) if not worn.is_empty() else "No clothes or extras"

func _update_headwear_visibility() -> void:
	if is_instance_valid(accessory_mesh) and accessory_mesh.name == &"Headwear":
		accessory_mesh.visible = orange_pile_mount.get_child_count() == 0

func set_clinic_sticker(index: int) -> void:
	if clinic_sticker != index and index >= 0 and index <= Clinic.STICKERS.size():
		clinic_sticker = index
		if clinic_sticker_mesh != null:
			clinic_sticker_mesh.free()
			clinic_sticker_mesh = null
		if index > 0:
			clinic_sticker_mesh = Node3D.new()
			clinic_sticker_mesh.name = "ClinicSticker"
			clinic_sticker_wrist.add_child(clinic_sticker_mesh)
			Clinic.sticker(clinic_sticker_mesh,Vector3.ZERO,.14,index)
		_update_outfit()

func walk(direction: Vector3, delta: float) -> void:
	if sitting and direction.length_squared() > 0.01:
		stand()
	if leaving_cinema_chair:
		velocity = Vector3.ZERO
		animate_walk(false,delta)
		return
	velocity = direction * (SCOOTER_SPEED if riding_scooter else WALK_SPEED)
	if not sitting:
		move_and_slide()
		if direction.length_squared() > 0.01:
			visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), minf(delta * 12.0, 1.0))
	var moving := direction.length_squared() > 0.01 and get_real_velocity().length_squared() > 0.01
	walked_this_tick = walked_this_tick or (moving and not sitting)
	animate_walk(moving,delta)

static func pose_reaching_paw(arm: Node3D, target: Vector3, amount: float, max_extension := 1.65, rest_pitch := -.16) -> void:
	var grip := Vector3(signf(arm.position.x)*.105,-.39,.065)
	var reach: Vector3 = arm.get_parent_node_3d().to_local(target)-arm.position
	var grip_basis := Basis(Quaternion(Vector3.DOWN,grip.normalized()))
	var rest := Basis.from_euler(Vector3(rest_pitch,0,0))*grip_basis
	var aim := Basis(Quaternion(Vector3.DOWN,reach.normalized()))
	var extension := lerpf(1.0,clampf(reach.length()/grip.length(),.75,max_extension),amount)
	arm.basis = rest.slerp(aim,amount).scaled_local(Vector3(1,extension,1))*grip_basis.transposed()

func _physics_process(delta: float) -> void:
	if floppy_ears.is_empty() or delta <= 0.0:
		return
	var at := global_position
	var speed := 0.0
	if ear_last_position.is_finite():
		speed = at.distance_to(ear_last_position) / delta
	ear_last_position = at
	# Boarding and other placement jumps should not kick the ears outward.
	if speed > 12.0:
		speed = 0.0
	var strength := clampf(speed / WALK_SPEED, 0.0, 1.25)
	ear_phase = fmod(ear_phase + delta * minf(speed / WALK_SPEED, 1.4) * 11.0, TAU)
	for i in floppy_ears.size():
		var side := -1.0 if i == 0 else 1.0
		var phase := ear_phase - i*.23
		var swing := Vector3(.50 * sin(phase - .35), 0, side * (.16 - .24 * cos(2.0 * phase)))
		var hinge := floppy_ears[i]
		hinge.rotation = hinge.rotation.lerp(swing * strength, 1.0 - exp(-16.0 * delta))

func animate_walk(moving: bool, delta: float) -> void:
	moving = moving and not riding_scooter
	blink_clock += delta
	_update_eyes()
	pose_ears(fposmod(blink_clock,5.8)-5.2,.15)
	rest_phase += delta * (11.0 if moving else 2.1)
	var wave := sin(rest_phase)
	var seated := float(sitting)
	if perched or perch_amount > 0.0:
		perch_amount = move_toward(perch_amount,float(perched),delta/.34)
		if perched or not sitting: seated = smoothstep(.0,1.0,perch_amount)
	var reclined := 0.0
	var seat_offset := Vector3.ZERO
	var cinema_pose := is_instance_valid(cinema_chair) or leaving_cinema_chair
	if cinema_pose:
		sit_elapsed = clampf(sit_elapsed + (-delta if leaving_cinema_chair else delta),0.0,sit_duration)
		seated = smoothstep(0.0,CINEMA_SIT_DOWN_SECONDS,sit_elapsed)
		reclined = smoothstep(CINEMA_SIT_DOWN_SECONDS,sit_duration,sit_elapsed)
		var at := sit_anchor.lerp(sit_target,seated)
		if leaving_cinema_chair:
			# Keep the route origin in the aisle while the visible resident gets up.
			seat_offset = at - position
		else:
			position = at
			visual.rotation.y = lerp_angle(sit_start_yaw,sit_end_yaw,seated)
		if is_instance_valid(cinema_chair):
			cinema_chair.get_node("ReclinerBack").rotation.x = lerpf(-.095,-.31,reclined)
			cinema_chair.get_node("ReclinerFootrest").rotation.x = -1.68*reclined
		if leaving_cinema_chair and sit_elapsed == 0.0:
			cinema_chair = null
			leaving_cinema_chair = false
	elif sitting and sit_elapsed < sit_duration:
		sit_elapsed = minf(sit_elapsed + delta,sit_duration)
		seated = smoothstep(0.0,sit_duration,sit_elapsed)
		position = sit_anchor.lerp(sit_target,seated)
		visual.rotation.y = lerp_angle(sit_start_yaw,sit_end_yaw,seated)
	var seated_height := 0.135 - (0.25 - LEG_DROP) * visual.scale.y
	visual.position.y = lerpf(0.044 * absf(wave) if moving else 0.0,seated_height,seated)
	if cinema_pose:
		visual.position = Vector3.UP * visual.position.y + seat_offset - visual.basis.z.normalized()*.025*reclined
	body.rotation.x = lerpf(0.048 if moving else 0.0,-0.055,seated) - .25*reclined
	body.rotation.z = wave * (0.043 if moving else 0.005)
	head_joint.rotation.x = lerpf(sin(rest_phase * 0.75) * 0.017,-0.045,seated) + .19*reclined
	head_joint.rotation.y = (0.0 if moving else REST_HEAD_YAW) + sin(rest_phase * 0.40) * (0.022 if moving else 0.039)
	for index in legs.size():
		var stride := wave * (1.0 if index == 0 else -1.0) if moving else 0.0
		legs[index].position.y = lerpf(HIP_HEIGHT,.242,seated)
		legs[index].position.z = lerpf(-.024,.089,seated)
		legs[index].rotation.x = lerpf(stride * 0.33,-1.15,seated) - .30*reclined
		legs[index].rotation.y = (-0.15 if index == 0 else 0.15) * seated
		arms[index].rotation.x = lerpf(REST_ARM_PITCH - stride * 0.28,-0.35,seated)
	if riding_scooter:
		scooter_phase += delta
		var step_up := smoothstep(0.0,.38,scooter_phase)
		var push := sin(PI*clampf((scooter_phase-.16)/.75,0.0,1.0))
		var turn := angle_difference(scooter_heading,visual.rotation.y)
		if delta > 0.0:
			scooter_lean = lerpf(scooter_lean,clampf(-turn/delta*.11,-.25,.25),1.0-exp(-9.0*delta))
		scooter_heading = visual.rotation.y
		visual.position.y = SCOOTER_DECK_HEIGHT*step_up
		body.rotation.z += scooter_lean
		legs[0].rotation.x = -.58*sin(PI*step_up)
		legs[1].rotation.x = .64*push
		for arm: Node3D in arms:
			arm.rotation.x = -1.25

func pose_ears(elapsed: float, strength: float) -> void:
	for i in ears.size():
		var phase := clampf((elapsed-i*.065)/.43,0.0,1.0)
		var flick := strength*sin(PI*phase)*sin(TAU*phase)
		var side := -1.0 if i == 0 else 1.0
		ears[i].rotation = Vector3(flick*.58,0.0,-side*flick)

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

# The seat is occupied immediately while the rendered body settles onto it.
func perch(at: Vector3, facing: float) -> void:
	var start := visual.global_position
	var yaw_start := visual.global_rotation.y
	sit(at,0.0,facing)
	perched = true
	transition_from(start,yaw_start,.36)

func climb_bunk(ladder: Node3D, descending: bool) -> void:
	if not is_instance_valid(ladder): return
	var start := seat_motion.position
	var end := visual.global_position-start
	var base := ladder.to_global(Vector3(0,.02,.26))-end
	var top := base+Vector3.UP*.89
	var first := top if descending else base
	var second := base if descending else top
	if perch_transition != null: perch_transition.kill()
	perch_transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	perch_transition.tween_property(seat_motion,"position",first,.18)
	perch_transition.parallel().tween_property(seat_motion,"rotation:y",angle_difference(visual.rotation.y,ladder.global_rotation.y+PI),.18)
	perch_transition.tween_property(seat_motion,"position",second,.50)
	perch_transition.parallel().tween_method(func(t: float):
		for i in 2:
			var step := sin(t*TAU*1.5+i*PI)*sin(t*PI)
			legs[i].rotation.x = -.40-.52*step
			arms[i].rotation.x = -.92+.48*step,0.0,1.0,.50)
	perch_transition.tween_property(seat_motion,"position",Vector3.ZERO,.24)
	perch_transition.parallel().tween_property(seat_motion,"rotation:y",0.0,.24)

func transition_from(start: Vector3, facing: float, seconds: float, delay := 0.0) -> void:
	if perch_transition != null:
		perch_transition.kill()
	seat_motion.rotation.y = angle_difference(visual.global_rotation.y-seat_motion.rotation.y,facing)
	seat_motion.position += start-visual.global_position
	perch_transition = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	perch_transition.tween_property(seat_motion,"position",Vector3.ZERO,seconds).set_delay(delay)
	perch_transition.tween_property(seat_motion,"rotation:y",0.0,seconds).set_delay(delay)

func reach_once(point: Vector3, seconds := .48) -> void:
	if reach_gesture != null: reach_gesture.kill()
	var paw: Node3D = arms[1]
	reach_gesture = create_tween()
	reach_gesture.tween_method(func(t: float):
		pose_reaching_paw(paw,point,sin(PI*t),2.25,REST_ARM_PITCH),0.0,1.0,seconds)

func reach_for_handle(handle: Node3D, seconds: float, stance_angle := 0.0) -> void:
	if reach_gesture != null: reach_gesture.kill()
	var target := weakref(handle) as WeakRef
	var direction := handle.global_position-global_position
	visual.rotation.y = atan2(direction.x,direction.z)+stance_angle
	var paw := arms[1]
	reach_gesture = create_tween()
	reach_gesture.tween_method(func(t: float):
		var grip := target.get_ref() as Node3D
		if grip != null:
			var amount := smoothstep(0.0,.23,t)*(1.0-smoothstep(.74,1.0,t))
			var reach := global_position.distance_to(grip.global_position)
			body.rotation.x = .47*smoothstep(.62,1.10,reach)*amount
			pose_reaching_paw(paw,grip.global_position,amount,2.45,REST_ARM_PITCH),0.0,1.0,seconds)
	reach_gesture.tween_callback(func(): paw.basis = Basis.from_euler(Vector3(REST_ARM_PITCH,0,0)))

func react_to_arcade(scored: bool, near_miss: bool, plush: Node3D, camera: Camera3D) -> void:
	if reach_gesture != null: reach_gesture.kill()
	var start_yaw := visual.rotation.y
	var toy := weakref(plush) as WeakRef if plush != null else null
	reach_gesture = create_tween()
	reach_gesture.tween_method(func(t: float):
		if not velocity.is_zero_approx():
			reach_gesture.kill()
			t = 1.0
		else:
			var toward := camera.global_position-global_position
			visual.rotation.y = lerp_angle(start_yaw,atan2(toward.x,toward.z),smoothstep(0.0,.32,t))
		var pose := smoothstep(0.0,.26,t)*(1.0-smoothstep(.65,1.0,t))
		var prize: Node3D = toy.get_ref() if toy != null else null
		if prize != null:
			var held := Vector3(-.21,.55,.45).lerp(Vector3(-.19,.88,.62),pose)
			prize.global_position = visual.to_global(held)
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				pose_reaching_paw(arms[i],visual.to_global(held+Vector3(side*.11,-.05,0)),pose,2.25)
			head_joint.rotation.x = .18*pose
		else:
			var hand := Vector3(.54,1.22,.24) if scored else Vector3(.42,.64,.53)
			pose_reaching_paw(arms[1],visual.to_global(hand),pose,2.25)
			head_joint.rotation.z = -.17*pose if scored else .12*pose
			head_joint.rotation.y = REST_HEAD_YAW+(.28*sin(t*TAU*2.0)*pose if near_miss else 0.0)
			head_joint.rotation.x = .21*pose if not scored else -.09*pose,0.0,1.0,1.05)

func mount_scooter() -> void:
	riding_scooter = true
	scooter_phase = 0.0
	scooter_heading = visual.rotation.y
	scooter_lean = 0.0
	animate_walk(false,0.0)

func sit_in_cinema(chair: Node3D) -> void:
	sit(chair.to_global(Vector3(0,.30,.035)),.94,chair.rotation.y)
	cinema_chair = chair

func stand() -> void:
	if sitting:
		var start := visual.global_position
		var facing := visual.global_rotation.y
		position = sit_anchor
		if perched:
			perched = false
			transition_from(start,facing,.32)
			if is_instance_valid(bunk_ladder):
				climb_bunk(bunk_ladder,true)
				bunk_ladder = null
		sitting = false
		leaving_cinema_chair = is_instance_valid(cinema_chair) and sit_elapsed > 0.0
		if leaving_cinema_chair:
			animate_walk(false,0.0)
		else:
			cinema_chair = null

func finish_cinema_exit() -> void:
	if leaving_cinema_chair:
		animate_walk(false,sit_elapsed)

func pose_cuddle_paw(arm: Node3D, target: Vector3, reach: float, curl: float) -> void:
	var rest := arm.get_child(0) as Node3D
	var side := signf(arm.position.x)
	var elbow := rest.transform * (FOREPAW_ELBOW * Vector3(side,1,1))
	var paw := rest.transform * Vector3(side*.398,.390,.113)
	var upper := elbow.length()
	var lower := (paw-elbow).length()
	var offset := body.to_local(target)-arm.position
	var direction := offset.normalized()
	var distance := clampf(offset.length(),upper-lower+.005,upper+lower-.008)
	# Keep the elbow behind the shoulder and turn the wrist in toward the other resident.
	var pole := Vector3(0,.26,-1)
	var outward := (pole-direction*direction.dot(pole)).normalized()
	var along := (upper*upper+distance*distance-lower*lower)/(2.0*distance)
	var bent_elbow := direction*along + outward*sqrt(maxf(0.0,upper*upper-along*along))
	var shoulder := Basis(Quaternion(elbow.normalized(),bent_elbow.normalized()))
	var curled_paw := shoulder.transposed()*(direction*distance-bent_elbow)
	var bend := Quaternion((paw-elbow).normalized(),curled_paw.normalized())
	arm.basis = arm.basis.slerp(shoulder,reach)
	set_cuddle_elbow(arm,Quaternion.IDENTITY.slerp(bend,curl))

func set_cuddle_elbow(arm: Node3D, bend: Quaternion) -> void:
	var paw := arm.get_child(0).get_child(0) as MeshInstance3D
	var value := Vector4(bend.x,bend.y,bend.z,bend.w)
	paw.set_instance_shader_parameter("forepaw_elbow",value)
	for fabric in paw.get_children():
		if fabric is MeshInstance3D and fabric.material_override is ShaderMaterial:
			fabric.set_instance_shader_parameter("forepaw_elbow",value)
	if arm == arms[0]:
		var elbow := FOREPAW_ELBOW * Vector3(-1,1,1)
		var sleeve_scale: Vector3 = arm.get_child(0).scale
		clinic_sticker_wrist.position = elbow + (bend*((STICKER_WRIST_POSITION-elbow)*sleeve_scale))/sleeve_scale
		clinic_sticker_wrist.basis = Basis(bend)*Basis.from_euler(STICKER_WRIST_ROTATION)

func hold_sleeping_paw(arm: Node3D, at: Vector3) -> void:
	sleeping_paw = arm
	resting_paw_basis = arm.basis
	var grip := Vector3(signf(arm.position.x)*.105,-.39,.065)
	var toward := body.to_local(at)-arm.position
	var grip_basis := Basis(Quaternion(Vector3.DOWN,grip.normalized()))
	arm.basis = (Basis(Quaternion(Vector3.DOWN,toward.normalized()))
		.scaled_local(Vector3(1,toward.length()/grip.length(),1)) * grip_basis.transposed())

func show_sleeping_heart(at: Vector3) -> void:
	if sleeping_heart == null:
		sleeping_heart = Label3D.new()
		sleeping_heart.text = "♥"
		sleeping_heart.modulate = Color("ff8bb3")
		sleeping_heart.outline_modulate = Color("6b294b")
		sleeping_heart.outline_size = 7
		sleeping_heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sleeping_heart.fixed_size = true
		sleeping_heart.pixel_size = .0018
		add_child(sleeping_heart)
	sleeping_heart.global_position = at
	sleeping_heart.show()

func release_sleeping_paw() -> void:
	if sleeping_paw != null:
		sleeping_paw.basis = resting_paw_basis
		sleeping_paw = null
	if sleeping_heart != null:
		sleeping_heart.hide()
