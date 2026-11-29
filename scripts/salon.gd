extends ColorRect

signal called(guest: Resident)
signal saved(paint: Image)
signal closed

const Resident = preload("res://scripts/resident.gd")
const INKS := ["ed819b","c43c62","993a50","6945a7","318782","503039"]
const INK_NAMES := ["Petal pink","Berry","Rosewood","Violet","Teal","Cocoa"]
const TOOLS := ["Powder","Lipstick","Liner","Eraser"]
const RADII := [20.0, 10.0, 4.0, 15.0]
const NO_POINTER := -2
const MOUSE_POINTER := -1

var hud
var panel: PanelContainer
var title: Label
var status: Label
var chooser: HBoxContainer
var guest_name: Label
var call_button: Button
var workspace: HBoxContainer
var canvas: TextureRect
var viewport: SubViewport
var sample: Resident
var tool_buttons: Array[Button] = []
var ink_buttons: Array[Button] = []
var clear_button: Button
var cancel_button: Button
var save_button: Button
var candidates: Array[Resident] = []
var guest_index := 0
var paint: Image
var tool := 0
var ink := 0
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
	chooser = HBoxContainer.new()
	body.add_child(chooser)
	hud._button(chooser,"‹",func(): choose(-1)).tooltip_text = "Previous capybara"
	guest_name = hud._label(chooser,"",18)
	guest_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guest_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._button(chooser,"›",func(): choose(1)).tooltip_text = "Next capybara"
	call_button = hud._button(body,"Call Capybara",func(): called.emit(candidates[guest_index]))

	workspace = HBoxContainer.new()
	body.add_child(workspace)
	canvas = TextureRect.new()
	canvas.custom_minimum_size = Vector2(440,440)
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
	tools.columns = 2
	palette.add_child(tools)
	for index in TOOLS.size():
		var button: Button = hud._button(tools,TOOLS[index],func(): select_tool(index))
		button.custom_minimum_size = Vector2(112,76)
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.toggle_mode = true
		tool_buttons.append(button)
	hud._label(palette,"Colours",18)
	var colours := GridContainer.new()
	colours.columns = 3
	palette.add_child(colours)
	for index in INKS.size():
		var button: Button = hud._button(colours,"",func(): select_ink(index))
		button.tooltip_text = INK_NAMES[index]
		button.custom_minimum_size.x = 72
		button.toggle_mode = true
		var swatch := Image.create_empty(26,20,false,Image.FORMAT_RGBA8)
		swatch.fill(Color(INKS[index]))
		button.icon = ImageTexture.create_from_image(swatch)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ink_buttons.append(button)
	clear_button = hud._button(palette,"Delete All",_delete_all)
	hide()

func open(guests: Array[Resident], preferred: Resident) -> void:
	candidates = guests
	guest_index = maxi(0,candidates.find(preferred))
	title.text = "Makeup chair"
	status.text = "Choose a capybara to call to the salon chair."
	workspace.hide()
	save_button.hide()
	cancel_button.show()
	chooser.show()
	call_button.show()
	choose(0)
	show()

func choose(step: int) -> void:
	guest_index = posmod(guest_index+step,candidates.size())
	guest_name.text = candidates[guest_index].resident_name

func waiting(guest: Resident) -> void:
	status.text = "Waiting for %s at the salon chair…" % guest.resident_name
	chooser.hide()
	call_button.hide()

func start(guest: Resident) -> void:
	title.text = "Makeup for " + guest.resident_name
	status.text = "Drag on the face to paint. Save Makeup keeps your changes."
	paint = guest.makeup_image.duplicate() if guest.makeup_image != null else Image.create_empty(
		Resident.MAKEUP_SIZE,Resident.MAKEUP_SIZE,false,Image.FORMAT_RGBA8)
	if guest.makeup_image == null and guest.has_blush:
		for side: float in [-1.0,1.0]:
			var point := (guest.blush_center(side)-Resident.MAKEUP_TOP_LEFT)*Vector2(1,-1)
			_dab(paint,point*Resident.MAKEUP_SIZE/Resident.MAKEUP_WIDTH,Vector2(21,13),Color("ed758b"),.60)
	sample = Resident.new()
	viewport.add_child(sample)
	sample.assemble(guest.resident_name,guest.coat_color,"",Vector2i.ZERO,guest.is_child)
	sample.visual.scale = Vector3.ONE
	sample.head_joint.scale = Vector3.ONE
	sample.set_expression(guest.expression)
	sample.set_makeup(paint)
	ink = 0
	select_tool(0)
	workspace.show()
	cancel_button.hide()
	save_button.show()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func stop() -> void:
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

func select_tool(index: int) -> void:
	tool = index
	for i in tool_buttons.size():
		tool_buttons[i].set_pressed_no_signal(i == tool)
		var preview := Image.create_empty(66,30,false,Image.FORMAT_RGBA8)
		for x in range(14,54,2):
			var r: float = RADII[i]*.53
			var at := Vector2(x,15+4*sin(x*.105))
			if i == 3:
				_dab(preview,at,Vector2.ONE*r,Color("d2a89a"),.9)
				_dab(preview,at,Vector2.ONE*maxf(1,r-2),Color("fff4e6"),.95)
			else:
				_dab(preview,at,Vector2.ONE*r,Color(INKS[ink]),.50 if i == 0 else .94)
		tool_buttons[i].icon = ImageTexture.create_from_image(preview)
	for i in ink_buttons.size():
		ink_buttons[i].set_pressed_no_signal(i == ink)
	canvas.queue_redraw()

func select_ink(index: int) -> void:
	ink = index
	select_tool(0 if tool == 3 else tool)

func _delete_all() -> void:
	paint.fill(Color.TRANSPARENT)
	_update_paint()

func _update_paint() -> void:
	sample.set_makeup(paint)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw_cursor() -> void:
	if cursor.is_finite():
		var radius: float = RADII[tool]*canvas.size.x/Resident.MAKEUP_SIZE
		canvas.draw_arc(cursor,radius+1.0,0,TAU,36,Color("503039"),2,true)
		canvas.draw_arc(cursor,radius,0,TAU,36,Color("fff5e9"),1,true)

func _stroke(at: Vector2, drawing: bool) -> void:
	var local := canvas.get_global_transform_with_canvas().affine_inverse() * at
	cursor = local if Rect2(Vector2.ZERO,canvas.size).has_point(local) else Vector2.INF
	canvas.queue_redraw()
	if not drawing or not cursor.is_finite():
		last_point = Vector2.INF
		return
	var point := cursor / canvas.size * Resident.MAKEUP_SIZE
	if not last_point.is_finite():
		last_point = point
	var radius: float = RADII[tool]
	var steps := maxi(1,ceili(last_point.distance_to(point)/(radius*.35)))
	for step in range(1,steps+1):
		_dab(paint,last_point.lerp(point,float(step)/steps),Vector2.ONE*radius,
			Color(INKS[ink]),.48 if tool == 0 else 1.0,tool == 3)
	last_point = point
	_update_paint()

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
			_stroke(event.position,true)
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
			_stroke(event.position,true)
			return true
		if not event.pressed and pointer == MOUSE_POINTER:
			pointer = NO_POINTER
			_stroke(event.position,false)
			return true
	if workspace.visible and event is InputEventMouseMotion:
		_stroke(event.position,pointer == MOUSE_POINTER)
	return false
