extends SceneTree

const Town = preload("res://scripts/town.gd")
const Routine = preload("res://scripts/home_routine.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	var prefix := "user://cottages-%d" % OS.get_process_id()
	var town := setup_town(prefix)
	var editor := town.editor
	var home := town.home
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(1,8)))
	editor.extend_road(editor.center(Vector2i(13,8)))
	editor.commit()
	var cottage := editor.structure_template(Vector2i(1,1),Town.Facilities.HOME)
	var door := Vector4i(0,3,4,3)
	var steps: Node3D = editor.nodes[door].get_node("EntryStairs")
	var bed: Vector4i = home.graph.rooms[0].bed_locations.values().front()
	check(steps.get_child_count() == 3 and editor.nodes[bed].position.y > editor.center(Vector2i(bed.y,bed.z)).y+.15,
		"the raised home and its three stair treads are present")
	for style: String in editor.Cottage.DOORS:
		editor.tool = style
		editor.aim_opening(door)
		editor.commit()
		check(editor.pieces[door][0] == style and home.graph.connected(Vector2i(3,3),Vector2i(3,4)),
			"door style replaces in place and keeps its route: "+style)
	var wall := Vector4i(0,2,4,3)
	for light: String in editor.Cottage.LIGHTS:
		editor.tool = light
		editor.reset_preview()
		editor.aim_wall_decor(wall,Vector3.FORWARD)
		editor.commit()
		var model: Node3D = editor.nodes[wall+Vector4i(0,0,0,2)]
		var glow := model.get_node("ExteriorGlow") as OmniLight3D
		check(editor.pieces[wall+Vector4i(0,0,0,2)][0] == light and glow.position.z > 0,
			"wall light mounts on its exterior face: "+light)
	check_exterior_catalogues(town)
	town._build_action("Build")
	town.use_structure(Town.Facilities.HOME,cottage)
	town.hud.category_buttons["All items"].pressed.emit()
	town.hud.catalog_area_buttons["Exterior"].pressed.emit()
	town.hud.palette_filter_buttons["Exterior lights"].pressed.emit()
	check(town.hud.palette_options.size() == editor.EXTERIOR_LIGHTS.size()
		and editor.EXTERIOR_LIGHTS.all(func(item): return item in town.hud.palette_options),
		"the all-items exterior light filter gathers wall lights and ground lanterns")
	town.hud.choices[editor.Cottage.LIGHTS[0]].pressed.emit()
	check(town.category == "Walls" and editor.tool == editor.Cottage.LIGHTS[0]
		and town.hud.palette_filter == "Exterior lights","selecting an exterior fixture keeps the light filter active")
	town._build_action("Walls")
	check(town.hud.catalog_area == "Exterior" and "Door" in town.hud.palette_options
		and "Window" in town.hud.palette_options and "Daisy Meadow" not in town.hud.palette_options,
		"Exterior Walls includes openings and excludes indoor wallpaper")
	town.hud.palette_filter_buttons["Exterior lights"].pressed.emit()
	check(town.hud.palette_options == editor.Cottage.LIGHTS,"the exterior light filter lists the wall fixtures")
	town.hud.palette_filter_buttons["Exterior wall coverings"].pressed.emit()
	check("Blue weatherboard" in town.hud.palette_options and "Square window" not in town.hud.palette_options,
		"the exterior wall-covering filter lists only finishes")
	town._build_action("Blue weatherboard")
	var previous_wall: Array = editor.pieces[wall].duplicate()
	var wall_model: Node3D = editor.nodes[wall]
	var wall_pixel := town.camera.unproject_position(wall_model.position+Vector3(0,.11,.027))
	town._aim_build(wall_pixel)
	editor.commit()
	check(editor.wall_finish(editor.pieces[wall],1) == "Blue weatherboard"
		and editor.wall_finish(editor.pieces[wall],-1) == editor.wall_finish(previous_wall,-1),
		"painting through Exterior changes only the outward face")
	var path_lantern := Vector4i(0,1,4,1)
	town._build_action("Outdoors")
	town._build_action(editor.GARDEN_LANTERN)
	editor.aim(editor.center(Vector2i(1,4)))
	editor.commit()
	check(editor.pieces.get(path_lantern,[""])[0] == editor.GARDEN_LANTERN,
		"the selected building's Exterior allows a garden lantern beside it")
	town._build_action("Done")

	var wall_lantern := wall+Vector4i(0,0,0,2)
	var wall_glow := editor.fixture_light(wall_lantern)
	var garden_glow := editor.fixture_light(path_lantern)
	var daylight_power := wall_glow.light_energy
	check(town._open_light(wall_lantern) and town.hud.light_switch.visible,"a wall sconce opens the shared fixture controls")
	var colour := Color("aecfff")
	town._light_action("Colour",colour)
	var original_intensity := editor.fixture_intensity(wall_glow)
	town._light_action("Intensity",10)
	var intensity := original_intensity+10
	check(editor.fixture_intensity(wall_glow) == intensity and wall_glow.light_color.is_equal_approx(colour),
		"exterior controls save intensity and colour without displaying the daylight multiplier")
	home.game_time = 17.9*home.HOUR
	town._update_daylight(true)
	check(wall_glow.light_energy > daylight_power and editor.fixture_intensity(wall_glow) == intensity,
		"dusk increases emitted light without changing the configured intensity")
	town._light_action("Switch",null)
	check(not wall_glow.visible and garden_glow.visible,"switching off a wall light leaves the garden lantern on")
	check(town._open_light(path_lantern),"garden lanterns use the same fixture controls")
	town._light_action("Colour",colour)
	check(garden_glow.light_color.is_equal_approx(colour),"garden lantern colour is adjustable")
	town._close_light()
	home.game_time = home.MORNING
	town._update_daylight(true)

	check(editor.planter_cells.size() == 2,"the home has front and rear window planters")
	editor.structure_template(Vector2i(8,1),Town.Facilities.CAFE)
	var cafe_roof: Node3D = editor.roof_for_cell[Vector2i(8,1)]
	check(cafe_roof.get_children().any(func(part): return part is MeshInstance3D and part.mesh is PrismMesh),
		"venues use pitched roofs")
	town.town_focus = editor.center(Vector2i(2,2))
	town.zoom = 19.0
	town._update_camera()
	town._update_cutaways()
	check(not cafe_roof.is_visible_in_tree(),"the former reveal zoom keeps interiors open")
	town.hud.zoomed.emit(1.0 / Town.HUD.ZOOM_STEP)
	town._update_cutaways()
	check(not cafe_roof.is_visible_in_tree(),"the first extra zoom step keeps interiors open")
	town.hud.zoomed.emit(1.0 / Town.HUD.ZOOM_STEP)
	town._update_camera()
	town._update_cutaways()
	check(cafe_roof.is_visible_in_tree(),"the second extra zoom step reveals the roofs")
	var roof: Node3D = editor.roof_for_cell[Vector2i(bed.y,bed.z)]
	var hint := roof.get_node("BedAssignmentHint") as Sprite3D
	check(roof.is_visible_in_tree() and hint.is_visible_in_tree() and not editor.nodes[bed].visible,
		"wide view hides the bed and displays its vacancy on the roof")
	check(editor.pick_roof_bed(town.camera,town.camera.unproject_position(hint.global_position)) == bed,
		"the roof vacancy marker opens the original bed")
	town.zoom = Town.ROOF_ZOOM-2
	town._update_cutaways()
	check(not roof.is_visible_in_tree() and editor.nodes[bed].visible,"zooming back in restores the interior")
	town.zoom = Town.ROOF_ZOOM+2
	town.building = true
	town._update_cutaways()
	check(not roof.is_visible_in_tree(),"Build opens the interior even at overview zoom")
	town.building = false

	var resident := town.residents[0]
	var routine: Routine = home.routines[resident]
	for other: Routine in home.routines.values():
		other.chooses_own_activities = other == routine
	var planter: Vector4i = editor.planter_cells.keys().front()
	home.game_time = home.planter_due[planter]-.01
	resident.position = editor.center(editor.planter_cells[planter].at)
	home.schedule_planter_watering()
	check(routine.queue.is_empty(),"planters wait two game days")
	home.game_time += .02
	home.schedule_planter_watering()
	check(routine.queue == [Routine.WATER_PLANTER] and routine.slot.key == planter,
		"an available resident routes to one due planter")
	await physics_frame
	routine.tick(1.0/60,Vector3.ZERO)
	check(is_equal_approx(routine.timer,5.0) and routine.food != null,"arrival starts a five-second watering animation")
	var before: float = home.planter_due[planter]
	for i in 4:
		await physics_frame
		routine.tick(1.0,Vector3.ZERO)
	check(home.planter_due[planter] == before and routine.food.get_node("Drop0").visible,
		"animated water flows before the timer completes")
	await physics_frame
	routine.tick(1.0,Vector3.ZERO)
	check(routine.queue.is_empty() and routine.food == null and is_equal_approx(home.planter_due[planter],home.game_time+2*home.DAY),
		"completion clears the animation and schedules the next watering")
	var due: float = home.planter_due[planter]
	check(home.save_state(),"the watering schedule saves")
	root.remove_child(town)
	town.free()
	var reloaded := setup_town(prefix)
	check(reloaded.editor.pieces[door][0] == "Blue glazed door","the doorway variant survives reload")
	check(is_equal_approx(reloaded.home.planter_due[planter],due),"the per-planter schedule survives reload")
	var saved_glow := reloaded.editor.fixture_light(wall_lantern)
	var saved_garden := reloaded.editor.fixture_light(path_lantern)
	check(not saved_glow.visible and reloaded.editor.fixture_intensity(saved_glow) == intensity
		and saved_glow.light_color.is_equal_approx(colour) and saved_garden.visible
		and saved_garden.light_color.is_equal_approx(colour),"fixture power, colour and intensity survive reload")
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	print("Cottage failures: ",failures)
	quit(int(failures > 0))

func check_exterior_catalogues(town: Town) -> void:
	var current := town.structure_type
	var editor := town.editor
	for type: String in Town.Facilities.TYPES.keys() + [editor.BLANK_ROOM,Town.Facilities.OUTDOORS]:
		town.structure_type = type
		var options := {}
		for category: String in editor.CATALOG:
			options[category] = town.build_options(category)
		var exterior: Array = town._build_catalog_areas(options)["Exterior"]
		var outside: bool = type in Town.Facilities.OUTDOOR_VENUES + [Town.Facilities.OUTDOORS]
		check(editor.GARDEN_LANTERN in exterior and "Path" in exterior,"exterior ground items are available · "+type)
		check(("Door" in exterior and "Window" in exterior and "Blue weatherboard" in exterior
			and editor.Cottage.LIGHTS.all(func(item): return item in exterior)) == not outside,
			"façade items match the building type · "+type)
		check((Town.Facilities.ROLLER_DOOR in exterior) == (type == Town.Facilities.RECYCLING),
			"the roller door stays scoped to recycling · "+type)
	town.structure_type = current

func setup_town(prefix: String) -> Town:
	var town := Town.new()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	return town
