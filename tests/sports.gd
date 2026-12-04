extends SceneTree

const Town = preload("res://scripts/town.gd")
const Resident = Town.Resident
const Facilities = Town.Facilities

var town: Town
var prefix := "user://test-sports-%s" % OS.get_process_id()
var failures := 0
var capture := OS.get_cmdline_user_args().has("--capture")

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> void:
	town = Town.new()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	town.home.next_decision = 10000.0

func place_near(id: String) -> void:
	var editor := town.editor
	var site: Rect2i = editor.sports_sites[id]
	for i in town.residents.size():
		town.home.routines[town.residents[i]].relocate(editor.center(Vector2i(site.position.x+i,site.end.y+2)))
	town.town_focus = editor.sports_origin(site)
	town.zoom = 11.0
	town._update_camera()

func wait_for_start(id: String) -> bool:
	for frame in 520:
		var session: Dictionary = town.home.sports.sessions.get(id,{})
		if session.is_empty():
			break
		if session.game != null:
			return true
		await physics_frame
	check(false,"Residents walk to "+town.home.facility_type(id))
	return false

func photo(name: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/capybara-"+name+".png")

func run() -> void:
	open_town()
	var editor := town.editor
	var home := town.home
	var types := [Facilities.BASEBALL,Facilities.SOCCER,Facilities.TENNIS,Facilities.SWIMMING]
	var anchors := [Vector2i(-28,-14),Vector2i(-15,-14),Vector2i(1,-14),Vector2i(14,-14)]
	var ids: Array[String] = []
	for i in types.size():
		var type: String = types[i]
		town._build_action("Build")
		check(town.hud.type_choices[type].icon != null,type+" shows a preview in the build picker")
		town._build_action("Type:"+type)
		check(town.structure_type == type and not town.hud.template_button.visible,type+" appears in the build menu")
		town._build_action("Done")
		var id := editor.structure_template(anchors[i],type)
		if id.is_empty() or not home.facility_ready(id):
			check(false,type+" template is ready to use")
			quit(1)
			return
		ids.append(id)
	var leader := town.residents[0]
	var routine = home.routines[leader]
	var baseball := ids[0]
	place_near(baseball)
	town.pick_resident(leader)
	town._select_at(town.camera.unproject_position(editor.sports_origin(editor.sports_sites[baseball])))
	check(town.inspected_facility == baseball,"Clicking the diamond opens the venue panel")
	town._facility_action("Visit")
	check("three available friends" in town.hud.facility_status.text and home.sports.sessions.is_empty(),
		"A short roster gives feedback through the venue panel")
	for label: String in ["Wren","Mochi"]:
		var member := town._spawn_resident(label,label,"c49267",Vector2i.ZERO,false,Vector3.ZERO)
		home.register_resident(member)
	for i in range(1,4):
		home.change_friendship(leader,town.residents[i],3)
	place_near(baseball)
	town._facility_action("Visit")
	check(not town.building,"Starting a game closes Build")
	if not await wait_for_start(baseball):
		quit(1)
		return
	var game = home.sports.sessions[baseball].game
	check(game.players.size() == 4 and town.residents[4] not in game.players,"Only available friends join baseball")
	game.strikeout_turn = 2
	var baseball_events := {}
	var signalled := false
	var slide := false
	var through_first := false
	var caught_photo := false
	var bat_contacts := false
	var walked_off := false
	for frame in 1500:
		home.sports.tick(.035)
		if not home.sports.sessions.has(baseball):
			break
		baseball_events[game.status] = true
		signalled = signalled or (game.tongue.visible and game.players[(game.turn+1)%4].arms[1].rotation.x < -.55)
		var runner: Resident = game.players[game.turn]
		if game.turn != game.strikeout_turn and game.departure < 0.0 and game.status == "Base hit!":
			bat_contacts = bat_contacts or game.ball.global_position.distance_to(game.bat.to_global(Vector3.UP*.36)) < .17
		if game.departure > .70: walked_off = true
		slide = slide or (game.status == "Sliding home!" and runner.visual.rotation.x < -.7)
		through_first = through_first or (game.status == "Through first!" and (runner.position-game.origin).x > game.Model.FIRST.x+.2)
		if not caught_photo and game.status == "Sliding home!" and slide:
			caught_photo = true
			await photo("baseball")
	check(bat_contacts and walked_off,"the baseball reaches the bat and the team walks off after the final turn")
	check(signalled and slide and through_first,"Catcher signals with tongue out and runners overrun first and slide home")
	for call in ["Strike one","Ball one","Strike two","Strike three!","Safe at home!"]:
		check(baseball_events.has(call),"Baseball calls "+call)
	check(not home.sports.sessions.has(baseball),"Baseball finishes after all four take a turn")
	check(routine.sport_id.is_empty() and routine.needs.Fitness == 100.0,"Baseball releases the team and restores fitness")

	var soccer := ids[1]
	place_near(soccer)
	var outing_times := home.sports.next_outing_at.duplicate()
	for id: String in ids:
		if id != soccer:
			home.sports.next_outing_at[id] = home.game_time+60.0
	for member in town.residents:
		var teammate = home.routines[member]
		teammate.needs.Hunger = 85.0
		teammate.needs.Tiredness = 85.0
		teammate.free_time_elapsed = 0.0
	home.next_decision = 0.0
	home.decide(0.0)
	home.next_decision = 10000.0
	check(home.sports.sessions.has(soccer) and home.sports.sessions[soccer].team.size() == 4,
		"The town assembles four friends before the free-time timer runs")
	home.sports.next_outing_at = outing_times
	if not await wait_for_start(soccer):
		quit(1)
		return
	game = home.sports.sessions[soccer].game
	var celebrated := false
	var midfield := false
	var passed := false
	var foot_contact := false
	var goals := {}
	for frame in 850:
		home.sports.tick(.035)
		if not home.sports.sessions.has(soccer):
			break
		passed = passed or "passes" in game.status
		if game.turn == 0 and absf(game.elapsed-.55) < .04:
			var toe: Vector3 = game.players[0].legs[1].to_global(Vector3(0,-.23,.12))
			foot_contact = foot_contact or toe.distance_to(game.ball.global_position) < .17
		if game.status.begins_with("GOAL!"):
			goals[game.status] = true
		if game.held_jersey != null and game.held_jersey.visible:
			var scorer: Resident = game.players[(game.turn/6)*2+1]
			if not celebrated and not scorer.clothing_mesh.visible and scorer.expression == 9:
				celebrated = true
				await photo("soccer")
			midfield = midfield or absf((scorer.position-game.origin).x) < .38
	check(passed and goals.size() == 2 and celebrated and midfield,"Soccer passes, scores for both sides, and celebrates at midfield")
	check(not home.sports.sessions.has(soccer),"Soccer finishes after both teams score")
	check(town.residents.all(func(member): return member.sports_jersey.is_empty() and member.clothing_mesh.visible),
		"Soccer restores regular outfits")

	check(foot_contact,"the ball leaves the first passer’s kicking foot")
	var tennis := ids[2]
	place_near(tennis)
	check(routine.visit_facility(tennis),"The normal visit entry starts tennis")
	if not await wait_for_start(tennis):
		quit(1)
		return
	game = home.sports.sessions[tennis].game
	check(game.players.size() == 4 and game.umpire == town.residents[4],"Doubles recruits a separate spare resident as umpire")
	var dived := false
	var officiated := false
	var racket_contact := false
	for frame in 1450:
		home.sports.tick(.035)
		if not home.sports.sessions.has(tennis):
			break
		if game.turn == 0 and absf(game.elapsed-.38) < .04:
			racket_contact = racket_contact or game.ball.global_position.distance_to(game.gear[0].to_global(Vector3.UP*.38)) < .15
		if not dived and game.players.any(func(member): return absf(member.visual.rotation.z) > .9):
			dived = true
			await photo("tennis")
		officiated = officiated or (game.status.begins_with("Umpire calls:") and game.umpire.position.y > .8)
	check(racket_contact,"the serve leaves the strings of the racket")
	check(dived and officiated,"Tennis has diving returns and a seated umpire calls the score")
	check(not home.sports.sessions.has(tennis),"Tennis ends when one side wins a game")
	home.change_friendship(leader,town.residents[2],-3)
	home.change_friendship(leader,town.residents[3],-3)
	for member in town.residents.slice(2):
		home.routines[member].chooses_own_activities = false
	place_near(tennis)
	check(routine.visit_facility(tennis) and home.sports.sessions[tennis].team.size() == 2
		and home.sports.sessions[tennis].official == null,"Tennis can play singles without an umpire")
	routine.request("Play")
	check(not home.sports.sessions.has(tennis) and home.routines[town.residents[1]].sport_id.is_empty(),
		"A new resident action releases a waiting group")
	routine.cancel("Play")

	var pool := ids[3]
	place_near(pool)
	town.pick_resident(leader)
	leader.position = editor.center(Vector2i(editor.sports_sites[pool].position.x+1,editor.sports_sites[pool].end.y-1))
	town.set_view(Town.View.PLAY)
	check(town.interaction_label() == "Swim laps","Lap swimming has a nearby Play-as action")
	town.interact()
	if not await wait_for_start(pool):
		quit(1)
		return
	town.set_view(Town.View.TOWN)
	game = home.sports.sessions[pool].game
	var strokes := {}
	var jumped := false
	var safe_save := false
	var reached_ends: Array[int] = []
	for frame in 850:
		home.sports.tick(.035)
		if not home.sports.sessions.has(pool):
			break
		if game.status == "Dive!" and leader.visual.position.y > .45:
			jumped = true
		if game.status.begins_with("Lap"):
			if not strokes.has(game.status) and "Backstroke" in game.status and strokes.size() == 1:
				await photo("swimming")
			strokes[game.status] = true
			var z: float = leader.position.z-game.origin.z
			var end := 1 if z > 3.0 else (-1 if z < -3.0 else 0)
			if end != 0 and (reached_ends.is_empty() or end != reached_ends.back()):
				reached_ends.append(end)
			var saved: Vector3 = routine.snapshot().position
			safe_save = safe_save or not editor.lap_water.has(editor.cell_at(saved))
	check(jumped and strokes.size() == 6 and reached_ends == [1,-1,1,-1,1,-1,1] and safe_save,
		"Swimmer dives from the block and completes three down-and-back laps using both strokes")
	check(not leader.wearing_swimsuit and leader.position.y == 0.0 and routine.message == "3 laps complete!",
		"Swimmer returns to the deck in their original outfit")

	place_near(pool)
	for type: String in types:
		routine.next_outing[type] = 10000.0
	routine.next_outing.erase(Facilities.SWIMMING)
	routine.retry = 0.0
	routine.free_time_elapsed = 0.0
	routine.needs.Hunger = 85.0
	routine.needs.Tiredness = 85.0
	home.sports.next_outing_at.erase(pool)
	home.next_decision = 0.0
	home.decide(0.0)
	home.next_decision = 10000.0
	check(home.sports.sessions.has(pool),"Residents can choose sports during free time")
	if await wait_for_start(pool):
		var swimmer: Resident = home.sports.sessions[pool].team[0]
		check(swimmer.wearing_swimsuit and swimmer.head_space.has_node("SwimmingCap"),"The swimmer wears a swimming cap")
		editor.remove_structure(pool,[])
		check(not home.sports.sessions.has(pool) and not swimmer.wearing_swimsuit and home.routines[swimmer].sport_id.is_empty(),
			"Removing an active pool cancels the swim and restores the outfit")
		editor.undo()
		check(home.facility_ready(pool),"Undo restores the pool")

	town._build_action("Build")
	check(town.hud.type_choices[Facilities.SKATING].icon != null,"The rink has a build picker preview")
	town._build_action("Type:"+Facilities.SKATING)
	check(not town.hud.template_button.visible and Facilities.RINK_ACCESSORIES.all(func(item):
		return item in town.build_options("Facilities")),"The rink offers manual placement and both accessories")
	town._build_action("Done")
	var rink := editor.structure_template(Vector2i(26,-14),Facilities.SKATING,true,1)
	check(not rink.is_empty() and home.facility_ready(rink)
		and not Facilities.TYPES[Facilities.SKATING].has("role"),"The rotated rink opens without an attendant")
	if rink.is_empty() or not editor.sports_sites.has(rink):
		quit(1)
		return
	var props: Array[Vector4i] = []
	for key: Vector4i in editor.pieces:
		if editor.pieces[key][0] in Facilities.RINK_ACCESSORIES:
			props.append(key)
	check(props.size() == 2 and editor.pieces[props[0]][0] != editor.pieces[props[1]][0],
		"The template includes one snack bar and one skate hire desk")
	var rink_site: Rect2i = editor.sports_sites[rink]
	for key in props:
		editor.demolish(key)
		check(not editor.pieces.has(key) and home.facility_ready(rink),"Accessories can be removed independently")
	check(editor.sports_sites.get(rink) == rink_site,"Moving accessories leaves the rink in place")
	for key in props:
		editor.undo()
	if props.size() == 2:
		var bar_key: Vector4i = props.filter(func(key): return editor.pieces[key][0] == Facilities.RINK_SNACK_BAR)[0]
		var moved_key := bar_key+Vector4i(0,0,-1,0)
		editor.grab(bar_key)
		editor.aim(editor.center(Vector2i(moved_key.y,moved_key.z)))
		editor.commit()
		check(not editor.pieces.has(bar_key) and editor.pieces.get(moved_key,[""])[0] == Facilities.RINK_SNACK_BAR
			and editor.sports_sites.get(rink) == rink_site,"The snack bar can move through the normal Build tools")
		editor.undo()
	place_near(rink)
	town.pick_resident(leader)
	leader.position = editor.center(rink_site.position+Vector2i(4,8))
	leader.wear_shoes(leader.Shoes.BOOTS,Vector3i.ZERO)
	town.set_view(Town.View.PLAY)
	check(town.interaction_label() == "Roller skate","The rink offers a Play-as skating action")
	town.interact()
	if not await wait_for_start(rink):
		quit(1)
		return
	town.set_view(Town.View.TOWN)
	game = home.sports.sessions[rink].game
	check(game.players == [leader] and game.umpire == null and game.gear.size() == 2
		and leader.shoe_mounts.all(func(mount): return not mount.visible),"Only the skater joins and wears temporary roller skates")
	var laps := {}
	var track: Rect2i = rink_site.grow(-1)
	var stayed_on_track := true
	for frame in 620:
		home.sports.tick(.035)
		if not home.sports.sessions.has(rink):
			break
		if game.status.begins_with("Skating"):
			stayed_on_track = stayed_on_track and track.has_point(editor.cell_at(leader.position))
			if capture and not laps.has(game.status) and laps.size() == 1:
				town.hud.hide()
				await photo("roller-skating")
				town.hud.show()
			laps[game.status] = true
	check(laps.size() == 2 and stayed_on_track and routine.message == "2 laps complete!"
		and routine.sport_id.is_empty(),"The skater completes two laps inside the rink")
	check(leader.shoes == leader.Shoes.BOOTS and game.gear.all(func(skate): return not is_instance_valid(skate))
		and leader.shoe_mounts.all(func(mount): return mount.visible),"Finishing restores the resident’s footwear")
	routine.retry = 0.0
	check(routine.visit_facility(rink),"A venue visit can start another skating session")
	if await wait_for_start(rink):
		game = home.sports.sessions[rink].game
		editor.remove_structure(rink,[])
		check(not home.sports.sessions.has(rink) and routine.sport_id.is_empty()
			and game.gear.all(func(skate): return not is_instance_valid(skate)),"Removing the rink releases the skater")
		editor.undo()
	ids.append(rink)
	town.free()
	open_town()
	check(ids.all(func(id): return town.home.facility_ready(id)),"All saved venues reopen ready to play")
	check(props.all(func(key): return town.editor.pieces.get(key,[""])[0] in Facilities.RINK_ACCESSORIES),
		"The rink accessories survive saving and reopening")
	town.free()
	for extension in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix+extension))
	print("Sports failures: ",failures)
	quit(1 if failures else 0)
