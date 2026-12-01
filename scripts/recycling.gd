extends RefCounted

const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Models = preload("res://scripts/recycling_art.gd")
const BIN_FULL := 3
const COLLECTION_DAYS := 3
const PILE_LIMIT := 7
const FARM_COMPOST_CAPACITY := 3
const KART_CAPACITY := 2
const CAPACITY := KART_CAPACITY+5
const PROCESS_SECONDS := 8.0
const KART_SPEED := 2.15
const DRIVER_SEAT := Vector3(0,.183,.069)

enum Run { BOARD, DRIVE, PICKUP, LIFT, CARRY, TOSS, UNLOAD }

var home: Node
var layer: Node3D
var buildings := {}
var property_ids := {}
var centres := {}
var local_piles := {}
var rubbish := {}
var batches := {}
var processing := {}
var fertiliser := {}
var fertilising := {}
var collecting := {}
var collection_at := {}
var full_since := {}
var last_round := {}
var roads := AStar2D.new()
var stops: Array[Dictionary] = []
var drive_on_left := true

func setup(city: Node) -> void:
	home = city
	layer = Node3D.new()
	layer.name = "RecyclingService"
	home.add_child(layer)

func refresh() -> void:
	for worker in collecting.keys():
		cancel(worker,false)
	for farmer in fertilising.keys():
		cancel(farmer)
	for garage: Dictionary in centres.values():
		if is_instance_valid(garage.compost):
			garage.compost.hide()
	for entry: Dictionary in buildings.values():
		if is_instance_valid(entry.get("pile")):
			entry.pile.free()
	home.editor.clear(layer)
	centres.clear()
	local_piles.clear()
	buildings.clear()
	property_ids.clear()
	rebuild_roads()
	for id: String in home.graph.structure_types:
		var type: String = home.facility_type(id)
		var room = home.graph.structure_rooms.get(id)
		if room != null and type in [Facilities.FARM,Facilities.GARDEN]:
			add_local_pile(id,room,type)
		if type != Facilities.RECYCLING or room == null or room.work_slot.is_empty():
			continue
		var garage := find_garage(room)
		if garage.is_empty():
			continue
		var kart := Models.kart(layer)
		garage.kart = kart
		var trailer := Models.trailer(kart)
		garage.trailer = trailer
		garage.cargo = [kart.get_node("Cargo"),trailer.get_node("Cargo")]
		garage.tailgates = [kart.get_node("Tailgate"),trailer.get_node("Tailgate")]
		garage.wheels = kart.get_children().filter(func(part): return part.is_in_group("recycling_wheel"))
		garage.wheels.append_array(trailer.get_children().filter(func(part): return part.is_in_group("recycling_wheel")))
		park_kart(garage)
		var machine: Node3D = home.editor.nodes[room.work_slot.key]
		var compost_bay := machine.get_node("CompostBay") as Node3D
		var toward := Editor.center(room.work_slot.at)-machine.global_position
		compost_bay.global_rotation.y = atan2(toward.x,toward.z)
		garage.compost = compost_bay.get_node("CompostPile")
		Editor.mark_loose_item(garage.compost,func():
			return "Compost pile. The recycling centre turns collected scraps into fertiliser. Farmers can collect it for their fields.")
		var chimney := machine.to_global(Vector3(.17,1.50,-.14))
		var smoke := Node3D.new()
		layer.add_child(smoke)
		smoke.position = chimney
		for i in 5:
			var puff := Models.Art.oval(smoke,Vector3.ZERO,Vector3.ONE,["ebeadf","d9dfd4","f4eee0"][i%3])
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.hide()
		garage.smoke = smoke
		centres[id] = garage
		draw_compost(id)
	for room in home.graph.rooms:
		if room.structures.size() == 1:
			var id: String = room.structures[0]
			var type: String = home.facility_type(id)
			if type != Facilities.RECYCLING and Facilities.TYPES.has(type):
				add_building(id,room)
		elif room.structures.is_empty() and (not room.bed_locations.is_empty() or room.register_id >= 0):
			var tile: Vector2i = room.cells.keys()[0]
			add_building("room:%d:%d" % [tile.x,tile.y],room)
	for id: String in home.editor.outdoor_areas:
		if home.facility_type(id) != Facilities.BUS_DEPOT and home.graph.structure_rooms.has(id):
			add_building(id,home.graph.structure_rooms[id])
	for id: String in buildings:
		draw_waste(id)

func add_local_pile(id: String, room, type: String) -> void:
	var best := -INF
	var at := Vector3.ZERO
	var offset := Vector3.ZERO
	for tile: Vector2i in room.reachable_ground:
		if home.editor.occupied_cells.has(tile):
			continue
		var edges := Editor.STEPS.filter(func(step): return not room.cells.has(tile+step))
		var score := float(edges.size())-float(tile.distance_squared_to(room.work_slot.get("at",tile)))*.01
		if tile in room.entrances:
			score -= 4.0
		if score > best:
			best = score
			at = Editor.center(tile)
			var side: Vector2i = edges.front() if not edges.is_empty() else Vector2i.RIGHT
			offset = Vector3(side.x,0,side.y)*.18
	if best == -INF:
		return
	var bin_ := Models.compost_bin(layer)
	bin_.position = at+offset
	bin_.rotation.y = atan2(-offset.x,-offset.z)
	local_piles[id] = {"at":at-offset,"soil":bin_.position,"compost":bin_.get_node("CompostPile")}
	Editor.mark_loose_item(local_piles[id].compost,func():
		return "Compost pile. Gardeners use it to fertilise their vegetable beds." if type == Facilities.GARDEN \
			else "Compost pile. Farmers use it to fertilise their fields.")
	if type == Facilities.GARDEN:
		fertiliser.get_or_add(id,1)
	draw_compost(id)

func find_garage(room) -> Dictionary:
	for bay: Vector2i in room.cells:
		if Editor.story_of(bay) > 0:
			continue
		for step: Vector2i in Editor.STEPS:
			var doorstep := bay+step
			var shoulder: Variant = home.editor.service_shoulder(doorstep,step)
			if shoulder == null:
				continue
			var key := Editor.edge_key(bay,doorstep)
			var panel: Array = home.editor.pieces.get(key,[""])
			if panel[0] != Facilities.ROLLER_DOOR or panel[1] != 0:
				continue
			var span := Editor.roller_span(key)
			var across := Vector2i(span.y,span.z)
			var second_bay := bay+across
			var second_key := key+span
			if home.editor.pieces.get(second_key,[]) != [Facilities.ROLLER_DOOR,1] \
					or home.editor.service_shoulder(second_bay+step,step) != shoulder+across:
				continue
			var bays := [bay,second_bay,bay-step,second_bay-step]
			if not bays.all(func(tile): return room.cells.has(tile) and not home.editor.occupied_cells.has(tile)):
				continue
			if not home.graph.edge(bay,second_bay).is_empty() or not home.graph.edge(bay,bay-step).is_empty() \
					or not home.graph.edge(second_bay,second_bay-step).is_empty():
				continue
			var first_shutter: Node3D = home.editor.nodes[key].get_node("Curtain")
			var second_shutter: Node3D = home.editor.nodes[second_key].get_node("Curtain")
			return {"bay":bay,"doorstep":doorstep,"shoulder":shoulder,"road":shoulder+step,"across":across,"inside":bays,
				"yaw":atan2(step.x,step.y),"shutters":[first_shutter,second_shutter],"open":false}
	return {}

func add_building(id: String, room) -> void:
	property_ids[room] = id
	var bins: Array = room.service_slots.get(Facilities.CINEMA_BIN,[])
	var spots: Array[Dictionary] = []
	for bin: Dictionary in bins:
		var model: Node3D = home.editor.nodes[bin.key]
		var opening: Node3D = model.get_node("BinOpening")
		# The tile centre leaves clearance when the bin is tucked against a wall.
		spots.append({"at":Editor.center(bin.at),"face":opening.global_position,"model":model})
	if not spots.is_empty():
		buildings[id] = {"room":room,"bins":spots}
		return
	var tile: Vector2i = room.cells.keys()[0]
	var candidates: Array = room.entrances.duplicate()
	candidates.append_array(room.cells.keys())
	for candidate: Vector2i in candidates:
		if not home.editor.occupied_cells.has(candidate):
			tile = candidate
			break
	var floor_: Node3D = home.editor.nodes.get(Vector4i(0,tile.x,tile.y,0),layer)
	buildings[id] = {"room":room,"bins":spots,"floor":floor_,"tile":tile}

func draw_waste(id: String) -> void:
	var entry: Dictionary = buildings[id]
	var count: int = rubbish.get(id,0)
	for task: Dictionary in collecting.values():
		count -= task.loaded.get(id,0)
	if is_instance_valid(entry.get("pile")):
		entry.pile.free()
		entry.erase("pile")
	var has_bin: bool = not entry.bins.is_empty()
	if count < (BIN_FULL if has_bin else 1):
		return
	var pile := Node3D.new()
	entry.pile = pile
	if has_bin:
		var bin: Dictionary = entry.bins[0]
		bin.model.add_child(pile)
		pile.global_position = bin.face-Vector3.UP*.075
		Models.rubbish_bag(pile,Vector3.ZERO,.52)
	else:
		entry.floor.add_child(pile)
		pile.global_position = Editor.center(entry.tile)+Vector3.UP*.06
		for i in mini(count,PILE_LIMIT):
			var angle := i*2.399963
			var spot := Vector3(.18+cos(angle)*.155,-.003,.15+sin(angle)*.155)
			if i%3 == 0:
				Models.rubbish_bag(pile,spot,.67+float(i%2)*.19).rotation.y = angle
			else:
				Editor.FacilityArt.cinema_rubbish(pile,spot+Vector3.UP*.09,i%2 == 0,i,true)
		if count >= 5:
			Editor.FacilityArt.cinema_rubbish_flies(pile,Vector3(.15,0,.15))
	Editor.mark_loose_item(pile,waste_pile_hint.bind(id))
	var lights: int = home.editor.room_light_layers(Editor.cell_at(pile.global_position))
	for mesh: MeshInstance3D in pile.find_children("*","MeshInstance3D",true,false):
		mesh.layers = lights

func waste_pile_hint(id: String) -> String:
	if buildings[id].bins.is_empty():
		return "Rubbish pile. Add a reachable rubbish bin here so residents have somewhere to put their waste."
	var label := "Full rubbish bin. "
	if collecting.values().any(func(run): return run.target.get("id") == id or run.loaded.has(id)):
		return label + "A collector is on the way."
	var sites: Array = home.graph.structure_types.keys().filter(func(site): return home.facility_type(site) == Facilities.RECYCLING)
	if sites.is_empty():
		return label + "Build a recycling centre and assign a collector to empty it."
	if centres.is_empty():
		return label + "Check the recycling centre's garage and road access in Required."
	var staffed := centres.keys().filter(home.facility_configured)
	if staffed.is_empty():
		return label + "Assign a recycling collector in the centre's Manage panel."
	if collection_at.get(id,0.0) <= home.game_time and not staffed.any(
			func(centre): return not next_stop({"loaded":{}},centres[centre].road,id).is_empty()):
		return label + "Connect the bin to a sidewalk on the recycling centre's road network."
	return label + "The recycling collector will empty it on a collection round."

func load_state(cfg: ConfigFile) -> void:
	for entry: Array in [["rubbish",rubbish,2*PILE_LIMIT],["fertiliser",fertiliser,9999],["batches",batches,9999]]:
		var saved = cfg.get_value("recycling",entry[0],{})
		if saved is Dictionary:
			for id in saved:
				if id is String and saved[id] is int and saved[id] >= (0 if entry[0] == "fertiliser" else 1):
					entry[1][id] = mini(saved[id],entry[2])
	var progress = cfg.get_value("recycling","processing",{})
	if progress is Dictionary:
		for id: String in batches:
			var seconds = progress.get(id,0.0)
			if seconds is float and is_finite(seconds):
				processing[id] = clampf(seconds,0.0,PROCESS_SECONDS)
	var saved_fill = cfg.get_value("recycling","collection_at",{})
	if saved_fill is Dictionary:
		for id in saved_fill:
			var at = saved_fill[id]
			if id is String and at is float and is_finite(at):
				collection_at[id] = clampf(at,0.0,home.game_time+COLLECTION_DAYS*home.DAY)
	var saved_full = cfg.get_value("recycling","full_since",{})
	if saved_full is Dictionary:
		for id: String in rubbish:
			var at = saved_full.get(id)
			if rubbish[id] >= BIN_FULL and at is float and is_finite(at):
				full_since[id] = clampf(at,0.0,home.game_time)
	var saved_rounds = cfg.get_value("recycling","last_round",{})
	if saved_rounds is Dictionary:
		var day := floori(home.game_time/home.DAY)
		for id in saved_rounds:
			var round_ = saved_rounds[id]
			if id is String and round_ is Array and round_.size() == 2 and round_[0] == day and round_[1] is String:
				last_round[id] = round_
	for id: String in buildings:
		draw_waste(id)
	for id: String in centres.keys()+local_piles.keys():
		draw_compost(id)

func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("recycling","rubbish",rubbish)
	cfg.set_value("recycling","fertiliser",fertiliser)
	cfg.set_value("recycling","batches",batches)
	cfg.set_value("recycling","processing",processing)
	cfg.set_value("recycling","collection_at",collection_at)
	cfg.set_value("recycling","full_since",full_since)
	cfg.set_value("recycling","last_round",last_round)

func record_waste(id: String) -> void:
	if not buildings.has(id):
		return
	var stored := 0
	var refilled := full_since
	for task: Dictionary in collecting.values():
		if task.loaded.has(id):
			stored = task.loaded[id]
			refilled = task.refilled_at
			break
	var before: int = rubbish.get(id,0)
	if before-stored >= PILE_LIMIT:
		return
	rubbish[id] = before+1
	if rubbish[id]-stored == BIN_FULL:
		refilled[id] = home.game_time
	collection_at.get_or_add(id,home.game_time+COLLECTION_DAYS*home.DAY)
	draw_waste(id)
	home.save_in = 0.0

func disposal_stop(id: String, guest: CharacterBody3D) -> Dictionary:
	if not buildings.has(id):
		return {}
	var chosen := {}
	var shortest := INF
	for bin: Dictionary in buildings[id].bins:
		var walk: Array[Vector3] = home.routines[guest].route_between(guest.position,bin.at)
		var seconds: float = home.walk_seconds(guest.position,walk)
		if seconds < shortest:
			chosen = bin.merged({"walk":walk})
			shortest = seconds
	return chosen

func rebuild_roads() -> void:
	roads.clear()
	stops.clear()
	var editor: Node3D = home.editor
	for tile: Vector2i in editor.road_axes:
		roads.add_point(home.graph.id_at(tile),Vector2(tile))
	for tile: Vector2i in editor.road_axes:
		for step in [Vector2i.RIGHT,Vector2i.DOWN]:
			if editor.road_axes.has(tile+step):
				roads.connect_points(home.graph.id_at(tile),home.graph.id_at(tile+step))
	for shoulder: Vector2i in editor.asphalt:
		var road: Vector2i = editor.asphalt[shoulder]
		var direction := shoulder-road
		if direction.length_squared() != 1 or not editor.clear_recycling_kerb(shoulder,-direction):
			continue
		var curb := shoulder+direction
		if not home.graph.paving.has(curb) or not home.graph.edge(shoulder,curb).is_empty():
			continue
		stops.append({"road":road,"shoulder":shoulder,"curb":curb,"yaw":atan2(direction.x,direction.y)})

func next_stop(task: Dictionary, origin: Vector2i, property_id := "") -> Dictionary:
	var chosen := {}
	var oldest := INF
	for id: String in buildings.keys() if property_id.is_empty() else [property_id]:
		var entry: Dictionary = buildings[id]
		var due: float = collection_at.get(id,0.0)
		# Older saves only recorded the pickup date, so use it to estimate the age.
		var filled: float = full_since.get(id,maxf(0.0,due-COLLECTION_DAYS*home.DAY))
		if (rubbish.get(id,0) < BIN_FULL or due > home.game_time or filled > oldest
				or entry.bins.is_empty() or task.loaded.has(id)
				or collecting.values().any(func(run): return run.target.get("id") == id or run.loaded.has(id))):
			continue
		for bin: Dictionary in entry.bins:
			var sorted := stops.duplicate()
			sorted.sort_custom(func(a,b): return Editor.center(a.curb).distance_squared_to(bin.at) < Editor.center(b.curb).distance_squared_to(bin.at))
			var closest := INF
			var available := {}
			for stop: Dictionary in sorted:
				var curb := Editor.center(stop.curb)
				if curb.distance_to(bin.at) > closest+.01:
					break
				var walk: Array[Vector3] = home.graph.route(curb,bin.at)
				var length: float = home.walk_seconds(curb,walk)*home.Resident.WALK_SPEED
				if not is_finite(length) or length > closest+.01:
					continue
				if length < closest-.01:
					closest = length
					available = {}
				# The nearest walkable curb defines the address even if its road is disconnected.
				var road_path := roads.get_id_path(home.graph.id_at(origin),home.graph.id_at(stop.road))
				if road_path.is_empty():
					continue
				var cost: float = road_path.size()*Editor.STEP/KART_SPEED+length/home.Resident.WALK_SPEED*2
				if cost < available.get("cost",INF):
					available = stop.merged({"id":id,"cost":cost,"bin":bin,"walk":walk,"room":entry.room})
			if available.is_empty():
				continue
			if filled < oldest or available.cost < chosen.get("cost",INF):
				chosen = available
				oldest = filled
	return chosen

func park_kart(garage: Dictionary) -> void:
	garage.kart.position = garage_point(garage,garage.bay)
	garage.kart.rotation.y = garage.yaw
	for tailgate: Node3D in garage.tailgates:
		tailgate.rotation.x = 0
	garage.open = false

func garage_point(garage: Dictionary, cell: Vector2i) -> Vector3:
	return Editor.center(cell).lerp(Editor.center(cell+garage.across),.5)+Vector3.UP*.08

func centre_status(id: String, staff: Array) -> String:
	var status := ""
	if not centres.has(id):
		status = "Needs a clear 2 × 1 roller door and a two-tile-deep garage bay beside the road"
	elif staff.is_empty():
		status = "Assign a recycling collector"
	elif collecting.has(staff[0]):
		status = home.routines[staff[0]].message
		status += "\nKart and trailer · %d/%d bags" % [collecting[staff[0]].count,CAPACITY]
	elif round_taken(id,staff[0].resident_id):
		status = "Next collection round available tomorrow"
	else:
		status = "Kart and trailer parked · Waiting for full, reachable bins"
	if batches.get(id,0) > 0:
		status += "\nComposting %d rubbish bags" % batches[id]
	return status + "\nCompost pile · %d bed portions" % compost_available(id)

func waste_status(id: String) -> String:
	if not buildings.has(id):
		return ""
	var amount: int = rubbish.get(id,0)
	if buildings[id].bins.is_empty():
		return "Add a rubbish bin" if amount == 0 else "Rubbish piling up · Add a bin"
	if amount >= BIN_FULL:
		var due: float = collection_at.get(id,0.0)
		if due > home.game_time:
			return "Rubbish bin full · Eligible for pickup on day %d" % (floori(due/home.DAY)+1)
		return "Rubbish bin full · 1 bag awaiting collection"
	return "Rubbish bin empty" if amount == 0 else "Rubbish bin filling · %d/%d" % [amount,BIN_FULL]

func round_taken(id: String, worker_id: String) -> bool:
	var day := floori(home.game_time/home.DAY)
	return last_round.get(id,[-1])[0] == day or last_round.values().any(
		func(round_): return round_[0] == day and round_[1] == worker_id)

func start(routine) -> bool:
	if home.save_error:
		return false
	var worker: CharacterBody3D = routine.resident
	var id: String = home.facility_jobs.get(worker.resident_id,"")
	var type: String = home.facility_type(id)
	if type not in [Facilities.RECYCLING,Facilities.FARM] or not home.facility_ready(id):
		return false
	if type == Facilities.FARM:
		return start_fertilising(routine,id)
	if not centres.has(id) or round_taken(id,worker.resident_id) or collecting.values().any(func(run): return run.id == id):
		return false
	var garage: Dictionary = centres[id]
	var task := {"id":id,"phase":Run.BOARD,"loaded":{},"refilled_at":{},"count":0,"target":{},"bag":null,"riding":false,"stalled":0.0}
	task.target = next_stop(task,garage.road)
	if task.target.is_empty() or not routine.route_to(Editor.center(garage.bay),"Picking up the recycling kart"):
		return false
	collecting[worker] = task
	return true

func permits_entry(worker: CharacterBody3D, room) -> bool:
	var task: Dictionary = collecting.get(worker,{})
	return not task.is_empty() and task.target.get("room") == room

func ride(routine, task: Dictionary, garage: Dictionary) -> void:
	var worker: CharacterBody3D = routine.resident
	task.riding = true
	worker.sit(garage.kart.to_global(DRIVER_SEAT),0.0,garage.kart.rotation.y)

func dismount(worker: CharacterBody3D, task: Dictionary, at: Vector3) -> void:
	worker.stand()
	worker.position = at
	worker.reset_physics_interpolation()
	task.riding = false

func lane_offset(tile: Vector2i, direction: Vector2i) -> Vector3:
	var side := Vector2i(direction.y,-direction.x)
	if not drive_on_left:
		side = -side
	var width := Editor.STEP*.5 if home.editor.asphalt.has(tile+side) else .09
	return Vector3(side.x,0,side.y)*width

func set_drive(task: Dictionary, origin: Dictionary, destination: Dictionary, returning: bool, message: String) -> void:
	var road_path: Array[Vector2i] = []
	for point in roads.get_point_path(home.graph.id_at(origin.road),home.graph.id_at(destination.road)):
		road_path.append(Vector2i(point))
	var path: Array[Vector3] = []
	task.backing_out = not origin.has("bay")
	task.departure_centre = Editor.center(origin.road)+Vector3.UP*.08
	if task.backing_out:
		path.append(Editor.center(origin.shoulder)+Vector3.UP*.08)
		path.append(task.departure_centre)
	else:
		if origin.doorstep != origin.shoulder:
			path.append(garage_point(origin,origin.doorstep))
		path.append(garage_point(origin,origin.shoulder))
		path.append(garage_point(origin,origin.road))
		if road_path.size() > 1 and road_path[1] == origin.road+origin.across:
			road_path.pop_front()
	if returning and road_path.size() > 1 and road_path[-2] == destination.road+destination.across:
		road_path.pop_back()
	for i in road_path.size():
		var tile := road_path[i]
		if i == road_path.size()-1:
			# Turn into the stop from the middle so the trailer clears the kerb.
			path.append(Editor.center(tile)+Vector3.UP*.08)
			break
		var incoming := tile-road_path[i-1] if i > 0 else Vector2i.ZERO
		var outgoing := road_path[i+1]-tile
		var offset := lane_offset(tile,incoming)
		if incoming != outgoing:
			offset += lane_offset(tile,outgoing)
			if offset.dot(Vector3(outgoing.x,0,outgoing.y)) < 0.0:
				# Leave room for the trailer to swing on the outside of a turn.
				offset *= .25
		path.append(Editor.center(tile)+Vector3.UP*.08+offset)
	if returning:
		path.append(garage_point(destination,destination.road))
		path.append(garage_point(destination,destination.shoulder))
		if destination.doorstep != destination.shoulder:
			path.append(garage_point(destination,destination.doorstep))
		path.append(garage_point(destination,destination.bay))
	else:
		path.append(Editor.center(destination.shoulder)+Vector3.UP*.08)
	task.path = path
	task.returning = returning
	task.drive_message = message
	task.waiting = false
	task.phase = Run.DRIVE

func crossing_busy(worker: CharacterBody3D, tile: Vector2i) -> bool:
	if not home.editor.crossings.has(tile):
		return false
	var crossing: Vector2i = home.editor.asphalt[tile]
	for pedestrian: CharacterBody3D in home.routines:
		var routine = home.routines[pedestrian]
		if pedestrian == worker or pedestrian.sitting or routine.being_carried:
			continue
		var cell := Editor.cell_at(pedestrian.position)
		if home.editor.crossings.has(cell) and home.editor.asphalt[cell] == crossing:
			return true
		for step: Vector2i in Editor.STEPS:
			var next := cell+step
			if not home.editor.crossings.has(next) or home.editor.asphalt[next] != crossing:
				continue
			var toward := Editor.center(next)-pedestrian.position
			if toward.length() > Editor.STEP*1.1:
				continue
			if pedestrian.velocity.dot(toward.normalized()) > .5:
				return true
			for waypoint: Vector3 in routine.waypoints:
				var destination := Editor.cell_at(waypoint)
				if destination == cell:
					continue
				if destination == next:
					return true
				break
	return false

func advance_drive(garage: Dictionary, task: Dictionary, worker: CharacterBody3D, delta: float) -> bool:
	var kart: Node3D = garage.kart
	var path: Array[Vector3] = task.path
	while not path.is_empty() and kart.position.is_equal_approx(path[0]):
		if path[0] == task.departure_centre:
			task.backing_out = false
		path.pop_front()
	var bay := garage_point(garage,garage.bay)
	garage.open = kart.position.distance_to(bay) < (2.0 if task.returning else 1.56)
	task.waiting = not path.is_empty() and (crossing_busy(worker,Editor.cell_at(path[0]))
		or crossing_busy(worker,Editor.cell_at(kart.position))
		or crossing_busy(worker,Editor.cell_at(garage.trailer.global_position)))
	if task.waiting:
		return true
	var angle: float = garage.yaw if task.returning else task.target.yaw
	var backing_into_bay: bool = task.returning and path.size() <= (2 if garage.doorstep == garage.shoulder else 3)
	var reversing: bool = task.backing_out or backing_into_bay
	if not path.is_empty():
		var movement := path[0]-kart.position
		angle = atan2(movement.x,movement.z)+(PI if reversing else 0.0)
		if ((task.returning and path.size() <= 2) or kart.position.is_equal_approx(bay)) and garage.shutters[0].scale.y > .035:
			return true
	var turn := wrapf(angle-kart.rotation.y,-PI,PI)
	kart.rotation.y += clampf(turn,-delta*9.0,delta*9.0)
	if absf(turn) > .10:
		return true
	if path.is_empty():
		return false
	var distance := minf(delta*KART_SPEED,kart.position.distance_to(path[0]))
	kart.position = kart.position.move_toward(path[0],distance)
	for wheel: Node3D in garage.wheels:
		wheel.rotation.x += distance*(-10.0 if reversing else 10.0)
	return true

func tick(routine, delta: float) -> bool:
	var worker: CharacterBody3D = routine.resident
	if fertilising.has(worker):
		return tick_fertilising(routine,delta)
	if not collecting.has(worker):
		return false
	var task: Dictionary = collecting[worker]
	var garage: Dictionary = centres[task.id]
	if worker == home.controlled or home.facility_jobs.get(worker.resident_id,"") != task.id or home.save_error:
		cancel(worker)
		return false
	if task.phase in [Run.BOARD,Run.PICKUP,Run.CARRY]:
		var previous: Vector3 = task.get("previous",Vector3.INF)
		task.stalled = task.stalled+delta if worker.position.distance_to(previous) < .002 else 0.0
		task.previous = worker.position
		if task.stalled > 2.0:
			cancel(worker)
			return false
	var target: Dictionary = task.target
	match task.phase:
		Run.BOARD:
			if routine.walk_route(delta):
				return true
			if worker.position.distance_to(Editor.center(garage.bay)) > .15 or round_taken(task.id,worker.resident_id):
				cancel(worker)
				return true
			last_round[task.id] = [floori(home.game_time/home.DAY),worker.resident_id]
			home.save_in = 0.0
			ride(routine,task,garage)
			set_drive(task,garage,target,false,"Driving to collect rubbish")
			garage.open = true
		Run.DRIVE:
			var moving := advance_drive(garage,task,worker,delta)
			routine.message = "Waiting for pedestrians at the crossing" if task.waiting else task.drive_message
			worker.position = garage.kart.to_global(DRIVER_SEAT)
			worker.visual.rotation.y = garage.kart.rotation.y
			worker.walk(Vector3.ZERO,delta)
			for arm: Node3D in worker.arms:
				arm.rotation.x = -.65
			if moving:
				return true
			if task.returning:
				dismount(worker,task,Editor.center(garage.bay))
				task.phase = Run.UNLOAD
				task.timer = 0.0
				routine.message = "Unloading at the recycling centre"
			else:
				garage.open = false
				dismount(worker,task,Editor.center(target.curb))
				routine.waypoints = target.walk.duplicate()
				task.phase = Run.PICKUP
				routine.message = "Walking to the rubbish bin"
		Run.PICKUP:
			if routine.walk_route(delta):
				return true
			worker.walk(Vector3.ZERO,delta)
			var bin: Dictionary = target.bin
			if worker.position.distance_to(bin.at) > .16:
				cancel(worker)
				return true
			var toward: Vector3 = bin.face-worker.position
			worker.visual.rotation.y = atan2(toward.x,toward.z)
			Editor.FacilityArt.Bins.open(bin.model)
			task.bag = Models.rubbish_bag(layer,bin.face-Vector3.UP*.08,.87)
			task.from = task.bag.position
			task.phase = Run.LIFT
			task.loaded[target.id] = rubbish[target.id]
			draw_waste(target.id)
			task.timer = 0.0
			routine.message = "Lifting a rubbish bag out of the bin"
		Run.LIFT:
			task.timer += delta
			var amount := clampf(task.timer/.45,0.0,1.0)
			hold_bag(worker,task,.9)
			task.bag.position = task.from.lerp(task.bag.position,amount)+Vector3.UP*sin(amount*PI)*.17
			if amount >= 1.0:
				routine.waypoints = home.graph.route(worker.position,Editor.center(target.curb))
				if routine.waypoints.is_empty():
					cancel(worker)
					return true
				task.phase = Run.CARRY
				routine.message = "Carrying rubbish to the kart"
		Run.CARRY:
			var walking: bool = routine.walk_route(delta)
			hold_bag(worker,task,.8)
			if not walking:
				if worker.position.distance_to(Editor.center(target.curb)) > .16:
					cancel(worker)
					return true
				task.from = task.bag.position
				task.phase = Run.TOSS
				task.timer = 0.0
				routine.message = "Tossing a rubbish bag into the kart"
		Run.TOSS:
			task.timer += delta
			var amount := clampf(task.timer/.46,0.0,1.0)
			var slot := load_slot(task.count)
			var carriage: Node3D = garage.cargo[0 if task.count < KART_CAPACITY else 1]
			var landing := carriage.to_global(slot)
			var toward := landing-worker.position
			worker.visual.rotation.y = atan2(toward.x,toward.z)
			worker.walk(Vector3.ZERO,delta)
			worker.arms[0].rotation.x = lerpf(-1.38,-.15,amount)
			task.bag.position = task.from.lerp(landing,amount)+Vector3.UP*sin(amount*PI)*(.40 if task.count < KART_CAPACITY else .57)
			task.bag.rotation.z = TAU*amount
			task.bag.scale = Vector3.ONE*lerpf(.87,.64 if task.count >= KART_CAPACITY else .87,amount)
			if amount < 1.0:
				return true
			task.bag.reparent(carriage)
			task.bag.position = slot
			task.bag.rotation = Vector3.ZERO
			task.bag.set_meta("cargo_slot",slot)
			task.bag.set_meta("cargo_scale",task.bag.scale)
			task.bag = null
			task.count += 1
			var following := next_stop(task,target.road) if task.count < CAPACITY else {}
			ride(routine,task,garage)
			if following.is_empty():
				set_drive(task,target,garage,true,"Returning to the recycling centre")
			else:
				task.target = following
				set_drive(task,target,following,false,"Driving to the next rubbish bin")
		Run.UNLOAD:
			task.timer += delta
			var amount := clampf(task.timer/.85,0.0,1.0)
			for tailgate: Node3D in garage.tailgates:
				tailgate.rotation.x = -sin(amount*PI*.5)*1.40
			for carriage: Node3D in garage.cargo:
				for bag: Node3D in carriage.get_children():
					var slot: Vector3 = bag.get_meta("cargo_slot")
					var size: Vector3 = bag.get_meta("cargo_scale")
					bag.position = slot-Vector3(0,amount*amount*.235,amount*.28)
					bag.rotation.x = amount*2.3
					bag.scale = size*(1.0-smoothstep(.72,1.0,amount))
			if amount >= 1.0:
				for id: String in task.loaded:
					var remaining: int = rubbish[id]-task.loaded[id]
					if remaining > 0:
						rubbish[id] = remaining
					else:
						rubbish.erase(id)
					full_since.erase(id)
					if task.refilled_at.has(id):
						full_since[id] = task.refilled_at[id]
					collection_at[id] = home.game_time+COLLECTION_DAYS*home.DAY
				batches[task.id] = batches.get(task.id,0)+task.count
				home.save_in = 0.0
				cancel(worker)
	return true

func load_slot(index: int) -> Vector3:
	if index < KART_CAPACITY:
		return Vector3(-.091+index*.182,.264,-.198)
	var slot := index-KART_CAPACITY
	return Vector3((slot%3-1)*.129,.264,-.112) if slot < 3 else Vector3((slot%3-.5)*.164,.264,.089)

func hold_bag(worker: CharacterBody3D, task: Dictionary, pose: float) -> void:
	for arm: Node3D in worker.arms:
		arm.rotation.x = -pose
	task.bag.position = worker.position+Vector3(0,.53,.35).rotated(Vector3.UP,worker.visual.rotation.y)

func cancel(worker: CharacterBody3D, redraw_waste := true) -> void:
	if collecting.has(worker):
		var task: Dictionary = collecting[worker]
		var garage: Dictionary = centres[task.id]
		if task.riding:
			dismount(worker,task,worker.sit_anchor)
		if is_instance_valid(task.bag):
			task.bag.queue_free()
		for carriage: Node3D in garage.cargo:
			home.editor.clear(carriage)
		park_kart(garage)
		collecting.erase(worker)
		if redraw_waste:
			for id: String in task.loaded:
				draw_waste(id)
	elif fertilising.has(worker):
		var task: Dictionary = fertilising[worker]
		if is_instance_valid(task.get("barrow")):
			task.barrow.queue_free()
		if is_instance_valid(task.get("scatter")):
			task.scatter.queue_free()
		fertilising.erase(worker)
		draw_compost(task.source)
	else:
		return
	var routine = home.routines[worker]
	routine.waypoints.clear()
	routine.message = "Free time"

func tick_machines(delta: float) -> void:
	for id: String in centres:
		var garage: Dictionary = centres[id]
		for shutter: Node3D in garage.shutters:
			shutter.scale.y = move_toward(shutter.scale.y,.025 if garage.open else 1.0,delta*2.8)
		var smoke: Node3D = garage.smoke
		var active: bool = batches.get(id,0) > 0
		smoke.visible = active
		if not active:
			continue
		var processed: float = processing.get(id,0.0)+delta
		processing[id] = processed
		for i in smoke.get_child_count():
			var puff: MeshInstance3D = smoke.get_child(i)
			var life := fposmod(processed*.55+i*.2,1.0)
			puff.position = Vector3(sin(life*4.0+i)*life*.20,.055+life*.69,-life*.25)
			puff.scale = Vector3.ONE*(.075+life*.235)
			puff.transparency = lerpf(.18,1.0,smoothstep(.14,1.0,life))
		if processed >= PROCESS_SECONDS:
			processing.erase(id)
			batches[id] -= 1
			fertiliser[id] = fertiliser.get(id,0)+1
			draw_compost(id)
			home.save_in = 0.0

func compost_available(id: String) -> int:
	var loads: int = fertiliser.get(id,0)
	for task: Dictionary in fertilising.values():
		if task.source == id and task.loaded:
			loads -= task.amount
	return loads

func draw_compost(id: String) -> void:
	var entry: Dictionary = centres.get(id,local_piles.get(id,{}))
	var pile: Node3D = entry.get("compost")
	if not is_instance_valid(pile):
		return
	var loads := compost_available(id)
	pile.visible = loads > 0
	pile.scale = Vector3(.90,clampf(.32+sqrt(loads)*.39,.32,2.1),1.08)

func garden_compost(id: String, change: int) -> void:
	if not local_piles.has(id):
		return
	fertiliser[id] = clampi(fertiliser.get(id,0)+change,0,FARM_COMPOST_CAPACITY)
	draw_compost(id)
	home.save_in = 0.0

func start_fertilising(routine, farm: String) -> bool:
	if home.time_of_day() != home.TimeOfDay.DAYTIME or not local_piles.has(farm) \
			or fertilising.values().any(func(task): return task.farm == farm):
		return false
	var pile: Dictionary = local_piles[farm]
	var origin: Vector3 = pile.at
	var stock: int = fertiliser.get(farm,0)
	var room = home.graph.structure_rooms[farm]
	if stock > 0:
		for bed: Dictionary in room.service_slots.get(Facilities.CROP_BED,[]):
			var crop := Editor.center(bed.at)
			if not home.beds_needing_compost.has(bed.id) or routine.route_between(origin,crop).is_empty():
				continue
			if not routine.route_to(origin,"Getting a wheelbarrow at the farm pile"):
				return false
			fertilising[routine.resident] = {"farm":farm,"source":farm,"amount":1,"bed":bed.id,"start":origin,
				"destination":crop,"soil":Editor.center(bed.face)+Vector3.UP*.32,"loaded":false,"elapsed":0.0}
			return true
	if stock >= FARM_COMPOST_CAPACITY:
		return false
	for centre: String in centres:
		var reserved := 0
		for task: Dictionary in fertilising.values():
			if task.source == centre:
				reserved += task.amount
		var amount := mini(FARM_COMPOST_CAPACITY-stock,fertiliser.get(centre,0)-reserved)
		if amount <= 0:
			continue
		var pickup := Editor.center(home.duty_slot(centre).at)
		if routine.route_between(origin,pickup).is_empty() or routine.route_between(pickup,origin).is_empty():
			continue
		if not routine.route_to(origin,"Getting a wheelbarrow at the farm pile"):
			return false
		fertilising[routine.resident] = {"farm":farm,"source":centre,"amount":amount,"bed":"","start":origin,
			"pickup":pickup,"destination":origin,"soil":pile.soil+Vector3.UP*.09,"loaded":false,"elapsed":0.0}
		return true
	return false

func tick_fertilising(routine, delta: float) -> bool:
	var worker: CharacterBody3D = routine.resident
	var task: Dictionary = fertilising[worker]
	if worker == home.controlled or home.time_of_day() != home.TimeOfDay.DAYTIME or home.save_error \
			or home.facility_jobs.get(worker.resident_id,"") != task.farm \
			or (not task.bed.is_empty() and not home.beds_needing_compost.has(task.bed)):
		cancel(worker)
		return false
	var barrow: Node3D = task.get("barrow")
	var previous := worker.position
	if routine.walk_route(delta,.82 if barrow != null else 1.0):
		if barrow != null:
			push_wheelbarrow(worker,barrow)
			var wheel := barrow.get_node("Wheel") as Node3D
			wheel.rotate_x(previous.distance_to(worker.position)/.12)
		return true
	if barrow == null:
		if worker.position.distance_to(task.start) > .16:
			cancel(worker)
			return true
		task.barrow = Models.wheelbarrow(layer)
		push_wheelbarrow(worker,task.barrow)
		if task.source == task.farm:
			load_wheelbarrow(routine,task)
		elif not routine.route_to(task.pickup,"Pushing the wheelbarrow to the recycling centre"):
			cancel(worker)
		return true
	if not task.loaded:
		if worker.position.distance_to(task.pickup) > .16:
			cancel(worker)
		else:
			load_wheelbarrow(routine,task)
		return true
	if worker.position.distance_to(task.destination) > .16:
		cancel(worker)
		return true
	task.elapsed += delta
	worker.walk(Vector3.ZERO,delta)
	var toward: Vector3 = task.soil-worker.position
	worker.visual.rotation.y = atan2(toward.x,toward.z)
	push_wheelbarrow(worker,barrow)
	var tray := barrow.get_node("Tray") as Node3D
	tray.rotation.x = smoothstep(0.0,.65,task.elapsed)*(1.0-smoothstep(.85,1.24,task.elapsed))*1.3
	tray.get_node("Load").visible = task.elapsed < .65
	if not task.has("scatter"):
		var scatter := Node3D.new()
		layer.add_child(scatter)
		task.scatter = scatter
		for i in 8:
			Models.Art.oval(scatter,Vector3.ZERO,Vector3(.074,.034,.066),["956346","7b4e39"][i%2])
	var scatter: Node3D = task.scatter
	for i in scatter.get_child_count():
		var crumb: Node3D = scatter.get_child(i)
		var progress := clampf((task.elapsed-.38-i*.035)/.26,0.0,1.0)
		var soil: Vector3 = task.soil+Vector3(cos(i*2.4)*.16,0,sin(i*2.4)*.16)
		crumb.visible = progress > 0.0
		crumb.position = barrow.to_global(Vector3(0,.32,.28)).lerp(soil,progress)+Vector3.UP*sin(progress*PI)*.13
	routine.message = "Stocking the farm compost pile" if task.bed.is_empty() else (
		"Spreading compost" if task.elapsed < .85 else "Replanting the field")
	if task.elapsed >= 1.65:
		fertiliser[task.source] -= task.amount
		if task.bed.is_empty():
			fertiliser[task.farm] = fertiliser.get(task.farm,0)+task.amount
			draw_compost(task.farm)
		else:
			home.beds_needing_compost.erase(task.bed)
			home.crop_ready_at[task.bed] = home.game_time+home.CROP_GROW_SECONDS
			home.crop_beds[task.bed].show()
			home.update_crop_art()
		home.save_in = 0.0
		cancel(worker)
	return true

func load_wheelbarrow(routine, task: Dictionary) -> void:
	var message := "Wheeling compost back to the farm pile" if task.bed.is_empty() else "Wheeling compost to the field"
	if not routine.route_to(task.destination,message):
		cancel(routine.resident)
		return
	task.loaded = true
	var load_: Node3D = task.barrow.get_node("Tray/Load")
	load_.scale.y *= 1.0+.18*(task.amount-1)
	load_.show()
	draw_compost(task.source)

func push_wheelbarrow(worker: CharacterBody3D, barrow: Node3D) -> void:
	var yaw: float = worker.visual.rotation.y
	barrow.rotation.y = yaw
	barrow.position = worker.position+Vector3(0,0,.57).rotated(Vector3.UP,yaw)
	for arm: Node3D in worker.arms:
		arm.rotation.x = -.83
