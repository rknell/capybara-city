extends SceneTree

const Exporter := preload("res://scripts/movie_export.gd")
const Audio := preload("res://scripts/movie_audio.gd")

var errors := 0
var output_folder := ""

func _initialize() -> void:
	if "--long" in OS.get_cmdline_user_args():
		call_deferred("long_episode")
	else:
		call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func run() -> void:
	output_folder = ProjectSettings.globalize_path("user://movie-export-test-%s" % ResourceUID.create_id())
	DirAccess.make_dir_recursive_absolute(output_folder)
	var encoder := Exporter.new()
	root.add_child(encoder)
	var size_px := Vector2i(160, 90)
	var capture := func(frame: int) -> Image:
		var image := Image.create_empty(size_px.x, size_px.y, false, Image.FORMAT_RGBA8)
		image.fill(Color.RED if frame < 8 else Color.BLUE)
		return image
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 24000
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	samples.resize(24000 * 2)
	for i in 24000:
		samples.encode_s16(i * 2, roundi(sin(i * TAU * 440 / 24000) * 16000))
	wav.data = samples
	var voice := output_folder.path_join("voice.wav")
	check(wav.save_to_wav(voice) == OK, "write test voice")
	var copied := Audio.import_audio(voice, output_folder)
	check(not copied.is_empty(), "import voice asset")
	var cues := [{"bytes":FileAccess.get_file_as_bytes(voice), "format":"wav", "start_frame":3, "duration_frames":9}]
	var mixed := output_folder.path_join("mixed.wav")
	var mix_result := await Audio.mix_wav(self, mixed, 15, cues, func(): return false)
	check(mix_result == OK, "mix soundtrack")
	var sound := Audio.stream_at(mixed) as AudioStreamWAV
	if sound != null:
		var data := sound.data
		var before := 0
		var voiced := 0
		var after := 0
		for i in range(0, data.size(), 4):
			var sample_ := absi(data.decode_s16(i))
			var t := i / (sound.mix_rate * 4.0)
			if t < 0.095:
				before = maxi(before, sample_)
			elif t > 0.12 and t < 0.35:
				voiced = maxi(voiced, sample_)
			elif t > 0.41:
				after = maxi(after, sample_)
		check(before == 0 and voiced > 5000 and after == 0, "voice is audible only at its timeline cue")
	else:
		check(false, "mixed WAV can be reopened")
	var output := output_folder.path_join("take.mp4")
	var result: Error = await encoder.render_frames(output, size_px, 15, capture, cues)
	check(result == OK, "encode playable H.264/AAC movie: " + encoder.last_error)
	if result == OK:
		var before_hash := FileAccess.get_sha256(output)
		var cancel := func(frame: int, _total: int):
			if frame == 2:
				encoder.cancel()
		encoder.progress.connect(cancel)
		result = await encoder.render_frames(output, size_px, 15, capture)
		check(result == ERR_SKIP and FileAccess.get_sha256(output) == before_hash, "cancel preserves existing movie")
		encoder.progress.disconnect(cancel)
	if DisplayServer.get_name() != "headless":
		var viewport := SubViewport.new()
		viewport.size = Vector2i(96, 48)
		var preview_size := viewport.size
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(viewport)
		var fill := ColorRect.new()
		viewport.add_child(fill)
		fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Exporter captured no editor UI; the renderer drives this independent viewport directly.
		var rendered: Error = await encoder.render(output_folder.path_join("rendered.mp4"), viewport, 6,
			func(frame: int): fill.color = Color.GREEN if frame < 3 else Color.BLUE,
			[], Vector2i(180, 320))
		check(rendered == OK and viewport.size == preview_size and viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,
			"render and restore portrait viewport: " + encoder.last_error)
		var portrait := OS.get_environment("CAPY_TEST_PORTRAIT_OUTPUT")
		if rendered == OK and portrait != "":
			check(DirAccess.copy_absolute(output_folder.path_join("rendered.mp4"), portrait) == OK, "copy portrait for external inspection")
		viewport.free()
	var keep := OS.get_environment("CAPY_TEST_MOVIE_OUTPUT")
	if keep != "" and FileAccess.file_exists(output):
		check(DirAccess.copy_absolute(output, keep) == OK, "copy movie for external inspection")
	for file in DirAccess.get_files_at(output_folder):
		DirAccess.remove_absolute(output_folder.path_join(file))
	DirAccess.remove_absolute(output_folder)
	encoder.free()
	print("Movie export: %d failures" % errors)
	quit(0 if errors == 0 else 1)


# Run with -- --long, optionally CAPY_TEST_MOVIE_SECONDS=60 for the memory baseline.
func long_episode() -> void:
	var seconds := int(OS.get_environment("CAPY_TEST_MOVIE_SECONDS"))
	if seconds <= 0: seconds = 600
	var target := OS.get_environment("CAPY_TEST_MOVIE_OUTPUT")
	if target.is_empty():
		push_error("Set CAPY_TEST_MOVIE_OUTPUT for this optional endurance run.")
		quit(1)
		return
	var frames := 30 * seconds
	var size_px := Vector2i(160, 90)
	var quiet := Image.create_empty(size_px.x, size_px.y, false, Image.FORMAT_RGBA8)
	var cue_frame := Image.create_empty(size_px.x, size_px.y, false, Image.FORMAT_RGBA8)
	quiet.fill(Color.DARK_BLUE)
	cue_frame.fill(Color.WHITE)
	var starts := [30, floori(frames / 2.0), frames - 30]
	var capture := func(frame: int) -> Image:
		for start: int in starts:
			if frame >= start and frame < start + 6: return cue_frame
		return quiet
	var tone := AudioStreamWAV.new()
	tone.mix_rate = 24000
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	samples.resize(24000)
	for i in 12000:
		samples.encode_s16(i * 2, roundi(sin(i * TAU * 880 / 24000) * 20000))
	tone.data = samples
	var voice := "user://movie-episode-tone-%s.wav" % ResourceUID.create_id()
	check(tone.save_to_wav(voice) == OK, "create reference signal")
	var cues := []
	for start: int in starts:
		cues.append({"start_frame":start, "duration_frames":6, "path":voice})
	var encoder := Exporter.new()
	root.add_child(encoder)
	var result: Error = await encoder.render_frames(target, size_px, frames, capture, cues)
	check(result == OK, encoder.last_error)
	DirAccess.remove_absolute(voice)
	encoder.free()
	print("Episode frames: %d, failures: %d" % [frames, errors])
	quit(0 if errors == 0 else 1)
