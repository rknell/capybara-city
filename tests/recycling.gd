extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Recycling = preload("res://scripts/recycling.gd")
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

func road(town: Town, start: Vector2i, end: Vector2i) -> void:
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(start))
	town.editor.extend_road(town.editor.center(end))
	town.editor.commit()

func run() -> void:
	var path := "user://test-recycling-%s" % OS.get_process_id()
	var town := town_at(path)
	var editor := town.editor
	var home := town.home
	var service := home.recycling
	var right_hand_traffic := "--right" in OS.get_cmdline_user_args()
	if right_hand_traffic:
		service.drive_on_left = false
	road(town,Vector2i(-18,8),Vector2i(17,8))
	road(town,Vector2i(-18,8),Vector2i(-18,19))
	road(town,Vector2i(23,8),Vector2i(35,8))
	check(editor.road_bends.has(Vector2i(-18,8)),"the collection route includes a road bend")
	var crosswalk := Vector2i(-8,8)
	var streets := editor.pieces.duplicate()
	streets[Vector4i(0,crosswalk.x,crosswalk.y,0)] = ["Crosswalk",0]
	streets[Vector4i(0,1,8,0)] = ["Crosswalk",0]
	editor.apply(streets)
	check(editor.crossings.has(crosswalk),"the street has a pedestrian crossing")
	var first := editor.structure_template(Vector2i(-15,12),Facilities.HOME)
	var path_to_first := editor.pieces.duplicate()
	for x in [-16,-15,-14]:
		path_to_first[Vector4i(0,x,16,0)] = ["Pavers",0]
	editor.apply(path_to_first)
	var second := editor.structure_template(Vector2i(-11,1),Facilities.HOME)
	var farm := editor.structure_template(Vector2i(3,1),Facilities.FARM)
	var third := editor.structure_template(Vector2i(11,1),Facilities.HOME)
	var isolated := editor.structure_template(Vector2i(24,1),Facilities.HOME)
	town._build_action("Build")
	town.use_structure(Facilities.RECYCLING)
	check(town.template.is_empty() and not town.hud.template_button.visible and town.category == "Shape"
		and town.build_story == 0,"the structure picker starts manual recycling centre placement")
	check(editor.structure_template(Vector2i(-3,-4),Facilities.RECYCLING).is_empty(),"an off-road centre is rejected")
	var rotated := editor.pieces.duplicate()
	var guide := {}
	check(editor.place_template(rotated,Vector2i(-3,2),Facilities.RECYCLING,1,guide),
		"a rotated recycling centre still fits beside the road")
	var access: Array = guide.get("path",[])
	check(rotated.get(guide.get("door"),[""])[0] == "Door" and access.size() == 1
		and rotated.get(Vector4i(0,access[0].x,access[0].y,0),[""])[0] == "Pavers",
		"the recycling preview marks its pedestrian door and pavers")
	var centre := editor.commit_building_shape(Facilities.RECYCLING,"",
		editor.rectangle_tiles(Rect2i(-3,3,4,3)),0,false)
	town.use_structure(Facilities.RECYCLING,centre)
	editor.tool = "Door"
	editor.aim_opening(editor.edge_key(Vector2i(0,5),Vector2i(0,6)))
	editor.commit()
	editor.tool = Facilities.ROLLER_DOOR
	editor.aim_opening(editor.edge_key(Vector2i(-3,5),Vector2i(-3,6)))
	editor.commit()
	editor.tool = Facilities.RECYCLER
	editor.aim(editor.center(Vector2i(0,3)))
	editor.commit()
	check(service.centres.has(centre),"the road-facing roller garage is operational")
	if not service.centres.has(centre):
		quit(1)
		return
	var garage: Dictionary = service.centres[centre]
	var roller := editor.edge_key(garage.bay,garage.doorstep)
	var partner := roller+editor.roller_span(roller)
	check(editor.pieces[roller] == [Facilities.ROLLER_DOOR,0] and editor.pieces[partner] == [Facilities.ROLLER_DOOR,1]
		and editor.sidewalks.has(garage.doorstep) and editor.sidewalks.has(garage.doorstep+garage.across)
		and editor.asphalt.has(garage.shoulder) and garage.doorstep.distance_to(garage.shoulder) == 1,
		"the 2 × 1 roller door is one tile behind the sidewalk")
	check(home.graph.route(editor.center(Vector2i(-4,6)),editor.center(Vector2i(1,6))).has(editor.center(garage.doorstep)),
		"pedestrians can follow the sidewalk across the recycling driveway")
	check(town.build_options("Walls").has(Facilities.ROLLER_DOOR),"the roller door appears in Build")
	town.use_structure(Facilities.RECYCLING,centre)
	editor.demolish(roller)
	check(not service.centres.has(centre) and editor.is_wall(roller) and editor.is_wall(partner),"demolition replaces both parts with walls")
	editor.tool = Facilities.ROLLER_DOOR
	editor.aim_opening(roller)
	editor.commit()
	check(service.centres.has(centre),"the wall tool reinstalls both roller door panels")
	town._build_action("Done")
	town.use_structure(Facilities.HOME,first)
	town._build_action("Appliances")
	check(town.hud.palette_options.front() == Facilities.CINEMA_BIN,"the rubbish bin is first in the Appliances menu")
	check(Facilities.BINS.all(func(style): return town.hud.palette_options.has(style)),"all bin styles are available at home")
	town.use_structure(Facilities.FARM,farm)
	check(Facilities.BINS.all(func(style): return town.build_options("Facilities").has(style)),"outdoor establishments can place all bin styles")

	var worker := town.residents[0]
	var farmer := town.residents[1]
	var furnished := editor.pieces.duplicate()
	for anchor: Vector2i in [Vector2i(-15,12),Vector2i(-11,1)]:
		furnished.erase(Vector4i(0,anchor.x,anchor.y+2,1))
		furnished[Vector4i(0,anchor.x+3,anchor.y+2,1)] = [Facilities.BATHTUBS[0],0]
	editor.apply(furnished)
	check(home.assign_bed(worker,home.graph.structure_rooms[first].beds.keys()[0])
		and home.assign_bed(farmer,home.graph.structure_rooms[second].beds.keys()[0]),"both workers have reachable beds")
	check(home.assign_facility(centre,worker,true) and home.assign_facility(farm,farmer,true),"both jobs use the staff assignment system")
	for routine in home.routines.values():
		for action: String in routine.queue.duplicate():
			routine.cancel(action)
		routine.chooses_own_activities = false
		for need: String in routine.needs:
			routine.needs[need] = 100.0
	home.game_time += home.HOUR+home.DAY
	check(not service.rubbish.has(first),"an unused property remains clean as time passes")
	var diner = home.routines[worker]
	diner.relocate(editor.center(Vector2i(-13,13)))
	diner.queue.push_back("Eat")
	diner.finish(false)
	check(not service.rubbish.has(first),"cancelled meals generate no rubbish")
	diner.queue.push_back("Eat")
	diner.finish(true)
	check(service.rubbish.get(first) == 1 and is_instance_valid(service.buildings[first].get("pile")),
		"finishing a meal without a bin leaves scraps at the property")
	service.record_waste(farm)
	var farm_pile: Node3D = service.buildings[farm].pile
	var with_bin := editor.pieces.duplicate()
	var farm_bin := Vector4i(0,7,4,1)
	with_bin[farm_bin] = [Facilities.CINEMA_BIN,0]
	editor.apply(with_bin)
	check(not is_instance_valid(farm_pile) and service.buildings[farm].bins.size() == 1
		and not service.buildings[farm].has("pile") and service.rubbish.get(farm) == 1,
		"placing a reachable outdoor bin clears loose litter and keeps the scraps in the property count")
	editor.demolish(farm_bin)
	var worker_routine = home.routines[worker]
	var pedestrian := town.residents[2]
	var pedestrian_routine = home.routines[pedestrian]
	pedestrian_routine.relocate(editor.center(crosswalk+Vector2i.DOWN))
	check(not service.start(worker_routine),"the collector waits until an establishment has a bin")

	var layout := editor.pieces.duplicate()
	for tile: Vector2i in [Vector2i(-14,13),Vector2i(-13,13),Vector2i(-9,2),Vector2i(13,2)]:
		layout[Vector4i(0,tile.x,tile.y,1)] = [Facilities.CINEMA_BIN,0]
	layout[Vector4i(0,27,3,1)] = [Facilities.METAL_BIN,1]
	var swing_key := Vector4i(0,-13,13,1)
	layout[swing_key] = [Facilities.SWING_BIN,0]
	editor.apply(layout)
	diner.relocate(editor.center(Vector2i(-12,13)))
	var disposal := service.disposal_stop(first,worker)
	check(disposal.get("model") == editor.nodes[swing_key],"the swing-top bin is a reachable disposal stop")
	diner.queue.push_back("Eat")
	diner.finish(true)
	check(diner.message == "Taking rubbish to the bin" and service.rubbish.get(first) == 1,
		"meal scraps are visibly carried to the bin before they count")
	for frame in 240:
		await physics_frame
		if not diner.queue.has(diner.DISCARD+first):
			break
	check(service.rubbish.get(first) == 2 and not service.start(worker_routine),"partial bins do not trigger a round")
	var swing_door: Node3D = editor.nodes[swing_key].get_node("BinDoor")
	await create_timer(.14).timeout
	check(swing_door.rotation.x < -1.5,"disposing of a bag swings the flap inward")
	await create_timer(.56).timeout
	check(is_equal_approx(swing_door.rotation.x,-.72),"the flap settles closed after disposal")
	for id: String in [isolated,third,second]:
		for scraps in Recycling.BIN_FULL:
			service.record_waste(id)
		if id != second:
			home.game_time += 1.0
	service.record_waste(first)
	check(not service.start(worker_routine),"the collection cadence gives newly filled bins a few days between rounds")
	home.game_time += Recycling.COLLECTION_DAYS*home.DAY+1.0
	var isolated_hint: Callable = service.buildings[isolated].pile.get_meta("loose_item_hint")
	check(isolated_hint.call().contains("Connect the bin to a sidewalk"),"a full bin explains its missing collection route")
	for scraps in Recycling.PILE_LIMIT-Recycling.BIN_FULL:
		service.record_waste(first)
	garage = service.centres[centre]
	var first_stop := service.next_stop({"loaded":{}},garage.road)
	check(first_stop.get("id") == third,"the longest-full reachable bin wins over a closer bin with older partial rubbish")
	var next_stop := service.next_stop({"loaded":{third:Recycling.BIN_FULL}},garage.road)
	check(next_stop.get("id") == second,"among bins filled together, the shorter trip wins")
	worker_routine.relocate(editor.center(garage.inside[2]))
	worker_routine.chooses_own_activities = true
	worker_routine.choose_activity()
	worker_routine.chooses_own_activities = false
	check(service.collecting.has(worker),"the assigned worker autonomously goes to the kart")

	var phases := {}
	var on_route := true
	var driveway := [garage.doorstep,garage.doorstep+garage.across]
	var open := false
	var restored := false
	var watched := false
	var kit: Node3D = garage.kart
	var worker_scale := worker.visual.scale
	var kept_scale := true
	var lane_directions := {}
	var held_at := Vector3.INF
	var wait_frames := 0
	var stopped := true
	var resumed := false
	var used_trailer := false
	var panels_synced := true
	var drove_around_bend := false
	var both_inside := false
	var fresh_scraps := false
	for frame in 5500:
		await physics_frame
		var task: Dictionary = service.collecting.get(worker,{})
		if not task.is_empty():
			phases[task.phase] = true
			kept_scale = kept_scale and worker.visual.scale.is_equal_approx(worker_scale)
			var centre_line := editor.center(Vector2i(0,8))
			if task.phase == Recycling.Run.DRIVE and not task.backing_out and absf(kit.position.x-centre_line.x) < .12:
				var heading := kit.transform.basis.z
				if absf(heading.x) > .99:
					var direction := signf(heading.x)
					var lane := (kit.position.z-centre_line.z)*direction
					var correct_side := lane > .25 if right_hand_traffic else lane < -.25
					lane_directions[direction] = lane_directions.get(direction,true) and correct_side
			var kart_tile := editor.cell_at(kit.position)
			drove_around_bend = drove_around_bend or (kart_tile.x == -18 and kart_tile.y > 8)
			if task.get("waiting",false):
				if wait_frames == 0:
					held_at = kit.position
				wait_frames += 1
				stopped = stopped and kit.position == held_at and editor.cell_at(kit.position) != crosswalk
				if wait_frames == 30:
					pedestrian_routine.relocate(editor.center(crosswalk+Vector2i.DOWN*2))
			elif wait_frames >= 30 and kit.position.distance_to(held_at) > .12:
				resumed = true
			for vehicle: Node3D in [kit,garage.trailer]:
				for x: float in [-.26,.26]:
					for z: float in [-.22,.22]:
						var tile := editor.cell_at(vehicle.to_global(Vector3(x,0,z)))
						on_route = on_route and (tile in garage.inside or tile in driveway or editor.asphalt.has(tile))
			open = open or garage.shutters[0].scale.y < .12
			panels_synced = panels_synced and is_equal_approx(garage.shutters[0].scale.y,garage.shutters[1].scale.y)
			if task.phase == Recycling.Run.UNLOAD:
				both_inside = both_inside or (editor.cell_at(kit.position) in garage.inside
					and editor.cell_at(garage.trailer.global_position) in garage.inside)
			if task.count == 3:
				used_trailer = used_trailer or (garage.cargo[0].get_child_count() == 2 and garage.cargo[1].get_child_count() == 1)
			restored = restored or (task.phase == Recycling.Run.PICKUP and not worker.sitting)
			if task.phase == Recycling.Run.TOSS:
				watched = watched or is_instance_valid(task.bag)
				if not fresh_scraps and task.target.id == second:
					service.record_waste(second)
					fresh_scraps = true
		elif service.batches.get(centre,0) > 0:
			break
	check(phases.size() == 7 and open and panels_synced and both_inside and restored and watched,
		"the worker rides, collects bags, then unloads behind the two panels that open together")
	check(used_trailer and service.batches.get(centre,0) == 3,"the kart and trailer collect exactly one bag from each of three full properties")
	check(wait_frames >= 30 and stopped and resumed,"the kart stops before a capybara on the crossing and resumes after it clears")
	check(kept_scale,"the worker keeps their usual size throughout the round")
	check(lane_directions.get(-1.0,false) and lane_directions.get(1.0,false),
		"the kart keeps to the configured side in both directions on the main road")
	check(on_route and drove_around_bend,"both vehicles stay on the road apart from the designated driveway and garage")
	check(not service.rubbish.has(first) and service.rubbish.get(second) == 1 and not service.rubbish.has(third)
		and service.rubbish.get(isolated) == Recycling.BIN_FULL and service.rubbish.get(farm) == 1,
		"unloading keeps fresh scraps deposited during pickup and leaves unserved properties alone")
	for scraps in 2:
		service.record_waste(farm)
	with_bin = editor.pieces.duplicate()
	with_bin[farm_bin] = [Facilities.CINEMA_BIN,0]
	editor.apply(with_bin)
	garage = service.centres[centre]
	check(not service.start(worker_routine),"a full reachable bin cannot start a second round on the same day")
	await physics_frame
	check(garage.smoke.visible and service.fertiliser.get(centre,0) == 0,"the chimney smokes while rubbish is being processed")
	for frame in 1650:
		await physics_frame
		if service.fertiliser.get(centre,0) == 3:
			break
	await physics_frame
	check(not garage.smoke.visible and service.fertiliser.get(centre,0) == 3 and garage.compost.visible,
		"processing builds a visible compost pile holding three loads and the smoke stops")
	var full_height: float = garage.compost.scale.y

	var farmer_routine = home.routines[farmer]
	farmer_routine.relocate(editor.center(home.duty_slot(centre).at))
	var bed: String = home.duty_slot(farm).id
	home.crop_ready_at[bed] = home.game_time+home.CROP_GROW_SECONDS
	home.shoo_bunny()
	for need: String in farmer_routine.needs:
		farmer_routine.needs[need] = 100.0
	farmer_routine.morning_day = floori(home.game_time/home.DAY)
	farmer_routine.chooses_own_activities = true
	farmer_routine.choose_activity()
	farmer_routine.chooses_own_activities = false
	check(service.fertilising.has(farmer),"the farmer stocks the farm pile while crops are still growing")
	var empty_barrow := false
	var loaded_barrow := false
	for frame in 1800:
		await physics_frame
		var job: Dictionary = service.fertilising.get(farmer,{})
		if is_instance_valid(job.get("barrow")):
			var load_: Node3D = job.barrow.get_node("Tray/Load")
			empty_barrow = empty_barrow or (not job.loaded and not load_.visible)
			loaded_barrow = loaded_barrow or (job.loaded and load_.visible and not garage.compost.visible)
		if loaded_barrow:
			break
	check(empty_barrow and loaded_barrow,"the farmer brings a bulk load from the recycling centre")
	service.cancel(farmer)
	check(service.compost_available(centre) == 3 and is_equal_approx(garage.compost.scale.y,full_height)
		and service.compost_available(farm) == 0,"cancelled hauling restores the depot pile")
	check(service.start(farmer_routine),"the farmer retries the cancelled haul")
	for frame in 2800:
		await physics_frame
		if not service.fertilising.has(farmer):
			break
	check(service.compost_available(centre) == 0 and service.compost_available(farm) == 3
		and service.local_piles[farm].compost.visible,"one trip stocks the farm pile with three portions")
	home.beds_needing_compost[bed] = true
	home.update_crop_art()
	check(service.start(farmer_routine),"a harvested bed uses farm compost with the depot empty")
	var replanted := false
	for frame in 1500:
		await physics_frame
		replanted = replanted or (farmer_routine.message == "Replanting the field" and not home.crop_beds[bed].visible)
		if not service.fertilising.has(farmer):
			break
	check(replanted and service.compost_available(farm) == 2 and not home.beds_needing_compost.has(bed)
		and home.crop_beds[bed].visible and home.crop_ready_at[bed] > home.game_time,
		"the farmer spreads one local portion before starting a fresh crop cycle")
	home.beds_needing_compost[bed] = true
	home.update_crop_art()
	service.batches[centre] = 1
	service.processing[centre] = 3.25
	check(home.save_state(),"save the updated recycling and crop state")
	var fed_at: float = home.crop_ready_at[bed]
	var farm_full_at: float = service.full_since[farm]
	town.free()
	town = town_at(path)
	service = town.home.recycling
	check(service.centres.has(centre) and service.local_piles[farm].compost.visible and service.compost_available(farm) == 2
		and service.compost_available(centre) == 0
		and town.home.crop_ready_at[bed] == fed_at and town.home.beds_needing_compost.has(bed)
		and service.rubbish.get(farm) == Recycling.BIN_FULL and service.rubbish.get(second) == 1 and service.rubbish.get(first,0) == 0,
		"bins, stock, piles and the pending replant survive reopening")
	check(service.full_since.get(farm) == farm_full_at and not service.full_since.has(first) and not service.full_since.has(second),
		"waiting bins keep their age on reload and collected or partially refilled bins clear it")
	home = town.home
	worker = town.residents[0]
	worker_routine = home.routines[worker]
	check(not service.start(worker_routine),"reloading on the same day keeps the daily collection limit")
	home.game_time += home.DAY
	check(not service.rubbish.has(first) and service.start(worker_routine),"the next day permits a round for a different full property")
	service.cancel(worker)
	for scraps in Recycling.BIN_FULL:
		service.record_waste(first)
	var worker_job: String = home.facility_jobs[worker.resident_id]
	var home_depot: Dictionary = service.centres[worker_job]
	var next: Dictionary = service.next_stop({"loaded":{}},home_depot.road)
	check(next.get("id") != first,"a refilled bin waits a few days before another pickup")
	check(service.batches.get(centre) == 1 and service.processing.get(centre) == 3.25,"in-progress composting survives reopening")
	service.tick_machines(Recycling.PROCESS_SECONDS-3.25)
	check(service.fertiliser.get(centre) == 1 and service.batches.get(centre) == 0,"the pending batch finishes after reopening")

	town.set_physics_process(false)
	farmer = town.residents[1]
	farmer_routine = home.routines[farmer]
	var corner: Dictionary = service.buildings[isolated].bins.front()
	var approach := town.editor.center(Vector2i(27,2))
	farmer_routine.relocate(approach)
	farmer_routine.waypoints = home.graph.route(approach,corner.at)
	check(not farmer_routine.assigned_farm().is_empty() and not farmer_routine.waypoints.is_empty(),
		"the farmer has a route to the bin tucked against the wall")
	for frame in 90:
		await physics_frame
		if not farmer_routine.walk_route(1.0/60.0):
			break
	check(farmer_routine.waypoints.is_empty(),"the farmer reaches the corner bin without getting stuck against the wall")
	town.free()
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Recycling failures: ",failures)
	quit(int(failures > 0))
