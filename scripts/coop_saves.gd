extends RefCounted

const Save = preload("res://scripts/town_save.gd")
const World = preload("res://scripts/coop_world.gd")
const META := "collaboration.cfg"

static func digest(folder: String) -> String:
	var hashes := PackedStringArray()
	for file in Save.FILES:
		hashes.append(FileAccess.get_sha256(folder.path_join(file)))
	var movies := folder.path_join("movies")
	if DirAccess.dir_exists_absolute(movies):
		for file in DirAccess.get_files_at(movies):
			if file.get_extension() == "capymovie":
				hashes.append(file+FileAccess.get_sha256(movies.path_join(file)))
	return "|".join(hashes).sha256_text()

static func head(folder: String) -> String:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(folder.path_join(META)) and cfg.load(folder.path_join(META)) == OK:
		return str(cfg.get_value("shared","head",""))
	return ""

static func remember(folder: String, id: String, revision: int, version := "") -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("shared","head",version if not version.is_empty() else head(folder))
	cfg.set_value("shared","id",id)
	cfg.set_value("shared","revision",revision)
	cfg.set_value("shared","digest",digest(folder))
	return Save.replace_text(folder.path_join(META),cfg.encode_to_text())

static func identity(folder: String) -> String:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(folder.path_join(META)) and cfg.load(folder.path_join(META)) == OK:
		var id = cfg.get_value("shared","id","")
		if id is String and Save.valid_slot(id):
			return id
	var id := Crypto.new().generate_random_bytes(12).hex_encode()
	return id if remember(folder,id,0) else ""

static func receive(root: String, id: String, revision: int, name_: String, data: Dictionary, version := "", parent_version := "") -> String:
	if not Save.valid_slot(id) or name_.strip_edges().is_empty():
		return ""
	var same := ""
	var diverged := false
	for folder in Save.cities(root):
		var meta := ConfigFile.new()
		if meta.load(folder.path_join(META)) != OK or meta.get_value("shared","id","") != id:
			continue
		var local_head: String = meta.get_value("shared","head","")
		if local_head in [version,parent_version] and meta.get_value("shared","digest","") == digest(folder):
			same = folder
			break
		diverged = true
	# Stage and validate every component before changing an existing city.
	var stage := Save.stage(root)
	if stage.is_empty():
		return ""
	if not World.write_initial(stage,name_+" (shared)" if diverged else name_,data):
		Save.discard_stage(stage)
		return ""
	if not same.is_empty():
		# A checkpoint contains all three save documents in a single atomic file.
		var sequence: int = int(Save.latest_checkpoint(same).get("sequence",0))+1
		var cfg := ConfigFile.new()
		if cfg.load(stage.path_join(Save.CHECKPOINTS[1])) != OK:
			Save.discard_stage(stage)
			return ""
		cfg.set_value("checkpoint","sequence",sequence)
		var ok := Save.replace_text(same.path_join(Save.CHECKPOINTS[sequence%2]),cfg.encode_to_text())
		Save.discard_stage(stage)
		if not ok or Save.restore(same).error:
			return ""
		stage = same
	if not remember(stage,id,revision,version) or not Save.activate(root,stage):
		if same.is_empty():
			DirAccess.remove_absolute(stage.path_join(META))
			Save.discard_stage(stage)
		return ""
	return stage
