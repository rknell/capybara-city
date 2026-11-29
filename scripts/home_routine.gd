extends RefCounted

const Resident = preload("res://scripts/resident.gd")
const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const FacilityArt = preload("res://scripts/facility_art.gd")
const Playground = preload("res://scripts/playground_art.gd")
const DoctorExam = preload("res://scripts/doctor_exam.gd")
const SkinCare = preload("res://scripts/skin_care.gd")
const Kitchen = preload("res://scripts/kitchen_art.gd")
const HomeArt = preload("res://scripts/home_art.gd")
const DECAY := {"Hunger":1.15,"Tiredness":.64,"Boredom":.53,"Friendship":.46,"Hygiene":.41,"Fitness":.30,"Health":.23,"Beauty":.27,"Skin care":.34}
const ACTIVITIES := {"Hunger":"Eat","Tiredness":"Sleep","Boredom":"Play","Friendship":"Chat","Hygiene":"Wash"}
const ACTIVITY_SECONDS := {"Eat":2.8,"Sleep":4.0,"Play":3.2,"Chat":4.4,"Wash":2.7,"Exercise":4.0,"Water plant":2.0}
const BED_UNREACHABLE := "Can’t reach their bed."
const FACILITY_SECONDS := 4.0
const DOCTOR_SIT_SECONDS := .4
const TOY_PLAY_SECONDS := 2.0
const COFFEE_REST := Vector3(.27,.60,.44)
const CAKE_REST := Vector3(-.27,.58,.44)
const COOK := "Use kitchen appliance"
const LAUNDRY := "Laundry"
const PUT_AWAY := "Put away floor laundry"
const DRESS := "Get dressed"
const MORNING_WINDOW := 18.0
enum LaundryStep { WASH, DRY, FOLD, STORE }
const LAUNDRY_TIMES := [3.5,3.0,2.0,1.4]
const PICKUP_SECONDS := 1.05
const WARDROBE_SECONDS := 4.4
const LAUNDRY_WALK := ["Taking laundry to the washer","Taking laundry to the dryer","Finding a place to fold","Taking clothes to the wardrobe"]
const LAUNDRY_WORK := ["Washing clothes","Drying clothes","Folding clothes","Putting clothes away"]
const HELD_CLOTHES := Vector3(0,.56,.43)
var laundry_step := LaundryStep.WASH
var last_laundry_day := -1
var floor_laundry_carried := false
var held_shirt: Node3D
const SNACK_SECONDS := 1.3
const SNACK_LIMIT := 85.0
var kitchen: Kitchen
var cook_slot := {}
var cooked_dish := ""
var next_appliance := 0
const SHOPPING := "Buy: "
var checkout_plot := -1
var shopping_step := 0
var trolley: Node3D
var refill_product := ""
var grocery_bag: Node3D
const REFILL := "Refill fridge:"
const VISIT := "Visit stand:"
const TAKEAWAY := "Eat takeaway"
const BOBA_WALK := "Walk with boba"
const BOBA_SECONDS := 10.0
var boba_remaining := 0.0
var work_id := ""
var stand_visit := ""
const FACILITY := "Visit facility:"
const LEAVE_MAKEUP := "Leave makeup shop:"
var visit_id := ""
var outing_partner: CharacterBody3D
var outing_arrived := false
var picnic_grill := {}
var carried_meal := ""
var next_outing := {}
var doctor_wait := -1.0
var waiting_toys: Node3D
var exam: DoctorExam
var skin_care: SkinCare
var bath_steam: CPUParticles3D
var service_call := ""
var drinks_collected := false
var restock_register := -1
var restock_fixture := ""
var stocking_time := 0.0
var restock_retry := 0.0
var farm_task := {}
var farm_crate: Node3D
var investigating_crime := false
var investigation_time := 0.0
var duty_retry := 0.0
var last_class_day := -1

var home: Node
var bed_id := ""
var resident: CharacterBody3D
var needs := {"Hunger":78.0,"Tiredness":86.0,"Boredom":92.0,"Friendship":89.0,"Hygiene":87.0,"Fitness":87.0,"Health":93.0,"Beauty":90.0,"Skin care":90.0}
var queue: Array[String] = []
var waypoints: Array[Vector3] = []
var slot := {}
var timer := 0.0
var direct_fixture: Node3D
var direct_only := false
var manual_seat: Node3D
var retry := 0.0
var message := "Free time"
var activity_error := ""
var activity_history: Array[Dictionary] = []
var activity_revision := 0
var previous_needs := {}
var decision_blockers: Array[String] = []
var food: Node3D
var takeaway_bite: Node3D
var using_fridge := ""
var meal_seat := {}
var groceries := false
var chat_partner: CharacterBody3D
var nearby_chat := false
var chat_preview := false
var chat_yaw := 0.0
var chat_original_position := Vector3.ZERO
var chat_remaining := 0.0
var chat_wait := 0.0
var at_chat_spot := false
var chat_tone := ""
var chat_line_index := 0
var chat_response := ""
var chat_destination = null
var chat_bench: Node3D
var bench_index := 0
var next_bench_visit := 0.0
var social_cooldown := 9.0
var being_carried := false
var evening_host: CharacterBody3D
var night_phase := 0
var night_arrived := false
var night_walk_speed := 1.0
var bedtime_day := -1
var morning_day := -1
var morning_action := ""
var evening_outing_day := -1

func _init(household: Node, candidate: CharacterBody3D) -> void:
	home = household
	resident = candidate
	needs["Hunger"] -= (absi(hash(candidate.resident_name)) % 7) * 2

static func refill_action(id: String) -> String:
	return REFILL + id

func snapshot() -> Dictionary:
	var saved_queue := queue.duplicate()
	if direct_only:
		saved_queue.pop_front()
	if chat_bench != null:
		saved_queue.erase("Chat")
	if outing_partner != null or visit_id in [Facilities.TREE_POSE,Facilities.PASTRIES]:
		saved_queue.erase(FACILITY+visit_id)
	return {
		"needs": needs.duplicate(),
		"activity_history": activity_history.duplicate(true),
		"class_day":last_class_day,
		"laundry_day":last_laundry_day,
		"bedtime_day":bedtime_day,
		"morning_day":morning_day,
		"morning_action":morning_action if not queue.is_empty() and queue[0] == morning_action else "",
		"evening_outing_day":evening_outing_day,
		"laundry_step":laundry_step,
		"boba_remaining":boba_remaining,
		"blush":resident.has_blush,
		"clinic_sticker":resident.clinic_sticker,
		"queue": saved_queue,
		"position": resident.sit_anchor if resident.sitting else resident.position,
		"groceries": groceries,
		"refill_trip": [checkout_plot,shopping_step,refill_product] if not refill_product.is_empty() else [],
		"chat_partner": chat_partner.resident_id if chat_partner != null and chat_bench == null else "",
		"chat_tone": chat_tone,
		"chat_line_index": chat_line_index,
		"nearby_chat": nearby_chat,
		"chat_remaining": chat_remaining,
		"chat_destination": chat_destination if chat_bench == null else null,
	}

func restore(state: Dictionary, residents_by_id: Dictionary) -> void:
	if state.get("blush",false) == true:
		resident.apply_blush()
	var sticker = state.get("clinic_sticker",0)
	if sticker is int:
		resident.set_clinic_sticker(sticker)
	var day = state.get("class_day",-1)
	if day is int:
		last_class_day = day
	var laundry_day = state.get("laundry_day",-1)
	if laundry_day is int:
		last_laundry_day = laundry_day
	var saved_bedtime = state.get("bedtime_day",-1)
	if saved_bedtime is int:
		bedtime_day = saved_bedtime
	var saved_morning = state.get("morning_day",-1)
	if saved_morning is int:
		morning_day = saved_morning
	var saved_outing = state.get("evening_outing_day",-1)
	if saved_outing is int:
		evening_outing_day = saved_outing
	var step = state.get("laundry_step")
	if step is int and step >= LaundryStep.WASH and step <= LaundryStep.STORE:
		laundry_step = step
	var saved_needs = state.get("needs")
	if saved_needs is Dictionary:
		for need: String in needs:
			var value = saved_needs.get(need)
			if (value is float or value is int) and is_finite(float(value)):
				needs[need] = clampf(value,0.0,100.0)
	var saved_history = state.get("activity_history",[])
	if saved_history is Array:
		var last_time := -1.0
		for entry in saved_history:
			if not entry is Dictionary:
				continue
			var at = entry.get("at")
			if not (at is float or at is int) or not is_finite(at) or at < 0 or at < last_time or at > home.game_time:
				continue
			if not entry.get("activity") is String or not entry.get("detail") is String or not entry.get("gains") is Dictionary:
				continue
			var gains := {}
			for need: String in needs:
				var value = entry.gains.get(need)
				if (value is float or value is int) and is_finite(value) and value > 0:
					gains[need] = float(value)
			activity_history.append({"at": at, "activity": entry.activity, "detail": entry.detail, "gains": gains})
			last_time = at
	var at = state.get("position")
	if at is Vector3 and at.is_finite():
		resident.position = Vector3(at.x,home.editor.story_at(at.y)*home.editor.STORY_HEIGHT,at.z)
	var actions = state.get("queue")
	if actions is Array:
		for action in actions:
			if not action is String or action in queue:
				continue
			if action in ACTIVITIES.values() or action in [TAKEAWAY,BOBA_WALK,LAUNDRY,DRESS] or (action.begins_with(REFILL) and resident in home.refill_members(action.trim_prefix(REFILL))) or (action.begins_with(VISIT) and home.stands.has(action.trim_prefix(VISIT))):
				queue.append(action)
			elif action.begins_with(FACILITY):
				var id: String = action.trim_prefix(FACILITY)
				if home.facility_type(id) != Facilities.HOME_MEAL and home.can_visit(id,resident):
					queue.append(action)
			elif resident.has_blush and action.begins_with(LEAVE_MAKEUP) and home.facility_type(action.trim_prefix(LEAVE_MAKEUP)) == Facilities.MAKEUP:
				queue.append(action)
	var saved_morning_action = state.get("morning_action","")
	if saved_morning_action in ["Eat","Wash",DRESS] and not queue.is_empty() and queue[0] == saved_morning_action:
		morning_action = saved_morning_action
	var remaining_boba = state.get("boba_remaining",BOBA_SECONDS)
	if BOBA_WALK in queue and (remaining_boba is float or remaining_boba is int) and is_finite(float(remaining_boba)):
		boba_remaining = clampf(remaining_boba,.01,BOBA_SECONDS)
	var has_groceries = state.get("groceries",false)
	groceries = has_groceries is bool and has_groceries and not queue.is_empty() and queue[0].begins_with(REFILL)
	var trip = state.get("refill_trip",[])
	if not groceries and not queue.is_empty() and queue[0].begins_with(REFILL) and trip is Array and trip.size() == 3:
		if trip[0] is int and trip[0] >= 0 and trip[1] is int and trip[1] in [0,1,2,3] and trip[2] in home.PRODUCTS:
			checkout_plot = trip[0]
			shopping_step = trip[1]
			refill_product = trip[2]
			if shopping_step > 0:
				show_trolley()
	if groceries:
		show_grocery_bag()
	nearby_chat = state.get("nearby_chat",false) == true
	if nearby_chat or "Chat" in queue:
		chat_partner = residents_by_id.get(state.get("chat_partner"))
		if home.CHAT_LINES.has(state.get("chat_tone")):
			chat_tone = state.chat_tone
			var line_index = state.get("chat_line_index",0)
			if line_index is int and line_index >= 0 and line_index < home.CHAT_LINES[chat_tone].size():
				chat_line_index = line_index
			var remaining = state.get("chat_remaining",ACTIVITY_SECONDS["Chat"])
			if nearby_chat:
				chat_remaining = clampf(remaining,.01,ACTIVITY_SECONDS["Chat"]) if remaining is float and is_finite(remaining) else ACTIVITY_SECONDS["Chat"]
		var destination = state.get("chat_destination")
		if destination is Vector3 and destination.is_finite():
			chat_destination = destination

func record_activity() -> void:
	var now: float = home.game_time
	var activity := message
	if being_carried:
		activity = "Being carried"
	elif nearby_chat and is_instance_valid(chat_partner):
		activity = "Chatting with " + chat_partner.resident_name
	var detail := activity_error
	if activity == "Free time" and detail.is_empty():
		detail = "\n".join(decision_blockers)
	elif activity != "Free time":
		decision_blockers.clear()
	if not activity_history.is_empty() and now < activity_history.back().at:
		activity_history.clear()
	if activity_history.is_empty():
		activity_history.append({"at": now, "activity": activity, "detail": detail, "gains": {}})
		activity_revision += 1
	var previous: Dictionary = activity_history.back()
	# Completion can change the status and restore needs in the same tick.
	for need: String in needs:
		var value: float = needs[need]
		var gain: float = value - previous_needs.get(need,value)
		previous_needs[need] = value
		if gain <= 0.0:
			continue
		var recorded: float = previous.gains.get(need,0.0)
		previous.gains[need] = recorded + gain
		if floori(recorded) != floori(recorded + gain):
			activity_revision += 1
	if previous.activity != activity or previous.detail != detail:
		activity_history.append({"at": now, "activity": activity, "detail": detail, "gains": {}})
		activity_revision += 1
	var cutoff: float = now - home.DAY
	while activity_history.size() > 1 and activity_history[1].at <= cutoff:
		activity_history.pop_front()
		activity_revision += 1

func happiness() -> float:
	var total := 0.0
	for value: float in needs.values():
		total += value
	return total / needs.size()

func need_rates() -> Dictionary:
	var active := timer > 0 and not nearby_chat
	var action := queue[0] if active and not queue.is_empty() else ""
	var seconds: float = ACTIVITY_SECONDS.get("Eat" if action == TAKEAWAY else action,0.0)
	var recovered: Array = ["Fitness"] if action == "Exercise" else []
	if action == TAKEAWAY:
		recovered = ["Hunger"]
	if kitchen != null:
		recovered = ["Hunger"]
		seconds = Kitchen.SECONDS + (SNACK_SECONDS if action == COOK else 0.0)
	if active and not visit_id.is_empty() and picnic_grill.is_empty() and not slot.get("waiting",false):
		recovered = visit_needs(home.facility_type(visit_id))
		seconds = visit_seconds(home.facility_type(visit_id))
	var rates := {}
	var total := 0.0
	for need: String in needs:
		var rate: float = -DECAY[need]*(.25 if not work_id.is_empty() else 1.0) if needs[need] > 0 else 0.0
		if seconds > 0 and (ACTIVITIES.get(need) == action or need in recovered):
			rate = (100.0-needs[need])/seconds
			if kitchen != null and need == "Hunger":
				rate = (snack_fullness()-needs[need])/seconds
			elif action == "Eat" and need == "Hunger":
				rate = (meal_fullness()-needs[need])/seconds
		rates[need] = rate
		total += rate
	rates["Happiness"] = total / needs.size()
	return rates

static func visit_seconds(type: String) -> float:
	match type:
		Facilities.CINEMA,Facilities.MOVIE_NIGHT:
			return 10.0
		Facilities.FISHING,Facilities.RESTAURANT,Facilities.SUSHI,Facilities.PICNIC,Facilities.POTTERY,Facilities.SPRINGS:
			return 7.0
	return FACILITY_SECONDS

func visit_needs(type: String) -> Array:
	if type == Facilities.MOVIE_NIGHT:
		return []
	if type == Facilities.HOME_MEAL:
		return ["Hunger","Friendship"]
	if type == Facilities.PASTRIES:
		return ["Hunger","Friendship"] if outing_partner != null else ["Hunger"]
	if type == Facilities.BAKERY:
		return []
	if type in [Facilities.FISHING,Facilities.TREE_POSE]:
		return ["Boredom","Friendship"] if outing_partner != null else ["Boredom"]
	return Facilities.TYPES[type].needs

func issue() -> String:
	var housing_issue := bed_issue()
	if housing_issue.is_empty():
		return activity_error
	return housing_issue if activity_error.is_empty() or activity_error == BED_UNREACHABLE else housing_issue + "\n" + activity_error

func bed_issue() -> String:
	if bed_id.is_empty():
		return "No bed assigned."
	var residence = home.bed_plot(bed_id)
	if residence == null:
		return "Their assigned bed is missing."
	var access_issue: String = home.graph.room_access_issue(residence)
	if not access_issue.is_empty():
		return access_issue + "."
	if not residence.beds.has(bed_id):
		return BED_UNREACHABLE
	var home_issue: String = home.graph.room_problem(residence,Facilities.HOME,false)
	return home_issue + "." if not home_issue.is_empty() else ""

func move_in(bed: String) -> void:
	bed_id = bed
	request("Eat")
	request("Sleep")

func request(action: String) -> void:
	if action != "Chat" and chat_bench != null:
		resolve_chat(false)
	if outing_partner != null and action != FACILITY+visit_id:
		finish(false)
	if action not in queue:
		if night_phase == home.TimeOfDay.EVENING:
			stop_night()
		clear_farm_task()
		clear_store_restock()
		queue.append(action)
		if queue.size() == 1:
			plan()

func can_start_shopping() -> bool:
	return checkout_plot < 0 and not queue.any(func(action): return action.begins_with(REFILL))

func buy(plot: int, product: String) -> void:
	if not can_start_shopping():
		return
	checkout_plot = plot
	shopping_step = 0
	request(SHOPPING+product)

func has_trolley() -> bool:
	return is_instance_valid(trolley)

func toggle_trolley() -> void:
	if has_trolley():
		clear_shopping()
	else:
		show_trolley()

func show_trolley() -> void:
	if has_trolley():
		return
	trolley = Node3D.new()
	resident.visual.add_child(trolley)
	trolley.position = Vector3(0,0,.64)
	Art.box(trolley,Vector3(0,.24,.04),Vector3(.49,.24,.43),"b5c9bd")
	Art.box(trolley,Vector3(0,.39,-.21),Vector3(.45,.07,.08),"d78372")
	for side in [-1,1]:
		for depth in [-.13,.2]:
			Art.oval(trolley,Vector3(side*.18,.07,depth),Vector3(.09,.12,.12),"5e6e66")

func show_grocery_bag() -> void:
	grocery_bag = Node3D.new()
	resident.visual.add_child(grocery_bag)
	grocery_bag.position = Vector3(.26,.38,.34)
	Art.box(grocery_bag,Vector3.ZERO,Vector3(.22,.27,.19),"d7a36f")
	Art.box(grocery_bag,Vector3(0,.19,0),Vector3(.13,.04,.09),"b58455")

func clear_shopping() -> void:
	if has_trolley():
		trolley.queue_free()
		trolley = null
	checkout_plot = -1
	shopping_step = 0
	refill_product = ""

func start_delivery() -> void:
	clear_shopping()
	groceries = true
	show_grocery_bag()
	stop_using()
	plan()
	home.save_in = 0.0

func plan_shopping(product: String) -> bool:
	var location = home.store(checkout_plot)
	if location == null or not location.grocery_problem.is_empty() or (shopping_step < 3 and not home.grocery_ready(location)):
		return false
	if shopping_step < 3 and (home.product_stock(checkout_plot,product) <= 0 or (not location.structures.is_empty() and resident in home.workplace_staff(location.structures[0]))):
		return false
	var fixture: String = ["Trolley return","Fridge" if product in home.CHILLED else "Grocery shelf","Register","Trolley return"][shopping_step]
	var activity: String = ["Walking to the grocery · pick up trolley","Picking up "+product.to_lower(),"Heading to the register","Returning the trolley"][shopping_step]
	return route_to_slot(location.slots[fixture],activity)

func cancel(action: String) -> void:
	if night_phase != 0:
		if not queue.is_empty() and queue[0] == action and (action.begins_with(SHOPPING) or action.begins_with(REFILL)):
			clear_shopping()
			groceries = false
			if is_instance_valid(grocery_bag):
				grocery_bag.queue_free()
				grocery_bag = null
		queue.erase(action)
		return
	if action == "Chat" and chat_partner != null:
		resolve_chat(false)
		return
	if not queue.is_empty() and queue[0] == action:
		if action == LAUNDRY:
			laundry_step = LaundryStep.WASH
			last_laundry_day = floori(home.game_time/home.DAY)
		finish(false)
	else:
		queue.erase(action)

func reassign_bed(bed: String) -> void:
	stop_night()
	if home.facility_type(visit_id) == Facilities.HOME_MEAL:
		finish(false)
	bed_id = bed
	if not queue.is_empty() and queue[0] in [LAUNDRY,PUT_AWAY]:
		stop_using()
		plan()
	if not queue.is_empty() and queue[0] == "Wash" and slot not in home_bathtub_slots():
		finish(false)
	if not queue.is_empty() and queue[0] == "Sleep":
		stop_using()
		plan()
	elif not bed.is_empty():
		request("Sleep")

func refresh() -> void:
	if night_phase != 0:
		stop_night()
		return
	clear_farm_task()
	clear_store_restock()
	if not queue.is_empty() and queue[0] in [LAUNDRY,PUT_AWAY]:
		stop_using()
		plan()
		return
	if chat_bench != null:
		resolve_chat(false)
		return
	if not cook_slot.is_empty() and not using_fridge.is_empty():
		var room = home.graph.fixture_rooms.get(slot.key)
		if (room == null or home.fridge_slot(using_fridge).get("key") != slot.key
			or cook_slot not in room.kitchen_slots or (kitchen != null and kitchen.appliance.is_queued_for_deletion())
			or (kitchen == null and not route_to(home.editor.center(cook_slot.at),message))):
			finish(false)
		return
	if not meal_seat.is_empty():
		var room = home.graph.fixture_rooms.get(slot.key)
		var kind: String = home.editor.pieces.get(meal_seat.key,[""])[0]
		var fridge: Dictionary = home.fridge_slot(using_fridge)
		if room != null and fridge.get("key") == slot.key and meal_seat in room.service_slots.get(kind,[]):
			if timer > 0 or route_to(home.editor.center(meal_seat.at),message):
				return
		if direct_fixture != null:
			finish(false)
		else:
			stop_using()
			plan()
		return
	if manual_seat != null:
		if manual_seat.is_queued_for_deletion() or home.editor.occupied_cells.has(home.editor.cell_at(resident.sit_anchor)):
			stand_up()
		return
	if direct_fixture != null:
		if (direct_fixture.is_queued_for_deletion() or home.editor.occupied_cells.has(slot.at) or not home.graph.edge(slot.at,slot.face).is_empty()
			or (queue[0] == "Wash" and slot not in home_bathtub_slots())):
			finish(false)
		return
	if outing_partner != null or visit_id in [Facilities.TREE_POSE,Facilities.PASTRIES] or home.facility_type(visit_id) in Facilities.LEISURE_VENUES or (timer > 0 and home.has_last_call(visit_id)):
		if not picnic_grill.is_empty():
			var room = home.graph.structure_rooms.get(visit_id)
			if room == null or picnic_grill not in room.service_slots.get("Barbecue",[]):
				finish(false)
				return
		if slot not in home.visit_options(visit_id,resident,false,slot.get("activity",""),false) or (timer <= 0 and not outing_arrived and not route_to(home.editor.center(picnic_grill.get("at",slot.at)),message)):
			finish(false)
		elif visit_id == Facilities.MOVIE_NIGHT and timer > 0:
			home.editor.FacilityArt.play_movie(home.editor.nodes[slot.screen],timer)
		return
	if not visit_id.is_empty():
		stop_using()
		plan()
		return
	if not work_id.is_empty():
		waypoints.clear()
		investigation_time = 0.0
		duty_retry = 0.0
		return
	if queue.is_empty():
		return
	if queue[0] == TAKEAWAY:
		stop_using()
		plan()
		return
	if queue[0] == BOBA_WALK:
		plan()
		return
	if queue[0] == "Wash" and timer > 0 and not slot.is_empty():
		if slot in home_bathtub_slots():
			var tub: Node3D = home.editor.nodes[slot.key]
			if not is_instance_valid(bath_steam) or bath_steam.get_parent() != tub:
				bath_steam = HomeArt.start_bath_steam(tub)
			return
	elif stand_visit.is_empty() and timer > 0 and (slot.is_empty() or home.editor.pieces.has(slot.key)):
		var item: Array = home.editor.pieces.get(slot.get("key"),[])
		if slot.is_empty() or (item.size() == 3 and item[2] == slot.id):
			return
	stop_using()
	plan()

func choose_activity() -> void:
	var evening: bool = home.time_of_day() == home.TimeOfDay.EVENING
	var relaxing: bool = night_phase == home.TimeOfDay.EVENING
	if night_phase == home.TimeOfDay.OVERNIGHT or being_carried or nearby_chat or chat_preview or restock_register >= 0 or resident == home.controlled:
		return
	if morning_pending():
		return
	if evening and wants_bedtime():
		return
	if not work_id.is_empty() or not queue.is_empty() or not farm_task.is_empty() or retry > 0 or (resident.sitting and not relaxing):
		return
	decision_blockers.clear()
	if resident.is_child and last_class_day != floori(home.game_time/home.DAY):
		for id: String in home.graph.structure_types:
			if home.facility_type(id) == Facilities.SCHOOL and not home.visit_slot(id,resident).is_empty() and visit_facility(id):
				return
	if home.wants_blush(resident):
		var makeup_shop: String = home.preferred_makeup_shop(resident)
		if not makeup_shop.is_empty() and visit_facility(makeup_shop):
			return
	if home.leisure.count(resident,"pastries") > 0:
		if home.start_friendly_visit(self,Facilities.PASTRIES):
			return
		var seat: Dictionary = home.visit_slot(Facilities.PASTRIES,resident)
		if not seat.is_empty() and needs.Hunger < 60.0:
			start_outing(Facilities.PASTRIES,seat)
			return
	var lowest := 36.0
	var action := ""
	var chosen_need := ""
	var residence := residence_room()
	var stocked_fridge: bool = evening and needs.Hunger < 55.0 and has_stocked_home_fridge()
	for need: String in needs:
		if needs[need] >= lowest:
			continue
		var venue := "" if need == "Hunger" and stocked_fridge else best_facility(need)
		if not venue.is_empty():
			lowest = needs[need]
			action = FACILITY+venue
			chosen_need = need
			continue
		if not ACTIVITIES.has(need):
			decision_blockers.append("No available activity for " + need.to_lower() + ".")
			continue
		if need == "Hunger" and not home.has_meal(resident):
			decision_blockers.append("No reachable meal available.")
			continue
		if need == "Hygiene" and home_bathtub_slots().is_empty():
			decision_blockers.append("No reachable bathtub at home.")
			continue
		if need == "Boredom" and evening and residence != null:
			continue
		if need == "Friendship" and not home.routines.values().any(func(other): return other.can_chat_with(self)):
			decision_blockers.append("No one available to chat.")
			continue
		lowest = needs[need]
		action = ACTIVITIES[need]
		chosen_need = need
	if chosen_need == "Hunger" and not stocked_fridge:
		if (residence == null or residence.kitchen_slots.is_empty()) and home.game_time >= next_outing.get(Facilities.HOME_MEAL,0.0):
			if home.start_friendly_visit(self,home.home_meal_id(resident)):
				return
	if action == "Chat":
		if home.find_social_chat(self,false):
			return
		decision_blockers.append("Couldn’t arrange a chat.")
	elif not action.is_empty():
		if action.begins_with(FACILITY):
			var id := action.trim_prefix(FACILITY)
			var type: String = home.facility_type(id)
			if (type in Facilities.MEAL_VENUES + Facilities.LEISURE_VENUES or type == Facilities.CINEMA) and home.start_friendly_visit(self,id):
				return
		request(action)
		if not queue.is_empty():
			return
	if waypoints.is_empty() and plan_farm_task():
		return
	if not action.is_empty():
		return
	if evening and home.seconds_since_closing() < schedule_offset(11):
		return
	if evening and needs.Hunger < 55.0:
		if stocked_fridge:
			request("Eat")
			return
		var dinner := best_facility("Hunger")
		if not dinner.is_empty() and visit_facility(dinner):
			return
	if plan_floor_laundry():
		queue.append(PUT_AWAY)
	elif last_laundry_day != floori(home.game_time/home.DAY) and can_do_laundry():
		request(LAUNDRY)
	elif evening:
		try_evening_outing()
	elif not home.find_friendly_outing(self):
		home.find_bench_meet(self)

func schedule_offset(span: int) -> int:
	return posmod(hash([resident.resident_id,floori(home.game_time/home.DAY)]),span)

func ready_for_evening_outing() -> bool:
	return evening_outing_day != floori(home.game_time/home.DAY) and needs.Tiredness >= 62.0 and minf(needs.Hunger,needs.Hygiene) >= 45.0

func try_evening_outing() -> void:
	if not ready_for_evening_outing() or schedule_offset(3) == 0 or home.seconds_since_closing() < 12.0+schedule_offset(21):
		return
	var activities := [Facilities.ARCADE,Facilities.CINEMA]
	for offset in activities.size():
		var preferred: String = activities[(schedule_offset(2)+offset)%activities.size()]
		if home.game_time < next_outing.get(preferred,0.0):
			continue
		for id: String in home.graph.structure_types:
			if home.facility_type(id) == preferred and home.start_friendly_visit(self,id,{},true):
				evening_outing_day = floori(home.game_time/home.DAY)
				home.routines[outing_partner].evening_outing_day = evening_outing_day
				home.save_in = 0.0
				return

func has_stocked_home_fridge() -> bool:
	var residence := residence_room()
	if residence == null:
		return false
	var origin: Vector3 = resident.sit_anchor if resident.sitting else resident.position
	return residence.fridges.keys().any(func(id):
		return home.food_stock(id) > 0 and not route_between(origin,home.editor.center(residence.fridges[id].at)).is_empty())

func available_to_chat() -> bool:
	return (night_phase != home.TimeOfDay.OVERNIGHT and can_chat_in_place() and not chat_preview and work_id.is_empty() and queue.is_empty()
		and retry <= 0 and (not resident.sitting or night_phase == home.TimeOfDay.EVENING) and not groceries and checkout_plot < 0 and restock_register < 0
		and not morning_pending() and (home.time_of_day() != home.TimeOfDay.EVENING or not wants_bedtime()))

func wants_bedtime() -> bool:
	return (night_phase == home.TimeOfDay.OVERNIGHT or needs.Tiredness < 36.0
		or bedtime_day == floori(home.game_time/home.DAY) or (not queue.is_empty() and queue[0] == "Sleep"))

func can_finish_before_bed() -> bool:
	if timer <= 0.0 or timer+.25 > home.seconds_until_midnight() or queue.is_empty():
		return false
	return queue[0] in ["Eat",TAKEAWAY] or home.facility_type(visit_id) in [Facilities.RESTAURANT,Facilities.HOME_MEAL,Facilities.CINEMA,Facilities.MOVIE_NIGHT]

func morning_pending() -> bool:
	var day := floori(home.game_time/home.DAY)
	var since_waking: float = fposmod(home.game_time,home.DAY)-home.MORNING
	return day > 0 and morning_day != day and since_waking >= 0.0 and since_waking < MORNING_WINDOW and not bed_id.is_empty()

func morning_busy() -> bool:
	return morning_pending() or (not morning_action.is_empty() and not queue.is_empty() and queue[0] == morning_action)

func begin_morning() -> void:
	morning_day = floori(home.game_time/home.DAY)
	var residence := residence_room()
	if residence != null and residence.beds.has(bed_id) and not groceries and shopping_step < 3:
		morning_action = DRESS
		if needs.Hunger < 75.0 and has_stocked_home_fridge():
			morning_action = "Eat"
		elif needs.Hygiene < 75.0 and not home_bathtub_slots().is_empty():
			morning_action = "Wash"
		queue.erase(morning_action)
		queue.push_front(morning_action)
	plan()
	home.save_in = 0.0

func can_chat_with(other: RefCounted) -> bool:
	return self != other and resident != home.controlled and available_to_chat()

func can_chat_in_place() -> bool:
	return night_phase != home.TimeOfDay.OVERNIGHT and not being_carried and chat_partner == null and outing_partner == null and farm_task.is_empty()

func face_chat_partner(toward: Vector3, visual_offset: Vector3) -> void:
	chat_yaw = resident.visual.rotation.y
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	# Keep fixture use and walking routes anchored at the original position.
	chat_original_position = resident.visual.position
	resident.visual.position += visual_offset
	resident.velocity = Vector3.ZERO

func begin_nearby_chat(partner: CharacterBody3D, tone: String) -> void:
	nearby_chat = true
	chat_partner = partner
	chat_tone = tone
	if not tone.is_empty():
		chat_line_index = randi_range(0,home.CHAT_LINES[tone].size()-1)
		chat_response = ""
		chat_remaining = ACTIVITY_SECONDS["Chat"]
	social_cooldown = maxf(25.0,social_cooldown)

func prepare_chat(partner: CharacterBody3D, destination: Vector3, bench: Node3D, seat: int, tone: String) -> void:
	chat_partner = partner
	chat_destination = destination
	chat_bench = bench
	bench_index = seat
	chat_tone = tone
	if not tone.is_empty():
		chat_line_index = randi_range(0,home.CHAT_LINES[tone].size()-1)
		chat_response = ""
	request("Chat")

func chat_exchange() -> Array:
	return home.CHAT_LINES[chat_tone][chat_line_index]

func resolve_chat(completed: bool) -> void:
	var partner = home.routines.get(chat_partner)
	if partner != null and partner.chat_partner == resident:
		if completed and chat_bench == null:
			if not chat_tone.is_empty():
				home.record_conversation(self,partner)
			elif not partner.chat_tone.is_empty():
				home.record_conversation(partner,self)
		partner.end_chat(completed)
	end_chat(completed)
	home.save_in = 0.0

func end_chat(completed: bool) -> void:
	var active := not queue.is_empty() and queue[0] == "Chat"
	if completed:
		needs["Friendship"] = 100.0
		if chat_bench != null:
			needs["Boredom"] = 100.0
	elif not chat_tone.is_empty():
		chat_response = "The chat was interrupted. You can try again."
	if chat_bench != null:
		resident.stand()
	if nearby_chat:
		resident.visual.rotation.y = chat_yaw
		resident.visual.position = Vector3(chat_original_position.x,resident.visual.position.y,chat_original_position.z)
	nearby_chat = false
	chat_remaining = 0.0
	chat_bench = null
	chat_partner = null
	chat_destination = null
	chat_tone = ""
	chat_line_index = 0
	at_chat_spot = false
	queue.erase("Chat")
	if active:
		stop_using()
		plan()

func start_outing(id: String, target: Dictionary, partner: CharacterBody3D = null) -> void:
	stop_night()
	outing_partner = partner
	outing_arrived = false
	visit_id = id
	queue.push_front(FACILITY+id)
	var type: String = home.facility_type(id)
	var activity: String = {Facilities.FISHING:"Going fishing",Facilities.TREE_POSE:"Heading to the Christmas tree",
		Facilities.HOME_MEAL:"Heading to a home meal"}.get(type,"Going to " + type.to_lower())
	if partner != null:
		activity += " with " + partner.resident_name
	route_to_visit(target,activity)

func use_leisure_fixture(id: String, target: Dictionary) -> void:
	if not available_to_chat():
		return
	var type: String = home.facility_type(id)
	if (type != Facilities.LIBRARY or target.activity != "Bookshelf") and home.start_friendly_visit(self,id,target):
		return
	start_outing(id,target)

func visit_facility(id: String) -> bool:
	var action := FACILITY+id
	if queue.has(action) or not home.can_visit(id,resident):
		return false
	if home.has_last_call(id) and (wants_bedtime() and resident != home.controlled or home.visit_slot(id,resident).is_empty()):
		return false
	if available_to_chat() and (home.facility_type(id) in Facilities.MEAL_VENUES or home.facility_type(id) in Facilities.LEISURE_VENUES + [Facilities.CINEMA]) and home.start_friendly_visit(self,id):
		return true
	request(action)
	return action in queue

func best_facility(need: String) -> String:
	var nearest := INF
	var choice := ""
	for id: String in home.graph.structure_types:
		var type: String = home.facility_type(id)
		var data: Dictionary = Facilities.TYPES[type]
		if need not in data.get("needs",[]):
			continue
		if type == Facilities.MAKEUP:
			return home.preferred_makeup_shop(resident)
		var target: Dictionary = home.visit_slot(id,resident,type == "Doctor")
		if target.is_empty():
			continue
		var distance := resident.position.distance_squared_to(home.editor.center(target.at))
		if distance < nearest:
			nearest = distance
			choice = id
	return choice

func plan_facility(id: String) -> void:
	var type: String = home.facility_type(id)
	visit_id = id
	if not home.can_visit(id,resident):
		finish(false)
		return
	var target: Dictionary = home.visit_slot(id,resident,type == "Doctor")
	if type == "Doctor":
		if target.is_empty() or not route_to_slot(target,"Going to the doctor"):
			finish(false)
	elif not target.is_empty():
		route_to_visit(target,"Going fishing" if type == Facilities.FISHING else "Going to " + type.to_lower())
	elif home.has_last_call(id):
		finish(false)
		message = "No time for a visit before midnight"
	else:
		if type == Facilities.MAKEUP:
			var waiting: Dictionary = home.makeup_wait_slot(id,resident)
			if not waiting.is_empty() and route_to_slot(waiting,"Waiting for the salon chair"):
				return
		retry = 1.0
		message = "Waiting for a free spot · " + type

func route_to_visit(target: Dictionary, activity: String) -> void:
	if home.facility_type(visit_id) == Facilities.PICNIC:
		var room = home.graph.structure_rooms[visit_id]
		for grill: Dictionary in room.service_slots.get("Barbecue",[]):
			if home.routines.values().any(func(routine): return routine != self and routine.picnic_grill.get("at") == grill.at):
				continue
			if route_to(home.editor.center(grill.at),"Walking to the barbecue"):
				slot = target
				picnic_grill = grill
				return
	route_to_slot(target,activity)

func begin_facility_visit() -> void:
	var type: String = home.facility_type(visit_id)
	var action: String = {Facilities.PASTRIES:"Sharing pastries",Facilities.FISHING:"Fishing",Facilities.TREE_POSE:"Posing by the tree",
		Facilities.MOVIE_NIGHT:"Watching a movie",Facilities.HOME_MEAL:"Eating at home"}.get(type,Facilities.TYPES.get(type,{}).get("activity",""))
	if type in Facilities.LEISURE_VENUES + [Facilities.PASTRIES]:
		action = home.leisure.action(type,slot,resident)
	if outing_partner != null:
		action += " with " + outing_partner.resident_name
	if slot.get("waiting",false):
		timer = 1.0
		message = "Waiting for the salon chair"
		return
	var item: String = home.editor.pieces[slot.key][0]
	var facing: Vector3 = home.editor.center(slot.face)-resident.position
	if slot.has("chair"):
		facing = home.editor.center(slot.face)-home.editor.nodes[slot.chair].position
	if item != "Waiting chair":
		resident.visual.rotation.y = atan2(facing.x,facing.z)
	message = action
	timer = visit_seconds(type)
	if type == Facilities.PLAYGROUND:
		resident.sit(resident.position)
		pose_playground(0.0)
		return
	if type == Facilities.MOVIE_NIGHT:
		var couch: Node3D = home.editor.nodes[slot.key]
		var screen: Node3D = home.editor.nodes[slot.screen]
		resident.sit(home.bench_seat(couch,slot.index) + Vector3.UP*.075)
		var toward := screen.position-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
		home.editor.FacilityArt.play_movie(screen,timer)
		food = Art.box(resident.visual,Vector3(.17,.49,.31),Vector3(.153,.16,.14),"cc7976")
		for offset in [-.30,0,.30]:
			Art.oval(food,Vector3(offset,.55,0),Vector3(.40,.42,.45),"f8e4b8")
		return
	if type in [Facilities.PASTRIES,Facilities.PICNIC]:
		if slot.has("bench_index"):
			var bench: Node3D = home.editor.nodes[slot.key]
			resident.sit(home.bench_seat(bench,slot.bench_index))
			resident.visual.rotation.y = bench.rotation.y
		else:
			var table: Node3D = home.editor.nodes[slot.key]
			var side := signf(table.to_local(resident.position).z)
			resident.sit(table.to_global(Vector3(0,.30,side*.28)))
			resident.visual.rotation.y = atan2(facing.x,facing.z)
		food = Art.oval(resident.visual,Vector3(.14,.60,.39),Vector3(.24,.11,.18),"e4a26c" if type == Facilities.PASTRIES else "bd815c")
		return
	if type == Facilities.SPRINGS:
		resident.sit(home.editor.center(slot.face)+Vector3.DOWN*.14)
		resident.visual.rotation.y = atan2(-facing.x,-facing.z)
		return
	if item in ["Reading chair","Story rug","Bookshelf"]:
		if item == "Reading chair":
			var chair: Node3D = home.editor.nodes[slot.key]
			resident.sit(chair.position+Vector3.UP*.30)
			resident.visual.rotation.y = chair.rotation.y
		elif item == "Story rug":
			resident.sit(resident.position+Vector3.UP*.09)
			resident.visual.rotation.y = atan2(facing.x,facing.z)
		food = Art.box(resident.visual,Vector3(.12,.63,.38),Vector3(.25,.046,.19),"c191ad")
		Art.box(food,Vector3(0,.6,0),Vector3(.91,.23,.93),"f6e9cd")
		return
	if item in ["Pottery wheel","Raised bed","Two-player cabinet","Claw machine","Takeaway counter","Prize counter"]:
		if item == "Pottery wheel":
			food = Art.disc(resident.visual,Vector3(.13,.61,.46),Vector3(.15,.17,.15),"c5866a")
		elif item == "Takeaway counter":
			food = Art.box(resident.visual,Vector3(.15,.59,.36),Vector3(.24,.21,.18),"e8c38f")
		elif item == "Raised bed":
			var stage: int = home.leisure.crops.get(slot.id,0)
			food = Art.oval(resident.visual,Vector3(.15,.56,.40),Vector3(.19,.17,.18),["9a7555","7ab3bf","d89062"][stage])
		return
	if type == Facilities.TREE_POSE:
		if outing_partner == null:
			resident.visual.rotation.y += PI
		else:
			var partner_slot: Dictionary = home.routines[outing_partner].slot
			var forward: Vector2 = Vector2(slot.at+partner_slot.at-2*slot.face)
			resident.visual.rotation.y = atan2(forward.x,forward.y)
		return
	if type == Facilities.FISHING:
		food = Art.box(resident.visual,Vector3(.22,.74,.71),Vector3(.032,.032,1.18),"aa7c57")
		food.rotation.x = -.32
		var line := Art.box(resident.visual,Vector3(.22,.73,1.24),Vector3(.009,.36,.009),"f4e6cc")
		var float_ := Art.oval(resident.visual,Vector3(.22,.54,1.24),Vector3(.055,.065,.055),"df8a76")
		line.reparent(food)
		float_.reparent(food)
		return
	if slot.has("seat"):
		var chair: Node3D = home.editor.nodes[slot.key]
		var seat: Vector3 = chair.position + Vector3.UP*.30
		if type == Facilities.HOME_MEAL and slot.has("index"):
			seat = home.bench_seat(chair,slot.index) + Vector3.UP*.075
		resident.sit(seat)
		resident.visual.rotation.y = chair.rotation.y
		if type == Facilities.RESTAURANT:
			var toward: Vector3 = home.editor.center(slot.face)-chair.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
		if type == Facilities.CINEMA:
			var screen_key := Vector4i(0,slot.group.x,slot.group.y,1)
			home.editor.FacilityArt.play_movie(home.editor.nodes[screen_key],timer)
			food = Art.box(resident.visual,Vector3(.19,.67,.39),Vector3(.15,.20,.13),"dc8a8c")
		elif type == Facilities.SUSHI:
			food = home.editor.FacilityArt.sushi_plate(resident.visual,Vector3(0,.53,.43),"eb987d")
			home.deliver_sushi(visit_id,slot,food,timer)
		else:
			food = Art.disc(resident.visual,Vector3(0,.53,.43),Vector3(.24,.032,.24),"f0dbb2")
			Art.oval(food,Vector3(0,.83,0),Vector3(.60,.92,.52),"e39671")
			if type == Facilities.RESTAURANT:
				Art.disc(food,Vector3(1.0,2.0,.2),Vector3(.34,3.4,.34),"8abbbc")
		return
	match item:
		Facilities.MAKEUP_CHAIR:
			var chair: Node3D = home.editor.nodes[slot.key]
			resident.sit(chair.position + Vector3.UP*.34)
			resident.visual.rotation.y = chair.rotation.y
			skin_care = SkinCare.new()
			skin_care.begin(resident)
			message = "Having a cucumber facial"
		"Waiting chair":
			message = "Waiting for the doctor"
			timer = 0.0
			doctor_wait = 0.0
			var chair: Node3D = home.editor.nodes[slot.key]
			resident.sit(chair.position + Vector3.UP*.35, DOCTOR_SIT_SECONDS, chair.rotation.y)
		"Café table":
			resident.sit(table_seat_position(slot,.25))
			resident.visual.rotation.y = atan2(facing.x,facing.z)
			if outing_partner == null:
				message = "Reading the newspaper"
				food = FacilityArt.newspaper(resident.visual)
			else:
				message = "Chatting over coffee and cake with " + outing_partner.resident_name
				food = Node3D.new()
				food.name = "CafeRefreshments"
				resident.visual.add_child(food)
				FacilityArt.coffee_cup(food,COFFEE_REST)
				FacilityArt.cake_slice(food,CAKE_REST)
		"Student desk","Dining table":
			resident.sit(table_seat_position(slot,.25))
			resident.visual.rotation.y = atan2(facing.x,facing.z)
			var color := "e29d69" if item != "Student desk" else "e4bc78"
			food = Art.box(resident.visual,Vector3(.14,.65,.39),Vector3(.25,.06,.19),color)
		Facilities.EXAM_TABLE:
			var table: Node3D = home.editor.nodes[slot.key]
			exam = DoctorExam.new()
			resident.add_child(exam)
			exam.begin(resident,home.serving_worker(visit_id),table,home.editor.pieces[slot.key].size() == 3)
			timer = DoctorExam.SECONDS
			message = exam.caption
		"Fitting mirror":
			message = "Trying on clothes"
			food = Art.box(resident.visual,Vector3(.19,.62,.38),Vector3(.26,.28,.10),"d988a2")
		"Exercise mat":
			message = "Working out"
			food = Art.box(resident.visual,Vector3(.19,.66,.39),Vector3(.24,.12,.12),"ab98ce")

func tick_doctor_wait(delta: float) -> void:
	doctor_wait += delta
	resident.walk(Vector3.ZERO,delta)
	if doctor_wait < DOCTOR_SIT_SECONDS:
		return
	if home.serving_worker(visit_id) != null and not home.routines.values().any(
		func(other): return other.visit_id == visit_id and other.doctor_wait > doctor_wait):
		var target: Dictionary = home.visit_slot(visit_id,resident)
		if not target.is_empty():
			var route := route_between(resident.sit_anchor,home.editor.center(target.at))
			if not route.is_empty():
				stop_using()
				slot = target
				waypoints = route
				message = "Heading to the exam table"
				return
	if resident.is_child:
		play_with_waiting_toys()

func play_with_waiting_toys() -> void:
	var room = home.graph.structure_rooms.get(visit_id)
	if room == null or not room.service_slots.has(Facilities.TOY_BASKET):
		clear_waiting_toys()
		message = "Waiting for the doctor"
		return
	if waiting_toys == null:
		waiting_toys = Node3D.new()
		waiting_toys.name = "ClinicToys"
		waiting_toys.position = Vector3(0,.40,.42)
		resident.visual.add_child(waiting_toys)
		FacilityArt.Clinic.plush(waiting_toys,Vector3.ZERO)
		FacilityArt.Clinic.bead_maze(waiting_toys,Vector3.ZERO)
	var elapsed := doctor_wait-DOCTOR_SIT_SECONDS
	var cuddling := floori(elapsed/TOY_PLAY_SECONDS)%2 == 0
	var swing := sin(elapsed*6.0)
	var plush: Node3D = waiting_toys.get_node("PlushCapybara")
	var maze: Node3D = waiting_toys.get_node("BeadMaze")
	plush.visible = cuddling
	maze.visible = not cuddling
	plush.position.y = .06+swing*.025
	plush.rotation.z = swing*.13
	maze.get_node("Beads").rotation.z = swing*.27
	resident.arms[0].rotation.x = -.83 + swing*.08
	resident.arms[1].rotation.x = -.81 - swing*.10
	resident.arms[0].rotation.z = .60
	resident.arms[1].rotation.z = -.58 + (0.0 if cuddling else swing*.13)
	resident.head_joint.rotation.x += .14
	message = "Cuddling a toy capybara" if cuddling else "Playing with the bead maze"

func clear_waiting_toys() -> void:
	if waiting_toys == null:
		return
	resident.visual.remove_child(waiting_toys)
	waiting_toys.queue_free()
	waiting_toys = null
	for arm: Node3D in resident.arms:
		arm.rotation = Vector3.ZERO

func clear_store_restock() -> void:
	if restock_register < 0:
		return
	restock_register = -1
	restock_fixture = ""
	stocking_time = 0.0
	waypoints.clear()

func start_store_restock(register: int) -> bool:
	if not home.can_restock_grocery(resident,register) or home.grocery_stocking_worker(register) != null:
		return false
	var fixture: String = home.low_grocery_section(register)
	if fixture.is_empty():
		return false
	var target: Dictionary = home.store(register).slots[fixture]
	var route := route_between(resident.position,home.editor.center(target.at))
	if route.is_empty():
		return false
	restock_register = register
	restock_fixture = fixture
	waypoints = route
	stocking_time = 1.8
	resident.stand()
	return true

func tick_store_restock(delta: float) -> bool:
	if restock_register < 0:
		return false
	if not home.can_restock_grocery(resident,restock_register):
		clear_store_restock()
		return false
	var is_fridge := restock_fixture == "Fridge"
	message = "Restocking the shop fridge" if is_fridge else "Restocking grocery shelves"
	if walk_route(delta):
		return true
	var target: Dictionary = home.store(restock_register).slots[restock_fixture]
	var facing: Vector3 = home.editor.center(target.face)-resident.position
	resident.visual.rotation.y = atan2(facing.x,facing.z)
	resident.walk(Vector3.ZERO,delta)
	stocking_time -= delta
	if stocking_time <= 0.0:
		home.restock_grocery_section(resident,restock_register,restock_fixture)
		clear_store_restock()
	return true

func tick_restock(delta: float) -> bool:
	if not queue.is_empty() or manual_seat != null or (restock_register < 0 and not waypoints.is_empty()):
		clear_store_restock()
		return false
	if tick_store_restock(delta):
		return true
	restock_retry = maxf(0.0,restock_retry-delta)
	if restock_retry > 0.0:
		return false
	restock_retry = 1.0
	for register: int in home.graph.stores:
		if start_store_restock(register):
			return tick_store_restock(delta)
	return false

func assigned_farm() -> String:
	var id: String = home.facility_jobs.get(resident.resident_id,"")
	return id if home.facility_type(id) == Facilities.FARM else ""

func plan_farm_task() -> bool:
	var id := assigned_farm()
	if id.is_empty() or not home.facility_ready(id) or not home.has_reachable_bed(resident):
		return false
	if home.bunny_farm == id and route_to(home.editor.center(home.bunny_slot.at),"Shooing a bunny from the vegetables"):
		farm_task = {"farm":id,"chase":true}
		return true
	if home.save_error:
		return false
	var room = home.graph.structure_rooms[id]
	for bed: Dictionary in room.service_slots.get(Facilities.CROP_BED,[]):
		if home.crop_ready_at[bed.id] > home.game_time:
			continue
		var at: Vector3 = home.editor.center(bed.at)
		var walk: Array[Vector3] = home.graph.farm_route(resident.position,at,id)
		if walk.is_empty():
			continue
		var closest := -1
		var shortest := INF
		for register: int in home.graph.stores:
			if (not home.low_on_produce(register)
				or home.routines.values().any(func(other): return other.farm_task.get("register",-1) == register)):
				continue
			var dropoff: Dictionary = home.farm_delivery_slot(register)
			if dropoff.is_empty():
				continue
			var destination: Vector3 = home.editor.center(dropoff.at)
			var route: Array[Vector3] = home.graph.farm_route(at,destination,id)
			if not route.is_empty() and route.size() < shortest:
				closest = register
				shortest = route.size()
		if closest >= 0:
			farm_task = {"farm":id,"chase":false,"bed":bed.id,"register":closest}
			waypoints = walk
			message = "Collecting ripe vegetables"
			return true
	return false

func clear_farm_task() -> void:
	if farm_task.is_empty():
		return
	if is_instance_valid(farm_crate):
		farm_crate.queue_free()
		farm_crate = null
		var plants: Node3D = home.crop_beds.get(farm_task.bed)
		if plants != null:
			plants.show()
	farm_task.clear()
	waypoints.clear()
	message = "Free time"

func tick_farm_task(delta: float) -> bool:
	if farm_task.is_empty():
		return false
	if resident == home.controlled or (farm_task.chase and home.bunny_farm != farm_task.farm):
		clear_farm_task()
		return false
	if walk_route(delta):
		if farm_crate != null:
			for arm: Node3D in resident.arms:
				arm.rotation.x = -.65
		return true
	resident.walk(Vector3.ZERO,delta)
	if farm_task.chase:
		home.shoo_bunny()
	elif farm_crate != null:
		home.finish_farm_delivery(resident,farm_task.bed,farm_task.register)
	else:
		var dropoff: Dictionary = home.farm_delivery_slot(farm_task.register)
		if not dropoff.is_empty() and route_to(home.editor.center(dropoff.at),"Delivering vegetables to the grocery store"):
			home.crop_beds[farm_task.bed].hide()
			farm_crate = home.editor.FacilityArt.vegetable_crate(resident.visual)
			return true
	clear_farm_task()
	return true

func route_between(start: Vector3, at: Vector3) -> Array[Vector3]:
	var farm := assigned_farm()
	return home.town_route(start,at) if farm.is_empty() else home.graph.farm_route(start,at,farm)

func route_to(at: Vector3, activity: String) -> bool:
	waypoints = route_between(resident.position,at)
	if waypoints.is_empty():
		return false
	message = activity
	return true

func route_to_slot(target: Dictionary, activity: String) -> bool:
	if not route_to(home.editor.center(target.at),activity):
		return false
	slot = target
	return true

func route_to_service(sources: Array[Dictionary], refilling := false) -> bool:
	var best := INF
	for source in sources:
		var route := route_between(resident.position,source.at)
		if route.is_empty():
			continue
		var distance := 0.0
		var previous := resident.position
		for point in route:
			distance += previous.distance_to(point)
			previous = point
		if distance < best:
			best = distance
			waypoints = route
			stand_visit = source.get("id","")
			slot = source.get("slot",{})
			if refilling:
				checkout_plot = source.get("register",-1)
				refill_product = source.get("product","")
				shopping_step = 0
			message = "Walking to " + source.name
	return best < INF

func plan_takeaway() -> void:
	food = Node3D.new()
	food.name = "TakeawayBag"
	resident.visual.add_child(food)
	Art.box(food,Vector3(.26,.47,.30),Vector3(.20,.24,.14),"d8a36c")
	Art.box(food,Vector3(.26,.595,.30),Vector3(.20,.027,.10),"bb8958")
	Art.box(food,Vector3(.26,.49,.373),Vector3(.10,.08,.007),"fff0ce")
	Art.box(food,Vector3(.26,.49,.378),Vector3(.048,.021,.008),"d98072")
	var benches: Array[Dictionary] = []
	for seat: Dictionary in home.outdoor_meal_seats(false):
		if home.bench_seat_free(home.editor.nodes[seat.key],seat.bench_index,resident):
			benches.append({"name":"a park bench","at":home.editor.center(seat.at),"slot":seat})
	if route_to_service(benches):
		message = "Carrying takeaway to a park bench"
	elif not route_to(home.outdoor_spot(resident.position),"Finding a place to eat takeaway"):
		begin_use()

func begin_takeaway_meal() -> void:
	if not slot.is_empty():
		var bench: Node3D = home.editor.nodes[slot.key]
		resident.sit(home.bench_seat(bench,slot.bench_index))
		resident.visual.rotation.y = bench.rotation.y
	takeaway_bite = Node3D.new()
	food.add_child(takeaway_bite)
	Art.oval(takeaway_bite,Vector3.DOWN*.029,Vector3(.16,.061,.14),"dc9a55")
	Art.disc(takeaway_bite,Vector3.ZERO,Vector3(.16,.026,.14),"88523c")
	Art.disc(takeaway_bite,Vector3.UP*.016,Vector3(.168,.012,.15),"86a77c")
	Art.oval(takeaway_bite,Vector3.UP*.023,Vector3(.16,.071,.14),"efb674")
	takeaway_bite.position = Vector3(-.23,.53,.38)
	timer = ACTIVITY_SECONDS["Eat"]
	message = "Eating takeaway on the park bench" if resident.sitting else "Eating takeaway"

func plan_boba_walk() -> void:
	message = "Walking with boba"
	var start: Vector2i = home.editor.cell_at(resident.position)
	var directions: Array = home.editor.STEPS.duplicate()
	directions.shuffle()
	for distance: int in [5,2,1]:
		for direction: Vector2i in directions:
			var cell := start + direction*distance
			if not home.graph.room_at.has(cell) and route_to(home.editor.center(cell),message):
				return

func pose_boba() -> void:
	var paw: Node3D = resident.arms[1]
	paw.rotation.x = -.95
	food.rotation.x = -paw.rotation.x-resident.body.rotation.x

func plan() -> void:
	if being_carried or not work_id.is_empty() or night_phase != 0 or (resident != home.controlled and morning_pending()):
		return
	service_call = ""
	waypoints.clear()
	stand_visit = ""
	visit_id = ""
	picnic_grill = {}
	carried_meal = ""
	slot = {}
	at_chat_spot = false
	activity_error = ""
	if queue.is_empty():
		message = "Free time"
		return
	manual_seat = null
	resident.stand()
	var action := queue[0]
	if action == LAUNDRY:
		plan_laundry()
		return
	if action == PUT_AWAY:
		if not plan_floor_laundry():
			finish(false)
		return
	if action == TAKEAWAY:
		plan_takeaway()
		return
	if action == BOBA_WALK:
		if not is_instance_valid(food):
			var grip := Vector3(.035,-.31,.10)
			food = FacilityArt.boba_cup(resident.arms[1],grip)
		pose_boba()
		plan_boba_walk()
		return
	if action.begins_with(FACILITY):
		plan_facility(action.trim_prefix(FACILITY))
		return
	if action.begins_with(LEAVE_MAKEUP):
		var exit = home.workplace_exit(action.trim_prefix(LEAVE_MAKEUP),resident)
		if not exit is Vector3 or not route_to(exit,"Showing off rosy cheeks"):
			finish(false)
		return
	if action.begins_with(SHOPPING):
		if not plan_shopping(action.trim_prefix(SHOPPING)):
			var store = home.store(checkout_plot)
			var reason: String = store.grocery_problem if store != null else "The grocery needs a reachable register."
			if reason.is_empty() and not home.grocery_ready(store):
				reason = "The grocery needs an assigned cashier."
			if reason.is_empty():
				reason = "This item is out of stock." if home.product_stock(checkout_plot,action.trim_prefix(SHOPPING)) <= 0 else "Can’t reach the next stop in the grocery."
			finish(false)
			activity_error = reason
		return
	if action.begins_with(VISIT):
		var id := action.trim_prefix(VISIT)
		if home.workplace_ready(id) and resident not in home.workplace_staff(id):
			var stand: Dictionary = home.stands[id]
			if route_to_service([{"name":stand.name,"at":stand.front,"id":id}]):
				return
		finish(false)
		return
	match action:
		DRESS:
			var residence := residence_room()
			if residence != null:
				for target: Dictionary in residence.service_slots.get(Facilities.WARDROBE,[]):
					if route_to_slot(target,"Getting ready for the day"):
						return
				if residence.beds.has(bed_id) and route_to_slot(residence.beds[bed_id],"Getting ready for the day"):
					return
			finish(false)
			return
		"Eat":
			if morning_action != "Eat" and (home.leisure.count(resident,"produce") > 0 or home.leisure.count(resident,"pastries") > 0):
				var meal := "produce" if home.leisure.count(resident,"produce") > 0 else "pastries"
				var room = home.bed_plot(bed_id)
				var target: Vector3 = home.outdoor_spot(resident.position)
				if room != null:
					for table_kind in home.Routes.MEAL_TABLES:
						var table: Dictionary = room.slots.get(table_kind,{})
						if not table.is_empty():
							target = home.editor.center(table.at)
							break
				if route_to(target,"Finding a place to eat"):
					carried_meal = meal
					return
			var residence = home.bed_plot(bed_id)
			if residence != null:
				for id: String in residence.fridges:
					if home.can_use_fridge(resident,residence) and home.food_stock(id) > 0 and route_to_slot(residence.fridges[id],"Walking home · eat" if morning_action != "Eat" else "Heading to breakfast"):
						return
			if morning_action == "Eat":
				finish(false)
				return
			var meals: Array[Dictionary] = []
			for room in home.graph.rooms:
				if room == residence or not home.can_use_fridge(resident,room):
					continue
				for id: String in room.fridges:
					if home.food_stock(id) > 0:
						var target: Dictionary = room.fridges[id]
						meals.append({"name":"the shop · eat","at":home.editor.center(target.at),"slot":target})
			if route_to_service(meals):
				return
			if not route_to_service(home.stand_sources("Fast food cart",resident)):
				var venue := best_facility("Hunger")
				if not venue.is_empty():
					queue[0] = FACILITY+venue
					plan()
					return
				finish(false)
				activity_error = "Needs a meal from a fridge or a staffed food cart."
				retry = 3.0
			return
		"Sleep":
			var residence = home.bed_plot(bed_id)
			if residence != null and residence.beds.has(bed_id) and route_to_slot(residence.beds[bed_id],"Walking home · sleep"):
				return
			if not bed_id.is_empty() and bed_issue().is_empty():
				activity_error = BED_UNREACHABLE
			if route_to(home.outdoor_spot(resident.position),"Finding a place to rest"):
				return
		"Play":
			if route_to(home.outdoor_spot(resident.position),"Finding space to play"):
				return
		"Wash":
			var tubs := home_bathtub_slots()
			if tubs.is_empty():
				finish(false)
				activity_error = "Needs a reachable bathtub at home."
				return
			for target: Dictionary in tubs:
				if bathtub_free(target.key) and route_to_slot(target,"Walking home · take a bath"):
					return
		"Chat":
			if chat_partner != null:
				if not chat_destination is Vector3:
					var spots: Array[Vector3] = home.chat_spots(resident,chat_partner)
					if spots.is_empty():
						resolve_chat(false)
						return
					chat_destination = spots[0]
					home.routines[chat_partner].chat_destination = spots[1]
				var activity := "Going to meet " if chat_bench == null else "Walking to the bench with "
				if route_to(chat_destination,activity + chat_partner.resident_name):
					return
				resolve_chat(false)
				return
		_:
			var id := action.trim_prefix(REFILL)
			var target: Dictionary = home.fridge_slot(id)
			if target.is_empty():
				finish(false)
				activity_error = "Can’t reach the fridge to refill it."
				return
			if resident not in home.refill_members(id):
				finish(false)
				return
			if groceries:
				if route_to_slot(target,"Bringing groceries to the fridge"):
					return
			else:
				if not refill_product.is_empty():
					if plan_shopping(refill_product):
						return
					if shopping_step == 3:
						start_delivery()
						return
					clear_shopping()
				if route_to_service(home.grocery_sources(resident),true):
					return
				finish(false)
				activity_error = "Needs a reachable grocer with stock."
				return
	retry = 1.0
	message = "Waiting for a clear route"
	if activity_error.is_empty():
		activity_error = {
			"Eat":"Can’t reach a fridge or the café.",
			"Sleep":"Can’t reach a place to rest.",
			"Play":"Can’t reach the park to play.",
			"Wash":"The bathtub at home is occupied or unreachable.",
			"Chat":"Can’t reach the meeting spot.",
		}.get(action,"Can’t complete the grocery delivery." if groceries else "Can’t reach the grocer to buy food.")

func can_start_direct_action() -> bool:
	return timer <= 0 and using_fridge.is_empty() and checkout_plot < 0 and not groceries

func appliance_free(key: Vector4i) -> bool:
	return not home.routines.values().any(func(other): return other.cook_slot.get("key") == key)

func snack_fullness() -> float:
	return maxf(needs.Hunger,minf(SNACK_LIMIT,lerpf(needs.Hunger,100.0,.5)))

func meal_appliances() -> Array:
	var room = home.graph.fixture_rooms.get(slot.get("key"))
	if room != null and room.register_id < 0 and (room.structures.is_empty() or home.facility_type(room.structures[0]) == Facilities.HOME):
		return room.kitchen_slots
	return []

func meal_fullness() -> float:
	if not using_fridge.is_empty() and cooked_dish.is_empty() and not meal_appliances().is_empty():
		return snack_fullness()
	return 100.0

func pose_bite(elapsed: float) -> void:
	var bite := pow(maxf(0.0,sin(elapsed*6.5)),4.0)
	resident.arms[1].rotation.x = -.54 - .86*bite
	resident.head_joint.rotation.x += .15*bite
	food.position = Vector3(.22,.61,.37).lerp(Vector3(.10,.80,.49),bite)

func pose_cafe(elapsed: float) -> void:
	if food.name == &"Newspaper":
		for arm: Node3D in resident.arms:
			arm.rotation.x = -.82
		resident.head_joint.rotation.x += .23
		food.rotation.x = .40+.045*sin(elapsed*3.0)
		return
	var phase := elapsed*TAU/FACILITY_SECONDS
	if resident.resident_id < outing_partner.resident_id:
		phase += PI
	var sip := pow(maxf(0.0,sin(phase)),4.0)
	var bite := pow(maxf(0.0,-sin(phase)),4.0)
	var cup: Node3D = food.get_node("CoffeeCup")
	var cake: Node3D = food.get_node("CakeSlice")
	cup.position = COFFEE_REST.lerp(Vector3(.16,.94,.62),sip)
	cup.rotation.x = -.48*sip
	cake.position = CAKE_REST.lerp(Vector3(-.16,.96,.62),bite)
	resident.arms[1].rotation.x = -.72-1.28*sip
	resident.arms[0].rotation.x = -.72-1.28*bite
	var toward: Vector3 = resident.visual.basis.inverse()*(outing_partner.position-resident.position)
	var chatting := 1.0-maxf(sip,bite)
	resident.head_joint.rotation.y += clampf(atan2(toward.x,toward.z),-.38,.38)*chatting
	resident.head_joint.rotation.x += .10*bite+.06*sin(elapsed*12.0)*chatting

func residence_room() -> RefCounted:
	var residence = home.bed_plot(bed_id)
	if residence == null or (not residence.structures.is_empty() and home.facility_type(residence.structures[0]) != Facilities.HOME):
		return null
	return residence

func home_bathtub_slots() -> Array:
	var residence = residence_room()
	return [] if residence == null else residence.service_slots.get(Facilities.BATHTUB,[])

func can_do_laundry() -> bool:
	var residence = residence_room()
	return residence != null and (laundry_step >= LaundryStep.FOLD or (
		residence.service_slots.has(Facilities.DRYER)
		and (laundry_step == LaundryStep.DRY or residence.service_slots.has(Facilities.WASHER))))

func laundry_fixture_taken(target: Dictionary) -> bool:
	return home.routines.values().any(func(other):
		return (other != self and not other.queue.is_empty() and other.queue[0] in [LAUNDRY,PUT_AWAY]
			and other.slot.get("key") == target.key))

func plan_floor_laundry() -> bool:
	if home.laundry_piles.is_empty():
		return false
	var residence = residence_room()
	if residence == null:
		return false
	for wardrobe: Dictionary in residence.service_slots.get(Facilities.WARDROBE,[]):
		if laundry_fixture_taken(wardrobe):
			continue
		for cell: Vector2i in home.laundry_piles:
			if not residence.cells.has(cell) or home.routines.values().any(func(other):
				return other != self and other.slot.get("pile") == cell):
				continue
			var pickup = home.laundry_pickup_cell(cell)
			if pickup == null or route_between(home.editor.center(pickup),home.editor.center(wardrobe.at)).is_empty():
				continue
			var route := route_between(resident.position,home.editor.center(pickup))
			if route.is_empty():
				continue
			stop_night()
			resident.stand()
			slot = wardrobe.duplicate()
			slot["pile"] = cell
			slot["pickup"] = pickup
			waypoints = route
			message = "Going to pick up clothes"
			return true
	return false

func plan_laundry() -> void:
	if not can_do_laundry():
		finish(false)
		activity_error = "Laundry needs a reachable washer and dryer at home."
		return
	var residence = residence_room()
	var fixture: String = [Facilities.WASHER,Facilities.DRYER,"",Facilities.WARDROBE][laundry_step]
	var waiting_for_fixture := false
	for target: Dictionary in residence.service_slots.get(fixture,[]):
		if laundry_fixture_taken(target):
			waiting_for_fixture = true
			continue
		if route_to_slot(target,LAUNDRY_WALK[laundry_step]):
			return
	if laundry_step >= LaundryStep.FOLD and not waiting_for_fixture:
		var current: Vector2i = home.editor.cell_at(resident.position)
		var cells: Array = residence.cells.keys()
		if residence.cells.has(current):
			cells.erase(current)
			cells.push_front(current)
		var activity: String = LAUNDRY_WALK[LaundryStep.FOLD] if laundry_step == LaundryStep.FOLD else "Finding clear floor space"
		for cell: Vector2i in cells:
			if not home.editor.occupied_cells.has(cell) and route_to_slot({"at":cell},activity):
				return
	message = "Waiting for laundry access"
	retry = 1.0

func begin_laundry_step() -> void:
	timer = LAUNDRY_TIMES[laundry_step]
	message = LAUNDRY_WORK[laundry_step]
	if laundry_step == LaundryStep.STORE and not slot.has("key"):
		message = "Setting folded clothes on the floor"
	elif laundry_step == LaundryStep.STORE:
		begin_wardrobe_storage()
		return
	if slot.has("face"):
		var toward: Vector3 = home.editor.center(slot.face)-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
	if laundry_step >= LaundryStep.FOLD and not is_instance_valid(food):
		food = HomeArt.folded_clothes(resident.visual,HELD_CLOTHES)

func finish_laundry(completed: bool) -> void:
	var stored := slot.has("key")
	stop_using()
	if completed and laundry_step < LaundryStep.STORE:
		laundry_step += 1
	else:
		queue.pop_front()
		if completed:
			if not stored:
				home.laundry_piles[slot.at] = int(home.laundry_piles.get(slot.at,0))+1
				home.draw_laundry_piles()
			last_laundry_day = floori(home.game_time/home.DAY)
			laundry_step = LaundryStep.WASH
	plan()
	if completed and queue.is_empty():
		message = "Clothes put away" if stored else "Folded clothes left on the floor"
	home.save_in = 0.0

func begin_wardrobe_storage() -> void:
	timer = WARDROBE_SECONDS
	message = "Putting clothes away"
	var toward: Vector3 = home.editor.center(slot.face)-resident.position
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	if not is_instance_valid(food):
		food = HomeArt.folded_clothes(resident.visual,HELD_CLOTHES)
	held_shirt = HomeArt.laundry_shirt(resident.visual,HELD_CLOTHES+Vector3.UP*.28)
	held_shirt.hide()

func pose_laundry_wardrobe(doors: float, drawer_open: float, shirt_stored := false, folded_stored := false) -> void:
	var wardrobe: Node3D = home.editor.nodes.get(slot.get("key"))
	if wardrobe == null or not wardrobe.has_node("ClothesDrawer"):
		return
	wardrobe.get_node("LeftDoor").rotation.y = -doors
	wardrobe.get_node("RightDoor").rotation.y = doors
	var drawer: Node3D = wardrobe.get_node("ClothesDrawer")
	drawer.position.z = drawer_open*.31
	wardrobe.get_node("HangingClothes").visible = shirt_stored
	drawer.get_node("DrawerClothes").visible = folded_stored

func animate_wardrobe_storage() -> void:
	var progress := 1.0-timer/WARDROBE_SECONDS
	var doors := smoothstep(0.0,.17,progress)*(1.0-smoothstep(.47,.62,progress))
	var hanging := smoothstep(.17,.40,progress)
	var drawer_open := smoothstep(.53,.68,progress)*(1.0-smoothstep(.87,1.0,progress))
	var folding := smoothstep(.67,.83,progress)
	pose_laundry_wardrobe(1.85*doors,drawer_open,progress >= .40,progress >= .83)
	var wardrobe: Node3D = home.editor.nodes[slot.key]
	var lean := maxf(doors,drawer_open)
	var step_aside := smoothstep(0.0,.20,progress)*(1.0-smoothstep(.87,1.0,progress))
	resident.visual.position = wardrobe.basis*(Vector3(.23,0,.10)*step_aside)
	var toward: Vector3 = wardrobe.position-resident.position-resident.visual.position
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	var rail: Node3D = wardrobe.get_node("HangingClothes")
	var lifted: Vector3 = resident.visual.to_local(wardrobe.to_global(Vector3(-.19,1.01,.48)))
	var lift := smoothstep(.12,.26,progress)
	var hook := smoothstep(.26,.40,progress)
	held_shirt.position = (HELD_CLOTHES+Vector3.UP*.25).lerp(lifted,lift).lerp(resident.visual.to_local(rail.global_position),hook)
	held_shirt.visible = progress >= .12 and progress < .40
	var folded: Node3D = wardrobe.get_node("ClothesDrawer/DrawerClothes")
	food.position = HELD_CLOTHES.lerp(resident.visual.to_local(folded.global_position),folding)
	food.visible = progress < .15 or (progress >= .59 and progress < .83)
	var raise_paws := hanging*(1.0-smoothstep(.40,.55,progress))
	for arm: Node3D in resident.arms:
		arm.rotation.x = -.58 - .39*lean - .94*raise_paws + .25*folding
	resident.head_joint.rotation.x += -.19*raise_paws+.23*drawer_open

func finish_floor_laundry(completed: bool) -> void:
	var pile = slot.get("pile")
	if completed and not is_instance_valid(held_shirt):
		timer = 0.0
		if route_to_slot(slot,LAUNDRY_WALK[LaundryStep.STORE]):
			return
		completed = false
	if completed:
		var count: int = home.laundry_piles[pile]
		if count > 1:
			home.laundry_piles[pile] = count-1
		else:
			home.laundry_piles.erase(pile)
		home.save_in = 0.0
	stop_using()
	queue.pop_front()
	plan()
	if completed and queue.is_empty():
		message = "Clothes put away"

func bathtub_free(key: Vector4i) -> bool:
	return not home.routines.values().any(func(routine): return (routine != self and routine.timer > 0
		and not routine.queue.is_empty() and routine.queue[0] == "Wash" and routine.slot.get("key") == key))

func can_eat_from(target: Dictionary, direct: bool) -> bool:
	if home.food_stock(target.id) <= 0:
		return false
	var room = home.graph.fixture_rooms.get(target.key)
	if home.can_use_fridge(resident,room):
		return true
	return direct and (room == null or (room.register_id < 0 and (room.structures.is_empty() or
		(room.structures.size() == 1 and home.facility_type(room.structures[0]) == Facilities.HOME))))

func can_sleep_in(target: Dictionary) -> bool:
	var owner: CharacterBody3D = home.bed_owner(target.id)
	return (owner == null or owner == resident) and not home.routines.values().any(func(other):
		return other != self and (other.meal_seat.get("key") == target.key or
			(other.slot.get("key") == target.key and ((other.night_arrived and other.slot.has("id"))
				or (other.timer > 0 and not other.queue.is_empty() and other.queue[0] == "Sleep")))))

func can_use_meal_seat(target: Dictionary, bed: bool) -> bool:
	if bed and not can_sleep_in(target):
		return false
	if target.has("chair") and home.service_slot_taken(resident,target):
		return false
	return not home.routines.values().any(func(other):
		return other != self and (other.meal_seat.get("at") == target.at or
			(other.resident.sitting and home.editor.cell_at(other.resident.sit_anchor) == target.at)))

func table_seat_position(target: Dictionary, floor_height: float) -> Vector3:
	if target.has("chair"):
		return home.editor.nodes[target.chair].position + Vector3.UP*.30
	return resident.position + Vector3.UP * floor_height

func carry_meal_to_seat() -> bool:
	var room = home.graph.fixture_rooms.get(slot.key)
	if room == null:
		return false
	for kind: String in home.Routes.MEAL_TABLES + ["Bed"]:
		var seats: Array = room.service_slots.get(kind,[])
		if kind == "Bed" and room.beds.has(bed_id):
			seats = [room.beds[bed_id]] + seats
		for target: Dictionary in seats:
			if can_use_meal_seat(target,kind == "Bed") and route_to(home.editor.center(target.at),
					"Taking food to the bed" if kind == "Bed" else "Taking food to the table"):
				meal_seat = target
				return true
	return false

func use_nearby(action: String, target: Dictionary) -> void:
	clear_farm_task()
	clear_store_restock()
	if chat_partner != null:
		resolve_chat(false)
	if not queue.is_empty() and queue[0] in [TAKEAWAY,BOBA_WALK]:
		stop_using()
	direct_only = action not in queue
	queue.erase(action)
	queue.push_front(action)
	waypoints.clear()
	stand_visit = ""
	visit_id = ""
	work_id = ""
	service_call = ""
	direct_fixture = home.editor.nodes[target.key]
	slot = target
	begin_use()

func take_seat(node: Node3D, at: Vector3, angle: float, label: String) -> void:
	clear_farm_task()
	clear_store_restock()
	manual_seat = node
	at_chat_spot = false
	resident.sit(at)
	resident.visual.rotation.y = angle
	message = label

func stand_up() -> void:
	if outing_partner != null:
		finish(false)
		return
	if chat_bench != null:
		resolve_chat(false)
		return
	manual_seat = null
	resident.stand()
	plan()

func pose_playground(elapsed: float) -> void:
	var equipment: Node3D = home.editor.nodes.get(slot.key)
	if equipment == null:
		return
	var item: String = slot.activity
	var side := -1.0 if equipment.to_local(resident.sit_anchor).x < .4 else 1.0
	resident.position = Playground.ride(equipment,item,elapsed,visit_seconds(Facilities.PLAYGROUND),side)
	resident.visual.rotation.y = equipment.rotation.y
	if item == "Seesaw":
		resident.visual.rotation.y -= side*PI/2
	elif item == "Flying fox":
		for arm: Node3D in resident.arms:
			arm.rotation.x = -1.25

func stop_using() -> void:
	doctor_wait = -1.0
	clear_waiting_toys()
	if is_instance_valid(bath_steam):
		bath_steam.emitting = false
	bath_steam = null
	if not queue.is_empty() and queue[0] in [LAUNDRY,PUT_AWAY] and slot.has("key"):
		pose_laundry_wardrobe(0.0,0.0)
	if is_instance_valid(held_shirt):
		held_shirt.hide()
		held_shirt.queue_free()
		held_shirt = null
	if floor_laundry_carried:
		floor_laundry_carried = false
		home.draw_laundry_piles()
	if kitchen != null:
		kitchen.stop()
		kitchen = null
	cook_slot = {}
	cooked_dish = ""
	if visit_id == Facilities.MOVIE_NIGHT and resident.sitting:
		var screen: Node3D = home.editor.nodes.get(slot.screen)
		if screen != null:
			home.editor.FacilityArt.stop_movie(screen)
	if visit_id == Facilities.TREE_POSE:
		resident.arms[1].rotation.z = 0.0
	if resident.sitting and slot.get("activity") in Facilities.PLAY_EQUIPMENT and home.editor.pieces.get(slot.key,[""])[0] == slot.activity:
		var equipment: Node3D = home.editor.nodes.get(slot.key)
		if equipment != null:
			Playground.reset(equipment,slot.activity)
	if exam != null:
		exam.stop()
		exam = null
	if skin_care != null:
		resident.head_space.remove_child(skin_care)
		skin_care.queue_free()
		skin_care = null
		resident.head_joint.rotation.x = 0.0
	if (not visit_id.is_empty() or not meal_seat.is_empty() or is_instance_valid(takeaway_bite)) and resident.sitting:
		resident.stand()
	meal_seat = {}
	timer = 0.0
	direct_fixture = null
	direct_only = false
	if not using_fridge.is_empty():
		home.fridge_users.erase(using_fridge)
		using_fridge = ""
	if is_instance_valid(food):
		food.hide()
		food.queue_free()
		food = null
	takeaway_bite = null
	if not queue.is_empty() and queue[0] == TAKEAWAY:
		slot = {}
	resident.visual.rotation.x = 0.0
	resident.visual.position = Vector3.ZERO

func walk_route(delta: float, speed := 1.0) -> bool:
	var farm := assigned_farm()
	var arrival_distance := .07 if farm.is_empty() else .02
	while not waypoints.is_empty() and resident.position.distance_to(waypoints[0]) < arrival_distance:
		waypoints.pop_front()
	if waypoints.is_empty():
		return false
	var previous: Vector3 = resident.sit_anchor if resident.sitting else resident.position
	var difference := waypoints[0]-resident.position
	var current: Vector2i = home.editor.cell_at(resident.position)
	var target: Vector2i = home.editor.cell_at(waypoints[0])
	if not farm.is_empty() and not home.farm_gate_ready(resident,current,target,farm):
		resident.walk(Vector3.ZERO,delta)
		return true
	if target in home.graph.lift_links.get(current,[]):
		resident.position = waypoints.pop_front()
		resident.velocity = Vector3.ZERO
		return true
	resident.walk(difference.limit_length(Resident.WALK_SPEED*delta*speed)/(Resident.WALK_SPEED*delta),delta)
	home.record_walk(previous,resident.position)
	if night_phase == 0 and work_id.is_empty() and not queue.is_empty() and queue[0] == TAKEAWAY:
		resident.arms[1].rotation.x = -.63
	elif night_phase == 0 and work_id.is_empty() and not queue.is_empty() and (
		(queue[0] == LAUNDRY and laundry_step == LaundryStep.STORE) or (queue[0] == PUT_AWAY and floor_laundry_carried)):
		if not is_instance_valid(food):
			food = HomeArt.folded_clothes(resident.visual,HELD_CLOTHES)
		for arm: Node3D in resident.arms:
			arm.rotation.x = -.65
	return true

func tick_work(delta: float) -> bool:
	var job: String = home.service_job(resident)
	var investigating: bool = not job.is_empty() and home.crime.get("id") == job
	if job != work_id or investigating != investigating_crime:
		if not job.is_empty():
			stop_night()
		clear_store_restock()
		var previous_job := work_id
		work_id = job
		investigating_crime = investigating
		waypoints.clear()
		investigation_time = 0.0
		duty_retry = 0.0
		drinks_collected = false
		if job.is_empty():
			if not previous_job.is_empty():
				stop_using()
				plan()
				if queue.is_empty() and home.workplace_ready(previous_job):
					var exit = home.workplace_exit(previous_job,resident)
					if home.stands.has(previous_job):
						var stand: Dictionary = home.stands[previous_job]
						if resident.position.distance_to(stand.back) < .14:
							exit = home.outdoor_spot(stand.back+(stand.back-stand.front)*.5)
					if exit is Vector3:
						route_to(exit,"Leaving work")
			return false
		if chat_partner != null:
			resolve_chat(false)
		if outing_partner != null:
			finish(false)
		stop_using()
		service_call = ""
		visit_id = ""
		stand_visit = ""
		slot = {}
		at_chat_spot = false
		manual_seat = null
		resident.stand()
	if job.is_empty():
		return false
	var is_stand: bool = home.stands.has(job)
	var venue: String = home.stands[job].name if is_stand else home.facility_type(job)
	var serving_tables: bool = home.restaurant_waiter(job) == resident
	var owner: CharacterBody3D = home.parcel_owner() if investigating else null
	var target: Vector3 = home.case_target(owner) if investigating else home.service_target(job)
	if serving_tables:
		var fridge: Dictionary = home.graph.structure_rooms[job].waiter_slot
		target = home.waiter_target(job) if drinks_collected else home.editor.center(fridge.at)
		if not drinks_collected and resident.position.distance_to(target) < .14:
			drinks_collected = true
			target = home.waiter_target(job)
			food = Art.disc(resident.visual,Vector3(.15,.55,.43),Vector3(.26,.035,.23),"c79b8c")
			Art.disc(food,Vector3(0,2.0,0),Vector3(.41,3.4,.41),"8abbbc")
		if not waypoints.is_empty() and waypoints.back() != target:
			waypoints.clear()
	if owner != null:
		var from: Vector2i = home.editor.cell_at(resident.position)
		var to: Vector2i = home.editor.cell_at(target)
		if resident.position.distance_to(target) < .6 and (from == to or home.graph.connected(from,to)):
			waypoints.clear()
			resident.walk(Vector3.ZERO,delta)
			var toward := owner.position-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			message = "Handing the parcel to " + owner.resident_name
			home.crime_status = message
			investigation_time += delta
			if investigation_time >= .8:
				investigation_time = 0.0
				home.deliver_parcel(resident,owner)
			return true
		investigation_time = 0.0
	if resident.position.distance_to(target) < .12:
		resident.walk(Vector3.ZERO,delta)
		if investigating:
			message = "Investigating · " + home.crime.kind
			home.crime_status = message + " · " + resident.resident_name
			investigation_time += delta
			if investigation_time >= 4.0:
				waypoints.clear()
				investigation_time = 0.0
				home.investigate_case(resident)
		else:
			var face: Vector3 = home.editor.nodes[home.stands[job].key].position if is_stand else home.editor.center(home.duty_slot(job).face)
			var toward := face-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			message = "Serving drinks at the table" if serving_tables else "Serving customers · " + venue
		return true
	if waypoints.is_empty():
		duty_retry = maxf(0.0,duty_retry-delta)
		if duty_retry > 0:
			return true
		var activity := "Called to " + venue
		if serving_tables:
			activity = "Bringing drinks to the table" if drinks_collected else "Collecting drinks from the fridge"
		if investigating:
			activity = "Returning the parcel to " + owner.resident_name if owner != null else "Responding · " + home.crime.kind
		if not route_to(target,activity):
			duty_retry = 1.0
			resident.walk(Vector3.ZERO,delta)
			message = "Can’t reach the workplace"
			if investigating:
				message = "Waiting for a clear route to " + (owner.resident_name if owner != null else "the report")
				home.crime_status = message
	if investigating and not waypoints.is_empty():
		home.crime_status = message + " · " + resident.resident_name
	walk_route(delta)
	return true

func stop_night() -> void:
	if night_phase == 0:
		return
	if slot.has("screen"):
		var screen: Node3D = home.editor.nodes.get(slot.screen)
		if screen != null:
			FacilityArt.stop_movie(screen)
	resident.stand()
	slot = {}
	stop_using()
	night_phase = 0
	night_arrived = false
	waypoints.clear()
	retry = 0.0

func plan_night(overnight: bool) -> void:
	var room = home.bed_plot(bed_id)
	var host = home.routines.get(evening_host) if not overnight else null
	if host != null:
		var host_room = home.bed_plot(host.bed_id)
		if host.resident != home.controlled and host_room != null and host_room.beds.has(host.bed_id):
			room = host_room
		else:
			host = null
			evening_host = null
	var destination := "Walking home"
	if host != null:
		destination = "Visiting " + host.resident.resident_name
	if not overnight and room != null:
		for seat: Dictionary in home.graph.movie_seats:
			if not room.cells.has(seat.at) or home.service_slot_taken(resident,seat,Facilities.MOVIE_NIGHT):
				continue
			if home.routines.values().any(func(other): return other != self and other.night_phase != 0 and other.slot.get("at") == seat.at):
				continue
			if route_to_slot(seat,destination):
				return
	if host != null:
		var entry: Vector2i = room.beds[host.bed_id].at
		for step: Vector2i in home.editor.STEPS:
			if room.cells.has(entry+step) and route_to(home.editor.center(entry+step),destination):
				slot = {"host":host.resident}
				return
		if route_to(home.editor.center(entry),destination):
			slot = {"host":host.resident}
			return
	if room != null and room.beds.has(bed_id) and route_to_slot(room.beds[bed_id],destination + (" · bedtime" if overnight else "")):
		if overnight:
			var distance := 0.0
			var previous: Vector3 = resident.position
			for point: Vector3 in waypoints:
				distance += previous.distance_to(point)
				previous = point
			var remaining: float = home.seconds_until_morning()
			night_walk_speed = maxf(1.0,distance/(Resident.WALK_SPEED*maxf(.5,remaining*.55)))
		return
	if overnight:
		route_to(home.outdoor_spot(resident.position),"Finding a place to rest")
	else:
		message = "Free time"

func tick_night(delta: float, phase: int) -> void:
	var overnight: bool = phase == home.TimeOfDay.OVERNIGHT
	if not overnight and is_instance_valid(evening_host):
		var host = home.routines.get(evening_host)
		if host == null or host.wants_bedtime():
			evening_host = null
			stop_night()
	if night_phase != phase:
		stop_night()
		if chat_partner != null:
			resolve_chat(false)
		if outing_partner != null:
			finish(false)
		if direct_only:
			finish(false)
		# A purchase already paid for can finish its return trip after morning.
		if not queue.is_empty() and (queue[0].begins_with(SHOPPING) or queue[0].begins_with(REFILL)) and not groceries and shopping_step < 3:
			finish(false)
		clear_farm_task()
		clear_store_restock()
		stop_using()
		manual_seat = null
		resident.stand()
		visit_id = ""
		stand_visit = ""
		work_id = ""
		service_call = ""
		slot = {}
		waypoints.clear()
		night_arrived = false
		night_walk_speed = 1.0
		night_phase = phase
		plan_night(overnight)
	if not night_arrived:
		if walk_route(delta,night_walk_speed):
			return
		night_arrived = true
		if overnight:
			sleep_pose()
			queue.erase("Sleep")
		elif slot.has("screen"):
			var couch: Node3D = home.editor.nodes[slot.key]
			var screen: Node3D = home.editor.nodes[slot.screen]
			resident.sit(home.bench_seat(couch,slot.index) + Vector3.UP*.075)
			var toward := screen.position-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			message = "Watching TV"
			if evening_host != null:
				message += " with " + evening_host.resident_name
		elif slot.has("host"):
			message = "Spending time with " + evening_host.resident_name
		elif not slot.is_empty():
			var bed: Node3D = home.editor.nodes[slot.key]
			resident.sit(bed.position + bed.basis.z*.78 + Vector3.UP*.43)
			resident.visual.rotation.y = bed.rotation.y
			message = "Using an iPad in bed"
			food = Art.box(resident.visual,Vector3(0,.55,.37),Vector3(.29,.024,.21),"343f58")
			food.rotation.x = -.53
			Art.box(food,Vector3(0,.53,0),Vector3(.86,.12,.83),"9edcdf")
	if overnight:
		var remaining: float = home.seconds_until_morning()
		needs.Tiredness = lerpf(needs.Tiredness,100.0,delta/(remaining+delta))
		return
	var facing: float = resident.visual.rotation.y
	resident.walk(Vector3.ZERO,delta)
	resident.visual.rotation.y = facing
	if slot.has("screen"):
		FacilityArt.play_movie(home.editor.nodes[slot.screen],10.0)
		needs.Boredom = minf(100.0,needs.Boredom+5.0*delta)
	elif is_instance_valid(food):
		resident.head_joint.rotation.x += .29
		for arm: Node3D in resident.arms:
			arm.rotation.x = -.8
		needs.Boredom = minf(100.0,needs.Boredom+5.0*delta)
	if is_instance_valid(evening_host) and home.routines.has(evening_host) and not slot.is_empty():
		needs.Friendship = minf(100.0,needs.Friendship+3.0*delta)
		var host: RefCounted = home.routines[evening_host]
		host.needs.Friendship = minf(100.0,host.needs.Friendship+3.0*delta)

func tick(delta: float, manual: Vector3) -> void:
	social_cooldown = maxf(0.0,social_cooldown-delta)
	for need: String in needs:
		needs[need] = maxf(0.0,needs[need]-DECAY[need]*delta*(.25 if not work_id.is_empty() else 1.0))
	var phase: int = home.time_of_day()
	if night_phase == 0 and not home.services_open():
		if not farm_task.is_empty():
			clear_farm_task()
		if not queue.is_empty() and (queue[0].begins_with(VISIT) or
			(not visit_id.is_empty() and not home.can_visit(visit_id,resident)) or
			(not stand_visit.is_empty() and not home.workplace_ready(stand_visit)) or
			((queue[0].begins_with(SHOPPING) or queue[0].begins_with(REFILL)) and not groceries and shopping_step < 3)):
			finish(false)
	var early_bedtime: bool = phase == home.TimeOfDay.EVENING and work_id.is_empty() and wants_bedtime() and not can_finish_before_bed()
	if resident != home.controlled and (phase == home.TimeOfDay.OVERNIGHT or early_bedtime):
		if early_bedtime and night_phase != home.TimeOfDay.OVERNIGHT:
			bedtime_day = floori(home.game_time/home.DAY)
			evening_host = null
			home.save_in = 0.0
		tick_night(delta,home.TimeOfDay.OVERNIGHT)
		return
	if night_phase != 0 and (phase != home.TimeOfDay.EVENING or resident == home.controlled):
		stop_night()
		plan()
	if resident != home.controlled and morning_pending() and timer <= 0.0 and not nearby_chat and manual_seat == null:
		if fposmod(home.game_time,home.DAY)-home.MORNING < 1.0+schedule_offset(7) and minf(needs.Hunger,needs.Hygiene) >= 20.0:
			message = "Waking up"
			resident.walk(Vector3.ZERO,delta)
		else:
			begin_morning()
		return
	if not nearby_chat and not queue.is_empty() and queue[0] == BOBA_WALK and is_instance_valid(food):
		if manual.length_squared() > .01:
			waypoints.clear()
			message = "Carrying boba"
			resident.walk(manual,delta)
		else:
			if message == "Carrying boba":
				plan_boba_walk()
			if waypoints.is_empty():
				resident.walk(Vector3.ZERO,delta)
			elif not walk_route(delta):
				plan_boba_walk()
		pose_boba()
		boba_remaining -= delta
		if boba_remaining <= 0.0:
			finish(true)
		return
	if manual.length_squared() > .01:
		clear_farm_task()
		if outing_partner != null or visit_id in [Facilities.TREE_POSE,Facilities.PASTRIES] or home.facility_type(visit_id) in Facilities.LEISURE_VENUES + ["Doctor"]:
			finish(false)
		if chat_partner != null:
			resolve_chat(false)
		clear_store_restock()
		manual_seat = null
		if direct_fixture != null or not cook_slot.is_empty():
			finish(false)
		if message != "Direct control":
			stop_using()
			waypoints.clear()
			at_chat_spot = false
		work_id = ""
		service_call = ""
		message = "Direct control"
		resident.walk(manual,delta)
		retry = .9
		return
	if nearby_chat:
		if not home.chat_adjacent(resident,chat_partner):
			resolve_chat(false)
		elif not chat_tone.is_empty():
			chat_remaining -= delta
			if chat_remaining <= 0.0:
				resolve_chat(true)
		return
	if direct_fixture == null and (tick_farm_task(delta) or tick_work(delta) or tick_restock(delta)):
		return
	if phase == home.TimeOfDay.EVENING and resident != home.controlled and queue.is_empty() and manual_seat == null and retry <= 0.0 and (night_phase == phase or (waypoints.is_empty() and home.seconds_since_closing() >= schedule_offset(11))):
		tick_night(delta,phase)
		return
	if manual_seat != null:
		resident.walk(Vector3.ZERO,delta)
		return
	if (not visit_id.is_empty() and not home.can_visit(visit_id,resident)) or (
		not service_call.is_empty() and (not home.workplace_ready(service_call) or resident in home.workplace_staff(service_call))):
		finish(false)
		return
	if doctor_wait >= 0.0:
		tick_doctor_wait(delta)
		return
	if not service_call.is_empty() and waypoints.is_empty():
		var worker: CharacterBody3D = home.serving_worker(service_call)
		if timer > 0 and (worker == null or (exam != null and worker != exam.doctor)):
			stop_using()
		if timer <= 0:
			begin_use()
			resident.walk(Vector3.ZERO,delta)
			return
	if timer > 0:
		var exercising: bool = queue[0] == "Exercise" or (not visit_id.is_empty() and home.facility_type(visit_id) == "Gym")
		var crafting: bool = not picnic_grill.is_empty() or slot.get("activity") in ["Two-player cabinet","Claw machine","Pottery wheel","Raised bed"]
		if not visit_id.is_empty() or exercising or resident.sitting or queue[0] == "Chat":
			resident.walk(Vector3.ZERO,delta)
		if is_instance_valid(food) and food.name in [&"Newspaper",&"CafeRefreshments"]:
			pose_cafe(FACILITY_SECONDS-timer)
		if queue[0] == DRESS:
			resident.walk(Vector3.ZERO,delta)
			for arm: Node3D in resident.arms:
				arm.rotation.x = -.65-.2*sin(timer*5.0)
		if queue[0] == TAKEAWAY:
			if not resident.sitting:
				resident.walk(Vector3.ZERO,delta)
			var bite := pow(maxf(0.0,sin((ACTIVITY_SECONDS["Eat"]-timer)*5.6)),4.0)
			resident.arms[1].rotation.x = -.63
			resident.arms[0].rotation.x = -.54 - .86*bite
			resident.head_joint.rotation.x += .13*bite
			takeaway_bite.position = Vector3(-.23,.53,.38).lerp(Vector3(-.12,.79,.48),bite)
		if queue[0] == LAUNDRY:
			resident.walk(Vector3.ZERO,delta)
			for arm: Node3D in resident.arms:
				arm.rotation.x = -.55 - .25*sin(timer*7.0)
			if laundry_step < LaundryStep.FOLD:
				var drum: Node3D = home.editor.nodes[slot.key].get_node("LaundryDrum")
				drum.rotation.z += delta * (8.0 if laundry_step == LaundryStep.WASH else 4.0)
			elif laundry_step == LaundryStep.FOLD:
				food.scale.x = lerpf(1.5,1.0,1.0-timer/LAUNDRY_TIMES[LaundryStep.FOLD])
				food.rotation.z = .25*sin(timer*7.0)
			elif slot.has("key"):
				animate_wardrobe_storage()
			else:
				var finish_reach := 1.0-timer/LAUNDRY_TIMES[LaundryStep.STORE]
				var drop: Vector3 = resident.visual.to_local(home.laundry_pile_position(slot.at))
				food.position = HELD_CLOTHES.lerp(drop,finish_reach)
		if queue[0] == PUT_AWAY:
			resident.walk(Vector3.ZERO,delta)
			if is_instance_valid(held_shirt):
				animate_wardrobe_storage()
			else:
				var progress := 1.0-timer/PICKUP_SECONDS
				var bend := smoothstep(0.0,.44,progress)*(1.0-smoothstep(.54,1.0,progress))
				resident.visual.position.y = -.17*bend
				resident.visual.rotation.x = .46*bend
				for arm: Node3D in resident.arms:
					arm.rotation.x = -.70*progress
				if progress >= .48:
					if not floor_laundry_carried:
						floor_laundry_carried = true
						home.draw_laundry_piles()
						food = HomeArt.folded_clothes(resident.visual,HELD_CLOTHES)
					var ground: Vector3 = resident.visual.to_local(home.laundry_pile_position(slot.pickup))
					var lifting := smoothstep(.48,1.0,progress)
					food.position = ground.lerp(HELD_CLOTHES,lifting)
					food.rotation.x = -.46*bend
		if visit_id == Facilities.TREE_POSE:
			var arm: Node3D = resident.arms[1]
			arm.rotation.x = -.95 - .39*sin(timer*8.0)*smoothstep(1.8,3.5,timer)
			arm.rotation.z = -.5
		if visit_id == Facilities.MOVIE_NIGHT:
			var snack := pow(maxf(0.0,sin(timer*2.3+slot.index*2.2)),7.0)
			resident.arms[1].rotation.x -= .92*snack
			resident.head_joint.rotation.x += .09*snack
		if exercising or crafting:
			for arm: Node3D in resident.arms:
				arm.rotation.x = -0.55 + .45 * sin(timer * 6.0)
		if kitchen != null:
			resident.walk(Vector3.ZERO,delta)
			var elapsed := Kitchen.SECONDS-timer + (SNACK_SECONDS if queue[0] == COOK else 0.0)
			var reach := smoothstep(0.0,.35,elapsed)*(1.0-smoothstep(1.0,1.55,elapsed)) + smoothstep(3.70,4.16,elapsed)*(1.0-smoothstep(4.85,5.35,elapsed))
			resident.arms[1].rotation.x = -.15 - .86*reach
			resident.head_joint.rotation.x += .18*reach
			match kitchen.kind:
				"Stand mixer":
					var whisking := smoothstep(.55,1.1,elapsed)*(1.0-smoothstep(4.08,4.76,elapsed))
					resident.arms[0].rotation.x -= (.49 + .08*sin(elapsed*15.0))*whisking
				"Toaster":
					resident.head_joint.rotation.x -= .27*smoothstep(3.84,3.98,elapsed)*(1.0-smoothstep(4.05,4.6,elapsed))
				"Home oven","Air fryer":
					resident.arms[0].rotation.x -= .74*reach
			if elapsed >= Kitchen.SECONDS:
				if not is_instance_valid(food):
					kitchen.pose(Kitchen.SECONDS)
					food = Kitchen.bite(resident.visual,kitchen.kind)
					kitchen.prop.hide()
				pose_bite(elapsed-Kitchen.SECONDS)
				message = "Tasting " + Kitchen.DISH[kitchen.kind]
			else:
				message = kitchen.pose(elapsed)
		elif queue[0] == "Eat" and not cooked_dish.is_empty():
			if not resident.sitting:
				resident.walk(Vector3.ZERO,delta)
			pose_bite(ACTIVITY_SECONDS["Eat"]-timer)
		if exam != null:
			message = exam.caption
		if slot.get("activity") == "Two-player cabinet":
			var cabinet: Node3D = home.editor.nodes.get(slot.key)
			if cabinet != null:
				home.editor.FacilityArt.animate_arcade(cabinet,timer)
		elif slot.get("activity") == "Pottery wheel" and is_instance_valid(food):
			food.rotation.y += delta*5.0
		elif slot.get("activity") in Facilities.PLAY_EQUIPMENT:
			pose_playground(visit_seconds(Facilities.PLAYGROUND)-timer)
		if skin_care != null:
			var elapsed := FACILITY_SECONDS-timer
			var relaxing := smoothstep(.2,1.03,elapsed)*(1.0-smoothstep(2.55,3.25,elapsed))
			resident.head_joint.rotation.x -= .18*relaxing
			skin_care.pose(elapsed)
			if elapsed >= 3.2:
				message = "Finishing with blush"
		timer -= delta
		if timer <= 0:
			if kitchen != null and queue[0] == "Eat":
				needs.Hunger = snack_fullness()
				cooked_dish = kitchen.kind
				kitchen.stop()
				kitchen = null
				cook_slot = {}
				begin_use()
			elif not picnic_grill.is_empty():
				picnic_grill = {}
				stop_using()
				if not route_to_slot(slot,"Taking food to the picnic table"):
					finish(false)
			else:
				finish(true)
		return
	if not waypoints.is_empty():
		if not walk_route(delta):
			if queue.is_empty():
				message = "Free time"
			else:
				begin_use()
		return
	if outing_partner != null and outing_arrived:
		begin_use()
		return
	if at_chat_spot:
		chat_wait -= delta
		if chat_wait <= 0 or "Chat" not in home.routines[chat_partner].queue:
			finish(false)
		else:
			begin_use()
			resident.walk(Vector3.ZERO,delta)
		return
	retry = maxf(0.0,retry-delta)
	if retry == 0 and not queue.is_empty():
		plan()
	resident.walk(Vector3.ZERO,delta)

func relocate(at: Vector3) -> void:
	stop_night()
	clear_farm_task()
	if outing_partner != null or visit_id in [Facilities.TREE_POSE,Facilities.PASTRIES] or home.facility_type(visit_id) in Facilities.LEISURE_VENUES:
		finish(false)
	being_carried = true
	if chat_partner != null:
		resolve_chat(false)
	if direct_fixture != null:
		finish(false)
	manual_seat = null
	resident.stand()
	stop_using()
	clear_store_restock()
	waypoints.clear()
	work_id = ""
	service_call = ""
	retry = 0.0
	resident.velocity = Vector3.ZERO
	resident.position = at
	resident.reset_physics_interpolation()
	being_carried = false
	plan()

func await_service(id: String) -> bool:
	service_call = id
	if home.serving_worker(id) != null:
		return true
	var worker = home.called_worker(id)
	message = "Waiting for staff" if worker == null else "Waiting for " + worker.resident_name
	return false

func begin_use() -> void:
	var action := queue[0]
	if action == LAUNDRY:
		begin_laundry_step()
		return
	if action == PUT_AWAY:
		if floor_laundry_carried:
			begin_wardrobe_storage()
		else:
			timer = PICKUP_SECONDS
			message = "Picking up clothes"
			var toward: Vector3 = home.laundry_pile_position(slot.pickup)-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
		return
	if action == TAKEAWAY:
		begin_takeaway_meal()
		return
	if action == COOK or not cook_slot.is_empty():
		if action == COOK:
			cook_slot = slot
		var node: Node3D = home.editor.nodes[cook_slot.key]
		kitchen = Kitchen.new()
		kitchen.begin(node,home.editor.pieces[cook_slot.key][0])
		var toward: Vector3 = node.position-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
		timer = Kitchen.SECONDS + (SNACK_SECONDS if action == COOK else 0.0)
		message = kitchen.pose(0.0)
		return
	if action.begins_with(FACILITY):
		var type: String = home.facility_type(visit_id)
		if not picnic_grill.is_empty():
			var forward: Vector3 = home.editor.center(picnic_grill.face)-resident.position
			resident.visual.rotation.y = atan2(forward.x,forward.z)
			timer = 2.8
			message = "Grilling vegetables" if home.leisure.count(resident,"produce") > 0 else "Grilling picnic food"
			food = Art.box(resident.visual,Vector3(.19,.57,.46),Vector3(.055,.035,.37),"9a7867")
			Art.box(food,Vector3(0,0,.45),Vector3(3.5,1.3,.30),"b8b1ad")
			return
		if outing_partner != null:
			outing_arrived = true
			var partner = home.routines[outing_partner]
			if not partner.outing_arrived:
				message = "Waiting for " + outing_partner.resident_name
				return
			if (type == Facilities.HOME_MEAL and home.home_meal_fridge(visit_id).is_empty()) or (
				type in Facilities.STOCKED_MEAL_VENUES and home.available_dining_portions(visit_id) < 2):
				finish(false)
				return
			if home.visit_requires_staff(visit_id):
				partner.service_call = visit_id
				if not await_service(visit_id):
					return
			if visit_id in home.graph.structure_types:
				home.record_visitor(visit_id,partner.resident)
				home.record_visitor(visit_id,resident)
			begin_facility_visit()
			partner.begin_facility_visit()
			return
		if not home.visit_requires_staff(visit_id):
			if visit_id in home.graph.structure_types:
				home.record_visitor(visit_id,resident)
			begin_facility_visit()
			return
		if not slot.get("waiting",false) and service_call != visit_id:
			home.record_visitor(visit_id,resident)
		if type == "Doctor" and home.editor.pieces[slot.key][0] == "Waiting chair":
			service_call = visit_id
			begin_facility_visit()
			return
		if slot.get("waiting",false) or await_service(visit_id):
			if type in Facilities.STOCKED_MEAL_VENUES and home.available_dining_portions(visit_id) < 1:
				finish(false)
			else:
				begin_facility_visit()
		return
	if action.begins_with(LEAVE_MAKEUP):
		finish(true)
		return
	if not stand_visit.is_empty():
		if service_call != stand_visit:
			home.record_visitor(stand_visit,resident)
		if not await_service(stand_visit):
			return
		var at: Vector3 = home.editor.nodes[home.stands[stand_visit].key].position
		var toward := at-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
		if home.stands[stand_visit].name == "Fast food cart":
			queue[0] = TAKEAWAY
			plan()
			home.save_in = 0.0
			return
		if home.stands[stand_visit].name == Facilities.BOBA_CART:
			boba_remaining = BOBA_SECONDS
			queue[0] = BOBA_WALK
			plan()
			home.save_in = 0.0
			return
	if action.begins_with(VISIT):
		timer = ACTIVITY_SECONDS["Eat"]
		message = "Buying groceries"
		return
	if action.begins_with(SHOPPING) or (action.begins_with(REFILL) and not refill_product.is_empty()):
		if shopping_step == 0:
			var store = home.store(checkout_plot)
			if store != null:
				home.record_visitor(home.grocery_venue_id(store),resident)
		elif shopping_step == 2:
			var store = home.store(checkout_plot)
			if not store.structures.is_empty() and not await_service(store.structures[0]):
				return
			message = "Checking out · " + (refill_product if action.begins_with(REFILL) else action.trim_prefix(SHOPPING))
		timer = 1.0
		return
	retry = 0.0
	var facing := Vector3.BACK
	if action != "Chat":
		resident.stand()
		if not slot.is_empty():
			facing = home.editor.center(slot.face)-resident.position
		if stand_visit.is_empty():
			resident.visual.rotation.y = atan2(facing.x,facing.z)
	match action:
		DRESS:
			timer = 1.8
			message = "Getting dressed"
			food = HomeArt.folded_clothes(resident.visual,HELD_CLOTHES)
		"Eat":
			if not slot.is_empty() and using_fridge.is_empty():
				var id: String = slot.id
				if not can_eat_from(slot,direct_fixture != null):
					if direct_fixture != null:
						finish(false)
					else:
						plan()
					return
				if home.fridge_users.has(id):
					if direct_fixture != null:
						finish(false)
					else:
						retry = .45
						message = "Waiting for the fridge"
					return
				home.fridge_users[id] = resident
				using_fridge = id
				var appliances := meal_appliances()
				for offset in appliances.size():
					var index := (next_appliance+offset) % appliances.size()
					var target: Dictionary = appliances[index]
					if appliance_free(target.key) and route_to(home.editor.center(target.at),"Taking ingredients to the kitchen"):
						cook_slot = target
						next_appliance = index+1
						return
			if not is_instance_valid(food):
				if cooked_dish.is_empty():
					food = Art.oval(resident.visual,Vector3(.17,.62,.39),Vector3(.18,.18,.18),"df7652")
					Art.oval(food,Vector3(.1,.5,0),Vector3(.52,.24,.4),"749f65")
				else:
					food = Kitchen.bite(resident.visual,cooked_dish)
					food.position = Vector3(.22,.61,.37)
				if not using_fridge.is_empty() and carry_meal_to_seat():
					return
			if not meal_seat.is_empty():
				var bed: bool = home.editor.pieces[meal_seat.key][0] == "Bed"
				if can_use_meal_seat(meal_seat,bed):
					var toward: Vector3 = home.editor.center(meal_seat.face)-home.editor.center(meal_seat.at)
					var seat := table_seat_position(meal_seat,.12)
					if meal_seat.has("chair"):
						toward = home.editor.center(meal_seat.face)-seat
					if bed:
						seat = home.editor.center(meal_seat.face) - toward.normalized() * .16 + Vector3.UP * .45
						toward = -toward
					resident.sit(seat)
					resident.visual.rotation.y = atan2(toward.x,toward.z)
				else:
					meal_seat = {}
					if carry_meal_to_seat():
						return
			timer = ACTIVITY_SECONDS[action]
			if not cooked_dish.is_empty():
				message = "Eating " + Kitchen.DISH[cooked_dish]
			elif not carried_meal.is_empty():
				message = "Eating garden vegetables" if carried_meal == "produce" else "Eating a bakery pastry"
			else:
				message = "Eating breakfast" if morning_action == "Eat" else "Eating from the fridge"
			food.position.y = .77
		"Sleep":
			if not slot.is_empty() and not can_sleep_in(slot):
				if direct_fixture != null:
					finish(false)
				else:
					retry = .45
					message = "Waiting for the bed"
				return
			timer = ACTIVITY_SECONDS[action]
			sleep_pose()
		"Exercise":
			timer = ACTIVITY_SECONDS[action]
			message = "Working out"
		"Water plant":
			timer = ACTIVITY_SECONDS[action]
			message = "Watering the plant"
			food = Art.oval(resident.visual,Vector3(.19,.60,.41),Vector3(.22,.21,.27),"7ba9ba")
			Art.box(food,Vector3(0,.08,.54),Vector3(.22,.22,1.03),"84bacc").rotation.x = .48
		"Play":
			timer = ACTIVITY_SECONDS[action]
			message = "Playing"
			food = Art.oval(resident.visual,Vector3(.24,.62,.36),Vector3(.24,.24,.24),"e5ba70")
		"Wash":
			if slot not in home_bathtub_slots() or not bathtub_free(slot.key):
				finish(false)
				return
			var tub: Node3D = home.editor.nodes[slot.key]
			resident.visual.rotation.y = tub.rotation.y
			resident.visual.position = tub.position - resident.position + Vector3.DOWN*.16
			bath_steam = HomeArt.start_bath_steam(tub)
			timer = ACTIVITY_SECONDS[action]
			message = "Soaking in the bathtub"
		"Chat":
			if not at_chat_spot:
				chat_wait = 30.0
				at_chat_spot = true
				if chat_bench != null:
					resident.sit(home.bench_seat(chat_bench,bench_index))
					resident.visual.rotation.y = chat_bench.rotation.y
			if home.routines[chat_partner].at_chat_spot:
				if chat_bench == null:
					facing = chat_partner.position-resident.position
					resident.visual.rotation.y = atan2(facing.x,facing.z)
					timer = ACTIVITY_SECONDS[action]
					message = "Chatting with " + chat_partner.resident_name
				else:
					timer = 10.0
					message = "Sharing the bench with " + chat_partner.resident_name
			else:
				message = "Waiting for " + chat_partner.resident_name
		_:
			timer = 1.6 if groceries else 2.2
			message = "Putting groceries away" if groceries else "Buying groceries"

func sleep_pose() -> void:
	message = "Resting"
	if not slot.is_empty():
		message = "Sleeping in bed"
		var bed: Node3D = home.editor.nodes[slot.key]
		resident.visual.rotation.y = bed.rotation.y
		resident.visual.position = bed.position + bed.basis.z * 1.0 + Vector3.UP * .55 - resident.position
	resident.visual.rotation.x = -PI/2

func finish(completed: bool, award_visit := true) -> void:
	var action := queue[0]
	if action == morning_action:
		morning_action = ""
	if action == BOBA_WALK:
		boba_remaining = 0.0
	if action == LAUNDRY:
		finish_laundry(completed)
		return
	if action == PUT_AWAY:
		finish_floor_laundry(completed)
		return
	if action == "Chat":
		resolve_chat(completed)
		return
	if action.begins_with(LEAVE_MAKEUP):
		queue.pop_front()
		plan()
		return
	if action.begins_with(FACILITY):
		var type: String = home.facility_type(visit_id)
		if completed and award_visit and type == Facilities.HOME_MEAL:
			var fridge: String = home.home_meal_fridge(visit_id)
			completed = not fridge.is_empty()
			if completed:
				home.set_food(fridge,home.food_stock(fridge)-2)
		if completed and award_visit and type in Facilities.STOCKED_MEAL_VENUES:
			completed = home.consume_dining_portions(visit_id,1 if outing_partner == null else 2)
		var needs_restored := visit_needs(type) if completed else []
		var outcome := ""
		if completed and award_visit and exam != null:
			var clinic = home.graph.structure_rooms.get(visit_id)
			if clinic != null and clinic.fixtures.has(Facilities.STICKER_DISPENSER):
				var sticker: int = resident.clinic_sticker % resident.Clinic.STICKERS.size()
				resident.set_clinic_sticker(sticker+1)
				outcome = "Got a sticker · " + resident.Clinic.STICKERS[sticker]
		if completed and award_visit and type in Facilities.LEISURE_VENUES + [Facilities.PASTRIES]:
			outcome = home.leisure.finish_visit(type,visit_id,slot,resident,outing_partner)
		if outing_partner != null:
			var partner = home.routines[outing_partner]
			var companion_needs: Array = partner.visit_needs(type)
			outing_partner = null
			partner.outing_partner = null
			partner.finish(completed,false)
			if completed:
				if not outcome.is_empty() and partner.queue.is_empty():
					partner.message = outcome
				for need: String in companion_needs:
					partner.needs[need] = 100.0
		outing_arrived = false
		stop_using()
		if completed and slot.get("waiting",false):
			plan()
			return
		if completed:
			for need: String in needs_restored:
				needs[need] = 100.0
			if type == "Gym":
				var trainer = home.serving_worker(visit_id)
				if trainer != null:
					home.routines[trainer].needs["Fitness"] = 100.0
			if type == Facilities.SCHOOL:
				last_class_day = floori(home.game_time/home.DAY)
		queue.pop_front()
		if completed and type == Facilities.MAKEUP:
			resident.apply_blush()
			queue.push_front(LEAVE_MAKEUP+visit_id)
		plan()
		if queue.is_empty():
			if not completed:
				message = {Facilities.MOVIE_NIGHT:"Movie night ended",Facilities.HOME_MEAL:"Home meal canceled"}.get(type,"Facility unavailable · visit canceled")
			elif not outcome.is_empty():
				message = outcome
		home.save_in = 0.0
		return
	if not stand_visit.is_empty() and home.serving_worker(stand_visit) == null:
		completed = false
	if action.begins_with(VISIT):
		if completed:
			home.stand_purchase(resident)
		stop_using()
		queue.pop_front()
		plan()
		home.save_in = 0.0
		return
	if completed and action.begins_with(REFILL) and resident not in home.refill_members(action.trim_prefix(REFILL)):
		completed = false
	var refill_shopping := action.begins_with(REFILL) and not refill_product.is_empty()
	if action.begins_with(SHOPPING) or refill_shopping:
		var product := refill_product if refill_shopping else action.trim_prefix(SHOPPING)
		if completed and shopping_step == 2:
			# Save the purchase and the return leg together to avoid a second charge on reload.
			shopping_step = 3
			completed = home.checkout(resident,checkout_plot,product)
			if completed:
				stop_using()
				plan()
				return
			shopping_step = 2
		if completed and shopping_step < 2:
			if shopping_step == 0:
				show_trolley()
			elif has_trolley():
				Art.box(trolley,Vector3(0,.38,.05),Vector3(.2,.17,.18),"edbb73")
			shopping_step += 1
			stop_using()
			plan()
			return
		if refill_shopping and shopping_step == 3:
			start_delivery()
			return
		clear_shopping()
		stop_using()
		queue.pop_front()
		plan()
		if queue.is_empty():
			message = ("Bought "+product if completed else "Shopping stopped")
		return
	if completed and action.begins_with(REFILL):
		if not groceries:
			start_delivery()
			return
		home.set_food(action.trim_prefix(REFILL),home.CAPACITY)
	elif completed:
		if action == COOK:
			needs.Hunger = snack_fullness()
		if action == TAKEAWAY:
			needs["Hunger"] = 100.0
		if action == "Eat" and not carried_meal.is_empty():
			home.leisure.add(resident,carried_meal,-1)
		if action == "Exercise":
			needs["Fitness"] = 100.0
		if not using_fridge.is_empty():
			home.set_food(using_fridge,home.food_stock(using_fridge)-1)
		for need: String in ACTIVITIES:
			if ACTIVITIES[need] == action:
				needs[need] = meal_fullness() if action == "Eat" else 100.0
	stop_using()
	groceries = false
	if is_instance_valid(grocery_bag):
		grocery_bag.queue_free()
		grocery_bag = null
	queue.pop_front()
	plan()
	home.save_in = 0.0
