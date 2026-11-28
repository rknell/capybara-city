extends RefCounted

# The doll's shorter chest meets its imported head at a narrow neckline.
# Below the hips, hems hang outside the legs as fabric would.
static func fabric_point(host: Node3D, angle: float, pattern_y: float, lift: float, fitted_seat: bool) -> Vector3:
	var height := 0.075 + 0.98 * pattern_y
	if fitted_seat:
		return host._surface(angle, height, lift)
	var hip := 0.373
	var flare := maxf(0.0, hip - height) * 0.11
	var point: Vector3 = host._surface(angle, maxf(height, hip), lift + flare)
	point.y = height
	return point

# Hat origins use the head sculpt's rest coordinates. Each accessory inherits
# the same pivot as the ears and muzzle.
static func fit_cap(cap: Node3D) -> void:
	cap.position = Vector3(0, 1.532, 0.145)
	cap.scale = Vector3(1.08, 1.0, 1.12)

static func fit_beret(beret: Node3D) -> void:
	beret.position = Vector3(0.015, 1.550, 0.145)
	beret.scale = Vector3(1.08, 1.0, 1.10)

static func fit_towel(towel: Node3D) -> void:
	towel.position = Vector3(-0.016, 1.562, 0.14)
