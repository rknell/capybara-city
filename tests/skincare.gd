extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
const Treatment = preload("res://scripts/skincare_visit.gd")

var failures := 0
var path := "user://skincare-test-%s" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> Town:
	var town: Town = load("res://scenes/town.tscn").instantiate()
	town.editor.path = path+".plots"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	town.set_view(Town.View.TOWN)
	town.home.next_decision = 10000.0
	return town

func wait_for(condition: Callable, frames := 3600) -> bool:
	for frame in frames:
		if condition.call():
			return true
		await physics_frame
	return false

func run() -> void:
	var town := open_town()
	var editor := town.editor
	var home := town.home
	town._build_action("Build")
	town._build_action("Type:"+Facilities.SKINCARE)
	check(town.structure_type == Facilities.SKINCARE and not town.hud.template_button.visible,"skincare is in the build picker")
	town._build_action("Done")
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-20,7)))
	editor.extend_road(editor.center(Vector2i(20,7)))
	editor.commit()
	var anchor := Vector2i(7,1)
	var shop := editor.structure_template(anchor,Facilities.SKINCARE)
	check(not shop.is_empty() and not home.facility_ready(shop),"the furnished shop needs an assigned attendant")
	if shop.is_empty():
		printerr(editor.status," ",home.building_checklist(shop,Facilities.SKINCARE))
		quit(1)
		return
	var guest := town.residents[0]
	var other := town.residents[1]
	var routine = home.routines[guest]
	var other_routine = home.routines[other]
	var house := editor.structure_template(Vector2i(-5,1),Facilities.HOME)
	check(home.facility_ready(house),"the vanity leaves the home’s required fixtures reachable")
	var vanity_key := Vector4i(0,-4,1,1)
	check(editor.pieces.get(vanity_key,[""])[0] in Facilities.VANITIES,"the home template includes a bathroom vanity")
	town.structure_type = Facilities.HOME
	check(Facilities.VANITIES.all(func(style): return style in town.build_options("Furniture")),
		"all three bathroom vanities appear in the Home furniture catalogue")
	for building_type in [Facilities.HOME,Facilities.SKINCARE,Facilities.OUTDOORS]:
		town.structure_type = building_type
		check(not editor.MAKEUP_POSTERS.any(func(poster): return poster in town.build_options("Walls")),
			"makeup posters are absent from the walls catalogue for " + building_type)
	check(not editor.pieces.values().any(func(piece): return piece[0] in editor.MAKEUP_POSTERS),
		"the skincare and home templates do not hang makeup posters")
	town.structure_type = Facilities.HOME
	var poster_key := Vector4i(0,-5,1,5)
	editor.tool = "Blush poster"
	editor.aim(editor.center(Vector2i(-5,1))+Vector3(0,0,-.37))
	editor.commit()
	check(not editor.pieces.has(poster_key) and editor.status == "Place this poster at the makeup shop",
		"a makeup poster cannot be placed on a home wall")
	check(editor.pieces.values().filter(func(piece): return piece[0] == Facilities.SKINCARE_SHELF).size() == 2
		and editor.pieces.values().filter(func(piece): return piece[0] == "Waiting chair").size() == 2,
		"the shop template includes two product shelves and two waiting chairs")
	home.move_in(guest)
	check(town._open_facility(shop) and town.hud.facility_staff.visible and town.hud.facility_visit.disabled,
		"Manage exposes the normal staffing controls and blocks visits without staff")
	var staff_home := editor.structure_template(Vector2i(-11,1),Facilities.HOME)
	var staff_bed: String = home.graph.structure_rooms[staff_home].beds.keys()[0]
	town._create_resident(staff_bed,"Willow","c49267",0,0)
	var assigned := town.residents.back() as Town.Resident
	town.select_index(0)
	town._open_facility(shop)
	town._pick_workplace_resident(assigned,false)
	check(home.workplace_staff(shop) == [assigned] and home.facility_ready(shop),"assigning Willow through Manage opens the shop")
	for pending: String in home.routines[assigned].queue.duplicate():
		home.routines[assigned].cancel(pending)
	home.routines[assigned].chooses_own_activities = false
	home.routines[assigned].relocate(editor.center(anchor+Vector2i(2,5)))
	for pending: String in routine.queue.duplicate():
		routine.cancel(pending)
	routine.relocate(editor.center(anchor+Vector2i(2,4)))
	other_routine.relocate(editor.center(anchor+Vector2i(3,5)))
	routine.needs["Skin care"] = 36.0
	check(routine.best_facility("Skin care") == shop,"residents can choose the skincare shop for the Skin care need")
	check(town._open_facility(shop) and not town.hud.facility_visit.disabled,"management offers a skincare visit")
	var visitor := town.hud.facility_change_visitor
	var treatment_button := town.hud.facility_visit
	await process_frame
	check(visitor.get_global_rect().end.y <= treatment_button.get_global_rect().position.y
		and guest.resident_name in visitor.text and visitor.icon == town.hud.resident_portrait(guest)
		and treatment_button.text == "Get a skincare treatment","the visitor portrait and name appear above the full treatment label")
	visitor.pressed.emit()
	town.hud.resident_dialog_picker.buttons_by_target[other].pressed.emit()
	check(town.facility_guest == other and other.resident_name in visitor.text and other_routine.visit_id.is_empty(),
		"choosing a visitor updates the display and waits for the treatment button")
	visitor.pressed.emit()
	town.hud.resident_dialog_picker.buttons_by_target[guest].pressed.emit()
	town.hud.facility_visit.pressed.emit()
	var stages: Array[String] = []
	var effects := {}
	var action: String = home.Routine.FACILITY+shop
	check(action in routine.queue,"the facility visit button queues the selected resident")
	check(await wait_for(func(): return routine.skincare_visit != null,600),"the visitor arrives at the facial station")
	check(other_routine.visit_facility(shop) and other_routine.slot.get("waiting",false),"a second visitor heads to a waiting chair")
	check(await wait_for(func(): return other.sitting,300) and other_routine.skincare_visit == null,
		"the second visitor sits while the first is being treated")
	var attended := {}
	var closest_heads := INF
	var tool_contacts := {}
	for frame in 2100:
		var treatment: Treatment = routine.skincare_visit
		if treatment != null:
			var station: String = editor.pieces[routine.slot.key][0]
			if station not in stages:
				stages.append(station)
			var animated := false
			match treatment.step:
				Treatment.FACIAL, Treatment.PATCHES:
					animated = treatment.pieces.any(func(piece): return piece.visible)
				Treatment.POP:
					animated = treatment.bursts.any(func(star): return star.visible) and not treatment.pieces[0].visible
				Treatment.MASK:
					animated = guest.face_material != null and guest.face_material.get_shader_parameter("face_mask") > .85
				Treatment.SERUM:
					animated = treatment.tool.visible and treatment.pieces.any(func(drop): return drop.visible)
			if treatment.step in [Treatment.MASK,Treatment.SERUM] and treatment.tool.visible:
				var grip := treatment.tool.to_global(Vector3.UP*(.065 if treatment.step == Treatment.MASK else .061))
				for arm: Node3D in assigned.arms:
					var palm := arm.to_global(Vector3(signf(arm.position.x)*.105,-.39,.065))
					if palm.distance_to(grip) < .055: tool_contacts[treatment.step] = true
				if treatment.step == Treatment.MASK:
					var tip := treatment.to_local(treatment.tool.to_global(Vector3.DOWN*.075))
					if tip.distance_to(guest.head_point(tip.x,tip.y)) < .04: tool_contacts["face"] = true
			if animated and guest.sitting:
				effects[station] = true
			if treatment.attendant == assigned and assigned.arms.any(func(arm): return absf(arm.rotation.z) > .25):
				attended[station] = true
			if guest.sit_elapsed >= guest.sit_duration:
				var guest_head: MeshInstance3D = guest.head_space.get_node("Head")
				var worker_head: MeshInstance3D = assigned.head_space.get_node("Head")
				var gap := worker_head.to_global(worker_head.get_aabb().get_center())-guest_head.to_global(guest_head.get_aabb().get_center())
				closest_heads = minf(closest_heads,Vector2(gap.x,gap.z).length())
		if action not in routine.queue:
			break
		await physics_frame
	check(stages == Facilities.SKINCARE_STATIONS and effects.size() == stages.size(),"all five stations animate in order: %s" % [stages])
	check(tool_contacts.size() == 3,"the brush meets the face and the attendant holds the brush and dropper")
	check(attended.size() == stages.size(),"the attendant moves their paws to apply all five treatments")
	check(closest_heads >= 1.0,"the attendant keeps their head clear throughout treatment (closest: %.2f)" % closest_heads)
	check(routine.needs["Skin care"] > 99.0,"completing the circuit fills the Skin care need")
	check(guest.face_material != null and guest.face_material.get_shader_parameter("skin_glow") == 1.0
		and guest.face_material.get_shader_parameter("face_mask") == 0.0 and not guest.head_space.has_node("SkincareTreatment"),
		"the visitor carries only the glow after leaving the stations")
	check(other_routine.skincare_glow_day == -1,"the glow applies only to the resident who finished")
	check(await wait_for(func(): return other_routine.skincare_visit != null,600),"a waiting visitor gets a turn")
	check(routine.skincare_in_hand >= 0 and is_instance_valid(routine.skincare_carry),
		"the first visitor takes a product from the shop shelf and carries it home")
	var attendant: Node3D = other_routine.skincare_visit.attendant if other_routine.skincare_visit != null else null
	var layout := editor.pieces.duplicate()
	var removed := Vector4i(0,anchor.x+3,anchor.y,1)
	var serum: Array = layout[removed]
	layout.erase(removed)
	editor.apply(layout)
	check(other_routine.queue.is_empty() and not other.head_space.has_node("SkincareTreatment")
		and other_routine.skincare_glow_day == -1 and not home.facility_configured(shop),
		"removing a required station cancels the partial visit and clears its effects")
	check(attendant == assigned and assigned.is_visible_in_tree() and assigned.visual.position.is_zero_approx(),
		"cancelling the treatment resets the assigned resident’s pose")
	layout[removed] = serum
	editor.apply(layout)
	check(routine.skincare_in_hand == 0 and home.save_state(),"save the cleanser while the visitor is carrying it home")
	town.free()
	await process_frame
	town = open_town()
	editor = town.editor
	home = town.home
	guest = town.residents[0]
	routine = home.routines[guest]
	check(routine.skincare_in_hand == 0 and is_instance_valid(routine.skincare_carry),
		"the skincare delivery resumes after reloading")
	check(await wait_for(func(): return routine.skincare_in_hand == -1,900)
		and routine.skincare_stored == 1 and editor.nodes[vanity_key].get_node("StoredProducts").get_child_count() == 1,
		"the visitor puts their cleanser on the home vanity")
	check(home.save_state(),"save the completed glow and the furnished shop")
	town.free()
	await process_frame
	town = open_town()
	home = town.home
	guest = town.residents[0]
	routine = home.routines[guest]
	assigned = home.workplace_staff(shop)[0]
	var worker_routine = home.routines[assigned]
	worker_routine.chooses_own_activities = false
	check(home.facility_configured(shop) and guest.face_material != null
		and guest.face_material.get_shader_parameter("skin_glow") == 1.0,"the shop and glow survive same-day reload")
	check(home.workplace_staff(shop).size() == 1 and home.workplace_staff(shop)[0].resident_name == "Willow"
		and not town.editor.pieces.has(poster_key),"staff assignment survives reload and the home wall stays clear")
	check(routine.skincare_stored == 1 and town.editor.nodes[vanity_key].get_node("StoredProducts").get_child_count() == 1,
		"the product stays on the vanity after reloading")
	home.game_time = (floori(home.game_time/home.DAY)+1)*home.DAY
	await physics_frame
	await physics_frame
	check(routine.skincare_glow_day == -1 and guest.face_material != null
		and guest.face_material.get_shader_parameter("skin_glow") == 0.0,"the glow expires at the next day boundary")
	home.game_time += 10.0*home.HOUR
	town.editor.demolish(vanity_key)
	check(home.facility_ready(house),"a home can still function without a vanity")
	for pending: String in worker_routine.queue.duplicate():
		worker_routine.cancel(pending)
	worker_routine.relocate(town.editor.center(home.shop_approaches[shop][0]))
	check(await wait_for(func(): return home.facility_ready(shop),900),"the assigned attendant opens the shop the next day")
	routine.relocate(town.editor.center(anchor+Vector2i(2,4)))
	for pending: String in routine.queue.duplicate():
		routine.cancel(pending)
	check(routine.visit_facility(shop),"a visitor without a vanity can still return skincare home")
	check(await wait_for(func(): return routine.skincare_stored == 3,3600)
		and home.location_at(guest.position) == routine.residence_room(),
		"the next product goes home even without a vanity")
	routine.relocate(town.editor.center(anchor+Vector2i(2,4)))
	check(routine.visit_facility(shop) and await wait_for(func(): return routine.skincare_visit != null,900),
		"the assigned attendant returns for another treatment")
	assigned = home.workplace_staff(shop)[0]
	check(home.assign_facility(shop,assigned,false) and not home.facility_ready(shop)
		and routine.skincare_visit == null and assigned.visual.position.is_zero_approx(),
		"unassigning the attendant closes the shop and clears the active treatment")
	town.free()
	for extension: String in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Skincare shop failures: ",failures)
	quit(1 if failures else 0)
