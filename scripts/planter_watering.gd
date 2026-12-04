extends RefCounted

const Resident = preload("res://scripts/resident.gd")
const Art = preload("res://scripts/toy_art.gd")
const FacilityArt = preload("res://scripts/facility_art.gd")
const POSE := "Water window flowers"
const SECONDS := 5.0
const NOZZLE := Vector3(0,-.068,.405)

static func make_prop(parent: Node3D) -> Node3D:
	var food := FacilityArt.hinge(parent,Vector3.ZERO,"WateringProp")
	var can := FacilityArt.hinge(food,Vector3.ZERO,"Can")
	Art.oval(can,Vector3(0,-.145,.054),Vector3(.258,.228,.280),"548e88")
	Art.disc(can,Vector3(0,-.237,.054),Vector3(.192,.030,.204),"467670")
	Art.disc(can,Vector3(0,-.060,.107),Vector3(.141,.028,.141),"8fc0ad")
	Art.disc(can,Vector3(0,-.044,.107),Vector3(.108,.006,.108),"325e58")
	var handle := TorusMesh.new()
	handle.inner_radius = .048
	handle.outer_radius = .074
	handle.rings = 16
	handle.ring_segments = 8
	Art.piece(can,handle,Vector3(0,-.066,-.030),Vector3(1,1.02,1.43),"8fc0ad").rotation.z = PI/2
	var spout_base := Vector3(0,-.181,.15)
	var spout := NOZZLE-spout_base
	Art.disc(can,spout_base+spout*.5,Vector3(.042,spout.length(),.042),"548e88").rotation.x = atan2(spout.z,spout.y)
	Art.disc(can,NOZZLE,Vector3(.106,.036,.106),"efd7a5").rotation.x = PI/2
	Art.disc(can,NOZZLE+Vector3.BACK*.020,Vector3(.085,.008,.085),"c6aa79").rotation.x = PI/2
	for i in 12:
		Art.oval(food,Vector3.ZERO,Vector3(.023,.032,.022),"8cd8ed").name = "Drop%d" % i
	return food

static func pose(resident: Resident, food: Node3D, planter: Transform3D, face: float, elapsed: float, sweep_width := .24) -> void:
	var timer := SECONDS-elapsed
	var draw := smoothstep(.38,1.27,elapsed)*smoothstep(.22,.92,timer)
	var pour := smoothstep(1.23,1.86,elapsed)*smoothstep(.77,1.34,timer)
	var sweep := sin((elapsed-1.6)*2.9)
	var landing := planter*Vector3(sweep*sweep_width,.090,0)
	var outlet := landing+planter.basis.z.normalized()*face*.076+Vector3.UP*.225
	var can := food.get_node("Can") as Node3D
	var hip := Vector3(.43,.41,-.14)
	var carry := Vector3(.40,.63,.31)
	can.rotation = Vector3(.49*pour,-.20*pour,lerpf(.38,0.0,draw))
	var pouring_grip := food.to_local(outlet)-can.basis*(NOZZLE+Vector3.BACK*.024)
	can.position = hip.lerp(carry,draw).lerp(pouring_grip,pour)
	can.position.x += .09*sin(PI*draw)*(1.0-pour)
	can.visible = draw > .10
	var reach := smoothstep(0.0,.39,elapsed)*smoothstep(0.0,.28,timer)
	Resident.pose_reaching_paw(resident.arms[1],can.to_global(Vector3(0,.006,-.029)),reach,1.65,Resident.REST_ARM_PITCH)
	resident.arms[0].rotation.x -= .17*draw
	resident.head_joint.rotation.x += .15*draw+.10*pour
	var flowers := food.to_local(landing)
	resident.head_joint.rotation.y = lerpf(resident.head_joint.rotation.y,atan2(flowers.x,flowers.z)*.75,pour)
	var start := can.to_global(NOZZLE+Vector3.BACK*.024)
	for i in 12:
		var drop := food.get_node("Drop%d" % i) as MeshInstance3D
		var progress := fposmod(elapsed*3.1+i/12.0,1.0)
		var spread := (float(i%3)-1.0)*.065
		drop.visible = pour > .80
		drop.global_position = start.lerp(landing+planter.basis.x*spread,progress*progress)
