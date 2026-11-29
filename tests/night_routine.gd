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
	var path := "user://night-test-%d" % OS.get_process_id()
	town.editor.path = path+".plots"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	var editor := town.editor
	var home := town.home
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-29,7)))
	editor.extend_road(editor.center(Vector2i(28,7)))
	editor.commit()
	var guest_house := editor.structure_template(Vector2i(9,1),Facilities.HOME)
	var tablet_house := editor.structure_template(Vector2i(15,1),Facilities.HOME)
	var grocery := editor.structure_template(Vector2i(21,1),Facilities.GROCERY)
	var restaurant := editor.structure_template(Vector2i(-6,1),Facilities.RESTAURANT)
	var arcade := editor.structure_template(Vector2i(-15,0),Facilities.ARCADE)
	var cinema := editor.structure_template(Vector2i(-23,1),Facilities.CINEMA)
	var chef_house := editor.structure_template(Vector2i(-29,1),Facilities.HOME)
	var layout := editor.pieces.duplicate()
	for x in range(1,7):
		for z in range(1,5):
			layout[Vector4i(0,x,z,0)] = ["Oak floor",0]
		layout[Vector4i(0,x,1,3)] = ["Wall",0]
		layout[Vector4i(0,x,5,3)] = ["Door" if x == 4 else "Wall",0]
	for z in range(1,5):
		for x in [1,7]:
			layout[Vector4i(0,x,z,2)] = ["Wall",0]
	layout[Vector4i(0,4,5,0)] = ["Path",0]
	var host_bed := editor.new_piece_id()
	var screen := Vector4i(0,2,4,1)
	layout[Vector4i(0,2,1,1)] = [Facilities.COUCH,0]
	layout[screen] = [Facilities.TV,2]
	layout[Vector4i(0,1,1,1)] = ["Bed",0,host_bed]
	layout[Vector4i(0,6,1,1)] = ["Fridge",0,editor.new_piece_id()]
	layout[Vector4i(0,1,4,1)] = [Facilities.BATHTUBS[0],0]
	layout[Vector4i(0,4,1,1)] = [Facilities.WASHER,0]
	layout[Vector4i(0,5,2,1)] = [Facilities.DRYER,0]
	editor.apply(layout)
	var host := town.residents[0]
	var guest := town.residents[1]
	var tablet_user := town.residents[2]
	var first = home.routines[host]
	var second = home.routines[guest]
	var third = home.routines[tablet_user]
	check(home.assign_bed(host,host_bed),"assign the host a bed beside the TV room")
	check(home.assign_bed(guest,home.graph.structure_rooms[guest_house].beds.keys()[0]),"assign the guest a separate home")
	check(home.assign_bed(tablet_user,home.graph.structure_rooms[tablet_house].beds.keys()[0]),"assign the third resident a home without a TV")
	check(home.assign_facility(grocery,host,true),"staff a grocery")
	town._create_resident(home.graph.structure_rooms[chef_house].beds.keys()[0],"Chef","ecc38e",0,0)
	var chef := town.residents.back() as CharacterBody3D
	var chef_routine = home.routines[chef]
	town.set_view(Town.View.TOWN)
	check(home.assign_facility(restaurant,chef,true) and home.assign_facility(cinema,guest,true),"staff the evening venues")
	var dining_fridge: String = home.graph.structure_rooms[restaurant].fridges.keys()[0]
	home.set_food(dining_fridge,home.CAPACITY)
	for routine in [first,second,third,chef_routine]:
		routine.cancel("Eat")
		routine.cancel("Sleep")
		routine.needs.Tiredness = 100.0
		routine.evening_outing_day = 0
	first.last_laundry_day = 0
	home.change_friendship(host,guest,home.MAX_HEARTS)
	host.position = editor.center(Vector2i(4,5))
	guest.position = editor.center(Vector2i(11,5))
	tablet_user.position = editor.center(Vector2i(17,5))
	chef.position = editor.center(Vector2i(-27,5))
	var store = home.graph.structure_rooms[grocery]
	check(home.grocery_ready(store),"grocery is open before six")
	second.buy(store.register_id,"Milk")
	home.game_time = home.CLOSING
	var evening_starts := {}
	for frame in 900:
		await physics_frame
		for routine in [first,second,third]:
			if routine.night_phase == home.TimeOfDay.EVENING and not evening_starts.has(routine):
				evening_starts[routine] = frame
		if host.sitting and guest.sitting and tablet_user.sitting:
			break
	check(evening_starts.values().size() == 3 and evening_starts.values().min() != evening_starts.values().max(),"residents stagger when they start their evening routines")
	check(not home.grocery_ready(store) and home.product_stock(store.register_id,"Milk") == home.GROCERY_STOCK and second.checkout_plot < 0,
		"closing cancels an in-progress shopping trip before checkout")
	check(first.message == "Watching TV" and second.message == "Watching TV with "+host.resident_name and host.sitting and guest.sitting,
		"friends from separate homes share the host’s TV")
	check(third.message == "Using an iPad in bed" and tablet_user.sitting and is_instance_valid(third.food),
		"a resident without a TV uses an iPad on their bed")
	check(not town.workplace_signs[grocery].needs_attention and not town.workplace_signs[grocery].sign.visible,
		"a scheduled closure does not raise a warning")
	check(home.can_visit(cinema,host) and home.can_visit(arcade,host) and home.can_visit(restaurant,guest),
		"the staffed restaurant and cinema and the arcade stay available after six")
	var home_fridge: String = first.residence_room().fridges.keys()[0]
	var portions := home.food_stock(home_fridge)
	first.needs.Hunger = 10.0
	for frame in 600:
		await physics_frame
		if home.food_stock(home_fridge) < portions:
			break
	check(home.food_stock(home_fridge) == portions-1 and first.visit_id.is_empty(),
		"a hungry resident gets a snack from their own stocked fridge after closing time")
	first.last_laundry_day = -1
	for frame in 1250:
		await physics_frame
		if first.last_laundry_day == 0:
			break
	check(first.last_laundry_day == 0,"residents complete laundry at home in the evening")
	portions = home.food_stock(dining_fridge)
	var guest_fridge: String = second.residence_room().fridges.keys()[0]
	home.set_food(guest_fridge,0)
	second.needs.Hunger = 8.0
	var finished_tired_dinner := false
	for frame in 1700:
		await physics_frame
		if second.visit_id == restaurant and second.timer > 0.0:
			second.needs.Tiredness = 12.0
			finished_tired_dinner = true
		if home.food_stock(dining_fridge) < portions and second.needs.Hunger > 80.0:
			break
	check(finished_tired_dinner and home.food_stock(dining_fridge) < portions and second.needs.Hunger > 80.0,
		"a tired diner finishes an evening meal when there is time before midnight")
	for frame in 900:
		await physics_frame
		if second.message == "Sleeping in bed":
			break
	check(home.time_of_day() == home.TimeOfDay.EVENING and second.evening_host == null and second.message == "Sleeping in bed"
		and home.location_at(guest.position) == home.bed_plot(second.bed_id),
		"a tired guest leaves early and goes to sleep in their own bed")
	second.needs.Tiredness = 95.0
	await physics_frame
	await physics_frame
	check(second.message == "Sleeping in bed" and not second.available_to_chat(),"the guest stays asleep and unavailable for visits even after recovering energy")
	third.needs.Tiredness = 100.0
	first.needs.Tiredness = 100.0
	first.needs.Hunger = 55.0
	second.needs.Hunger = 95.0
	second.needs.Hygiene = 55.0
	third.needs.Hunger = 95.0
	third.needs.Hygiene = 95.0
	home.game_time = home.DAY-.01
	await physics_frame
	await physics_frame
	check(not guest.sitting and second.evening_host == null and not editor.nodes[screen].get_meta("screening",false),
		"midnight ends the visit and stops the TV")
	check(not home.facility_ready(restaurant) and not home.facility_ready(cinema) and not home.facility_ready(arcade),
		"evening venues close at midnight")
	var slept := false
	var frames := 1
	while not home.services_open() and frames < 500:
		await physics_frame
		frames += 1
		if second.message == "Sleeping in bed" and home.location_at(guest.position) == home.bed_plot(second.bed_id):
			slept = true
	check(slept,"the visitor returns to their own home and sleeps before morning")
	check(frames in range(478,483) and floori(home.game_time/home.DAY) == 1 and home.grocery_ready(store),
		"the clock takes eight seconds to reach 08:00 on the next day and services reopen")
	check(guest.visual.rotation.x > -1.0 and "Sleep" not in second.queue,"residents wake when the new day starts")
	var morning_starts := {}
	var morning_activities := {}
	var breakfast_stock := home.food_stock(home_fridge)
	for frame in 1000:
		await physics_frame
		for routine in [first,second,third]:
			if routine.morning_day == 1 and not morning_starts.has(routine):
				morning_starts[routine] = frame
			if routine.timer > 0.0 and routine.message in ["Eating breakfast","Soaking in the bathtub","Getting dressed"]:
				morning_activities[routine] = routine.message
		if morning_activities.size() == 3 and home.food_stock(home_fridge) < breakfast_stock:
			break
	check(morning_starts.size() == 3 and morning_starts.values().min() != morning_starts.values().max(),
		"morning start times vary by resident")
	check(morning_activities.get(first) == "Eating breakfast" and home.food_stock(home_fridge) == breakfast_stock-1
		and morning_activities.get(second) == "Soaking in the bathtub" and morning_activities.get(third) == "Getting dressed",
		"residents eat breakfast, wash or dress according to their needs")
	home.game_time = home.CLOSING-1.0
	home.advance_clock(31.0)
	check(is_equal_approx(home.game_time,20.0*home.HOUR),"the evening clock runs four times faster than daytime")
	home.game_time = home.DAY*2+home.CLOSING+33.0*home.EVENING_RATE
	while first.schedule_offset(3) == 0:
		home.game_time += home.DAY
	for routine in [first,second]:
		for action: String in routine.queue.duplicate():
			routine.cancel(action)
		routine.relocate(editor.center(Vector2i(-12,5)))
		routine.next_outing.clear()
		routine.last_laundry_day = floori(home.game_time/home.DAY)
		for need: String in routine.needs:
			routine.needs[need] = 90.0
	first.choose_activity()
	check(first.visit_id == arcade and first.outing_partner == guest and first.evening_outing_day == second.evening_outing_day,
		"healthy friends can choose an arcade outing even with high fun and friendship")
	if not first.queue.is_empty():
		first.cancel(first.queue[0])
	home.game_time = floorf(home.game_time/home.DAY)*home.DAY+home.DAY-15.0*home.EVENING_RATE
	first.relocate(editor.center(Vector2i(-12,5)))
	var near_allowed := not home.visit_slot(arcade,host).is_empty()
	first.relocate(editor.center(Vector2i(27,5)))
	check(near_allowed and home.can_visit(arcade,host) and home.past_last_call(arcade,host) and not first.visit_facility(arcade),
		"last call considers the route while the venue is still open")
	check(town._open_facility(arcade,host) and town.hud.facility_visit.disabled and "midnight" in town.hud.facility_visit.tooltip_text,
		"the venue panel explains why it is too late to send the selected resident")
	town.free()
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Night routine failures: ",failures)
	quit(failures)
