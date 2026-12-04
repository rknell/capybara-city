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

func check_workout(guest, activity: String) -> void:
	var capy: CharacterBody3D = guest.resident
	var animated := false
	var stayed_on_mat := true
	var matched_trainer := true
	var gripped_weights := false
	var lowered_weights := false
	var poses := []
	for frame in 900:
		await physics_frame
		if guest.gym_activity == activity:
			var editor = guest.home.editor
			var worker = guest.home.serving_worker(guest.visit_id)
			var trainer = guest.home.routines.get(worker)
			var station: Dictionary = guest.home.duty_slot(guest.visit_id)
			matched_trainer = matched_trainer and trainer != null and trainer.gym_activity == activity \
				and editor.pieces[station.key][0] == Facilities.INSTRUCTOR_MAT \
				and worker.position.is_equal_approx(editor.center(station.at)) \
				and worker.visual.global_position.y >= editor.nodes[station.key].global_position.y+editor.FacilityArt.EXERCISE_MAT_HEIGHT-.001 \
				and capy.arms[0].rotation.is_equal_approx(worker.arms[0].rotation) \
				and (activity != "Weights" or is_instance_valid(trainer.food))
			stayed_on_mat = stayed_on_mat and editor.pieces[guest.slot.key][0] == Facilities.EXERCISE_MAT \
				and capy.position.is_equal_approx(editor.center(guest.slot.at)) \
				and capy.visual.global_position.y >= editor.nodes[guest.slot.key].global_position.y+editor.FacilityArt.EXERCISE_MAT_HEIGHT-.001
			var progress: float = (guest.GYM_SECONDS-guest.timer)*5.0/guest.GYM_SECONDS
			if poses.size() < 4 and progress >= poses.size()+.89:
				poses.append([capy.arms[0].rotation,capy.arms[1].rotation,capy.legs[0].rotation,capy.legs[1].rotation])
			match activity:
				"Yoga":
					animated = animated or absf(capy.body.rotation.z) > .20
				"Aerobics":
					animated = animated or (capy.visual.position.y > .25 and capy.legs[1].rotation.z > .10)
				"Weights":
					animated = animated or (is_instance_valid(guest.food) and guest.food.get_child_count() == 2 and capy.arms[0].rotation.x < -1.0)
					var contacts := 0
					for i in 2:
						var arm: Node3D = capy.arms[i]
						var palm := arm.to_global(Vector3(signf(arm.position.x)*.105,-.39,.065))
						if palm.distance_to(guest.food.get_child(i).global_position) < .035: contacts += 1
					if guest.timer > .8 and guest.timer < guest.GYM_SECONDS-.8: gripped_weights = gripped_weights or contacts == 2
					if guest.timer < .21: lowered_weights = lowered_weights or capy.visual.to_local(guest.food.get_child(0).global_position).y < .10
				"Dance":
					animated = animated or absf(angle_difference(guest.gym_facing,capy.visual.rotation.y)) > 2.0
		if guest.queue.is_empty():
			break
	if activity == "Weights": check(gripped_weights and lowered_weights,"both dumbbells stay in the palms and lower to the mat")
	check(animated,"gym plays the expected workout animation · "+activity)
	check(poses.size() == 4 and poses.all(func(pose): return poses.count(pose) == 1),
		"workout moves through four distinct poses · "+activity)
	check(stayed_on_mat,"workout stays centered on its mat · "+activity)
	check(matched_trainer,"the trainer demonstrates the same workout in sync · "+activity)
	check(guest.gym_activity.is_empty() and is_zero_approx(capy.arms[0].rotation.z)
		and is_zero_approx(capy.legs[1].rotation.z),"workout releases the pose · "+activity)
	check(not guest.waypoints.is_empty() and not guest.waypoints.back().is_equal_approx(capy.position),
		"the capybara steps off the workout mat when finished · "+activity)

func run() -> void:
	var town := Town.new()
	var path := "user://test-facilities-%s" % OS.get_process_id()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	var editor := town.editor
	var home := town.home
	var requirement_prefix := Town.HUD.REQUIREMENT_PREFIX
	var worker := town.residents[0]
	var adult := town.residents[1]
	var child := town.residents[2]
	var awarded_sticker := 0
	var parcel_owner_id := ""
	var parcel_owner_hearts := 0
	var workwear_roles: Array = Facilities.TYPES.keys().filter(func(type): return Facilities.TYPES[type].has("role"))
	workwear_roles.append_array(editor.STANDS + ["Waiter","Pupil","Shop duty"])
	for role: String in workwear_roles:
		check(Town.Resident.Wardrobe.WORKWEAR.get(role,{}).size() == 2,"two new workwear options · "+role)
	home.next_decision = 10000.0
	town._build_action("Build")
	check(town.hud.type_panel.visible,"Build opens the structure picker")
	town._build_action("Type:Grocery store")
	var grocery_requirements: Array[String] = [
		"○ Enclose the walls","○ Cover the enclosed floor","○ Add an exterior door",
		"○ Connect the door to a road or sidewalk","○ Missing Grocery shelf","○ Missing Fridge",
		"○ Missing Register","○ Missing Trolley return","○ Assign a grocer"
	]
	check(town.category == "Shape" and town.structure_id.is_empty()
		and not town.hud.category_buttons["Required"].is_visible_in_tree(),
		"new stores begin with their outline")
	town._build_action("Required")
	town._build_action("Register")
	check(town.category == "Shape" and editor.tool != "Register",
		"a grocery fixture cannot become the first building piece")
	var store_pointer := town.camera.unproject_position(editor.center(Vector2i(2,2)))
	town._begin_build(store_pointer)
	town._finish_placement(store_pointer,false)
	town._build_action("Use shape")
	var door: Vector4i = town.entrance_doorways.keys().back()
	var door_at := town.camera.unproject_position(editor.venue_edge_point(door))
	town._finish_placement(door_at,false)
	town._build_action("Finish entrance")
	var grocery_palette := ["Grocery shelf",requirement_prefix+"Fridge","Register","Trolley return"]
	check(town.hud.palette_options == grocery_palette,"only the grocery fridge opens a style picker")
	town.hud.choices[requirement_prefix+"Fridge"].pressed.emit()
	check(town.hud.palette_options == [Facilities.GLASS_FRIDGE] + Facilities.FRIDGES and editor.tool.is_empty(),
		"the fridge requirement offers both display and standard fridge styles")
	town.hud.requirements_back.pressed.emit()
	check(town.hud.choices["Register"].is_visible_in_tree() and editor.tool.is_empty(),
		"back returns to the requirement buttons")
	town.hud.choices["Register"].pressed.emit()
	check(town.hud.palette_options == grocery_palette and editor.tool == "Register"
		and not town.hud.requirements_back.is_visible_in_tree(),"the register is selected directly without opening a picker")
	town._begin_build(store_pointer)
	town._finish_placement(store_pointer,false)
	check(editor.pieces.get(Vector4i(0,2,2,1),[""])[0] == "Register" and not town.structure_id.is_empty(),
		"the Required tab places a register in the grocery store")
	town._build_action("Undo")
	town._build_action("Undo")
	town._build_action("Undo")
	for type: String in Facilities.TYPES:
		town.use_structure(type)
		var required: Array = town.build_options("Required")
		var expected: Array = [Facilities.PLAY_EQUIPMENT_REQUIREMENT] if type == Facilities.PLAYGROUND else Facilities.TYPES[type].fixtures
		check(required == expected,
			"Required shows mandatory fixtures only · " + type)
		var bin_category := "Facilities" if type in Facilities.OUTDOOR_VENUES else "Appliances"
		var bin_options := town.build_options(bin_category)
		var venue_items: Array = town.hud.catalog_areas.get("Venue items",[])
		check(Facilities.BINS.all(func(item): return item in bin_options and item not in venue_items),
			"every bin style is available as a shared item · " + type)
		for fixture: String in required:
			town.required_fixture = fixture
			var options := town._build_palette_options("Required")
			check(not options.is_empty(),"required fixture has a placeable option · " + type + " · " + fixture)
			if fixture == "Sushi belt":
				check(options == Facilities.TRACK,"the sushi belt requirement offers both track pieces")
			elif fixture == Facilities.PLAY_EQUIPMENT_REQUIREMENT:
				check(options == Facilities.PLAY_EQUIPMENT,"the playground requirement offers all play equipment")
			elif fixture == Facilities.BATHTUB:
				check(options == Facilities.BATHTUBS,"the bathtub requirement offers every tub style")
	town.use_structure(Facilities.OUTDOORS)
	check(not town.hud.category_buttons["Required"].visible and not town.hud.checklist_panel.visible,
		"unrestricted outdoor tools hide Required")
	var grocery_anchor := Vector2i(-12,1)
	var grocery_tiles := {}
	for x in 5:
		for z in 3:
			grocery_tiles[grocery_anchor+Vector2i(x,z)] = true
	var grocery_id := editor.commit_building_shape(Facilities.GROCERY,"",grocery_tiles,0)
	town.use_structure(Facilities.GROCERY,grocery_id)
	town._build_action("Appliances")
	var grocery_fixtures := ["Grocery shelf","Register","Trolley return"] + Facilities.GROCERY_DISPLAYS
	var lifts: Array = editor.LIFTS if editor.multi_story_building_enabled else []
	check(town.hud.palette_options == grocery_fixtures + Facilities.BINS + Facilities.FRIDGES + editor.LIGHTING + lifts
		and editor.tool.is_empty(),"grocery appliances show store equipment for selection")
	town._build_action("Bed")
	check(editor.tool != "Bed","a hidden item cannot be selected")
	check(home.building_checklist("",Facilities.GROCERY) == grocery_requirements,
		"an empty site still shows all requirements")
	town._build_action("Done")
	editor.undo()
	check(not editor.structures.has(grocery_id),"undo removes the store outline and designation")

	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-27,7)))
	editor.extend_road(editor.center(Vector2i(31,7)))
	editor.commit()
	var house_anchor := Vector2i(-19,1)
	town.town_focus = editor.center(house_anchor)
	town._build_action("Build")
	town._build_action("Type:" + Facilities.HOME)
	editor.furnished_templates_enabled = true
	town._build_action("Template")
	town._finish_placement(town.camera.unproject_position(editor.center(house_anchor)),false)
	var house := town.structure_id
	check(town.hud.checklist_panel.visible and "✓ All requirements met" in town.hud.checklist_text.get_parsed_text(),
		"placing a complete home template shows its completed checklist")
	town._build_action("Done")
	town.town_focus = editor.center(editor.structures[house].cell)
	await process_frame
	await process_frame
	check(not town.workplace_signs[house].sign.visible,"a ready home has no warning")
	var house_floor: Vector3 = editor.center(editor.structures[house].cell+Vector2i(2,2))+Vector3.UP*.06
	var house_at := town.camera.unproject_position(house_floor)
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = house_at
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		root.push_input(click,true)
	check(town.building and town.structure_id == house and town.hud.facility_panel.visible
		and town.hud.facility_title.text == Facilities.HOME,"clicking a home opens editing and its stats")
	check(not town.hud.checklist_panel.visible,"focusing an already complete home hides its checklist")
	town._build_action("Walls")
	town._begin_build(town.camera.unproject_position(house_floor))
	check(town.hud.facility_panel.visible,"choosing and using editing tools keeps the stats open")
	await process_frame
	await process_frame
	var close: Button = town.hud.buttons.filter(func(button):
		return button.text == "Close" and town.hud.facility_panel.is_ancestor_of(button))[0]
	for pressed in [true,false]:
		var tap := InputEventScreenTouch.new()
		tap.position = close.get_global_rect().get_center()
		tap.pressed = pressed
		root.push_input(tap,true)
	check(town.building and town.structure_id == house and not town.hud.facility_panel.visible,
		"closing the stats keeps the house open for editing")
	town.hud.manage_button.pressed.emit()
	check(town.hud.facility_panel.visible,"Manage reopens the edited building's stats")
	town._build_action("Done")
	check(not town.hud.facility_panel.visible,"leaving the editor dismisses the stats")
	var ids := {}
	# This fixture has room for the original staffing venues. Larger venues have their own layout tests.
	var staffed_types := [Facilities.GROCERY,"Clothes shop","Café",Facilities.RESTAURANT,
		Facilities.SCHOOL,Facilities.POLICE,"Gym","Doctor"]
	for index in staffed_types.size():
		var type: String = staffed_types[index]
		var anchor := Vector2i(-12+6*index+int(index > 0),1)
		ids[type] = editor.structure_template(anchor,type)
		check(not ids[type].is_empty(),"place template · "+type)
		var checklist := home.building_checklist(ids[type],type)
		check(checklist.slice(0,4) == ["✓ Enclosed walls","✓ Indoor flooring","✓ Exterior door","✓ Clear route to a road"],
			"template checks off the building and route requirements · "+type)
		for fixture: String in Facilities.TYPES[type].fixtures:
			check("✓ "+fixture in checklist,"template checks off the reachable fixture · "+fixture)

	var clinic_id: String = ids["Doctor"]
	var clinic_anchor: Vector2i = editor.structures[clinic_id].cell
	town.use_structure("Doctor",clinic_id)
	town._build_action("Furniture")
	var clinic_fixtures := Facilities.TYPES["Doctor"].fixtures + Facilities.CLINIC_FURNITURE
	check((clinic_fixtures + [Facilities.FERN]).all(func(item): return item in town.hud.palette_options)
		and editor.tool.is_empty(),"clinic furniture shows its fixtures and optional furnishings for selection")
	for item: String in Facilities.CLINIC_WALL_DECOR:
		check(item in town.build_options("Walls"),"clinic wall decor is placeable · "+item)
	var chart_wall := Vector4i(0,clinic_anchor.x,clinic_anchor.y+1,2)
	var chart_key := chart_wall+Vector4i(0,0,0,2)
	editor.tool = Facilities.EYE_CHART
	editor.aim_wall_decor(chart_wall)
	editor.rotate_piece()
	editor.commit()
	check(editor.pieces[chart_key] == [Facilities.EYE_CHART,1],"clinic wall decor can switch sides")
	editor.undo()
	check(editor.pieces[chart_key] == [Facilities.EYE_CHART,0],"undo restores the original chart side")
	check(Town.Resident.STETHOSCOPE in Town.Resident.extra_choices(),"duck stethoscope is available in Dress")
	editor.turns = 0
	var scale_cell := clinic_anchor+Vector2i(2,0)
	var scale_needle: Node3D = editor.nodes[Vector4i(0,scale_cell.x,scale_cell.y,1)].get_node("ScaleNeedle")
	check(not home.graph.blocked(scale_cell),"residents can step onto the paw-print scale")
	var original_position := adult.position
	adult.position = editor.center(scale_cell)
	for frame in 34:
		await physics_frame
	check(is_equal_approx(scale_needle.rotation.y,.23),"the scale needle settles when a resident steps on")
	adult.position = original_position
	for frame in 34:
		await physics_frame
	check(is_equal_approx(scale_needle.rotation.y,-.83),"the scale needle resets when a resident steps off")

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
	var barista_row := town.hud.facility_picker.rows[0]
	editor.demolish(Vector4i(0,-17,4,0))
	town._update_facility()
	var home_warning: Dictionary = town.workplace_signs[house]
	var home_sign: Button = home_warning.sign
	check(home_sign.visible and home_sign.text == "!"
		and home_sign.get_global_rect().get_center().is_equal_approx(town.camera.unproject_position(home_warning.center)),
		"breaking the home path puts an exclamation mark over the home")
	check(home.bed_owner(bed) == worker and not home.assign_facility(ids["Café"],worker,true)
		and barista_row.disabled and "Connect the door to a road or sidewalk" in barista_row.text
		and "Can’t reach their bed" not in barista_row.text,
		"a disconnected home blocks staffing and shows the path fix")
	editor.undo()
	town._update_facility()
	check(not town.workplace_signs[house].sign.visible,"repairing the home path clears the warning")
	check(not barista_row.disabled,"repairing the path restores eligibility")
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
	town.set_view(Town.View.DRESS)
	check(not town.hud.creator_categories["Workwear"].visible,"unassigned residents have no workwear tab")
	town.set_view(Town.View.TOWN)
	town.select_index(2)
	check(town._edit_structure(ids[Facilities.GROCERY]),"focus the grocery store and open its assignment panel")
	check(town.hud.checklist_panel.visible and "○ Assign a grocer" in town.hud.checklist_text.get_parsed_text(),
		"an unfinished grocery store shows its staffing requirement")
	check(town.hud.facility_staff.menu.visible and not town.hud.facility_visit.visible
		and not town.hud.facility_change_visitor.visible,"the unstaffed grocery opens to the staff picker")
	var grocery_picker := town.hud.facility_picker
	var reassignment: Button = grocery_picker.buttons_by_target[worker]
	check(grocery_picker.rows.size() == town.residents.size() and grocery_picker.rows[0] == reassignment
		and "Needs a bed" in grocery_picker.rows[1].text and "Café" in reassignment.text and "Barista" in reassignment.text,
		"the assigned adult appears above the adult who needs a bed")
	reassignment.pressed.emit()
	check(town.hud.resident_dialog.visible and "Café" in town.hud.resident_confirmation_message.text
		and home.facility_worker(ids["Café"]) == worker,"reassignment previews the old job and waits for confirmation")
	town.hud.resident_dialog_close.pressed.emit()
	check(home.facility_worker(ids["Café"]) == worker,"cancel keeps the old job")
	reassignment.pressed.emit()
	town.hud.resident_confirm.pressed.emit()
	check(home.facility_worker(ids[Facilities.GROCERY]) == worker and home.facility_worker(ids["Café"]) == null,"confirmation reassigns the worker")
	check(town.hud.facility_visit.visible and town.hud.facility_visit.text == "Shop"
		and child.resident_name in town.hud.facility_change_visitor.text,"staff assignment reveals the shop actions with the current visitor")
	await physics_frame
	await process_frame
	check(town.hud.checklist_panel.visible and "✓ All requirements met" in town.hud.checklist_text.get_parsed_text()
		and "✓ Grocer · 1 assigned" in town.hud.checklist_text.get_parsed_text(),
		"meeting the last requirement keeps the checklist visible with a completion indicator")
	town._build_action("Choose structure")
	town._build_action("Choose structure")
	check(town.hud.checklist_panel.visible,"closing the type picker restores the completed checklist during the same focus")
	town._build_action("Done")
	town._edit_structure(ids[Facilities.GROCERY])
	check(not town.hud.checklist_panel.visible,"refocusing the completed grocery store hides its checklist")
	check(home.assign_facility(ids[Facilities.GROCERY],worker,false),"remove the grocer while focused")
	await physics_frame
	await process_frame
	check(town.hud.checklist_panel.visible and "○ Assign a grocer" in town.hud.checklist_text.get_parsed_text()
		and "All requirements met" not in town.hud.checklist_text.get_parsed_text(),
		"breaking a requirement brings back the checklist and clears the completion indicator")
	check(home.assign_facility(ids[Facilities.GROCERY],worker,true),"restore the grocer")
	town._build_action("Done")
	check(town._open_facility(ids[Facilities.SCHOOL]),"open school enrollment")
	check(town.hud.facility_picker.buttons_by_target[child].disabled and not town.hud.facility_enroll.visible,
		"an unstaffed school opens to teacher selection")
	check(home.assign_facility(ids[Facilities.SCHOOL],worker,true),"assign a teacher before managing pupils")
	town._update_facility()
	check(town.hud.facility_enroll.visible,"pupil enrollment is available once a teacher is assigned")
	town.hud.facility_enroll.pressed.emit()
	var pupil_picker := town.hud.resident_dialog_picker
	var pupil_row: Button = pupil_picker.buttons_by_target[child]
	check(pupil_row.is_visible_in_tree() and "Remove pupil" in pupil_row.text,"the pupil roster shows current enrollment")
	pupil_row.pressed.emit()
	check(home.facility_jobs.get(child.resident_id) == ids[Facilities.SCHOOL],"selecting a pupil does not remove enrollment yet")
	town.hud.resident_confirm.pressed.emit()
	check(home.facility_jobs.get(child.resident_id) == null and "Enroll pupil" in pupil_row.text,"confirming removes enrollment")
	pupil_row.pressed.emit()
	check(home.facility_jobs.get(child.resident_id) == ids[Facilities.SCHOOL],"one click enrolls an unassigned pupil")
	check(home.assign_facility(ids[Facilities.GROCERY],worker,true),"restore the grocer after testing school enrollment")
	town._close_furniture()

	for type: String in ids:
		var id: String = ids[type]
		var room = home.graph.structure_rooms[id]
		var anchor: Vector2i = editor.structures[id].cell
		var visitor := child if type == Facilities.SCHOOL else adult
		var guest = home.routines[visitor]
		check(home.assign_facility(id,worker,true),"assign trade · "+type)
		if type in Facilities.STOCKED_MEAL_VENUES:
			home.set_food(room.fridges.keys()[0],home.CAPACITY)
		check(worker.uniform == Facilities.TYPES[type].uniform,"wear trade uniform · "+type)
		if type == Facilities.SCHOOL:
			check(not home.assign_facility("missing",child,true),"invalid assignments rejected")
			check(home.assign_facility(id,child,true) and child.uniform == Facilities.PUPIL_UNIFORM,"enroll child and wear school uniform")
		worker.position = editor.center(anchor+Vector2i(2,5))
		visitor.position = editor.center(anchor+Vector2i(1,5))
		home.game_time = home.RESTAURANT_OPEN if type == Facilities.RESTAURANT else home.SHOP_OPEN
		home.update_shop_locks()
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
			var entrance: Vector2i = room.entrances[0]
			var public_spots: Array = home.graph.paving.keys().filter(func(tile):
				var gap: float = Vector2(tile-entrance).length_squared()
				return gap >= 4.0 and gap <= 25.0 and not home.town_route(editor.center(entrance),editor.center(tile),worker).is_empty())
			check(public_spots.size() >= 2,"the station has two reachable public spots for questioning")
			if public_spots.size() >= 2:
				home.routines[adult].relocate(editor.center(public_spots[0]))
				home.routines[child].relocate(editor.center(public_spots[1]))
			var solved := {}
			var sites := {}
			seed(20)
			check(town._open_facility(id) and town.hud.facility_report.text == "Report a case","police panel reports a random case")
			for attempt in 32:
				town.hud.facility_report.pressed.emit()
				var kind: String = home.crime.get("kind","")
				check(home.CASE_RESULTS.has(kind),"the station reports a known case")
				if not home.CASE_RESULTS.has(kind):
					break
				sites[home.crime.cell] = true
				if solved.has(kind):
					home.crime.clear()
					continue
				if solved.is_empty():
					home.routines[adult].choose_activity()
					check(not home.routines[adult].waypoints.is_empty() and home.routines[adult].waypoints.back() == editor.center(home.crime.cell),"a free resident walks to investigate a lost item")
				else:
					home.routines[adult].relocate(editor.center(home.crime.cell))
				var saw_delivery := false
				var owner: CharacterBody3D
				var hearts_before := {}
				for member in town.residents:
					if member != worker:
						hearts_before[member] = home.friendship_hearts(worker,member)
				var witnesses_heard := {}
				var owner_happiness := 0.0
				var heard_question := false
				var heard_thanks := false
				var moved_owner := false
				var saved_witness_progress := false
				for frame in 3600:
					await physics_frame
					if home.crime.get("finder") == adult.resident_id and home.case_owner() == null:
						saw_delivery = saw_delivery or town.case_marker.text == "Taking the item to the police station"
					if owner == null and home.case_owner() != null:
						owner = home.case_owner()
						check(saw_delivery and home.location_at(adult.position) == room and worker.position.distance_to(adult.position) < .9,"the discovering resident carries the item to the officer at the station")
						check(town.case_marker.text == "Looking for the owner","the recovered item appears with the officer")
						check(home.friendship_hearts(worker,owner) == hearts_before[owner],"finding the item alone awards no heart")
						var case_save := ConfigFile.new()
						check(case_save.load(home.path) == OK and case_save.get_value("facilities","crime") == home.crime,
							"the owner and remaining witnesses are saved")
					if kind == home.PARCEL_CASE and owner != null and not moved_owner and home.case_contact() == owner:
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
					if owner != null:
						owner_happiness = home.routines[owner].happiness()
					if not saved_witness_progress and not witnesses_heard.is_empty() and home.case_contact() == owner:
						var case_save := ConfigFile.new()
						saved_witness_progress = case_save.load(home.path) == OK and case_save.get_value("facilities","crime") == home.crime
					if home.case_contact() != null and routine.questioning_case_contact():
						town._update_speech_bubbles()
						var line: String = town.speech_bubbles[worker].get_child(0).text
						heard_question = heard_question or line == "Is this yours?"
						if line == "No, sorry!":
							witnesses_heard[home.case_contact()] = true
						heard_thanks = heard_thanks or line.contains("Thank you!")
				check(home.crime.is_empty() and home.crime_status.begins_with("Case closed"),"officer resolves " + kind + " · " + routine.message)
				check(heard_question and witnesses_heard.size() == 1 and heard_thanks,"a witness and the owner reply · " + kind)
				check(saved_witness_progress,"the case saves progress after a witness replies · " + kind)
				if owner != null:
					check(home.crime_status.contains("to " + owner.resident_name) and home.routines[owner].happiness() > owner_happiness,
						"the officer returns the item and lifts the owner's happiness")
					if kind == home.PARCEL_CASE:
						parcel_owner_id = owner.resident_id
				for member in hearts_before:
					check(home.friendship_hearts(worker,member) == hearts_before[member] + int(member == owner),
						"only the owner gains a friendship heart · " + kind)
				solved[kind] = true
				if solved.size() == home.CASE_RESULTS.size():
					break
			check(sites.size() > 1,"reports use different reachable sites around town")
			check(solved.size() == home.CASE_RESULTS.size(),"random reports cover all four cases")
			if not parcel_owner_id.is_empty():
				parcel_owner_hearts = home.friendship_hearts(worker,home.residents_by_id[parcel_owner_id])
			check("Sleep" in routine.queue,"investigation interrupts and preserves the previous task")
			routine.cancel("Sleep")
			town._close_furniture()
		else:
			var effects: Array = Facilities.TYPES[type].needs
			if type == "Gym":
				routine.needs.Fitness = 10.0
				check(home.gym_activities(id) == Facilities.GYM_ACTIVITIES and home.next_gym_activity(id) == "Yoga",
					"gyms start with all four workouts enabled")
			for need: String in effects:
				guest.needs[need] = 10.0
			if type == Facilities.SCHOOL:
				home.game_time = home.SCHOOL_BELL
				home.schedule_school()
			else:
				guest.choose_activity()
			check(not guest.visit_id.is_empty(),"autonomous visit starts · "+type)
			if type == "Doctor":
				var overflow = home.routines[child]
				child.position = editor.center(anchor+Vector2i(3,5))
				overflow.request("Sleep")
				check(overflow.visit_facility(id),"queue a second check-up behind another task")
				overflow.request("Play")
				overflow.cancel("Sleep")
				check(overflow.queue == ["Play"],"a patient skips the clinic when its only chair is reserved en route")
				overflow.cancel("Play")
				routine.being_carried = true
			if type == Facilities.CLOTHES_SHOP:
				guest.needs.Hygiene = 20.0
				for frame in 500:
					await physics_frame
					if not visitor.visual.visible:
						break
				check(not visitor.visual.visible,"the shopper steps inside the fitting booth")
				var path_tile := Vector4i(0,anchor.x+2,anchor.y+3,0)
				editor.demolish(path_tile)
				check(not home.facility_ready(id) and guest.visit_id.is_empty(),"disconnecting a path cancels the visit")
				check(guest.fitting == null and visitor.visual.visible and visitor.fitting_outfit == -1,
					"an interrupted fitting brings the shopper out of the booth")
				var checklist := home.building_checklist(id,type)
				check("○ Connect the door to a road or sidewalk" in checklist and "! Unreachable Clothes rack" in checklist
					and "✓ Shop assistant · 1 assigned" in checklist,
					"the disconnected venue still shows the path, fixture and staffing requirements")
				editor.undo()
				check(guest.visit_facility(id),"restoring the path allows a new visit")
			var trials := {}
			var original_clothes := visitor.clothes
			var trial_count: int = guest.fitting.outfits.size() if guest.fitting != null else 0
			var saw_packing := false
			var bag_grasped := false
			var saw_clapping := false
			var saw_waiting := false
			var saw_sitting_down := false
			var saw_weighing := false
			var saw_sticker_award := false
			var sticker_beats := {}
			var dispenser_key := Vector4i(0,anchor.x+1,anchor.y+2,1)
			var exam_beats := {}
			var instrument_contacts := {}
			if type == Facilities.GYM:
				await check_workout(guest,"Yoga")
			var visit_frames := {Facilities.CLOTHES_SHOP:3900,"Doctor":1200}
			for frame in int(visit_frames.get(type,900)):
				await physics_frame
				if guest.fitting != null:
					var fitting = guest.fitting
					var trial: Dictionary = trials.get_or_add(fitting.index,{})
					if fitting.tossed != null and fitting.tossed.visible and not visitor.visual.visible:
						trial["toss"] = true
					if not routine.fitting_compliment.is_empty():
						trial["compliment"] = true
						trial["outfit"] = visitor.fitting_outfit
					if is_instance_valid(fitting.packing_bag) and fitting.stage == fitting.Stage.PACKING and fitting.elapsed > 1.98:
						var palm: Vector3 = visitor.arms[1].to_global(Vector3(.105,-.39,.065))
						bag_grasped = bag_grasped or palm.distance_to(fitting.packing_bag.to_global(Vector3(0,.194,.05))) < .045
					if guest.message == "Shaking their head" and absf(visitor.head_joint.rotation.y) > .25:
						trial["shake"] = true
					saw_clapping = saw_clapping or (guest.message == "This is the one!"
						and visitor.visual.position.y > .12 and visitor.arms[1].rotation.z < -.30)
					saw_packing = saw_packing or (routine.message == "Packing the new outfit"
						and is_instance_valid(fitting.packing_bag) and is_instance_valid(fitting.folded_outfit))
				if type == Facilities.SCHOOL:
					home.schedule_school()
				if type == "Doctor" and guest.doctor_wait >= 0.0:
					var chair: Node3D = editor.nodes[guest.slot.key]
					var seat := chair.position + Vector3.UP*.35
					saw_sitting_down = saw_sitting_down or (visitor.sitting and guest.doctor_wait > 0.0
						and not visitor.position.is_equal_approx(seat) and visitor.legs[0].rotation.x < 0.0)
					if guest.doctor_wait >= 3.0 and not saw_waiting:
						check(visitor.sitting and visitor.position.is_equal_approx(seat)
							and is_zero_approx(angle_difference(visitor.visual.rotation.y,chair.rotation.y)),
							"the patient stays seated facing out while the doctor is unavailable")
						check(guest.exam == null and guest.needs.Health < 20.0,"waiting does not restore health")
						saw_waiting = true
						routine.being_carried = false
				if type == "Doctor" and guest.message == "Getting weighed":
					saw_weighing = saw_weighing or (not visitor.sitting and editor.cell_at(visitor.position) == scale_cell
						and guest.exam == null and guest.needs.Health < 20.0 and is_equal_approx(scale_needle.rotation.y,.23))
				if type == "Doctor":
					if guest.sticker_doctor == worker and visitor.clinic_sticker == 0:
						var dispenser: Node3D = editor.nodes[dispenser_key]
						if routine.message == "Going to the sticker dispenser" and worker.position.distance_to(home.service_target(id)) > .15:
							sticker_beats["walked"] = true
						if dispenser.has_node("DispensedSticker") and dispenser.position.distance_to(worker.position) < 1.0:
							sticker_beats["dispensed"] = true
							awarded_sticker = guest.sticker_index
						if routine.message == "Bringing the sticker back" and worker.arms[1].has_node("DispensedSticker"):
							sticker_beats["carried"] = true
						if routine.message == "Putting on the sticker" and worker.position.distance_to(visitor.position) < .6 \
							and guest.sticker_prop.global_position.distance_to(visitor.clinic_sticker_wrist.global_position) < .12:
							sticker_beats["applied"] = true
					if visitor.clinic_sticker > 0 and not saw_sticker_award:
						var sticker_name: String = Town.Resident.Clinic.STICKERS[visitor.clinic_sticker-1]
						saw_sticker_award = town.hud.social_captions.get_children().any(
							func(caption): return caption.get_child(0).text == "Got a sticker · " + sticker_name)
				if guest.exam != null:
					var exam = guest.exam
					var site := 0 if exam.syringe.visible else 1
					var tool: Node3D = exam.syringe if site == 0 else exam.hammer
					var tip := tool.to_global(Vector3.DOWN*(.250 if site == 0 else .266))
					var grip: Vector3 = exam.paw.to_global(Vector3(signf(exam.paw.position.x)*.105,-.39,.065))
					if tool.visible and tip.distance_to(exam.exam_sites[site].to_global(exam.skin_points[site])) < .035 and grip.distance_to(tool.to_global(Vector3.DOWN*.052)) < .05:
						instrument_contacts[site] = true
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
				check(trial_count >= 3 and trial_count <= 8 and trials.size() == trial_count,"the shop runs 3–8 fittings")
				var worn := {}
				for index in trials:
					var trial: Dictionary = trials[index]
					check(trial.get("toss",false) and trial.get("compliment",false)
						and trial.get("shake",false) == (index < trial_count-1),"each fitting gets a toss and compliment, with head shakes before the final outfit")
					worn[trial.get("outfit",-1)] = true
				check(worn.size() == trial_count and not worn.has(-1),"every outfit looks different")
				check(bag_grasped,"the shopper takes the packed bag by the handle")
				check(saw_clapping and saw_packing and guest.snapshot().clothes_bag,"the last fitting ends with jumping, clapping and a bag from the register")
				check(visitor.clothes == original_clothes and visitor.fitting_outfit == -1 and visitor.visual.visible,"checkout restores the shopper's original outfit")
				for frame in 180:
					await physics_frame
				check(is_instance_valid(guest.clothes_bag) and home.location_at(visitor.position) != home.graph.structure_rooms[id],
					"the shopper leaves the store carrying the shopping bag")
				var previous_bed: String = guest.bed_id
				guest.bed_id = bed
				check(guest.route_to(editor.center(home.bed_plot(bed).beds[bed].at),"Going home with the bag"),
					"the shopper can walk home after checkout")
				for frame in 1000:
					await physics_frame
					if not is_instance_valid(guest.clothes_bag):
						break
				check(not guest.snapshot().clothes_bag and home.location_at(visitor.position) == home.bed_plot(bed),
					"the bag is put away when the shopper walks into their home")
				guest.bed_id = previous_bed
			if type == "Gym":
				check(routine.needs.Fitness > 95.0,"hosting a completed gym workout restores the trainer's fitness")
			if type == "Doctor":
				routine.being_carried = false
				check(instrument_contacts.size() == 2,"both examination instruments reach the patient while held by the doctor")
				check(saw_sitting_down and saw_waiting,"the patient animates into the waiting chair before the exam")
				check(saw_weighing,"the patient stands on the scale and the needle settles before the exam")
				var table: Array = editor.pieces[room.work_slot.key]
				check(editor.cells(room.work_slot.key,table).size() == 2,"the exam table takes up two tiles")
				check(exam_beats.size() == 3,"the patient lies on the table through the poke, tongue and reflex kick")
				check(guest.exam == null and not visitor.sitting and is_zero_approx(visitor.visual.rotation.x),
					"the patient gets up after the exam")
				var sticker_name: String = Town.Resident.Clinic.STICKERS[awarded_sticker-1] if awarded_sticker > 0 else ""
				check(awarded_sticker > 0 and visitor.clinic_sticker == awarded_sticker,
					"completing a check-up awards the same sticker the doctor dispensed")
				check(home.recycling.rubbish.get(id) == 1,"a completed check-up leaves waste at the clinic")
				check(sticker_beats.size() == 4,"the doctor walks to the dispenser, takes a sticker and returns to apply it")
				check(visitor.arms[0].get_node_or_null("Rest/StickerWrist/ClinicSticker") == visitor.clinic_sticker_mesh
					and visitor.clinic_sticker_mesh != null,"the sticker follows the patient's forepaw")
				check(saw_sticker_award and (sticker_name + " sticker") in visitor.outfit_name,
					"the sticker award appears above the patient and is listed with their outfit")
				check(guest.activity_history.any(func(entry): return entry.activity == "Got a sticker · " + sticker_name),
					"the sticker award is recorded in activity history")
				check(guest.snapshot().clinic_sticker == awarded_sticker,"the resident snapshot includes the sticker")
				editor.demolish(Vector4i(0,anchor.x+1,anchor.y+2,1))
				editor.tool = "Waiting chair"
				editor.aim(editor.center(anchor+Vector2i(1,2)))
				editor.commit()
				var second = home.routines[child]
				routine.being_carried = true
				check(guest.visit_facility(id),"start another check-up to test cancellation")
				for frame in 360:
					await physics_frame
					if guest.doctor_wait >= 0.0:
						break
				check(second.visit_facility(id),"an added chair lets a second patient join the queue")
				for frame in 360:
					await physics_frame
					if second.doctor_wait >= 0.0:
						break
				check(child.sitting and second.slot.get("key") != guest.slot.get("key"),"patients reserve separate waiting spots")
				for frame in 60:
					await physics_frame
					if second.message == "Zooming a toy aeroplane":
						break
				var toys: Node3D = second.waiting_toys
				var plane: Node3D = toys.get_node("ToyAeroplane") if toys != null else null
				var torso: MeshInstance3D = child.body.get_node("Torso")
				var seated_bounds := torso.global_transform * torso.get_aabb()
				check(plane != null and plane.is_visible_in_tree() and child.position.is_equal_approx(editor.center(second.slot.at))
					and child.legs[0].rotation.x < -1.0 and absf(seated_bounds.position.y - child.global_position.y) < .05,
					"the child sits on the floor and starts with the toy aeroplane")
				if plane != null:
					var start := plane.transform
					var paw_start: Vector3 = child.arms[1].to_global(Vector3(.105,-.39,.065))
					for frame in 24:
						await physics_frame
					var paw: Vector3 = child.arms[1].to_global(Vector3(.105,-.39,.065))
					check(plane.visible and plane.position.distance_to(start.origin) > .10
						and not plane.basis.is_equal_approx(start.basis) and paw.distance_to(paw_start) > .05,
						"the toy aeroplane swoops and banks with the child's paw")
				check(guest.waiting_toys == null,"the adult waits without picking up clinic toys")
				for frame in 150:
					await physics_frame
					if second.message == "Cuddling a toy capybara":
						break
				check(is_instance_valid(toys) and toys.get_node("PlushCapybara").visible and not plane.visible,
					"the child cuddles the plush capybara after flying the aeroplane")
				for frame in 150:
					await physics_frame
					if second.message == "Playing with the bead maze":
						break
				check(is_instance_valid(toys) and toys.get_node("BeadMaze").visible and not toys.get_node("PlushCapybara").visible,
					"the child switches to the bead maze during a longer wait")
				routine.being_carried = false
				for frame in 900:
					await physics_frame
					if guest.exam != null and guest.exam.tongue.visible:
						break
				check(guest.exam != null and guest.exam.tongue.visible,"reach the tongue check before canceling")
				check(child.sitting and second.doctor_wait >= 0.0 and second.exam == null,"the second patient stays seated during the first exam")
				guest.cancel(guest.FACILITY+id)
				await physics_frame
				check(guest.exam == null and not visitor.sitting and not visitor.head_space.has_node("ExamTongue")
					and worker.arms.all(func(arm): return arm.scale.is_equal_approx(Vector3.ONE)),
					"canceling clears the tongue and restores both characters' poses")
				for frame in 360:
					await physics_frame
					if second.exam != null:
						break
				check(second.exam != null,"the next seated patient takes the freed exam table")
				check(second.waiting_toys == null and not child.visual.has_node("ClinicToys")
					and child.arms.all(func(arm): return arm.scale.is_equal_approx(Vector3.ONE) and is_zero_approx(arm.rotation.z)),
					"the child puts the toys away and releases the pose before the exam")
				second.cancel(second.FACILITY+id)
				check(visitor.clinic_sticker == awarded_sticker and child.clinic_sticker == 0,"canceling a check-up grants no sticker")
				check(home.recycling.rubbish.get(id) == 1,"cancelled check-ups add no waste")
				editor.undo()
				editor.undo()
				editor.demolish(Vector4i(0,scale_cell.x,scale_cell.y,1))
				editor.demolish(Vector4i(0,anchor.x+1,anchor.y+2,1))
				editor.demolish(Vector4i(0,anchor.x,anchor.y+2,1))
				routine.being_carried = true
				second.needs.Health = 10.0
				check(second.visit_facility(id),"a clinic can still take patients without optional furniture")
				for frame in 420:
					await physics_frame
					if second.doctor_wait > .8:
						break
				var chair: Node3D = editor.nodes.get(second.slot.get("key"))
				check(chair != null and child.sitting and child.position.is_equal_approx(chair.position+Vector3.UP*.35)
					and second.waiting_toys == null,"the child waits on a chair when the clinic has no toy basket")
				routine.being_carried = false
				for frame in 900:
					await physics_frame
					if second.queue.is_empty():
						break
				check(second.needs.Health > 95.0 and child.clinic_sticker == 0,
					"a check-up without the optional equipment restores health without awarding a sticker")
				editor.undo()
				editor.undo()
				editor.undo()
		var expected_visitors := 0 if type == Facilities.POLICE else (2 if type == "Doctor" else 1)
		check(home.visitors_today(id) == expected_visitors,"count only customer arrivals at this venue · "+type)
		if type == Facilities.GYM:
			for activity: String in ["Aerobics","Weights","Dance"]:
				check(guest.visit_facility(id),"start workout · "+activity)
				await check_workout(guest,activity)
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
	town._create_resident(town.home.free_beds()[0],"Sandy","ecc38e",0,0)
	town._create_resident(town.home.free_beds()[0],"Mochi","f1d29e",0,0)
	town._create_resident(town.home.free_beds()[0],"Wren","c49267",0,0)
	town.set_view(Town.View.TOWN)
	var later := town.residents[3]
	var evening := town.residents[4]
	var replacement := town.residents[5]
	check(home.assign_facility(gym,adult,true),"assign the first gym worker")
	check(home.assign_facility(gym,later,true),"assign the second gym worker")
	town.select_index(4)
	check(town._open_facility(gym),"open gym management")
	check("Workout capacity · 1" in town.hud.facility_status.text,"the template gym displays one workout spot")
	check(town.hud.facility_visit.is_visible_in_tree() and town.hud.facility_visit.text == "Work out" and "Mochi" in town.hud.facility_change_visitor.text,"the gym visitor selector names the selected capybara")
	await process_frame
	for activity: String in ["Yoga","Aerobics"]:
		var toggle: CheckButton = town.hud.gym_activity_buttons[activity]
		check(toggle.is_visible_in_tree() and toggle.button_pressed,"gym displays an enabled workout · "+activity)
		var workout_tap := InputEventScreenTouch.new()
		workout_tap.position = toggle.get_global_rect().get_center()
		for pressed in [true,false]:
			workout_tap.pressed = pressed
			town._touch(workout_tap)
		check(not toggle.button_pressed,"touching the gym workout changes its selection · "+activity)
	check(home.gym_activities(gym) == ["Weights","Dance"] and town.hud.gym_rotation.text.ends_with("Weights"),"gym shows the filtered rotation")
	for activity: String in ["Weights","Dance"]:
		town.hud.gym_activity_buttons[activity].pressed.emit()
	check(town.hud.facility_visit.disabled and not home.can_visit(gym,evening),"disabling every workout pauses gym visits")
	for activity: String in ["Weights","Dance"]:
		town.hud.gym_activity_buttons[activity].pressed.emit()
	var gym_staff := town.hud.facility_staff
	check(gym_staff.portraits.get_child_count() == 2 and not gym_staff.menu.visible,"staff portraits appear outside the submenu")
	gym_staff.toggle.pressed.emit()
	var gym_picker := town.hud.facility_picker
	check(gym_picker.buttons_by_target[evening].is_visible_in_tree() and gym_picker.rows.size() > 3,
		"one scrollable list contains the full adult roster")
	await process_frame
	var tap := InputEventScreenTouch.new()
	tap.position = gym_staff.staff_add.get_global_rect().get_center()
	tap.pressed = true
	town._touch(tap)
	tap.pressed = false
	town._touch(tap)
	check(gym_staff.worker_index == -1,"touching Add worker selects an extra staff slot")
	gym_picker.buttons_by_target[evening].pressed.emit()
	check(home.workplace_staff(gym) == [adult,later,evening] and gym_staff.portraits.get_child_count() == 3,"adding a worker keeps the earlier workers and displays the new portrait")
	gym_staff.worker_choice.pressed.emit()
	var worker_picker := town.hud.resident_dialog_picker
	worker_picker.buttons_by_target[evening].pressed.emit()
	check(town.hud.facility_unassign.text == "Remove " + evening.resident_name,"staff actions name the selected worker")
	gym_picker.buttons_by_target[replacement].pressed.emit()
	check("will lose this assignment" in town.hud.resident_confirmation_message.text,"replacement explains who loses the job")
	town.hud.resident_confirm.pressed.emit()
	check(home.workplace_staff(gym) == [adult,later,replacement],"reassigning replaces just the selected worker")
	town.hud.facility_change_visitor.pressed.emit()
	worker_picker.buttons_by_target[evening].pressed.emit()
	check(evening.resident_name in town.hud.facility_change_visitor.text and home.workplace_staff(gym) == [adult,later,replacement],"changing the visitor leaves staffing unchanged")
	town._close_furniture()
	home.game_time = home.SHOP_OPEN
	var gym_guest = home.routines[evening]
	for action: String in gym_guest.queue.duplicate():
		gym_guest.cancel(action)
	var gym_anchor: Vector2i = editor.structures[gym].cell
	adult.position = editor.center(gym_anchor+Vector2i(2,5))
	evening.position = editor.center(gym_anchor+Vector2i(1,5))
	child.position = editor.center(gym_anchor+Vector2i(3,5))
	for activity: String in ["Weights","Dance","Weights"]:
		check(gym_guest.visit_facility(gym),"start workout in the filtered rotation · "+activity)
		check(home.visit_slot(gym,child).is_empty(),"the one-mat gym reserves its only mat during the approach")
		await check_workout(gym_guest,activity)

	var second_mat_cell := gym_anchor+Vector2i(3,1)
	var second_mat := Vector4i(0,second_mat_cell.x,second_mat_cell.y,1)
	editor.tool = Facilities.EXERCISE_MAT
	editor.aim(editor.center(second_mat_cell))
	editor.rotate_piece()
	editor.commit()
	check(home.gym_capacity(gym) == 2 and home.visit_options(gym,child).size() == 2,
		"a second mat adds one reachable workout spot")
	var second_guest = home.routines[child]
	check(gym_guest.visit_facility(gym),"start a solo class before the late guest arrives")
	for frame in 900:
		await physics_frame
		if gym_guest.gym_activity == "Dance":
			break
	check(gym_guest.gym_activity == "Dance" and second_guest.visit_facility(gym),"a late guest reserves the free mat")
	var waited_on_mat := false
	for frame in 900:
		await physics_frame
		if gym_guest.gym_activity == "Dance" and second_guest.service_call == gym:
			waited_on_mat = waited_on_mat or second_guest.gym_activity.is_empty()
		if second_guest.gym_activity == "Weights":
			break
	check(waited_on_mat and gym_guest.gym_activity.is_empty() and second_guest.gym_activity == "Weights",
		"a late guest waits on the mat and starts the next class after the current class ends")
	await check_workout(second_guest,"Weights")
	check(gym_guest.visit_facility(gym) and second_guest.visit_facility(gym)
		and gym_guest.slot.get("key") != second_guest.slot.get("key"),"two gym guests reserve different mats")
	var started_together := true
	for frame in 900:
		await physics_frame
		started_together = started_together and gym_guest.gym_activity == second_guest.gym_activity
		if not gym_guest.gym_activity.is_empty() and gym_guest.timer < gym_guest.GYM_SECONDS*.75:
			break
	check(started_together and gym_guest.gym_activity == "Dance" and is_equal_approx(gym_guest.timer,second_guest.timer)
		and evening.legs[0].rotation.is_equal_approx(child.legs[0].rotation)
		and evening.position.is_equal_approx(editor.center(gym_guest.slot.at))
		and child.position.is_equal_approx(editor.center(second_guest.slot.at)),
		"two capybaras start the same class together and stay in sync on their own mats")
	var gym_trainer = home.routines[home.serving_worker(gym)]
	var toward_class: Vector3 = (evening.position+child.position)*.5-gym_trainer.resident.position
	check(gym_trainer.gym_activity == "Dance" and is_equal_approx(gym_trainer.gym_facing,atan2(toward_class.x,toward_class.z))
		and gym_trainer.resident.legs[0].rotation.is_equal_approx(child.legs[0].rotation),
		"the trainer faces the group and performs the same moves")
	var remaining = gym_guest if second_guest.slot.get("key") == second_mat else second_guest
	var displaced = second_guest if remaining == gym_guest else gym_guest
	editor.demolish(second_mat)
	check(home.gym_capacity(gym) == 1 and displaced.gym_activity.is_empty() and not remaining.gym_activity.is_empty(),
		"removing a mat releases just that spot and reduces gym capacity")
	for guest in [gym_guest,second_guest]:
		if guest.queue.has(home.Routine.FACILITY+gym):
			guest.cancel(home.Routine.FACILITY+gym)

	home.game_time = 23.0*home.HOUR
	town._update_workplace_signs()
	var map_entry: Dictionary = town.workplace_signs[gym]
	var mesh: MeshInstance3D = map_entry.meshes.keys()[0]
	check(home.called_worker(gym) == null and not home.facility_ready(gym) and not map_entry.needs_attention and mesh.material_override == map_entry.meshes[mesh],
		"the gym closes quietly in the evening when it has staff and equipment")
	home.game_time = home.SHOP_OPEN

	town.select_index(0)
	town.set_view(Town.View.DRESS)
	var workwear_tab: Button = town.hud.creator_categories["Workwear"]
	workwear_tab.pressed.emit()
	var workwear_cards: Array = town.hud.creator_cards["Workwear"]
	check(workwear_tab.visible and workwear_cards.size() == 4 and workwear_cards[0].button_pressed,
		"workwear offers three uniforms and None for the assigned doctor")
	workwear_cards[1].pressed.emit()
	var clinic_style: String = workwear_cards[1].text
	check(town.hud.creator_model.uniform_style == clinic_style and clinic_style in town.hud.creator_model.outfit_name and workwear_cards[1].button_pressed,
		"selecting a new uniform equips and previews it")
	town.wardrobe_save_path = path.path_join("missing-folder/wardrobe.cfg")
	town.hud.done.pressed.emit()
	check(worker.uniform_style != clinic_style and workwear_cards[1].button_pressed and not town.hud.creator_error.text.is_empty(),
		"a failed workwear save leaves the draft open")
	town.wardrobe_save_path = path+".wardrobe"
	town.hud.creator_categories["Clothes"].pressed.emit()
	check(town.hud.creator_model.wearing_casual and worker.clothes == 3 and worker.extra == 2,"casual clothes are previewed independently")
	town.hud.done.pressed.emit()
	town.set_view(Town.View.TOWN)
	check(clinic_style in worker.outfit_name,"leaving Dress equips the selected uniform")

	# Reload the gym as a pre-instructor-mat save.
	var legacy := ConfigFile.new()
	check(legacy.load(editor.path) == OK,"load the saved gym layout")
	var pieces: Dictionary = legacy.get_value("world","pieces")
	pieces.erase(home.duty_slot(gym).key)
	legacy.set_value("world","pieces",pieces)
	legacy.erase_section_key("world","gym_instructor_mats")
	check(legacy.save(editor.path) == OK,"prepare the legacy gym layout")
	check(home.save_state(),"save facilities")
	town.free()
	var restored := Town.new()
	restored.home.path = path+".home"
	restored.editor.path = path+".plots"
	restored.wardrobe_save_path = path+".wardrobe"
	root.add_child(restored)
	check(restored.editor.structures.size() == ids.size()+2+staff_homes.size() and restored.editor.structures.has(pupil_home),"all designations reload")
	check(restored.home.gym_activities(gym) == ["Weights","Dance"] and restored.home.next_gym_activity(gym) == "Weights",
		"gym selection and rotation position survive reload after advancing once for the group class")
	var instructor_slot := restored.home.duty_slot(gym)
	check(not instructor_slot.is_empty() and restored.editor.pieces[instructor_slot.key][0] == Facilities.INSTRUCTOR_MAT
		and not pieces.has(instructor_slot.key) and restored.home.gym_capacity(gym) == 1,
		"an older gym gains a reachable instructor mat on a free tile and keeps its guest mat")
	var doctor: String = ids["Doctor"]
	var doctor_resident := restored.residents[0]
	var restored_patient := restored.residents[1]
	check(restored_patient.clinic_sticker == awarded_sticker and restored_patient.clinic_sticker_mesh != null,
		"the forepaw sticker survives a reload on the same day")
	check(restored.editor.pieces.get(chart_key,[]) == [Facilities.EYE_CHART,0],"clinic wall decor survives reload")
	var parcel_owner: CharacterBody3D = restored.home.residents_by_id.get(parcel_owner_id)
	check(parcel_owner != null and restored.home.friendship_hearts(doctor_resident,parcel_owner) == parcel_owner_hearts,"the parcel friendship survives reload")
	var restored_table: Vector4i = restored.home.duty_slot(doctor).key
	check(restored.editor.cells(restored_table,restored.editor.pieces[restored_table]).size() == 2,"the full-size exam table reloads")
	check(restored.home.facility_worker(doctor) == doctor_resident and doctor_resident.uniform == 3
		and doctor_resident.uniform_style == clinic_style,"trade and selected workwear reload")
	check(restored.home.workplace_staff(gym).map(func(member): return member.resident_name) == ["Clover","Sandy","Wren"],"all gym workers reload in order")
	check(restored.residents[2].uniform == Facilities.PUPIL_UNIFORM,"enrollment and pupil uniform reload")
	check(restored.home.assign_facility(doctor,doctor_resident,false) and doctor_resident.uniform == -1,"unassign restores casual wardrobe")
	check(restored.home.assign_facility(doctor,doctor_resident,true) and doctor_resident.uniform_style == clinic_style,
		"returning to the same job reapplies the saved workwear")
	check(restored.home.assign_facility(doctor,doctor_resident,false),"remove the doctor's temporary assignment")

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
	await process_frame
	check(restored.hud.facility_remove.text == "Delete venue" and restored.hud.facility_remove.flat
		and restored.hud.facility_remove.size.x < restored.hud.facility_panel.size.x,
		"Delete venue is a compact secondary action")
	restored.hud.facility_remove.pressed.emit()
	check(restored.hud.venue_delete_notice.is_visible_in_tree(),"deletion shows the undo hint")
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

	var duplicate_cell := grocery_anchor+Vector2i.RIGHT
	check(restored.editor.designate(Facilities.MAKEUP,duplicate_cell).is_empty(),"an already assigned room rejects duplicate designations")
	var duplicate_id := "legacy-duplicate"
	var old_sites := restored.editor.structures.duplicate()
	old_sites[duplicate_id] = {"type":Facilities.MAKEUP,"cell":duplicate_cell}
	restored.editor.apply(restored.editor.pieces,false,old_sites)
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

	restored.home.game_time = restored.home.DAY-.01
	await physics_frame
	await physics_frame
	check(restored_patient.clinic_sticker == awarded_sticker and restored_patient.clinic_sticker_mesh != null,
		"the forepaw sticker survives midnight")

	var cafe := restored.editor.commit_building_shape(Facilities.CAFE,"",{Vector2i(-24,20):true,Vector2i(-23,20):true},0)
	check(restored._edit_structure(cafe),"edit the incomplete café with its info panel open")
	check(restored.hud.checklist_panel.visible and "Assign a barista" in restored.hud.checklist_text.text
		and "Assign a barista" not in restored.hud.facility_status.text,
		"the café info panel leaves the staffing requirement to the visible build checklist")
	restored._build_action("Done")
	check(restored._open_facility(cafe) and "Assign a barista" in restored.hud.facility_status.text,
		"the café info panel shows the staffing requirement outside Build")

	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Facility failures: ",failures)
	quit(int(failures > 0))
