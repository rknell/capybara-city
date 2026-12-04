extends SceneTree

const Movie = preload("res://scripts/movie_project.gd")
const Stage = preload("res://scripts/movie_stage.gd")
const Town = preload("res://scripts/town.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ",label)

func run() -> void:
	var folder := "user://movie-test-"+Movie.new_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var town := Town.new()
	town.starting_new = true
	town.editor.path = folder.path_join("plots.cfg")
	town.home.path = folder.path_join("home.cfg")
	town.wardrobe_save_path = folder.path_join("wardrobe.cfg")
	root.add_child(town)
	town.process_mode = Node.PROCESS_MODE_DISABLED
	town.editor.structure_template(Vector2i(1,1),Town.Facilities.HOME)
	var film := Movie.new()
	film.create(town,"At the café","9:16",true)
	check(film.data.shots.size() == 3 and film.duration_frames() == 240 and film.locate(90) == Vector2i(1,0),"three-shot conversation and exact hard cut")
	var first: Dictionary = film.data.shots[0]
	check(film.camera_at(0,47).position == first.camera[0].position and film.camera_at(0,48).position == first.camera[1].position and not film.sample(0,48).dialogue.is_empty(),"independent lens cut during continuous performances and dialogue")
	var actor: String = film.data.cast[0].id
	var keys: Array = first.actors[actor]
	var mark: Dictionary = keys[0].duplicate()
	mark.frame = 60
	mark.position += Vector3.RIGHT*3
	mark.pose = "Point"
	mark.prop = "Mandarin"
	Movie.put_key(keys,mark)
	Movie.put_key(keys,mark)
	check(keys.size() == 2 and film.actor_at(0,30,actor).position.is_equal_approx((keys[0].position+mark.position)*.5),"sorted key replacement and exact interpolation")
	var original: Vector3 = town.residents[0].position
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(360,640)
	root.add_child(viewport)
	var stage := Stage.new()
	viewport.add_child(stage)
	stage.build(film)
	stage.seek(0,60)
	var pose: Vector3 = stage.actors[actor].arms[0].rotation
	var lens := stage.camera.transform
	stage.seek(1,16)
	stage.seek(0,60)
	check(stage.actors[actor].arms[0].rotation == pose and stage.camera.transform == lens and stage.props[actor].label == "Mandarin","scrub restores actor pose, carried prop and camera")
	check(stage.labels.size() > 0 and stage.labels[0].visible,"dialogue renders inside the output viewport")
	check(town.residents[0].position == original and town.editor != stage.editor,"filming does not move the original cast or edit the live set")
	var clip_index: int = film.data.shots.size()
	var clip := film.new_shot("Watering the window box",180)
	var watering := Movie.default_actor(film.cast_member(actor))
	watering.frame = 10
	watering.pose = "Water window flowers"
	var window: Dictionary = stage.editor.planter_cells.values().front()
	var box: Node3D = window.target
	var outward := box.global_basis.z.normalized()*float(window.face)
	watering.position = box.global_position+outward*.80
	watering.position.y = stage.editor.center(window.at).y
	watering.yaw = atan2(-outward.x,-outward.z)-.38
	clip.actors[actor] = [Movie.default_actor(film.cast_member(actor)),watering]
	var expression_key := watering.duplicate()
	expression_key.frame = 56
	expression_key.expression = 1
	Movie.put_key(clip.actors[actor],expression_key)
	film.data.set.rain = false
	stage.seek(clip_index,10)
	var prop: Node3D = stage.props[actor].node
	check(not prop.get_node("Can").visible,"watering starts with the can tucked away at its cue")
	stage.seek(clip_index,40)
	check(prop.get_node("Can").visible and not prop.get_node("Drop0").visible,"the actor pulls out the can before pouring")
	stage.seek(clip_index,73)
	var can_transform: Transform3D = prop.get_node("Can").transform
	check(prop.get_node("Drop0").visible,"a later expression key leaves the watering clip playing")
	var outlet: Vector3 = prop.get_node("Can").to_global(Movie.Format.Watering.NOZZLE+Vector3.BACK*.024)
	var flower := box.to_local(outlet)
	check(absf(flower.x) < .25 and is_equal_approx(flower.z,.076*float(window.face)),
		"the can aims into the nearby window box on the copied set")
	stage.seek(clip_index,160)
	check(not stage.props.has(actor) and stage.actors[actor].arms[1].scale.is_equal_approx(Vector3.ONE),
		"the clip ends after five seconds and restores the idle rig")
	stage.seek(clip_index,73)
	check(stage.props[actor].node.get_node("Can").transform.is_equal_approx(can_transform),
		"scrubbing back reproduces the same watering pose")
	film.data.set.rain = true
	stage.seek(clip_index,73)
	check(not stage.props.has(actor),"rain suppresses the watering clip")
	film.data.set.rain = false
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 8000
	var samples := PackedByteArray()
	samples.resize(16000)
	wav.data = samples
	var audio := folder.path_join("line.wav")
	check(wav.save_to_wav(audio) == OK,"audio fixture")
	var media := film.add_audio(audio)
	check(not media.is_empty(),"voice clip embeds into the project")
	first.audio.append({"media":media,"start":6,"end":36,"offset":0,"gain_db":-4})
	DirAccess.remove_absolute(audio)
	var file := folder.path_join("test.capymovie")
	var save_result := film.save_to(file)
	check(save_result == OK,"save project: "+film.error_message)
	if save_result == OK:
		var loaded := Movie.new()
		check(loaded.load_from(file) == OK,"load portable project: "+loaded.error_message)
		if not loaded.data.is_empty():
			check(loaded.audio_cues().size() == 1 and loaded.audio_cues()[0].bytes == film.data.media[media].bytes,"audio playable after original recording removed")
			check(loaded.sample(0,60) == film.sample(0,60),"take evaluation survives mobile/desktop transfer")
			check(loaded.sample(clip_index,73) == film.sample(clip_index,73),"watering timing survives portable save and reload")
			var handle := FileAccess.open(file,FileAccess.READ_WRITE)
			handle.seek(26)
			handle.store_8(handle.get_8() ^ 255)
			handle.close()
			check(loaded.load_from(file) == ERR_FILE_CORRUPT and loaded.data.title == film.data.title,"invalid import preserves the opened film")
	DirAccess.remove_absolute(file)
	viewport.free()
	town.free()
	for item in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(item))
	DirAccess.remove_absolute(folder)
	print("Movie project checks: ",failures," failures")
	quit(1 if failures else 0)
