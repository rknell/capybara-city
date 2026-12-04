extends SceneTree

const Stats = preload("res://scripts/playtest_stats.gd")

class TestTown extends Node:
	var shared_guest := false
	var editor := {"pieces":{1:true,2:true}}
	var residents := [1,2,3]

var failures := 0
var profile := "user://playtest-stats-test-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	ProjectSettings.set_setting("playtest/usage_endpoint","https://127.0.0.1:1/stats")
	ProjectSettings.set_setting("application/config/version","1.2.3")
	var stats := Stats.new()
	root.add_child(stats)
	stats.setup(profile)
	check(not stats.has_choice and not stats.enabled and not DirAccess.dir_exists_absolute(stats.folder),"fresh installs have no recorded choice")
	check(stats.set_enabled(false) and stats.has_choice and stats.install_id.is_empty(),"declining at startup records a choice without an installation ID")
	stats.free()
	stats = Stats.new()
	root.add_child(stats)
	stats.setup(profile)
	check(stats.has_choice and not stats.enabled,"an initial decline persists across launches")
	check(stats.set_enabled(true),"opt in")
	var install := stats.install_id
	var town := TestTown.new()
	root.add_child(town)
	stats.enter(town,true)
	check(stats.batch.launches == 1 and stats.batch.sessions == 1,"play starts a session")
	check(stats.batch.peak_pieces == 2 and stats.batch.peak_population == 3,"numeric city samples")
	var start := stats.last_input
	var wall := stats.last_input_wall
	stats._tick(start+1000,stats.batch.day)
	check(stats.batch.active_ms == 1000,"active play accrues after input")
	stats._tick(start+Stats.ACTIVE_GRACE+9000,stats.batch.day)
	check(stats.batch.active_ms == 1000,"unobserved suspend does not accrue time")
	stats._interact(start+Stats.SESSION_IDLE-1,wall+3599)
	check(stats.batch.sessions == 1,"return just inside an hour continues the session")
	stats._interact(stats.last_input+Stats.SESSION_IDLE,stats.last_input_wall+3600)
	check(stats.batch.sessions == 2,"return after an hour starts another session")
	stats.active_until = 0
	stats.count("cities_created")
	stats.count("capybaras_created")
	check(stats.batch.cities_created == 1 and stats.batch.capybaras_created == 1,"successful creations are counted")
	check(FileAccess.file_exists(stats._batch_path()),"pending changes are stored before upload")
	check(stats.set_enabled(false),"switch collection off")
	check(not stats.enabled and stats.batch.is_empty() and DirAccess.get_files_at(stats.folder).size() == 1,"opt-out clears queued data")
	stats.free()

	stats = Stats.new()
	root.add_child(stats)
	stats.setup(profile)
	check(not stats.enabled and stats.install_id == install,"choice and installation ID persist")
	check(stats.set_enabled(true),"opt in after restarting")
	stats.enter(town,false)
	check(stats.batch.launches == 1 and stats.batch.sessions == 1 and stats.batch.peak_pieces == 0,"a new launch has a new session and excludes studio city sizes")
	check(stats.set_enabled(false),"leave test profile disabled")
	stats.free()
	town.free()
	await check_startup_prompt("new",true)
	await check_startup_prompt("returning",false)
	DirAccess.remove_absolute(profile.path_join("playtest-stats/preferences.cfg"))
	DirAccess.remove_absolute(profile.path_join("playtest-stats"))
	DirAccess.remove_absolute(profile)
	quit(failures)

func check_startup_prompt(account: String, accept: bool) -> void:
	var menu = load("res://scenes/start.tscn").instantiate()
	var save_root := profile.path_join(account)
	menu.save_root = save_root
	if account == "returning":
		var settings := ConfigFile.new()
		settings.set_value("display","rotate_cameras",false)
		DirAccess.make_dir_recursive_absolute(save_root)
		check(settings.save(save_root.path_join("settings.cfg")) == OK,"create a returning player's existing settings")
	root.add_child(menu)
	menu.set_process(false)
	menu._offer_playtest_stats()
	var prompt: AcceptDialog = menu.get_node_or_null("PlaytestStatsPrompt")
	check(prompt != null,"startup offers sharing to a %s player" % account)
	if prompt != null:
		var sharing := prompt.find_child("Sharing",true,false) as CheckBox
		check(sharing != null and sharing.button_pressed,"sharing starts checked")
		check(prompt.get_ok_button().text == "Share my usage statistics","the checked action explicitly offers sharing")
		check(not menu.stats.enabled and menu.stats.batch.is_empty(),"opening the prompt does not collect stats")
		if sharing != null and not accept:
			sharing.button_pressed = false
			check(prompt.get_ok_button().text == "Do not share my usage statistics","unchecking the box changes the action to decline")
			sharing.button_pressed = true
			check(prompt.get_ok_button().text == "Share my usage statistics","checking the box restores the share action")
			sharing.button_pressed = false
		var privacy_link := prompt.find_child("PrivacyPolicyLink",true,false) as LinkButton
		check(privacy_link != null,"the privacy policy is a text link")
		if privacy_link != null:
			privacy_link.pressed.emit()
		var policy := prompt.get_node_or_null("PlaytestPrivacyPolicy") as AcceptDialog
		check(policy != null and policy.visible and not menu.stats.enabled,"privacy policy opens before sharing is enabled")
		if policy != null:
			policy.get_ok_button().pressed.emit()
			await process_frame
		check(prompt.visible and sharing != null and sharing.button_pressed == accept,"reading the policy preserves the checkbox choice")
		prompt.get_ok_button().pressed.emit()
		check(menu.stats.has_choice and menu.stats.enabled == accept,"the action saves the stated choice")
		check(menu.stats.batch.get("launches",0) == int(accept),"only accepting sharing records the launch")
		await process_frame
		menu._offer_playtest_stats()
		check(not menu.has_node("PlaytestStatsPrompt"),"saved choices suppress the prompt")
		menu.stats.set_enabled(false)
	menu.free()
	DirAccess.remove_absolute(save_root.path_join("playtest-stats/preferences.cfg"))
	DirAccess.remove_absolute(save_root.path_join("playtest-stats"))
	if account == "returning":
		DirAccess.remove_absolute(save_root.path_join("settings.cfg"))
	DirAccess.remove_absolute(save_root)
