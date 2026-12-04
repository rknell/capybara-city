extends SceneTree

const TOWN = preload("res://scenes/town.tscn")
const Film = preload("res://scripts/movie_project.gd")

var failures := 0
var fixture := ""

func _initialize() -> void:
	run.call_deferred()

func check(value: bool,message: String) -> void:
	if not value:
		failures += 1
		printerr("FAIL " + message)

func find_button(where: Control,title: String) -> Button:
	for node: Button in where.find_children("*","Button",true,false):
		if node.text == title: return node
	return null

func mouse_click(where: Control) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = where.get_global_rect().get_center()
		root.push_input(event,true)

func finger_tap(control: Control) -> void:
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = root.get_stretch_transform()*control.get_global_rect().get_center()
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func press_control(control: Control,scroll: ScrollContainer=null) -> void:
	if scroll!=null:
		scroll.ensure_control_visible(control)
		await process_frame
	mouse_click(control)
	await process_frame
	await process_frame

func run() -> void:
	fixture = "user://movie-studio-test-%d" % OS.get_process_id()
	var town = TOWN.instantiate()
	town.checkpoint_folder = fixture
	town.editor.path = ""
	town.home.path = ""
	town.wardrobe_save_path = ""
	town.touch_layout = OS.get_environment("STUDIO_TEST_DESKTOP").is_empty()
	root.add_child(town)
	await process_frame
	town.hud.camera_menu.show()
	var started := Time.get_ticks_msec()
	var enter := find_button(town.hud.camera_menu,"Movie Studio")
	check(enter!=null,"camera menu includes Movie Studio")
	enter.pressed.emit()
	await process_frame
	await process_frame
	var studio = town.movie_studio
	check(is_instance_valid(studio) and studio.project.shots.size()>=3,"camera menu opens editable three-shot starter movie")
	var quick_lines := find_button(studio.tabs,"Lines")
	await press_control(quick_lines)
	var starter_line: Dictionary = studio.shot().dialogue[0]
	var cue_button := find_button(studio.inspector_body,"%s  %s" % [studio.time_text(starter_line.start),str(starter_line.text).left(23)])
	await press_control(cue_button,studio.inspector_scroll)
	var quick_text: LineEdit
	for edit: LineEdit in studio.inspector_body.find_children("*","LineEdit",true,false):
		if edit.placeholder_text=="Dialogue or narration": quick_text=edit
	quick_text.text = "Meet me for the audition?"
	await press_control(find_button(studio.inspector_body,"Update line"),studio.inspector_scroll)
	await press_control(find_button(studio.top,"Save"))
	check(studio.shot().dialogue[0].text=="Meet me for the audition?" and FileAccess.file_exists(studio.project_path),"starter can be rewritten and saved from normal controls")
	var seconds := (Time.get_ticks_msec()-started)/1000.0
	print("Scripted first dialogue edit and save: %.2f seconds" % seconds)
	check(seconds<300,"scripted first dialogue workflow stays under five minutes")
	var positions := []
	for person in town.residents: positions.append(person.position)
	var time: float = town.home.game_time
	check(studio.save_project(),"movie instruction save")
	var path: String = studio.project_path
	check(FileAccess.file_exists(path),"saved project is in the city's movie library")
	var titles_before: int = studio.project.shots.size()
	studio.add_shot()
	check(studio.project.shots.size()==titles_before+1 and studio.shot_index==titles_before,"add shot carries cast into next shot")
	var shot_id: String = studio.shot().id
	studio.select_tab("Camera")
	studio.inspector.camera_preset("Close-up")
	studio.jump_to(45)
	studio.inspector.arm("camera")
	studio.inspector.lens_move(1,-1)
	var set_key := find_button(studio.inspector_body,"Set camera key")
	check(set_key!=null,"free camera exposes keyframe commit")
	set_key.pressed.emit()
	check(studio.shot().camera.size()==2 and studio.shot().camera.back().frame==45,"camera key saved at indicated frame")
	studio.select_tab("Cast")
	var watering := Film.POSES.find("Water window flowers")
	var pose_picker: OptionButton
	for option: OptionButton in studio.inspector_body.find_children("*","OptionButton",true,false):
		if option.accessibility_name == "Pose":
			pose_picker = option
			break
	check(pose_picker != null and watering >= 0 and pose_picker.get_item_text(watering) == "Water window flowers",
		"Cast pose catalogue includes window planter watering")
	if pose_picker != null and watering >= 0:
		pose_picker.item_selected.emit(watering)
		check(studio.film.actor_at(studio.shot_index,45,studio.actor_id).pose == "Water window flowers",
			"selecting watering adds it to the actor track at the playhead")
	studio.inspector.actor_change("pose","Wave")
	check(studio.film.actor_at(studio.shot_index,45,studio.actor_id).pose=="Wave","set actor pose")
	studio.jump_to(4)
	studio.inspector.begin_take(studio.actor_id)
	studio.inspector.move_dir = Vector2.RIGHT
	studio.inspector.advance_take(.5)
	studio.inspector.finish_take()
	check(FileAccess.file_exists(studio.recovery_path()),"interrupted performances have a portable recovery movie")
	find_button(studio.inspector_body,"▶ Replay take").pressed.emit()
	studio._process(.1)
	check(studio.reviewing_take and studio.frame>=4,"performance can be replayed before committing")
	studio.inspector.keep_take()
	check(not FileAccess.file_exists(studio.recovery_path()),"keeping the take clears its checkpoint")
	check(studio.shot().takes.size()==2 and studio.shot().actors[studio.actor_id].size()>1,"actor performance kept with reversible prior take")
	studio.inspector.begin_take("camera")
	studio.inspector.advance_take(.2)
	studio.inspector.finish_take()
	studio.inspector.discard_take()
	check(studio.shot().camera.size()==2,"discarded take restores existing camera keys")
	studio.select_tab("Lines")
	var text: LineEdit
	for edit: LineEdit in studio.inspector_body.find_children("*","LineEdit",true,false):
		if edit.placeholder_text=="Dialogue or narration": text=edit
	text.text = "Meet me at the pond."
	find_button(studio.inspector_body,"Add line").pressed.emit()
	check(studio.shot().dialogue.size()==1 and studio.shot().dialogue[0].text==text.text,"authored dialogue appears in the film")
	studio.select_tab("Sound")
	find_button(studio.inspector_body,"Add music or ambience").pressed.emit()
	check(studio.film.audio_cues().size()==1,"score resolves to export cue")
	studio.jump_to(0)
	studio.select_tab("Camera")
	studio.inspector.camera_preset("Wide")
	var opening_lens: Dictionary = studio.film.camera_at(studio.shot_index,0)
	studio.jump_to(22)
	studio.inspector.cut_mode = true
	studio.inspector.camera_preset("Close-up")
	var cut: Dictionary = studio.shot().camera.filter(func(k): return k.frame==22)[0]
	var sample = studio.film.camera_at(studio.shot_index,21)
	check(cut.cut and opening_lens.position.is_equal_approx(sample.position),"incoming hard cut holds prior shot until its own frame")
	var performances: Dictionary = studio.shot().actors.duplicate(true)
	var audio_cues: Array = studio.shot().audio.duplicate(true)
	studio.tracks.held = {"lane":0,"cue":cut,"start":22}
	studio.tracks.cursor_frame = 28
	studio.tracks.retime()
	studio.tracks.held.clear()
	check(studio.shot().camera.any(func(k): return k.frame==28 and k.get("cut",false))
		and studio.shot().actors==performances and studio.shot().audio==audio_cues,"moving the cut preserves all performances and audio")
	studio.select_tab("Cast")
	studio.inspector.actor_change("prop","Letter")
	var rid := ""
	for id in studio.shot().actors:
		if id!=studio.actor_id: rid=id
	studio.jump_to(32)
	studio.inspector.handoff_prop(rid)
	check(studio.film.actor_at(studio.shot_index,31,studio.actor_id).prop=="Letter"
		and studio.film.actor_at(studio.shot_index,32,studio.actor_id).prop=="None"
		and studio.film.actor_at(studio.shot_index,32,rid).prop=="Letter","one prop changes paws on exactly the handoff frame")
	studio.select_tab("Shot")
	studio.inspector.move_shot(-1)
	check(studio.shot().id==shot_id,"reordering preserves selected shot")
	studio.undo_edit(false)
	check(studio.shot_index==titles_before,"undo restores storyboard order")
	studio.select_tab("Camera")
	studio.inspector.camera_preset("Director POV")
	check(studio.shot().camera.any(func(k): return k.mode=="pov"),"director POV is an editable lens cue")
	studio.select_tab("Shot")
	studio.frame = 0
	studio.refresh()
	await process_frame
	await process_frame
	var clickable := find_button(studio.tabs,"Lines")
	mouse_click(clickable)
	await process_frame
	check(studio.tab=="Lines","normal pointer activates inspector tabs")
	if town.touch_layout and DisplayServer.get_name()!="headless":
		finger_tap(find_button(studio.tabs,"Sound"))
		await process_frame
		check(studio.tab=="Sound","finger tap activates inspector tabs in the touch layout")
		studio.select_tab("Lines")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var out := OS.get_environment("STUDIO_TEST_SCREENSHOT")
		if not out.is_empty(): root.get_texture().get_image().save_png(out)
	check(studio.save_project(),"edited movie saves")
	var root_copy = Film.new()
	check(root_copy.load_from(path)==OK and root_copy.data==studio.project,"reopened film preserves edited scenes, keys and audio")
	studio.duplicate_movie()
	check(studio.project.id!=root_copy.data.id and studio.project.cast==root_copy.data.cast
		and studio.project.set==root_copy.data.set and FileAccess.file_exists(studio.project_path),"next episode reuses cast and frozen set in its own save")
	check(town.home.game_time==time,"editing pauses the town clock")
	studio.leave()
	await process_frame
	check(town.movie_studio==null and town.hud.visible,"leaving restores town")
	for i in positions.size(): check(positions[i].distance_to(town.residents[i].position)<.2,"cast leaves town residents intact")
	town._open_movie_studio(true)
	await process_frame
	var viewer = town.movie_studio
	viewer.dismiss_modal()
	var shots: int = viewer.project.shots.size()
	viewer.add_shot()
	check(viewer.read_only and viewer.project.shots.size()==shots,"guest viewer can replay saved productions")
	var movie_out := OS.get_environment("STUDIO_TEST_VIDEO")
	if not movie_out.is_empty():
		var clip = Film.new()
		clip.create(town,"Export test","9:16",true)
		for piece in clip.data.shots:
			piece.frames = 10
			piece.camera = piece.camera.filter(func(key): return key.frame<10)
			for cue in piece.dialogue:
				cue.start = 0
				cue.end = 10
		clip.data.shots[0].audio.append({"media":"res://assets/audio/score/first-light.ogg","start":0,"end":10})
		viewer.open_project(clip.data)
		await viewer.start_export(movie_out,720)
		check(FileAccess.file_exists(movie_out),"normal editor export produces a portrait MP4")
	viewer.leave()
	town.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(fixture.path_join("movies")):
		DirAccess.remove_absolute(fixture.path_join("movies").path_join(filename))
	DirAccess.remove_absolute(fixture.path_join("movies/.unfinished"))
	DirAccess.remove_absolute(fixture.path_join("movies"))
	DirAccess.remove_absolute(fixture)
	print("MOVIE STUDIO ", "PASS" if failures==0 else "FAILED")
	quit(1 if failures else 0)
