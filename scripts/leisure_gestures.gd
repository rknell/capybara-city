extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const F = preload("res://scripts/facilities.gd")
const Watering = preload("res://scripts/planter_watering.gd")
const FacilityArt = preload("res://scripts/facility_art.gd")

static func book(parent: Node3D) -> Node3D:
	var cover := FacilityArt.hinge(parent,Vector3(.10,.65,.38),"LibraryBook")
	Art.box(cover,Vector3(-.085,0,0),Vector3(.18,.024,.23),"aa7391")
	Art.box(cover,Vector3(-.085,.017,0),Vector3(.16,.016,.21),"fff4d8")
	var board := FacilityArt.hinge(cover,Vector3.UP*.025,"Cover")
	Art.box(board,Vector3(.085,-.012,0),Vector3(.18,.014,.23),"aa7391")
	Art.box(board,Vector3(.082,.001,0),Vector3(.16,.014,.21),"fbebbd")
	var page := FacilityArt.hinge(cover,Vector3.UP*.038,"Page")
	Art.box(page,Vector3(.080,0,0),Vector3(.158,.005,.201),"fff4d8")
	# Pictures on both faces stay readable as the leaf crosses the spine.
	for side: float in [-1.0,1.0]:
		Art.oval(page,Vector3(.077,.005*side,-.024),Vector3(.075,.004,.07),"ed9a53")
		Art.oval(page,Vector3(.097,.006*side,-.058),Vector3(.031,.004,.017),"769766")
		for line in 2:
			Art.box(page,Vector3(.08,.006*side,.036+.020*line),Vector3(.104-.017*line,.003,.006),"ad8492")
	for line in 3:
		Art.box(cover,Vector3(-.082,.028,.007+.025*line),Vector3(.112-.009*line,.003,.007),"ad8492")
	Art.oval(board,Vector3(.083,.014,-.023),Vector3(.081,.006,.054),"83aaa3")
	board.rotation.z = PI
	page.rotation.z = PI
	return cover

static func reading(r, kind: String, elapsed: float) -> void:
	var held: Node3D = r.food
	var actor = r.resident
	var face: Vector3 = r.home.editor.center(r.slot.face)
	var t := clampf(elapsed/r.FACILITY_SECONDS,0,1)
	var shelf := kind == "Bookshelf"
	if shelf:
		var returning: bool = r.home.leisure.inventory(actor).get("book",false)
		var travel := smoothstep(.20,.67,t)
		var take := 1.0-travel if returning else travel
		var edge := face.move_toward(actor.position,.18)+Vector3.UP*.66
		var model: Node3D = r.home.editor.nodes[r.slot.key]
		var spine := model.get_node_or_null("LendingBook") as Node3D
		if spine != null:
			edge = spine.global_position
			spine.visible = t >= .83 if returning else t <= .10
		var lap: Vector3 = actor.visual.to_global(Vector3(.15,.64,.43))
		held.global_position = edge.lerp(lap,take)+Vector3.UP*.10*sin(PI*take)
		held.rotation.z = lerpf(PI*.47,-.07,take)
		held.visible = t < .83 if returning else t > .10
		actor.head_joint.rotation.x += .12*sin(PI*t)
	else:
		var opening := smoothstep(.04,.22,t)*(1.0-smoothstep(.84,.98,t))
		var turn := smoothstep(.39,.64,t)
		held.scale = Vector3.ONE*1.45
		held.position = Vector3(.04,.61+.12*opening,.60)
		held.rotation.x = -.20+.32*opening
		var page: Node3D = held.get_node("Page")
		held.get_node("Cover").rotation.z = PI*(1.0-opening)
		page.rotation.z = PI*(1.0-opening)+PI*.97*turn*opening
		actor.head_joint.rotation.x += .21*opening
		r.pose_reaching_paw(actor.arms[0],held.to_global(Vector3(-.11,.025,.05)),opening,2.1)
		var edge := page.to_global(Vector3(.132,.008,.060))
		var turn_grip := smoothstep(.28,.38,t)*(1.0-smoothstep(.64,.74,t))
		var support := held.to_global(Vector3(.09,.025,.055))
		r.pose_reaching_paw(actor.arms[1],support.lerp(edge,turn_grip),1.0,2.2)
		return
	r.pose_reaching_paw(actor.arms[1],held.to_global(Vector3(.09,.025,.055)),1.0,2.2)

static func listener(r, elapsed: float) -> void:
	var worker = r.home.facility_worker(r.visit_id)
	if worker == null or r.home.routines[worker].work_id != r.visit_id: return
	var worker_routine = r.home.routines[worker]
	var at: Vector3 = worker.global_position+Vector3.UP
	if is_instance_valid(worker_routine.food) and worker_routine.food.visible:
		at = worker_routine.food.global_position
	var toward: Vector3 = at-r.resident.visual.global_position
	r.resident.visual.rotation.y = atan2(toward.x,toward.z)
	var look: Vector3 = r.resident.visual.to_local(at)
	r.resident.head_joint.rotation.y = clampf(atan2(look.x,look.z),-.65,.65)
	r.resident.head_joint.rotation.x -= .19+.09*sin(elapsed*3.0)

static func garden(r, elapsed: float) -> void:
	var stage: int = r.home.leisure.crops.get(r.slot.id,0)
	var actor = r.resident
	var t := clampf(elapsed/r.FACILITY_SECONDS,0,1)
	var soil: Vector3 = r.home.editor.center(r.slot.face).move_toward(actor.position,.21)+Vector3.UP*.33
	if stage == 1:
		var target := Transform3D(actor.visual.global_basis.orthonormalized(),soil-Vector3.UP*.09)
		Watering.pose(actor,r.food,target,1.0,t*Watering.SECONDS)
		return
	if stage == 2:
		var plot: Node3D = r.home.editor.nodes[r.slot.key]
		var crops := plot.get_node_or_null("ActivityItems")
		var closest: Node3D
		if crops != null:
			for plant: Node3D in crops.get_children():
				if plant.is_in_group("HarvestableVegetable") and (closest == null or plant.global_position.distance_squared_to(actor.position) < closest.global_position.distance_squared_to(actor.position)):
					closest = plant
		if closest != null:
			soil = closest.global_position
			closest.hide()
			r.food.set_meta("picked_crop",closest.get_instance_id())
	var held: Vector3 = actor.visual.to_global(Vector3(.21,.61,.45))
	var bend := smoothstep(.06,.33,t)*(1.0-smoothstep(.58,.86,t))
	actor.body.rotation.x += .29*bend
	actor.head_joint.rotation.x += .20*bend
	if stage == 0:
		var press := smoothstep(.20,.52,t)
		r.food.global_position = held.lerp(soil,press)
		r.food.visible = t < .61
		r.pose_reaching_paw(actor.arms[1],r.food.global_position,bend,2.35)
		r.pose_reaching_paw(actor.arms[0],soil+actor.visual.basis.x*(.13-.12*smoothstep(.54,.73,t)),bend,2.3)
	else:
		var pull := smoothstep(.43,.60,t)
		r.food.global_position = soil.lerp(held,pull)+Vector3.UP*(.16*sin(PI*pull))
		r.food.rotation.z = .12*sin(t*47.0)*bend*(1.0-pull)
		r.pose_reaching_paw(actor.arms[1],r.food.global_position,smoothstep(.05,.31,t),2.35)

static func rod(parent: Node3D) -> Node3D:
	var grip := FacilityArt.hinge(parent,Vector3(.22,.61,.35),"Rod")
	Art.box(grip,Vector3.BACK*.47,Vector3(.031,.031,.94),"a67b55")
	Art.box(grip,Vector3.ZERO,Vector3(.05,.05,.17),"594a3b")
	Art.box(grip,Vector3.ZERO,Vector3(.009,1,.009),"d6e9e5").name = "Line"
	var bob := FacilityArt.hinge(grip,Vector3.ZERO,"Float")
	Art.oval(bob,Vector3.ZERO,Vector3(.068,.084,.068),"f9e2a8")
	Art.oval(bob,Vector3.UP*.028,Vector3(.060,.046,.060),"dc6652")
	Art.box(bob,Vector3.DOWN*.052,Vector3(.011,.052,.012),"d8ddd6")
	Art.oval(bob,Vector3(.012,-.075,0),Vector3(.034,.015,.014),"69747a")
	var reel := FacilityArt.hinge(grip,Vector3(-.045,-.025,.095),"Reel")
	Art.disc(reel,Vector3.ZERO,Vector3(.095,.034,.095),"49616c").rotation.z = PI/2
	Art.box(reel,Vector3(-.025,.025,0),Vector3(.043,.022,.020),"e7ba70")
	var fish := FacilityArt.hinge(grip,Vector3.ZERO,"Fish")
	Art.oval(fish,Vector3.ZERO,Vector3(.10,.14,.24),"85b9a5")
	var tail := Art.oval(fish,Vector3(0,-.015,-.126),Vector3(.036,.102,.087),"4e948e")
	tail.rotation.x = -.24
	for side: float in [-1.0,1.0]:
		Art.oval(fish,Vector3(side*.042,.022,.063),Vector3(.016,.023,.023),"3e4948")
	fish.hide()
	grip.set_meta("caught",randf()<.5)
	return grip

static func fishing(r, elapsed: float) -> void:
	var actor = r.resident
	var grip: Node3D = r.food
	var back := smoothstep(.03,.72,elapsed)*(1.0-smoothstep(.72,1.02,elapsed))
	var cast := smoothstep(.78,1.55,elapsed)*(1.0-smoothstep(4.85,6.31,elapsed))
	var nibble := smoothstep(3.55,3.85,elapsed)*(1.0-smoothstep(4.5,4.85,elapsed))
	var retrieve := smoothstep(4.78,5.38,elapsed)*(1.0-smoothstep(6.39,6.88,elapsed))
	grip.rotation.x = -.32-1.60*back-.14*nibble*sin(elapsed*15.0)-.43*retrieve
	var tip := grip.to_global(Vector3.BACK*.94)
	var bank: Vector3 = r.home.editor.center(r.slot.face)
	var direction: Vector3 = (bank-actor.position).normalized()
	var water := bank+direction*.18
	var fixture: Node3D = r.home.editor.nodes[r.slot.key]
	var pond: bool = r.home.editor.pieces[r.slot.key][0] == "Pond"
	water.y = fixture.global_position.y+(.115 if pond else .018)+.022+.013*sin(elapsed*5.0)-.060*nibble*absf(sin(elapsed*11.0))
	var float_pos := (tip+Vector3.DOWN*.26).lerp(water,cast)+Vector3.UP*(.27*sin(PI*cast))
	var bob := grip.get_node("Float") as Node3D
	bob.global_position = float_pos
	bob.global_basis = Basis.IDENTITY
	var line := grip.get_node("Line") as Node3D
	line.global_position = tip.lerp(float_pos,.5)
	line.global_basis = Basis(Quaternion(Vector3.UP,(tip-float_pos).normalized())).scaled_local(Vector3(.012,tip.distance_to(float_pos),.012))
	var reel := grip.get_node("Reel") as Node3D
	reel.rotation.x = retrieve*(elapsed-4.78)*11.0
	r.pose_reaching_paw(actor.arms[1],grip.global_position,1.0,2.1)
	r.pose_reaching_paw(actor.arms[0],reel.to_global(Vector3(-.025,.025,0)),1.0,2.4)
	actor.head_joint.rotation.x += .15*cast-.16*back-.16*retrieve
	var fish := grip.get_node("Fish") as Node3D
	fish.visible = grip.get_meta("caught") and elapsed > 4.91 and elapsed < 6.85
	if fish.visible:
		var release := smoothstep(6.22,6.85,elapsed)
		var hook := float_pos+Vector3.DOWN*.17
		fish.global_position = hook.lerp(water+direction*.13-Vector3.UP*.12,release)+Vector3.UP*.19*sin(PI*release)
		fish.global_basis = actor.visual.global_basis.orthonormalized()*Basis(Vector3.RIGHT,-1.12+release*1.5)
		fish.rotate_object_local(Vector3.UP,.38*sin(elapsed*22.0))

static func conversation(r, tone: String, listening: bool, elapsed: float) -> void:
	var actor = r.resident
	var t: float = elapsed - (r.ACTIVITY_SECONDS["Chat"]*.5 if listening else .18)
	var gesture := smoothstep(0.0,.36,t)*(1.0-smoothstep(1.17,1.62,t))
	var beat := sin(maxf(0,t)*11.0)*gesture
	actor.head_joint.rotation.z = 0.0
	match tone:
		"Nice":
			actor.head_joint.rotation.x += .15*beat if listening else .08*gesture
			if listening:
				actor.head_joint.rotation.z = .14*gesture
				actor.arms[0].rotation.x -= .66*gesture
			else:
				actor.arms[1].rotation.x -= .65*gesture
		"Funny":
			actor.body.rotation.x += (.17*absf(beat) if listening else -.12*gesture)
			actor.head_joint.rotation.z += .10*beat
			actor.arms[1].rotation.x -= .66*gesture
		"Mean":
			actor.body.rotation.x += (-.20 if listening else .20)*gesture
			actor.head_joint.rotation.y += .32*gesture if listening else .11*beat
			actor.arms[1].rotation.x -= (.3 if listening else .95)*gesture
		"Flirty":
			actor.head_joint.rotation.y += (-.28 if listening else .44)*gesture
			actor.head_joint.rotation.z += (.15 if listening else -.17)*gesture
			if listening:
				actor.arms[1].rotation.x -= (.62+.15*sin(t*14.0))*gesture
			else:
				actor.arms[0].rotation.x -= .83*gesture
