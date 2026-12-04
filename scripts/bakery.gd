extends RefCounted

const Editor = preload("res://scripts/plot_editor.gd")
const F = Editor.Facilities
const Art = Editor.FacilityArt
const Toy = preload("res://scripts/toy_art.gd")
const LOW_STOCK := 1
const BATCH := 4
const STATIONS := [F.BAKERY_MIXER,F.BAKERY_MIXER,F.BAKERY_MIXER,F.DOUGH_TABLE,"Bakery oven","Bakery oven","Bakery oven",F.BREAD_DISPLAY]
const ACTIONS := ["Adding flour to the mixer","Pouring water into the mixer","Mixing the dough","Rolling baguettes",
	"Loading baguettes into the oven","Baking the baguettes","Taking the baguettes out of the oven","Stocking the bread display"]
const SECONDS := [1.15,1.15,1.6,2.25,1.4,2.2,1.2,1.2]

var home: Node
var stock := {}
var orders := {}
var work := {}
var deliveries := {}
var carried := {}
var stored_art := {}

func _init(world: Node) -> void:
	home = world

func stock_for(id: String) -> int:
	return stock.get(id,0)

func snapshot() -> Dictionary:
	return {"stock":stock,"orders":orders}

func restore(data: Variant) -> void:
	if not data is Dictionary:
		return
	var supplies = data.get("stock",{})
	if supplies is Dictionary:
		for id in supplies:
			if id is String and home.facility_type(id) == F.BAKERY and supplies[id] is int:
				stock[id] = clampi(supplies[id],0,BATCH+LOW_STOCK)
	var saved_orders = data.get("orders",{})
	if saved_orders is Dictionary:
		for id in saved_orders:
			var member: CharacterBody3D = home.residents_by_id.get(id)
			if member == null or home.leisure.count(member,"pastries") == 0 or not saved_orders[id] is Dictionary:
				continue
			var key = saved_orders[id].get("key")
			orders[id] = {"key":key} if key is Vector4i else {}
	refresh()

func refresh() -> void:
	for routine in work.keys():
		stop_work(routine)
	for routine in deliveries.keys():
		stop_delivery(routine)
	for id: String in home.graph.structure_types:
		if home.facility_type(id) == F.BAKERY:
			draw_stock(id)
	for id: String in orders:
		draw_stored(id)

func display(id: String) -> Node3D:
	var room = home.graph.structure_rooms.get(id)
	return null if room == null else home.editor.nodes.get(room.slots.get(F.BREAD_DISPLAY,{}).get("key"))

func draw_stock(id: String) -> void:
	var shelf := display(id)
	if not is_instance_valid(shelf):
		return
	var previous := shelf.get_node_or_null("BaguetteStock")
	if previous != null:
		previous.free()
	var bread := Art.hinge(shelf,Vector3.ZERO,"BaguetteStock")
	var key: Vector4i = home.graph.structure_rooms[id].slots[F.BREAD_DISPLAY].key
	var wide: bool = home.editor.pieces[key].size() == 3
	for i in stock_for(id):
		var at := Vector3(0,.994 if i < 3 else .744,.164-.152*(i%3))
		if wide:
			at = Vector3(.8*(i%2),.994 if i < 4 else .744,.164-.17*(int(i/2)%2))
		Art.baguette(bread,at)
	home.leisure.light_plushes(bread,Editor.cell_at(shelf.position))

func stop_work(routine) -> void:
	if not work.has(routine):
		return
	var state: Dictionary = work[routine]
	work.erase(routine)
	if is_instance_valid(state.get("prop")):
		state.prop.free()
	if is_instance_valid(state.get("door")):
		state.door.rotation.y = 0.0
	if state.has("guest"):
		reset_rolling_arms(routine.resident)
		reset_rolling_arms(state.guest.resident)
		if state.has("handoff"):
			for actor: CharacterBody3D in [routine.resident,state.guest.resident]:
				actor.visual.position.x = 0
				actor.visual.position.z = 0
		draw_stock(state.id)
	elif state.get("stage") == 3:
		reset_rolling_arms(routine.resident)

func tick_work(routine, id: String, delta: float) -> void:
	var room = home.graph.structure_rooms[id]
	var guest = null
	for customer in home.routines.values():
		if customer.service_call == id and not customer.being_carried and customer.slot.get("key") == room.work_slot.key:
			guest = customer
			break
	var state: Dictionary = work.get(routine,{})
	if state.has("guest") and state.guest != guest:
		stop_work(routine)
		state = {}
	if state.has("stage") or stock_for(id) <= LOW_STOCK and (guest == null or stock_for(id) == 0):
		if state.is_empty():
			state = {"id":id,"stage":0,"elapsed":0.0}
			work[routine] = state
		bake(routine,room,state,delta)
	elif guest != null:
		if state.is_empty():
			state = {"id":id,"guest":guest,"elapsed":0.0}
			work[routine] = state
		serve(routine,room,state,delta)
	else:
		routine.approach_work_station(room.work_slot,"Serving customers · Bakery",delta)

func bake(routine, room, state: Dictionary, delta: float) -> void:
	var stage: int = state.stage
	var station: Dictionary = room.slots[STATIONS[stage]]
	var at := Editor.center(station.at)
	var fixture: Node3D = home.editor.nodes[station.key]
	var worker: CharacterBody3D = routine.resident
	if stage <= 2:
		station = station.merged({"offset":fixture.basis.x*-.21+fixture.basis.z*.045})
	var arrived: bool = routine.approach_work_station(station,ACTIONS[stage],delta)
	if not arrived:
		worker.arms[0].rotation.x = -.85
		worker.arms[1].rotation.x = -.85
		if not is_instance_valid(state.get("prop")):
			if stage == 3:
				state.prop = Art.hinge(worker.visual,Vector3.ZERO,"DoughBowl")
				Toy.oval(state.prop,Vector3.ZERO,Vector3(.30,.13,.28),"b6cbce")
				Toy.oval(state.prop,Vector3.UP*.05,Vector3(.23,.085,.21),"ead3a4")
			elif stage in [4,7]:
				state.prop = batch_tray(worker.visual,stage == 7)
		if is_instance_valid(state.get("prop")):
			state.prop.position = Vector3(0,.64,.51)
			state.prop.rotation = Vector3.ZERO
		return
	if state.elapsed == 0.0:
		if is_instance_valid(state.get("prop")):
			state.prop.free()
		state.prop = Art.hinge(worker.visual,Vector3.ZERO,"BakeryAction")
		if stage in [0,1]:
			var flour := stage == 0
			Toy.box(state.prop,Vector3.ZERO,Vector3(.17,.24,.15),"e9d6b9" if flour else "a8d2d8")
			Toy.box(state.prop,Vector3(0,.03,.08),Vector3(.13,.085,.018),"bd8964" if flour else "658da6")
		elif stage == 3:
			for i in BATCH:
				var raw := Art.baguette(state.prop,Vector3(0,0,-.12+.085*i),false)
				raw.scale.x = .32
				raw.scale.z = .65
			var pin := Art.hinge(state.prop,Vector3.ZERO,"RollingPin")
			Toy.disc(pin,Vector3.ZERO,Vector3(.061,.31,.061),"b88a5d").rotation.z = PI/2
			Toy.disc(pin,Vector3.ZERO,Vector3(.028,.43,.028),"a16c46").rotation.z = PI/2
		elif stage in [4,6,7]:
			state.prop.free()
			state.prop = batch_tray(worker.visual,stage >= 6)
		if stage in [4,6]:
			state.door = fixture.get_node("OvenDoor")
		for part: MeshInstance3D in state.prop.find_children("*","MeshInstance3D",true,false):
			part.layers = home.editor.room_light_layers(Editor.cell_at(at))
	state.elapsed += delta
	var progress := minf(1.0,state.elapsed/SECONDS[stage])
	var prop: Node3D = state.prop
	var hand: Vector3 = worker.visual.to_global(Vector3(0,.65,.52))
	var reach := sin(progress*PI)
	worker.head_joint.rotation.x += .17
	for arm: Node3D in worker.arms:
		arm.rotation.x = -.72-.48*reach
	match stage:
		0,1:
			prop.global_position = hand.lerp(fixture.to_global(Vector3(.07,1.02,.23)),reach)
			prop.rotation.x = -1.18*reach
			var stream: MeshInstance3D = prop.get_node_or_null("Pour")
			if stream == null:
				stream = Toy.disc(prop,Vector3.ZERO,Vector3(.035,.17,.035),"fff1d8" if stage == 0 else "76cde7")
				stream.name = "Pour"
				stream.layers = home.editor.room_light_layers(station.at)
			stream.visible = reach > .64
			stream.global_position = fixture.to_global(Vector3(.03,.923,.12))
			stream.global_rotation = Vector3.ZERO
		2:
			var hook: Node3D = fixture.get_node("MixerHook")
			hook.rotation.y += delta*15.0
			if prop.get_child_count() == 0:
				Toy.oval(prop,Vector3.ZERO,Vector3(.29,.06,.26),"ead3a4").layers = home.editor.room_light_layers(station.at)
			prop.global_position = fixture.to_global(Vector3(0,.855,.1))
			prop.rotation.y += delta*7.0
		3:
			prop.global_transform = fixture.global_transform
			prop.global_position += Vector3.UP*.81
			var stroke := sin(progress*TAU*4.0)
			worker.body.rotation.x = .12
			var pin: Node3D = prop.get_node("RollingPin")
			pin.position = Vector3(0,.065,.063+.16*stroke)
			pin.rotation.x = stroke*2.1
			for arm: Node3D in worker.arms:
				var grip := pin.to_global(Vector3(-signf(arm.position.x)*.19,0,0))
				routine.pose_reaching_paw(arm,grip,.95)
			for i in BATCH:
				var raw: Node3D = prop.get_child(i)
				raw.scale.x = lerpf(.32,1.0,smoothstep(i*.15,i*.15+.42,progress))
		4,6:
			state.door.rotation.y = -1.16*minf(1.0,reach*2.5)
			var slide := smoothstep(.18,.80,progress)
			if stage == 6:
				slide = 1.0-slide
			prop.global_position = hand.lerp(fixture.to_global(Vector3(0,.405,.32)),slide)
			prop.global_rotation = fixture.global_rotation
			prop.scale = Vector3.ONE.lerp(Vector3.ONE*.83,slide)
		5:
			var heat: MeshInstance3D = prop.get_node_or_null("OvenGlow")
			if heat == null:
				heat = Toy.box(prop,Vector3.ZERO,Vector3(.30,.12,.008),"df8d4a")
				heat.name = "OvenGlow"
				heat.layers = home.editor.room_light_layers(station.at)
			prop.global_position = fixture.to_global(Vector3(0,.45,.373))
			prop.global_rotation = fixture.global_rotation
			heat.scale.x = .28 + .035*sin(progress*TAU*2.0)
		7:
			var shelf_at := Editor.center(station.face)+fixture.basis.z*.12
			shelf_at.y = fixture.position.y+.975
			prop.global_position = hand.lerp(shelf_at,smoothstep(.15,.88,progress))
			prop.global_rotation = fixture.global_rotation
	if progress < 1.0:
		return
	prop.free()
	state.erase("prop")
	if stage == 3:
		reset_rolling_arms(worker)
	if is_instance_valid(state.get("door")):
		state.door.rotation.y = 0.0
	state.elapsed = 0.0
	state.stage += 1
	if state.stage == STATIONS.size():
		stock[state.id] = stock_for(state.id)+BATCH
		draw_stock(state.id)
		stop_work(routine)
		home.save_in = 0.0

func reset_rolling_arms(worker: CharacterBody3D) -> void:
	for arm: Node3D in worker.arms:
		arm.basis = Basis.IDENTITY

func batch_tray(parent: Node3D, baked: bool) -> Node3D:
	var tray := Art.hinge(parent,Vector3.ZERO,"BaguetteTray")
	Toy.box(tray,Vector3.ZERO,Vector3(.56,.025,.325),"777b7b")
	for i in BATCH:
		var bread := Art.baguette(tray,Vector3(0,.052,-.12+i*.079),baked)
		bread.scale.z = .54
	return tray

func serve(routine, room, state: Dictionary, delta: float) -> void:
	var worker: CharacterBody3D = routine.resident
	var guest = state.guest
	var customer: CharacterBody3D = guest.resident
	var hand: Vector3 = worker.visual.to_global(Vector3(0,.69,.53))
	if not is_instance_valid(state.get("prop")):
		var bread := display(state.id).get_node("BaguetteStock")
		var loaf := bread.get_child(bread.get_child_count()-1) as Node3D
		var key: Vector4i = room.slots[F.BREAD_DISPLAY].key
		var loaf_at := loaf.global_position
		loaf_at.y = Editor.center(Vector2i(key.y,key.z)).y
		var loaf_tile := Editor.cell_at(loaf_at)
		var target := {}
		for access: Dictionary in room.service_slots[F.BREAD_DISPLAY]:
			if access.key != key or access.at == guest.slot.at:
				continue
			if target.is_empty() or access.face == loaf_tile:
				target = access
			if access.face == loaf_tile:
				break
		if target.is_empty() or not routine.approach_work_station(target,"Picking a baguette from the display",delta,[guest.slot.at]):
			return
		state.pickup = loaf.global_position
		loaf.reparent(worker.visual)
		state.prop = loaf
		return
	var prop: Node3D = state.prop
	if state.has("pickup"):
		routine.message = "Picking a baguette from the display"
		state.elapsed += delta
		var lift := smoothstep(0.0,.45,state.elapsed)
		prop.global_position = state.pickup.lerp(hand,lift)+Vector3.UP*.08*sin(PI*lift)
		hold_bread(routine,prop,smoothstep(.0,.16,state.elapsed))
		if state.elapsed >= .45:
			state.erase("pickup")
			state.elapsed = 0.0
		return
	if not routine.approach_work_station(room.work_slot,"Bringing a baguette to the counter",delta,[guest.slot.at]):
		prop.position = Vector3(0,.68,.48)
		prop.rotation = Vector3.ZERO
		hold_bread(routine,prop)
		return
	state.elapsed += delta
	state.handoff = smoothstep(.10,1.20,state.elapsed)
	routine.message = "Handing over a fresh baguette"
	guest.message = "Receiving a fresh baguette"
	if state.elapsed < 1.20:
		return
	stock[state.id] -= 1
	orders[customer.resident_id] = {}
	home.leisure.add(customer,"pastries",2)
	prop.reparent(customer.visual)
	prop.rotation = Vector3(0,.12,.14)
	carried[customer] = prop
	state.erase("prop")
	var exit = home.workplace_exit(state.id,customer)
	stop_work(routine)
	guest.finish(true)
	if exit is Vector3:
		guest.route_to(exit,"Leaving with a baguette")

# Both residents have finished walking and their room floor offsets are known here.
func pose_handoffs() -> void:
	for baker in work:
		var state: Dictionary = work[baker]
		if not state.has("handoff"): continue
		var guest = state.guest
		var worker: CharacterBody3D = baker.resident
		var customer: CharacterBody3D = guest.resident
		var prop: Node3D = state.prop
		var t: float = state.handoff
		var counter: Node3D = home.editor.nodes[guest.slot.key]
		var forward := worker.position.direction_to(customer.position)
		forward.y = 0.0
		for actor: CharacterBody3D in [worker,customer]:
			var lean := forward*(.10 if actor==worker else -.16)*sin(PI*t)
			actor.visual.position.x = lean.x
			actor.visual.position.z = lean.z
		var give: Vector3 = worker.visual.to_global(Vector3(0,.69,.49))
		var take: Vector3 = customer.visual.to_global(Vector3(0,.69,.49))
		var exchange := (give+take)*.5-counter.global_basis.x*.13
		exchange.y = maxf(exchange.y,counter.global_position.y+.865)
		prop.global_position = give.lerp(exchange,smoothstep(.0,.40,t)).lerp(take,smoothstep(.61,1.0,t))
		prop.global_rotation.y = worker.visual.rotation.y
		hold_bread(baker,prop,1.0-smoothstep(.60,.89,t))
		hold_bread(guest,prop,smoothstep(.17,.40,t))

func hold_bread(routine, loaf: Node3D, amount := 1.0) -> void:
	var actor: CharacterBody3D = routine.resident
	for paw: Node3D in actor.arms:
		var side := signf(actor.visual.global_basis.x.dot(loaf.global_basis.x))*signf(paw.position.x)
		var grip := loaf.to_global(Vector3(side*.15,-.023,.018))
		routine.pose_reaching_paw(paw,grip,amount,2.6)

func consume(member: CharacterBody3D) -> void:
	var id: String = member.resident_id
	orders.erase(id)
	if is_instance_valid(carried.get(member)):
		carried[member].free()
	carried.erase(member)
	if is_instance_valid(stored_art.get(id)):
		stored_art[id].free()
	stored_art.erase(id)
	if home.routines.has(member):
		stop_delivery(home.routines[member])

func update_carry(routine) -> void:
	var member: CharacterBody3D = routine.resident
	var id: String = member.resident_id
	if not orders.has(id) or orders[id].has("key"):
		return
	if not is_instance_valid(carried.get(member)):
		carried[member] = Art.baguette(member.visual,Vector3.ZERO)
	var prop: Node3D = carried[member]
	if deliveries.get(routine,{}).get("elapsed",0.0) > 0.0:
		return
	prop.position = Vector3(.01,.63,.44)
	prop.rotation = Vector3(0,.18,.17)
	var layers: int = home.editor.room_light_layers(Editor.cell_at(member.position))
	for mesh: MeshInstance3D in prop.get_children():
		mesh.layers = layers
	if not member.sitting and routine.timer <= 0.0:
		hold_bread(routine,prop)

func storage_target(routine, room) -> Dictionary:
	if room == null:
		return {}
	var occupied: Array = []
	for order: Dictionary in orders.values():
		if order.has("key"):
			occupied.append(order.key)
	for delivery: Dictionary in deliveries.values():
		occupied.append(delivery.key)
	for cell: Vector2i in room.cells:
		var key := Vector4i(0,cell.x,cell.y,1)
		var kind: String = home.editor.pieces.get(key,[""])[0]
		if kind not in F.COUNTERS or key in occupied or home.editor.pieces.has(key+Editor.COUNTERTOP_OFFSET):
			continue
		for step: Vector2i in Editor.STEPS:
			var access := cell+step
			if room.cells.has(access) and home.graph.edge(cell,access).is_empty() and not routine.route_between(routine.resident.position,Editor.center(access)).is_empty():
				return {"key":key,"at":access,"face":cell}
	for target: Dictionary in room.fridges.values():
		if not routine.route_between(routine.resident.position,Editor.center(target.at)).is_empty():
			return target.duplicate()
	return {}

func tick_delivery(routine, delta: float) -> bool:
	var member: CharacterBody3D = routine.resident
	var id: String = member.resident_id
	if not orders.has(id) or orders[id].has("key"):
		return false
	var target: Dictionary = deliveries.get(routine,{})
	var room = routine.residence_room()
	if not target.is_empty() and home.editor.nodes.get(target.key) != target.fixture:
		stop_delivery(routine)
		target = {}
	if target.is_empty():
		target = storage_target(routine,room)
		if target.is_empty():
			return false
		target.fixture = home.editor.nodes[target.key]
		target.elapsed = 0.0
		deliveries[routine] = target
	var fridge := target.has("id")
	var action := "Putting the baguette in the fridge" if fridge else "Leaving the baguette on the counter"
	if not routine.approach_work_station(target,"Carrying a baguette home" if target.elapsed == 0.0 else action,delta):
		return true
	if fridge and not routine.fridge_turn(target) and home.fridge_users.get(target.id) != member:
		routine.message = "Waiting for the fridge with a baguette"
		return true
	if fridge:
		home.fridge_users[target.id] = member
	routine.message = action
	var fixture: Node3D = target.fixture
	var door := fixture.get_node_or_null("FridgeDoor") as Node3D
	var finish_at := Vector3(0,.67,.28) if fridge else Vector3(0,Editor.surface_height(home.editor.pieces[target.key][0])+.063,0)
	if not is_instance_valid(carried.get(member)):
		update_carry(routine)
	target.elapsed += delta
	var progress := smoothstep(.23,.88,target.elapsed)
	if door != null:
		door.rotation.y = -2.92*smoothstep(.0,.22,target.elapsed)*(1.0-smoothstep(.81,1.14,target.elapsed))
	var prop: Node3D = carried[member]
	prop.global_position = member.visual.to_global(Vector3(0,.64,.45)).lerp(fixture.to_global(finish_at),progress)+Vector3.UP*.07*sin(PI*progress)
	prop.global_rotation = fixture.global_rotation
	hold_bread(routine,prop,1.0-smoothstep(.76,1.10,target.elapsed))
	if door != null:
		var handle := door.find_child("Handle",true,false) as Node3D
		if handle != null:
			routine.pose_reaching_paw(member.arms[0],handle.global_position,smoothstep(.0,.14,target.elapsed)*(1.0-smoothstep(.98,1.14,target.elapsed)),2.5)
	if target.elapsed >= 1.15:
		orders[id] = {"key":target.key}
		carried.erase(member)
		prop.free()
		stop_delivery(routine)
		draw_stored(id)
		home.save_in = 0.0
		routine.plan()
	return true

func stop_delivery(routine) -> void:
	if not deliveries.has(routine):
		return
	var target: Dictionary = deliveries[routine]
	deliveries.erase(routine)
	reset_rolling_arms(routine.resident)
	routine.waypoints.clear()
	if target.has("id") and home.fridge_users.get(target.id) == routine.resident:
		home.fridge_users.erase(target.id)
	if is_instance_valid(target.fixture):
		var door := target.fixture.get_node_or_null("FridgeDoor") as Node3D
		if door != null:
			door.rotation.y = 0.0

func draw_stored(id: String) -> void:
	if is_instance_valid(stored_art.get(id)):
		stored_art[id].free()
	stored_art.erase(id)
	var key = orders[id].get("key")
	var fixture: Node3D = home.editor.nodes.get(key)
	if not is_instance_valid(fixture):
		return
	var kind: String = home.editor.pieces[key][0]
	var member: CharacterBody3D = home.residents_by_id.get(id)
	if member == null or home.routines[member].residence_room() != home.graph.room_at.get(Vector2i(key.y,key.z)):
		return
	if kind in F.COUNTERS and not home.editor.pieces.has(key+Editor.COUNTERTOP_OFFSET):
		var loaf := Art.baguette(fixture,Vector3(0,Editor.surface_height(kind)+.063,0))
		stored_art[id] = loaf
		home.leisure.light_plushes(loaf,Editor.cell_at(fixture.position))
