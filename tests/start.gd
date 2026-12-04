extends SceneTree

const Save = preload("res://scripts/town_save.gd")
const Menu = preload("res://scripts/start_screen.gd")
const TOWN = preload("res://scenes/town.tscn")

var failures := 0
var profile := "user://start-test-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_menu(folder: String) -> Menu:
	var entry: Menu = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	entry.save_root = folder
	root.add_child(entry)
	return entry

func click(button: Button) -> void:
	await process_frame
	await process_frame
	check(button.is_visible_in_tree() and not button.disabled,"action available · "+button.text)
	var at := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)

func touch(button: Button) -> void:
	await process_frame
	await process_frame
	var at := root.get_final_transform() * button.get_global_rect().get_center()
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(profile)
	var legacy = TOWN.instantiate()
	if legacy.get_script() == null:
		legacy.free()
		check(false,"the town scene loaded without its script")
		finish()
		return
	legacy.editor.path = profile.path_join("plots.cfg")
	legacy.home.path = profile.path_join("home.cfg")
	legacy.wardrobe_save_path = profile.path_join("wardrobe.cfg")
	root.add_child(legacy)
	legacy.editor.tool = "Tree"
	legacy.editor.aim(legacy.editor.center(Vector2i(10,10)))
	legacy.editor.commit()
	var original_id := "custom-legacy-juniper"
	legacy.wardrobe.set_value(original_id,"name","Juniper")
	legacy.wardrobe.set_value(original_id,"coat","c49267")
	legacy.wardrobe.set_value(original_id,"clothes",1)
	legacy.wardrobe.set_value(original_id,"extra",1)
	check(legacy._write_wardrobe(),"write a legacy wardrobe with an unhoused custom resident")
	check(legacy.home.save_state(),"write legacy simulation fixture")
	legacy.free()

	var before := {}
	for file: String in Save.FILES:
		before[file] = FileAccess.get_sha256(profile.path_join(file))
	var screen := open_menu(profile)
	screen.rotate_cameras = false
	check(screen.resume_button.visible and screen.town == null,"legacy town is available on the start screen")
	var demo := screen.showcase.town
	demo.wardrobe_save_path = profile.path_join("wardrobe.cfg")
	demo.wardrobe.erase_section("christmas_2026")
	demo._refresh_christmas_parcel()
	check(demo.wardrobe.has_section_key("christmas_2026","shop"),"the showcase found a shop for the Christmas parcel")
	check(before["wardrobe.cfg"] == FileAccess.get_sha256(demo.wardrobe_save_path),
		"showcase parcel placement preserves the saved resident roster")
	check(demo.editor.structures.size() == 19 and demo.home.households.size() == demo.residents.size()
		and demo.home.facility_jobs.size() == 8,"tour city has furnished homes and staffed venues")
	check(demo.editor.structures.keys().all(demo.home.facility_ready),"every showcase venue has working access and fixtures")
	var cross := Vector2i(4,-3)
	check(demo.editor.road_axes.get(cross) == 2 and demo.editor.STEPS.all(
		func(step): return demo.editor.road_axes.has(cross+step)),"the main street has a four-way crossing")
	check(demo.home.path.is_empty() and demo.editor.path.is_empty(),"title simulation is in-memory")
	var time := demo.home.game_time
	var positions := {}
	for member in demo.residents:
		positions[member] = member.position
	for frame in 24:
		await physics_frame
	check(demo.home.game_time > time,"title city is simulated")
	var moving := 0
	for member in demo.residents:
		if member.position.distance_to(positions[member]) > .20 and demo.camera.is_position_in_frustum(member.position):
			moving += 1
	check(moving >= 5,"at least five capybaras are visibly on the move in the opening square")
	await click(screen.camera_buttons.get_child(2))
	check(screen.showcase.shot == 2 and not screen.camera_buttons.get_child(0).button_pressed,"district buttons switch the tour camera")
	await process_frame
	check(screen.showcase.subject != null and not demo.home.routines[screen.showcase.subject].queue.is_empty(),
		"the playground camera follows a capybara with an active visit")
	for routine in demo.home.routines.values():
		if not routine.visit_id.is_empty():
			routine.finish(false)
	screen.showcase.cue_ordered = true
	await process_frame
	await process_frame
	check(screen.showcase.subject == null and demo.selected == null,"the camera falls back to a wide shot when the orders end")
	var showcase := screen.showcase
	screen.rotate_cameras = true
	await process_frame
	check(showcase.shot == showcase.Shot.CLINIC,"the automatic tour advances when the interaction ends")
	screen.rotate_cameras = false
	await click(screen.camera_buttons.get_child(showcase.Shot.CINEMA))
	await process_frame
	await process_frame
	var cinema: String = showcase.venues[demo.Facilities.CINEMA]
	check(showcase.subject != null and demo.home.routines[showcase.subject].visit_id == cinema,
		"Cinema tracks a moviegoer with an active visit")
	var cinema_room = demo.home.graph.structure_rooms[cinema]
	check(cinema_room.cells.size() == 84,"the title cinema has an expanded footprint")
	var lobby: Array = demo.home.graph.enclosed[demo.home.cinema_ticket_slot(cinema).at]
	check(lobby.size() == 35 and cinema_room.service_slots.get(demo.Facilities.CINEMA_SNACK_STAND,[]).size() == 2,
		"the title cinema has a wider lobby and two reachable concessions stations")
	var seats: Array[Vector2i] = []
	for slot: Dictionary in cinema_room.guest_seats:
		if slot.seat not in seats:
			seats.append(slot.seat)
	check(seats.size() == 4 and seats.all(func(seat): return seats.all(
		func(other): return seat == other or seat.distance_squared_to(other) >= 4)),
		"the auditorium leaves at least one tile between every pair of seats")
	screen.rotate_cameras = true
	screen.tour_clock = showcase.shot_seconds()
	await process_frame
	check(showcase.shot == showcase.Shot.CINEMA,"the fallback interval does not cut off an active interaction")
	screen.rotate_cameras = false
	var seated := 0
	var stations_used := {}
	var snacks_served := {}
	for frame in 1200:
		await physics_frame
		seated = 0
		for index: int in showcase.CAST[showcase.Shot.CINEMA]:
			var member := demo.residents[index]
			var guest = demo.home.routines[member]
			if guest.cinema_serving > 0:
				stations_used[guest.cinema_snack_stop.key] = true
			if member.sitting and guest.visit_id == cinema:
				seated += 1
				if is_instance_valid(guest.cinema_refreshments):
					for snack in ["Popcorn","SoftDrink"]:
						if guest.cinema_refreshments.has_node(snack):
							snacks_served[snack] = true
		if seated == 4:
			break
	check(seated == 4,"four moviegoers watch the title cinema screening together")
	check(stations_used.size() == 2 and snacks_served.has("Popcorn") and snacks_served.has("SoftDrink"),
		"moviegoers use both concessions stations and bring popcorn and a drink to their seats")
	var cashier = demo.home.routines[demo.home.workplace_staff(cinema)[0]]
	var outside := demo.editor.center(Vector2i(15,27))
	for frame in 240:
		if cashier.work_id.is_empty() and cashier.waypoints.is_empty():
			break
		await physics_frame
	var distance: float = cashier.resident.position.distance_to(outside)
	check(cashier.work_id.is_empty() and cashier.waypoints.is_empty() and distance > 1.0 and distance < 3.2,
		"the cinema cashier takes a break clear of the entrance and stays nearby")
	await click(screen.camera_buttons.get_child(showcase.Shot.GROCERY))
	await process_frame
	await process_frame
	check(showcase.subject != null and demo.home.routines[showcase.subject].checkout_plot == showcase.market_register
		and demo.home.routines[showcase.subject].shopping_order.size() == 3,"Grocery tracks an active shopper with a shopping list")
	await click(screen.new_button)
	check(screen.details.visible and screen.name_field.has_focus() and screen.town == null,"new city opens the name form")
	await click(screen.details.get_child(3))
	check(screen.details == null and not FileAccess.file_exists(profile.path_join(Save.INDEX)),"Back leaves the active save in place")
	for file: String in Save.FILES:
		check(before[file] == FileAccess.get_sha256(profile.path_join(file)),"cancel preserves "+file)
	await click(screen.resume_button)
	if screen.town == null:
		check(false,"Resume opens the current town")
		finish()
		return
	check(screen.town.residents[3].resident_id == original_id and screen.town.residents[2].is_child,"Resume preserves the existing resident and Bean's age")
	check(not screen.town.home.has_reachable_bed(screen.town.residents[3]),"Resume preserves legacy residents who were created without a home")
	check(screen.town.editor.pieces.has(Vector4i(0,10,10,1)),"Resume preserves the legacy layout")
	check(not Input.emulate_mouse_from_touch,"entering the town restores its own touch input")
	screen.free()

	screen = open_menu(profile)
	await click(screen.new_button)
	var create := screen.details.get_child(2) as Button
	var random_name := screen.name_field.get_parent().get_child(1) as Button
	var suggestions := {screen.name_field.text:true}
	screen.name_field.clear()
	screen.name_field.text_changed.emit("")
	check(create.disabled,"clearing the city name disables creation")
	for index in 4:
		await click(random_name)
		var suggestion := screen.name_field.text
		check(suggestion in Menu.CITY_NAMES and not suggestions.has(suggestion),"each random city name is a fresh suggestion")
		suggestions[suggestion] = true
	check(not create.disabled and screen.name_field.editable,"a random suggestion enables city creation and can be edited")
	screen.name_field.text = "  Peachwater  "
	await click(create)
	var starter := screen.town
	if starter == null:
		check(false,"named city opens the starter town")
		finish()
		return
	check(starter.residents.size() == 3 and starter.residents.all(func(member): return not member.is_child),"New city has exactly three adult capybaras")
	var starter_names: Array[String] = []
	for member in starter.residents:
		check(member.resident_name in starter.HUD.CREATOR_NAMES and member.resident_name not in starter_names,
			"each starter has a distinct name from the creator pool")
		starter_names.append(member.resident_name)
	check(starter.editor.structures.size() == 1 and starter.home.households.size() == 2,"two starter residents share a furnished cottage")
	for index in [0,1]:
		check(starter.home.has_reachable_bed(starter.residents[index]),"starter resident has an accessible private bed")
	check(starter.editor.pieces.get(Vector4i(0,1,4,1),[""])[0] == "Bench","public bench is present")
	var pond_cell := Vector4i(0,1,2,0)
	var pond: Node3D = starter.editor.nodes.get(pond_cell)
	check(pond != null and starter.editor.pieces[pond_cell][0] == "Water" and pond.get_child(0).material_override is ShaderMaterial,
		"the starter garden has a pond with animated water")
	check(not starter.editor.grid.visible,"the town starts with the workshop grid hidden")
	check(starter.editor.pieces.get(Vector4i(0,-6,3,1),[""])[0] == starter.Facilities.FERN,"the starter cottage has a potted fern")
	var bench_approach: Vector3 = starter.editor.center(Vector2i(1,5))
	check(starter.residents.all(func(member): return not starter.home.town_route(member.position,bench_approach).is_empty()),
		"all three residents can reach the bench")
	var garden_approach: Vector3 = starter.editor.center(Vector2i(2,2))
	check(starter.residents.all(func(member): return not starter.home.town_route(member.position,garden_approach).is_empty()),
		"all three residents can reach the fountain path")
	var fountain := Vector4i(0,3,4,1)
	check(starter.residents.all(func(member):
		return starter.home.visit_options(starter.Facilities.DRINK_WATER,member).any(func(spot): return spot.key == fountain)),
		"all three residents can use the starter drinking fountain")
	check(starter.home.graph.orange_tree_spots.any(func(spot):
		return not starter.home.town_route(starter.residents[0].position,starter.editor.center(spot.at),starter.residents[0]).is_empty()),
		"the starter garden has a reachable orange tree")
	var layout := starter.editor.pieces
	check(not layout.has(Vector4i(0,-4,4,1)) and not layout.has(Vector4i(0,-4,5,1)),"the patio is clear")
	var bathroom: Array = starter.editor.enclosed_rooms.get(Vector2i(-7,-5),[])
	var bedroom: Array = starter.editor.enclosed_rooms.get(Vector2i(-10,-5),[])
	check(bathroom.size() == 12 and bathroom.has(Vector2i(-8,-7)) and bathroom.has(Vector2i(-6,-4))
		and layout.get(Vector4i(0,-8,-7,1),[""])[0] == starter.Facilities.SPA_TUB
		and layout.get(Vector4i(0,-6,-4,1),[""])[0] in starter.Facilities.VANITIES,"the private bathroom has a spa tub and vanity")
	check(bedroom.size() == 12 and bedroom.has(Vector2i(-11,-7)) and bedroom.has(Vector2i(-9,-7))
		and layout.get(Vector4i(0,-11,-4,1),[""])[0] in starter.Facilities.WARDROBES,"both beds share a bedroom with a wardrobe")
	check(layout.get(Vector4i(0,-2,-4,1),[""])[0] in starter.Facilities.FRIDGES
		and layout.get(Vector4i(0,-2,-3,1),[""])[0] in starter.Facilities.COUNTERS
		and layout.get(Vector4i(0,-2,-2,1),[""])[0] in starter.Facilities.COUNTERS
		and layout.get(Vector4i(0,-2,-3,starter.editor.COUNTERTOP_LAYER),[""])[0] == "Air fryer",
		"the kitchen has a fridge and two benchtops with an air fryer")
	check(layout.get(Vector4i(0,-11,-1,1),[""])[0] in starter.Facilities.TVS
		and layout.get(Vector4i(0,-10,-3,starter.editor.RUG_LAYER),[""])[0] in starter.Facilities.RUGS
		and starter.editor.fits(Vector4i(0,-7,-2,1),[starter.Facilities.COUCH,3])
		and not layout.values().any(func(item): return item[0] in starter.Facilities.COUCHES),
		"the living area has a TV facing space for a future couch")
	for key in [Vector4i(0,-8,-7,1),Vector4i(0,-6,-4,1),Vector4i(0,-11,-4,1)]:
		check(not starter.home.graph.unreachable_fixtures.has(key),"residents can approach "+str(layout[key][0]))
	for key in [Vector4i(0,-10,-7,5),Vector4i(0,-8,-5,4),Vector4i(0,-9,-3,5)]:
		check(layout.get(key,[""])[0] in starter.editor.HOME_POSTERS,"the room has a framed print")
	var laundry: Array = starter.editor.enclosed_rooms.get(Vector2i(-5,2),[])
	check(laundry.size() == 6 and laundry.all(func(tile): return not layout.has(Vector4i(0,tile.x,tile.y,1)))
		and layout.get(Vector4i(0,-3,2,2),[""])[0] == "Door","the laundry is a separate empty room with a door")
	check(starter.editor.fits(Vector4i(0,-5,1,1),[starter.Facilities.WASHER,1])
		and starter.editor.fits(Vector4i(0,-5,2,1),[starter.Facilities.DRYER,1])
		and starter.editor.fits(Vector4i(0,-5,3,1),[starter.Facilities.LAUNDRY_BASKET,1]),
		"the washer, dryer and basket fit along one wall with an open aisle")
	check(not starter.editor.pieces.has(Vector4i(0,10,10,1)) and starter.editor.history.is_empty(),"new layout is fresh and undo cannot remove the starter")
	starter.select_index(2)
	check(starter.hud.home_status.text.contains("free bed"),"unhoused starter sees a gentle home prompt")
	var fountain_id := starter.home.amenity_id(fountain)
	for frame in 20*60:
		if starter.home.amenity_uses.get(fountain_id,0) > 0:
			break
		await physics_frame
	var drinks: int = starter.home.amenity_uses.get(fountain_id,0)
	check(drinks > 0 and starter.quick_save(),"a starter resident drinks without a player command")

	var current := Save.selected(profile)
	var active_folder: String = current.folder
	check(active_folder != profile and current.error.is_empty(),"new generation is active and complete")
	check(Save.city_name(active_folder) == "Peachwater" and starter.city_name == "Peachwater","trimmed city name appears in play and is saved")
	for file: String in Save.FILES:
		check(before[file] == FileAccess.get_sha256(profile.path_join(file)),"creating another city preserves the original "+file)
	screen.free()

	var incomplete := Save.stage(profile)
	check(not Save.activate(profile,incomplete) and Save.selected(profile).folder == active_folder,
		"an incomplete replacement cannot change the active town")
	Save.discard_stage(incomplete)
	screen = open_menu(profile)
	await click(screen.resume_button)
	if screen.town != null:
		for index in starter_names.size():
			check(screen.town.residents[index].resident_name == starter_names[index],"Resume restores each starter’s name")
		check(screen.town.city_name == "Peachwater","Resume restores the saved city name")
		check(not screen.town.residents[2].is_child and screen.town.home.households.size() == 2,"Resume restores the starter ages and cottage assignments")
		check(screen.town.editor.pieces.has(Vector4i(0,1,4,1)),"Resume restores the public bench")
		check(screen.town.editor.pieces.get(fountain,[""])[0] == screen.town.Facilities.DRINKING_FOUNTAIN,
			"Resume restores the drinking fountain")
		check(screen.town.home.amenity_uses.get(fountain_id,0) == drinks,"Resume restores the starter fountain's use count")
		var garden := screen.town.editor.pieces
		check(garden.get(Vector4i(0,2,1,1),[""])[0] == "Lily fountain"
			and garden.get(Vector4i(0,1,0,1),[""])[0] == "Cherry blossom"
			and garden.get(pond_cell,[""])[0] == "Water"
			and garden.get(Vector4i(0,5,1,1),[""])[0] == "Orange tree"
			and garden.get(Vector4i(0,4,4,1),[""])[0] == "Capybara statue",
			"Resume restores the garden's pond, fountain, trees and statue")
		var close_time := 10.5 * screen.town.home.HOUR
		screen.town.home.game_time = close_time
		screen.town.home.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		var saved := ConfigFile.new()
		check(saved.load(active_folder.path_join("home.cfg")) == OK and saved.get_value("stands","time",0.0) == close_time,
			"closing the game checkpoints the current simulation immediately")
	else:
		check(false,"Resume can reopen the new generation")
	screen.free()

	screen = open_menu(profile)
	await click(screen.load_button)
	var rows = screen.details.get_child(1).get_child(0)
	var legacy_row: Button
	for row: Button in rows.get_children():
		if row.text.begins_with(Save.DEFAULT_NAME):
			legacy_row = row
	check(rows.get_child_count() == 2 and legacy_row != null,"Load City lists the original and the named city")
	if legacy_row != null:
		await click(legacy_row)
	check(screen.town != null and Save.selected(profile).folder == profile
		and Save.readable(active_folder,true),"loading the original makes it the city Resume will open")
	screen.free()

	var legacy_settings := ConfigFile.new()
	legacy_settings.set_value("audio","ambience",1)
	check(legacy_settings.save(profile.path_join("settings.cfg")) == OK,"write the previous Soft ambience setting")
	screen = open_menu(profile)
	await click(screen.settings_button)
	var driving_side := screen.details.get_child(3).get_child(1) as OptionButton
	check(driving_side.selected == 0,"Settings default to left-hand traffic")
	driving_side.get_popup().index_pressed.emit(1)
	var master := screen.details.get_node("Audio/master_volume/Slider") as HSlider
	var music := screen.details.get_node("Audio/music_volume/Slider") as HSlider
	var ambience := screen.details.get_node("Audio/ambience_volume/Slider") as HSlider
	check(master.value == 100 and music.value == 55 and ambience.value == 48,"the new controls retain legacy ambience loudness")
	master.value = 0
	check(AudioServer.is_bus_mute(0),"Master can silence the entire mix")
	master.value = 72
	music.value = 0
	ambience.value = 63
	var music_bus := AudioServer.get_bus_index(Menu.Score.BUS)
	check(music_bus > 0 and AudioServer.is_bus_mute(music_bus) and not AudioServer.is_bus_mute(0),"the Music slider mutes just the score")
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(0)),.72),"Master sets the final mix gain")
	var camera_toggle := screen.details.get_child(2) as CheckButton
	await click(camera_toggle)
	check(not screen.rotate_cameras,"Settings can pause the automatic tour")
	screen.free()
	screen = open_menu(profile)
	check(not screen.rotate_cameras,"camera setting survives reopening")
	check(not screen.drive_on_left,"right-hand traffic survives reopening")
	check(screen.audio_volumes == {"master_volume":72,"music_volume":0,"ambience_volume":63},"all three volumes survive reopening")
	await click(screen.resume_button)
	check(screen.town != null and not screen.town.home.recycling.drive_on_left,"the loaded city uses the selected driving side")
	check(screen.town != null and screen.town.ambience.volume == 63,"the loaded town uses the selected ambience volume")
	if screen.town != null:
		check_score_periods(screen)
		screen.town.hud.ambience_toggled.emit()
		screen.town.hud.game_menu_button.pressed.emit()
		check(screen.game_audio_sliders.ambience_volume.value == 0,"the game menu reflects the camera's ambience mute")
		screen.game_audio_sliders.music_volume.value = 42
		check(not AudioServer.is_bus_mute(music_bus) and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(music_bus)),.42),
			"the in-game music slider applies while the town is paused")
		screen.game_menu.hide()
		screen.town.hud.ambience_toggled.emit()
		check(screen.town.ambience.volume == 63,"camera unmute restores the chosen percentage")
	screen.free()

	screen = open_menu(profile.path_join("empty"))
	check(not screen.resume_button.visible and screen.load_button.disabled,"first launch offers city creation")
	if DisplayServer.get_name() == "headless":
		await click(screen.new_button)
	else:
		await touch(screen.new_button)
	check(screen.town == null and screen.name_field.text in Menu.CITY_NAMES,"first launch suggests a city name")
	await click(screen.details.get_child(2))
	check(screen.town != null,"the suggested name can be accepted")
	screen.free()
	await check_update_prompt()
	await check_recovery_and_game_menu()
	finish()

func check_score_periods(screen: Menu) -> void:
	var score := screen.score
	var home := screen.town.home
	for sample in [[18.2,"lantern-walk"],[.25,"under-the-moon"],[12.0,"blossom-crossing"],[18.2,"last-bus-home"]]:
		if score.fade != null:
			score.fade.custom_step(Menu.Score.CROSSFADE+1.0)
		home.game_time = home.DAY+float(sample[0])*home.HOUR
		screen._process(0.0)
		var cue := score.players[score.active]
		check(cue.playing and cue.stream.resource_path.ends_with(str(sample[1])+".ogg"),"the city clock plays "+str(sample[1]))
	check(Menu.Score.period_at(home.day_start(),home.day_start()) == Menu.Score.Period.MORNING,"opening time starts the morning score")

func check_update_prompt() -> void:
	var marker := profile.path_join("update-ready")
	OS.set_environment("CAPYBARA_UPDATE_READY_FILE",marker)
	var screen := open_menu(profile)
	OS.unset_environment("CAPYBARA_UPDATE_READY_FILE")
	screen._resume()
	check(screen.get_node_or_null("UpdatePrompt") == null,"update prompt waits for the download")
	var file := FileAccess.open(marker,FileAccess.WRITE)
	if file == null or screen.town == null:
		check(false,"update prompt fixture could not start")
		screen.free()
		return
	file.close()
	await create_timer(1.1).timeout
	var prompt := screen.get_node_or_null("UpdatePrompt") as ConfirmationDialog
	check(prompt != null and prompt.visible,"the update prompt opens during play when the download is ready")
	if prompt != null:
		prompt.get_cancel_button().pressed.emit()
		await create_timer(1.1).timeout
		check(not prompt.visible and is_instance_valid(screen.town),"Keep playing dismisses the prompt for this session")
		prompt.popup_centered()
		screen.town.home.invalid_save_data = true
		prompt.confirmed.emit()
		check(prompt.visible and not prompt.get_ok_button().visible and prompt.dialog_text.contains("could not be saved"),
			"restart is blocked if the town cannot be saved")
	screen.free()

func check_recovery_and_game_menu() -> void:
	var screen := open_menu(profile.path_join("empty"))
	var multiplayer := screen.coop_panel
	screen.together_button.pressed.emit()
	await process_frame
	await process_frame
	check(multiplayer.visible and multiplayer.invitation.is_visible_in_tree() and multiplayer.size.y < 450,
		"Play together opens a compact join dialog on its first use")
	multiplayer.hide()
	screen._resume()
	var town := screen.town
	if town == null:
		check(false,"the checkpoint fixture opens the existing city")
		screen.free()
		return
	var folder := town.checkpoint_folder
	var home_path := town.home.path
	var blocked_path := home_path+".tmp"
	DirAccess.make_dir_absolute(blocked_path)
	check(not town.quick_save() and town.hud.save_warning.visible,"a failed save keeps the checkpoint and shows a persistent warning")
	DirAccess.remove_absolute(blocked_path)
	check(town.quick_save() and not town.hud.save_warning.visible,"saving recovers in the same session when the write problem clears")
	town.hud.game_menu_button.pressed.emit()
	check(screen.game_menu.visible and town.process_mode == Node.PROCESS_MODE_DISABLED,"the game menu pauses the town")
	var actions := screen.game_menu_status.get_parent()
	for item in actions.get_children():
		if item is Button and item.text == "Play together":
			item.pressed.emit()
			break
	await process_frame
	await process_frame
	check(multiplayer.visible and multiplayer.host_button.is_visible_in_tree() and multiplayer.size.y < 450,
		"the in-town menu opens a compact invite dialog")
	multiplayer.hide()
	town.hud.game_menu_button.pressed.emit()
	actions.get_child(2).pressed.emit()
	check(screen.game_menu_status.text == "City saved.","Quick save confirms when the checkpoint is written")
	var expected_time := town.home.game_time
	actions.get_child(3).pressed.emit()
	check(screen.town == null and screen.resume_button.is_visible_in_tree(),"Save and return to title restores the main menu")
	var saved := Save.latest_checkpoint(folder)
	var damaged := ConfigFile.new()
	damaged.set_value("checkpoint","sequence",saved.sequence+1)
	damaged.save(folder.path_join(Save.CHECKPOINTS[(saved.sequence+1) % 2]))
	DirAccess.remove_absolute(home_path)
	DirAccess.remove_absolute(folder.path_join("wardrobe.cfg"))
	screen._resume()
	check(screen.town != null and is_equal_approx(screen.town.home.game_time,expected_time) \
		and screen.town.home.households.size() == 2 and screen.town.editor.pieces.size() > 0,
		"Resume recovers all three components from the intact checkpoint when the newer one is incomplete")
	check(screen.town != null and screen.town.hud.save_warning.text.contains("Recovered"),"the player is told that a checkpoint was recovered")
	screen.free()

func remove_fixture(folder: String) -> void:
	for child: String in DirAccess.get_directories_at(folder):
		remove_fixture(folder.path_join(child))
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

func finish() -> void:
	remove_fixture(profile)
	print("Start screen failures: ",failures)
	quit(int(failures > 0))
