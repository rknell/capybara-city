extends RefCounted

const Facilities = preload("res://scripts/facilities.gd")
const Routine = preload("res://scripts/home_routine.gd")

const SERVICE_NEEDS := {
	Facilities.HOME: ["Housing"],
	Facilities.SHARED_LOBBY: ["Lift access"],
	Facilities.OFFICE: ["Work"],
	Facilities.GROCERY: ["Groceries"],
	Facilities.FARM: ["Produce"],
	Facilities.SCHOOL: ["School"],
	Facilities.POLICE: ["Police"],
}
const REASONS := {
	"Housing": "needs a home",
	"Lift access": "needs a lift connection to their home",
	"Work": "needs a reachable job opening",
	"Groceries": "needs a reachable place to buy groceries",
	"Produce": "needs fresh produce at the grocery store",
	"School": "needs a reachable school",
	"Police": "needs help with an open case",
	"Hunger": "needs a reachable meal",
	"Tiredness": "needs somewhere to rest",
	"Boredom": "needs another way to have fun",
	"Friendship": "needs somewhere to spend time with friends",
	"Fitness": "needs a reachable place to exercise",
	"Health": "needs a reachable check-up",
	"Beauty": "needs a makeup appointment",
	"Skin care": "needs a reachable skincare treatment",
}
const NAMES := {"Doctor":"doctor’s surgery", Facilities.SPRINGS:"hot springs retreat"}
const TOWN_IDEAS := {
	Facilities.HOME: "Make room for more capybaras.",
	Facilities.GROCERY: "Give households a place to restock their fridges.",
	"Doctor": "Give residents somewhere to get check-ups.",
	Facilities.PLAYGROUND: "Give capybaras a place to play outdoors.",
	Facilities.LIBRARY: "Give capybaras a quiet place to read and borrow books.",
	Facilities.GARDEN: "Give neighbors a place to grow vegetables together.",
	Facilities.PICNIC: "Make a spot for friends to share a barbecue.",
	Facilities.BAKERY: "Offer pastries for capybaras to take home and share.",
	Facilities.POTTERY: "Make a place for neighbors to take pottery classes together.",
}


static func build_name(type: String) -> String:
	var name_: String = NAMES.get(type,type.to_lower())
	return ("an " if name_[0] in "aeiou" else "a ") + name_

static func waits_for_use(type: String) -> bool:
	return type not in [Facilities.SHARED_LOBBY,Facilities.POLICE,Facilities.RECYCLING,Facilities.FARM,Facilities.OFFICE]

static func needs_for(type: String) -> Array:
	if type in Facilities.SPORTS:
		return ["Fitness","Boredom"]
	return SERVICE_NEEDS.get(type,Facilities.TYPES[type].get("needs",[]))

static func scan(home) -> Array[Dictionary]:
	var blockers: Array[Dictionary] = []
	var pending: String = home.pending_build_venue
	var sites := {}
	var configured := {}
	for id: String in home.graph.structure_types:
		var type: String = home.facility_type(id)
		sites.get_or_add(type,[]).append(id)
		if type not in Facilities.TYPES:
			continue
		var ready: bool = home.facility_configured(id)
		if ready:
			configured[id] = true
		var issue := facility_issue(home,id,type,ready)
		if not issue.is_empty():
			blockers.append(site_project(home,id,"blocked:",issue,issue.begins_with("Repair ")))
			configured.erase(id)

	var projects := {}
	var household_projects := {}
	var beds: Array[String] = home.free_beds().filter(home.can_assign_bed)
	for routine in home.routines.values():
		var member: CharacterBody3D = routine.resident
		var room = routine.residence_room()
		var cell: Vector2i = home.editor.cell_at(member.position)
		if room != null and room.beds.has(routine.bed_id):
			cell = room.beds[routine.bed_id].at
		var origin: Vector3 = home.editor.center(cell)
		if room != null and home.has_reachable_bed(member):
			add_household_projects(home,routine,room,origin,household_projects)
		for need: String in demands(home,routine,room,origin,beds):
			if not pending.is_empty() and need not in ["Housing","Lift access"]:
				continue
			var candidates: Array[String] = []
			var covered := false
			for type: String in Facilities.TYPES:
				if need not in needs_for(type) or not eligible(home,routine,type,need):
					continue
				var existing: Array = sites.get(type,[])
				for id: String in existing:
					if configured.has(id) and provides(home,id,member,origin,need):
						covered = true
						break
				if covered:
					break
				# An unfinished venue of this type can be repaired or staffed.
				if existing.all(func(id): return configured.has(id)):
					candidates.append(type)
			if covered:
				continue
			for type in candidates:
				var project: Dictionary = projects.get_or_add(type,{"type":type,"count":sites.get(type,[]).size(),"people":{}})
				if not project.people.has(member):
					project.people[member] = {"name":member.resident_name,"cell":cell,"reason":REASONS[need]}
	var ranked: Array[Dictionary] = []
	ranked.assign(projects.values())
	ranked.sort_custom(func(a,b):
		if (a.count == 0) != (b.count == 0):
			return a.count == 0
		if a.people.size() != b.people.size():
			return a.people.size() > b.people.size()
		if a.count != b.count:
			return a.count < b.count
		return a.type < b.type)
	var priorities: Array[Dictionary] = blockers.duplicate()
	var has_food_outlet := sites.has(Facilities.GROCERY) or sites.has(Facilities.BAKERY) or sites.has(Facilities.SUSHI) or sites.has(Facilities.RESTAURANT)
	var cafes: Array = sites.get(Facilities.CAFE,[])
	has_food_outlet = has_food_outlet or cafes.any(func(id): return not home.cafe_serves_coffee_only(id))
	var has_food_stand: bool = home.stands.values().any(func(stand): return stand.name in ["Grocery stand","Fast food cart"])
	if pending.is_empty() and not has_food_outlet and not has_food_stand:
		ranked = ranked.filter(func(project): return project.type != Facilities.GROCERY)
		priorities.append({"type":Facilities.GROCERY,"message":"Build a grocery store so households can buy food for their fridges."})
	priorities.append_array(ranked.filter(func(project): return project.type in [Facilities.HOME,Facilities.SHARED_LOBBY]))
	priorities.append_array(household_projects.values())
	if not pending.is_empty() and blockers.all(func(project): return project.type != "blocked:" + pending):
		priorities.append(pending_project(home,pending))
	ranked = priorities + ranked.filter(func(project): return project.type not in [Facilities.HOME,Facilities.SHARED_LOBBY])
	if ranked.is_empty():
		for type: String in TOWN_IDEAS:
			if not sites.has(type):
				ranked.append({"type":type,"message":"Build %s. %s" % [build_name(type),TOWN_IDEAS[type]]})
		if ranked.is_empty():
			ranked.append(social_project(home))
	return ranked

static func site_project(home,id: String,prefix: String,message: String,edit := false) -> Dictionary:
	return {"type":prefix + id,"message":message,"location":{"cell":home.editor.structures[id].cell,"label":home.facility_type(id)},"edit":edit}

static func facility_issue(home,id: String,type: String,ready: bool) -> String:
	var name_: String = NAMES.get(type,type.to_lower())
	if not home.editor.venue_gaps(id).is_empty():
		return "Repair the %s’s boundary in Build. It has an opening in its walls." % name_
	if not ready and type != Facilities.HOME:
		for line: String in home.building_checklist(id,type):
			if line.begins_with("○ ") or line.begins_with("! "):
				return "The %s can’t operate. %s." % [name_,line.substr(2)]
		return "The %s can’t operate. Check its layout and staffing in Required." % name_
	if type == Facilities.GYM and home.gym_activities(id).is_empty():
		return "Enable a workout in the gym’s Manage panel so residents can use it."
	if type == Facilities.GROCERY:
		var room = home.graph.structure_rooms[id]
		if not room.grocery_problem.is_empty():
			return "The grocery store can’t serve shoppers. " + room.grocery_problem
	if type in Facilities.STOCKED_MEAL_VENUES and not home.cafe_serves_coffee_only(id) and home.dining_stock(id) == 0:
		return dining_supply_issue(home,id,name_)
	return ""

static func dining_supply_issue(home,id: String,name_: String) -> String:
	var room = home.graph.structure_rooms[id]
	var lead := "The %s is out of food. " % name_
	if room.fridges.is_empty():
		return lead + "Give staff a clear route to its fridge."
	for fridge: String in room.fridges:
		if not home.grocery_drone.status(fridge).is_empty():
			return lead + "A grocery delivery is in progress."
	var registers: Array = home.grocery_registers()
	var stands: Array = home.stands.keys().filter(func(site): return home.stands[site].name == "Grocery stand")
	if registers.is_empty() and stands.is_empty() and Facilities.GROCERY not in home.graph.structure_types.values():
		return lead + "Build a grocery store or place a grocery stand and assign a worker."
	var stores_ready: bool = registers.any(func(register): return home.grocery_ready(home.store(register),true))
	if not stores_ready and not stands.any(home.workplace_configured):
		for source_id: String in home.graph.structure_types:
			if home.facility_type(source_id) == Facilities.GROCERY:
				var issue := facility_issue(home,source_id,Facilities.GROCERY,home.facility_configured(source_id))
				if not issue.is_empty():
					return lead + issue
		if not stands.is_empty():
			var stand: Dictionary = home.stands[stands.front()]
			return lead + ("Give the grocery stand clear access on both sides." if stand.front == null or stand.back == null
				else "Assign a worker to the grocery stand.")
		return lead + "Check that the grocer has a reachable register, stocked shelves, and a trolley return."
	var sources := false
	for worker: CharacterBody3D in home.workplace_staff(id):
		for source: Dictionary in home.grocery_sources(worker,true):
			sources = true
			if not reaches(home,worker,worker.position,source.at):
				continue
			if not home.services_open():
				return lead + "Grocers reopen at 09:00. Staff can refill the fridge then."
			if not home.closed_fridge_shop(room.fridges.keys()[0]).is_empty() or not home.grocery_sources(worker).any(
					func(open_source): return reaches(home,worker,worker.position,open_source.at)):
				return lead + "Waiting for staff to open the venue or grocer."
			if room.fridges.keys().any(func(fridge): return home.refill_assignee(fridge) != null):
				return lead + "A staff member is refilling its fridge."
			return lead + "Select Refill fridge to send a staff member for groceries."
	return lead + ("Connect the venue and a stocked grocer with a walkable route." if sources else "Restock the grocer so staff can buy supplies.")

static func pending_project(home,id: String) -> Dictionary:
	var type: String = home.facility_type(id)
	var title: String = NAMES.get(type,type.to_lower())
	var message := "The %s is ready. Its first visit is still pending." % title
	if type == Facilities.HOME:
		var room = home.graph.structure_rooms.get(id)
		if room != null and room.beds.keys().any(home.can_assign_bed):
			message = "The new home needs its first resident. Assign a capybara to a free bed."
		elif room != null and home.households.values().any(func(routine): return routine.residence_room() == room):
			message = "The new home is occupied. Waiting for a capybara to use it."
		else:
			message = "The new home needs a reachable bed, fridge and bathtub before a resident can move in."
	elif home.routines.values().any(func(routine): return routine.visit_id == id):
		message = "The first visit to the %s is in progress. Waiting for it to finish." % title
	elif not home.within_service_hours(id) or home.closed_shops.has(id):
		message = "The %s is closed. Its first visit can happen once it opens." % title
	elif type == Facilities.GROCERY:
		if not home.routines.keys().any(func(member): return home.grocery_sources(member).any(
				func(source): return source.get("register",-1) == home.graph.structure_rooms[id].register_id and reaches(home,member,member.position,source.at))):
			message = "The grocery store needs stock and a reachable checkout before its first customer."
		else:
			message = "The grocery store is ready. Its first grocery checkout is still pending."
	elif type not in Facilities.SPORTS and not home.routines.keys().any(func(member): return not home.visit_slot(id,member).is_empty()):
		if home.routines.keys().any(func(member): return home.past_last_call(id,member)):
			message = "The %s is past last call. Its first visit needs to wait until the next opening." % title
		elif type == Facilities.SCHOOL and not home.routines.keys().any(func(member): return home.can_visit(id,member)):
			message = "The school is waiting for an eligible pupil to attend its first class."
		else:
			message = "The %s is waiting for an eligible visitor with a clear route and an available spot." % title
	return site_project(home,id,"pending:",message)

static func add_household_projects(home,routine,room,origin: Vector3,projects: Dictionary) -> void:
	var member: CharacterBody3D = routine.resident
	var name_: String = member.resident_name
	var address: Vector2i = room.cells.keys()[0]
	var id: String = home.recycling.property_ids.get(room,"")
	var bins: Array = home.recycling.buildings.get(id,{}).get("bins",[])
	if not id.is_empty() and home.recycling.rubbish.get(id,0) == 0 and not bins.any(func(bin): return reaches(home,member,origin,bin.at)):
		add_household_project(projects,address,"bin","Add a reachable rubbish bin at %s’s home." % name_)

	var slots: Dictionary = room.service_slots
	var basket: Dictionary = routine.fullest_laundry_basket(room)
	if not slots.has(Facilities.LAUNDRY_BASKET):
		add_household_project(projects,address,"basket","Add a laundry basket at %s’s home for dirty clothes." % name_)
	if home.laundry_baskets.get(basket.get("id"),0) >= Facilities.LAUNDRY_CAPACITY or routine.laundry_collected or routine.laundry_step != Routine.LaundryStep.WASH:
		if not slots.has(Facilities.WASHER) and routine.laundry_step == Routine.LaundryStep.WASH:
			add_household_project(projects,address,"washer","Add a washer at %s’s home for the dirty clothes." % name_)
		elif not slots.has(Facilities.DRYER) and routine.laundry_step <= Routine.LaundryStep.DRY:
			add_household_project(projects,address,"dryer","Add a dryer at %s’s home so they can finish their laundry." % name_)
		elif routine.can_do_laundry() and Routine.LAUNDRY not in routine.queue and routine.laundry_step == Routine.LaundryStep.WASH:
			add_household_project(projects,address,"laundry","Play as %s and choose Do laundry at the washer." % name_,false)

	if (routine.skincare_in_hand >= 0 or routine.skincare_stored != 0) and home.skincare_vanity(room).is_empty():
		add_household_project(projects,address,"vanity","Add a bathroom vanity at %s’s home for their skincare products." % name_)

	var friend: CharacterBody3D
	for other: CharacterBody3D in home.routines:
		if other != member and home.are_friends(member,other) and reaches(home,other,other.position,origin):
			friend = other
			break
	if friend != null:
		var movie_ready: bool = home.graph.movie_seats.any(func(seat): return room.cells.has(seat.at))
		if not movie_ready:
			add_household_project(projects,address,"movie setup","At %s’s home, face a TV toward a two-seat couch. Leave space in front for movie night with %s." % [name_,friend.resident_name])
		elif (minf(routine.needs.Boredom,routine.needs.Friendship) < Routine.LOW_NEED and routine.visit_id != Facilities.MOVIE_NIGHT
				and home.time_of_day() != home.TimeOfDay.OVERNIGHT and routine.available_to_chat()
				and home.routines[friend].can_chat_with(routine) and home.game_time >= home.routines[friend].next_outing.get(Facilities.MOVIE_NIGHT,0.0)):
			add_household_project(projects,address,"movie night","Play as %s and invite %s for movie night from the couch." % [name_,friend.resident_name],false)

static func add_household_project(projects: Dictionary,address: Vector2i,task: String,message: String,edit := true) -> void:
	var key := "household:%s:%s" % [address,task]
	var item: String = {
		"bin":Facilities.CINEMA_BIN,
		"basket":Facilities.LAUNDRY_BASKET,
		"washer":Facilities.WASHER,
		"dryer":Facilities.DRYER,
		"vanity":Facilities.VANITIES[0],
		"movie setup":Facilities.TV,
	}.get(task,"")
	projects.get_or_add(key,{"type":key,"message":message,"location":{"cell":address,"label":"Home project"},"edit":edit,"place_item":item})

static func social_project(home) -> Dictionary:
	var members: Array = home.routines.keys()
	for first: CharacterBody3D in members:
		for second: CharacterBody3D in members:
			if first != second and not home.are_friends(first,second) and reaches(home,first,first.position,second.position):
				return {"type":"social","message":"Help %s and %s become friends. Have them share a friendly chat." % [first.resident_name,second.resident_name]}
	return {"type":"social","message":"Have two capybaras share a friendly chat in Town."}

static func demands(home,routine,room,origin: Vector3,beds: Array[String]) -> Array[String]:
	var member: CharacterBody3D = routine.resident
	var result: Array[String] = []
	for need: String in routine.needs:
		if routine.needs[need] >= Routine.LOW_NEED or not REASONS.has(need):
			continue
		match need:
			"Hunger":
				if home.leisure.count(member,"produce") > 0 or home.leisure.count(member,"pastries") > 0 or routine.has_stocked_home_fridge():
					continue
				if home.stand_sources("Fast food cart",member).any(func(source): return reaches(home,member,origin,source.at)):
					continue
			"Tiredness":
				if home.has_reachable_bed(member):
					continue
			"Boredom":
				if not routine.tired_of_leisure(Facilities.FISHING) and home.graph.fishing_spots.any(
						func(spot): return reaches(home,member,origin,home.editor.center(spot.at))):
					continue
			"Friendship":
				if home.routines.size() < 2 or home.routines.keys().any(func(other):
						return other != member and reaches(home,member,origin,other.position)):
					continue
		result.append(need)
	if not home.has_reachable_bed(member) and not beds.any(func(bed):
			return reaches(home,member,origin,home.editor.center(home.bed_plot(bed).beds[bed].at))):
		result.append("Housing")
	if room != null and room.bed_locations.has(routine.bed_id) and room.entrances.is_empty() and home.editor.story_of(
			Vector2i(room.bed_locations[routine.bed_id].y,room.bed_locations[routine.bed_id].z)) > 0:
		result.append("Lift access")
	if member.is_child:
		result.append("School")
	elif home.has_reachable_bed(member) and not home.facility_jobs.has(member.resident_id) and member not in home.workers:
		var has_stand_job: bool = home.stand_workers.values().any(func(staff): return member.resident_id in staff)
		if not has_stand_job and not home.graph.structure_types.keys().any(func(id):
				var type: String = home.facility_type(id)
				var workplace = home.graph.structure_rooms.get(id)
				return Facilities.TYPES.get(type,{}).has("role") and workplace != null and not workplace.work_slot.is_empty() and (
					home.workplace_staff(id).size() < home.staff_limit(id)) and reaches(home,member,origin,home.editor.center(workplace.work_slot.at))):
			result.append("Work")
	if routine.activity_error == Routine.GROCER_UNAVAILABLE:
		result.append("Groceries")
	if "Hunger" in result and home.grocery_registers().any(func(register): return home.low_on_produce(register)):
		result.append("Produce")
	if home.case_owner() == member:
		result.append("Police")
	return result

static func eligible(home,routine,type: String,need: String) -> bool:
	if type == Facilities.MAKEUP and need == "Beauty" and not home.wants_blush(routine.resident):
		return false
	if need == "Boredom" and routine.tired_of_leisure(type):
		return false
	if type in Facilities.SPORTS:
		var friends: Array = home.routines.keys().filter(func(other): return home.are_friends(routine.resident,other))
		return friends.size()+1 >= home.sports.GROUP_SIZE[type]
	return true

static func provides(home,id: String,member: CharacterBody3D,origin: Vector3,need: String) -> bool:
	var type: String = home.facility_type(id)
	var room = home.graph.structure_rooms[id]
	match need:
		"Housing","Lift access","Work":
			return false
		"Produce","Police":
			return true
	if member in home.workplace_staff(id):
		return false
	if type == Facilities.PLAYGROUND:
		for item: String in Facilities.PLAY_EQUIPMENT:
			var spots: Array = room.service_slots.get(item,[])
			for spot: Dictionary in spots:
				if not reaches(home,member,origin,home.editor.center(spot.at)):
					continue
				if item != "Seesaw" or spots.any(func(other):
						return spot.key == other.key and spot.face != other.face and home.routines.keys().any(func(friend):
							return home.are_friends(member,friend) and reaches(home,friend,friend.position,home.editor.center(other.at)))):
					return true
		return false
	return room.entrances.any(func(cell): return reaches(home,member,origin,home.editor.center(cell)))

static func reaches(home,member: CharacterBody3D,origin: Vector3,target: Vector3) -> bool:
	return not home.town_route(origin,target,member,"",[],true).is_empty()
