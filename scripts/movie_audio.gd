extends Node

const FPS := 30
const MAX_IMPORT_BYTES := 128 * 1024 * 1024
const EXTENSIONS := ["wav", "ogg", "mp3"]

var last_error := ""
var _ios_recorder: Object
var _ios_voice_path := ""
var _record: AudioEffectRecord
var _mic: AudioStreamPlayer
var _bus_name: StringName
var _timeline: Array = []
var _voices: Dictionary = {}
var _start_us := 0
var _first_frame := 0
var _playing := false

static func stream_at(path: String) -> AudioStream:
	if path.begins_with("res://"):
		return load(path) as AudioStream if ResourceLoader.exists(path, "AudioStream") else null
	if not path.get_extension().to_lower() in EXTENSIONS:
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() <= 0 or file.get_length() > MAX_IMPORT_BYTES:
		return null
	return decode(file.get_buffer(file.get_length()), path.get_extension())

static func decode(bytes: PackedByteArray, format: String) -> AudioStream:
	if bytes.is_empty() or bytes.size() > MAX_IMPORT_BYTES:
		return null
	match format.to_lower():
		"wav":
			return AudioStreamWAV.load_from_buffer(bytes)
		"ogg":
			return AudioStreamOggVorbis.load_from_buffer(bytes)
		"mp3":
			return AudioStreamMP3.load_from_buffer(bytes)
	return null

static func cue_stream(cue: Dictionary) -> AudioStream:
	return decode(cue.bytes, str(cue.get("format", ""))) if cue.has("bytes") else stream_at(str(cue.get("path", "")))

static func import_audio(source: String, asset_folder: String) -> String:
	if stream_at(source) == null or DirAccess.make_dir_recursive_absolute(asset_folder) != OK:
		return ""
	var hash := FileAccess.get_sha256(source)
	if hash.is_empty():
		return ""
	var path := asset_folder.path_join(hash + "." + source.get_extension().to_lower())
	if FileAccess.file_exists(path) and FileAccess.get_sha256(path) == hash:
		return path
	return path if DirAccess.copy_absolute(source, path) == OK else ""

func start_recording() -> Error:
	last_error = ""
	if _mic != null or _ios_recorder != null:
		return ERR_BUSY
	if OS.has_feature("ios"):
		if not ClassDB.class_exists("CapyMovieWriter"):
			last_error = "This iPad build is missing the voice recorder."
			return ERR_UNAVAILABLE
		var native = ClassDB.instantiate("CapyMovieWriter")
		var permission: int = native.microphone_permission()
		if permission != OK:
			last_error = "Allow microphone access, then press Record again." if permission == ERR_BUSY else "Enable microphone access for Capybara City in Settings."
			return permission as Error
		var folder := "user://movie-voice-temp"
		if DirAccess.make_dir_recursive_absolute(folder) != OK:
			return ERR_CANT_CREATE
		_ios_voice_path = folder.path_join("voice-%s.wav" % ResourceUID.create_id())
		var opened: int = native.start_voice(ProjectSettings.globalize_path(_ios_voice_path))
		if opened != OK:
			last_error = "Could not open the iPad microphone."
			_ios_voice_path = ""
			return opened as Error
		_ios_recorder = native
		return OK
	if DisplayServer.get_name() == "headless" or AudioServer.get_input_device_list().is_empty():
		last_error = "Connect a microphone to record a voice take."
		return ERR_UNAVAILABLE
	_bus_name = StringName("Movie microphone %s" % get_instance_id())
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, _bus_name)
	AudioServer.set_bus_mute(index, true)
	_record = AudioEffectRecord.new()
	_record.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(index, _record)
	_mic = AudioStreamPlayer.new()
	_mic.stream = AudioStreamMicrophone.new()
	_mic.bus = _bus_name
	add_child(_mic)
	_record.set_recording_active(true)
	_mic.play()
	return OK

func finish_recording(asset_folder: String) -> String:
	if _ios_recorder != null:
		_ios_recorder.stop_voice()
		_ios_recorder = null
		var captured := _ios_voice_path
		_ios_voice_path = ""
		var target := asset_folder.path_join(captured.get_file())
		if FileAccess.file_exists(captured) and DirAccess.make_dir_recursive_absolute(asset_folder) == OK:
			if target == captured or DirAccess.rename_absolute(captured, target) == OK:
				return target
		last_error = "Could not save the iPad voice recording."
		if FileAccess.file_exists(captured):
			DirAccess.remove_absolute(captured)
		return ""
	if _mic == null:
		return ""
	_record.set_recording_active(false)
	var clip := _record.get_recording()
	cancel_recording()
	if clip == null or clip.data.is_empty() or DirAccess.make_dir_recursive_absolute(asset_folder) != OK:
		last_error = "Could not save the microphone recording."
		return ""
	var path := asset_folder.path_join("voice-%s.wav" % ResourceUID.create_id())
	if clip.save_to_wav(path) != OK:
		last_error = "Could not write the voice recording."
		return ""
	return path

func cancel_recording() -> void:
	if _ios_recorder != null:
		_ios_recorder.stop_voice()
		_ios_recorder = null
		if FileAccess.file_exists(_ios_voice_path):
			DirAccess.remove_absolute(_ios_voice_path)
		_ios_voice_path = ""
	if _mic != null:
		_record.set_recording_active(false)
		_mic.stop()
		_mic.queue_free()
		_mic = null
		_record = null
		var index := AudioServer.get_bus_index(_bus_name)
		if index > 0:
			AudioServer.remove_bus(index)

func play_at_frame(cues: Array, frame: int) -> void:
	stop_playback()
	_timeline = cues
	_first_frame = frame
	_start_us = Time.get_ticks_usec()
	_playing = true
	_update_preview(frame)

func stop_playback() -> void:
	for player: AudioStreamPlayer in _voices.values():
		player.stop()
		player.queue_free()
	_voices.clear()
	_timeline = []
	_playing = false

func _update_preview(frame: int) -> void:
	for i in _timeline.size():
		var cue: Dictionary = _timeline[i]
		var relative := frame - int(cue.get("start_frame", 0))
		var length := int(cue.get("duration_frames", 0))
		var player: AudioStreamPlayer = _voices.get(i)
		if relative < 0 or relative >= length:
			if player != null:
				player.stop()
				player.queue_free()
				_voices.erase(i)
		elif player == null:
			var stream := cue_stream(cue)
			if stream == null or stream.get_length() <= 0.0:
				continue
			player = AudioStreamPlayer.new()
			player.stream = stream
			player.volume_db = float(cue.get("gain_db", 0.0))
			add_child(player)
			_voices[i] = player
			var pos := (relative + int(cue.get("source_frame", 0))) / float(FPS)
			if bool(cue.get("loop", false)):
				pos = fposmod(pos, stream.get_length())
			if pos < stream.get_length():
				player.play(pos)
		elif bool(cue.get("loop", false)) and not player.playing:
			var position := (relative + int(cue.get("source_frame", 0))) / float(FPS)
			player.play(fposmod(position, player.stream.get_length()))

func _process(_delta: float) -> void:
	if _playing:
		_update_preview(_first_frame + floori((Time.get_ticks_usec() - _start_us) * FPS / 1000000.0))

func _exit_tree() -> void:
	cancel_recording()
	stop_playback()

# Decode at the device's actual mix rate; the movie encoder normalizes to 48 kHz.
# Each buffer spans exactly the samples belonging to this output video frame.
static func mix_wav(tree: SceneTree, path: String, frames: int, cues: Array, cancelled: Callable) -> Error:
	var rate := maxi(roundi(AudioServer.get_mix_rate()), 1)
	var byte_count := roundi(frames * float(rate) / FPS) * 4
	if byte_count > 0xffffffff - 36:
		return ERR_OUT_OF_MEMORY
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer("RIFF".to_ascii_buffer())
	file.store_32(36 + byte_count)
	file.store_buffer("WAVEfmt ".to_ascii_buffer())
	file.store_32(16)
	file.store_16(1)
	file.store_16(2)
	file.store_32(rate)
	file.store_32(rate * 4)
	file.store_16(4)
	file.store_16(16)
	file.store_buffer("data".to_ascii_buffer())
	file.store_32(byte_count)
	var states: Array = []
	for cue: Dictionary in cues:
		var stream := cue_stream(cue)
		if stream == null or stream.get_length() <= 0.0:
			return ERR_INVALID_DATA
		var playback := stream.instantiate_playback()
		if playback == null:
			return ERR_UNAVAILABLE
		states.append({"cue": cue, "playback": playback, "stream": stream,
			"gain": db_to_linear(clampf(float(cue.get("gain_db", 0)), -80, 12))})
	for frame in frames:
		if cancelled.call():
			return ERR_SKIP
		var count := roundi((frame + 1) * float(rate) / FPS) - roundi(frame * float(rate) / FPS)
		var mixed := PackedVector2Array()
		mixed.resize(count)
		for state: Dictionary in states:
			var cue: Dictionary = state.cue
			var start := int(cue.get("start_frame", 0))
			if frame < start or frame >= start + int(cue.get("duration_frames", 0)):
				continue
			var playback: AudioStreamPlayback = state.playback
			if frame == maxi(0, start):
				var pos := (int(cue.get("source_frame", 0)) + frame - start) / float(FPS)
				if bool(cue.get("loop", false)):
					pos = fposmod(pos, state.stream.get_length())
				playback.start(maxf(pos, 0))
			var offset := 0
			var restarted := false
			while offset < count:
				var chunk := playback.mix_audio(1, count - offset)
				for i in chunk.size():
					mixed[offset + i] += chunk[i] * float(state.gain)
				offset += chunk.size()
				if offset == count or not bool(cue.get("loop", false)) or (chunk.is_empty() and restarted):
					break
				restarted = chunk.is_empty()
				playback.start(0)
		var pcm := PackedByteArray()
		pcm.resize(count * 4)
		for i in count:
			pcm.encode_s16(i * 4, roundi(clampf(mixed[i].x, -1.0, 1.0) * 32767))
			pcm.encode_s16(i * 4 + 2, roundi(clampf(mixed[i].y, -1.0, 1.0) * 32767))
		if not file.store_buffer(pcm):
			return ERR_FILE_CANT_WRITE
		if frame % FPS == FPS - 1:
			await tree.process_frame
	file.flush()
	return file.get_error()
