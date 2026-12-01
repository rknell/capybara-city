extends RefCounted

static var materials: Dictionary[String, StandardMaterial3D] = {}
static var cube := BoxMesh.new()
static var sphere := SphereMesh.new()
static var cylinder := CylinderMesh.new()
static var bevel: ArrayMesh
static var clay_grain: NoiseTexture2D
static var clay_finishes: Dictionary[String, StandardMaterial3D] = {}

static func _static_init() -> void:
	sphere.radial_segments = 24
	sphere.rings = 12
	cylinder.radial_segments = 24
	cylinder.rings = 1
	bevel = beveled_mesh()
	clay_grain = preload("res://assets/characters/clay-grain.tres").duplicate()
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(.84,.84,.84),Color.WHITE])
	clay_grain.color_ramp = ramp

static func beveled_mesh() -> ArrayMesh:
	var outline := [Vector2(.38,-.5),Vector2(.5,-.38),Vector2(.5,.38),Vector2(.38,.5),
		Vector2(-.38,.5),Vector2(-.5,.38),Vector2(-.5,-.38),Vector2(-.38,-.5)]
	var rings: Array[PackedVector3Array] = []
	for y: float in [-.5,-.37,.34,.5]:
		var rim := PackedVector3Array()
		for point: Vector2 in outline:
			var xz := point*.89 if absf(y) == .5 else point
			rim.append(Vector3(xz.x,y,xz.y))
		rings.append(rim)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	for row in 3:
		for i in 8:
			var next := (i+1)%8
			var low := rings[row]
			var high := rings[row+1]
			for point: Vector3 in [low[i],low[next],high[next],low[i],high[next],high[i]]:
				mesh.add_vertex(point)
	for i in range(1,7):
		for point: Vector3 in [rings[3][0],rings[3][i],rings[3][i+1],
				rings[0][0],rings[0][i+1],rings[0][i]]:
			mesh.add_vertex(point)
	mesh.generate_normals()
	return mesh.commit()

static func clay_material(hex: String) -> StandardMaterial3D:
	if not clay_finishes.has(hex):
		var clay := material(hex).duplicate() as StandardMaterial3D
		clay.albedo_texture = clay_grain
		clay.uv1_triplanar = true
		clay.uv1_world_triplanar = true
		clay.uv1_scale = Vector3.ONE*1.45
		clay.roughness = .91
		clay_finishes[hex] = clay
	return clay_finishes[hex]

static func clay_block(parent: Node3D, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
	var block := piece(parent,bevel,at,size,hex)
	block.material_override = clay_material(hex)
	return block

static func material(hex: String) -> StandardMaterial3D:
	if not materials.has(hex):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(hex)
		paint.roughness = 0.84
		materials[hex] = paint
	return materials[hex]

static func piece(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material(hex)
	part.position = at
	part.scale = size
	parent.add_child(part)
	return part

static func box(parent: Node3D, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
	return piece(parent, cube, at, size, hex)

static func oval(parent: Node3D, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
	return piece(parent, sphere, at, size, hex)

static func disc(parent: Node3D, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
	return piece(parent, cylinder, at, size, hex)

static func solid(parent: Node3D, at: Vector3, size: Vector3, hex: String) -> void:
	box(parent, at, size, hex)
	var body := StaticBody3D.new()
	body.position = at
	parent.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
