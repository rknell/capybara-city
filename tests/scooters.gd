extends SceneTree

const Town = preload("res://scripts/town.gd")
const World = preload("res://scripts/coop_world.gd")

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ",detail)

func new_town(path: String) -> Town:
	var town := Town.new()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	return town

func scooter_keys(town: Town) -> Array:
	return town.editor.pieces.keys().filter(func(key): return town.editor.pieces[key][0] in town.editor.SCOOTERS)

func place_scooter(town: Town, tile: Vector2i) -> void:
	town.editor.aim(town.editor.center(tile))
	town.editor.commit()

func run() -> void:
	var path := "user://test-scooters-%d" % OS.get_process_id()
	var town := new_town(path)
	check(scooter_keys(town).is_empty(),"a city starts without any automatic scooters")
	var path_tile := Vector2i(12,8)
	town.editor.tool = "Pavers"
	town.editor.aim(town.editor.center(path_tile))
	town.editor.commit()
	town._build_action("Build")
	town._build_action("Street")
	check(town.hud.palette_filter_buttons.has("Transport"),"Street has a Transport section")
	town.hud.palette_filter_buttons["Transport"].pressed.emit()
	var scooter_tool := town.editor.E_SCOOTER
	var styles := [town.editor.BASKET_SCOOTER,scooter_tool,town.editor.CRUISER_SCOOTER,town.editor.SPORT_SCOOTER]
	var columns := [7,12,14,16]
	for index in styles.size():
		var style: String = styles[index]
		check(town.hud.choices.has(style),"Transport offers " + style)
		town.hud.choices[style].pressed.emit()
		place_scooter(town,Vector2i(columns[index],8))
	check(scooter_keys(town).size() == styles.size(),"all four designs can be placed")
	town._build_action("Done")
	var origin_key := Vector4i(0,7,8,1)
	var origin: Vector3 = town.editor.nodes[origin_key].position
	var rider := town.residents[0]
	town.residents[1].position = Vector3(-12,0,3)
	town.residents[2].position = Vector3(-10,0,3)
	rider.position = origin
	town.pick_resident(rider)
	town.set_view(Town.View.PLAY)
	town.yaw = 0.0
	check(town.interaction_label() == "Ride e-scooter","the standard action offers a nearby scooter")
	town.hud.interacted.emit()
	check(rider.riding_scooter and town.interaction_label() == "Park e-scooter","the action mounts and offers parking")
	town.stick = Vector2.RIGHT
	for frame in 31:
		await physics_frame
	town.stick = Vector2.ZERO
	check(rider.position.x-origin.x > 2.5,"riding moves faster than walking")
	var parked := rider.position
	check(is_instance_valid(town.scooter_rides[rider].model) and town.scooter_rides[rider].model.position.is_equal_approx(parked),
		"the scooter travels with its rider")
	town.hud.interacted.emit()
	var parking_tile := town.editor.cell_at(parked)
	var parking_key := Vector4i(0,parking_tile.x,parking_tile.y,1)
	check(not rider.riding_scooter and origin_key not in scooter_keys(town) and parking_key in scooter_keys(town),
		"parking moves the built piece to the destination")
	check(town.editor.nodes.has(parking_key) and town.editor.nodes[parking_key].position.is_equal_approx(parked),
		"the parked scooter keeps its exact position within the tile")
	check(town.editor.pieces.get(parking_key,[""])[0] == town.editor.BASKET_SCOOTER,
		"the scooter keeps its design when parked")

	var next_rider := town.residents[1]
	rider.position = Vector3(-12,0,3)
	next_rider.position = parked
	town.pick_resident(next_rider)
	town.set_view(Town.View.PLAY)
	town.hud.interacted.emit()
	check(next_rider.riding_scooter and town.scooter_rides[next_rider].source == parking_key,"a different resident can use the parked scooter")
	town.set_view(Town.View.TOWN)
	check(not next_rider.riding_scooter and not town.scooter_rides.has(next_rider),"returning to Town parks the scooter")
	var route_riders := [town.residents[1],town.residents[2]]
	for index in route_riders.size():
		var member: CharacterBody3D = route_riders[index]
		var tile := Vector2i(14+index*2,8)
		var target := tile+Vector2i.DOWN
		member.position = town.editor.center(tile)
		check(town.home.routines[member].route_to(town.editor.center(target),"Short trip"),"the short outdoor route is reachable")
	await physics_frame
	await physics_frame
	check(route_riders.all(func(member): return member.riding_scooter),"two capybaras independently pick up nearby scooters for one-tile trips")
	for frame in 15:
		await physics_frame
	check(route_riders.all(func(member): return not member.riding_scooter),"autonomous riders park on arrival")
	check(town.editor.pieces.get(Vector4i(0,14,9,1),[""])[0] == town.editor.CRUISER_SCOOTER
		and town.editor.pieces.get(Vector4i(0,16,9,1),[""])[0] == town.editor.SPORT_SCOOTER,"each scooter stays at its rider's destination")

	check(town.editor.pieces.get(Vector4i(0,path_tile.x,path_tile.y,0),[""])[0] == "Pavers"
		and town.editor.pieces.get(Vector4i(0,path_tile.x,path_tile.y,1),[""])[0] == scooter_tool
		and not town.home.graph.blocked(path_tile),"a scooter on pavers leaves the path open")
	rider.position = town.editor.center(path_tile+Vector2i.UP)
	town.pick_resident(rider)
	town.set_view(Town.View.PLAY)
	town.yaw = 0.0
	town.stick = Vector2.DOWN
	for frame in 33:
		await physics_frame
	town.stick = Vector2.ZERO
	check(rider.position.z > town.editor.center(path_tile).z+.5 and not rider.riding_scooter,
		"a walking capybara can pass straight through a parked scooter")
	check(World.valid_document(World.capture(town)),"a city with parked scooters still validates for sharing")
	town.queue_free()
	await process_frame

	var reopened := new_town(path)
	var editor := reopened.editor
	check(editor.nodes.has(parking_key) and editor.nodes[parking_key].position.is_equal_approx(parked),
		"the scooter stays parked after reopening the city")
	var heading: float = editor.nodes[parking_key].rotation.y
	editor.grab(parking_key,true)
	editor.rotate_in_place()
	editor.cancel()
	check(is_equal_approx(angle_difference(heading,editor.nodes[parking_key].rotation.y),PI/2.0),
		"rotating a parked scooter updates its heading")
	editor.demolish(parking_key)
	check(parking_key not in scooter_keys(reopened) and scooter_keys(reopened).size() == 3,
		"the relocated scooter can be demolished at the new location")
	check(not editor.structure_template(Vector2i(1,1),Town.Facilities.HOME).is_empty(),"the test cottage was built")
	editor.tool = scooter_tool
	place_scooter(reopened,Vector2i(3,4))
	var doorstep := editor.center(Vector2i(3,4))
	rider = reopened.residents[0]
	var bedroom = reopened.home.graph.home_at(Vector2i(3,3))
	if bedroom != null and not bedroom.bed_locations.is_empty():
		reopened.home.add_resident(rider,bedroom.bed_locations.keys().front())
	rider.position = doorstep
	reopened.pick_resident(rider)
	reopened.set_view(Town.View.PLAY)
	reopened.yaw = 0.0
	reopened.hud.interacted.emit()
	check(rider.riding_scooter,"the rider can mount outside a cottage")
	reopened.stick = Vector2.UP
	for frame in 17:
		await physics_frame
	reopened.stick = Vector2.ZERO
	check(editor.roof_at(0).has(editor.cell_at(rider.position)) and not rider.riding_scooter,
		"entering the cottage dismounts the rider")
	check(scooter_keys(reopened).all(func(key): return not editor.roof_at(0).has(Vector2i(key.y,key.z))),
		"the scooter stays outside the cottage")
	reopened.queue_free()
	await process_frame
	for suffix in [".home",".plots",".wardrobe"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	quit(0 if failures == 0 else 1)
