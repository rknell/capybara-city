extends RefCounted

static var materials: Dictionary[String, StandardMaterial3D] = {}
static var cube := BoxMesh.new()
static var sphere := SphereMesh.new()
static var cylinder := CylinderMesh.new()

static func _static_init() -> void:
	sphere.radial_segments = 24
	sphere.rings = 12
	cylinder.radial_segments = 24
	cylinder.rings = 1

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
