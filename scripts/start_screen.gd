extends Control

const Town = preload("res://scripts/town.gd")
const TOWN_SCENE = preload("res://scenes/town.tscn")
const Save = preload("res://scripts/town_save.gd")
const HUD = preload("res://scripts/town_hud.gd")
const Showcase = preload("res://scripts/title_city.gd")
const Score = preload("res://scripts/town_score.gd")
const TITLE_FONT = preload("res://assets/plot/sign-editor/DejaVuSerif.ttf")
const RESTART_FOR_UPDATE := 42 # Exit code read by the Windows launcher.
const STATS_PRIVACY_POLICY := """[b]What this playtest shares[/b]
Reports include the game version, UTC date, launch and session counts, estimated active play time, cities and capybaras created, and the highest sampled city size and population. City size is measured in placed pieces. A new session starts when you enter play after launch or return to play after an hour idle. Active time counts foreground play for up to 90 seconds after an interaction.

[b]How reports are linked[/b]
We collect usage statistics without your name or account details. A random installation ID lets us count repeat launches from the same installation. Reports also omit city names, hardware identifiers, save files, and the content of your gameplay inputs.

[b]How reports are used and stored[/b]
The developer uses them to see how people play and compare game versions. Reports go over HTTPS to the developer’s Rebellion Rum server. The server briefly uses your IP address to limit requests and leaves it out of the stats database and intake access logs. The reports are private and expire after 90 days.

[b]Your choice[/b]
Sharing starts when you choose Share my usage statistics. You can change your choice under Settings → Playtest stats. Turning sharing off stops collection and clears reports waiting to upload. Reports already received expire on the same 90-day schedule."""
const AUDIO_LABELS := {"master_volume":"Master","music_volume":"Music","ambience_volume":"Town ambience"}
const CITY_NAMES := [
	"Amberbrook", "Applewick", "Apricot Bay", "Biscuit Hollow", "Blossom Crossing",
	"Bluebell Cove", "Bramble Bend", "Buttercup Bay", "Cattail Creek", "Cedar Knoll",
	"Cloverbank", "Cocoa Wharf", "Cricket Glen", "Dandelion Downs", "Fernbridge",
	"Figwood", "Firefly Ferry", "Foxglove Falls", "Hazelmeadow", "Honeywillow",
	"Juniper Landing", "Lemonleaf", "Lilac Harbour", "Lotus Bend", "Mapleford",
	"Marigold Marsh", "Mistwater", "Moonflower Bay", "Mulberry Hill", "Oak Hollow",
	"Orange Grove", "Peachwater", "Pebbleford", "Poppy Point", "Pumpkin Quay",
	"Reedmere", "Rosehip Rise", "Sugarplum Springs", "Tea Blossom Bay", "Thimblewick",
	"Toffee Creek", "Wattlewick", "Willow Lane", "Wren Hollow",
]
const LICENCES := [
	"res://LICENSE",
	"res://assets/notices/MoltenVK-LICENSE.txt",
	"res://assets/notices/GodotCpp-LICENSE.txt",
	"res://assets/plot/sign-editor/DejaVu-LICENSE.txt",
	"res://assets/plot/sign-editor/Pacifico-OFL.txt",
]

var guest_pass := preload("res://scripts/guest_pass.gd").new()
var coop_session := preload("res://scripts/coop_session.gd").new()
var coop_panel := preload("res://scripts/coop_panel.gd").new()
var stats := preload("res://scripts/playtest_stats.gd").new()
var studio_only := false
var studio_button: Button
var together_button: Button
var save_root := "user://"
var town: Town
var backdrop: ColorRect
var showcase: Showcase
var resume_button: Button
var new_button: Button
var load_button: Button
var settings_button: Button
var actions: VBoxContainer
var details: VBoxContainer
var content: VBoxContainer
var saved_city: Label
var status: Label
var name_field: LineEdit
var camera_buttons: Container
var tour_label: Label
var menu_surface: Control
var menu_logo: Label
var tour_panel: PanelContainer
var tour_clock := 0.0
var rotate_cameras := true
var drive_on_left := true
var audio_volumes: Dictionary[String,int] = {"master_volume":100,"music_volume":55,"ambience_volume":100}
var last_audible_ambience := 100
var score: Score
var previous_touch_emulation := false
var owns_touch_emulation := false
var previous_auto_quit := true
var game_menu: Window
var game_menu_status: Label
var exit_without_saving: Button
var game_audio_sliders: Dictionary[String,HSlider] = {}

func _ready() -> void:
	previous_auto_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_exit_game)
	if OS.has_feature("ios") and save_root == "user://":
		var private_root := OS.get_user_data_dir().get_base_dir().path_join("Library/Application Support/Capybara City")
		if DirAccess.dir_exists_absolute(private_root) or (not Save.selected(save_root).exists and Save.cities(save_root).is_empty()):
			save_root = private_root
	var settings := ConfigFile.new()
	if settings.load(save_root.path_join("settings.cfg")) == OK:
		rotate_cameras = settings.get_value("display","rotate_cameras",true) == true
		_set_fullscreen(settings.get_value("display","fullscreen",false) == true)
		drive_on_left = settings.get_value("traffic","driving_side","left") != "right"
		_load_audio_settings(settings)
	_apply_audio_volumes()
	score = Score.new()
	add_child(score)
	add_child(guest_pass)
	add_child(coop_session)
	coop_session.setup(self,guest_pass)
	add_child(coop_panel)
	add_child(stats)
	stats.setup(save_root)
	coop_panel.setup(coop_session,guest_pass)
	coop_panel.visibility_changed.connect(func():
		if coop_panel.visible:
			_enable_touch_input()
		elif is_instance_valid(town):
			_restore_touch_input())
	guest_pass.updated.connect(_refresh_store_buttons)
	guest_pass.problem.connect(func(reason: String):
		if not is_instance_valid(town) and not coop_panel.visible:
			_refresh(reason))
	_show_menu()
	if DisplayServer.get_name() != "headless":
		_offer_playtest_stats()
	_watch_for_update()
	if DisplayServer.get_name() == "headless" and "--smoke-test" in OS.get_cmdline_user_args():
		get_tree().create_timer(.4).timeout.connect(_quit_game)

func _show_menu() -> void:
	_enable_touch_input()
	backdrop = ColorRect.new()
	backdrop.color = Color("261f2c")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.theme = _menu_theme()
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	showcase = Showcase.new()
	backdrop.add_child(showcase)
	showcase.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	showcase.offset_left = 328

	var shade := TextureRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([backdrop.color,Color("261f2c00")])
	fade.fill_from = Vector2.ZERO
	fade.fill_to = Vector2.RIGHT
	shade.texture = fade
	backdrop.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_left = 328
	shade.offset_right = 460

	menu_surface = Control.new()
	menu_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(menu_surface)
	menu_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",20)
	menu_surface.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = 38
	column.offset_right = 334
	column.offset_top = 20
	column.offset_bottom = -20
	menu_logo = _label(column,"Capybara\nCity",62)
	menu_logo.add_theme_font_override("font",TITLE_FONT)
	menu_logo.add_theme_constant_override("line_spacing",-16)
	menu_logo.add_theme_color_override("font_color",Color("fff0d8"))
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(58,2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.color = Color("d89781")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation",8)
	column.add_child(content)
	saved_city = _label(content,"",15)
	saved_city.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	saved_city.clip_text = true
	actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	content.add_child(actions)
	resume_button = _button(actions,"Resume",_resume)
	new_button = _button(actions,"Start a New City",_request_new)
	load_button = _button(actions,"Load City",_show_load)
	studio_button = _button(actions,"Movie Studio",_open_starter)
	together_button = _button(actions,"Play together",coop_panel.open_panel)
	settings_button = _button(actions,"Settings",_show_settings)
	if not OS.has_feature("mobile"):
		_button(actions,"Exit",_exit_game)
	status = _label(column,"",15)
	status.hide()

	tour_panel = PanelContainer.new()
	tour_panel.add_theme_stylebox_override("panel",HUD._style(Color("261f2ce8"),Color("ead0b748"),16,12,10))
	var tour_content := VBoxContainer.new()
	tour_content.add_theme_constant_override("separation",7)
	tour_panel.add_child(tour_content)
	tour_label = _label(tour_content,"BLOSSOM CROSSING  /  CITY TOUR",13)
	tour_label.clip_text = true
	tour_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tour_label.add_theme_color_override("font_color",Color("f4bfa2"))
	if OS.has_feature("mobile"):
		var grid := GridContainer.new()
		grid.columns = 4
		camera_buttons = grid
	else:
		camera_buttons = HBoxContainer.new()
		camera_buttons.add_theme_constant_override("separation",5)
	tour_content.add_child(camera_buttons)
	var group := ButtonGroup.new()
	for index in Showcase.DISTRICTS.size():
		var button := _button(camera_buttons,Showcase.DISTRICTS[index],_show_district.bind(index))
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.custom_minimum_size.y = HUD.TOUCH_TARGET if OS.has_feature("mobile") else 40.0
		button.add_theme_font_size_override("font_size",15)
		button.toggle_mode = true
		button.button_group = group
	menu_surface.add_child(tour_panel)
	tour_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	var tour_size := tour_panel.get_combined_minimum_size()
	tour_panel.offset_left = -tour_size.x-26
	tour_panel.offset_right = -26
	tour_panel.offset_top = -tour_size.y-26
	tour_panel.offset_bottom = -26
	_show_district(0)
	_refresh()

func _menu_theme() -> Theme:
	var theme := HUD._theme()
	theme.set_color("font_color","Label",Color("ead8d8"))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		theme.set_color(state,"Button",Color("fff0df"))
	theme.set_color("font_disabled_color","Button",Color("a5979e"))
	theme.set_stylebox("normal","Button",HUD._style(Color("382d3c"),Color("574658"),10,17,5))
	theme.set_stylebox("hover","Button",HUD._style(Color("4a374c"),Color("aa7880"),10,17,5))
	theme.set_stylebox("pressed","Button",HUD._style(Color("71454f"),Color("d89781"),10,17,5))
	theme.set_stylebox("hover_pressed","Button",theme.get_stylebox("pressed","Button"))
	theme.set_stylebox("disabled","Button",HUD._style(Color("302632"),Color("443746"),10,17,5))
	theme.set_stylebox("focus","Button",HUD._style(Color.TRANSPARENT,Color("f9c794"),10,0,0))
	return theme

func _primary(button: Button) -> void:
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]:
		button.add_theme_color_override(state,Color("342430"))
	button.add_theme_stylebox_override("normal",HUD._style(Color("f1b69c"),Color("ffd3ad"),10,17,5))
	button.add_theme_stylebox_override("hover",HUD._style(Color("ffd0ac"),Color("ffe7c6"),10,17,5))
	button.add_theme_stylebox_override("pressed",HUD._style(Color("da947d"),Color("f5b893"),10,17,5))
	button.add_theme_stylebox_override("hover_pressed",button.get_theme_stylebox("pressed"))

func _process(delta: float) -> void:
	var home := town.home if town != null else showcase.town.home
	score.step(home.game_time,home.day_start())
	if town != null:
		return
	if OS.has_feature("mobile"):
		var keyboard := DisplayServer.virtual_keyboard_get_height()
		HUD.fit_touch_surface(menu_surface,keyboard)
		menu_logo.visible = keyboard == 0
		tour_panel.visible = keyboard == 0
	tour_label.text = showcase.activity if not showcase.activity.is_empty() else "BLOSSOM CROSSING  /  CITY TOUR"
	if not rotate_cameras or details != null:
		return
	tour_clock += delta
	if showcase.cue_finished or (showcase.subject == null and tour_clock >= showcase.shot_seconds()):
		_show_district((showcase.shot+1)%Showcase.DISTRICTS.size())

func _show_district(index: int) -> void:
	tour_clock = 0.0
	showcase.show_district(index)
	for button: Button in camera_buttons.get_children():
		button.set_pressed_no_signal(button.get_index() == index)

func _watch_for_update() -> void:
	var ready_file := OS.get_environment("CAPYBARA_UPDATE_READY_FILE")
	if ready_file.is_empty():
		return
	while not FileAccess.file_exists(ready_file):
		await get_tree().create_timer(1.0).timeout
	var stats_prompt := get_node_or_null("PlaytestStatsPrompt")
	if stats_prompt != null:
		await stats_prompt.tree_exited
	var dialog := ConfirmationDialog.new()
	dialog.name = "UpdatePrompt"
	dialog.title = "Update ready"
	dialog.dialog_text = "A Capybara City update is ready to install. Restart now?"
	dialog.ok_button_text = "Restart now"
	dialog.cancel_button_text = "Keep playing"
	dialog.dialog_hide_on_ok = false
	dialog.theme = HUD._theme()
	dialog.add_theme_stylebox_override("panel",HUD._style(Color("fff3dc"),Color("d3bd94"),16,16,12))
	dialog.confirmed.connect(_restart_for_update.bind(dialog))
	add_child(dialog)
	dialog.popup_centered()
	dialog.get_cancel_button().grab_focus()

func _restart_for_update(dialog: ConfirmationDialog) -> void:
	if town != null and not town.quick_save():
		dialog.dialog_text = "Your town could not be saved. You can keep playing."
		dialog.get_ok_button().hide()
		dialog.get_cancel_button().grab_focus()
		return
	_quit_game(RESTART_FOR_UPDATE)

func _label(parent: Control, caption: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size",font_size)
	parent.add_child(label)
	return label

func _button(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = HUD.TOUCH_TARGET if OS.has_feature("mobile") else 49.0
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _refresh(message := "") -> void:
	if details != null:
		details.hide()
		details.queue_free()
		details = null
	var current := Save.selected(save_root)
	actions.show()
	resume_button.visible = current.exists
	resume_button.disabled = not current.error.is_empty()
	saved_city.visible = current.exists and current.error.is_empty()
	if not guest_pass.full_game:
		_primary(together_button)
		together_button.grab_focus()
	elif saved_city.visible:
		saved_city.text = "Last played  ·  "+Save.city_name(current.folder)
		saved_city.tooltip_text = Save.city_name(current.folder)
	load_button.disabled = Save.cities(save_root).is_empty()
	status.text = message if not message.is_empty() else current.error
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.visible = not status.text.is_empty()
	if saved_city.visible:
		_primary(resume_button)
		resume_button.grab_focus()
	else:
		_primary(new_button)
		new_button.grab_focus()
	_refresh_store_buttons()

func _open_panel(caption: String) -> void:
	if details != null:
		details.hide()
		details.queue_free()
	actions.hide()
	saved_city.hide()
	status.hide()
	details = VBoxContainer.new()
	details.add_theme_constant_override("separation",9)
	content.add_child(details)
	_label(details,caption,25)

func _refresh_store_buttons() -> void:
	if is_instance_valid(new_button):
		new_button.text = "Start a New City" if guest_pass.full_game else "Unlock Full Game"
	if is_instance_valid(resume_button):
		resume_button.text = "Resume" if guest_pass.full_game else "Watch saved movies"

func _open_starter() -> void:
	var folder := save_root.path_join("studio-starter")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		_refresh("Could not open the starter set.")
		return
	var fresh := not Save.readable(folder,true)
	var candidate := _open_town(folder,fresh,"Studio backlot")
	if not candidate:
		return
	if fresh and (not candidate.starter_ready or not candidate.quick_save() or not Save.name_city(folder,"Studio backlot")):
		candidate.free()
		_refresh("Could not save the starter set.")
		return
	_enter_studio_only(candidate,false)

func _enter_studio_only(candidate: Town, viewer: bool) -> void:
	if candidate == null:
		return
	studio_only = true
	_enter(candidate)
	town._open_movie_studio(viewer)
	if is_instance_valid(town.movie_studio):
		town.movie_studio.closed.connect(_finish_starter,CONNECT_DEFERRED)
	else:
		_finish_starter()

func _finish_starter() -> void:
	if studio_only and is_instance_valid(town):
		studio_only = false
		_return_after_guest()

func _return_after_guest() -> void:
	if not is_instance_valid(town):
		return
	if is_instance_valid(game_menu):
		game_menu.hide()
	stats.leave()
	var finished := town
	town = null
	remove_child(finished)
	finished.queue_free()
	_show_menu()

func _request_new() -> void:
	if not guest_pass.full_game:
		guest_pass.purchase()
		return
	_open_panel("Name your new city")
	var name_row := HBoxContainer.new()
	details.add_child(name_row)
	name_field = LineEdit.new()
	name_field.max_length = Save.NAME_LIMIT
	name_field.placeholder_text = "City name"
	name_field.accessibility_name = "City name"
	name_field.select_all_on_focus = true
	name_field.custom_minimum_size.y = 49
	name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_field.text_submitted.connect(func(_value): _create_town())
	name_row.add_child(name_field)
	var unavailable: Array[String] = []
	HUD._suggest_name(name_field,CITY_NAMES,unavailable)
	_button(name_row,"Random name",HUD._suggest_name.bind(name_field,CITY_NAMES,unavailable))
	var create := _button(details,"Create City",_create_town)
	_primary(create)
	name_field.text_changed.connect(func(value): create.disabled = value.strip_edges().is_empty())
	_button(details,"Back",_refresh)
	name_field.grab_focus()

func _show_load() -> void:
	_open_panel("Load City")
	var current := Save.selected(save_root)
	var list := ScrollContainer.new()
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.custom_minimum_size.y = 220
	list.scroll_deadzone = 10
	list.follow_focus = true
	details.add_child(list)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(rows)
	for folder: String in Save.cities(save_root):
		var caption := Save.city_name(folder)
		var active: bool = current.exists and current.error.is_empty() and folder == current.folder
		var day := Time.get_date_string_from_unix_time(Save.updated(folder))
		var row := _button(rows,caption+"\n"+("Last played" if active else day),_load_city.bind(folder))
		row.custom_minimum_size.y = 58
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.clip_text = true
		row.tooltip_text = caption+" · "+day
		if active:
			_primary(row)
	var back := _button(details,"Back",_refresh)
	if rows.get_child_count() > 0:
		rows.get_child(0).grab_focus()
	else:
		back.grab_focus()

func _show_settings() -> void:
	_open_panel("Settings")
	if not OS.has_feature("mobile"):
		var fullscreen := CheckButton.new()
		fullscreen.text = "Fullscreen"
		fullscreen.button_pressed = get_window().mode == Window.MODE_FULLSCREEN
		fullscreen.custom_minimum_size.y = 46
		fullscreen.toggled.connect(func(enabled):
			_set_fullscreen(enabled)
			_save_settings())
		details.add_child(fullscreen)
	var cameras := CheckButton.new()
	cameras.text = "Automatic camera tour"
	cameras.custom_minimum_size.y = 46
	cameras.button_pressed = rotate_cameras
	cameras.toggled.connect(func(enabled):
		rotate_cameras = enabled
		_save_settings())
	details.add_child(cameras)
	var traffic := HBoxContainer.new()
	details.add_child(traffic)
	var driving_label := _label(traffic,"Driving side",16)
	driving_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var driving_side := OptionButton.new()
	driving_side.accessibility_name = driving_label.text
	driving_side.custom_minimum_size.y = 46
	driving_side.add_item("Left (Australia)")
	driving_side.add_item("Right")
	driving_side.select(0 if drive_on_left else 1)
	driving_side.item_selected.connect(func(index):
		drive_on_left = index == 0
		_save_settings())
	traffic.add_child(driving_side)
	_add_audio_controls(details)
	if not stats.endpoint.is_empty():
		_button(details,"Playtest stats",_show_playtest_stats)
	if OS.has_feature("ios"):
		_button(details,"Licences",_show_licences)
	_button(details,"Back",_refresh)
	cameras.grab_focus()

func _offer_playtest_stats() -> void:
	if stats.endpoint.is_empty() or stats.has_choice:
		return
	var dialog := AcceptDialog.new()
	dialog.name = "PlaytestStatsPrompt"
	dialog.title = "Help improve Capybara City"
	dialog.ok_button_text = "Share my usage statistics"
	dialog.theme = HUD._theme()
	dialog.add_theme_stylebox_override("panel",HUD._style(Color("fff3dc"),Color("d3bd94"),16,16,12))
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation",10)
	dialog.add_child(options)
	var sharing := CheckBox.new()
	sharing.name = "Sharing"
	sharing.text = "Share playtest usage stats"
	sharing.button_pressed = true
	sharing.custom_minimum_size.y = 46
	sharing.toggled.connect(func(share: bool):
		dialog.ok_button_text = "Share my usage statistics" if share else "Do not share my usage statistics")
	options.add_child(sharing)
	_add_stats_privacy_link(options,dialog)
	dialog.confirmed.connect(func(): _finish_playtest_prompt(dialog,sharing.button_pressed))
	dialog.canceled.connect(func(): _finish_playtest_prompt(dialog,false))
	dialog.close_requested.connect(func(): _finish_playtest_prompt(dialog,false))
	add_child(dialog)
	dialog.popup_centered(Vector2i(350,0))

func _finish_playtest_prompt(dialog: AcceptDialog, share: bool) -> void:
	if dialog.is_queued_for_deletion():
		return
	dialog.hide()
	dialog.queue_free()
	if not stats.set_enabled(share):
		_refresh("Could not save your choice. Sharing is off.")

func _show_playtest_stats() -> void:
	_open_panel("Playtest stats")
	var sharing := CheckButton.new()
	sharing.text = "Share playtest stats"
	sharing.button_pressed = stats.enabled
	sharing.custom_minimum_size.y = 46
	details.add_child(sharing)
	var notice := _label(details,"",15)
	sharing.toggled.connect(func(value: bool):
		var saved := stats.set_enabled(value)
		sharing.set_pressed_no_signal(stats.enabled)
		notice.text = "" if saved else "Could not save your choice. Try again.")
	_add_stats_privacy_link(details,self)
	_button(details,"Back",_show_settings)
	sharing.grab_focus()

func _add_stats_privacy_link(parent: Control, window_owner: Node) -> void:
	var link := LinkButton.new()
	link.name = "PrivacyPolicyLink"
	link.text = "Privacy policy"
	link.underline = LinkButton.UNDERLINE_MODE_ALWAYS
	link.focus_mode = Control.FOCUS_ALL
	link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(link)
	var ink := parent.get_theme_color("font_color","Label")
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		link.add_theme_color_override(state,ink)
	link.pressed.connect(_open_stats_privacy.bind(window_owner))

func _open_stats_privacy(parent: Node) -> void:
	var policy := AcceptDialog.new()
	policy.name = "PlaytestPrivacyPolicy"
	policy.title = "Playtest privacy policy"
	policy.ok_button_text = "Back"
	policy.theme = HUD._theme()
	policy.add_theme_stylebox_override("panel",HUD._style(Color("fff3dc"),Color("d3bd94"),16,16,12))
	var copy := RichTextLabel.new()
	copy.custom_minimum_size = Vector2(460,340)
	copy.focus_mode = Control.FOCUS_ALL
	copy.bbcode_enabled = true
	copy.text = STATS_PRIVACY_POLICY
	copy.add_theme_color_override("default_color",HUD.INK)
	policy.add_child(copy)
	policy.confirmed.connect(policy.queue_free)
	policy.canceled.connect(policy.queue_free)
	policy.close_requested.connect(policy.queue_free)
	parent.add_child(policy)
	policy.popup_centered()

func _show_licences() -> void:
	_open_panel("Licences")
	var notices := ScrollContainer.new()
	notices.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	notices.custom_minimum_size.y = 300
	notices.scroll_deadzone = 10
	details.add_child(notices)
	var copies := PackedStringArray()
	for path in LICENCES:
		copies.append(FileAccess.get_file_as_string(path))
	copies.append("Godot Engine\n" + Engine.get_license_text())
	var attributions := PackedStringArray()
	for component in Engine.get_copyright_info():
		attributions.append(component.name)
		for part: Dictionary in component.parts:
			attributions.append("%s (%s)" % [" · ".join(part.copyright),part.license])
	copies.append("\n".join(attributions))
	var licences := Engine.get_license_info()
	for name_: String in licences:
		copies.append(name_ + "\n" + licences[name_])
	var copy := _label(notices,"\n\n".join(copies),14)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(details,"Back to settings",_show_settings).grab_focus()

func _add_audio_controls(parent: VBoxContainer) -> Dictionary[String,HSlider]:
	var sliders: Dictionary[String,HSlider] = {}
	var section := VBoxContainer.new()
	section.name = "Audio"
	section.add_theme_constant_override("separation",0)
	parent.add_child(section)
	_label(section,"Audio",18)
	for key: String in AUDIO_LABELS:
		var row := HBoxContainer.new()
		row.name = key
		row.add_theme_constant_override("separation",8)
		section.add_child(row)
		var caption: String = AUDIO_LABELS[key]
		_label(row,caption,16).custom_minimum_size.x = 120
		var slider := HSlider.new()
		slider.name = "Slider"
		slider.accessibility_name = caption+" volume"
		slider.custom_minimum_size = Vector2(98,HUD.TOUCH_TARGET if OS.has_feature("mobile") else 42.0)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.max_value = 100.0
		slider.step = 1.0
		slider.value = audio_volumes[key]
		slider.add_theme_stylebox_override("slider",HUD._style(Color("8d7580"),Color.TRANSPARENT,4,0,3))
		slider.add_theme_stylebox_override("grabber_area",HUD._style(Color("d49279"),Color.TRANSPARENT,4,0,3))
		slider.add_theme_stylebox_override("grabber_area_highlight",HUD._style(Color("ecb697"),Color.TRANSPARENT,4,0,3))
		row.add_child(slider)
		var readout := _label(row,"%d%%" % int(slider.value),15)
		readout.custom_minimum_size.x = 42
		readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slider.value_changed.connect(func(value):
			readout.text = "%d%%" % int(value)
			_change_audio_volume(key,int(value)))
		sliders[key] = slider
	return sliders

func _load_audio_settings(settings: ConfigFile) -> void:
	var legacy = settings.get_value("audio","ambience",2)
	if legacy is int:
		audio_volumes.ambience_volume = [0,48,100][clampi(legacy,0,2)]
	for key: String in audio_volumes:
		var value = settings.get_value("audio",key,audio_volumes[key])
		if value is int:
			audio_volumes[key] = clampi(value,0,100)
	var previous = settings.get_value("audio","last_audible_ambience",100)
	if previous is int:
		last_audible_ambience = clampi(previous,1,100)
	if audio_volumes.ambience_volume > 0:
		last_audible_ambience = audio_volumes.ambience_volume

func _change_audio_volume(key: String, value: int) -> void:
	if audio_volumes[key] == value:
		return
	audio_volumes[key] = value
	if key == "ambience_volume" and value > 0:
		last_audible_ambience = value
	_apply_audio_volumes()
	_save_settings()

func _apply_audio_volumes() -> void:
	_apply_bus_volume(&"Master",audio_volumes.master_volume)
	_apply_bus_volume(Score.BUS,audio_volumes.music_volume)
	if town != null:
		town._set_ambience_volume(audio_volumes.ambience_volume)

func _apply_bus_volume(bus: StringName, percent: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(.0001,percent/100.0)))
	AudioServer.set_bus_mute(index,percent == 0)

func _set_fullscreen(enabled: bool) -> void:
	if not OS.has_feature("mobile") and DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display","fullscreen",get_window().mode == Window.MODE_FULLSCREEN)
	cfg.set_value("display","rotate_cameras",rotate_cameras)
	cfg.set_value("traffic","driving_side","left" if drive_on_left else "right")
	for key: String in audio_volumes:
		cfg.set_value("audio",key,audio_volumes[key])
	cfg.set_value("audio","last_audible_ambience",last_audible_ambience)
	if DirAccess.make_dir_recursive_absolute(save_root) != OK or cfg.save(save_root.path_join("settings.cfg")) != OK:
		var notice := status if town == null else (game_menu_status if is_instance_valid(game_menu) and game_menu.visible else town.hud.save_warning)
		notice.text = "Settings could not be saved."
		notice.show()

func _resume() -> void:
	var current := Save.selected(save_root)
	if current.exists and current.error.is_empty():
		var candidate := _open_town(current.folder,false,Save.city_name(current.folder))
		if guest_pass.full_game:
			_enter(candidate)
		else:
			_enter_studio_only(candidate,true)
	else:
		_refresh()

func _load_city(folder: String) -> void:
	if Save.activate(save_root,folder):
		var candidate := _open_town(folder,false,Save.city_name(folder))
		if guest_pass.full_game:
			_enter(candidate)
		else:
			_enter_studio_only(candidate,true)
	else:
		status.text = "This city could not be opened."
		status.show()

func _create_town() -> void:
	if not guest_pass.full_game:
		return
	var caption := name_field.text.strip_edges()
	if caption.is_empty():
		return
	var folder := Save.stage(save_root)
	if folder.is_empty():
		status.text = "Could not create a city save."
		status.show()
		return
	var candidate := _open_town(folder,true,caption)
	if candidate == null:
		Save.discard_stage(folder)
		return
	if not candidate.starter_ready or not candidate.quick_save() \
			or not Save.name_city(folder,caption) or not Save.activate(save_root,folder):
		candidate.free()
		Save.discard_stage(folder)
		status.text = "Could not save the new city. Try again."
		status.show()
		return
	_enter(candidate)
	stats.count("cities_created")

func _open_town(folder: String, new_town: bool, caption: String) -> Town:
	var recovery := Save.restore(folder)
	if recovery.error:
		status.text = "The last checkpoint could not be restored. Check that the save folder is writable and try again."
		status.show()
		return null
	var candidate: Town = TOWN_SCENE.instantiate()
	candidate.checkpoint_folder = folder
	candidate.checkpoint_sequence = recovery.sequence
	candidate.editor.path = folder.path_join("plots.cfg")
	candidate.home.path = folder.path_join("home.cfg")
	candidate.home.recycling.drive_on_left = drive_on_left
	candidate.wardrobe_save_path = folder.path_join("wardrobe.cfg")
	candidate.starting_new = new_town
	candidate.city_name = caption
	candidate.ambience_volume = audio_volumes.ambience_volume
	candidate.last_audible_ambience = last_audible_ambience
	candidate.ambience_changed.connect(func(volume): _change_audio_volume("ambience_volume",volume))
	add_child(candidate)
	if recovery.recovered:
		candidate.hud.save_warning.text = "Recovered last checkpoint"
		candidate.hud.save_warning.show()
	return candidate

func _enter(candidate: Town) -> void:
	if candidate == null:
		return
	town = candidate
	town.game_menu_requested.connect(_open_game_menu)
	town.capybara_created.connect(stats.count.bind("capybaras_created"))
	move_child(stats,-1) # Observe activity before a town or studio tool consumes the input.
	stats.enter(town,not studio_only)
	backdrop.hide()
	backdrop.queue_free()
	details = null
	if not coop_panel.visible:
		_restore_touch_input()

func _open_game_menu(message := "") -> void:
	if game_menu == null:
		game_menu = Window.new()
		game_menu.name = "GameMenu"
		game_menu.title = "Capybara City"
		game_menu.visible = false
		game_menu.transient = true
		game_menu.exclusive = true
		game_menu.unresizable = true
		game_menu.wrap_controls = true
		game_menu.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_PRIMARY_SCREEN
		game_menu.close_requested.connect(game_menu.hide)
		game_menu.window_input.connect(func(event):
			if event.is_action_pressed("ui_cancel"):
				game_menu.hide())
		game_menu.visibility_changed.connect(func():
			if not game_menu.visible and is_instance_valid(town):
				town.process_mode = Node.PROCESS_MODE_INHERIT
				_restore_touch_input())
		add_child(game_menu)
		var panel := PanelContainer.new()
		panel.theme = HUD._theme()
		panel.add_theme_stylebox_override("panel",HUD._style(Color("fff3dc"),Color("d3bd94"),16,20,16))
		game_menu.add_child(panel)
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation",6)
		panel.add_child(column)
		game_menu_status = _label(column,"",16)
		game_menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		game_menu_status.custom_minimum_size = Vector2(255,52)
		var resume := _button(column,"Keep playing",game_menu.hide)
		game_menu.about_to_popup.connect(resume.grab_focus)
		_button(column,"Quick save",func():
			var saved := coop_session.save_shared() if coop_session.active else town.quick_save()
			game_menu_status.text = "City saved." if saved else "Couldn't save. Check the save folder and try again."
			if saved and exit_without_saving != null:
				exit_without_saving.hide())
		_button(column,"Save and return to title",_save_and_return)
		if not OS.has_feature("mobile"):
			_button(column,"Save and exit to desktop",_exit_game)
			exit_without_saving = _button(column,"Exit to desktop without saving",_quit_game)
			exit_without_saving.hide()
		_button(column,"Play together",func():
			game_menu.hide()
			coop_panel.open_panel())
		game_audio_sliders = _add_audio_controls(column)
		game_menu.min_size = Vector2i(330,320)
	town._release_controls()
	if not coop_session.active:
		town.process_mode = Node.PROCESS_MODE_DISABLED
	_enable_touch_input()
	for key: String in game_audio_sliders:
		game_audio_sliders[key].value = audio_volumes[key]
	game_menu_status.text = message if not message.is_empty() else town.city_name
	if exit_without_saving != null:
		exit_without_saving.visible = not message.is_empty()
	stats.pause_activity()
	game_menu.popup_centered()

func _save_and_return() -> void:
	if not coop_session.role.is_empty():
		await coop_session.leave()
		if not is_instance_valid(town):
			return
	if not town.quick_save():
		game_menu_status.text = "Couldn't save. Fix the save problem and try again."
		return
	game_menu.hide()
	stats.leave()
	var finished := town
	town = null
	remove_child(finished)
	finished.queue_free()
	_show_menu()

func _exit_game() -> void:
	if not coop_session.role.is_empty():
		await coop_session.leave()
	if town != null and not town.quick_save():
		_open_game_menu("Couldn't save. Fix the save problem and try again.")
		return
	_quit_game()

func _quit_game(code := 0) -> void:
	if score == null:
		return
	stats.checkpoint()
	set_process(false)
	score.free()
	score = null
	# Let the mixer release the stopped streams before shutting down.
	await get_tree().create_timer(.1).timeout
	get_tree().quit(code)

func _input(event: InputEvent) -> void:
	if town == null and details != null and event.is_action_pressed("ui_cancel"):
		_refresh()
		get_viewport().set_input_as_handled()

func _restore_touch_input() -> void:
	if owns_touch_emulation:
		Input.emulate_mouse_from_touch = previous_touch_emulation
		owns_touch_emulation = false

func _enable_touch_input() -> void:
	if not owns_touch_emulation:
		previous_touch_emulation = Input.emulate_mouse_from_touch
		Input.emulate_mouse_from_touch = true
		owns_touch_emulation = true

func _exit_tree() -> void:
	_restore_touch_input()
	get_tree().auto_accept_quit = previous_auto_quit
