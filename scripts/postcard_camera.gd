extends CanvasLayer

signal closed

const HUD = preload("res://scripts/town_hud.gd")
const FOLDER := "user://postcards"
const MARKER_LAYER := 20
const FILES_HINT := "Files → On My iPad → Capybara City → postcards"

var active := false
var capturing := false
var camera: Camera3D
var target := Vector3.ZERO
var angle := 0.0
var tilt := .14
var distance := 5.6
var old_mask := 0
var panel: PanelContainer
var feedback: Label
var sunset_framed := false
var sunset_subtitle: Label
var capture_button: Button
var surface: Control
var touch_layout := false
var files_app := OS.has_feature("ios")
var pointer := -1
var touch_button: Button
var button_start := Vector2.ZERO
var world_touches: Dictionary[int, Vector2] = {}

func assemble(hud: CanvasLayer) -> void:
	layer = hud.layer+1
	touch_layout = hud.touch_layout
	surface = Control.new()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.theme = hud.surface.theme
	panel = PanelContainer.new()
	surface.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -18
	panel.offset_bottom = -18
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	sunset_subtitle = Label.new()
	sunset_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sunset_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(sunset_subtitle)
	sunset_subtitle.hide()
	var adjust := HBoxContainer.new()
	adjust.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(adjust)
	button(adjust,"←", "Pan left",func(): pan(Vector2.LEFT))
	button(adjust,"→", "Pan right",func(): pan(Vector2.RIGHT))
	button(adjust,"↑", "Pan forward",func(): pan(Vector2.UP))
	button(adjust,"↓", "Pan back",func(): pan(Vector2.DOWN))
	button(adjust,"−", "Zoom out",func(): zoom(1.2))
	button(adjust,"+", "Zoom in",func(): zoom(1.0/1.2))
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(actions)
	button(actions,"Back","Back to town",leave)
	capture_button = button(actions,"Save postcard","Save postcard",capture)
	if not files_app:
		button(actions,"Open folder","Open postcards folder",open_folder)
	else:
		var location := Label.new()
		location.text = FILES_HINT
		location.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(location)
	feedback = Label.new()
	feedback.text = _gesture_hint()
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(feedback)
	hide()

func button(parent: Container, text: String, description: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = text
	control.tooltip_text = description
	control.accessibility_name = description
	control.custom_minimum_size = Vector2.ONE*HUD.TOUCH_TARGET if touch_layout else Vector2(44,42)
	parent.add_child(control)
	control.pressed.connect(action)
	return control

func enter(current: Camera3D, focus: Vector3, direction: float) -> void:
	camera = current
	old_mask = camera.cull_mask
	camera.set_cull_mask_value(MARKER_LAYER,false)
	target = focus
	angle = direction
	tilt = .14
	distance = 5.6
	release_input()
	capturing = false
	active = true
	sunset_framed = false
	sunset_subtitle.hide()
	feedback.text = _gesture_hint()
	if touch_layout:
		HUD.fit_touch_surface(surface)
	show()
	capture_button.grab_focus()
	frame()

func leave() -> void:
	if not active or capturing:
		return
	active = false
	release_input()
	camera.cull_mask = old_mask
	hide()
	closed.emit()

func _process(_delta: float) -> void:
	if active and touch_layout:
		HUD.fit_touch_surface(surface)

func release_input() -> void:
	pointer = -1
	touch_button = null
	world_touches.clear()

func _gesture_hint() -> String:
	return "Drag to look around · Pinch to zoom" if touch_layout else "Drag to look around"

func frame() -> void:
	var offset := Vector3(0,sin(tilt),cos(tilt)).rotated(Vector3.UP,angle)*distance
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	var eye := target+offset
	var floor_y := maxf(.42,target.y-.35)
	var lift := maxf(0.0,floor_y-eye.y)
	camera.look_at_from_position(eye+Vector3.UP*lift,target+Vector3.UP*lift)

func look_toward(direction: Vector3) -> void:
	angle = atan2(-direction.x,-direction.z)
	tilt = -clampf(asin(direction.normalized().y),-.15,.93)
	frame()

func frame_sunset(seat_center: Vector3, west: Vector3) -> void:
	# Look over their shoulders with room for the sun to drop beside them.
	target = seat_center + west*.48 + west.cross(Vector3.UP)*.39 + Vector3.UP*.87
	angle = atan2(-west.x,-west.z)+.43
	distance = 3.55
	tilt = -.085
	sunset_framed = true
	feedback.text = "Watching the sunset  ·  Drag to look around"
	frame()

func pan(direction: Vector2) -> void:
	target += Vector3(direction.x,0,direction.y).rotated(Vector3.UP,angle)*distance*.15
	frame()

func zoom(amount: float) -> void:
	distance = clampf(distance*amount,1.8,18.0)
	frame()

func orbit(movement: Vector2) -> void:
	angle = wrapf(angle-movement.x*.008,-PI,PI)
	tilt = clampf(tilt+movement.y*.006,-.93,1.20)
	frame()

func handle(event: InputEvent) -> bool:
	if not active:
		return false
	if capturing or event.device == InputEvent.DEVICE_ID_EMULATION:
		return true
	if event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_ESCAPE: leave()
			KEY_ENTER, KEY_KP_ENTER:
				if get_viewport().gui_get_focus_owner() != capture_button:
					return false
				capture()
			KEY_LEFT: pan(Vector2.LEFT)
			KEY_RIGHT: pan(Vector2.RIGHT)
			KEY_UP: pan(Vector2.UP)
			KEY_DOWN: pan(Vector2.DOWN)
			_: return false
		return true
	if event is InputEventMouseButton:
		if not world_touches.is_empty():
			return true
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and panel.get_global_rect().has_point(event.position):
				return false
			if event.pressed and pointer == -1:
				pointer = -2
			elif not event.pressed and pointer == -2:
				pointer = -1
				return true
		elif event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom(1.0/1.12)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom(1.12)
		return not panel.get_global_rect().has_point(event.position)
	if event is InputEventMouseMotion and pointer == -2:
		orbit(event.relative)
		return true
	if event is InputEventScreenTouch:
		if event.pressed:
			if panel.get_global_rect().has_point(event.position):
				if pointer == -1:
					for child: Button in panel.find_children("*","Button",true,false):
						if child.is_visible_in_tree() and not child.disabled and child.get_global_rect().has_point(event.position):
							touch_button = child
							pointer = event.index
							button_start = event.position
							break
			elif pointer != -2 and world_touches.size() < 2:
				world_touches[event.index] = event.position
		else:
			world_touches.erase(event.index)
			if pointer == event.index:
				pointer = -1
				var pressed := touch_button
				touch_button = null
				if pressed != null and not event.canceled and button_start.distance_to(event.position) <= 12.0 \
						and pressed.get_global_rect().has_point(event.position):
					pressed.pressed.emit()
		return true
	if event is InputEventScreenDrag:
		if event.index == pointer and button_start.distance_to(event.position) > 12.0:
			touch_button = null
		if world_touches.has(event.index):
			var previous := world_touches[event.index]
			world_touches[event.index] = event.position
			if world_touches.size() == 1:
				orbit(event.relative)
			else:
				for index in world_touches:
					if index == event.index:
						continue
					var old_gap := previous.distance_to(world_touches[index])
					var new_gap: float = event.position.distance_to(world_touches[index])
					if old_gap > 12.0 and new_gap > 12.0:
						zoom(old_gap/new_gap)
		return true
	if event is InputEventMagnifyGesture and event.factor > 0 and world_touches.is_empty() \
			and not panel.get_global_rect().has_point(event.position):
		zoom(1.0/event.factor)
		return true
	return false

func capture() -> void:
	if capturing or not active:
		return
	if DisplayServer.get_name() == "headless":
		feedback.text = "A rendered game window is needed to save a postcard."
		return
	release_input()
	capturing = true
	panel.hide()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var stamp := Time.get_datetime_string_from_system().replace(":","-")
	var filename := "Postcard %s-%03d.png" % [stamp,Time.get_ticks_msec()%1000]
	var error := DirAccess.make_dir_recursive_absolute(FOLDER)
	if error == OK and image != null and not image.is_empty():
		error = image.save_png(FOLDER.path_join(filename))
	else:
		error = ERR_CANT_CREATE
	panel.show()
	capturing = false
	feedback.text = "Postcard saved" if error == OK else "Could not save the postcard"

func open_folder() -> void:
	if DirAccess.make_dir_recursive_absolute(FOLDER) == OK:
		if OS.shell_open(ProjectSettings.globalize_path(FOLDER)) == OK:
			return
	feedback.text = "Could not open the postcards folder"
