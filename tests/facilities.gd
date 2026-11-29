extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	var town := Town.new()
	var path := "user://test-facilities-%s" % OS.get_process_id()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	var editor := town.editor
	var home := town.home
	var worker := town.residents[0]
	var adult := town.residents[1]
	var child := town.residents[2]
	var parcel_owner_id := ""
	home.next_decision = 10000.0
	town._build_action("Build")
	check(town.hud.type_panel.visible,"Build opens the type picker")
	town._build_action("Type:Grocery store")
	check(town.category == "Floor" and town.hud.checklist_panel.visible and town.structure_id.is_empty(),
		"type opens flooring and the checklist before the first placement")
	var grocery_anchor := Vector2i(-12,1)
	var grocery_id := editor.designate(Facilities.GROCERY,grocery_anchor)
	town.use_structure(Facilities.GROCERY,grocery_id)
	town._build_action("Appliances")
	var grocery_tools: Array = town.hud.palette_options.duplicate()
	grocery_tools.sort()
	var grocery_fixtures: Array = Facilities.TYPES[Facilities.GROCERY].fixtures.duplicate()
	grocery_fixtures.append_array(Facilities.FRIDGES.slice(1))
	grocery_fixtures.sort()
	check(grocery_tools == grocery_fixtures,"grocery shows its own appliances")
	town._build_action("Bed")
	check(editor.tool != "Bed","a hidden item cannot be selected")
	check("○ Missing Grocery shelf" in home.building_checklist(grocery_id,Facilities.GROCERY),"draft reports missing fixtures")
	editor.undo()
	check(not editor.structures.has(grocery_id),"undo removes a site designation")
	town._build_action("Done")

	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-27,7)))
	editor.extend_road(editor.center(Vector2i(31,7)))
	editor.commit()
	var house := editor.structure_template(Vector2i(-19,1),Facilities.HOME)
	town.town_focus = editor.center(editor.structures[house].cell)
	await process_frame
	await process_frame
	check(not town.workplace_signs[house].sign.visible,"a ready home has no warning")
	var ids := {}
	# This fixture has room for the original staffing venues. Larger venues have their own layout tests.
	var staffed_types := [Facilities.GROCERY,"Clothes shop","Café",Facilities.RESTAURANT,
		Facilities.SCHOOL,Facilities.POLICE,"Gym","Doctor"]
	for index in staffed_types.size():
		var type: String = staffed_types[index]
		var anchor := Vector2i(-12+6*index,1)
		ids[type] = editor.structure_template(anchor,type)
		check(not ids[type].is_empty(),"place template · "+type)
		check(home.building_checklist(ids[type],type).filter(func(line): return String(line).begins_with("✓")).size() == 4+Facilities.TYPES[type].fixtures.size(),"template has a door, pathway and reachable fixtures · "+type)

	var bed: String = home.graph.structure_rooms[house].beds.keys()[0]
	check(not home.assign_facility(ids["Café"],worker,true),"a free but unassigned bed does not qualify a worker")
	check(not home.assign_facility(ids[Facilities.SCHOOL],child,true),"a pupil also needs an assigned bed")
	check(town._open_facility(house) and "No residents assigned" in town.hud.facility_residents.text,"empty home lists no residents")
	check(home.assign_bed(worker,bed),"doctor can be assigned a home")
	town._update_facility()
	var home_portraits := town.hud.facility_resident_portraits
	check(home_portraits.get_child_count() == 1 and home_portraits.get_child(0).text.begins_with(worker.resident_name) and not town.hud.facility_staff.visible,"home popup shows the portrait of the assigned resident")
	var routine = home.routines[worker]
	for action: String in routine.queue.duplicate():
		routine.cancel(action)

	town.select_index(0)
	check(town._open_facility(ids["Café"]),"open café staffing before testing home access")
	town.hud.facility_staff.toggle.pressed.emit()
	editor.demolish(Vector4i(0,-17,4,0))
	town._update_facility()
	var home_warning: Dictionary = town.workplace_signs[house]
	var home_sign: Button = home_warning.sign
	check(home_sign.visible and home_sign.text == "!"
		and home_sign.get_global_rect().get_center().is_equal_approx(town.camera.unproject_position(home_warning.center)),
		"breaking the home path puts an exclamation mark over the home")
	check(home.bed_owner(bed) == worker and not home.assign_facility(ids["Café"],worker,true)
		and town.hud.facility_assign.disabled and town.hud.facility_assign.text.contains("reachable bed"),
		"an assigned but unreachable bed blocks staffing and explains why")
	editor.undo()
	town._update_facility()
	check(not town.workplace_signs[house].sign.visible,"repairing the home path clears the warning")
	check(not town.hud.facility_assign.disabled,"repairing the path restores eligibility")
	town._close_furniture()
	var pupil_home := editor.structure_template(Vector2i(-25,1),Facilities.HOME)
	home.move_in(child)
	for action: String in home.routines[child].queue.duplicate():
		home.routines[child].cancel(action)
	check(home.assign_facility(ids["Café"],worker,true) and home.assign_facility(ids[Facilities.SCHOOL],child,true),"seed a job and a school enrollment")
	editor.demolish(Vector4i(0,-17,4,0))
	check(not home.assign_facility(ids[Facilities.GROCERY],worker,true) and home.facility_worker(ids["Café"]) == worker,
		"a blocked bed prevents reassignment and preserves the existing job")
	check(home.assign_facility(ids["Café"],worker,false),"an existing job can still be removed with an unreachable bed")
	editor.undo()
	check(home.assign_facility(ids["Café"],worker,true),"the worker can take the job again after repairs")
	town.select_index(0)
	var bed_key: Vector4i = home.bed_plot(bed).bed_locations[bed]
	town.hud.location_buttons["Find home"].pressed.emit()
	check(town.view == Town.View.TOWN and town.town_focus == editor.center(Vector2i(bed_key.y,bed_key.z)),
		"Find home centers Town view on the assigned bed")
	town.hud.location_buttons["Find business"].pressed.emit()
	check(town.town_focus == editor.center(editor.structures[ids["Café"]].cell),"Find business centers the assigned facility")
	town.select_index(1)
	check(town.hud.location_buttons["Find home"].disabled and town.hud.location_buttons["Find business"].disabled,
		"an unassigned resident has no location jumps")
	town.select_index(2)
	check(town._open_facility(ids[Facilities.GROCERY]),"open grocery assignment panel")
	check(not town.hud.facility_staff.menu.visible,"staff editor starts collapsed")
	check(town.hud.facility_visit.text == "Shop as " + child.resident_name,"children can still visit workplaces")
	town.hud.facility_staff.toggle.pressed.emit()
	check("Café" in town.hud.facility_picker.rows[0].text and "Barista" in town.hud.facility_picker.rows[0].text
		and town.hud.facility_picker.rows[0].button_pressed and not town.hud.facility_picker.rows[2].visible,
		"the job picker defaults to an adult and excludes the child")
	check(town.hud.facility_assign.text == "Reassign as grocer","call out an existing job change")
	town.hud.facility_assign.pressed.emit()
	check(home.facility_worker(ids[Facilities.GROCERY]) == worker and home.facility_worker(ids["Café"]) == null,"selecting and reassigning moves the worker")
	check(town._open_facility(ids[Facilities.SCHOOL]),"open school enrollment")
	town.hud.facility_staff.toggle.pressed.emit()
	check(town.hud.facility_picker.rows[2].visible and town.hud.facility_picker.rows[2].button_pressed
		and town.hud.facility_assign.text == "Remove pupil","children still appear for school enrollment")
	town._close_furniture()

	for type: String in ids:
		var id: String = ids[type]
		var room = home.graph.structure_rooms[id]
		var anchor: Vector2i = editor.structures[id].cell
		var visitor := child if type == Facilities.SCHOOL else adult
		var guest = home.routines[visitor]
		check(home.assign_facility(id,worker,true),"assign trade · "+type)
		check(worker.uniform == Facilities.TYPES[type].uniform,"wear trade uniform · "+type)
		if type == Facilities.SCHOOL:
			check(not home.assign_facility("missing",child,true),"invalid assignments rejected")
			check(home.assign_facility(id,child,true) and child.uniform == Facilities.PUPIL_UNIFORM,"enroll child and wear school uniform")
		worker.position = editor.center(anchor+Vector2i(2,5))
		visitor.position = editor.center(anchor+Vector2i(1,5))
		home.game_time = 23.0*home.HOUR
		check(home.facility_ready(id) and home.called_worker(id) == null,"staff wait for a service call · "+type)
		if type == Facilities.GROCERY:
			guest.buy(room.register_id,"Milk")
			check(home.called_worker(id) == null,"the cashier stays free while the shopper picks up a trolley")
			var waited_at_register := false
			for frame in 900:
				await physics_frame
				waited_at_register = waited_at_register or (guest.shopping_step == 2 and guest.service_call == id and home.serving_worker(id) == null)
				if guest.checkout_plot < 0:
					break
			check(waited_at_register and home.product_stock(room.register_id,"Milk") == 5,"the shopper calls the cashier from the register and checks out after they arrive")
		elif type == Facilities.POLICE:
			routine.request("Sleep")
			child.position = editor.center(anchor+Vector2i(3,5))
			var solved := {}
			seed(20)
			check(town._open_facility(id) and town.hud.facility_report.text == "Report a case","police panel reports a random case")
			for attempt in 32:
				town.hud.facility_report.pressed.emit()
				var kind: String = home.crime.get("kind","")
				check(home.CASE_RESULTS.has(kind),"the station reports a known case")
				if not home.CASE_RESULTS.has(kind):
					break
				if solved.has(kind):
					home.crime.clear()
					continue
				var owner: CharacterBody3D
				for frame in 900:
					await physics_frame
					if kind == home.PARCEL_CASE and owner == null and home.parcel_owner() != null:
						owner = home.parcel_owner()
						check(town.case_marker.text == "Parcel for " + owner.resident_name,"the recovered parcel appears with the officer")
						check(home.friendship_hearts(worker,owner) == 0,"finding the parcel alone awards no heart")
						var case_save := ConfigFile.new()
						check(case_save.load(home.path) == OK and case_save.get_value("facilities","crime").owner == owner.resident_id,
							"the owner is saved while the parcel is in transit")
						for step in 12:
							await physics_frame
						var moved_owner := false
						for tile: Vector2i in home.graph.paving:
							var at := editor.center(tile)
							var distance := at.distance_to(worker.position)
							if distance > 2.0 and distance < 5.0 and at.distance_to(owner.position) > 1.5 and not home.town_route(worker.position,at).is_empty():
								home.routines[owner].relocate(at)
								moved_owner = true
								break
						check(moved_owner and not home.crime.is_empty(),"the owner moves while the officer is returning the parcel")
					if home.crime.is_empty():
						break
				check(home.crime.is_empty() and home.crime_status.begins_with("Case closed"),"officer resolves " + kind + " · " + routine.message)
				if kind == home.PARCEL_CASE:
					check(owner != null and home.crime_status.contains("Parcel returned to " + owner.resident_name)
						and home.friendship_hearts(worker,owner) == 1,"officer reaches the relocated owner and gains one shared heart")
					if owner != null:
						parcel_owner_id = owner.resident_id
				else:
					check(home.crime_status.ends_with(home.CASE_RESULTS[kind]),"case closes with the matching result")
				solved[kind] = true
				if solved.size() == home.CASE_RESULTS.size():
					break
			check(solved.size() == home.CASE_RESULTS.size(),"random reports cover all four cases")
			check("Sleep" in routine.queue,"investigation interrupts and preserves the previous task")
			routine.cancel("Sleep")
			town._close_furniture()
		else:
			var effects: Array = Facilities.TYPES[type].needs
			if type == "Gym":
				routine.needs.Fitness = 10.0
			for need: String in effects:
				guest.needs[need] = 10.0
			guest.choose_activity()
			check(not guest.visit_id.is_empty(),"autonomous visit starts · "+type)
			if type == "Clothes shop":
				guest.needs.Hygiene = 20.0
				var path_tile := Vector4i(0,anchor.x+2,anchor.y+3,0)
				editor.demolish(path_tile)
				check(not home.facility_ready(id) and guest.visit_id.is_empty(),"disconnecting a path cancels the visit")
				check("! Unreachable Fitting mirror" in home.building_checklist(id,type),"fixture is marked unreachable")
				editor.undo()
				check(guest.visit_facility(id),"restoring the path allows a new visit")
			var saw_waiting := false
			var exam_beats := {}
			for frame in 900:
				await physics_frame
				saw_waiting = saw_waiting or guest.message == "Waiting for the doctor"
				if guest.exam != null:
					var exam = guest.exam
					if visitor.sitting and is_equal_approx(visitor.visual.rotation.x,-PI/2):
						if exam.syringe.visible:
							exam_beats["poke"] = true
						if exam.tongue.visible:
							exam_beats["tongue"] = true
						if exam.hammer.visible and visitor.legs.any(func(leg): return leg.rotation.x < -.4):
							exam_beats["reflex"] = true
				if guest.queue.is_empty():
					break
			for need: String in effects:
				check(guest.needs[need] > 95.0,"completed visit restores "+need+" · "+type+" · "+guest.message)
			if type == "Clothes shop":
				check(guest.needs.Hygiene <= 20.0,"trying on clothes grants no hygiene")
			if type == "Gym":
				check(routine.needs.Fitness > 95.0,"hosting a completed gym workout restores the trainer's fitness")
			if type == "Doctor":
				check(saw_waiting,"doctor visit uses the waiting chair before the exam")
				var table: Array = editor.pieces[room.work_slot.key]
				check(editor.cells(room.work_slot.key,table).size() == 2,"the exam table takes up two tiles")
				check(exam_beats.size() == 3,"the patient lies on the table through the poke, tongue and reflex kick")
				check(guest.exam == null and not visitor.sitting and is_zero_approx(visitor.visual.rotation.x),
					"the patient gets up after the exam")
				check(visitor.clinic_sticker == 1,"the completed check-up awards a wearable sticker")
				check(guest.visit_facility(id),"start another check-up to test cancellation")
				for frame in 900:
					await physics_frame
					if guest.exam != null and guest.exam.tongue.visible:
						break
				check(guest.exam != null and guest.exam.tongue.visible,"reach the tongue check before canceling")
				guest.cancel(guest.FACILITY+id)
				await physics_frame
				check(guest.exam == null and not visitor.sitting and not visitor.head_space.has_node("ExamTongue")
					and worker.arms.all(func(arm): return arm.scale.is_equal_approx(Vector3.ONE)),
					"canceling clears the tongue and restores both characters' poses")
				check(visitor.clinic_sticker == 1,"canceling a check-up leaves the sticker unchanged")
		check(home.visitors_today(id) == (0 if type == Facilities.POLICE else 1),"count only customer arrivals at this venue · "+type)
		if type == "Café":
			check(town._open_facility(id) and "Visitors today · 1" in town.hud.facility_status.text,"the facility panel shows this venue's count")
			town._close_furniture()
		for action: String in guest.queue.duplicate():
			guest.cancel(action)
		for need: String in guest.needs:
			guest.needs[need] = 95.0

	var gym: String = ids["Gym"]
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-20,-6)))
	editor.extend_road(editor.center(Vector2i(6,-6)))
	editor.commit()
	var staff_homes: Array[String] = []
	for x in [-19,-13,-7,-1]:
		staff_homes.append(editor.structure_template(Vector2i(x,-12),Facilities.HOME))
	home.move_in(adult)
	town._create_resident("Sandy","ecc38e",0,0)
	town._create_resident("Mochi","f1d29e",0,0)
	town._create_resident("Wren","c49267",0,0)
	town.set_view(Town.View.TOWN)
	var later := town.residents[3]
	var evening := town.residents[4]
	var replacement := town.residents[5]
	check(home.assign_facility(gym,adult,true),"assign the first gym worker")
	check(home.assign_facility(gym,later,true),"assign the second gym worker")
	town.select_index(4)
	check(town._open_facility(gym),"open gym management")
	check(town.hud.facility_visit.is_visible_in_tree() and town.hud.facility_visit.text == "Work out as Mochi","gym visit button names the selected capybara")
	var gym_staff := town.hud.facility_staff
	check(gym_staff.portraits.get_child_count() == 2 and not gym_staff.menu.visible,"staff portraits appear outside the submenu")
	gym_staff.toggle.pressed.emit()
	var gym_picker := town.hud.facility_picker
	check(gym_picker.previous.visible and not gym_picker.previous.disabled and gym_picker.next.disabled
		and gym_picker.rows[0].button_pressed and not gym_picker.rows[2].visible,"the last page shows the remaining adults")
	await process_frame
	var tap := InputEventScreenTouch.new()
	tap.position = gym_staff.staff_add.get_global_rect().get_center()
	tap.pressed = true
	town._touch(tap)
	tap.pressed = false
	town._touch(tap)
	check(gym_staff.worker_index == -1,"touching Add worker selects an extra staff slot")
	town.hud.facility_assign.pressed.emit()
	check(home.workplace_staff(gym) == [adult,later,evening] and gym_staff.portraits.get_child_count() == 3,"adding a worker keeps the earlier workers and displays the new portrait")
	check(gym_staff.worker_choices[2].text == evening.resident_name,"manage staff shows each worker by name")
	gym_staff.worker_choices[2].pressed.emit()
	check(town.hud.facility_unassign.text == "Remove " + evening.resident_name,"staff actions name the selected worker")
	town.hud.facility_picker.rows[1].pressed.emit()
	check(town.hud.facility_visit.text == "Work out as Wren","gym visit label follows the capybara picker")
	town.hud.facility_assign.pressed.emit()
	check(home.workplace_staff(gym) == [adult,later,replacement],"reassigning replaces just the selected worker")
	town._close_furniture()

	home.game_time = 23.0*home.HOUR
	town._update_workplace_signs()
	var map_entry: Dictionary = town.workplace_signs[gym]
	var mesh: MeshInstance3D = map_entry.meshes.keys()[0]
	check(home.called_worker(gym) == null and not map_entry.sign.visible and mesh.material_override == map_entry.meshes[mesh],"the staffed gym is available at night without holding staff on site")

	town.select_index(0)
	town.set_view(Town.View.DRESS)
	town.hud.wardrobe_categories["Workwear"].pressed.emit()
	var uniforms: Array = town.hud.wardrobe_cards["Workwear"]
	check(uniforms.size() == 3 and uniforms[0].button_pressed,"the doctor has three workwear choices")
	var clinic_style: String = uniforms[1].text
	uniforms[1].pressed.emit()
	check(worker.uniform_style == clinic_style and uniforms[1].button_pressed,"selecting workwear equips the chosen clinic coat")
	check(home.save_state(),"save facilities")
	town.free()
	var restored := Town.new()
	restored.home.path = path+".home"
	restored.editor.path = path+".plots"
	restored.wardrobe_save_path = path+".wardrobe"
	root.add_child(restored)
	check(restored.editor.structures.size() == ids.size()+2+staff_homes.size() and restored.editor.structures.has(pupil_home),"all designations reload")
	var doctor: String = ids["Doctor"]
	var doctor_resident := restored.residents[0]
	var parcel_owner: CharacterBody3D = restored.home.residents_by_id.get(parcel_owner_id)
	check(parcel_owner != null and restored.home.friendship_hearts(doctor_resident,parcel_owner) == 1,"the parcel friendship survives reload")
	var restored_table: Vector4i = restored.home.duty_slot(doctor).key
	check(restored.editor.cells(restored_table,restored.editor.pieces[restored_table]).size() == 2,"the full-size exam table reloads")
	check(restored.home.facility_worker(doctor) == doctor_resident and doctor_resident.uniform == 3 and doctor_resident.uniform_style == clinic_style,"trade and selected workwear reload")
	check(restored.home.workplace_staff(gym).map(func(member): return member.resident_name) == ["Clover","Sandy","Wren"],"all gym workers reload in order")
	check(restored.residents[2].uniform == Facilities.PUPIL_UNIFORM,"enrollment and pupil uniform reload")
	check(restored.home.assign_facility(doctor,doctor_resident,false) and doctor_resident.uniform == -1,"unassign restores casual wardrobe")

	check(restored.residents[1].clinic_sticker == 1,"the clinic sticker survives reload")
	check(restored.home.assign_facility(doctor,doctor_resident,true) and doctor_resident.uniform_style == clinic_style,
		"reassigning the same job restores the chosen workwear")
	restored.home.assign_facility(doctor,doctor_resident,false)

	var grocery: String = ids[Facilities.GROCERY]
	restored.town_focus = restored.editor.center(grocery_anchor)
	var empty_id := restored.editor.designate(Facilities.MAKEUP,grocery_anchor+Vector2i.LEFT)
	await process_frame
	await process_frame
	var grocery_marker: Button = restored.workplace_signs[grocery].sign
	var empty_marker: Button = restored.workplace_signs[empty_id].sign
	check(grocery_marker.text == "!" and empty_marker.text == "!"
		and grocery_marker.tooltip_text.begins_with(Facilities.GROCERY) and empty_marker.tooltip_text.begins_with(Facilities.MAKEUP),
		"closed map buttons show an exclamation mark and identify their venue")
	check(grocery_marker.visible and empty_marker.visible and not grocery_marker.get_global_rect().intersects(empty_marker.get_global_rect()),
		"nearby venue buttons each have a clickable area")
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = grocery_marker.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)
	check(restored.hud.facility_panel.visible and restored.inspected_facility == grocery and restored.hud.facility_remove.visible,
		"clicking the closed grocery store opens its management popup in Town")
	check(restored.home.assign_facility(grocery,doctor_resident,true),"staff the venue before deleting")
	var wall := Vector4i(0,grocery_anchor.x,grocery_anchor.y,3)
	var floor_tile := Vector4i(0,grocery_anchor.x,grocery_anchor.y,0)
	var fixture := Vector4i(0,grocery_anchor.x,grocery_anchor.y,1)
	var trolley := Vector4i(0,grocery_anchor.x+3,grocery_anchor.y+4,1)
	var access_path := Vector4i(0,grocery_anchor.x+2,grocery_anchor.y+3,0)
	var before := restored.editor.pieces.duplicate()
	restored.hud.facility_remove.pressed.emit()
	check(not restored.editor.structures.has(grocery) and not restored.hud.facility_panel.visible
		and not restored.editor.pieces.has(wall) and not restored.editor.pieces.has(floor_tile)
		and not restored.editor.pieces.has(fixture) and not restored.editor.pieces.has(trolley)
		and restored.editor.pieces.has(access_path) and restored.editor.structures.has(empty_id),
		"delete removes the venue, walls, flooring and furnishings while preserving outside access and nearby designations")
	restored._build_action("Undo")
	check(restored.editor.structures.has(grocery) and restored.editor.pieces == before and restored.home.facility_worker(grocery) == doctor_resident,
		"a single undo restores the venue, its pieces and its staffing")
	await process_frame
	await process_frame
	empty_marker = restored.workplace_signs[empty_id].sign
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = empty_marker.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event,true)
	check(restored.inspected_facility == empty_id,"tapping a bare designation opens that venue's popup")
	restored.hud.facility_remove.pressed.emit()
	var saved := ConfigFile.new()
	check(restored.editor.pieces == before and not restored.editor.structures.has(empty_id)
		and saved.load(restored.editor.path) == OK and not saved.get_value("world","structures").has(empty_id),
		"deleting an empty venue persists the designation removal without changing any pieces")

	var duplicate_id := restored.editor.designate(Facilities.MAKEUP,grocery_anchor+Vector2i.RIGHT)
	restored.workplace_signs[duplicate_id].sign.pressed.emit()
	restored.hud.facility_remove.pressed.emit()
	check(not restored.editor.structures.has(duplicate_id) and restored.editor.structures.has(grocery)
		and restored.editor.pieces == before,"deleting a duplicate designation preserves the shared building")
	var station: String = ids[Facilities.POLICE]
	check(restored.home.assign_facility(station,doctor_resident,true) and restored.home.report_crime(station),
		"start a police case before deleting its station")
	restored._open_facility(station)
	restored.hud.facility_remove.pressed.emit()
	check(restored.home.crime.is_empty() and doctor_resident.uniform == -1,
		"deleting a staffed station clears the active case and uniform")

	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Facility failures: ",failures)
	quit(int(failures > 0))
