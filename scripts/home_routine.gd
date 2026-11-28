extends RefCounted

const Resident = preload("res://scripts/resident.gd")
const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const DoctorExam = preload("res://scripts/doctor_exam.gd")
const SkinCare = preload("res://scripts/skin_care.gd")
const DECAY := {"Hunger":1.15,"Tiredness":.64,"Boredom":.53,"Friendship":.46,"Hygiene":.41,"Fitness":.30,"Health":.23,"Beauty":.27,"Skin care":.34}
const ACTIVITIES := {"Hunger":"Eat","Tiredness":"Sleep","Boredom":"Play","Friendship":"Chat","Hygiene":"Wash"}
const ACTIVITY_SECONDS := {"Eat":2.8,"Sleep":4.0,"Play":3.2,"Chat":4.4,"Wash":2.7,"Exercise":4.0,"Water plant":2.0}
const FACILITY_SECONDS := 4.0
const SHOPPING := "Buy: "
var checkout_plot := -1
var shopping_step := 0
var trolley: Node3D
var refill_product := ""
var grocery_bag: Node3D
const REFILL := "Refill fridge:"
const VISIT := "Visit stand:"
var work_id := ""
var stand_visit := ""
const FACILITY := "Visit facility:"
const LEAVE_MAKEUP := "Leave makeup shop:"
var visit_id := ""
var waited_for_doctor := false
var exam: DoctorExam
var skin_care: SkinCare
var service_call := ""
var restock_register := -1
var restock_fixture := ""
var stocking_time := 0.0
var restock_retry := 0.0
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
var food: MeshInstance3D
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
var chat_response := ""
var chat_destination = null
var chat_bench: Node3D
var bench_index := 0
var next_bench_visit := 0.0
var social_cooldown := 9.0
var being_carried := false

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
	return {
		"needs": needs.duplicate(),
		"class_day":last_class_day,
		"blush":resident.has_blush,
		"queue": saved_queue,
		"position": resident.sit_anchor if resident.sitting else resident.position,
		"groceries": groceries,
		"refill_trip": [checkout_plot,shopping_step,refill_product] if not refill_product.is_empty() else [],
		"chat_partner": chat_partner.resident_id if chat_partner != null and chat_bench == null else "",
		"chat_tone": chat_tone,
		"nearby_chat": nearby_chat,
		"chat_remaining": chat_remaining,
		"chat_destination": chat_destination if chat_bench == null else null,
	}

func restore(state: Dictionary, residents_by_id: Dictionary) -> void:
	if state.get("blush",false) == true:
		resident.apply_blush()
	var day = state.get("class_day",-1)
	if day is int:
		last_class_day = day
	var saved_needs = state.get("needs")
	if saved_needs is Dictionary:
		for need: String in needs:
			var value = saved_needs.get(need)
			if (value is float or value is int) and is_finite(float(value)):
				needs[need] = clampf(value,0.0,100.0)
	var at = state.get("position")
	if at is Vector3 and at.is_finite():
		resident.position = Vector3(at.x,0,at.z)
	var actions = state.get("queue")
	if actions is Array:
		for action in actions:
			if not action is String or action in queue:
				continue
			if action in ACTIVITIES.values() or (action.begins_with(REFILL) and resident in home.refill_members(action.trim_prefix(REFILL))) or (action.begins_with(VISIT) and home.stands.has(action.trim_prefix(VISIT))):
				queue.append(action)
			elif action.begins_with(FACILITY) and home.can_visit(action.trim_prefix(FACILITY),resident):
				queue.append(action)
			elif resident.has_blush and action.begins_with(LEAVE_MAKEUP) and home.facility_type(action.trim_prefix(LEAVE_MAKEUP)) == Facilities.MAKEUP:
				queue.append(action)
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
			var remaining = state.get("chat_remaining",ACTIVITY_SECONDS["Chat"])
			if nearby_chat:
				chat_remaining = clampf(remaining,.01,ACTIVITY_SECONDS["Chat"]) if remaining is float and is_finite(remaining) else ACTIVITY_SECONDS["Chat"]
		var destination = state.get("chat_destination")
		if destination is Vector3 and destination.is_finite():
			chat_destination = destination

func happiness() -> float:
	var total := 0.0
	for value: float in needs.values():
		total += value
	return total / needs.size()

func need_rates() -> Dictionary:
	var active := timer > 0 and not nearby_chat
	var action := queue[0] if active and not queue.is_empty() else ""
	var seconds: float = ACTIVITY_SECONDS.get(action,0.0)
	var recovered: Array = ["Fitness"] if action == "Exercise" else []
	if active and not visit_id.is_empty() and not slot.get("waiting",false) and (home.facility_type(visit_id) != "Doctor" or waited_for_doctor):
		recovered = Facilities.TYPES.get(home.facility_type(visit_id),{}).get("needs",[])
		seconds = FACILITY_SECONDS
	var rates := {}
	var total := 0.0
	for need: String in needs:
		var rate: float = -DECAY[need]*(.25 if not work_id.is_empty() else 1.0) if needs[need] > 0 else 0.0
		if seconds > 0 and (ACTIVITIES.get(need) == action or need in recovered):
			rate = (100.0-needs[need])/seconds
		rates[need] = rate
		total += rate
	rates["Happiness"] = total / needs.size()
	return rates

func issue() -> String:
	if not bed_id.is_empty():
		var residence = home.bed_plot(bed_id)
		if residence == null:
			return "Their assigned bed is missing."
		if not residence.beds.has(bed_id):
			return "Can’t reach their bed."
	return activity_error

func move_in(bed: String) -> void:
	bed_id = bed
	request("Eat")
	request("Sleep")

func request(action: String) -> void:
	if action != "Chat" and chat_bench != null:
		resolve_chat(false)
	if action not in queue:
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
	if action == "Chat" and chat_partner != null:
		resolve_chat(false)
		return
	if not queue.is_empty() and queue[0] == action:
		finish(false)
	else:
		queue.erase(action)

func reassign_bed(bed: String) -> void:
	bed_id = bed
	if not queue.is_empty() and queue[0] == "Sleep":
		stop_using()
		plan()
	elif not bed.is_empty():
		request("Sleep")

func refresh() -> void:
	clear_store_restock()
	if chat_bench != null:
		resolve_chat(false)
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
		if direct_fixture.is_queued_for_deletion() or home.editor.occupied_cells.has(slot.at) or not home.graph.edge(slot.at,slot.face).is_empty():
			finish(false)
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
	if stand_visit.is_empty() and timer > 0 and (slot.is_empty() or home.editor.pieces.has(slot.key)):
		var item: Array = home.editor.pieces.get(slot.get("key"),[])
		if slot.is_empty() or (item.size() == 3 and item[2] == slot.id):
			return
	stop_using()
	plan()

func choose_activity() -> void:
	if being_carried or nearby_chat or chat_preview or restock_register >= 0 or resident == home.controlled:
		return
	if not work_id.is_empty() or not queue.is_empty() or retry > 0 or resident.sitting:
		return
	if resident.is_child and last_class_day != floori(home.game_time/home.DAY):
		for id: String in home.graph.structure_types:
			if home.facility_type(id) == Facilities.SCHOOL and not home.visit_slot(id,resident).is_empty() and visit_facility(id):
				return
	if home.wants_blush(resident):
		var makeup_shop: String = home.preferred_makeup_shop(resident)
		if not makeup_shop.is_empty() and visit_facility(makeup_shop):
			return
	var lowest := 36.0
	var action := ""
	for need: String in needs:
		if needs[need] >= lowest:
			continue
		var venue := best_facility(need)
		if not venue.is_empty():
			lowest = needs[need]
			action = FACILITY+venue
			continue
		if not ACTIVITIES.has(need):
			continue
		if need == "Hunger" and not home.has_meal(resident):
			continue
		if need == "Friendship" and not home.routines.values().any(func(other): return other.can_chat_with(self)):
			continue
		lowest = needs[need]
		action = ACTIVITIES[need]
	if action == "Chat":
		home.find_social_chat(self,false)
	elif not action.is_empty():
		request(action)
	else:
		home.find_bench_meet(self)

func available_to_chat() -> bool:
	return (can_chat_in_place() and not chat_preview and work_id.is_empty() and queue.is_empty()
		and retry <= 0 and not resident.sitting and not groceries and checkout_plot < 0 and restock_register < 0)

func can_chat_with(other: RefCounted) -> bool:
	return self != other and resident != home.controlled and available_to_chat()

func can_chat_in_place() -> bool:
	return not being_carried and chat_partner == null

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
		chat_response = ""
	request("Chat")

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
	at_chat_spot = false
	queue.erase("Chat")
	if active:
		stop_using()
		plan()

func visit_facility(id: String) -> bool:
	var action := FACILITY+id
	if queue.has(action) or not home.can_visit(id,resident):
		return false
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
	var target: Dictionary = home.visit_slot(id,resident,type == "Doctor" and not waited_for_doctor)
	visit_id = id
	if not home.can_visit(id,resident):
		finish(false)
	elif not target.is_empty():
		route_to_slot(target,"Going to " + type.to_lower())
	else:
		if type == Facilities.MAKEUP:
			var waiting: Dictionary = home.makeup_wait_slot(id,resident)
			if not waiting.is_empty() and route_to_slot(waiting,"Waiting for the salon chair"):
				return
		retry = 1.0
		message = "Waiting for a free spot · " + type

func begin_facility_visit() -> void:
	var type: String = home.facility_type(visit_id)
	var action: String = Facilities.TYPES[type].activity
	if slot.get("waiting",false):
		timer = 1.0
		message = "Waiting for the salon chair"
		return
	var item: String = home.editor.pieces[slot.key][0]
	var facing: Vector3 = home.editor.center(slot.face)-resident.position
	resident.visual.rotation.y = atan2(facing.x,facing.z)
	message = action
	timer = FACILITY_SECONDS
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
			timer = 2.5
			var chair: Node3D = home.editor.nodes[slot.key]
			resident.sit(chair.position + Vector3.UP*.35)
			resident.visual.rotation.y = chair.rotation.y
		"Student desk","Café table","Dining table":
			resident.sit(resident.position + Vector3.UP*.25)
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
	var route: Array[Vector3] = home.town_route(resident.position,home.editor.center(target.at))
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

func route_to(at: Vector3, activity: String) -> bool:
	waypoints = home.town_route(resident.position,at)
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
		var route: Array[Vector3] = home.town_route(resident.position,source.at)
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

func plan() -> void:
	if being_carried or not work_id.is_empty():
		return
	service_call = ""
	waypoints.clear()
	stand_visit = ""
	visit_id = ""
	slot = {}
	at_chat_spot = false
	activity_error = ""
	if queue.is_empty():
		message = "Free time"
		return
	manual_seat = null
	resident.stand()
	var action := queue[0]
	if action.begins_with(FACILITY):
		plan_facility(action.trim_prefix(FACILITY))
		return
	if action.begins_with(LEAVE_MAKEUP):
		var exit = home.workplace_exit(action.trim_prefix(LEAVE_MAKEUP),resident)
		if not exit is Vector3 or not route_to(exit,"Showing off rosy cheeks"):
			finish(false)
		return
	waited_for_doctor = false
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
		"Eat":
			var residence = home.bed_plot(bed_id)
			if residence != null:
				for id: String in residence.fridges:
					if home.can_use_fridge(resident,residence) and home.food_stock(id) > 0 and route_to_slot(residence.fridges[id],"Walking home · eat"):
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
			if not bed_id.is_empty():
				activity_error = "Can’t reach their bed."
			if route_to(home.outdoor_spot(resident.position),"Finding a place to rest"):
				return
		"Play":
			if route_to(home.outdoor_spot(resident.position),"Finding space to play"):
				return
		"Wash":
			if route_to(home.outdoor_spot(resident.position),"Finding space to wash up"):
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
			"Wash":"Can’t reach the wash station.",
			"Chat":"Can’t reach the meeting spot.",
		}.get(action,"Can’t complete the grocery delivery." if groceries else "Can’t reach the grocer to buy food.")

func can_start_direct_action() -> bool:
	return timer <= 0 and using_fridge.is_empty() and checkout_plot < 0 and not groceries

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
			(other.timer > 0 and other.slot.get("key") == target.key and not other.queue.is_empty() and other.queue[0] == "Sleep")))

func can_use_meal_seat(target: Dictionary, bed: bool) -> bool:
	if bed and not can_sleep_in(target):
		return false
	return not home.routines.values().any(func(other):
		return other != self and (other.meal_seat.get("at") == target.at or
			(other.resident.sitting and home.editor.cell_at(other.resident.sit_anchor) == target.at)))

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
	clear_store_restock()
	if chat_partner != null:
		resolve_chat(false)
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
	clear_store_restock()
	manual_seat = node
	at_chat_spot = false
	resident.sit(at)
	resident.visual.rotation.y = angle
	message = label

func stand_up() -> void:
	if chat_bench != null:
		resolve_chat(false)
		return
	manual_seat = null
	resident.stand()
	plan()

func stop_using() -> void:
	if exam != null:
		exam.stop()
		exam = null
	if skin_care != null:
		resident.head_space.remove_child(skin_care)
		skin_care.queue_free()
		skin_care = null
		resident.head_joint.rotation.x = 0.0
	if (not visit_id.is_empty() or not meal_seat.is_empty()) and resident.sitting:
		resident.stand()
	meal_seat = {}
	timer = 0.0
	direct_fixture = null
	direct_only = false
	if not using_fridge.is_empty():
		home.fridge_users.erase(using_fridge)
		using_fridge = ""
	if is_instance_valid(food):
		food.queue_free()
		food = null
	resident.visual.rotation.x = 0.0
	resident.visual.position = Vector3.ZERO

func walk_route(delta: float) -> bool:
	while not waypoints.is_empty() and resident.position.distance_to(waypoints[0]) < .07:
		waypoints.pop_front()
	if waypoints.is_empty():
		return false
	var difference := waypoints[0]-resident.position
	resident.walk(difference.limit_length(Resident.WALK_SPEED*delta)/(Resident.WALK_SPEED*delta),delta)
	return true

func tick_work(delta: float) -> bool:
	var job: String = home.service_job(resident)
	var investigating: bool = not job.is_empty() and home.crime.get("id") == job
	if job != work_id or investigating != investigating_crime:
		clear_store_restock()
		var previous_job := work_id
		work_id = job
		investigating_crime = investigating
		waypoints.clear()
		investigation_time = 0.0
		duty_retry = 0.0
		if job.is_empty():
			if not previous_job.is_empty():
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
	var owner: CharacterBody3D = home.parcel_owner() if investigating else null
	var target: Vector3 = home.case_target(owner) if investigating else home.service_target(job)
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
			message = "Serving customers · " + venue
		return true
	if waypoints.is_empty():
		duty_retry = maxf(0.0,duty_retry-delta)
		if duty_retry > 0:
			return true
		var activity := "Called to " + venue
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

func tick(delta: float, manual: Vector3) -> void:
	social_cooldown = maxf(0.0,social_cooldown-delta)
	for need: String in needs:
		needs[need] = maxf(0.0,needs[need]-DECAY[need]*delta*(.25 if not work_id.is_empty() else 1.0))
	if manual.length_squared() > .01:
		if chat_partner != null:
			resolve_chat(false)
		clear_store_restock()
		manual_seat = null
		if direct_fixture != null:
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
	if direct_fixture == null and (tick_work(delta) or tick_restock(delta)):
		return
	if manual_seat != null:
		resident.walk(Vector3.ZERO,delta)
		return
	if (not visit_id.is_empty() and not home.can_visit(visit_id,resident)) or (
		not service_call.is_empty() and (not home.workplace_ready(service_call) or resident in home.workplace_staff(service_call))):
		finish(false)
		return
	if not service_call.is_empty():
		var worker: CharacterBody3D = home.serving_worker(service_call)
		if timer > 0 and (worker == null or (exam != null and worker != exam.doctor)):
			stop_using()
		if timer <= 0:
			begin_use()
			resident.walk(Vector3.ZERO,delta)
			return
	if timer > 0:
		var exercising: bool = queue[0] == "Exercise" or (not visit_id.is_empty() and home.facility_type(visit_id) == "Gym")
		if not visit_id.is_empty() or exercising or resident.sitting or queue[0] == "Chat":
			resident.walk(Vector3.ZERO,delta)
		if exercising:
			for arm: Node3D in resident.arms:
				arm.rotation.x = -0.55 + .45 * sin(timer * 6.0)
		if exam != null:
			message = exam.caption
		if skin_care != null:
			var elapsed := FACILITY_SECONDS-timer
			var relaxing := smoothstep(.2,1.03,elapsed)*(1.0-smoothstep(2.55,3.25,elapsed))
			resident.head_joint.rotation.x -= .18*relaxing
			skin_care.pose(elapsed)
			if elapsed >= 3.2:
				message = "Finishing with blush"
		timer -= delta
		if timer <= 0:
			finish(true)
		return
	if not waypoints.is_empty():
		if not walk_route(delta):
			if queue.is_empty():
				message = "Free time"
			else:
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
	if action.begins_with(FACILITY):
		if not slot.get("waiting",false) and not waited_for_doctor and service_call != visit_id:
			home.record_visitor(visit_id,resident)
		if slot.get("waiting",false) or await_service(visit_id):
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
	if action.begins_with(VISIT):
		timer = ACTIVITY_SECONDS["Eat"]
		var kind: String = home.stands[stand_visit].name
		message = "Eating at the food cart" if kind == "Fast food cart" else "Buying groceries"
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
			if not is_instance_valid(food):
				food = Art.oval(resident.visual,Vector3(.17,.62,.39),Vector3(.18,.18,.18),"df7652")
				Art.oval(food,Vector3(.1,.5,0),Vector3(.52,.24,.4),"749f65")
				if not using_fridge.is_empty() and carry_meal_to_seat():
					return
			if not meal_seat.is_empty():
				var bed: bool = home.editor.pieces[meal_seat.key][0] == "Bed"
				if can_use_meal_seat(meal_seat,bed):
					var toward: Vector3 = home.editor.center(meal_seat.face)-home.editor.center(meal_seat.at)
					var seat := resident.position + Vector3.UP * .12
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
			message = "Eating at the food cart" if slot.is_empty() else "Eating from the fridge"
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
			message = "Resting"
			if not slot.is_empty():
				message = "Sleeping in bed"
				var bed: Node3D = home.editor.nodes[slot.key]
				resident.visual.rotation.y = bed.rotation.y
				resident.visual.position = bed.position + bed.basis.z * 1.0 + Vector3.UP * .55 - resident.position
			resident.visual.rotation.x = -PI/2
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
			timer = ACTIVITY_SECONDS[action]
			message = "Washing up"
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

func finish(completed: bool) -> void:
	var action := queue[0]
	if action == "Chat":
		resolve_chat(completed)
		return
	if action.begins_with(LEAVE_MAKEUP):
		queue.pop_front()
		plan()
		return
	if action.begins_with(FACILITY):
		var type: String = home.facility_type(visit_id)
		stop_using()
		if completed and slot.get("waiting",false):
			plan()
			return
		if completed and type == "Doctor" and not waited_for_doctor:
			waited_for_doctor = true
			plan()
			return
		if completed:
			for need: String in Facilities.TYPES[type].needs:
				needs[need] = 100.0
			if type == "Gym":
				var trainer = home.serving_worker(visit_id)
				if trainer != null:
					home.routines[trainer].needs["Fitness"] = 100.0
			if type == Facilities.SCHOOL:
				last_class_day = floori(home.game_time/home.DAY)
		waited_for_doctor = false
		queue.pop_front()
		if completed and type == Facilities.MAKEUP:
			resident.apply_blush()
			queue.push_front(LEAVE_MAKEUP+visit_id)
		plan()
		if queue.is_empty() and not completed:
			message = "Facility unavailable · visit canceled"
		home.save_in = 0.0
		return
	if not stand_visit.is_empty() and home.serving_worker(stand_visit) == null:
		completed = false
	if action.begins_with(VISIT):
		if completed:
			if home.stands[stand_visit].name == "Fast food cart":
				needs["Hunger"] = 100.0
			else:
				home.stand_purchase(resident)
		stop_using()
		queue.pop_front()
		plan()
		home.save_in = 0.0
		return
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
		if action == "Exercise":
			needs["Fitness"] = 100.0
		if not using_fridge.is_empty():
			home.set_food(using_fridge,home.food_stock(using_fridge)-1)
		for need: String in ACTIVITIES:
			if ACTIVITIES[need] == action:
				needs[need] = 100.0
	stop_using()
	groceries = false
	if is_instance_valid(grocery_bag):
		grocery_bag.queue_free()
		grocery_bag = null
	queue.pop_front()
	plan()
	home.save_in = 0.0
