extends Window

var session
var store
var status: Label
var invitation: LineEdit
var code_label: LineEdit
var address: LineEdit
var address_label: LineEdit
var host_button: Button
var join_button: Button
var accept_row: HBoxContainer
var cues: HBoxContainer
var leave_button: Button
var buy_button: Button
var restore_button: Button

func setup(owner_session, pass_store) -> void:
	session = owner_session
	store = pass_store
	title = "Play together"
	visible = false
	transient = true
	exclusive = true
	unresizable = true
	wrap_controls = true
	initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_PRIMARY_SCREEN
	close_requested.connect(hide)
	window_input.connect(func(event):
		if event.is_action_pressed("ui_cancel"):
			hide())
	var panel := PanelContainer.new()
	panel.theme = preload("res://scripts/town_hud.gd")._theme()
	panel.add_theme_stylebox_override("panel",preload("res://scripts/town_hud.gd")._style(Color("fff3dc"),Color("d3bd94"),16,18,14))
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",7)
	panel.add_child(column)
	status = Label.new()
	# Give the wrapping label a width before the first popup measures its height.
	status.custom_minimum_size.x = 310
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	code_label = LineEdit.new()
	code_label.editable = false
	code_label.accessibility_name = "Room invitation code"
	code_label.alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(code_label)
	address_label = LineEdit.new()
	address_label.editable = false
	address_label.accessibility_name = "Local address for direct connection"
	address_label.alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(address_label)
	for field in [code_label,address_label]:
		field.add_theme_color_override("font_uneditable_color",Color("594333"))
		field.add_theme_stylebox_override("read_only",preload("res://scripts/town_hud.gd")._style(
			Color("f8e8d0"),Color("d3bd94"),8,8,4))
	invitation = LineEdit.new()
	invitation.placeholder_text = "Eight-character invite code"
	invitation.accessibility_name = "Invitation code"
	invitation.max_length = 10
	column.add_child(invitation)
	address = LineEdit.new()
	address.placeholder_text = "Host address (optional)"
	address.accessibility_name = "Host address if network discovery is unavailable"
	column.add_child(address)
	address.text_submitted.connect(func(_text): _join())
	join_button = button(column,"Join a friend",_join)
	invitation.text_submitted.connect(func(_text): _join())
	host_button = button(column,"Invite a friend",session.host)
	accept_row = HBoxContainer.new()
	column.add_child(accept_row)
	button(accept_row,"Let friend join",session.admit.bind(true))
	button(accept_row,"Decline",session.admit.bind(false))
	cues = HBoxContainer.new()
	column.add_child(cues)
	for cue in ["Ready","Action","Cut"]:
		button(cues,cue,session.cue.bind(cue))
	leave_button = button(column,"Leave session",session.leave)
	buy_button = button(column,"Unlock Full Game",store.purchase)
	restore_button = button(column,"Restore purchases",store.restore)
	button(column,"Done",hide)
	store.updated.connect(refresh)
	session.changed.connect(refresh)
	store.problem.connect(session.tell)
	session.cue_received.connect(func(_cue): refresh())
	refresh()

func button(parent: Control, caption: String, callback: Callable) -> Button:
	var item := Button.new()
	item.text = caption
	item.custom_minimum_size.y = 48
	item.pressed.connect(callback)
	parent.add_child(item)
	return item

func _join() -> void:
	if store.apple:
		store.apple.call("prepare_multiplayer")
	session.join(invitation.text,address.text if address.visible else "")

func open_panel() -> void:
	if store.apple:
		store.apple.call("prepare_multiplayer")
	refresh()
	reset_size()
	popup_centered()
	if invitation.visible:
		invitation.grab_focus()

func refresh() -> void:
	if not is_instance_valid(status):
		return
	var idle: bool = session.role.is_empty()
	var in_town: bool = is_instance_valid(session.shell.town)
	invitation.visible = idle and not in_town
	address.visible = invitation.visible and store.relay_url == "lan://"
	join_button.visible = invitation.visible
	host_button.visible = idle and in_town and store.full_game
	buy_button.visible = not store.full_game and idle
	restore_button.visible = buy_button.visible and store.store == "apple"
	code_label.visible = not session.code.is_empty() and session.role == "host" and not session.admitted
	code_label.text = session.code.left(4)+" "+session.code.right(4) if code_label.visible else ""
	address_label.visible = code_label.visible and not session.host_address.is_empty()
	address_label.text = session.host_address
	accept_row.visible = session.approval_needed
	cues.visible = session.active
	leave_button.visible = not idle
	status.text = session.message
	if status.text.is_empty():
		if not in_town and store.relay_url == "lan://":
			status.text = "Enter your friend’s code while connected to the same network. If needed, enter the address shown under their code."
		else:
			status.text = "Join a friend's city to build, play and make movies together." if not in_town else "Invite one friend to build and film. Both receive the city and its saved movies, including shared voice takes."
	if session.approval_needed and not visible:
		reset_size()
		popup_centered()
	if visible:
		reset_size()
