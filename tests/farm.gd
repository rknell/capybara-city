extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = preload("res://scripts/facilities.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func town_at(path: String) -> Town:
	var town := Town.new()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	return town

func check_build(town: Town, id: String, anchor: Vector2i) -> void:
	var editor := town.editor
	town._build_action("Build")
	town.use_structure(Facilities.FARM,id)
	check(editor.tool.is_empty() and town.hud.palette_options == town.build_options("Floor") and town.hud.palette_filters.visible,
		"the farm opens with all outdoor finishes and ground filters")
	town.hud.palette_filter_buttons["Ground"].pressed.emit()
	check(town.hud.palette_options.size() == editor.TERRAIN.size()
		and editor.TERRAIN.all(func(surface): return surface in town.hud.palette_options),"the ground filter offers all six terrain finishes")
	check(town.hud.category_buttons["Floor"].text.contains("Ground")
		and not town.hud.category_buttons["Furniture"].visible and town.hud.story_up.disabled,
		"the farm hides furniture and uses the ground story")
	check(town.home.graph.structure_rooms[id].outdoors and editor.outdoor_areas[id].size() == 30,
		"the saved shape defines the farm's footprint")
	check(Facilities.SCARECROW not in Facilities.TYPES[Facilities.FARM].fixtures
		and not editor.pieces.values().any(func(item): return item[0] == Facilities.SCARECROW),
		"the farm template and checklist require only the crop bed")
	town._build_action("Facilities")
	town.hud.palette_filter_buttons["Crops"].pressed.emit()
	check(town.hud.palette_options == [Facilities.CROP_BED],"the farm's Crops filter offers the crop bed")
	town.hud.palette_filter_buttons["Farm extras"].pressed.emit()
	check(town.hud.palette_options == [Facilities.SCARECROW],"the farm offers a scarecrow as an extra")
	town._build_action(Facilities.SCARECROW)
	var scarecrow := anchor+Vector2i(4,1)
	click_build(town,editor.center(scarecrow)+Vector3.UP*.06)
	check(editor.pieces.get(Vector4i(0,scarecrow.x,scarecrow.y,1),[""])[0] == Facilities.SCARECROW,
		"the scarecrow can be placed from the farm catalogue")
	town._build_action("Walls")
	check(town.hud.palette_options == editor.FARM_EDGES and editor.FENCES.size() == 4 and editor.GATES.size() == 3
		and town.hud.palette_filter_buttons["Gates"].visible,"the farm offers four fences and three gate styles")
	for i in editor.FENCES.size():
		var tile := anchor+Vector2i(i,0)
		var edge := editor.edge_key(tile,tile+Vector2i.UP)
		check(editor.pieces.get(edge,[""])[0] == editor.FENCES[0],"the template uses split rails around its perimeter")
		town._build_action(editor.FENCES[i])
		editor.aim(editor.center(tile)-Vector3(0,0,.36))
		editor.commit()
		check(editor.pieces.get(edge,[""])[0] == editor.FENCES[i],"the selected fence replaces a perimeter section")
	var entrance := anchor+Vector2i(2,4)
	check(town.home.graph.connected(entrance,entrance+Vector2i.DOWN),"the farm entrance stays walkable")
	check(not town.home.graph.connected(anchor,anchor+Vector2i.UP),"fences block navigation across their edges")
	var closed := editor.pieces.duplicate()
	closed[editor.edge_key(entrance,entrance+Vector2i.DOWN)] = [editor.FENCES[0],0]
	check(not editor.indoor_areas(closed,editor.structures).enclosed.has(anchor),"a closed fence still encloses an outdoor site")
	town.use_structure(Facilities.FARM,id)
	town._build_action("Walls")
	var side := anchor+Vector2i(5,2)
	var edge := editor.edge_key(side,side+Vector2i.RIGHT)
	town._build_action("Ranch fence")
	click_build(town,editor.nodes[edge].position+Vector3.UP*.37)
	check(town.structure_id == id and editor.pieces.get(edge,[""])[0] == "Ranch fence",
		"clicking the existing fence saves its replacement on the same farm and edge")
	var gate_edge := editor.edge_key(entrance,entrance+Vector2i.DOWN)
	for gate: String in editor.GATES:
		town._build_action(gate)
		click_build(town,editor.center(entrance)+Vector3(0,.06,.38))
		check(editor.pieces.get(gate_edge,[""])[0] == gate and editor.nodes.has(gate_edge),
			"each gate style can be placed at the farm entrance")
		check(town.home.graph.connected(entrance,entrance+Vector2i.DOWN)
			and editor.nodes[gate_edge].find_children("*","StaticBody3D",true,false).is_empty(),
			"gate stays walkable in navigation and direct control")
	town._build_action("Floor")
	town._build_action("Concrete")
	editor.paint_area(editor.center(entrance),editor.center(entrance+Vector2i.RIGHT))
	editor.commit()
	check(town.home.graph.surface(entrance) == "Concrete" and not editor.floor_at(editor.pieces,entrance),
		"concrete paints outdoor ground without making an indoor floor")
	town._build_action("Bark")
	var bark := entrance+Vector2i.RIGHT
	click_build(town,editor.center(bark)+Vector3.UP*.06)
	check(town.home.graph.surface(bark) == "Bark" and not editor.floor_at(editor.pieces,bark),
		"bark paints outdoor ground without making an indoor floor")
	town._build_action("Path")
	var outside := entrance+Vector2i.DOWN
	click_build(town,editor.center(outside)+Vector3.UP*.06)
	check(editor.pieces.get(Vector4i(0,outside.x,outside.y,0)) == ["Path",0] and town.structure_id == id,
		"the farm's Path tool can connect to the outside of its entrance")
	town.use_structure(Facilities.HOME)
	check(town.category == "Shape" and not town.hud.category_buttons["Furniture"].is_visible_in_tree()
		and editor.FENCES[0] not in town.build_options("Walls"),"switching to a new Home starts its outline")
	town._build_action("Done")

func click_build(town: Town, point: Vector3) -> void:
	town.camera.look_at_from_position(point+Vector3(0,6,3),point)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = town.camera.unproject_position(point)
	mouse.pressed = true
	town._mouse_button(mouse)
	mouse.pressed = false
	town._mouse_button(mouse)

func check_gate_controls(town: Town, entrance: Vector2i) -> void:
	var editor := town.editor
	var outside := entrance+Vector2i.DOWN
	var key := editor.edge_key(entrance,outside)
	town.selected = town.residents[0]
	town.set_view(Town.View.PLAY)
	var routine = town.home.routines[town.selected]
	routine.relocate(editor.center(outside))
	check(town.interaction_label() == "Close gate","Play as offers Close gate beside an open gate")
	town.interact()
	check(not editor.gate_is_open(editor.pieces[key]) and not town.home.graph.connected(entrance,outside)
		and not editor.nodes[key].find_children("*","StaticBody3D",true,false).is_empty(),
		"closing the gate blocks routing and direct movement")
	var latch: Node3D = editor.nodes[key].get_node("Latch")
	for frame in 20:
		await physics_frame
		if frame in [7,11,14]:
			var paw := town.selected.arms[1].to_global(Vector3(.105,-.39,.065))
			check(paw.distance_to(latch.global_position) < .045,"the paw follows the latch as the gate closes")
	check(is_zero_approx(editor.nodes[key].get_meta("gate_angle")),"the gate swings shut")
	check(town.interaction_label() == "Open gate","Play as offers Open gate beside a closed gate")
	town.interact()
	check(editor.gate_is_open(editor.pieces[key]) and town.home.graph.connected(entrance,outside)
		and editor.nodes[key].find_children("*","StaticBody3D",true,false).is_empty(),
		"reopening the gate restores the passage")
	routine.relocate(editor.nodes[key].position)
	town.interact()
	check(editor.gate_is_open(editor.pieces[key]),"a resident in the opening prevents the gate from closing")
	town.set_view(Town.View.TOWN)

func run() -> void:
	var path := "user://test-farm-%s" % OS.get_process_id()
	var town := town_at(path)
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(-12,8)))
	town.editor.extend_road(town.editor.center(Vector2i(20,8)))
	town.editor.commit()
	town.editor.home_template(Vector2i(-9,1))
	var farmer := town.residents[0]
	town.home.move_in(farmer)
	var routine = town.home.routines[farmer]
	for action: String in routine.queue.duplicate():
		routine.cancel(action)
	var anchor := Vector2i(-2,1)
	var id := town.editor.structure_template(anchor,Facilities.FARM)
	var entrance := anchor+Vector2i(2,4)
	var gate := town.editor.edge_key(entrance,entrance+Vector2i.DOWN)
	check(town.home.graph.room_problem(town.home.graph.structure_rooms[id],Facilities.FARM).is_empty() and not town.editor.pieces.has(gate),
		"the farm template opens without a fence or gate")
	var perimeter := town.editor.fence_perimeter(town.editor.outdoor_site(anchor),0)
	perimeter[gate] = [town.editor.GATES[0],0,true]
	town.editor.apply(town.editor.pieces.merged(perimeter))
	check_build(town,id,anchor)
	await check_gate_controls(town,entrance)
	town.editor.toggle_gate(gate)
	var grocery := town.editor.structure_template(Vector2i(7,1),Facilities.GROCERY)
	var other := town.editor.structure_template(Vector2i(14,1),Facilities.GROCERY)
	var store: int = town.home.graph.structure_rooms[grocery].register_id
	var other_store: int = town.home.graph.structure_rooms[other].register_id
	town.home.grocery_stock[store] = {"Lettuce":5,"Broccoli":1}
	check(town.home.assign_facility(id,farmer,true),"assign the farmer through the facility job system")
	check(town._open_facility(id),"open the farm management panel")
	check(town.hud.facility_status.text.contains("Growing") and town.hud.facility_status.text.contains("Beetroot"),
		"farm panel shows crop varieties and growing status")
	town._close_furniture()
	var bed: String = town.home.duty_slot(id).id
	check(town.home.crop_ready_at[bed] > town.home.game_time,"a new bed starts growing")
	var plants: Node3D = town.home.crop_beds[bed]
	check(plants.scale.y < .25,"seedlings start small")
	routine.relocate(town.editor.center(Vector2i(-5,4)))
	town.home.crop_ready_at[bed] = town.home.game_time
	town.home.next_bunny_at = 0
	town.home.next_decision = 0
	await physics_frame
	await physics_frame
	check(town.home.bunny_farm == id and town.home.bunny != null,"a bunny appears by the ripe vegetables")
	check(routine.farm_task.get("chase",false),"the assigned farmer responds to the bunny")
	check(town.home.product_stock(store,"Tomatoes") == 0,"the store has no farm tomatoes before delivery")
	var gate_opened := false
	for frame in 650:
		await physics_frame
		if town.home.farm_gate_passages.has(gate):
			gate_opened = true
		if town.home.bunny == null:
			break
	check(gate_opened and not town.home.farm_gate_passages.has(gate),"the farmer opens and closes the gate on the way in")
	check(not town.editor.nodes[gate].get_node("GateBody/GateBarrier").disabled,"the farmer restores the gate collision behind them")
	check(not town.home.graph.connected(entrance,entrance+Vector2i.DOWN),"ordinary routes still treat the gate as closed")
	check(town.home.bunny == null and town.home.next_bunny_at > town.home.game_time,
		"the farmer chases the bunny away before another visit can start")
	for frame in 650:
		await physics_frame
		if routine.farm_crate != null:
			break
	check(routine.farm_crate != null and not plants.visible,"the farmer visibly carries the harvested vegetables")
	check(town.home.product_stock(store,"Tomatoes") == 0,"picking vegetables does not stock the supermarket")
	var shelf: Vector4i = town.home.store(store).slots["Grocery shelf"].key
	town.editor.demolish(shelf)
	check(routine.farm_crate == null and plants.visible,"removing the shelf returns the undelivered harvest to the bed")
	town.editor.undo()
	gate_opened = false
	for frame in 900:
		await physics_frame
		if town.home.farm_gate_passages.has(gate):
			gate_opened = true
		if town.home.product_stock(store,"Tomatoes") > 0:
			break
	check(gate_opened and not town.home.farm_gate_passages.has(gate),"the farmer closes the gate after leaving with the harvest")
	for crop: String in Facilities.CROPS:
		var starting := town.home.GROCERY_STOCK if crop == "Carrots" else 0
		var before: int = {"Lettuce":5,"Broccoli":1}.get(crop,starting)
		var delivered := town.home.HARVEST_SIZE if before <= town.home.LOW_STOCK else 0
		check(town.home.product_stock(store,crop) == before+delivered,"delivery only adds low-stock "+crop)
		check(town.home.product_stock(other_store,crop) == starting,"the farther grocery receives no "+crop)
	check(routine.farm_deliveries_today() == 1,"the bundled delivery uses one trip after the earlier canceled delivery")
	check(not plants.visible and town.home.beds_needing_compost.has(bed),
		"delivery leaves the harvested bed bare until the farmer brings compost")
	check(town._open_facility(id) and town.hud.facility_status.text.contains("Waiting for compost"),
		"the farm panel explains why the bed is bare")
	town._close_furniture()
	var apron := town.editor.pieces.duplicate()
	for x in range(3,10):
		apron[Vector4i(0,x,10,0)] = ["Pavers",0]
	town.editor.apply(apron)
	var centre := town.editor.structure_template(Vector2i(3,11),Facilities.RECYCLING)
	var recycling := town.home.recycling
	check(recycling.centres.has(centre),"the test has a working roadside recycling centre")
	if not recycling.centres.has(centre):
		quit(1)
		return
	recycling.batches[centre] = 2
	for batch in 2:
		recycling.tick_machines(recycling.PROCESS_SECONDS)
	for frame in 2900:
		await physics_frame
		if not town.home.beds_needing_compost.has(bed):
			break
	plants = town.home.crop_beds[bed]
	check(plants.visible and plants.scale.y < .25 and recycling.compost_available(id) == 1,
		"the farmer replants from the farm pile and has a portion left for the next harvest")
	town.home.restock_grocery(store)
	check(town.home.product_stock(store,"Tomatoes") == town.home.HARVEST_SIZE,"standard restock preserves delivered produce")
	var stocked := {}
	for crop: String in Facilities.CROPS:
		stocked[crop] = town.home.HARVEST_SIZE
	town.home.grocery_stock[other_store] = stocked
	town.home.crop_ready_at[bed] = town.home.game_time
	routine.choose_activity()
	check(routine.farm_task.is_empty() and plants.visible,"ripe vegetables stay in the bed while both stores have enough")
	check(town._open_facility(id) and town.hud.facility_status.text.contains("have enough produce"),
		"the farm panel explains why ripe vegetables are waiting")
	var population := town.residents.size()
	var healthy_needs: Dictionary = routine.needs.duplicate()
	for need: String in routine.needs:
		routine.needs[need] = 40.0
	town.residents.resize(20)
	town._update_facility()
	check(not town.hud.facility_status.text.contains("Consider another farm"),"one farmer covers 20 residents")
	town.residents.resize(25)
	town._update_facility()
	check(town.hud.facility_status.text.contains("Consider another farm"),"an unhappy farmer in a town of 25 gets the hint")
	routine.needs = healthy_needs
	town._update_facility()
	check(not town.hud.facility_status.text.contains("Consider another farm"),"a happy farmer does not get the hint")
	town.residents.resize(population)
	town._close_furniture()

	routine.relocate(town.editor.center(Vector2i(-5,4)))
	routine.needs.Tiredness = 20.0
	town.home.crop_ready_at[bed] = town.home.game_time+town.home.CROP_GROW_SECONDS*.3
	town.home.next_bunny_at = 0
	town.home.next_decision = 0
	await physics_frame
	await physics_frame
	check(town.home.bunny_farm == id and routine.farm_task.get("chase",false),
		"the farmer responds to a bunny on growing crops while both groceries are stocked")
	for frame in 650:
		if town.home.bunny == null:
			break
		await physics_frame
	check(town.home.bunny == null and town.home.game_time < town.home.bunny_leaves_at,
		"the farmer shoos the bunny before it leaves on its own")
	check(routine.farm_crate == null and plants.visible and town.home.crop_ready_at[bed] > town.home.game_time,
		"shooing leaves the growing crops in the bed")

	stocked["Tomatoes"] = town.home.LOW_STOCK
	town.home.crop_ready_at[bed] = town.home.game_time
	routine.relocate(town.editor.center(Vector2i(-5,4)))
	routine.needs.Tiredness = 20.0
	routine.choose_activity()
	check(routine.queue == ["Sleep"] and routine.farm_task.is_empty(),"a tired farmer sleeps before starting another delivery")
	for frame in 1500:
		await physics_frame
		if routine.farm_crate != null:
			break
	check(routine.needs.Tiredness > 60.0 and routine.farm_task.get("register",-1) == other_store,
		"the rested farmer skips the stocked grocery and delivers to the low-stock grocery")
	routine.needs.Tiredness = 20.0
	for frame in 1200:
		await physics_frame
		if town.home.product_stock(other_store,"Tomatoes") > town.home.LOW_STOCK:
			break
	check(town.home.product_stock(other_store,"Tomatoes") == town.home.LOW_STOCK+town.home.HARVEST_SIZE,
		"a farmer who gets tired on the way finishes the delivery")
	check(routine.farm_deliveries_today() == 2,"the second completed delivery uses the daily allowance")
	var ready_at: float = town.home.crop_ready_at[bed]
	town.free()

	town = town_at(path)
	for i in town.editor.FENCES.size():
		var tile := anchor+Vector2i(i,0)
		check(town.home.graph.edge(tile,tile+Vector2i.UP) == town.editor.FENCES[i],"fence variants survive reload")
	check(town.home.graph.surface(anchor+Vector2i(2,4)) == "Concrete","farm ground finishes survive reload")
	check(town.home.graph.surface(entrance+Vector2i.RIGHT) == "Bark"
		and town.editor.pieces.get(Vector4i(0,anchor.x+4,anchor.y+1,1),[""])[0] == Facilities.SCARECROW,
		"bark and the placed scarecrow survive reload")
	check(town.editor.pieces.get(gate,[]) == ["Crossbuck gate",0,false]
		and not town.home.graph.connected(entrance,entrance+Vector2i.DOWN),"the closed gate and its style survive reload")
	var gate_point: Vector3 = town.editor.nodes[gate].position+Vector3.UP*.46
	town.camera.look_at_from_position(gate_point+Vector3(0,6,3),gate_point)
	town._select_at(town.camera.unproject_position(gate_point))
	check(town.editor.gate_is_open(town.editor.pieces[gate]),"clicking the gate in town view opens it")
	check(town.home.facility_worker(id) == town.residents[0],"farmer assignment survives reload")
	check(is_equal_approx(town.home.crop_ready_at.get(bed,0.0),ready_at),"the crop cycle survives reload")
	check(town.home.beds_needing_compost.has(bed) and not town.home.crop_beds[bed].visible,
		"the second harvest also needs compost, and stays bare after reload")
	check(town.home.product_stock(store,"Tomatoes") == town.home.HARVEST_SIZE,"delivered stock survives reload")
	routine = town.home.routines[town.residents[0]]
	town.home.grocery_stock[other_store]["Tomatoes"] = town.home.LOW_STOCK
	town.home.crop_ready_at[bed] = town.home.game_time
	check(routine.farm_deliveries_today() == 2 and not routine.plan_farm_task() and routine.farm_task.is_empty(),
		"the farmer cannot start a third delivery after reloading on the same day")
	check(town.home.recycling.compost_available(id) == 1 and town.home.recycling.start(routine),
		"saved farm compost lets the farmer replant after reaching the daily delivery limit")
	for frame in 2900:
		await physics_frame
		if not town.home.beds_needing_compost.has(bed):
			break
	town.home.crop_ready_at[bed] = town.home.game_time
	check(town._open_facility(id) and town.hud.facility_status.text.contains("Daily delivery limit reached"),
		"the farm panel explains why ripe crops are waiting after two deliveries")
	town.home.game_time += town.home.DAY
	check(routine.farm_deliveries_today() == 0 and routine.plan_farm_task(),
		"the next in-game day restores the farmer's delivery allowance")
	var missing_fence := town.editor.edge_key(anchor,anchor+Vector2i.UP)
	var legacy_layout := town.editor.pieces.duplicate()
	legacy_layout.erase(gate)
	var legacy_sites := town.editor.structures.duplicate(true)
	legacy_sites[id].erase("footprint")
	legacy_sites[id].fence_boundary = true
	check(town.editor.save_layout(legacy_layout,{},legacy_sites,{}),"save a legacy farm with an open entrance")
	town.free()
	town = town_at(path)
	check(town.editor.outdoor_areas.get(id,{}).size() == 30 and not town.editor.pieces.has(gate)
		and town.editor.pieces.get(missing_fence,[""])[0] == town.editor.FENCES[0]
		and town.home.facility_configured(id) and town.editor.venue_gaps(id).is_empty(),
		"an old farm keeps its fencing and works through its existing opening")
	var custom_anchor := Vector2i(22,2)
	town._build_action("Build")
	town.use_structure(Facilities.FARM)
	town.town_focus = town.editor.center(custom_anchor+Vector2i(1,1))
	town._update_camera()
	var first := town.camera.unproject_position(town.editor.center(custom_anchor))
	var last := town.camera.unproject_position(town.editor.center(custom_anchor+Vector2i(3,2)))
	town._shape_stroke(first,last,false,true)
	town._build_action("Use shape")
	var custom_id := town.structure_id
	town._build_action("Facilities")
	town._build_action(Facilities.CROP_BED)
	click_build(town,town.editor.center(custom_anchor)+Vector3.UP*.06)
	check(not custom_id.is_empty() and town.editor.outdoor_areas.get(custom_id,{}).size() == 12
		and town.home.graph.structure_id(custom_anchor+Vector2i(3,2)) == custom_id
		and town.home.graph.structure_id(custom_anchor+Vector2i(4,1)).is_empty()
		and town.entrance_step.is_empty() and not town.home.graph.structure_rooms[custom_id].work_slot.is_empty(),
		"a hand-drawn farm opens after placing a crop bed")
	town._build_action("Floor")
	town._build_action("Dirt")
	town._build_action("Fill")
	town.editor.aim(town.editor.center(custom_anchor+Vector2i(3,2)))
	check(town.editor.stroke.size() == 12,"ground fill stops at the saved area without a fence")
	town._build_action("Done")
	var overhang := Vector4i(0,custom_anchor.x+2,custom_anchor.y,1)
	var overhang_item := [Facilities.CROP_BED,1,"legacy-overhanging-crop"]
	town.editor.apply(town.editor.pieces.merged({overhang:overhang_item}))
	check(town.editor.pieces.get(overhang) == overhang_item and town._edit_structure(custom_id),
		"a saved crop bed can extend beyond its farm boundary")
	town._facility_action("Close")
	town._build_action("Demolish")
	check(town._can_target_build_piece(overhang),"Demolish can select the overhanging bed")
	town.editor.mark_for_deletion(overhang)
	town.editor.demolish_stroke(town._can_demolish_piece)
	check(not town.editor.pieces.has(overhang) and town.editor.structures.has(custom_id),
		"Demolish removes the overhanging bed from its farm")
	town._build_action("Undo")
	check(town.editor.pieces.get(overhang) == overhang_item,"Undo restores the overhanging bed")
	town._build_action("Manage")
	town.hud.facility_remove.pressed.emit()
	check(not town.editor.structures.has(custom_id) and not town.editor.pieces.has(overhang)
		and town.editor.structures.has(id),"Delete venue removes the overhanging bed and preserves the other farm")
	town.free()
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Farm failures: ",failures)
	quit(int(failures > 0))
