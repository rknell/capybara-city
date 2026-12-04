extends RefCounted

const Facilities = preload("res://scripts/facilities.gd")
const Art = preload("res://scripts/toy_art.gd")
const PotteryVisit = preload("res://scripts/pottery_visit.gd")
const Plush = preload("res://scripts/arcade_plush.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Slimes = preload("res://scripts/slime_collection.gd")
var slimes: Slimes
const COUNTS := ["pastries","produce","pots","tokens","prizes","oranges"]
const GARDEN_ACTIONS := ["Planting seeds","Watering seedlings","Harvesting vegetables"]
const PILE_LAYER := 9
const PILE_SPOTS := [Vector3(0,0,.10),Vector3(-.19,0,-.09),Vector3(.19,0,-.09),
	Vector3(-.12,.14,.04),Vector3(.12,.15,-.05),Vector3(0,.28,0)]

var home: Node
var people := {}
var crops := {}
var scores := {}
var roll_scores := {}
var held_plush: Dictionary[CharacterBody3D, Node3D] = {}
var pottery_orders := {}
var pottery_pickups := {}
var pottery_dropoffs := {}
var home_plushes: Array[Array] = []
var plush_displays: Array[Node3D] = []
var plush_piles: Dictionary[Vector4i, Node3D] = {}

func _init(world: Node) -> void:
	home = world
	slimes = Slimes.new(self)

func inventory(member: CharacterBody3D) -> Dictionary:
	return people.get_or_add(member.resident_id,{})

func count(member: CharacterBody3D, item: String) -> int:
	return inventory(member).get(item,0)

func add(member: CharacterBody3D, item: String, amount: int) -> void:
	inventory(member)[item] = maxi(0,count(member,item)+amount)
	if item == "pastries" and count(member,item) == 0:
		home.bakery.consume(member)
	home.save_in = 0.0

func details(member: CharacterBody3D) -> String:
	var items: Array[String] = []
	var labels := ["pastries","garden portions","pots","arcade tokens","arcade prizes","oranges"]
	for i in COUNTS.size():
		var quantity := count(member,COUNTS[i])
		if quantity > 0:
			if COUNTS[i] == "pastries" and home.bakery.orders.has(member.resident_id):
				items.append("Baguette" if quantity == 2 else "Half a baguette")
			else:
				items.append("%d %s" % [quantity,labels[i]])
	if not slimes.held(member).is_empty(): items.append("Carrying a slime bucket")
	if inventory(member).get("book",false):
		items.append("Library book")
	var plush: int = inventory(member).get("plush",-1)
	if plush >= 0:
		items.append("Holding a stuffed " + Plush.NAMES[plush])
	return " · ".join(items)

func restore(saved) -> void:
	if not saved is Dictionary:
		return
	var saved_people = saved.get("people",{})
	if saved_people is Dictionary:
		for id in saved_people:
			var entry = saved_people[id]
			if not home.residents_by_id.has(id) or not entry is Dictionary:
				continue
			for item in COUNTS:
				if entry.get(item) is int and entry[item] > 0:
					inventory(home.residents_by_id[id])[item] = entry[item]
			if entry.get("slimes") is Dictionary:
				var batches := {}
				for id_ in entry.slimes:
					var record = entry.slimes[id_]
					if Slimes.valid_record(record) and id_ == record.recipe.id:
						batches[id_] = record
				if not batches.is_empty(): inventory(home.residents_by_id[id])["slimes"] = batches
			var plush = entry.get("plush")
			var won_day = entry.get("plush_day")
			if valid_plush(plush) and won_day is int and won_day >= 0:
				var member: CharacterBody3D = home.residents_by_id[id]
				inventory(member)["plush"] = plush
				inventory(member)["plush_day"] = won_day
				var packed = entry.get("packed_plushes",[])
				if packed is Array:
					inventory(member)["packed_plushes"] = packed.filter(valid_plush)
				show_plush(member,plush)
			if entry.get("book") == true:
				inventory(home.residents_by_id[id])["book"] = true
	var stored = saved.get("home_plushes",[])
	if stored is Array:
		for entry in stored:
			if entry is Array and entry.size() == 2 and home.residents_by_id.has(entry[0]) and valid_plush(entry[1]):
				home_plushes.append(entry)
	var saved_crops = saved.get("crops",{})
	if saved_crops is Dictionary:
		for id in saved_crops:
			if id is String and saved_crops[id] in [1,2]:
				crops[id] = saved_crops[id]
	for key in ["scores","roll_scores"]:
		var saved_scores = saved.get(key,{})
		var board := roll_scores if key == "roll_scores" else scores
		if saved_scores is Dictionary:
			for venue in saved_scores:
				if venue is String and saved_scores[venue] is Dictionary:
					board[venue] = {}
					for team in saved_scores[venue]:
						var points = saved_scores[venue][team]
						if team is String and points is int and points > 0:
							board[venue][team] = points
	var orders = saved.get("pottery_orders",{})
	if orders is Dictionary:
		for id in orders:
			if not home.residents_by_id.has(id) or not orders[id] is Array:
				continue
			for entry in orders[id]:
				if entry is Dictionary and entry.get("studio") is String and entry.get("key") is Vector4i and entry.get("shape") in ["cup","plate"]:
					pottery_orders.get_or_add(id,[]).append(entry)
	sync_art()

func snapshot() -> Dictionary:
	return {"people":people,"crops":crops,"scores":scores,"roll_scores":roll_scores,
		"home_plushes":home_plushes,"pottery_orders":pottery_orders}

func valid_plush(kind: Variant) -> bool:
	return kind is int and kind >= 0 and kind < Plush.NAMES.size()

func action(type: String, slot: Dictionary, resident: CharacterBody3D) -> String:
	match slot.get("activity",""):
		"Bookshelf":
			return "Returning a book" if inventory(resident).get("book",false) else "Borrowing a book"
		"Reading chair":
			return "Reading"
		"Story rug":
			return "Listening to story time"
		"Raised bed":
			return GARDEN_ACTIONS[crops.get(slot.id,0)]
		"Two-player cabinet":
			return "Playing Pong"
		"Claw machine":
			return "Trying the claw machine"
		Facilities.MANDARIN_ROLL:
			return "Playing Mandarin Roll"
		"Prize counter":
			return "Redeeming a prize"
		"Slide":
			return "Go down the slide"
		"Stepping stones":
			return "Hop across the stepping stones"
		"Capybara spring rider":
			return "Rock on the capybara rider"
		"Balance beam":
			return "Walk the balance beam"
		"Merry-go-round":
			return "Spin on the merry-go-round"
		"Sandpit":
			return "Drive the truck around the sandpit"
		"Swings":
			return "Use the swings"
		"Flying fox":
			return "Ride the flying fox"
		"Seesaw":
			return "Ride the seesaw"
	return Facilities.TYPES.get(type,{}).get("activity","Sharing pastries")

func finish_visit(type: String, id: String, slot: Dictionary, resident: CharacterBody3D, friend: CharacterBody3D) -> String:
	var result := ""
	match type:
		Facilities.PASTRIES:
			var holder := resident if count(resident,"pastries") >= (1 if friend == null else 2) else friend
			if holder != null:
				add(holder,"pastries",-2 if friend != null else -1)
			result = "Finished the pastries"
		Facilities.LIBRARY:
			if slot.activity == "Bookshelf":
				var checked_out: bool = inventory(resident).get("book",false)
				inventory(resident)["book"] = not checked_out
				result = "Returned a library book" if checked_out else "Borrowed a library book"
		Facilities.GARDEN:
			var stage: int = crops.get(slot.id,0)
			if stage == 2:
				home.recycling.garden_compost(id,1)
				crops.erase(slot.id)
				add(resident,"produce",2)
				if friend != null:
					add(friend,"produce",2)
				result = "Harvested vegetables to take home"
			else:
				if stage == 0:
					home.recycling.garden_compost(id,-1)
				crops[slot.id] = stage+1
				result = ["Planted seeds","Watered the garden"][stage]
			sync_art()
		Facilities.ARCADE:
			match slot.activity:
				"Two-player cabinet":
					var team: String = resident.resident_id if friend == null else home.friendship_key(resident,friend)
					var points := randi_range(120,460)+(randi_range(120,460) if friend != null else 0)
					result = record_score(id,team,points)
				"Claw machine":
					var target: Vector2 = Plush.PRIZES.pick_random()[1]
					var aim := target+Vector2(randf_range(-48,48),randf_range(-38,38))
					var prize := Plush.grab(aim)
					if prize < 0:
						result = "Missed the plush"
					elif randf() < Plush.grip_chance(aim,prize):
						result = award_plush(resident,Plush.PRIZES[prize][0])
					else:
						result = "The plush slipped!"
				Facilities.MANDARIN_ROLL:
					var points := 0
					for attempt in 5:
						points += [0,0,25,50,100].pick_random()
					result = record_score(id,resident.resident_id,points,true)
				"Prize counter":
					if count(resident,"tokens") > 0:
						add(resident,"tokens",-1)
						add(resident,"prizes",1)
						result = "Redeemed a prize"
		Facilities.PICNIC:
			for diner in [resident,friend]:
				if diner != null and count(diner,"produce") > 0:
					add(diner,"produce",-1)
			result = "Finished a barbecue picnic"
	return result

func record_score(id: String, team: String, points: int, mandarin := false) -> String:
	var board: Dictionary = (roll_scores if mandarin else scores).get_or_add(id,{})
	var best := maxi(board.get(team,0),points)
	if best > board.get(team,0):
		board[team] = best
		home.save_in = 0.0
	return "Score %d · Best %d" % [points,best]

func award_plush(member: CharacterBody3D, kind: int) -> String:
	add(member,"prizes",1)
	var prizes := inventory(member)
	if prizes.has("plush"):
		prizes.get_or_add("packed_plushes",[]).append(prizes.plush)
	prizes["plush"] = kind
	prizes["plush_day"] = floori(home.game_time/home.DAY)
	show_plush(member,kind)
	return "Won a stuffed " + Plush.NAMES[kind]

func show_plush(member: CharacterBody3D, kind: int) -> void:
	if is_instance_valid(held_plush.get(member)):
		held_plush[member].free()
	var toy := Plush.build(member.visual,Vector3(-.27,.53,.37),.32,kind)
	toy.name = "ArcadePlush"
	held_plush[member] = toy

func update_plush(member: CharacterBody3D) -> void:
	var toy: Node3D = held_plush.get(member)
	if not is_instance_valid(toy):
		return
	var routine = home.routines[member]
	var phase: int = home.time_of_day()
	var day := floori(home.game_time/home.DAY)
	var prizes := inventory(member)
	if phase != home.TimeOfDay.DAYTIME or day > prizes.plush_day:
		var room = routine.residence_room()
		if room != null and home.location_at(member.position) == room:
			for kind: int in prizes.get("packed_plushes",[]):
				home_plushes.append([member.resident_id,kind])
			home_plushes.append([member.resident_id,prizes.plush])
			prizes.erase("packed_plushes")
			prizes.erase("plush")
			prizes.erase("plush_day")
			held_plush.erase(member)
			toy.free()
			sync_plush_art()
			home.save_in = 0.0
			return
	var arm: Node3D = member.arms[0]
	if arm.rotation.x > -.65:
		arm.rotation.x = -.85
	var wrist := arm.to_global(Vector3(-.065,-.38,.075))
	toy.position = member.visual.to_local(wrist)+Vector3(.06,.08,.08)
	toy.rotation.y = .28

func sync_plush_art() -> void:
	for display in plush_displays:
		if is_instance_valid(display):
			display.free()
	plush_displays.clear()
	for pile in plush_piles.values():
		if is_instance_valid(pile):
			pile.free()
	plush_piles.clear()
	if home_plushes.is_empty():
		return
	var rooms := {}
	for i in home_plushes.size():
		var member: CharacterBody3D = home.residents_by_id.get(home_plushes[i][0])
		if member == null:
			continue
		var room = home.routines[member].residence_room()
		if room != null:
			rooms.get_or_add(room,[]).append(i)
	for room in rooms:
		var toys: Array = rooms[room]
		var side_tables: Array[Vector4i] = []
		var other_surfaces: Array[Vector4i] = []
		for cell: Vector2i in room.cells:
			var key := Vector4i(0,cell.x,cell.y,1)
			if home.editor.pieces.has(key+Editor.COUNTERTOP_OFFSET):
				continue
			var style: String = home.editor.pieces.get(key,[""])[0]
			if style == Facilities.SIDE_TABLE:
				side_tables.append(key)
			elif style in Facilities.COUNTERS or Facilities.TABLETOP_HEIGHTS.has(Facilities.fixture_kind(style)):
				other_surfaces.append(key)
		side_tables.sort()
		other_surfaces.sort()
		var displayed := 0
		for key: Vector4i in side_tables+other_surfaces:
			if displayed == toys.size():
				break
			var style: String = home.editor.pieces[key][0]
			var display := Node3D.new()
			display.name = "DisplayedPlushies"
			home.editor.nodes[key].add_child(display)
			plush_displays.append(display)
			var height := Editor.surface_height(style)
			var spots := [0.0] if style == Facilities.SIDE_TABLE else [-.15,.15]
			for x: float in spots:
				var kind: int = home_plushes[toys[displayed]][1]
				draw_plush(display,Vector3(x,height,0),.29 if spots.size() == 1 else .27,kind,x)
				displayed += 1
				if displayed == toys.size():
					break
			light_plushes(display,Vector2i(key.y,key.z))
		if displayed < toys.size():
			draw_plush_pile(room,toys.slice(displayed))

func draw_plush_pile(room, overflow: Array) -> void:
	var floor_key := Editor.NONE
	var inset := Vector2i.ZERO
	var best := -1
	var cells: Array = room.cells.keys()
	cells.sort()
	for cell: Vector2i in cells:
		var key := Vector4i(0,cell.x,cell.y,0)
		if home.editor.occupied_cells.has(cell) or Editor.lift_at(home.editor.pieces,cell) in Editor.LIFTS:
			continue
		var walls := Vector2i.ZERO
		var doorway := false
		for side: Vector2i in Editor.STEPS:
			var edge: String = home.graph.edge(cell,cell+side)
			if edge == "Door":
				doorway = true
			elif not edge.is_empty():
				walls += side
		var rank := absi(walls.x)+absi(walls.y)+(0 if doorway else 3)
		if rank > best:
			floor_key = key
			inset = walls
			best = rank
	if floor_key == Editor.NONE:
		return
	var pile := Node3D.new()
	pile.name = "PlushPile"
	pile.position = Vector3(inset.x*.065,.027,inset.y*.065)
	pile.set_meta("overflow",overflow)
	home.editor.nodes[floor_key].add_child(pile)
	var key := Vector4i(0,floor_key.y,floor_key.z,PILE_LAYER)
	plush_piles[key] = pile
	pile.set_meta("plush_pile_key",key)
	Editor.mark_loose_item(pile,func():
		return "Plushie pile. The tables ran out of display space. Add a side table at home or click to recycle the extras.")
	# The pile stays within one tile while its label counts every plushie.
	for i in mini(overflow.size(),PILE_SPOTS.size()):
		var spot: Vector3 = Vector3.ZERO if overflow.size() == 1 else PILE_SPOTS[i]
		draw_plush(pile,spot,.36,home_plushes[overflow[i]][1],[.2,-.8,.7,1.1,-.6,.45][i])
	light_plushes(pile,Vector2i(key.y,key.z))

func draw_plush(parent: Node3D, at: Vector3, size: float, kind: int, turn: float) -> void:
	var rise: float = [.48,.27,.30][kind]*size
	Plush.build(parent,at+Vector3.UP*rise,size,kind).rotation.y = turn

func light_plushes(model: Node3D, cell: Vector2i) -> void:
	var layers: int = home.editor.room_light_layers(cell)
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.layers = layers

func recycle_plushes(key: Vector4i) -> bool:
	var pile := plush_piles.get(key) as Node3D
	if not is_instance_valid(pile):
		return false
	var overflow: Array = pile.get_meta("overflow")
	var kept: Array[Array] = []
	var next := 0
	for i in home_plushes.size():
		if next < overflow.size() and overflow[next] == i:
			next += 1
		else:
			kept.append(home_plushes[i])
	var previous := home_plushes
	home_plushes = kept
	if not home.save_state():
		home_plushes = previous
		return false
	sync_plush_art()
	return true

func top_score(id: String, mandarin := false) -> int:
	var result := 0
	for score: int in (roll_scores if mandarin else scores).get(id,{}).values():
		result = maxi(result,score)
	return result

func sync_art() -> void:
	slimes.refresh()
	sync_plush_art()
	sync_pottery()
	for key: Vector4i in home.editor.pieces:
		var item: Array = home.editor.pieces[key]
		if item[0] not in ["Raised bed","Pottery shelf"]:
			continue
		var node: Node3D = home.editor.nodes[key]
		var previous := node.get_node_or_null("ActivityItems")
		if previous != null:
			node.remove_child(previous)
			previous.queue_free()
		var items := Node3D.new()
		items.name = "ActivityItems"
		node.add_child(items)
		if item[0] == "Raised bed":
			var stage: int = crops.get(item[2],0)
			if stage == 0:
				continue
			for x in [-.17,.17]:
				for z in [-.16,.16]:
					Art.oval(items,Vector3(x,.37,z),Vector3(.11,.12,.13),"81a771")
					if stage == 2:
						Art.oval(items,Vector3(x,.43,z),Vector3(.10,.14,.10),"d98d60").add_to_group("HarvestableVegetable")
			continue
		var room = home.graph.fixture_rooms.get(key)
		var pots := 0
		for member in home.households:
			if home.bed_plot(home.households[member].bed_id) == room and room != null:
				pots += count(member,"pots")
		for index in mini(pots,6):
			var at := Vector3(-.17 if index%2 == 0 else .17,[.2,.53,.87][index/2],.03)
			Art.disc(items,at+Vector3.UP*.07,Vector3(.15,.14,.14),["ca8f73","8fa9a8","d6af72"][index%3])
			Art.disc(items,at+Vector3.UP*.148,Vector3(.16,.025,.15),"e4c3a6")

func stage_pottery(member: CharacterBody3D, studio: String, key: Vector4i, shape: String) -> void:
	pottery_orders.get_or_add(member.resident_id,[]).append({"studio":studio,"key":key,"shape":shape})
	home.save_in = 0.0
	sync_pottery()

func pottery_counter_open(id: String) -> bool:
	return home.graph.structure_rooms.has(id) and not home.closed_shops.has(id) \
		and home.within_service_hours(id) and home.facility_worker(id) != null

func pottery_dropoff(id: String) -> Dictionary:
	var dropoff: Dictionary = pottery_dropoffs.get(id,{})
	if not dropoff.is_empty() and not is_instance_valid(dropoff.prop):
		pottery_dropoffs.erase(id)
		return {}
	return dropoff

func put_pottery_away(routine, id: String, dropoff: Dictionary, delta: float) -> void:
	var worker: CharacterBody3D = routine.resident
	var prop: Node3D = dropoff.prop
	var counter: Node3D = prop.get_parent()
	var at := Editor.center(dropoff.staff.at)
	var courier: CharacterBody3D = dropoff.courier
	if (worker.position.distance_to(at) > .09 and is_instance_valid(courier) and courier != worker
			and courier.position.distance_to(at) < .75):
		worker.walk(Vector3.ZERO,delta)
		return
	if not routine.approach_work_station(dropoff.staff,"Going to collect the pottery",delta):
		dropoff.elapsed = 0.0
		prop.position = dropoff.rest
		return
	if dropoff.get("worker") != worker:
		dropoff.worker = worker
		dropoff.elapsed = 0.0
	dropoff.elapsed += delta
	var lift := smoothstep(.15,.56,dropoff.elapsed)
	var lower := smoothstep(.64,1.15,dropoff.elapsed)
	var surface := counter.to_global(dropoff.rest)
	var hand: Vector3 = worker.visual.to_global(PotteryVisit.HOLD+Vector3.UP*.14)
	var under := surface.lerp(counter.global_position,.62)
	prop.global_position = surface.lerp(hand,lift).lerp(under,lower)
	for arm: Node3D in worker.arms:
		arm.rotation.x = lerpf(-1.17,-.44,lower)
	worker.head_joint.rotation.x += .28*lower
	routine.message = "Taking the pottery from the counter" if lower == 0.0 else "Putting the pottery under the counter"
	if dropoff.elapsed >= 1.15:
		counter.remove_child(prop)
		prop.queue_free()
		pottery_dropoffs.erase(id)

func pottery_shelf(order: Dictionary) -> Dictionary:
	var room = home.graph.structure_rooms.get(order.studio)
	if room == null or home.facility_type(order.studio) != Facilities.POTTERY:
		return {}
	var options: Array = room.service_slots.get("Pottery shelf",[])
	for slot: Dictionary in options:
		if slot.key == order.key:
			return slot
	return options.front() if not options.is_empty() else {}

func finish_pottery_pickup(member: CharacterBody3D, delivered: bool) -> void:
	var id: String = member.resident_id
	if not pottery_pickups.has(id):
		return
	if delivered:
		for order: Dictionary in pottery_pickups[id]:
			pottery_orders[id].erase(order)
		if pottery_orders[id].is_empty():
			pottery_orders.erase(id)
		home.save_in = 0.0
	pottery_pickups.erase(id)
	sync_pottery()

func sync_pottery() -> void:
	for key: Vector4i in home.editor.pieces:
		if home.editor.pieces[key][0] != "Pottery shelf":
			continue
		var shelf: Node3D = home.editor.nodes[key]
		for child: Node in shelf.get_children():
			if child.has_meta("pending_pottery"):
				shelf.remove_child(child)
				child.queue_free()
	var amounts := {}
	for id: String in pottery_orders:
		var picked_up: Array = pottery_pickups.get(id,[]).duplicate()
		for order: Dictionary in pottery_orders[id]:
			if order in picked_up:
				picked_up.erase(order)
				continue
			var slot := pottery_shelf(order)
			if slot.is_empty():
				continue
			var counts: Dictionary = amounts.get_or_add(slot.key,{})
			var index: int = counts.get(order.shape,0)
			# shortcut: Show one dish of each kind per shelf tier. The rest stay queued.
			if index >= 3:
				continue
			counts[order.shape] = index+1
			var dish := PotteryVisit.create_prop(home.editor.nodes[slot.key],order.shape,true)
			dish.name = "Pottery" + order.shape.capitalize() + (str(index) if index > 0 else "")
			dish.position = PotteryVisit.shelf_position(order.shape,index)
			dish.set_meta("pending_pottery",true)
