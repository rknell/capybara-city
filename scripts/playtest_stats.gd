extends Node

const Save = preload("res://scripts/town_save.gd")
const SESSION_IDLE := 3_600_000
const ACTIVE_GRACE := 90_000
const FLUSH_INTERVAL := 60_000
const COUNTS := {
	"launches":0,"sessions":0,"active_ms":0,"cities_created":0,"capybaras_created":0,
	"peak_pieces":0,"peak_population":0,
}

var endpoint := ""
var version := ""
var install_id := ""
var enabled := false
var has_choice := false
var folder := ""
var town: Node
var measure_city := false
var foreground := true
var last_input := -SESSION_IDLE
var last_input_wall := -3600.0
var last_tick := 0
var active_until := 0
var next_flush := 0
var next_upload := 0
var launched := false
var batch: Dictionary = {}
var dirty := false
var http: HTTPRequest
var sending := ""
var body := ""

func setup(save_root: String) -> void:
	if OS.has_feature("capy_steam") or OS.has_feature("capy_apple"):
		return
	endpoint = str(ProjectSettings.get_setting_with_override("playtest/usage_endpoint"))
	version = str(ProjectSettings.get_setting("application/config/version","dev"))
	if not endpoint.begins_with("https://"):
		endpoint = ""
		return
	folder = save_root.path_join("playtest-stats")
	http = HTTPRequest.new()
	http.timeout = 10.0
	http.max_redirects = 0
	http.body_size_limit = 1024
	add_child(http)
	http.request_completed.connect(_uploaded)
	var settings := ConfigFile.new()
	if settings.load(folder.path_join("preferences.cfg")) == OK:
		install_id = str(settings.get_value("usage","install_id",""))
		var choice: Variant = settings.get_value("usage","enabled",null)
		has_choice = choice is bool and (not choice or not install_id.is_empty())
		enabled = has_choice and choice == true
	if enabled:
		_record_launch()

func set_enabled(value: bool) -> bool:
	if endpoint.is_empty():
		return false
	if has_choice and value == enabled:
		return true
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	if value and not _clear_queue():
		return false
	var id := _random_id() if value and install_id.is_empty() else install_id
	var settings := ConfigFile.new()
	settings.set_value("usage","enabled",value)
	settings.set_value("usage","install_id",id)
	if not Save.replace_text(folder.path_join("preferences.cfg"),settings.encode_to_text()):
		return false
	install_id = id
	enabled = value
	has_choice = true
	if enabled:
		_record_launch()
	else:
		http.cancel_request()
		sending = ""
		body = ""
		_clear_queue()
		batch.clear()
		dirty = false
		active_until = 0
		last_input = -SESSION_IDLE
		last_input_wall = -3600.0
	return true

func _clear_queue() -> bool:
	var cleared := true
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json") or file.ends_with(".json.tmp"):
			cleared = (DirAccess.remove_absolute(folder.path_join(file)) == OK) and cleared
	return cleared

func enter(current: Node, track_city: bool) -> void:
	town = current
	measure_city = track_city
	_interact(Time.get_ticks_msec(),Time.get_unix_time_from_system())

func leave() -> void:
	pause_activity()
	town = null

func pause_activity() -> void:
	checkpoint()
	active_until = 0

func count(key: String) -> void:
	if enabled:
		_ensure_batch(_today())
		batch[key] += 1
		dirty = true
		checkpoint()

func checkpoint() -> void:
	if enabled:
		_tick(Time.get_ticks_msec(),_today())
		_sample_city()
		_flush()

func _process(_delta: float) -> void:
	if not enabled:
		return
	var now := Time.get_ticks_msec()
	_tick(now,_today())
	if now >= next_flush:
		_sample_city()
		_flush()
		next_flush = now + FLUSH_INTERVAL
	if now >= next_upload and sending.is_empty():
		_upload()
		next_upload = now + 5000

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		pause_activity()
		foreground = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		foreground = true

func _input(event: InputEvent) -> void:
	if not enabled or not is_instance_valid(town) or not foreground:
		return
	if event is InputEventJoypadMotion:
		if absf(event.axis_value) < 0.25:
			return
	elif not (event.is_pressed() or event is InputEventScreenDrag \
			or (event is InputEventMouseMotion and (event.button_mask != 0 or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED))):
		return
	_interact(Time.get_ticks_msec(),Time.get_unix_time_from_system())

func _interact(now: int, wall: float) -> void:
	if not enabled or not foreground:
		return
	var day := floori(wall / 86400.0)
	_tick(now,day)
	_ensure_batch(day)
	if now - last_input >= SESSION_IDLE or wall - last_input_wall >= SESSION_IDLE / 1000.0:
		batch.sessions += 1
		dirty = true
		_sample_city()
		_flush()
	last_input = now
	last_input_wall = wall
	active_until = now + ACTIVE_GRACE

func _tick(now: int, day: int) -> void:
	# Ignore gaps in frame delivery, including suspend on platforms without a pause notification.
	if foreground and is_instance_valid(town) and now - last_tick <= 5000 and last_tick < active_until:
		_ensure_batch(day)
		var elapsed := mini(now,active_until) - last_tick
		batch.active_ms += elapsed
		dirty = dirty or elapsed > 0
	elif now - last_tick > 5000:
		active_until = 0
	last_tick = now

func _record_launch() -> void:
	if not launched:
		launched = true
		count("launches")

func _sample_city() -> void:
	if batch.is_empty() or not is_instance_valid(town) or not measure_city or town.shared_guest:
		return
	var pieces: int = town.editor.pieces.size()
	var population: int = town.residents.size()
	if pieces > batch.peak_pieces or population > batch.peak_population:
		batch.peak_pieces = maxi(pieces,batch.peak_pieces)
		batch.peak_population = maxi(population,batch.peak_population)
		dirty = true

func _ensure_batch(day: int) -> void:
	if batch.is_empty() or batch.day != day:
		if not _flush() and dirty:
			return
		batch = COUNTS.duplicate()
		batch.merge({"id":_random_id(),"install_id":install_id,"version":version,"day":day})

func _flush() -> bool:
	if not dirty:
		return true
	if not Save.replace_text(_batch_path(),JSON.stringify(batch)):
		return false
	dirty = false
	return true

func _batch_path() -> String:
	return folder.path_join("%d-%s.json" % [batch.day,batch.id])

func _upload() -> void:
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".json"):
			continue
		var path := folder.path_join(file)
		if file.get_slice("-",0).to_int() < _today() - 89:
			DirAccess.remove_absolute(path)
			continue
		body = FileAccess.get_file_as_string(path)
		if not body.is_empty() and http.request(endpoint,["Content-Type: application/json"],HTTPClient.METHOD_POST,body) == OK:
			sending = path
		return

func _uploaded(result: int, code: int, _headers: PackedStringArray, _response: PackedByteArray) -> void:
	if sending.is_empty():
		return
	if result == HTTPRequest.RESULT_SUCCESS and code in [204,400,409] and FileAccess.get_file_as_string(sending) == body:
		DirAccess.remove_absolute(sending)
	sending = ""
	body = ""
	if result != HTTPRequest.RESULT_SUCCESS or code not in [204,400,409]:
		next_upload = Time.get_ticks_msec() + FLUSH_INTERVAL

static func _today() -> int:
	return floori(Time.get_unix_time_from_system() / 86400.0)

static func _random_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()
