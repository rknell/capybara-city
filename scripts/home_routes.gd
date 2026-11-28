extends RefCounted

const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Editor.Facilities
const BOARD := Editor.WORLD
const STEPS := Editor.STEPS
const MEAL_TABLES := ["Table","Café table","Dining table"]

class Room:
	var cells := {}
	var entrances: Array[Vector2i] = []
	var doors: Array[Vector2i] = []
	var fixtures := {}
	var service_slots := {}
	var work_slot := {}
	var makeup_slots: Array[Dictionary] = []
	var structures: Array[String] = []
	var slots := {}
	var beds := {}
	var bed_locations := {}
	var fridges := {}
	var problem := ""
	var grocery_problem := ""
	var register_id := -1

var pieces: Dictionary
var rooms: Array[Room] = []
var room_at := {}
var bed_rooms := {}
var stores := {}
var fixture_rooms := {}
var structure_rooms := {}
var structure_at := {}
var structure_types := {}
var enclosed := {}
var occupied: Dictionary
var paving := {}
var asphalt: Dictionary
var crossings: Dictionary
var nav := AStar2D.new()

func _init(editor: Node3D) -> void:
	pieces = editor.pieces
	occupied = editor.occupied_cells
	asphalt = editor.asphalt
	crossings = editor.crossings
	for id: String in editor.structures:
		var cell: Vector2i = editor.structures[id].cell
		structure_at[cell] = id
		structure_types[id] = editor.structures[id].type
	find_rooms()
	for id: String in editor.structures:
		var cell: Vector2i = editor.structures[id].cell
		var room: Room = room_at.get(cell)
		if room != null:
			room.structures.append(id)
			structure_rooms[id] = room
	find_paving(editor.sidewalks)
	build_navigation()
	var reachable := {}
	for room in rooms:
		for cell in room.cells:
			for step: Vector2i in STEPS:
				var neighbor: Vector2i = cell + step
				if edge(cell,neighbor) == "Door" and not room_at.has(neighbor):
					room.doors.append(cell)
					if paving.has(neighbor) and connected(cell,neighbor):
						room.entrances.append(cell)
		var queue := room.entrances.duplicate()
		for cell in queue:
			reachable[cell] = true
		for cell in queue:
			for step: Vector2i in STEPS:
				var neighbor: Vector2i = cell + step
				if room.cells.has(neighbor) and not reachable.has(neighbor) and connected(cell,neighbor):
					reachable[neighbor] = true
					queue.append(neighbor)

	for key: Vector4i in pieces:
		if key.w != 1:
			continue
		var item: Array = pieces[key]
		var cell := Vector2i(key.y,key.z)
		var room: Room = room_at.get(cell)
		if room == null or item[0] not in ["Bed","Fridge","Table","Mirror",Facilities.MAKEUP_CHAIR] + Editor.SHOP_FIXTURES + Facilities.FIXTURES:
			continue
		var id = item[2] if item.size() > 2 else ""
		fixture_rooms[key] = room
		room.fixtures[item[0]] = true
		if item[0] == "Register":
			room.register_id = id
			stores[id] = room
		elif item[0] == "Bed":
			room.bed_locations[id] = key
			bed_rooms[id] = room
		for tile in editor.cells(key,item):
			for step: Vector2i in STEPS:
				var access: Vector2i = tile+step
				if room.cells.has(access) and reachable.has(access) and edge(tile,access).is_empty():
					var slot := {"key":key,"at":access,"face":tile,"id":id}
					room.slots.get_or_add(item[0],slot)
					if item[0] in Facilities.FIXTURES + ["Register","Table","Bed","Mirror",Facilities.MAKEUP_CHAIR]:
						room.service_slots.get_or_add(item[0],[]).append(slot)
					if item[0] in ["Bed","Fridge"]:
						var furniture := room.beds if item[0] == "Bed" else room.fridges
						furniture.get_or_add(id,slot)

	for key: Vector4i in pieces:
		if key.w == 1 and pieces[key][0] == "Trolley return" and not fixture_rooms.has(key):
			connect_trolley(key)
	for room in rooms:
		room.problem = room_problem(room,Facilities.HOME)
		room.grocery_problem = room_problem(room,Facilities.GROCERY)
		if room.structures.size() != 1:
			continue
		var type: String = structure_types[room.structures[0]]
		if type == Facilities.MAKEUP:
			set_makeup_slots(room)
			continue
		var data: Dictionary = Facilities.TYPES[type]
		if not data.has("role"):
			continue
		var fixtures: Array = data.fixtures
		var staff_fixture: String = "Register" if type == Facilities.GROCERY else (fixtures[1] if type == "Doctor" else fixtures[0])
		for staff: Dictionary in room.service_slots.get(staff_fixture,[]):
			if data.has("activity"):
				var service: Array = room.service_slots.get(fixtures[1],[])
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

func set_makeup_slots(room: Room) -> void:
	var mirrors: Array = room.service_slots.get("Mirror",[])
	var chairs: Array = room.service_slots.get(Facilities.MAKEUP_CHAIR,[])
	for staff: Dictionary in chairs:
		if not mirrors.any(func(mirror): return Vector2(mirror.face-staff.face).length_squared() <= 2.0):
			continue
		for guest: Dictionary in chairs:
			if guest.key == staff.key and guest.at != staff.at:
				room.makeup_slots.append(guest)
		if not room.makeup_slots.is_empty():
			room.work_slot = staff
			return

func room_problem(room: Room, type: String) -> String:
	if not room.structures.is_empty() and (room.structures.size() > 1 or structure_types[room.structures[0]] != type):
		return "This room is assigned to another structure"
	if room.entrances.is_empty():
		return "Connect a clear door to a road or sidewalk with path tiles"
	for item: String in Facilities.TYPES[type].fixtures:
		if not room.slots.has(item):
			return "Add a reachable " + item.to_lower()
	return ""

func structure_id(cell: Vector2i) -> String:
	var room: Room = room_at.get(cell)
	if room != null and room.structures.size() == 1:
		return room.structures[0]
	if structure_at.has(cell):
		return structure_at[cell]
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
	return pieces.get(Editor.edge_key(a,b),["",0])[0]

func find_rooms() -> void:
	if not pieces.keys().any(func(key: Vector4i): return key.w >= 2):
		return
	var search := BOARD.grow(1)
	var visited := {}
	# The padded border connects all outdoor areas around the buildable grid.
	enclosure(search.position,search,visited)
	var starts: Array[Vector2i] = []
	for key: Vector4i in pieces:
		if key.w == 0 and pieces[key][0] in Editor.FLOOR_FINISHES:
			starts.append(Vector2i(key.y,key.z))
	for start: Vector2i in structure_at:
		starts.append(start)
	for start in starts:
		if visited.has(start):
			continue
		var inside := enclosure(start,search,visited)
		for cell in inside:
			enclosed[cell] = inside
		if not inside.all(func(cell: Vector2i): return surface(cell) in Editor.FLOOR_FINISHES):
			continue
		var room := Room.new()
		rooms.append(room)
		for cell in inside:
			room.cells[cell] = true
			room_at[cell] = room

	# Doors inside a building join adjacent finished rooms into one household.
	for key: Vector4i in pieces:
		if pieces[key][0] != "Door":
			continue
		var cell := Vector2i(key.y,key.z)
		var a: Room = room_at.get(cell)
		var b: Room = room_at.get(cell-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN))
		if a == null or b == null or a == b:
			continue
		for tile in b.cells:
			a.cells[tile] = true
			room_at[tile] = a
		rooms.erase(b)

func enclosure(start: Vector2i, bounds: Rect2i, visited: Dictionary) -> Array[Vector2i]:
	var queue: Array[Vector2i] = [start]
	visited[start] = true
	for cell in queue:
		for step: Vector2i in STEPS:
			var neighbor := cell+step
			if bounds.has_point(neighbor) and not visited.has(neighbor) and edge(cell,neighbor).is_empty():
				visited[neighbor] = true
				queue.append(neighbor)
	return queue

func find_paving(sidewalks: Dictionary) -> void:
	var queue: Array[Vector2i] = []
	for cell: Vector2i in sidewalks:
		if not blocked(cell) and not room_at.has(cell):
			queue.append(cell)
			paving[cell] = true
	for cell in queue:
		for step: Vector2i in STEPS:
			var neighbor := cell+step
			if BOARD.has_point(neighbor) and not paving.has(neighbor) and not blocked(neighbor) and edge(cell,neighbor).is_empty() and surface(neighbor) == "Path":
				paving[neighbor] = true
				queue.append(neighbor)

func blocked(cell: Vector2i) -> bool:
	return occupied.has(cell)

func id_at(cell: Vector2i) -> int:
	return (cell.y-BOARD.position.y)*BOARD.size.x + cell.x-BOARD.position.x

func build_navigation() -> void:
	for x in range(BOARD.position.x,BOARD.end.x):
		for z in range(BOARD.position.y,BOARD.end.y):
			var cell := Vector2i(x,z)
			if not blocked(cell) and (not asphalt.has(cell) or crossings.has(cell)):
				nav.add_point(id_at(cell),Vector2(cell))
	for x in range(BOARD.position.x,BOARD.end.x):
		for z in range(BOARD.position.y,BOARD.end.y):
			var cell := Vector2i(x,z)
			if not nav.has_point(id_at(cell)):
				continue
			for step: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
				var neighbor := cell+step
				if not BOARD.has_point(neighbor) or not nav.has_point(id_at(neighbor)):
					continue
				if not street_allows(cell,neighbor):
					continue
				var wall := edge(cell,neighbor)
				if wall == "Door":
					var a: Room = room_at.get(cell)
					var b: Room = room_at.get(neighbor)
					if (a == null and b != null and not paving.has(cell)) or (b == null and a != null and not paving.has(neighbor)):
						continue
				elif not wall.is_empty():
					continue
				nav.connect_points(id_at(cell),id_at(neighbor))

func street_allows(a: Vector2i, b: Vector2i) -> bool:
	if a == b:
		return true
	var step := (b-a).abs()
	for cell: Vector2i in [a,b]:
		if asphalt.has(cell) and crossings.get(cell) != step:
			return false
	return true

func connected(a: Vector2i, b: Vector2i) -> bool:
	return BOARD.has_point(a) and BOARD.has_point(b) and nav.has_point(id_at(a)) and nav.has_point(id_at(b)) and nav.are_points_connected(id_at(a),id_at(b))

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
		best.slots.get_or_add("Trolley return",{"key":key,"at":target,"face":face,"id":""})
		nearest = best
	if nearest != null:
		nearest.fixtures["Trolley return"] = true
		fixture_rooms[key] = nearest

func route(start: Vector3, destination: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var from := Editor.cell_at(start).clamp(BOARD.position,BOARD.end-Vector2i.ONE)
	var to := Editor.cell_at(destination)
	if not BOARD.has_point(to) or not nav.has_point(id_at(to)):
		return points
	var start_id := id_at(from)
	if not nav.has_point(start_id):
		start_id = nav.get_closest_point(Vector2(from))
	if start_id < 0:
		return points
	var path := nav.get_point_path(start_id,id_at(to))
	for cell in path:
		points.append(Editor.center(Vector2i(cell)))
	if not points.is_empty():
		points.append(destination)
	return points
