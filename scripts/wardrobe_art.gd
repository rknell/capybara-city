extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const StlFit = preload("res://scripts/stl_wardrobe_fit.gd")
const PUMPKIN_HEM := 0.205
const PUMPKIN_NECK := 0.755

static func build_clothes(host: Node3D, parent: Node3D, index: int) -> void:
	match index:
		1: _apron(host, parent)
		2: _overalls(host, parent)
		3: _doctor(host, parent)
		4: _officer(host, parent)
		5: _pumpkin(host, parent)
		6: _apron(host, parent, "749782", "86ad92", "dfebc6")
		7: _trade_top(host, parent, "c086a6", "f3d5e1")
		8: _trade_top(host, parent, "f4eddc", "a74f54")
		9: _trade_top(host, parent, "b78d68", "f7db9e")
		10: _trade_top(host, parent, "7d72a5", "e1d0ef")
		11: _trade_top(host, parent, "647e9d", "efd28c")
		12: _apron(host, parent, "94666b", "a87778", "f5ceba")
		13:
			_wrap(host,parent,Vector2(.33,.77),"367553",.037)
			for side: float in [-1.0,1.0]:
				_sleeve(host,parent,side,"367553",true)
			for y: float in [.36,.73]:
				_wrap(host,parent,Vector2(y,y+.025),"efdbc0",.044)
			_button(host,parent,0,.55,.057,.116,"f3a65a")
			Art.oval(parent,_fabric_point(host,.10,.61,.071),Vector3(.056,.025,.019),"a6bd75").rotation.z = .48

static func build_extra(host: Node3D, parent: Node3D, index: int) -> void:
	match index:
		1:
			_wrap(host, parent, Vector2(0.715, 0.80), "679485", 0.046)
			_panel(host, parent, [Vector2(-0.03, 0.754), Vector2(0.25, 0.766), Vector2(0.56, 0.610), Vector2(0.33, 0.621)], "87ac8f", 0.051)
			Art.oval(parent, _fabric_point(host, 0.17, 0.754, 0.057), Vector3(0.107, 0.084, 0.075), "719d88")
		2:
			_head_band(host, parent)
			var disc := Node3D.new()
			var center: Vector3 = host.head_point(-0.081, 1.468)
			var right: Vector3 = (host.head_point(-0.076, 1.468) - center).normalized()
			var up: Vector3 = (host.head_point(-0.081, 1.473) - center).normalized()
			var normal := right.cross(up).normalized()
			disc.basis = Basis(right, normal.cross(right), normal)
			disc.position = center + normal * 0.023
			parent.add_child(disc)
			Art.oval(disc, Vector3.ZERO, Vector3(0.191, 0.169, 0.043), "799493")
			Art.oval(disc, Vector3(0, 0, 0.020), Vector3(0.155, 0.139, 0.020), "dce9df")
			Art.oval(disc, Vector3(0.007, 0.002, 0.034), Vector3(0.034, 0.032, 0.013), "6a8484")
		3:
			var cap := Node3D.new()
			cap.position = Vector3(0, 1.506, 0.081)
			cap.rotation.x = -0.072
			if host.uses_stl:
				StlFit.fit_cap(cap)
			parent.add_child(cap)
			Art.oval(cap, Vector3(0, 0.012, 0.01), Vector3(0.592, 0.129, 0.55), "293a51")
			Art.oval(cap, Vector3(0, -0.021, 0.202), Vector3(0.522, 0.047, 0.369), "28364b")
			Art.oval(cap, Vector3(0, 0.067, 0.024), Vector3(0.662, 0.159, 0.583), "42546d")
			Art.oval(cap, Vector3(0, 0.056, 0.313), Vector3(0.084, 0.078, 0.026), "e1b864")
			Art.oval(cap, Vector3(0, 0.053, 0.33), Vector3(0.043, 0.044, 0.013), "f1d68a")
		4:
			var beret := Node3D.new()
			beret.position = Vector3(0.015, 1.515, 0.093)
			beret.rotation.z = -0.16
			if host.uses_stl:
				StlFit.fit_beret(beret)
			parent.add_child(beret)
			Art.oval(beret, Vector3.ZERO, Vector3(0.481, 0.137, 0.43), "d77738")
			for side: float in [-1.0, 1.0]:
				var leaf := Art.oval(beret, Vector3(side * 0.093, 0.074, 0.052), Vector3(0.202, 0.060, 0.099), "708654")
				leaf.rotation.y = side * 0.50
			_tube(beret, PackedVector3Array([Vector3(0, 0.04, 0), Vector3(0.007, 0.106, 0), Vector3(0.051, 0.154, -0.023), Vector3(0.042, 0.196, -0.037)]), 0.032, "698052")
		5:
			var towel := Node3D.new()
			towel.position = Vector3(-0.016, 1.541, 0.098)
			towel.rotation = Vector3(-0.09, -0.23, 0.10)
			if host.uses_stl:
				StlFit.fit_towel(towel)
			parent.add_child(towel)
			var underside := _fold(towel, Vector3(0.307, 0.036, 0.192), "e4c4bd")
			underside.position = Vector3(-0.009, 0.006, 0.005)
			var top := _fold(towel, Vector3(0.358, 0.052, 0.213), "f1d5cb")
			top.position = Vector3(0.008, 0.038, -0.003)
			top.rotation.y = 0.065

		7:
			var at := Vector3(.025,1.52,.094)
			if host.uses_stl:
				at.y += .04
			Art.oval(parent,at,Vector3(.30,.10,.33),"fff0da")
			var crown := Art.oval(parent,at+Vector3(.023,.09,-.031),Vector3(.257,.23,.26),"a82f48")
			crown.rotation.z = -.29
			var tip := Art.oval(parent,at+Vector3(.115,.135,-.065),Vector3(.19,.128,.146),"a82f48")
			tip.rotation.z = -.42
			Art.oval(parent,at+Vector3(.194,.11,-.064),Vector3.ONE*.102,"fff0da")

static func _fold(parent: Node3D, size: Vector3, paint: String) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.subdivide_width = 18
	box.subdivide_height = 4
	box.subdivide_depth = 12
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var radius := minf(size.y * 0.45, 0.017)
	var inner := size * 0.5 - Vector3.ONE * radius
	for i in vertices.size():
		var core := vertices[i].clamp(-inner, inner)
		normals[i] = (vertices[i] - core).normalized()
		var rounded := core + normals[i] * radius
		var bend := 1.55 * rounded.x * rounded.x + 0.40 * rounded.z * rounded.z
		vertices[i] = rounded - Vector3.UP * bend
		normals[i] = Vector3(normals[i].x + 3.10 * rounded.x * normals[i].y,
			normals[i].y, normals[i].z + 0.80 * rounded.z * normals[i].y).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return Art.piece(parent, mesh, Vector3.ZERO, Vector3.ONE, paint)

static func _trade_top(host: Node3D, parent: Node3D, cloth: String, trim: String) -> void:
	_wrap(host,parent,Vector2(.355,.754),cloth,.033)
	for side: float in [-1.0,1.0]:
		_sleeve(host,parent,side,cloth,false)
		_panel(host,parent,[Vector2(side*.06,.725),Vector2(side*.37,.756),Vector2(side*.55,.697),Vector2(side*.19,.649)],trim,.05)
	_pocket(host,parent,.53,.55,trim,.05,.16)
	_button(host,parent,0.0,.55,.053,.038,trim)

static func _apron(host: Node3D, parent: Node3D, strap := "ac6f56", cloth := "c67f64", pocket := "eab88e") -> void:
	_wrap(host, parent, Vector2(0.363, 0.423), strap, 0.028)
	var bib := [Vector2(-0.49, 0.686), Vector2(0.49, 0.686), Vector2(0.41, 0.437), Vector2(0.93, 0.382), Vector2(1.16, 0.208), Vector2(0.91, 0.174), Vector2(-0.91, 0.174), Vector2(-1.16, 0.208), Vector2(-0.93, 0.382), Vector2(-0.41, 0.437)]
	_panel(host, parent, bib, cloth, 0.044)
	for side: float in [-1.0, 1.0]:
		_seam(host, parent, [Vector2(side * 0.37, 0.674), Vector2(side * 0.49, 0.746), Vector2(side * 0.95, 0.783), Vector2(side * 1.72, 0.75)], 0.022, 0.021, "e9be92")
	_pocket(host, parent, 0.0, 0.32, pocket, 0.052, 0.42)

static func _trousers(host: Node3D, parent: Node3D, heights: Vector2, paint: String, loft: float, ankle: float) -> void:
	for hip in host.legs:
		_cuffed_limb(hip, parent, paint, ankle)
	# The seat follows the actual pelvis between two individually moving legs.
	if host.uses_stl:
		heights.x = 0.205
	_wrap(host, parent, heights, paint, loft, Vector2.ZERO, false, host.uses_stl)

static func _overalls(host: Node3D, parent: Node3D) -> void:
	_trousers(host, parent, Vector2(0.165, 0.431), "668896", 0.024, 0.144 if host.uses_stl else 0.173)
	_panel(host, parent, [Vector2(-0.65, 0.399), Vector2(-0.45, 0.636), Vector2(0.45, 0.636), Vector2(0.65, 0.399)], "7395a1", 0.033)
	for side: float in [-1.0, 1.0]:
		_seam(host, parent, [Vector2(side * 0.345, 0.593), Vector2(side * 0.51, 0.727), Vector2(side * 0.95, 0.789), Vector2(side * 1.87, 0.746), Vector2(side * 2.57, 0.428)], 0.034, 0.027, "7495a0")
		_button(host, parent, side * 0.36, 0.607, 0.056, 0.037, "e2bd7c")
	_pocket(host, parent, 0.0, 0.527, "5b8191", 0.044, 0.25)

static func _doctor(host: Node3D, parent: Node3D) -> void:
	_wrap(host, parent, Vector2(0.246, 0.767), "90b6b2", 0.014)
	_wrap(host, parent, Vector2(0.191, 0.757), "ece9dd", 0.037, Vector2(0.065, 0.41))
	for side: float in [-1.0, 1.0]:
		_sleeve(host, parent, side, "e7e4d8", true)
		var lapel := [Vector2(side * 0.57, 0.753), Vector2(side * 0.23, 0.772), Vector2(side * 0.08, 0.513), Vector2(side * 0.52, 0.639), Vector2(side * 0.39, 0.663), Vector2(side * 0.67, 0.683)]
		_panel(host, parent, lapel, "fffaf0", 0.053)
		_pocket(host, parent, side * 0.625, 0.362, "dedfd7", 0.050, 0.15)
	_button(host, parent, 0.14, 0.460, 0.052, 0.026, "a9b4ae")
	_button(host, parent, 0.13, 0.390, 0.052, 0.026, "a9b4ae")
	_seam(host, parent, [Vector2(-0.66, 0.754), Vector2(-0.63, 0.684), Vector2(-0.53, 0.593), Vector2(-0.33, 0.580), Vector2(-0.25, 0.623), Vector2(-0.27, 0.727)], 0.068, 0.010, "425b5c")
	_seam(host, parent, [Vector2(-0.44, 0.574), Vector2(-0.38, 0.511), Vector2(-0.17, 0.489)], 0.069, 0.009, "425b5c")
	_button(host, parent, -0.155, 0.491, 0.073, 0.064, "637c7c")
	_button(host, parent, -0.155, 0.491, 0.085, 0.043, "bdd0c5")

static func _officer(host: Node3D, parent: Node3D) -> void:
	_trousers(host, parent, Vector2(0.164, 0.409), "374963", 0.022, 0.113 if host.uses_stl else 0.150)
	_wrap(host, parent, Vector2(0.366, 0.756), "84a9be", 0.028)
	_wrap(host, parent, Vector2(0.352, 0.417), "3a4554", 0.048)
	_panel(host, parent, [Vector2(-0.142, 0.406), Vector2(0.142, 0.406), Vector2(0.142, 0.365), Vector2(-0.142, 0.365)], "e7c881", 0.058)
	for side: float in [-1.0, 1.0]:
		_sleeve(host, parent, side, "799fb7", false)
		_panel(host, parent, [Vector2(side * 0.05, 0.722), Vector2(side * 0.36, 0.758), Vector2(side * 0.54, 0.702), Vector2(side * 0.22, 0.665)], "acd0d8", 0.043)
		_pocket(host, parent, side * 0.53, 0.56, "78a0b6", 0.041, 0.145)
	_panel(host, parent, [Vector2(-0.083, 0.729), Vector2(0.083, 0.729), Vector2(0.049, 0.680), Vector2(0.103, 0.526), Vector2(0, 0.489), Vector2(-0.103, 0.526), Vector2(-0.049, 0.680)], "354961", 0.052)
	_panel(host, parent, [Vector2(0.34, 0.643), Vector2(0.47, 0.663), Vector2(0.6, 0.643), Vector2(0.578, 0.595), Vector2(0.468, 0.568), Vector2(0.358, 0.595)], "ddba72", 0.053)
	_button(host, parent, 0.47, 0.625, 0.059, 0.030, "f4d89c")

# The sleeve uses the foreleg's actual rest mesh. Its cuff follows the foreleg
# joint as the resident walks and sits, and leaves the wrist and digits free.
static var fabric_shader: Shader

static func _sleeve(host: Node3D, garment: Node3D, side: float, paint: String, long_sleeve: bool) -> void:
	var cut := 0.468 if long_sleeve else 0.559
	if host.uses_stl:
		cut = 0.431 if long_sleeve else 0.586
	_cuffed_limb(host.arms[0 if side < 0 else 1], garment, paint, cut)

static func _cuffed_limb(joint: Node3D, garment: Node3D, paint: String, cut: float) -> void:
	if fabric_shader == null:
		fabric_shader = Shader.new()
		fabric_shader.code = """
shader_type spatial;
uniform vec4 fabric : source_color;
uniform float cuff_height;
varying float above_cuff;
void vertex() {
	above_cuff = VERTEX.y - cuff_height;
	float folded_edge = 1.0 - smoothstep(0.0, 0.025, abs(above_cuff - 0.013));
	VERTEX += NORMAL * (0.013 + 0.009 * folded_edge);
}
void fragment() {
	if (above_cuff < 0.0) { discard; }
	float edging = 1.0 - smoothstep(0.015, 0.021, above_cuff);
	ALBEDO = fabric.rgb * mix(1.0, 0.84, edging);
	ROUGHNESS = 0.94;
	SPECULAR = 0.22;
}
"""
	var material := ShaderMaterial.new()
	material.shader = fabric_shader
	material.set_shader_parameter("fabric", Color(paint))
	material.set_shader_parameter("cuff_height", cut)
	var limb: MeshInstance3D = joint.get_child(0).get_child(0)
	var fabric := MeshInstance3D.new()
	fabric.mesh = limb.mesh
	fabric.material_override = material
	limb.add_child(fabric)
	garment.tree_exiting.connect(fabric.queue_free, CONNECT_ONE_SHOT)

static func _pumpkin(host: Node3D, parent: Node3D) -> void:
	_wrap(host, parent, Vector2(PUMPKIN_HEM, PUMPKIN_NECK), "db843d", 0.0, Vector2.ZERO, true)
	for side: float in [-1.0, 1.0]:
		var eye := side * 0.27
		_panel(host, parent, [Vector2(eye - 0.133, 0.474), Vector2(eye + 0.133, 0.474), Vector2(eye, 0.584)], "6b4432", 0.008, true)
	var grin := [Vector2(-0.402, 0.401), Vector2(-0.18, 0.369), Vector2(-0.179, 0.336), Vector2(-0.09, 0.336), Vector2(-0.082, 0.363), Vector2(0.181, 0.364), Vector2(0.401, 0.401), Vector2(0.305, 0.321), Vector2(0.14, 0.287), Vector2(-0.14, 0.287), Vector2(-0.305, 0.321)]
	_panel(host, parent, grin, "6b4432", 0.008, true)
	for leaf in 9:
		var a := TAU * leaf / 9
		_panel(host, parent, [Vector2(a - PI / 9, 0.754), Vector2(a - PI / 9, 0.729), Vector2(a - 0.19, 0.720),
			Vector2(a + 0.08, 0.650), Vector2(a + 0.23, 0.719), Vector2(a + PI / 9, 0.729), Vector2(a + PI / 9, 0.754)], "81915c" if leaf % 2 else "779154", 0.027, true)

static func _pumpkin_loft(host: Node3D, angle: float, height: float) -> float:
	var progress := clampf(inverse_lerp(PUMPKIN_HEM, PUMPKIN_NECK, height), 0.0, 1.0)
	var puff := pow(maxf(0.0, sin(PI * progress)), 0.7)
	if host.uses_stl:
		# Build deep gores across the front and back, with less stuffing just under the arms.
		var lobe := 0.79 + 0.21 * cos(8.0 * angle)
		var underarm := smoothstep(0.80, 0.99, absf(sin(angle)))
		return 0.017 + puff * lobe * (0.199 - 0.129 * underarm)
	var ribs := 0.80 + 0.20 * cos(8.0 * angle)
	var arm_clearance := smoothstep(0.35, 0.84, absf(sin(angle))) * smoothstep(-0.20, 0.52, cos(angle))
	return 0.020 + puff * ribs * (0.119 - 0.081 * arm_clearance)

static func _fabric_point(host: Node3D, angle: float, height: float, lift: float, fitted_seat := false) -> Vector3:
	if host.uses_stl:
		return StlFit.fabric_point(host, angle, height, lift, fitted_seat)
	return host._surface(angle, height, lift)

# Tailoring coordinates use angle around the animal and height from the ground.
static func _wrap(host: Node3D, parent: Node3D, heights: Vector2, paint: String, loft: float, gap := Vector2.ZERO, pumpkin := false, fitted_seat := false) -> void:
	const COLUMNS := 64
	const ROWS := 16
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(ROWS + 1):
		var v := float(row) / ROWS
		var y := lerpf(heights.x, heights.y, v)
		var opening := lerpf(gap.x, gap.y, smoothstep(0.47, 1.0, v))
		for col in range(COLUMNS + 1):
			var a := lerpf(opening, TAU - opening, float(col) / COLUMNS)
			var edge := minf(1.0, minf(v, 1.0 - v) * 28.0)
			var distance := lerpf(0.007, loft, edge)
			if pumpkin:
				distance = _pumpkin_loft(host, a, y)
			surface.add_vertex(_fabric_point(host, a, y, distance, fitted_seat))
	for row in ROWS:
		for col in COLUMNS:
			var lower := row * (COLUMNS + 1) + col
			var upper := lower + COLUMNS + 1
			for index: int in [lower, upper, lower + 1, lower + 1, upper, upper + 1]:
				surface.add_index(index)
	surface.generate_normals()
	Art.piece(parent, surface.commit(), Vector3.ZERO, Vector3.ONE, paint)

static func _panel(host: Node3D, parent: Node3D, outline: Array, paint: String, lift: float, pumpkin := false) -> void:
	var polygon := PackedVector2Array(outline)
	var indices := Geometry2D.triangulate_polygon(polygon)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Smaller triangles follow the belly even across wide lapels and the apron.
	for i in range(0, indices.size(), 3):
		var a := polygon[indices[i]]
		var b := polygon[indices[i + 2]]
		var c := polygon[indices[i + 1]]
		_panel_triangle(host, surface, a, b, c, lift, pumpkin, 2)
	surface.index()
	surface.generate_normals()
	Art.piece(parent, surface.commit(), Vector3.ZERO, Vector3.ONE, paint)

static func _panel_triangle(host: Node3D, surface: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, lift: float, pumpkin: bool, depth: int) -> void:
	if depth > 0:
		var ab := (a + b) * 0.5
		var bc := (b + c) * 0.5
		var ca := (c + a) * 0.5
		_panel_triangle(host, surface, a, ab, ca, lift, pumpkin, depth - 1)
		_panel_triangle(host, surface, ab, b, bc, lift, pumpkin, depth - 1)
		_panel_triangle(host, surface, ca, bc, c, lift, pumpkin, depth - 1)
		_panel_triangle(host, surface, ab, bc, ca, lift, pumpkin, depth - 1)
	else:
		for point: Vector2 in [a, b, c]:
			var distance := lift + (_pumpkin_loft(host, point.x, point.y) if pumpkin else 0.0)
			surface.add_vertex(_fabric_point(host, point.x, point.y, distance))

static func _pocket(host: Node3D, parent: Node3D, angle: float, height: float, paint: String, lift: float, width: float) -> void:
	_panel(host, parent, [Vector2(angle - width, height), Vector2(angle + width, height), Vector2(angle + width * 0.88, height - 0.077), Vector2(angle, height - 0.097), Vector2(angle - width * 0.88, height - 0.077)], paint, lift)

static func _button(host: Node3D, parent: Node3D, angle: float, height: float, lift: float, diameter: float, paint: String) -> void:
	var button := Art.oval(parent, _fabric_point(host, angle, height, lift), Vector3(diameter, diameter, diameter * 0.48), paint)
	button.rotation.y = angle

static func _seam(host: Node3D, parent: Node3D, path: Array, lift: float, radius: float, paint: String) -> void:
	var points := PackedVector3Array()
	for point: Vector2 in path:
		points.append(_fabric_point(host, point.x, point.y, lift))
	_tube(parent, points, radius, paint)

static func _head_band(host: Node3D, parent: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 48
	for row in 4:
		var y := 1.455 + row * 0.012
		var polar := sqrt(1.0 - pow((y - 1.187) / 0.366, 2))
		var padding := 0.013 if row == 1 or row == 2 else 0.007
		for column in range(SIDES + 1):
			var a := TAU * column / SIDES
			if host.uses_stl:
				surface.add_vertex(host.stl_surface(a, y, padding))
			else:
				surface.add_vertex(Vector3(sin(a) * (0.419 * polar + padding), y,
					0.028 + cos(a) * (0.386 * polar + padding)))
	for row in 3:
		for column in SIDES:
			var base := row * (SIDES + 1) + column
			var upper := base + SIDES + 1
			for index: int in [base, upper, base + 1, base + 1, upper, upper + 1]:
				surface.add_index(index)
	surface.generate_normals()
	Art.piece(parent, surface.commit(), Vector3.ZERO, Vector3.ONE, "67817d")

static func _tube(parent: Node3D, knots: PackedVector3Array, radius: float, paint: String) -> void:
	var path := PackedVector3Array()
	for i in range(knots.size() - 1):
		for step in 5:
			path.append(knots[i].cubic_interpolate(knots[i + 1], knots[maxi(0, i - 1)], knots[mini(knots.size() - 1, i + 2)], step / 5.0))
	path.append(knots[-1])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 8
	for i in path.size():
		var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]).normalized()
		var right := tangent.cross(Vector3.FORWARD).normalized()
		var up := tangent.cross(right)
		for side in SIDES:
			var a := TAU * side / SIDES
			var normal := right * cos(a) + up * sin(a)
			surface.set_normal(normal)
			surface.add_vertex(path[i] + normal * radius)
	for i in range(path.size() - 1):
		for side in SIDES:
			var base := i * SIDES
			var next := (side + 1) % SIDES
			for index: int in [base + side, base + SIDES + side, base + next, base + next, base + SIDES + side, base + SIDES + next]:
				surface.add_index(index)
	Art.piece(parent, surface.commit(), Vector3.ZERO, Vector3.ONE, paint)
