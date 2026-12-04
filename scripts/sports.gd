extends RefCounted

const Facilities = preload("res://scripts/facilities.gd")
const Match = preload("res://scripts/sports_match.gd")
const Resident = Match.Resident
const ClothesVisit = preload("res://scripts/clothes_visit.gd")
const GROUP_SIZE := {Facilities.BASEBALL:4,Facilities.SOCCER:4,Facilities.TENNIS:2,Facilities.SWIMMING:1,Facilities.SKATING:1}
const PLAYING := {Facilities.BASEBALL:"Playing baseball",Facilities.SOCCER:"Playing soccer",
	Facilities.TENNIS:"Playing tennis",Facilities.SWIMMING:"Swimming laps",Facilities.SKATING:"Roller skating"}
const FORMAT := {
	Facilities.BASEBALL:"Four friends rotate through the field.",
	Facilities.SOCCER:"Four friends play two a side.",
	Facilities.TENNIS:"Two for singles or four for doubles. A spare resident can umpire.",
	Facilities.SWIMMING:"Solo swim · Three laps",
	Facilities.SKATING:"Self-service skating · Two laps",
}

var home: Node
var sessions := {}
var next_outing_at := {}

func _init(world: Node) -> void:
	home = world

func eligible(routine, invited: bool) -> bool:
	return (routine.available_to_chat(true) and routine.can_start_direct_action() and routine.waypoints.is_empty()
		and not routine.resident.sitting and routine.night_phase == 0
		and (not invited or (routine.chooses_own_activities and not home.is_player_controlled(routine.resident))))

func free_for_outing(routine) -> bool:
	if not eligible(routine,true):
		return false
	if routine.needs.Tiredness < routine.LOW_NEED and home.has_reachable_bed(routine.resident):
		return false
	return routine.needs.Hunger >= routine.LOW_NEED or not home.has_meal(routine.resident)

func start(id: String, leader: Resident, available: Array = []) -> String:
	var type: String = home.facility_type(id)
	if sessions.has(id):
		return "This venue is already in use."
	if type not in GROUP_SIZE or not home.facility_ready(id):
		return "This venue is unavailable."
	var routine = home.routines[leader]
	if not eligible(routine,false):
		return "%s is busy right now." % leader.resident_name
	var site: Rect2i = home.editor.sports_sites[id]
	var team: Array[Resident] = [leader]
	var stops := {}
	var routes := {}
	var candidates: Array = []
	if GROUP_SIZE[type] > 1:
		candidates = home.routines.values().filter(func(other):
			return other != routine and (available.has(other) if not available.is_empty() else eligible(other,true)))
	var friends := candidates.filter(func(other): return home.are_friends(leader,other.resident))
	if friends.size()+1 < GROUP_SIZE[type]:
		return missing_friends(leader,type)
	if not add_route(leader,site,type,0,stops,routes):
		return "%s can’t reach the venue." % leader.resident_name
	var official: Resident
	if GROUP_SIZE[type] > 1:
		candidates.sort_custom(func(first,second):
			return first.resident.position.distance_squared_to(leader.position) < second.resident.position.distance_squared_to(leader.position))
		for other in candidates:
			if other not in friends or not add_route(other.resident,site,type,team.size(),stops,routes):
				continue
			team.append(other.resident)
			if team.size() == 4:
				break
		if team.size() < GROUP_SIZE[type]:
			return missing_friends(leader,type)
		if type == Facilities.TENNIS:
			if team.size() == 3:
				var reserve: Resident = team.pop_back()
				routes.erase(reserve)
				stops.erase(reserve)
			for other in candidates:
				if other.resident not in team and add_route(other.resident,site,type,4,stops,routes):
					official = other.resident
					break
	var booth := {}
	var room = home.graph.structure_rooms[id]
	for option: Dictionary in room.service_slots.get(Facilities.FITTING_BOOTH,[]):
		var at: Vector3 = home.editor.center(option.at)
		if team.all(func(member): return (not home.town_route(member.position,at,member).is_empty()
				and not home.town_route(at,stops[member],member).is_empty())):
			booth = option
			break
	var session := {"type":type,"site":site,"team":team,"official":official,"stops":stops,"remaining":37.0,"game":null,
		"booth":booth,"changing":team.duplicate() if not booth.is_empty() else [],"change_time":0.0,"fixture":null}
	if not booth.is_empty():
		session.fixture = home.editor.nodes[booth.key]
		var at: Vector3 = home.editor.center(booth.at)
		for member: Resident in team:
			routes[member] = home.town_route(member.position,at,member)
	sessions[id] = session
	for member: Resident in stops:
		var participant = home.routines[member]
		participant.sport_id = id
		participant.waypoints = routes[member]
		participant.message = "Heading to the "+type.to_lower()
		participant.activity_error = ""
	return ""

func add_route(member: Resident, site: Rect2i, type: String, index: int, stops: Dictionary, routes: Dictionary) -> bool:
	var tile := site.position+Vector2i([1,3,5,7,6][index],site.size.y-1)
	if index == 4:
		tile.y = site.position.y+1
	if GROUP_SIZE[type] == 1:
		tile.x = site.position.x+site.size.x/2
	var destination: Vector3 = home.editor.center(tile)
	var route: Array[Vector3] = home.town_route(member.position,destination,member)
	if route.is_empty():
		return false
	stops[member] = destination
	routes[member] = route
	return true

func missing_friends(leader: Resident, type: String) -> String:
	return "%s needs %s who can reach the venue." % [leader.resident_name,
		"one available friend" if type == Facilities.TENNIS else "three available friends"]

func schedule_outings() -> void:
	var venues: Array = home.editor.sports_sites.keys().filter(func(id):
		return not sessions.has(id) and home.game_time >= next_outing_at.get(id,0.0) and home.facility_ready(id))
	# Let team games find a group before smaller activities claim available residents.
	venues.sort_custom(func(first,second): return GROUP_SIZE[home.facility_type(first)] > GROUP_SIZE[home.facility_type(second)])
	if venues.is_empty():
		return
	var free: Array = home.routines.values().filter(free_for_outing)
	for id: String in venues:
		var type: String = home.facility_type(id)
		next_outing_at[id] = home.game_time+2.0
		var candidates := free.filter(func(routine):
			return routine.sport_id.is_empty() and home.game_time >= routine.next_outing.get(type,0.0))
		if candidates.size() < GROUP_SIZE[type]:
			continue
		var origin: Vector3 = home.editor.sports_origin(home.editor.sports_sites[id])
		candidates.sort_custom(func(first,second):
			return first.resident.position.distance_squared_to(origin) < second.resident.position.distance_squared_to(origin))
		for routine in candidates:
			if start(id,routine.resident,candidates).is_empty():
				break

func status(id: String) -> String:
	var session: Dictionary = sessions.get(id,{})
	if session.is_empty():
		return ""
	if session.game != null:
		return session.game.status
	if session.type == Facilities.SKATING:
		return "Heading to the rink"
	return "Friends are on their way" if session.team.size() > 1 else "Heading to the pool"

func saved_position(id: String, member: Resident) -> Vector3:
	var session: Dictionary = sessions[id]
	if session.game != null and (GROUP_SIZE[session.type] == 1 or member == session.official):
		return session.stops[member]
	return member.position

func refresh() -> void:
	for id: String in sessions.keys():
		var session: Dictionary = sessions[id]
		if home.editor.sports_sites.get(id) != session.site or not home.facility_configured(id) or (
				not session.changing.is_empty() and session.fixture != home.editor.nodes.get(session.booth.key)):
			finish(id,false,"The venue changed.")
		elif session.game == null:
			for member: Resident in session.stops:
				var target: Vector3 = home.editor.center(session.booth.at) if member in session.changing else session.stops[member]
				var route: Array[Vector3] = home.town_route(member.position,target,member)
				if route.is_empty():
					finish(id,false,"The venue can’t be reached.")
					break
				home.routines[member].waypoints = route

func tick(delta: float) -> void:
	for id: String in sessions.keys():
		var session: Dictionary = sessions[id]
		if not home.within_service_hours(id):
			finish(id,false,"The venue closed.")
			continue
		if session.game == null:
			session.remaining -= delta
			if session.remaining <= 0.0:
				finish(id,false,"The group couldn’t get together.")
				continue
			if not session.changing.is_empty():
				tick_changing(id,session,delta)
				continue
			if not session.stops.keys().all(func(member): return member.position.distance_to(session.stops[member]) < .11):
				continue
			session.game = Match.new(session.type,home.editor.sports_origin(session.site),session.team,session.official)
			session.game.begin(home)
			for member: Resident in session.stops:
				home.routines[member].waypoints.clear()
				home.record_visitor(id,member)
		if session.game.tick(delta):
			finish(id,true)
			continue
		for member: Resident in session.stops:
			home.routines[member].message = "Umpiring tennis" if member == session.official else PLAYING[session.type]

func tick_changing(id: String, session: Dictionary, delta: float) -> void:
	var member: Resident = session.changing.front()
	var fixture: Node3D = session.fixture
	var at: Vector3 = home.editor.center(session.booth.at)
	if member.position.distance_to(at) >= .11:
		return
	var routine = home.routines[member]
	routine.waypoints.clear()
	routine.message = "Changing in the fitting booth"
	session.change_time += delta
	var progress := clampf(session.change_time/ClothesVisit.BOOTH_SECONDS,0,1)
	ClothesVisit.pose_booth(member,fixture,progress,delta)
	if progress >= .52:
		if session.type == Facilities.SWIMMING:
			member.wear_swimsuit(true)
		else:
			member.wear_scenario("Sport")
			if session.type == Facilities.SOCCER:
				member.wear_jersey(Match.Model.SHIRTS[session.team.find(member)/2])
	if progress >= 1.0:
		ClothesVisit.leave_booth(member,fixture)
		session.change_time = 0.0
		session.changing.pop_front()
		routine.waypoints = home.town_route(member.position,session.stops[member],member)
		routine.message = "Heading to the "+session.type.to_lower()
		if routine.waypoints.is_empty():
			finish(id,false,"The playing area can’t be reached.")

func finish(id: String, completed := false, reason := "") -> void:
	if not sessions.has(id):
		return
	var session: Dictionary = sessions[id]
	if session.change_time > 0.0 and not session.changing.is_empty():
		ClothesVisit.leave_booth(session.changing.front(),session.fixture)
	for member: Resident in session.stops:
		if session.game == null:
			member.wear_swimsuit(false)
			member.wear_jersey("")
			member.wear_scenario("")
		var routine = home.routines[member]
		member.position = saved_position(id,member)
		routine.sport_id = ""
		routine.waypoints.clear()
		routine.free_time_elapsed = 0.0
		routine.retry = 1.25
		routine.next_outing[session.type] = home.game_time+(95.0 if completed else 15.0)
		routine.message = session.game.status if completed else "Left the "+session.type.to_lower()
		routine.activity_error = reason
		if completed:
			routine.needs.Boredom = 100.0
			if member != session.official:
				routine.needs.Fitness = 100.0
			if session.team.size() > 1:
				routine.needs.Friendship = 100.0
	if session.game != null:
		session.game.close()
	sessions.erase(id)
	next_outing_at[id] = home.game_time+(60.0 if completed else 12.0)
	home.save_in = 0.0
