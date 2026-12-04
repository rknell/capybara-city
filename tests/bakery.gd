extends SceneTree

const Town = preload("res://scripts/town.gd")
const F = Town.Facilities

var folder := "user://bakery-test-%d" % OS.get_process_id()
var town: Town
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL ",detail)
		failures += 1

func open_town() -> void:
	town = Town.new()
	town.editor.path = folder+".plots"
	town.home.path = folder+".home"
	town.wardrobe_save_path = folder+".wardrobe"
	root.add_child(town)
	town.home.game_time = 12.0*town.home.HOUR
	town.home.next_decision = 10000.0
	town.set_view(Town.View.TOWN)

func wait_for(condition: Callable, frames := 2600) -> bool:
	for frame in frames:
		if condition.call():
			return true
		await physics_frame
	return false

func fixture(cell: Vector2i) -> Vector4i:
	return Vector4i(0,cell.x,cell.y,1)

func run() -> void:
	open_town()
	var editor := town.editor
	var home := town.home
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-32,7)))
	editor.extend_road(editor.center(Vector2i(0,7)))
	editor.commit()
	var bakery := editor.structure_template(Vector2i(-29,0),F.BAKERY)
	var homes: Array[String] = []
	for x in [-19,-12,-5]:
		homes.append(editor.structure_template(Vector2i(x,1),F.HOME))
	if bakery.is_empty() or homes.has(""):
		check(false,"test templates fit the roadside")
		quit(1)
		return
	var counter := fixture(Vector2i(-10,1))
	var layout := editor.pieces.duplicate()
	layout[counter] = [F.COUNTERS[0],0]
	editor.apply(layout)
	for i in homes.size():
		var room = home.graph.structure_rooms[homes[i]]
		if room.beds.is_empty() or not home.assign_bed(town.residents[i],room.beds.keys()[0]):
			check(false,"resident has a reachable home · "+room.problem)
			quit(1)
			return
		var routine = home.routines[town.residents[i]]
		for action in routine.queue.duplicate():
			routine.cancel(action)
		routine.morning_day = floori(home.game_time/home.DAY)
	var baker := town.residents[0]
	var worker = home.routines[baker]
	var first := town.residents[1]
	var second := town.residents[2]
	# School-age residents can buy bread, while the adult runs the bakery.
	check(home.assign_facility(bakery,baker,true),"assign the baker")
	if failures > 0:
		quit(1)
		return
	var shelf: Node3D = home.bakery.display(bakery)
	var bakery_room = home.graph.structure_rooms[bakery]
	var display_key: Vector4i = bakery_room.slots[F.BREAD_DISPLAY].key
	var display_tile := Vector2i(display_key.y,display_key.z)
	var second_tile := display_tile+Vector2i.RIGHT
	check(editor.occupied_cells.get(second_tile) == display_key,"the display reserves both floor tiles")
	check(not editor.fits(fixture(second_tile),[F.DOUGH_TABLE,0]),"furniture cannot overlap the second tile")
	check(editor.cells(display_key,[F.BREAD_DISPLAY,1,"wide"]) == [display_tile,display_tile+Vector2i.UP],"the wide footprint rotates")
	var outside := editor.center(Vector2i(-27,5))
	var stages := {}
	check(await wait_for(func():
		stages[worker.message] = true
		return home.bakery.stock_for(bakery) == home.Bakery.BATCH),"a batch reaches the bread display")
	check(home.Bakery.ACTIONS.all(func(action): return stages.has(action)),"baker performs all production stages")
	var loaves := shelf.get_node("BaguetteStock")
	check(loaves.get_child_count() == home.Bakery.BATCH,"the shelf shows every stocked loaf")
	check(loaves.get_children().any(func(loaf): return loaf.position.x > editor.STEP/2),
		"baguettes are visible on both halves of the shelf")

	for customer in [first,second]:
		var routine = home.routines[customer]
		var slot := home.visit_slot(bakery,customer)
		if slot.is_empty():
			check(false,"customer has a reachable counter")
			break
		routine.relocate(outside)
		check(routine.visit_facility(bakery),"walk in and order at the bakery")
		check(await wait_for(func(): return worker.message == "Handing over a fresh baguette"),"baker hands over the loaf")
		var shared_grip := await wait_for(func():
			var state: Dictionary = home.bakery.work.get(worker,{})
			if not state.has("handoff") or state.handoff < .42 or state.handoff > .60: return false
			var loaf: Node3D = state.prop
			for actor: CharacterBody3D in [baker,customer]:
				for paw: Node3D in actor.arms:
					var palm := paw.to_global(Vector3(signf(paw.position.x)*.105,-.39,.065))
					var local := loaf.to_local(palm)
					if absf(local.x) > .24 or Vector2(local.y,local.z).length() > .083: return false
			return true,72)
		check(shared_grip,"baker and customer hold the same loaf at the counter before release")
		check(await wait_for(func():
			return home.bakery.carried.has(customer) and home.location_at(customer.position) != bakery_room),
			"customer walks out holding a baguette")
		check(await wait_for(func(): return home.bakery.orders.get(customer.resident_id,{}).has("key")),"customer stores the baguette at home")
		var order: Dictionary = home.bakery.orders.get(customer.resident_id,{})
		if customer == first:
			check(order.get("key") == counter and home.bakery.stored_art.has(customer.resident_id),"the spare counter displays the baguette")
		else:
			check(order.get("key") == routine.residence_room().slots["Fridge"].key,"the fridge stores bread when there is no spare counter")
	check(home.bakery.stock_for(bakery) == 2,"serving two baguettes removes two from the display")
	home.leisure.add(first,"pastries",-2)
	check(not home.bakery.stored_art.has(first.resident_id),"eating the bread clears the countertop")
	var returning = home.routines[first]
	returning.relocate(editor.center(home.visit_slot(bakery,first).at))
	check(returning.visit_facility(bakery),"return to the bakery after using the last loaf")
	check(await wait_for(func(): return home.bakery.stock_for(bakery) == 1),"the third sale reaches the restock threshold")
	check(await wait_for(func(): return home.bakery.stock_for(bakery) == 5),"the baker automatically restocks a low display")
	check(await wait_for(func(): return home.bakery.stored_art.has(first.resident_id)),"the new baguette reaches the cleared counter")
	check(home.save_state(),"save the bread display and household orders")
	var orders: Dictionary = home.bakery.orders.duplicate(true)
	town.free()
	open_town()
	check(town.home.bakery.stock_for(bakery) == 5 and town.home.bakery.orders == orders,"stock and stored baguettes survive reload")
	check(town.home.bakery.stored_art.size() == 1,"the countertop baguette returns after reload")
	var old_layout := town.editor.pieces.duplicate()
	old_layout[display_key] = [F.BREAD_DISPLAY,0]
	check(town.editor.save_layout(old_layout,{},town.editor.structures,{},town.editor.venue_boundaries),"write an older single-tile bread display")
	town.free()
	open_town()
	check(town.editor.occupied_cells.get(second_tile) == display_key,"an existing display expands into an open second tile")

	old_layout = town.editor.pieces.duplicate()
	var anchor := Vector2i(-29,0)
	for offset in [Vector2i(1,0),Vector2i(2,0),Vector2i(4,0),Vector2i(4,2)]:
		old_layout.erase(fixture(anchor+offset))
	old_layout[fixture(anchor+Vector2i(1,1))] = ["Pastry display",0]
	old_layout[fixture(anchor+Vector2i(2,1))] = ["Takeaway counter",0]
	check(town.editor.save_layout(old_layout,{},town.editor.structures,{},town.editor.venue_boundaries),"write a legacy template")
	town.free()
	open_town()
	check(town.home.facility_configured(bakery),"the legacy template receives reachable dough equipment on reload")
	check(town.editor.pieces[fixture(anchor+Vector2i(1,1))] == [F.BREAD_DISPLAY,0],
		"the legacy display stays usable when the counter blocks its second tile")
	town.free()
	for extension in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(folder+extension)
	if failures == 0:
		print("Bakery passed")
	quit(0 if failures == 0 else 1)
