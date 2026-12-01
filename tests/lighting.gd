extends SceneTree

const TOWN = preload("res://scenes/town.tscn")
const Town = preload("res://scripts/town.gd")
const Bird = preload("res://scripts/bird.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func floor_brightness(town: Town, tile: Vector2i) -> float:
	if DisplayServer.get_name() == "headless":
		return 0.0
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var point := town.camera.unproject_position(town.editor.center(tile) + Vector3.UP*.08)
	return image.get_pixelv(Vector2i(root.get_final_transform() * point)).get_luminance()

func tap(at: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		root.push_input(event,true)

func run() -> void:
	var town: Town = TOWN.instantiate()
	var prefix := "user://lighting-test-%d" % OS.get_process_id()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.hud.hide()
	var editor := town.editor
	var tile := Vector2i(2,2)
	var floor_key := Vector4i(0,tile.x,tile.y,0)
	var window := Vector4i(0,2,1,3)
	var lamp := Vector4i(0,3,2,1)
	var table := Vector4i(0,3,3,1)
	var lantern := table+editor.COUNTERTOP_OFFSET
	var ceiling := Vector4i(0,2,3,editor.CEILING_LAYER)
	var ceiling_styles := Town.Facilities.CEILING_LIGHTS
	var lit_tile := editor.center(tile)
	town.camera.size = 7.0
	town.camera.look_at_from_position(lit_tile+Vector3(0,9,2),lit_tile)
	editor.structure_template(Vector2i(1,1),Town.Facilities.HOME)
	town.structure_type = Town.Facilities.GROCERY
	check(Town.Facilities.LIGHTS[0] in town.build_options("Appliances"),"businesses can place lights from Appliances")
	var floor_mesh: MeshInstance3D = editor.nodes[floor_key].get_child(0)
	check(editor.window_light.visible and floor_mesh.layers & editor.DAYLIT_ROOM_LAYER != 0,"the exterior window admits daylight")
	var daylit := await floor_brightness(town,tile)
	var far_daylit := await floor_brightness(town,Vector2i(3,3))
	if DisplayServer.get_name() != "headless":
		check(absf(daylit-far_daylit) < .04,"daylight brightens the floor evenly across the room")

	var next := editor.pieces.duplicate()
	next[window] = ["Wall",0]
	next[Vector4i(0,4,4,3)] = ["Wall",0]
	editor.apply(next)
	check(floor_mesh.layers & editor.DAYLIT_ROOM_LAYER == 0,"replacing the window removes its daylight")
	check(floor_mesh.layers & town.neighborhood.sun.light_cull_mask == 0,"enclosed floors are out of direct sun")
	var windowless := await floor_brightness(town,tile)
	for style: String in editor.WINDOWS.slice(1):
		check(style in town.build_options("Walls"),"%s is in the wall catalogue" % style)
		editor.tool = style
		editor.aim(editor.center(Vector2i(window.y,window.z))+Vector3.FORWARD*.39)
		editor.commit()
		check(editor.pieces[window][0] == style and floor_mesh.layers & editor.DAYLIT_ROOM_LAYER != 0,
			"%s replaces the wall and admits daylight" % style)
		if DisplayServer.get_name() != "headless":
			check(await floor_brightness(town,tile) > windowless+.05,"%s brightens the room" % style)
		editor.undo()
	editor.undo()
	check(floor_mesh.layers & editor.DAYLIT_ROOM_LAYER != 0,"undo restores the window and its light")
	town.home.game_time = 22*town.home.HOUR
	town._update_daylight()
	check(editor.window_light.visible and town.daylight > 0.0 and town.daylight < .5,"windows admit dim twilight before midnight")
	town.home.game_time = town.home.DAY
	town._update_daylight()
	check(not editor.window_light.visible,"the window stops lighting the room at midnight")
	var night := await floor_brightness(town,tile)
	editor.tool = ceiling_styles[0]
	editor.aim(editor.center(Vector2i(8,5)))
	check(editor.target == editor.NONE,"ceiling lights need an enclosed room")
	editor.aim(lit_tile)
	editor.commit()
	check(not editor.occupied_cells.has(tile),"a ceiling light leaves the floor clear for walking")
	if DisplayServer.get_name() != "headless":
		check(await floor_brightness(town,tile) > night+.05,"a ceiling light brightens the floor underneath it")
	editor.undo()
	editor.tool = Town.Facilities.LAMPS[0]
	editor.aim(editor.center(Vector2i(lamp.y,lamp.z)))
	editor.commit()
	var glow: OmniLight3D = editor.nodes[lamp].get_node("LampGlow")
	check(glow.light_cull_mask == editor.INDOOR_LIGHT_LAYER and glow.visible,"a new indoor lamp starts on")
	check(is_equal_approx(glow.light_energy,editor.MAX_LAMP_ENERGY*.5),"indoor fixtures default to half intensity")
	editor.toggle_room_lights(town.home.graph.enclosed[Vector2i(lamp.y,lamp.z)])
	next = editor.pieces.duplicate()
	next[table] = [Town.Facilities.SIDE_TABLE,0]
	editor.apply(next)
	var tabletop: Vector3 = editor.nodes[table].position+Vector3.UP*editor.surface_height(Town.Facilities.SIDE_TABLE)
	editor.tool = Town.Facilities.LIGHTS[0]
	town._aim_build(town.camera.unproject_position(tabletop))
	check(editor.target == lantern and editor.preview.get_child(0).position.is_equal_approx(tabletop),
		"aiming at a table previews the small light at tabletop height")
	editor.commit()
	var second_glow: OmniLight3D = editor.nodes[lantern].get_node("LampGlow")
	check(not glow.visible and not second_glow.visible,"adding a fixture respects the room's off switch")
	var spot := town.camera.unproject_position(editor.nodes[lamp].position+Vector3.UP*.97)
	town.hud.show()
	tap(spot)
	await process_frame
	check(town.hud.light_panel.visible,"tapping a lamp opens its controls")
	check(is_equal_approx(town.hud.light_panel.get_global_rect().end.y,root.get_visible_rect().end.y-20),
		"the lighting controls sit at the bottom of the screen")
	var rose: Color = town.HUD.LIGHT_COLOURS["Rose"]
	tap(town.hud.light_dim.get_global_rect().get_center())
	tap(town.hud.light_colours[rose].get_global_rect().get_center())
	check(is_equal_approx(glow.light_energy,editor.MAX_LAMP_ENERGY*.4) and glow.light_color.is_equal_approx(rose),
		"the intensity and colour controls update the chosen lamp")
	check(is_equal_approx(second_glow.light_energy,editor.MAX_LAMP_ENERGY*.5) and not second_glow.light_color.is_equal_approx(rose),
		"the other fixture keeps its own settings")
	tap(town.hud.light_switch.get_global_rect().get_center())
	check(glow.visible and second_glow.visible,"the room switch turns on both fixtures")
	tap(town.hud.light_switch.get_global_rect().get_center())
	check(not glow.visible and not second_glow.visible,"the room can be switched off again")
	tap(town.hud.light_switch.get_global_rect().get_center())
	town._close_light()
	town.hud.hide()
	var lamplit := await floor_brightness(town,tile)
	if DisplayServer.get_name() != "headless":
		check(daylit > windowless+.05,"rendered window light brightens the floor")
		check(lamplit > night+.05,"rendered lamp light brightens the floor at night")

	next = editor.pieces.duplicate()
	var partition := {}
	for z in range(1,4):
		var wall := Vector4i(0,3,z,2)
		next[wall] = ["Wall",0]
		partition[wall] = true
	editor.apply(next)
	editor.set_wall_cutaways(partition)
	var next_room := await floor_brightness(town,tile)
	if DisplayServer.get_name() != "headless":
		check(next_room < lamplit-.05,"lowered walls still block lamplight from the next room")
	editor.undo()

	next = editor.pieces.duplicate()
	next.erase(Vector4i(0,1,2,2))
	var history_size := editor.history.size()
	editor.apply(next)
	check(editor.history.size() == history_size and editor.pieces.has(Vector4i(0,1,2,2)),
		"removing a perimeter wall keeps the enclosure and undo history intact")
	check(glow.light_cull_mask == editor.INDOOR_LIGHT_LAYER and floor_mesh.layers & town.neighborhood.sun.light_cull_mask == 0,
		"the protected floor and lamp stay indoors")
	next = editor.pieces.duplicate()
	next[window] = ["Arch window",0]
	editor.apply(next)
	check(editor.update_fixture_light(lantern,60,rose),"a tabletop light can save a custom intensity and colour")
	var above_table := Vector4i(0,table.y,table.z,editor.CEILING_LAYER)
	editor.tool = ceiling_styles[1]
	town._aim_build(town.camera.unproject_position(editor.center(Vector2i(table.y,table.z))))
	editor.commit()
	check(editor.pieces.has(above_table) and editor.pieces.has(lantern)
		and editor.occupied_cells[Vector2i(table.y,table.z)] == table,"ceiling, tabletop and floor fixtures share a tile")
	editor.aim(editor.center(Vector2i(table.y,table.z)))
	check(editor.target == editor.NONE,"only one ceiling fixture fits per tile")
	editor.grab(above_table)
	editor.aim(editor.center(Vector2i(ceiling.y,ceiling.z)))
	editor.commit()
	check(editor.pieces.has(ceiling) and not editor.pieces.has(above_table),"ceiling lights can move independently")
	editor.replace_style(ceiling,ceiling_styles[2])
	editor.grab(ceiling)
	editor.rotate_in_place()
	editor.cancel()
	check(editor.pieces[ceiling] == [ceiling_styles[2],1],"track lights can replace and rotate a ceiling fixture")
	editor.demolish(ceiling)
	check(not editor.pieces.has(ceiling),"ceiling fixtures can be demolished")
	editor.undo()
	var ceiling_spot := town.camera.unproject_position(editor.nodes[ceiling].position+Vector3.DOWN*.031)
	town.hud.show()
	tap(ceiling_spot)
	check(town.hud.light_panel.visible and town.light_key == ceiling,"tapping a ceiling light opens its controls")
	town._close_light()
	check(editor.update_fixture_light(ceiling,70,rose),"ceiling light settings can be saved")
	editor.toggle_room_lights(town.home.graph.enclosed[Vector2i(lamp.y,lamp.z)])
	town.free()

	town = TOWN.instantiate()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	var reloaded_glow: OmniLight3D = town.editor.nodes[lamp].get_node("LampGlow")
	check(town.editor.pieces[window][0] == "Arch window" and not reloaded_glow.visible
		and is_equal_approx(reloaded_glow.light_energy,town.editor.MAX_LAMP_ENERGY*.4) and reloaded_glow.light_color.is_equal_approx(rose),
		"reloading the layout restores the window, the room switched off, and lamp settings")
	var reloaded_lantern: OmniLight3D = town.editor.nodes[lantern].get_node("LampGlow")
	check(not reloaded_lantern.visible and is_equal_approx(reloaded_lantern.light_energy,town.editor.MAX_LAMP_ENERGY*.6)
		and reloaded_lantern.light_color.is_equal_approx(rose),"tabletop lighting settings survive reload")
	var reloaded_ceiling: OmniLight3D = town.editor.nodes[ceiling].get_node("LampGlow")
	check(not reloaded_ceiling.visible and is_equal_approx(reloaded_ceiling.light_energy,town.editor.MAX_LAMP_ENERGY*.7)
		and reloaded_ceiling.light_color.is_equal_approx(rose),"ceiling lighting settings and power survive reload")
	town.selected = town.residents[0]
	town.selected.position = town.editor.center(Vector2i(ceiling.y,ceiling.z))
	town.view = Town.View.PLAY
	check(town.interaction_target().get("action") == "Room lights","Play as offers the switch underneath a ceiling fixture")
	town.interact()
	check(reloaded_ceiling.visible and reloaded_lantern.visible,"the room switch powers ceiling and tabletop lights together")
	town.view = Town.View.TOWN
	town.home.game_time = town.home.CLOSING
	town._update_daylight()
	var outside := town.editor.center(Vector2i(8,5))
	for resident in town.residents:
		resident.position = outside
	town.residents[0].position = lit_tile
	town.residents[1].position = lit_tile
	town._update_automatic_room_lights()
	check(reloaded_glow.visible and reloaded_lantern.visible and reloaded_ceiling.visible,
		"residents arriving in a dark room turn its lights on together")
	town.residents[0].position = outside
	town._update_automatic_room_lights()
	check(reloaded_glow.visible,"the lights stay on while a resident is still in the room")
	town.residents[1].position = outside
	town._update_automatic_room_lights()
	check(not reloaded_glow.visible and not reloaded_lantern.visible and not reloaded_ceiling.visible,
		"the last resident to leave turns all lights off")
	town.residents[0].position = lit_tile
	town._update_automatic_room_lights()
	town.home.game_time = town.home.DAY+town.home.MORNING
	town._update_daylight()
	town._update_automatic_room_lights()
	check(not reloaded_glow.visible and town.editor.window_light.visible,"morning daylight switches off lights in the occupied room")
	town.free()
	var legacy := ConfigFile.new()
	check(legacy.load(prefix+".plots") == OK,"load a layout for the legacy switch test")
	legacy.erase_section_key("lighting","unpowered_fixtures")
	legacy.set_value("lighting","powered_fixtures",[lamp])
	check(legacy.save(prefix+".plots") == OK,"write the legacy switch format")
	town = TOWN.instantiate()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	check(town.editor.nodes[lamp].get_node("LampGlow").visible and town.editor.nodes[lantern].get_node("LampGlow").visible,
		"legacy saves keep the whole room on if any fixture was powered")
	check_bench_light(town)
	await check_lit_path(town)
	check_bird_schedule(town)
	check_upper_story_light(town,tile)
	await check_venue_lighting_preview(town,tile)
	town.free()
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	print("Lighting failures: ",failures)
	quit(failures)

func check_venue_lighting_preview(town: Town, other_room: Vector2i) -> void:
	var editor := town.editor
	town.set_physics_process(false)
	town.home.game_time = town.home.DAY
	town._update_daylight()
	var origin := Vector2i(13,8)
	var id := editor.structure_template(origin,Town.Facilities.GROCERY)
	check(not id.is_empty() and not town.home.facility_configured(id),"set up a grocery without a worker")
	if id.is_empty():
		return
	var tile := origin+Vector2i(1,1)
	var floor_mesh: MeshInstance3D = editor.nodes[Vector4i(0,tile.x,tile.y,0)].get_child(0)
	var other_floor: MeshInstance3D = editor.nodes[Vector4i(0,other_room.x,other_room.y,0)].get_child(0)
	town.town_focus = editor.center(tile)
	town._build_action("Build")
	town.use_structure(Town.Facilities.GROCERY,id)
	town._update_automatic_room_lights()
	check(editor.build_window_light.visible and floor_mesh.layers & editor.BUILD_WINDOW_LAYER != 0,
		"an unfinished venue previews daytime window lighting at midnight")
	check(not editor.window_light.visible and other_floor.layers & editor.DAYLIT_ROOM_LAYER != 0,
		"other rooms keep their normal night lighting")
	var with_window := await floor_brightness(town,tile)
	var next := editor.pieces.duplicate()
	next[Vector4i(0,origin.x+1,origin.y,3)] = ["Wall",0]
	editor.apply(next)
	check(editor.build_fill_light.visible and not editor.build_window_light.visible
		and floor_mesh.layers & editor.BUILD_FILL_LAYER != 0,"removing the window leaves a softer default light")
	var without_window := await floor_brightness(town,tile)
	town._build_action("Done")
	check(not editor.build_fill_light.visible and floor_mesh.layers & editor.BUILD_FILL_LAYER == 0
		and not town.home.facility_ready(id),"leaving Build restores night lighting and the venue stays closed")
	if DisplayServer.get_name() != "headless":
		var without_preview := await floor_brightness(town,tile)
		check(with_window > without_window+.05 and without_window > without_preview+.05,
			"open-hours window light and the windowless preview both brighten the floor")

func check_upper_story_light(town: Town, tile: Vector2i) -> void:
	var editor := town.editor
	var upper := tile+editor.STORY_OFFSET
	var id := editor.structure_template(Vector2i(1,1)+editor.STORY_OFFSET,Town.Facilities.HOME)
	check(not id.is_empty(),"the lighting test builds an upper story")
	town.hud.hide()
	for marker: Button in town.hud.workplace_markers.get_children():
		marker.hide()
	town.use_structure(Town.Facilities.HOME,id)
	town.building = true
	town._build_action("Appliances")
	town._build_action(Town.Facilities.CEILING_LIGHTS[0])
	var point := town.camera.unproject_position(editor.center(upper)+Vector3.UP*.06)
	town._begin_build(point)
	town._finish_placement(point,false)
	var key := Vector4i(0,upper.x,upper.y,editor.CEILING_LAYER)
	var model: Node3D = editor.nodes.get(key)
	check(model != null and is_equal_approx(model.position.y,editor.STORY_HEIGHT+editor.CEILING_HEIGHT),
		"placing a ceiling light in Build uses the selected story's mounting height (%s)" % editor.status)
	town._build_action("Done")
	if model != null:
		editor.show_story(0)
		check(not model.visible,"upper ceiling lights are hidden when editing the ground story")
		editor.show_story(-1)

func check_bird_schedule(town: Town) -> void:
	var editor := town.editor
	var home := town.home
	home.game_time = 22.0*home.HOUR
	town._update_daylight()
	var birdhouse := Vector4i(0,18,-13,1)
	var layout := editor.pieces.duplicate()
	layout[birdhouse] = ["Birdhouse",0]
	editor.apply(layout)
	var bird: Bird
	for child: Node in editor.nodes[birdhouse].get_children():
		if child is Bird and child.index == 0:
			bird = child
			break
	check(bird != null,"the placed birdhouse has a live bird")
	if bird == null:
		return
	bird._process(bird.duration+.01)
	bird._process(bird.duration+.01)
	check(bird.phase == Bird.Phase.FLYING,"birds fly during the evening")
	home.game_time = 22.75*home.HOUR
	town._update_daylight()
	check(bird.phase == Bird.Phase.RETURNING,"birds head to their birdhouses before dark")
	bird._process(bird.duration+.01)
	bird._process(bird.duration+.01)
	home.game_time = home.DAY+3.0*home.HOUR
	town._update_daylight()
	bird._process(8.0)
	check(bird.phase == Bird.Phase.NESTING and not bird.visible,"the bird stays sheltered through the night")
	home.game_time = home.DAY+6.5*home.HOUR
	town._update_daylight()
	bird._process(.2)
	check(bird.phase == Bird.Phase.LEAVING and bird.visible and town.daylight == 0.0,"the bird takes flight before dawn")

func check_bench_light(town: Town) -> void:
	var editor := town.editor
	town.structure_type = Town.Facilities.OUTDOORS
	check(Town.Facilities.LIGHTS.all(func(item): return item in town.build_options("Outdoors")),
		"outdoor builders can select every small light")
	var bench := Vector4i(0,18,-10,1)
	var bench_light := bench+editor.COUNTERTOP_OFFSET
	var ground := Vector4i(0,20,-10,1)
	var bench_spot := editor.center(Vector2i(bench.y,bench.z))
	var ground_spot := editor.center(Vector2i(ground.y,ground.z))
	editor.tool = "Bench"
	editor.turns = 0
	editor.aim(bench_spot)
	editor.commit()
	editor.tool = Town.Facilities.LIGHTS[2]
	editor.aim(ground_spot)
	editor.commit()
	editor.grab(ground)
	town.town_focus = bench_spot
	town._update_camera()
	var far_seat := bench_spot+Vector3(.77,.45,0)
	town._move_to(town.camera.unproject_position(ground_spot),town.camera.unproject_position(far_seat))
	check(editor.target == bench_light,"dragging a ground light to the far seat targets the bench")
	editor.commit()
	editor.aim(bench_spot)
	check(editor.target == editor.NONE and editor.status.contains("already has"),"a bench has one attachment slot")
	editor.grab(bench)
	editor.rotate_in_place()
	check(editor.nodes[bench_light].position.is_equal_approx(editor.nodes[bench].to_global(Vector3(.4,.39,0))),
		"rotating the bench keeps the light centered on the seat")
	editor.grab(bench_light)
	editor.aim(ground_spot)
	editor.commit()
	check(editor.pieces.get(ground,[""])[0] == Town.Facilities.LIGHTS[2] and not editor.pieces.has(bench_light),
		"a bench light can move back to the ground")

func check_lit_path(town: Town) -> void:
	var editor := town.editor
	var crossing := Vector2i(23,-15)
	var landing := crossing+Vector2i(0,2)
	var path := landing+Vector2i.DOWN
	var path_end := path+Vector2i.DOWN
	editor.tool = "Road"
	editor.turns = 0
	editor.start_road(editor.center(crossing-Vector2i(3,0)))
	editor.extend_road(editor.center(crossing+Vector2i(3,0)))
	editor.commit()
	editor.tool = "Crosswalk"
	editor.aim(editor.center(crossing))
	editor.commit()
	editor.tool = "Path"
	editor.paint_area(editor.center(path),editor.center(path_end))
	editor.commit()
	var lights := {landing:"Garden lantern",path:Town.Facilities.LIGHTS[0]}
	for cell: Vector2i in lights:
		editor.tool = lights[cell]
		editor.aim(editor.center(cell))
		editor.commit()
	await process_frame
	var graph := town.home.graph
	check(editor.crossings.has(crossing) and graph.paving.has(path_end),
		"lights on the sidewalk and path preserve the connected crossing and paving")
	for cell: Vector2i in lights:
		var key := Vector4i(0,cell.x,cell.y,1)
		var node: Node3D = editor.nodes.get(key)
		check(node != null and node.get_node("LightBody/Barrier").disabled and not graph.blocked(cell)
			and graph.nav.has_point(graph.id_at(cell)),"outdoor "+lights[cell]+" remains placeable and walkable")
