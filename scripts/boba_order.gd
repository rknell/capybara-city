extends Node3D

const Art = preload("res://scripts/toy_art.gd")
const FacilityArt = preload("res://scripts/facility_art.gd")
const Resident = preload("res://scripts/resident.gd")
const WORK := FacilityArt.BOBA_WORK
const GRIP := Vector3(.035,-.31,.10)
const SHAKE_AT := 1.65
const SEAL_AT := 3.15
const OFFER_AT := 4.35
const SECONDS := 5.9

var worker: Resident
var customer: Resident
var cup: Node3D
var pitcher: Node3D
var stream: Node3D
var tea: Node3D
var seal: Node3D
var straw: Node3D
var elapsed := 0.0

func begin(operator: Resident, guest: Resident) -> void:
	worker = operator
	customer = guest
	cup = FacilityArt.boba_cup(self,WORK)
	tea = cup.get_node("Tea")
	seal = cup.get_node("Seal")
	straw = seal.get_node("Straw")
	tea.scale.y = .01
	seal.hide()
	pitcher = FacilityArt.boba_pitcher(self)
	stream = Art.disc(self,Vector3.ZERO,Vector3.ONE,"d6aa85")
	stream.hide()

func tick(routine, delta: float) -> String:
	elapsed = minf(elapsed+delta,SECONDS)
	worker.animate_walk(false,delta)
	customer.animate_walk(false,delta)
	var reach_in := smoothstep(0.0,.34,elapsed)*(1.0-smoothstep(5.22,SECONDS,elapsed))
	var shoulder_turn := .65*smoothstep(OFFER_AT,OFFER_AT+.59,elapsed)
	worker.visual.rotation.y = global_rotation.y-.30+shoulder_turn
	customer.visual.rotation.y = global_rotation.y+PI-.32
	lean_to(worker,Vector3(-.04,0,-.87*worker.visual.scale.z),reach_in)
	lean_to(customer,Vector3(.14,0,.94*customer.visual.scale.z),reach_in)
	worker.head_joint.rotation.y += .66-shoulder_turn
	worker.head_joint.rotation.x -= .12*reach_in
	customer.head_joint.rotation.y -= .32
	if elapsed < SHAKE_AT:
		pour(routine)
		return "Pouring milk tea"
	if elapsed < SEAL_AT:
		shake(routine,elapsed-SHAKE_AT)
		return "Shaking the boba"
	if elapsed < OFFER_AT:
		press_seal(routine,elapsed-SEAL_AT)
		return "Sealing the cup"
	offer(routine,elapsed-OFFER_AT)
	return "Handing over the boba"

func lean_to(actor: Resident, spot: Vector3, amount: float) -> void:
	var offset := actor.visual_base.to_local(to_global(spot))
	actor.visual.position.x = offset.x*amount
	actor.visual.position.z = offset.z*amount

func pour(routine) -> void:
	var lift := smoothstep(.08,.44,elapsed)*(1.0-smoothstep(1.22,1.61,elapsed))
	var tilt := smoothstep(.28,.58,elapsed)*(1.0-smoothstep(1.17,1.43,elapsed))
	pitcher.position = WORK + Vector3(.24,-.005,-.06).lerp(Vector3(.136,.30,0),lift)
	pitcher.rotation = Vector3(0,PI,-1.03*tilt)
	var fill := smoothstep(.49,1.27,elapsed)
	tea.scale.y = lerpf(.01,1.0,fill)
	stream.visible = elapsed > .44 and elapsed < 1.27
	if stream.visible:
		var source := to_local(pitcher.get_node("Spout").global_position)
		var surface := WORK + Vector3.UP*lerpf(-.095,.085,fill)
		var flow := smoothstep(.44,.55,elapsed)*(1.0-smoothstep(1.16,1.28,elapsed))
		stream.position = (source+surface)*.5
		stream.basis = Basis(Quaternion(Vector3.UP,surface.direction_to(source))).scaled_local(
			Vector3(.029*flow,source.distance_to(surface)*.5,.029*flow))
	routine.pose_reaching_paw(worker.arms[1],pitcher.to_global(Vector3(-.085,0,0)),smoothstep(0.0,.18,elapsed),2.50)
	routine.pose_reaching_paw(worker.arms[0],cup.to_global(Vector3(-.065,-.025,0)),smoothstep(.05,.38,elapsed),2.20)

func shake(routine, t: float) -> void:
	stream.hide()
	tea.scale.y = 1.0
	var lift := smoothstep(0.0,.27,t)*(1.0-smoothstep(1.19,1.50,t))
	var beat := sin((t-.24)*TAU*3.1)*smoothstep(.20,.33,t)*(1.0-smoothstep(1.13,1.29,t))
	cup.position = WORK + Vector3(-.09,.17,-.105)*lift + Vector3(.065,.075,0)*beat
	cup.rotation.z = -.20*lift-.32*beat
	var cover := pitcher.to_global(Vector3(-.085,0,0)).lerp(cup.to_global(Vector3.UP*.11),smoothstep(0.0,.22,t))
	routine.pose_reaching_paw(worker.arms[1],cover,1.0,2.50)
	routine.pose_reaching_paw(worker.arms[0],cup.to_global(Vector3(-.065,-.025,0)),1.0,2.20)

func press_seal(routine, t: float) -> void:
	cup.position = WORK
	cup.rotation.z = 0.0
	seal.show()
	var place := smoothstep(.12,.69,t)
	var press := sin(PI*smoothstep(.66,.91,t))
	seal.position = Vector3(.16,.17,.04).lerp(Vector3.UP*.102,place)
	seal.position.y += .074*sin(PI*place)-.007*press
	var insert := smoothstep(.88,1.16,t)
	straw.visible = t >= .88
	straw.position.y = lerpf(.16,.057,insert)
	var palm := seal.to_global(Vector3(-.025,.027,0))
	routine.pose_reaching_paw(worker.arms[1],palm.lerp(straw.global_position,smoothstep(.81,.91,t)),1.0,2.50)
	routine.pose_reaching_paw(worker.arms[0],cup.to_global(Vector3(-.065,-.025,0)),1.0,2.20)

func offer(routine, t: float) -> void:
	seal.position = Vector3.UP*.102
	straw.show()
	straw.position.y = .057
	var extend := smoothstep(0.0,.78,t)
	var receive := smoothstep(.83,SECONDS-OFFER_AT,t)
	var meet := Vector3(-.27,.98,.13)
	var paw := customer.arms[1]
	# Finish the pass at the same grip and size used during the takeaway walk.
	paw.rotation = Vector3(-.95,0,0)
	paw.scale = Vector3.ONE
	var carried := paw.global_transform * Transform3D(Basis(Vector3.RIGHT,.95-customer.body.rotation.x),GRIP)
	cup.transform = Transform3D(Basis.IDENTITY,WORK.lerp(meet,extend) + Vector3.UP*.075*sin(PI*extend))
	cup.global_transform = cup.global_transform.interpolate_with(carried,receive)
	routine.pose_reaching_paw(paw,to_global(meet+Vector3(-.055,-.025,.025)),
		smoothstep(.10,.69,t)*(1.0-receive),2.15,lerpf(-.16,-.95,receive))
	routine.pose_reaching_paw(worker.arms[0],cup.to_global(Vector3(.055,-.025,-.025)),1.0-smoothstep(.81,1.21,t),2.4)
	routine.pose_reaching_paw(worker.arms[1],cup.to_global(Vector3(.045,.080,0)),1.0-smoothstep(0.0,.38,t),2.50)

func stop() -> void:
	for actor: Resident in [worker,customer]:
		if is_instance_valid(actor):
			actor.visual.position = Vector3.ZERO
			for arm in actor.arms:
				arm.basis = Basis.IDENTITY
			actor.animate_walk(false,0.0)
	hide()
	queue_free()
