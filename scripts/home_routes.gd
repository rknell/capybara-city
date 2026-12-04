extends RefCounted

const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Editor.Facilities
const BOARD := Editor.WORLD
const STEPS := Editor.STEPS
const MEAL_TABLES := ["Table","Café table","Dining table"]
# One extra grass tile outweighs any detour in the preferred route search.
const GRASS_COST := 1.0 + BOARD.size.x*BOARD.size.y
const SHORTCUT_RATIO := 0.30

class Room:
	var cells := {}
	var outdoors := false
	var reachable_ground := {}
	var entrances: Array[Vector2i] = []
	var doors: Array[Vector2i] = []
	var fixtures := {}
	var service_slots := {}
	var work_slot := {}
	var waiter_slot := {}
	var cafe_counter := {}
	var espresso_slot := {}
	var fitting := {}
	var guest_seats: Array[Dictionary] = []
	var home_meal_seats: Array[Dictionary] = []
	var service_stations: Array[Dictionary] = []
	var structures: Array[String] = []
	var slots := {}
	var beds := {}
	var bed_locations := {}
	var fridges := {}
	var kitchen_slots: Array[Dictionary] = []
	var problem := ""
	var grocery_problem := ""
	var register_id := -1

class WalkingGraph extends AStar3D:
	var home_points: Dictionary
	var blocked_homes := {}
	var blocked_room := {}
	var shop_points := {}
	var closed_shops := {}
	var ignore_shop_locks := false

	func blocks_shop_entry(from_id: int, to_id: int) -> bool:
		var shop = shop_points.get(to_id)
		return not ignore_shop_locks and closed_shops.has(shop) and shop != shop_points.get(from_id)

	func _filter_neighbor(from_id: int, neighbor_id: int) -> bool:
		# A resident already inside can still follow a route out.
		var home = home_points.get(neighbor_id)
		return ((blocked_homes.has(home) and home != home_points.get(from_id))
			or (blocked_room.has(neighbor_id) and not blocked_room.has(from_id))
			or blocks_shop_entry(from_id,neighbor_id))

var pieces: Dictionary
var rooms: Array[Room] = []
var room_at := {}
var bed_rooms := {}
var fridge_rooms := {}
var stores := {}
var fixture_rooms := {}
var unreachable_fixtures := {}
var structure_rooms := {}
var structure_at := {}
var outdoor_at := {}
var structure_types := {}
var enclosed := {}
var occupied: Dictionary
var lap_water: Dictionary
var bus_parking := {}
var paving := {}
var asphalt: Dictionary
var crossings: Dictionary
var private_homes: Array[Room] = []
var home_points := {}
var nav := WalkingGraph.new()
var path_nav := WalkingGraph.new()
var lift_links := {}
var grass := {}
var fishing_spots: Array[Dictionary] = []
var movie_seats: Array[Dictionary] = []
var christmas_spots: Array[Dictionary] = []
var present_spots: Array[Dictionary] = []
var drinking_spots: Array[Dictionary] = []
var orange_tree_spots: Array[Dictionary] = []
var playground_spots := {}
var toy_spots := {}

func _init(editor: Node3D) -> void:
	pieces = editor.pieces
	occupied = editor.occupied_cells
	lap_water = editor.lap_water
	asphalt = editor.asphalt
	crossings = editor.crossings
	for id: String in editor.structures:
		var cell: Vector2i = editor.structures[id].cell
		structure_at[cell] = id
		structure_types[id] = editor.structures[id].type
		if structure_types[id] == Facilities.BUS_DEPOT:
			var bay: Dictionary = editor.bus_bay(editor.outdoor_areas.get(id,{}))
			for tile: Vector2i in bay.get("parking",[]):
				bus_parking[tile] = true
	var areas := Editor.indoor_areas(pieces,editor.structures)
	enclosed = areas.enclosed
	for cells: Dictionary in areas.rooms:
		var room := Room.new()
		room.cells = cells
		rooms.append(room)
		for tile: Vector2i in room.cells:
			room_at[tile] = room
	for id: String in editor.structures:
		var cell: Vector2i = editor.structures[id].cell
		var room: Room = room_at.get(cell)
		if structure_types[id] in Facilities.OUTDOOR_VENUES:
			var yard: Dictionary = editor.outdoor_areas.get(id,{})
			if yard.is_empty():
				continue
			room = Room.new()
			room.outdoors = true
			room.cells = yard
			for tile: Vector2i in yard:
				outdoor_at[tile] = room
		if room != null:
			room.structures.append(id)
			structure_rooms[id] = room
	find_paving(editor.road_border)
	build_navigation(editor.sidewalks)
	for id: String in editor.outdoor_areas:
		var yard: Room = structure_rooms.get(id)
		if yard != null:
			map_outdoor_access(yard,structure_types[id] == Facilities.FARM)
	find_fishing_spots(editor)
	for key: Vector4i in pieces:
		if key.w == Editor.COUNTERTOP_LAYER and pieces[key][0] in Editor.Toys.ITEMS:
			var support := key-Editor.COUNTERTOP_OFFSET
			var spots: Array[Dictionary] = []
			for face: Vector2i in editor.cells(support,pieces[support]):
				for step: Vector2i in STEPS:
					var at := face+step
					if Editor.on_board(at) and nav.has_point(id_at(at)) and edge(at,face).is_empty():
						spots.append({"key":key,"at":at,"face":face})
			toy_spots[key] = spots
			continue
		if pieces[key][0] == Facilities.DRINKING_FOUNTAIN:
			var face := Vector2i(key.y,key.z)
			var at := face+Editor.front_step(pieces[key][1])
			if Editor.on_board(at) and nav.has_point(id_at(at)) and edge(at,face).is_empty():
				drinking_spots.append({"key":key,"at":at,"face":face})
			continue
		if pieces[key][0] in Facilities.PLAY_EQUIPMENT:
			var approaches: Array = playground_spots.get_or_add(pieces[key][0],[])
			for face: Vector2i in editor.cells(key,pieces[key]):
				for step: Vector2i in STEPS:
					var at := face+step
					if Editor.on_board(at) and nav.has_point(id_at(at)) and edge(at,face).is_empty():
						approaches.append({"key":key,"at":at,"face":face})
			continue
		var face := Vector2i(key.y,key.z)
		var spots: Array[Dictionary]
		if pieces[key][0] == Editor.Landscape.ORANGE_TREE:
			spots = orange_tree_spots
		elif pieces[key][0] == Editor.Christmas.TREE and Editor.story_of(face) == 0:
			spots = christmas_spots
		elif pieces[key][0] == Editor.Christmas.PRESENTS:
			spots = present_spots
		else:
			continue
		for step: Vector2i in STEPS:
			var at := face+step
			if nav.has_point(id_at(at)) and edge(at,face).is_empty():
				spots.append({"key":key,"at":at,"face":face})
	var reachable := {}
	var queue: Array[Vector2i] = []
	for room in rooms:
		for cell: Vector2i in room.cells:
			for step: Vector2i in STEPS:
				var neighbor := cell+step
				if edge(cell,neighbor) == "Door" and not room_at.has(neighbor):
					room.doors.append(cell)
					if paving.has(neighbor) and connected(cell,neighbor):
						room.entrances.append(cell)
						queue.append(cell)
						reachable[cell] = true
	for cell in queue:
		for next_id: int in nav.get_point_connections(id_at(cell)):
			var neighbor := Editor.cell_at(nav.get_point_position(next_id))
			if reachable.has(neighbor) or (not room_at.has(neighbor) and Editor.story_of(neighbor) == 0):
				continue
			reachable[neighbor] = true
			queue.append(neighbor)
	for room in rooms:
		for cell: Vector2i in room.cells:
			if not reachable.has(cell):
				continue
			if lift_links.get(cell,[]).any(func(landing): return not room.cells.has(landing)):
				room.entrances.append(cell)
			elif STEPS.any(func(step): return room_at.has(cell+step) and room_at[cell+step] != room and edge(cell,cell+step) == "Door" and connected(cell,cell+step)):
				room.entrances.append(cell)
			elif Editor.story_of(cell) > 0 and Editor.STEPS.any(func(step):
				return not room_at.has(cell+step) and reachable.has(cell+step) and connected(cell,cell+step)):
				room.entrances.append(cell)

	for key: Vector4i in pieces:
		var item: Array = pieces[key]
		if key.w == Editor.COUNTERTOP_LAYER and item[0] in Facilities.KITCHEN_APPLIANCES:
			var tile := Vector2i(key.y,key.z)
			var front := tile + Editor.front_step(item[1])
			var kitchen: Room = room_at.get(tile)
			if kitchen != null and kitchen.cells.has(front) and reachable.has(front) and edge(tile,front).is_empty():
				kitchen.kitchen_slots.append({"key":key,"at":front,"face":tile})
			elif kitchen != null and room_has_access(kitchen):
				unreachable_fixtures[key] = true
			continue
		if key.w != 1 and item[0] != Facilities.WARM_POOL:
			continue
		var cell := Vector2i(key.y,key.z)
		var room: Room = room_at.get(cell,outdoor_at.get(cell))
		var kind := Facilities.fixture_kind(item[0])
		if room != null and kind == Facilities.COUCH:
			var seats := couch_seats(editor,key,item,room,reachable)
			room.home_meal_seats.append_array(seats)
			add_movie_seats(seats,item[1],room)
			if seats.is_empty() and room_has_access(room):
				unreachable_fixtures[key] = true
		if room == null or kind not in ["Bed","Fridge","Table","Chair","Mirror",Facilities.MAKEUP_CHAIR,Facilities.BATHTUB,Facilities.WARM_POOL] + Editor.SHOP_FIXTURES + Facilities.FIXTURES + Facilities.LAUNDRY_FIXTURES:
			continue
		var id = item[2] if item.size() > 2 else ""
		var beds: Array[String] = []
		fixture_rooms[key] = room
		room.fixtures[kind] = true
		if kind in [Facilities.PAW_SCALE,Facilities.CINEMA_BIN]:
			if room.reachable_ground.has(cell) if room.outdoors else reachable.has(cell):
				room.service_slots.get_or_add(kind,[]).append({"key":key,"at":cell,"face":cell})
			continue
		if room_has_access(room) and kind != Facilities.WARM_POOL:
			unreachable_fixtures[key] = true
		if kind in [Facilities.EXERCISE_MAT,Facilities.INSTRUCTOR_MAT]:
			if reachable.has(cell):
				var mat := {"key":key,"at":cell,"face":cell}
				room.slots.get_or_add(kind,mat)
				room.service_slots.get_or_add(kind,[]).append(mat)
				unreachable_fixtures.erase(key)
			continue
		if kind == "Register" and not room.structures.any(func(site): return structure_types[site] in [Facilities.CAFE,Facilities.CLOTHES_SHOP]):
			if room.register_id < 0 or not room.structures.any(func(site): return structure_types[site] == Facilities.GROCERY):
				room.register_id = id
			stores[id] = room
		elif kind == "Bed":
			beds = Facilities.bed_ids(item)
			for bed: String in beds:
				room.bed_locations[bed] = key
				bed_rooms[bed] = room
		elif kind == "Fridge":
			fridge_rooms[id] = room
		var front := Editor.front_step(item[1])
		var steps := STEPS
		if kind in Editor.FRONT_ACCESS or kind in Editor.STAFFED_COUNTERS or kind in Editor.CUSTOMER_COUNTERS:
			steps = [front] + STEPS.filter(func(step): return step != front)
		elif kind in Editor.OPERATOR_COUNTERS:
			steps = [-front] + STEPS.filter(func(step): return step != -front)
		var footprint: Array[Vector2i] = editor.cells(key,item)
		if room.outdoors and not footprint.all(func(tile): return room.cells.has(tile)):
			continue
		for tile in footprint:
			for step: Vector2i in steps:
				var access: Vector2i = tile+step
				if step != front and (kind in [Facilities.SLIME_BENCH,Facilities.FITTING_BOOTH,Facilities.SKINCARE_SHELF,Facilities.VANITY] + Facilities.SLIME_STATIONS + Facilities.SKINCARE_STATIONS or (kind in [Facilities.BARBECUE,Facilities.BREAD_DISPLAY] and footprint.size() == 2)):
					continue
				if step != front and kind != Facilities.PRODUCE_DISPLAY and kind in Facilities.LAUNDRY_FIXTURES + Facilities.GROCERY_DISPLAYS + [Facilities.CINEMA_SNACK_STAND,Facilities.STICKER_DISPENSER]:
					continue
				if (item[0] == Facilities.DOUBLE_STUDENT_DESK or kind == Facilities.DRINKING_FOUNTAIN or (kind == "Kiln" and item.size() == 3)) and step != front:
					continue
				if kind == "Picnic table" and step != front and step != -front:
					continue
				var can_approach := room.reachable_ground.has(access) if room.outdoors else reachable.has(access)
				if room.cells.has(access) and can_approach and edge(tile,access).is_empty():
					unreachable_fixtures.erase(key)
					var slot := {"key":key,"at":access,"face":tile,"id":id}
					if kind == Facilities.BAKERY_COUNTER:
						var back: Vector2i = tile-step
						if room.cells.has(back) and reachable.has(back) and edge(tile,back).is_empty():
							slot["back"] = back
					if kind == "Chair":
						var seat := slot.duplicate()
						seat["seat"] = tile
						room.home_meal_seats.append(seat)
					room.slots.get_or_add(kind,slot)
					if kind in Facilities.FIXTURES + Facilities.LAUNDRY_FIXTURES + Facilities.GROCERY_BROWSING + ["Register","Table","Chair","Bed","Mirror",Facilities.MAKEUP_CHAIR,Facilities.BATHTUB,Facilities.WARM_POOL]:
						room.service_slots.get_or_add(kind,[]).append(slot)
					if kind == "Bed":
						room.beds.get_or_add(id,slot)
						if beds.size() == 2:
							var upper := slot.duplicate()
							upper.id = beds[1]
							room.beds.get_or_add(upper.id,upper)
							room.service_slots[kind].append(upper)
					elif kind == "Fridge":
						room.fridges.get_or_add(id,slot)

	for key: Vector4i in pieces:
		if key.w == 1 and pieces[key][0] == "Trolley return" and not fixture_rooms.has(key):
			connect_trolley(key)
	for room in rooms:
		add_table_chair_slots(room)
		room.problem = room_problem(room,Facilities.HOME)
		# The display fridge can fulfill the grocery requirement without adding a household food store.
		if room.register_id >= 0 and room.slots.has(Facilities.GLASS_FRIDGE) and (
			room.structures.is_empty() or structure_types[room.structures[0]] == Facilities.GROCERY):
			room.slots["Fridge"] = room.slots[Facilities.GLASS_FRIDGE]
		room.grocery_problem = room_problem(room,Facilities.GROCERY)
		if room.structures.size() != 1:
			continue
		var type: String = structure_types[room.structures[0]]
		if type == Facilities.CLOTHES_SHOP:
			set_clothes_shop_slots(room)
			continue
		if type == Facilities.MAKEUP:
			set_makeup_slots(room)
			continue
		var data: Dictionary = Facilities.TYPES.get(type,{})
		if not data.has("role"):
			continue
		var fixtures: Array = data.fixtures
		if type in [Facilities.RESTAURANT,Facilities.CINEMA,Facilities.SUSHI]:
			find_guest_seats(editor,room,type)
			if room.guest_seats.is_empty():
				continue
		if type == Facilities.CAFE:
			set_cafe_counter(room)
			continue
		if type == Facilities.SKINCARE:
			room.work_slot = room.slots.get(Facilities.SKINCARE_STATIONS[0],{})
			continue
		if type == Facilities.BAKERY:
			for counter: Dictionary in room.service_slots.get("Takeaway counter",[]):
				var front := Editor.front_step(pieces[counter.key][1])
				if counter.at-counter.face != front:
					continue
				var back: Vector2i = counter.face-front
				if room.service_slots["Takeaway counter"].any(func(slot): return slot.key == counter.key and slot.at == back):
					room.work_slot = counter.merged({"at":back},true)
					room.guest_seats.append(counter)
					break
			continue
		var staff_fixture: String = fixtures[1] if type == "Doctor" else {
			Facilities.GYM:Facilities.INSTRUCTOR_MAT, Facilities.GROCERY:"Register", Facilities.POTTERY:"Pottery worktable",
		}.get(type,fixtures[0])
		var staff_slots: Array = room.service_slots.get(staff_fixture,[])
		if staff_fixture in Editor.STAFFED_COUNTERS:
			# Keep the customer side open when the operator can't reach the back.
			var ranked := [[],[],[]]
			for slot: Dictionary in staff_slots:
				var front := Editor.front_step(pieces[slot.key][1])
				var side: Vector2i = slot.at-slot.face
				ranked[1+side.x*front.x+side.y*front.y].append(slot)
			staff_slots = ranked[0] + ranked[1] + ranked[2]
		elif type == Facilities.SCHOOL:
			staff_slots = staff_slots.duplicate()
			staff_slots.sort_custom(func(a,b):
				var side_a := Editor.front_step(pieces[a.key][1])
				var side_b := Editor.front_step(pieces[b.key][1])
				return a.at-a.face == side_a and b.at-b.face != side_b)
		if type == Facilities.GROCERY:
			var registers: Array = room.service_slots.get("Register",[])
			for staff: Dictionary in staff_slots:
				add_service_station(room,staff,registers)
			if not room.service_stations.is_empty():
				continue
		for staff: Dictionary in staff_slots:
			if data.has("activity"):
				var service: Array = room.guest_seats if not room.guest_seats.is_empty() else room.service_slots.get(fixtures[1],[])
				if not service.any(func(slot): return slot.at != staff.at and (type != "Doctor" or slot.key == staff.key)):
					continue
				if type == "Doctor" and not room.service_slots.get(fixtures[0],[]).any(func(slot): return slot.at != staff.at):
					continue
			if room.work_slot.is_empty():
				room.work_slot = staff
			if type != "Doctor":
				break
			var tiles: Array[Vector2i] = editor.cells(staff.key,pieces[staff.key])
			if tiles.size() == 2 and staff.face == tiles[1] and staff.at != 2*tiles[1]-tiles[0]:
				room.work_slot = staff
				break

		if type == Facilities.RESTAURANT and not room.work_slot.is_empty():
			for option: Dictionary in room.service_slots.get(Facilities.DRINKS,[]):
				if option.at != room.work_slot.at:
					room.waiter_slot = option
					break
	for room: Room in structure_rooms.values():
		if room.outdoors:
			add_table_chair_slots(room)
			if structure_types[room.structures[0]] == Facilities.FARM:
				room.work_slot = room.slots.get(Facilities.CROP_BED,{})
	for room in rooms:
		if (room.structures.any(func(id): return structure_types[id] == Facilities.HOME)
				or (room.structures.is_empty() and not room.bed_locations.is_empty())):
			index_home(room)
	for id: String in structure_types:
		if structure_types[id] == Facilities.HOME and not structure_rooms.has(id):
			var room := Room.new()
			var anchor: Vector2i = editor.structures[id].cell
			for cell: Vector2i in enclosed.get(anchor,[]):
				room.cells[cell] = true
			if not room.cells.is_empty():
				index_home(room)
	nav.home_points = home_points
	path_nav.home_points = home_points

func set_cafe_counter(room) -> void:
	var seats: Array = room.service_slots.get("Café table",[]).filter(func(seat): return seat.has("chair"))
	var machine := Facilities.ESPRESSO_MACHINE
	var counters: Array = room.service_slots.get("Register",[])
	var brew_slots: Array = room.service_slots.get(machine,[]).duplicate()
	brew_slots.sort_custom(func(a,b):
		return a.at-a.face == Editor.front_step(pieces[a.key][1]) and b.at-b.face != Editor.front_step(pieces[b.key][1]))
	for customer: Dictionary in counters:
		var front := Editor.front_step(pieces[customer.key][1])
		for staff: Dictionary in counters:
			if staff.key != customer.key or staff.face != customer.face or staff.at == customer.at:
				continue
			if customer.at-customer.face != front or staff.at-staff.face != -front:
				continue
			if not seats.any(func(seat): return seat.at != staff.at and seat.at != customer.at):
				continue
			for brew: Dictionary in brew_slots:
				if brew.at == customer.at or route(Editor.center(staff.at),Editor.center(brew.at),{},[customer.at]).is_empty():
					continue
				room.espresso_slot = brew
				room.work_slot = staff
				room.cafe_counter = customer
				return

func index_home(room: Room) -> void:
	private_homes.append(room)
	for cell: Vector2i in room.cells:
		home_points[id_at(cell)] = room

func home_at(cell: Vector2i) -> Room:
	return home_points.get(id_at(cell)) if Editor.on_board(cell) else null

func table_at_chair(chair: Vector2i, turn: int, kinds := MEAL_TABLES) -> Vector4i:
	var tile := table_tile_at_chair(chair,turn,kinds)
	return occupied[Vector2i(tile.y,tile.z)] if tile != Editor.NONE else Editor.NONE

func table_tile_at_chair(chair: Vector2i, turn: int, kinds := MEAL_TABLES) -> Vector4i:
	for offset in [0,1,-1,2]:
		var face: Vector2i = chair+STEPS[posmod(2-turn+offset,4)]
		var key: Vector4i = occupied.get(face,Editor.NONE)
		if Facilities.fixture_kind(pieces.get(key,[""])[0]) in kinds and edge(chair,face).is_empty():
			return Vector4i(0,face.x,face.y,1)
	return Editor.NONE

func add_table_chair_slots(room: Room) -> void:
	for option: Dictionary in room.service_slots.get("Chair",[]):
		var tile := table_tile_at_chair(option.face,pieces[option.key][1])
		if tile == Editor.NONE:
			continue
		var face := Vector2i(tile.y,tile.z)
		var key: Vector4i = occupied[face]
		if fixture_rooms.get(key) != room:
			continue
		var kind := Facilities.fixture_kind(pieces[key][0])
		var slot := {"key":key,"at":option.at,"face":face,"id":"","chair":option.key}
		room.slots.get_or_add(kind,slot)
		room.service_slots.get_or_add(kind,[]).push_front(slot)
		unreachable_fixtures.erase(key)

func find_guest_seats(editor: Node3D, room: Room, type: String) -> void:
	var kind := "Cinema seat" if type == Facilities.CINEMA else "Chair"
	for option: Dictionary in room.service_slots.get(kind,[]):
		var chair: Vector2i = option.face
		var turn: int = pieces[option.key][1]
		var front: Vector2i = STEPS[posmod(2-turn,4)]
		var face := chair+front
		if type != Facilities.RESTAURANT and not edge(chair,face).is_empty():
			continue
		var group = face
		if type == Facilities.CINEMA:
			var screen = null
			var side := Vector2i(front.y,-front.x)
			while room.cells.has(face) and edge(face-front,face).is_empty():
				for offset: Vector2i in [Vector2i.ZERO,side,-side]:
					var tile := face+offset
					var key := Vector4i(0,tile.x,tile.y,1)
					var item: Array = pieces.get(key,[""])
					if room.cells.has(tile) and item[0] == "Movie screen" and posmod(item[1]-turn,4) == 2 and (offset == Vector2i.ZERO or edge(face,tile).is_empty()):
						var leader: Vector4i = editor.movie_screens[key][0]
						screen = Vector2i(leader.y,leader.z)
						unreachable_fixtures.erase(key)
						break
				if screen != null:
					break
				if occupied.has(face):
					break
				face += front
			if screen == null:
				continue
			group = screen
			face = chair+front
		elif type == Facilities.SUSHI:
			if not editor.sushi_loops.has(face):
				continue
			group = editor.sushi_loops[face]
			var loop: Array = editor.sushi_loops.keys().filter(func(tile): return editor.sushi_loops[tile] == group)
			if loop.any(func(tile): return not room.cells.has(tile)):
				continue
			room.slots["Sushi belt"] = option
			for tile: Vector2i in loop:
				unreachable_fixtures.erase(Vector4i(0,tile.x,tile.y,1))
		else:
			var table := table_at_chair(chair,turn,["Dining table"])
			if fixture_rooms.get(table) != room:
				continue
			face = Vector2i(table.y,table.z)
			group = face
		if type != Facilities.SUSHI:
			unreachable_fixtures.erase(Vector4i(0,group.x,group.y,1))
		var seat := option.duplicate()
		seat["seat"] = chair
		seat["group"] = group
		seat["face"] = face
		room.guest_seats.append(seat)

func couch_seats(editor: Node3D, key: Vector4i, item: Array, room: Room, reachable: Dictionary) -> Array[Dictionary]:
	var front: Vector2i = STEPS[posmod(2-item[1],4)]
	var seats: Array[Vector2i] = editor.cells(key,item)
	var options: Array[Dictionary] = []
	for index in seats.size():
		var seat := seats[index]
		var at := seat+front
		if room.cells.has(seat) and room.cells.has(at) and reachable.has(at) and edge(seat,at).is_empty():
			options.append({"key":key,"at":at,"face":seat,"seat":seat,"index":index})
	return options

func add_movie_seats(seats: Array[Dictionary], turn: int, room: Room) -> void:
	if seats.size() != 2:
		return
	var front: Vector2i = STEPS[posmod(2-turn,4)]
	var screens := {}
	for seat: Dictionary in seats:
		var tile: Vector2i = seat.at
		while room.cells.has(tile) and edge(tile-front,tile).is_empty():
			var screen_key: Vector4i = occupied.get(tile,Vector4i(0,tile.x,tile.y,1))
			var screen: Array = pieces.get(screen_key,[""])
			if screen[0] in Facilities.TVS and posmod(screen[1]-turn,4) == 2:
				screens[screen_key] = true
			if occupied.has(tile):
				break
			tile += front
	if screens.is_empty():
		return
	for seat: Dictionary in seats:
		var option := seat.duplicate()
		option["screen"] = screens.keys()[0]
		movie_seats.append(option)

func find_fishing_spots(editor: Node3D) -> void:
	for key: Vector4i in pieces:
		if pieces[key][0] not in ["Water","Pond"]:
			continue
		for water: Vector2i in editor.cells(key,pieces[key]):
			if enclosed.has(water):
				continue
			for step: Vector2i in STEPS:
				var shore := water+step
				if BOARD.has_point(shore) and nav.has_point(id_at(shore)) and not asphalt.has(shore) and not enclosed.has(shore) and edge(water,shore).is_empty():
					fishing_spots.append({"key":key,"at":shore,"face":water,"id":""})

func set_makeup_slots(room: Room) -> void:
	var mirrors: Array = room.service_slots.get("Mirror",[])
	var chairs: Array = room.service_slots.get(Facilities.MAKEUP_CHAIR,[])
	for staff: Dictionary in chairs:
		if not mirrors.any(func(mirror): return Vector2(mirror.face-staff.face).length_squared() <= 2.0):
			continue
		add_service_station(room,staff,chairs)

func add_service_station(room: Room, staff: Dictionary, guests: Array) -> void:
	if room.service_stations.any(func(station): return station.staff.key == staff.key or staff.at in [station.staff.at,station.guest.at]):
		return
	for guest: Dictionary in guests:
		if guest.key != staff.key or guest.at == staff.at:
			continue
		if room.service_stations.any(func(station): return guest.at in [station.staff.at,station.guest.at]):
			continue
		if room.service_stations.is_empty():
			room.work_slot = staff
		room.service_stations.append({"staff":staff,"guest":guest})
		return

func map_outdoor_access(room: Room, farmer_can_open_gate: bool) -> void:
	for tile: Vector2i in room.cells:
		for step: Vector2i in STEPS:
			var outside := tile+step
			var gate: Array = pieces.get(Editor.edge_key(tile,outside),[""])
			if room.cells.has(outside) or enclosed.has(outside):
				continue
			var passable := connected(tile,outside)
			if farmer_can_open_gate and gate[0] in Editor.GATES and not Editor.gate_is_open(gate):
				passable = Editor.WORLD.has_point(outside) and nav.has_point(id_at(tile)) \
					and nav.has_point(id_at(outside)) and street_allows(tile,outside)
			if passable:
				room.entrances.append(tile)
				room.reachable_ground[tile] = true
				break
	var queue := room.entrances.duplicate()
	for tile: Vector2i in queue:
		for step: Vector2i in STEPS:
			var neighbor := tile+step
			if room.cells.has(neighbor) and not room.reachable_ground.has(neighbor) and connected(tile,neighbor):
				room.reachable_ground[neighbor] = true
				queue.append(neighbor)

func room_has_access(room: Room) -> bool:
	return room.structures.size() <= 1 and not room.entrances.is_empty()

func room_has_shared_lift(room: Room) -> bool:
	return room != null and room.cells.keys().any(
		func(cell): return lift_links.has(cell) and Editor.lift_at(pieces,cell) == Editor.LIFT)

func room_access_issue(room: Room) -> String:
	if room.structures.size() > 1:
		return "Separate the designated structures"
	if room_has_access(room):
		return ""
	if room.outdoors:
		return "Leave a clear way in from outside"
	if room.cells.keys().all(func(cell): return Editor.story_of(cell) > 0):
		return "Connect this story to a road entrance with lifts"
	return "Add an exterior door" if room.doors.is_empty() else "Connect the door to a road or sidewalk"

static func playground_has_equipment(room: Room) -> bool:
	return room != null and Facilities.PLAY_EQUIPMENT.any(func(item): return room.slots.has(item))

func room_problem(room: Room, type: String, for_move_in := true) -> String:
	if not room.structures.is_empty() and (room.structures.size() > 1 or structure_types[room.structures[0]] != type):
		return "This room is assigned to another structure"
	var access_issue := room_access_issue(room)
	if not access_issue.is_empty():
		return access_issue
	if type == Facilities.SHARED_LOBBY and not room_has_shared_lift(room):
		return "Connect matching shared lifts"
	if type == Facilities.PLAYGROUND:
		return "" if playground_has_equipment(room) else "Add one reachable piece of play equipment"
	for item: String in Facilities.TYPES[type].fixtures:
		if item == Facilities.BATHTUB and not for_move_in:
			continue
		if not room.slots.has(item) and not (item in ["Dining table","Movie screen"] and not room.guest_seats.is_empty()):
			return "Add a reachable " + item.to_lower()
	return ""

func set_clothes_shop_slots(room: Room) -> void:
	for customer: Dictionary in room.service_slots.get("Register",[]):
		var front := Editor.front_step(pieces[customer.key][1])
		if customer.at-customer.face != front:
			continue
		for staff: Dictionary in room.service_slots["Register"]:
			if staff.key != customer.key or staff.at-staff.face != -front:
				continue
			for mirror: Dictionary in room.service_slots.get("Fitting mirror",[]):
				var facing := Editor.front_step(pieces[mirror.key][1])
				if mirror.at-mirror.face != facing or mirror.at in [staff.at,customer.at]:
					continue
				for booth: Dictionary in room.service_slots.get(Facilities.FITTING_BOOTH,[]):
					if booth.at in [mirror.at,staff.at,customer.at]:
						continue
					for step: Vector2i in [facing,Vector2i(-facing.y,facing.x),Vector2i(facing.y,-facing.x)]:
						var assistant: Vector2i = mirror.at+step
						if assistant in [booth.at,customer.at] or not room.cells.has(assistant) or not connected(mirror.at,assistant):
							continue
						if route(Editor.center(booth.at),Editor.center(mirror.at),{},[assistant]).is_empty():
							continue
						room.work_slot = staff
						room.fitting = {"booth":booth,"mirror":mirror,"assistant":assistant,"register":customer}
						return

func structure_id(cell: Vector2i) -> String:
	var room: Room = room_at.get(cell)
	if room != null and room.structures.size() == 1:
		return room.structures[0]
	if structure_at.has(cell):
		return structure_at[cell]
	if outdoor_at.has(cell):
		return outdoor_at[cell].structures[0]
	if room == null and enclosed.has(cell):
		for anchor: Vector2i in structure_at:
			if anchor in enclosed[cell]:
				return structure_at[anchor]
	return ""

func structure_cells(id: String, anchor: Vector2i) -> Array:
	var room: Room = structure_rooms.get(id)
	var cells: Array = room.cells.keys() if room != null else enclosed.get(anchor,[anchor])
	if cells.any(func(cell): return structure_at.get(cell,id) != id):
		return []
	return cells

func surface(cell: Vector2i) -> String:
	return pieces.get(Vector4i(0,cell.x,cell.y,0),["",0])[0]

func edge(a: Vector2i,b: Vector2i) -> String:
	var item: Array = pieces.get(Editor.edge_key(a,b),[""])
	if Editor.gate_is_open(item):
		return ""
	return "Door" if item[0] in Editor.WALKTHROUGH_DOORS else item[0]

func find_paving(road_border: Dictionary) -> void:
	var queue: Array[Vector2i] = []
	for cell: Vector2i in road_border:
		if not blocked(cell) and not room_at.has(cell):
			queue.append(cell)
			paving[cell] = true
	for cell in queue:
		for step: Vector2i in STEPS:
			var neighbor := cell+step
			if BOARD.has_point(neighbor) and not paving.has(neighbor) and not blocked(neighbor) and surface(neighbor) in Editor.OUTDOOR_PATHS and edge(cell,neighbor).is_empty():
				paving[neighbor] = true
				queue.append(neighbor)

func blocked(cell: Vector2i) -> bool:
	if lap_water.has(cell) or bus_parking.has(cell):
		return true
	if not occupied.has(cell):
		return false
	var item: String = pieces[occupied[cell]][0]
	return item not in Editor.RAMP_RISE and item not in [Facilities.PAW_SCALE,Facilities.EXERCISE_MAT,Facilities.INSTRUCTOR_MAT] + Editor.SCOOTERS + Facilities.BINS and (enclosed.has(cell) or item not in Editor.OUTDOOR_LIGHTS)

func id_at(cell: Vector2i) -> int:
	return (cell.y-BOARD.position.y)*BOARD.size.x + cell.x-BOARD.position.x

func build_navigation(sidewalks: Dictionary) -> void:
	var walkable: Array[Vector2i] = []
	for x in range(BOARD.position.x,BOARD.end.x):
		for z in range(BOARD.position.y,BOARD.end.y):
			var cell := Vector2i(x,z)
			if not blocked(cell) and (not asphalt.has(cell) or crossings.has(cell)):
				walkable.append(cell)
				if not sidewalks.has(cell) and not asphalt.has(cell) and not enclosed.has(cell) and surface(cell).is_empty():
					grass[id_at(cell)] = true
	for key: Vector4i in pieces:
		var cell := Vector2i(key.y,key.z)
		if key.w == 0 and Editor.story_of(cell) > 0 and Editor.floor_at(pieces,cell) and not blocked(cell):
			walkable.append(cell)
	for cell in walkable:
		nav.add_point(id_at(cell),Editor.center(cell))
	for cell in walkable:
		for step: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			var neighbor := cell+step
			if not Editor.on_board(neighbor) or not nav.has_point(id_at(neighbor)):
				continue
			if not street_allows(cell,neighbor):
				continue
			var wall := edge(cell,neighbor)
			if wall == "Door":
				var a: Room = room_at.get(cell)
				var b: Room = room_at.get(neighbor)
				if Editor.story_of(cell) == 0 and ((a == null and b != null and not paving.has(cell)) or (b == null and a != null and not paving.has(neighbor))):
					continue
			elif not wall.is_empty():
				continue
			nav.connect_points(id_at(cell),id_at(neighbor))
		var above := cell+Editor.STORY_OFFSET
		if not Editor.lift_connects(pieces,cell,above) or not nav.has_point(id_at(above)):
			continue
		if Editor.lift_at(pieces,cell) == Editor.PRIVATE_LIFT and (not room_at.has(cell) or room_at[cell] != room_at.get(above)):
			continue
		nav.connect_points(id_at(cell),id_at(above))
		lift_links.get_or_add(cell,[]).append(above)
		lift_links.get_or_add(above,[]).append(cell)

	if grass.is_empty() or grass.size() == nav.get_point_count():
		return
	for id in nav.get_point_ids():
		path_nav.add_point(id,nav.get_point_position(id),GRASS_COST if grass.has(id) else 1.0)
	for id in nav.get_point_ids():
		for neighbor in nav.get_point_connections(id):
			if id < neighbor:
				path_nav.connect_points(id,neighbor)

func street_allows(a: Vector2i, b: Vector2i) -> bool:
	if a == b:
		return true
	if bus_parking.has(b):
		return false
	var step := (b-a).abs()
	for cell: Vector2i in [a,b]:
		if asphalt.has(cell) and crossings.get(cell) != step:
			return false
	return true

func connected(a: Vector2i, b: Vector2i) -> bool:
	return Editor.on_board(a) and Editor.on_board(b) and nav.has_point(id_at(a)) and nav.has_point(id_at(b)) and nav.are_points_connected(id_at(a),id_at(b))

func connect_trolley(key: Vector4i) -> void:
	var face := Vector2i(key.y,key.z)
	var best: Room
	var target := Vector2i.ZERO
	var distance := 7
	var nearest: Room
	var nearest_distance := 5
	for room in rooms:
		if room.register_id < 0 and not room.structures.any(func(id): return structure_types[id] == Facilities.GROCERY):
			continue
		for door in room.doors:
			var gap := absi(door.x-face.x)+absi(door.y-face.y)
			if gap < nearest_distance:
				nearest_distance = gap
				nearest = room
	for room in stores.values():
		for door in room.entrances:
			if absi(door.x-face.x)+absi(door.y-face.y) >= distance:
				continue
			for step: Vector2i in STEPS:
				var access := face+step
				if not BOARD.has_point(access) or room_at.has(access) or not nav.has_point(id_at(access)) or not edge(face,access).is_empty():
					continue
				var path := nav.get_id_path(id_at(door),id_at(access))
				if not path.is_empty() and path.size() < distance:
					best = room
					target = access
					distance = path.size()
	if best != null:
		var front := face+Editor.front_step(pieces[key][1])
		if BOARD.has_point(front) and not room_at.has(front) and edge(face,front).is_empty() and nav.has_point(id_at(front)):
			for door: Vector2i in best.entrances:
				if not nav.get_id_path(id_at(door),id_at(front)).is_empty():
					target = front
					break
		best.slots.get_or_add("Trolley return",{"key":key,"at":target,"face":face,"id":""})
		nearest = best
	if nearest != null:
		nearest.fixtures["Trolley return"] = true
		fixture_rooms[key] = nearest
		if best == null and room_has_access(nearest):
			unreachable_fixtures[key] = true

func farm_route(start: Vector3, destination: Vector3, farm: String, blocked_homes: Dictionary) -> Array[Vector3]:
	var added: Array[Vector2i] = []
	for key: Vector4i in pieces:
		if pieces[key][0] not in Editor.GATES or Editor.gate_is_open(pieces[key]):
			continue
		var cell := Vector2i(key.y,key.z)
		var other := cell-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
		if farm not in [structure_id(cell),structure_id(other)] or not Editor.on_board(cell) or not Editor.on_board(other):
			continue
		var ids := Vector2i(id_at(cell),id_at(other))
		if not nav.has_point(ids.x) or not nav.has_point(ids.y) or not street_allows(cell,other):
			continue
		nav.connect_points(ids.x,ids.y)
		if path_nav.get_point_count() > 0:
			path_nav.connect_points(ids.x,ids.y)
		added.append(ids)
	# The extra links exist only during the farmer's route search.
	var points := route(start,destination,blocked_homes)
	for ids in added:
		nav.disconnect_points(ids.x,ids.y)
		if path_nav.get_point_count() > 0:
			path_nav.disconnect_points(ids.x,ids.y)
	return points

func route(start: Vector3, destination: Vector3, blocked_homes := {}, blocked_room: Array = [], ignore_shop_locks := false) -> Array[Vector3]:
	nav.ignore_shop_locks = ignore_shop_locks
	path_nav.ignore_shop_locks = ignore_shop_locks
	nav.blocked_homes = blocked_homes
	path_nav.blocked_homes = blocked_homes
	var blocked_points := {}
	for cell: Vector2i in blocked_room:
		blocked_points[id_at(cell)] = true
	nav.blocked_room = blocked_points
	path_nav.blocked_room = blocked_points
	nav.neighbor_filter_enabled = not blocked_homes.is_empty() or not blocked_points.is_empty() or not nav.closed_shops.is_empty()
	path_nav.neighbor_filter_enabled = nav.neighbor_filter_enabled
	var points := _find_route(start,destination)
	nav.neighbor_filter_enabled = false
	path_nav.neighbor_filter_enabled = false
	nav.ignore_shop_locks = false
	path_nav.ignore_shop_locks = false
	return points

func _find_route(start: Vector3, destination: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var story := Editor.story_at(start.y)
	var bounds := Editor.story_bounds(story)
	var from := Editor.cell_at(start).clamp(bounds.position,bounds.end-Vector2i.ONE)
	var to := Editor.cell_at(destination)
	if not Editor.on_board(to) or not nav.has_point(id_at(to)) or nav.blocked_homes.has(home_at(to)):
		return points
	var start_id := id_at(from)
	if not nav.has_point(start_id):
		start_id = nav.get_closest_point(Editor.center(from))
		if start_id >= 0 and nav._filter_neighbor(id_at(from),start_id):
			start_id = -1
			var distance := INF
			for point: int in nav.get_point_ids():
				var at := nav.get_point_position(point)
				if Editor.story_at(at.y) != story or nav._filter_neighbor(id_at(from),point):
					continue
				var gap := at.distance_squared_to(start)
				if gap < distance:
					distance = gap
					start_id = point
		if start_id >= 0 and Editor.story_at(nav.get_point_position(start_id).y) != story:
			return points
	if start_id < 0:
		return points
	var path := nav.get_id_path(start_id,id_at(to))
	if path.is_empty():
		return points
	if path_nav.get_point_count() > 0:
		for index in range(1,path.size()-1):
			if not grass.has(path[index]):
				continue
			var preferred := path_nav.get_id_path(start_id,id_at(to))
			var from_center := nav.get_point_position(start_id)
			var ends := start.distance_to(from_center) + destination.distance_to(Editor.center(to))
			var direct_length := (path.size()-1)*Editor.STEP + ends
			var preferred_length := (preferred.size()-1)*Editor.STEP + ends
			if direct_length > preferred_length*SHORTCUT_RATIO + .0001:
				path = preferred
			break
	for id in path:
		points.append(nav.get_point_position(id))
	points.append(destination)
	return points
