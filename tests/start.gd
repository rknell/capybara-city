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
	check(screen.resume_button.visible and screen.town == null,"legacy town is available on the start screen")
	await click(screen.new_button)
	check(screen.confirmation.visible and screen.keep_button.has_focus() and screen.town == null,"New Town asks before replacing, with Keep focused")
	await click(screen.keep_button)
	check(not screen.confirmation.visible and not FileAccess.file_exists(profile.path_join(Save.INDEX)),"cancel leaves the active save in place")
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
	await click(screen.replace_button)
	var starter := screen.town
	if starter == null:
		check(false,"confirmed replacement opens the starter town")
		finish()
		return
	check(starter.residents.size() == 3 and starter.residents.all(func(member): return not member.is_child),"New Town has exactly three adult capybaras")
	check(starter.editor.structures.size() == 1 and starter.home.households.size() == 2,"two starter residents share a furnished cottage")
	for index in [0,1]:
		check(starter.home.has_reachable_bed(starter.residents[index]),"starter resident has an accessible private bed")
	check(starter.editor.pieces.get(Vector4i(0,1,4,1),[""])[0] == "Bench","public bench is present")
	var bench_approach: Vector3 = starter.editor.center(Vector2i(1,5))
	check(starter.residents.all(func(member): return not starter.home.town_route(member.position,bench_approach).is_empty()),
		"all three residents can reach the bench")
	var garden_approach: Vector3 = starter.editor.center(Vector2i(2,2))
	check(starter.residents.all(func(member): return not starter.home.town_route(member.position,garden_approach).is_empty()),
		"all three residents can reach the fountain path")
	check(starter.editor.pieces.get(Vector4i(0,-2,3,1),[""])[0] == "Table" and starter.editor.pieces.size() < 100,"furnishings and open building land")
	check(not starter.editor.pieces.has(Vector4i(0,10,10,1)) and starter.editor.history.is_empty(),"replaced layout is fresh and undo cannot remove the starter")
	starter.select_index(2)
	check(starter.hud.home_status.text.contains("free bed"),"unhoused starter sees a gentle home prompt")

	var current := Save.selected(profile)
	var active_folder: String = current.folder
	check(active_folder != profile and current.error.is_empty(),"new generation is active and complete")
	for file: String in Save.FILES:
		check(before[file] == FileAccess.get_sha256(profile.path_join(file)),"replacing keeps the previous "+file+" as a recovery copy")
	screen.free()

	var incomplete := Save.stage(profile)
	check(not Save.activate(profile,incomplete) and Save.selected(profile).folder == active_folder,
		"an incomplete replacement cannot change the active town")
	Save.discard_stage(incomplete)
	screen = open_menu(profile)
	await click(screen.resume_button)
	if screen.town != null:
		check(not screen.town.residents[2].is_child and screen.town.home.households.size() == 2,"Resume restores the starter ages and cottage assignments")
		check(screen.town.editor.pieces.has(Vector4i(0,1,4,1)),"Resume restores the public bench")
		var garden := screen.town.editor.pieces
		check(garden.get(Vector4i(0,2,1,1),[""])[0] == "Lily fountain"
			and garden.get(Vector4i(0,4,1,1),[""])[0] == "Cherry blossom"
			and garden.get(Vector4i(0,4,4,1),[""])[0] == "Capybara statue",
			"Resume restores the garden's fountain, cherry tree and statue")
	else:
		check(false,"Resume can reopen the new generation")
	screen.free()

	screen = open_menu(profile)
	await click(screen.new_button)
	check(screen.confirmation.visible,"the active generation also requires confirmation")
	await click(screen.replace_button)
	check(screen.town != null and Save.selected(profile).folder != active_folder and Save.readable(active_folder,true),
		"a second replacement switches the index and retains the former generation")
	screen.free()

	screen = open_menu(profile.path_join("empty"))
	check(not screen.resume_button.visible,"first launch offers New Town")
	if DisplayServer.get_name() == "headless":
		await click(screen.new_button)
	else:
		await touch(screen.new_button)
	check(screen.town != null and not screen.confirmation.visible,"first New Town opens directly with no save to replace")
	screen.free()
	await check_update_prompt()
	finish()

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
		screen.town.home.save_error = true
		prompt.confirmed.emit()
		check(prompt.visible and not prompt.get_ok_button().visible and prompt.dialog_text.contains("could not be saved"),
			"restart is blocked if the town cannot be saved")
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
