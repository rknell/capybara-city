extends RefCounted

const Resident = preload("res://scripts/resident.gd")
const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const FacilityArt = preload("res://scripts/facility_art.gd")
const BobaOrder = preload("res://scripts/boba_order.gd")
const Playground = preload("res://scripts/playground_art.gd")
const SpringsVisit = preload("res://scripts/springs_visit.gd")
const ClothesVisit = preload("res://scripts/clothes_visit.gd")
const DoctorExam = preload("res://scripts/doctor_exam.gd")
const SkinCare = preload("res://scripts/skin_care.gd")
const PotteryVisit = preload("res://scripts/pottery_visit.gd")
const SkincareVisit = preload("res://scripts/skincare_visit.gd")
const Kitchen = preload("res://scripts/kitchen_art.gd")
const HomeArt = preload("res://scripts/home_art.gd")
const DECAY := {"Hunger":1.15,"Tiredness":.64,"Boredom":.53,"Friendship":.46,"Hygiene":.41,"Fitness":.30,"Health":.23,"Beauty":.27,"Skin care":.34}
const LOW_NEED := 36.0
const REPEATED_FUN_RECOVERY := .6
const ACTIVITIES := {"Hunger":"Eat","Tiredness":"Sleep","Boredom":"Play","Friendship":"Chat","Hygiene":"Wash"}
const TownSky = preload("res://scripts/town_sky.gd")
const WATCH_GARDEN := "Watch the pond"
const WATCH_SUNSET := "Watch the sunset"
const WATER_PLANTER := "Water window flowers"
const WATERING_SECONDS := 5.0
const ACTIVITY_SECONDS := {"Eat":2.8,"Sleep":4.0,"Play":3.2,"Chat":4.4,"Wash":2.7,"Exercise":4.0,"Water plant":2.0}
const BED_UNREACHABLE := "Can’t reach their bed."
const GROCER_UNAVAILABLE := "Needs a reachable grocer with stock."
const FACILITY_SECONDS := 4.0
const RESTOCK_SECONDS := 1.8
const DROP_ORANGES := "Drop off oranges"
const DRINK_SECONDS := 5.0
const CASE_QUESTION_SECONDS := 2.0
const CASE_TALK_DISTANCE := 1.2
const GYM_SECONDS := 6.0
# Joint angles are pitch and roll, except for the head, which uses pitch and yaw.
const GYM_POSES := {
	"Yoga": [
		# Reach overhead, side stretch, then balance on each foot.
		{"arms":[Vector2(-.22,-2.47),Vector2(-.22,2.47)],"head":Vector2(-.20,0)},
		{"body":Vector2(0,.30),"arms":[Vector2(0,-.55),Vector2(-.26,2.35)],"head":Vector2(-.13,-.18)},
		{"body":Vector2(.05,.09),"arms":[Vector2(0,-1.42),Vector2(0,1.42)],"legs":[Vector2(-.93,-.38),Vector2.ZERO]},
		{"body":Vector2(.05,-.09),"arms":[Vector2(-.38,-2.43),Vector2(-.38,2.43)],"legs":[Vector2.ZERO,Vector2(-.93,.38)]},
	],
	"Aerobics": [
		# Load the jump, hit a star shape, then drive each knee.
		{"body":Vector2(.28,0),"arms":[Vector2(.60,-.15),Vector2(.60,.15)],"legs":[Vector2(-.28,-.14),Vector2(-.28,.14)]},
		{"lift":.26,"body":Vector2(-.10,0),"arms":[Vector2(-.35,-2.22),Vector2(-.35,2.22)],"legs":[Vector2(0,-.40),Vector2(0,.40)]},
		{"lift":.055,"body":Vector2(.14,.10),"arms":[Vector2(.45,-.16),Vector2(-1.58,.28)],"legs":[Vector2(-1.10,-.05),Vector2.ZERO]},
		{"lift":.055,"body":Vector2(.14,-.10),"arms":[Vector2(-1.58,-.28),Vector2(.45,.16)],"legs":[Vector2.ZERO,Vector2(-1.10,.05)]},
	],
	"Weights": [
		# Curl each dumbbell, brace with both at shoulder height, then press overhead.
		{"body":Vector2(-.12,.09),"arms":[Vector2(-1.78,-.30),Vector2(-.22,.23)],"head":Vector2(.14,-.26)},
		{"body":Vector2(-.12,-.09),"arms":[Vector2(-.22,-.23),Vector2(-1.78,.30)],"head":Vector2(.14,.26)},
		{"body":Vector2(.08,0),"arms":[Vector2(-1.45,-.38),Vector2(-1.45,.38)],"legs":[Vector2(0,-.12),Vector2(0,.12)]},
		{"body":Vector2(-.09,0),"arms":[Vector2(-2.83,-.40),Vector2(-2.83,.40)],"head":Vector2(-.24,0)},
	],
	"Dance": [
		# Step left, step right, pull in for a twirl, then strike a finishing pose.
		{"turn":-.55,"body":Vector2(.05,.20),"arms":[Vector2(-1.40,-.58),Vector2(-.27,.78)],"legs":[Vector2(-.64,-.22),Vector2.ZERO]},
		{"turn":.51,"body":Vector2(.07,-.24),"arms":[Vector2(-.26,-.86),Vector2(-1.27,.85)],"legs":[Vector2.ZERO,Vector2(-.74,.21)]},
		{"lift":.11,"body":Vector2(-.07,0),"arms":[Vector2(-1.02,.20),Vector2(-1.23,-.22)],"legs":[Vector2(-.38,0),Vector2.ZERO]},
		{"turn":-.28,"body":Vector2(-.05,.19),"arms":[Vector2(-.32,-1.08),Vector2(-.50,2.65)],"legs":[Vector2.ZERO,Vector2(-.53,.32)],"head":Vector2(-.15,-.18)},
	],
}
const WAITING_CHAIR_SIT_SECONDS := .4
const DOCTOR_SCALE_SECONDS := 1.8
enum StickerStep { FETCH, DISPENSE, RETURN, APPLY }
const DISPENSE_SECONDS := 1.05
const APPLY_STICKER_SECONDS := .9
const TOY_PLAY_SECONDS := 2.0
const CAFE_SECONDS := 6.0
const COFFEE_REST := Vector3(.17,.44,.65)
const CAKE_REST := Vector3(-.17,.47,.65)
const COOK := "Use kitchen appliance"
const LAUNDRY := "Laundry"
const PUT_AWAY := "Put away floor laundry"
const STORE_SKINCARE := "Take skincare home"
const SKINCARE_GRIP := Vector3(.105,-.36,.13)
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
var laundry_collected := false
var laundry_contribution_day := -1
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
const MAX_SHOPPING_STOPS := 8
const TROLLEY_CAPACITY := 6
const TROLLEY_ROLLING := Vector3(0,0,.64)
var shopping_stops: Array[Vector4i] = []
var shopping_order: Array[String] = []
var bakery_waiting := false
var bakery_elapsed := 0.0
var bakery_loaf: Node3D
var trolley: Node3D
var trolley_basket: Node3D
var grocery_pickup: Node3D
var refill_product := ""
var grocery_bag: Node3D
var clothes_bag: Node3D
var fitting: ClothesVisit
var fitting_compliment := ""
const REFILL := "Refill fridge:"
const VISIT := "Visit stand:"
const POTTERY_DELIVERY := "Deliver shelved pottery"
const TAKEAWAY := "Eat takeaway"
const BOBA_WALK := "Walk with boba"
const BOBA_SECONDS := 10.0
var boba_remaining := 0.0
var boba_order: BobaOrder
var work_id := ""
var stand_visit := ""
const FACILITY := "Visit facility:"
const LEAVE_MAKEUP := "Leave makeup shop:"
const LEAVE_CINEMA := "Leave cinema:"
const DISCARD := "Dispose of rubbish:"
const CINEMA_DISCARD_SECONDS := .85
const CINEMA_RUBBISH_PICKUP_SECONDS := .62
var visit_id := ""
var pottery: PotteryVisit
var pottery_retry := 0.0
var gym_activity := ""
var gym_facing := 0.0
var gym_floor := 0.0
var springs: SpringsVisit
var outing_partner: CharacterBody3D
var outing_arrived := false
var playground_used := {}
var playground_single := false
var playground_started := 0.0
var collecting_ticket := false
var cinema_snack_stop := {}
var cinema_snack_order := ""
var cinema_snack_preference := ""
var cinema_refreshments: Node3D
var cinema_bite: Node3D
var cinema_spill: Node3D
var cinema_dropped := 0
var cinema_vacuum: Node3D
var cinema_vacuum_time := 0.0
var cinema_swept_room = null
var cinema_rubbish_task := {}
var cinema_rubbish_elapsed := 0.0
var cinema_rubbish_origin := Vector3.ZERO
var cinema_serving := 0.0
var cinema_serving_prop: Node3D
const CINEMA_SERVE_SECONDS := 2.7
var counter_line := {}
var cafe_order := ""
var cafe_work := {}
var cafe_work_prop: Node3D
var cafe_brew_cup: Node3D
var cafe_machine_steam: CPUParticles3D
var cake_crumbs: Node3D
var picnic_grill := {}
var picnic_cooking: Node3D
var picnic_cooked := false
var carried_meal := ""
var next_outing := {}
var recent_leisure: Array[String] = []
var doctor_wait := -1.0
var clinic_scale := {}
var sticker_doctor: CharacterBody3D
var sticker_patient: CharacterBody3D
var sticker_dispenser: Node3D
var sticker_prop: Node3D
var sticker_step := StickerStep.FETCH
var sticker_elapsed := 0.0
var waiting_toys: Node3D
var exam: DoctorExam
var skin_care: SkinCare
var skincare_visit: SkincareVisit
var skincare_glow_day := -1
var skincare_in_hand := -1
var skincare_stored := 0
var skincare_carry: Node3D
var skincare_display: Node3D
var bath_steam: CPUParticles3D
var bath_seat := -1
var service_call := ""
var drinks_collected := false
var restock_register := -1
var restock_fixture := ""
var stocking_time := 0.0
var restock_retry := 0.0
var orange_tree := {}
var orange_pile: Node3D
var picked_orange_pile: Node3D
var farm_task := {}
var farm_crate: Node3D
var farm_deliveries := Vector2i(-1,0) # Day and completed deliveries.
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
var sport_id := ""
var opening_shop := ""
var opening_retry := 0.0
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
var takeaway_bench_id := ""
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
var sunset_attended_day := -1
var sunset_cuddle_arm: Node3D
var sunset_arm_rest := Transform3D.IDENTITY
var sunset_head_rest := 0.0
var sunset_head_position := Vector3.ZERO
var sunset_leaning := false
var social_cooldown := 9.0
var free_time_elapsed := 0.0
var chooses_own_activities := true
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
	saved_queue.erase(POTTERY_DELIVERY)
	saved_queue.erase(WATER_PLANTER)
	saved_queue.erase(WATCH_GARDEN)
	saved_queue.erase(WATCH_SUNSET)
	saved_queue.erase(FACILITY+Facilities.PRESENT_SHAKE)
	if direct_only:
		saved_queue.pop_front()
	if chat_bench != null:
		saved_queue.erase("Chat")
	if outing_partner != null or playground_single or visit_id in [Facilities.TREE_POSE,Facilities.PASTRIES,Facilities.DRINK_WATER]:
		saved_queue.erase(FACILITY+visit_id)
	return {
		"needs": needs.duplicate(),
		"activity_history": activity_history.duplicate(true),
		"recent_leisure": recent_leisure.duplicate(),
		"class_day":last_class_day,
		"laundry_contribution_day":laundry_contribution_day,
		"farm_deliveries":farm_deliveries,
		"bedtime_day":bedtime_day,
		"morning_day":morning_day,
		"morning_action":morning_action if not queue.is_empty() and queue[0] == morning_action else "",
		"evening_outing_day":evening_outing_day,
		"laundry_step":laundry_step,
		"laundry_collected":laundry_collected,
		"boba_remaining":boba_remaining,
		"takeaway_bench":takeaway_bench_id,
		"blush":resident.has_blush,
		"skincare_glow_day":skincare_glow_day,
		"skincare_products":Vector2i(skincare_in_hand,skincare_stored),
		"clinic_sticker":resident.clinic_sticker,
		"queue": saved_queue,
		"position": home.sports.saved_position(sport_id,resident) if not sport_id.is_empty()
			else (resident.sit_anchor if resident.sitting else resident.position),
		"groceries": groceries,
		"clothes_bag": is_instance_valid(clothes_bag),
		"refill_trip": [checkout_plot,shopping_step,refill_product] if not refill_product.is_empty() else [],
		"refill_stops": shopping_stops.duplicate() if not refill_product.is_empty() else [],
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
	var glow_day = state.get("skincare_glow_day",-1)
	if glow_day is int and glow_day == floori(home.game_time/home.DAY):
		skincare_glow_day = glow_day
		resident.set_skin_glow(true)
	var products = state.get("skincare_products")
	if products is Vector2i:
		skincare_in_hand = clampi(products.x,-1,SkincareVisit.PRODUCTS.size()-1)
		skincare_stored = clampi(products.y,0,(1 << SkincareVisit.PRODUCTS.size())-1)
	var sticker = state.get("clinic_sticker",0)
	if sticker is int:
		resident.set_clinic_sticker(sticker)
	var day = state.get("class_day",-1)
	if day is int:
		last_class_day = day
	var laundry_day = state.get("laundry_contribution_day",-1)
	if laundry_day is int:
		laundry_contribution_day = laundry_day
	var deliveries = state.get("farm_deliveries")
	if deliveries is Vector2i and deliveries.y >= 0:
		farm_deliveries = deliveries
	var saved_bedtime = state.get("bedtime_day",-1)
	if saved_bedtime is int:
		bedtime_day = saved_bedtime
	var saved_morning = state.get("morning_day",-1)
	if saved_morning is int:
		morning_day = saved_morning
	var saved_outing = state.get("evening_outing_day",-1)
	if saved_outing is int:
		evening_outing_day = saved_outing
	var saved_leisure = state.get("recent_leisure",[])
	if saved_leisure is Array:
		for activity in saved_leisure.slice(-2):
			if activity is String and not activity.is_empty():
				recent_leisure.append(Facilities.CLOTHES_SHOP if activity == Facilities.LEGACY_MALL else activity)
	var step = state.get("laundry_step")
	if step is int and step >= LaundryStep.WASH and step <= LaundryStep.STORE:
		laundry_step = step
	laundry_collected = laundry_step == LaundryStep.WASH and state.get("laundry_collected",false) == true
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
			elif action.begins_with(DISCARD) and home.recycling.buildings.has(action.trim_prefix(DISCARD)):
				queue.append(action)
			elif action == STORE_SKINCARE and skincare_in_hand >= 0:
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
	var saved_takeaway_bench = state.get("takeaway_bench","")
	if TAKEAWAY in queue and saved_takeaway_bench is String:
		takeaway_bench_id = saved_takeaway_bench
	var has_groceries = state.get("groceries",false)
	groceries = has_groceries is bool and has_groceries and not queue.is_empty() and queue[0].begins_with(REFILL)
	var trip = state.get("refill_trip",[])
	if not groceries and not queue.is_empty() and queue[0].begins_with(REFILL) and trip is Array and trip.size() == 3:
		if trip[0] is int and trip[0] >= 0 and trip[1] is int and trip[1] in [0,1,2,3] and trip[2] in home.PRODUCTS:
			checkout_plot = trip[0]
			shopping_step = trip[1]
			refill_product = trip[2]
			var stops = state.get("refill_stops",[])
			if shopping_step == 1 and stops is Array and stops.size() <= MAX_SHOPPING_STOPS:
				for key in stops:
					if key is Vector4i and key not in shopping_stops:
						shopping_stops.append(key)
			if shopping_step > 0:
				show_trolley()
				if shopping_step >= 2:
					stow_grocery(FacilityArt.grocery_item(trolley,refill_product))
	if groceries:
		show_grocery_bag()
	if state.get("clothes_bag",false) == true:
		receive_clothes_bag()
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
	if activity_error == GROCER_UNAVAILABLE and not home.services_open():
		activity_error = ""
	var now: float = home.game_time
	var activity := message
	if being_carried:
		activity = "Being carried"
	elif nearby_chat and is_instance_valid(chat_partner):
		activity = "Chatting with " + chat_partner.resident_name
	var detail := activity_error
	if not sport_id.is_empty():
		detail = home.sports.status(sport_id)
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
	if action == "Chat" and is_mayor_interview():
		action = ""
	var seconds: float = ACTIVITY_SECONDS.get("Eat" if action == TAKEAWAY else action,0.0)
	var recovered: Array = ["Fitness"] if action == "Exercise" else []
	var leisure := action if action == "Play" else ""
	if action == TAKEAWAY:
		recovered = ["Hunger"]
	if kitchen != null:
		recovered = ["Hunger"]
		seconds = Kitchen.SECONDS + (SNACK_SECONDS if action == COOK else 0.0)
	if active and not visit_id.is_empty() and picnic_grill.is_empty() and not slot.get("waiting",false):
		var type: String = home.facility_type(visit_id)
		recovered = visit_needs(type)
		seconds = visit_seconds(type)
		leisure = visit_leisure(type)
		if type == Facilities.PLAYGROUND and not playground_used.is_empty():
			recovered = recovered.filter(func(need): return need != "Boredom")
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
			elif need == "Boredom":
				rate *= fun_recovery(leisure)
		rates[need] = rate
		total += rate
	rates["Happiness"] = total / needs.size()
	return rates

static func visit_seconds(type: String) -> float:
	match type:
		Facilities.PRESENT_SHAKE:
			return 3.8
		Facilities.DRINK_WATER:
			return DRINK_SECONDS
		Facilities.CAFE:
			return CAFE_SECONDS
		Facilities.GYM:
			return GYM_SECONDS
		Facilities.CINEMA,Facilities.MOVIE_NIGHT:
			return 10.0
		Facilities.FISHING,Facilities.RESTAURANT,Facilities.SUSHI,Facilities.PICNIC,Facilities.POTTERY,Facilities.SPRINGS:
			return 7.0
	return FACILITY_SECONDS

func visit_needs(type: String) -> Array:
	if type in [Facilities.MOVIE_NIGHT,Facilities.DRINK_WATER,Facilities.PRESENT_SHAKE]:
		return []
	if type == Facilities.HOME_MEAL:
		return ["Hunger","Friendship"]
	if type == Facilities.PASTRIES:
		return ["Hunger","Friendship"] if outing_partner != null else ["Hunger"]
	if type == Facilities.BAKERY:
		return []
	if type in [Facilities.FISHING,Facilities.TREE_POSE]:
		return ["Boredom","Friendship"] if outing_partner != null else ["Boredom"]
	if type == Facilities.PLAYGROUND and outing_partner != null and outing_arrived and home.are_friends(resident,outing_partner):
		return Facilities.TYPES[type].needs + ["Friendship"]
	return Facilities.TYPES[type].needs

func visit_leisure(type: String) -> String:
	if type == Facilities.PLAYGROUND and playground_single:
		return slot.get("activity",type)
	return "" if type == Facilities.SCHOOL else type

func tired_of_leisure(activity: String) -> bool:
	return recent_leisure.size() == 2 and recent_leisure[0] == activity and recent_leisure[1] == activity

func fun_recovery(activity: String) -> float:
	return REPEATED_FUN_RECOVERY if not recent_leisure.is_empty() and recent_leisure.back() == activity else 1.0

func finish_leisure(activity: String) -> void:
	needs.Boredom = lerpf(needs.Boredom,100.0,fun_recovery(activity))
	if not activity.is_empty():
		recent_leisure.append(activity)
		if recent_leisure.size() > 2:
			recent_leisure.pop_front()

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
	if action == LAUNDRY and not can_do_laundry():
		return
	home.bus.dismount(resident)
	if not sport_id.is_empty():
		home.sports.finish(sport_id)
	home.recycling.cancel(resident)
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

func can_add_grocery(plot: int, product: String) -> bool:
	if home.product_stock(plot,product) <= shopping_order.count(product):
		return false
	if checkout_plot < 0:
		return not queue.any(func(action): return action.begins_with(REFILL))
	return checkout_plot == plot and shopping_step < 2 and not shopping_order.is_empty() and shopping_order.size() < TROLLEY_CAPACITY

func buy(plot: int, product: String) -> void:
	if not can_add_grocery(plot,product):
		return
	shopping_order.append(product)
	if checkout_plot >= 0:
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
	trolley.position = TROLLEY_ROLLING
	Art.box(trolley,Vector3(0,.17,.04),Vector3(.49,.07,.43),"b5c9bd")
	for z: float in [-.16,.24]:
		Art.box(trolley,Vector3(0,.355,z),Vector3(.49,.034,.032),"b5c9bd")
		for x: float in [-.23,-.115,0,.115,.23]:
			Art.box(trolley,Vector3(x,.27,z),Vector3(.027,.17,.027),"b5c9bd")
	for x: float in [-.23,.23]:
		Art.box(trolley,Vector3(x,.355,.04),Vector3(.032,.034,.40),"b5c9bd")
		for z: float in [-.055,.04,.135]:
			Art.box(trolley,Vector3(x,.27,z),Vector3(.027,.17,.027),"b5c9bd")
	Art.box(trolley,Vector3(0,.39,-.21),Vector3(.45,.07,.08),"d78372")
	for side in [-1,1]:
		for depth in [-.13,.2]:
			Art.oval(trolley,Vector3(side*.18,.07,depth),Vector3(.09,.12,.12),"5e6e66")
	trolley_basket = Node3D.new()
	trolley_basket.name = "Groceries"
	trolley.add_child(trolley_basket)

func park_trolley_at_display() -> void:
	var ahead: Vector2i = slot.face-slot.at
	var side := Vector2i(ahead.y,-ahead.x)
	var offsets := [Vector3(.61,0,.11),Vector3(-.61,0,.11),Vector3(0,0,-.55)]
	var directions := [side,-side,-ahead]
	for index in directions.size():
		var cell: Vector2i = slot.at + directions[index]
		if home.graph.connected(slot.at,cell) and not home.editor.occupied_cells.has(cell):
			trolley.position = offsets[index]
			return

func roll_trolley(delta: float) -> void:
	if has_trolley():
		trolley.position = trolley.position.move_toward(TROLLEY_ROLLING,delta*3.6)

func grocery_in_hand() -> String:
	if shopping_order.is_empty():
		return refill_product
	var picked := trolley_basket.get_child_count() if has_trolley() else 0
	return shopping_order[mini(picked,shopping_order.size()-1)]

func grocery_basket_spot() -> Vector3:
	var index := trolley_basket.get_child_count()
	return Vector3([0,-.145,.145][index%3],.21,.115 if index < 3 else -.035)

func stow_grocery(item: Node3D) -> void:
	var destination := grocery_basket_spot()
	item.reparent(trolley_basket,false)
	item.position = destination

func animate_grocery_pickup(delta: float, progress: float) -> void:
	resident.walk(Vector3.ZERO,delta)
	var reach := smoothstep(0.0,.33,progress)
	var drop := smoothstep(.33,.90,progress)
	resident.arms[1].rotation.x = -1.18*reach*(1.0-drop)
	var display: Vector3 = home.editor.center(slot.face)
	var start := display.move_toward(resident.position,.27)+Vector3.UP*.68
	var destination := trolley.to_global(grocery_basket_spot())
	grocery_pickup.global_position = start.lerp(destination,drop)+Vector3.UP*.18*sin(PI*drop)

func show_grocery_bag() -> void:
	grocery_bag = Node3D.new()
	resident.visual.add_child(grocery_bag)
	grocery_bag.position = Vector3(.26,.38,.34)
	Art.box(grocery_bag,Vector3.ZERO,Vector3(.22,.27,.19),"d7a36f")
	Art.box(grocery_bag,Vector3(0,.19,0),Vector3(.13,.04,.09),"b58455")

func receive_clothes_bag() -> void:
	if not is_instance_valid(clothes_bag):
		clothes_bag = ClothesVisit.shopping_bag(resident.visual,Vector3.ZERO)
		update_clothes_bag()

func update_clothes_bag() -> void:
	if not is_instance_valid(clothes_bag):
		return
	var residence := residence_room()
	if residence != null and home.location_at(resident.position) == residence:
		clothes_bag.hide()
		clothes_bag.queue_free()
		clothes_bag = null
		home.save_in = 0.0
		return
	var arm: Node3D = resident.arms[1]
	var wrist := arm.to_global(Vector3(.105,-.365,.105))
	clothes_bag.position = resident.visual.to_local(wrist)-Vector3(0,.193,0)

func clear_shopping() -> void:
	if has_trolley():
		trolley.queue_free()
		trolley = null
	trolley_basket = null
	checkout_plot = -1
	shopping_step = 0
	shopping_stops.clear()
	shopping_order.clear()
	refill_product = ""

func start_delivery(parcel: Node3D = null) -> void:
	clear_shopping()
	groceries = true
	if parcel == null:
		show_grocery_bag()
	else:
		grocery_bag = parcel
		parcel.reparent(resident.visual,false)
		parcel.position = Vector3(.22,.42,.34)
		parcel.rotation = Vector3.ZERO
	stop_using()
	plan()
	home.save_in = 0.0

func plan_shopping(product: String) -> bool:
	var location = home.store(checkout_plot)
	if location == null or not location.grocery_problem.is_empty() or (shopping_step < 3 and not home.grocery_ready(location)):
		return false
	if shopping_step < 3 and (home.product_stock(checkout_plot,product) <= 0 or (not location.structures.is_empty() and resident in home.workplace_staff(location.structures[0]))):
		return false
	if shopping_step == 1:
		return plan_grocery_stops(location,product)
	var fixture: String = "Register" if shopping_step == 2 else "Trolley return"
	var activity: String = ["Walking to the grocery · pick up trolley","","Heading to the register","Returning the trolley"][shopping_step]
	var target: Dictionary = location.slots[fixture]
	var staff: Dictionary = location.work_slot
	if shopping_step == 2 and not location.service_stations.is_empty():
		var station: Dictionary = home.grocery_checkout_station(location,resident)
		if station.is_empty():
			return false
		target = station.guest
		staff = station.staff
	if not route_to_slot(target,activity):
		return false
	if shopping_step == 2:
		var blocked: Array = [] if staff.is_empty() or staff.at == slot.at else [staff.at]
		stage_counter(slot.key,home.editor.center(slot.at),blocked)
		var other_stations: Array = []
		for station: Dictionary in location.service_stations:
			if station.guest.key != slot.key:
				other_stations.append_array([station.staff.at,station.guest.at])
		counter_line["other_stations"] = other_stations
	return true

func plan_grocery_stops(location, product: String) -> bool:
	var pickups: Array = home.grocery_product_slots(location,product)
	if pickups.is_empty():
		return false
	var displays := {}
	for fixture: String in Facilities.GROCERY_BROWSING:
		for option: Dictionary in location.service_slots.get(fixture,[]):
			displays.get_or_add(option.key,[]).append(option)
	if shopping_stops.is_empty():
		var pickup: Vector4i = pickups.pick_random().key
		var browse := displays.keys()
		browse.erase(pickup)
		browse.shuffle()
		var extra := mini(browse.size(),MAX_SHOPPING_STOPS-1)
		if extra > 0 and (not has_trolley() or trolley_basket.get_child_count() == 0):
			shopping_stops.assign(browse.slice(0,randi_range(1,extra)))
		shopping_stops.append(pickup)
	while shopping_stops.size() > 1:
		var options: Array = displays.get(shopping_stops[0],[])
		if not options.is_empty():
			var fixture: String = home.editor.pieces[shopping_stops[0]][0]
			if route_to_grocery_display(options,"Browsing · " + fixture):
				return true
		shopping_stops.pop_front()
	var preferred := pickups.filter(func(option): return option.key == shopping_stops[0])
	var activity := "Picking up " + product.to_lower()
	if not route_to_grocery_display(preferred,activity) and not route_to_grocery_display(pickups,activity):
		return false
	shopping_stops[0] = slot.key
	if slot.has("back"):
		var front := bakery_spot(slot.at)
		waypoints.append(front)
		stage_counter(slot.key,front,[slot.back])
		message = "Heading to the bakery cart"
	return true

func route_to_grocery_display(options: Array, activity: String) -> bool:
	var best := INF
	for option: Dictionary in options:
		var route := route_between(resident.position,home.editor.center(option.at))
		var travel: float = home.walk_seconds(resident.position,route)
		if travel < best:
			best = travel
			waypoints = route
			slot = option
	if best == INF:
		return false
	message = activity
	return true

func bakery_spot(cell: Vector2i) -> Vector3:
	var at: Vector3 = home.editor.center(cell)
	return at.move_toward(home.editor.center(slot.face),.20)

func hand_over_loaf(worker: CharacterBody3D, delta: float) -> void:
	var cart: Node3D = home.editor.nodes[slot.key]
	if bakery_loaf == null:
		bakery_loaf = FacilityArt.bread_loaf(cart,Vector3(0,.72,0))
		bakery_loaf.rotation.y = PI/2
	bakery_elapsed += delta
	var lift := smoothstep(0.0,.38,bakery_elapsed)
	var pass_loaf := smoothstep(.43,.94,bakery_elapsed)
	var hug := smoothstep(.94,1.32,bakery_elapsed)
	var bounce := sin(PI*hug)
	resident.walk(Vector3.ZERO,delta)
	resident.visual.position.y = .09*bounce
	resident.body.rotation.x = .035*smoothstep(.22,.70,bakery_elapsed)*(1.0-hug)
	resident.head_joint.rotation.x += .22*bounce
	worker.body.rotation.x = .035*lift*(1.0-hug)
	worker.head_joint.rotation.x += .16*sin(PI*lift)
	for arm: Node3D in worker.arms:
		arm.rotation.x = lerpf(-1.12*lift,-1.83,pass_loaf)*(1.0-hug)
	for arm: Node3D in resident.arms:
		arm.rotation.x = lerpf(-1.64*smoothstep(.22,.70,bakery_elapsed),-.72,hug)
	var offered: Vector3 = worker.visual.to_global(Vector3(0,.74,.43))
	var received: Vector3 = resident.visual.to_global(Vector3(0,lerpf(.74,.60,hug),lerpf(.43,.34,hug)))
	bakery_loaf.global_position = cart.to_global(Vector3(0,.72,0)).lerp(offered,lift).lerp(received,pass_loaf) + Vector3.UP*.035*sin(PI*pass_loaf)
	message = "Taking the loaf" if bakery_elapsed < .94 else "Hugging the fresh loaf"
	if bakery_elapsed >= 1.32:
		if has_trolley():
			var held_at := bakery_loaf.global_position
			bakery_loaf.name = "Bread"
			stow_grocery(bakery_loaf)
			var destination := bakery_loaf.position + Vector3.UP*.04
			bakery_loaf.global_position = held_at
			bakery_loaf.rotation.y = 0.0
			var drop := bakery_loaf.create_tween().set_parallel()
			drop.tween_property(bakery_loaf,"position",destination,.35)
			drop.tween_property(bakery_loaf,"scale",Vector3.ONE*.55,.35)
			bakery_loaf = null
		finish(true)

func cancel(action: String) -> void:
	if night_phase != 0:
		if (action.begins_with(SHOPPING) and action in queue) or (action.begins_with(REFILL) and not queue.is_empty() and queue[0] == action):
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
		finish(false)
	else:
		if action.begins_with(SHOPPING) and action in queue:
			clear_shopping()
		queue.erase(action)

func reassign_bed(bed: String) -> void:
	stop_night()
	if home.facility_type(visit_id) == Facilities.HOME_MEAL:
		finish(false)
	bed_id = bed
	if not queue.is_empty() and queue[0] in [LAUNDRY,PUT_AWAY,STORE_SKINCARE]:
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
	if not queue.is_empty() and queue[0] in [WATER_PLANTER,WATCH_GARDEN,WATCH_SUNSET]:
		finish(false)
	if not sport_id.is_empty() or home.bus.drivers.has(resident):
		return
	if pottery != null:
		finish(false)
		return
	home.recycling.cancel(resident)
	if springs != null:
		if not springs.still_valid(self):
			finish(false)
		return
	if slot.has("drone_pickup"):
		finish(false)
		return
	if fitting != null:
		finish(false)
		return
	clear_cinema_rubbish_work()
	if sticker_doctor != null:
		finish(true)
		return
	if night_phase != 0:
		stop_night()
		return
	clear_farm_task()
	clear_store_restock()
	if not queue.is_empty() and (queue[0].begins_with(LEAVE_CINEMA) or queue[0].begins_with(DISCARD)):
		timer = 0.0
		plan()
		return
	if not queue.is_empty() and queue[0] in [LAUNDRY,PUT_AWAY,STORE_SKINCARE]:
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
		var kind: String = home.editor.pieces.get(meal_seat.get("key"),[""])[0]
		if kind in Facilities.BEDS:
			kind = "Bed"
		var at: Vector3 = home.editor.center(meal_seat.at)
		var fridge_exists: bool = home.editor.pieces.get(slot.key,[]).size() == 3 and home.editor.pieces[slot.key][2] == using_fridge
		var seat_valid: bool = (room != null and meal_seat in room.service_slots.get(kind,[])) if meal_seat.has("key") else not home.editor.occupied_cells.has(meal_seat.at)
		if fridge_exists and seat_valid and (timer > 0 or route_to(at,message)):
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
	if not slot.is_empty() and home.facility_type(visit_id) == Facilities.SCHOOL:
		if slot not in home.visit_options(visit_id,resident):
			finish(false)
		return
	if not slot.is_empty() and home.facility_type(visit_id) == Facilities.SKINCARE:
		if slot not in home.visit_options(visit_id,resident,slot.get("waiting",false),slot.activity):
			finish(false)
		elif skincare_visit == null and not resident.sitting:
			var activity := message
			stop_using()
			if not route_to_slot(slot,activity):
				finish(false)
		return
	if not cafe_work.is_empty():
		clear_cafe_work()
	if not slot.is_empty() and home.facility_type(visit_id) == Facilities.CAFE:
		finish(false)
		return
	if not slot.is_empty() and home.facility_type(visit_id) == Facilities.CINEMA:
		for seat: Dictionary in home.visit_options(visit_id,resident,false,"",false):
			if seat.key != slot.key or seat.at != slot.at:
				continue
			slot = seat
			if timer > 0:
				play_cinema_movie()
				return
			if outing_arrived:
				return
			if collecting_ticket:
				if route_to_cinema_counter():
					return
				break
			if not cinema_snack_stop.is_empty():
				if cinema_serving > 0.0:
					var room = home.graph.structure_rooms[visit_id]
					if cinema_snack_stop in room.service_slots.get(Facilities.CINEMA_SNACK_STAND,[]):
						return
					clear_cinema_serving()
				cinema_snack_stop = home.cinema_snack_slot(visit_id,resident,slot)
			if route_to_cinema_seat():
				return
		finish(false)
		return
	if not gym_activity.is_empty() and home.facility_type(visit_id) == Facilities.GYM and home.can_visit(visit_id,resident):
		var room = home.graph.structure_rooms[visit_id]
		if slot in room.service_slots.get(Facilities.EXERCISE_MAT,[]):
			return
	if waiting_for_playground_ride():
		return
	if outing_partner != null or visit_id in [Facilities.TREE_POSE,Facilities.PRESENT_SHAKE,Facilities.PASTRIES,Facilities.DRINK_WATER] or home.facility_type(visit_id) in Facilities.LEISURE_VENUES or (timer > 0 and home.has_last_call(visit_id)):
		if not picnic_grill.is_empty():
			var room = home.graph.structure_rooms.get(visit_id)
			if room == null or picnic_grill not in room.service_slots.get(Facilities.BARBECUE,[]):
				finish(false)
				return
		if slot not in home.visit_options(visit_id,resident,false,slot.get("activity",""),false) or (timer <= 0 and not outing_arrived and not route_to(home.editor.center(picnic_grill.get("at",slot.at)),message)):
			finish(false)
		elif visit_id == Facilities.MOVIE_NIGHT and timer > 0:
			home.editor.FacilityArt.play_movie(home.editor.nodes[slot.screen])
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
			var spa: bool = home.editor.pieces[slot.key][0] == Facilities.SPA_TUB
			if not is_instance_valid(bath_steam) or bath_steam.get_parent() != tub:
				if is_instance_valid(bath_steam) and spa != (bath_steam.name != &"BathSteam"):
					finish(false)
					return
				pose_bath(tub,spa)
			return
	elif stand_visit.is_empty() and timer > 0 and (slot.is_empty() or home.editor.pieces.has(slot.key)):
		var item: Array = home.editor.pieces.get(slot.get("key"),[])
		if slot.is_empty() or (item.size() == 3 and item[2] == slot.id):
			return
	stop_using()
	plan()

func choose_activity() -> void:
	if not chooses_own_activities or not sport_id.is_empty() or home.bus.engaged(resident):
		return
	var evening: bool = home.time_of_day() == home.TimeOfDay.EVENING
	var relaxing: bool = night_phase == home.TimeOfDay.EVENING
	if night_phase == home.TimeOfDay.OVERNIGHT or being_carried or nearby_chat or chat_preview or restock_register >= 0 or home.is_player_controlled(resident):
		return
	if morning_pending():
		return
	if evening and wants_bedtime():
		return
	if not work_id.is_empty() or not queue.is_empty() or not farm_task.is_empty() or home.recycling.collecting.has(resident) or home.recycling.fertilising.has(resident) or retry > 0 or (resident.sitting and not relaxing):
		return
	if opening_retry <= 0 and not home.opening_shop_for(resident).is_empty():
		return
	decision_blockers.clear()
	var bunny_farm: String = home.bunny_farm
	if (not bunny_farm.is_empty() and bunny_farm == assigned_farm() and waypoints.is_empty()
		and home.facility_ready(bunny_farm) and route_to(home.editor.center(home.bunny_slot.at),"Shooing a bunny from the vegetables")):
		farm_task = {"farm":bunny_farm,"chase":true}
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
	var lowest := LOW_NEED
	var action := ""
	var chosen_need := ""
	var residence := residence_room()
	var stocked_fridge: bool = evening and needs.Hunger < 55.0 and has_stocked_home_fridge()
	for need: String in needs:
		if needs[need] >= lowest:
			continue
		var venue := ""
		if need != "Hunger" or not stocked_fridge:
			venue = preferred_leisure_venue() if need == "Boredom" else best_facility(need)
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
	if waypoints.is_empty() and (plan_farm_task() or home.recycling.start(self)):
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
	elif can_do_laundry():
		request(LAUNDRY)
	elif evening:
		try_evening_outing()
	elif not home.find_friendly_outing(self):
		home.find_bench_meet(self)

func available_for_free_time() -> bool:
	return chooses_own_activities and not home.is_player_controlled(resident) and waypoints.is_empty() and available_to_chat()

func try_drink_water() -> void:
	if free_time_elapsed < 4.0 or home.game_time < next_outing.get(Facilities.DRINK_WATER,0.0) or not available_for_free_time():
		return
	var fountain: Dictionary = home.visit_slot(Facilities.DRINK_WATER,resident)
	if not fountain.is_empty() and resident.position.distance_to(home.editor.center(fountain.at)) <= home.editor.STEP*8:
		start_outing(Facilities.DRINK_WATER,fountain)

func choose_free_time_fun() -> void:
	if free_time_elapsed < 15.0 or not available_for_free_time():
		return
	free_time_elapsed = 0.0
	var venue := preferred_leisure_venue()
	request("Play" if venue.is_empty() else FACILITY+venue)

func preferred_leisure_venue() -> String:
	var venue := best_facility("Boredom")
	if venue.is_empty() and home.time_of_day() == home.TimeOfDay.DAYTIME and not tired_of_leisure(Facilities.FISHING):
		if not home.visit_slot(Facilities.FISHING,resident).is_empty():
			return Facilities.FISHING
	return venue

func schedule_offset(span: int) -> int:
	return posmod(hash([resident.resident_id,floori(home.game_time/home.DAY)]),span)

func ready_for_evening_outing() -> bool:
	return evening_outing_day != floori(home.game_time/home.DAY) and needs.Tiredness >= 62.0 and minf(needs.Hunger,needs.Hygiene) >= 45.0

func try_evening_outing() -> void:
	if not ready_for_evening_outing() or schedule_offset(3) == 0 or home.seconds_since_closing() < 12.0+schedule_offset(21):
		return
	var activities := [Facilities.ARCADE,Facilities.CINEMA]
	if schedule_offset(2) == 1:
		activities.reverse()
	if tired_of_leisure(activities[0]):
		activities.reverse()
	for preferred: String in activities:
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

func available_to_chat(ignore_walk_retry := false) -> bool:
	return (night_phase != home.TimeOfDay.OVERNIGHT and can_chat_in_place() and not chat_preview and work_id.is_empty() and queue.is_empty()
		and (ignore_walk_retry or retry <= 0) and (not resident.sitting or night_phase == home.TimeOfDay.EVENING) and not groceries and checkout_plot < 0 and restock_register < 0
		and (opening_retry > 0 or home.opening_shop_for(resident).is_empty())
		and not morning_pending() and (home.time_of_day() != home.TimeOfDay.EVENING or not wants_bedtime()))

func wants_bedtime() -> bool:
	return (night_phase == home.TimeOfDay.OVERNIGHT or needs.Tiredness < 36.0
		or bedtime_day == floori(home.game_time/home.DAY) or (not queue.is_empty() and queue[0] == "Sleep"))

func can_finish_before_bed() -> bool:
	if timer <= 0.0 or timer+.25 > home.seconds_until_service_end(visit_id) or queue.is_empty():
		return false
	return queue[0] in ["Eat",TAKEAWAY] or home.facility_type(visit_id) in [Facilities.RESTAURANT,Facilities.HOME_MEAL,Facilities.CINEMA,Facilities.MOVIE_NIGHT]

func morning_pending() -> bool:
	var day := floori(home.game_time/home.DAY)
	var since_waking: float = fposmod(home.game_time,home.DAY)-home.day_start()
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
	return chooses_own_activities and self != other and not home.is_player_controlled(resident) and available_to_chat()

func can_chat_in_place() -> bool:
	return not resident.riding_scooter and sport_id.is_empty() and night_phase != home.TimeOfDay.OVERNIGHT and not being_carried and chat_partner == null and outing_partner == null and farm_task.is_empty() \
		and not home.recycling.collecting.has(resident) and not home.recycling.fertilising.has(resident) and not home.bus.engaged(resident)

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

func is_mayor_interview() -> bool:
	var partner = home.routines.get(chat_partner)
	return chat_tone == home.MAYOR_SURVEY or (partner != null and partner.chat_tone == home.MAYOR_SURVEY)

func resolve_chat(completed: bool) -> void:
	var partner = home.routines.get(chat_partner)
	var survey := is_mayor_interview()
	if partner != null and partner.chat_partner == resident:
		if completed and chat_bench == null:
			if not chat_tone.is_empty():
				home.record_conversation(self,partner)
			elif not partner.chat_tone.is_empty():
				home.record_conversation(partner,self)
		partner.end_chat(completed,survey)
	end_chat(completed,survey)
	home.save_in = 0.0

func end_chat(completed: bool, survey := false) -> void:
	var active := not queue.is_empty() and queue[0] == "Chat"
	if completed and not survey:
		needs["Friendship"] = 100.0
		if chat_bench != null:
			needs["Boredom"] = 100.0
	elif not completed and not chat_tone.is_empty():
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

func start_outing(id: String, target: Dictionary, partner: CharacterBody3D = null, single_ride := false) -> void:
	stop_night()
	outing_partner = partner
	outing_arrived = false
	playground_single = single_ride
	if single_ride:
		retry = 0.0
	visit_id = id
	queue.push_front(FACILITY+id)
	var type: String = home.facility_type(id)
	var activity: String = {Facilities.FISHING:"Going fishing",Facilities.TREE_POSE:"Heading to the Christmas tree",
		Facilities.PRESENT_SHAKE:"Going to inspect a Christmas present",
		Facilities.HOME_MEAL:"Heading to a home meal",Facilities.DRINK_WATER:"Going to the drinking fountain"}.get(type,"Going to " + type.to_lower())
	if partner != null:
		activity += " with " + partner.resident_name
	route_to_visit(target,activity)

func use_leisure_fixture(id: String, target: Dictionary) -> void:
	var type: String = home.facility_type(id)
	if not available_to_chat(type == Facilities.PLAYGROUND and home.is_player_controlled(resident)):
		return
	if type != Facilities.DRINK_WATER and (type != Facilities.LIBRARY or target.activity != "Bookshelf") and home.start_friendly_visit(self,id,target):
		return
	if type == Facilities.PLAYGROUND and target.activity == "Seesaw":
		message = "The seesaw needs a friend on the other side"
		return
	start_outing(id,target,null,type == Facilities.PLAYGROUND)

func visit_facility(id: String) -> bool:
	if home.facility_type(id) in Facilities.SPORTS:
		activity_error = home.sports.start(id,resident)
		return activity_error.is_empty()
	var action := FACILITY+id
	if queue.has(action) or not home.can_visit(id,resident):
		return false
	if home.facility_type(id) == Facilities.CAFE and home.visit_slot(id,resident).is_empty():
		return false
	if home.facility_type(id) == Facilities.SCHOOL and (home.school_lessons.has(id) or last_class_day == floori(home.game_time/home.DAY)):
		return false
	if home.has_last_call(id) and (wants_bedtime() and not home.is_player_controlled(resident) or home.visit_slot(id,resident).is_empty()):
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
		var data: Dictionary = Facilities.TYPES.get(type,{})
		if type in [Facilities.SCHOOL,Facilities.MAKEUP] or need not in data.get("needs",[]):
			continue
		if need == "Boredom" and tired_of_leisure(type):
			continue
		var target: Dictionary = home.visit_slot(id,resident,type == "Doctor")
		if target.is_empty():
			continue
		var distance := resident.position.distance_squared_to(home.editor.center(target.at))
		if distance < nearest:
			nearest = distance
			choice = id
	return home.preferred_makeup_shop(resident) if choice.is_empty() and need in Facilities.TYPES[Facilities.MAKEUP].needs else choice

func ready_for_school(day: int) -> bool:
	return (resident.is_child and last_class_day != day and not home.is_player_controlled(resident) and not being_carried
		and not home.bus.engaged(resident)
		and sport_id.is_empty() and not morning_busy() and not chat_preview and work_id.is_empty() and direct_fixture == null
		and checkout_plot < 0 and not groceries and home.facility_type(visit_id) != Facilities.SCHOOL)

func go_to_school(id: String, desk: Dictionary) -> void:
	if chat_partner != null:
		resolve_chat(false)
	if outing_partner != null:
		finish(false)
	stop_night()
	stop_using()
	resident.stand()
	manual_seat = null
	service_call = ""
	stand_visit = ""
	visit_id = id
	var action := FACILITY+id
	queue.erase(action)
	queue.push_front(action)
	route_to_slot(desk,"Going to school")
	home.save_in = 0.0

func tick_school(delta: float) -> void:
	if not waypoints.is_empty() and walk_route(delta):
		return
	var place: Vector3 = home.editor.center(slot.face)
	var toward: Vector3 = (place-home.editor.center(slot.at)).normalized()
	if not resident.sitting:
		resident.sit(place-toward*.44+Vector3.UP*.15,0.0,atan2(toward.x,toward.z))
		food = FacilityArt.school_book(resident.visual)
	service_call = visit_id
	var hand := resident.arms[0] as Node3D
	hand.rotation = Vector3.ZERO
	resident.walk(Vector3.ZERO,delta)
	var desk: Node3D = home.editor.nodes[slot.key]
	food.global_position = Vector3(place.x,desk.global_position.y+.449,place.z) - toward*.085 - resident.visual.global_basis.x*.23
	if home.serving_worker(visit_id) == null:
		home.school_lessons.erase(visit_id)
	if not home.school_lessons.has(visit_id):
		timer = 0.0
		message = "Waiting for class to start"
		return
	var elapsed: float = home.game_time-home.school_lessons[visit_id]
	timer = home.CLASS_SECONDS-elapsed
	if timer <= 0.0:
		finish(true)
		return
	message = "Attending class"
	var beat := fposmod(elapsed,3.0)
	var writing := smoothstep(1.10,1.45,beat)*(1.0-smoothstep(2.72,3.0,beat))
	var nod := sin(beat*TAU)*smoothstep(0.0,.14,beat)*(1.0-smoothstep(.65,1.0,beat))
	var toward_board: Vector3 = home.editor.center(home.duty_slot(visit_id).face)-resident.position
	var board_yaw := angle_difference(resident.visual.rotation.y,atan2(toward_board.x,toward_board.z))
	resident.head_joint.rotation.y = clampf(board_yaw,-.6,.6)*(1.0-writing)
	resident.head_joint.rotation.x += .14*nod+.28*writing
	var pencil: Node3D = food.get_node("Pencil")
	pencil.position.x = lerpf(.102,.044+.035*sin(beat*15.0),writing)
	pencil.position.z = lerpf(.065,-.026+.027*cos(beat*8.0),writing)
	pencil.rotation.z = lerpf(PI/2,.38,writing)
	var resting := hand.basis
	aim_school_paw(hand,pencil.to_global(Vector3.UP*.07))
	hand.basis = resting.slerp(hand.basis,writing)

func aim_school_paw(hand: Node3D, target: Vector3) -> Vector3:
	var grip := Vector3(signf(hand.position.x)*.105,-.39,.065)
	var toward: Vector3 = resident.body.to_local(target)-hand.position
	hand.basis = Basis(Quaternion(grip.normalized(),toward.normalized()))
	return hand.to_global(grip)

func teach_school(id: String) -> void:
	var desk: Node3D = home.editor.nodes[home.duty_slot(id).key]
	var board := desk.get_node("Blackboard") as Node3D
	var rest_position := Vector3.UP*float(resident.visual.position.y)
	if not home.school_lessons.has(id):
		resident.visual.position = rest_position
		if is_instance_valid(food):
			food.hide()
		message = "Waiting for pupils"
		return
	var elapsed: float = home.game_time-home.school_lessons[id]
	var index := mini(floori(elapsed/3.0),FacilityArt.CHALK_DIAGRAMS.size()-1)
	for i in FacilityArt.CHALK_DIAGRAMS.size():
		board.get_node("Diagram%d" % i).visible = i == index
	var path: Array = FacilityArt.CHALK_DIAGRAMS[index].back()
	var progress := smoothstep(.1,2.5,fposmod(elapsed,3.0))*(path.size()-1)
	var segment := mini(floori(progress),path.size()-2)
	var point: Vector2 = path[segment].lerp(path[segment+1],progress-segment)
	var target := board.to_global(Vector3(point.x,point.y,.083))
	resident.visual.position = rest_position + desk.global_basis.x*.34
	var toward: Vector3 = target-resident.visual.global_position
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	resident.head_joint.rotation.x = -.24
	var grip := aim_school_paw(resident.arms[0],target)
	if not is_instance_valid(food):
		food = Art.box(resident.visual,Vector3.ZERO,Vector3.ONE,"d1a36c")
		food.name = "ClassPointer"
	food.show()
	food.global_position = (grip+target)*.5
	food.global_basis = Basis(Quaternion(Vector3.UP,(target-grip).normalized())).scaled_local(Vector3(.023,grip.distance_to(target),.023))
	message = "Teaching class"

func plan_facility(id: String) -> void:
	var type: String = home.facility_type(id)
	visit_id = id
	if not home.can_visit(id,resident):
		finish(false)
		return
	var target: Dictionary = home.visit_slot(id,resident,type == "Doctor")
	if type == Facilities.SCHOOL and (home.school_lessons.has(id) or last_class_day == floori(home.game_time/home.DAY) or target.is_empty()):
		finish(false)
		return
	if type == "Doctor":
		if target.is_empty() or not route_to_slot(target,"Going to the doctor"):
			finish(false)
	elif not target.is_empty():
		route_to_visit(target,"Going fishing" if type == Facilities.FISHING else "Going to " + type.to_lower())
	elif home.has_last_call(id):
		finish(false)
		message = home.last_call_message(id)
	else:
		if type == Facilities.CAFE:
			finish(false)
			message = "No café seat available"
			return
		if type == Facilities.MAKEUP:
			var waiting: Dictionary = home.makeup_wait_slot(id,resident)
			if not waiting.is_empty() and route_to_slot(waiting,"Waiting for the salon chair"):
				return
		elif type == Facilities.SKINCARE:
			var waiting: Dictionary = home.visit_slot(id,resident,true)
			if not waiting.is_empty() and route_to_slot(waiting,"Going to the waiting area"):
				return
		retry = 1.0
		message = "Waiting for a free spot · " + type

func route_to_visit(target: Dictionary, activity: String) -> void:
	if home.facility_type(visit_id) == Facilities.SPRINGS:
		slot = target
		springs = SpringsVisit.new()
		timer = SpringsVisit.SWIM_SECONDS
		message = activity
		return
	if home.facility_type(visit_id) == Facilities.CLOTHES_SHOP:
		var layout: Dictionary = home.graph.structure_rooms[visit_id].fitting
		slot = target
		fitting = ClothesVisit.new(layout,resident)
		service_call = visit_id
		home.record_visitor(visit_id,resident)
		fitting.route_to_stage(self,ClothesVisit.Stage.TO_BOOTH,layout.booth.at,"Going to the fitting booth")
		return
	if home.facility_type(visit_id) == Facilities.CAFE:
		var counter: Dictionary = home.graph.structure_rooms[visit_id].cafe_counter
		var front: Vector3 = home.editor.center(counter.at)
		var blocked := [home.duty_slot(visit_id).at]
		waypoints = home.town_route(resident.position,front,resident,"",blocked)
		if waypoints.is_empty():
			finish(false)
			return
		slot = target
		stage_counter(counter.key,front,blocked)
		message = "Going to the café register"
		return
	if home.facility_type(visit_id) == Facilities.CINEMA:
		slot = target
		if route_to_cinema_counter():
			collecting_ticket = true
		else:
			finish(false)
		return
	if home.facility_type(visit_id) == Facilities.PICNIC and outing_partner == null and route_to_picnic_grill():
		slot = target
		return
	route_to_slot(target,activity)

func route_to_picnic_grill() -> bool:
	var room = home.graph.structure_rooms[visit_id]
	for grill: Dictionary in room.service_slots.get(Facilities.BARBECUE,[]):
		if home.routines.values().any(func(routine): return routine != self and (routine.picnic_grill.get("at") == grill.at or routine.picnic_grill.get("face") == grill.face)):
			continue
		if route_to(home.editor.center(grill.at),"Walking to the barbecue"):
			picnic_grill = grill
			return true
	return false

func route_to_cinema_counter() -> bool:
	waypoints = home.cinema_ticket_route(visit_id,resident,resident.position,slot)
	if waypoints.is_empty():
		return false
	var counter: Dictionary = home.cinema_ticket_slot(visit_id)
	var blocked: Array = home.cinema_lobby_route_limit(visit_id,slot).duplicate()
	if home.duty_slot(visit_id).at != counter.at:
		blocked.append(home.duty_slot(visit_id).at)
	var front: Vector3 = home.editor.center(counter.at)
	stage_counter(counter.key,front,blocked)
	var entrance_path: Array[Vector3] = home.cinema_queue_path(visit_id,front,blocked)
	counter_line.entrance_path = entrance_path
	if entrance_path.size() >= 2:
		counter_line.door = entrance_path[-2].lerp(entrance_path[-1],.5)
	message = "Going to the ticket counter"
	return true

func route_to_cinema_seat() -> bool:
	if not cinema_snack_stop.is_empty():
		var front: Vector3 = home.editor.center(cinema_snack_stop.at)
		var auditorium: Array = home.graph.enclosed.get(slot.seat,[])
		var blocked: Array = [] if cinema_snack_stop.at in auditorium else auditorium
		waypoints = home.town_route(resident.position,front,resident,"",blocked)
		if not waypoints.is_empty():
			message = "Going to the popcorn and drinks stand"
			stage_counter(cinema_snack_stop.key,front,blocked)
			return true
	cinema_snack_stop = {}
	cinema_snack_order = ""
	var activity := "Taking refreshments to seat" if is_instance_valid(cinema_refreshments) else "Taking ticket to seat"
	return route_to(home.editor.center(slot.at),activity)

func tick_cinema_serving(delta: float) -> void:
	cinema_serving += delta
	var toward: Vector3 = home.editor.center(cinema_snack_stop.face)-resident.position
	resident.walk(Vector3.ZERO,delta)
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	if is_instance_valid(food):
		food.hide()
	var seconds := CINEMA_SERVE_SECONDS*(2.0 if cinema_snack_order == "both" else 1.0)
	if cinema_serving >= seconds:
		clear_cinema_serving()
		leave_counter_line()
		cinema_snack_stop = {}
		cinema_refreshments = FacilityArt.cinema_refreshments(resident.arms[0],cinema_snack_order)
		resident.arms[0].rotation.x = -.85
		if not route_to_cinema_seat():
			finish(false)
		return
	var scooping := cinema_snack_order != "drink" and cinema_serving < CINEMA_SERVE_SECONDS
	var phase := fmod(cinema_serving,CINEMA_SERVE_SECONDS)/CINEMA_SERVE_SECONDS
	if scooping:
		message = "Scooping popcorn"
		if not is_instance_valid(cinema_serving_prop):
			cinema_serving_prop = FacilityArt.cinema_scoop(resident.arms[1])
		resident.arms[1].rotation.x = -.69 - .56*pow(sin(phase*TAU),2)
		resident.head_joint.rotation.x += .20
	else:
		message = "Filling a drink"
		if not is_instance_valid(cinema_serving_prop) or cinema_serving_prop.name != &"FillingDrink":
			if is_instance_valid(cinema_serving_prop):
				cinema_serving_prop.hide()
				cinema_serving_prop.queue_free()
			cinema_serving_prop = FacilityArt.cinema_filling_drink(home.editor.nodes[cinema_snack_stop.key])
		var pouring := smoothstep(.12,.28,phase)*(1.0-smoothstep(.80,.94,phase))
		cinema_serving_prop.get_node("Pour").visible = pouring > .2
		resident.arms[1].rotation.x = -.55-.68*pouring
		resident.head_joint.rotation.x += .13

func clear_cinema_serving() -> void:
	if cinema_serving > 0.0 and is_instance_valid(food):
		food.show()
	cinema_serving = 0.0
	if is_instance_valid(cinema_serving_prop):
		cinema_serving_prop.hide()
		cinema_serving_prop.queue_free()
	cinema_serving_prop = null

func play_cinema_movie() -> void:
	var screen := Vector4i(0,slot.group.x,slot.group.y,1)
	FacilityArt.play_movie(home.editor.nodes[screen])

func pose_cinema_snacks() -> void:
	var snacks := cinema_refreshments
	var tub := snacks.get_node_or_null("Popcorn") as Node3D
	var cup := snacks.get_node_or_null("SoftDrink") as Node3D
	var elapsed := visit_seconds(Facilities.CINEMA)-timer
	var phase := fposmod(elapsed + float(absi(hash(resident.resident_id)) % 7)*.11,4.0)
	var bite := smoothstep(.30,.98,phase)*(1.0-smoothstep(1.22,1.76,phase)) if tub != null else 0.0
	var sip := smoothstep(2.05,2.64,phase)*(1.0-smoothstep(3.22,3.83,phase)) if cup != null else 0.0
	resident.head_joint.rotation.x += .10*bite-.06*sip
	if tub != null:
		var chewing := smoothstep(1.11,1.25,phase)*(1.0-smoothstep(1.70,2.0,phase))
		resident.head_joint.rotation.x += .034*sin(phase*31.0)*chewing
	var mouth: Vector3 = snacks.to_local(resident.head_space.to_global(resident.head_point(.025,1.015)+Vector3.BACK*.022))
	var paw := Vector3(.24,-.05,.03)
	if tub != null:
		if not is_instance_valid(cinema_bite):
			cinema_bite = FacilityArt.cinema_kernel(snacks,Vector3.ZERO)
			cinema_bite.name = "PopcornBite"
		var tub_top := tub.position + Vector3.UP*.105
		cinema_bite.visible = phase > .40 and phase < 1.12
		cinema_bite.position = tub_top.lerp(mouth,bite)
		paw = paw.lerp(cinema_bite.position,bite)
		if cinema_dropped < 3 and elapsed > .35 + cinema_dropped*3.5 and bite > .75:
			spill_cinema_popcorn(snacks.to_global(tub_top))
	if cup != null:
		cup.rotation = Vector3(-.45*sip,0,.48*sip)
		var rest := Vector3(.095,0,0) if tub != null else Vector3.ZERO
		cup.position = rest.lerp(mouth-cup.basis*Vector3(.036,.228,0),sip)
		paw = paw.lerp(cup.position+cup.basis*Vector3(.06,.085,0),sip)
	pose_reaching_paw(resident.arms[1],snacks.to_global(paw),maxf(bite,sip))

func pose_reaching_paw(arm: Node3D, target: Vector3, amount: float, max_extension := 1.65, rest_pitch := -.16) -> void:
	var grip := Vector3(signf(arm.position.x)*.105,-.39,.065)
	var reach: Vector3 = arm.get_parent_node_3d().to_local(target)-arm.position
	var grip_basis := Basis(Quaternion(Vector3.DOWN,grip.normalized()))
	var rest := Basis.from_euler(Vector3(rest_pitch,0,0))*grip_basis
	var aim := Basis(Quaternion(Vector3.DOWN,reach.normalized()))
	var extension := lerpf(1.0,clampf(reach.length()/grip.length(),.75,max_extension),amount)
	arm.basis = rest.slerp(aim,amount).scaled_local(Vector3(1,extension,1))*grip_basis.transposed()

func spill_cinema_popcorn(from: Vector3) -> void:
	if not is_instance_valid(cinema_spill):
		var floor: Node3D = home.editor.nodes.get(Vector4i(0,slot.at.x,slot.at.y,0))
		if floor == null:
			return
		var center: Vector3 = home.editor.center(slot.at)
		var toward_seat: Vector3 = (home.editor.center(slot.seat)-center).normalized()
		cinema_spill = Node3D.new()
		cinema_spill.name = "PopcornSpill"
		cinema_spill.set_meta("cinema",visit_id)
		cinema_spill.set_meta("aisle",slot.at)
		floor.add_child(cinema_spill,true)
		home.editor.mark_loose_item(cinema_spill,home.spill_hint.bind(visit_id,
			"Spilled popcorn.","a cinema attendant","vacuum it up"))
		cinema_spill.global_position = center + toward_seat*.20
		FacilityArt.cinema_prop_floor(cinema_spill,Vector3.UP*.034,1.30)
		home.cinema_spills.append(cinema_spill)
	var start := cinema_spill.to_local(from)
	var butter := Art.material("ffe091").duplicate() as StandardMaterial3D
	butter.emission_enabled = true
	butter.emission = Color("f1bd68")
	butter.emission_energy_multiplier = .55
	for i in range(cinema_dropped*3,cinema_dropped*3+3):
		var angle := float(i)*2.399963
		var radius := .11 if i % 2 == 0 else .19
		var end := Vector3(cos(angle)*radius,.078,sin(angle)*radius)
		var kernel := FacilityArt.cinema_prop(cinema_spill,start+Vector3.RIGHT*.065*(i%3-1),.042)
		kernel.angular_damp = 4.0
		kernel.angular_velocity = Vector3(4,2,float(i)*.5)
		var flight := .37+float(i%3)*.06
		var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
		kernel.linear_velocity = (end-kernel.position)/flight + Vector3.UP*(gravity*flight*.5)
		var mesh := FacilityArt.cinema_kernel(kernel,Vector3.ZERO)
		mesh.scale *= 1.65
		mesh.material_override = butter
		mesh.layers = home.editor.INDOOR_LIGHT_LAYER
	cinema_dropped += 1

func cinema_sweep_route(spill: Node3D, target: Vector3) -> Array[Vector3]:
	var aisle: Vector2i = spill.get_meta("aisle")
	var room: Array = home.graph.enclosed.get(aisle,[aisle])
	var route: Array[Vector3] = []
	var start: Vector3 = resident.position
	if cinema_swept_room != room.front():
		var aisles := room.filter(func(cell): return cell != aisle and home.graph.nav.has_point(home.graph.id_at(cell)))
		var origin: Vector2i = home.editor.cell_at(start)
		aisles.sort_custom(func(a: Vector2i,b: Vector2i): return a.distance_squared_to(origin) < b.distance_squared_to(origin))
		for cell: Vector2i in aisles:
			var destination: Vector3 = home.editor.center(cell)
			var leg := route_between(start,destination)
			if not leg.is_empty():
				route.append_array(leg)
				start = destination
	route.append_array(route_between(start,target))
	return route

func clear_cinema_vacuum() -> void:
	if is_instance_valid(cinema_vacuum):
		cinema_vacuum.hide()
		cinema_vacuum.queue_free()
		for arm: Node3D in resident.arms:
			arm.basis = Basis.IDENTITY
	cinema_vacuum = null
	cinema_vacuum_time = 0.0

func pose_cinema_disposal() -> void:
	var floor: Vector3 = home.editor.center(slot.at)
	var at: Vector3 = slot.get("drop",floor+Vector3(.14,.49,.10))
	if slot.has("key"):
		var bin: Node3D = home.editor.nodes[slot.key].get_node("BinOpening")
		at = bin.global_position + Vector3.UP*.025
	pose_cinema_throw(at,1.0-timer/CINEMA_DISCARD_SECONDS)

func pose_cinema_throw(at: Vector3, progress: float) -> void:
	var toward := at-resident.position
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	resident.arms[0].rotation.x = -.85-.48*sin(progress*PI)
	var paw: Node3D = resident.arms[0]
	var grip := paw.to_global(Vector3(.035,-.30,.125))
	var release := smoothstep(.18,.92,progress)
	cinema_refreshments.global_position = grip.lerp(at,release) + Vector3.UP*(sin(PI*release)*.24)
	cinema_refreshments.rotation.x = .85+release*1.08

func clear_cinema_rubbish_work() -> void:
	if cinema_rubbish_task.is_empty():
		return
	for piece: Node3D in home.cinema_rubbish_pieces(cinema_rubbish_task.cell,cinema_rubbish_task.index):
		if not piece.is_queued_for_deletion():
			piece.show()
	if is_instance_valid(cinema_refreshments):
		cinema_refreshments.hide()
		cinema_refreshments.queue_free()
	cinema_refreshments = null
	cinema_rubbish_task = {}
	cinema_rubbish_elapsed = 0.0
	resident.arms[0].basis = Basis.IDENTITY
	waypoints.clear()

func tick_cinema_rubbish(task: Dictionary, delta: float) -> void:
	if cinema_rubbish_task != task:
		clear_cinema_rubbish_work()
		cinema_rubbish_task = task
		var pieces: Array = home.cinema_rubbish_pieces(task.cell,task.index)
		cinema_rubbish_origin = pieces[0].global_position if not pieces.is_empty() else home.editor.center(task.pickup)+Vector3.UP*.15
	var picked_up := cinema_rubbish_elapsed >= CINEMA_RUBBISH_PICKUP_SECONDS
	var target: Vector3 = home.editor.center(task.bin.at if picked_up else task.pickup)
	if resident.position.distance_to(target) >= .12:
		var activity := "Carrying rubbish to the bin" if picked_up else "Walking to the rubbish pile"
		if waypoints.is_empty() or waypoints.back() != target:
			if not route_to(target,activity):
				clear_cinema_rubbish_work()
				return
		walk_route(delta)
		return
	waypoints.clear()
	resident.walk(Vector3.ZERO,delta)
	cinema_rubbish_elapsed += delta
	if not picked_up:
		message = "Picking up rubbish"
		var progress := minf(cinema_rubbish_elapsed/CINEMA_RUBBISH_PICKUP_SECONDS,1.0)
		var toward := cinema_rubbish_origin-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
		resident.head_joint.rotation.x += .23*sin(PI*progress)
		var paw: Node3D = resident.arms[0]
		if progress < .48:
			pose_reaching_paw(paw,cinema_rubbish_origin,smoothstep(0.0,.48,progress))
		else:
			if not is_instance_valid(cinema_refreshments):
				cinema_refreshments = FacilityArt.cinema_refreshments(paw,task.order)
				for piece: Node3D in home.cinema_rubbish_pieces(task.cell,task.index):
					piece.hide()
			var lift := smoothstep(.48,1.0,progress)
			paw.basis = Basis.from_euler(Vector3(-.85,0,0))
			var grip := paw.to_global(Vector3(.035,-.30,.125))
			cinema_refreshments.global_position = cinema_rubbish_origin.lerp(grip,lift)
		return
	message = "Putting old rubbish in the bin"
	var bin: Node3D = home.editor.nodes[task.bin.key]
	var opening: Node3D = bin.get_node("BinOpening")
	var progress := minf((cinema_rubbish_elapsed-CINEMA_RUBBISH_PICKUP_SECONDS)/CINEMA_DISCARD_SECONDS,1.0)
	pose_cinema_throw(opening.global_position+Vector3.UP*.025,progress)
	if progress >= 1.0:
		FacilityArt.cinema_bin_discard(bin,task.order)
		home.collect_cinema_rubbish(task)
		clear_cinema_rubbish_work()

func pose_cinema_vacuum(sweep: float, forward: float) -> void:
	if not is_instance_valid(cinema_vacuum):
		cinema_vacuum = FacilityArt.cinema_vacuum(resident.visual)
	cinema_vacuum.position = Vector3(.17*sweep,0,forward)
	pose_reaching_paw(resident.arms[0],cinema_vacuum.to_global(Vector3(-.086,.59,.325)),1.0)
	pose_reaching_paw(resident.arms[1],cinema_vacuum.to_global(Vector3(.086,.59,.325)),1.0)
	resident.head_joint.rotation.x += .14

func vacuum_cinema_spill(spill: Node3D, delta: float) -> void:
	var toward := spill.global_position-resident.global_position
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	cinema_vacuum_time += delta
	var cycle := cinema_vacuum_time*TAU*.8
	var forward: float = (toward.length()+.09*cos(cycle))/resident.visual.scale.z-.54
	pose_cinema_vacuum(sin(cycle),forward)
	if spill.get_child_count() == 1:
		var aisle: Vector2i = spill.get_meta("aisle")
		cinema_swept_room = home.graph.enclosed.get(aisle,[aisle]).front()
		spill.hide()
		spill.queue_free()
		clear_cinema_vacuum()
	elif floori((cinema_vacuum_time-delta)/.14) != floori(cinema_vacuum_time/.14):
		suck_cinema_kernels(spill,INF)

func suck_cinema_kernels(spill: Node3D, reach: float) -> void:
	var nozzle := cinema_vacuum.to_global(Vector3(0,.056,.55))
	var closest: RigidBody3D
	for kernel in spill.get_children():
		if not kernel is RigidBody3D or kernel.has_meta("suction"):
			continue
		var gap := nozzle.distance_to(kernel.global_position)
		if gap < reach:
			closest = kernel
			reach = gap
	if closest == null:
		return
	closest.set_meta("suction",true)
	closest.freeze = true
	closest.collision_layer = 0
	closest.collision_mask = 0
	var start := closest.global_position
	var source: WeakRef = weakref(cinema_vacuum)
	var pickup := closest.create_tween()
	pickup.tween_method(func(progress: float) -> void:
		var vacuum := source.get_ref() as Node3D
		var destination := vacuum.to_global(Vector3(0,.056,.55)) if vacuum != null else nozzle
		closest.global_position = start.lerp(destination,progress*progress),
		0.0,1.0,.20)
	pickup.parallel().tween_property(closest.get_child(1),"scale",Vector3.ZERO,.20)
	pickup.tween_callback(closest.queue_free)

func begin_facility_visit() -> void:
	var type: String = home.facility_type(visit_id)
	if type == Facilities.PLAYGROUND:
		playground_started = home.game_time
	var action: String = {Facilities.PASTRIES:"Sharing pastries",Facilities.FISHING:"Fishing",Facilities.TREE_POSE:"Posing by the tree",
		Facilities.PRESENT_SHAKE:"Picking up a present",
		Facilities.MOVIE_NIGHT:"Watching a movie",Facilities.HOME_MEAL:"Eating at home",Facilities.DRINK_WATER:"Drinking water"}.get(type,Facilities.TYPES.get(type,{}).get("activity",""))
	if type in Facilities.LEISURE_VENUES + [Facilities.PASTRIES]:
		action = home.leisure.action(type,slot,resident)
	if outing_partner != null:
		action += " with " + outing_partner.resident_name
	if slot.get("waiting",false):
		timer = 1.0
		message = "Waiting for a skincare treatment" if type == Facilities.SKINCARE else "Waiting for the salon chair"
		if slot.has("face"):
			sit_in_waiting_chair()
		return
	var item: String = home.editor.pieces[slot.key][0]
	var facing: Vector3 = home.editor.center(slot.face)-resident.position
	if slot.has("chair"):
		facing = home.editor.center(slot.face)-home.editor.nodes[slot.chair].position
	if item not in ["Waiting chair","Picnic table","Cinema seat"]:
		resident.visual.rotation.y = atan2(facing.x,facing.z)
	message = action
	timer = visit_seconds(type)
	if type == Facilities.PRESENT_SHAKE:
		pose_present(0.0)
		return
	if type == Facilities.SKINCARE:
		var station: Node3D = home.editor.nodes[slot.key]
		if item == Facilities.SKINCARE_SHELF:
			var index := next_skincare_product()
			skincare_display = station.get_node("Product%d" % index)
			skincare_display.hide()
			food = SkincareVisit.product(resident.visual,Vector3.ZERO,index)
			food.global_position = skincare_display.global_position
			food.rotation.y = angle_difference(resident.visual.rotation.y,station.rotation.y)
			timer = PICKUP_SECONDS
			message = "Picking up " + SkincareVisit.PRODUCTS[index]
			return
		var step: int = Facilities.SKINCARE_STATIONS.find(item)
		var front: Vector2i = slot.at-slot.face
		var left := Vector2i(-front.y,front.x)
		var side := 0.0
		if home.graph.connected(slot.at,slot.at+left):
			side = -1.0
		elif home.graph.connected(slot.at,slot.at-left):
			side = 1.0
		resident.sit(station.to_global(SkincareVisit.SEAT),.32,station.rotation.y)
		skincare_visit = SkincareVisit.new()
		skincare_visit.begin(resident,home.serving_worker(visit_id,slot.key),step,station,side)
		timer = SkincareVisit.SECONDS[step]
		message = SkincareVisit.ACTIONS[step]
		return
	if type == Facilities.DRINK_WATER:
		resident.position = home.editor.center(slot.at)
		var toward: Vector3 = home.editor.center(slot.face)-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
		food = Node3D.new()
		food.name = "FountainStream"
		home.editor.nodes[slot.key].add_child(food)
		for drop in 12:
			Art.oval(food,Vector3.ZERO,Vector3(.044,.054,.044),"d8f8ff" if drop%3 == 0 else "75d9f2").hide()
		home.record_amenity_use(slot.key)
		next_outing[Facilities.DRINK_WATER] = home.game_time+90.0
		pose_drinking(0.0,0.0)
		return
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
		home.editor.FacilityArt.play_movie(screen)
		food = Art.box(resident.visual,Vector3(.17,.49,.31),Vector3(.153,.16,.14),"cc7976")
		for offset in [-.30,0,.30]:
			Art.oval(food,Vector3(offset,.55,0),Vector3(.40,.42,.45),"f8e4b8")
		return
	if type in [Facilities.PASTRIES,Facilities.PICNIC]:
		if slot.has("bench_index"):
			var bench: Node3D = home.editor.nodes[slot.key]
			resident.sit(home.bench_seat(bench,slot.bench_index))
			resident.visual.rotation.y = bench.rotation.y
			home.record_amenity_use(slot.key)
		else:
			if not resident.sitting:
				sit_at_picnic_table()
			if is_instance_valid(food):
				food.hide()
				food.queue_free()
		if type == Facilities.PICNIC:
			food = picnic_plate(false)
			return
		food = Art.oval(resident.visual,Vector3(.14,.60,.39),Vector3(.24,.11,.18),"e4a26c")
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
	if item == "Pottery wheel":
		pottery = PotteryVisit.new(slot)
		service_call = ""
		return
	if item in ["Raised bed","Two-player cabinet","Claw machine",Facilities.MANDARIN_ROLL,"Prize counter"]:
		if item == "Raised bed":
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
		if type == Facilities.CINEMA:
			resident.sit_in_cinema(chair)
			play_cinema_movie()
			food.hide()
			food.queue_free()
			food = null
			return
		var seat: Vector3 = chair.position + Vector3.UP*.30
		if type == Facilities.HOME_MEAL and slot.has("index"):
			seat = home.bench_seat(chair,slot.index) + Vector3.UP*.075
		resident.sit(seat)
		resident.visual.rotation.y = chair.rotation.y
		if type == Facilities.RESTAURANT:
			var toward: Vector3 = home.editor.center(slot.face)-chair.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
		if type == Facilities.SUSHI:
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
			begin_doctor_wait()
		var cafe_table when cafe_table in Facilities.CAFE_TABLES:
			resident.sit(table_seat_position(slot,.25),.30,atan2(facing.x,facing.z))
			message = "Reading the newspaper" if outing_partner == null else "Gossiping with " + outing_partner.resident_name
			if outing_partner == null:
				FacilityArt.newspaper(food)
		"Dining table":
			resident.sit(table_seat_position(slot,.25))
			resident.visual.rotation.y = atan2(facing.x,facing.z)
			food = Art.box(resident.visual,Vector3(.14,.65,.39),Vector3(.25,.06,.19),"e29d69")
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

func begin_gym_workout(activity: String, toward: Vector3, floor_height: float) -> void:
	gym_activity = activity
	gym_facing = atan2(toward.x,toward.z)
	gym_floor = floor_height
	message = {"Yoga":"Stretching in yoga","Aerobics":"Doing jumping jacks","Weights":"Lifting dumbbells","Dance":"Dancing"}[gym_activity]
	if gym_activity == "Weights":
		food = Node3D.new()
		resident.visual.add_child(food)
		for i in resident.arms.size():
			var dumbbell := Node3D.new()
			food.add_child(dumbbell)
			Art.box(dumbbell,Vector3(0,-.35,.14),Vector3(.27,.047,.047),"d8dfe8")
			for side: float in [-1.0,1.0]:
				Art.disc(dumbbell,Vector3(side*.13,-.35,.14),Vector3(.145,.07,.145),"7855a1").rotation.z = PI/2.0
				Art.disc(dumbbell,Vector3(side*.168,-.35,.14),Vector3(.11,.025,.11),"bca3df").rotation.z = PI/2.0

func pose_gym_workout(elapsed: float) -> void:
	var poses: Array = GYM_POSES[gym_activity]
	var progress := clampf(elapsed/GYM_SECONDS,0.0,1.0)*(poses.size()+1)
	var beat := mini(floori(progress),poses.size())
	var blend := smoothstep(0.0,.82,progress-beat)
	var previous: Dictionary = poses[beat-1] if beat > 0 else {}
	var next: Dictionary = poses[beat] if beat < poses.size() else {}
	var lift := lerpf(previous.get("lift",0.0),next.get("lift",0.0),blend)
	var turn := lerpf(previous.get("turn",0.0),next.get("turn",0.0),blend)
	if gym_activity == "Dance":
		turn += smoothstep(2.0,2.84,progress)*TAU
	var body_pose: Vector2 = Vector2(previous.get("body",Vector2.ZERO)).lerp(next.get("body",Vector2.ZERO),blend)
	var head_pose: Vector2 = Vector2(previous.get("head",Vector2.ZERO)).lerp(next.get("head",Vector2.ZERO),blend)
	resident.visual.rotation.y = gym_facing+turn
	resident.visual.position.y = gym_floor+lift
	resident.body.rotation = Vector3(body_pose.x,0,body_pose.y)
	resident.head_joint.rotation = Vector3(head_pose.x,head_pose.y,0)
	var neutral := [Vector2.ZERO,Vector2.ZERO]
	for i in resident.arms.size():
		var arm_pose: Vector2 = Vector2(previous.get("arms",neutral)[i]).lerp(next.get("arms",neutral)[i],blend)
		var leg_pose: Vector2 = Vector2(previous.get("legs",neutral)[i]).lerp(next.get("legs",neutral)[i],blend)
		resident.arms[i].rotation = Vector3(arm_pose.x,0,arm_pose.y)
		resident.legs[i].rotation = Vector3(leg_pose.x,0,leg_pose.y)
		if gym_activity == "Weights":
			var dumbbell: Node3D = food.get_child(i)
			dumbbell.transform = resident.body.transform*resident.arms[i].transform

func tick_doctor_wait(delta: float) -> void:
	doctor_wait += delta
	resident.walk(Vector3.ZERO,delta)
	if waiting_toys != null:
		resident.visual.position.y -= .095*smoothstep(0.0,resident.sit_duration,resident.sit_elapsed)
	var play_time := doctor_wait-WAITING_CHAIR_SIT_SECONDS
	if resident.sit_elapsed < resident.sit_duration:
		return
	if (waiting_toys == null or play_time >= TOY_PLAY_SECONDS) and home.serving_worker(visit_id) != null and not home.routines.values().any(
		func(other): return other.visit_id == visit_id and other.doctor_wait > doctor_wait):
		var target: Dictionary = home.visit_slot(visit_id,resident)
		if not target.is_empty():
			var route := route_between(resident.sit_anchor,home.editor.center(target.at))
			if not route.is_empty():
				stop_using()
				slot = target
				waypoints = route
				message = "Heading to the exam table"
				var clinic = home.graph.structure_rooms[visit_id]
				for scale_slot: Dictionary in clinic.service_slots.get(Facilities.PAW_SCALE,[]):
					var scale_at: Vector3 = home.editor.center(scale_slot.at)
					if home.service_slot_taken(resident,scale_slot,"Doctor") or route_between(scale_at,home.editor.center(target.at)).is_empty():
						continue
					var scale_route := route_between(resident.position,scale_at)
					if not scale_route.is_empty():
						clinic_scale = scale_slot
						waypoints = scale_route
						message = "Heading to the paw-print scale"
						break
				return
	if waiting_toys != null:
		play_with_waiting_toys(play_time)

func begin_sticker_handoff() -> bool:
	var clinic = home.graph.structure_rooms[visit_id]
	var doctor = home.routines[exam.doctor]
	for dispenser: Dictionary in clinic.service_slots.get(Facilities.STICKER_DISPENSER,[]):
		var at: Vector3 = home.editor.center(dispenser.at)
		var route: Array[Vector3] = doctor.route_between(doctor.resident.position,at)
		if route.is_empty():
			continue
		stop_using()
		resident.walk(Vector3.ZERO,0.0)
		var toward: Vector3 = doctor.resident.position-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
		sticker_doctor = doctor.resident
		sticker_dispenser = home.editor.nodes[dispenser.key]
		sticker_step = StickerStep.FETCH
		sticker_elapsed = 0.0
		doctor.sticker_patient = resident
		doctor.waypoints = route
		doctor.message = "Going to the sticker dispenser"
		message = "Waiting for a sticker"
		return true
	return false

func tick_sticker_handoff(delta: float) -> void:
	var doctor = home.routines[sticker_doctor]
	var paw: Node3D = sticker_doctor.arms[1]
	var wrist: Node3D = resident.clinic_sticker_wrist
	var grip := Transform3D(Basis.IDENTITY,Vector3(0,-.35,.08))
	sticker_elapsed += delta
	if sticker_elapsed > 20.0 or not is_instance_valid(sticker_dispenser):
		finish(true)
		return
	match sticker_step:
		StickerStep.FETCH:
			if not doctor.walk_route(delta,.75):
				sticker_step = StickerStep.DISPENSE
				sticker_elapsed = 0.0
				doctor.message = "Collecting a sticker"
		StickerStep.DISPENSE:
			sticker_doctor.walk(Vector3.ZERO,delta)
			var toward := sticker_dispenser.global_position-sticker_doctor.position
			sticker_doctor.visual.rotation.y = atan2(toward.x,toward.z)
			var tray := sticker_dispenser.to_global(Vector3(0,.258,.265))
			aim_sticker_paw(paw,tray,smoothstep(0.0,.65,sticker_elapsed))
			if sticker_elapsed >= .24 and sticker_prop == null:
				sticker_prop = Node3D.new()
				sticker_prop.name = "DispensedSticker"
				sticker_dispenser.add_child(sticker_prop)
				Resident.Clinic.sticker(sticker_prop,Vector3.ZERO,.14,resident.clinic_sticker % Resident.Clinic.STICKERS.size()+1)
			if sticker_prop != null:
				sticker_prop.position = Vector3(0,.255,lerpf(.157,.265,smoothstep(.24,.63,sticker_elapsed)))
				if sticker_elapsed >= .63:
					sticker_prop.global_transform = sticker_prop.global_transform.interpolate_with(
						paw.global_transform * grip,smoothstep(.63,DISPENSE_SECONDS,sticker_elapsed))
			if sticker_elapsed >= DISPENSE_SECONDS:
				sticker_prop.reparent(paw,false)
				sticker_prop.transform = grip
				paw.scale = Vector3.ONE
				sticker_step = StickerStep.RETURN
				sticker_elapsed = 0.0
				if not doctor.route_to(resident.position,"Bringing the sticker back"):
					finish(true)
					return
				while doctor.waypoints.size() > 1 and doctor.waypoints.back().distance_to(resident.position) < .48:
					doctor.waypoints.pop_back()
				var approach: Vector3 = resident.position.direction_to(doctor.waypoints.back())
				if not approach.is_zero_approx():
					doctor.waypoints.append(resident.position+approach*.48)
		StickerStep.RETURN:
			if doctor.walk_route(delta,.75):
				paw.rotation.x = -.82
			else:
				sticker_step = StickerStep.APPLY
				sticker_elapsed = 0.0
				doctor.message = "Putting on the sticker"
				message = "Getting a sticker on their forepaw"
		StickerStep.APPLY:
			sticker_doctor.walk(Vector3.ZERO,delta)
			var toward: Vector3 = resident.position-sticker_doctor.position
			sticker_doctor.visual.rotation.y = atan2(toward.x,toward.z)
			resident.visual.rotation.y = atan2(-toward.x,-toward.z)-.4
			resident.arms[0].rotation.x = -.6*smoothstep(0.0,.34,sticker_elapsed)
			aim_sticker_paw(paw,wrist.global_position,smoothstep(0.0,.64,sticker_elapsed))
			sticker_prop.global_transform = (paw.global_transform * grip).interpolate_with(
				wrist.global_transform,smoothstep(.62,APPLY_STICKER_SECONDS,sticker_elapsed))
			if sticker_elapsed >= APPLY_STICKER_SECONDS:
				finish(true,true,resident.clinic_sticker % Resident.Clinic.STICKERS.size()+1)

func aim_sticker_paw(paw: Node3D, target: Vector3, reach: float) -> void:
	var toward := paw.get_parent_node_3d().to_local(target)-paw.position
	paw.basis = Basis(Quaternion(Vector3.DOWN,Vector3.DOWN.lerp(toward.normalized(),reach).normalized()))
	paw.scale.y = lerpf(1.0,clampf(toward.length()/.38,1.0,1.65),reach)

func stop_sticker_handoff() -> void:
	if sticker_patient != null:
		home.routines[sticker_patient].finish(true)
	if sticker_doctor == null:
		return
	var doctor = home.routines[sticker_doctor]
	doctor.sticker_patient = null
	doctor.waypoints.clear()
	sticker_doctor.arms[1].rotation = Vector3.ZERO
	sticker_doctor.arms[1].scale = Vector3.ONE
	resident.arms[0].rotation = Vector3.ZERO
	if is_instance_valid(sticker_prop):
		sticker_prop.hide()
		sticker_prop.queue_free()
	sticker_prop = null
	sticker_dispenser = null
	sticker_doctor = null

func begin_doctor_wait() -> void:
	message = "Waiting for the doctor"
	timer = 0.0
	doctor_wait = 0.0
	var room = home.graph.structure_rooms[visit_id]
	if not resident.is_child or not room.fixtures.has(Facilities.TOY_BASKET):
		sit_in_waiting_chair()
		return
	var chair: Node3D = home.editor.nodes[slot.key]
	resident.sit(home.editor.center(slot.at),WAITING_CHAIR_SIT_SECONDS,chair.rotation.y)
	waiting_toys = Node3D.new()
	waiting_toys.name = "ClinicToys"
	waiting_toys.position = Vector3(0,.40,.42)
	waiting_toys.hide()
	resident.visual.add_child(waiting_toys)
	FacilityArt.Clinic.aeroplane(waiting_toys,Vector3.ZERO)
	FacilityArt.Clinic.plush(waiting_toys,Vector3.ZERO)
	FacilityArt.Clinic.bead_maze(waiting_toys,Vector3.ZERO)

func play_with_waiting_toys(elapsed: float) -> void:
	waiting_toys.show()
	var toy := floori(elapsed/TOY_PLAY_SECONDS)%3
	var plane: Node3D = waiting_toys.get_node("ToyAeroplane")
	var plush: Node3D = waiting_toys.get_node("PlushCapybara")
	var maze: Node3D = waiting_toys.get_node("BeadMaze")
	plane.visible = toy == 0
	plush.visible = toy == 1
	maze.visible = toy == 2
	if plane.visible:
		var loop := elapsed * TAU / TOY_PLAY_SECONDS
		plane.position = Vector3(.20+.16*sin(loop),.16+.14*sin(loop-.6),.085*cos(loop))
		plane.rotation = Vector3(-.38*cos(loop-.6),atan2(.16*cos(loop),-.085*sin(loop)),.50*sin(loop))
		pose_reaching_paw(resident.arms[1],plane.to_global(Vector3.DOWN*.045),1.0)
		resident.arms[0].rotation = Vector3(-.40,0,.20)
		resident.head_joint.rotation.x = .09-.25*sin(loop-.6)
		resident.head_joint.rotation.y = .18+.22*sin(loop)
		message = "Zooming a toy aeroplane"
		return
	var swing := sin(elapsed*6.0)
	plush.position.y = .06+swing*.025
	plush.rotation.z = swing*.13
	maze.get_node("Beads").rotation.z = swing*.27
	resident.arms[0].rotation.x = -.83 + swing*.08
	resident.arms[0].rotation.z = .60
	resident.arms[1].scale = Vector3.ONE
	resident.arms[1].rotation = Vector3(-.81-swing*.10,0,-.58+(swing*.13 if maze.visible else 0.0))
	resident.head_joint.rotation.x += .14
	message = "Cuddling a toy capybara" if plush.visible else "Playing with the bead maze"

func clear_waiting_toys() -> void:
	if waiting_toys == null:
		return
	resident.visual.remove_child(waiting_toys)
	waiting_toys.queue_free()
	waiting_toys = null
	for arm: Node3D in resident.arms:
		arm.basis = Basis.IDENTITY

func clear_store_restock() -> void:
	if restock_register < 0:
		return
	if not orange_tree.is_empty() or is_instance_valid(orange_pile):
		message = "Free time"
	orange_tree = {}
	if is_instance_valid(orange_pile):
		orange_pile.hide()
		orange_pile.queue_free()
		orange_pile = null
	restock_register = -1
	restock_fixture = ""
	stocking_time = 0.0
	waypoints.clear()

func start_store_restock(register: int) -> bool:
	if not home.can_restock_grocery(resident,register) or home.grocery_stocking_worker(register) != null:
		return false
	var room = home.store(register)
	var fixture: String = home.low_grocery_section(register)
	var route: Array[Vector3]
	if fixture.is_empty():
		if home.is_player_controlled(resident) or home.leisure.count(resident,"oranges") > 0 or home.product_stock(register,Facilities.ORANGES) > home.LOW_STOCK:
			return false
		fixture = Facilities.PRODUCE_DISPLAY if room.slots.has(Facilities.PRODUCE_DISPLAY) else "Grocery shelf"
		route = route_to_orange_tree(home.editor.center(room.slots[fixture].at))
	else:
		route = route_between(resident.position,home.editor.center(room.slots[fixture].at))
	if route.is_empty():
		return false
	restock_register = register
	restock_fixture = fixture
	waypoints = route
	stocking_time = RESTOCK_SECONDS
	resident.stand()
	return true

func route_to_orange_tree(dropoff: Vector3) -> Array[Vector3]:
	var best: Array[Vector3] = []
	for target: Dictionary in home.graph.orange_tree_spots:
		var at: Vector3 = home.editor.center(target.at).lerp(home.editor.center(target.face),.27)
		var route := route_between(resident.position,at)
		if route.is_empty() or (not best.is_empty() and route.size() >= best.size()) or route_between(at,dropoff).is_empty():
			continue
		orange_tree = target
		best = route
	return best

func tick_store_restock(delta: float) -> bool:
	if restock_register < 0:
		return false
	var picking := not orange_tree.is_empty()
	var delivering := not picking and is_instance_valid(orange_pile)
	if not home.can_restock_grocery(resident,restock_register) or ((picking or delivering) and home.is_player_controlled(resident)):
		clear_store_restock()
		return false
	if picking:
		message = "Walking to an orange tree"
	elif delivering:
		message = "Delivering oranges to the grocery store"
	else:
		message = {"Fridge":"Restocking the shop fridge","Grocery shelf":"Restocking grocery shelves"}.get(
			restock_fixture,"Restocking · " + restock_fixture)
	if walk_route(delta):
		return true
	if picking and home.editor.cell_at(resident.position) != orange_tree.at:
		clear_store_restock()
		return false
	var display: Dictionary = home.store(restock_register).slots[restock_fixture]
	var target := orange_tree if picking else display
	var facing: Vector3 = home.editor.center(target.face)-resident.position
	resident.visual.rotation.y = atan2(facing.x,facing.z)
	resident.walk(Vector3.ZERO,delta)
	stocking_time -= delta
	if picking:
		message = "Picking oranges"
		if not is_instance_valid(orange_pile):
			orange_pile = FacilityArt.orange_pile(resident.orange_pile_mount)
		pose_picking_oranges(orange_pile,stocking_time)
	elif delivering:
		message = "Stocking oranges"
		pose_dropping_oranges(orange_pile,home.HARVEST_SIZE,home.HARVEST_SIZE,display,1.0-stocking_time/RESTOCK_SECONDS)
	if stocking_time > 0.0:
		return true
	if picking:
		home.record_orange_harvest(orange_tree.key)
		if route_to(home.editor.center(display.at),"Delivering oranges to the grocery store"):
			orange_tree = {}
			show_pile_oranges(orange_pile,home.HARVEST_SIZE)
			stocking_time = RESTOCK_SECONDS
		else:
			clear_store_restock()
	else:
		home.restock_grocery_section(resident,restock_register,restock_fixture,delivering)
		clear_store_restock()
	return true

func show_pile_oranges(pile: Node3D, count: int) -> void:
	for i in pile.get_child_count():
		var fruit: Node3D = pile.get_child(i)
		fruit.visible = i < count
		fruit.position = FacilityArt.PILE_ORANGES[i]

func pose_picking_oranges(pile: Node3D, remaining: float) -> void:
	var total := pile.get_child_count()
	var progress := (1.0-clampf(remaining/RESTOCK_SECONDS,0.0,1.0))*total
	var picked := floori(progress)
	show_pile_oranges(pile,picked)
	if picked == total:
		return
	var phase := progress-picked
	var landing: Vector3 = FacilityArt.PILE_ORANGES[picked]
	var side := -1.0 if landing.x < 0.0 else 1.0
	var paw: Node3D = resident.arms[0 if side < 0.0 else 1]
	var reach := smoothstep(0.0,.38,phase)*(1.0-smoothstep(.54,.92,phase))
	paw.rotation.x = Resident.REST_ARM_PITCH-2.02*reach
	resident.head_joint.rotation.x = -.10*reach
	if phase < .30:
		return
	var fruit: Node3D = pile.get_child(picked)
	var grip := pile.to_local(paw.to_global(Vector3(side*.175,-.39,.065)))
	# Toss up the outside of the cheek before the fruit settles between the ears.
	var lift := grip + Vector3(side*.18,.50,.04)
	var crest := Vector3(grip.x,landing.y+.31,landing.z)
	fruit.show()
	fruit.position = grip.bezier_interpolate(lift,crest,landing,smoothstep(.45,.94,phase))

func pose_dropping_oranges(pile: Node3D, count: int, amount: int, target: Dictionary, progress: float) -> void:
	var delivered := clampf(progress,0.0,1.0)*amount
	var landed := floori(delivered)
	show_pile_oranges(pile,count-landed)
	if landed == amount:
		return
	var phase := delivered-landed
	resident.head_joint.rotation.x = .22*sin(PI*phase)
	var fruit: Node3D = pile.get_child(count-landed-1)
	var start: Vector3 = resident.visual.to_local(fruit.global_position)
	var shelf: Vector3 = home.editor.center(target.face).lerp(home.editor.center(target.at),.28) + Vector3.UP*.73
	var end: Vector3 = resident.visual.to_local(shelf)
	# The orange clears the muzzle, then drops into the fixture.
	end.z = maxf(end.z,.82)
	var crest := Vector3(start.x,start.y+.28,maxf(start.z+.62,end.z))
	fruit.global_position = resident.visual.to_global(start.bezier_interpolate(
		start+Vector3(0,.25,.31),crest,end,smoothstep(.05,.94,phase)))

func update_picked_orange_pile() -> void:
	var count: int = mini(home.leisure.count(resident,"oranges"),FacilityArt.PILE_ORANGES.size())
	if count == 0:
		if is_instance_valid(picked_orange_pile):
			picked_orange_pile.hide()
			picked_orange_pile.queue_free()
			picked_orange_pile = null
		return
	if not is_instance_valid(picked_orange_pile):
		picked_orange_pile = FacilityArt.orange_pile(resident.orange_pile_mount)
	if timer > 0.0 and not queue.is_empty() and queue[0] == DROP_ORANGES:
		var space: int = home.orange_dropoff(resident,slot).get("space",0)
		pose_dropping_oranges(picked_orange_pile,count,mini(count,space),slot,1.0-timer/PICKUP_SECONDS)
	else:
		show_pile_oranges(picked_orange_pile,count)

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
	for register: int in home.grocery_registers():
		if start_store_restock(register):
			return tick_store_restock(delta)
	return false

func assigned_farm() -> String:
	var id: String = home.facility_jobs.get(resident.resident_id,"")
	return id if home.facility_type(id) == Facilities.FARM else ""

func farm_deliveries_today() -> int:
	return farm_deliveries.y if farm_deliveries.x == floori(home.game_time/home.DAY) else 0

func plan_farm_task() -> bool:
	if home.save_error or farm_deliveries_today() >= home.FARM_DELIVERY_LIMIT:
		return false
	var id := assigned_farm()
	if id.is_empty() or not home.facility_ready(id) or not home.has_reachable_bed(resident):
		return false
	var room = home.graph.structure_rooms[id]
	for bed: Dictionary in room.service_slots.get(Facilities.CROP_BED,[]):
		if home.beds_needing_compost.has(bed.id) or home.crop_ready_at[bed.id] > home.game_time:
			continue
		var at: Vector3 = home.editor.center(bed.at)
		var walk := route_between(resident.position,at)
		if walk.is_empty():
			continue
		var closest := -1
		var shortest := INF
		for register: int in home.grocery_registers():
			if (not home.low_on_produce(register)
				or home.routines.values().any(func(other): return other.farm_task.get("register",-1) == register)):
				continue
			var dropoff: Dictionary = home.farm_delivery_slot(register)
			if dropoff.is_empty():
				continue
			var destination: Vector3 = home.editor.center(dropoff.at)
			var route := route_between(at,destination)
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
			plants.visible = not home.beds_needing_compost.has(farm_task.bed)
	farm_task.clear()
	waypoints.clear()
	message = "Free time"

func tick_farm_task(delta: float) -> bool:
	if farm_task.is_empty():
		return false
	if home.is_player_controlled(resident) or (farm_task.chase and home.bunny_farm != farm_task.farm):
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
		if not dropoff.is_empty() and home.low_on_produce(farm_task.register) and route_to(home.editor.center(dropoff.at),"Delivering vegetables to the grocery store"):
			home.crop_beds[farm_task.bed].hide()
			farm_crate = FacilityArt.produce_crate(resident.visual)
			return true
	clear_farm_task()
	return true

func route_between(start: Vector3, at: Vector3) -> Array[Vector3]:
	return home.town_route(start,at,resident,assigned_farm())

func route_to(at: Vector3, activity: String) -> bool:
	waypoints = route_between(resident.position,at)
	if waypoints.is_empty():
		return false
	message = activity
	return true

func sit_in_waiting_chair() -> void:
	var chair: Node3D = home.editor.nodes[slot.key]
	resident.sit(chair.position + Vector3.UP*.35, WAITING_CHAIR_SIT_SECONDS, chair.rotation.y)

func sit_at_picnic_table() -> void:
	var table: Node3D = home.editor.nodes[slot.key]
	var side := signf(table.to_local(home.editor.center(slot.at)).z)
	var toward := table.basis.z * -side
	resident.sit(table.to_global(Vector3(0,.30,FacilityArt.PICNIC_BENCH_OFFSET*side)),.30,atan2(toward.x,toward.z))

func picnic_plate(shared: bool) -> Node3D:
	var plate := Node3D.new()
	plate.position = Vector3(0,.68,.44)
	resident.visual.add_child(plate)
	Art.disc(plate,Vector3.ZERO,Vector3(.39 if shared else .24,.033,.24),"f1dfc1")
	for x: float in ([-.095,.095] if shared else [0.0]):
		Art.oval(plate,Vector3(x,.026,-.047),Vector3(.10,.06,.09),"bb9069")
		Art.oval(plate,Vector3(x,.029,.045),Vector3(.13,.05,.064),"a75434")
	return plate

func can_watch_sunset(day: int) -> bool:
	return chooses_own_activities and not home.is_player_controlled(resident) and sunset_attended_day != day and not slot.has("sunset") \
		and night_phase != home.TimeOfDay.OVERNIGHT and not wants_bedtime() and not being_carried \
		and work_id.is_empty() and opening_shop.is_empty() and restock_register < 0 and farm_task.is_empty() \
		and visit_id.is_empty() and service_call.is_empty() and direct_fixture == null and manual_seat == null \
		and sport_id.is_empty() and outing_partner == null and not chat_preview and not is_mayor_interview() \
		and (chat_partner == null or not home.is_player_controlled(chat_partner)) and not home.bus.engaged(resident) \
		and not home.recycling.collecting.has(resident) and not home.recycling.fertilising.has(resident) \
		and (queue.is_empty() or queue[0] in ["Play","Exercise","Chat",WATCH_GARDEN])

func prepare_sunset(target: Dictionary, route: Array[Vector3], partner: CharacterBody3D = null) -> void:
	if chat_partner != null:
		resolve_chat(false)
	stop_night()
	stop_using()
	resident.stand()
	if not queue.is_empty() and queue[0] == WATCH_GARDEN:
		queue.pop_front()
	slot = target.merged({"sunset":true})
	if partner != null:
		slot.sunset_partner = partner
	waypoints.assign(route)
	queue.push_front(WATCH_SUNSET)
	message = "Walking to watch the sunset" if partner == null else "Walking to watch the sunset with " + partner.resident_name

func sunset_caption() -> String:
	if not slot.has("sunset") or timer <= 0.0:
		return ""
	var hour := fposmod(home.game_time/home.HOUR,24.0)
	var elapsed: float = home.sunset_cuddle_elapsed()
	if elapsed < -2.5 or hour >= TownSky.SUNSET_LEAVE_HOUR:
		return ""
	var partner = home.routines.get(slot.get("sunset_partner"))
	if partner == null or partner.slot.get("sunset_partner") != resident:
		var speaking_for := elapsed-maxf(-2.5,slot.arrived_at)
		if speaking_for < 2.6:
			return "What a beautiful sunset. It’s been a good day."
		return sunset_day_highlight()
	if not resident.sitting or not partner.resident.sitting:
		return ""
	var first: bool = slot.bench_index == 0
	if elapsed < .5:
		return "Look at that sky. What a beautiful sunset!" if first else ""
	if elapsed < 3.5:
		return "" if first else "It’s been such a good day. " + sunset_day_highlight()
	return sunset_day_highlight() if first else ""

func sunset_day_highlight() -> String:
	var morning: float = floorf(home.game_time/home.DAY)*home.DAY
	for index in range(activity_history.size()-1,-1,-1):
		var entry := activity_history[index]
		if entry.at < morning:
			break
		var activity: String = entry.activity
		for prefix: String in ["Playing","Fishing","Eating","Sharing pastries","Gossiping with ","Chatting with ",
				"Spending time with ","Reading","Listening to story time","Watching a movie","Trying the claw machine",
				"Picking oranges","Stretching in yoga","Dancing"]:
			if activity.begins_with(prefix):
				return "I really enjoyed %s today." % (activity.left(1).to_lower()+activity.substr(1))
	return "I’m glad I took a moment to watch the sky."

func tick_sunset(delta: float) -> void:
	if sunset_cuddle_arm != null:
		sunset_cuddle_arm.transform = sunset_arm_rest
	if sunset_leaning:
		resident.head_joint.rotation.z = sunset_head_rest
		resident.head_joint.position = sunset_head_position
	var hour := fposmod(home.game_time/home.HOUR,24.0)
	if hour >= TownSky.SUNSET_LEAVE_HOUR or hour < 17.5:
		finish(sunset_attended_day == floori(home.game_time/home.DAY))
		return
	if slot.has("key") and not home.editor.nodes.has(slot.key):
		finish(false)
		return
	var partner = home.routines.get(slot.get("sunset_partner"))
	var day := floori(home.game_time/home.DAY)
	var elapsed: float = home.sunset_cuddle_elapsed()
	if elapsed >= 0.0:
		sunset_attended_day = day
	var together: bool = partner != null and partner.slot.get("sunset_partner") == resident and partner.resident.sitting
	if together:
		if elapsed >= 0.0 and home.sunset_watch_day != day:
			home.sunset_watch_day = day
			home.save_in = 0.0
		message = "Watching the sunset together"
	elif partner == null or partner.slot.get("sunset_partner") != resident:
		message = "Watching the sunset"
	resident.walk(Vector3.ZERO,delta)
	resident.head_joint.rotation.x -= .06
	if not together:
		clear_sunset_pose()
		return
	var other: Resident = partner.resident
	if elapsed <= 0.0 or not other.sitting or other.sit_elapsed < other.sit_duration or resident.sit_elapsed < resident.sit_duration:
		clear_sunset_pose()
		return
	var side := signf(resident.visual.to_local(other.global_position).x)
	var toward_partner: Vector3 = resident.visual.basis.x.normalized()*side
	if slot.bench_index == 0:
		var lift := smoothstep(0.0,.55,elapsed)
		var reach := smoothstep(.24,1.18,elapsed)
		var glance := smoothstep(0.0,.40,elapsed)*(1.0-smoothstep(.72,1.58,elapsed))
		resident.head_joint.rotation.y += side*.21*glance
		resident.body.rotation.z -= side*.065*reach
		resident.position = resident.sit_target+toward_partner*.061*reach
		sunset_cuddle_arm = resident.arms[1 if side > 0.0 else 0]
		sunset_arm_rest = sunset_cuddle_arm.transform
		# Draw the paw back first, so the lift reads from behind the bench.
		var windup := Basis.from_euler(Vector3(.98,side*.15,-side*.13))
		sunset_cuddle_arm.basis = sunset_cuddle_arm.basis.slerp(windup,lift)
		sunset_cuddle_arm.position.z -= .065*lift
		var shoulder := other.body.to_global(Vector3(-side*.19,.69,-.397))
		resident.pose_cuddle_paw(sunset_cuddle_arm,shoulder,reach,smoothstep(.40,1.26,elapsed))
	else:
		var answer := smoothstep(.72,1.84,elapsed)
		var glance := smoothstep(.55,1.04,elapsed)*(1.0-smoothstep(1.25,1.95,elapsed))
		sunset_head_rest = resident.head_joint.rotation.z
		sunset_head_position = resident.head_joint.position
		sunset_leaning = true
		resident.position = resident.sit_target+toward_partner*.049*answer
		resident.body.rotation.z -= side*.035*answer
		resident.head_joint.rotation.z -= side*.28*answer
		resident.head_joint.rotation.x += .18*answer
		resident.head_joint.rotation.y += side*(.19*glance-.10*answer)
		resident.head_joint.position += Vector3(side*.035,-.015,.012)*answer
	if elapsed >= 1.84 and elapsed < 3.0:
		resident.pose_ears(elapsed-(2.17 if slot.bench_index == 0 else 1.97),.25)

func clear_sunset_pose() -> void:
	if sunset_cuddle_arm != null or sunset_leaning:
		resident.pose_ears(0.0,0.0)
		if resident.sitting:
			resident.position = resident.sit_target
	if sunset_cuddle_arm != null:
		sunset_cuddle_arm.transform = sunset_arm_rest
		resident.set_cuddle_elbow(sunset_cuddle_arm,Quaternion.IDENTITY)
		sunset_cuddle_arm = null
	if sunset_leaning:
		resident.head_joint.rotation.z = sunset_head_rest
		resident.head_joint.position = sunset_head_position
		sunset_leaning = false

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
	if best < INF and not stand_visit.is_empty():
		var stand: Dictionary = home.stands[stand_visit]
		stage_counter(stand.key,stand.front,[home.editor.cell_at(stand.back)])
	return best < INF

func stage_counter(key: Vector4i, front: Vector3, blocked := []) -> void:
	if counter_line.get("key") != key or counter_line.get("front") != front:
		leave_counter_line()
		counter_line = {"key":key,"front":front,"rank":-1,"queued":false}
	counter_line.blocked = blocked
	counter_line.rank = -1

func stage_fridge() -> void:
	stage_counter(slot.key,home.editor.center(slot.at))
	counter_line.fridge = true
	counter_line.activity = message
	# Claim a place before walking so the line leaves the fridge approach clear.
	home.counter_lines.get_or_add(slot.key,[]).append(self)
	counter_line.queued = true
	if not fridge_turn(slot):
		message = "Waiting for the fridge"

func fridge_turn(target: Dictionary) -> bool:
	var line: Array = home.counter_lines.get(target.key,[])
	return not home.fridge_users.has(target.id) and (line.is_empty() or line[0] == self)

func leave_counter_line() -> void:
	if counter_line.get("queued",false):
		var key: Vector4i = counter_line.key
		var line: Array = home.counter_lines[key]
		line.erase(self)
		if line.is_empty():
			home.counter_lines.erase(key)
	counter_line = {}

func tick_counter_line(delta: float) -> bool:
	if counter_line.is_empty() or timer > 0:
		return false
	if counter_line.has("fridge"):
		if not using_fridge.is_empty():
			return false
		if fridge_turn(slot):
			if queue[0] == "Eat":
				if home.food_stock(slot.id) <= 0:
					plan()
					return true
				if home.unreserved_food(slot.id) <= 0:
					message = "Waiting for the fridge"
					resident.walk(Vector3.ZERO,delta)
					return true
			if message == "Waiting for the fridge":
				message = counter_line.activity
			return false
		message = "Waiting for the fridge"
		resident.walk(Vector3.ZERO,delta)
		return true
	var front: Vector3 = counter_line.front
	var occupied: Array = counter_line.blocked + counter_line.get("other_stations",[])
	var entrance_path: Array = counter_line.get("entrance_path",[])
	var line: Array = home.counter_lines.get(counter_line.key,[])
	if not counter_line.queued:
		var approach := front
		if not entrance_path.is_empty() and not line.is_empty():
			var tail: Array[Vector3] = home.counter_line_spots(counter_line.key,front,line.size()+1,occupied,entrance_path)
			approach = tail.back()
		if resident.position.distance_to(approach) > 2.0 and resident.position.distance_to(front) > 2.0:
			return false
		home.counter_lines[counter_line.key] = line
		line.append(self)
		counter_line.queued = true
	var rank := line.find(self)
	if rank != counter_line.rank:
		counter_line.rank = rank
		var spots: Array[Vector3] = home.counter_line_spots(counter_line.key,front,rank+1,occupied,entrance_path)
		waypoints.clear()
		if spots.size() > rank:
			waypoints = home.town_route(resident.position,spots[rank],resident,"",counter_line.blocked)
		if rank == 0 and waypoints.is_empty() and resident.position.distance_to(front) > .12:
			finish(false)
			return true
	if rank == 0:
		return false
	message = "Waiting in line"
	if not walk_route(delta):
		resident.walk(Vector3.ZERO,delta)
		var ahead: Vector3 = counter_line.get("door",line[rank-1].resident.position)-resident.position
		resident.visual.rotation.y = atan2(ahead.x,ahead.z)
	return true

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
		var id: String = home.amenity_id(slot.key)
		if id != takeaway_bench_id:
			takeaway_bench_id = id
			home.record_amenity_use(slot.key)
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

func tick_boba_order(delta: float) -> void:
	var operator := boba_order.worker
	if home.serving_worker(stand_visit) != operator:
		finish(false)
		return
	home.routines[operator].message = boba_order.tick(self,delta)
	timer = BobaOrder.SECONDS-boba_order.elapsed
	message = "Taking the boba" if boba_order.elapsed >= BobaOrder.OFFER_AT else "Watching the boba being made"
	if timer <= 0.0:
		food = boba_order.cup
		food.reparent(resident.arms[1],false)
		food.transform = Transform3D(Basis.IDENTITY,BobaOrder.GRIP)
		boba_order.stop()
		boba_order = null
		boba_remaining = BOBA_SECONDS
		queue[0] = BOBA_WALK
		plan()
		home.save_in = 0.0

func plan() -> void:
	if being_carried or not work_id.is_empty() or night_phase != 0 or (not home.is_player_controlled(resident) and morning_pending()):
		return
	leave_counter_line()
	service_call = ""
	waypoints.clear()
	opening_shop = ""
	stand_visit = ""
	visit_id = ""
	playground_used.clear()
	playground_single = false
	picnic_grill = {}
	picnic_cooked = false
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
	if action in [WATER_PLANTER,WATCH_GARDEN,WATCH_SUNSET]:
		finish(false)
		return
	if action == POTTERY_DELIVERY:
		if not start_pottery_pickup():
			finish(false)
		return
	if action == LAUNDRY:
		plan_laundry()
		return
	if action == PUT_AWAY:
		if not plan_floor_laundry():
			finish(false)
		return
	if action == STORE_SKINCARE:
		plan_skincare_storage()
		return
	if action == TAKEAWAY:
		plan_takeaway()
		return
	if action == BOBA_WALK:
		if not is_instance_valid(food):
			food = FacilityArt.boba_cup(resident.arms[1],BobaOrder.GRIP)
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
	if action.begins_with(DISCARD):
		var stop: Dictionary = home.recycling.disposal_stop(action.trim_prefix(DISCARD),resident)
		if stop.is_empty():
			finish(false)
			return
		waypoints = stop.walk
		slot = {"drop":stop.face,"at":home.editor.cell_at(stop.at),"bin":stop.model}
		if not is_instance_valid(cinema_refreshments):
			cinema_refreshments = home.Recycling.Models.rubbish_bag(resident.arms[0],Vector3(.035,-.30,.125),.56)
		message = "Taking rubbish to the bin"
		return
	if action.begins_with(LEAVE_CINEMA):
		var stop: Dictionary = home.cinema_waste_stop(action.trim_prefix(LEAVE_CINEMA),resident)
		if not is_instance_valid(cinema_refreshments) or stop.is_empty() or not route_to_slot(stop,"Carrying empties out of the theatre"):
			finish(false)
		else:
			cinema_refreshments.position = Vector3(.035,-.30,.125)
			cinema_refreshments.rotation.x = .85
		return
	if action.begins_with(SHOPPING):
		var product := grocery_in_hand()
		if not plan_shopping(product):
			var store = home.store(checkout_plot)
			var reason: String = store.grocery_problem if store != null else "The grocery needs a reachable register."
			if reason.is_empty() and not home.grocery_ready(store):
				reason = "The grocery needs an assigned cashier."
			if reason.is_empty():
				reason = "This item is out of stock." if home.product_stock(checkout_plot,product) <= 0 else "Can’t reach the next stop in the grocery."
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
						stage_fridge()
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
				stage_fridge()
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
				var activity := "Going to ask " if chat_tone == home.MAYOR_SURVEY else ("Going to meet " if chat_bench == null else "Walking to the bench with ")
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
					stage_fridge()
					return
				if not home.closed_fridge_shop(id).is_empty():
					retry = 1.0
					message = "Waiting for the shop to open"
					return
			elif id in home.grocery_drone.paid:
				if home.grocery_drone.ready(id) and route_to(home.grocery_drone.orders[id].front,"Collecting the drone delivery"):
					slot = {"drone_pickup":id}
					return
				finish(false)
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
				if home.services_open():
					activity_error = GROCER_UNAVAILABLE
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

func begin_cafe_use() -> void:
	if cafe_order.is_empty():
		var counter: Dictionary = home.graph.structure_rooms[visit_id].cafe_counter
		var toward: Vector3 = home.editor.center(counter.face)-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
		if service_call.is_empty() or home.called_worker(visit_id) == null:
			await_service(visit_id)
		return
	if not counter_line.is_empty():
		leave_counter_line()
		service_call = ""
		food = Node3D.new()
		food.name = "CafeRefreshments"
		resident.visual.add_child(food)
		FacilityArt.coffee_cup(food,Vector3(.19,.73,.49))
		if cafe_order == "cake":
			FacilityArt.cake_slice(food,Vector3(-.19,.72,.49))
		home.record_visitor(visit_id,resident)
		if not route_to(home.editor.center(slot.at),"Taking the order to a café seat"):
			finish(false)
		return
	outing_arrived = true
	if home.cafe_spills.has(slot.key):
		message = "Waiting for the table to be wiped"
		return
	resident.position = home.editor.center(slot.at)
	if outing_partner != null:
		var partner = home.routines[outing_partner]
		if not partner.outing_arrived:
			message = "Waiting for " + outing_partner.resident_name
			return
		partner.begin_facility_visit()
	begin_facility_visit()

func cafe_gossip() -> String:
	if outing_partner == null or cafe_order.is_empty() or not resident.sitting or timer <= 0.0:
		return ""
	var elapsed := CAFE_SECONDS-timer
	var first: bool = resident.resident_id < outing_partner.resident_id
	if first and elapsed >= .18 and elapsed < 1.35:
		return "Have you heard the latest?"
	if not first and elapsed >= 1.35 and elapsed < 2.55:
		return "Tell me everything!"
	return ""

func pose_cafe(elapsed: float) -> void:
	var cup: Node3D = food.get_node("CoffeeCup")
	var cake := food.get_node_or_null("CakeSlice") as Node3D
	var paper := food.get_node_or_null("Newspaper") as Node3D
	var first: bool = outing_partner != null and resident.resident_id < outing_partner.resident_id
	var sip_at := 1.1 if first or paper != null else .48
	var sip := sin(PI*clampf((elapsed-sip_at)/1.18,0.0,1.0))
	var bite := 0.0
	if cake != null:
		var chewing := clampf((elapsed-2.55)/2.8,0.0,1.0)
		bite = pow(maxf(0.0,sin(chewing*TAU*1.5)),2.0)
		cake.position = CAKE_REST.lerp(Vector3(-.09,1.01,.57),bite)
		cake.scale = Vector3.ONE*(1.0-.85*smoothstep(.15,.93,chewing))
		resident.head_joint.rotation.x += .12*bite + .035*sin(elapsed*24.0)*smoothstep(.13,.25,chewing)*(1.0-chewing)
		if chewing >= .24 and not is_instance_valid(cake_crumbs):
			cake_crumbs = Node3D.new()
			cake_crumbs.name = "CakeCrumbs"
			resident.head_space.add_child(cake_crumbs)
			for point: Vector2 in [Vector2(.058,1.016),Vector2(.084,1.022)]:
				var at: Vector3 = resident.head_point(point.x,point.y)
				Art.oval(cake_crumbs,at+Vector3.BACK*.006,Vector3(.031,.021,.021),"f5bda2")
			var crumbs_duration := cake_crumbs.create_tween()
			crumbs_duration.tween_interval(9.0)
			crumbs_duration.tween_callback(cake_crumbs.queue_free)
		if chewing >= .98:
			cake.hide()
	var tipping := smoothstep(2.04,2.23,elapsed)*(1.0-smoothstep(2.32,2.68,elapsed)) if first else 0.0
	cup.position = COFFEE_REST.lerp(Vector3(.08,.99,.57),sip)
	cup.rotation.x = -.49*sip + 1.15*tipping
	resident.arms[1].rotation.x = -.54-1.48*sip-.50*tipping
	resident.arms[0].rotation.x = -.55-1.48*bite
	var pause := 1.0-maxf(sip,bite)
	if paper != null:
		paper.position.y = lerpf(.37,.67,pause)
		paper.rotation.x = lerpf(1.42,.40+.045*sin(elapsed*4.0),pause)
		resident.arms[0].rotation.x -= .27*pause
		resident.arms[1].rotation.x -= .27*pause
		resident.head_joint.rotation.x += .26*pause
	elif outing_partner != null:
		var toward: Vector3 = resident.visual.basis.inverse()*(outing_partner.position-resident.position)
		resident.head_joint.rotation.y += clampf(atan2(toward.x,toward.z),-.46,.46)*pause
		if not cafe_gossip().is_empty():
			resident.head_joint.rotation.x += .08*sin(elapsed*14.0)*pause
			resident.arms[0].rotation.x -= (.36+.24*sin(elapsed*13.0))*pause
	if first and elapsed >= 2.2 and not home.cafe_spills.has(slot.key):
		var table: Node3D = home.editor.nodes[slot.key]
		var start := table.to_local(cup.global_position)
		home.spill_cafe_coffee(slot.key)
		for offset in [-.05,0.0,.06]:
			var drop := Art.oval(table,start,Vector3(.039,.053,.039),"9b684a")
			drop.layers = home.editor.INDOOR_LIGHT_LAYER
			var splash := drop.create_tween()
			splash.tween_property(drop,"position",Vector3(offset,.60,.02),.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			splash.tween_callback(drop.queue_free)

func residence_room() -> RefCounted:
	var residence = home.bed_plot(bed_id)
	if residence == null or (not residence.structures.is_empty() and home.facility_type(residence.structures[0]) != Facilities.HOME):
		return null
	return residence

func next_skincare_product() -> int:
	for index in SkincareVisit.PRODUCTS.size():
		if not (skincare_stored & (1 << index)):
			return index
	return 2

func route_to_skincare_shelf() -> bool:
	var options: Array = home.visit_options(visit_id,resident,false,Facilities.SKINCARE_SHELF)
	if options.is_empty():
		return false
	stop_using()
	service_call = ""
	return route_to_slot(options.front(),"Browsing skincare products")

func plan_skincare_storage() -> void:
	var residence := residence_room()
	if skincare_in_hand < 0 or residence == null:
		finish(false)
		return
	if not is_instance_valid(skincare_carry):
		skincare_carry = SkincareVisit.product(resident.arms[1],SKINCARE_GRIP,skincare_in_hand)
	var vanity: Dictionary = home.skincare_vanity(residence)
	if not vanity.is_empty() and route_to_slot(vanity,"Bringing skincare to the vanity"):
		return
	var bed: Dictionary = residence.beds.get(bed_id,{})
	if not bed.is_empty() and route_to_slot(bed,"Bringing skincare home"):
		return
	retry = 1.0
	message = "Waiting for a route home"

func pose_skincare_product(progress: float, storing: bool) -> void:
	var arm: Node3D = resident.arms[1]
	arm.basis = Basis.IDENTITY
	var fixture: Node3D = home.editor.nodes[slot.key]
	var index := skincare_in_hand if storing else next_skincare_product()
	var at := SkincareVisit.vanity_spot(index) if storing else SkincareVisit.shelf_spot(index)
	var surface := fixture.to_global(at)
	var amount := smoothstep(0.0,.42,progress)*(1.0-smoothstep(.55,1.0,progress))
	pose_reaching_paw(arm,surface+Vector3.UP*.076,amount)
	var wrist := arm.to_global(SKINCARE_GRIP)
	var travel := smoothstep(.38,1.0,progress) if not storing else smoothstep(0.0,.66,progress)
	var model := skincare_carry if storing else food
	model.global_position = wrist.lerp(surface,travel) if storing else surface.lerp(wrist,travel)
	model.global_position.y += .07*sin(PI*travel)
	model.global_rotation = fixture.global_rotation

func home_bathtub_slots() -> Array:
	var residence = residence_room()
	return [] if residence == null else residence.service_slots.get(Facilities.BATHTUB,[])

func fullest_laundry_basket(residence: RefCounted) -> Dictionary:
	var fullest := {}
	var fill := -1
	for basket: Dictionary in residence.service_slots.get(Facilities.LAUNDRY_BASKET,[]):
		var count: int = home.laundry_baskets.get(basket.id,0)
		if not basket.id.is_empty() and count > fill:
			fullest = basket
			fill = count
	return fullest

func can_do_laundry() -> bool:
	var residence = residence_room()
	if residence == null:
		return false
	if laundry_step != LaundryStep.WASH:
		return laundry_step >= LaundryStep.FOLD or residence.service_slots.has(Facilities.DRYER)
	if not residence.service_slots.has(Facilities.WASHER) or not residence.service_slots.has(Facilities.DRYER):
		return false
	if laundry_collected:
		return true
	var basket := fullest_laundry_basket(residence)
	return home.laundry_baskets.get(basket.get("id"),0) == Facilities.LAUNDRY_CAPACITY and not home.households.values().any(
		func(other): return (other != self and (LAUNDRY in other.queue or other.laundry_collected or other.laundry_step != LaundryStep.WASH)
			and other.residence_room() == residence))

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
		activity_error = "Laundry needs reachable appliances." if laundry_collected else "Laundry needs a full basket and reachable appliances."
		return
	var residence = residence_room()
	if laundry_step == LaundryStep.WASH and not laundry_collected:
		for basket: Dictionary in residence.service_slots.get(Facilities.LAUNDRY_BASKET,[]):
			if home.laundry_baskets.get(basket.id,0) == Facilities.LAUNDRY_CAPACITY and route_to_slot(
					basket.merged({"pickup_basket":true}),"Going to the laundry basket"):
				return
		finish(false)
		activity_error = "Can’t reach the laundry basket from here."
		return
	var fixture: String = [Facilities.WASHER,Facilities.DRYER,"",Facilities.WARDROBE][laundry_step]
	var waiting_for_fixture := false
	for target: Dictionary in residence.service_slots.get(fixture,[]):
		if laundry_fixture_taken(target):
			waiting_for_fixture = true
			continue
		if route_to_slot(target,LAUNDRY_WALK[laundry_step]):
			if laundry_collected and not is_instance_valid(food):
				food = HomeArt.basket_clothes(resident.visual,HELD_CLOTHES)
			return
	if laundry_step == LaundryStep.WASH and not waiting_for_fixture:
		finish(false)
		activity_error = "Can’t reach the washer from here."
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
	if slot.has("face"):
		var toward: Vector3 = home.editor.center(slot.face)-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
	if slot.has("pickup_basket"):
		timer = PICKUP_SECONDS
		message = "Picking up clothes"
		return
	timer = LAUNDRY_TIMES[laundry_step]
	message = LAUNDRY_WORK[laundry_step]
	if laundry_step == LaundryStep.WASH:
		message = "Loading the washer"
	elif laundry_step == LaundryStep.STORE and not slot.has("key"):
		message = "Setting folded clothes on the floor"
	elif laundry_step == LaundryStep.STORE:
		begin_wardrobe_storage()
		return
	if laundry_step >= LaundryStep.FOLD and not is_instance_valid(food):
		food = HomeArt.folded_clothes(resident.visual,HELD_CLOTHES)

func lift_basket_clothes(progress: float) -> void:
	var contents: Node3D = home.editor.nodes[slot.key].get_node("BasketClothes")
	var lift := smoothstep(.4,1.0,progress)
	var bend := smoothstep(0.0,.4,progress)*(1.0-lift)
	resident.visual.rotation.x = .32*bend
	if progress < .4:
		reach_for_clothes(contents.global_position,bend)
		return
	if not laundry_collected:
		home.laundry_baskets.erase(slot.id)
		home.draw_laundry_baskets()
		laundry_collected = true
		home.save_in = 0.0
		food = HomeArt.basket_clothes(resident.visual,HELD_CLOTHES)
	food.position = resident.visual.to_local(contents.global_position).lerp(HELD_CLOTHES,lift)
	reach_for_clothes(food.global_position)

func reach_for_clothes(center: Vector3, amount := 1.0) -> void:
	for arm: Node3D in resident.arms:
		var edge: Vector3 = resident.visual.global_basis.x * signf(arm.position.x)*.15
		pose_reaching_paw(arm,center+edge,amount)

func finish_laundry(completed: bool) -> void:
	if completed and slot.has("pickup_basket"):
		plan()
		return
	var stored := slot.has("key")
	stop_using()
	if completed and laundry_step < LaundryStep.STORE:
		laundry_collected = false
		laundry_step += 1
	else:
		queue.pop_front()
		if completed:
			if not stored:
				home.laundry_piles[slot.at] = int(home.laundry_piles.get(slot.at,0))+1
				home.draw_laundry_piles()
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
	return free_bath_seat(key) >= 0

func free_bath_seat(key: Vector4i) -> int:
	var capacity := HomeArt.SPA_SEATS.size() if home.editor.pieces.get(key,[""])[0] == Facilities.SPA_TUB else 1
	var claimed := {}
	for routine in home.routines.values():
		if routine != self and routine.bath_seat >= 0 and routine.slot.get("key") == key:
			claimed[routine.bath_seat] = true
	for seat in capacity:
		if not claimed.has(seat):
			return seat
	return -1

func pose_bath(tub: Node3D, spa: bool) -> void:
	var offset := Vector3.DOWN*.16
	var angle := tub.rotation.y
	if spa:
		var seat: Vector3 = HomeArt.SPA_SEATS[bath_seat]
		offset = seat + Vector3.DOWN*.26
		angle += atan2(-seat.x,-seat.z)
	resident.visual.rotation.y = angle
	resident.visual.position = tub.position - resident.position + tub.basis*offset
	bath_steam = HomeArt.start_bath_steam(tub,bath_seat if spa else -1)

func can_eat_from(target: Dictionary, direct: bool) -> bool:
	if home.unreserved_food(target.id) <= 0:
		return false
	var room = home.graph.fixture_rooms.get(target.key)
	if home.can_use_fridge(resident,room):
		return true
	return direct and (room == null or (room.register_id < 0 and (room.structures.is_empty() or
		(room.structures.size() == 1 and home.facility_type(room.structures[0]) == Facilities.HOME))))

func can_sleep_in(target: Dictionary) -> bool:
	var owner: CharacterBody3D = home.bed_owner(target.id)
	return (owner == null or owner == resident) and not home.routines.values().any(func(other):
		return other != self and ((other.meal_seat.get("key") == target.key and other.meal_seat.get("id") == target.id) or
			(other.slot.get("key") == target.key and other.slot.get("id") == target.id and (other.night_arrived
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
	if room != null:
		for kind: String in home.Routes.MEAL_TABLES + ["Bed"]:
			var seats: Array = room.service_slots.get(kind,[])
			if kind == "Bed" and room.beds.has(bed_id):
				seats = [room.beds[bed_id]] + seats
			for target: Dictionary in seats:
				if target.at == slot.at and kind != "Bed" and not target.has("chair"):
					continue
				if can_use_meal_seat(target,kind == "Bed") and route_to(home.editor.center(target.at),
						"Taking food to the bed" if kind == "Bed" else "Taking food to the table"):
					meal_seat = target
					return true
	var cell: Vector2i = home.editor.cell_at(resident.position)
	for step: Vector2i in home.editor.STEPS:
		var at := cell+step
		var target := {"at":at,"face":cell}
		var spot: Vector3 = home.editor.center(at)
		if at != slot.at and home.graph.connected(cell,at) and can_use_meal_seat(target,false) and not home.routines.values().any(
				func(other): return other != self and other.resident.position.distance_to(spot) < .55):
			if route_to(spot,"Finding a place to eat"):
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
	if action != "Eat" or counter_line.get("key") != target.key:
		leave_counter_line()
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
	if outing_partner != null or home.facility_type(visit_id) in [Facilities.SCHOOL,Facilities.CINEMA] or visit_id == Facilities.MOVIE_NIGHT:
		finish(false)
		return
	if night_phase != 0 and slot.has("screen"):
		stop_night()
		plan()
		return
	if chat_bench != null:
		resolve_chat(false)
		return
	manual_seat = null
	resident.stand()
	plan()

func pose_drinking(elapsed: float, delta: float) -> void:
	resident.walk(Vector3.ZERO,delta)
	var reach := smoothstep(.06,.55,elapsed)*(1.0-smoothstep(4.25,4.88,elapsed))
	var lean := smoothstep(.50,1.05,elapsed)*(1.0-smoothstep(3.98,4.55,elapsed))
	var sip := pow(maxf(0.0,sin((elapsed-.95)*8.0)),2.0)*lean
	resident.visual.position = resident.visual.basis.z.normalized()*(.08*lean-.16*reach)
	resident.body.rotation.x = .10*lean
	resident.head_joint.rotation.x = .22*lean+.13*sip
	resident.arms[0].rotation.x = -1.10*reach
	for drop: Node3D in food.get_children():
		var progress := fposmod(elapsed*2.3-float(drop.get_index())/food.get_child_count(),1.0)
		drop.visible = elapsed > .48 and elapsed < 4.45
		drop.position = FacilityArt.FOUNTAIN_SPOUT.lerp(FacilityArt.FOUNTAIN_LANDING,progress) + Vector3.UP*(.30*sin(PI*progress))

func pose_playground(elapsed: float, delta := 0.0) -> void:
	var equipment: Node3D = home.editor.nodes.get(slot.key)
	if equipment == null:
		return
	var item: String = slot.activity
	if item in ["Stepping stones","Balance beam","Capybara spring rider","Merry-go-round","Sandpit"]:
		resident.walk(Vector3.ZERO,delta)
	var side := -1.0 if equipment.to_local(resident.sit_anchor).x < .4 else 1.0
	if item == "Seesaw":
		side = -1.0 if equipment.to_local(home.editor.center(slot.face)).x < Playground.SEESAW_PIVOT.x else 1.0
	elif item == "Merry-go-round":
		side = Playground.roundabout_side(equipment,home.editor.center(slot.face))
	if item in ["Seesaw","Merry-go-round"]:
		elapsed = maxf(0.0,home.game_time-playground_started)
	resident.position = Playground.ride(equipment,item,elapsed,visit_seconds(Facilities.PLAYGROUND),side)
	resident.visual.rotation.y = equipment.rotation.y
	if item == "Seesaw":
		resident.visual.rotation.y -= side*PI/2
	elif item == "Flying fox":
		for arm: Node3D in resident.arms:
			arm.rotation.x = -1.25
	elif item == "Capybara spring rider":
		resident.body.rotation.x = equipment.get_node("SpringRider").rotation.x
		for arm: Node3D in resident.arms:
			arm.rotation.x = -.95
	elif item == "Merry-go-round":
		resident.visual.rotation.y += equipment.get_node("Roundabout").rotation.y + (PI if side < 0 else 0.0)
	elif item == "Sandpit":
		resident.visual.rotation.y += equipment.get_node("Truck").rotation.y
		for arm: Node3D in resident.arms:
			arm.rotation.x = -.88
	elif item in ["Stepping stones","Balance beam"]:
		resident.visual.position.y = 0.0
		var on_beam := item == "Balance beam"
		var wobble := sin(elapsed*16.0)*exp(-pow((elapsed-1.94)/.25,2.0)) if on_beam else 0.0
		var stride := .24*sin(elapsed*TAU*1.5)*(1.0-absf(wobble)) if on_beam else 0.0
		var tuck := 0.0 if on_beam else -.35*smoothstep(.16,.36,equipment.to_local(resident.position).y)
		resident.body.rotation.z = wobble*.19
		for index in resident.legs.size():
			var limb_side := -1.0 if index == 0 else 1.0
			var leg: Node3D = resident.legs[index]
			leg.position.y = .361
			leg.rotation = Vector3(tuck+stride*limb_side,0,0)
			var arm: Node3D = resident.arms[index]
			arm.rotation = Vector3(-.13,0,limb_side*(.35+absf(wobble)*.32) if on_beam else 0.0)

func finish_playground_ride() -> void:
	home.finish_build_use(visit_id)
	var partner: RefCounted = home.routines.get(outing_partner)
	var riders := [self] if partner == null else [self,partner]
	for rider: RefCounted in riders:
		for need: String in rider.visit_needs(Facilities.PLAYGROUND):
			if need != "Boredom":
				rider.needs[need] = 100.0
			elif rider.playground_used.is_empty():
				rider.finish_leisure(rider.visit_leisure(Facilities.PLAYGROUND))
		rider.playground_used[rider.slot.key] = true
		rider.stop_using()
		rider.slot = {}
		rider.outing_arrived = false
	home.save_in = 0.0
	if partner != null and not playground_single:
		var companion_options: Array[Dictionary] = partner.playground_options(true)
		for seat: Dictionary in playground_options(true):
			for other: Dictionary in companion_options:
				if not home.shared_seats(Facilities.PLAYGROUND,seat,other):
					continue
				var first_routed := route_to_slot(seat,"Going to the " + seat.activity.to_lower())
				var second_routed: bool = partner.route_to_slot(other,"Going to the " + other.activity.to_lower())
				if not first_routed or not second_routed:
					finish(false)
				return
	for rider: RefCounted in riders:
		rider.outing_partner = null
	for rider: RefCounted in riders:
		rider.continue_playground()

func continue_playground() -> void:
	if not playground_single:
		var options := playground_options()
		if not options.is_empty():
			if not route_to_slot(options[0],"Going to the " + options[0].activity.to_lower()):
				finish(false)
			return
		var ride_in_use: bool = home.routines.values().any(func(other):
			var ride: Dictionary = other.slot
			return other != self and other.visit_id == visit_id and not ride.is_empty() and ride.activity != "Seesaw" and not playground_used.has(ride.key))
		if ride_in_use:
			retry = .5
			message = "Waiting for a turn"
			return
	queue.pop_front()
	plan()

func waiting_for_playground_ride() -> bool:
	return not playground_used.is_empty() and slot.is_empty() and home.facility_type(visit_id) == Facilities.PLAYGROUND

func playground_options(with_friend := false) -> Array[Dictionary]:
	var options: Array[Dictionary] = home.visit_options(visit_id,resident,false,"",true,with_friend)
	return options.filter(func(seat: Dictionary): return not playground_used.has(seat.key))

func start_pottery_pickup() -> bool:
	var delivery := PotteryVisit.new({})
	if not delivery.begin_pickup(self):
		return false
	pottery = delivery
	return true

func pose_present(elapsed: float) -> void:
	var pile: Node3D = home.editor.nodes[slot.key]
	var gift := pile.get_node("InspectionGift") as Node3D
	if not is_instance_valid(food):
		food = home.editor.Christmas.inspection_gift(resident.visual)
	gift.hide()
	var ground: Vector3 = gift.global_position
	var facing := ground-resident.position
	resident.visual.rotation.y = atan2(facing.x,facing.z)
	var lift := smoothstep(.18,1.02,elapsed)*(1.0-smoothstep(2.95,3.70,elapsed))
	var bend := (1.0-lift)*(smoothstep(0.0,.3,elapsed)-smoothstep(3.55,3.8,elapsed))
	var shake := smoothstep(1.05,1.22,elapsed)*(1.0-smoothstep(2.65,2.9,elapsed))*sin(elapsed*28.0)
	var listen := smoothstep(1.0,1.35,elapsed)*(1.0-smoothstep(2.7,3.0,elapsed))
	resident.visual.position.y = -.16*bend
	resident.body.rotation.x = .46*bend
	resident.head_joint.rotation.x += .28*bend
	resident.head_joint.rotation.z = -.21*listen
	for i in resident.arms.size():
		var arm: Node3D = resident.arms[i]
		arm.rotation.x = lerpf(-.6,-1.45,lift)+.12*shake
		arm.rotation.z = (1.0 if i == 0 else -1.0)*.54*lift
	var held: Vector3 = resident.visual.to_global(Vector3(.06+.035*shake,.65+.048*shake,.48))
	var held_basis := Basis.from_euler(Vector3(.12*shake,resident.visual.rotation.y,.23*shake))
	held_basis = held_basis.scaled_local(resident.visual.global_basis.get_scale())
	food.global_transform = gift.global_transform.interpolate_with(Transform3D(held_basis,held),lift)
	if elapsed >= 1.22 and message == "Picking up a present":
		message = "Shaking a present to guess what's inside"
		home.last_present_shake_day = floori(home.game_time/home.DAY)
		home.save_in = 0.0

func stop_using(keep_counter_line := false) -> void:
	if is_instance_valid(boba_order):
		boba_order.stop()
		boba_order = null
	clear_sunset_pose()
	if visit_id == Facilities.PRESENT_SHAKE and is_instance_valid(food):
		var pile: Node3D = home.editor.nodes.get(slot.key)
		if pile != null:
			pile.get_node("InspectionGift").show()
		resident.visual.position.y = 0.0
		resident.body.rotation.x = 0.0
		resident.head_joint.rotation.z = 0.0
		for arm: Node3D in resident.arms:
			arm.rotation.z = 0.0
	if pottery != null:
		if not pottery.orders.is_empty():
			home.leisure.finish_pottery_pickup(resident,false)
		pottery.stop()
		pottery = null
	if is_instance_valid(picnic_cooking):
		picnic_cooking.hide()
		picnic_cooking.queue_free()
	picnic_cooking = null
	if springs != null:
		springs.stop(self)
		springs = null
	if fitting != null:
		fitting.stop(resident)
		fitting = null
	if not keep_counter_line:
		leave_counter_line()
		cafe_order = ""
		clear_cafe_work()
	home.bakery.stop_work(self)
	home.bakery.stop_delivery(self)
	if is_instance_valid(grocery_pickup):
		grocery_pickup.hide()
		grocery_pickup.queue_free()
		grocery_pickup = null
	if bakery_waiting:
		bakery_waiting = false
		bakery_elapsed = 0.0
		if is_instance_valid(bakery_loaf):
			bakery_loaf.hide()
			bakery_loaf.queue_free()
		bakery_loaf = null
	resident.release_sleeping_paw()
	stop_sticker_handoff()
	doctor_wait = -1.0
	clinic_scale = {}
	collecting_ticket = false
	clear_cinema_serving()
	clear_cinema_vacuum()
	clear_cinema_rubbish_work()
	cinema_swept_room = null
	cinema_snack_stop = {}
	cinema_snack_order = ""
	if is_instance_valid(cinema_refreshments):
		cinema_refreshments.hide()
		cinema_refreshments.queue_free()
		resident.arms[1].basis = Basis.IDENTITY
	cinema_refreshments = null
	cinema_bite = null
	cinema_spill = null
	cinema_dropped = 0
	clear_waiting_toys()
	if is_instance_valid(bath_steam):
		bath_steam.emitting = false
	bath_steam = null
	bath_seat = -1
	if not queue.is_empty() and queue[0] in [LAUNDRY,PUT_AWAY] and slot.has("key"):
		pose_laundry_wardrobe(0.0,0.0)
	if not queue.is_empty() and queue[0] == LAUNDRY:
		for arm: Node3D in resident.arms:
			arm.basis = Basis.IDENTITY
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
	if resident.sitting:
		var screen := watched_movie()
		if screen != null:
			leave_movie(screen)
	if visit_id == Facilities.TREE_POSE:
		resident.arms[1].rotation.z = 0.0
	if visit_id == Facilities.DRINK_WATER:
		resident.body.rotation.x = 0.0
		resident.head_joint.rotation.x = 0.0
		resident.arms[0].rotation.x = 0.0
	if home.facility_type(visit_id) == Facilities.SCHOOL or (is_instance_valid(food) and food.name == &"ClassPointer"):
		for arm: Node3D in resident.arms:
			arm.rotation = Vector3.ZERO
	if not gym_activity.is_empty():
		resident.visual.rotation.y = gym_facing
		resident.visual.position.y = 0.0
		resident.body.rotation = Vector3.ZERO
		resident.head_joint.rotation = Vector3.ZERO
		for limb: Node3D in resident.arms + resident.legs:
			limb.rotation = Vector3.ZERO
		gym_activity = ""
	if resident.sitting and slot.get("activity") in Facilities.PLAY_EQUIPMENT and home.editor.pieces.get(slot.key,[""])[0] == slot.activity:
		var equipment: Node3D = home.editor.nodes.get(slot.key)
		if equipment != null:
			Playground.reset(equipment,slot.activity)
		for arm: Node3D in resident.arms:
			arm.rotation.z = 0.0
	if exam != null:
		exam.stop()
		exam = null
	if skin_care != null:
		resident.head_space.remove_child(skin_care)
		skin_care.queue_free()
		skin_care = null
		resident.head_joint.rotation.x = 0.0
	if skincare_visit != null:
		skincare_visit.stop()
		skincare_visit = null
	if is_instance_valid(skincare_display):
		skincare_display.show()
	skincare_display = null
	if is_instance_valid(skincare_carry):
		skincare_carry.position = SKINCARE_GRIP
	if (not visit_id.is_empty() or not meal_seat.is_empty() or is_instance_valid(takeaway_bite)) and resident.sitting:
		resident.stand()
	meal_seat = {}
	timer = 0.0
	direct_fixture = null
	direct_only = false
	if not using_fridge.is_empty():
		if home.fridge_users.get(using_fridge) == resident:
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
	if not resident.leaving_cinema_chair:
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
	if not home.can_cross_room(resident,current,target):
		if not route_to(waypoints.back(),message):
			if night_phase != 0:
				evening_host = null
				slot = {}
				plan_night(night_phase == home.TimeOfDay.OVERNIGHT)
			elif not farm_task.is_empty():
				clear_farm_task()
			elif restock_register >= 0:
				clear_store_restock()
			elif work_id.is_empty() and not queue.is_empty():
				finish(false)
		resident.walk(Vector3.ZERO,delta)
		return true
	if not farm.is_empty() and not home.farm_gate_ready(resident,current,target,farm):
		resident.walk(Vector3.ZERO,delta)
		return true
	if target in home.graph.lift_links.get(current,[]):
		resident.position = waypoints.pop_front()
		resident.velocity = Vector3.ZERO
		return true
	if not home.is_player_controlled(resident) and home.scooter_route_step.is_valid():
		if home.scooter_route_step.call(resident,target):
			resident.walk(Vector3.ZERO,delta)
			return true
	var travel_speed := Resident.SCOOTER_SPEED if resident.riding_scooter else Resident.WALK_SPEED
	resident.walk(difference.limit_length(travel_speed*delta*speed)/(travel_speed*delta),delta)
	roll_trolley(delta)
	if is_instance_valid(cinema_refreshments):
		resident.arms[0].rotation.x = -.85
	home.record_walk(previous,resident.position)
	if night_phase == 0 and work_id.is_empty() and not queue.is_empty() and queue[0] == TAKEAWAY:
		resident.arms[1].rotation.x = -.63
	elif night_phase == 0 and work_id.is_empty() and not queue.is_empty() and queue[0] == STORE_SKINCARE:
		resident.arms[1].rotation.x = -.74
		skincare_carry.global_rotation = resident.visual.global_rotation
	elif is_instance_valid(food) and food.name == &"CinemaTicket":
		resident.arms[1].rotation.x = -.85
	elif is_instance_valid(food) and food.name == &"BasketClothes":
		reach_for_clothes(food.global_position)
	elif night_phase == 0 and work_id.is_empty() and not queue.is_empty() and (
		(queue[0] == LAUNDRY and laundry_step == LaundryStep.STORE) or (queue[0] == PUT_AWAY and floor_laundry_carried)):
		if not is_instance_valid(food):
			food = HomeArt.folded_clothes(resident.visual,HELD_CLOTHES)
		for arm: Node3D in resident.arms:
			arm.rotation.x = -.65
	return true

func questioning_case_contact() -> bool:
	return investigating_crime and work_id == home.crime.get("id") and investigation_time > 0.0 and not being_carried and night_phase != home.TimeOfDay.OVERNIGHT

func clear_cafe_work() -> void:
	if not cafe_work.is_empty():
		resident.arms[1].rotation.z = 0.0
		resident.visual.position.x = 0.0
		resident.visual.position.z = 0.0
	if is_instance_valid(cafe_machine_steam):
		cafe_machine_steam.emitting = false
	cafe_machine_steam = null
	if is_instance_valid(cafe_brew_cup):
		cafe_brew_cup.hide()
		cafe_brew_cup.queue_free()
	cafe_brew_cup = null
	if is_instance_valid(cafe_work_prop):
		cafe_work_prop.hide()
		cafe_work_prop.queue_free()
		cafe_work_prop = null
	cafe_work = {}

func approach_work_station(target: Dictionary, activity: String, delta: float, blocked: Array = []) -> bool:
	var at: Vector3 = home.editor.center(target.at)+target.get("offset",Vector3.ZERO)
	message = activity
	if resident.position.distance_to(at) > .09:
		if waypoints.is_empty() or waypoints.back() != at:
			waypoints = home.town_route(resident.position,at,resident,"",blocked)
		walk_route(delta)
		if is_instance_valid(cafe_work_prop):
			resident.arms[1].rotation.x = -.85
		return false
	waypoints.clear()
	resident.walk(Vector3.ZERO,delta)
	var toward: Vector3 = home.editor.center(target.face)-resident.position
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	return true

func brew_cafe_coffee(spot: Dictionary, customer_tile: Vector2i, delta: float) -> void:
	if not approach_work_station(spot,"Going to the espresso machine",delta,[customer_tile]):
		return
	message = "Making espresso"
	var machine: Node3D = home.editor.nodes[spot.key]
	var tray: Vector3 = machine.to_global(FacilityArt.ESPRESSO_TRAY)
	if not is_instance_valid(cafe_brew_cup):
		cafe_brew_cup = FacilityArt.coffee_cup(resident.visual,Vector3.ZERO,false)
		cafe_machine_steam = machine.get_node("MachineSteam")
	cafe_work.elapsed += delta
	var elapsed: float = cafe_work.elapsed
	cafe_machine_steam.emitting = elapsed >= .25 and elapsed < 1.40
	var pickup := smoothstep(1.40,1.82,elapsed)
	var press := smoothstep(0.0,.27,elapsed)*(1.0-smoothstep(.32,.72,elapsed))
	var toward: Vector3 = resident.visual.basis.z.normalized()
	var lean := toward*.21*smoothstep(0.0,.28,elapsed)*(1.0-pickup)
	resident.visual.position.x = lean.x
	resident.visual.position.z = lean.z
	resident.arms[1].rotation.x = -.85-1.05*press-.49*sin(PI*pickup)
	resident.head_joint.rotation.x += .13*(1.0-pickup)
	var hand: Vector3 = resident.visual.to_global(Vector3(.15,.74,.47))
	cafe_brew_cup.global_position = tray.lerp(hand,pickup)+Vector3.UP*sin(PI*pickup)*.10
	var cup_steam: CPUParticles3D = cafe_brew_cup.get_node("CupSteam")
	cup_steam.emitting = elapsed >= 1.40
	if elapsed >= 1.82:
		cafe_work.brewed = true
		cafe_work.elapsed = 0.0

func tick_cafe_work(id: String, delta: float) -> void:
	var room = home.graph.structure_rooms[id]
	var line: Array = home.counter_lines.get(room.cafe_counter.key,[])
	var guest = line.front() if not line.is_empty() else null
	if guest != null and (guest.service_call != id or not guest.cafe_order.is_empty()):
		guest = null
	if guest == null:
		var cleanup: Dictionary = home.cafe_cleanup_slot(id)
		if cleanup.is_empty():
			clear_cafe_work()
			approach_work_station(room.work_slot,"Waiting at the café register",delta)
			return
		if cafe_work.get("cleanup") != cleanup:
			clear_cafe_work()
			cafe_work = {"cleanup":cleanup,"elapsed":0.0}
		if not approach_work_station(cleanup,"Going to wipe the café table",delta):
			return
		message = "Wiping up spilled coffee"
		var table: Node3D = home.editor.nodes[cleanup.key]
		if not is_instance_valid(cafe_work_prop):
			cafe_work_prop = Art.box(resident.visual,Vector3.ZERO,Vector3(.18,.023,.14),"e7a984")
		cafe_work.elapsed += delta
		var sweep := sin(cafe_work.elapsed*15.0)
		var edge: Vector3 = (resident.position-table.global_position).slide(Vector3.UP).normalized()
		var across := Vector3.UP.cross(edge)
		var wipe_at := table.global_position + Vector3.UP*.615 + across*sweep*.18 + edge*.08
		var reach := smoothstep(0.0,.22,cafe_work.elapsed)
		var step := clampf(resident.position.distance_to(wipe_at)-.68,0.0,.55)*reach
		resident.visual.position.x = -edge.x*step
		resident.visual.position.z = -edge.z*step
		cafe_work_prop.global_position = resident.visual.to_global(Vector3(.19,.56,.42)).lerp(wipe_at,reach)
		resident.arms[1].rotation.x = -.7-.77*reach
		resident.arms[1].rotation.z = sweep*.23*reach
		if cafe_work.elapsed >= 1.30:
			var spill: Node3D = table.get_node("CoffeeSpill")
			spill.hide()
			spill.queue_free()
			home.cafe_spills.erase(cleanup.key)
			home.save_in = 0.0
			clear_cafe_work()
		return
	var blocked := [room.cafe_counter.at]
	if cafe_work.get("guest") != guest.resident:
		clear_cafe_work()
		var display := {}
		if not home.cafe_serves_coffee_only(id) and (guest.needs.Hunger < 75.0 or randf() < .35):
			var nearest := INF
			for option: Dictionary in room.service_slots.get(Facilities.CAKE_DISPLAY,[]):
				var distance: float = resident.position.distance_squared_to(home.editor.center(option.at))
				if option.at != room.cafe_counter.at and distance < nearest and not home.town_route(
					home.editor.center(room.work_slot.at),home.editor.center(option.at),resident,"",blocked).is_empty():
					nearest = distance
					display = option
		cafe_work = {"guest":guest.resident,"display":display,"collected":false,"elapsed":0.0}
	if not cafe_work.get("brewed",false):
		guest.message = "Waiting for coffee"
		brew_cafe_coffee(room.espresso_slot,room.cafe_counter.at,delta)
		return
	var display: Dictionary = cafe_work.display
	var cake := not display.is_empty()
	cafe_brew_cup.position = Vector3(-.19 if cake else .15,.74,.47)
	if not display.is_empty() and not cafe_work.collected:
		guest.message = "Waiting for cake"
		var arrived := approach_work_station(display,"Fetching a slice of cake",delta,blocked)
		resident.arms[0].rotation.x = -.85
		if not arrived:
			return
		cafe_work.elapsed += delta
		var reach := smoothstep(0.0,.26,cafe_work.elapsed)
		var pickup := smoothstep(.26,.64,cafe_work.elapsed)
		resident.arms[1].rotation.x = -.4-1.28*reach+.83*pickup
		resident.head_joint.rotation.x += .18*reach
		if reach >= 1.0:
			if not is_instance_valid(cafe_work_prop):
				cafe_work_prop = Node3D.new()
				resident.visual.add_child(cafe_work_prop)
				Art.disc(cafe_work_prop,Vector3.ZERO,Vector3(.25,.024,.24),"fff5e4")
				FacilityArt.cake_slice(cafe_work_prop,Vector3.UP*.074)
			var shelf: Vector3 = home.editor.center(display.face) + Vector3.UP*.75 + resident.visual.basis.z.normalized()*-.16
			var hand: Vector3 = resident.visual.to_global(Vector3(.15,.74,.47))
			cafe_work_prop.global_position = shelf.lerp(hand,pickup)+Vector3.UP*sin(PI*pickup)*.09
		if pickup >= 1.0:
			cafe_work.collected = true
			cafe_work.elapsed = 0.0
		return
	var arrived := approach_work_station(room.work_slot,"Taking the order to the register",delta,blocked)
	resident.arms[0 if cake else 1].rotation.x = -.85
	if not arrived:
		return
	message = "Handing over cake" if cake else "Handing over coffee"
	guest.message = "Collecting the order"
	cafe_work.elapsed += delta
	var reach := smoothstep(0.0,.70,cafe_work.elapsed)
	var receiving: Vector3 = guest.resident.visual.to_global(Vector3(-.19 if cake else .19,.73,.49))
	var holding: Vector3 = resident.visual.to_global(Vector3(.15,.74,.47))
	var order_prop := cafe_work_prop if cake else cafe_brew_cup
	order_prop.global_position = holding.lerp(receiving,reach)+Vector3.UP*sin(PI*reach)*.12
	if cake:
		var coffee_at: Vector3 = guest.resident.visual.to_global(Vector3(.19,.73,.49))
		cafe_brew_cup.global_position = cafe_brew_cup.global_position.lerp(coffee_at,reach)+Vector3.UP*sin(PI*reach)*.12
		resident.arms[0].rotation.x = -.7-.92*reach
		guest.resident.arms[1].rotation.x = -.4-.85*reach
	resident.arms[1].rotation.x = -.7-.92*reach
	guest.resident.arms[0 if cake else 1].rotation.x = -.4-.85*reach
	if cafe_work.elapsed >= .75:
		guest.cafe_order = "cake" if cake else "coffee"
		clear_cafe_work()

func tick_shop_opening(delta: float, manual: bool) -> bool:
	var job: String = home.opening_shop_for(resident)
	var delivering_here: bool = not job.is_empty() and groceries and not queue.is_empty() and home.closed_fridge_shop(queue[0].trim_prefix(REFILL)) == job
	var other_task := not queue.is_empty() and not delivering_here
	if not opening_shop.is_empty() and (job != opening_shop or manual or other_task):
		waypoints.clear()
		opening_shop = ""
	if job.is_empty() or morning_busy() or resident.sitting or timer > 0.0 or chat_partner != null or direct_fixture != null:
		return false
	var entrances: Array[Vector2i] = home.shop_approaches[job]
	for access in entrances:
		if resident.position.distance_to(home.editor.center(access)) < .18:
			home.unlock_shop(job)
			if not opening_shop.is_empty() or delivering_here:
				plan()
				if queue.is_empty() and home.facility_type(job) == Facilities.CINEMA and not home.cinema_ticket_pending(job):
					leave_cinema_work(job)
			return false
	if manual or home.is_player_controlled(resident) or other_task:
		return false
	if not opening_shop.is_empty() and walk_route(delta):
		return true
	opening_shop = ""
	opening_retry = maxf(0.0,opening_retry-delta)
	if opening_retry > 0.0:
		return false
	var best: Array[Vector3] = []
	for access in entrances:
		var route := route_between(resident.position,home.editor.center(access))
		if not route.is_empty() and (best.is_empty() or route.size() < best.size()):
			best = route
	if best.is_empty():
		opening_retry = 1.0
		return false
	opening_shop = job
	waypoints = best
	message = "Opening " + (home.facility_type(job) if not job.begins_with("grocery:") else "the grocery")
	return true

func leave_cinema_work(id: String) -> void:
	var exit = home.workplace_exit(id,resident,true)
	if exit is Vector3:
		route_to(exit,"Taking a break")

func tick_work(delta: float) -> bool:
	if sticker_patient != null:
		home.routines[sticker_patient].tick_sticker_handoff(delta)
		return true
	var assigned: String = home.facility_jobs.get(resident.resident_id,"")
	var station: Dictionary = home.station_duties(assigned).get(resident,{})
	var job: String = home.service_job(resident,station)
	var investigating: bool = not job.is_empty() and home.crime.get("id") == job
	if job != work_id or investigating != investigating_crime:
		if not job.is_empty():
			cancel(WATER_PLANTER)
			cancel(WATCH_GARDEN)
			cancel(FACILITY+Facilities.PRESENT_SHAKE)
			stop_night()
		clear_store_restock()
		var previous_job := work_id
		if home.facility_type(previous_job) == Facilities.CLOTHES_SHOP:
			ClothesVisit.reset_pose(resident)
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
				if queue.is_empty() and (home.workplace_ready(previous_job) or home.closed_shops.has(previous_job)):
					if home.facility_type(previous_job) == Facilities.CINEMA:
						leave_cinema_work(previous_job)
						return false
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
		if outing_partner != null or fitting != null or springs != null:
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
	var dropoff: Dictionary = home.leisure.pottery_dropoff(job)
	if not dropoff.is_empty() and home.facility_worker(job) == resident and home.leisure.pottery_counter_open(job):
		if not cafe_work.is_empty():
			clear_cafe_work()
		home.leisure.put_pottery_away(self,job,dropoff,delta)
		return true
	if home.facility_type(job) == Facilities.CAFE:
		tick_cafe_work(job,delta)
		return true
	if home.facility_type(job) == Facilities.BAKERY:
		home.bakery.tick_work(self,job,delta)
		return true
	var skincare_customer = home.skincare_customer(job)
	if skincare_customer != null and skincare_customer.skincare_visit != null and skincare_customer.skincare_visit.attendant == resident:
		message = "Applying skincare"
		return true
	var is_stand: bool = home.stands.has(job)
	var venue: String = home.stands[job].name if is_stand else home.facility_type(job)
	if venue == Facilities.BOBA_CART and home.boba_customer(resident) != null:
		return true # The customer's order poses both residents together.
	var serving_tables: bool = home.restaurant_waiter(job) == resident
	var contact: CharacterBody3D = home.case_contact() if investigating else null
	var target: Vector3 = home.case_target(contact) if investigating else home.service_target(job)
	if not station.is_empty():
		target = station.target
	var shopper = home.fitting_customer(job) if venue == Facilities.CLOTHES_SHOP else null
	if shopper != null:
		for arm: Node3D in resident.arms:
			arm.rotation.z = 0.0
	var bakery = home.bakery_customer(job) if venue == Facilities.GROCERY and (station.is_empty() or station.has("bakery")) else null
	if bakery != null:
		target = bakery.bakery_spot(bakery.slot.back)
	var spill: Node3D = home.cinema_cleanup(job) if venue == Facilities.CINEMA else null
	var rubbish: Dictionary = home.cinema_rubbish_collection(job) if venue == Facilities.CINEMA and spill == null else {}
	if not rubbish.is_empty():
		clear_cinema_vacuum()
		tick_cinema_rubbish(rubbish,delta)
		return true
	clear_cinema_rubbish_work()
	if spill != null:
		target = home.editor.center(spill.get_meta("aisle"))
	else:
		clear_cinema_vacuum()
	if (not station.is_empty() or venue in [Facilities.CINEMA,Facilities.GROCERY,Facilities.CLOTHES_SHOP,Facilities.SKINCARE]) and not waypoints.is_empty() and waypoints.back() != target:
		waypoints.clear()
	if spill != null and not is_instance_valid(cinema_vacuum):
		waypoints = cinema_sweep_route(spill,target)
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
	if contact != null:
		if contact != home.case_owner() and (contact == resident or home.routines[contact].being_carried):
			home.advance_case_witness()
			waypoints.clear()
			investigation_time = 0.0
			return true
		var from: Vector2i = home.editor.cell_at(resident.position)
		var to: Vector2i = home.editor.cell_at(target)
		if not home.routines[contact].being_carried and resident.position.distance_to(target) < CASE_TALK_DISTANCE and (from == to or home.graph.connected(from,to)):
			waypoints.clear()
			resident.walk(Vector3.ZERO,delta)
			var toward := contact.position-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			message = "Asking " + contact.resident_name + " · Is this yours?"
			home.crime_status = message
			investigation_time += delta
			if investigation_time >= CASE_QUESTION_SECONDS:
				investigation_time = 0.0
				home.finish_case_question(resident,contact)
			return true
		investigation_time = 0.0
		if not waypoints.is_empty() and home.editor.cell_at(waypoints.back()) != to:
			waypoints.clear()
	if bakery != null and resident.position.distance_to(target) < .08:
		waypoints.clear()
		resident.walk(Vector3.ZERO,delta)
		var toward: Vector3 = home.editor.center(bakery.slot.face)-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
		message = "Handing over a fresh loaf"
		bakery.hand_over_loaf(resident,delta)
		return true
	var at_spill := spill != null and waypoints.size() <= 2 and resident.position.distance_to(target) < .28
	if contact == null and bakery == null and (at_spill or (spill == null and resident.position.distance_to(target) < .12)):
		if venue == Facilities.CINEMA:
			waypoints.clear()
		resident.walk(Vector3.ZERO,delta)
		if spill != null:
			waypoints.clear()
			message = "Vacuuming the theatre"
			vacuum_cinema_spill(spill,delta)
		elif investigating:
			message = "Investigating · " + home.crime.kind
			home.crime_status = message + " · " + resident.resident_name
			investigation_time += delta
			if investigation_time >= 4.0:
				waypoints.clear()
				investigation_time = 0.0
				home.investigate_case(resident)
		else:
			var duty: Dictionary = home.duty_slot(job) if station.is_empty() and not is_stand else station
			var face: Vector3 = home.editor.nodes[home.stands[job].key].position if is_stand else home.editor.center(duty.face)
			var toward := face-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			message = "Serving drinks at the table" if serving_tables else "Serving customers · " + venue
			if shopper != null:
				if shopper.fitting.stage < ClothesVisit.Stage.TO_REGISTER:
					ClothesVisit.face(resident,home.editor.center(shopper.fitting.layout.mirror.at))
				fitting_compliment = shopper.fitting.staff_pose(resident)
				if shopper.fitting.stage == ClothesVisit.Stage.PACKING:
					message = "Packing the new outfit"
			if venue == Facilities.SCHOOL:
				resident.arms[0].rotation = Vector3.ZERO
				teach_school(job)
		return true
	if waypoints.is_empty():
		duty_retry = maxf(0.0,duty_retry-delta)
		if duty_retry > 0:
			return true
		var activity := "Called to " + venue
		if bakery != null:
			activity = "Walking to the bakery cart"
		if spill != null:
			activity = "Heading to vacuum the theatre"
		if serving_tables:
			activity = "Bringing drinks to the table" if drinks_collected else "Collecting drinks from the fridge"
		if investigating:
			activity = "Looking for " + contact.resident_name if contact != null else "Responding · " + home.crime.kind
		if shopper != null:
			var fitting_layout: Dictionary = shopper.fitting.layout
			var guest: Dictionary = fitting_layout.mirror if shopper.fitting.stage < ClothesVisit.Stage.TO_REGISTER else fitting_layout.register
			waypoints = home.town_route(resident.position,target,resident,"",[guest.at])
			if not waypoints.is_empty():
				message = activity
		if waypoints.is_empty() and not route_to(target,activity):
			if contact != null and contact != home.case_owner():
				home.advance_case_witness()
				return true
			duty_retry = 1.0
			resident.walk(Vector3.ZERO,delta)
			message = "Can’t reach the workplace"
			if investigating:
				message = "Waiting for a clear route to " + (contact.resident_name if contact != null else "the report")
				home.crime_status = message
	if investigating and not waypoints.is_empty():
		home.crime_status = message + " · " + resident.resident_name
	walk_route(delta)
	if spill != null:
		message = "Vacuuming the aisles"
		pose_cinema_vacuum(.55*sin(resident.rest_phase*.5),.07)
		for pile: Node3D in home.cinema_spills:
			if is_instance_valid(pile) and pile.get_meta("cinema") == job:
				suck_cinema_kernels(pile,.30)
	return true

func watched_movie() -> Node3D:
	if slot.has("screen"):
		return home.editor.nodes.get(slot.screen)
	if slot.has("group") and home.facility_type(visit_id) == Facilities.CINEMA:
		return home.editor.nodes.get(Vector4i(0,slot.group.x,slot.group.y,1))
	return null

func leave_movie(screen: Node3D) -> void:
	if not home.routines.values().any(func(guest):
		return guest != self and guest.resident.sitting and guest.watched_movie() == screen):
		FacilityArt.stop_movie(screen)

func stop_night() -> void:
	if night_phase == 0:
		return
	stop_using()
	resident.stand()
	slot = {}
	night_phase = 0
	night_arrived = false
	waypoints.clear()
	retry = 0.0

func plan_night(overnight: bool) -> void:
	var room = home.bed_plot(bed_id)
	var host = home.routines.get(evening_host) if not overnight else null
	if host != null:
		var host_room = home.bed_plot(host.bed_id)
		if (not home.is_player_controlled(host.resident) and host_room != null and host_room.beds.has(host.bed_id)
				and home.can_enter_home(resident,host_room)):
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
		if outing_partner != null or visit_id == Facilities.PRESENT_SHAKE:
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
			if slot.has("key"):
				home.finish_home_build_use(home.graph.fixture_rooms.get(slot.key))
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
			resident.sit(bed.position + bed.basis.z*.78 + Vector3.UP*(.43+Facilities.bunk_rise(slot.id)))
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
		FacilityArt.play_movie(home.editor.nodes[slot.screen])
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
	if resident.leaving_cinema_chair:
		resident.walk(Vector3.ZERO,delta)
		if is_instance_valid(cinema_refreshments):
			resident.arms[0].rotation.x = -.85
		return
	if home.facility_type(visit_id) == Facilities.SKINCARE and not home.can_visit(visit_id,resident):
		finish(false)
		return
	if not fitting_compliment.is_empty():
		for arm: Node3D in resident.arms:
			arm.rotation.z = 0.0
	fitting_compliment = ""
	var phase: int = home.time_of_day()
	social_cooldown = maxf(0.0,social_cooldown-delta)
	if home.recycling.tick(self,delta):
		return
	if phase == home.TimeOfDay.DAYTIME and available_for_free_time():
		free_time_elapsed += delta
	else:
		free_time_elapsed = 0.0
	for need: String in needs:
		needs[need] = maxf(0.0,needs[need]-DECAY[need]*delta*(.25 if not work_id.is_empty() else 1.0))
	if resident.riding_scooter and home.is_player_controlled(resident):
		resident.walk(manual,delta)
		return
	if home.bus.engaged(resident):
		return
	if not sport_id.is_empty():
		if manual.length_squared() > .01 or not queue.is_empty() or not work_id.is_empty():
			home.sports.finish(sport_id)
		else:
			walk_route(delta)
			return
	if sticker_doctor != null and manual.length_squared() <= .01:
		var doctor = home.routines[sticker_doctor]
		if doctor.being_carried or doctor.work_id != visit_id or not home.can_visit(visit_id,resident) or sticker_doctor not in home.workplace_staff(visit_id):
			finish(true)
		return
	if night_phase == 0 and phase != home.TimeOfDay.DAYTIME:
		if not farm_task.is_empty():
			clear_farm_task()
		if not queue.is_empty() and (queue[0].begins_with(VISIT) or
			(not visit_id.is_empty() and not home.can_visit(visit_id,resident)) or
			(not stand_visit.is_empty() and not home.workplace_ready(stand_visit)) or
			((queue[0].begins_with(SHOPPING) or queue[0].begins_with(REFILL)) and not groceries and shopping_step < 3)):
			finish(false)
	if not service_call.is_empty() and home.service_staff_asleep(service_call):
		finish(false)
	var disposing := not queue.is_empty() and (queue[0].begins_with(LEAVE_CINEMA) or queue[0].begins_with(DISCARD))
	var early_bedtime: bool = phase == home.TimeOfDay.EVENING and work_id.is_empty() and wants_bedtime() \
		and not can_finish_before_bed() and not disposing and not slot.has("sunset")
	if not home.is_player_controlled(resident) and (phase == home.TimeOfDay.OVERNIGHT or early_bedtime):
		cancel(WATER_PLANTER)
		cancel(WATCH_GARDEN)
		cancel(WATCH_SUNSET)
		if early_bedtime and night_phase != home.TimeOfDay.OVERNIGHT:
			bedtime_day = floori(home.game_time/home.DAY)
			evening_host = null
			home.save_in = 0.0
		tick_night(delta,home.TimeOfDay.OVERNIGHT)
		return
	if night_phase != 0 and (phase != home.TimeOfDay.EVENING or home.is_player_controlled(resident)):
		stop_night()
		plan()
	if not home.is_player_controlled(resident) and morning_pending() and timer <= 0.0 and not nearby_chat and manual_seat == null:
		if fposmod(home.game_time,home.DAY)-home.day_start() < 1.0+schedule_offset(7) and minf(needs.Hunger,needs.Hygiene) >= 20.0:
			message = "Waking up"
			resident.walk(Vector3.ZERO,delta)
		else:
			begin_morning()
		return
	if tick_shop_opening(delta,manual.length_squared() > .01):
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
		if is_instance_valid(boba_order):
			finish(false)
		if not queue.is_empty() and queue[0] in [POTTERY_DELIVERY,WATER_PLANTER,WATCH_GARDEN,WATCH_SUNSET]:
			finish(false)
		var visit_type: String = home.facility_type(visit_id)
		if fitting != null or outing_partner != null or (resident.sitting and visit_type == Facilities.CINEMA) \
				or visit_id in [Facilities.TREE_POSE,Facilities.PRESENT_SHAKE,Facilities.PASTRIES,Facilities.DRINK_WATER] \
				or visit_type in Facilities.LEISURE_VENUES + [Facilities.CAFE,"Doctor",Facilities.SCHOOL,Facilities.GYM,Facilities.SKINCARE]:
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
		roll_trolley(delta)
		retry = .9
		return
	if slot.has("sunset"):
		if fposmod(home.game_time/home.HOUR,24.0) >= TownSky.SUNSET_LEAVE_HOUR or timer > 0.0:
			tick_sunset(delta)
		elif not walk_route(delta):
			begin_use()
		return
	if nearby_chat:
		if not home.chat_adjacent(resident,chat_partner):
			resolve_chat(false)
		elif not chat_tone.is_empty():
			chat_remaining -= delta
			if chat_remaining <= 0.0:
				resolve_chat(true)
		return
	if not home.is_player_controlled(resident) and timer <= 0.0 and not resident.sitting and work_id.is_empty() and direct_fixture == null and can_chat_in_place() and home.case_contact() == resident:
		for officer: CharacterBody3D in home.workplace_staff(home.crime.id):
			var routine = home.routines[officer]
			if routine.questioning_case_contact() and officer.position.distance_to(resident.position) < CASE_TALK_DISTANCE:
				var toward := officer.position-resident.position
				resident.visual.rotation.y = atan2(toward.x,toward.z)
				resident.walk(Vector3.ZERO,delta)
				return
	if direct_fixture == null and timer <= 0.0 and visit_id.is_empty() and manual_seat == null and home.bakery.tick_delivery(self,delta):
		return
	if direct_fixture == null and (tick_farm_task(delta) or tick_work(delta) or tick_restock(delta)):
		return
	if (queue.is_empty() and waypoints.is_empty() and timer <= 0.0 and not home.is_player_controlled(resident)
			and manual_seat == null and not resident.sitting and home.leisure.pottery_orders.has(resident.resident_id)):
		pottery_retry -= delta
		if pottery_retry <= 0.0:
			pottery_retry = 1.0
			if start_pottery_pickup():
				queue.push_front(POTTERY_DELIVERY)
				return
	if phase == home.TimeOfDay.EVENING and not home.is_player_controlled(resident) and queue.is_empty() and manual_seat == null and retry <= 0.0 and (night_phase == phase or (waypoints.is_empty() and home.seconds_since_closing() >= schedule_offset(11))):
		tick_night(delta,phase)
		return
	if manual_seat != null:
		resident.walk(Vector3.ZERO,delta)
		return
	if (not visit_id.is_empty() and not home.can_visit(visit_id,resident)) or (
		not service_call.is_empty() and (not home.workplace_ready(service_call) or resident in home.workplace_staff(service_call))):
		finish(false)
		return
	if pottery != null:
		pottery.tick(self,delta)
		return
	if springs != null:
		springs.tick(self,delta)
		return
	if fitting != null:
		fitting.tick(self,delta)
		return
	if not slot.is_empty() and home.facility_type(visit_id) == Facilities.SCHOOL:
		tick_school(delta)
		return
	if not service_call.is_empty() and service_call == visit_id and home.facility_type(visit_id) == Facilities.GYM:
		resident.walk(Vector3.ZERO,delta)
		return
	if is_instance_valid(boba_order):
		tick_boba_order(delta)
		return
	if doctor_wait >= 0.0:
		tick_doctor_wait(delta)
		return
	if cinema_serving > 0.0:
		tick_cinema_serving(delta)
		return
	if not using_fridge.is_empty() and home.fridge_users.get(using_fridge) == resident:
		var standing_position: Vector3 = resident.sit_anchor if resident.sitting else resident.position
		if standing_position.distance_to(home.editor.center(slot.at)) >= .65:
			home.fridge_users.erase(using_fridge)
			leave_counter_line()
	if tick_counter_line(delta):
		return
	if not service_call.is_empty() and home.facility_type(visit_id) == Facilities.BAKERY:
		resident.walk(Vector3.ZERO,delta)
		return
	if bakery_waiting:
		if bakery_elapsed == 0.0:
			resident.walk(Vector3.ZERO,delta)
		return
	if not service_call.is_empty() and waypoints.is_empty() and clinic_scale.is_empty():
		if home.facility_type(visit_id) == Facilities.CAFE:
			resident.walk(Vector3.ZERO,delta)
			begin_cafe_use()
			if message == "Collecting the order":
				resident.arms[0].rotation.x = -.9
				resident.arms[1].rotation.x = -.9
			return
		var worker: CharacterBody3D = home.serving_worker(service_call,slot.get("key"))
		if timer > 0 and (worker == null or (exam != null and worker != exam.doctor)
				or (skincare_visit != null and worker != skincare_visit.attendant)):
			stop_using(true)
		if timer <= 0:
			begin_use()
			resident.walk(Vector3.ZERO,delta)
			return
	if timer > 0:
		if queue[0] == WATER_PLANTER:
			tick_planter_watering(delta)
			return
		if queue[0] == WATCH_GARDEN:
			resident.walk(Vector3.ZERO,delta)
			resident.head_joint.rotation.x += .16*sin(timer*.65)
			timer -= delta
			if timer <= 0.0:
				finish(true)
			return
		if slot.has("drone_pickup"):
			var fridge: String = slot.drone_pickup
			if not home.grocery_drone.ready(fridge):
				finish(false)
				return
			resident.walk(Vector3.ZERO,delta)
			timer -= delta
			home.grocery_drone.animate_pickup(fridge,resident,1.0-clampf(timer/home.GroceryDrone.PICKUP_SECONDS,0.0,1.0))
			if timer <= 0.0:
				start_delivery(home.grocery_drone.collect(fridge))
			return
		if is_instance_valid(grocery_pickup):
			animate_grocery_pickup(delta,1.0-timer)
		var exercising: bool = queue[0] == "Exercise"
		var crafting: bool = slot.get("activity") in ["Two-player cabinet","Claw machine",Facilities.MANDARIN_ROLL,"Raised bed"]
		if not visit_id.is_empty() or exercising or resident.sitting or queue[0] in ["Chat",STORE_SKINCARE]:
			resident.walk(Vector3.ZERO,delta)
		if not clinic_scale.is_empty():
			resident.visual.position.y = .04
			resident.head_joint.rotation.x += .24
		if is_instance_valid(cinema_refreshments):
			resident.arms[0].rotation.x = -.85
			if resident.sitting:
				pose_cinema_snacks()
			elif disposing:
				resident.walk(Vector3.ZERO,delta)
				if queue[0].begins_with(DISCARD):
					pose_cinema_throw(slot.drop,1.0-timer/CINEMA_DISCARD_SECONDS)
				else:
					pose_cinema_disposal()
		if is_instance_valid(food) and food.name == &"CafeRefreshments":
			pose_cafe(CAFE_SECONDS-timer)
		if queue[0] == DRESS:
			resident.walk(Vector3.ZERO,delta)
			for arm: Node3D in resident.arms:
				arm.rotation.x = -.65-.2*sin(timer*5.0)
		if queue[0] == Facilities.PICK_ORANGES:
			resident.walk(Vector3.ZERO,delta)
			pose_picking_oranges(food,timer)
		if queue[0] == DROP_ORANGES:
			resident.walk(Vector3.ZERO,delta)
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
			if slot.has("pickup_basket"):
				lift_basket_clothes(1.0-(timer-delta)/PICKUP_SECONDS)
			elif laundry_step < LaundryStep.FOLD:
				var drum: Node3D = home.editor.nodes[slot.key].get_node("LaundryDrum")
				if laundry_step == LaundryStep.WASH and food.visible:
					var load_amount := smoothstep(0.0,.55,LAUNDRY_TIMES[LaundryStep.WASH]-timer+delta)
					food.position = HELD_CLOTHES.lerp(resident.visual.to_local(drum.global_position),load_amount)
					reach_for_clothes(food.global_position)
					if load_amount >= 1.0:
						food.hide()
						for arm: Node3D in resident.arms:
							arm.basis = Basis.IDENTITY
						message = LAUNDRY_WORK[LaundryStep.WASH]
				else:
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
		if visit_id == Facilities.DRINK_WATER and is_instance_valid(food):
			pose_drinking(DRINK_SECONDS-timer,delta)
		if visit_id == Facilities.TREE_POSE:
			var arm: Node3D = resident.arms[1]
			arm.rotation.x = -.95 - .39*sin(timer*8.0)*smoothstep(1.8,3.5,timer)
			arm.rotation.z = -.5
		if visit_id == Facilities.PRESENT_SHAKE:
			pose_present(visit_seconds(visit_id)-timer)
		if visit_id == Facilities.MOVIE_NIGHT:
			var snack := pow(maxf(0.0,sin(timer*2.3+slot.index*2.2)),7.0)
			resident.arms[1].rotation.x -= .92*snack
			resident.head_joint.rotation.x += .09*snack
		if exercising or crafting:
			for arm: Node3D in resident.arms:
				arm.rotation.x = -0.55 + .45 * sin(timer * 6.0)
		if is_instance_valid(picnic_cooking):
			var flip := sin(resident.rest_phase*3.3)
			resident.arms[0].rotation.x = -.81 + .24*flip
			resident.head_joint.rotation.x += .14
			food.rotation.x = -.12 + .22*flip
			food.rotation.y = .24*sin(resident.rest_phase*1.9)
		elif slot.get("activity") == "Picnic table" and resident.sitting and is_instance_valid(food) and home.facility_type(visit_id) == Facilities.PICNIC:
			pose_bite(visit_seconds(Facilities.PICNIC)-timer)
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
				"Home oven","Air fryer","Microwave":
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
		elif slot.get("activity") == "Claw machine":
			var machine: Node3D = home.editor.nodes.get(slot.key)
			if machine != null:
				FacilityArt.animate_claw(machine,1.0-timer/visit_seconds(Facilities.ARCADE))
		elif slot.get("activity") == Facilities.MANDARIN_ROLL:
			var lane: Node3D = home.editor.nodes.get(slot.key)
			if lane != null:
				FacilityArt.animate_mandarin_roll(lane,timer)
		elif slot.get("activity") in Facilities.PLAY_EQUIPMENT:
			pose_playground(visit_seconds(Facilities.PLAYGROUND)-timer,delta)
		if skin_care != null:
			var elapsed := FACILITY_SECONDS-timer
			var relaxing := smoothstep(.2,1.03,elapsed)*(1.0-smoothstep(2.55,3.25,elapsed))
			resident.head_joint.rotation.x -= .18*relaxing
			skin_care.pose(elapsed)
			if elapsed >= 3.2:
				message = "Finishing with blush"
		if skincare_visit != null:
			skincare_visit.pose(self,SkincareVisit.SECONDS[skincare_visit.step]-timer,delta)
		if skincare_display != null or queue[0] == STORE_SKINCARE:
			pose_skincare_product(1.0-timer/PICKUP_SECONDS,queue[0] == STORE_SKINCARE)
		timer -= delta
		if timer <= 0:
			if skincare_visit != null and skincare_visit.step + 1 < Facilities.SKINCARE_STATIONS.size():
				var next: String = Facilities.SKINCARE_STATIONS[skincare_visit.step+1]
				var options: Array = home.visit_options(visit_id,resident,false,next)
				stop_using()
				if options.is_empty() or not route_to_slot(options.front(),"Going to the " + next.to_lower()):
					finish(false)
			elif (skincare_visit != null and skincare_in_hand < 0 and residence_room() != null
					and route_to_skincare_shelf()):
				return
			elif skincare_display != null:
				skincare_in_hand = next_skincare_product()
				finish(true)
			elif kitchen != null and queue[0] == "Eat":
				needs.Hunger = snack_fullness()
				cooked_dish = kitchen.kind
				kitchen.stop()
				kitchen = null
				cook_slot = {}
				begin_use()
			elif not picnic_grill.is_empty():
				if outing_partner != null:
					var guest = home.routines[outing_partner]
					if (not guest.outing_arrived or not outing_partner.sitting
							or outing_partner.sit_elapsed < outing_partner.sit_duration):
						timer = .001
						return
				picnic_grill = {}
				stop_using()
				if not route_to_slot(slot,"Taking food to the picnic table"):
					finish(false)
				else:
					picnic_cooked = true
					food = picnic_plate(outing_partner != null)
			elif not clinic_scale.is_empty():
				stop_using()
				if not route_to_slot(slot,"Heading to the exam table"):
					finish(false)
			elif slot.get("waiting",false) and resident.sitting:
				var target: Dictionary = home.visit_slot(visit_id,resident)
				if target.is_empty():
					timer = 1.0
				else:
					stop_using()
					var activity := "Going to the facial station" if home.facility_type(visit_id) == Facilities.SKINCARE else "Going to the salon chair"
					if not route_to_slot(target,activity):
						plan()
			elif exam == null or not begin_sticker_handoff():
				finish(true)
		return
	if outing_partner != null and not outing_arrived and not picnic_cooked and picnic_grill.is_empty() and home.facility_type(visit_id) == Facilities.PICNIC:
		var partner = home.routines[outing_partner]
		if partner.picnic_grill.is_empty() and not partner.picnic_cooked and home.graph.structure_id(home.editor.cell_at(resident.position)) == visit_id:
			if not route_to_picnic_grill():
				finish(false)
			return
	if not waypoints.is_empty():
		var walking := walk_route(delta)
		if walking and picnic_cooked and is_instance_valid(food):
			for arm: Node3D in resident.arms:
				arm.rotation.x = -.85
		if not cafe_order.is_empty() and is_instance_valid(food):
			resident.arms[1].rotation.x = -.85
			if cafe_order == "cake":
				resident.arms[0].rotation.x = -.85
		if not walking:
			if queue.is_empty():
				message = "Free time"
			else:
				begin_use()
		return
	if outing_arrived and (outing_partner != null or not cafe_order.is_empty()):
		resident.walk(Vector3.ZERO,delta)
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
		if waiting_for_playground_ride():
			continue_playground()
		else:
			plan()
	resident.walk(Vector3.ZERO,delta)

func relocate(at: Vector3) -> void:
	home.bus.dismount(resident)
	home.recycling.cancel(resident)
	stop_night()
	clear_farm_task()
	var visit_type: String = home.facility_type(visit_id)
	if outing_partner != null or (resident.sitting and visit_type == Facilities.CINEMA) \
			or visit_id in [Facilities.TREE_POSE,Facilities.PRESENT_SHAKE,Facilities.PASTRIES,Facilities.DRINK_WATER] \
			or visit_type in Facilities.LEISURE_VENUES + [Facilities.SKINCARE]:
		finish(false)
	being_carried = true
	if chat_partner != null:
		resolve_chat(false)
	if direct_fixture != null:
		finish(false)
	manual_seat = null
	stop_using()
	resident.stand()
	resident.finish_cinema_exit()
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
	var key = slot.get("key")
	if home.serving_worker(id,key) != null:
		return true
	var worker = home.called_worker(id,key)
	message = "Waiting for staff" if worker == null else "Waiting for " + worker.resident_name
	return false

func begin_planter_watering() -> void:
	var planter: Node3D = slot.target
	if not is_instance_valid(planter):
		finish(false)
		return
	var direction := planter.global_position-resident.position
	resident.visual.rotation.y = atan2(direction.x,direction.z)
	food = Node3D.new()
	resident.visual.add_child(food)
	var can := Node3D.new()
	can.name = "Can"
	food.add_child(can)
	Art.oval(can,Vector3.ZERO,Vector3(.18,.18,.18),"78a9b0")
	Art.disc(can,Vector3.UP*.085,Vector3(.13,.025,.13),"b8d2c8")
	Art.box(can,Vector3(0,.033,.10),Vector3(.035,.04,.17),"78a9b0").rotation.x = -.31
	Art.disc(can,Vector3(0,.06,.18),Vector3(.079,.026,.079),"a7c7c2").rotation.x = PI/2
	for i in 9:
		Art.oval(food,Vector3.ZERO,Vector3(.023,.032,.022),"8cd8ed").name = "Drop%d" % i
	message = "Watering the flowers"
	timer = WATERING_SECONDS

func tick_planter_watering(delta: float) -> void:
	var planter: Node3D = slot.target
	if not is_instance_valid(planter):
		finish(false)
		return
	resident.walk(Vector3.ZERO,delta)
	timer = maxf(0.0,timer-delta)
	var elapsed := WATERING_SECONDS-timer
	var pour := smoothstep(0.0,.55,elapsed)*smoothstep(0.0,.45,timer)
	var sweep := sin(elapsed*2.8)
	var can := food.get_node("Can") as Node3D
	can.position = Vector3(.14+sweep*.09,.48+pour*.17,.37)
	can.rotation.x = .64*pour
	resident.arms[1].rotation.x = -.55-pour*.56
	resident.head_joint.rotation.x += .12*pour
	var start := can.to_global(Vector3(0,.06,.18))
	var end := planter.to_global(Vector3(sweep*.24,.15,0))
	for i in 9:
		var drop := food.get_node("Drop%d" % i) as MeshInstance3D
		var progress := fposmod(elapsed*2.0+i/9.0,1.0)
		drop.visible = pour > .7
		drop.global_position = start.lerp(end,progress)+Vector3.UP*(.12*sin(PI*progress))
	if timer <= 0.0:
		finish(true)

func begin_use() -> void:
	if slot.has("drone_pickup"):
		var fridge: String = slot.drone_pickup
		if home.grocery_drone.ready(fridge) and resident.position.distance_to(home.grocery_drone.orders[fridge].front) < .18:
			timer = home.GroceryDrone.PICKUP_SECONDS
			message = "Picking up the grocery parcel"
		else:
			finish(false)
		return
	var action := queue[0]
	if action == WATCH_SUNSET:
		slot.arrived_at = home.sunset_cuddle_elapsed()
		if not slot.has("sunset_partner"):
			resident.visual.rotation.y = atan2(TownSky.WEST.x,TownSky.WEST.z)
			message = "Watching the sunset"
			timer = 1.0
			return
		var seat: Node3D = home.editor.nodes.get(slot.key)
		if seat == null or not home.bench_seat_free(seat,slot.bench_index,resident):
			finish(false)
			return
		var west := TownSky.WEST
		var offset := seat.basis.x*(.075 if slot.bench_index == 1 else -.075)
		resident.sit(home.bench_seat(seat,slot.bench_index)+offset,.4,atan2(west.x,west.z))
		message = "Waiting to watch the sunset together"
		timer = 1.0
		home.record_amenity_use(slot.key)
		return
	if action == WATCH_GARDEN:
		if not home.editor.nodes.has(slot.pond_key):
			finish(false)
			return
		var water: Vector3 = home.editor.center(slot.water)
		var direction := water-resident.position
		var angle := atan2(direction.x,direction.z)
		if slot.has("bench_index"):
			var bench: Node3D = home.editor.nodes.get(slot.key)
			if bench == null or not home.bench_seat_free(bench,slot.bench_index,resident):
				finish(false)
				return
			resident.sit(home.bench_seat(bench,slot.bench_index),.4,angle)
		else:
			resident.visual.rotation.y = angle
		message = "Watching a petal drift onto the pond" if slot.get("petal",false) else "Watching the pond at dusk"
		timer = 4.2 if slot.get("petal",false) else 9.0
		home.begin_garden_watch(slot)
		return
	if action == WATER_PLANTER:
		begin_planter_watering()
		return
	if action == STORE_SKINCARE:
		if home.editor.pieces[slot.key][0] in Facilities.VANITIES:
			var vanity: Node3D = home.editor.nodes[slot.key]
			resident.visual.rotation.y = vanity.rotation.y+PI
			timer = PICKUP_SECONDS
			message = "Putting skincare on the vanity"
		else:
			finish(true)
		return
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
		if type == Facilities.SKINCARE and slot.get("activity") == Facilities.SKINCARE_SHELF:
			begin_facility_visit()
			return
		if type == Facilities.CAFE:
			begin_cafe_use()
			return
		if type == Facilities.PLAYGROUND and slot.activity == "Seesaw":
			var partner: RefCounted = home.routines.get(outing_partner)
			if partner == null or not home.are_friends(resident,outing_partner) or not home.shared_seats(type,slot,partner.slot):
				finish(false)
				return
		if not clinic_scale.is_empty():
			var scale_model: Node3D = home.editor.nodes[clinic_scale.key]
			resident.visual.rotation.y = scale_model.rotation.y + PI
			timer = DOCTOR_SCALE_SECONDS
			message = "Getting weighed"
			return
		if collecting_ticket:
			var counter: Dictionary = home.cinema_ticket_slot(visit_id)
			var ready: bool = await_service(visit_id)
			var counter_face: Vector3 = home.editor.center(counter.face)
			var facing: Vector3 = counter_face if ready else counter_line.get("door",counter_face)
			var toward := facing-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			if ready:
				leave_counter_line()
				service_call = ""
				collecting_ticket = false
				resident.arms[1].rotation.x = -.85
				food = FacilityArt.cinema_ticket(resident.arms[1])
				if cinema_snack_preference != "none" and (not cinema_snack_preference.is_empty() or randf() < .70):
					cinema_snack_stop = home.cinema_snack_slot(visit_id,resident,slot)
					if not cinema_snack_stop.is_empty():
						cinema_snack_order = ["popcorn","drink","both"].pick_random() if cinema_snack_preference.is_empty() else cinema_snack_preference
				if not route_to_cinema_seat():
					finish(false)
			return
		if not cinema_snack_stop.is_empty():
			cinema_serving = .001
			tick_cinema_serving(0.0)
			return
		if not picnic_grill.is_empty():
			var forward: Vector3 = home.editor.center(picnic_grill.face)-resident.position
			resident.visual.rotation.y = atan2(forward.x,forward.z)
			timer = 2.8
			message = "Grilling mushrooms and sausages"
			var grill: Node3D = home.editor.nodes[picnic_grill.key]
			var station := grill.to_local(home.editor.center(picnic_grill.face))
			picnic_cooking = FacilityArt.barbecue_food(grill,station.x)
			food = Node3D.new()
			food.name = "BarbecueTongs"
			food.position = Vector3(-.19,.74,.47)
			resident.visual.add_child(food)
			Art.box(food,Vector3(0,0,.025),Vector3(.060,.025,.15),"52565a")
			for side in [-1,1]:
				Art.box(food,Vector3(side*.027,0,.162),Vector3(.017,.020,.24),"c6d2d7").rotation.y = side*.12
				Art.oval(food,Vector3(side*.039,-.005,.275),Vector3(.040,.021,.061),"aab9c0")
			return
		if type == Facilities.BAKERY:
			service_call = visit_id
			home.record_visitor(visit_id,resident)
			var toward: Vector3 = home.editor.center(slot.face)-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			message = "Waiting for a fresh baguette"
			return
		if outing_partner != null:
			if type == Facilities.PICNIC and not outing_arrived:
				sit_at_picnic_table()
			outing_arrived = true
			var partner = home.routines[outing_partner]
			if not partner.outing_arrived:
				message = ("Waiting for barbecue food" if type == Facilities.PICNIC and not picnic_cooked
					else "Waiting for " + outing_partner.resident_name)
				return
			if (type == Facilities.HOME_MEAL and home.home_meal_fridge(visit_id).is_empty()) or (
				type in Facilities.STOCKED_MEAL_VENUES and home.available_dining_portions(visit_id) < 2):
				finish(false)
				return
			if type != Facilities.CINEMA and home.visit_requires_staff(visit_id):
				partner.service_call = visit_id
				if not await_service(visit_id):
					return
			if visit_id in home.graph.structure_types:
				home.record_visitor(visit_id,partner.resident)
				home.record_visitor(visit_id,resident)
			begin_facility_visit()
			partner.begin_facility_visit()
			return
		if type == Facilities.CINEMA or not home.visit_requires_staff(visit_id):
			if visit_id in home.graph.structure_types:
				home.record_visitor(visit_id,resident)
			begin_facility_visit()
			return
		if type == Facilities.GYM:
			resident.position = home.editor.center(slot.at)
			service_call = visit_id
			message = "Waiting for workout class"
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
	if action.begins_with(DISCARD):
		if not slot.has("drop") or not is_instance_valid(cinema_refreshments):
			plan()
			return
		timer = CINEMA_DISCARD_SECONDS
		message = "Putting rubbish in the bin"
		return
	if action.begins_with(LEAVE_CINEMA):
		timer = CINEMA_DISCARD_SECONDS
		message = "Putting empties in the bin" if slot.has("key") else "Leaving empties by the exit"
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
			takeaway_bench_id = ""
			queue[0] = TAKEAWAY
			plan()
			home.save_in = 0.0
			return
		if home.stands[stand_visit].name == Facilities.BOBA_CART:
			boba_order = BobaOrder.new()
			home.editor.nodes[home.stands[stand_visit].key].add_child(boba_order)
			boba_order.begin(home.serving_worker(stand_visit),resident)
			tick_boba_order(0.0)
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
		elif shopping_step == 1:
			var toward: Vector3 = home.editor.center(slot.face)-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			if has_trolley():
				park_trolley_at_display()
			if shopping_stops.size() == 1 and slot.has("back"):
				var store = home.store(checkout_plot)
				service_call = store.structures[0]
				bakery_waiting = true
				message = "Waiting for the grocer at the bakery cart"
				return
			if shopping_stops.size() == 1 and has_trolley():
				grocery_pickup = FacilityArt.grocery_item(trolley,grocery_in_hand())
				animate_grocery_pickup(0.0,0.0)
		elif shopping_step == 2:
			var store = home.store(checkout_plot)
			if not store.structures.is_empty() and not await_service(store.structures[0]):
				return
			var summary := "%d items" % shopping_order.size() if shopping_order.size() > 1 else grocery_in_hand()
			message = "Checking out · " + summary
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
				if not fridge_turn(slot):
					finish(false)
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
				if not using_fridge.is_empty():
					if not carry_meal_to_seat():
						finish(false)
					return
			if not meal_seat.is_empty():
				var bed: bool = home.editor.pieces.get(meal_seat.get("key"),[""])[0] in Facilities.BEDS
				if can_use_meal_seat(meal_seat,bed):
					var toward: Vector3 = home.editor.center(meal_seat.face)-home.editor.center(meal_seat.at)
					var seat := table_seat_position(meal_seat,.12)
					if meal_seat.has("chair"):
						toward = home.editor.center(meal_seat.face)-seat
					if bed:
						seat = home.editor.center(meal_seat.face) - toward.normalized() * .16 + Vector3.UP * (.45+Facilities.bunk_rise(meal_seat.id))
						toward = -toward
					resident.sit(seat)
					resident.visual.rotation.y = atan2(toward.x,toward.z)
				else:
					meal_seat = {}
					if not carry_meal_to_seat():
						finish(false)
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
			message = "Watering the fern"
			food = Art.oval(resident.visual,Vector3(.19,.60,.41),Vector3(.22,.21,.27),"7ba9ba")
			Art.box(food,Vector3(0,.08,.54),Vector3(.22,.22,1.03),"84bacc").rotation.x = .48
		Facilities.PICK_ORANGES:
			timer = RESTOCK_SECONDS
			message = "Picking oranges"
			food = FacilityArt.orange_pile(resident.orange_pile_mount)
			pose_picking_oranges(food,timer)
		DROP_ORANGES:
			timer = PICKUP_SECONDS
			message = "Dropping off oranges"
		"Play":
			timer = ACTIVITY_SECONDS[action]
			message = "Playing"
			food = Art.oval(resident.visual,Vector3(.24,.62,.36),Vector3(.24,.24,.24),"e5ba70")
		"Wash":
			if slot not in home_bathtub_slots():
				finish(false)
				return
			bath_seat = free_bath_seat(slot.key)
			if bath_seat < 0:
				finish(false)
				return
			var tub: Node3D = home.editor.nodes[slot.key]
			var spa: bool = home.editor.pieces[slot.key][0] == Facilities.SPA_TUB
			pose_bath(tub,spa)
			timer = ACTIVITY_SECONDS[action]
			message = "Soaking in the spa tub" if spa else "Soaking in the bathtub"
		"Chat":
			if not at_chat_spot:
				chat_wait = 30.0
				at_chat_spot = true
				if chat_bench != null:
					resident.sit(home.bench_seat(chat_bench,bench_index))
					resident.visual.rotation.y = chat_bench.rotation.y
					home.record_amenity_use(home.editor.nodes.find_key(chat_bench))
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
		resident.visual.position = bed.position + bed.basis.z * 1.0 + Vector3.UP * (.55+Facilities.bunk_rise(slot.id)) - resident.position
	resident.visual.rotation.x = -PI/2

func queue_rubbish(room) -> void:
	var id: String = home.recycling.property_ids.get(room,"")
	if not id.is_empty():
		queue.push_front(DISCARD+id)

func activity_room():
	if slot.has("key") and home.graph.fixture_rooms.has(slot.key):
		return home.graph.fixture_rooms[slot.key]
	var at: Vector3 = resident.sit_anchor if resident.sitting else resident.position
	var cell: Vector2i = home.editor.cell_at(at)
	return home.graph.room_at.get(cell,home.graph.outdoor_at.get(cell))

func finish(completed: bool, award_visit := true, applied_sticker := 0) -> void:
	home.bus.dismount(resident)
	var action := queue[0]
	if action == DROP_ORANGES:
		var delivered := 0
		if completed:
			delivered = home.drop_off_oranges(resident,slot)
		stop_using()
		queue.pop_front()
		plan()
		update_picked_orange_pile()
		if delivered > 0 and queue.is_empty():
			message = "Dropped off %d orange%s" % [delivered,"" if delivered == 1 else "s"]
		return
	if action in [WATCH_GARDEN,WATCH_SUNSET]:
		resident.stand()
		if completed:
			needs.Boredom = minf(100.0,needs.Boredom+7.0)
		stop_using()
		queue.pop_front()
		plan()
		if action == WATCH_SUNSET and completed and queue.is_empty():
			retry = .25+schedule_offset(11)*.18
		return
	if action == WATER_PLANTER:
		if completed:
			home.planter_due[slot.key] = home.game_time+2*home.DAY
			home.save_in = 0.0
		stop_using()
		queue.pop_front()
		plan()
		return
	if action == POTTERY_DELIVERY:
		var outcome := pottery.outcome if completed and pottery != null else ""
		home.leisure.finish_pottery_pickup(resident,completed)
		stop_using()
		queue.pop_front()
		plan()
		if queue.is_empty() and not outcome.is_empty():
			message = outcome
		return
	if action == STORE_SKINCARE:
		if completed:
			skincare_stored |= 1 << skincare_in_hand
			skincare_in_hand = -1
			skincare_carry.hide()
			skincare_carry.queue_free()
			skincare_carry = null
			home.draw_skincare_products()
		stop_using()
		queue.pop_front()
		plan()
		home.save_in = 0.0
		return
	if action == morning_action:
		morning_action = ""
	if action == TAKEAWAY:
		takeaway_bench_id = ""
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
	if action.begins_with(DISCARD):
		var bin: Node3D = slot.get("bin")
		if completed and is_instance_valid(bin) and is_instance_valid(cinema_refreshments):
			FacilityArt.Bins.drop_bag(bin,cinema_refreshments)
			cinema_refreshments = null
		home.recycling.record_waste(action.trim_prefix(DISCARD))
		stop_using()
		queue.pop_front()
		plan()
		return
	if action.begins_with(LEAVE_CINEMA):
		var id := action.trim_prefix(LEAVE_CINEMA)
		if completed and is_instance_valid(cinema_refreshments):
			var order := "both" if cinema_refreshments.has_node("Popcorn") and cinema_refreshments.has_node("SoftDrink") else ("popcorn" if cinema_refreshments.has_node("Popcorn") else "drink")
			if slot.has("key"):
				FacilityArt.cinema_bin_discard(home.editor.nodes[slot.key],order)
				var room = home.graph.structure_rooms.get(id)
				home.recycling.record_waste(home.recycling.property_ids.get(room,""))
			else:
				home.leave_cinema_rubbish(slot.at,order)
		stop_using()
		queue.pop_front()
		plan()
		if completed and queue.is_empty():
			var exit = home.workplace_exit(id,resident)
			if exit is Vector3:
				route_to(exit,"Leaving the cinema")
		return
	if action.begins_with(FACILITY):
		var type: String = home.facility_type(visit_id)
		# The treatments are complete once the guest heads to the shelf.
		if type == Facilities.SKINCARE and slot.get("activity") == Facilities.SKINCARE_SHELF:
			completed = true
		var gym_room = home.graph.structure_rooms.get(visit_id) if not gym_activity.is_empty() else null
		if completed and type == Facilities.PLAYGROUND:
			finish_playground_ride()
			return
		if completed and award_visit and type == Facilities.HOME_MEAL:
			var fridge: String = home.home_meal_fridge(visit_id)
			completed = not fridge.is_empty()
			if completed:
				home.set_food(fridge,home.food_stock(fridge)-2)
		if completed and award_visit and type in Facilities.STOCKED_MEAL_VENUES:
			completed = home.consume_dining_portions(visit_id,1 if outing_partner == null else 2)
		var needs_restored := visit_needs(type) if completed else []
		var outcome := "Bought a new outfit" if completed and type == Facilities.CLOTHES_SHOP else ""
		if completed and pottery != null:
			outcome = pottery.outcome
		if completed and type == Facilities.SKINCARE:
			skincare_glow_day = floori(home.game_time/home.DAY)
			resident.set_skin_glow(true)
			outcome = "Glowing after a skincare treatment"
		var shop_exit = home.workplace_exit(visit_id,resident) if not outcome.is_empty() else null
		var sticker_name := ""
		if completed and award_visit and applied_sticker > 0:
			resident.set_clinic_sticker(applied_sticker)
			sticker_name = Resident.Clinic.STICKERS[applied_sticker-1]
			outcome = "Got a sticker · " + sticker_name
		if completed and award_visit and type in Facilities.LEISURE_VENUES + [Facilities.PASTRIES] and type not in [Facilities.BAKERY,Facilities.POTTERY]:
			outcome = home.leisure.finish_visit(type,visit_id,slot,resident,outing_partner)
		if outing_partner != null:
			if completed and award_visit and type == Facilities.CAFE:
				home.change_friendship(resident,outing_partner,1)
			var partner = home.routines[outing_partner]
			var companion_needs: Array = partner.visit_needs(type)
			outing_partner = null
			partner.outing_partner = null
			if type != Facilities.POTTERY or not completed:
				partner.finish(completed,false)
			if completed and type != Facilities.POTTERY:
				if not outcome.is_empty() and partner.queue.is_empty():
					partner.message = outcome
				for need: String in companion_needs:
					if need != "Boredom":
						partner.needs[need] = 100.0
		outing_arrived = false
		var empties: Node3D
		if completed and type == Facilities.CINEMA and is_instance_valid(cinema_refreshments):
			empties = cinema_refreshments
			cinema_refreshments = null
			resident.arms[1].basis = Basis.IDENTITY
			if is_instance_valid(cinema_bite):
				cinema_bite.hide()
			var cup := empties.get_node_or_null("SoftDrink") as Node3D
			if cup != null:
				cup.rotation = Vector3.ZERO
				cup.position = Vector3(.095,0,0) if empties.has_node("Popcorn") else Vector3.ZERO
		stop_using()
		if completed and slot.get("waiting",false):
			plan()
			return
		if completed:
			for need: String in needs_restored:
				if need == "Boredom":
					finish_leisure(visit_leisure(type))
				else:
					needs[need] = 100.0
			if award_visit:
				home.finish_build_use(visit_id)
				if type == Facilities.HOME_MEAL:
					home.finish_home_build_use(home.home_meal_room(visit_id))
			if type == Facilities.SCHOOL:
				last_class_day = floori(home.game_time/home.DAY)
		queue.pop_front()
		if not sticker_name.is_empty():
			home.clinic_sticker_awarded.emit(resident,sticker_name)
			message = outcome
			record_activity()
		if completed and type == Facilities.MAKEUP:
			resident.apply_blush()
			queue.push_front(LEAVE_MAKEUP+visit_id)
		if empties != null:
			cinema_refreshments = empties
			queue.push_front(LEAVE_CINEMA+visit_id)
		if completed and type in [Facilities.HOME_MEAL,Facilities.PASTRIES,Facilities.CAFE,Facilities.RESTAURANT,
				Facilities.SUSHI,Facilities.PICNIC,"Doctor",Facilities.SKINCARE,Facilities.MAKEUP]:
			var room = home.home_meal_room(visit_id) if type == Facilities.HOME_MEAL else home.graph.structure_rooms.get(visit_id,activity_room())
			queue_rubbish(room)
		if completed and type == Facilities.SKINCARE and skincare_in_hand >= 0 and STORE_SKINCARE not in queue:
			queue.push_front(STORE_SKINCARE)
		plan()
		if queue.is_empty():
			if not completed:
				message = {Facilities.MOVIE_NIGHT:"Movie night ended",Facilities.HOME_MEAL:"Home meal canceled"}.get(type,"Facility unavailable · visit canceled")
			elif shop_exit is Vector3:
				route_to(shop_exit,outcome if type == Facilities.SKINCARE else "Leaving with a shopping bag")
			elif not outcome.is_empty():
				message = outcome
			if gym_room != null:
				var cell: Vector2i = home.editor.cell_at(resident.position)
				for step: Vector2i in home.editor.STEPS:
					var next := cell+step
					if gym_room.cells.has(next) and not home.editor.occupied_cells.has(next) and home.graph.connected(cell,next):
						if route_to(home.editor.center(next),"Leaving the workout mat"):
							break
				if waypoints.is_empty() and not gym_room.entrances.is_empty():
					route_to(home.editor.center(gym_room.entrances[0]),"Leaving the workout mat")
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
		var order: Array[String] = [refill_product]
		if not refill_shopping:
			order = shopping_order.duplicate()
		if completed and shopping_step == 2:
			# Save the purchase and the return leg together to avoid a second charge on reload.
			shopping_step = 3
			completed = home.checkout(resident,checkout_plot,order,slot.get("key"))
			if completed:
				stop_using()
				plan()
				return
			shopping_step = 2
		if completed and shopping_step < 2:
			if shopping_step == 1 and shopping_stops.size() > 1:
				shopping_stops.pop_front()
				stop_using()
				plan()
				return
			if shopping_step == 0:
				show_trolley()
			else:
				if is_instance_valid(grocery_pickup):
					stow_grocery(grocery_pickup)
					grocery_pickup = null
				shopping_stops.clear()
				if not refill_shopping and trolley_basket.get_child_count() < order.size():
					stop_using()
					plan()
					return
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
			var summary := "%d items" % order.size() if order.size() > 1 else ", ".join(order)
			message = "Bought "+summary if completed else "Shopping stopped"
		return
	if completed and action.begins_with(REFILL):
		if not groceries:
			start_delivery()
			return
		home.set_food(action.trim_prefix(REFILL),home.CAPACITY)
	elif completed:
		if action == Facilities.PICK_ORANGES:
			home.record_orange_harvest(slot.key)
			home.leisure.add(resident,"oranges",home.HARVEST_SIZE)
			picked_orange_pile = food
			food = null
			update_picked_orange_pile()
		if action == "Wash":
			resident.set_clinic_sticker(0)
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
			home.finish_home_build_use(home.graph.fridge_rooms.get(using_fridge))
		elif action in ["Sleep","Wash"] and slot.has("key"):
			home.finish_home_build_use(home.graph.fixture_rooms.get(slot.key))
		for need: String in ACTIVITIES:
			if ACTIVITIES[need] == action:
				if action == "Play":
					finish_leisure(action)
				else:
					needs[need] = meal_fullness() if action == "Eat" else 100.0
	var scraps = activity_room() if completed and action in ["Eat",COOK,TAKEAWAY,BOBA_WALK] else null
	if completed and action == "Eat" and not using_fridge.is_empty():
		scraps = home.graph.fridge_rooms.get(using_fridge,scraps)
	stop_using()
	groceries = false
	if is_instance_valid(grocery_bag):
		grocery_bag.queue_free()
		grocery_bag = null
	queue.pop_front()
	queue_rubbish(scraps)
	plan()
	if completed and action == Facilities.PICK_ORANGES and queue.is_empty():
		message = "Picked %d oranges · Drop off at a fridge or grocery" % home.HARVEST_SIZE
	home.save_in = 0.0
