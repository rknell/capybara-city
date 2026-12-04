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

func wait_for(condition: Callable, frames := 1200) -> bool:
	for frame in frames:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

func run() -> void:
	var town := Town.new()
	var path := "user://test-town-prompt-%d" % OS.get_process_id()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	town.starting_new = true
	root.add_child(town)
	town.hud.intro_button.pressed.emit()
	var home := town.home
	var patient := town.residents[0]
	var routine = home.routines[patient]
	var banner := town.hud.makeup_prompt
	var prompt := town.hud.makeup_prompt_text

	town._update_town_prompt(1.0)
	check(banner.visible and town.hud.mayor_appoint.visible and prompt.text.contains("Appoint a mayor"),
		"the town offers a mayor appointment before any build report")
	check(town.hud.mayor_appoint.text == "Select a capybara","the prompt lets the player choose a mayor")
	check(town.mayor_build_type.is_empty(),"no project is selected before a mayor is appointed")
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(-24,7)))
	town.editor.extend_road(town.editor.center(Vector2i(26,7)))
	town.editor.commit()
	var first_projects := Town.MayorProjects.scan(home)
	check(first_projects.front().type == Facilities.GROCERY and first_projects.front().message.contains("food"),
		"a new town gets a food outlet as its first build recommendation")
	var grocery := town.editor.structure_template(Vector2i(-19,1),Facilities.GROCERY)
	check(not grocery.is_empty() and home.pending_build_venue.is_empty(),"a build before appointment leaves no pending project")
	routine.needs.Health = 20.0
	for member in town.residents:
		home.facility_jobs[member.resident_id] = "test-job"
	check(home.assign_facility(grocery,patient,true),"the starter grocery is staffed")
	var mayor := town.residents[2]
	for action: String in routine.queue.duplicate():
		routine.cancel(action)
	town._update_town_prompt(1.0)
	town.hud.mayor_appoint.pressed.emit()
	check(town.hud.residents_window.visible and town.hud.residents_title.text == "Select a mayor"
		and town.hud.names.size() == town.residents.size() and home.mayor_id.is_empty(),"the mayor picker opens the full roster")
	var escape := InputEventKey.new()
	escape.pressed = true
	escape.physical_keycode = KEY_ESCAPE
	root.push_input(escape,true)
	check(not town.hud.residents_window.visible and home.mayor_id.is_empty(),"closing the picker leaves the mayor unappointed")
	town._open_residents()
	town.hud.names[1].pressed.emit()
	check(town.hud.residents_title.text == "Residents" and town.selected == town.residents[1] and home.mayor_id.is_empty(),
		"the regular roster still selects a resident without appointing them")
	town.hud.show_residents(false)
	town._update_town_prompt(1.0)
	town.hud.mayor_appoint.pressed.emit()
	town.hud.names[2].pressed.emit()
	check(home.mayor_id == mayor.resident_id and banner.visible,
		"the recommendation is visible immediately after appointing the mayor")
	check(town.mayor_projects.any(func(project): return project.type == "Doctor"),"the surgery remains an option for the patient")
	town.mayor_alternate = "Doctor"
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	check(home.mayor_interviews.is_empty() and town.hud.mayor_portrait.visible
		and town.hud.mayor_portrait.icon != null and town.hud.mayor_report_title.text == "Mayor " + mayor.resident_name,
		"the first report shows the appointed mayor before any completed interview")
	var mayor_routine = home.routines[mayor]
	check(await wait_for(func(): return mayor_routine.chat_tone == "Town survey" and not mayor_routine.waypoints.is_empty()),
		"the mayor still walks to talk to a capybara about the project")
	check(banner.visible and prompt.text.contains("Build a doctor’s surgery"),"walking to the interview keeps the recommendation visible")
	await process_frame
	await process_frame
	var title := town.hud.camera_button.get_parent().get_parent() as Control
	check(not prompt.text.is_empty() and is_equal_approx(banner.size.y,banner.get_combined_minimum_size().y)
		and banner.size.y <= 116.0 and is_equal_approx(banner.position.y,title.position.y),
		"the first wrapped suggestion stays compact and aligned with the town title")
	town.building = true
	town._update_town_prompt(1.0)
	check(not town.hud.makeup_prompt.visible,"the suggestion leaves the build workspace clear")
	town.building = false

	var clinic := town.editor.structure_template(Vector2i(-12,1),"Doctor")
	town._update_town_prompt(1.0)
	check(not clinic.is_empty() and home.pending_build_venue == clinic and banner.visible and prompt.text.contains("Assign a doctor"),
		"placing the surgery shows the step needed before its first use")
	var trash_id: String = home.recycling.property_ids[routine.residence_room()]
	home.recycling.record_waste(trash_id)
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	check(banner.visible and prompt.text.contains("Assign a doctor")
		and town.mayor_projects.all(func(project): return not project.type.begins_with("rubbish:")),
		"visible rubbish leaves the mayor's report focused on town projects")
	var waste: Node3D = home.recycling.buildings[trash_id].pile
	var bag: Node3D = waste.get_child(0).get_child(0)
	town.town_focus = bag.global_position
	town.zoom = 6.0
	town.town_orbit_tilt = deg_to_rad(45.0)
	town.town_story = 0
	town._update_camera()
	town._update_cutaways()
	var waste_at := town.camera.unproject_position(bag.global_position)
	var hover := InputEventMouseMotion.new()
	hover.position = waste_at
	root.push_input(hover,true)
	check(town.hud.loose_item_panel.visible and town.hud.loose_item_label.text.contains("Add a reachable rubbish bin"),
		"hovering over a rubbish pile explains which fixture to add")
	hover = hover.duplicate()
	hover.position = Vector2.ZERO
	root.push_input(hover,true)
	check(not town.hud.loose_item_panel.visible,"moving off the pile clears its hint")
	for pressed in [true,false]:
		var waste_tap := InputEventScreenTouch.new()
		waste_tap.position = waste_at
		waste_tap.pressed = pressed
		root.push_input(waste_tap,true)
	check(town.hud.loose_item_panel.visible and not town.building,"tapping the rubbish displays its guidance in town")
	home.recycling.rubbish.erase(trash_id)
	home.recycling.draw_waste(trash_id)
	town._position_loose_item_hint()
	check(not town.hud.loose_item_panel.visible,"a cleared pile loses its hint")
	town.town_story = -1
	town.town_orbit_tilt = 0.0
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	prompt.pressed.emit()
	check(not town.building and town.located_site.cell == town.editor.structures[clinic].cell,
		"a first-use recommendation locates the facility for its next activity")
	check(home.save_state(),"the wait for first use can be saved")
	var saved := ConfigFile.new()
	check(saved.load(home.path) == OK and saved.get_value("venues","pending_build_use","") == clinic
		and saved.get_value("town","mayor","") == mayor.resident_id,"the saved town remembers the surgery and the mayor")
	var doctor := town.residents[1]
	check(home.assign_facility(clinic,doctor,true),"the surgery can be staffed")
	for member in [patient,doctor]:
		var member_routine = home.routines[member]
		while not member_routine.queue.is_empty():
			member_routine.cancel(member_routine.queue[0])
	var editor := town.editor
	patient.position = editor.center(Vector2i(-11,6))
	doctor.position = editor.center(Vector2i(-10,6))
	var visit: String = home.Routine.FACILITY+clinic
	check(routine.visit_facility(clinic),"a capybara can book a check-up")
	routine.cancel(visit)
	check(home.pending_build_venue == clinic,"a canceled appointment keeps the next idea on hold")
	check(routine.visit_facility(clinic),"a patient can retry after cancellation")
	var saw_exam := false
	for frame in 1800:
		await physics_frame
		if routine.exam != null:
			saw_exam = true
			check(home.pending_build_venue == clinic and banner.visible and town.mayor_projects.any(func(project): return project.get("message","").contains("in progress")),"an exam in progress has a completion status")
			break
	check(saw_exam,"a capybara reached the exam table")
	for frame in 1200:
		if home.pending_build_venue.is_empty():
			break
		await physics_frame
	check(home.pending_build_venue.is_empty() and routine.needs.Health > 95.0,
		"completing a check-up clears the pending project")
	home.recycling.rubbish.clear()
	for property_id: String in home.recycling.buildings:
		home.recycling.draw_waste(property_id)

	for member in town.residents:
		var member_routine = home.routines[member]
		for need: String in member_routine.needs:
			member_routine.needs[need] = 100.0
		member_routine.activity_error = ""
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	check(prompt.text.contains("Build another home near") and prompt.text.contains(mayor.resident_name),
		"a duplicate project identifies the resident and where they need it")
	var new_home := town.editor.structure_template(Vector2i(7,1),Facilities.HOME)
	check(not new_home.is_empty(),"the unassigned resident can move into a new home")
	home.move_in(mayor)
	home.finish_build_use(new_home)
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	check(banner.visible and town.mayor_build_type.begins_with("household:"),
		"after the housing gap is covered, the mayor offers a household task")

	routine.needs.Fitness = 20.0
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	check(banner.visible and town.mayor_build_type.begins_with("household:") and town.hud.mayor_alternate.visible,
		"household needs rank above a new venue for fitness")
	check(town.mayor_projects.any(func(project): return project.type == Facilities.GYM),
		"an unmet fitness need still offers a gym")
	await process_frame
	check(town.hud.over_panel(town.hud.mayor_alternate.get_global_rect().get_center()),
		"What else captures the click before the world does")
	var initial := town.mayor_build_type
	town.hud.mayor_alternate.pressed.emit()
	check(town.mayor_build_type != initial,"What else switches to another project that meets demand")
	for option in town.mayor_projects.size():
		if town.mayor_build_type == Facilities.PLAYGROUND:
			break
		town.hud.mayor_alternate.pressed.emit()
	check(town.mayor_build_type == Facilities.PLAYGROUND,"a playground can meet the fitness need")
	var playground := town.editor.structure_template(Vector2i(18,1),Facilities.PLAYGROUND)
	town._update_town_prompt(0.0)
	check(not playground.is_empty() and home.pending_build_venue == playground and banner.visible and town.mayor_projects.any(func(project): return project.type == "pending:" + playground),
		"building the recommended playground gives a first-use status below household needs")
	home.finish_build_use(playground)
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	check(home.facility_configured(playground) and banner.visible and not prompt.text.contains("exercise"),
		"a reachable playground covers fitness and the mayor moves on to another task")

	routine.needs.Fitness = 100.0
	routine.needs.Boredom = 15.0
	routine.recent_leisure.assign([Facilities.PLAYGROUND,Facilities.PLAYGROUND])
	# Keep reachable fishing spots from satisfying the need in this fixture.
	var fishing_spots := home.graph.fishing_spots.duplicate()
	home.graph.fishing_spots.clear()
	town._refresh_mayor_projects()
	home.graph.fishing_spots.assign(fishing_spots)
	check(town.mayor_projects.any(func(project): return project.type == Facilities.CLOTHES_SHOP),
		"the first clothes shop can offer a resident an activity they have not tired of")
	check(town.mayor_projects.all(func(project): return project.type != Facilities.PLAYGROUND),
		"another playground would repeat the same activity")
	routine.needs.Boredom = 100.0
	home.facility_jobs.erase(patient.resident_id)
	home.facility_jobs[mayor.resident_id] = grocery
	var surgery_duty: Dictionary = home.graph.structure_rooms[clinic].work_slot
	var grocer_duty: Dictionary = home.graph.structure_rooms[grocery].work_slot
	home.graph.structure_rooms[clinic].work_slot = {}
	home.graph.structure_rooms[grocery].work_slot = {}
	town._refresh_mayor_projects()
	check(town.mayor_projects.any(func(project): return project.type == Facilities.OFFICE),"an office remains eligible when all reachable jobs are taken")
	home.graph.structure_rooms[clinic].work_slot = surgery_duty
	home.graph.structure_rooms[grocery].work_slot = grocer_duty

	var residence = routine.residence_room()
	var at: Vector2i = residence.beds[routine.bed_id].at
	var address: Vector2i = residence.cells.keys()[0]
	var prefix := "household:%s:" % address
	town.mayor_alternate = prefix + "basket"
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	check(prompt.text.contains("Add a laundry basket") and not prompt.disabled,
		"the mayor offers a clickable laundry basket prompt")
	prompt.pressed.emit()
	check(town.building and town.structure_id == home.graph.structure_id(address) and town.build_story == editor.story_of(address)
		and town.category == "Furniture" and editor.tool == Facilities.LAUNDRY_BASKET
		and town.hud.choices[Facilities.LAUNDRY_BASKET].button_pressed,
		"the laundry basket prompt opens the right home and selects the basket for placement")
	await process_frame
	await process_frame
	var basket_card: Button = town.hud.choices[Facilities.LAUNDRY_BASKET]
	check(basket_card.is_visible_in_tree() and town.hud.palette_scroll.get_global_rect().intersects(basket_card.get_global_rect()),
		"the laundry basket card is scrolled into view")
	town._build_action("Done")
	var vanity: Dictionary = home.skincare_vanity(residence)
	routine.skincare_stored = 1
	home.laundry_piles[at] = 1
	home.change_friendship(patient,doctor,4)
	doctor.position = editor.center(at)
	var basket_id := editor.new_piece_id()
	residence.service_slots[Facilities.LAUNDRY_BASKET] = [{"id":basket_id,"at":at}]
	home.laundry_baskets[basket_id] = Facilities.LAUNDRY_CAPACITY
	residence.slots.erase(Facilities.VANITY)
	town._refresh_mayor_projects()
	var household := town.mayor_projects.filter(func(project): return project.type.begins_with(prefix))
	var tasks := household.map(func(project): return project.type.trim_prefix(prefix))
	check("bin" in tasks and "wardrobe" not in tasks and "washer" in tasks and "vanity" in tasks and "movie setup" in tasks,
		"folded clothes leave the mayor's report focused on other home tasks: " + str(tasks))
	var home_tools := {"bin":Facilities.CINEMA_BIN,"washer":Facilities.WASHER,
		"movie setup":Facilities.TV}
	for task: String in home_tools:
		town.mayor_alternate = prefix + task
		town._refresh_mayor_projects()
		town._update_town_prompt(0.0)
		prompt.pressed.emit()
		check(town.building and town.structure_id == home.graph.structure_id(address) and editor.tool == home_tools[task],
			"the home recommendation selects %s for placement" % home_tools[task])
		town._build_action("Done")
	var project: Dictionary = household.filter(func(candidate): return candidate.type == prefix + "vanity").front()
	town.mayor_alternate = project.type
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	await process_frame
	var hint_at := prompt.get_global_rect().get_center()
	check(not prompt.disabled and town.hud.over_panel(hint_at),"a located hint is an interactive part of the banner")
	var tap := InputEventScreenTouch.new()
	tap.position = hint_at
	tap.pressed = true
	root.push_input(tap,true)
	tap = tap.duplicate()
	tap.pressed = false
	root.push_input(tap,true)
	check(town.located_site == project.location and town.town_focus.is_equal_approx(editor.center(address)),
		"tapping the vanity hint centers the camera and marks the correct household")
	check(town.building and town.structure_id == home.graph.structure_id(address) and town.build_story == editor.story_of(address),
		"tapping the home fixture hint opens the right structure and story in Build")
	check(town.category == "Furniture" and editor.tool == Facilities.VANITIES[0]
		and town.hud.choices[Facilities.VANITIES[0]].button_pressed,
		"tapping the vanity recommendation selects the oak vanity for placement")

	town._build_action("Done")
	town._update_town_prompt(0.0)
	prompt.pressed.emit()
	check(town.building and town.located_site == project.location,
		"the same hint reopens the home in Build after Done")
	town._build_action("Done")

	residence.service_slots[Facilities.WASHER] = [{"at":at}]
	residence.service_slots[Facilities.WARDROBE] = [{"at":at}]
	residence.slots[Facilities.VANITY] = vanity
	town._refresh_mayor_projects()
	household = town.mayor_projects.filter(func(project): return project.type.begins_with(prefix))
	tasks = household.map(func(project): return project.type.trim_prefix(prefix))
	check("dryer" in tasks and "washer" not in tasks and "wardrobe" not in tasks and "vanity" not in tasks,
		"reachable fixtures clear resolved hints and advance the laundry setup: " + str(tasks))
	town.mayor_alternate = prefix + "dryer"
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	prompt.pressed.emit()
	check(town.building and town.category == "Appliances" and editor.tool == Facilities.DRYER,
		"the dryer recommendation selects the dryer for placement")
	town._build_action("Done")

	home.facility_jobs[patient.resident_id] = "test-job"
	town.mayor_alternate = ""
	home.laundry_piles.clear()
	home.laundry_baskets.clear()
	routine.skincare_stored = 0
	home.change_friendship(patient,doctor,-4)
	for member in town.residents:
		var member_routine = home.routines[member]
		var room = member_routine.residence_room()
		var property_id: String = home.recycling.property_ids[room]
		var bed_at: Vector2i = room.beds[member_routine.bed_id].at
		home.recycling.buildings[property_id].bins = [{"at":editor.center(bed_at)}]
		room.service_slots[Facilities.LAUNDRY_BASKET] = [{"id":basket_id,"at":bed_at}]
	town._refresh_mayor_projects()
	town._update_town_prompt(0.0)
	check(banner.visible and prompt.text.begins_with("Build a library"),
		"a town with the immediate gaps covered still gets a new project: " + prompt.text)

	var cafe := editor.structure_template(Vector2i(-7,10),Facilities.CAFE,true,2)
	check(not cafe.is_empty() and home.assign_facility(cafe,patient,true) and home.facility_configured(cafe),
		"the café has the necessary fixtures, access and a barista: " + editor.status)
	if not cafe.is_empty() and home.facility_configured(cafe):
		home.pending_build_venue = cafe
		town._refresh_mayor_projects()
		var cafe_block: Dictionary = town.mayor_projects.filter(func(candidate): return candidate.type == "blocked:" + cafe).front()
		check(cafe_block.message.contains("out of food") and not cafe_block.message.contains("Build a grocery store"),
			"a grocer already in town is recognized as a possible supplier")
		editor.remove_structure(grocery,town._venue_pieces(grocery))
		town._refresh_mayor_projects()
		town._update_town_prompt(0.0)
		check(prompt.text.contains("Build a grocery store") and prompt.text.contains("café is out of food"),
			"missing café supply ranks above household hints and identifies what to build: " + prompt.text)
		check(town.mayor_projects.all(func(candidate): return candidate.type != "pending:" + cafe),
			"the blocked café has no duplicate first-visit prompt")
		var fridge: String = home.graph.structure_rooms[cafe].fridges.keys().front()
		home.set_food(fridge,2)
		town._refresh_mayor_projects()
		check(town.mayor_projects.all(func(candidate): return candidate.type != "blocked:" + cafe)
			and town.mayor_projects.back().type == "pending:" + cafe,
			"stock clears the supply blocker and the café’s first visit ranks below household work")

	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Town prompt checks: %d failure(s)" % failures)
	quit(int(failures > 0))
