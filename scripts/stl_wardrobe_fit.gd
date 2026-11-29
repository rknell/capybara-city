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
