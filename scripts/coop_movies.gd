extends RefCounted

const Film = preload("res://scripts/movie_project.gd")
const Document = preload("res://scripts/coop_document.gd")
var folder := ""
var known := {}
var stamps := {}

func start(town_folder: String) -> void:
	folder = town_folder.path_join("movies")
	known.clear()
	stamps.clear()
	DirAccess.make_dir_recursive_absolute(folder)

static func timeline(data: Dictionary) -> Dictionary:
	var value := data.duplicate()
	value.shots = {}
	value["shot_order"] = []
	for shot in data.shots:
		value.shots[shot.id] = shot
		value.shot_order.append(shot.id)
	return value

static func film_data(value: Dictionary) -> Dictionary:
	if not value.get("shots") is Dictionary or not value.get("shot_order") is Array:
		return {}
	var data := value.duplicate()
	data.shots = []
	for id in value.shot_order:
		if not value.shots.has(id):
			return {}
		data.shots.append(value.shots[id])
	data.erase("shot_order")
	return data

func local_changes(force := false, only := "") -> Array:
	var changes := []
	var files := DirAccess.get_files_at(folder) if only.is_empty() else PackedStringArray([only+".capymovie"])
	for file in files:
		var id := file.get_basename()
		if file.get_extension() != "capymovie" or not valid_id(id):
			continue
		var path := folder.path_join(file)
		if not FileAccess.file_exists(path):
			continue
		var stamp := FileAccess.get_modified_time(path)
		if not force and stamps.get(id) == stamp:
			continue
		var movie := Film.new()
		if movie.load_from(path) != OK or movie.data.id != id:
			continue
		var current := timeline(movie.data)
		var changeset := Document.differences(known.get(id,{}),current)
		if not changeset.is_empty():
			changes.append({"type":"movie","id":id,"edits":changeset})
		known[id] = current
		stamps[id] = stamp
	return changes

static func valid_id(id: String) -> bool:
	return id.length() == 24 and id.is_valid_hex_number(false)

func receive(id: String, edits: Array, allow_media := true) -> String:
	if not valid_id(id):
		return ""
	var result := Document.merge(known.get(id,{}),edits)
	if result.is_empty():
		return ""
	var data := film_data(result.data)
	if data.get("id") != id or not Film.Format.valid(data,true) or (not allow_media and not data.media.is_empty()):
		return ""
	var movie := Film.new()
	movie.data = data
	var path := folder.path_join(id+".capymovie")
	if movie.save_to(path) != OK:
		return ""
	known[id] = result.data
	stamps[id] = FileAccess.get_modified_time(path)
	return path

func snapshot(id: String) -> Dictionary:
	return {"type":"movie","id":id,"edits":Document.differences({},known[id]),"snapshot":true}

func keep_conflicting_copy(id: String) -> bool:
	if not known.has(id):
		return true
	var movie := Film.new()
	movie.data = film_data(known[id])
	movie.data.id = Film.new_id()
	movie.data.title = (str(movie.data.title).left(48)+" (local edit)")
	return movie.save_to(folder.path_join(movie.data.id+".capymovie")) == OK
