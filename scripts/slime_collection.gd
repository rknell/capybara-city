extends RefCounted

const Model = preload("res://scripts/slime_art.gd")
const HAND := Vector4i(0,0,0,-1)
var owner_ref: WeakRef
var displays := {}
var surfaces := {}

func _init(leisure) -> void:
	owner_ref = weakref(leisure)

static func valid_record(value: Variant) -> bool:
	return value is Dictionary and (value.size() == 2 or (value.size() == 3 and value.get("stocked") is int and value.stocked >= 0 and value.get("spot") != HAND)) and Model.valid(value.get("recipe")) and value.get("spot") is Vector4i and (value.spot == HAND or value.spot.w == 1)

func held(member: CharacterBody3D) -> Dictionary:
	for record: Dictionary in owner_ref.get_ref().people.get(member.resident_id,{}).get("slimes",{}).values():
		if record.spot == HAND: return record
	return {}

func collect(member: CharacterBody3D,recipe: Dictionary, spot := HAND) -> void:
	if not Model.valid(recipe): return
	var leisure = owner_ref.get_ref()
	var collection: Dictionary = leisure.inventory(member).get_or_add("slimes",{})
	if collection.has(recipe.id): return
	collection[recipe.id] = {"recipe":recipe.duplicate(true),"spot":spot}
	if spot != HAND:
		var order := 0
		for person: Dictionary in leisure.people.values():
			for entry: Dictionary in person.get("slimes",{}).values():
				if entry.spot == spot: order = maxi(order,entry.get("stocked",-1)+1)
		collection[recipe.id].stocked = order
	leisure.home.save_in = 0.0
	refresh()

func surface_ok(routine,key: Vector4i) -> bool:
	var editor = routine.home.editor
	var support: Array = editor.pieces.get(key,[])
	return not support.is_empty() and key.w == 1 and editor.supports_surface_item(support[0],editor.Toys.SLIME) and not editor.pieces.has(key+editor.COUNTERTOP_OFFSET) and routine.residence_room() != null and routine.residence_room().cells.has(Vector2i(key.y,key.z))

func can_place(routine,key: Vector4i,at: Vector2i) -> bool:
	return not held(routine.resident).is_empty() and surface_ok(routine,key) and not surfaces.has(key) and routine.residence_room().cells.has(at) and at.distance_squared_to(Vector2i(key.y,key.z)) == 1 and routine.home.graph.edge(at,Vector2i(key.y,key.z)).is_empty()

func place(routine,key: Vector4i,at: Vector2i) -> bool:
	if routine.home.editor.cell_at(routine.resident.position) != at or not can_place(routine,key,at): return false
	var record := held(routine.resident)
	var id: String = record.recipe.id
	var carried := displays.get(id) as Node3D
	var actor = routine.resident
	var support: Node3D = routine.home.editor.nodes[key]
	var direction: Vector3 = support.global_position-actor.global_position
	actor.visual.rotation.y = atan2(direction.x,direction.z)
	var hand: Vector3 = actor.arms[0].to_global(Vector3(-.105,-.39,.065))
	var from_basis: Basis = carried.global_basis if is_instance_valid(carried) else Basis.IDENTITY.scaled(Vector3.ONE*1.35)
	record.spot = key
	routine.home.save_in = 0.0
	refresh()
	var placed := displays.get(id) as Node3D
	if is_instance_valid(placed):
		var end := placed.global_transform
		var grip: Node3D = placed.get_node("Handle/Grip")
		var grip_offset := placed.to_local(grip.global_position)
		var start := Transform3D(from_basis,hand-from_basis*grip_offset)
		var actor_at: Vector3 = actor.global_position
		placed.global_transform = start
		var lowering := placed.create_tween()
		lowering.tween_method(func(t: float):
			var travel := smoothstep(0.0,.72,t)
			placed.global_transform = start.interpolate_with(end,travel)
			placed.global_position.y += sin(PI*travel)*.09,0.0,1.0,.56)
		if actor.reach_gesture != null: actor.reach_gesture.kill()
		actor.reach_gesture = actor.create_tween()
		actor.reach_gesture.tween_method(func(t: float):
			if is_instance_valid(grip) and actor.global_position.distance_squared_to(actor_at) < .03:
				actor.pose_reaching_paw(actor.arms[0],grip.global_position,1.0-smoothstep(.74,1.0,t),2.35),0.0,1.0,.56)

	return true

func route_home(routine) -> bool:
	if held(routine.resident).is_empty(): return false
	var room = routine.residence_room()
	if room == null: return false
	for cell: Vector2i in room.cells:
		var key := Vector4i(0,cell.x,cell.y,1)
		if not surface_ok(routine,key) or surfaces.has(key): continue
		for side: Vector2i in routine.home.editor.STEPS:
			var at := Vector2i(key.y,key.z)+side
			if can_place(routine,key,at) and routine.route_to(routine.home.editor.center(at),"Taking slime home"):
				routine.slime_delivery = {"key":key,"at":at}
				return true
	return false

func refresh() -> void:
	var leisure = owner_ref.get_ref()
	var home = leisure.home
	var active := {}
	surfaces.clear()
	var latest := {}
	for person: Dictionary in leisure.people.values():
		for entry: Dictionary in person.get("slimes",{}).values():
			if entry.has("stocked"): latest[entry.spot] = maxi(latest.get(entry.spot,0),entry.stocked)
	var owners: Array = leisure.people.keys()
	owners.sort()
	for member_id in owners:
		var member: CharacterBody3D = home.residents_by_id.get(member_id)
		if member == null or not home.routines.has(member): continue
		var showed_hand := false
		var records: Dictionary = leisure.people[member_id].get("slimes",{})
		for id in records:
			var record: Dictionary = records[id]
			var spot: Vector4i = record.spot
			var shelf: bool = record.has("stocked") and home.editor.pieces.get(spot,[""])[0] == preload("res://scripts/facilities.gd").FINISHED_SHELF
			if shelf and latest[spot]-record.stocked >= 6: continue
			if spot != HAND and not shelf and (not surface_ok(home.routines[member],spot) or surfaces.has(spot)):
				record.erase("stocked")
				record.spot = HAND
				spot = HAND
				home.save_in = 0.0
			if spot == HAND and showed_hand: continue
			var parent: Node3D
			var at: Vector3
			if spot == HAND:
				showed_hand = true
				parent = member.arms[0]
				at = Vector3(-.105,-.39,.065)-Vector3.UP*(.168*1.35)
			else:
				parent = home.editor.nodes.get(spot)
				if parent == null: continue
				if shelf:
					var index: int = record.stocked % 6
					at = Vector3((index%3-1)*.21,.582+.238*floori(index/3.0),.065)
				else:
					at = Vector3.UP*home.editor.surface_height(home.editor.pieces[spot][0])
					surfaces[spot] = record.recipe
			active[id] = true
			var prop := displays.get(id) as Node3D
			if is_instance_valid(prop) and prop.get_parent() == parent: continue
			if is_instance_valid(prop):
				prop.hide()
				prop.queue_free()
			prop = Model.bucket(parent,at,record.recipe)
			prop.scale = Vector3.ONE*1.35
			var lighting: int = home.editor.room_light_layers(home.editor.cell_at(member.position) if spot == HAND else Vector2i(spot.y,spot.z))
			for mesh: MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false): mesh.layers = lighting
			displays[id] = prop
	for id in displays.keys():
		if not active.has(id):
			if is_instance_valid(displays[id]): displays[id].queue_free()
			displays.erase(id)
