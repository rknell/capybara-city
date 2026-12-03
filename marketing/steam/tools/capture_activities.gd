extends SceneTree
## Real game/UI captures, staged in an isolated profile without marketing overlays.
const Town = preload("res://scripts/town.gd")
const Showcase = preload("res://scripts/title_city.gd")
const OUT = "res://marketing/steam/assets/screenshots/"
var town: Town
var viewport: SubViewport

func _initialize() -> void:
	call_deferred("run")

func shot(filename: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var result := viewport.get_texture().get_image().save_png(OUT+filename+".png")
	if result != OK:
		printerr("Capture failed: "+filename)
		quit(1)
	print("Saved "+filename)

func frame_at(tile: Vector2i, zoom: float) -> void:
	town.town_focus = town.editor.center(tile)
	town.zoom = zoom
	town._update_camera()
	town._update_cutaways()

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	viewport = SubViewport.new()
	viewport.size = Vector2i(1920,1080)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := Control.new()
	viewport.add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var showcase := Showcase.new()
	stage.add_child(showcase)
	showcase.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	town = showcase.town
	showcase.set_process(false)
	var roofs := showcase.roofs.duplicate()
	town.reparent(viewport)
	stage.queue_free()
	town.showcasing = false
	town.city_name = "Blossom Crossing"
	town.editor.path = "user://activity.plots"
	town.home.path = "user://activity.home"
	town.wardrobe_save_path = "user://activity.wardrobe"
	town.set_physics_process(false)
	town.intro_active = false
	town.hud.show()
	town.hud.intro_panel.hide()
	town.hud.build_prompt_panel.hide()
	var editor := town.editor
	var cottage := ""
	for id: String in editor.structures:
		if editor.structures[id].cell == Vector2i(-15,2):
			cottage = id
	for area: Rect2i in roofs:
		if area.has_point(Vector2i(-15,2)):
			roofs[area].hide()
	var depot_id := editor.structure_template(Vector2i(20,4),Town.Facilities.BUS_DEPOT)
	await create_timer(1).timeout
	if "--evening-only" in OS.get_cmdline_user_args():
		await evening_shots()
		quit()
		return
	if "--customisation-only" not in OS.get_cmdline_user_args():
		# An L-shaped footprint, with the existing furnished cottage and garden nearby.
		town._build_action("Build")
		town.use_structure(Town.Facilities.HOME,cottage)
		town._build_action("Redraw shape")
		var tiles := town.shape_draft.stroke(Vector2i(-17,3),Vector2i(-16,5),false,Vector2i(6,4),false)
		town.shape_draft.accept(tiles)
		town.shape_draft.display(tiles)
		town._show_shape_tools()
		frame_at(Vector2i(-13,5),10.0)
		await shot("activity-01-building-shape")
		# The normal building flow: finish the shape, then choose the entrance.
		town._shape_action("Use shape")
		await shot("activity-02-building-walls")
		town._build_action("Done")
		town._build_action("Build")
		town.use_structure(Town.Facilities.HOME,cottage)
		town._build_action("Furniture",true,true)
		frame_at(Vector2i(-13,4),9.0)
		await shot("activity-03-furniture-catalogue")
		town._build_action("Appliances",true,true)
		await shot("activity-04-appliance-catalogue")
		town._build_action("Done")
	town.select_index(1)
	town.pick_resident(town.residents[3])
	town.residents[3].wear(false,Town.Resident.CLOTHES.find("Blossom cardigan"))
	town.residents[3].wear(true,0)
	town.residents[3].set_expression(Town.Resident.EXPRESSIONS.find("Happy"))
	town.set_view(Town.View.DRESS)
	town.hud.creator_angle = -.25
	await shot("activity-05-dressing")
	town.hud.creator.hide()
	town.hud.creator_resident = null
	town.set_view(Town.View.TOWN)
	frame_at(Vector2i(-13,4),10.0)
	# Same native makeup editor used at a staffed salon. No screenshot retouching.
	var guest := town.residents[3]
	town.salon.open([guest],guest)
	town.salon.waiting(guest)
	town.salon.start(guest)
	await process_frame
	await process_frame
	var area := town.salon.canvas.get_global_rect()
	for point in [Vector2(.25,.53),Vector2(.74,.53)]:
		town.salon.last_point = Vector2.INF
		town.salon._stroke(area.position+point*area.size,true,true)
		town.salon._stroke(area.position+point*area.size,false)
	await shot("activity-06-makeup")
	town.salon.stop()
	if depot_id.is_empty() or not town.home.bus.depots.has(depot_id):
		printerr("Bus depot could not be placed")
		quit(1)
		return
	var driver := town.residents[0]
	var service = town.home.bus
	var depot: Dictionary = service.depots[depot_id]
	town.home.assign_facility(depot_id,driver,true)
	var routine = town.home.routines[driver]
	routine.queue.clear()
	routine.chooses_own_activities = false
	driver.stand()
	driver.position = depot.bay
	town.home.game_time = 9*town.home.HOUR
	for i in 180:
		service.prepare_driver(depot,driver,1.0/60)
		if driver.sitting:
			break
	if not driver.sitting:
		printerr("Bus driver did not board")
		quit(1)
		return
	depot.pending = 1
	service.tick(.05,town.home.game_time)
	for index in [2,4]:
		var passenger := town.residents[index]
		home_clear_passenger(passenger)
		service.waiting[passenger] = {"drop":depot.route.size()-1,"rejoin":0,"message":"Walking around town"}
		service.board(passenger,depot)
	town.select_index(0)
	town.set_view(Town.View.FOLLOW)
	town._update_home_card()
	town.set_process(false)
	town.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	town.camera.size = 7.4
	var target: Vector3 = depot.bus.global_position+Vector3.UP*.55
	town.camera.look_at_from_position(target+Vector3(4,3,6),target)
	await shot("activity-07-town-bus")
	quit()

func home_clear_passenger(member: Town.Resident) -> void:
	var routine = town.home.routines[member]
	routine.stop_using()
	routine.queue.clear()
	routine.waypoints.clear()
	member.stand()

func evening_shots() -> void:
	# The real sunset scheduler seats a pair together and supplies the cuddle animation.
	var home := town.home
	var watchers: Array = []
	for index in town.residents.size():
		var routine = home.routines[town.residents[index]]
		routine.stop_using()
		routine.queue.clear()
		routine.waypoints.clear()
		routine.chooses_own_activities = index in [3,6]
		if index in [3,6]:
			watchers.append(routine)
			routine.work_id = ""
			routine.visit_id = ""
			routine.outing_partner = null
			routine.needs.Tiredness = 95.0
	home.bus.dismount(town.residents[0])
	home.change_friendship(watchers[0].resident,watchers[1].resident,home.MAX_HEARTS)
	home.game_time = 17.75*home.HOUR
	# Place the pair near a west-facing bench using the game's own placement tool.
	var bench_cell := Vector2i(-7,11)
	var layout := town.editor.pieces.duplicate()
	var bench_key := Vector4i(0,bench_cell.x,bench_cell.y,1)
	layout[bench_key] = ["Bench",2]
	town.editor.apply(layout)
	for routine in watchers:
		routine.resident.position = town.editor.center(bench_cell+Vector2i(0,-1))
	home.schedule_sunset_watch()
	if watchers[0].slot.has("sunset_partner"):
		for routine in watchers:
			routine.resident.position = town.editor.center(routine.slot.at)
			routine.waypoints.assign([routine.resident.position])
			routine.tick(1.0/60,Vector3.ZERO)
			routine.tick(1.0/60,Vector3.ZERO)
		home.game_time = (Town.TownSky.SUNSET_HOUR+.025)*home.HOUR
		for i in 120:
			for routine in watchers:
				routine.tick(1.0/60,Vector3.ZERO)
		town._update_daylight(true)
		town.pick_resident(watchers[0].resident)
		town.set_view(Town.View.FOLLOW)
		town.hud.card.hide()
		town.camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		town.camera.fov = 48
		var target: Vector3 = watchers[0].resident.position.lerp(watchers[1].resident.position,.5)+Vector3.UP*.65
		town.camera.look_at_from_position(target-Town.TownSky.WEST*4+Vector3.UP*1.0,target+Town.TownSky.WEST*1.2)
		await shot("activity-08-sunset-together")
	# After-dark windows, lanterns and player-set coloured room lights.
	town.set_view(Town.View.TOWN)
	home.game_time = 22*home.HOUR
	town._update_daylight(true)
	town._update_automatic_room_lights()
	frame_at(Vector2i(0,4),17.0)
	await shot("activity-09-lantern-lit-town")
	var light_key := Vector4i(0,-14,3,town.editor.CEILING_LAYER)
	if town.editor.fixture_light(light_key) != null:
		town.editor.fixture_light(light_key).visible = true
		town.editor.update_fixture_light(light_key,80,town.HUD.LIGHT_COLOURS["Rose"])
		frame_at(Vector2i(-13,4),8.5)
		town._open_light(light_key)
		await shot("activity-12-room-lighting-controls")
		town._close_light()
	town.arcade_games.open("Claw machine")
	town.arcade_games.reset()
	await create_timer(.6).timeout
	await shot("activity-10-plush-claw")
	town.arcade_games.close()
	await home_activities()

func home_activities() -> void:
	var editor := town.editor
	var home := town.home
	var layout := editor.pieces.duplicate()
	# Use the empty west wing of the redesigned cottage as a cosy movie nook.
	var tiles := editor.rectangle_tiles(Rect2i(-17,2,8,5))
	var cottage := ""
	for id: String in editor.structures:
		if editor.structures[id].cell == Vector2i(-15,2):
			cottage = id
	if not cottage.is_empty():
		editor.commit_building_shape(Town.Facilities.HOME,cottage,tiles,0,true,100)
	layout = editor.pieces.duplicate()
	var couch := Vector4i(0,-17,3,1)
	var screen := Vector4i(0,-17,6,1)
	layout[couch] = ["Velvet couch",0]
	layout[screen] = [Town.Facilities.TV,2]
	var counter := Vector4i(0,-10,3,1)
	layout[counter] = [Town.Facilities.COUNTERS[1],0]
	var appliance := counter+editor.COUNTERTOP_OFFSET
	layout[appliance] = ["Stand mixer",0]
	editor.apply(layout)
	var host := town.residents[3]
	var guest := town.residents[6]
	for member in [host,guest]:
		var routine = home.routines[member]
		routine.stop_using()
		routine.queue.clear()
		routine.waypoints.clear()
		routine.visit_id = ""
		routine.work_id = ""
		routine.outing_partner = null
		routine.chooses_own_activities = false
		member.stand()
	var first = home.routines[host]
	host.position = editor.center(Vector2i(-10,4))
	town.pick_resident(host)
	town.set_view(Town.View.FOLLOW)
	first.use_nearby(home.Routine.COOK,{"key":appliance,"at":Vector2i(-10,4),"face":Vector2i(-10,3),"id":""})
	for i in 75:
		first.tick(1.0/60,Vector3.ZERO)
	town.follow_zoom = 6.8
	town._update_camera()
	town._update_home_card()
	await shot("activity-13-baking-at-home")
	first.stop_using()
	first.queue.clear()
	first.direct_fixture = null
	host.position = editor.center(Vector2i(-17,4))
	guest.position = editor.center(Vector2i(-16,4))
	home.change_friendship(host,guest,home.MAX_HEARTS)
	home.controlled = null
	if home.start_friendly_visit(first,Town.Facilities.MOVIE_NIGHT):
		for routine in [first,home.routines[guest]]:
			if not routine.slot.is_empty():
				routine.resident.position = editor.center(routine.slot.at)
				routine.waypoints.assign([routine.resident.position])
		for i in 100:
			for routine in [first,home.routines[guest]]:
				routine.tick(1.0/60,Vector3.ZERO)
		town.set_view(Town.View.TOWN)
		town.hud.card.hide()
		frame_at(Vector2i(-15,4),8.0)
		await shot("activity-14-movie-night")
	town.arcade_games.open(Town.Facilities.MANDARIN_ROLL)
	await shot("activity-11-mandarin-roll")
	town.arcade_games.close()
