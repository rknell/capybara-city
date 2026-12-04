extends SceneTree

const Town = preload("res://scripts/town.gd")
const Routine = preload("res://scripts/home_routine.gd")
const Bird = preload("res://scripts/bird.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	var town := Town.new()
	var prefix := "user://garden-test-%d" % OS.get_process_id()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	town.starting_new = true
	root.add_child(town)
	town.set_process(false)
	town.set_physics_process(false)
	await physics_frame
	check(town.starter_ready,"the starter garden builds with its bench facing the pond")
	var home := town.home
	var editor := town.editor
	var garden := town.garden
	check(garden.ponds.size() == 1,"the four connected water tiles form one wildlife pond")
	if garden.ponds.is_empty():
		quit(1)
		return
	var focus := editor.center(Vector2i(0,1))
	home.game_time = home.DAY+12*home.HOUR
	garden.step(.16,home.game_time,home.HOUR,focus,true)
	check(garden.shower.emitting and not garden.ponds[0].frog.visible,"the scheduled shower has rain without a frog")
	home.game_time = home.DAY+14.5*home.HOUR
	garden.step(.16,home.game_time,home.HOUR,focus,true)
	check(not garden.shower.emitting and garden.ponds[0].frog.visible,"the frog appears after the rain")

	var mix := town.ambience
	var wet_time := home.DAY+12*home.HOUR
	mix.step(2.0,focus,Vector3.FORWARD,wet_time,home.HOUR,false,false)
	check(mix.mix.x > .1 and mix.mix.y > .3,"nearby water and a shower feed separate ambience layers")
	if DisplayServer.get_name() != "headless":
		await physics_frame
		check(mix.water.playing and mix.rain.playing,"the water and rain loops play on the rendered client")
	var open_air := mix.mix
	mix.step(2.0,focus,Vector3.FORWARD,wet_time,home.HOUR,true,false)
	check(mix.mix.x < open_air.x*.4 and mix.mix.y < open_air.y*.5,"ambience is quieter indoors")
	mix.step(2.0,focus+Vector3.RIGHT*28,Vector3.FORWARD,home.game_time,home.HOUR,false,false)
	check(mix.mix.x < .002 and mix.mix.y < .002,"water fades with distance and rain fades after the shower")
	town._set_ambience_volume(37)
	mix.step(2.0,focus,Vector3.FORWARD,wet_time,home.HOUR,false,false)
	check(mix.mix.distance_to(open_air*.37) < .001,"the ambience slider scales the water and rain mix together")
	town.hud.ambience_toggled.emit()
	mix.step(2.0,focus,Vector3.FORWARD,wet_time,home.HOUR,false,false)
	check(town.ambience_volume == 0 and mix.mix.length() < .002,"the camera menu can mute all town ambience")
	town.hud.ambience_toggled.emit()
	check(town.ambience_volume == 37,"unmuting restores the audible setting")
	var verge := Vector4i(0,-1,3,0)
	var steps := Vector4i(0,2,2,0)
	check(editor.pieces.get(verge,[""])[0] == editor.FLOWER_VERGE and editor.pieces.get(steps,[""])[0] == editor.MEADOW_STONES
		and editor.nodes[Vector4i(0,1,3,0)].has_node("RoundedPathBase"),"the starter garden demonstrates all three path-edge details")

	var routine: Routine = home.routines[town.residents[0]]
	for other: Routine in home.routines.values():
		other.chooses_own_activities = other == routine
		other.stop_using()
		other.queue.clear()
		other.waypoints.clear()
	routine.morning_day = 1
	home.schedule_garden_watch()
	check(routine.queue == [Routine.WATCH_GARDEN] and routine.slot.get("petal",false),"a resident heads to a pond near cherry blossoms")
	if not routine.queue.is_empty():
		routine.resident.position = editor.center(routine.slot.at)
		routine.waypoints.assign([routine.resident.position])
		routine.tick(1.0/60,Vector3.ZERO)
		check(home.garden_watch_days.x == 1 and garden.get_node_or_null("PondPetal") != null,
			"arriving starts the petal and records the garden visit")
		routine.cancel(Routine.WATCH_GARDEN)

	home.game_time = home.DAY+17.48*home.HOUR
	town._update_daylight(true)
	var lanterns := editor.exterior_lights.keys()
	var light_factors := lanterns.map(func(lamp): return editor.exterior_light_factor(lamp))
	check(light_factors.any(func(factor): return not is_equal_approx(factor,light_factors.front())),
		"outdoor lanterns brighten at different points in the sunset")
	home.game_time = home.DAY+18.6*home.HOUR
	garden.step(.17,home.game_time,home.HOUR,focus,true)
	check(garden.ponds[0].flies.visible and not garden.ponds[0].frog.visible,"fireflies replace the afternoon frog after dark")
	home.schedule_garden_watch()
	check(routine.slot.has("bench_index") and routine.queue == [Routine.WATCH_GARDEN],
		"the evening routine chooses the outdoor bench facing the pond")
	if not routine.queue.is_empty():
		routine.resident.position = editor.center(routine.slot.at)
		routine.waypoints.assign([routine.resident.position])
		routine.tick(1.0/60,Vector3.ZERO)
		check(routine.resident.sitting and home.garden_watch_days.y == 1,"the resident sits to watch the pond")
		routine.cancel(Routine.WATCH_GARDEN)
		check(not routine.resident.sitting,"cancelling the garden visit frees the seat")

	var birdhouse: Node3D = editor.nodes[Vector4i(0,4,2,1)]
	var bird := birdhouse.get_children().filter(func(child): return child is Bird).front() as Bird
	bird.phase = Bird.Phase.PERCHING
	bird.return_home()
	check(bird.twig.visible,"a returning bird sometimes carries a twig")
	bird.rest_at_home(1.0)
	check(not bird.twig.visible,"the bird leaves the twig inside its house")

	town.use_structure(Town.Facilities.HOME,cottage_id(town))
	check("Lavender planter window" in town.build_options("Walls") and "Rose flagstones" in town.build_options("Floor")
		and "Sage garden bench" in town.build_options("Outdoors"),"the selected cottage has new town-wide decoration options")
	town.use_structure(Town.Facilities.OUTDOORS)
	var town_ponds := editor.pieces.duplicate()
	town_ponds[Vector4i(0,10,-3,0)] = ["Water",0]
	editor.apply(town_ponds)
	check(garden.ponds.size() == 2,"a player-built pond elsewhere in town gets its own wildlife")
	check("Rose garden bench" in town.build_options("Facilities"),"public gardens offer painted benches too")
	var camera_mask := town.camera.cull_mask
	town.hud.postcard_opened.emit()
	check(town.postcard.active and not town.hud.visible and editor.roofs_visible
		and town.camera.projection == Camera3D.PROJECTION_PERSPECTIVE
		and not town.camera.get_cull_mask_value(town.Postcard.MARKER_LAYER),"postcard view frames the complete cottages without town labels")
	var original := town.camera.position
	town.postcard.pan(Vector2.RIGHT)
	town.postcard.orbit(Vector2(9,-6))
	check(not town.camera.position.is_equal_approx(original),"postcard camera pans and orbits")
	if DisplayServer.get_name() != "headless":
		var before := DirAccess.get_files_at(town.Postcard.FOLDER) if DirAccess.dir_exists_absolute(town.Postcard.FOLDER) else PackedStringArray()
		await town.postcard.capture()
		var files := Array(DirAccess.get_files_at(town.Postcard.FOLDER))
		var captured := files.filter(func(file): return file.ends_with(".png") and not before.has(file))
		check(captured.size() == 1 and town.postcard.feedback.text == "Saved to Postcards","the rendered postcard saves a PNG")
		for file: String in captured:
			var path := town.Postcard.FOLDER.path_join(file)
			var image := Image.load_from_file(path)
			check(image != null and image.get_width() > 0,"the exported postcard can be opened")
			DirAccess.remove_absolute(path)
	town.postcard.leave()
	check(not town.postcard.active and town.hud.visible and town.camera.cull_mask == camera_mask,
		"closing the postcard camera restores the HUD and camera mask")
	check(not town.neighborhood.environment.fog_enabled and not town.neighborhood.postcard_scenery.visible,
		"the postcard-only backdrop clears when returning to town")
	await muddy_walk(town)
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	print("Garden life failures: ",failures)
	quit(int(failures > 0))

func cottage_id(town: Town) -> String:
	return town.editor.structures.keys().front()

func muddy_walk(town: Town) -> void:
	var editor := town.editor
	var mud := Vector2i(10,12)
	var tile := mud
	for surface in ["Mud","Sand"]:
		editor.tool = surface
		editor.aim(editor.center(tile))
		editor.commit()
		check(editor.pieces.get(Vector4i(0,tile.x,tile.y,0),[""])[0] == surface,"the footprint route includes "+surface)
		tile.x += 1
	var resident := town.residents[0]
	town._build_action("Done")
	town.pick_resident(resident)
	resident.position = editor.center(mud)-Vector3.RIGHT*.31
	town.set_view(town.View.PLAY)
	town.yaw = 0
	town.stick = Vector2.RIGHT
	for step in 68:
		await physics_frame
		town._physics_process(1.0/60)
	town.stick = Vector2.ZERO
	var prints := town.garden.get_children().filter(func(node): return node is MeshInstance3D and node.mesh == town.garden.paw_print)
	check(prints.size() >= 5 and editor.cell_at(prints.back().position).x > mud.x
		and not is_equal_approx(prints[0].position.z,prints[1].position.z)
		and prints.back().material_override.albedo_color.a < prints.front().material_override.albedo_color.a,
		"walking out of mud leaves alternating prints that grow fainter")
	await create_timer(town.garden.FOOTPRINT_LIFETIME+.2).timeout
	check(prints.all(func(print): return not is_instance_valid(print)),"muddy prints fade and are removed")
