extends Node

signal progress(completed: int, total: int)

const Audio := preload("res://scripts/movie_audio.gd")
const FPS := 30
var last_error := ""
var busy := false
var _cancelled := false
var _work_files: Array[String] = []
var _child := {}
var _native: Object

func cancel() -> void:
	_cancelled = true

static func ffmpeg_path() -> String:
	var name_ := "ffmpeg.exe" if OS.get_name() == "Windows" else "ffmpeg"
	var directory := OS.get_executable_path().get_base_dir()
	var candidates := [directory.path_join("media").path_join(name_), directory.path_join(name_)]
	for folder in OS.get_environment("PATH").split(";" if OS.get_name() == "Windows" else ":", false):
		candidates.append(folder.path_join(name_))
	for candidate: String in candidates:
		if FileAccess.file_exists(candidate):
			return candidate
	return ""

func render(output_path: String, viewport: SubViewport, total_frames: int, seek_frame: Callable,
		cues: Array = [], size_px := Vector2i(1920, 1080)) -> Error:
	if busy:
		return ERR_BUSY
	if not is_instance_valid(viewport) or DisplayServer.get_name() == "headless":
		last_error = "Open Movie Studio in a rendered game window to export."
		return ERR_UNAVAILABLE
	var previous_size := viewport.size
	var previous_mode := viewport.render_target_update_mode
	viewport.size = size_px
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var capture := func(frame: int) -> Image:
		seek_frame.call(frame)
		await RenderingServer.frame_post_draw
		return viewport.get_texture().get_image()
	var result := await render_frames(output_path, size_px, total_frames, capture, cues)
	if is_instance_valid(viewport):
		viewport.size = previous_size
		viewport.render_target_update_mode = previous_mode
	return result

# The public renderer and the synthetic-frame release test share this encoder path.
func render_frames(output_path: String, size_px: Vector2i, total_frames: int,
		capture: Callable, cues: Array = []) -> Error:
	if busy:
		return ERR_BUSY
	last_error = ""
	var target := ProjectSettings.globalize_path(output_path)
	if total_frames < 1 or not capture.is_valid() or size_px.x < 2 or size_px.y < 2 or size_px.x % 2 or size_px.y % 2 or target.get_extension().to_lower() != "mp4":
		last_error = "Choose an MP4 file and a story with at least one frame."
		return ERR_INVALID_PARAMETER
	if DirAccess.make_dir_recursive_absolute(target.get_base_dir()) != OK:
		last_error = "Could not open the export folder."
		return ERR_CANT_CREATE
	# Commit by rename only after the encoder closes a complete movie.
	var stem := target.get_base_dir().path_join(".movie-%s" % ResourceUID.create_id())
	var temporary := stem + ".mp4"
	var wav := stem + ".wav"
	_work_files = [wav, temporary]
	busy = true
	_cancelled = false
	progress.emit(0, total_frames)
	var result := await Audio.mix_wav(get_tree(), wav, total_frames, cues, func(): return _cancelled)
	if result != OK:
		last_error = "Could not mix the soundtrack. Check the audio clips and free disk space."
	else:
		result = await _encode(temporary, wav, size_px, total_frames, capture)
	if _cancelled:
		result = ERR_SKIP
		last_error = "Export cancelled."
	if result == OK:
		result = DirAccess.rename_absolute(temporary, target)
		if result != OK:
			last_error = "Could not save the finished movie. Choose a writable destination."
	if _native != null:
		_native.call("cancel")
		_native = null
	if not _child.is_empty():
		if OS.is_process_running(_child.pid):
			OS.kill(_child.pid)
		_child.clear()
	_remove_work_files()
	busy = false
	return result

func _encode(path: String, wav: String, size_px: Vector2i, count: int, capture: Callable) -> Error:
	if OS.has_feature("ios"):
		if not ClassDB.class_exists("CapyMovieWriter"):
			last_error = "This iPad build is missing its movie encoder."
			return ERR_UNAVAILABLE
		_native = ClassDB.instantiate("CapyMovieWriter")
		var opened: int = _native.call("begin", path, wav, size_px.x, size_px.y, FPS)
		if opened != OK:
			last_error = str(_native.call("error_text"))
			return opened as Error
	else:
		var ffmpeg := ffmpeg_path()
		if ffmpeg.is_empty():
			last_error = "The FFmpeg movie encoder is missing from this installation."
			return ERR_UNAVAILABLE
		var encoders := []
		if OS.execute(ffmpeg, ["-hide_banner", "-encoders"], encoders) != 0:
			last_error = "Could not start the movie encoder."
			return ERR_CANT_FORK
		var h264 := "libx264" if "\n".join(encoders).contains(" libx264 ") else "libopenh264"
		var args := PackedStringArray(["-y", "-hide_banner", "-loglevel", "error", "-f", "rawvideo",
			"-pixel_format", "rgba", "-video_size", "%dx%d" % [size_px.x, size_px.y], "-framerate", str(FPS),
			"-i", "pipe:0", "-i", wav, "-map", "0:v:0", "-map", "1:a:0", "-c:v", h264,
			"-pix_fmt", "yuv420p", "-b:v", "8M", "-c:a", "aac", "-ar", "48000", "-b:a", "192k",
			"-movflags", "+faststart", path])
		_child = OS.execute_with_pipe(ffmpeg, args)
		if _child.is_empty():
			last_error = "Could not start the movie encoder."
			return ERR_CANT_FORK
	for frame in count:
		if _cancelled:
			return ERR_SKIP
		var image: Image = await capture.call(frame)
		if image == null or image.is_empty() or image.get_size() != size_px:
			last_error = "The movie camera could not render this frame."
			return ERR_CANT_CREATE
		if image.get_format() != Image.FORMAT_RGBA8:
			image.convert(Image.FORMAT_RGBA8)
		var pixels := image.get_data()
		if _native != null:
			var result: int = _native.call("append", pixels, frame)
			while result == ERR_BUSY and not _cancelled:
				await get_tree().process_frame
				result = _native.call("append", pixels, frame)
			if result != OK:
				last_error = str(_native.call("error_text"))
				return result as Error
		elif not _child.stdio.store_buffer(pixels):
			last_error = "FFmpeg stopped while writing the movie."
			return ERR_FILE_CANT_WRITE
		progress.emit(frame + 1, count)
		if frame % 5 == 4:
			await get_tree().process_frame
	if _native != null:
		_native.call("finish", count)
		var state: int = _native.call("status")
		while state == ERR_BUSY and not _cancelled:
			await get_tree().process_frame
			state = _native.call("status")
		if state != OK:
			last_error = str(_native.call("error_text"))
		return state as Error
	_child.stdio.close()
	while OS.is_process_running(_child.pid) and not _cancelled:
		await get_tree().process_frame
	if _cancelled:
		return ERR_SKIP
	if OS.get_process_exit_code(_child.pid) != 0 or not FileAccess.file_exists(path):
		var diagnostic: String = _child.stderr.get_as_text().strip_edges()
		last_error = "FFmpeg could not finish the movie. " + diagnostic.left(300)
		return ERR_FILE_CANT_WRITE
	return OK

func _remove_work_files() -> void:
	for path in _work_files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_work_files.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and busy:
		cancel()

func _exit_tree() -> void:
	cancel()
	if _native != null:
		_native.call("cancel")
	if not _child.is_empty() and OS.is_process_running(_child.pid):
		OS.kill(_child.pid)
	_remove_work_files()
