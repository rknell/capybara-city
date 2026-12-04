extends MeshInstance3D

var wearer: Node3D
var previous_position: Vector3
var speed := 0.0
var phase := 0.0

func _ready() -> void:
	previous_position = wearer.global_position

func _physics_process(delta: float) -> void:
	# Seated passengers travel with the bus even when their own velocity is zero.
	var at := wearer.global_position
	var travel := Vector2(at.x - previous_position.x, at.z - previous_position.z).length()
	previous_position = at
	var measured := travel / delta
	if measured > 12.0: # Ignore placement jumps such as boarding.
		measured = 0.0
	speed = lerpf(speed, measured, 1.0 - exp(-8.0 * delta))
	phase = fmod(phase + delta * (2.0 + speed * 2.1), TAU)
	material_override.set_shader_parameter("travel_speed", speed)
	material_override.set_shader_parameter("phase", phase)
