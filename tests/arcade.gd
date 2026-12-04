extends SceneTree

const Town = preload("res://scripts/town.gd")
const Games = Town.ArcadeGames
const Facilities = Town.Facilities

var path := "user://test-arcade-%d" % OS.get_process_id()
var town: Town
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> void:
	town = Town.new()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	town.home.next_decision = 10000.0

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	root.push_input(event,true)

func touch(at: Vector2, index: int, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	root.push_input(event,true)

func click(at: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		root.push_input(event,true)

func play_at(id: String, fixture: String, label: String) -> bool:
	var routine = town.home.routines[town.selected]
	var seats := town.home.visit_options(id,town.selected,false,fixture)
	if seats.is_empty():
		printerr("No seats ",id," ",fixture," ready ",town.home.facility_ready(id))
		return false
	routine.relocate(town.editor.center(seats[0].at))
	routine.retry = .9
	if town.interaction_label() != label:
		printerr("Wrong target ",town.interaction_target()," seat ",seats[0]," available ",routine.available_to_chat()," queue ",routine.queue," view ",town.view)
		return false
	key(KEY_E,true)
	key(KEY_E,false)
	return town.arcade_games.visible

func check_control(fixture: String) -> void:
	var target := town.arcade_control
	var paw: Node3D = town.selected.arms[1]
	for frame in 11: await physics_frame
	check(paw.to_global(Vector3(.105,-.39,.065)).distance_to(target.global_position) < .045,
		fixture+" starts with the paw touching the physical control")

func run() -> void:
	open_town()
	var home := town.home
	var editor := town.editor
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-16,7)))
	editor.extend_road(editor.center(Vector2i(16,7)))
	editor.commit()
	var venue := editor.structure_template(Vector2i(-11,0),Facilities.ARCADE)
	var house := editor.structure_template(Vector2i(1,0),Facilities.HOME)
	var side_table := Vector4i(0,2,0,1)
	var furnished := editor.pieces.duplicate()
	furnished[side_table] = [Facilities.SIDE_TABLE,0]
	editor.apply(furnished)
	var resident := town.residents[0]
	var bed: String = home.graph.structure_rooms[house].beds.keys()[0]
	check(home.assign_bed(resident,bed),"assign the arcade visitor a home")
	town.pick_resident(resident)
	town.set_view(Town.View.PLAY)
	var routine = home.routines[resident]
	for action: String in routine.queue.duplicate():
		routine.cancel(action)
	var game := town.arcade_games
	if not play_at(venue,"Two-player cabinet","Play Pong"):
		check(false,"Pong opens from the cabinet interaction")
		quit(1)
		return
	await check_control("Pong")
	var start := resident.position
	var clock := home.game_time
	var before := game.paddles.x
	key(KEY_W,true)
	for frame in 10:
		await physics_frame
	key(KEY_W,false)
	check(game.paddles.x < before and home.game_time == clock and resident.position == start,
		"Pong keyboard controls move a paddle while town simulation is paused")
	game.mode_button.pressed.emit()
	await process_frame
	await process_frame
	var left: Button = game.left_controls.get_child(1)
	var right: Button = game.right_controls.get_child(1)
	touch(left.get_global_rect().get_center(),0,true)
	touch(right.get_global_rect().get_center(),1,true)
	game.tick_pong(.05)
	touch(left.get_global_rect().get_center(),0,false)
	touch(right.get_global_rect().get_center(),1,false)
	check(game.two_players and game.paddles.x > Games.SIZE.y*.5 and game.paddles.y < Games.SIZE.y*.5 and game.held.is_empty(),
		"two players can steer independently using simultaneous touches")
	game.serve_in = 0
	game.ball = Vector2(37,game.paddles.x)
	game.velocity = Vector2(-300,0)
	game.tick_pong(.01)
	check(game.velocity.x > 0 and game.returns == 1,"a paddle returns the ball")
	game.score = Vector2i(4,0)
	game.ball = Vector2(Games.SIZE.x+5,10)
	game.tick_pong(.02)
	check(game.finished and game.score == Vector2i(5,0) and home.leisure.top_score(venue) > 0,"Pong finishes at five and saves the score")
	key(KEY_ESCAPE,true)
	check(not game.visible,"Escape returns to town")
	town.structure_type = Facilities.ARCADE
	check(Facilities.MANDARIN_ROLL in town.build_options("Appliances") and Facilities.MANDARIN_ROLL not in town.build_options("Required"),
		"Mandarin Roll is available to furnish existing arcades")
	town.structure_type = ""
	if not play_at(venue,Facilities.MANDARIN_ROLL,"Play Mandarin Roll"):
		check(false,"the new cabinet is in the arcade template and opens from Play as")
		quit(1)
		return
	await process_frame
	await process_frame
	await check_control("Mandarin Roll")
	var roll := game.roll
	var power := (193.0-Games.MandarinRoll.BASKETS[0].y)/155.0
	roll.clock = power/1.35
	var aim_at := game.board.global_position+Vector2(Games.MandarinRoll.BASKETS[0].x,112)
	touch(aim_at,0,true)
	touch(aim_at,0,false)
	key(KEY_SPACE,true)
	key(KEY_SPACE,false)
	game.tick_roll(1.0)
	check(roll.points == 50 and roll.balls == 4,"a well-aimed roll scores its basket value")
	roll.clock = 2.0/1.35+(193.0-Games.MandarinRoll.BONUS_Y)/155.0/1.35
	var bonus_before := roll.bonus_x()
	roll.steer(280+154*sin((roll.clock+1.0)*1.9))
	game.drop_button.pressed.emit()
	game.tick_roll(1.0)
	check(roll.bonus_x() != bonus_before and roll.points == 150 and roll.result.begins_with("Moving bonus"),
		"the moving basket awards a bonus at the point of arrival")
	for attempt in 3:
		roll.clock = 0.0
		game.drop()
		game.tick_roll(1.0)
	check(game.finished and roll.balls == 0 and home.leisure.top_score(venue,true) == 150
		and home.leisure.top_score(venue) > 150,"five rolls end the game and save a separate best score")
	game.close()
	if not play_at(venue,"Claw machine","Play the claw machine"):
		check(false,"the claw game opens from the cabinet interaction")
		quit(1)
		return
	await process_frame
	await process_frame
	await check_control("Claw")
	check(game.claw_view.toys.size() == Games.Plush.PRIZES.size() and game.claw_view.toys.size() >= 20,
		"the prize bed starts with at least twice as many plushies")
	check(Games.Plush.grab(Games.CLAW_START) == -1,"the claw starts away from the plushes")
	key(KEY_SPACE,true)
	key(KEY_SPACE,false)
	check(game.drop_button.disabled and game.attempts == 0 and not game.again_button.disabled,
		"the cabinet will not drop the claw before a coin is inserted")
	var coin_at := game.again_button.get_global_rect().get_center()
	touch(coin_at,0,true)
	touch(coin_at,0,false)
	check(not game.drop_button.disabled and game.attempts == Games.Plush.TRIES and game.again_button.disabled,
		"one coin starts a three-try game")
	for attempt in 3:
		game.move_aim(Games.Plush.BED.position)
		key(KEY_SPACE,true)
		key(KEY_SPACE,false)
		for step in 3:
			game.tick_claw(.66)
		check(game.head == Games.CLAW_START and game.aim == Games.CLAW_START,
			"an empty grab returns the claw and its aim to the starting position")
	check(game.finished and game.attempts == 0 and home.leisure.count(resident,"prizes") == 0,
		"three poorly aimed drops end the round without a prize")
	check(game.drop_button.disabled and not game.again_button.disabled,"another game needs a new coin")
	var center_prize: Vector2 = Games.Plush.PRIZES[0][1]
	var grip_chance := Games.Plush.grip_chance(center_prize,0)
	var near_miss_limit := grip_chance+Games.NEAR_MISS_CHANCE
	check(is_equal_approx(1.0-pow(1.0-grip_chance,Games.Plush.TRIES),.5),
		"three centered grabs give a 50 percent chance of winning the game")
	var lose_seed := 0
	game.claw_rng.seed = lose_seed
	while game.claw_rng.randf() < near_miss_limit:
		lose_seed += 1
		game.claw_rng.seed = lose_seed
	game.again_button.pressed.emit()
	game.claw_rng.seed = lose_seed
	game.move_aim(center_prize)
	game.drop()
	game.tick_claw(.66)
	game.tick_claw(.42)
	check(game.stage == Games.ClawStage.SLIP and game.claw_view.toys[0].position.y > .3,
		"the 3D jaws lift a plush before losing their grip")
	game.tick_claw(.46)
	check(game.stage == Games.ClawStage.RETURN and game.drop_button.disabled,
		"the next drop waits for the claw to move back")
	game.tick_claw(.50)
	check(game.stage == Games.ClawStage.AIM and home.leisure.count(resident,"prizes") == 0,"a slipped plush falls back and grants no prize")
	check(game.head == Games.CLAW_START and game.aim == Games.CLAW_START,"a slipped grab resets the claw and its aim")
	check(game.again_button.disabled and game.attempts == Games.Plush.TRIES-1,
		"the same coin covers the remaining tries")
	var near_seed := 0
	game.claw_rng.seed = near_seed
	var grip_roll := game.claw_rng.randf()
	while grip_roll < grip_chance or grip_roll >= near_miss_limit:
		near_seed += 1
		game.claw_rng.seed = near_seed
		grip_roll = game.claw_rng.randf()
	game.claw_rng.seed = near_seed
	game.move_aim(center_prize)
	game.drop()
	for step in 3:
		game.tick_claw(.66)
	var near_chute: Vector2 = Games.ClawScene.NEAR_CHUTE
	check(game.stage == Games.ClawStage.SLIP and game.head == near_chute and game.claw_view.toys[0].position.y > 1.0,
		"a near miss carries the plush to the edge of the chute before letting go")
	game.tick_claw(.46)
	game.tick_claw(.50)
	check(game.claw_view.toys[0].position == game.claw_view.toy_rest(near_chute)
		and Games.Plush.grab(near_chute,game.claw_view.moved_toys) == 0
		and game.head == Games.CLAW_START and home.leisure.count(resident,"prizes") == 0,
		"the near-miss plush stays beside the chute where it can be grabbed again")
	game.close()
	var min_yaw := INF
	var max_yaw := -INF
	for frame in 58:
		await physics_frame
		min_yaw = minf(min_yaw,resident.head_joint.rotation.y)
		max_yaw = maxf(max_yaw,resident.head_joint.rotation.y)
	check(max_yaw-min_yaw > .30 and home.leisure.count(resident,"prizes") == 0,"a near miss prompts a head shake and leaves both paws empty")
	check(play_at(venue,"Claw machine","Play the claw machine"),"can play again after the near miss")
	var win_seed := 0
	game.claw_rng.seed = win_seed
	while game.claw_rng.randf() >= grip_chance:
		win_seed += 1
		game.claw_rng.seed = win_seed
	for kind in Games.Plush.NAMES.size():
		game.open("Claw machine")
		game.again_button.pressed.emit()
		var prize: Array = Games.Plush.PRIZES[kind]
		game.claw_rng.seed = win_seed
		var world_at := game.claw_view.toy_rest(prize[1])
		var pixels := game.claw_view.camera.unproject_position(world_at)
		var at := game.board.global_position+pixels*game.board.size/Vector2(game.claw_view.viewport.size)
		touch(at,0,true)
		touch(at,0,false)
		var drop := game.drop_button.get_global_rect().get_center()
		touch(drop,0,true)
		touch(drop,0,false)
		for step in 5:
			game.tick_claw(.66)
		check(game.finished and home.leisure.inventory(resident).get("plush") == kind
			and home.leisure.count(resident,"prizes") == kind+1 and resident.visual.has_node("ArcadePlush")
			and game.head == Games.CLAW_START and not game.claw_view.toys[kind].visible
			and not game.again_button.disabled,
			"the claw delivers a held "+Games.Plush.NAMES[kind])
		game.drop()
		check(home.leisure.count(resident,"prizes") == kind+1,"the same win cannot award another plush")
	check(home.leisure.count(resident,"tokens") == 0,"grabbed plushes are awarded directly")
	game.close()
	var won_plush: Node3D = home.leisure.held_plush[resident]
	for frame in 29: await physics_frame
	var paw := resident.arms[1].to_global(Vector3(.105,-.39,.065))
	check(won_plush.position.y > .77 and paw.distance_to(won_plush.global_position) < .18,"the resident lifts the awarded plush in both paws")
	check(home.save_state(),"save the held prize")
	town.free()
	open_town()
	home = town.home
	resident = town.residents[0]
	check(home.leisure.top_score(venue,true) == 150,"Mandarin Roll scores persist after reload")
	check(home.leisure.inventory(resident).get("plush") == 2 and resident.visual.has_node("ArcadePlush"),
		"the resident keeps holding the same plush after reloading")
	var home_spot: Vector2i = home.graph.structure_rooms[house].beds[bed].at
	home.routines[resident].relocate(town.editor.center(home_spot))
	home.leisure.update_plush(resident)
	check(resident.visual.has_node("ArcadePlush"),"a daytime stop at home keeps the plush")
	home.game_time = home.CLOSING+1.0
	home.leisure.update_plush(resident)
	check(not resident.visual.has_node("ArcadePlush") and not home.leisure.inventory(resident).has("plush")
		and home.leisure.count(resident,"prizes") == 3,"going home for the evening puts away the plush")
	check(home.leisure.home_plushes.map(func(entry): return entry[1]) == [0,1,2],"every win made it home after saving while carrying")
	check(town.editor.nodes[side_table].has_node("DisplayedPlushies") and home.leisure.plush_piles.size() == 1,
		"a side table displays a plush and the extras make one pile")
	var table := Vector4i(0,3,0,1)
	var extra_surface := town.editor.pieces.duplicate()
	extra_surface[table] = ["Round oak table",0]
	town.editor.apply(extra_surface)
	var display := town.editor.nodes[table].get_node_or_null("DisplayedPlushies") as Node3D
	check(display != null and display.get_child_count() == 2 and home.leisure.plush_piles.is_empty(),
		"adding another surface makes room for both overflow plushies")
	town.editor.undo()
	check(home.save_state(),"save the display and overflow")
	town.free()
	open_town()
	home = town.home
	resident = town.residents[0]
	check(home.leisure.plush_piles.size() == 1 and town.editor.nodes[side_table].has_node("DisplayedPlushies"),
		"the display and pile return after reloading")
	if not home.leisure.plush_piles.is_empty():
		var pile_cell: Vector4i = home.leisure.plush_piles.keys()[0]
		var tile := Vector2i(pile_cell.y,pile_cell.z)
		check(tile == Vector2i(4,2),"the overflow sits in the free corner of the home")
		var pile: Node3D = home.leisure.plush_piles[pile_cell]
		town.town_focus = pile.global_position
		town.zoom = 6.0
		town.town_orbit_tilt = deg_to_rad(45.0)
		town.hud.town_story_picked.emit(1)
		await physics_frame
		await physics_frame
		await process_frame
		var toy: Node3D = pile.get_child(0)
		var pile_at := town.camera.unproject_position(toy.global_position)
		var hover := InputEventMouseMotion.new()
		hover.position = pile_at
		root.push_input(hover,true)
		check(town.hud.loose_item_panel.visible and town.hud.loose_item_label.text.contains("side table"),
			"hovering over plushie overflow explains how to make more display space")
		click(pile_at)
		check(town.hud.plush_panel.visible and town.hud.plush_status.text == "2 plushies",
			"clicking the pile offers to recycle its two plushies")
		var blocked_save := home.path+".tmp"
		DirAccess.make_dir_absolute(blocked_save)
		town.hud.recycle_button.pressed.emit()
		check(town.hud.plush_error.is_visible_in_tree() and home.leisure.home_plushes.size() == 3
			and home.leisure.plush_piles.has(pile_cell),"a failed save leaves the pile available")
		DirAccess.remove_absolute(blocked_save)
		await process_frame
		await process_frame
		var recycle_at := town.hud.recycle_button.get_global_rect().get_center()
		touch(recycle_at,0,true)
		touch(recycle_at,0,false)
		check(not town.hud.plush_panel.visible and home.leisure.plush_piles.is_empty()
			and home.leisure.home_plushes.map(func(entry): return entry[1]) == [0]
			and town.editor.nodes[side_table].has_node("DisplayedPlushies"),"recycling clears only the overflow")
	town.free()
	open_town()
	home = town.home
	resident = town.residents[0]
	check(home.leisure.plush_piles.is_empty() and home.leisure.home_plushes.map(func(entry): return entry[1]) == [0],
		"recycled plushies stay gone on reload")
	home.leisure.award_plush(resident,2)
	home.routines[resident].relocate(town.editor.center(home_spot))
	home.leisure.update_plush(resident)
	check(home.leisure.plush_piles.size() == 1,"another win can start a new pile after recycling")
	var old_layout := town.editor.pieces.duplicate()
	for fixture: Vector4i in old_layout.keys():
		if old_layout[fixture][0] == Facilities.MANDARIN_ROLL:
			old_layout.erase(fixture)
	town.editor.apply(old_layout)
	check(home.facility_ready(venue),"an arcade built before Mandarin Roll still opens")
	var pong_spots := home.visit_options(venue,resident,false,"Two-player cabinet",false)
	check(not pong_spots.is_empty(),"the connected arcade has a Pong play spot")
	if not pong_spots.is_empty():
		for piece: Vector4i in old_layout.keys():
			if old_layout[piece][0] in town.editor.STREETS:
				old_layout.erase(piece)
		town.editor.apply(old_layout)
		check(not home.facility_ready(venue),"autonomous visits still require a road connection")
		town.pick_resident(resident)
		town.set_view(Town.View.PLAY)
		home.routines[resident].relocate(town.editor.center(pong_spots[0].at))
		await physics_frame
		await physics_frame
		var prompt := town.hud.action
		check(prompt.visible and prompt.text == "Play Pong","the Pong prompt appears inside a disconnected arcade")
		var at := prompt.get_global_rect().get_center()
		touch(at,0,true)
		touch(at,0,false)
		check(town.arcade_games.visible,"tapping the prompt starts Pong without a road connection")
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	quit(int(failures > 0))
