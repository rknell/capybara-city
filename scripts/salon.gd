extends ColorRect

signal called(guest: Resident)
signal saved(paint: Image)
signal closed

enum Tool { POWDER, LIPSTICK, LINER, GLITTER, STENCILS, ERASER }

const Resident = preload("res://scripts/resident.gd")
const INKS := ["ed819b","c43c62","993a50","6945a7","318782","503039","b78c42"]
const INK_NAMES := ["Petal pink","Berry","Rosewood","Violet","Teal","Cocoa","Glitter"]
const GLITTER_INK := 6
const CUSTOM_INK := -1
const RECENT_COLOUR_LIMIT := 6
const TOOLS := ["Powder","Lipstick","Liner","Glitter","Stencils","Eraser"]
const RADII := [20.0, 10.0, 4.0, 18.0, 0.0, 15.0]
const STENCIL_SIZE := Vector2i(48,48)
const ROTATED_STENCIL_SIZE := Vector2i(68,68)
const ROTATION_STEP := 15
const STENCILS := [
	["Star", "M24 2 L31 16 46 18 35 29 38 45 24 37 10 45 13 29 2 18 17 16 Z"],
	["Heart", "M24 44 C19 39 3 29 3 16 C3 5 16 1 24 12 C32 1 45 5 45 16 C45 29 29 39 24 44 Z"],
	["Flower", "M24 10 C30 -4 45 4 39 18 C53 20 48 36 35 35 C37 48 22 52 17 39 "
		+ "C4 44 -3 29 8 23 C-1 12 13 2 24 10 Z M24 19 A5 5 0 1 0 24 29 A5 5 0 1 0 24 19 Z"],
	["Moon", "M35 4 A22 22 0 1 0 43 36 A19 19 0 0 1 35 4 Z"],
	["Impact lines", "M7 35 Q12 20 8 7 Q8 4 11 4 Q16 5 15 17 Q15 29 7 35 Z "
		+ "M15 39 Q26 25 28 10 Q29 7 32 8 Q36 10 32 19 Q26 34 15 39 Z "
		+ "M23 43 Q36 34 40 23 Q43 18 46 22 Q46 29 37 36 Q29 42 23 43 Z"],
	["Anger vein", "M8 3 Q13 15 3 17 L3 22 Q21 20 13 3 Z "
		+ "M35 3 Q27 20 45 22 L45 17 Q35 15 40 3 Z "
		+ "M3 26 Q21 28 13 45 H8 Q13 33 3 31 Z M45 26 Q27 28 35 45 H40 Q35 33 45 31 Z"],
	["Stress lines", "M8 5 H13 L12 31 Q10 35 8 31 Z M21 5 H27 L26 41 Q24 45 21 41 Z M35 5 H40 L39 27 Q37 31 35 27 Z"],
	["Blush hatching", "M12 13 Q16 10 17 14 L9 33 Q7 37 3 35 Z M25 12 Q29 9 30 13 L21 35 Q19 38 15 36 Z "
		+ "M38 13 Q42 10 44 14 L35 34 Q33 38 29 36 Z"],
	["Sweat drop", "M25 4 C23 13 11 24 11 33 C11 48 38 48 38 32 C38 23 31 13 25 4 Z "
		+ "M22 23 Q15 26 16 34 Q17 38 19 35 Q18 30 22 23 Z"],
	["Tear streaks", "M11 5 Q12 14 17 24 Q23 37 15 40 Q6 43 6 34 Q6 25 8 18 Z "
		+ "M32 13 Q33 21 39 30 Q46 43 37 45 Q27 48 28 37 Q28 28 32 13 Z"],
	["Flying tears", "M26 18 Q13 7 6 12 Q0 17 7 21 Q13 24 26 18 Z "
		+ "M41 25 Q30 20 25 27 Q21 33 28 34 Q33 34 41 25 Z "
		+ "M22 34 Q10 30 7 37 Q5 42 11 42 Q15 42 22 34 Z"],
	["Shock rays", "M20 4 Q24 1 28 4 L26 23 Q24 28 22 23 Z M5 15 Q6 11 10 12 L18 30 Q17 34 14 31 Z "
		+ "M38 12 Q42 11 43 15 L34 31 Q31 34 30 30 Z"],
	["Surprise", "M18 6 Q24 2 30 6 L28 29 Q24 34 20 29 Z M24 35 A5 5 0 1 0 24 45 A5 5 0 1 0 24 35 Z"],
	["Confusion", "M10 14 C10 1 38 0 38 14 Q38 21 30 25 Q27 27 27 31 H20 Q20 24 26 20 "
		+ "Q32 17 31 13 Q29 6 19 10 Q16 11 16 16 Z M24 35 A5 5 0 1 0 24 45 A5 5 0 1 0 24 35 Z"],
	["Dizzy spiral", "M23 3 C36 3 45 14 45 26 C45 37 36 45 25 45 C14 45 6 37 6 27 C6 17 14 10 23 10 "
		+ "C32 10 38 16 38 24 C38 32 32 37 25 37 C18 37 13 32 13 26 C13 19 19 15 25 16 "
		+ "C31 17 34 22 31 28 L27 25 Q29 21 24 21 Q18 21 18 26 Q18 32 25 32 "
		+ "C30 32 33 29 33 24 C33 19 29 15 23 15 C16 15 11 20 11 27 C11 35 17 40 25 40 C34 40 40 34 40 26 C40 16 33 8 23 8 Z"],
	["Dazed stars", "M10 8 L13 16 21 19 13 22 10 30 7 22 0 19 7 16 Z M34 3 L37 10 44 13 37 16 34 23 31 16 24 13 31 10 Z "
		+ "M14 34 Q29 39 43 27 L46 30 Q34 45 14 38 Z"],
	["Impact burst", "M24 2 L28 15 42 7 35 21 46 23 34 29 38 43 25 36 16 46 15 33 2 34 10 24 3 13 17 16 Z "
		+ "M23 16 L20 22 13 21 16 26 13 29 20 28 21 35 25 30 30 33 28 26 34 24 28 23 31 17 25 21 Z"],
	["Steam puff", "M7 35 Q3 29 9 24 Q7 17 16 15 Q17 7 25 9 Q31 9 34 15 Q43 14 44 23 Q45 31 38 32 "
		+ "Q34 39 27 35 Q20 40 15 34 L5 42 Z M13 29 L13 24 Q13 20 20 20 Q20 14 25 14 Q30 14 31 20 "
		+ "Q39 18 39 24 Q39 28 34 28 Q30 34 27 29 Q20 35 16 29 Z"],
	["Worry brow", "M5 28 Q16 13 24 15 Q28 16 29 21 Q35 22 43 31 Q35 30 26 26 Q23 25 22 21 Q17 20 5 28 Z"],
	["Squint crease", "M5 11 Q21 15 38 23 Q42 25 37 28 Q21 29 6 37 Q15 28 28 25 Q16 20 5 11 Z"],
	["Quivering mouth", "M3 26 Q7 15 15 23 Q19 28 23 22 Q29 16 35 23 Q40 27 45 20 Q43 36 34 29 Q29 24 26 29 "
		+ "Q20 35 14 30 Q8 24 3 26 Z"],
	["Cat mouth", "M3 18 Q11 32 24 20 Q37 32 45 18 Q42 37 24 28 Q6 37 3 18 Z"],
	["Sleep marks", "M4 28 H20 V32 L10 41 H21 V45 H3 V41 L13 32 H4 Z M25 4 H45 V9 L33 20 H46 V25 H24 V20 L37 9 H25 Z"],
	["Idea flash", "M28 2 L12 26 H22 L19 46 L38 19 H27 Z"],
]
const NO_POINTER := -2
const MOUSE_POINTER := -1

var hud
var panel: PanelContainer
var title: Label
var status: Label
var chooser
var call_button: Button
var workspace: HBoxContainer
var canvas: TextureRect
var viewport: SubViewport
var sample: Resident
var tool_buttons: Array[Button] = []
var stencil_options: VBoxContainer
var stencil_buttons: Array[Button] = []
var stencil_images: Array[Image] = []
var stencil_transform_buttons: Array[Button] = []
var active_stencil: Image
var stencil_texture: ImageTexture
var ink_buttons: Array[Button] = []
var custom_ink_button: Button
var colour_popup := PopupPanel.new()
var colour_picker := ColorPicker.new()
var apply_colour_button: Button
var recent_colour_row: HBoxContainer
var recent_colour_buttons: Array[Button] = []
var recent_colours: Array[String] = []
var clear_button: Button
var cancel_button: Button
var save_button: Button
var candidates: Array[Resident] = []
var chosen_guest: Resident
var paint: Image
var tool := Tool.POWDER
var stencil := 0
var stencil_angle := 0
var stencil_mirrored := false
var ink := 0
var ink_colour := Color(INKS[0])
var pointer := NO_POINTER
var touch_button: Button
var button_pointer := NO_POINTER
var last_point := Vector2.INF
var cursor := Vector2.INF

func assemble(town_hud) -> void:
	hud = town_hud
	hud.surface.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("38232990")
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = hud._panel(center,Control.PRESET_TOP_LEFT,Rect2())
	panel.custom_minimum_size.x = 430
	var body := VBoxContainer.new()
	panel.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	title = hud._label(header,"Makeup chair",24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_button = hud._button(header,"Cancel",func(): closed.emit())
	save_button = hud._button(header,"Save Makeup",func(): saved.emit(paint))
	status = hud._label(body,"",16)
	chooser = hud._resident_picker(body,"",_choose_guest)
	call_button = hud._button(body,"Call Capybara",func(): called.emit(chosen_guest))

	workspace = HBoxContainer.new()
	body.add_child(workspace)
	canvas = TextureRect.new()
	canvas.custom_minimum_size = Vector2(440,440)
	canvas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	canvas.stretch_mode = TextureRect.STRETCH_SCALE
	canvas.draw.connect(_draw_cursor)
	workspace.add_child(canvas)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(512,512)
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	canvas.add_child(viewport)
	canvas.texture = viewport.get_texture()
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("ead4cb")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fff4ea")
	environment.environment.ambient_light_energy = .7
	viewport.add_child(environment)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = Resident.MAKEUP_WIDTH
	viewport.add_child(lens)
	var aim := Vector3(0, Resident.MAKEUP_TOP_LEFT.y - lens.size*.5, 0)
	lens.look_at_from_position(aim + Vector3.BACK*3.0,aim)
	lens.current = true
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-32,24,0)
	lamp.light_energy = .7
	viewport.add_child(lamp)

	var palette := VBoxContainer.new()
	workspace.add_child(palette)
	hud._label(palette,"Tools",18)
	var tools := GridContainer.new()
	tools.columns = 3
	palette.add_child(tools)
	for index in TOOLS.size():
		var button: Button = hud._button(tools,TOOLS[index],func(): select_tool(index))
		button.custom_minimum_size = Vector2(100,68)
		button.add_theme_constant_override("icon_max_width",30 if index == Tool.STENCILS else 66)
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.toggle_mode = true
		tool_buttons.append(button)
	stencil_options = VBoxContainer.new()
	palette.add_child(stencil_options)
	var shapes := GridContainer.new()
	shapes.columns = 6
	stencil_options.add_child(shapes)
	for index in STENCILS.size():
		var button: Button = hud._button(shapes,"",func(): select_stencil(index))
		button.tooltip_text = STENCILS[index][0]
		button.accessibility_name = STENCILS[index][0]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width",26)
		stencil_buttons.append(button)
	stencil_images.resize(STENCILS.size())
	var transforms := HBoxContainer.new()
	stencil_options.add_child(transforms)
	for action: Array in [
		["↶ 15°","Rotate left",_rotate_stencil.bind(-ROTATION_STEP)],
		["↷ 15°","Rotate right",_rotate_stencil.bind(ROTATION_STEP)],
		["Flip ↔","Flip horizontally",_flip_stencil.bind(false)],
		["Flip ↕","Flip vertically",_flip_stencil.bind(true)],
	]:
		var button: Button = hud._button(transforms,action[0],action[2])
		button.tooltip_text = action[1]
		button.accessibility_name = action[1]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stencil_transform_buttons.append(button)
	hud._label(palette,"Colours",18)
	var colours := GridContainer.new()
	colours.columns = 3
	palette.add_child(colours)
	var finishes := HBoxContainer.new()
	palette.add_child(finishes)
	for index in INKS.size():
		var caption := "Glitter" if index == GLITTER_INK else ""
		var parent: Control = finishes if index == GLITTER_INK else colours
		var button: Button = hud._button(parent,caption,func(): select_ink(index))
		button.tooltip_text = INK_NAMES[index]
		button.accessibility_name = INK_NAMES[index]
		button.custom_minimum_size.x = 100
		button.toggle_mode = true
		button.icon = _swatch(Color(INKS[index]),index == GLITTER_INK)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if index == GLITTER_INK else HORIZONTAL_ALIGNMENT_CENTER
		ink_buttons.append(button)
	custom_ink_button = hud._button(finishes,"Custom & recent…",_open_colour_picker)
	custom_ink_button.toggle_mode = true
	custom_ink_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_assemble_colour_picker()
	clear_button = hud._button(palette,"Delete All",_delete_all)
	hide()

func _assemble_colour_picker() -> void:
	add_child(colour_popup)
	colour_popup.theme = hud.surface.theme
	colour_popup.visibility_changed.connect(func():
		Input.emulate_mouse_from_touch = colour_popup.visible)
	var layout := VBoxContainer.new()
	colour_popup.add_child(layout)
	hud._label(layout,"Custom makeup colour",18)
	colour_picker.edit_alpha = false
	colour_picker.edit_intensity = false
	colour_picker.sampler_visible = false
	colour_picker.set_modes_visible(false)
	colour_picker.set_presets_visible(false)
	layout.add_child(colour_picker)
	recent_colour_row = HBoxContainer.new()
	layout.add_child(recent_colour_row)
	hud._label(recent_colour_row,"Recent",16)
	for index in RECENT_COLOUR_LIMIT:
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(44,44)
		swatch.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		swatch.pressed.connect(func(): _use_custom_colour(Color(recent_colours[index])))
		recent_colour_row.add_child(swatch)
		recent_colour_buttons.append(swatch)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	layout.add_child(actions)
	hud.buttons.erase(hud._button(actions,"Cancel",colour_popup.hide))
	apply_colour_button = hud._button(actions,"Use colour",func(): _use_custom_colour(colour_picker.color))
	hud.buttons.erase(apply_colour_button)
	_refresh_recent_colours()

func _open_colour_picker() -> void:
	custom_ink_button.set_pressed_no_signal(ink == CUSTOM_INK)
	colour_picker.color = ink_colour
	release_input()
	colour_popup.popup_centered()

func _use_custom_colour(colour: Color) -> void:
	var hex := colour.to_html(false)
	recent_colours.erase(hex)
	recent_colours.push_front(hex)
	if recent_colours.size() > RECENT_COLOUR_LIMIT:
		recent_colours.resize(RECENT_COLOUR_LIMIT)
	_refresh_recent_colours()
	select_ink(CUSTOM_INK,Color(hex))
	colour_popup.hide()

func set_recent_colours(colours: Variant) -> void:
	recent_colours.clear()
	if colours is Array or colours is PackedStringArray:
		for value in colours:
			if value is String and Color.html_is_valid(value):
				var hex := Color(value).to_html(false)
				if hex not in recent_colours:
					recent_colours.append(hex)
					if recent_colours.size() == RECENT_COLOUR_LIMIT:
						break
	_refresh_recent_colours()

func _refresh_recent_colours() -> void:
	recent_colour_row.visible = not recent_colours.is_empty()
	for index in recent_colour_buttons.size():
		var button := recent_colour_buttons[index]
		button.visible = index < recent_colours.size()
		if button.visible:
			var hex := recent_colours[index]
			button.icon = _swatch(Color(hex))
			button.tooltip_text = "Recent colour #" + hex.to_upper()
			button.accessibility_name = button.tooltip_text

static func _swatch(colour: Color, glitter := false) -> ImageTexture:
	var swatch := Image.create_empty(26,20,false,Image.FORMAT_RGBA8)
	swatch.fill(colour)
	if glitter:
		_glitter(swatch,Vector2(swatch.get_size())/2,20.0,colour)
	return ImageTexture.create_from_image(swatch)

func open(guests: Array[Resident], preferred: Resident) -> void:
	candidates = guests
	chosen_guest = preferred if preferred in candidates else candidates.front()
	title.text = "Makeup chair"
	status.text = "Choose a capybara to call to the salon chair."
	workspace.hide()
	save_button.hide()
	cancel_button.show()
	chooser.show()
	call_button.show()
	show()
	_choose_guest(chosen_guest)
	hud.reset_picker(chooser)

func _choose_guest(guest: Resident) -> void:
	chosen_guest = guest
	call_button.text = "Call " + guest.resident_name
	var entries: Array[Dictionary] = []
	for candidate in candidates:
		entries.append(hud.picker_entry(candidate))
	hud.show_picker(chooser,entries,guest)

func waiting(guest: Resident) -> void:
	status.text = "Waiting for %s at the salon chair…" % guest.resident_name
	chooser.hide()
	call_button.hide()

func start(guest: Resident) -> void:
	title.text = "Makeup for " + guest.resident_name
	paint = guest.makeup_image.duplicate() if guest.makeup_image != null else Image.create_empty(
		Resident.MAKEUP_SIZE,Resident.MAKEUP_SIZE,false,Image.FORMAT_RGBA8)
	if guest.makeup_image == null and guest.has_blush:
		for side: float in [-1.0,1.0]:
			var point := (guest.blush_center(side)-Resident.MAKEUP_TOP_LEFT)*Vector2(1,-1)
			_dab(paint,point*Resident.MAKEUP_SIZE/Resident.MAKEUP_WIDTH,Vector2(21,13),Color("ed758b"),.60)
	sample = Resident.new()
	viewport.add_child(sample)
	sample.assemble(guest.resident_name,guest.coat_color,"",Vector2i.ZERO,guest.is_child)
	sample.set_fur_pattern(guest.fur_pattern,guest.fur_accents)
	sample.visual.scale = Vector3.ONE
	# Align the authored face coordinates with the orthographic paint canvas.
	sample.head_space.global_transform = Transform3D.IDENTITY
	sample.set_expression(guest.expression)
	sample.set_makeup(paint)
	tool = Tool.POWDER
	stencil = 0
	stencil_angle = 0
	stencil_mirrored = false
	select_ink(0)
	workspace.show()
	cancel_button.hide()
	save_button.show()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func stop() -> void:
	colour_popup.hide()
	hide()
	if sample != null:
		sample.free()
		sample = null
	paint = null
	release_input()

func release_input() -> void:
	touch_button = null
	button_pointer = NO_POINTER
	pointer = NO_POINTER
	last_point = Vector2.INF
	cursor = Vector2.INF
	canvas.queue_redraw()

func select_tool(index: Tool) -> void:
	tool = index
	for i in tool_buttons.size():
		tool_buttons[i].set_pressed_no_signal(i == tool)
	stencil_options.visible = tool == Tool.STENCILS
	status.text = "Choose a stencil and colour, then click or tap the face to stamp it." if tool == Tool.STENCILS else (
		"Drag on the face to paint. Save Makeup keeps your changes.")
	canvas.queue_redraw()

func select_ink(index: int, custom_colour := Color.WHITE) -> void:
	ink = index
	ink_colour = custom_colour if ink == CUSTOM_INK else Color(INKS[ink])
	custom_ink_button.set_pressed_no_signal(ink == CUSTOM_INK)
	custom_ink_button.icon = _swatch(ink_colour) if ink == CUSTOM_INK else null
	var sparkle := _stencil_sparkle(STENCIL_SIZE)
	for i in ink_buttons.size():
		ink_buttons[i].set_pressed_no_signal(i == ink)
	for i in stencil_buttons.size():
		stencil_images[i] = _render_stencil(i,STENCIL_SIZE,sparkle)
		stencil_buttons[i].icon = ImageTexture.create_from_image(stencil_images[i])
	select_stencil(stencil)
	for i in tool_buttons.size():
		if i == Tool.STENCILS:
			continue
		var preview := Image.create_empty(66,30,false,Image.FORMAT_RGBA8)
		for x in range(14,54,2):
			var r: float = RADII[i]*.53
			var at := Vector2(x,15+4*sin(x*.105))
			if i == Tool.ERASER:
				_dab(preview,at,Vector2.ONE*r,Color("d2a89a"),.9)
				_dab(preview,at,Vector2.ONE*maxf(1,r-2),Color("fff4e6"),.95)
			else:
				_paint_dab(preview,at,r,ink_colour,i,.50 if i == Tool.POWDER else .94)
		tool_buttons[i].icon = ImageTexture.create_from_image(preview)
	select_tool(Tool.POWDER if tool == Tool.ERASER else tool)

func select_stencil(index: int) -> void:
	stencil = index
	for i in stencil_buttons.size():
		stencil_buttons[i].set_pressed_no_signal(i == stencil)
	_update_stencil()

func _rotate_stencil(degrees: int) -> void:
	stencil_angle = posmod(stencil_angle+degrees,360)
	_update_stencil()

func _flip_stencil(vertical: bool) -> void:
	# Reverse the angle so the reflection follows the canvas axes.
	stencil_angle = posmod((180 if vertical else 0)-stencil_angle,360)
	stencil_mirrored = not stencil_mirrored
	_update_stencil()

func _update_stencil() -> void:
	if stencil_angle == 0 and not stencil_mirrored:
		active_stencil = stencil_images[stencil]
		stencil_texture = stencil_buttons[stencil].icon
	else:
		var transform := "translate(24 24) rotate(%d) scale(%d 1) translate(-24 -24)" % [
			stencil_angle,-1 if stencil_mirrored else 1]
		active_stencil = _render_stencil(stencil,ROTATED_STENCIL_SIZE,
			_stencil_sparkle(ROTATED_STENCIL_SIZE),transform)
		stencil_texture = ImageTexture.create_from_image(active_stencil)
	tool_buttons[Tool.STENCILS].icon = stencil_texture
	canvas.queue_redraw()

func _stencil_sparkle(size: Vector2i) -> Image:
	if ink != GLITTER_INK:
		return null
	var sparkle := Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBA8)
	sparkle.fill(ink_colour)
	_glitter(sparkle,Vector2(size)/2,float(size.x),ink_colour)
	return sparkle

func _render_stencil(index: int, size: Vector2i, sparkle: Image, transform := "") -> Image:
	var shape := Image.new()
	var origin := (STENCIL_SIZE-size)/2
	shape.load_svg_from_string(('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d %d %d %d">'
		+ '<g transform="%s"><path fill="#%s" fill-rule="evenodd" d="%s"/></g></svg>') % [
			size.x,size.y,origin.x,origin.y,size.x,size.y,transform,ink_colour.to_html(false),STENCILS[index][1]])
	if sparkle != null:
		for y in size.y:
			for x in size.x:
				var alpha := shape.get_pixel(x,y).a
				if alpha > 0.0:
					shape.set_pixel(x,y,Color(sparkle.get_pixel(x,y),alpha))
	return shape

func _delete_all() -> void:
	paint.fill(Color.TRANSPARENT)
	_update_paint()

func _update_paint() -> void:
	sample.set_makeup(paint)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw_cursor() -> void:
	if not cursor.is_finite():
		return
	if tool == Tool.STENCILS:
		var texels := Vector2(active_stencil.get_size())
		var size := texels * canvas.size / Resident.MAKEUP_SIZE
		var preview := Rect2(cursor-size/2,size)
		var area := preview.intersection(Rect2(Vector2.ZERO,canvas.size))
		var scale_to_texels := texels/size
		var source := Rect2((area.position-preview.position)*scale_to_texels,area.size*scale_to_texels)
		canvas.draw_texture_rect_region(stencil_texture,area,source,Color(1,1,1,.6))
		return
	var radius: float = RADII[tool]*canvas.size.x/Resident.MAKEUP_SIZE
	canvas.draw_arc(cursor,radius+1.0,0,TAU,36,Color("503039"),2,true)
	canvas.draw_arc(cursor,radius,0,TAU,36,Color("fff5e9"),1,true)

func _stroke(at: Vector2, drawing: bool, pressed := false) -> void:
	var local := canvas.get_global_transform_with_canvas().affine_inverse() * at
	cursor = local if Rect2(Vector2.ZERO,canvas.size).has_point(local) else Vector2.INF
	canvas.queue_redraw()
	if not drawing or not cursor.is_finite():
		last_point = Vector2.INF
		return
	var point := cursor / canvas.size * Resident.MAKEUP_SIZE
	if tool == Tool.STENCILS:
		if pressed:
			var size := active_stencil.get_size()
			paint.blend_rect(active_stencil,Rect2i(Vector2i.ZERO,size),Vector2i(point)-size/2)
			_update_paint()
		return
	if not last_point.is_finite():
		last_point = point
	var radius: float = RADII[tool]
	var steps := maxi(1,ceili(last_point.distance_to(point)/(radius*.35)))
	for step in range(1,steps+1):
		var at_step := last_point.lerp(point,float(step)/steps)
		_paint_dab(paint,at_step,radius,ink_colour,tool,.48 if tool == Tool.POWDER else 1.0)
	last_point = point
	_update_paint()

func _paint_dab(image: Image, at: Vector2, radius: float, colour: Color, brush: Tool, strength: float) -> void:
	if brush != Tool.GLITTER:
		_dab(image,at,Vector2.ONE*radius,colour,strength,brush == Tool.ERASER)
	if brush == Tool.GLITTER or (ink == GLITTER_INK and brush != Tool.ERASER):
		_glitter(image,at,radius,colour)

static func _glitter(image: Image, at: Vector2, radius: float, colour: Color) -> void:
	const SPACING := 8
	# Anchor each fleck to the canvas so overlapping dabs don't fill the gaps.
	var first := Vector2i(((at-Vector2.ONE*radius)/SPACING).floor())
	var last := Vector2i(((at+Vector2.ONE*radius)/SPACING).floor())
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var cell := Vector2i(x,y)
			var seed := hash(cell)
			var fleck := Vector2(cell*SPACING) + Vector2(1.5+seed%6,1.5+(seed>>8)%6)
			var strength := 1.0-smoothstep(radius*.62,radius,at.distance_to(fleck))
			if strength <= 0.0:
				continue
			var shine := float((seed>>16)%5)/4.0
			var tint := colour.darkened(.26).lerp(Color.WHITE,shine*.91)
			_dab(image,fleck,Vector2.ONE*(1.35+shine),tint,strength)
			if shine == 1.0:
				_dab(image,fleck,Vector2(1.0,3.8),tint,strength)
				_dab(image,fleck,Vector2(3.4,1.0),tint,strength)

static func _dab(image: Image, at: Vector2, radii: Vector2, colour: Color, strength: float, erase := false) -> void:
	var bounds := Rect2i(Vector2i((at-radii).floor()),Vector2i((radii*2).ceil())+Vector2i.ONE)
	bounds = bounds.intersection(Rect2i(Vector2i.ZERO,image.get_size()))
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var distance := ((Vector2(x+.5,y+.5)-at)/radii).length()
			if distance >= 1.0:
				continue
			var alpha := strength*(1.0-smoothstep(.52,1.0,distance))
			var previous := image.get_pixel(x,y)
			if erase:
				previous.a = minf(previous.a,1.0-alpha)
				image.set_pixel(x,y,previous)
			else:
				var dab := Color(colour,alpha)
				var difference := Vector3(previous.r-colour.r,previous.g-colour.g,previous.b-colour.b)
				if difference.length_squared() < 0.00005:
					dab.a = maxf(previous.a,alpha)
				elif previous.a > 0.0:
					dab = previous.blend(dab)
				image.set_pixel(x,y,dab)

func handle_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		closed.emit()
		return true
	if event is InputEventScreenTouch:
		if (event.pressed and workspace.visible and pointer == NO_POINTER and button_pointer == NO_POINTER
			and canvas.get_global_rect().has_point(event.position)):
			pointer = event.index
			_stroke(event.position,true,true)
		elif event.pressed and button_pointer == NO_POINTER and pointer == NO_POINTER:
			touch_button = hud.button_at(event.position,panel)
			if touch_button != null:
				button_pointer = event.index
		elif not event.pressed and event.index == pointer:
			release_input()
		elif not event.pressed and event.index == button_pointer:
			var button := touch_button
			touch_button = null
			button_pointer = NO_POINTER
			if not event.canceled and hud.button_at(event.position,panel) == button:
				button.pressed.emit()
		return true
	if event is InputEventScreenDrag:
		if event.index == pointer:
			_stroke(event.position,true)
		elif event.index == button_pointer and hud.button_at(event.position,panel) != touch_button:
			touch_button = null
			button_pointer = NO_POINTER
		return true
	if workspace.visible and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and pointer == NO_POINTER and canvas.get_global_rect().has_point(event.position):
			pointer = MOUSE_POINTER
			_stroke(event.position,true,true)
			return true
		if not event.pressed and pointer == MOUSE_POINTER:
			pointer = NO_POINTER
			_stroke(event.position,false)
			return true
	if workspace.visible and event is InputEventMouseMotion:
		_stroke(event.position,pointer == MOUSE_POINTER)
	return false
