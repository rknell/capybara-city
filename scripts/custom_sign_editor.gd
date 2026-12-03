extends ColorRect

signal submitted(design: Dictionary, duplicate: bool)

const Signs = preload("res://scripts/sign_art.gd")
const Salon = preload("res://scripts/salon.gd")
const STICKER_ATLAS = preload("res://assets/plot/sign-editor/capybara-stickers.png")
const STICKER_NAMES := [
	"Orange capybara","Watermelon snack","Bubble tea","Chef",
	"Gardener","Bookworm","Painter","Bubble bath",
	"Frog hat","Royal capybara","Nap time","Flower crown",
	"Skateboarder","Big heart","Umbrella","Balloons",
	"Pool float","Doctor","Raincoat","Stargazer",
]
const STICKER_CELL := 80
const STICKER_SIZE := Vector2i(68,68)
const NO_POINTER := -2
const MOUSE_POINTER := -1
const INKS := {"Ink":"49312f","Berry":"a53352","Gold":"ae680c","Leaf":"397047","Blue":"345f96"}
const CHALK_COLOURS := {"White":Signs.CHALK,"Rose":Color("ffaac0"),"Lemon":Color("ffe28d"),
	"Mint":Color("a6e8c0"),"Sky":Color("a3d9ff"),"Peach":Color("ffba90")}
const CHALK_WIDTHS := {"Fine":1.6,"Medium":3.5,"Broad":7.0}
enum { PENCIL, FILL, SPRAY, ERASER, TEXT, STICKER }
const TOOL_NAMES := ["Pencil","Fill","Spray Paint","Eraser","Text","Stickers"]
const TOOL_HINTS := [
	"Draw with the selected colour.","Tap an area to fill it with the selected colour.",
	"Drag or hold to spray the selected colour.","Erase paint and stickers back to the paper.",
	"Select text on the canvas and drag it to move.","Choose a sticker, then tap the canvas to place it.",
]

var hud
var panel: PanelContainer
var title: Label
var caption: LineEdit
var canvas: TextureRect
var status: Label
var ink_panel: GridContainer
var chalk_panel: GridContainer
var width_panel: HBoxContainer
var clear_button: Button
var undo_button: Button
var text_panel: VBoxContainer
var sticker_panel: GridContainer
var add_text: Button
var remove_text: Button
var tool_buttons: Array[Button] = []
var font_buttons: Array[Button] = []
var letters: Array[Label] = []
var text_layers := []
var selected_text := -1
var text_drag_offset := Vector2.ZERO
var paint: Image
var texture: ImageTexture
var ink := Signs.CAPTION_COLOR
var png := PackedByteArray()
var paint_changed := false
var tool := PENCIL
var sticker := 0
var stickers: Array[Image] = []
var pointer := NO_POINTER
var control_pointer := NO_POINTER
var touch_button: Button
var last_point := Vector2.INF
var spray_timer := 0.0
var spray_random := RandomNumberGenerator.new()
var chalk_board := false
var chalk_radius: float = CHALK_WIDTHS.Medium
var chalk_history: Array[Dictionary] = []
var moved_text := false

func assemble(town_hud) -> void:
	hud = town_hud
	hud.surface.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("38232990")
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = hud._panel(center,Control.PRESET_TOP_LEFT,Rect2())
	var body := VBoxContainer.new()
	panel.add_child(body)
	title = hud._label(body,"",24)

	var tools := HBoxContainer.new()
	body.add_child(tools)
	var tool_group := ButtonGroup.new()
	for index in TOOL_NAMES.size():
		var button: Button = hud._button(tools,TOOL_NAMES[index],func(): _select_tool(index))
		button.toggle_mode = true
		button.button_group = tool_group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tool_buttons.append(button)

	var workspace := HBoxContainer.new()
	body.add_child(workspace)
	var drawing_area := CenterContainer.new()
	drawing_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workspace.add_child(drawing_area)
	canvas = TextureRect.new()
	canvas.custom_minimum_size = Signs.ART_SIZE
	canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	canvas.stretch_mode = TextureRect.STRETCH_SCALE
	canvas.clip_contents = true
	canvas.draw.connect(_draw_selection)
	drawing_area.add_child(canvas)

	var sidebar := VBoxContainer.new()
	sidebar.custom_minimum_size = Vector2(326,300)
	workspace.add_child(sidebar)
	ink_panel = _assemble_palette(sidebar,INKS)
	chalk_panel = _assemble_palette(sidebar,CHALK_COLOURS)
	width_panel = HBoxContainer.new()
	sidebar.add_child(width_panel)
	var widths := ButtonGroup.new()
	for width_name: String in CHALK_WIDTHS:
		var button: Button = hud._button(width_panel,width_name,func(): chalk_radius = CHALK_WIDTHS[width_name])
		button.toggle_mode = true
		button.button_group = widths
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_assemble_text(sidebar)
	_assemble_stickers(sidebar)

	status = hud._label(body,"",16)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	body.add_child(actions)
	undo_button = hud._button(actions,"Undo",_undo_chalk)
	clear_button = hud._button(actions,"Clear paint & stickers",_clear_drawing)
	hud._button(actions,"Cancel",close)
	hud._button(actions,"Duplicate",func(): _submit(true))
	hud._button(actions,"Save",func(): _submit(false))
	set_process(false)
	hide()

func _assemble_palette(sidebar: Control, colours: Dictionary) -> GridContainer:
	var palette := GridContainer.new()
	palette.columns = 2
	sidebar.add_child(palette)
	var group := ButtonGroup.new()
	for color_name: String in colours:
		var color_value := Color(colours[color_name])
		var button: Button = hud._button(palette,color_name,func(): ink = color_value)
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var swatch := Image.create_empty(12,12,false,Image.FORMAT_RGBA8)
		swatch.fill(color_value)
		button.icon = ImageTexture.create_from_image(swatch)
	return palette

func _assemble_text(sidebar: Control) -> void:
	text_panel = VBoxContainer.new()
	sidebar.add_child(text_panel)
	caption = LineEdit.new()
	caption.placeholder_text = "Type your message"
	caption.accessibility_name = "Sign message"
	caption.max_length = Signs.CAPTION_LIMIT
	text_panel.add_child(caption)
	caption.text_changed.connect(_update_caption)

	var fonts := GridContainer.new()
	fonts.columns = 2
	text_panel.add_child(fonts)
	var font_group := ButtonGroup.new()
	for index in Signs.FONT_NAMES.size():
		var button: Button = hud._button(fonts,Signs.FONT_NAMES[index],func(): _change_text("font",index))
		button.add_theme_font_override("font",Signs.text_font(index))
		button.toggle_mode = true
		button.button_group = font_group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		font_buttons.append(button)
	var transforms := GridContainer.new()
	transforms.columns = 2
	text_panel.add_child(transforms)
	for action: Array in [["Smaller","size",-4],["Larger","size",4],["Rotate left","angle",-15],["Rotate right","angle",15]]:
		var button: Button = hud._button(transforms,action[0],_transform_text.bind(action[1],action[2]))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var edits := HBoxContainer.new()
	text_panel.add_child(edits)
	add_text = hud._button(edits,"Add text",_add_text)
	remove_text = hud._button(edits,"Remove text",_remove_text)

func _assemble_stickers(sidebar: Control) -> void:
	sticker_panel = GridContainer.new()
	sticker_panel.columns = 5
	sidebar.add_child(sticker_panel)
	var group := ButtonGroup.new()
	var atlas: Image = STICKER_ATLAS.get_image()
	for index in STICKER_NAMES.size():
		var region := Rect2i(index%4*STICKER_CELL,index/4*STICKER_CELL,STICKER_CELL,STICKER_CELL)
		var stamp := atlas.get_region(region)
		stamp.resize(STICKER_SIZE.x,STICKER_SIZE.y,Image.INTERPOLATE_LANCZOS)
		stickers.append(stamp)
		var icon := AtlasTexture.new()
		icon.atlas = STICKER_ATLAS
		icon.region = Rect2(region)
		icon.filter_clip = true
		var button: Button = hud._button(sticker_panel,"",func(): sticker = index)
		button.custom_minimum_size = Vector2(46,46)
		button.icon = icon
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width",38)
		button.tooltip_text = STICKER_NAMES[index]
		button.accessibility_name = STICKER_NAMES[index]
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(index == 0)

func open(item: Array) -> void:
	var design: Dictionary = item[2] if item.size() > 2 else Signs.default_design(item[0])
	chalk_board = item[0] in Signs.CHALK_BOARDS
	chalk_history.clear()
	undo_button.disabled = true
	undo_button.visible = chalk_board
	clear_button.text = "Wipe board" if chalk_board else "Clear paint & stickers"
	tool_buttons[PENCIL].text = "Chalk" if chalk_board else TOOL_NAMES[PENCIL]
	for index in [FILL,SPRAY,STICKER]:
		tool_buttons[index].visible = not chalk_board
	title.text = item[0]
	text_layers = Signs.text_layers(design)
	selected_text = text_layers.size()-1
	_rebuild_letters()
	png = design.get("paint",PackedByteArray())
	paint = Signs.paint_image(png,Signs.SLATE if chalk_board else Signs.PAPER)
	texture = ImageTexture.create_from_image(paint)
	canvas.texture = texture
	paint_changed = false
	ink = Signs.CHALK if chalk_board else Signs.CAPTION_COLOR
	var palette := chalk_panel if chalk_board else ink_panel
	for button: Button in palette.get_children():
		button.set_pressed_no_signal(button.get_index() == 0)
	chalk_radius = CHALK_WIDTHS.Medium
	for button: Button in width_panel.get_children():
		button.set_pressed_no_signal(button.text == "Medium")
	sticker = 0
	for button: Button in sticker_panel.get_children():
		button.set_pressed_no_signal(button.get_index() == 0)
	tool = PENCIL
	_select_tool(PENCIL)
	show()

func close() -> void:
	hide()
	chalk_history.clear()
	release_input()

func release_input() -> void:
	pointer = NO_POINTER
	control_pointer = NO_POINTER
	touch_button = null
	last_point = Vector2.INF
	set_process(false)

func _select_tool(index: int) -> void:
	if tool == TEXT:
		_update_caption(caption.text)
	tool = index
	for button in tool_buttons:
		button.set_pressed_no_signal(button.get_index() == index)
	ink_panel.visible = not chalk_board and tool in [PENCIL,FILL,SPRAY]
	chalk_panel.visible = chalk_board and tool == PENCIL
	width_panel.visible = chalk_board and tool in [PENCIL,ERASER]
	text_panel.visible = tool == TEXT
	sticker_panel.visible = tool == STICKER
	status.text = TOOL_HINTS[index]
	if chalk_board and tool == PENCIL:
		status.text = "Draw on the slate with your mouse or finger."
	elif chalk_board and tool == ERASER:
		status.text = "Rub away chalk with your mouse or finger."
	if tool == TEXT and text_layers.is_empty():
		_add_text()
	_select_text(selected_text)

func _add_text() -> void:
	if text_layers.size() == Signs.TEXT_LIMIT:
		return
	_update_caption(caption.text)
	if selected_text >= 0 and text_layers[selected_text].text.is_empty():
		caption.grab_focus()
		return
	var center := Vector2(Signs.ART_SIZE.x*.5, Signs.ART_SIZE.y*.25)
	if selected_text >= 0:
		var previous := letters[selected_text]
		center.y = previous.position.y+previous.pivot_offset.y+Signs.text_extents(previous.size,previous.rotation).y+24.0
	var layer := {"text":"","font":0,"size":32,"angle":0,"center":center}
	layer.center = Signs.fit_text(layer).center
	_remember_chalk_edit()
	text_layers.append(layer)
	_rebuild_letters()
	_select_text(text_layers.size()-1)
	caption.grab_focus()

func _remove_text() -> void:
	if selected_text < 0:
		return
	_remember_chalk_edit()
	text_layers.remove_at(selected_text)
	_rebuild_letters()
	_select_text(mini(selected_text,text_layers.size()-1))

func _select_text(index: int) -> void:
	selected_text = index
	caption.editable = index >= 0
	remove_text.disabled = index < 0
	add_text.disabled = text_layers.size() == Signs.TEXT_LIMIT
	caption.text = text_layers[index].text if index >= 0 else ""
	for button in font_buttons:
		button.set_pressed_no_signal(index >= 0 and button.get_index() == text_layers[index].font)
	canvas.queue_redraw()

func _rebuild_letters() -> void:
	for label in letters:
		label.queue_free()
		label.hide()
	letters.clear()
	for index in text_layers.size():
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color",Signs.CHALK if chalk_board else Signs.CAPTION_COLOR)
		label.add_theme_color_override("font_outline_color",Signs.SLATE if chalk_board else Signs.PAPER)
		label.add_theme_constant_override("outline_size",2 if chalk_board else 5)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(label)
		letters.append(label)
		_refresh_letter(index)

func _refresh_letter(index: int) -> void:
	var layer: Dictionary = text_layers[index]
	var fitted := Signs.fit_text(layer)
	var label := letters[index]
	label.text = layer.text
	label.add_theme_font_override("font",Signs.text_font(layer.font))
	label.add_theme_font_size_override("font_size",fitted.size)
	label.size = fitted.bounds
	label.pivot_offset = label.size*.5
	label.position = fitted.center-label.pivot_offset
	label.rotation = deg_to_rad(layer.angle)
	canvas.queue_redraw()

func _draw_selection() -> void:
	canvas.draw_rect(Rect2(Vector2(.5,.5),canvas.size-Vector2.ONE),Color("c5a88e"),false,1.0)
	if tool != TEXT or selected_text < 0:
		return
	var label := letters[selected_text]
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2.ZERO,Vector2(label.size.x,0),label.size,Vector2(0,label.size.y),Vector2.ZERO]:
		corners.append(label.position+label.pivot_offset+(corner-label.pivot_offset).rotated(label.rotation))
	canvas.draw_polyline(corners,Color("64858e"),1.5,true)

func _update_caption(message: String) -> void:
	_change_text("text",message)

func _change_text(property: String, value: Variant) -> void:
	if selected_text >= 0:
		if text_layers[selected_text][property] != value or text_layers[selected_text].text != caption.text:
			_remember_chalk_edit()
		if property != "text":
			text_layers[selected_text].text = caption.text
		text_layers[selected_text][property] = value
		if property == "font":
			for button in font_buttons:
				button.set_pressed_no_signal(button.get_index() == value)
		_refresh_letter(selected_text)

func _transform_text(property: String, step: int) -> void:
	if selected_text < 0:
		return
	var value: int = text_layers[selected_text][property]+step
	_change_text(property,clampi(value,4,Signs.MAX_TEXT_SIZE) if property == "size" else wrapi(value,-180,180))

func _clear_drawing() -> void:
	if chalk_board:
		_remember_chalk_edit(true)
		text_layers.clear()
		_rebuild_letters()
		_select_text(-1)
	png = PackedByteArray()
	paint_changed = false
	paint.fill(Signs.SLATE if chalk_board else Signs.PAPER)
	texture.update(paint)

func _remember_chalk_edit(changes_paint := false) -> void:
	if not chalk_board:
		return
	if chalk_history.size() == 16:
		chalk_history.pop_front()
	chalk_history.append({"paint":paint,"png":png,"changed":paint_changed,
		"layers":text_layers.duplicate(true),"selection":selected_text})
	# Lettering edits can share the same raster until the next chalk stroke.
	if changes_paint:
		paint = paint.duplicate()
	undo_button.disabled = false

func _undo_chalk() -> void:
	if chalk_history.is_empty():
		return
	var previous: Dictionary = chalk_history.pop_back()
	paint = previous.paint
	png = previous.png
	paint_changed = previous.changed
	texture.update(paint)
	text_layers = previous.layers
	_rebuild_letters()
	_select_text(previous.selection)
	undo_button.disabled = chalk_history.is_empty()

func _submit(duplicate: bool) -> void:
	if tool == TEXT:
		_update_caption(caption.text)
	if paint_changed:
		png = paint.save_png_to_buffer()
		paint_changed = false
	var saved_layers := []
	for layer: Dictionary in text_layers:
		var message: String = layer.text.strip_edges()
		if not message.is_empty():
			var saved_layer := layer.duplicate()
			saved_layer.text = message
			saved_layers.append(saved_layer)
	submitted.emit({"text_layers":saved_layers,"paint":png},duplicate)

func _canvas_point(at: Vector2) -> Vector2:
	return canvas.get_global_transform_with_canvas().affine_inverse()*at

func _start_canvas(at: Vector2) -> void:
	var point := _canvas_point(at)
	if tool in [PENCIL,ERASER]:
		_remember_chalk_edit(true)
	match tool:
		TEXT:
			_update_caption(caption.text)
			for index in range(letters.size()-1,-1,-1):
				var label := letters[index]
				var center := label.position+label.pivot_offset
				var local := (point-center).rotated(-label.rotation)
				if Rect2(-label.pivot_offset,label.size).has_point(local):
					_select_text(index)
					text_drag_offset = center-point
					last_point = point
					moved_text = false
					break
		STICKER:
			var stamp := stickers[sticker]
			paint.blend_rect(stamp,Rect2i(Vector2i.ZERO,STICKER_SIZE),Vector2i(point)-STICKER_SIZE/2)
			_update_paint()
		FILL:
			_fill(Vector2i(point))
		_:
			_stroke(point)
			if tool == SPRAY:
				spray_timer = 0.0
				set_process(true)

func _move_canvas(at: Vector2) -> void:
	var point := _canvas_point(at)
	if tool == TEXT and last_point.is_finite():
		var layer: Dictionary = text_layers[selected_text]
		if not moved_text and point != last_point:
			_remember_chalk_edit()
			moved_text = true
		layer.center = point+text_drag_offset
		layer.center = Signs.fit_text(layer).center
		_refresh_letter(selected_text)
	elif tool in [PENCIL,SPRAY,ERASER]:
		_stroke(point)

func _stroke(point: Vector2) -> void:
	if not Rect2(Vector2.ZERO,Vector2(Signs.ART_SIZE)).has_point(point):
		last_point = Vector2.INF
		return
	var from := last_point if last_point.is_finite() else point
	var radius := 11.0 if tool == ERASER else 3.0
	if chalk_board:
		radius = chalk_radius*2.0 if tool == ERASER else chalk_radius
	var spacing := 6.0 if tool == SPRAY else radius*.4
	var steps := maxi(1,ceili(from.distance_to(point)/spacing))
	for step in range(1,steps+1):
		var sample := from.lerp(point,float(step)/steps)
		if tool == SPRAY:
			_spray(sample)
		elif chalk_board and tool == PENCIL:
			_chalk_dab(sample,radius)
		else:
			var background := Signs.SLATE if chalk_board else Signs.PAPER
			Salon._dab(paint,sample,Vector2.ONE*radius,background if tool == ERASER else ink,1.0)
	last_point = point
	_update_paint()

func _chalk_dab(at: Vector2, radius: float) -> void:
	var bounds := Rect2i(Vector2i((at-Vector2.ONE*radius).floor()),Vector2i.ONE*(ceili(radius*2)+1))
	bounds = bounds.intersection(Rect2i(Vector2i.ZERO,paint.get_size()))
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var coverage := clampf(radius-Vector2(x+.5,y+.5).distance_to(at),0.0,1.0)
			# Anchor the slate grain to the pixels so overlapping dabs retain their texture.
			var grain := hash(Vector2i(x,y)) % 251
			if coverage > 0.0 and grain > 12:
				var dust := Signs.SLATE.lerp(ink,.52+.48*grain/250.0)
				paint.set_pixel(x,y,paint.get_pixel(x,y).lerp(dust,coverage))

func _process(delta: float) -> void:
	if not last_point.is_finite():
		return
	spray_timer += delta
	if spray_timer >= .05:
		spray_timer = 0.0
		_spray(last_point)
		_update_paint()

func _spray(at: Vector2) -> void:
	for drop in 18:
		var radius := sqrt(spray_random.randf())*15.0
		var point := at+Vector2.from_angle(spray_random.randf_range(0.0,TAU))*radius
		Salon._dab(paint,point,Vector2.ONE*spray_random.randf_range(.8,1.65),ink,.72)

func _fill(start: Vector2i) -> void:
	var target := paint.get_pixelv(start)
	if target.to_rgba32() == ink.to_rgba32():
		return
	var bounds := Rect2i(Vector2i.ZERO,Signs.ART_SIZE)
	var pending: Array[Vector2i] = [start]
	paint.set_pixelv(start,ink)
	while not pending.is_empty():
		var point: Vector2i = pending.pop_back()
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = point+offset
			if bounds.has_point(next) and paint.get_pixelv(next) == target:
				paint.set_pixelv(next,ink)
				pending.append(next)
	_update_paint()

func _update_paint() -> void:
	paint_changed = true
	texture.update(paint)

func handle_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close()
		return true
	if event is InputEventScreenTouch:
		if event.pressed and pointer == NO_POINTER and control_pointer == NO_POINTER:
			if canvas.get_global_rect().has_point(event.position):
				pointer = event.index
				_start_canvas(event.position)
			elif caption.is_visible_in_tree() and caption.editable and caption.get_global_rect().has_point(event.position):
				hud.focus_touch_field(caption)
			else:
				touch_button = hud.button_at(event.position,panel)
				if touch_button != null:
					control_pointer = event.index
		elif not event.pressed and event.index == pointer:
			release_input()
		elif not event.pressed and event.index == control_pointer:
			var button := touch_button
			release_input()
			if not event.canceled and hud.button_at(event.position,panel) == button:
				if button.toggle_mode:
					button.button_pressed = true
				button.pressed.emit()
		return true
	if event is InputEventScreenDrag:
		if event.index == pointer:
			_move_canvas(event.position)
		elif event.index == control_pointer and hud.button_at(event.position,panel) != touch_button:
			release_input()
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and pointer == NO_POINTER and canvas.get_global_rect().has_point(event.position):
			pointer = MOUSE_POINTER
			_start_canvas(event.position)
			return true
		if not event.pressed and pointer == MOUSE_POINTER:
			release_input()
			return true
	if event is InputEventMouseMotion and pointer == MOUSE_POINTER:
		_move_canvas(event.position)
		return true
	return false
