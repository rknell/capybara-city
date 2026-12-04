extends Node3D

const Art = preload("res://scripts/toy_art.gd")
const SECONDS := 4.0

var patient: CharacterBody3D
var doctor: CharacterBody3D
var paw: Node3D
var tongue: Node3D
var syringe: Node3D
var hammer: Node3D
var burst: Node3D
var elapsed := 0.0
var caption := "Having a check-up"
var patient_scale: Vector3
var patient_proportions: Vector3
var doctor_offset := Vector3.ZERO
var side := 1.0
var exam_sites: Array[MeshInstance3D] = []
var skin_points: Array[Vector3] = []

func begin(guest: CharacterBody3D, worker: CharacterBody3D, table: Node3D, full_size: bool) -> void:
	patient = guest
	doctor = worker
	patient_scale = patient.visual.scale
	patient_proportions = patient.body_proportions()
	# Older clinics can still use their original table when the next tile is blocked.
	if not full_size:
		patient.visual.scale = patient_proportions * .52
	var size: float = patient.visual.scale.y
	var resting_height := .585 + .25 * size
	patient.sit(table.to_global(Vector3(0,resting_height,(.43 if full_size else 0.0) + .72 * size)))
	patient.visual.rotation = Vector3(-PI/2,table.rotation.y,0)
	patient.visual.position = Vector3.ZERO
	side = -1.0 if table.to_local(doctor.global_position).x < 0 else 1.0
	var away: Vector3 = doctor.global_position - table.to_global(Vector3(0,0,.4 if full_size else 0.0))
	away.y = 0.0
	doctor_offset = away.normalized() * .33
	paw = doctor.arms[0]
	var limb_index := 0 if side < 0.0 else 1
	for limb: Node3D in [patient.arms[limb_index],patient.legs[limb_index]]:
		var mesh := limb.get_child(0).get_child(0) as MeshInstance3D
		var bounds := mesh.get_aabb()
		var sample := bounds.get_center()+Vector3.UP*bounds.size.y*.07
		var hit := mesh.mesh.generate_triangle_mesh().intersect_ray(sample+Vector3.BACK*bounds.size.z,Vector3.FORWARD)
		exam_sites.append(mesh)
		skin_points.append(hit.get("position",sample))

	tongue = Node3D.new()
	tongue.name = "ExamTongue"
	patient.head_space.add_child(tongue)
	var mouth_y := 1.023
	tongue.position = patient.head_point(.001,mouth_y)
	Art.oval(tongue,Vector3(0,0,.012),Vector3(.155,.083,.035),"553037")
	Art.oval(tongue,Vector3(0,-.024,.087),Vector3(.133,.051,.183),"ef8096").rotation.x = .29
	Art.oval(tongue,Vector3(0,-.006,.105),Vector3(.013,.009,.071),"cb5373").rotation.x = .29

	syringe = Node3D.new()
	syringe.name = "ExamSyringe"
	add_child(syringe)
	Art.disc(syringe,Vector3(0,-.068,0),Vector3(.085,.164,.085),"8bd8da")
	Art.disc(syringe,Vector3(0,.020,0),Vector3(.125,.029,.125),"fcf4e2")
	Art.disc(syringe,Vector3(0,.065,0),Vector3(.037,.085,.037),"fcf4e2")
	Art.disc(syringe,Vector3(0,.105,0),Vector3(.076,.028,.076),"8bd8da")
	Art.disc(syringe,Vector3(0,-.198,0),Vector3(.016,.104,.016),"758a95")

	hammer = Node3D.new()
	hammer.name = "ReflexHammer"
	add_child(hammer)
	Art.disc(hammer,Vector3(0,-.103,0),Vector3(.043,.245,.043),"8d9fad")
	Art.oval(hammer,Vector3(0,-.229,0),Vector3(.21,.101,.12),"ee9b7a")
	burst = Node3D.new()
	add_child(burst)
	for angle: float in [-.85,0.0,.85]:
		var ray := Art.oval(burst,Vector3.UP.rotated(Vector3.FORWARD,angle)*.15,Vector3(.036,.11,.036),"ffbf63")
		ray.rotation.z = -angle
	pose()

func _physics_process(delta: float) -> void:
	elapsed += delta
	pose()

func pose() -> void:
	var t := elapsed
	var prick := pulse(t,.38,.91,1.29)
	var say_ah := pulse(t,1.39,1.77,2.63)
	var tap := pulse(t,2.83,3.25,3.52)
	var kick := pulse(t,3.24,3.38,3.67) - .28 * pulse(t,3.56,3.71,3.91)
	var shrugs := pulse(t,.90,1.02,1.25)
	patient.visual.position.y = .012 * sin(t*5) + .045 * shrugs
	patient.body.rotation = Vector3.ZERO
	patient.head_joint.rotation = Vector3(.18*say_ah,side*.32*say_ah,.12*shrugs)
	for arm: Node3D in patient.arms:
		arm.rotation.x = -.13 * shrugs
	for leg: Node3D in patient.legs:
		leg.position.y = .361
		leg.rotation = Vector3.ZERO
	patient.legs[0 if side < 0 else 1].rotation.x = -.94 * kick
	tongue.visible = say_ah > .03
	tongue.scale = Vector3(1,1,maxf(.03,say_ah))

	var needle_beat := t < 1.35
	var reflex_beat := t >= 2.70
	caption = "A little poke!" if needle_beat else ("Testing reflexes" if reflex_beat else "Say aaah!")
	syringe.visible = needle_beat
	hammer.visible = reflex_beat
	var site := 1 if reflex_beat else 0
	var contact := exam_sites[site].to_global(skin_points[site])
	var reach := prick if needle_beat else (tap if reflex_beat else .45*say_ah)

	var lean := doctor.global_position.direction_to(contact)*(.17*tap+.05*prick)
	doctor.visual.position.x = doctor_offset.x+lean.x
	doctor.visual.position.z = doctor_offset.z+lean.z
	if not needle_beat and not reflex_beat:
		contact = tongue.global_position
	var glance: Vector3 = doctor.visual.to_local(contact)
	var reaching_paw: Node3D = doctor.arms[0 if glance.x < 0 else 1]
	if reaching_paw != paw:
		paw.rotation = Vector3.ZERO
		paw.scale = Vector3.ONE
		paw = reaching_paw
	doctor.head_joint.rotation.x = -.18*prick + .22*say_ah + .16*tap
	doctor.head_joint.rotation.y = clampf(atan2(glance.x,glance.z),-.55,.55)
	if needle_beat or reflex_beat:
		var tool := syringe if needle_beat else hammer
		var tip := Vector3(0,-.250 if needle_beat else -.266,0)
		var away := contact.direction_to(paw.global_position)
		var direction := (Vector3.DOWN-away*.47).normalized()
		tool.global_basis = Basis(Quaternion(Vector3.DOWN,direction))
		var raised := contact-direction*(.18 if needle_beat else .24)
		tool.global_position = raised.lerp(contact,reach)-tool.global_basis*tip
		doctor.pose_reaching_paw(paw,tool.to_global(Vector3(0,-.052,0)),1.0,3.25)
	else:
		doctor.pose_reaching_paw(paw,contact+Vector3.UP*.15,reach,2.3)

	var flash := pulse(t,.89,.99,1.17) + pulse(t,3.24,3.34,3.51)
	burst.visible = flash > .03
	burst.global_position = contact + Vector3.UP*.08
	burst.scale = Vector3.ONE * maxf(.03,flash)

func stop() -> void:
	set_physics_process(false)
	hide()
	patient.head_space.remove_child(tongue)
	tongue.queue_free()
	patient.visual.scale = patient_scale * (patient.body_proportions() / patient_proportions)
	doctor.visual.position.x = 0.0
	doctor.visual.position.z = 0.0
	doctor.head_joint.rotation = Vector3.ZERO
	paw.rotation = Vector3.ZERO
	paw.scale = Vector3.ONE
	queue_free()

static func pulse(time: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start,peak,time) * (1.0-smoothstep(peak,end,time))
