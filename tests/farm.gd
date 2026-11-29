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
	check(editor.tool == "Dirt" and town.hud.palette_options == ["Dirt","Concrete"] and not town.hud.palette_filters.visible,
		"the farm opens with outdoor ground finishes")
	check(town.hud.category_buttons["Floor"].text.contains("Ground")
		and not town.hud.category_buttons["Furniture"].visible and town.hud.story_up.disabled,
		"the farm hides furniture and uses the ground story")
	town._build_action("Appliances")
	check(town.hud.palette_options == [Facilities.CROP_BED],"the Crops palette only offers the crop bed")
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
	# Selecting the Farm type again must edit the existing perimeter.
	town.use_structure(Facilities.FARM)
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
	town.use_structure(Facilities.HOME)
	check(editor.tool == "Oak floor" and town.hud.category_buttons["Furniture"].visible
		and editor.FENCES[0] not in town.build_options("Walls"),"switching to Home restores the house catalog")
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
	await create_timer(.30).timeout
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
	check_build(town,id,anchor)
	var entrance := anchor+Vector2i(2,4)
	var gate := town.editor.edge_key(entrance,entrance+Vector2i.DOWN)
	await check_gate_controls(town,entrance)
	town.editor.toggle_gate(gate)
	var grocery := town.editor.structure_template(Vector2i(7,1),Facilities.GROCERY)
	var other := town.editor.structure_template(Vector2i(14,1),Facilities.GROCERY)
	var store: int = town.home.graph.structure_rooms[grocery].register_id
	var other_store: int = town.home.graph.structure_rooms[other].register_id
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
		check(town.home.product_stock(store,crop) == starting+town.home.HARVEST_SIZE,"delivery stocks "+crop)
		check(town.home.product_stock(other_store,crop) == starting,"the farther grocery receives no "+crop)
	check(plants.visible and plants.scale.y < .25,"the bed starts regrowing after delivery")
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

	stocked["Tomatoes"] = town.home.LOW_STOCK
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
	var ready_at: float = town.home.crop_ready_at[bed]
	town.free()

	town = town_at(path)
	for i in town.editor.FENCES.size():
		var tile := anchor+Vector2i(i,0)
		check(town.home.graph.edge(tile,tile+Vector2i.UP) == town.editor.FENCES[i],"fence variants survive reload")
	check(town.home.graph.surface(anchor+Vector2i(2,4)) == "Concrete","farm ground finishes survive reload")
	check(town.editor.pieces.get(gate,[]) == ["Crossbuck gate",0,false]
		and not town.home.graph.connected(entrance,entrance+Vector2i.DOWN),"the closed gate and its style survive reload")
	var gate_point: Vector3 = town.editor.nodes[gate].position+Vector3.UP*.46
	town.camera.look_at_from_position(gate_point+Vector3(0,6,3),gate_point)
	town._select_at(town.camera.unproject_position(gate_point))
	check(town.editor.gate_is_open(town.editor.pieces[gate]),"clicking the gate in town view opens it")
	check(town.home.facility_worker(id) == town.residents[0],"farmer assignment survives reload")
	check(is_equal_approx(town.home.crop_ready_at.get(bed,0.0),ready_at),"the crop cycle survives reload")
	check(town.home.product_stock(store,"Tomatoes") == town.home.HARVEST_SIZE,"delivered stock survives reload")
	town.free()
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Farm failures: ",failures)
	quit(int(failures > 0))
