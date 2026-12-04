extends Node3D

# One controller per garment; hinges may live on the animated head or body.
var wearer: Node3D
var parts: Array[Dictionary] = []
var last_position := Vector3.INF
var last_yaw := 0.0
var phase := 0.0

func hinge(mount: Node3D, title: String, at: Vector3, amplitude := Vector3(.25,.12,.20)) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = title
	mount.add_child(pivot,true)
	pivot.position = at
	parts.append({"node":pivot,"amplitude":amplitude,"offset":Vector3.ZERO,"velocity":Vector3.ZERO})
	return pivot

func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not is_instance_valid(wearer):
		return
	var at := wearer.global_position
	var yaw: float = wearer.visual.global_rotation.y
	if not last_position.is_finite():
		last_position = at
		last_yaw = yaw
	var movement := (at-last_position)/delta
	var turn := wrapf(yaw-last_yaw,-PI,PI)/delta
	last_position = at
	last_yaw = yaw
	# Ignore teleporting/boarding, including large rotations from scene placement.
	if movement.length() > 12.0:
		movement = Vector3.ZERO
		turn = 0.0
	turn = clampf(turn,-4.0,4.0)
	var strength := clampf(movement.length()/3.3,0.0,1.4)
	phase = fmod(phase+delta*(1.4+9.0*strength),TAU)
	var step := minf(delta,.033)
	for i in parts.size():
		var part := parts[i]
		var pivot: Node3D = part.node
		if not is_instance_valid(pivot):
			continue
		var beat := phase-i*.43
		var target := Vector3(sin(beat),sin(beat*.5),cos(beat*1.7))*strength
		target += Vector3(clampf(movement.y*.2,-.6,.6),-turn*.22,turn*.13)
		# Small breathing/twitch motion keeps the wardrobe preview alive.
		target += Vector3(.035*sin(beat*.7),0,.025*cos(beat))
		target *= part.amplitude
		var velocity: Vector3 = part.velocity
		var offset: Vector3 = part.offset
		velocity += ((target-offset)*95.0-velocity*12.0)*step
		offset += velocity*step
		part.velocity = velocity
		part.offset = offset
		pivot.rotation = offset
