extends CanvasLayer

signal closed

const FOLDER := "user://postcards"
const MARKER_LAYER := 20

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
var pointer := -1
var touch_button: Button

func assemble(hud: CanvasLayer) -> void:
	layer = hud.layer+1
	var surface := Control.new()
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
	button(actions,"Open folder","Open postcards folder",open_folder)
	feedback = Label.new()
	feedback.text = "Drag to look around"
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(feedback)
	hide()

func button(parent: Container, text: String, description: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = text
	control.tooltip_text = description
	control.accessibility_name = description
	control.custom_minimum_size = Vector2(44,42)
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
	pointer = -1
	touch_button = null
	capturing = false
	active = true
	sunset_framed = false
	sunset_subtitle.hide()
	feedback.text = "Drag to look around"
	show()
	capture_button.grab_focus()
	frame()

func leave() -> void:
	if not active or capturing:
		return
	active = false
	camera.cull_mask = old_mask
	hide()
	closed.emit()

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
		if event.pressed and pointer == -1:
			pointer = event.index
			for child: Node in panel.find_children("*","Button",true,false):
				if child.get_global_rect().has_point(event.position):
					touch_button = child
					break
		elif not event.pressed and pointer == event.index:
			pointer = -1
			var pressed := touch_button
			touch_button = null
			if pressed != null and not event.canceled and pressed.get_global_rect().has_point(event.position):
				pressed.pressed.emit()
		return true
	if event is InputEventScreenDrag:
		if event.index == pointer and touch_button == null:
			orbit(event.relative)
		return true
	if event is InputEventMagnifyGesture and event.factor > 0:
		zoom(1.0/event.factor)
		return true
	return false

func capture() -> void:
	if capturing or not active:
		return
	if DisplayServer.get_name() == "headless":
		feedback.text = "A rendered game window is needed to save a postcard."
		return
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
	feedback.text = "Saved to Postcards" if error == OK else "Could not save the postcard"

func open_folder() -> void:
	if DirAccess.make_dir_recursive_absolute(FOLDER) == OK:
		OS.shell_open(ProjectSettings.globalize_path(FOLDER))
