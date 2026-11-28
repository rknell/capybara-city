extends Node

signal friendship_changed(at: Vector3, change: int)

const Routes = preload("res://scripts/home_routes.gd")
const Routine = preload("res://scripts/home_routine.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Editor.Facilities
const HOUR := 60.0
const DAY := 24.0 * HOUR
const MAX_STAFF := 6
const PRODUCTS := ["Apples","Carrots","Bread","Rice","Oats","Milk","Yogurt","Cheese"]
const CHILLED := ["Milk","Yogurt","Cheese"]
const GROCERY_STOCK := 6
const STOCK_FIXTURES := ["Grocery shelf","Fridge"]
const PARCEL_CASE := "Missing parcel"
const CASE_RESULTS := {
	PARCEL_CASE: "Missing parcel found",
	"Lost library book": "Library book recovered",
	"Missing picnic basket": "Picnic basket found",
	"Runaway sunhat": "Runaway sunhat caught",
}
var grocery_stock := {}
var purchases := {}
var stands := {}
var stand_workers := {}
var facility_jobs := {}
var crime := {}
var crime_day := -1
var crime_status := "No active cases"
var game_time := 8.0 * HOUR
var visitor_day := -1
var venue_visitors := {}
const CAPACITY := 6
const STARTING_STOCK := 4
const LOW_STOCK := 1
const SAVE_INTERVAL := 5.0
const MAX_HEARTS := 5
const BENCH_OFFSETS := [.03,.77]
const CHAT_LINES := {
	"Nice": ["I’m glad you’re here.","Aww, thanks! I’m glad you’re here too.",1],
	"Funny": ["What do you call a capybara in a cape? A CAPE-ybara!","Pffft. That’s so bad I have to laugh.",1],
	"Mean": ["Your jokes are kind of boring.","Ouch. That wasn’t very nice.",-1],
	"Flirty": ["Um… your smile is really cute.","Oh! Um… thanks. Yours is nice too.",1],
}
var friendships := {}
var controlled: CharacterBody3D

var graph: Routes
var editor: Node3D
var path := "user://home.cfg"
var households := {}
var routines := {}
var residents_by_id := {}
var workers: Array[CharacterBody3D] = []
var fridge_users := {}
var stock := {}
var next_decision := 0.0
var save_in := SAVE_INTERVAL
var save_error := false

func setup(world_editor: Node3D, residents: Array) -> void:
	editor = world_editor
	editor.layout_changed.connect(refresh)
	refresh()
	for candidate: CharacterBody3D in residents:
		register_resident(candidate)
	var cfg := ConfigFile.new()
	var result := cfg.load(path)
	if result != OK:
		save_error = result != ERR_FILE_NOT_FOUND
		return
	var saved_friendships = cfg.get_value("social","friendships",{})
	if saved_friendships is Dictionary:
		for key in saved_friendships:
			if not key is String or not saved_friendships[key] is int:
				continue
			var pair: PackedStringArray = key.split("|")
			if pair.size() == 2 and pair[0] < pair[1] and residents_by_id.has(pair[0]) and residents_by_id.has(pair[1]):
				var hearts := clampi(saved_friendships[key],0,MAX_HEARTS)
				if hearts > 0:
					friendships[key] = hearts
	var jobs_save = cfg.get_value("facilities","jobs",{})
	if jobs_save is Dictionary:
		for member in jobs_save:
			if residents_by_id.has(member) and jobs_save[member] is String:
				facility_jobs[member] = jobs_save[member]
	var saved_order = cfg.get_value("facilities","job_order",[])
	if saved_order is Array:
		var ordered := {}
		for member in saved_order:
			if member is String and facility_jobs.has(member):
				ordered[member] = facility_jobs[member]
		ordered.merge(facility_jobs)
		facility_jobs = ordered
	var saved_crime = cfg.get_value("facilities","crime",{})
	if saved_crime is Dictionary and saved_crime.get("id") is String and facility_type(saved_crime.id) == Facilities.POLICE and saved_crime.get("cell") is Vector2i and Editor.WORLD.has_point(saved_crime.cell):
		var kind = saved_crime.get("kind",PARCEL_CASE)
		crime = {"id":saved_crime.id,"cell":saved_crime.cell,"kind":kind if CASE_RESULTS.has(kind) else PARCEL_CASE}
		var owner = saved_crime.get("owner","")
		if crime.kind == PARCEL_CASE and owner is String and residents_by_id.has(owner):
			crime.owner = owner
	var saved_day = cfg.get_value("facilities","crime_day",-1)
	if saved_day is int:
		crime_day = saved_day
	var saved_status = cfg.get_value("facilities","crime_status",crime_status)
	if saved_status is String:
		crime_status = saved_status
	if crime.is_empty() and saved_crime is Dictionary and not saved_crime.is_empty():
		crime_status = "No active cases"
	update_uniforms()
	var stand_save = cfg.get_value("stands","workers",{})
	if stand_save is Dictionary:
		for id in stand_save:
			if not id is String:
				continue
			var saved_staff = stand_save[id]
			var staff: Array = saved_staff if saved_staff is Array else [saved_staff]
			staff = staff.filter(func(member): return member is String and residents_by_id.has(member))
			if not staff.is_empty():
				stand_workers[id] = staff.slice(0,MAX_STAFF)
	var saved_time = cfg.get_value("stands","time",game_time)
	if (saved_time is float or saved_time is int) and is_finite(float(saved_time)):
		game_time = maxf(0.0,saved_time)
	var saved_visitors = cfg.get_value("venues","visitors",{})
	if saved_visitors is Dictionary:
		visitor_day = floori(game_time/DAY)
		for id in saved_visitors:
			if id is String and saved_visitors[id] is Array:
				venue_visitors[id] = saved_visitors[id].filter(func(member): return member is String and residents_by_id.has(member))
	var saved = cfg.get_value("home","beds",{})
	var saved_stock = cfg.get_value("home","food",{})
	var saved_workers = cfg.get_value("home","workers",[])
	var saved_groceries = cfg.get_value("grocery","stock",{})
	if saved_groceries is Dictionary:
		grocery_stock = saved_groceries
	var saved_purchases = cfg.get_value("grocery","purchases",{})
	if saved_purchases is Dictionary:
		purchases = saved_purchases
	var saved_routines = cfg.get_value("home","routines",{})
	if not saved is Dictionary or not saved_stock is Dictionary or not saved_workers is Array or not saved_routines is Dictionary:
		save_error = true
		return
	for id in saved_stock:
		if id is String and saved_stock[id] is int:
			stock[id] = clampi(saved_stock[id],0,CAPACITY)
	var migrated := false
	for candidate in residents:
		if candidate.resident_id in saved_workers:
			workers.append(candidate)
		var bed = saved.get(candidate.resident_id,"")
		if (not bed is String or bed.is_empty()) and candidate.resident_id == cfg.get_value("home","resident",""):
			# Single-resident saves predate bed IDs.
			var available := free_beds()
			if available.is_empty():
				available.assign(graph.bed_rooms.keys())
			bed = available[0] if not available.is_empty() else "missing:legacy"
			migrated = true
		if bed is String and not bed.is_empty():
			households[candidate] = routines[candidate]
			routines[candidate].bed_id = bed
	for candidate in residents:
		var routine: Routine = routines[candidate]
		var state = saved_routines.get(candidate.resident_id)
		if state is Dictionary:
			routine.restore(state,residents_by_id)
		elif not routine.bed_id.is_empty():
			routine.queue.assign(["Eat","Sleep"])
	for routine: Routine in routines.values():
		if routine.chat_partner != null or "Chat" in routine.queue:
			var partner: Routine = routines.get(routine.chat_partner)
			if partner == null or partner.chat_partner != routine.resident or routine.nearby_chat != partner.nearby_chat or (not routine.nearby_chat and "Chat" not in partner.queue):
				routine.end_chat(false)
			elif routine.nearby_chat:
				if not chat_adjacent(routine.resident,partner.resident):
					routine.resolve_chat(false)
				elif not routine.chat_tone.is_empty():
					pose_nearby_chat(routine,partner)
		routine.plan()
	if migrated:
		save_state()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_PAUSED] and not routines.is_empty():
		save_state()

func tick_save(delta: float) -> void:
	save_in -= delta
	if save_in <= 0:
		save_state()

func register_resident(candidate: CharacterBody3D) -> void:
	for other: CharacterBody3D in routines:
		# Residents share doorways, aisles and outdoor destinations.
		other.add_collision_exception_with(candidate)
		candidate.add_collision_exception_with(other)
	routines[candidate] = Routine.new(self,candidate)
	residents_by_id[candidate.resident_id] = candidate

func refresh() -> void:
	graph = Routes.new(editor)
	if not crime.is_empty() and facility_type(crime.id) != Facilities.POLICE:
		crime.clear()
		crime_status = "No active cases"
	stands.clear()
	for key: Vector4i in editor.pieces:
		var item: Array = editor.pieces[key]
		if item[0] not in Editor.STANDS:
			continue
		var front: Vector2i = [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][posmod(item[1],4)]
		stands[item[2]] = {
			"name":item[0], "key":key, "front":fixture_access(key,front), "back":fixture_access(key,-front)
		}
	for routine: Routine in routines.values():
		routine.refresh()
	update_uniforms()

func friendship_key(first: CharacterBody3D, second: CharacterBody3D) -> String:
	var a: String = first.resident_id
	var b: String = second.resident_id
	return a+"|"+b if a < b else b+"|"+a

func friendship_hearts(first: CharacterBody3D, second: CharacterBody3D) -> int:
	return friendships.get(friendship_key(first,second),0)

func record_conversation(first: Routine, second: Routine) -> void:
	var line: Array = CHAT_LINES[first.chat_tone]
	var delta := change_friendship(first.resident,second.resident,int(line[2]))
	var change: String = {1:"  +1 heart",-1:"  −1 heart"}.get(delta,"")
	first.chat_response = "%s “%s”%s" % [second.resident.resident_name,line[1],change]

func change_friendship(first: CharacterBody3D, second: CharacterBody3D, amount: int) -> int:
	var key := friendship_key(first,second)
	var before: int = friendships.get(key,0)
	var after := clampi(before+amount,0,MAX_HEARTS)
	if after == 0:
		friendships.erase(key)
	else:
		friendships[key] = after
	if after != before:
		friendship_changed.emit(first.position.lerp(second.position,.5),after-before)
	return after-before

func find_social_chat(first: Routine, free_time: bool) -> bool:
	if first.resident == controlled or not first.available_to_chat() or (free_time and first.social_cooldown > 0.0):
		return false
	var candidates := routines.values().filter(func(other: Routine):
		return other.can_chat_with(first) and (not free_time or other.social_cooldown <= 0.0))
	if free_time:
		candidates.sort_custom(func(a: Routine, b: Routine):
			return friendship_hearts(first.resident,a.resident) < friendship_hearts(first.resident,b.resident))
	for second: Routine in candidates:
		var tone := "Nice" if randf() < .7 else "Funny"
		if friendship_hearts(first.resident,second.resident) > 0 and randf() < .2:
			tone = "Mean"
		if start_chat(first,second,tone):
			return true
	return false

func start_chat(first: Routine, second: Routine, tone := "", bench: Node3D = null, destinations: Array[Vector3] = []) -> bool:
	if not second.can_chat_with(first) or not first.available_to_chat():
		return false
	if destinations.is_empty():
		destinations = chat_spots(first.resident,second.resident)
	if destinations.is_empty() or town_route(first.resident.position,destinations[0]).is_empty() or town_route(second.resident.position,destinations[1]).is_empty():
		return false
	first.prepare_chat(second.resident,destinations[0],bench,0,tone)
	second.prepare_chat(first.resident,destinations[1],bench,1,"")
	first.social_cooldown = maxf(25.0,first.social_cooldown)
	second.social_cooldown = maxf(25.0,second.social_cooldown)
	return true

func chat_adjacent(first: CharacterBody3D, second: CharacterBody3D) -> bool:
	var a := Editor.cell_at(first.position)
	var b := Editor.cell_at(second.position)
	var gap := (a-b).abs()
	# Seated residents can occupy a furnished tile outside the walking graph.
	return gap.x+gap.y == 1 and graph.edge(a,b) in ["","Door"]

func start_nearby_chat(first: Routine, second: Routine, tone: String) -> bool:
	if not CHAT_LINES.has(tone) or not first.can_chat_in_place() or not second.can_chat_in_place() or not chat_adjacent(first.resident,second.resident):
		return false
	first.begin_nearby_chat(second.resident,tone)
	second.begin_nearby_chat(first.resident,"")
	pose_nearby_chat(first,second)
	save_in = 0.0
	return true

func pose_nearby_chat(first: Routine, second: Routine) -> void:
	var a := Editor.cell_at(first.resident.position)
	var b := Editor.cell_at(second.resident.position)
	var axis := (Editor.center(b)-Editor.center(a)).normalized()
	var gap := (second.resident.position-first.resident.position).dot(axis)
	var space := maxf(0.0,1.38-gap)
	var first_room := chat_pose_room(first.resident,a,a-b)
	var second_room := chat_pose_room(second.resident,b,b-a)
	var first_offset := minf(first_room,maxf(space*.5,space-second_room))
	var second_offset := minf(second_room,space-first_offset)
	var toward := second.resident.position-first.resident.position + axis*(first_offset+second_offset)
	first.face_chat_partner(toward,-axis*first_offset)
	second.face_chat_partner(-toward,axis*second_offset)

func chat_pose_room(member: CharacterBody3D, cell: Vector2i, away: Vector2i) -> float:
	if member.sitting or not is_zero_approx(member.visual.rotation.x):
		return 0.0
	var limit := .32 if graph.edge(cell,cell+away).is_empty() else .08
	return maxf(0.0,limit-(member.position-Editor.center(cell)).dot(Vector3(away.x,0,away.y)))

func chat_spots(first: CharacterBody3D, second: CharacterBody3D) -> Array[Vector3]:
	var spot := outdoor_spot((first.position+second.position)*.5)
	var cell := Editor.cell_at(spot)
	var best: Array[Vector3] = []
	var distance := INF
	for step: Vector2i in Editor.STEPS:
		if not graph.connected(cell,cell+step) or not graph.edge(cell,cell+step).is_empty():
			continue
		var offset := Vector3(step.x,0,step.y)*.29
		var a := spot-offset if graph.connected(cell,cell-step) and graph.edge(cell,cell-step).is_empty() else spot
		var b := Editor.center(cell+step)
		if graph.connected(cell+step,cell+step*2) and graph.edge(cell+step,cell+step*2).is_empty():
			b += offset
		for pair: Array in [[a,b],[b,a]]:
			var cost := first.position.distance_squared_to(pair[0])+second.position.distance_squared_to(pair[1])
			if cost < distance:
				distance = cost
				best.assign(pair)
	return best

func bench_seat(bench: Node3D, index: int) -> Vector3:
	return bench.to_global(Vector3(BENCH_OFFSETS[index],.30,.04))

func bench_seat_free(bench: Node3D, index: int) -> bool:
	var seat := bench_seat(bench,index)
	for routine: Routine in routines.values():
		if (routine.chat_bench == bench and routine.bench_index == index) or (routine.resident.sitting and routine.resident.position.distance_to(seat) < .3):
			return false
	return true

func bench_approach_open(bench: Node3D, destination: Vector3) -> bool:
	var at := Editor.cell_at(destination)
	var face := Editor.cell_at(destination-bench.basis.z*Editor.STEP)
	return (Editor.WORLD.has_point(at) and graph.nav.has_point(graph.id_at(at))
		and not graph.enclosed.has(at) and graph.edge(face,at).is_empty())

func find_bench_meet(first: Routine) -> bool:
	if first.resident == controlled or game_time < first.next_bench_visit:
		return false
	for second: Routine in routines.values():
		if not second.can_chat_with(first) or friendship_hearts(first.resident,second.resident) == 0 or game_time < second.next_bench_visit:
			continue
		for key: Vector4i in editor.pieces:
			var item: Array = editor.pieces[key]
			if item[0] != "Bench":
				continue
			var bench: Node3D = editor.nodes[key]
			if not bench_seat_free(bench,0) or not bench_seat_free(bench,1):
				continue
			var direction: Vector2i = [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][posmod(item[1],4)]
			var destinations: Array[Vector3] = []
			for tile: Vector2i in editor.cells(key,item):
				var at := Editor.center(tile+direction)
				if not bench_approach_open(bench,at):
					break
				destinations.append(at)
			if destinations.size() == 2 and start_chat(first,second,"",bench,destinations):
				first.next_bench_visit = game_time+45.0
				second.next_bench_visit = game_time+45.0
				return true
	return false

func building_checklist(id: String, type: String) -> Array[String]:
	var lines: Array[String] = []
	var room: Routes.Room = graph.structure_rooms.get(id)
	var cell: Vector2i = editor.structures.get(id,{}).get("cell",Vector2i.ZERO)
	var enclosed_ready: bool = not id.is_empty() and graph.enclosed.has(cell)
	lines.append("✓ Enclosed walls" if enclosed_ready else "○ Enclose the walls")
	lines.append("✓ Indoor flooring" if room != null else "○ Cover the enclosed floor")
	if room != null and room.structures.size() > 1:
		lines.append("! Separate the designated structures")
	var interior: Array = graph.enclosed.get(cell,[]) if enclosed_ready else []
	var door := room != null and not room.doors.is_empty()
	if room == null:
		for tile: Vector2i in interior:
			for step: Vector2i in Editor.STEPS:
				if tile+step not in interior and graph.edge(tile,tile+step) == "Door":
					door = true
					break
			if door:
				break
	lines.append("✓ Exterior door" if door else "○ Add an exterior door")
	lines.append("✓ Clear path to a road" if room != null and not room.entrances.is_empty() else "○ Connect the door to a road or sidewalk")
	for fixture: String in Facilities.TYPES[type].fixtures:
		var state := "○ Missing"
		if room != null and room.slots.has(fixture):
			state = "✓"
		elif (room != null and room.fixtures.has(fixture)) or interior.any(func(tile): return editor.pieces.get(Vector4i(0,tile.x,tile.y,1),[""])[0] == fixture):
			state = "! Unreachable"
		lines.append(state + " " + fixture)
	if Facilities.TYPES[type].has("role"):
		var role: String = Facilities.TYPES[type].role
		if room != null and graph.room_problem(room,type).is_empty():
			var issue := "! Leave separate places for staff and visitors"
			if type == Facilities.MAKEUP:
				issue = "! Put the mirror by the salon chair and leave two clear sides"
				lines.append("✓ Mirror by chair and space for staff" if not room.work_slot.is_empty() else issue)
			elif room.work_slot.is_empty():
				lines.append(issue)
		var staff := workplace_staff(id)
		lines.append("○ Assign a " + role.to_lower() if staff.is_empty() else "✓ %s · %d assigned" % [role,staff.size()])
		if type == "Doctor":
			for worker: CharacterBody3D in staff:
				if not has_reachable_bed(worker):
					lines.append("○ Assign %s a reachable bed" % worker.resident_name)
	return lines

func facility_type(id: String) -> String:
	return graph.structure_types.get(id,"")

func facility_worker(id: String) -> CharacterBody3D:
	var staff := workplace_staff(id)
	return staff[0] if not staff.is_empty() else null

func facility_members(id: String) -> Array:
	return routines.keys().filter(func(member): return facility_jobs.get(member.resident_id) == id)

func home_residents(id: String) -> Array:
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room == null:
		return []
	return households.keys().filter(func(member): return bed_plot(households[member].bed_id) == room)

func assign_facility(id: String, member: CharacterBody3D, assigned: bool, replace := -1) -> bool:
	var type := facility_type(id)
	if type not in Facilities.TYPES or type == Facilities.HOME or not routines.has(member) or (member.is_child and type != Facilities.SCHOOL):
		return false
	if assigned and not has_reachable_bed(member):
		return false
	var staff := workplace_staff(id)
	if assigned and not member.is_child and member not in staff:
		if replace >= staff.size() or (replace < 0 and staff.size() >= MAX_STAFF):
			return false
	var previous := facility_jobs.duplicate()
	var previous_stands := stand_workers.duplicate()
	if assigned:
		remove_stand_jobs(member.resident_id)
		if not member.is_child and member not in staff and replace >= 0:
			for worker: CharacterBody3D in staff:
				facility_jobs.erase(worker.resident_id)
			staff[replace] = member
			for worker: CharacterBody3D in staff:
				facility_jobs[worker.resident_id] = id
		else:
			facility_jobs[member.resident_id] = id
	elif facility_jobs.get(member.resident_id) == id:
		facility_jobs.erase(member.resident_id)
	if not save_state():
		facility_jobs = previous
		stand_workers = previous_stands
		return false
	for routine: Routine in routines.values():
		routine.refresh()
	update_uniforms()
	return true

func update_uniforms() -> void:
	for member: CharacterBody3D in routines:
		var type := facility_type(facility_jobs.get(member.resident_id,""))
		var data: Dictionary = Facilities.TYPES.get(type,{})
		var uniform: int = data.get("uniform",-1)
		if member.is_child and type == Facilities.SCHOOL:
			uniform = Facilities.PUPIL_UNIFORM
		member.wear_uniform(uniform,data.get("extra",-1))

func has_reachable_bed(member: CharacterBody3D) -> bool:
	var routine: Routine = routines.get(member)
	if routine == null:
		return false
	var room := bed_plot(routine.bed_id)
	return room != null and room.problem.is_empty() and room.beds.has(routine.bed_id)

func facility_ready(id: String) -> bool:
	var room: Routes.Room = graph.structure_rooms.get(id)
	var type := facility_type(id)
	if room == null or not graph.room_problem(room,type).is_empty():
		return false
	if type == Facilities.HOME:
		return true
	return not room.work_slot.is_empty() and workplace_staff(id).any(func(worker): return type != "Doctor" or has_reachable_bed(worker))

func wants_blush(guest: CharacterBody3D) -> bool:
	return not guest.has_blush and facility_type(facility_jobs.get(guest.resident_id,"")) != Facilities.MAKEUP

func makeup_demand() -> int:
	return routines.keys().filter(wants_blush).size()

func preferred_makeup_shop(guest: CharacterBody3D) -> String:
	var choice := ""
	var best := INF
	for id: String in graph.structure_types:
		if facility_type(id) != Facilities.MAKEUP or not can_visit(id,guest):
			continue
		var room: Routes.Room = graph.structure_rooms[id]
		for slot: Dictionary in room.makeup_slots:
			var target := Editor.center(slot.at)
			var distance := guest.position.distance_squared_to(target)
			if distance < best and not town_route(guest.position,target).is_empty():
				best = distance
				choice = id
	return choice

func duty_slot(id: String) -> Dictionary:
	var room: Routes.Room = graph.structure_rooms[id]
	return room.work_slot

func workplace_ready(id: String) -> bool:
	if stands.has(id):
		var stand: Dictionary = stands[id]
		return stand.front != null and stand.back != null and not workplace_staff(id).is_empty()
	return facility_ready(id)

func grocery_venue_id(room: Routes.Room) -> String:
	return "grocery:%d" % room.register_id if room.structures.is_empty() else room.structures[0]

func record_visitor(id: String, guest: CharacterBody3D) -> void:
	var day := floori(game_time/DAY)
	if visitor_day != day:
		visitor_day = day
		venue_visitors.clear()
	var visitors: Array = venue_visitors.get_or_add(id,[])
	if guest.resident_id not in visitors and guest not in workplace_staff(id):
		visitors.append(guest.resident_id)
		save_in = 0.0

func visitors_today(id: String) -> int:
	return venue_visitors.get(id,[]).size() if visitor_day == floori(game_time/DAY) else 0

func service_target(id: String) -> Vector3:
	if stands.has(id):
		return stands[id].back
	return Editor.center(duty_slot(id).at)

func called_worker(id: String) -> CharacterBody3D:
	if not routines.values().any(func(routine): return routine.service_call == id) and crime.get("id") != id:
		return null
	if not workplace_ready(id):
		return null
	var on_case: bool = crime.get("id") == id
	var owner := parcel_owner() if on_case else null
	var target := case_target(owner) if on_case else service_target(id)
	var closest: CharacterBody3D
	var distance := INF
	for worker: CharacterBody3D in workplace_staff(id):
		if worker == owner:
			continue
		var routine: Routine = routines[worker]
		if routine.being_carried or routine.direct_fixture != null or (routine.message == "Direct control" and routine.retry > 0):
			continue
		if (not routine.service_call.is_empty() and routine.timer > 0) or (facility_type(id) == "Doctor" and not has_reachable_bed(worker)):
			continue
		if routine.work_id == id and (on_case or not routine.waypoints.is_empty() or worker.position.distance_to(target) < .14):
			return worker
		var route := town_route(worker.position,target)
		if route.is_empty() and owner != null:
			route = town_route(worker.position,Editor.center(crime.cell))
		if route.is_empty():
			continue
		if routine.work_id == id:
			return worker
		if route.size() < distance:
			distance = route.size()
			closest = worker
	return closest

func service_job(worker: CharacterBody3D) -> String:
	var job: String = facility_jobs.get(worker.resident_id,"")
	if not job.is_empty() and called_worker(job) == worker:
		return job
	for id: String in stands:
		if worker.resident_id in stand_workers.get(id,[]) and called_worker(id) == worker:
			return id
	return ""

func serving_worker(id: String) -> CharacterBody3D:
	if not workplace_ready(id):
		return null
	for worker: CharacterBody3D in workplace_staff(id):
		var routine: Routine = routines[worker]
		if routine.work_id == id and not routine.investigating_crime and worker.position.distance_to(service_target(id)) < .14:
			return worker
	return null

func can_visit(id: String, guest: CharacterBody3D) -> bool:
	var type := facility_type(id)
	var data: Dictionary = Facilities.TYPES.get(type,{})
	if not data.has("activity") or not facility_ready(id) or guest in workplace_staff(id):
		return false
	if type != Facilities.SCHOOL:
		return true
	var enrollment: String = facility_jobs.get(guest.resident_id,"")
	return guest.is_child and (enrollment.is_empty() or enrollment == id)

func visit_slot(id: String, guest: CharacterBody3D, waiting := false) -> Dictionary:
	if not can_visit(id,guest):
		return {}
	var type := facility_type(id)
	var room: Routes.Room = graph.structure_rooms[id]
	var fixtures: Array = Facilities.TYPES[type].fixtures
	var duty := duty_slot(id)
	var best := {}
	var distance := INF
	var options: Array = room.makeup_slots if type == Facilities.MAKEUP else room.service_slots.get(fixtures[0 if waiting else 1],[])
	for option: Dictionary in options:
		if option.at == duty.at or service_slot_taken(guest,option):
			continue
		if type == "Doctor" and not waiting and option.key != duty.key:
			continue
		if type == Facilities.MAKEUP and routines.values().any(func(routine): return routine.manual_seat == editor.nodes.get(option.key)):
			continue
		var gap := guest.position.distance_squared_to(Editor.center(option.at))
		if gap < distance and not town_route(guest.position,Editor.center(option.at)).is_empty():
			best = option
			distance = gap
	return best

func service_slot_taken(guest: CharacterBody3D, option: Dictionary) -> bool:
	return routines.values().any(func(routine):
		return routine.resident != guest and not routine.visit_id.is_empty() and not routine.slot.is_empty() and (routine.slot.key == option.key or routine.slot.at == option.at))

func makeup_wait_slot(id: String, guest: CharacterBody3D) -> Dictionary:
	var room: Routes.Room = graph.structure_rooms[id]
	for door: Vector2i in room.entrances:
		for step: Vector2i in Editor.STEPS:
			var at := door+step
			if not graph.connected(door,at) or at == room.work_slot.at or room.makeup_slots.any(func(slot): return slot.at == at):
				continue
			var option := {"at":at,"key":Vector4i(0,at.x,at.y,0),"waiting":true}
			if not service_slot_taken(guest,option) and not town_route(guest.position,Editor.center(at)).is_empty():
				return option
	return {}

func workplace_exit(id: String, guest: CharacterBody3D):
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room != null:
		for door: Vector2i in room.entrances:
			for step: Vector2i in Editor.STEPS:
				var at := door+step
				if room.cells.has(at) or graph.edge(door,at) != "Door" or not graph.connected(door,at):
					continue
				var ahead := at+step
				var side := Vector2i(step.y,-step.x)
				for offset: int in [-2,2,-3,3,0]:
					var destination := ahead+side*offset
					if not graph.paving.has(destination):
						continue
					var target := Editor.center(destination)
					if not routines.values().any(func(routine): return occupies_makeup_exit(routine,guest,target)) and not town_route(guest.position,target).is_empty():
						return target
				if not town_route(guest.position,Editor.center(at)).is_empty():
					return Editor.center(at)
	return null

func occupies_makeup_exit(routine: Routine, guest: CharacterBody3D, target: Vector3) -> bool:
	if routine.resident == guest:
		return false
	if routine.resident.position.distance_to(target) < 1.0:
		return true
	return (not routine.queue.is_empty() and routine.queue[0].begins_with(Routine.LEAVE_MAKEUP)
		and not routine.waypoints.is_empty() and routine.waypoints[-1].distance_to(target) < 1.0)

func report_crime(id: String) -> bool:
	if not crime.is_empty() or facility_type(id) != Facilities.POLICE or not facility_ready(id) or save_error:
		return false
	var room: Routes.Room = graph.structure_rooms[id]
	var origin: Vector2i = room.entrances[0]
	var site := origin
	var distance := INF
	for cell: Vector2i in graph.paving:
		var gap := Vector2(cell-origin).length_squared()
		if gap >= 9.0 and gap < distance and not town_route(Editor.center(origin),Editor.center(cell)).is_empty():
			site = cell
			distance = gap
	if site == origin:
		for step: Vector2i in Editor.STEPS:
			if graph.connected(origin,origin+step) and graph.paving.has(origin+step):
				site = origin+step
				break
	if site == origin:
		return false
	var kind: String = CASE_RESULTS.keys().pick_random()
	crime = {"id":id,"cell":site,"kind":kind}
	crime_status = "%s reported at %d, %d" % [kind,site.x,site.y]
	crime_day = floori(game_time/DAY)
	save_state()
	return true

func parcel_owner() -> CharacterBody3D:
	return residents_by_id.get(crime.get("owner",""))

func case_target(owner: CharacterBody3D) -> Vector3:
	if owner == null:
		return Editor.center(crime.cell)
	return owner.sit_anchor if owner.sitting else owner.position

func investigate_case(officer: CharacterBody3D) -> void:
	if crime.kind == PARCEL_CASE:
		var candidates := routines.keys()
		candidates.erase(officer)
		var nearby := candidates.filter(func(member): return not town_route(officer.position,case_target(member)).is_empty())
		if not candidates.is_empty():
			var owner: CharacterBody3D = (nearby if not nearby.is_empty() else candidates).pick_random()
			crime.owner = owner.resident_id
			crime_status = "Returning the parcel to " + owner.resident_name
			save_state()
			return
	close_case(CASE_RESULTS[crime.kind])

func deliver_parcel(officer: CharacterBody3D, owner: CharacterBody3D) -> void:
	var change := change_friendship(officer,owner,1)
	var thanks := "Parcel returned to %s · “Thank you!”" % owner.resident_name
	close_case(thanks + (" · +1 heart" if change > 0 else ""))

func close_case(result: String) -> void:
	crime.clear()
	crime_status = "Case closed · " + result
	save_state()

func fixture_access(key: Vector4i, direction: Vector2i):
	for tile: Vector2i in editor.cells(key,editor.pieces[key]):
		var at := tile+direction
		if Editor.WORLD.has_point(at) and graph.nav.has_point(graph.id_at(at)) and graph.edge(tile,at).is_empty():
			return Editor.center(at)
	return null

func workplace_staff(id: String) -> Array:
	if id.is_empty():
		return []
	if stands.has(id):
		return stand_workers.get(id,[]).map(func(member_id): return residents_by_id[member_id])
	var staff: Array = []
	for member_id: String in facility_jobs:
		var member: CharacterBody3D = residents_by_id[member_id]
		if facility_jobs[member_id] == id and not member.is_child:
			staff.append(member)
	return staff

func stand_worker(id: String) -> CharacterBody3D:
	var staff := workplace_staff(id)
	return staff[0] if not staff.is_empty() else null

func remove_stand_jobs(member_id: String) -> void:
	for id: String in stand_workers.keys():
		var staff: Array = stand_workers[id]
		if member_id in staff:
			staff = staff.duplicate()
			staff.erase(member_id)
			if staff.is_empty():
				stand_workers.erase(id)
			else:
				stand_workers[id] = staff

func assign_stand(id: String, worker: CharacterBody3D, replace := -1) -> bool:
	if not stands.has(id) or save_error:
		return false
	var staff: Array = stand_workers.get(id,[]).duplicate()
	if replace >= staff.size() or (worker != null and (not has_reachable_bed(worker) or worker.resident_id in staff or (replace < 0 and staff.size() >= MAX_STAFF))):
		return false
	var previous := stand_workers.duplicate()
	var previous_jobs := facility_jobs.duplicate()
	if worker == null:
		if staff.is_empty():
			return false
		staff.remove_at(maxi(0,replace))
	else:
		remove_stand_jobs(worker.resident_id)
		facility_jobs.erase(worker.resident_id)
		if replace < 0:
			staff.append(worker.resident_id)
		else:
			staff[replace] = worker.resident_id
	if staff.is_empty():
		stand_workers.erase(id)
	else:
		stand_workers[id] = staff
	if save_state():
		for routine: Routine in routines.values():
			routine.refresh()
		update_uniforms()
		return true
	stand_workers = previous
	facility_jobs = previous_jobs
	return false

func stand_sources(kind: String, resident: CharacterBody3D) -> Array[Dictionary]:
	var sources: Array[Dictionary] = []
	for id: String in stands:
		var stand: Dictionary = stands[id]
		if stand.name == kind and workplace_ready(id) and resident not in workplace_staff(id):
			sources.append({"name":kind,"at":stand.front,"id":id})
	return sources

func grocery_sources(resident: CharacterBody3D) -> Array[Dictionary]:
	var sources := stand_sources("Grocery stand",resident)
	for location: Routes.Room in graph.stores.values():
		if not grocery_ready(location) or (location.structures.size() == 1 and resident in workplace_staff(location.structures[0])):
			continue
		for product: String in PRODUCTS:
			if product_stock(location.register_id,product) > 0:
				sources.append({
					"name":"Grocery shop", "at":Editor.center(location.slots["Trolley return"].at),
					"id":"", "register":location.register_id, "product":product,
				})
				break
	return sources

func grocery_ready(room: Routes.Room) -> bool:
	return room.register_id >= 0 and room.grocery_problem.is_empty() and (room.structures.is_empty() or facility_ready(room.structures[0]))

func outdoor_spot(at: Vector3) -> Vector3:
	var cell := Editor.cell_at(at).clamp(Editor.WORLD.position,Editor.WORLD.end-Vector2i.ONE)
	var candidates: Array[Vector2i] = [cell]
	for direction: Vector2i in Editor.STEPS:
		candidates.append(cell+direction)
	for next in candidates:
		if Editor.WORLD.has_point(next) and graph.nav.has_point(graph.id_at(next)) and not graph.room_at.has(next) and not graph.paving.has(next):
			return Editor.center(next)
	var nearest: int = graph.nav.get_closest_point(Vector2(cell))
	return Editor.center(Vector2i(graph.nav.get_point_position(nearest))) if nearest >= 0 else at

func stand_purchase(resident: CharacterBody3D) -> void:
	var bag: Dictionary = purchases.get_or_add(resident.resident_id,{})
	bag["Groceries"] = int(bag.get("Groceries",0)) + 1

func store(id: int) -> Routes.Room:
	return graph.stores.get(id)

func bed_plot(id: String) -> Routes.Room:
	return graph.bed_rooms.get(id)

func has_workplace() -> bool:
	return graph.rooms.any(is_workplace)

func is_workplace(location: Routes.Room) -> bool:
	if location.fridges.is_empty() or not location.structures.is_empty():
		return false
	if location.slots.has("Register"):
		return true
	return not households.values().any(func(routine): return location.bed_locations.has(routine.bed_id))

func can_use_fridge(member: CharacterBody3D, location: Routes.Room) -> bool:
	return location != null and ((bed_plot(routines[member].bed_id) == location and
		(location.structures.is_empty() or facility_type(location.structures[0]) == Facilities.HOME))
		or (member in workers and is_workplace(location))
		or (location.structures.size() == 1 and facility_type(location.structures[0]) == Facilities.GROCERY and facility_jobs.get(member.resident_id) == location.structures[0]))

func has_meal(resident: CharacterBody3D) -> bool:
	for room in graph.rooms:
		if can_use_fridge(resident,room) and room.fridges.keys().any(func(id): return food_stock(id) > 0):
			return true
	return not stand_sources("Fast food cart",resident).is_empty() or graph.structure_types.keys().any(
		func(id): return facility_type(id) in ["Café","Restaurant"] and not visit_slot(id,resident).is_empty())

func product_stock(plot: int, product: String) -> int:
	return grocery_stock.get(plot,{}).get(product,GROCERY_STOCK)

func checkout(member: CharacterBody3D, plot: int, product: String) -> bool:
	var location := store(plot)
	if product not in PRODUCTS or location == null or not grocery_ready(location) or product_stock(plot,product) <= 0:
		return false
	if not location.structures.is_empty() and serving_worker(location.structures[0]) == null:
		return false
	var previous_stock := grocery_stock.duplicate(true)
	var previous_purchases := purchases.duplicate(true)
	var inventory: Dictionary = grocery_stock.get_or_add(plot,{})
	inventory[product] = product_stock(plot,product)-1
	var bag: Dictionary = purchases.get_or_add(member.resident_id,{})
	bag[product] = bag.get(product,0)+1
	if save_state():
		return true
	grocery_stock = previous_stock
	purchases = previous_purchases
	return false

func low_grocery_section(register: int) -> String:
	for fixture in STOCK_FIXTURES:
		for product: String in PRODUCTS:
			if (product in CHILLED) == (fixture == "Fridge") and product_stock(register,product) <= LOW_STOCK:
				return fixture
	return ""

func grocery_stocking_worker(register: int) -> CharacterBody3D:
	for routine: Routine in routines.values():
		if routine.restock_register == register:
			return routine.resident
	return null

func can_restock_grocery(member: CharacterBody3D, register: int) -> bool:
	var room := store(register)
	if save_error or room == null or not room.grocery_problem.is_empty()  :
		return false
	if room.structures.is_empty():
		return member in workers
	var id: String = room.structures[0]
	return facility_type(id) == Facilities.GROCERY and facility_jobs.get(member.resident_id) == id and facility_ready(id)

func restock_grocery_section(member: CharacterBody3D, register: int, fixture: String) -> bool:
	if fixture not in STOCK_FIXTURES or not can_restock_grocery(member,register):
		return false
	var slot: Dictionary = store(register).slots[fixture]
	if member.position.distance_to(Editor.center(slot.at)) >= .14:
		return false
	var previous: Dictionary = grocery_stock.get(register,{}).duplicate()
	var inventory: Dictionary = grocery_stock.get_or_add(register,{})
	for product: String in PRODUCTS:
		if (product in CHILLED) == (fixture == "Fridge"):
			inventory.erase(product)
	if save_state():
		return true
	grocery_stock[register] = previous
	return false

func restock_grocery(plot: int) -> void:
	var previous: Dictionary = grocery_stock.get(plot,{})
	grocery_stock[plot] = {}
	if not save_state():
		grocery_stock[plot] = previous

func food_stock(id: String) -> int:
	return stock.get(id,STARTING_STOCK)

func set_food(id: String, portions: int) -> void:
	stock[id] = clampi(portions,0,CAPACITY)
	save_in = 0.0

func fridge_slot(id: String) -> Dictionary:
	for location in graph.rooms:
		if location.fridges.has(id):
			return location.fridges[id]
	return {}

func refill_assignee(id: String) -> CharacterBody3D:
	for member: CharacterBody3D in routines:
		if Routine.refill_action(id) in routines[member].queue:
			return member
	return null

func refill_members(id: String) -> Array:
	var slot := fridge_slot(id)
	if slot.is_empty():
		return []
	return routines.keys().filter(func(member): return can_use_fridge(member,graph.fixture_rooms[slot.key]))

func request_refill(id: String) -> CharacterBody3D:
	var assigned := refill_assignee(id)
	if assigned != null:
		return assigned
	var members := refill_members(id)
	members = members.filter(func(member): return routines[member].checkout_plot < 0 and routines[member].restock_register < 0 and not grocery_sources(member).is_empty())
	if members.is_empty() or food_stock(id) == CAPACITY:
		return null
	var member: CharacterBody3D = members.pick_random()
	routines[member].request(Routine.refill_action(id))
	return member

func toggle_work(candidate: CharacterBody3D) -> void:
	var previous := workers.duplicate()
	if candidate in workers:
		workers.erase(candidate)
	elif has_reachable_bed(candidate) and has_workplace():
		workers.append(candidate)
	else:
		return
	if not save_state():
		workers.assign(previous)
	elif candidate not in workers:
		for location in graph.rooms:
			for id in location.fridges:
				routines[candidate].cancel(Routine.refill_action(id))

func decide(delta: float) -> void:
	game_time += delta
	next_decision -= delta
	if next_decision > 0:
		return
	next_decision = 1.0
	if crime.is_empty() and crime_day < floori(game_time/DAY) and fposmod(game_time,DAY) >= 8.5*HOUR:
		for id: String in graph.structure_types:
			if facility_type(id) == Facilities.POLICE and report_crime(id):
				break
	for routine: Routine in routines.values():
		routine.choose_activity()
	for location in graph.rooms:
		for id: String in location.fridges:
			if food_stock(id) <= LOW_STOCK:
				request_refill(id)
	for routine: Routine in routines.values():
		find_social_chat(routine,true)

func location_at(at: Vector3) -> Routes.Room:
	return graph.room_at.get(editor.cell_at(at))

func town_route(start: Vector3, destination: Vector3) -> Array[Vector3]:
	return graph.route(start,destination)

func free_beds() -> Array[String]:
	var available: Array[String] = []
	for location in graph.rooms:
		if not location.problem.is_empty():
			continue
		for bed: String in location.beds:
			if bed_owner(bed) == null:
				available.append(bed)
	return available

func add_resident(candidate: CharacterBody3D, bed: String) -> void:
	var routine: Routine = routines[candidate]
	households[candidate] = routine
	routine.move_in(bed)

func move_in(candidate: CharacterBody3D) -> void:
	var routine: Routine = households.get(candidate)
	if routine != null and bed_plot(routine.bed_id) != null:
		return
	var available := free_beds()
	if available.is_empty():
		return
	var assigned := available[0]
	assign_bed(candidate,assigned)

func bed_owner(bed: String) -> CharacterBody3D:
	for member: CharacterBody3D in households:
		if households[member].bed_id == bed:
			return member
	return null

func can_assign_bed(bed: String) -> bool:
	var location := bed_plot(bed)
	return not save_error and location != null and location.problem.is_empty() and location.beds.has(bed)

func assign_bed(candidate: CharacterBody3D, bed: String) -> bool:
	if not can_assign_bed(bed):
		return false
	var owner := bed_owner(bed)
	if owner == candidate:
		return true
	var changes := {candidate:bed}
	if owner != null:
		changes[owner] = routines[candidate].bed_id if has_reachable_bed(candidate) else ""
	var saved_beds := {}
	for member: CharacterBody3D in changes:
		saved_beds[member.resident_id] = changes[member]
	if not save_state(saved_beds):
		return false
	for member: CharacterBody3D in changes:
		var assigned: String = changes[member]
		if assigned.is_empty():
			households.erase(member)
			routines[member].reassign_bed(assigned)
		elif households.has(member):
			households[member].reassign_bed(assigned)
		else:
			add_resident(member,assigned)
	return true

func save_state(bed_changes := {}) -> bool:
	save_in = SAVE_INTERVAL
	if save_error:
		return false
	var saved := {}
	for member: CharacterBody3D in households:
		saved[member.resident_id] = households[member].bed_id
	for id: String in bed_changes:
		var bed: String = bed_changes[id]
		if bed.is_empty():
			saved.erase(id)
		else:
			saved[id] = bed
	var cfg := ConfigFile.new()
	cfg.set_value("home","beds",saved)
	cfg.set_value("home","food",stock)
	cfg.set_value("stands","time",game_time)
	cfg.set_value("stands","workers",stand_workers)
	if visitor_day == floori(game_time/DAY):
		cfg.set_value("venues","visitors",venue_visitors)
	cfg.set_value("grocery","stock",grocery_stock)
	cfg.set_value("facilities","jobs",facility_jobs)
	cfg.set_value("facilities","job_order",facility_jobs.keys())
	cfg.set_value("facilities","crime",crime)
	cfg.set_value("facilities","crime_day",crime_day)
	cfg.set_value("facilities","crime_status",crime_status)
	cfg.set_value("grocery","purchases",purchases)
	var names: Array[String] = []
	for worker in workers:
		names.append(worker.resident_id)
	cfg.set_value("home","workers",names)
	var saved_routines := {}
	for member: CharacterBody3D in routines:
		saved_routines[member.resident_id] = routines[member].snapshot()
	cfg.set_value("home","routines",saved_routines)
	cfg.set_value("social","friendships",friendships)
	if cfg.save(path+".tmp") != OK or DirAccess.rename_absolute(path+".tmp",path) != OK:
		save_error = true
		return false
	return true

func availability() -> String:
	if not graph.rooms.any(func(room): return room.problem.is_empty()):
		return "Build a move-in-ready home"
	var count := free_beds().size()
	return "All reachable beds assigned" if count == 0 else "%d free bed%s" % [count,"" if count == 1 else "s"]
