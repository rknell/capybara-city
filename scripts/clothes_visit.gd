extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const HomeArt = preload("res://scripts/home_art.gd")
const Resident = preload("res://scripts/resident.gd")
const Editor = preload("res://scripts/plot_editor.gd")

enum Stage { TO_BOOTH, CHANGING, TO_MIRROR, REVIEW, TO_REGISTER, PACKING }
const CHANGE_SECONDS := 2.45
const BOOTH_SECONDS := 1.35
const COMPLIMENTS := ["That looks lovely on you!", "Oh, I love that one!", "Look at you! Gorgeous!", "That colour suits you so well!"]

var stage := Stage.TO_BOOTH
var elapsed := 0.0
var index := 0
var outfits: Array[int] = []
var tossed: Node3D
var packing_bag: Node3D
var folded_outfit: Node3D
var door: Node3D
var layout: Dictionary
var scenarios: Array[String] = []
var selections := {}

func _init(shop_layout: Dictionary, customer: Resident, full_wardrobe := false) -> void:
	layout = shop_layout
	if full_wardrobe:
		for scenario: String in Resident.OUTFIT_SCENARIOS:
			var trials := outfit_trials(scenario,customer.resident_id)
			outfits.append_array(trials)
			for trial in trials.size():
				scenarios.append(scenario)
			selections[scenario] = trials.back()
		return
	for label: String in Resident.default_clothes():
		var index := Resident.CLOTHES.find(label)
		if index >= Resident.LEGACY_CLOTHES.size() and index != customer.clothes:
			outfits.append(index)
	outfits.shuffle()
	outfits.resize(randi_range(3,8))

static func outfit_trials(scenario: String, resident_id: String) -> Array[int]:
	var labels := Resident.scenario_choices(scenario)
	if scenario == "Casual":
		labels = Resident.Wardrobe.CASUAL.keys() + Resident.Wardrobe.ANIMAL_SUITS.keys()
	labels.shuffle()
	labels.resize(3)
	if scenario == "Casual":
		# Customers seek out the moving details: always offer one waggly suit,
		# while keeping three distinct choices and their colour preferences.
		var waggly := Resident.Wardrobe.ANIMAL_SUITS.keys().filter(func(label):
			return label not in ["Red fox onesie","Panda onesie","Black cat onesie","Honey bear onesie"])
		waggly.shuffle()
		if not labels.any(func(label): return label in waggly):
			labels[2] = waggly[0]
	# Each resident consistently favours a colour family, within the styles they tried.
	var hue := float(posmod(resident_id.hash(),360))/360.0
	labels.sort_custom(func(first,second): return preference_distance(first,hue) > preference_distance(second,hue))
	var choices: Array[int] = []
	for label: String in labels:
		choices.append(Resident.CLOTHES.find(label))
	return choices

static func preference_distance(label: String, hue: float) -> float:
	var waggly := label in Resident.Wardrobe.ANIMAL_SUITS and label not in ["Red fox onesie","Panda onesie","Black cat onesie","Honey bear onesie"]
	return palette_distance(label,hue) - (.22 if waggly else 0.0)

static func palette_distance(label: String, hue: float) -> float:
	var design: Array = Resident.Wardrobe.CATALOG.get(label,["","aaa49c","746c66"])
	var colour := Color(design[0] if label in Resident.Wardrobe.ANIMAL_SUITS else design[1])
	return absf(wrapf(colour.h-hue,-.5,.5))*(.7+colour.s*.3)

func preferred_outfit() -> bool:
	return last_outfit() or (not scenarios.is_empty() and scenarios[index] != scenarios[index+1])

func category_caption() -> String:
	return "" if scenarios.is_empty() else scenarios[index] + " · "

func last_outfit() -> bool:
	return index == outfits.size()-1

func route_to_stage(routine, next: Stage, target: Vector2i, caption: String, blocked: Array = []) -> void:
	stage = next
	elapsed = 0.0
	routine.waypoints = routine.home.town_route(routine.resident.position,Editor.center(target),routine.resident,"",blocked)
	routine.message = caption
	if routine.waypoints.is_empty():
		routine.finish(false)

func tick(routine, delta: float) -> void:
	var customer: Resident = routine.resident
	if not routine.waypoints.is_empty() and routine.walk_route(delta):
		return
	customer.walk(Vector3.ZERO,delta)
	customer.visual_base.position.y = routine.home.editor.walking_rise(customer.position)
	if stage >= Stage.TO_MIRROR:
		var reviewing := stage <= Stage.REVIEW
		var fixture: Dictionary = layout.mirror if reviewing else layout.register
		face(customer,Editor.center(fixture.face))
		var worker: Resident = routine.home.serving_worker(routine.visit_id)
		var assistant = routine.home.routines.get(worker)
		if assistant == null or assistant.being_carried or assistant.nearby_chat:
			routine.message = "Waiting for the shop assistant" if reviewing else "Waiting at the register"
			return
	match stage:
		Stage.TO_BOOTH:
			var booth: Node3D = routine.home.editor.nodes[layout.booth.key]
			door = booth.get_node("FittingDoor")
			var shed_outfit := outfits[maxi(0,index-1)]
			tossed = HomeArt.laundry_shirt(booth,Vector3.ZERO,Resident.Wardrobe.CATALOG.get(Resident.CLOTHES[shed_outfit],["","c086a6"])[1])
			for mesh: MeshInstance3D in tossed.get_children():
				mesh.layers = Editor.INDOOR_LIGHT_LAYER
			tossed.hide()
			stage = Stage.CHANGING
			routine.message = category_caption() + ("Changing outfit %d of %d" % [index+1,outfits.size()] if scenarios.is_empty() else "Trying outfit %d of 3" % (index%3+1))
		Stage.CHANGING:
			elapsed += delta
			var booth: Node3D = door.get_parent()
			var toward := booth.position-Editor.center(layout.booth.at)
			var entering := smoothstep(.15,.56,elapsed)
			var leaving := smoothstep(1.97,CHANGE_SECONDS,elapsed)
			var inside := entering*(1.0-leaving)
			door.rotation.y = -1.65*maxf(smoothstep(0,.18,elapsed)*(1-smoothstep(.51,.69,elapsed)),
				smoothstep(1.80,1.98,elapsed)*(1-smoothstep(2.31,CHANGE_SECONDS,elapsed)))
			var stepping := sin(elapsed*26.0)*float(inside > 0.0 and inside < 1.0)
			customer.visual.position = toward*inside + Vector3.UP*(.027*absf(stepping))
			for limb in customer.legs.size():
				var stride := stepping*(1.0 if limb == 0 else -1.0)
				customer.legs[limb].rotation.x = .43*stride
				customer.arms[limb].rotation.x = -.30*stride
			customer.visual.rotation.y = atan2(toward.x,toward.z) + PI*smoothstep(1.61,2.0,elapsed)
			customer.visual.visible = elapsed < .57 or elapsed > 1.97
			var rummage := smoothstep(.70,.86,elapsed)*(1.0-smoothstep(1.56,1.79,elapsed))
			door.rotation.y -= rummage*(.04+.04*sin(elapsed*27.0))
			var toss := clampf((elapsed-.91)/.64,0.0,1.0)
			tossed.visible = elapsed >= .91 and elapsed < 1.84
			tossed.position = Vector3(.15*sin(toss*PI),1.12+.48*sin(toss*PI),lerpf(.03,.405,toss))
			tossed.rotation = Vector3(.4 + toss*1.85,.20*sin(toss*PI),-.36*sin(toss*PI))
			if elapsed >= 1.8 and customer.fitting_outfit != outfits[index]:
				customer.preview_fitting_outfit(outfits[index])
			if elapsed >= CHANGE_SECONDS:
				close_booth()
				route_to_stage(routine,Stage.TO_MIRROR,layout.mirror.at,"Heading to the fitting mirror",[layout.assistant])
		Stage.TO_MIRROR, Stage.REVIEW:
			stage = Stage.REVIEW
			elapsed += delta
			routine.message = category_caption() + "Checking the mirror · " + Resident.CLOTHES[outfits[index]]
			customer.head_joint.rotation.y = .18*sin(elapsed*4.4)
			customer.head_joint.rotation.x = .10*sin(elapsed*3.7)
			if elapsed >= 1.10:
				if preferred_outfit():
					routine.message = category_caption() + "This is the one!"
					var beat := (elapsed-1.1)*TAU*3.0
					customer.visual.position.y = .23*absf(sin(beat*.5))
					for arm: Node3D in customer.arms:
						arm.rotation.x = -1.36
						arm.rotation.z = signf(arm.position.x)*lerpf(.40,-1.02,pow(maxf(0.0,-cos(beat)),2.0))
				else:
					routine.message = "Shaking their head"
					customer.head_joint.rotation.y = .47*sin((elapsed-1.10)*22.0)*smoothstep(1.10,1.23,elapsed)
			if elapsed >= (2.30 if preferred_outfit() else 1.86):
				reset_pose(customer)
				if last_outfit():
					route_to_stage(routine,Stage.TO_REGISTER,layout.register.at,"Taking the outfit to the register")
				else:
					index += 1
					route_to_stage(routine,Stage.TO_BOOTH,layout.booth.at,"Heading back to the fitting booth",[layout.assistant])
		Stage.TO_REGISTER, Stage.PACKING:
			if stage == Stage.TO_REGISTER:
				var register: Node3D = routine.home.editor.nodes[layout.register.key]
				packing_bag = shopping_bag(register,Vector3(-.20,.91,.10))
				var colors: Array = Resident.Wardrobe.CATALOG.get(Resident.CLOTHES[outfits[index]],["","c086a6","f3d5e1"])
				folded_outfit = HomeArt.folded_clothes(register,Vector3(-.20,.68,.13),[colors[2],colors[1],colors[1]])
				for prop: Node3D in [packing_bag,folded_outfit]:
					for mesh: MeshInstance3D in prop.get_children():
						mesh.layers = Editor.INDOOR_LIGHT_LAYER
				stage = Stage.PACKING
			elapsed += delta
			routine.message = "Waiting for the outfit to be packed"
			var lift := smoothstep(.16,.84,elapsed)
			var insert := smoothstep(.88,1.42,elapsed)
			folded_outfit.position = Vector3(-.20,.68+.40*lift-.20*insert,.13-.03*insert)
			folded_outfit.visible = elapsed < 1.42
			var handoff := smoothstep(1.55,2.13,elapsed)
			var counter: Node3D = packing_bag.get_parent_node_3d()
			var give := counter.to_global(Vector3(-.20,.91,.10))
			var take := customer.visual.to_global(Vector3(.24,.58,.46))
			packing_bag.global_position = give.lerp(take,handoff)+Vector3.UP*.09*sin(handoff*PI)
			customer.pose_reaching_paw(customer.arms[1],packing_bag.to_global(Vector3(0,.194,.05)),smoothstep(1.61,2.0,elapsed),2.75)
			if elapsed >= 2.13:
				if not selections.is_empty() and (not routine.home.save_shopped_outfits.is_valid()
						or not routine.home.save_shopped_outfits.call(customer,selections)):
					routine.finish(false)
					routine.activity_error = "Could not save the new outfits."
					return
				routine.receive_clothes_bag(packing_bag)
				packing_bag = null
				routine.finish(true)

func staff_pose(worker: Resident) -> String:
	if stage == Stage.REVIEW and elapsed >= .22 and elapsed < 1.10:
		face(worker,Editor.center(layout.mirror.at))
		worker.head_joint.rotation.x = .14*sin(elapsed*18.0)
		for arm: Node3D in worker.arms:
			arm.rotation.x = -1.05-.20*sin(elapsed*12.0)
			arm.rotation.z = signf(arm.position.x)*.51
		return COMPLIMENTS[index % COMPLIMENTS.size()]
	if stage == Stage.PACKING:
		if is_instance_valid(folded_outfit) and is_instance_valid(packing_bag):
			var reach := smoothstep(.02,.20,elapsed)*(1.0-smoothstep(1.93,2.13,elapsed))
			for arm: Node3D in worker.arms:
				var side := signf(arm.position.x)
				var garment := folded_outfit.to_global(Vector3(side*.10,.04,0))
				var handle := packing_bag.to_global(Vector3(side*.05,.194,-.05))
				worker.pose_reaching_paw(arm,garment.lerp(handle,smoothstep(1.16,1.49,elapsed)),reach,2.85)
	return ""

static func face(resident: Resident, at: Vector3) -> void:
	var toward := at-resident.position
	resident.visual.rotation.y = atan2(toward.x,toward.z)

static func pose_booth(resident: Resident, booth: Node3D, progress: float, delta: float) -> void:
	var door: Node3D = booth.get_node("FittingDoor")
	var toward := booth.global_position-resident.global_position
	var entering := smoothstep(.10,.34,progress)
	var leaving := smoothstep(.69,.96,progress)
	door.rotation.y = -1.65*maxf(smoothstep(0,.11,progress)*(1.0-smoothstep(.33,.43,progress)),
		smoothstep(.59,.71,progress)*(1.0-smoothstep(.93,1.0,progress)))
	resident.animate_walk((progress > .1 and progress < .34) or (progress > .69 and progress < .96),delta)
	resident.visual.position = toward*entering*(1.0-leaving) + Vector3.UP*resident.visual.position.y
	resident.visual.rotation.y = atan2(toward.x,toward.z)+PI*smoothstep(.53,.68,progress)
	resident.visual.visible = progress < .35 or progress >= .69

static func leave_booth(resident: Resident, booth: Node3D) -> void:
	if is_instance_valid(booth) and booth.has_node("FittingDoor"):
		booth.get_node("FittingDoor").rotation.y = 0.0
	resident.visual.position = Vector3.ZERO
	resident.visual.show()

static func reset_pose(resident: Resident) -> void:
	resident.visual.position = Vector3.ZERO
	resident.head_joint.rotation = Vector3.ZERO
	for arm: Node3D in resident.arms:
		arm.basis = Basis.IDENTITY

func close_booth() -> void:
	if is_instance_valid(door):
		door.rotation.y = 0.0
	if is_instance_valid(tossed):
		tossed.hide()
		tossed.queue_free()
	door = null
	tossed = null

func stop(customer: Resident) -> void:
	close_booth()
	for prop: Node3D in [packing_bag,folded_outfit]:
		if is_instance_valid(prop):
			prop.hide()
			prop.queue_free()
	reset_pose(customer)
	customer.visual.show()
	if customer.fitting_outfit >= 0:
		customer.preview_fitting_outfit(-1)

static func shopping_bag(parent: Node3D, at: Vector3) -> Node3D:
	var bag := Node3D.new()
	bag.name = "ClothesShoppingBag"
	parent.add_child(bag)
	bag.position = at
	Art.box(bag,Vector3(0,-.11,0),Vector3(.23,.025,.15),"9b5070")
	for side: float in [-1.0,1.0]:
		Art.box(bag,Vector3(0,0,side*.066),Vector3(.23,.23,.022),"d679a2")
		Art.box(bag,Vector3(side*.106,0,0),Vector3(.018,.23,.13),"b6628a")
		for x: float in [-.053,.053]:
			Art.box(bag,Vector3(x,.153,side*.05),Vector3(.015,.081,.015),"f6dba9")
		Art.box(bag,Vector3(0,.194,side*.05),Vector3(.12,.015,.015),"f6dba9")
	Art.disc(bag,Vector3(0,.018,.080),Vector3(.075,.008,.075),"f6dba9").rotation.x = PI/2
	return bag
