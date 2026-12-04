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
	var ramp_tile := Vector2i(22,8)
	var ramp_key := Vector4i(0,ramp_tile.x,ramp_tile.y,1)
	check(town.hud.choices.has(town.editor.SCOOTER_RAMP),"Transport offers the scooter ramp")
	town.hud.choices[town.editor.SCOOTER_RAMP].pressed.emit()
	town.editor.rotate_piece()
	place_scooter(town,ramp_tile)
	check(town.editor.pieces.get(ramp_key,[]) == [town.editor.SCOOTER_RAMP,1],"the ramp can be placed facing east")
	var long_tile := Vector2i(22,12)
	var long_key := Vector4i(0,long_tile.x,long_tile.y,1)
	var high_tile := long_tile+Vector2i.RIGHT
	var high_key := Vector4i(0,high_tile.x,high_tile.y,1)
	var long_style := town.editor.LONG_SCOOTER_RAMP
	check(town.editor.SCOOTER_RAMP in town.hud.palette_options and long_style not in town.hud.palette_options,
		"the catalogue offers one ramp tool")
	place_scooter(town,high_tile)
	town.editor.aim(town.editor.center(long_tile))
	check(town.editor.status == "Preview · Join into a long scooter ramp","the second ramp previews a join")
	town.editor.commit()
	check(town.editor.pieces.get(long_key,[]) == [long_style,1] and not town.editor.pieces.has(high_key)
		and town.editor.occupied_cells.get(high_tile) == long_key,"two ramps in line join from either placement order")
	town.editor.undo()
	check(town.editor.pieces.get(high_key,[]) == [town.editor.SCOOTER_RAMP,1]
		and not town.editor.pieces.has(long_key),"undo restores the first short ramp")
	place_scooter(town,long_tile)
	var side_ramp := Vector2i(25,13)
	var side_ramp_key := Vector4i(0,side_ramp.x,side_ramp.y,1)
	place_scooter(town,side_ramp)
	place_scooter(town,side_ramp+Vector2i.DOWN)
	check(town.editor.pieces.get(side_ramp_key,[]) == [long_style,0]
		and town.editor.occupied_cells.get(side_ramp+Vector2i.DOWN) == side_ramp_key,"side-by-side ramps extend toward the second piece")
	town._build_action("Done")
	var origin_key := Vector4i(0,7,8,1)
	var origin: Vector3 = town.editor.nodes[origin_key].position
	var rider := town.residents[0]
	town.residents[1].position = Vector3(-12,0,3)
	town.residents[2].position = Vector3(-10,0,3)
	rider.position = origin
	rider.wear_cape(Town.Resident.CAPE_CHOICES.find("Cherry cape"))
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
	var cape = rider.clothing_mesh.get_node("CapeFabric")
	check(cape.speed > 5.0,"the moving scooter lifts the rider’s cape")
	var bar: Node3D = town.scooter_rides[rider].model.get_node("Handlebar")
	for paw: Node3D in rider.arms:
		var side := signf(paw.position.x)
		check(paw.to_global(Vector3(side*.105,-.39,.065)).distance_to(bar.to_global(Vector3(side*.41,0,0))) < .05,
			"both paws hold the moving handlebar")
	var parked := rider.position
	check(is_instance_valid(town.scooter_rides[rider].model) and town.scooter_rides[rider].model.position.is_equal_approx(parked),
		"the scooter travels with its rider")
	town.hud.interacted.emit()
	check(rider.position.distance_to(parked) > .38,"the rider plants their feet beside the deck")
	var parking_tile := town.editor.cell_at(parked)
	var parking_key := Vector4i(0,parking_tile.x,parking_tile.y,1)
	check(not rider.riding_scooter and origin_key not in scooter_keys(town) and parking_key in scooter_keys(town),
		"parking moves the built piece to the destination")
	check(town.editor.nodes.has(parking_key) and town.editor.nodes[parking_key].position.is_equal_approx(parked),
		"the parked scooter keeps its exact position within the tile")
	check(town.editor.pieces.get(parking_key,[""])[0] == town.editor.BASKET_SCOOTER,
		"the scooter keeps its design when parked")
	# Parking near a tile corner must not hide a scooter from nearby riders.
	var corner_tile := Vector2i(20,8)
	var corner_key := Vector4i(0,20,8,1)
	var corner_position := town.editor.center(corner_tile)+Vector3(.35,0,.35)
	var corner_item := [scooter_tool,0,Vector3(.35,0,.35)]
	check(town.editor.park_scooter(Vector4i(0,12,8,1),corner_key,corner_item),"park a scooter near a tile corner")
	rider.position = town.editor.center(corner_tile)-Vector3(.35,0,.35)
	check(town._nearby_scooter(rider,true) == corner_key,"automatic pickup finds a scooter anywhere on the same tile")
	rider.position = corner_position+Vector3(.15,0,.15)
	check(town._nearby_scooter(rider,true) == town.editor.NONE,"automatic pickup ignores a scooter across a tile corner")
	check(town._nearby_scooter(rider) == corner_key,"a parked scooter remains available across a diagonal tile boundary")
	var rider_cell := town.editor.cell_at(rider.position)
	var barriers := [town.editor.edge_key(rider_cell,rider_cell+Vector2i.UP),town.editor.edge_key(rider_cell,rider_cell+Vector2i.LEFT)]
	for barrier in barriers:
		town.editor.pieces[barrier] = ["Wall",0]
	check(town._nearby_scooter(rider) == town.editor.NONE,"pickup respects walls around a nearby parked scooter")
	for barrier in barriers:
		town.editor.pieces.erase(barrier)
	rider.position = corner_position+Vector3(.82,0,0)
	check(town._nearby_scooter(rider) == corner_key,"a parked scooter remains available across two tile boundaries")
	# Restore this scooter for the walking-through-pavers check below.
	check(town.editor.park_scooter(corner_key,Vector4i(0,12,8,1),[scooter_tool,0]),"return the test scooter to the pavers")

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
	var member = route_riders[0]
	var member_routine = town.home.routines[member]
	var pickup_tile := Vector2i(14,8)
	member.position = town.editor.center(pickup_tile)
	for squares in [1,3,5]:
		check(member_routine.route_to(town.editor.center(pickup_tile+Vector2i.DOWN*squares),"Short trip"),"short route is reachable")
		var original_route: Array = member_routine.waypoints.duplicate()
		town._scooter_route_step(member,pickup_tile+Vector2i.DOWN)
		check(not member.riding_scooter,"a journey of %d squares stays on foot" % squares)
		check(member_routine.waypoints == original_route,"short journeys keep their route")
	member.position = town.editor.center(pickup_tile+Vector2i.LEFT)
	check(member_routine.route_to(town.editor.center(Vector2i(13,13)),"Short adjacent trip"),"five-square adjacent route is reachable")
	var short_adjacent: Array = member_routine.waypoints.duplicate()
	check(not town._scooter_route_step(member,Vector2i(13,9)) and member_routine.waypoints == short_adjacent,
		"a five-square journey never adds a pickup detour")
	check(member_routine.route_to(town.editor.center(Vector2i(13,16)),"Passing beside a scooter"),"adjacent route is reachable")
	var side_key := Vector4i(0,14,8,1)
	var other_side_key := Vector4i(0,12,8,1)
	town.editor.ridden_scooter_keys[side_key] = true
	town.editor.ridden_scooter_keys[other_side_key] = true
	check(not town._scooter_route_step(member,Vector2i(13,9)),"pickup detours skip scooters already in use")
	town.editor.ridden_scooter_keys.erase(side_key)
	var blocked_pickup := town.editor.edge_key(Vector2i(13,8),pickup_tile)
	town.editor.pieces[blocked_pickup] = ["Wall",0]
	check(not town._scooter_route_step(member,Vector2i(13,9)),"pickup detours never cross a wall")
	town.editor.pieces.erase(blocked_pickup)
	town.editor.ridden_scooter_keys.erase(other_side_key)
	check(town._scooter_route_step(member,Vector2i(13,9)),"an adjacent scooter adds a one-tile pickup detour")
	check(not member.riding_scooter and member_routine.waypoints[1] == town.editor.center(pickup_tile),
		"residents walk onto the adjacent tile before mounting")
	var detour_mounted := false
	for frame in 240:
		await physics_frame
		if member.riding_scooter and not detour_mounted:
			detour_mounted = true
			check(town.editor.cell_at(member.position) == pickup_tile,"the detour mounts on the scooter tile")
		if member_routine.waypoints.is_empty():
			break
	await physics_frame
	check(detour_mounted and member.position.distance_to(town.editor.center(Vector2i(13,16))) < .1,
		"a one-tile pickup detour still reaches the original destination")
	check(town.editor.park_scooter(Vector4i(0,13,16,1),Vector4i(0,14,8,1),[town.editor.CRUISER_SCOOTER,0]),
		"restore the scooter after the adjacent pickup")
	member.position = town.editor.center(pickup_tile)
	check(member_routine.route_to(town.editor.center(Vector2i(14,14)),"Long trip"),"long route is reachable")
	var reserved_key := Vector4i(0,14,8,1)
	town.editor.ridden_scooter_keys[reserved_key] = true
	town._scooter_route_step(member,Vector2i(14,9))
	check(not member.riding_scooter,"residents skip scooters already in use")
	town.editor.ridden_scooter_keys.erase(reserved_key)
	member.position = town.editor.center(Vector2i(14,6))
	check(member_routine.route_to(town.editor.center(Vector2i(14,14)),"Passing a scooter"),"route through the scooter tile is reachable")
	var passing_route: Array = member_routine.waypoints.duplicate()
	var picked_up := false
	for frame in 180:
		await physics_frame
		check(member_routine.waypoints.all(func(point): return point in passing_route),"passing pickup preserves the original route")
		if member.riding_scooter and not picked_up:
			picked_up = true
			check(town.editor.cell_at(member.position) == pickup_tile,"pickup happens only on entering the scooter's tile")
		if member_routine.waypoints.is_empty():
			break
	await physics_frame
	check(picked_up and not member.riding_scooter,"a passing resident rides the scooter and parks on arrival")
	check(town.editor.park_scooter(Vector4i(0,14,14,1),reserved_key,[town.editor.CRUISER_SCOOTER,0]),"restore the passing scooter for repeated trips")
	for index in route_riders.size():
		var route_member: CharacterBody3D = route_riders[index]
		var tile := Vector2i(14+index*2,8)
		route_member.position = town.editor.center(tile)
		check(town.home.routines[route_member].route_to(town.editor.center(tile+Vector2i.DOWN*6),"Long trip"),"the six-square route is reachable")
	await physics_frame
	await physics_frame
	check(route_riders.all(func(resident): return resident.riding_scooter),"two residents pick up same-tile scooters for six-square trips")
	for frame in 100:
		await physics_frame
		if route_riders.all(func(resident): return town.home.routines[resident].waypoints.is_empty()):
			break
	await physics_frame
	check(route_riders.all(func(resident): return not resident.riding_scooter),"autonomous riders park on arrival")
	check(town.editor.pieces.get(Vector4i(0,14,14,1),[""])[0] == town.editor.CRUISER_SCOOTER
		and town.editor.pieces.get(Vector4i(0,16,14,1),[""])[0] == town.editor.SPORT_SCOOTER,"each scooter stays at its rider's destination")
	for trip in 20:
		for index in route_riders.size():
			var route_member: CharacterBody3D = route_riders[index]
			var target := Vector2i(14+index*2,8 if trip%2 == 0 else 14)
			check(town.home.routines[route_member].route_to(town.editor.center(target),"Repeat scooter trip"),"repeat route is reachable")
		await physics_frame
		await physics_frame
		check(route_riders.all(func(resident): return resident.riding_scooter),"parked scooters are reused on trip %d" % trip)
		for frame in 100:
			await physics_frame
			if route_riders.all(func(resident): return town.home.routines[resident].waypoints.is_empty()):
				break
		await physics_frame
		check(route_riders.all(func(resident): return not resident.riding_scooter),"repeat riders park on arrival")
		check(town.scooter_rides.is_empty() and town.editor.ridden_scooter_keys.is_empty(),"parking releases every scooter reservation")
		check(scooter_keys(town).size() == styles.size(),"repeated rides preserve every scooter")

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
	check(World.valid_document(World.capture(town)),"a city with parked scooters and a ramp validates for sharing")
	town.queue_free()
	await process_frame

	var reopened := new_town(path)
	var editor := reopened.editor
	check(editor.pieces.get(ramp_key,[]) == [editor.SCOOTER_RAMP,1] and not reopened.home.graph.blocked(ramp_tile),
		"the ramp retains its direction on reload and leaves the route open")
	check(editor.pieces.get(long_key,[]) == [long_style,1] and not reopened.home.graph.blocked(long_tile+Vector2i.RIGHT),
		"the long ramp retains its footprint and leaves the route open")
	check(editor.nodes.has(parking_key) and editor.nodes[parking_key].position.is_equal_approx(parked),
		"the scooter stays parked after reopening the city")
	rider = reopened.residents[0]
	rider.position = parked
	reopened.pick_resident(rider)
	reopened.set_view(Town.View.PLAY)
	for trip in 3:
		check(reopened.interaction_label() == "Ride e-scooter","a saved scooter remains available after reopening")
		reopened.hud.interacted.emit()
		check(rider.riding_scooter,"a saved scooter can be ridden repeatedly")
		reopened.hud.interacted.emit()
		check(not rider.riding_scooter and editor.ridden_scooter_keys.is_empty(),"a saved scooter is released after every ride")
	reopened.set_view(Town.View.TOWN)
	var heading: float = editor.nodes[parking_key].rotation.y
	editor.grab(parking_key,true)
	editor.rotate_in_place()
	editor.cancel()
	check(is_equal_approx(angle_difference(heading,editor.nodes[parking_key].rotation.y),PI/2.0),
		"rotating a parked scooter updates its heading")
	editor.demolish(parking_key)
	check(parking_key not in scooter_keys(reopened) and scooter_keys(reopened).size() == 3,
		"the relocated scooter can be demolished at the new location")
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(1,8)))
	editor.extend_road(editor.center(Vector2i(6,8)))
	editor.commit()
	check(not editor.structure_template(Vector2i(1,1),Town.Facilities.HOME).is_empty(),"the test cottage was built")
	editor.tool = "Pavers"
	for y in range(4,8):
		editor.aim(editor.center(Vector2i(3,y)))
		editor.commit()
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
	reopened.set_view(Town.View.TOWN)
	reopened.home.next_decision = 10000.0
	var routine = reopened.home.routines[rider]
	check(routine.route_to(editor.center(Vector2i(12,6)),"Leaving the cottage"),"the resident can route out of the cottage")
	var remounted := false
	for frame in 180:
		await physics_frame
		remounted = remounted or rider.riding_scooter
		if routine.waypoints.is_empty():
			break
	check(remounted,"a resident reuses the parked scooter when leaving a building")
	# A scooter beside the exit must never divert the resident's route.
	reopened._park_scooter(rider)
	routine.queue.clear()
	routine.stop_using()
	rider.stand()
	var source: Vector4i = scooter_keys(reopened).filter(func(key): return editor.pieces[key][0] == scooter_tool and key != Vector4i(0,12,8,1)).front()
	check(editor.park_scooter(source,Vector4i(0,1,4,1),[scooter_tool,0]),"park beside the entrance")
	rider.position = editor.center(Vector2i(3,3))
	check(routine.route_to(editor.center(Vector2i(12,4)),"Leaving after a visit"),"route out past the side parking")
	var expected_route: Array = routine.waypoints.duplicate()
	remounted = false
	for frame in 420:
		await physics_frame
		remounted = remounted or rider.riding_scooter
		check(routine.waypoints.all(func(point): return point in expected_route),"leaving a building never adds a scooter detour")
		if routine.waypoints.is_empty():
			break
	check(not remounted,"a resident leaving a building ignores scooters off their route")
	check(routine.waypoints.is_empty() and rider.position.distance_to(editor.center(Vector2i(12,4))) < .1,
		"the resident reaches their original destination on foot")

	for visit in 3:
		reopened._park_scooter(rider)
		routine.queue.clear()
		routine.stop_using()
		rider.stand()
		source = scooter_keys(reopened).filter(func(key): return editor.pieces[key][0] == scooter_tool and key != Vector4i(0,12,8,1)).front()
		check(editor.park_scooter(source,Vector4i(0,2,4,1),[scooter_tool,0]),"park one tile beside the front door")
		rider.position = editor.center(Vector2i(3,3))
		check(routine.route_to(editor.center(Vector2i(12,4)),"Leaving after a visit"),"route out past the adjacent parking")
		remounted = false
		for frame in 420:
			await physics_frame
			if rider.riding_scooter and not remounted:
				remounted = true
				check(editor.cell_at(rider.position) == Vector2i(2,4),"front-door pickup mounts on the adjacent tile")
			if routine.waypoints.is_empty():
				break
		await physics_frame
		check(remounted and not rider.riding_scooter,"the adjacent scooter is reused after building visit %d" % visit)
		check(rider.position.distance_to(editor.center(Vector2i(12,4))) < .1,"the front-door pickup preserves the original destination")

	var ramp_center := editor.center(ramp_tile)
	var approach := ramp_tile+Vector2i.LEFT
	var run_up := editor.center(approach)
	editor.tool = scooter_tool
	place_scooter(reopened,approach)
	rider.position = run_up
	reopened.pick_resident(rider)
	reopened.set_view(Town.View.PLAY)
	reopened.yaw = 0.0
	reopened.stick = Vector2.RIGHT
	var lift := 0.0
	for frame in 46:
		await physics_frame
		lift = maxf(lift,rider.visual_base.position.y)
	check(is_zero_approx(lift) and rider.position.x > ramp_center.x+.4,"walking across the ramp leaves the resident grounded")

	rider.position = run_up
	reopened.hud.interacted.emit()
	check(rider.riding_scooter,"the rider mounts at the base of the ramp")
	var ramp_scooter: Node3D = reopened.scooter_rides.get(rider,{}).get("model")
	var climbed := false
	var peak := 0.0
	var short_hop_frames := 0
	for frame in 44:
		await physics_frame
		climbed = climbed or (rider.position.x < ramp_center.x+.4 and rider.visual_base.position.y > .15)
		peak = maxf(peak,rider.visual_base.position.y)
		short_hop_frames += int(reopened.scooter_rides.get(rider,{}).get("hop_left",0.0) > 0.0)
		if is_instance_valid(ramp_scooter):
			check(is_equal_approx(ramp_scooter.position.y,rider.visual_base.position.y),"the scooter and rider rise together")
	check(climbed and peak > .42 and peak < .70,"riding up the ramp launches a small hop")
	var short_peak := peak
	check(rider.riding_scooter and is_zero_approx(rider.visual_base.position.y),"the rider lands smoothly and stays mounted")
	reopened.stick = Vector2.LEFT
	peak = 0.0
	for frame in 44:
		await physics_frame
		peak = maxf(peak,rider.visual_base.position.y)
	check(is_zero_approx(peak) and rider.position.x < ramp_center.x-.4,"approaching the raised edge does not trigger a hop")
	reopened.stick = Vector2.ZERO
	reopened.set_view(Town.View.TOWN)
	rider.position = run_up
	var destination := editor.center(approach+Vector2i.RIGHT*6)
	check(routine.route_to(destination,"Ride across the ramp"),"the ramp is on a reachable scooter route")
	peak = 0.0
	for frame in 90:
		await physics_frame
		peak = maxf(peak,rider.visual_base.position.y)
	check(peak > .42 and not rider.riding_scooter and rider.position.distance_to(destination) < .1,
		"an autonomous rider can hop off the ramp and park at their destination")

	var long_approach := long_tile+Vector2i.LEFT
	editor.tool = scooter_tool
	place_scooter(reopened,long_approach)
	rider.position = editor.center(long_approach)
	reopened.set_view(Town.View.PLAY)
	reopened.yaw = 0.0
	reopened.hud.interacted.emit()
	check(rider.riding_scooter,"the rider mounts at the base of the long ramp")
	reopened.stick = Vector2.RIGHT
	var long_lip := editor.center(long_tile+Vector2i.RIGHT).x+editor.STEP/2.0
	var launched := false
	var long_hop_frames := 0
	peak = 0.0
	for frame in 60:
		await physics_frame
		if reopened.scooter_rides.get(rider,{}).get("hop_left",0.0) > 0.0:
			long_hop_frames += 1
			if not launched:
				launched = true
				check(rider.position.x >= long_lip-.001,"the long ramp launches from the end of its second tile")
		peak = maxf(peak,rider.visual_base.position.y)
	check(launched and peak > short_peak+.18 and peak < .80,"the long ramp gives a higher, modest hop")
	check(long_hop_frames-short_hop_frames in range(8,12),"the long hop adds a little airtime")
	check(rider.riding_scooter and is_zero_approx(rider.visual_base.position.y),"the long hop ends with the rider grounded")
	reopened.stick = Vector2.ZERO
	reopened.queue_free()
	await process_frame
	for suffix in [".home",".plots",".wardrobe"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	quit(0 if failures == 0 else 1)
