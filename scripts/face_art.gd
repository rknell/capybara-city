extends RefCounted

const Art = preload("res://scripts/toy_art.gd")

const EYE_INK := "382923"
const LIP := "493023"
const TEMPLE_ANGLE := .322
const TEMPLE_RISE := .042

static func build_pose_groups(host, parent: Node3D) -> void:
	for caption: String in host.EXPRESSIONS:
		var pose := Node3D.new()
		pose.name = caption
		parent.add_child(pose)
		host.faces.append(pose)
	var anger_mark := Node3D.new()
	anger_mark.name = "AngerMark"
	parent.get_node("Angry").add_child(anger_mark)
	const RED := "ec252e"
	_stroke(host, anger_mark, 1.0, Vector2(0.068, 1.446), Vector2(0.118, 1.450),
		Vector2(0.120, 1.452), Vector2(0.118, 1.493), 0.011, RED)
	_stroke(host, anger_mark, 1.0, Vector2(0.157, 1.499), Vector2(0.149, 1.451),
		Vector2(0.156, 1.449), Vector2(0.200, 1.445), 0.011, RED)
	_stroke(host, anger_mark, 1.0, Vector2(0.068, 1.413), Vector2(0.118, 1.417),
		Vector2(0.121, 1.407), Vector2(0.124, 1.368), 0.011, RED)

static func build(host, parent: Node3D) -> void:
	build_pose_groups(host, parent)
	var lids := Node3D.new()
	lids.name = "Lids"
	lids.position.y = 1.301 + TEMPLE_RISE
	host.faces[0].add_child(lids)
	for side: float in [-1.0, 1.0]:
		_nostril(host, parent, side)

		var eye := _oval_on_skin(host, parent, Vector2(side * 0.317, 1.307),
			Vector3(0.061, 0.025, 0.018), EYE_INK, true)
		host.eyes.append(eye)
		_eye_stroke(host, lids, side, Vector2(0.281, 1.309), Vector2(0.299, 1.373),
			Vector2(0.350, 1.354), Vector2(0.370, 1.289), 0.016, EYE_INK, lids.position, true)
		_eye_stroke(host, host.faces[1], side, Vector2(0.280, 1.306), Vector2(0.297, 1.375),
			Vector2(0.348, 1.359), Vector2(0.370, 1.286), 0.017, EYE_INK, Vector3.ZERO, true)
		_eye_stroke(host, host.faces[2], side, Vector2(0.281, 1.363), Vector2(0.296, 1.382),
			Vector2(0.326, 1.379), Vector2(0.339, 1.367), 0.0065, LIP)

		_stroke(host, host.faces[1], side, Vector2(-0.012, 1.043), Vector2(0.057, 1.031),
			Vector2(0.104, 1.040), Vector2(0.129, 1.085), 0.0080, LIP)
		build_mood_eyes(host, side, Vector2(0.317, 1.307))
		_stroke(host, parent.get_node("Angry"), side, Vector2(-0.005, 1.049), Vector2(0.035, 1.066),
			Vector2(0.078, 1.063), Vector2(0.120, 1.035), 0.009, LIP)
		_stroke(host, parent.get_node("Annoyed"), side, Vector2(-0.005, 1.049), Vector2(0.031, 1.051),
			Vector2(0.068, 1.049), Vector2(0.110, 1.041 + side * 0.014), 0.008, LIP)
		_stroke(host, parent.get_node("Sad"), side, Vector2(-0.005, 1.050), Vector2(0.031, 1.069),
			Vector2(0.070, 1.054), Vector2(0.094, 1.028), 0.008, LIP)
	for pose: int in [1, 3, 4, 5, 6]:
		_stroke(host, host.faces[pose], 1.0, Vector2(0.001, 1.150), Vector2(-0.002, 1.126),
			Vector2(-0.001, 1.084), Vector2(0.0, 1.045), 0.0047, LIP)
	_stroke(host, host.faces[0], 1.0, Vector2(0.001,1.217), Vector2(.006,1.165),
		Vector2(.002,1.065), Vector2(0.0,1.021), .003, "6e4833")
	_oval_on_skin(host, host.faces[2], Vector2(0, 1.059), Vector3(0.066, 0.046, 0.011), "422a21")
	_oval_on_skin(host, parent.get_node("Sleepy"), Vector2(0, 1.041), Vector3(0.031, 0.018, 0.011), LIP)
	build_extra_expressions(host,parent)

static func build_extra_expressions(host, parent: Node3D) -> void:
	var wink := parent.get_node("Winking")
	var worry := parent.get_node("Worried")
	var laugh := parent.get_node("Laughing")
	var proud := parent.get_node("Proud")
	var eye := Vector2(.317,1.307)
	_oval_on_skin(host,wink,eye,Vector3(.054,.039,.016),EYE_INK,true)
	_eye_stroke(host,wink,-1,eye+Vector2(-.043,-.006),eye+Vector2(-.022,.035),
		eye+Vector2(.022,.032),eye+Vector2(.043,-.002),.012,EYE_INK)
	for side: float in [-1.0,1.0]:
		_stroke(host,wink,side,Vector2(0,1.045),Vector2(.044,1.036),
			Vector2(.089,1.051),Vector2(.123,1.076+.015*side),.008,LIP)
		_oval_on_skin(host,worry,Vector2(side*eye.x,eye.y),Vector3(.048,.050,.014),EYE_INK,true)
		_eye_stroke(host,worry,side,eye+Vector2(-.046,.063),eye+Vector2(-.019,.058),
			eye+Vector2(.019,.025),eye+Vector2(.045,.037), .010,LIP)
		_eye_stroke(host,laugh,side,eye+Vector2(-.054,-.013),eye+Vector2(-.015,.058),
			eye+Vector2(.020,.059),eye+Vector2(.051,-.012),.013,EYE_INK)
		_eye_stroke(host,proud,side,eye+Vector2(-.046,.010),eye+Vector2(-.012,.023),
			eye+Vector2(.022,.009),eye+Vector2(.046,.017),.010,EYE_INK)
		_oval_on_skin(host,proud,Vector2(side*eye.x+.014,eye.y-.006),Vector3(.033,.025,.014),EYE_INK,true)
		_stroke(host,proud,side,Vector2(0,1.053),Vector2(.045,1.044),
			Vector2(.095,1.050),Vector2(.133,1.075+.028*side),.008,LIP)
	_oval_on_skin(host,worry,Vector2(0,1.056),Vector3(.038,.024,.012),LIP)
	_oval_on_skin(host,laugh,Vector2(0,1.059),Vector3(.157,.065,.016),LIP)
	_oval_on_skin(host,laugh,Vector2(0,1.047),Vector3(.074,.023,.019),"d88382")

static func build_mood_eyes(host, side: float, center: Vector2) -> void:
	var angry: Node3D = host.head_space.get_node("Angry")
	_eye_stroke(host, angry, side, center + Vector2(-0.039, -0.013), center + Vector2(-0.019, -0.001),
		center + Vector2(0.022, 0.017), center + Vector2(0.039, 0.014), 0.013, EYE_INK)
	_eye_stroke(host, angry, side, center + Vector2(-0.046, 0.021), center + Vector2(-0.028, 0.023),
		center + Vector2(-0.002, 0.055), center + Vector2(0.021, 0.052), 0.011, LIP)

	var annoyed: Node3D = host.head_space.get_node("Annoyed")
	_eye_stroke(host, annoyed, side, center + Vector2(-0.043, 0.005), center + Vector2(-0.019, -0.005),
		center + Vector2(0.014, -0.005), center + Vector2(0.042, 0.005), 0.009, EYE_INK)
	_oval_on_skin(host, annoyed, Vector2(side * center.x - 0.016, center.y - 0.008),
		Vector3(0.026, 0.026, 0.012), EYE_INK, true)
	var brow := center + Vector2(0, 0.037 + side * 0.009)
	_eye_stroke(host, annoyed, side, brow + Vector2(-0.036, -0.005), brow + Vector2(-0.014, 0.012),
		brow + Vector2(0.014, 0.013), brow + Vector2(0.035, 0.002), 0.007, LIP)

	var sleepy: Node3D = host.head_space.get_node("Sleepy")
	_eye_stroke(host, sleepy, side, center + Vector2(-0.041, 0.004), center + Vector2(-0.022, -0.030),
		center + Vector2(0.018, -0.031), center + Vector2(0.038, -0.004), 0.009, EYE_INK)

	var sad: Node3D = host.head_space.get_node("Sad")
	_oval_on_skin(host, sad, Vector2(side * center.x, center.y - 0.009),
		Vector3(0.054, 0.034, 0.016), EYE_INK, true)
	_eye_stroke(host, sad, side, center + Vector2(-0.043, 0.055), center + Vector2(-0.022, 0.062),
		center + Vector2(0.003, 0.024), center + Vector2(0.038, 0.025), 0.009, LIP)

static func update(host, blink: float) -> void:
	host.faces[0].get_node("Lids").scale.y = lerpf(0.55, 1.0, blink)
	var surprised: bool = host.expression == 2
	for eye: MeshInstance3D in host.eyes:
		eye.visible = surprised
		eye.scale.y = (0.057 if surprised else 0.025) * blink

# The authored nose has shallow hollows. Sample the actual surface across each
# hollow and glaze the interior, feathering its pigment up the rim.
static func _nostril(host, parent: Node3D, side: float) -> void:
	const RINGS := 9
	const SIDES := 32
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(RINGS + 1):
		var r := float(ring) / RINGS
		for segment in SIDES:
			var angle := TAU * segment / SIDES
			var u := cos(angle) * r
			var v := sin(angle) * r * (0.93 + 0.18 * u)
			var point := Vector2(0.132 + 0.030 * u - 0.004 * v, 1.297 + 0.015 * u + 0.015 * v)
			point.x *= side
			var normal := _skin_normal(host, point)
			var clay := Color("51321f").lerp(Color("73462b"), smoothstep(0.62, 1.0, r))
			surface.set_color(clay.srgb_to_linear())
			surface.set_normal(normal)
			surface.add_vertex(host.head_point(point.x, point.y) + normal * 0.0018)
	for ring in RINGS:
		for segment in SIDES:
			var a := ring * SIDES + segment
			var b := ring * SIDES + (segment + 1) % SIDES
			var triangle := [a, b, a + SIDES, b, b + SIDES, a + SIDES]
			if side < 0.0:
				triangle.reverse()
			for index: int in triangle:
				surface.add_index(index)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.92
	var hollow := MeshInstance3D.new()
	hollow.mesh = surface.commit()
	hollow.material_override = material
	hollow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(hollow)

static func blush(host, parent: Node3D, center: Vector2) -> void:
	const RINGS := 6
	const SIDES := 24
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(RINGS+1):
		var radius := float(ring)/RINGS
		for segment in SIDES:
			var direction := Vector2.from_angle(TAU*segment/SIDES)
			var point := center + radius*direction*Vector2(.055,.035)
			var normal := _skin_normal(host,point)
			var tint := Color("ed758b").srgb_to_linear()
			tint.a = .91*(1.0-smoothstep(.44,1.0,radius))
			surface.set_color(tint)
			surface.set_normal(normal)
			surface.add_vertex(host.head_point(point.x,point.y)+normal*.0035)
	for ring in RINGS:
		for segment in SIDES:
			var a := ring*SIDES+segment
			var b := ring*SIDES+(segment+1)%SIDES
			for vertex: int in [a,b,a+SIDES,b,b+SIDES,a+SIDES]:
				surface.add_index(vertex)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .95
	var patch := MeshInstance3D.new()
	patch.mesh = surface.commit()
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(patch)

# Project the eye patterns obliquely onto the temples. A frontal projection
# would squeeze the outlines against the silhouette in a three-quarter view.
static func _skin_point(host, point: Vector2, temple: bool) -> Vector3:
	if not temple:
		return host.head_point(point.x, point.y)
	var angle := signf(point.x) * TEMPLE_ANGLE
	var origin := Vector3(point.x, point.y + TEMPLE_RISE, 1.1).rotated(Vector3.UP, angle)
	var hit: Dictionary = host.head_skin.intersect_ray(origin, Vector3.FORWARD.rotated(Vector3.UP, angle))
	return hit.position

static func _skin_normal(host, point: Vector2, temple := false) -> Vector3:
	var center := _skin_point(host, point, temple)
	var across := _skin_point(host, point + Vector2(.002,0), temple) - center
	var up := _skin_point(host, point + Vector2(0,.002), temple) - center
	return across.cross(up).normalized()

static func _oval_on_skin(host, parent: Node3D, point: Vector2, size: Vector3, color: String, temple := false) -> MeshInstance3D:
	var normal := _skin_normal(host, point, temple)
	var tangent := Vector3.UP.cross(normal).normalized()
	var center := _skin_point(host, point, temple)
	var oval := Art.oval(parent, center + normal * 0.0025, Vector3.ONE, color)
	oval.basis = Basis(tangent, normal.cross(tangent), normal)
	oval.scale = size
	oval.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return oval

static func _eye_stroke(host, parent: Node3D, side: float, start: Vector2, first_control: Vector2,
		second_control: Vector2, end: Vector2, half_width: float, color: String,
		origin := Vector3.ZERO, rounded := false) -> MeshInstance3D:
	return _stroke(host, parent, side, start, first_control, second_control, end,
		half_width, color, origin, rounded, true)

# A tapered, convex ribbon hugs the sculpt even where a cheek turns away from the camera.
static func _stroke(host, parent: Node3D, side: float, start: Vector2, first_control: Vector2,
		second_control: Vector2, end: Vector2, half_width: float, color: String, origin := Vector3.ZERO, rounded := false, temple := false) -> MeshInstance3D:
	var steps := 24 if rounded else 14
	const WIDTH_STEPS := 4
	var path := PackedVector3Array()
	var normals := PackedVector3Array()
	for step in range(steps + 1):
		var t := float(step) / steps
		var point := start.bezier_interpolate(first_control, second_control, end, t)
		point.x *= side
		path.append(_skin_point(host, point, temple))
		normals.append(_skin_normal(host, point, temple))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in range(steps + 1):
		var tangent := (path[mini(step + 1, steps)] - path[maxi(step - 1, 0)]).normalized()
		var across := normals[step].cross(tangent).normalized()
		var t := float(step) / steps
		var width := half_width * pow(maxf(0.003, sin(PI * t)), 0.52)
		if rounded:
			var cap := 1.0 - minf(1.0, minf(t, 1.0 - t) / 0.12)
			width = half_width * sqrt(1.0 - cap * cap)
		for column in range(WIDTH_STEPS + 1):
			var offset := 2.0 * column / WIDTH_STEPS - 1.0
			var relief := 0.0030 + 0.20 * width * (1.0 - offset * offset)
			surface.set_normal((normals[step] + across * offset * 0.20).normalized())
			surface.add_vertex(path[step] - origin + across * width * offset + normals[step] * relief)
	for step in steps:
		for column in WIDTH_STEPS:
			var a := step * (WIDTH_STEPS + 1) + column
			var b := a + WIDTH_STEPS + 1
			for vertex: int in [a, a + 1, b, a + 1, b + 1, b]:
				surface.add_index(vertex)
	var part := Art.piece(parent, surface.commit(), Vector3.ZERO, Vector3.ONE, color)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part
