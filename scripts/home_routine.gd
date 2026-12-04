extends RefCounted

const Resident = preload("res://scripts/resident.gd")
const Art = preload("res://scripts/toy_art.gd")
const Toys = preload("res://scripts/tabletop_toys.gd")
const Facilities = preload("res://scripts/facilities.gd")
const FacilityArt = preload("res://scripts/facility_art.gd")
const BobaOrder = preload("res://scripts/boba_order.gd")
const Gestures = preload("res://scripts/leisure_gestures.gd")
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
const PlanterWatering = preload("res://scripts/planter_watering.gd")
const WATER_PLANTER := PlanterWatering.POSE
const ACTIVITY_SECONDS := {"Eat":2.8,"Sleep":4.0,"Play":3.2,"Chat":4.4,"Wash":2.7,"Exercise":4.0,"Water plant":2.0}
const BED_UNREACHABLE := "Can’t reach their bed."
const GROCER_UNAVAILABLE := "Needs a reachable grocer with stock."
const FACILITY_SECONDS := 4.0
const RESTOCK_SECONDS := 1.8
const ORANGE_PICK_SECONDS := 3.0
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
const APPLY_STICKER_SECONDS := 1.22
const TOY_PLAY_SECONDS := 2.0
const CAFE_SECONDS := 6.0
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
const MEAL_CARRY_GRIP := Vector3(.29,.67,.60)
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
var changing_booth := {}
var changing_seconds := 0.0
var visit_outfit := ""
var outfit_shopping_id := ""
var fitting_compliment := ""
const REFILL := "Refill fridge:"
const VISIT := "Visit stand:"
const SlimeSession = preload("res://scripts/slime_session.gd")
const SlimeShift = preload("res://scripts/slime_shift.gd")
var slime_shift: SlimeShift
var slime_session: SlimeSession
var manual_slime := false
var slime_delivery := {}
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
var gym_entry_yaw := 0.0
var springs: SpringsVisit
var outing_partner: CharacterBody3D
var outing_arrived := false
var playground_used := {}
var playground_single := false
var tree_pose_start := 0.0
var tree_pose_yaw := 0.0
var playground_started := 0.0
var fox_landing := Vector3.ZERO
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
var picnic_serving: Node3D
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
var sticker_index := 0
var sticker_step := StickerStep.FETCH
var sticker_elapsed := 0.0
var waiting_toys: Node3D
var exam: DoctorExam
var salon_treatment: SkinCare
var skin_care: SkinCare
var skincare_visit: SkincareVisit
var skincare_glow_day := -1
var skincare_in_hand := -1
var skincare_stored := 0
var skincare_carry: Node3D
var skincare_display: Node3D
var bath_steam: CPUParticles3D
var bath_seat := -1
var bath_fixture: Node3D
var bath_water: Node3D
var sleep_bed: Node3D
var sleep_step: Tween
var bed_entry_progress := 0.0
var bed_pillow := Vector3.ZERO
var bed_entry_facing := 0.0
var bed_camera_angle := INF
var bath_step: Tween
var bath_camera_offset := Vector3.ZERO
var service_call := ""
var drinks_collected := false
var restock_register := -1
var restock_fixture := ""
var stocking_time := 0.0
var restock_retry := 0.0
var orange_tree := {}
var orange_pile: Node3D
var picked_orange_pile: Node3D
var orange_delivery_seconds := PICKUP_SECONDS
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
var playing_toy: Node3D
var manual_toy := false
var toy_contact := false
var toy_used := false
var toy_elapsed := 0.0
var toy_pull := Vector2.ZERO
var toy_keys := Vector2.ZERO
var toy_shape := Vector2.ZERO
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
var home_plate: Node3D
var home_plate_rest := Vector3.ZERO
var stand_bag: Node3D
var stand_departure_bag: Node3D
var takeaway_bite: Node3D
var takeaway_bench_id := ""
var using_fridge := ""
var fridge_reach := 0.0
var ingredient: Node3D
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
	saved_queue.erase(Toys.PLAY)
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
		"outfit_shopping":outfit_shopping_id,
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
		boba_remaining = clampf(remaining_boba,0.0,BOBA_SECONDS)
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
	var outfit_shop: Variant = state.get("outfit_shopping","")
	if outfit_shop is String and FACILITY+outfit_shop in queue:
		outfit_shopping_id = outfit_shop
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
		Facilities.SLIME:
			return 20.0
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

func toggle_trolley(bay: Node3D = null) -> void:
	var returning := has_trolley()
	if not returning:
		show_trolley()
	var cart := trolley
	if bay != null:
		if cart.has_meta("bay_tween"):
			(cart.get_meta("bay_tween") as Tween).kill()
		if returning:
			cart.reparent(bay)
			trolley = null
		cart.set_meta("bay_transfer",true)
		pose_trolley_at_bay(cart,bay,returning,0.0)
		var motion := cart.create_tween()
		cart.set_meta("bay_tween",motion)
		motion.tween_method(func(progress: float):
			if is_instance_valid(bay): pose_trolley_at_bay(cart,bay,returning,progress),0.0,1.0,.62)
		if returning:
			motion.tween_callback(cart.queue_free)
		else:
			motion.tween_callback(cart.remove_meta.bind("bay_transfer"))
			motion.tween_callback(cart.remove_meta.bind("bay_tween"))
	if returning:
		clear_shopping()

func pose_trolley_at_bay(cart: Node3D, bay: Node3D, returning: bool, progress: float) -> void:
	var rolling: Transform3D = resident.visual.global_transform*Transform3D(Basis.IDENTITY,TROLLEY_ROLLING)
	var side := 1.0 if bay.to_local(resident.position).z >= 0.0 else -1.0
	var parked := bay.global_transform*Transform3D(Basis(Vector3.UP,PI if side > 0.0 else 0.0),Vector3(0,0,-side*.23))
	rolling.basis = rolling.basis.orthonormalized()
	var travel := smoothstep(.14,.90,progress)
	cart.global_transform = parked.interpolate_with(rolling,1.0-travel if returning else travel)
	var grasp := 1.0-smoothstep(.80,1.0,progress) if returning else smoothstep(.0,.25,progress)
	hold_trolley_handle(cart,grasp)

func hold_trolley_handle(cart: Node3D, amount: float) -> void:
	for i in 2:
		var handle := cart.to_global(Vector3(-.15 if i == 0 else .15,.39,-.21))
		pose_reaching_paw(resident.arms[i],handle,amount,2.4)

func show_trolley() -> void:
	if has_trolley():
		return
	trolley = Node3D.new()
	resident.visual.add_child(trolley)
	trolley.position = TROLLEY_ROLLING
	trolley.global_basis = trolley.global_basis.orthonormalized()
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
	if has_trolley() and not trolley.has_meta("bay_transfer"):
		trolley.position = trolley.position.move_toward(TROLLEY_ROLLING,delta*3.6)
		hold_trolley_handle(trolley,1.0)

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
	resident.visual_base.position.y = home.editor.walking_rise(resident.position)
	var reach := smoothstep(0.0,.33,progress)
	var drop := smoothstep(.33,.90,progress)
	resident.arms[1].rotation.x = -1.18*reach*(1.0-drop)
	var display: Vector3 = home.editor.center(slot.face)
	var start := display.move_toward(resident.position,.27)+Vector3.UP*.68
	var destination := trolley.to_global(grocery_basket_spot())
	grocery_pickup.global_position = start.lerp(destination,drop)+Vector3.UP*.18*sin(PI*drop)
	pose_reaching_paw(resident.arms[1],grocery_pickup.global_position+Vector3.UP*.03,smoothstep(.0,.19,progress)*(1.0-smoothstep(.88,1.0,progress)),2.4)

func show_grocery_bag() -> void:
	grocery_bag = Node3D.new()
	resident.visual.add_child(grocery_bag)
	grocery_bag.position = Vector3(.26,.38,.34)
	Art.box(grocery_bag,Vector3.ZERO,Vector3(.22,.27,.19),"d7a36f")
	Art.box(grocery_bag,Vector3(0,.19,0),Vector3(.13,.04,.09),"b58455")

func receive_clothes_bag(packed: Node3D = null) -> void:
	if is_instance_valid(packed):
		if is_instance_valid(clothes_bag): clothes_bag.queue_free()
		packed.reparent(resident.visual)
		clothes_bag = packed
		update_clothes_bag()
	elif not is_instance_valid(clothes_bag):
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
	var wrist := arm.to_global(Vector3(.105,-.39,.065))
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
	if action == FACILITY+outfit_shopping_id:
		outfit_shopping_id = ""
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
	if not queue.is_empty() and queue[0] == Toys.PLAY:
		if (slot not in home.graph.toy_spots.get(slot.get("key"),[])
				or (is_instance_valid(playing_toy) and playing_toy.get_parent() != home.editor.nodes.get(slot.key))
				or (timer <= 0.0 and not route_to_slot(slot,message))):
			finish(false)
		return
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
	if fitting != null or not changing_booth.is_empty():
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
		var room = residence_room() if not carried_meal.is_empty() else home.graph.fixture_rooms.get(slot.key)
		var kind: String = Facilities.fixture_kind(home.editor.pieces.get(meal_seat.get("key"),[""])[0])
		var at: Vector3 = home.editor.center(meal_seat.at)
		var source_valid: bool = not carried_meal.is_empty() or (home.editor.pieces.get(slot.key,[]).size() == 3 and home.editor.pieces[slot.key][2] == using_fridge)
		var seat_valid: bool = (room != null and meal_seat in room.service_slots.get(kind,[])) if meal_seat.has("key") else not home.editor.occupied_cells.has(meal_seat.at)
		var table_valid := not is_instance_valid(home_plate) or not home_plate.get_parent().is_queued_for_deletion()
		if source_valid and seat_valid and table_valid and (timer > 0 or route_to(at,message)):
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
		if is_instance_valid(home_plate) and home_plate.get_parent().is_queued_for_deletion():
			finish(false)
			return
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
	if not slime_delivery.is_empty(): return
	if home.crime.get("finder") == resident.resident_id:
		return
	if not home.crime.is_empty() and not home.crime.has("owner") and not home.crime.has("finder") and resident not in home.workplace_staff(home.crime.id):
		var site: Vector3 = home.editor.center(home.crime.cell)
		if not waypoints.is_empty() and waypoints.back() == site:
			return
		if available_for_free_time() and not home.routines.values().any(func(other): return not other.waypoints.is_empty() and other.waypoints.back() == site):
			if route_to(site,"Going to look at " + home.crime.kind):
				return
	if waypoints.is_empty() and home.leisure.slimes.route_home(self):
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
	if not tired_of_leisure(Toys.PLAY) and not toy_destination(home.editor.STEP*7).is_empty():
		request(Toys.PLAY)
		return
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
	resident.head_joint.rotation.z = 0.0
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

func shop_for_outfits(id: String) -> bool:
	if home.facility_type(id) != Facilities.CLOTHES_SHOP or FACILITY+id in queue or not home.can_visit(id,resident):
		return false
	outfit_shopping_id = id
	if visit_facility(id):
		return true
	outfit_shopping_id = ""
	return false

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
		resident.perch(place-toward*.44+Vector3.UP*.15,atan2(toward.x,toward.z))
		food = FacilityArt.school_book(resident.visual)
		food.top_level = true
	service_call = visit_id
	var hand := resident.arms[0] as Node3D
	hand.rotation = Vector3.ZERO
	resident.walk(Vector3.ZERO,delta)
	var desk: Node3D = home.editor.nodes[slot.key]
	food.global_rotation.y = atan2(toward.x,toward.z)
	food.global_position = Vector3(place.x,desk.global_position.y+.449,place.z) - toward*.085 - food.global_basis.x*.23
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
	var row := clampi(floori(elapsed/3.0),0,2)
	var stroke := smoothstep(1.46,2.58,beat)
	var rest := Vector3(.098,.029,.055)
	var line := Vector3(.023+.060*stroke,.027,-.048+row*.028+.0025*sin(stroke*TAU*2.5))
	pencil.position = rest.lerp(line,writing)+Vector3.UP*.035*sin(PI*writing)
	pencil.rotation.z = lerpf(PI/2,.38,writing)
	var notes := food.get_node("Notes") as Node3D
	for i in notes.get_child_count():
		var mark := notes.get_child(i) as MeshInstance3D
		var amount := clampf((row+stroke)*5.0-i,0.0,1.0)
		mark.visible = amount > .02
		mark.scale.x = .011*maxf(.01,amount)
	pose_reaching_paw(hand,pencil.to_global(Vector3.UP*.105),writing,2.35)
	pose_reaching_paw(resident.arms[1],food.to_global(Vector3(.092,.023,-.061)),.82*writing,2.35)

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
	var type: String = home.facility_type(visit_id)
	var scenario := "Exercise" if type == Facilities.GYM else "Formal"
	if visit_outfit.is_empty() and (type == Facilities.GYM or (type == Facilities.RESTAURANT and resident.scenario_outfits.has(scenario))):
		var room = home.graph.structure_rooms[visit_id]
		for booth: Dictionary in room.service_slots.get(Facilities.FITTING_BOOTH,[]):
			var at: Vector3 = home.editor.center(booth.at)
			if not home.town_route(at,home.editor.center(target.at),resident).is_empty() and route_to(at,"Heading to the fitting booth"):
				slot = target
				changing_booth = booth
				visit_outfit = scenario
				return
		visit_outfit = scenario
		resident.wear_scenario(scenario)
	if home.facility_type(visit_id) == Facilities.SPRINGS:
		slot = target
		springs = SpringsVisit.new()
		timer = SpringsVisit.SWIM_SECONDS
		message = activity
		return
	if home.facility_type(visit_id) == Facilities.CLOTHES_SHOP:
		var layout: Dictionary = home.graph.structure_rooms[visit_id].fitting
		slot = target
		fitting = ClothesVisit.new(layout,resident,outfit_shopping_id == visit_id)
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

func tick_visit_change(delta: float) -> void:
	if not waypoints.is_empty() and walk_route(delta):
		return
	var booth: Node3D = home.editor.nodes.get(changing_booth.key)
	if not is_instance_valid(booth):
		finish(false)
		return
	if changing_seconds == 0.0 and booth.has_meta("visit_changing"):
		resident.walk(Vector3.ZERO,delta)
		return
	booth.set_meta("visit_changing",true)
	changing_seconds += delta
	message = "Changing into " + visit_outfit.to_lower() + " clothes"
	var progress := clampf(changing_seconds/ClothesVisit.BOOTH_SECONDS,0,1)
	ClothesVisit.pose_booth(resident,booth,progress,delta)
	if progress >= .52:
		resident.wear_scenario(visit_outfit)
	if progress >= 1.0:
		release_visit_booth()
		if not route_to_slot(slot,"Heading to the mat" if visit_outfit == "Exercise" else "Taking a seat"):
			finish(false)

func release_visit_booth() -> void:
	if changing_seconds > 0.0:
		var booth: Node3D = home.editor.nodes.get(changing_booth.key)
		if is_instance_valid(booth):
			booth.remove_meta("visit_changing")
		ClothesVisit.leave_booth(resident,booth)
	changing_booth = {}
	changing_seconds = 0.0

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
		var stand: Node3D = home.editor.nodes[cinema_snack_stop.key]
		if not is_instance_valid(cinema_serving_prop):
			cinema_serving_prop = FacilityArt.cinema_scoop(stand)
		var pass_ := fmod(phase*2.0,1.0)
		var lift := smoothstep(.18,.69,pass_)*(1.0-smoothstep(.79,.99,pass_))
		var tip := smoothstep(.57,.73,pass_)*(1.0-smoothstep(.79,.96,pass_))
		var bowl := Vector3(-.12,.86,-.065).lerp(Vector3(-.19,.94,.065),lift)+Vector3.UP*.13*sin(PI*lift)
		cinema_serving_prop.rotation = Vector3(.99*tip,PI,0)
		cinema_serving_prop.position = bowl-cinema_serving_prop.basis*Vector3(0,0,.137)
		for kernel in cinema_serving_prop.get_children().slice(2): kernel.visible = pass_ > .17 and pass_ < .71
		pose_reaching_paw(resident.arms[1],cinema_serving_prop.to_global(Vector3(0,0,-.04)),1.0,2.35)
		pose_reaching_paw(resident.arms[0],stand.to_global(Vector3(-.29,.80,.14)),smoothstep(.0,.13,phase),2.35)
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
		pose_reaching_paw(resident.arms[1],cinema_serving_prop.to_global(Vector3(.047,.051,.017)),smoothstep(.0,.18,phase)*(1.0-smoothstep(.87,1.0,phase)),2.35)
		resident.head_joint.rotation.x += .13

func clear_cinema_serving() -> void:
	if cinema_serving > 0.0:
		for paw: Node3D in resident.arms: paw.basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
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
		var remaining := ceili(4.0*clampf((timer-.36)/9.64,0.0,1.0))
		var index := 0
		for kernel: Node3D in snacks.get_children():
			if kernel.has_meta("popcorn_kernel"):
				kernel.visible = index < remaining
				index += 1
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
	pose_reaching_paw(resident.arms[1],snacks.to_global(paw),maxf(bite,sip),2.35)

func pose_reaching_paw(arm: Node3D, target: Vector3, amount: float, max_extension := 1.65, rest_pitch := -.16) -> void:
	Resident.pose_reaching_paw(arm,target,amount,max_extension,rest_pitch)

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
	var progress := 1.0-timer/CINEMA_DISCARD_SECONDS
	if slot.has("key"):
		var fixture: Node3D = home.editor.nodes[slot.key]
		at = fixture.get_node("BinOpening").global_position + Vector3.UP*.025
		var away := Vector3(resident.position.x-at.x,0,resident.position.z-at.z)
		resident.visual.position = Vector3.UP*resident.visual.position.y+away.normalized()*.25*smoothstep(.0,.28,progress)*(1.0-smoothstep(.81,1.0,progress))
		if progress > .61 and not cinema_refreshments.has_meta("opened_bin"):
			FacilityArt.Bins.open(fixture)
			cinema_refreshments.set_meta("opened_bin",true)
	pose_cinema_throw(at,progress)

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

func fox_path_at(target: Dictionary, end: Vector3) -> Dictionary:
	var best := target
	var distance := end.distance_squared_to(home.editor.center(target.at))
	for option: Dictionary in home.graph.playground_spots.get("Flying fox",[]):
		if option.key != target.key: continue
		var spot: Vector3 = home.editor.center(option.at)
		var gap := end.distance_squared_to(spot)
		if gap < distance-.0001 and not route_between(resident.position,spot).is_empty():
			best = target.merged(option,true)
			distance = gap
	return best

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
		if item == "Flying fox":
			var equipment: Node3D = home.editor.nodes[slot.key]
			var foot := equipment.to_global(Vector3(0,0,Playground.CABLE_END.z))
			fox_landing = home.editor.center(fox_path_at(slot,foot).at)
		resident.sit(resident.position)
		pose_playground(0.0)
		return
	if type == Facilities.MOVIE_NIGHT:
		var couch: Node3D = home.editor.nodes[slot.key]
		var screen: Node3D = home.editor.nodes[slot.screen]
		var cushion: Vector3 = home.bench_seat(couch,slot.index)+Vector3.UP*.075
		var toward := screen.position-cushion
		resident.perch(cushion,atan2(toward.x,toward.z))
		home.editor.FacilityArt.play_movie(screen)
		food = Art.box(resident.visual,Vector3(.17,.49,.31),Vector3(.153,.16,.14),"cc7976")
		var kernel := FacilityArt.cinema_kernel(food,Vector3.ZERO)
		kernel.name = "SharedKernel"
		kernel.global_basis = Basis.IDENTITY.scaled(Vector3(.072,.050,.061))
		kernel.hide()
		for offset in [-.30,0,.30]:
			Art.oval(food,Vector3(offset,.55,0),Vector3(.40,.42,.45),"f8e4b8")
		return
	if type in [Facilities.PASTRIES,Facilities.PICNIC]:
		if slot.has("bench_index"):
			var bench: Node3D = home.editor.nodes[slot.key]
			resident.perch(home.bench_seat(bench,slot.bench_index),bench.rotation.y)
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
		food = Node3D.new()
		food.name = "BakeryPastry"
		resident.visual.add_child(food)
		for end: int in 2:
			var crust := Node3D.new()
			crust.name = "TornEnd" if end else "Roll"
			food.add_child(crust)
			var width := .12 if end else .18
			Art.oval(crust,Vector3.ZERO,Vector3(width,.111,.142),"bd723e")
			Art.oval(crust,Vector3(-.016,.017,0),Vector3(width*.64,.096,.145),"e9ac67").rotation.z = -.22
			Art.oval(crust,Vector3(width*(.40 if not end else -.40),-.003,0),Vector3(.030,.083,.106),"f5d8a5")
			Art.oval(crust,Vector3(.012,.046,.012),Vector3(.021,.019,.090),"804726").rotation.y = -.35
		pose_shared_pastry()
		return
	if item in ["Reading chair","Story rug","Bookshelf"]:
		if item == "Reading chair":
			var chair: Node3D = home.editor.nodes[slot.key]
			resident.perch(chair.position+Vector3.UP*.30,chair.rotation.y)
		elif item == "Story rug":
			resident.perch(resident.position+Vector3.UP*.09,atan2(facing.x,facing.z))
		if item != "Story rug":
			food = Gestures.book(resident.visual)
		return
	if item == Facilities.SLIME_BENCH:
		slime_session = SlimeSession.new()
		home.editor.nodes[slot.key].add_child(slime_session)
		slime_session.setup(resident,manual_slime)
		if not manual_slime:
			slime_shift = SlimeShift.new()
			slime_session.auto_base = slime_shift.base
			slime_shift.empty_bench(slime_session)
		return
	if item == "Pottery wheel":
		pottery = PotteryVisit.new(slot)
		service_call = ""
		return
	if item in ["Raised bed","Two-player cabinet","Claw machine",Facilities.MANDARIN_ROLL,"Prize counter"]:
		if item == "Raised bed":
			var stage: int = home.leisure.crops.get(slot.id,0)
			if stage == 1:
				food = PlanterWatering.make_prop(resident.visual)
			elif stage == 0:
				food = Art.oval(resident.visual,Vector3.ZERO,Vector3(.06,.07,.047),"c99563")
			else:
				food = Art.oval(resident.visual,Vector3.ZERO,Vector3(.12,.20,.12),"db8b51")
				Art.oval(food,Vector3.UP*.55,Vector3(.34,.68,.36),"7bab5e")
		elif item == "Prize counter" and home.leisure.count(resident,"tokens") > 0:
			food = FacilityArt.hinge(resident.visual,Vector3.ZERO,"PrizeExchange")
			Art.disc(food,Vector3.ZERO,Vector3(.085,.022,.085),"efc353").name = "Token"
			var display: Node3D = home.editor.nodes[slot.key].get_node("DisplayPrize")
			var prize := display.duplicate() as Node3D
			prize.name = "Prize"
			food.add_child(prize)
			prize.hide()
		return
	if type == Facilities.TREE_POSE:
		tree_pose_start = resident.visual.rotation.y
		tree_pose_yaw = tree_pose_start+PI
		if outing_partner != null:
			var partner_slot: Dictionary = home.routines[outing_partner].slot
			var forward: Vector2 = Vector2(slot.at+partner_slot.at-2*slot.face)
			if forward.length_squared() > .01:
				tree_pose_yaw = atan2(forward.x,forward.y)
		return
	if type == Facilities.FISHING:
		food = Gestures.rod(resident.visual)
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
		resident.perch(seat,chair.rotation.y)
		if type == Facilities.RESTAURANT:
			var toward: Vector3 = home.editor.center(slot.face)-chair.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
		if type == Facilities.HOME_MEAL and not slot.has("index"):
			var tile: Vector4i = home.graph.table_tile_at_chair(slot.seat,home.editor.pieces[slot.key][1])
			if tile != home.editor.NONE:
				var face := Vector2i(tile.y,tile.z)
				var table_key: Vector4i = home.editor.occupied_cells[face]
				if home.graph.fixture_rooms.get(table_key) == home.home_meal_room(visit_id):
					var toward: Vector3 = home.editor.center(face)-chair.position
					resident.visual.rotation.y = atan2(toward.x,toward.z)
					food = Art.oval(resident.visual,Vector3.ZERO,Vector3(.14,.08,.12),"e39671")
					set_home_plate(table_key,face)
					return
		if type == Facilities.SUSHI:
			food = home.editor.FacilityArt.sushi_plate(resident.visual,Vector3(0,.53,.43),"eb987d")
			home.deliver_sushi(visit_id,slot,food,timer)
		else:
			food = FacilityArt.hinge(resident.visual,Vector3(0,.53,.43),"DinnerPlate")
			Art.disc(food,Vector3.ZERO,Vector3(.28,.027,.28),"f0dbb2")
			Art.disc(food,Vector3.UP*.010,Vector3(.24,.018,.24),"fff1d3")
			var serving := FacilityArt.hinge(food,Vector3.UP*.04,"Serving")
			Art.oval(serving,Vector3.ZERO,Vector3(.15,.065,.11),"d68359")
			Art.oval(serving,Vector3(.025,.026,.005),Vector3(.056,.015,.027),"86a45d")
			if type == Facilities.RESTAURANT:
				var glass := FacilityArt.hinge(food,Vector3(.17,.08,0),"Drink")
				Art.disc(glass,Vector3.ZERO,Vector3(.09,.11,.09),"8abbbc")
				Art.disc(glass,Vector3.UP*.056,Vector3(.08,.008,.08),"b87945")
		return
	match item:
		Facilities.MAKEUP_CHAIR:
			var chair: Node3D = home.editor.nodes[slot.key]
			resident.perch(chair.position + Vector3.UP*.34,chair.rotation.y)
			skin_care = SkinCare.new()
			var artist: CharacterBody3D = home.serving_worker(visit_id,slot.key)
			skin_care.begin(resident,artist,chair)
			home.routines[artist].salon_treatment = skin_care
			message = "Having a cucumber facial"
		"Waiting chair":
			begin_doctor_wait()
		var cafe_table when cafe_table in Facilities.CAFE_TABLES:
			resident.sit(table_seat_position(slot,.25),.30,atan2(facing.x,facing.z))
			message = "Reading the newspaper" if outing_partner == null else "Gossiping with " + outing_partner.resident_name
			if outing_partner == null:
				FacilityArt.newspaper(food)
		"Dining table":
			resident.perch(table_seat_position(slot,.25),atan2(facing.x,facing.z))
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
	gym_entry_yaw = resident.visual.rotation.y
	gym_facing = atan2(toward.x,toward.z)
	gym_floor = floor_height
	message = {"Yoga":"Stretching in yoga","Aerobics":"Doing jumping jacks","Weights":"Lifting dumbbells","Dance":"Dancing"}[gym_activity]
	if gym_activity == "Weights":
		food = Node3D.new()
		resident.visual.add_child(food)
		for i in resident.arms.size():
			var dumbbell := Node3D.new()
			food.add_child(dumbbell)
			Art.box(dumbbell,Vector3.ZERO,Vector3(.27,.047,.047),"d8dfe8")
			for side: float in [-1.0,1.0]:
				Art.disc(dumbbell,Vector3(side*.13,0,0),Vector3(.145,.07,.145),"7855a1").rotation.z = PI/2.0
				Art.disc(dumbbell,Vector3(side*.168,0,0),Vector3(.11,.025,.11),"bca3df").rotation.z = PI/2.0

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
	resident.visual.rotation.y = lerp_angle(gym_entry_yaw,gym_facing,smoothstep(.0,.34,elapsed))+turn
	resident.visual.position.y = gym_floor+lift
	resident.body.rotation = Vector3(body_pose.x,0,body_pose.y)
	resident.head_joint.rotation = Vector3(head_pose.x,head_pose.y,0)
	var neutral := [Vector2.ZERO,Vector2.ZERO]
	for i in resident.arms.size():
		var arm_pose: Vector2 = Vector2(previous.get("arms",neutral)[i]).lerp(next.get("arms",neutral)[i],blend)
		var leg_pose: Vector2 = Vector2(previous.get("legs",neutral)[i]).lerp(next.get("legs",neutral)[i],blend)
		resident.arms[i].basis = Basis.from_euler(Vector3(arm_pose.x,0,arm_pose.y))
		resident.legs[i].rotation = Vector3(leg_pose.x,0,leg_pose.y)
		if gym_activity == "Weights":
			var dumbbell: Node3D = food.get_child(i)
			var arm: Node3D = resident.arms[i]
			var side := signf(arm.position.x)
			var palm := Vector3(side*.105,-.39,.065)
			var posed := arm.basis
			var floor_at := Vector3(side*.43,.075,.29)
			var floor_reach: Vector3 = resident.body.transform.affine_inverse()*floor_at-arm.position
			var grip_basis := Basis(Quaternion(Vector3.DOWN,palm.normalized()))
			var floor_basis := Basis(Quaternion(Vector3.DOWN,floor_reach.normalized()))
			var grasp := smoothstep(.0,.24,elapsed)*(1.0-smoothstep(GYM_SECONDS-.24,GYM_SECONDS,elapsed))
			var lifted := smoothstep(.24,.74,elapsed)*(1.0-smoothstep(GYM_SECONDS-.74,GYM_SECONDS-.24,elapsed))
			var lower := grasp*(1.0-lifted)
			var extension := lerpf(1.0,floor_reach.length()/palm.length(),lower)
			arm.basis = (posed*grip_basis).slerp(floor_basis,lower).scaled_local(Vector3(1,extension,1))*grip_basis.transposed()
			dumbbell.global_position = arm.to_global(palm) if lifted > 0.0 else resident.visual.to_global(floor_at)
			dumbbell.global_basis = resident.visual.global_basis.orthonormalized().slerp(arm.global_basis.orthonormalized(),lifted)
			resident.head_joint.rotation.x = head_pose.x+.22*(1.0-lifted)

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
		sticker_index = randi_range(1,Resident.Clinic.STICKERS.size())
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
	sticker_doctor.visual_base.position.y = home.editor.walking_rise(sticker_doctor.position)
	if not resident.sitting: resident.visual_base.position.y = home.editor.walking_rise(resident.position)
	var grip := Transform3D(Basis.IDENTITY,Vector3(signf(paw.position.x)*.105,-.39,.065))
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
				Resident.Clinic.sticker(sticker_prop,Vector3.ZERO,.14,sticker_index)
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
			var withdraw := smoothstep(.78,1.10,sticker_elapsed)
			var retreat := wrist.global_position.direction_to(sticker_doctor.visual.global_position)*.28+Vector3.UP*.14
			aim_sticker_paw(paw,wrist.global_position+retreat*withdraw,smoothstep(0.0,.64,sticker_elapsed))
			sticker_prop.global_transform = (paw.global_transform * grip).interpolate_with(
				wrist.global_transform,smoothstep(.62,.78,sticker_elapsed))
			if sticker_elapsed >= APPLY_STICKER_SECONDS:
				finish(true,true,sticker_index)

func aim_sticker_paw(paw: Node3D, target: Vector3, reach: float) -> void:
	pose_reaching_paw(paw,target,reach,2.55)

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
	sticker_index = 0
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
	stocking_time = RESTOCK_SECONDS if orange_tree.is_empty() else ORANGE_PICK_SECONDS
	resident.stand()
	return true

func orange_picking_position(target: Dictionary) -> Vector3:
	var at: Vector3 = home.editor.center(target.at)
	return at + (at-home.editor.center(target.face))*.30

func route_to_orange_tree(dropoff: Vector3) -> Array[Vector3]:
	var best: Array[Vector3] = []
	for target: Dictionary in home.graph.orange_tree_spots:
		var at: Vector3 = orange_picking_position(target)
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
		pose_dropping_oranges(orange_pile,home.ORANGE_HARVEST_SIZE,home.ORANGE_HARVEST_SIZE,display,1.0-stocking_time/RESTOCK_SECONDS)
	if stocking_time > 0.0:
		return true
	if picking:
		home.record_orange_harvest(orange_tree.key)
		if route_to(home.editor.center(display.at),"Delivering oranges to the grocery store"):
			orange_tree = {}
			show_pile_oranges(orange_pile,home.ORANGE_HARVEST_SIZE)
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
	var progress := (1.0-clampf(remaining/ORANGE_PICK_SECONDS,0.0,1.0))*total
	var picked := floori(progress)
	show_pile_oranges(pile,picked)
	if picked == total:
		return
	var phase := progress-picked
	var landing: Vector3 = FacilityArt.PILE_ORANGES[picked]
	var side := -1.0 if landing.x < 0.0 else 1.0
	var paw: Node3D = resident.arms[0 if side < 0.0 else 1]
	var branch: Vector3 = resident.visual.to_global(Vector3(side*.23,1.12,.64))
	var target := orange_tree if not orange_tree.is_empty() else slot
	if target.has("key"):
		var tree: Node3D = home.editor.nodes.get(target.key)
		if tree != null:
			var outside: Vector3 = tree.global_position.direction_to(resident.position)
			outside.y = 0
			branch = tree.global_position+outside.normalized()*.44+Vector3.UP*(1.10+.044*(picked%3))+resident.visual.global_basis.x*(side*.14)
	var lift_hand: Vector3 = resident.visual.to_global(Vector3(side*.36,1.12,.26))
	var grip := branch.lerp(lift_hand,smoothstep(.28,.58,phase))
	pose_reaching_paw(paw,grip,smoothstep(.0,.23,phase)*(1.0-smoothstep(.62,.96,phase)),2.45)
	resident.head_joint.rotation.x = -.10*sin(PI*phase)
	if phase < .24:
		return
	var fruit: Node3D = pile.get_child(picked)
	fruit.show()
	var palm := pile.to_local(paw.to_global(Vector3(side*.105,-.39,.065)))
	var take := pile.to_local(branch).lerp(palm,smoothstep(.24,.34,phase))
	var lift := take+Vector3(side*.12,.46,.04)
	var crest := Vector3(take.x,landing.y+.29,landing.z)
	fruit.position = take.bezier_interpolate(lift,crest,landing,smoothstep(.54,.96,phase))

func pose_dropping_oranges(pile: Node3D, count: int, amount: int, target: Dictionary, progress: float) -> void:
	var fixture: Node3D = home.editor.nodes.get(target.get("key"))
	if fixture == null or amount <= 0: return
	var door := fixture.get_node_or_null("FridgeDoor") as Node3D
	var work := progress
	if door != null:
		var open := smoothstep(.03,.24,progress)*(1.0-smoothstep(.78,.98,progress))
		door.rotation.y = -3.04*open
		var handle := door.find_child("Handle",true,false) as Node3D
		if handle != null:
			pose_reaching_paw(resident.arms[0],handle.global_position,smoothstep(.0,.09,progress)*(1.0-smoothstep(.96,1.0,progress)),2.35)
		work = clampf(inverse_lerp(.11,.85,progress),0,1)
	var delivered := work*amount
	var landed := floori(delivered)
	show_pile_oranges(pile,count-landed)
	if landed == amount: return
	var phase := delivered-landed
	var fruit: Node3D = pile.get_child(count-landed-1)
	var source: Vector3 = fruit.global_position
	var cradle: Vector3 = resident.visual.to_global(Vector3(.34,.88,.44))
	var destination := fixture.to_global(Vector3(.12,.66,.19))
	if door == null:
		var rim := fixture.to_local(resident.position)
		var side := Vector2(rim.x,rim.z).normalized()*.17
		destination = fixture.to_global(Vector3(side.x+(landed%2)*.055,.72,side.y))
	resident.head_joint.rotation.x += .14*sin(PI*phase)
	var receive := smoothstep(.07,.44,phase)
	var offer := smoothstep(.47,.95,phase)
	var above: Vector3 = source+resident.visual.global_basis.x*.22+Vector3.UP*.13
	var roll := source.bezier_interpolate(above,cradle+Vector3.UP*.22,cradle,receive)
	fruit.global_position = roll.lerp(destination,offer)+Vector3.UP*.12*sin(PI*offer)
	var palm: Vector3 = fruit.global_position+resident.visual.global_basis*Vector3(.035,-.035,-.02)
	pose_reaching_paw(resident.arms[1],palm,smoothstep(.03,.29,phase)*(1.0-smoothstep(.86,1.0,phase)),2.45)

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
		pose_dropping_oranges(picked_orange_pile,count,mini(count,space),slot,1.0-timer/orange_delivery_seconds)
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
	plate.name = "PicnicPlate"
	plate.position = Vector3(0,.68,.44)
	resident.visual.add_child(plate)
	Art.disc(plate,Vector3.ZERO,Vector3(.39 if shared else .24,.033,.24),"f1dfc1")
	for x: float in ([-.095,.095] if shared else [0.0]):
		Art.oval(plate,Vector3(x,.026,-.047),Vector3(.10,.06,.09),"bb9069")
		Art.oval(plate,Vector3(x,.029,.045),Vector3(.13,.05,.064),"a75434")
	return plate

func pose_grilling() -> void:
	var elapsed := 2.8-timer
	var portion := 0 if elapsed < 1.32 else 1
	var phase := clampf((elapsed-1.32*portion)/1.32,0.0,1.0)
	var morsel: Node3D = picnic_cooking.get_child(2 if portion == 0 else 5)
	var side := -.095 if outing_partner != null else 0.0
	var rest := Vector3(-.075,0,.14) if portion == 0 else Vector3(.14,.034,.135)
	var on_grill := picnic_cooking.to_global(rest)
	var on_plate := picnic_serving.to_global(Vector3(side,.034,-.047 if portion == 0 else .045))
	var lift := smoothstep(.20,.38,phase)
	var serve := smoothstep(.41,.83,phase)
	var piece := on_grill.lerp(on_plate,serve)+Vector3.UP*(.17*lift*(1.0-smoothstep(.50,.83,phase)))
	morsel.global_position = piece
	morsel.rotation.z = -.28+PI*lift if portion == 0 else .9*lift
	morsel.visible = phase < .84
	for i in range(1,picnic_serving.get_child_count()):
		picnic_serving.get_child(i).visible = (i-1)%2 < portion or ((i-1)%2 == portion and phase >= .84)
	if portion > 0: picnic_cooking.get_child(2).hide()
	var tip: Vector3 = resident.visual.to_global(Vector3(-.18,.78,.52)).lerp(piece+Vector3.UP*.035,smoothstep(.0,.20,phase)*(1.0-smoothstep(.86,1.0,phase)))
	food.rotation = Vector3(.13-.44*lift*(1.0-serve),.1,.1*lift)
	food.global_position = tip-food.global_basis*Vector3(0,0,.275)
	pose_reaching_paw(resident.arms[0],food.global_position,1.0,2.55)
	pose_reaching_paw(resident.arms[1],picnic_serving.to_global(Vector3(.12,0,0)),1.0,2.35)
	resident.head_joint.rotation.x += .14

func pose_picnic_meal() -> void:
	var elapsed := visit_seconds(Facilities.PICNIC)-timer
	var half := visit_seconds(Facilities.PICNIC)*.5
	var index := 1 if elapsed < half else 2
	var phase := clampf(fposmod(elapsed,half)/half,0.0,1.0)
	var bite: Node3D = food.get_child(index)
	var rest := Vector3(0,.026,-.047) if index == 1 else Vector3(0,.029,.045)
	var lift := smoothstep(.12,.50,phase)*(1.0-smoothstep(.68,.96,phase))
	bite.global_position = food.to_global(rest).lerp(mouth_position(),lift)
	bite.visible = phase < .70
	if index == 2: food.get_child(1).hide()
	pose_reaching_paw(resident.arms[0],food.to_global(Vector3(-.10,0,0)),1.0,2.35)
	pose_reaching_paw(resident.arms[1],bite.global_position,1.0-smoothstep(.67,.94,phase),2.4)
	resident.head_joint.rotation.x += .08*lift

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
	if target.get("activity") == "Flying fox":
		var frame: Node3D = home.editor.nodes[target.key]
		target = fox_path_at(target,frame.to_global(Vector3(0,0,Playground.CABLE_START.z)))
		activity = "Walking to the flying fox ladder"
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

const BAG_HAND := Vector3(.105,-.39,.065)
const PACK_BAG_SECONDS := 1.75

func takeaway_bag(groceries := false) -> Node3D:
	var bag := Node3D.new()
	bag.name = "TakeawayBag"
	resident.visual.add_child(bag)
	# The origin sits on the handle. The open top lets the customer retrieve the same item.
	Art.box(bag,Vector3(0,-.27,0),Vector3(.28,.025,.20),"95623e")
	for x: float in [-.134,.134]:
		Art.box(bag,Vector3(x,-.16,0),Vector3(.012,.22,.20),"bf8e5f")
	for z: float in [-.095,.095]:
		Art.box(bag,Vector3(0,-.16,z),Vector3(.28,.22,.012),"dfa971")
	for x: float in [-.058,.058]:
		Art.box(bag,Vector3(x,-.029,0),Vector3(.013,.075,.017),"9b7049")
	Art.box(bag,Vector3.ZERO,Vector3(.126,.014,.017),"9b7049")
	Art.box(bag,Vector3(0,-.16,.104),Vector3(.115,.09,.009),"fff0ce")
	Art.box(bag,Vector3(0,-.16,.110),Vector3(.05,.023,.007),"d98072")
	var item: Node3D
	if groceries:
		item = FacilityArt.grocery_item(bag,"Apples")
	else:
		item = Node3D.new()
		bag.add_child(item)
		Art.oval(item,Vector3.DOWN*.029,Vector3(.18,.061,.16),"dc9a55")
		Art.disc(item,Vector3.ZERO,Vector3(.18,.026,.16),"88523c")
		Art.disc(item,Vector3.UP*.016,Vector3(.19,.012,.17),"86a77c")
		Art.oval(item,Vector3.UP*.023,Vector3(.18,.071,.16),"efb674")
	item.name = "PackedItem"
	item.position = Vector3.DOWN*.15
	return bag

func carry_purchased_bag(bag: Node3D, handle: Vector3) -> void:
	bag.reparent(resident.arms[1])
	stand_departure_bag = bag
	var pose := func(_elapsed: float):
		if queue.is_empty() or _elapsed == 0.0:
			var paw: Node3D = resident.arms[1]
			paw.basis = Basis(Vector3.RIGHT,-.71)
			var upright: Basis = resident.visual.global_basis
			bag.global_transform = Transform3D(upright,paw.to_global(BAG_HAND)-upright*handle)
	pose.call(0.0)
	var departure := bag.create_tween()
	departure.tween_method(pose,0.0,1.0,2.0)
	departure.tween_property(bag,"scale",Vector3.ONE*.01,.20)
	departure.tween_callback(bag.queue_free)

func hold_takeaway_bag() -> void:
	var paw: Node3D = resident.arms[1]
	paw.basis = Basis(Vector3.RIGHT,-.77)
	food.global_transform = Transform3D(resident.visual.global_basis,paw.to_global(BAG_HAND))

func plan_takeaway() -> void:
	food = stand_bag if is_instance_valid(stand_bag) else takeaway_bag()
	stand_bag = null
	hold_takeaway_bag()
	var benches: Array[Dictionary] = []
	for seat: Dictionary in home.outdoor_meal_seats(false):
		if home.bench_seat_free(home.editor.nodes[seat.key],seat.bench_index,resident):
			benches.append({"name":"a park bench","at":home.editor.center(seat.at),"slot":seat})
	if route_to_service(benches):
		message = "Carrying takeaway to a park bench"
	else:
		var away: Vector3 = -resident.visual.global_basis.z.normalized()
		var origin: Vector3 = resident.position
		for direction: float in [0.0,-PI/2,PI/2,PI]:
			var spot: Vector3 = home.outdoor_spot(origin+away.rotated(Vector3.UP,direction)*1.6)
			var cell: Vector2i = home.editor.cell_at(spot)
			var clear := true
			for x in range(-2,3):
				for z in range(-2,3):
					var tile := cell+Vector2i(x,z)
					if home.forest_bounds.has(tile) and home.forest_bounds[tile].grow(.55).has_point(spot+Vector3.UP*.85):
						clear = false
			if clear and route_to(spot,"Finding a place to eat takeaway"):
				return
		if route_to(home.outdoor_spot(origin),"Finding a place to eat takeaway"):
			return
		begin_use()

func pose_ticket_handoff(progress: float) -> void:
	var worker: CharacterBody3D = home.serving_worker(visit_id)
	if worker == null: return
	var counter: Node3D = home.editor.nodes.get(counter_line.get("key"))
	if counter == null: return
	worker.visual_base.position.y = home.editor.walking_rise(worker.position)
	resident.visual_base.position.y = home.editor.walking_rise(resident.position)
	var take := smoothstep(.13,.91,progress)
	var forward: Vector3 = resident.visual.global_basis.z.normalized()
	var offered := counter.global_position+Vector3.UP*.99-forward*.07
	var shoulder: Vector3 = worker.arms[0].global_position
	offered = shoulder+(offered-shoulder).limit_length(.67*worker.visual.global_basis.get_scale().y)
	var held: Vector3 = resident.visual.to_global(Vector3(.16,.89,.57))
	var ticket := offered.lerp(held,take)+Vector3.UP*.06*sin(PI*take)
	var viewer: Vector3 = resident.visual.to_global(Vector3(0,1.27,.12))
	var facing := Basis.looking_at(ticket.direction_to(viewer),Vector3.UP,true)
	var pose := Transform3D(facing,ticket)
	var left := pose*Vector3(-.14,-.09,-.056)
	var right := pose*Vector3(.14,-.09,-.056)
	pose_reaching_paw(worker.arms[0],left,1.0-smoothstep(.61,.94,progress),2.35)
	pose_reaching_paw(resident.arms[1],right,smoothstep(.10,.62,progress),2.35)
	food.global_transform = pose

func leave_ticket_counter() -> void:
	leave_counter_line()
	service_call = ""
	collecting_ticket = false
	resident.arms[1].basis = Basis.from_euler(Vector3(-.85,0,0))
	food.transform = Transform3D(Basis.from_euler(Vector3(.85,0,-.20)),Vector3(.105,-.39,.065))
	var worker: CharacterBody3D = home.serving_worker(visit_id)
	if worker != null: worker.arms[0].basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
	if not route_to_cinema_seat():
		finish(false)

func pose_counter_bag(progress: float) -> void:
	var worker: CharacterBody3D = home.serving_worker(stand_visit)
	if worker == null: return
	worker.visual_base.position.y = home.editor.walking_rise(worker.position)
	resident.visual_base.position.y = home.editor.walking_rise(resident.position)
	var cart: Node3D = home.editor.nodes[home.stands[stand_visit].key]
	var packed := cart.to_global(Vector3(-.10,1.10,.10))
	var paw: Node3D = resident.arms[1]
	paw.basis = Basis(Vector3.RIGHT,-.77)
	var grip := paw.to_global(BAG_HAND)
	var offer := smoothstep(.43,.96,progress)
	var at := packed.lerp(grip,offer)
	at.y = lerpf(packed.y,grip.y,smoothstep(.65,1.0,offer))+.12*sin(PI*offer)
	stand_bag.global_transform = Transform3D(resident.visual.global_basis,at)
	var product := stand_bag.get_node("PackedItem") as Node3D
	var pack := smoothstep(.04,.43,progress)
	product.position = Vector3(-.15,.13,0).lerp(Vector3.DOWN*.15,pack)+Vector3.UP*.11*sin(PI*pack)
	pose_reaching_paw(worker.arms[1],product.global_position,1.0-smoothstep(.40,.55,progress),2.4)
	pose_reaching_paw(worker.arms[0],at,1.0-smoothstep(.67,.90,progress),2.4)
	pose_reaching_paw(paw,at,smoothstep(.49,.81,progress),2.4,-.77)

func begin_takeaway_meal() -> void:
	if not slot.is_empty():
		var bench: Node3D = home.editor.nodes[slot.key]
		resident.perch(home.bench_seat(bench,slot.bench_index),bench.rotation.y)
		var id: String = home.amenity_id(slot.key)
		if id != takeaway_bench_id:
			takeaway_bench_id = id
			home.record_amenity_use(slot.key)
	takeaway_bite = food.get_node("PackedItem")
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
	paw.basis = Basis(Vector3.RIGHT,-.95)
	food.transform = Transform3D(Basis(Vector3.RIGHT,.95-resident.body.rotation.x),BobaOrder.GRIP)
	var beat := fmod(BOBA_SECONDS-boba_remaining,2.0)
	var sip := smoothstep(.20,.68,beat)*(1.0-smoothstep(1.16,1.70,beat))
	food.get_node("Tea").scale.y = maxf(.01,boba_remaining/BOBA_SECONDS)
	if sip > 0.0:
		var mouth: Vector3 = resident.head_space.to_global(resident.head_point(.025,1.015))
		var tip := food.to_global(Vector3(.035,.210,0))
		var held := food.global_transform
		held.origin += (mouth-tip)*sip
		pose_reaching_paw(paw,held.origin,sip,2.4,-.95)
		food.global_transform = held

func plan_boba_disposal() -> void:
	boba_remaining = 0.0
	waypoints.clear()
	slot = {}
	timer = 0.0
	message = "Carrying an empty boba cup"
	var shortest := INF
	for key: Vector4i in home.editor.pieces:
		var item: Array = home.editor.pieces[key]
		var at: Vector3
		var bin: Node3D
		if item[0] == Facilities.BOBA_CART:
			var front = home.stands[item[2]].front
			if front == null:
				continue
			at = front
			bin = home.editor.nodes[key].get_node("CupBin")
		elif item[0] in Facilities.BINS:
			at = home.editor.center(Vector2i(key.y,key.z))
			bin = home.editor.nodes[key]
		else:
			continue
		var walk := route_between(resident.position,at)
		var seconds: float = home.walk_seconds(resident.position,walk)
		if seconds < shortest:
			shortest = seconds
			slot = {"bin":bin,"key":key}
			waypoints = walk
	if not slot.is_empty():
		message = "Taking the boba cup to the bin"

func tick_boba_disposal(delta: float) -> void:
	if slot.is_empty():
		resident.walk(Vector3.ZERO,delta)
		pose_boba()
		return
	if walk_route(delta):
		if is_instance_valid(food):
			pose_boba()
		return
	var bin: Node3D = slot.bin
	var opening: Vector3 = bin.get_node("BinOpening").global_position
	resident.walk(Vector3.ZERO,delta)
	resident.visual.rotation.y = atan2(opening.x-resident.position.x,opening.z-resident.position.z)
	pose_boba()
	timer += delta
	var release := smoothstep(0.0,CINEMA_DISCARD_SECONDS,timer)
	food.global_position = food.global_position.lerp(opening+Vector3.UP*.13,release) + Vector3.UP*.24*sin(PI*release)
	if timer >= CINEMA_DISCARD_SECONDS:
		FacilityArt.Bins.drop_bag(bin,food)
		food = null
		var room = home.graph.fixture_rooms.get(slot.key)
		home.recycling.record_waste(home.recycling.property_ids.get(room,""))
		finish(true)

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
	if action == Toys.PLAY:
		var target := toy_destination()
		if target.is_empty() or not route_to_slot(target,"Walking to the toys"):
			finish(false)
			activity_error = "No reachable toy is free."
		return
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
		if boba_remaining <= 0.0:
			plan_boba_disposal()
		else:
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
				carried_meal = meal
				if carry_meal_to_seat() or route_to(home.outdoor_spot(resident.position),"Finding a place to eat"):
					return
				carried_meal = ""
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

func toy_available(target: Dictionary) -> bool:
	return not home.routines.values().any(func(other):
		return (other != self and not other.queue.is_empty() and other.queue[0] == Toys.PLAY
			and (other.slot.get("key") == target.key or other.slot.get("at") == target.at)))

func toy_destination(limit := INF) -> Dictionary:
	var nearest := limit*limit
	var choice := {}
	for spots: Array in home.graph.toy_spots.values():
		for target: Dictionary in spots:
			var at: Vector3 = home.editor.center(target.at)
			var distance := resident.position.distance_squared_to(at)
			if distance < nearest and toy_available(target) and not route_between(resident.position,at).is_empty():
				nearest = distance
				choice = target
	return choice

func reset_toy_pose() -> void:
	if is_instance_valid(playing_toy):
		playing_toy.transform = Transform3D.IDENTITY
		resident.animate_walk(false,0.0)
		resident.visual.position = Vector3.ZERO
		resident.head_joint.rotation.z = 0.0
		for arm: Node3D in resident.arms:
			arm.scale = Vector3.ONE
			arm.rotation.y = 0.0
			arm.rotation.z = 0.0
	toy_contact = false
	toy_elapsed = 0.0
	toy_pull = Vector2.ZERO
	toy_keys = Vector2.ZERO
	toy_shape = Vector2.ZERO

func find_toy_contact() -> bool:
	var at: Vector2i = home.editor.cell_at(resident.position)
	for approach: Dictionary in home.graph.toy_spots.get(slot.key,[]):
		if approach.at == at and home.can_cross_room(resident,at,approach.face):
			slot = approach
			var toward := playing_toy.get_parent_node_3d().global_position-resident.global_position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			toy_contact = true
			return true
	return false

func pose_toy(elapsed: float) -> void:
	var fixture := playing_toy.get_parent_node_3d()
	var kind: String = home.editor.pieces[slot.key][0]
	var slime := kind == Toys.SLIME
	var forward: Vector3 = resident.visual.basis.z.normalized()
	var side: Vector3 = resident.visual.basis.x.normalized()
	var engage := smoothstep(.05,.62,elapsed)*(1.0-smoothstep(4.85,Toys.SECONDS,elapsed))
	var play := smoothstep(.61,1.18,elapsed)*(1.0-smoothstep(4.06,4.70,elapsed))
	if manual_toy:
		engage = smoothstep(0.0,.38,elapsed)
		play = engage
	var beat := sin((elapsed-1.15)*TAU*1.55)
	var squeeze := play*pow(maxf(0.0,beat),2.0)
	var pull := 0.0
	var knead := 0.0
	if manual_toy:
		squeeze = maxf(0.0,toy_shape.y)*engage
		pull = maxf(0.0,-toy_shape.y)*engage
		knead = toy_shape.x*engage
	var reach := clampf(forward.dot(fixture.global_position-resident.global_position)-.64,.11,.27)
	resident.visual.position = forward*(reach*engage) + Vector3.UP*(resident.visual.position.y+.045*squeeze)
	resident.body.rotation.x += (.12 if slime else .035)*engage-.14*pull
	resident.head_joint.rotation.x += (.19 if slime else .10)*engage-.14*squeeze-.22*pull
	resident.head_joint.rotation.z = .15*play*sin(elapsed*2.1)
	resident.pose_ears(fposmod(elapsed,1.5)-.15,.30*play)
	var contact := fixture.global_position
	if slime:
		var stretch := play*smoothstep(0.0,1.0,sin((elapsed-1.1)*TAU*.72))
		var poke := play*pow(maxf(0.0,-sin((elapsed-1.1)*TAU*.72)),3.0)
		if manual_toy:
			stretch = pull
			poke = squeeze
		playing_toy.scale = Vector3(1.0+.30*poke-.33*stretch+.34*absf(knead),1.0-.24*poke+1.95*stretch,1.0+.26*poke-.33*stretch-.24*absf(knead))
		playing_toy.position = fixture.global_basis.inverse()*(side*.095*knead) + Vector3.UP*.077*(1.0-playing_toy.scale.y)
		var lean: float = knead*(.30+.34*stretch)
		playing_toy.rotation = fixture.global_basis.inverse()*(forward*lean + Vector3.UP*knead*.44)
		contact = playing_toy.to_global(Vector3.UP*.185)
		pose_reaching_paw(resident.arms[0],contact-side*.057,engage,2.05)
		pose_reaching_paw(resident.arms[1],contact+side*.075-forward*.061,engage*(.40+.60*maxf(stretch,absf(knead))),2.05)
		return
	var hug := kind in Toys.STUFFIES
	if manual_toy:
		play *= smoothstep(0.0,.20,toy_shape.length())
	var chest: Vector3 = resident.visual.to_global(Vector3(0,.49,.54 if hug else .62))
	if manual_toy:
		chest = resident.visual.to_global(Vector3(.16,.51,.68 if hug else .79))
		chest.y = maxf(chest.y,contact.y+.10)
		if hug:
			var cuddle := maxf(squeeze,pull)
			chest += Vector3.UP*.17*cuddle-forward*.19*cuddle-side*.08*cuddle
			resident.head_joint.rotation.z -= .19*cuddle
	playing_toy.global_position = contact.lerp(chest+Vector3.UP*(.045*squeeze+.079*pull)+side*.10*knead,play)
	var facing := float(resident.visual.rotation.y)-fixture.global_rotation.y
	var turn := lerp_angle(0.0,facing+(PI if manual_toy else 0.0),play)
	var tilt := .18*play*sin(elapsed*(3.6 if hug else 5.0))
	if manual_toy:
		tilt = -.31*knead
	if hug:
		pull *= .22
	playing_toy.rotation = Vector3((-.24 if manual_toy else .19)*play,turn,tilt)
	playing_toy.scale = Vector3(1.0+.20*squeeze-.24*pull,1.0-(.16 if hug else .48)*squeeze+.62*pull,1.0+.12*squeeze-.21*pull)
	contact = playing_toy.global_position + Vector3.UP*.13
	for index in resident.arms.size():
		var spread := lerpf(.112,.072,squeeze)+.023*pull
		pose_reaching_paw(resident.arms[index],contact+side*spread*(-1 if index == 0 else 1),engage,2.05)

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

func mouth_position() -> Vector3:
	return resident.head_space.to_global(resident.head_point(.025,1.015))

func pose_bite(elapsed: float) -> void:
	var beat := fposmod(maxf(0.0,elapsed-.25),1.03)
	var lift := maxf(smoothstep(.04,.40,beat)*(1.0-smoothstep(.54,.92,beat)),1.0-smoothstep(.23,.56,timer))
	resident.head_joint.rotation.x += .09*lift + .035*sin(beat*33.0)*smoothstep(.39,.52,beat)
	var rest: Vector3 = resident.visual.to_global(Vector3(.22,.61,.37))
	food.global_position = rest.lerp(mouth_position(),lift)
	pose_reaching_paw(resident.arms[1],food.global_position,1.0,2.3)
	if timer <= .23:
		food.hide()

func portion_grip(portion: Node3D) -> Vector3:
	var size := portion.global_basis.get_scale()
	var palm: Vector3 = resident.visual.global_basis.x.normalized()*.070
	return portion.global_position+palm-Vector3.UP*minf(size.y*.46,.065)-resident.visual.global_basis.z.normalized()*minf(size.z*.36,.045)

func tick_fridge_reach(delta: float) -> void:
	var fixture: Node3D = home.editor.nodes.get(slot.get("key"))
	var portion := ingredient if is_instance_valid(ingredient) else food
	if fixture == null or not is_instance_valid(portion):
		finish(false)
		return
	resident.walk(Vector3.ZERO,delta)
	var toward := fixture.global_position-resident.global_position
	resident.visual.rotation.y = atan2(toward.x,toward.z)+.78
	fridge_reach = maxf(0.0,fridge_reach-delta)
	resident.visual_base.position.y = home.editor.walking_rise(resident.position)
	var elapsed := .92-fridge_reach
	var open := smoothstep(.12,.36,elapsed)*(1.0-smoothstep(.62,.82,elapsed))
	var door := fixture.get_node_or_null("FridgeDoor") as Node3D
	if door != null:
		door.rotation.y = -3.04*open
		var handle := door.find_child("Handle",true,false) as Node3D
		if handle != null:
			var touch := smoothstep(0.0,.12,elapsed)*(1.0-smoothstep(.82,.92,elapsed))
			var release := .78*smoothstep(.29,.38,elapsed)*(1.0-smoothstep(.57,.68,elapsed))
			pose_reaching_paw(resident.arms[0],handle.global_position,touch*(1.0-release),2.35)
	var pickup := smoothstep(.30,.71,elapsed)
	var grip: Vector3 = resident.visual.to_global(MEAL_CARRY_GRIP)
	portion.visible = elapsed > .19
	var shelf := Vector3(.12,.71,.23)
	if home.editor.pieces[slot.key][0] == Facilities.GLASS_DOOR_FRIDGE:
		shelf = Vector3(.12,.59,.19)
	portion.global_position = fixture.to_global(shelf).lerp(grip,pickup)
	pose_reaching_paw(resident.arms[1],portion_grip(portion),smoothstep(.04,.32,elapsed),2.2)

func pose_kitchen_transfer(elapsed: float) -> void:
	resident.visual_base.position.y = home.editor.walking_rise(resident.position)
	var grip: Vector3 = resident.visual.to_global(MEAL_CARRY_GRIP)
	var tray: Vector3 = kitchen.prop.global_position
	if is_instance_valid(ingredient):
		var place := smoothstep(.03,.62,elapsed)
		ingredient.global_position = grip.lerp(tray,place)+Vector3.UP*.08*sin(PI*place)
		pose_reaching_paw(resident.arms[1],portion_grip(ingredient),1.0,2.35)
		if place < 1.0:
			kitchen.prop.hide()
		else:
			ingredient.hide()
			ingredient.queue_free()
			ingredient = null
	if elapsed < Kitchen.SECONDS-.70: return
	if not is_instance_valid(food):
		food = Kitchen.bite(resident.visual,kitchen.kind)
	var take := smoothstep(Kitchen.SECONDS-.70,Kitchen.SECONDS-.08,elapsed)
	food.global_position = tray.lerp(grip,take)+Vector3.UP*.09*sin(PI*take)
	kitchen.prop.hide()
	pose_reaching_paw(resident.arms[1],portion_grip(food),1.0,2.35)

func set_home_plate(table_key: Vector4i, tile: Vector2i) -> void:
	var table: Node3D = home.editor.nodes[table_key]
	var edge: Vector3 = resident.position-home.editor.center(tile)
	edge.y = 0.0
	var spot: Vector3 = home.editor.center(tile) + edge.normalized()*.18
	spot.y = table.global_position.y + home.editor.surface_height(home.editor.pieces[table_key][0])
	home_plate = Node3D.new()
	home_plate.name = "HomeMealPlate"
	table.add_child(home_plate,true)
	home_plate_rest = table.to_local(spot)
	Art.disc(home_plate,Vector3.UP*.013,Vector3(.255,.026,.255),"e6d6be")
	Art.disc(home_plate,Vector3.UP*.026,Vector3(.205,.014,.205),"fff2db")
	food.reparent(home_plate)
	pose_home_meal(0.0)

func pose_home_meal(elapsed: float) -> void:
	var place := 1.0-smoothstep(0.0,.42,elapsed)
	home_plate.position = home_plate_rest
	home_plate.global_position = home_plate.global_position.lerp(resident.visual.to_global(Vector3(0,.57,.43)),place)
	var stagger := .34 if is_instance_valid(outing_partner) and resident.resident_id > outing_partner.resident_id else 0.0
	var bite := maxf(pow(maxf(0.0,sin(maxf(0.0,elapsed-.42-stagger)*6.5)),4.0),1.0-smoothstep(.23,.55,timer))
	pose_reaching_paw(resident.arms[0],home_plate.to_global(Vector3(-.10,.02,.0)),place,2.3)
	resident.arms[1].rotation.x = -.65-.28*place-.72*bite
	resident.head_joint.rotation.x += .12*place+.16*bite
	var serving := home_plate.to_global(Vector3.UP*(.034+food.scale.y*.5))
	food.global_position = serving.lerp(mouth_position(),bite)
	pose_reaching_paw(resident.arms[1],food.global_position,bite,2.3)
	food.visible = timer > .23

func pose_diner(type: String) -> void:
	if not food.visible:
		if food.has_meta("delivery_robot"):
			var robot: Node3D = food.get_meta("delivery_robot").get_ref()
			if is_instance_valid(robot):
				var look: Vector3 = resident.visual.to_local(robot.global_position)
				var glance := smoothstep(.05,.72,visit_seconds(type)-timer)
				resident.body.rotation.y = -.76*glance
				resident.head_joint.rotation.y = clampf(atan2(look.x,look.z),-1.0,-.55)*glance
		return
	var serving := food.get_node_or_null("Serving") as Node3D
	if serving == null: return
	var duration := visit_seconds(type)
	var elapsed := duration-timer
	if food.has_meta("delivery_start"):
		if not food.has_meta("received_at"): food.set_meta("received_at",timer)
		elapsed = float(food.get_meta("received_at"))-timer
	var rest: Vector3 = resident.visual.to_global(Vector3(.02,.55,.44))
	if type == Facilities.RESTAURANT or type == Facilities.SUSHI:
		var table: Node3D = home.editor.nodes.get(Vector4i(0,slot.face.x,slot.face.y,1))
		if is_instance_valid(table):
			var toward := Vector3(resident.position.x-table.global_position.x,0,resident.position.z-table.global_position.z).normalized()
			rest = table.global_position+toward*(.27 if type == Facilities.SUSHI else .17)
			var surface := table.get_node_or_null("DiningSurface") as MeshInstance3D
			if surface != null:
				rest.y = surface.to_global(Vector3.UP*surface.get_aabb().end.y).y+.027
			else:
				rest.y += .767
	var robot_tray := food.has_meta("delivery_robot")
	var place := smoothstep(.04,.82 if robot_tray else .47,elapsed)
	var start: Vector3 = food.get_meta("delivery_start") if food.has_meta("delivery_start") else resident.visual.to_global(Vector3(.12,.66,.40))
	if type == Facilities.SUSHI:
		rest += resident.visual.global_basis.x*.095*(1.0-smoothstep(.0,.32,timer))
	food.global_position = start.lerp(rest,place)
	if robot_tray:
		resident.body.rotation.y = -.76*(1.0-place)
		var side: Vector3 = resident.visual.global_basis.x.normalized()
		food.global_position -= side*(.59*sin(PI*place))
		food.global_position.y += .12*sin(PI*place)
	var receiving := 1.0-smoothstep(.82 if robot_tray else .44,.97 if robot_tray else .61,elapsed)
	pose_reaching_paw(resident.arms[0],food.global_position,receiving,2.35)
	var look_at_plate := 1.0-smoothstep(.22,.69,elapsed)
	if type == Facilities.RESTAURANT:
		var waiter: Node3D = home.restaurant_waiter(visit_id)
		if is_instance_valid(waiter):
			var direction: Vector3 = resident.visual.to_local(waiter.global_position)
			resident.head_joint.rotation.y += clampf(atan2(direction.x,direction.z),-.58,.58)*look_at_plate
		resident.head_joint.rotation.x += .19*sin(PI*place)
	elif type == Facilities.SUSHI:
		var direction: Vector3 = resident.visual.to_local(start)
		resident.head_joint.rotation.y += clampf(atan2(direction.x,direction.z),-.64,.64)*look_at_plate
		pose_reaching_paw(resident.arms[0],food.global_position,maxf(receiving,smoothstep(.05,.13,timer)*(1.0-smoothstep(.32,.44,timer))),2.3)
	var stagger := .28 if outing_partner != null and resident.resident_id > outing_partner.resident_id else 0.0
	var beat := fposmod(maxf(0.0,elapsed-.56-stagger),1.66)
	var bite := smoothstep(.18,.67,beat)*(1.0-smoothstep(.86,1.32,beat))
	var last := 1.0-smoothstep(.36,.88,timer)
	bite = maxf(bite,last)
	resident.head_joint.rotation.x += .13*bite
	var dish := food.global_position+Vector3.UP*.04
	serving.global_position = dish.lerp(mouth_position(),bite)
	serving.visible = timer > .30
	var grasp := smoothstep(0.0,.18,beat)*(1.0-smoothstep(1.32,1.61,beat))
	pose_reaching_paw(resident.arms[1],serving.global_position,maxf(grasp,last)*smoothstep(.05,.29,timer),2.3)
	var drink := food.get_node_or_null("Drink") as Node3D
	if drink != null:
		var sip := smoothstep(1.65,2.14,elapsed)*(1.0-smoothstep(2.48,2.95,elapsed))
		drink.rotation.x = -.50*sip
		var rim := drink.global_basis*Vector3(0,.063,-.026)
		drink.global_position = (food.global_position+resident.visual.basis.x*.14+Vector3.UP*.083).lerp(mouth_position()-rim,sip)
		var grip := smoothstep(1.40,1.65,elapsed)*(1.0-smoothstep(2.95,3.15,elapsed))
		if elapsed > .55: pose_reaching_paw(resident.arms[0],drink.global_position,grip,2.3)
		if sip > .12:
			serving.global_position = dish
			resident.arms[1].basis = Basis.from_euler(Vector3(-.48,0,0))

func pose_shared_pastry() -> void:
	var elapsed := visit_seconds(Facilities.PASTRIES)-timer
	var paired := is_instance_valid(outing_partner)
	var giver: bool = paired and resident.resident_id < outing_partner.resident_id
	var roll := food.get_node("Roll") as Node3D
	var end := food.get_node("TornEnd") as Node3D
	var rest: Vector3 = resident.visual.to_global(Vector3(.12,.68,.43))
	var piece: Vector3 = resident.visual.to_global(Vector3(-.18,.69,.44))
	if paired and elapsed < 1.54:
		var baker = resident if giver else outing_partner
		var friend = outing_partner if giver else resident
		var start: Vector3 = baker.visual.to_global(Vector3(.08,.70,.47))
		var finish_at: Vector3 = friend.visual.to_global(Vector3(.12,.68,.43))
		var toward := start.direction_to(finish_at)
		var split := smoothstep(.13,.55,elapsed)
		var offer := smoothstep(.46,1.51,elapsed)
		var shared := (start+toward*(.10+.14*split)).lerp(finish_at,offer)+Vector3.UP*.09*sin(PI*offer)
		if giver:
			rest = start.lerp(rest,smoothstep(1.26,1.54,elapsed))
			pose_reaching_paw(resident.arms[0],shared,1.0-smoothstep(.92,1.28,elapsed),2.4)
			pose_reaching_paw(resident.arms[1],rest,1.0,2.3)
		else:
			rest = shared
			pose_reaching_paw(resident.arms[1],shared,smoothstep(.54,1.12,elapsed),2.4)
	var tear := smoothstep(1.54,1.87,elapsed) if paired else smoothstep(.18,.68,elapsed)
	var bite_time := elapsed+(.12 if giver else 0.0)
	var first_bite := smoothstep(1.86,2.15,bite_time) if paired else smoothstep(.75,1.13,bite_time)
	var last_bite := smoothstep(2.83,3.55,bite_time)
	var mouth: Vector3 = mouth_position()+resident.visual.global_basis.z*.032
	roll.global_position = rest.lerp(mouth,last_bite)
	roll.scale = Vector3.ONE*lerpf(1.0,.60,smoothstep(2.55,3.45,elapsed))
	roll.visible = timer > .27
	var edge: Vector3 = rest+resident.visual.global_basis.x*.113
	end.global_position = edge.lerp(piece,tear).lerp(mouth,first_bite)
	end.visible = bite_time < (2.29 if paired else 1.30)
	if not paired or elapsed >= 1.54:
		pose_reaching_paw(resident.arms[0],end.global_position+resident.visual.global_basis*Vector3(-.025,-.036,0),tear*(1.0-smoothstep(2.18 if paired else 1.22,2.46 if paired else 1.55,elapsed)),2.4)
		pose_reaching_paw(resident.arms[1],roll.global_position+resident.visual.global_basis*Vector3(.025,-.033,0),smoothstep(.00,.16,elapsed)*smoothstep(.02,.27,timer),2.4)
	resident.head_joint.rotation.x += .09*(last_bite+sin(elapsed*22.0)*first_bite*.24)

func pose_movie_popcorn() -> void:
	var elapsed := visit_seconds(Facilities.MOVIE_NIGHT)-timer
	var turn := fposmod(elapsed+slot.index*1.55,3.10)
	var reach := smoothstep(.15,.75,turn)*(1.0-smoothstep(1.12,1.85,turn))
	var bite := smoothstep(.76,1.25,turn)*(1.0-smoothstep(1.39,1.83,turn))
	resident.head_joint.rotation.x += .10*bite
	food.position.x = lerpf(.17,-.06,smoothstep(1.55,1.92,turn)*(1.0-smoothstep(2.61,3.04,turn)))
	var partner = home.routines.get(outing_partner)
	var tub := food
	if partner != null and is_instance_valid(partner.food):
		tub = partner.food
	var source := tub.to_global(Vector3(0,.63,0))
	var kernel := food.get_node("SharedKernel") as Node3D
	kernel.global_position = source.lerp(mouth_position(),bite)
	kernel.visible = turn >= .67 and turn <= 1.34
	pose_reaching_paw(resident.arms[1],kernel.global_position,maxf(bite,reach),2.25)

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
	var table: Node3D = home.editor.nodes.get(slot.key)
	if not is_instance_valid(table):
		finish(false)
		return
	var tile: Vector3 = home.editor.center(slot.face)
	var toward_seat := Vector3(resident.position.x-tile.x,0,resident.position.z-tile.z).normalized()
	var edge := tile+toward_seat*.16
	edge.y = table.global_position.y+home.editor.surface_height(home.editor.pieces[slot.key][0])
	var across: Vector3 = resident.visual.global_basis.x.normalized()
	var set_down := smoothstep(0.0,.43,elapsed)
	var cup_rest: Vector3 = food.to_global(Vector3(.19,.73,.49)).lerp(edge+across*.105+Vector3.UP*.068,set_down)
	var cake_rest: Vector3 = food.to_global(Vector3(-.19,.72,.49)).lerp(edge-across*.105+Vector3.UP*.05,set_down)
	if cake != null:
		var chewing := clampf((elapsed-2.55)/2.8,0.0,1.0)
		bite = maxf(pow(maxf(0.0,sin(chewing*TAU*1.5)),2.0),smoothstep(.81,.97,chewing)) if chewing < .98 else 0.0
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
	cup.global_position = cup_rest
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
	# Aim from the final head pose so a page glance or a nod moves the contact too.
	if sip > .001:
		var rim := cup.global_basis*Vector3(0,.071,-.045)
		cup.global_position = cup_rest.lerp(mouth_position()-rim,sip)
		pose_reaching_paw(resident.arms[1],cup.to_global(Vector3(.095,0,0)),smoothstep(.0,.35,sip),2.35)
	if cake != null:
		cake.global_position = cake_rest.lerp(mouth_position(),bite)
		if bite > .001: pose_reaching_paw(resident.arms[0],cake.global_position,smoothstep(.0,.40,bite),2.35)
	if paper != null and pause > .20:
		pose_reaching_paw(resident.arms[0],paper.to_global(Vector3(-.23,-.08,-.012)),smoothstep(.20,.95,pause),2.2)
		pose_reaching_paw(resident.arms[1],paper.to_global(Vector3(.23,-.08,-.012)),smoothstep(.20,.95,pause),2.2)
	if first and elapsed >= 2.2 and not home.cafe_spills.has(slot.key):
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
			if (laundry_collected or laundry_step == LaundryStep.DRY) and not is_instance_valid(food):
				food = HomeArt.basket_clothes(resident.visual,HELD_CLOTHES)
			elif laundry_step == LaundryStep.STORE and not is_instance_valid(food):
				food = HomeArt.folded_clothes(resident.visual,HELD_CLOTHES)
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
				if not is_instance_valid(food):
					food = HomeArt.folded_clothes(resident.visual,HELD_CLOTHES)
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
	elif laundry_step == LaundryStep.FOLD:
		var tile: Vector2i = slot.at
		for step: Vector2i in home.editor.STEPS:
			var front := tile+step
			if not home.editor.occupied_cells.has(front) and residence_room().cells.has(front) and home.graph.edge(tile,front).is_empty():
				var toward: Vector3 = home.editor.center(front)-resident.position
				resident.visual.rotation.y = atan2(toward.x,toward.z)
				break
	elif laundry_step == LaundryStep.STORE and not slot.has("key"):
		message = "Setting folded clothes on the floor"
		var toward: Vector3 = home.laundry_pile_position(slot.at)-resident.position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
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
		pose_reaching_paw(arm,center+edge,amount,2.45)

func pose_laundry_machine(delta: float) -> void:
	var machine: Node3D = home.editor.nodes[slot.key]
	var drum := machine.get_node("LaundryDrum") as Node3D
	var door := machine.get_node("LaundryDoor") as Node3D
	var elapsed: float = LAUNDRY_TIMES[laundry_step]-timer+delta
	var loading := smoothstep(.16,.54,elapsed)
	var unloading := 1.0-smoothstep(.12,.54,timer)
	var opening := smoothstep(.0,.18,elapsed)*(1.0-smoothstep(.54,.78,elapsed))
	opening += (1.0-smoothstep(.53,.77,timer))*smoothstep(.0,.15,timer)
	door.rotation.y = -2.3*opening
	if not is_instance_valid(food):
		food = HomeArt.basket_clothes(resident.visual,HELD_CLOTHES)
	food.visible = elapsed < .55 or timer < .54
	var inside: Vector3 = resident.visual.to_local(drum.global_position)
	food.position = HELD_CLOTHES.lerp(inside,loading*(1.0-unloading))
	food.scale = Vector3.ONE*lerpf(1.0,.65,loading*(1.0-unloading))
	if food.visible:
		reach_for_clothes(food.global_position)
		resident.head_joint.rotation.x += .14*opening
	if elapsed >= .55 and laundry_step == LaundryStep.WASH:
		message = LAUNDRY_WORK[LaundryStep.WASH]
	if opening < .02 and not food.visible:
		drum.rotation.z += delta*(8.0 if laundry_step == LaundryStep.WASH else 4.0)
	elif opening > .0:
		var handle := door.get_node("Handle") as Node3D
		pose_reaching_paw(resident.arms[0],handle.global_position,sin(PI*opening),2.4)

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
		var side := signf(arm.position.x)
		if held_shirt.visible:
			pose_reaching_paw(arm,held_shirt.to_global(Vector3(side*.095,.07,0)),1.0,2.45)
		elif food.visible:
			pose_reaching_paw(arm,food.to_global(Vector3(side*.12,.06,0)),1.0,2.45)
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
	var offset := Vector3(0,-.41,-.035)
	var angle := tub.rotation.y
	var start: Vector3 = resident.visual.global_position
	var facing: float = resident.visual.global_rotation.y
	if spa:
		var seat: Vector3 = HomeArt.SPA_SEATS[bath_seat]
		offset = seat*1.13 + Vector3.DOWN*.33
		angle += atan2(-seat.x,-seat.z)
	resident.visual.rotation.y = angle
	resident.visual.position = tub.position - resident.position + tub.basis*offset
	bath_fixture = tub
	bath_water = tub.get_node("WaterSurface" if spa else "Basin/WaterSurface")
	step_over_bath_rim(start,facing)
	var focus := tub.global_position+Vector3.UP*.74
	var best := -INF
	for a: float in [.69,-.69,1.16,-1.16,1.77,-1.77,2.55,-2.55]:
		var direction := Vector3(sin(a),0,cos(a)).rotated(Vector3.UP,angle)
		var radius := 1.86 if spa else 1.45
		var camera_arm := direction*radius+Vector3.UP*.90
		var clearance: float = home.editor.play_camera_wall_limit(focus,focus+camera_arm,tub.position.y)
		var score := minf(radius,clearance)-absf(a-(.69 if spa else 1.16))*.065
		if score > best:
			best = score
			bath_camera_offset = tub.global_basis.inverse()*(direction*clampf(clearance-.08,.55,radius)+Vector3.UP*(.90 if spa else .41))
	bath_steam = HomeArt.start_bath_steam(tub,bath_seat if spa else -1)

func step_over_bath_rim(start: Vector3, facing: float) -> void:
	resident.transition_from(start,facing,.77)
	bath_step = resident.perch_transition
	var offset: Vector3 = resident.seat_motion.position
	var rise := .74 if home.editor.pieces.get(slot.get("key"),[""])[0] == Facilities.SPA_TUB else .64
	bath_step.tween_method(func(t: float):
		var weight := smoothstep(.13,.81,t)
		resident.seat_motion.position = offset*(1.0-weight)+Vector3.UP*rise*sin(PI*t)
		resident.legs[0].rotation.x = -.91*sin(PI*clampf(t/.64,0,1))
		resident.legs[1].rotation.x = -.82*sin(PI*clampf((t-.31)/.69,0,1)),0.0,1.0,.77)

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

func bed_meal_preference(target: Dictionary) -> int:
	var bed: Node3D = home.editor.nodes[target.key]
	var outward: Vector3 = (home.editor.center(target.at)-home.editor.center(target.face)).normalized()
	var along := outward.dot(bed.basis.z.normalized())
	var preference := 2 if absf(along) < .5 else (1 if along > 0.0 else 0)
	return preference + (4 if target.id == bed_id else 0)

func carry_meal_to_seat() -> bool:
	var carrying := not carried_meal.is_empty()
	var room = residence_room() if carrying else home.graph.fixture_rooms.get(slot.key)
	if room != null:
		for kind: String in home.Routes.MEAL_TABLES + ([] if carrying else ["Bed"]):
			var seats: Array = room.service_slots.get(kind,[])
			if kind == "Bed":
				seats = seats.duplicate()
				seats.sort_custom(func(a,b): return bed_meal_preference(a) > bed_meal_preference(b))
			for target: Dictionary in seats:
				if target.at == slot.get("at") and kind != "Bed" and not target.has("chair"):
					continue
				if can_use_meal_seat(target,kind == "Bed") and route_to(home.editor.center(target.at),
						"Taking food to the bed" if kind == "Bed" else "Taking food to the table"):
					meal_seat = target
					return true
	if carrying:
		return false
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

func use_nearby(action: String, target: Dictionary, player_toy := false) -> void:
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
	manual_toy = player_toy
	begin_use()

func take_seat(node: Node3D, at: Vector3, angle: float, label: String) -> void:
	clear_farm_task()
	clear_store_restock()
	manual_seat = node
	at_chat_spot = false
	resident.perch(at,angle)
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
	var press := smoothstep(.51,.64,elapsed)*(1.0-smoothstep(4.26,4.44,elapsed))
	var lean := smoothstep(.55,1.12,elapsed)*(1.0-smoothstep(3.98,4.43,elapsed))
	var sip := pow(maxf(0.0,sin((elapsed-.95)*8.0)),2.0)*lean
	var fixture := food.get_parent_node_3d()
	var button: Node3D = fixture.get_node("WaterButton")
	button.position = FacilityArt.FOUNTAIN_BUTTON-Vector3.BACK*.018*press
	resident.visual.position = resident.visual.basis.z.normalized()*.045*lean
	resident.visual.position.y = (.085 if resident.is_child else .035)*lean
	resident.body.rotation.x = (-.12 if resident.is_child else .035)*lean
	resident.head_joint.rotation.x = (-.23 if resident.is_child else .16)*lean+.035*sip
	Resident.pose_reaching_paw(resident.arms[0],button.to_global(Vector3.BACK*.015),reach,2.35)
	var landing := FacilityArt.FOUNTAIN_LANDING.lerp(fixture.to_local(mouth_position()),lean)
	for drop: Node3D in food.get_children():
		var progress := fposmod(elapsed*2.3-float(drop.get_index())/food.get_child_count(),1.0)
		drop.visible = press > .08
		drop.position = FacilityArt.FOUNTAIN_SPOUT.lerp(landing,progress) + Vector3.UP*(.22*sin(PI*progress)*press)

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

	var duration := visit_seconds(Facilities.PLAYGROUND)
	var step_off := smoothstep(duration-.52,duration-.06,elapsed)
	var aboard := smoothstep(0.0,.42,elapsed)*(1.0-step_off)
	var stepping := item in ["Swings","Capybara spring rider","Merry-go-round","Seesaw"]
	if stepping:
		var seat := resident.position
		resident.position = resident.sit_anchor.lerp(seat,aboard)+Vector3.UP*.10*sin(PI*aboard)
	if item == "Flying fox":
		var mount := smoothstep(0.0,.68,elapsed)
		var drop := smoothstep(duration-.55,duration-.07,elapsed)
		resident.position = resident.sit_anchor.lerp(resident.position,mount).lerp(fox_landing,drop)
		if elapsed >= duration-.06:
			resident.sit_anchor = fox_landing
	var settle := smoothstep(0.0,.36,elapsed)*(1.0-smoothstep(duration-.42,duration,elapsed))
	if item == "Flying fox":
		settle = smoothstep(.22,.65,elapsed)*(1.0-smoothstep(duration-.61,duration-.44,elapsed))
	match item:
		"Slide":
			var climb := 1.0-smoothstep(.95,1.30,elapsed)
			for i in 2:
				var step := sin(elapsed*14.0+i*PI)*climb
				resident.legs[i].rotation.x = -.70-.49*step
				resident.arms[i].rotation.x = -.40-.75*maxf(0.0,step)
			resident.body.rotation.x = .22*climb-.15*(1.0-climb)*settle
		"Swings","Seesaw":
			var pump := sin(elapsed*4.8)*(side if item == "Seesaw" else 1.0)
			for i in 2:
				resident.legs[i].rotation.x = (-.86+.57*pump)*settle
				resident.arms[i].rotation.x = (-1.24 if item == "Swings" else -.87)*settle
			resident.body.rotation.x = .23*pump*settle
		"Flying fox":
			for arm: Node3D in resident.arms: arm.rotation.x = -2.55*settle
			for leg: Node3D in resident.legs: leg.rotation.x = -.65*settle
		"Merry-go-round","Capybara spring rider","Sandpit":
			for i in 2:
				resident.arms[i].rotation.x = (-.95+.13*sin(elapsed*3.0+i*PI))*settle
			resident.body.rotation.z = .13*sin(elapsed*2.6)*settle
	for i in 2:
		var hand := -1.0 if i == 0 else 1.0
		var support: Node3D
		var grip := Vector3.ZERO
		match item:
			"Swings":
				support = equipment.get_node("Swing" if side < 0 else "SecondSwing")
				grip = Vector3(hand*Playground.SWING_ROPE_X,-.77,0)
			"Seesaw":
				support = equipment.get_node("Board")
				grip = Vector3(side*.36,.29,side*hand*.08)
			"Flying fox":
				support = equipment.get_node("Trolley")
				grip = Vector3(hand*.13,-.08,.04)
			"Capybara spring rider":
				support = equipment.get_node("SpringRider")
				grip = Vector3(hand*.22,.48,.26)
			"Merry-go-round":
				support = equipment.get_node("Roundabout")
				grip = Vector3(side*.42+side*hand*.13,.62,side*.21)
			"Sandpit":
				support = equipment.get_node("Truck")
				grip = Vector3(hand*.17,.78+.032*sin(elapsed*4.0)*hand,.31)
		if support != null:
			pose_reaching_paw(resident.arms[i],support.to_global(grip),settle,2.35)
		if stepping:
			var stride := hand*.48*sin(PI*aboard)
			resident.legs[i].rotation.x = lerpf(stride,resident.legs[i].rotation.x,aboard)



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
	release_visit_booth()
	visit_outfit = ""
	resident.wear_scenario("")
	if collecting_ticket and is_instance_valid(food) and food.name == &"CinemaTicket":
		var attendant: CharacterBody3D = home.serving_worker(visit_id)
		if attendant != null: attendant.arms[0].basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
		resident.arms[1].basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
	if is_instance_valid(food) and (food.has_node("Serving") or food.name == &"CafeRefreshments"):
		resident.body.rotation.y = 0.0
		for paw: Node3D in resident.arms:
			paw.basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
	if is_instance_valid(food) and food.has_meta("belt_plate"):
		var original: Node3D = food.get_meta("belt_plate").get_ref()
		if is_instance_valid(original):
			original.remove_meta("claimed_by")
			home.editor.update_sushi_plate_visibility(original)
	if is_instance_valid(food) and food.has_meta("picked_crop"):
		var crop: MeshInstance3D = instance_from_id(food.get_meta("picked_crop")) as MeshInstance3D
		if is_instance_valid(crop): crop.show()
	if slot.get("activity") == "Prize counter" and is_instance_valid(food):
		var counter: Node3D = home.editor.nodes.get(slot.get("key"))
		if is_instance_valid(counter) and counter.has_node("DisplayPrize"):
			counter.get_node("DisplayPrize").show()
		resident.arms[1].basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
	if slot.get("activity") == "Bookshelf":
		var shelf: Node3D = home.editor.nodes.get(slot.get("key"))
		if is_instance_valid(shelf):
			var spine := shelf.get_node_or_null("LendingBook") as Node3D
			if spine != null: spine.show()
	if is_instance_valid(stand_bag):
		var operator: CharacterBody3D = home.serving_worker(stand_visit) if home.stands.has(stand_visit) else null
		if operator != null:
			for arm: Node3D in operator.arms: arm.basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
		stand_bag.queue_free()
		stand_bag = null
	var leaving_bath := bath_seat >= 0
	var leaving_rest: bool = leaving_bath or is_equal_approx(resident.visual.rotation.x,-PI/2)
	var rest_start: Vector3
	var rest_yaw: float
	var recline_start: float
	if leaving_rest:
		rest_start = resident.visual.global_position
		rest_yaw = resident.visual.rotation.y
		recline_start = resident.visual.rotation.x+resident.body.rotation.x
	if fridge_reach > 0.0 or (not queue.is_empty() and queue[0] == DROP_ORANGES):
		var fixture: Node3D = home.editor.nodes.get(slot.get("key"))
		if fixture != null and fixture.has_node("FridgeDoor"):
			fixture.get_node("FridgeDoor").rotation.y = 0.0
	fridge_reach = 0.0
	if is_instance_valid(ingredient):
		ingredient.queue_free()
	ingredient = null
	manual_slime = false
	if slime_shift != null:
		slime_shift.clear_props()
		slime_shift = null
	if is_instance_valid(slime_session):
		slime_session.cleanup()
		for arm: Node3D in resident.arms:
			arm.basis = Basis.IDENTITY
	slime_session = null
	if is_instance_valid(playing_toy) or manual_toy:
		reset_toy_pose()
	manual_toy = false
	toy_used = false
	playing_toy = null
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
	if is_instance_valid(picnic_serving): picnic_serving.queue_free()
	picnic_serving = null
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
		var machine: Node3D = home.editor.nodes.get(slot.get("key"))
		if machine != null and machine.has_node("LaundryDoor"):
			machine.get_node("LaundryDoor").rotation.y = 0.0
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
		resident.arms[1].basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
	if visit_id == Facilities.DRINK_WATER:
		resident.body.rotation.x = 0.0
		resident.head_joint.rotation.x = 0.0
		resident.visual.position = Vector3.ZERO
		resident.arms[0].basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
		if is_instance_valid(food):
			var button := food.get_parent_node_3d().get_node_or_null("WaterButton") as Node3D
			if button != null: button.position = FacilityArt.FOUNTAIN_BUTTON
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
		resident.body.rotation = Vector3.ZERO
		for arm: Node3D in resident.arms:
			arm.basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
	if exam != null:
		exam.stop()
		exam = null
	if skin_care != null:
		if home.routines.has(skin_care.artist): home.routines[skin_care.artist].salon_treatment = null
		skin_care.stop()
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
	if leaving_rest or not meal_seat.is_empty() or is_instance_valid(food):
		for paw: Node3D in resident.arms:
			paw.basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
	meal_seat = {}
	timer = 0.0
	direct_fixture = null
	direct_only = false
	if not using_fridge.is_empty():
		if home.fridge_users.get(using_fridge) == resident:
			home.fridge_users.erase(using_fridge)
		using_fridge = ""
	if is_instance_valid(food):
		if slot.has("key") and home.editor.nodes.has(slot.key):
			var leaf = home.editor.nodes[slot.key].get_node_or_null("WateredLeaf")
			if leaf != null: leaf.rotation.z = 0.0
		if food.name == &"BobaCup":
			resident.arms[1].basis = Basis.IDENTITY
		if food.name == &"WateringProp":
			resident.arms[1].basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
			resident.head_joint.rotation.x = 0.0
		food.hide()
		food.queue_free()
	food = null
	if is_instance_valid(home_plate):
		home_plate.hide()
		home_plate.queue_free()
	home_plate = null
	takeaway_bite = null
	if not queue.is_empty() and queue[0] == TAKEAWAY:
		slot = {}
	resident.visual.rotation.x = 0.0
	if not resident.leaving_cinema_chair:
		resident.visual.position = Vector3.ZERO
	if leaving_rest:
		resident.body.rotation = Vector3.ZERO
		if leaving_bath and is_instance_valid(bath_fixture):
			step_over_bath_rim(rest_start,rest_yaw)
		elif not leaving_bath and is_instance_valid(sleep_bed) and sleep_bed.is_inside_tree():
			transfer_to_bed(rest_start,rest_yaw,true,recline_start)
		else:
			resident.transition_from(rest_start,rest_yaw,.48)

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
	if not using_fridge.is_empty():
		var portion := ingredient if is_instance_valid(ingredient) else food
		if is_instance_valid(portion):
			pose_reaching_paw(resident.arms[1],portion_grip(portion),1.0,2.2)
	if is_instance_valid(cinema_refreshments):
		resident.arms[0].rotation.x = -.85
	home.record_walk(previous,resident.position)
	if night_phase == 0 and work_id.is_empty() and not queue.is_empty() and queue[0] == TAKEAWAY and is_instance_valid(food):
		hold_takeaway_bag()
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

func tick_found_item(delta: float, steering: bool) -> bool:
	if home.crime.is_empty() or home.crime.has("owner") or being_carried:
		return false
	var id: String = home.crime.id
	if home.crime.get("finder","") != resident.resident_id:
		if home.crime.has("finder") or home.editor.cell_at(resident.position) != home.crime.cell:
			return false
		if not can_chat_in_place() or resident in home.workplace_staff(id) or resident.sitting or timer > 0 or not work_id.is_empty() or not visit_id.is_empty():
			return false
		home.crime.finder = resident.resident_id
		home.crime_status = resident.resident_name + " found " + home.crime.kind
		waypoints.clear()
		home.save_state()
	if steering or not home.facility_ready(id):
		return false
	var desk: Vector3 = home.service_target(id)
	if near_dispatch_desk(id,desk):
		resident.walk(Vector3.ZERO,delta)
		message = "Handing in " + home.crime.kind
		return true
	if waypoints.is_empty() or waypoints.back() != desk:
		if not route_to(desk,"Taking the item to the police station"):
			return false
	walk_route(delta)
	return true

func near_dispatch_desk(id: String, desk: Vector3) -> bool:
	return resident.position.distance_to(desk) < .72 and home.location_at(resident.position) == home.graph.structure_rooms.get(id)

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
	if is_instance_valid(salon_treatment) and home.facility_type(job) == Facilities.MAKEUP:
		message = "Applying makeup"
		return true
	var skincare_customer = home.skincare_customer(job)
	if skincare_customer != null and skincare_customer.skincare_visit != null and skincare_customer.skincare_visit.attendant == resident:
		message = "Applying skincare"
		return true
	var is_stand: bool = home.stands.has(job)
	var venue: String = home.stands[job].name if is_stand else home.facility_type(job)
	if venue in ["Grocery stand","Fast food cart"]:
		var line: Array = home.counter_lines.get(home.stands[job].key,[])
		if not line.is_empty() and is_instance_valid(line[0].stand_bag):
			return true
	if venue == Facilities.BOBA_CART and home.boba_customer(resident) != null:
		return true # The customer's order poses both residents together.
	var serving_tables: bool = home.restaurant_waiter(job) == resident
	if investigating and home.crime.has("owner") and home.crime.get("officer") != resident.resident_id:
		home.crime.officer = resident.resident_id
		home.save_state()
	var contact: CharacterBody3D = home.case_contact() if investigating else null
	var target: Vector3 = home.case_target(contact) if investigating else home.service_target(job)
	if not station.is_empty():
		target = station.target
	var listener = home.story_listener(job) if venue == Facilities.LIBRARY else null
	if listener != null and not waypoints.is_empty() and waypoints.back() != target:
		waypoints.clear()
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
			message = "Waiting at the dispatch desk"
			var finder: CharacterBody3D = home.residents_by_id.get(home.crime.get("finder",""))
			if finder != null and home.routines[finder].near_dispatch_desk(job,target):
				var toward := finder.position-resident.position
				resident.visual.rotation.y = atan2(toward.x,toward.z)
				message = "Taking the item from " + finder.resident_name
				investigation_time += delta
				if investigation_time >= .7:
					waypoints.clear()
					investigation_time = 0.0
					home.investigate_case(resident)
					home.routines[finder].plan()
			else:
				investigation_time = 0.0
		else:
			var duty: Dictionary = home.duty_slot(job) if station.is_empty() and not is_stand else station
			var face: Vector3 = home.editor.nodes[home.stands[job].key].position if is_stand else home.editor.center(duty.face)
			var toward := face-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			message = "Serving drinks at the table" if serving_tables else "Serving customers · " + venue
			if venue == Facilities.CINEMA:
				var line: Array = home.counter_lines.get(duty.key,[])
				if not line.is_empty() and line.front().collecting_ticket and is_instance_valid(line.front().food):
					var guest = line.front()
					if guest.food.name == &"CinemaTicket":
						var progress: float = 1.0-guest.timer/.78
						resident.visual_base.position.y = home.editor.walking_rise(resident.position)
						pose_reaching_paw(resident.arms[0],guest.food.to_global(Vector3(-.14,-.09,-.056)),1.0-smoothstep(.61,.94,progress),2.35)
			if shopper != null:
				if shopper.fitting.stage < ClothesVisit.Stage.TO_REGISTER:
					ClothesVisit.face(resident,home.editor.center(shopper.fitting.layout.mirror.at))
				resident.visual_base.position.y = home.editor.walking_rise(resident.position)
				fitting_compliment = shopper.fitting.staff_pose(resident)
				if shopper.fitting.stage == ClothesVisit.Stage.PACKING:
					message = "Packing the new outfit"
			if venue == Facilities.LIBRARY:
				if listener != null and listener.timer > 0.0:
					if not is_instance_valid(food): food = Gestures.book(resident.visual)
					var child: Vector3 = listener.resident.position
					var facing: Vector3 = child-resident.position
					resident.visual.rotation.y = atan2(facing.x,facing.z)
					food.show()
					message = "Reading a story"
					var beat := fposmod(FACILITY_SECONDS-listener.timer,2.4)
					var turn := smoothstep(.62,1.28,beat)*(1.0-smoothstep(1.88,2.36,beat))
					var hand: Vector3 = resident.visual.to_global(Vector3(0,.69,.44))
					var across: Vector3 = resident.visual.global_basis.x.normalized()
					var show_side := 1.0
					if home.editor.play_camera_wall_limit(hand,hand+across,resident.position.y) < home.editor.play_camera_wall_limit(hand,hand-across,resident.position.y)-.12:
						show_side = -1.0
					food.scale = Vector3.ONE*1.66
					food.position = Vector3(.27*show_side,.69,.50)
					food.rotation = Vector3(.82,.40*show_side,0)
					food.get_node("Cover").rotation.z = .10
					var page: Node3D = food.get_node("Page")
					page.rotation.z = .08+2.91*turn
					pose_reaching_paw(resident.arms[0],food.to_global(Vector3(-.12,.03,.06)),1.0,2.2)
					pose_reaching_paw(resident.arms[1],page.to_global(Vector3(.135,.01,.065)),1.0,2.2)
				elif is_instance_valid(food): food.hide()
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
	if investigating and contact != null and not waypoints.is_empty():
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
			resident.perch(bed.position + bed.basis.z*.78 + Vector3.UP*(.43+Facilities.bunk_rise(slot.id)),bed.rotation.y)
			message = "Using an iPad in bed"
			food = Art.box(resident.visual,Vector3(0,.55,.37),Vector3(.29,.024,.21),"343f58")
			food.rotation.x = -.53
			Art.box(food,Vector3(0,.53,0),Vector3(.86,.12,.83),"9edcdf")
	if overnight:
		if sleep_step == null or not sleep_step.is_running():
			resident.body.rotation.x = .018*sin(home.game_time*3.5)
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
	if is_instance_valid(slime_session):
		if home.editor.nodes.get(slot.get("key")) != slime_session.get_parent() or (slime_session.manual and not home.is_player_controlled(resident)):
			finish(false)
			return
		if slime_shift != null and slime_shift.tick(self,delta): return
		resident.walk(Vector3.ZERO,delta)
		slime_session.tick(delta)
		message = slime_session.activity
		if slime_session.step == SlimeSession.Step.DONE and (slime_shift == null or slime_shift.stage == slime_shift.Stage.FINISHED):
			if slime_session.keep and (slime_shift == null or not slime_shift.stored):
				home.leisure.slimes.collect(resident,slime_session.recipe)
			finish(true)
		return
	if slot.get("activity") == Facilities.SLIME_BENCH and timer > 0 and not queue.is_empty():
		finish(false)
		return
	if not slime_delivery.is_empty():
		if not queue.is_empty() or home.is_player_controlled(resident) or not manual.is_zero_approx():
			slime_delivery = {}
		elif not walk_route(delta):
			var destination := slime_delivery
			slime_delivery = {}
			home.leisure.slimes.place(self,destination.key,destination.at)
			return
		else:
			return
	if not queue.is_empty() and queue[0] == WATER_PLANTER and home.is_raining():
		finish(false)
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
		if boba_remaining <= 0.0:
			if manual.length_squared() > .01:
				message = "Carrying the empty cup"
				resident.walk(manual,delta)
				pose_boba()
			else:
				if message == "Carrying the empty cup":
					plan_boba_disposal()
				tick_boba_disposal(delta)
			return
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
			plan_boba_disposal()
		return
	if direct_fixture == null and tick_found_item(delta,manual.length_squared() > .01):
		return
	if manual.length_squared() > .01:
		if manual_toy:
			if toy_contact:
				reset_toy_pose()
			resident.walk(manual,delta)
			roll_trolley(delta)
			return
		clear_farm_task()
		if is_instance_valid(boba_order):
			finish(false)
		if not queue.is_empty() and queue[0] in [POTTERY_DELIVERY,WATER_PLANTER,WATCH_GARDEN,WATCH_SUNSET,Toys.PLAY]:
			finish(false)
		var visit_type: String = home.facility_type(visit_id)
		if fitting != null or not changing_booth.is_empty() or outing_partner != null or (resident.sitting and visit_type == Facilities.CINEMA) \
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
	if fridge_reach > 0.0:
		tick_fridge_reach(delta)
		return
	if slot.has("sunset"):
		if fposmod(home.game_time/home.HOUR,24.0) >= TownSky.SUNSET_LEAVE_HOUR or timer > 0.0:
			tick_sunset(delta)
		elif not walk_route(delta):
			begin_use()
		return
	if nearby_chat:
		var speaker = home.routines[chat_partner] if chat_tone.is_empty() else self
		# Animate in place so a conversation can interrupt an approach or seated activity.
		var anchor: Vector3 = resident.visual.position
		resident.animate_walk(false,delta)
		if timer > 0.0: resident.visual.position = anchor
		Gestures.conversation(self,speaker.chat_tone,speaker != self,ACTIVITY_SECONDS["Chat"]-speaker.chat_remaining)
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
	if not changing_booth.is_empty():
		tick_visit_change(delta)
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
		if queue[0] == "Eat" and resident.sitting and is_instance_valid(resident.bunk_ladder) and resident.perch_transition.is_running():
			return
		if collecting_ticket and is_instance_valid(food):
			resident.walk(Vector3.ZERO,delta)
			timer = maxf(0.0,timer-delta)
			pose_ticket_handoff(1.0-timer/.78)
			if timer == 0.0:
				leave_ticket_counter()
			return
		if is_instance_valid(stand_bag):
			resident.walk(Vector3.ZERO,delta)
			timer = maxf(0.0,timer-delta)
			pose_counter_bag(1.0-timer/PACK_BAG_SECONDS)
			if timer == 0.0:
				var operator: CharacterBody3D = home.serving_worker(stand_visit)
				if operator != null:
					for arm: Node3D in operator.arms: arm.basis = Basis.from_euler(Vector3(Resident.REST_ARM_PITCH,0,0))
				if operator == null:
					finish(false)
				elif home.stands[stand_visit].name == "Fast food cart":
					takeaway_bench_id = ""
					queue[0] = TAKEAWAY
					plan()
					home.save_in = 0.0
				else:
					var bag := stand_bag
					stand_bag = null
					carry_purchased_bag(bag,Vector3.ZERO)
					finish(true)
			return
		if queue[0] == Toys.PLAY:
			if not is_instance_valid(playing_toy):
				finish(false)
				return
			resident.walk(Vector3.ZERO,delta)
			if manual_toy:
				if not toy_contact and not find_toy_contact():
					return
				toy_elapsed += delta
				var pull := toy_pull if toy_keys.is_zero_approx() else toy_keys
				toy_used = toy_used or pull.length_squared() > .025
				toy_shape = toy_shape.lerp(pull,1.0-exp(-delta*(10.0 if pull.is_zero_approx() else 22.0)))
				var mix := playing_toy.get_node_or_null("MixIns") as Node3D
				if mix != null:
					mix.rotate_y(toy_shape.x*delta*3.0)
				pose_toy(toy_elapsed)
				return
			timer -= delta
			pose_toy(Toys.SECONDS-timer)
			if timer <= 0.0:
				finish(true)
			return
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
		if shopping_step in [0,3] and checkout_plot >= 0 and has_trolley() and slot.has("key"):
			var bay: Node3D = home.editor.nodes.get(slot.key)
			if is_instance_valid(bay):
				resident.walk(Vector3.ZERO,delta)
				pose_trolley_at_bay(trolley,bay,shopping_step == 3,1.0-timer)
				var purchase := trolley.get_node_or_null("CheckoutBag") as Node3D
				if shopping_step == 3 and purchase != null:
					var lift := smoothstep(.18,.72,1.0-timer)
					var handle := Vector3(0,.194,.05)
					var origin := trolley.to_global(Vector3(0,.29,.07))
					var held: Vector3 = resident.visual.to_global(Vector3(.37,.55,.33))
					purchase.global_basis = resident.visual.global_basis
					purchase.global_position = origin.lerp(held-purchase.global_basis*handle,lift)+Vector3.UP*.10*sin(PI*lift)
					pose_reaching_paw(resident.arms[1],purchase.to_global(handle),smoothstep(.07,.32,1.0-timer),2.4)
		if shopping_step == 2 and has_trolley() and trolley_basket.get_child_count() > 0 and checkout_plot >= 0:
			resident.visual_base.position.y = home.editor.walking_rise(resident.position)
			var scan := trolley_basket.get_child(0) as Node3D
			var progress := 1.0-timer
			var register: Node3D = home.editor.nodes[slot.key]
			var scanner: Vector3 = register.to_global(Vector3(-.18,.73,.06))
			var counter: Vector3 = register.to_global(Vector3(-.18,.81,-.18))
			var basket := trolley.to_global(Vector3(0,.29,.07))
			var pass_over := smoothstep(.0,.34,progress)
			var pack := smoothstep(.36,.59,progress)
			var take := smoothstep(.60,.96,progress)
			scan.global_position = basket.lerp(scanner,pass_over)+Vector3.UP*.11*sin(PI*pass_over)
			scan.global_position = scan.global_position.lerp(counter,pack)+Vector3.UP*.11*sin(PI*pack)
			pose_reaching_paw(resident.arms[1],scan.global_position+resident.visual.global_basis*Vector3(.05,-.025,-.035),1.0-smoothstep(.51,.62,progress),2.4)
			var bag := trolley.get_node_or_null("CheckoutBag") as Node3D
			if bag == null:
				bag = ClothesVisit.shopping_bag(trolley,Vector3.ZERO)
				bag.name = "CheckoutBag"
			bag.global_position = counter.lerp(basket,take)+Vector3.UP*.11*sin(PI*take)
			if progress >= .59: trolley_basket.hide()
			var handle := bag.to_global(Vector3(0,.194,.05))
			if progress >= .54:
				pose_reaching_paw(resident.arms[1],handle,smoothstep(.54,.72,progress),2.4)
			var cashier: CharacterBody3D = home.serving_worker(service_call,slot.get("key")) if not service_call.is_empty() else null
			if cashier != null:
				pose_reaching_paw(cashier.arms[0],handle,1.0-smoothstep(.70,.89,progress),2.4)
		if is_instance_valid(grocery_pickup):
			animate_grocery_pickup(delta,1.0-timer)
		var exercising: bool = queue[0] == "Exercise"
		var crafting: bool = slot.get("activity") in ["Two-player cabinet","Claw machine",Facilities.MANDARIN_ROLL]
		if not visit_id.is_empty() or exercising or resident.sitting or queue[0] in ["Chat",STORE_SKINCARE]:
			resident.walk(Vector3.ZERO,delta)
		if not clinic_scale.is_empty():
			resident.visual.position.y = .04
			resident.head_joint.rotation.x += .24
		if queue[0] == "Chat" and chat_bench == null and chat_partner != null:
			var speaker = home.routines[chat_partner] if chat_tone.is_empty() else self
			Gestures.conversation(self,speaker.chat_tone,speaker != self,ACTIVITY_SECONDS["Chat"]-speaker.timer)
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
			hold_takeaway_bag()
			var elapsed: float = ACTIVITY_SECONDS["Eat"]-timer
			var unwrap := smoothstep(.06,.85,elapsed)
			var beat := fmod(maxf(0.0,elapsed-.85),1.35)
			var bite := smoothstep(.08,.46,beat)*(1.0-smoothstep(.62,1.18,beat))
			var held: Vector3 = resident.visual.to_global(Vector3(-.24,.60,.43))
			var inside := food.to_global(Vector3.DOWN*.15)
			var lifted := inside.lerp(held,unwrap)+Vector3.UP*.23*sin(PI*unwrap)
			resident.head_joint.rotation.x += .12*bite
			takeaway_bite.global_position = lifted.lerp(mouth_position(),bite)
			takeaway_bite.scale = Vector3.ONE*clampf(timer/(ACTIVITY_SECONDS["Eat"]-.85),.16,1.0)
			takeaway_bite.visible = timer > .18
			pose_reaching_paw(resident.arms[0],takeaway_bite.global_position+resident.visual.global_basis*Vector3(-.04,-.06,-.03),1.0-smoothstep(.0,.18,.18-timer),2.4)
		if queue[0] == LAUNDRY:
			resident.walk(Vector3.ZERO,delta)
			for arm: Node3D in resident.arms:
				arm.rotation.x = -.55 - .25*sin(timer*7.0)
			if slot.has("pickup_basket"):
				lift_basket_clothes(1.0-(timer-delta)/PICKUP_SECONDS)
			elif laundry_step < LaundryStep.FOLD:
				pose_laundry_machine(delta)
			elif laundry_step == LaundryStep.FOLD:
				var fold := 1.0-timer/LAUNDRY_TIMES[LaundryStep.FOLD]
				food.scale.x = lerpf(1.5,1.0,smoothstep(.05,.39,fold))
				food.scale.z = lerpf(1.0,.72,smoothstep(.44,.72,fold))
				food.rotation.z = .27*sin(PI*smoothstep(.05,.39,fold))
				food.rotation.x = .24*sin(PI*smoothstep(.44,.72,fold))
				var smooth_cloth := smoothstep(.73,.94,fold)
				var seam := food.to_global(Vector3(lerpf(-.12,.12,smooth_cloth),.07,.04))
				var left := food.to_global(Vector3(lerpf(-.18,-.055,smoothstep(.05,.39,fold)),.085,0))
				pose_reaching_paw(resident.arms[0],left,1.0,2.4)
				var edge := food.to_global(Vector3(.11,.08,lerpf(.13,-.055,smoothstep(.44,.72,fold))))
				pose_reaching_paw(resident.arms[1],edge.lerp(seam,smoothstep(.7,.77,fold)),1.0,2.4)
			elif slot.has("key"):
				animate_wardrobe_storage()
			else:
				var finish_reach := 1.0-timer/LAUNDRY_TIMES[LaundryStep.STORE]
				var drop: Vector3 = resident.visual.to_local(home.laundry_pile_position(slot.at))
				food.position = HELD_CLOTHES.lerp(drop,smoothstep(.04,.91,finish_reach))
				resident.body.rotation.x += .34*smoothstep(.12,.78,finish_reach)
				resident.visual.position.y -= .24*smoothstep(.24,.79,finish_reach)
				reach_for_clothes(food.global_position,smoothstep(0.0,.10,1.0-finish_reach))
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
				var pile_at: Vector3 = food.global_position if is_instance_valid(food) else home.laundry_pile_position(slot.pickup)
				reach_for_clothes(pile_at,smoothstep(.05,.46,progress))
		if visit_id == Facilities.DRINK_WATER and is_instance_valid(food):
			pose_drinking(DRINK_SECONDS-timer,delta)
		if visit_id == Facilities.TREE_POSE:
			var arm: Node3D = resident.arms[1]
			var elapsed := visit_seconds(Facilities.TREE_POSE)-timer
			resident.visual.rotation.y = lerp_angle(tree_pose_start,tree_pose_yaw,smoothstep(.0,.55,elapsed))
			var pose := smoothstep(.34,.79,elapsed)*smoothstep(.0,.52,timer)
			var wave := sin((elapsed-.60)*10.0)*(1.0-smoothstep(1.7,2.25,elapsed))
			var raised: Vector3 = resident.visual.to_global(Vector3(.57+.12*wave,1.18+.06*wave,.26))
			pose_reaching_paw(arm,raised,pose,1.6)
			if outing_partner != null:
				var glance: Vector3 = resident.visual.to_local(outing_partner.position)
				resident.head_joint.rotation.y += .33*signf(glance.x)*sin(PI*smoothstep(.0,.90,elapsed))
		if visit_id == Facilities.PRESENT_SHAKE:
			pose_present(visit_seconds(visit_id)-timer)
		if visit_id == Facilities.MOVIE_NIGHT:
			pose_movie_popcorn()
		elif visit_id == Facilities.PASTRIES and is_instance_valid(food):
			pose_shared_pastry()
		elif not visit_id.is_empty() and is_instance_valid(food):
			var meal_type: String = home.facility_type(visit_id)
			if meal_type in [Facilities.RESTAURANT,Facilities.SUSHI,Facilities.HOME_MEAL] and home_plate == null:
				pose_diner(meal_type)
		match slot.get("activity",""):
			"Reading chair","Bookshelf":
				Gestures.reading(self,slot.activity,FACILITY_SECONDS-timer)
			"Story rug":
				Gestures.listener(self,FACILITY_SECONDS-timer)
			"Raised bed":
				Gestures.garden(self,FACILITY_SECONDS-timer)
			"Prize counter":
				if is_instance_valid(food):
					var t := 1.0-timer/FACILITY_SECONDS
					var fixture: Node3D = home.editor.nodes[slot.key]
					var tray := fixture.get_node("TokenTray") as Node3D
					var display := fixture.get_node("DisplayPrize") as Node3D
					resident.visual_base.position.y = home.editor.walking_rise(resident.position)
					var held: Vector3 = resident.visual.to_global(Vector3(.22,.69,.44))
					var token := food.get_node("Token") as Node3D
					var prize := food.get_node("Prize") as Node3D
					token.global_position = held.lerp(tray.global_position+Vector3.UP*.02,smoothstep(.05,.34,t))
					token.visible = t < .60
					prize.visible = t >= .58
					display.visible = not prize.visible
					var take := smoothstep(.58,.85,t)
					prize.global_position = display.global_position.lerp(held,take)+Vector3.UP*.07*sin(PI*take)
					var paw := token.global_position.lerp(display.global_position,smoothstep(.35,.56,t)) if not prize.visible else prize.global_position
					pose_reaching_paw(resident.arms[1],paw,1.0,2.35)
		if visit_id == Facilities.FISHING:
			Gestures.fishing(self,visit_seconds(Facilities.FISHING)-timer)
		if queue[0] == "Water plant":
			resident.walk(Vector3.ZERO,delta)
			var fern: Node3D = home.editor.nodes[slot.key]
			var pot := fern.global_transform.translated_local(Vector3.UP*.22)
			PlanterWatering.pose(resident,food,pot,1.0,PlanterWatering.SECONDS*(1.0-timer/ACTIVITY_SECONDS["Water plant"]),.065)
			var leaf := fern.get_node_or_null("WateredLeaf") as Node3D
			if leaf != null:
				leaf.rotation.z = .16*pow(sin(PI*timer/ACTIVITY_SECONDS["Water plant"]),4.0)
		if queue[0] == "Wash":
			var scrub := sin((ACTIVITY_SECONDS["Wash"]-timer)*8.0)
			var rub := smoothstep(.0,.55,timer)*smoothstep(.0,.55,ACTIVITY_SECONDS["Wash"]-timer)
			resident.head_joint.rotation.x = .09*scrub*rub
			for i in 2:
				var cheek: Vector3 = mouth_position()+resident.visual.basis.x*(.12 if i == 0 else -.12)
				pose_reaching_paw(resident.arms[i],cheek+Vector3.UP*.06*scrub,(.68+.22*scrub*(1 if i == 0 else -1))*rub,2.1)
		if queue[0] == "Sleep" and (sleep_step == null or not sleep_step.is_running()):
			resident.body.rotation.x = .018*sin(timer*3.5)
		if exercising:
			var duration: float = ACTIVITY_SECONDS["Exercise"]
			var elapsed := duration-timer
			var engagement := smoothstep(0.0,.32,elapsed)*smoothstep(0.0,.32,timer)
			var fixture: Node3D = home.editor.nodes.get(slot.get("key"))
			if is_instance_valid(fixture):
				var on_mat: Vector3 = (fixture.global_position-resident.position)*engagement
				resident.visual.position.x = on_mat.x
				resident.visual.position.z = on_mat.z
				gym_floor = FacilityArt.EXERCISE_MAT_HEIGHT*engagement
			var reps := clampf((elapsed-.32)/(duration-.64),0.0,1.0)*2.0
			pose_gym_workout(fposmod(reps,1.0)*GYM_SECONDS)
		if crafting:
			for arm: Node3D in resident.arms:
				arm.rotation.x = -0.55 + .45 * sin(timer * 6.0)
		if is_instance_valid(picnic_cooking):
			pose_grilling()
		elif resident.sitting and is_instance_valid(food) and home.facility_type(visit_id) == Facilities.PICNIC:
			pose_picnic_meal()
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
				pose_reaching_paw(resident.arms[0],kitchen.handhold(),reach,2.35)
				pose_kitchen_transfer(elapsed)
		elif is_instance_valid(home_plate):
			var duration: float = ACTIVITY_SECONDS["Eat"] if visit_id.is_empty() else visit_seconds(Facilities.HOME_MEAL)
			pose_home_meal(duration-timer)
		elif queue[0] == "Eat" and is_instance_valid(food):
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
				if not carry_meal_to_seat():
					finish(false)
			elif not picnic_grill.is_empty():
				if outing_partner != null:
					var guest = home.routines[outing_partner]
					if (not guest.outing_arrived or not outing_partner.sitting
							or outing_partner.sit_elapsed < outing_partner.sit_duration):
						timer = .001
						return
				var platter := picnic_serving
				picnic_serving = null
				picnic_grill = {}
				stop_using()
				food = platter
				if not route_to_slot(slot,"Taking food to the picnic table"):
					finish(false)
				else:
					picnic_cooked = true
					food.position = Vector3(0,.68,.44)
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
				pose_reaching_paw(arm,food.to_global(Vector3(signf(arm.position.x)*.11,0,0)),1.0,2.35)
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

func route_to_planter(target: Dictionary) -> bool:
	var planter: Node3D = target.target
	var outward := planter.global_basis.z.normalized()*float(target.face)
	for angle: float in [.38,.95,-.95]:
		var stance := planter.global_position+outward.rotated(Vector3.UP,angle)*.80
		stance.y = home.editor.center(target.at).y
		if home.graph.connected(target.at,home.editor.cell_at(stance)) and route_to(stance,"Going to water the flowers"):
			slot = target
			return true
	return false

func begin_planter_watering() -> void:
	var planter: Node3D = slot.target
	if not is_instance_valid(planter):
		finish(false)
		return
	var direction := planter.global_position-resident.position
	resident.visual.rotation.y = atan2(direction.x,direction.z)-.38
	food = PlanterWatering.make_prop(resident.visual)
	timer = PlanterWatering.SECONDS
	tick_planter_watering(0.0)

func tick_planter_watering(delta: float) -> void:
	var planter: Node3D = slot.target
	if not is_instance_valid(planter):
		finish(false)
		return
	resident.walk(Vector3.ZERO,delta)
	timer = maxf(0.0,timer-delta)
	var elapsed := PlanterWatering.SECONDS-timer
	PlanterWatering.pose(resident,food,planter.global_transform,float(slot.face),elapsed)
	message = "Getting the watering can"
	if elapsed >= 1.23:
		message = "Watering the flowers" if timer > 1.0 else "Putting the watering can away"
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
	if action == Toys.PLAY:
		if (slot not in home.graph.toy_spots.get(slot.get("key"),[]) or not toy_available(slot)
				or home.editor.cell_at(resident.position) != slot.at):
			finish(false)
			return
		var fixture: Node3D = home.editor.nodes[slot.key]
		playing_toy = fixture.get_node("Toy")
		toy_contact = manual_toy
		var toward := fixture.global_position-resident.global_position
		resident.visual.rotation.y = atan2(toward.x,toward.z)
		var kind: String = home.editor.pieces[slot.key][0]
		message = "Playing with slime" if kind == Toys.SLIME else ("Cuddling " if kind in Toys.STUFFIES else "Squeezing ") + kind.to_lower()
		timer = Toys.SECONDS
		return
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
		resident.visual.rotation.y = atan2(toward.x,toward.z)+.65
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
			if ready and not is_instance_valid(food):
				if cinema_snack_preference != "none" and (not cinema_snack_preference.is_empty() or randf() < .70):
					cinema_snack_stop = home.cinema_snack_slot(visit_id,resident,slot)
					if not cinema_snack_stop.is_empty():
						cinema_snack_order = ["popcorn","drink","both"].pick_random() if cinema_snack_preference.is_empty() else cinema_snack_preference
				food = FacilityArt.cinema_ticket(resident.arms[1])
				timer = .78
				pose_ticket_handoff(0.0)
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
			picnic_serving = picnic_plate(outing_partner != null)
			picnic_serving.position = Vector3(.28,.67,.40)
			for i in range(1,picnic_serving.get_child_count()): picnic_serving.get_child(i).hide()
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
		if home.stands[stand_visit].name in ["Fast food cart","Grocery stand"] and action.begins_with(VISIT):
			stand_bag = takeaway_bag(home.stands[stand_visit].name == "Grocery stand")
			timer = PACK_BAG_SECONDS
			message = "Receiving the bag"
			pose_counter_bag(0.0)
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
		if shopping_step in [0,3] and slot.has("key"):
			var bay: Node3D = home.editor.nodes[slot.key]
			var toward: Vector3 = bay.global_position-resident.position
			resident.visual.rotation.y = atan2(toward.x,toward.z)
			if shopping_step == 0: show_trolley()
			if has_trolley(): pose_trolley_at_bay(trolley,bay,shopping_step == 3,0.0)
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
			if has_trolley():
				var toward: Vector3 = home.editor.center(slot.face)-resident.position
				resident.visual.rotation.y = atan2(toward.x,toward.z)
				park_trolley_at_display()
			var summary := "%d items" % shopping_order.size() if shopping_order.size() > 1 else grocery_in_hand()
			message = "Checking out · " + summary
		timer = 1.0
		return
	retry = 0.0
	var facing := Vector3.BACK
	if action != "Chat":
		resident.stand()
		if action == Facilities.PICK_ORANGES:
			resident.position = orange_picking_position(slot)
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
				fridge_reach = .92
				var appliances := meal_appliances()
				for offset in appliances.size():
					var index := (next_appliance+offset) % appliances.size()
					var target: Dictionary = appliances[index]
					if appliance_free(target.key) and route_to(home.editor.center(target.at),"Taking ingredients to the kitchen"):
						ingredient = Art.oval(resident.visual,MEAL_CARRY_GRIP,Vector3(.16,.14,.16),"df9366")
						ingredient.hide()
						cook_slot = target
						next_appliance = index+1
						return
			if not is_instance_valid(food):
				var dish := "Home oven" if carried_meal == "pastries" else cooked_dish
				if dish.is_empty():
					food = Art.oval(resident.visual,Vector3(.17,.62,.39),Vector3(.18,.18,.18),"df7652")
					Art.oval(food,Vector3(.1,.5,0),Vector3(.52,.24,.4),"749f65")
				else:
					food = Kitchen.bite(resident.visual,dish)
					food.position = MEAL_CARRY_GRIP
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
						var frame: Node3D = home.editor.nodes[meal_seat.key]
						if toward.normalized().dot(frame.basis.z.normalized()) < -.7:
							toward = frame.basis.x
							seat = frame.to_global(Vector3(.22,.45+Facilities.bunk_rise(meal_seat.id),.30))
					resident.perch(seat,atan2(toward.x,toward.z))
					if bed and Facilities.bunk_rise(meal_seat.id) > 0:
						resident.bunk_ladder = home.editor.nodes[meal_seat.key].get_node("BunkLadder")
						resident.climb_bunk(resident.bunk_ladder,false)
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
			var table_key = meal_seat.get("key")
			var table_kind: String = Facilities.fixture_kind(home.editor.pieces.get(table_key,[""])[0])
			if table_kind in home.Routes.MEAL_TABLES and home.graph.fixture_rooms.get(table_key) in home.graph.private_homes:
				set_home_plate(table_key,meal_seat.face)
			else:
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
			resident.wear_scenario("Exercise")
			begin_gym_workout("Aerobics",facing,0.0)
			timer = ACTIVITY_SECONDS[action]
			message = "Working out"
		"Water plant":
			timer = ACTIVITY_SECONDS[action]
			message = "Watering the fern"
			food = PlanterWatering.make_prop(resident.visual)
		Facilities.PICK_ORANGES:
			timer = ORANGE_PICK_SECONDS
			message = "Picking oranges"
			food = FacilityArt.orange_pile(resident.orange_pile_mount)
			pose_picking_oranges(food,timer)
		DROP_ORANGES:
			var count := mini(home.leisure.count(resident,"oranges"),home.orange_dropoff(resident,slot).get("space",0))
			orange_delivery_seconds = .37+.68*maxi(1,count)
			timer = orange_delivery_seconds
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
					resident.perch(home.bench_seat(chat_bench,bench_index),chat_bench.rotation.y)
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
	var start: Vector3 = resident.visual.global_position
	var facing: float = resident.visual.global_rotation.y
	message = "Resting"
	sleep_bed = null
	if not slot.is_empty():
		message = "Sleeping in bed"
		var bed: Node3D = home.editor.nodes[slot.key]
		sleep_bed = bed
		resident.visual.rotation.y = bed.rotation.y
		resident.visual.position = bed.position + bed.basis.z * 1.0 + Vector3.UP * (.55+Facilities.bunk_rise(slot.id)) - resident.position
	resident.visual.rotation.x = -PI/2
	if is_instance_valid(sleep_bed):
		transfer_to_bed(start,facing,false,0.0)
	else:
		resident.transition_from(start,facing,.65)
		resident.body.rotation.x = PI/2
		resident.perch_transition.tween_property(resident.body,"rotation:x",0.0,.65)

func transfer_to_bed(start: Vector3, facing: float, waking: bool, from_pitch: float) -> void:
	var bed := sleep_bed
	var upper := Facilities.bunk_rise(slot.get("id","")) > 0.0
	var rise := Facilities.bunk_rise(slot.get("id",""))
	var seated := bed.to_global(Vector3(0,.44+rise,1.03))
	var ladder := bed.get_node_or_null("BunkLadder") as Node3D if upper else null
	var foot := ladder.to_global(Vector3(0,.02,.27)) if ladder != null else seated
	var top := foot+Vector3.UP*rise
	var actor := resident as Resident
	if actor.perch_transition != null: actor.perch_transition.kill()
	actor.seat_motion.position = Vector3.ZERO
	actor.seat_motion.rotation = Vector3.ZERO
	var end := actor.visual.global_position
	var end_yaw := bed.global_rotation.y
	var ladder_yaw := ladder.global_rotation.y+PI if ladder != null else end_yaw
	if not waking:
		bed_pillow = end
		bed_entry_facing = facing
		bed_camera_angle = INF
	var initial_progress := bed_entry_progress if waking else 0.0
	var lower := 0.61 if upper else 0.0
	# Keep the simulated occupancy in place while the doll gets on or off the mattress.
	var animate := func(t: float):
		var u := initial_progress*(1.0-t) if waking else t
		bed_entry_progress = u
		var ground := end if waking else start
		var pillow := bed_pillow
		var pose: Vector3
		var pitch: float
		var yaw_at: float
		var knees := 0.0
		var climb := 0.0
		if upper and u < lower:
			var v := u/lower
			climb = smoothstep(.20,.85,v)
			pose = ground.lerp(foot,smoothstep(.0,.21,v)).lerp(top,climb)
			yaw_at = lerp_angle(bed_entry_facing,ladder_yaw,smoothstep(.0,.24,v))
			pitch = 0.0
		else:
			var v := inverse_lerp(lower,1.0,u)
			pose = (top if upper else ground).lerp(seated,smoothstep(.0,.40,v)).lerp(pillow,smoothstep(.44,1.0,v))
			yaw_at = lerp_angle(ladder_yaw if upper else bed_entry_facing,end_yaw,smoothstep(.0,.38,v))
			pitch = lerpf(0.0,from_pitch if waking and initial_progress >= .999 else -PI/2,smoothstep(.40,1.0,v))
			knees = smoothstep(.03,.38,v)*(1.0-smoothstep(.59,.97,v))
		actor.visual.rotation.y = yaw_at
		actor.body.rotation.x = pitch-actor.visual.rotation.x
		actor.seat_motion.position = pose-end
		for i in 2:
			var step := sin(climb*TAU*1.5+i*PI)*sin(climb*PI)
			actor.legs[i].rotation.x = -.83*knees-.46*step
			actor.arms[i].rotation.x = Resident.REST_ARM_PITCH-.79*sin(PI*climb)+.36*step
	animate.call(0.0)
	sleep_step = actor.create_tween()
	actor.perch_transition = sleep_step
	sleep_step.tween_method(animate,0.0,1.0,(1.42 if upper else .86)*(maxf(.12,initial_progress) if waking else 1.0))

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
		var outcome := ""
		if completed and type == Facilities.CLOTHES_SHOP:
			outcome = "Bought a wardrobe of outfits" if fitting != null and not fitting.selections.is_empty() else "Bought a new outfit"
		if action == FACILITY+outfit_shopping_id:
			outfit_shopping_id = ""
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
			start_delivery(trolley.get_node_or_null("CheckoutBag") if has_trolley() else null)
			return
		if completed and shopping_step == 3 and has_trolley():
			var bag := trolley.get_node_or_null("CheckoutBag") as Node3D
			if bag != null: carry_purchased_bag(bag,Vector3(0,.194,.05))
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
		if action == Toys.PLAY:
			finish_leisure(Toys.PLAY)
		if action == Facilities.PICK_ORANGES:
			home.record_orange_harvest(slot.key)
			home.leisure.add(resident,"oranges",home.ORANGE_HARVEST_SIZE)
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
	var scraps = activity_room() if completed and action in ["Eat",COOK,TAKEAWAY] else null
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
		message = "Picked %d oranges · Drop off at a fridge or grocery" % home.ORANGE_HARVEST_SIZE
	home.save_in = 0.0
