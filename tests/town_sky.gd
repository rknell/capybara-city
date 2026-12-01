extends SceneTree

const Town = preload("res://scripts/town.gd")
const SkyCycle = preload("res://scripts/town_sky.gd")
const Routine = preload("res://scripts/home_routine.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func tick_watchers(home: Node, watchers: Array[Routine], frames: int) -> void:
	for frame in frames:
		home.advance_clock(1.0/60)
		for routine in watchers:
			routine.tick(1.0/60,Vector3.ZERO)

func sun_disc_top(home: Node) -> float:
	var hour: float = fposmod(home.game_time,home.DAY)/home.HOUR
	var elevation := asin(SkyCycle.solar_direction(hour).y)
	return sin(elevation+2.0*asin(SkyCycle.SUN_RADIUS*.5))

func run() -> void:
	var cycle_start := SkyCycle.LUNAR_DAYS*(1.0-SkyCycle.INITIAL_PHASE)
	check(SkyCycle.solar_direction(12).y > .75 and SkyCycle.solar_direction(0).y < 0.0,
		"the sun rises high during the day and is below the horizon at midnight")
	check(SkyCycle.solar_direction(17.7).dot(SkyCycle.WEST) > .97,
		"the visible setting sun is in the same direction as the bench outing")
	for step in 8:
		var phase := SkyCycle.phase_at(cycle_start+SkyCycle.LUNAR_DAYS*step/8.0)
		check(SkyCycle.phase_name(phase) == SkyCycle.PHASE_NAMES[step],"moon phase follows the calendar")
	check(SkyCycle.lunar_direction(0.0,.5).y > .74 and SkyCycle.lunar_direction(0.0,0.0).y < 0.0,
		"the full moon is up at midnight while the new moon follows the sun")

	var town := Town.new()
	var prefix := "user://sky-test-%d" % OS.get_process_id()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	town.starting_new = true
	root.add_child(town)
	town.set_process(false)
	town.set_physics_process(false)
	await physics_frame
	check(town.starter_ready,"the starter town loads with the new sky")
	var home := town.home
	home.game_time = 17.75*home.HOUR
	var watchers: Array[Routine] = []
	for index in town.residents.size():
		var routine: Routine = home.routines[town.residents[index]]
		routine.stop_using()
		routine.queue.clear()
		routine.waypoints.clear()
		routine.chooses_own_activities = index < 2
		if index < 2:
			watchers.append(routine)
	home.schedule_sunset_watch()
	check(watchers.all(func(routine): return routine.queue == [Routine.WATCH_SUNSET] and routine.slot.has("sunset_partner")),
		"the evening scheduler sends two residents to watch")
	if watchers[0].slot.has("sunset_partner") and watchers[1].slot.has("sunset_partner"):
		check(watchers[0].slot.key == watchers[1].slot.key and watchers[0].slot.bench_index != watchers[1].slot.bench_index,
			"the pair reserves different seats on one bench")
		for routine in watchers:
			routine.resident.position = town.editor.center(routine.slot.at)
			routine.waypoints.assign([routine.resident.position])
			routine.tick(1.0/60,Vector3.ZERO)
		for routine in watchers:
			routine.tick(1.0/60,Vector3.ZERO)
		check(watchers.all(func(routine):
			return routine.resident.sitting and routine.message == "Watching the sunset together"),
			"both capybaras take their seats and share the moment")
		tick_watchers(home,watchers,90)
		check(watchers.all(func(routine): return routine.sunset_cuddle_arm == null),
			"the settled pair waits for the sun to reach the horizon before cuddling")
		var giver := watchers[0] if watchers[0].slot.bench_index == 0 else watchers[1]
		var receiver := watchers[1] if giver == watchers[0] else watchers[0]
		check(giver.sunset_caption().is_empty() and receiver.sunset_caption().is_empty(),
			"the seated pair waits until the sunset to speak")
		giver.activity_history.append({"at": 12.0*home.HOUR, "activity": "Fishing", "detail": "", "gains": {}})
		receiver.activity_history.append({"at": 13.0*home.HOUR, "activity": "Sharing pastries", "detail": "", "gains": {}})
		var ear: Node3D = receiver.resident.ears[0]
		receiver.resident.blink_clock = 5.32
		receiver.resident.animate_walk(false,0.0)
		check(absf(ear.rotation.z) > .08,"a resident occasionally flicks an ear during ordinary activity")
		receiver.resident.blink_clock = 0.0
		home.game_time = SkyCycle.SUNSET_HOUR*home.HOUR-3.0*home.EVENING_RATE
		check(is_zero_approx(home.sunset_cuddle_elapsed()),"the sunset cue uses the evening clock rate")
		town._update_speech_bubbles()
		var speech: PanelContainer = town.speech_bubbles.get(giver.resident)
		check(speech != null and speech.get_child(0).text.contains("beautiful sunset")
			and receiver.sunset_caption().is_empty(),"the first capybara admires the sunset in a speech bubble")
		tick_watchers(home,watchers,27)
		check(giver.sunset_cuddle_arm != null and absf(receiver.resident.head_joint.rotation.z) < .08,
			"the first capybara starts to reach before the second leans in")
		tick_watchers(home,watchers,99)
		var cuddle_arm := giver.sunset_cuddle_arm
		check(cuddle_arm != null and receiver.sunset_cuddle_arm == null,
			"one capybara reaches around the other")
		check(home.sunset_watch_day == 0,"the shared sunset is counted for the day")
		if cuddle_arm != null:
			check(not cuddle_arm.transform.is_equal_approx(giver.sunset_arm_rest),
				"the giver moves their arm into the embrace")
			check(cuddle_arm.basis.get_scale().is_equal_approx(giver.sunset_arm_rest.basis.get_scale()),
				"the reaching arm keeps its resting proportions")
		var head: Node3D = receiver.resident.head_joint
		var toward_giver := head.get_parent_node_3d().to_local(giver.resident.global_position).x
		check(absf(head.rotation.z) > .17 and head.rotation.z*toward_giver < 0.0,
			"the second capybara tilts their head toward the first")
		check(absf(ear.rotation.z) > .08,"the receiver flicks an ear after the head lean settles")
		town._update_daylight(true)
		town.hud.sky_opened.emit()
		town._update_speech_bubbles()
		check(town.postcard.sunset_subtitle.is_visible_in_tree()
			and town.postcard.sunset_subtitle.text == receiver.resident.resident_name
				+ ": It’s been such a good day. I really enjoyed sharing pastries today."
			and giver.sunset_caption().is_empty(),"the sky view captions the second capybara’s highlight")
		var sun_point := town.camera.global_position+town.neighborhood.solar_direction*15.0
		check(town.postcard.active and town.camera.is_position_in_frustum(sun_point)
			and watchers.all(func(routine):
				return town.camera.is_position_in_frustum(routine.resident.head_joint.global_position)),
			"Look at the sky composes the two capybaras and the setting sun together")
		town.postcard.leave()
		tick_watchers(home,watchers,52)
		check(sun_disc_top(home) > SkyCycle.sun_horizon_y(),"a sliver of sun remains just before three seconds")
		tick_watchers(home,watchers,4)
		check(sun_disc_top(home) < SkyCycle.sun_horizon_y(),"the last of the sun sets three seconds into the cuddle")
		check(giver.sunset_cuddle_arm != null and absf(head.rotation.z) > .17,
			"the pair holds the cuddle into the afterglow")
		check(ear.rotation.is_zero_approx(),"the ears settle again during the afterglow")
		tick_watchers(home,watchers,30)
		check(giver.sunset_caption() == "I really enjoyed fishing today." and receiver.sunset_caption().is_empty(),
			"the first capybara shares a different highlight during the afterglow")
		home.game_time = (SkyCycle.SUNSET_LEAVE_HOUR+.05)*home.HOUR
		for routine in watchers:
			routine.tick(1.0/60,Vector3.ZERO)
		check(watchers.all(func(routine): return not routine.resident.sitting and routine.queue.is_empty()),
			"the pair frees both seats after sunset")
		check(giver.sunset_cuddle_arm == null and (cuddle_arm == null or cuddle_arm.transform.is_equal_approx(giver.sunset_arm_rest)),
			"the cuddling paw returns to its ordinary pose when the pair gets up")
		check(is_zero_approx(head.rotation.z),"the recipient releases the head lean when the cuddle ends")

	var playing := watchers[0]
	var eating := watchers[1]
	playing.queue.assign(["Play"])
	playing.timer = 2.0
	eating.queue.assign(["Eat"])
	home.game_time = home.DAY+17.75*home.HOUR
	home.schedule_sunset_watch()
	check(playing.queue == [Routine.WATCH_SUNSET,"Play"] and playing.slot.has("sunset")
		and not playing.slot.has("sunset_partner"),"a busy resident pauses play and finds an outdoor spot without a partner")
	check(eating.queue == ["Eat"],"a resident can finish their meal before joining the sunset")
	if playing.slot.has("sunset"):
		var at: Vector2i = playing.slot.at
		check(not home.graph.enclosed.has(at),"the standing viewpoint is outdoors")
		playing.resident.position = town.editor.center(at)
		playing.waypoints.assign([playing.resident.position])
		playing.tick(1.0/60,Vector3.ZERO)
		check(not playing.resident.sitting and playing.resident.visual.basis.z.dot(SkyCycle.WEST) > .99,
			"a resident without a bench stops and faces the sunset")
		home.game_time = home.DAY+SkyCycle.SUNSET_HOUR*home.HOUR-4.0*home.EVENING_RATE
		playing.tick(1.0/60,Vector3.ZERO)
		check(playing.sunset_caption().contains("beautiful sunset") and playing.sunset_caption().contains("good day"),
			"a solo watcher admires the sunset and reflects on their day")
		home.game_time += 4.0*home.EVENING_RATE
		check(playing.sunset_caption() == "I’m glad I took a moment to watch the sky.",
			"a solo watcher falls back to the present moment when only yesterday has recorded activities")
		home.game_time = home.DAY+(SkyCycle.SUNSET_LEAVE_HOUR+.05)*home.HOUR
		playing.tick(1.0/60,Vector3.ZERO)
		check(playing.queue == ["Play"] and not playing.slot.has("sunset") and playing.sunset_caption().is_empty(),
			"play resumes and the dialogue ends after sunset")
	playing.queue.clear()
	eating.queue.clear()
	playing.stop_using()
	eating.stop_using()

	home.game_time = 22.1*home.HOUR
	town._update_daylight(true)
	check(town.neighborhood.sky_material.get_shader_parameter("stars_visible") > .8,
		"stars become visible at night")
	check(town.neighborhood.lunar_direction.y > .1,"a new town can see the moon on its first night")
	town.hud.sky_opened.emit()
	check(town.postcard.active and -town.camera.global_basis.z.dot(town.neighborhood.lunar_direction) > .94,
		"the sky view can look up at the moon")
	town.postcard.leave()
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	print("Town sky failures: ",failures)
	quit(int(failures > 0))
