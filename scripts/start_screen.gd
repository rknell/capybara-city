extends Control

const Town = preload("res://scripts/town.gd")
const TOWN_SCENE = preload("res://scenes/town.tscn")
const Save = preload("res://scripts/town_save.gd")
const HUD = preload("res://scripts/town_hud.gd")
const Art = preload("res://scripts/toy_art.gd")
const RESTART_FOR_UPDATE := 42 # Exit code read by the Windows launcher.

var save_root := "user://"
var town: Town
var backdrop: ColorRect
var resume_button: Button
var new_button: Button
var keep_button: Button
var replace_button: Button
var actions: VBoxContainer
var confirmation: VBoxContainer
var status: Label
var pending := {}
var previous_touch_emulation := false
var owns_touch_emulation := false

func _ready() -> void:
	previous_touch_emulation = Input.emulate_mouse_from_touch
	Input.emulate_mouse_from_touch = true
	owns_touch_emulation = true

	backdrop = ColorRect.new()
	backdrop.color = Color("e7edcd")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu := CenterContainer.new()
	backdrop.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.theme = HUD._theme()

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",HUD._style(Color("fff3dc"),Color("d3bd94"),24,24,22))
	menu.add_child(card)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation",24)
	card.add_child(layout)
	_add_preview(layout)

	var content := VBoxContainer.new()
	content.custom_minimum_size.x = 318
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation",12)
	layout.add_child(content)
	_label(content,"Capybara City",41)

	actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	content.add_child(actions)
	resume_button = _button(actions,"Resume",_resume)
	new_button = _button(actions,"New Town",_request_new)

	confirmation = VBoxContainer.new()
	confirmation.add_theme_constant_override("separation",8)
	content.add_child(confirmation)
	_label(confirmation,"Replace your current town?",22)
	_label(confirmation,"New Town starts Willow Lane over with a furnished cottage, a little garden, and three capybaras.",16)
	keep_button = _button(confirmation,"Keep current town",_cancel)
	replace_button = _button(confirmation,"Replace with New Town",_confirm_new)
	status = _label(content,"",16)
	_refresh()
	_watch_for_update()

func _watch_for_update() -> void:
	var ready_file := OS.get_environment("CAPYBARA_UPDATE_READY_FILE")
	if ready_file.is_empty():
		return
	while not FileAccess.file_exists(ready_file):
		await get_tree().create_timer(1.0).timeout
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
	if town != null and not town.home.save_state():
		dialog.dialog_text = "Your town could not be saved. You can keep playing."
		dialog.get_ok_button().hide()
		dialog.get_cancel_button().grab_focus()
		return
	get_tree().quit(RESTART_FOR_UPDATE)

func _label(parent: Control, caption: String, size: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size",size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _button(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 51
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _add_preview(parent: Control) -> void:
	var frame := SubViewportContainer.new()
	frame.custom_minimum_size = Vector2(350,312)
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)
	var preview := SubViewport.new()
	preview.own_world_3d = true
	preview.transparent_bg = true
	preview.render_target_update_mode = SubViewport.UPDATE_ONCE
	frame.add_child(preview)
	var world := Node3D.new()
	preview.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-54,-28,0)
	light.light_energy = .85
	world.add_child(light)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fff4dc")
	environment.environment.ambient_light_energy = .64
	world.add_child(environment)
	Art.disc(world,Vector3(0,-.17,0),Vector3(4.28,.31,3.20),"a5b87e")
	for index in Town.RESIDENTS.size():
		var data: Array = Town.RESIDENTS[index]
		var resident := Town.Resident.new()
		world.add_child(resident)
		resident.assemble(data[0],data[1],data[2],data[3],false)
		resident.position = [Vector3(-1.08,0,-.20),Vector3(1.03,0,-.18),Vector3(0,0,.49)][index]
		resident.visual.rotation.y = [.29,-.29,.06][index]
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.3
	world.add_child(camera)
	camera.look_at_from_position(Vector3(.18,3.45,7),Vector3(0,.68,0))

func _refresh(message := "") -> void:
	pending.clear()
	var current := Save.selected(save_root)
	actions.show()
	confirmation.hide()
	resume_button.visible = current.exists
	resume_button.disabled = not current.error.is_empty()
	status.text = message if not message.is_empty() else current.error
	status.visible = not status.text.is_empty()
	if resume_button.visible and not resume_button.disabled:
		resume_button.grab_focus()
	else:
		new_button.grab_focus()

func _resume() -> void:
	var current := Save.selected(save_root)
	if not current.exists or not current.error.is_empty():
		_refresh()
		return
	_enter(_open_town(current.folder,false))

func _request_new() -> void:
	var current := Save.selected(save_root)
	if not current.exists:
		_create_town(current)
		return
	pending = current
	actions.hide()
	status.hide()
	confirmation.show()
	keep_button.grab_focus()

func _cancel() -> void:
	_refresh()

func _confirm_new() -> void:
	if not pending.is_empty():
		_create_town(pending)

func _create_town(expected: Dictionary) -> void:
	if expected != Save.selected(save_root):
		_refresh("The current town changed. Choose New Town again to review the replacement.")
		return
	var folder := Save.stage(save_root)
	if folder.is_empty():
		_refresh("Could not create a new town. Your current town is still selected.")
		return
	var candidate := _open_town(folder,true)
	if not candidate.starter_ready or expected != Save.selected(save_root) or not Save.activate(save_root,folder):
		candidate.free()
		Save.discard_stage(folder)
		_refresh("Could not save the new town. Your current town has been kept.")
		return
	_enter(candidate)

func _open_town(folder: String, new_town: bool) -> Town:
	var candidate: Town = TOWN_SCENE.instantiate()
	candidate.editor.path = folder.path_join("plots.cfg")
	candidate.home.path = folder.path_join("home.cfg")
	candidate.wardrobe_save_path = folder.path_join("wardrobe.cfg")
	candidate.starting_new = new_town
	add_child(candidate)
	return candidate

func _enter(candidate: Town) -> void:
	town = candidate
	backdrop.hide()
	backdrop.queue_free()
	_restore_touch_input()

func _input(event: InputEvent) -> void:
	if town == null and not pending.is_empty() and event.is_action_pressed("ui_cancel"):
		_cancel()
		get_viewport().set_input_as_handled()

func _restore_touch_input() -> void:
	if owns_touch_emulation:
		Input.emulate_mouse_from_touch = previous_touch_emulation
		owns_touch_emulation = false

func _exit_tree() -> void:
	_restore_touch_input()
