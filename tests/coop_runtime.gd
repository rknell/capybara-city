extends SceneTree

const Runtime = preload("res://scripts/coop_runtime.gd")
const Town = preload("res://scripts/town.gd")
const Session = preload("res://scripts/coop_session.gd")
const World = preload("res://scripts/coop_world.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func build_town(folder: String) -> Town:
	var town := Town.new()
	DirAccess.make_dir_recursive_absolute(folder)
	town.editor.path = folder.path_join("plots.cfg")
	town.home.path = folder.path_join("home.cfg")
	town.wardrobe_save_path = folder.path_join("wardrobe.cfg")
	root.add_child(town)
	town.process_mode = Node.PROCESS_MODE_DISABLED
	return town

func run() -> void:
	var where := "user://shared-runtime-%d" % OS.get_process_id()
	var a := build_town(where.path_join("host"))
	var b := build_town(where.path_join("guest"))
	b.shared_guest = true
	var editor = a.editor
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-16,7)))
	editor.extend_road(editor.center(Vector2i(16,7)))
	editor.commit()
	var arcade: String = editor.structure_template(Vector2i(-11,0),Town.Facilities.ARCADE)
	editor.home_template(Vector2i(1,1),true)
	editor.home_template(Vector2i(9,1))
	var pool: String = editor.structure_template(Vector2i(14,-14),Town.Facilities.SWIMMING)
	editor.tool = "Bench"
	editor.aim(editor.center(Vector2i(-3,11)))
	editor.commit()
	check(World.apply_layout(b.editor,World.layout(editor)),"both peers use identical real venue IDs")
	for town in [a,b]:
		town.home.move_in(town.residents[1])
	var owner := Runtime.new()
	var visitor := Runtime.new()
	owner.bind(a,true,visitor.receive)
	visitor.bind(b,false,owner.receive)
	var guest_buyer = b.residents[0]
	var a_buyer = a.residents[0]
	var room = b.home.graph.room_at[Vector2i(1,1)]
	b.pick_resident(guest_buyer)
	check(b._open_grocery(room.slots["Register"].key),"guest opens register")
	b._grocery_action("Rice")
	check(a.home.routines[a_buyer].shopping_order.has("Rice") and b.home.routines[guest_buyer].shopping_order.is_empty(),"overhead guest checkout order enters only the host's actual shopping routine")
	b._close_furniture()
	b.set_view(Town.View.PLAY)
	check(b.interaction_label() == "Cancel shopping","taking control of a shopping resident retains the existing order")
	b.interact()
	check(not owner.drives_actor(a_buyer) and not visitor.drives_actor(guest_buyer),"guest cancels the canonical grocery run and recovers control")
	b.set_view(Town.View.TOWN)
	b._home_action("Pick up")
	check(a.remote_pickup == a_buyer and a.home.routines[a_buyer].being_carried,"guest overhead pickup holds canonical resident")
	b._home_action("Cancel pickup")
	check(a.remote_pickup == null and not a.home.routines[a_buyer].being_carried,"cancel releases the same resident on both ends")
	var r = b.home.routines[guest_buyer]
	r.toggle_trolley()
	guest_buyer.arms[0].rotation.x = -.74
	owner.apply_pose(a_buyer,visitor.pose(guest_buyer))
	check(a.home.routines[a_buyer].has_trolley() and is_equal_approx(a_buyer.arms[0].rotation.x,-.74),"guest trolley and performed gesture are visible to host")
	r.toggle_trolley()
	owner.apply_pose(a_buyer,visitor.pose(guest_buyer))
	check(not a.home.routines[a_buyer].has_trolley(),"returning trolley removes it on both peers")
	var options := b.home.visit_options(arcade,guest_buyer,false,"Two-player cabinet")
	check(not options.is_empty(),"real town arcade supplies a playable cabinet")
	if not options.is_empty():
		b._open_arcade_game(arcade,options[0])
		b.arcade_games.invite_button.pressed.emit()
		check(is_instance_valid(owner.request_dialog),"guest invites host through the cabinet")
		if is_instance_valid(owner.request_dialog):
			owner.request_dialog.confirmed.emit()
			check(a.arcade_games.network_side == 1 and b.arcade_games.network_side == 2,"accepted game has one simulation and two paddles")
			b.arcade_games.held[KEY_DOWN] = "down"
			visitor.tick(.1)
			var start: float = a.arcade_games.paddles.y
			a.arcade_games.tick_pong(.1)
			owner.tick(.1)
			check(a.arcade_games.paddles.y > start and b.arcade_games.paddles == a.arcade_games.paddles and b.arcade_games.ball == a.arcade_games.ball,"guest input moves host's right paddle and both screens share ball position")
			a.arcade_games.score = Vector2i(4,0)
			a.arcade_games.serve_in = 0.0
			a.arcade_games.ball = Vector2(a.arcade_games.SIZE.x+30,100)
			a.arcade_games.tick_pong(.1)
			owner.tick(.1)
			check(b.arcade_games.finished and b.arcade_games.score == Vector2i(5,0),"actual winning point and score are shown on guest")
			check(a.home.leisure.scores.get(arcade,{}).size() == 2,"one match credits both residents")
			b.arcade_games.close()
			check(not a.arcade_games.visible and owner.match_id.is_empty() and visitor.match_id.is_empty(),"leaving closes both cabinets and frees the session")
	# The same motion receiver used by the relay also reserves the visitor's seat.
	b.pick_resident(guest_buyer)
	b.set_view(Town.View.PLAY)
	r.relocate(editor.center(Vector2i(-2,12)))
	check(b.interaction_label() == "Sit on bench","guest can reach the manual seat")
	b.interact()
	check(guest_buyer.sitting,"guest sits through the regular interaction")
	var session := Session.new()
	session.role = "host"
	session.town = a
	session.runtime = owner
	var motions := {guest_buyer.resident_id:[guest_buyer.position,guest_buyer.visual.rotation,guest_buyer.sitting,guest_buyer.sit_anchor,false,r.message,r.needs,visitor.pose(guest_buyer)]}
	session._receive_motion({"claim":guest_buyer.resident_id,"actors":motions,"clock":1.0})
	var bench: Node3D = a.editor.nodes[Vector4i(0,-3,11,1)]
	check(a_buyer.sitting and (not a.home.bench_seat_free(bench,0) or not a.home.bench_seat_free(bench,1)),"host reserves the occupied bench seat")
	b.interact()
	motions[guest_buyer.resident_id][2] = false
	session._receive_motion({"claim":guest_buyer.resident_id,"actors":motions,"clock":1.1})
	check(not a_buyer.sitting,"standing releases the host seat")
	var site: Rect2i = a.editor.sports_sites[pool]
	var approach := Vector2i(site.position.x+1,site.end.y-1)
	for peer in [a,b]:
		var member = peer.residents[0]
		var routine = peer.home.routines[member]
		routine.relocate(editor.center(approach))
		routine.clear_shopping()
		routine.queue.clear()
		routine.waypoints.clear()
		routine.stop_night()
	check(b.interaction_label() == "Swim laps","guest reaches the pool entry in Play-as")
	b.interact()
	check(a.home.sports.sessions.has(pool) and visitor.sport_drives(guest_buyer),"host accepts guest swimming and hands over the guest actor")
	if a.home.sports.sessions.has(pool):
		var swim: Dictionary = a.home.sports.sessions[pool]
		check(not swim.booth.is_empty(),"the pool reserves a reachable fitting booth")
		if not swim.booth.is_empty():
			a_buyer.position = editor.center(swim.booth.at)
			a.home.sports.tick(a.home.Routine.ClothesVisit.BOOTH_SECONDS)
			check(a_buyer.wearing_swimsuit and swim.game == null,"the guest changes at the booth before reaching the pool")
		a_buyer.position = swim.stops[a_buyer]
		a.home.sports.tick(.05)
		owner.tick(.15)
		check(swim.game != null and visitor.field_sports.games.has(pool),"visiting screen has the pool's active props")
		if swim.game != null and visitor.field_sports.games.has(pool):
			swim.game.ripple.show()
			swim.game.ripple.position += Vector3(1,.03,0)
			owner.tick(.15)
			var mirror = visitor.field_sports.games[pool]
			check(mirror.ripple.visible and mirror.ripple.global_position.is_equal_approx(swim.game.ripple.global_position),"published field equipment matches canonical animation")
		b.interact()
		check(not a.home.sports.sessions.has(pool) and not visitor.sport_drives(guest_buyer),"guest leaves through normal Play-as action and recovers control")
	for peer in [a,b]:
		var buyer = peer.residents[0]
		peer.home.routines[buyer].relocate(editor.center(Vector2i(2,7)))
	b.set_view(Town.View.PLAY)
	check(b._open_grocery(room.slots["Register"].key),"guest opens the food shop while playing as its buyer")
	var before: int = a.home.product_stock(room.register_id,"Rice")
	b._grocery_action("Rice")
	b._close_furniture()
	check(owner.drives_actor(a_buyer) and visitor.drives_actor(guest_buyer),"steered guest hands the transaction to the host")
	a.process_mode = Node.PROCESS_MODE_INHERIT
	a.home.next_decision = 10000
	for i in 1600:
		await physics_frame
		owner.tick(1.0/60)
		if a.home.routines[a_buyer].checkout_plot < 0:
			break
	a.process_mode = Node.PROCESS_MODE_DISABLED
	owner.tick(.15)
	check(a.home.product_stock(room.register_id,"Rice") == before-1 and a.home.purchases.get(a_buyer.resident_id,{}).get("Rice",0) == 1,"guest's purchase records exactly once at host checkout")
	check(not visitor.drives_actor(guest_buyer),"finishing the purchase returns the guest's controls")
	session.wire.free()
	session.free()
	owner.close()
	visitor.close()
	a.free()
	b.free()
	for folder in ["host","guest"]:
		var path := where.path_join(folder)
		for file in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(file))
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(where)
	print("Co-op activity checks: ",failures," failures")
	quit(1 if failures else 0)
