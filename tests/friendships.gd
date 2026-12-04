extends SceneTree

const Town = preload("res://scripts/town.gd")
const Routine = preload("res://scripts/home_routine.gd")

var town: Town
var pip: Routine
var clover: Routine
var errors := 0
var save_prefix := "user://friends-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",description)

func open_town() -> void:
	town = load("res://scenes/town.tscn").instantiate()
	town.wardrobe_save_path = save_prefix + ".wardrobe"
	town.editor.path = save_prefix + ".plots"
	town.home.path = save_prefix + ".home"
	root.add_child(town)
	pip = town.home.routines[town.residents[0]]
	clover = town.home.routines[town.residents[1]]

func tap(button: Button) -> void:
	await process_frame
	var at := button.get_global_rect().get_center()
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		root.push_input(event,true)

func wait_for_reply() -> void:
	for frame in 1200:
		if not pip.chat_response.is_empty():
			break
		await physics_frame

func check_home_access() -> void:
	open_town()
	var editor := town.editor
	var home := town.home
	var guest := town.residents[2]
	var routine: Routine = home.routines[guest]
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-4,7)))
	editor.extend_road(editor.center(Vector2i(12,7)))
	editor.commit()
	var id := editor.structure_template(Vector2i(1,1),Town.Facilities.HOME)
	var layout := editor.pieces.duplicate()
	layout[Vector4i(0,3,1,3)] = ["Door",0]
	layout[Vector4i(0,4,2,1)] = ["Bed",0,editor.new_piece_id()]
	for x in range(0,4):
		for z in [0,5]:
			layout[Vector4i(0,x,z,0)] = ["Path",0]
	for z in range(1,5):
		layout[Vector4i(0,0,z,0)] = ["Path",0]
	editor.apply(layout)
	var room = home.graph.structure_rooms[id]
	var south := editor.center(Vector2i(3,4))
	var north := editor.center(Vector2i(3,0))
	var inside := editor.center(Vector2i(3,3))
	check(inside in home.graph.route(south,north),"the house provides a physical shortcut")
	check(routine.route_between(south,inside).is_empty(),"a vacant house is private")
	town.select_index(2)
	guest.position = south
	town.set_view(Town.View.PLAY)
	await physics_frame
	await physics_frame
	check(town.hud.home_entry_notice.visible and town.hud.home_entry_message.text == "Nobody lives in this home yet.",
		"Play as explains a vacant house at its door")
	var beds: Array = room.beds.keys()
	check(home.assign_bed(pip.resident,beds[0]) and home.assign_bed(clover.resident,beds[1]),"two residents move into the house")
	check(not pip.route_between(south,inside).is_empty(),"residents can enter their own home without befriending roommates")
	home.change_friendship(guest,pip.resident,3)
	home.change_friendship(guest,clover.resident,2)
	var detour := routine.route_between(south,north)
	check(not detour.is_empty() and not detour.any(func(point): return room.cells.has(editor.cell_at(point))),
		"a guest takes the outdoor detour when one roommate is below three hearts")
	check(routine.route_between(south,inside).is_empty(),"being friends with one roommate does not grant entry")
	check(town.constrain_street_step(south,inside) == south,"direct control stops outside the door")
	await physics_frame
	await physics_frame
	check(town.hud.home_entry_notice.visible and town.hud.home_entry_message.text == "Befriend %s to visit this home." % clover.resident.resident_name,
		"Play as names the roommate who still needs to be befriended")
	home.change_friendship(guest,clover.resident,1)
	check(inside in routine.route_between(south,north) and town.constrain_street_step(south,inside) == inside,
		"three hearts with every roommate opens the shortcut and the door")
	await physics_frame
	await physics_frame
	check(not town.hud.home_entry_notice.visible,"the door prompt clears when entry is allowed")
	town.set_view(Town.View.TOWN)
	guest.position = south
	check(routine.route_to(north,"Taking a walk"),"a friend starts walking through the house")
	home.change_friendship(guest,clover.resident,-1)
	routine.walk_route(1.0/60.0)
	check(guest.position == south and routine.waypoints == detour,"an active route detours when friendship drops")
	check(not routine.route_between(inside,south).is_empty() and town.constrain_street_step(inside,south) == south,
		"a capybara inside can still leave after losing access")
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(save_prefix+suffix)

func check_free_time_chats() -> void:
	open_town()
	town.home.controlled = town.residents[2]
	seed(1)
	var heard: Array[String] = []
	var changes: Array[int] = []
	town.home.friendship_changed.connect(func(_at: Vector3, change: int): changes.append(change))
	for frame in 1800:
		await process_frame
		var bubble: PanelContainer = town.speech_bubbles.get(pip.resident)
		if bubble != null and bubble.visible and bubble.size.y <= 120.0:
			var label: Label = bubble.get_child(0)
			if label.text not in heard:
				heard.append(label.text)
		if not changes.is_empty():
			break
	check(heard in town.home.CHAT_LINES["Nice"] or heard in town.home.CHAT_LINES["Funny"],
		"free-time capybaras show a speech bubble for the opener and reply (heard %s)" % [heard])
	check(changes == [1] and town.home.friendship_hearts(pip.resident,clover.resident) == 1,
		"healthy idle capybaras gain a shared heart without a player command")
	check(has_social_caption("Friendship ++"),"a friendly conversation displays its floating sign")
	seed(1)
	for frame in 2400:
		await process_frame
		if changes.size() >= 2:
			break
	check(changes == [1,-1] and town.home.friendship_hearts(pip.resident,clover.resident) == 0,
		"an occasional mean remark removes one shared heart")
	check(has_social_caption("Friendship −"),"a mean conversation displays its floating sign")

func has_social_caption(caption: String) -> bool:
	for panel: PanelContainer in town.hud.social_captions.get_children():
		var label: Label = panel.get_child(0)
		if panel.visible and label.text == caption:
			return true
	return false

func check_nearby_chat() -> void:
	open_town()
	town.home.next_decision = 100.0
	var cell := Vector2i(-8,8)
	pip.resident.position = town.editor.center(cell)
	clover.resident.position = town.editor.center(cell+Vector2i.RIGHT)
	var bean := town.residents[2]
	bean.position = town.editor.center(cell+Vector2i.ONE)
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	clover.request("Play")
	await physics_frame
	check(town.interaction_label() == "Talk","Play as offers Talk with a busy neighbour")
	town.interact()
	check(town.chat_guest_list == [clover.resident] and town.hud.chat_choices["Nice"].visible,
		"the panel includes a busy neighbour and excludes a diagonal resident")
	var before := clover.resident.position
	var route := clover.waypoints.duplicate()
	for frame in 90:
		await physics_frame
	check(clover.resident.position == before and clover.waypoints == route,"a moving neighbour waits while the player chooses a line")
	await tap(town.hud.chat_choices["Nice"])
	check(pip.nearby_chat and clover.nearby_chat and clover.queue == ["Play"],"the conversation starts without replacing the activity")
	var toward := (clover.resident.position-pip.resident.position).normalized()
	check(pip.resident.visual.basis.z.normalized().dot(toward) > .99 and clover.resident.visual.basis.z.normalized().dot(-toward) > .99,
		"the two neighbours face each other on their own tiles")
	check(pip.resident.visual.global_position.distance_to(clover.resident.visual.global_position) > 1.3,
		"the conversation pose leaves room between both capybara models")
	check(clover.resident.position == before,"the busy capybara stays in place during the conversation")
	var exchange := pip.chat_exchange()
	await wait_for_reply()
	check(pip.chat_response.contains(exchange[1]) and clover.queue == ["Play"],"the reply arrives and the interrupted activity resumes")
	check(is_zero_approx(clover.resident.visual.position.x),"the capybara returns to its activity pose")
	for frame in 60:
		await physics_frame
	check(clover.resident.position != before or clover.timer > 0.0,"the paused route continues into the activity")
	town.free()

func check_friend_list() -> void:
	open_town()
	town.home.next_decision = 100.0
	for label in ["Fern","Hazel","Acorn"]:
		var friend := town._spawn_resident(label,label,pip.resident.coat_color,Vector2i.ZERO,false,town._custom_spawn())
		town.home.register_resident(friend)
		town.hud.add_resident(friend,town.residents.size()-1)
	for index in [1,2,3,4,5]:
		town.home.change_friendship(pip.resident,town.residents[index],[1,4,3,5,3][index-1])
	town.select_index(0)
	await process_frame
	await process_frame
	var scroll := town.hud.friendship_scroll
	var rows := town.hud.friendship_portraits.get_children()
	var names: Array[String] = []
	for row in rows:
		names.append(row.get_meta("resident").resident_name)
	check(names == ["Hazel","Bean","Acorn","Fern","Clover"],"friends are sorted by hearts, then by name")
	var bounds := scroll.get_global_rect()
	var full_card_height := town.hud.card.size.y
	check(get_root().get_visible_rect().encloses(town.hud.card.get_global_rect()),"a long friend list keeps the profile on screen")
	check(scroll.get_v_scroll_bar().visible and not bounds.has_point(rows[2].get_global_rect().get_center()),
		"the friend list shows a scrollbar and clips its lower rows")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = rows[0].get_global_rect().get_center()
	var zoom_before := town.zoom
	root.push_input(wheel,true)
	check(scroll.scroll_vertical > 0 and town.zoom == zoom_before,"the mouse wheel scrolls friends while leaving camera zoom alone")
	scroll.scroll_vertical = 0
	var start: Vector2 = rows[1].get_global_rect().get_center()
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = start
	root.push_input(touch,true)
	var drag := InputEventScreenDrag.new()
	drag.position = start - Vector2(0,100)
	drag.relative = drag.position - start
	root.push_input(drag,true)
	touch.pressed = false
	touch.position = drag.position
	root.push_input(touch,true)
	check(scroll.scroll_vertical > 0 and town.selected == pip.resident,"a touch swipe scrolls friends without selecting one")
	await process_frame
	await tap(rows[2])
	check(town.selected == town.residents[5] and scroll.scroll_vertical == 0,"tapping a scrolled friend opens their profile at the top")
	town.home.change_friendship(pip.resident,town.selected,-3)
	town._update_home_card()
	await process_frame
	await process_frame
	check(not scroll.visible and town.hud.card.size.y < full_card_height,"profiles with no friends use a shorter card")

	var window_size := root.size
	var scale_size := root.content_scale_size
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1280,800)
	town.set_physics_process(false)
	town.hud.queue_status.text = "To-do list · Sleep" + " → Refill fridge".repeat(120)
	for frame in 5:
		await process_frame
	var profile := town.hud.profile_scroll
	check(profile.get_v_scroll_bar().visible and root.get_visible_rect().encloses(town.hud.card.get_global_rect()),
		"a crowded profile scrolls within the game window")
	var close_at := town.hud.close_stats.get_global_rect()
	profile.scroll_vertical = int(profile.get_v_scroll_bar().max_value)
	await process_frame
	check(profile.scroll_vertical > 0 and town.hud.close_stats.get_global_rect() == close_at,
		"scrolling a crowded profile leaves its close button in place")
	town.hud.show_residents(true)
	for frame in 5:
		await process_frame
	check(root.get_visible_rect().encloses(town.hud.residents_window.get_global_rect()),
		"a crowded profile also fits inside the Residents window")
	town.free()
	root.size = window_size
	root.content_scale_size = scale_size

func run() -> void:
	open_town()
	town.select_index(0)
	clover.request("Play")
	await tap(town.hud.chat_button)
	check(town.hud.chat_panel.visible and clover.resident not in town.chat_guest_list
		and town.chat_target == town.residents[2],"the target picker offers the free resident while Clover is busy")
	var bean: Routine = town.home.routines[town.residents[2]]
	bean.request("Play")
	await physics_frame
	await process_frame
	check(town.chat_guest_list.is_empty() and not town.hud.chat_choices["Nice"].visible,"dialogue choices disappear when nobody is free")
	town._say_something("Nice")
	check(pip.chat_partner == null,"a stale dialogue action cannot start a chat with a busy resident")
	clover.cancel("Play")
	bean.cancel("Play")
	await physics_frame
	await process_frame
	check(town.chat_target == clover.resident and town.hud.chat_choices["Nice"].visible,"dialogue choices return when a resident becomes free")
	town.hud.chat_panel.hide()
	await tap(town.hud.chat_button)
	check(town.hud.chat_panel.visible and town.chat_target == clover.resident,"touch opens Say something and selects Clover")
	var expected_hearts := [1,2,1,2]
	var index := 0
	for tone: String in ["Nice","Funny","Mean","Flirty"]:
		await tap(town.hud.chat_choices[tone])
		check(pip.chat_partner == clover.resident and clover.chat_partner == pip.resident,"both residents start the "+tone+" chat")
		var exchange := pip.chat_exchange()
		check(exchange in town.home.CHAT_LINES[tone] and town.hud.chat_line.text.contains(exchange[0]),tone+" shows its chosen opener")
		await wait_for_reply()
		check(town.home.chat_adjacent(pip.resident,clover.resident),tone+" finishes with the capybaras on separate adjacent tiles")
		check(pip.chat_response.contains(exchange[1]),tone+" gets the matching reply")
		check(town.home.friendship_hearts(pip.resident,clover.resident) == expected_hearts[index],tone+" changes the shared hearts once")
		index += 1
	check(town.hud.friendship_portraits.get_child(0).text.contains("Clover ♥♥♡♡♡"),"Pip’s card shows the friendship")
	town.select_index(1)
	await physics_frame
	await process_frame
	check(town.hud.friendship_portraits.get_child(0).text.contains("Pip ♥♥♡♡♡"),"Clover’s card shows the same friendship")

	town.select_index(0)
	await tap(town.hud.chat_button)
	await tap(town.hud.chat_choices["Nice"])
	pip.cancel("Chat")
	check(pip.chat_partner == null and clover.chat_partner == null and not ("Chat" in clover.queue),"canceling a directed chat releases both participants")
	check(town.home.friendship_hearts(pip.resident,clover.resident) == 2,"interrupted chat changes no hearts")

	town.free()
	open_town()
	town.select_index(0)
	await physics_frame
	await process_frame
	check(town.hud.friendship_portraits.get_child(0).text.contains("Clover ♥♥♡♡♡"),"Pip’s hearts survive reopening the main scene")
	town.select_index(1)
	await physics_frame
	await process_frame
	check(town.hud.friendship_portraits.get_child(0).text.contains("Pip ♥♥♡♡♡"),"Clover’s matching hearts survive reopening")

	town.editor.tool = "Bench"
	var bench_cell := Vector2i(-3,6)
	town.editor.aim(town.editor.center(bench_cell))
	town.editor.commit()
	var key := Vector4i(0,bench_cell.x,bench_cell.y,1)
	var bench: Node3D = town.editor.nodes.get(key)
	if bench == null:
		check(false,"bench placed")
		quit(1)
		return
	check(not town.home.find_bench_meet(pip),"two hearts are below the shared outing threshold")
	town.home.change_friendship(pip.resident,clover.resident,1)
	var elapsed := 0.0
	for frame in 90*60:
		await physics_frame
		elapsed = float(frame)/60.0
		if pip.resident.sitting and clover.resident.sitting:
			break
	check(pip.resident.sitting and clover.resident.sitting and pip.chat_bench == bench and clover.chat_bench == bench,"friends choose the same bench without a sit command")
	check(elapsed < 10.0,"nearby friends take their seats on their first visit")
	for frame in 60:
		await physics_frame
	check(pip.resident.sitting and clover.resident.sitting,"both friends stay seated while they catch up")
	check(pip.resident.position.distance_to(clover.resident.position) > .6,"friends sit in distinct seats")
	check(town.home.amenity_uses.get(town.home.amenity_id(key),0) == 2,"a shared bench counts one use per seated friend")
	check(not town.home.bench_seat_free(bench,0) and not town.home.bench_seat_free(bench,1),"both seats are claimed")
	town.set_view(Town.View.PLAY)
	check(town.interaction_label() == "Stand up","a controlled resident can leave a shared visit")
	town.interact()
	check(town.home.bench_seat_free(bench,0) and town.home.bench_seat_free(bench,1),"diverting one friend frees both seats")
	check(not pip.resident.sitting and not clover.resident.sitting,"both capybaras stand safely")

	pip.resident.position = town.editor.center(Vector2i(-8,8))
	clover.resident.position = pip.resident.position + Vector3.RIGHT*.8
	await physics_frame
	check(town.interaction_label() == "Talk","nearby friend offers a third-person interaction")
	town.interact()
	check(town.hud.chat_panel.visible and town.chat_target == pip.resident,"third-person interaction opens the same conversation")
	await tap(town.hud.chat_choices["Funny"])
	var saved_exchange := clover.chat_exchange()
	check(clover.chat_tone == "Funny" and town.home.save_state(),"an in-progress third-person conversation checkpoints its chosen tone")
	town.free()
	open_town()
	check(clover.chat_tone == "Funny" and clover.chat_partner == pip.resident and clover.chat_exchange() == saved_exchange,
		"the pending conversation restores its tone, partner and dialogue")
	for frame in 1200:
		if not clover.chat_response.is_empty():
			break
		await physics_frame
	check(clover.chat_response.contains(saved_exchange[1]) and town.home.friendship_hearts(pip.resident,clover.resident) == 4,"the restored conversation delivers the matching reply and applies its effect exactly once")

	for frame in 5400:
		await physics_frame
		if pip.resident.sitting and clover.resident.sitting:
			break
	check(pip.resident.sitting and clover.resident.sitting,"the friends can share their bench again")
	town.editor.demolish(key)
	check(pip.chat_bench == null and clover.chat_bench == null and not pip.resident.sitting and not clover.resident.sitting,"demolishing an occupied bench safely ends the visit for both friends")
	town.free()
	save_prefix += "-free-time"
	await check_free_time_chats()
	town.free()
	save_prefix = save_prefix.trim_suffix("-free-time")+"-nearby"
	await check_nearby_chat()
	save_prefix = save_prefix.trim_suffix("-nearby")
	save_prefix += "-friend-list"
	await check_friend_list()
	save_prefix = save_prefix.trim_suffix("-friend-list")
	save_prefix += "-home-access"
	await check_home_access()
	save_prefix = save_prefix.trim_suffix("-home-access")
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(save_prefix+suffix)
		DirAccess.remove_absolute(save_prefix+"-free-time"+suffix)
		DirAccess.remove_absolute(save_prefix+"-nearby"+suffix)
		DirAccess.remove_absolute(save_prefix+"-friend-list"+suffix)
	print("Friendships: %d failures · autonomous shared sit after %.1f seconds" % [errors,elapsed])
	quit(1 if errors else 0)
