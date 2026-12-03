extends ColorRect

const Facilities = preload("res://scripts/facilities.gd")
const ClawScene = preload("res://scripts/arcade_claw.gd")
const MandarinRoll = preload("res://scripts/mandarin_roll.gd")
const Plush = preload("res://scripts/arcade_plush.gd")
const SIZE := Vector2(560,352)
const PADDLE := 37.0
const BALL := 6.0
const GOAL := 5
const INK := Color("f7eedf")
const TEAL := Color("8ee6d1")
const ROSE := Color("f7a6b7")
const GOLD := Color("f9d183")
const CLAW_START := Vector2(280,176)
const LIFT_TIME := .65
const EARLY_SLIP_TIME := .38
const EARLY_SLIP_DEPTH := 1.0-EARLY_SLIP_TIME/LIFT_TIME
const NEAR_MISS_CHANCE := .25
const DIRECTIONS := {
	KEY_W:"left_up",KEY_S:"left_down",KEY_UP:"up",KEY_DOWN:"down",KEY_LEFT:"left",
	KEY_RIGHT:"right",KEY_A:"left",KEY_D:"right",
}

enum ClawStage { AIM, LOWER, LIFT, SLIP, DELIVER, CHUTE, RETURN, WON }
enum Grip { SLIP, NEAR_MISS, HOLD }

signal pong_finished(points: int)
signal cabinet_closed

var network_invite: Callable
var network_side := 0 # 1 simulates the ball, 2 plays the visiting paddle.
var remote_axis := 0.0
signal claw_won(kind: int)
signal mandarin_finished(points: int)

var board := Control.new()
var title := Label.new()
var status := Label.new()
var controls := HBoxContainer.new()
var invite_button: Button
var mode_button: Button
var again_button: Button
var drop_button: Button
var left_controls: HBoxContainer
var right_controls: HBoxContainer
var buttons: Array[Button] = []
var held := {}
var fingers := {}
var claw := false
var claw_view: ClawScene
var claw_rng := RandomNumberGenerator.new()
var grip_result := Grip.SLIP
var return_from := Vector2.ZERO
var roll: MandarinRoll
var two_players := false
var finished := false

var paddles := Vector2.ZERO
var ball := Vector2.ZERO
var velocity := Vector2.ZERO
var score := Vector2i.ZERO
var returns := 0
var serve_in := 0.0

var aim := Vector2.ZERO
var head := Vector2.ZERO
var stage := ClawStage.AIM
var elapsed := 0.0
var attempts := 0
var caught := -1
var touch_layout := false
var board_finger := -1

func assemble(surface: Control) -> void:
	color = Color("181329cf")
	surface.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cabinet := PanelContainer.new()
	var trim := StyleBoxFlat.new()
	trim.bg_color = Color("38284d")
	trim.border_color = Color("8e709e")
	trim.set_border_width_all(2)
	trim.set_corner_radius_all(18)
	trim.content_margin_left = 20
	trim.content_margin_right = 20
	trim.content_margin_top = 12
	trim.content_margin_bottom = 14
	cabinet.add_theme_stylebox_override("panel",trim)
	center.add_child(cabinet)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",8)
	cabinet.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color",INK)
	title.add_theme_font_size_override("font_size",29)
	header.add_child(title)
	add_button(header,"Back to town",close)
	content.add_child(board)
	board.custom_minimum_size = SIZE
	board.clip_contents = true
	board.draw.connect(draw_board)
	board.gui_input.connect(board_input)
	content.add_child(status)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color",INK)
	content.add_child(controls)
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation",9)
	left_controls = HBoxContainer.new()
	controls.add_child(left_controls)
	hold_button(left_controls,"▲","left_up")
	hold_button(left_controls,"▼","left_down")
	mode_button = add_button(controls,"2 players",toggle_mode)
	invite_button = add_button(controls,"Invite friend",func():
		if network_invite.is_valid(): network_invite.call())
	invite_button.hide()
	again_button = add_button(controls,"New game",reset)
	right_controls = HBoxContainer.new()
	controls.add_child(right_controls)
	hold_button(right_controls,"◀","left")
	hold_button(right_controls,"▲","up")
	hold_button(right_controls,"▼","down")
	hold_button(right_controls,"▶","right")
	drop_button = add_button(controls,"Drop claw",drop)
	hide()

func add_button(row: HBoxContainer, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	var target_size: float = preload("res://scripts/town_hud.gd").TOUCH_TARGET
	button.custom_minimum_size = Vector2.ONE*target_size if touch_layout else Vector2(44,42)
	button.pressed.connect(action)
	row.add_child(button)
	buttons.append(button)
	return button

func hold_button(row: HBoxContainer, label: String, direction: String) -> void:
	var button := add_button(row,label,func(): pass)
	button.set_meta("direction",direction)
	button.tooltip_text = direction.replace("_"," ").capitalize()
	button.accessibility_name = button.tooltip_text
	button.button_down.connect(func(): held[button] = direction)
	button.button_up.connect(func(): held.erase(button))

func open(fixture: String) -> void:
	claw = fixture == "Claw machine"
	roll = MandarinRoll.new() if fixture == Facilities.MANDARIN_ROLL else null
	if claw and claw_view == null:
		claw_view = ClawScene.new()
		claw_view.assemble(board)
	if claw_view != null:
		claw_view.visible = claw
		claw_view.viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if claw else SubViewport.UPDATE_DISABLED
	two_players = false
	title.text = "Plush Claw" if claw else (Facilities.MANDARIN_ROLL if roll != null else "Pong")
	mode_button.visible = not claw and roll == null
	invite_button.visible = mode_button.visible and network_invite.is_valid()
	left_controls.visible = mode_button.visible
	drop_button.visible = claw or roll != null
	drop_button.text = "Drop claw" if claw else "Roll"
	reset(false)
	get_parent().move_child(self,-1)
	show()

func close() -> void:
	if visible:
		cabinet_closed.emit()
	release_input()
	if claw_view != null:
		claw_view.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	hide()

func release_input() -> void:
	fingers.clear()
	held.clear()
	board_finger = -1

func toggle_mode() -> void:
	two_players = not two_players
	reset()

func reset(insert_coin := true) -> void:
	if claw and insert_coin and not finished:
		return
	release_input()
	finished = false
	if roll != null:
		roll = MandarinRoll.new()
		status.text = "Aim left or right  ·  Time the power meter and roll"
	elif claw:
		finished = not insert_coin
		attempts = Plush.TRIES if insert_coin else 0
		stage = ClawStage.AIM
		caught = -1
		aim = CLAW_START
		head = aim
		status.text = ("Tap the prize bed or steer  ·  %d tries" % attempts) if insert_coin else "Insert a coin to play"
		claw_view.reset_toys()
		claw_view.reticle.visible = insert_coin
		claw_view.pose(aim,0.0,false,-1)
	else:
		mode_button.text = "Play solo" if two_players else "2 players"
		paddles = Vector2.ONE*SIZE.y*.5
		score = Vector2i.ZERO
		returns = 0
		serve(1.0)
		if touch_layout:
			status.text = "First to 5  ·  Hold ▲ or ▼ to move"
		else:
			status.text = "First to 5  ·  W / S and ↑ / ↓" if two_players else "First to 5  ·  W / S or ↑ / ↓"
	right_controls.visible = claw or two_players or roll != null
	for button in right_controls.get_children():
		var direction: String = button.get_meta("direction")
		button.visible = claw or (direction in ["left","right"] if roll != null else direction in ["up","down"])
	again_button.text = "Insert coin" if claw else "New game"
	again_button.disabled = claw and not finished
	drop_button.disabled = finished
	board.queue_redraw()

func handle_input(event: InputEvent) -> bool:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			match event.physical_keycode:
				KEY_ESCAPE:
					close()
					return true
				KEY_SPACE:
					if claw or roll != null:
						drop()
						return true
		if DIRECTIONS.has(event.physical_keycode):
			if event.pressed:
				held[event.physical_keycode] = DIRECTIONS[event.physical_keycode]
			else:
				held.erase(event.physical_keycode)
			return true
		return false
	if event is InputEventScreenTouch:
		if event.pressed:
			for button in buttons:
				if button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(event.position):
					fingers[event.index] = button
					if button.has_meta("direction"):
						held[event.index+1000] = button.get_meta("direction")
					return true
			if board_finger == -1 and (claw or roll != null) and board.get_global_rect().has_point(event.position):
				board_finger = event.index
				point_board(event.position-board.global_position)
		else:
			if event.index == board_finger:
				board_finger = -1
			var button: Button = fingers.get(event.index)
			fingers.erase(event.index)
			held.erase(event.index+1000)
			if is_instance_valid(button) and not button.has_meta("direction") and not event.canceled \
					and button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(event.position):
				button.pressed.emit()
		return true
	if event is InputEventScreenDrag:
		if event.index == board_finger and board.get_global_rect().has_point(event.position):
			point_board(event.position-board.global_position)
		var button: Button = fingers.get(event.index)
		if is_instance_valid(button) and not button.has_meta("direction") and not button.get_global_rect().has_point(event.position):
			fingers.erase(event.index)
		return true
	return false

func board_input(event: InputEvent) -> void:
	if (claw or roll != null) and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		point_board(event.position)
		board.accept_event()

func point_board(at: Vector2) -> void:
	if claw:
		move_aim(claw_view.point_on_bed(at))
	else:
		roll.steer(at.x)

func move_aim(at: Vector2) -> void:
	if stage == ClawStage.AIM and not finished:
		aim = at.clamp(Plush.BED.position,Plush.BED.end)
		head = aim

func axis(negative: String, positive: String) -> float:
	return float(positive in held.values())-float(negative in held.values())

func _physics_process(delta: float) -> void:
	if not visible or finished or network_side == 2:
		return
	if roll != null:
		tick_roll(delta)
	elif claw:
		tick_claw(delta)
	else:
		tick_pong(delta)
	board.queue_redraw()

func start_network_pong(side: int) -> void:
	open("Two-player cabinet")
	network_side = side
	two_players = true
	remote_axis = 0.0
	reset(false)
	mode_button.hide()
	invite_button.hide()
	left_controls.visible = side == 1
	right_controls.visible = side == 2
	again_button.visible = side == 1
	status.text = "First to 5  ·  Your paddle is on the "+("left" if side == 1 else "right")

func end_network_pong() -> void:
	network_side = 0
	remote_axis = 0.0
	again_button.show()

func serve(direction: float) -> void:
	ball = SIZE*.5
	velocity = Vector2(direction*263.0,randf_range(-115.0,115.0))
	serve_in = .65

func tick_pong(delta: float) -> void:
	var left := axis("left_up","left_down")
	var right := axis("up","down")
	if network_side == 1:
		left = clampf(left+right,-1.0,1.0)
		right = remote_axis
	elif not two_players:
		left = clampf(left+right,-1.0,1.0)
		right = 0.0
	paddles.x = clampf(paddles.x+left*315.0*delta,PADDLE,SIZE.y-PADDLE)
	if two_players:
		paddles.y += right*315.0*delta
	else:
		var target := ball.y+sin(returns*1.7+.9)*22 if velocity.x > 0 and ball.x > SIZE.x*.38 else SIZE.y*.5
		paddles.y = move_toward(paddles.y,target,152.0*delta)
	paddles.y = clampf(paddles.y,PADDLE,SIZE.y-PADDLE)
	if serve_in > 0:
		serve_in -= delta
		return
	var before := ball
	ball += velocity*delta
	if ball.y < BALL or ball.y > SIZE.y-BALL:
		ball.y = clampf(ball.y,BALL,SIZE.y-BALL)
		velocity.y *= -1
	var hit_plane := 36.0 if velocity.x < 0 else SIZE.x-36.0
	if (before.x-hit_plane)*(ball.x-hit_plane) <= 0:
		var paddle := paddles.x if velocity.x < 0 else paddles.y
		var contact := lerpf(before.y,ball.y,(hit_plane-before.x)/(ball.x-before.x))
		var offset := (contact-paddle)/PADDLE
		if absf(contact-paddle) <= PADDLE+BALL:
			var direction := -signf(velocity.x)
			velocity = Vector2(direction*minf(absf(velocity.x)+24,550),clampf(offset,-1,1)*300)
			ball.x = hit_plane
			returns += 1
	if ball.x >= -BALL and ball.x <= SIZE.x+BALL:
		return
	var left_point := ball.x > SIZE.x
	score += Vector2i(1,0) if left_point else Vector2i(0,1)
	if maxi(score.x,score.y) == GOAL:
		finished = true
		status.text = ("%s wins  ·  %d–%d" % ["Player 1" if left_point else "Player 2",score.x,score.y]) if two_players else (
			"%s  ·  %d–%d" % ["You win!" if left_point else "CPU wins",score.x,score.y])
		var points := (maxi(score.x,score.y) if two_players else score.x)*100+returns*25
		pong_finished.emit(points)
	else:
		serve(-1.0 if left_point else 1.0)

func drop() -> void:
	if finished:
		return
	if roll != null:
		if roll.launch():
			drop_button.disabled = true
		return
	if stage != ClawStage.AIM:
		return
	head = aim
	attempts -= 1
	elapsed = 0.0
	stage = ClawStage.LOWER
	drop_button.disabled = true
	claw_view.reticle.hide()
	status.text = "Lowering claw…"

func tick_roll(delta: float) -> void:
	roll.steer(roll.aim+axis("left","right")*290*delta)
	if roll.tick(delta):
		finished = roll.balls == 0
		status.text = roll.result
		drop_button.disabled = finished
		if finished:
			status.text += "  ·  Final score %d" % roll.points
			mandarin_finished.emit(roll.points)

func tick_claw(delta: float) -> void:
	if stage == ClawStage.AIM:
		var steer := Vector2(axis("left","right"),axis("up","down")+axis("left_up","left_down")).limit_length()
		move_aim(aim+steer*225*delta)
		claw_view.pose(head,0,false,-1)
		return
	elapsed += delta
	match stage:
		ClawStage.LOWER:
			claw_view.pose(head,minf(elapsed/.65,1),false,-1)
			if elapsed >= .65:
				caught = Plush.grab(aim,claw_view.moved_toys)
				grip_result = Grip.SLIP
				if caught >= 0:
					var chance := Plush.grip_chance(aim,caught,claw_view.moved_toys)
					var grip_roll := claw_rng.randf()
					if grip_roll < chance:
						grip_result = Grip.HOLD
					elif grip_roll < chance+NEAR_MISS_CHANCE and claw_view.moved_toys.is_empty():
						grip_result = Grip.NEAR_MISS
				status.text = "Lifting plush…" if caught >= 0 else "Missed the plush"
				stage = ClawStage.LIFT
				elapsed = 0.0
		ClawStage.LIFT:
			var early_slip := caught >= 0 and grip_result == Grip.SLIP
			var lift_depth := maxf(1.0-elapsed/LIFT_TIME,EARLY_SLIP_DEPTH if early_slip else 0.0)
			claw_view.pose(head,lift_depth,true,caught)
			if early_slip and elapsed >= EARLY_SLIP_TIME:
				status.text = "The plush slipped!"
				stage = ClawStage.SLIP
				elapsed = 0.0
			elif elapsed >= LIFT_TIME:
				if caught >= 0:
					status.text = "Carrying plush…"
					stage = ClawStage.DELIVER
					elapsed = 0.0
				else:
					return_claw()
		ClawStage.SLIP:
			var slip_depth := EARLY_SLIP_DEPTH if grip_result == Grip.SLIP else 0.0
			claw_view.pose(head,slip_depth,false,caught,minf(elapsed/.45,1))
			if elapsed >= .45:
				return_claw()
		ClawStage.DELIVER:
			var destination := ClawScene.CHUTE if grip_result == Grip.HOLD else ClawScene.NEAR_CHUTE
			head = aim.lerp(destination,smoothstep(0.0,.65,elapsed))
			claw_view.pose(head,0,true,caught)
			if elapsed >= .65:
				stage = ClawStage.CHUTE
				if grip_result == Grip.NEAR_MISS:
					claw_view.moved_toys[caught] = destination
					status.text = "So close! The plush slipped."
					stage = ClawStage.SLIP
				elapsed = 0.0
		ClawStage.CHUTE:
			claw_view.pose(head,0,false,caught,minf(elapsed/.45,1),true)
			if elapsed >= .45:
				var kind: int = Plush.PRIZES[caught][0]
				claw_view.toys[caught].hide()
				status.text = "You won a stuffed %s!" % Plush.NAMES[kind]
				return_claw()
				claw_won.emit(kind)
		ClawStage.RETURN:
			head = return_from.lerp(CLAW_START,smoothstep(0.0,.50,elapsed))
			claw_view.pose(head,0,false,-1)
			if elapsed >= .50:
				finish_claw_try()

func return_claw() -> void:
	return_from = head
	stage = ClawStage.RETURN
	elapsed = 0.0

func finish_claw_try() -> void:
	aim = CLAW_START
	if caught >= 0 and grip_result == Grip.HOLD:
		finished = true
		again_button.disabled = false
		stage = ClawStage.WON
		return
	var outcome := status.text
	caught = -1
	stage = ClawStage.AIM
	finished = attempts == 0
	claw_view.reticle.visible = not finished
	status.text = outcome+("  ·  Out of tries" if finished else "  ·  %d %s left" % [attempts,"try" if attempts == 1 else "tries"])
	drop_button.disabled = finished
	again_button.disabled = not finished

func draw_board() -> void:
	board.draw_rect(Rect2(Vector2.ZERO,SIZE),Color("201b35"))
	if roll != null:
		roll.draw(board)
	elif not claw:
		draw_pong()

func draw_pong() -> void:
	var court := Rect2(12,1,SIZE.x-24,SIZE.y-2)
	board.draw_rect(court,Color("292441"))
	board.draw_rect(court,Color("6f638b"),false,2)
	for y in range(20,332,16):
		board.draw_line(Vector2(SIZE.x*.5,y),Vector2(SIZE.x*.5,y+6),Color("6f638b"),2)
	var font := ThemeDB.fallback_font
	board.draw_string(font,Vector2(232,57),str(score.x),HORIZONTAL_ALIGNMENT_LEFT,-1,36,TEAL)
	board.draw_string(font,Vector2(309,57),str(score.y),HORIZONTAL_ALIGNMENT_LEFT,-1,36,ROSE)
	board.draw_rect(Rect2(23,paddles.x-PADDLE,8,PADDLE*2),TEAL)
	board.draw_rect(Rect2(SIZE.x-31,paddles.y-PADDLE,8,PADDLE*2),ROSE)
	if not finished:
		board.draw_circle(ball,BALL,GOLD,true,-1,true)
