extends CanvasLayer

const Session = preload("res://scripts/slime_session.gd")
var bench: Session
var footer := PanelContainer.new()
var actions := HBoxContainer.new()
var hint := Label.new()
var stage := Label.new()
var progress := ProgressBar.new()
var rack := GridContainer.new()
var signature := ""
var buttons: Dictionary = {}
var on_leave: Callable
var pressed_id := -2
var pressed_button: Button
var show_rack := false
var show_dyes := false

func _ready() -> void:
	layer = 16
	add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("303c40fa")
	style.border_width_top = 3
	style.border_color = Color("a3dace")
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	footer.add_theme_stylebox_override("panel",style)
	var stack := VBoxContainer.new()
	footer.add_child(stack)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation",16)
	stack.add_child(line)
	stage.add_theme_color_override("font_color",Color("b0e4d2"))
	stage.add_theme_font_size_override("font_size",16)
	line.add_child(stage)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",19)
	line.add_child(hint)
	progress.show_percentage = false
	progress.custom_minimum_size.y = 5
	stack.add_child(progress)
	rack.columns = 5
	rack.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(rack)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(actions)
	hide()

func button(row: Container, caption: String, value: Variant) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(88,56)
	var tile := StyleBoxFlat.new()
	tile.set_corner_radius_all(12)
	tile.content_margin_left = 14
	tile.content_margin_right = 14
	tile.bg_color = Color("45585c")
	if value is int: tile.bg_color = Color(Session.Model.COLORS[value]).darkened(.57)
	elif value in ["Keep","Activator","Clear"]: tile.bg_color = Color("34635c")
	elif value in ["Foam","PVA"]: tile.bg_color = Color("6b5069")
	if value in Session.Model.DYES:
		tile.bg_color = Color(Session.Model.SWATCHES[Session.Model.DYES.find(value)])
		var ink := Color("18212c") if tile.bg_color.get_luminance() > .21 else Color.WHITE
		for state in ["font_color","font_hover_color","font_pressed_color"]: b.add_theme_color_override(state,ink)
	var hover := tile.duplicate() as StyleBoxFlat
	hover.bg_color = tile.bg_color.lightened(.12)
	b.add_theme_stylebox_override("normal",tile)
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",hover)
	b.add_theme_font_size_override("font_size",16)
	b.focus_mode = Control.FOCUS_NONE
	row.add_child(b)
	buttons[b] = value

func update(s: Session) -> void:
	if not is_instance_valid(s):
		hide()
		bench = null
		signature = ""
		show_rack = false
		show_dyes = false
		reset_input()
		return
	bench = s
	show()
	stage.text = "YOUR SLIME" if s.at_home else ["GLUE","ACTIVATOR","MIX","DECORATE & PLAY","FINISH","FINISH"][s.step]
	hint.text = s.activity
	progress.visible = s.step <= Session.Step.STIR
	progress.value = 100*s.progress/(1.8 if s.step == Session.Step.STIR else 1.0)
	for b: Button in buttons:
		var cmd = buttons[b]
		if cmd is int:
			b.text = "%s  %d/10" % [Session.Model.NAMES[cmd],s.recipe.mix[cmd]]
		elif cmd in Session.Model.DYES:
			var n: int = s.recipe.get("dyes",[0,0,0,0,0,0])[Session.Model.DYES.find(cmd)]
			b.text = "%s  %d/10" % [cmd,n]
	var state := str([s.step,s.at_home,show_rack,show_dyes,s.recipe.foam])
	if state == signature: return
	signature = state
	for b: Button in buttons:
		b.get_parent().remove_child(b)
		b.queue_free()
	buttons.clear()
	if s.step == Session.Step.GLUE:
		button(actions,"Clear glue","Clear")
		button(actions,"PVA glue","PVA")
	if s.step == Session.Step.ACTIVATE: button(actions,"Activator","Activator")
	if s.step == Session.Step.PLAY and not s.at_home:
		if not s.recipe.foam: button(actions,"Foam","Foam")
		button(actions,"Close toppings" if show_rack else "Toppings","Rack")
		button(actions,"Close colours" if show_dyes else "Food colouring","Dyes")
		rack.columns = 3 if show_dyes else 5
		if show_dyes:
			for name_ in Session.Model.DYES: button(rack,name_,name_)
		if show_rack:
			for i in 10: button(rack,Session.Model.NAMES[i],i)
		button(actions,"Keep bucket","Keep")
		button(actions,"Bin slime","Bin")
	if s.step < Session.Step.PACK: button(actions,"Close bucket" if s.at_home else "Leave bench","Leave")
	rack.visible = (show_rack or show_dyes) and s.step == Session.Step.PLAY
	footer.reset_size()
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE,Control.PRESET_MODE_MINSIZE)

func reset_input() -> void:
	pressed_button = null
	pressed_id = -2
	if is_instance_valid(bench): bench.release()

func handle(event: InputEvent,camera: Camera3D) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			on_leave.call()
		return
	var touch := event is InputEventScreenTouch
	if touch or event is InputEventMouseButton:
		if not touch and event.button_index != MOUSE_BUTTON_LEFT: return
		var id: int = event.index if touch else -1
		if event.pressed and pressed_id == -2 and bench.finger == -2:
			for b: Button in buttons:
				if not b.is_visible_in_tree() or not b.get_global_rect().has_point(event.position): continue
				pressed_button = b
				pressed_id = id
				var command = buttons[b]
				if command in Session.Model.TOOLS: bench.start_tool(command)
				return
		elif not event.pressed and id == pressed_id:
			var b := pressed_button
			var command: Variant = buttons.get(b) if is_instance_valid(b) else null
			reset_input()
			if (touch and event.canceled) or not is_instance_valid(b) or not b.get_global_rect().has_point(event.position): return
			if command is int: bench.scoop(command)
			elif command in Session.Model.DYES: bench.add_dye(Session.Model.DYES.find(command))
			elif command == "Dyes":
				show_dyes = not show_dyes
				show_rack = false
			elif command == "Rack":
				show_rack = not show_rack
				show_dyes = false
			elif command == "Leave": on_leave.call()
			elif command in ["Keep","Bin"]: bench.pack(command == "Keep")
			return
	if pressed_id == -2: bench.handle(event,camera)
