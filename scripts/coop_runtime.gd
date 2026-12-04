extends RefCounted
## Live gestures belong to the player steering that capybara. Overhead orders go
## to the machine simulating the chosen resident. Pong has one ball simulation.

const FieldSports = preload("res://scripts/coop_sports.gd")
const Resident = preload("res://scripts/resident.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Editor.Facilities
const Routine = preload("res://scripts/home_routine.gd")

var town
var host := false
var field_sports := FieldSports.new()
var sports_clock := 0.0
var had_sports := false
var slime_performances := {}
var shared_shoppers: Array = []
var send: Callable
var request_dialog: ConfirmationDialog
var match_id := ""
var venue := ""
var local_player := ""
var other_player := ""
var pong_clock := 0.0
var last_axis := 2.0

func bind(active_town, is_host: bool, transmit: Callable) -> void:
	close()
	town = active_town
	host = is_host
	send = transmit
	town.shared_activity = request
	town.shared_pong_result = _score
	town.shared_sport = sport_for
	town.shared_actor_driver = drives_actor
	town.arcade_games.network_invite = _invite
	town.arcade_games.invite_button.visible = town.arcade_games.visible and town.arcade_games.mode_button.visible
	town.arcade_games.cabinet_closed.connect(_leave)

func close() -> void:
	if is_instance_valid(town):
		_reset_match(true)
		_release_pickup()
		town.home.shared_fixture_claims.clear()
		for actor in slime_performances.keys(): _clear_slime(actor)
		town.shared_activity = Callable()
		town.shared_sport = Callable()
		town.shared_actor_driver = Callable()
		shared_shoppers.clear()
		field_sports.close()
		had_sports = false
		town.shared_pong_result = Callable()
		town.arcade_games.network_invite = Callable()
		town.arcade_games.invite_button.hide()
		if town.arcade_games.cabinet_closed.is_connected(_leave):
			town.arcade_games.cabinet_closed.disconnect(_leave)
	town = null
	send = Callable()

func _send(op: String, properties: Dictionary = {}) -> void:
	if send.is_valid():
		send.call(properties.merged({"type":"activity","op":op}))

func request(member: Resident, action: String, target: Variant) -> bool:
	if member == null:
		return false
	if member == town.home.remote_controlled:
		town.home.routines[member].activity_error = "Your friend is playing this capybara."
		return true
	if host or (member == town.home.controlled and action not in ["sport","leave_sport","buy","cancel_buy","outfit_shop"]):
		return false
	_send("order",{"actor":member.resident_id,"action":action,"target":target})
	return true

func _order(data: Dictionary) -> void:
	if not data.get("actor") is String:
		return
	var member: Resident = town.home.residents_by_id.get(data.actor)
	if not host or member == null or member == town.home.controlled:
		return
	if member == town.home.remote_controlled and data.get("action") not in ["sport","leave_sport","buy","cancel_buy","outfit_shop"]:
		return
	var r = town.home.routines[member]
	var target: Variant = data.get("target")
	match data.get("action"):
		"sport","leave_sport":
			if target is String and town.home.facility_type(target) in Facilities.SPORTS:
				if data.action == "sport":
					var message: String = town.home.sports.start(target,member)
					if not message.is_empty():
						_send("feedback",{"actor":member.resident_id,"detail":message})
				elif r.sport_id == target:
					town.home.sports.finish(target)
				_publish_sports()
		"pickup":
			if not target is bool or member == town.home.controlled or member == town.carried:
				return
			if target and town.remote_pickup == null:
				town.remote_pickup = member
				r.being_carried = true
			elif not target and town.remote_pickup == member:
				_release_pickup()
		"drop":
			if not target is Vector2i or member != town.remote_pickup or not Editor.WORLD.has_point(target) or not town.home.graph.nav.has_point(town.home.graph.id_at(target)):
				return
			var spot := Editor.center(target)
			if town.home.can_cross_room(member,Editor.cell_at(member.position),target) and not town.residents.any(func(other): return other != member and other.position.distance_squared_to(spot) < .64*.64):
				_release_pickup()
				r.relocate(spot)
				town.home.save_in = 0.0
		"home":
			if target in Routine.ACTIVITIES.values() or target in [Routine.LAUNDRY,Routine.Toys.PLAY]:
				r.request(target)
			elif target == "Work":
				town.home.toggle_work(member)
			elif target == "Invite a friend to eat":
				if not town.home.start_friendly_visit(r,town.home.home_meal_id(member)):
					r.message = "You need an available friend, two portions, and two free chairs or a two-seat couch at home."
		"outfit_shop":
			if target is String and town._can_shop_for_outfits(target,member):
				r.shop_for_outfits(target)
		"visit":
			if target is String and town.editor.structures.has(target):
				if town.home.facility_type(target) in Facilities.SPORTS:
					r.activity_error = town.home.sports.start(target,member)
				else:
					r.visit_facility(target)
		"stand":
			if target is String and town.home.stands.has(target):
				r.request(Routine.VISIT+target)
		"buy":
			if target is Array and target.size() == 2 and target[0] is int and target[1] in town.home.PRODUCTS:
				if town.home.store(target[0]) != null and r.can_add_grocery(target[0],target[1]):
					r.buy(target[0],target[1])
					_publish_shoppers()
		"cancel_buy":
			if r.checkout_plot >= 0 and not r.queue.is_empty() and r.queue[0].begins_with(Routine.SHOPPING):
				r.cancel(r.queue[0])
				_publish_shoppers()

func _release_pickup() -> void:
	if town.remote_pickup != null:
		town.home.routines[town.remote_pickup].being_carried = false
		town.remote_pickup = null

func pose(actor: Resident) -> Dictionary:
	var r = town.home.routines[actor]
	var joints := PackedVector3Array([actor.visual.position,actor.head_joint.rotation])
	for part in actor.arms + actor.legs:
		joints.append(part.rotation)
	var claim_key: Variant = r.slot.get("chair",r.slot.get("key"))
	var claim := {}
	if claim_key is Vector4i and r.slot.get("at") is Vector2i:
		claim = {"key":claim_key,"at":r.slot.at}
	var result := {"joints":joints,"trolley":r.has_trolley(),"claim":claim,
		"swimsuit":actor.wearing_swimsuit,"jersey":actor.sports_jersey,"clothing":actor.clothing_mesh.visible,
		"outfit_scenario":actor.active_scenario,"fitting_outfit":actor.fitting_outfit,"visible":actor.visual.visible,
		"face":actor.expression,"error":r.activity_error,"bag":is_instance_valid(r.grocery_bag)}

	if is_instance_valid(r.slime_session):
		result["slime"] = r.slime_session.performance()
	return result

func _clear_slime(actor: Resident) -> void:
	var session = slime_performances.get(actor)
	if is_instance_valid(session): session.cleanup()
	slime_performances.erase(actor)

func _show_slime(actor: Resident, claim: Variant, state: Variant) -> void:
	if not state is Dictionary or not claim is Dictionary or not claim.get("key") is Vector4i or town.editor.pieces.get(claim.key,[""])[0] != Facilities.SLIME_BENCH or not Routine.SlimeSession.valid_performance(state):
		_clear_slime(actor)
		return
	var bench: Node3D = town.editor.nodes[claim.key]
	for local in town.home.routines.values():
		if is_instance_valid(local.slime_session) and local.slime_session.get_parent() == bench:
			if host: return
			local.finish(false)
	var session := slime_performances.get(actor) as Routine.SlimeSession
	if not is_instance_valid(session) or session.get_parent() != bench:
		_clear_slime(actor)
		session = Routine.SlimeSession.new()
		bench.add_child(session)
		session.setup(actor,false)
		slime_performances[actor] = session
	session.audio_level = town.ambience_volume/100.0
	session.replay(state)

func apply_pose(actor: Resident, data: Variant) -> void:
	if not is_instance_valid(town) or not data is Dictionary or not data.get("joints") is PackedVector3Array:
		return
	var joints: PackedVector3Array = data.joints
	if joints.size() != 2+actor.arms.size()+actor.legs.size():
		return
	for v in joints:
		if not v.is_finite() or v.length_squared() > 400:
			return
	actor.visual.position = joints[0]
	actor.head_joint.rotation = joints[1]
	var limbs: Array = actor.arms + actor.legs
	for i in limbs.size():
		limbs[i].rotation = joints[i+2]
	var r = town.home.routines[actor]
	if data.get("face") is int and data.face >= 0 and data.face < Resident.EXPRESSIONS.size() and data.face != actor.expression:
		actor.set_expression(data.face)
	var scenario: Variant = data.get("outfit_scenario","")
	if scenario is String and (scenario.is_empty() or scenario in Resident.OUTFIT_SCENARIOS):
		actor.wear_scenario(scenario)
	var fitting: Variant = data.get("fitting_outfit",-1)
	if fitting is int and fitting >= -1 and fitting < Resident.CLOTHES.size():
		actor.preview_fitting_outfit(fitting)
	if data.get("visible") is bool:
		actor.visual.visible = data.visible
	if data.get("swimsuit") is bool:
		actor.wear_swimsuit(data.swimsuit)
	if data.get("jersey") is String and (data.jersey.is_empty() or Color.html_is_valid(data.jersey)):
		actor.wear_jersey(data.jersey)
	if data.get("clothing") is bool:
		actor.clothing_mesh.visible = data.clothing
	if data.get("error") is String:
		r.activity_error = data.error.left(240)
	if data.get("trolley") == true and not r.has_trolley():
		r.show_trolley()
	elif data.get("trolley") == false and r.has_trolley():
		r.trolley.free()
		r.trolley = null
		r.trolley_basket = null
	if data.get("bag") == true and not is_instance_valid(r.grocery_bag):
		r.show_grocery_bag()
	elif data.get("bag") == false and is_instance_valid(r.grocery_bag):
		r.grocery_bag.free()
		r.grocery_bag = null
	var claim: Variant = data.get("claim")
	_show_slime(actor,claim,data.get("slime"))
	if claim is Dictionary and claim.get("at") is Vector2i and claim.get("key") is Vector4i and town.editor.nodes.has(claim.key):
		town.home.shared_fixture_claims[actor] = {"key":claim.key,"at":claim.at}
	else:
		town.home.shared_fixture_claims.erase(actor)

func receive(data: Dictionary) -> void:
	if not is_instance_valid(town):
		return
	match data.get("op"):
		"order":
			_order(data)
			return
		"shoppers":
			if not host and data.get("ids") is Array and data.ids.size() <= town.residents.size() and data.ids.all(func(id): return id is String and town.home.residents_by_id.has(id)):
				shared_shoppers = data.ids.duplicate()
			return
		"sports":
			if not host and data.get("states") is Dictionary:
				field_sports.update(town,data.states)
			return
		"feedback":
			var actor = town.home.residents_by_id.get(data.get("actor"))
			if not host and actor != null and data.get("detail") is String:
				town.home.routines[actor].activity_error = data.detail.left(240)
			return
	var id: Variant = data.get("match")
	if not id is String or id.length() != 24 or not id.is_valid_hex_number(false):
		return
	if data.get("op") == "invite":
		_receive_invite(data)
		return
	if id != match_id:
		return
	match data.get("op"):
		"accept":
			if town.arcade_games.network_side == 0 and data.get("player") is String and town.home.residents_by_id.has(data.player) and data.player != local_player:
				other_player = data.player
				_play()
		"leave": _reset_match(true)
		"axis":
			if host and town.arcade_games.network_side == 1 and data.get("axis") in [-1.0,0.0,1.0]:
				town.arcade_games.remote_axis = data.axis
		"board":
			if not host and town.arcade_games.network_side == 2:
				_apply_board(data)

func _choose_player(exclude := "") -> String:
	for member in [town.home.controlled,town.selected]+town.residents:
		if member != null and member != town.home.remote_controlled and member.resident_id != exclude:
			return member.resident_id
	return ""

func _invite() -> void:
	var game = town.arcade_games
	if not match_id.is_empty() or not game.visible or game.claw or game.roll != null:
		return
	venue = town.arcade_venue
	if town.home.facility_type(venue) != Facilities.ARCADE:
		return
	local_player = _choose_player()
	if local_player.is_empty():
		return
	match_id = Crypto.new().generate_random_bytes(12).hex_encode()
	game.status.text = "Waiting for your friend to join Pong…"
	_send("invite",{"match":match_id,"player":local_player,"venue":venue})

func _receive_invite(data: Dictionary) -> void:
	if not data.get("venue") is String or not data.get("player") is String or not town.home.residents_by_id.has(data.player) or town.home.facility_type(data.venue) != Facilities.ARCADE:
		return
	if data.match == match_id:
		return
	if not match_id.is_empty() or town.arcade_games.visible and (town.arcade_games.claw or town.arcade_games.roll != null):
		_send("leave",{"match":data.match})
		return
	var resident_id := _choose_player(data.player)
	if resident_id.is_empty():
		_send("leave",{"match":data.match})
		return
	match_id = data.match
	local_player = resident_id
	other_player = data.player
	venue = data.venue
	request_dialog = ConfirmationDialog.new()
	request_dialog.title = "Play Pong together?"
	request_dialog.dialog_text = "Your friend is at the arcade. Join them for a game to five."
	request_dialog.ok_button_text = "Join game"
	request_dialog.confirmed.connect(_accept)
	request_dialog.canceled.connect(_leave)
	town.add_child(request_dialog)
	request_dialog.popup_centered()

func _accept() -> void:
	if match_id.is_empty():
		return
	_send("accept",{"match":match_id,"player":local_player})
	_play()

func _play() -> void:
	if is_instance_valid(request_dialog):
		request_dialog.hide()
		request_dialog.queue_free()
		request_dialog = null
	town.arcade_venue = venue
	town.home.record_visitor(venue,town.home.residents_by_id[local_player])
	town.arcade_games.start_network_pong(1 if host else 2)
	pong_clock = 0
	last_axis = 2.0

func sport_for(member: Resident) -> String:
	if not is_instance_valid(town) or member == null:
		return ""
	return town.home.routines[member].sport_id if host else field_sports.participants.get(member,"")

func sport_drives(member: Resident) -> bool:
	return not sport_for(member).is_empty()

func drives_actor(member: Resident) -> bool:
	if not is_instance_valid(town) or member == null:
		return false
	return sport_drives(member) or (town.home.routines[member].checkout_plot >= 0 if host else member.resident_id in shared_shoppers)

func _publish_shoppers() -> void:
	var ids := []
	for member: Resident in town.residents:
		if town.home.routines[member].checkout_plot >= 0:
			ids.append(member.resident_id)
	if ids != shared_shoppers:
		shared_shoppers = ids
		_send("shoppers",{"ids":ids})

func _publish_sports() -> void:
	var states := FieldSports.capture(town)
	if not states.is_empty() or had_sports:
		_send("sports",{"states":states})
	had_sports = not states.is_empty()

func tick(delta: float) -> void:
	if not is_instance_valid(town):
		return
	if host:
		sports_clock -= delta
		if sports_clock <= 0.0:
			sports_clock = .12
			_publish_sports()
			_publish_shoppers()
	for member in town.home.shared_fixture_claims.keys():
		if (host and member != town.home.remote_controlled) or member == town.home.controlled:
			town.home.shared_fixture_claims.erase(member)
			_clear_slime(member)
	var game = town.arcade_games
	if game.network_side == 2:
		var direction := clampf(game.axis("left_up","left_down")+game.axis("up","down"),-1,1)
		if direction != last_axis:
			last_axis = direction
			_send("axis",{"match":match_id,"axis":direction})
	elif game.network_side == 1:
		pong_clock -= delta
		if pong_clock <= 0:
			pong_clock = .075
			_send("board",{"match":match_id,"paddles":game.paddles,"ball":game.ball,"score":game.score,
				"finished":game.finished,"status":game.status.text})

func _apply_board(data: Dictionary) -> void:
	if not data.get("ball") is Vector2 or not data.ball.is_finite() or not data.get("paddles") is Vector2 or not data.paddles.is_finite() or not data.get("score") is Vector2i or not data.get("finished") is bool or not data.get("status") is String:
		return
	var game = town.arcade_games
	if data.score.x < 0 or data.score.y < 0 or data.score.x > game.GOAL or data.score.y > game.GOAL:
		return
	game.paddles = data.paddles.clamp(Vector2.ZERO,Vector2.ONE*game.SIZE.y)
	game.ball = data.ball.clamp(Vector2(-20,-20),game.SIZE+Vector2(20,20))
	game.score = data.score
	if data.finished and not game.finished:
		var r = town.home.routines[town.home.residents_by_id[local_player]]
		r.needs.Boredom = 100.0
		r.needs.Friendship = 100.0
	game.finished = data.finished
	game.status.text = data.status.left(120) if game.finished else "First to 5  ·  Your paddle is on the right"
	game.board.queue_redraw()

func _score(points: int) -> void:
	if not host or town.arcade_games.network_side != 1:
		return
	for id in [local_player,other_player]:
		var member: Resident = town.home.residents_by_id.get(id)
		if member != null:
			var r = town.home.routines[member]
			r.needs.Boredom = 100.0
			r.needs.Friendship = 100.0
			r.message = town.home.leisure.record_score(venue,id,points)

func _leave() -> void:
	if not match_id.is_empty():
		_send("leave",{"match":match_id})
		_reset_match(false)

func _reset_match(close_board: bool) -> void:
	if is_instance_valid(request_dialog):
		request_dialog.hide()
		request_dialog.queue_free()
		request_dialog = null
	match_id = ""
	local_player = ""
	other_player = ""
	var game = town.arcade_games
	if game.network_side != 0:
		game.end_network_pong()
		if close_board:
			game.close()
	elif game.visible and close_board and game.mode_button.visible:
		game.status.text = "Your friend left Pong"
