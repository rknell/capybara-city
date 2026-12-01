extends RefCounted

const VERSION := 1
const FILES := ["plots.cfg","home.cfg","wardrobe.cfg"]
const INDEX := "active-town.cfg"
const GENERATIONS := "towns"
const DETAILS := "city.cfg"
const DEFAULT_NAME := "Willow Lane"
const NAME_LIMIT := 36
const CHECKPOINTS := ["checkpoint-a.cfg","checkpoint-b.cfg"]

static func checkpoint(folder: String, current: int) -> int:
	var next := current+1
	var cfg := ConfigFile.new()
	cfg.set_value("checkpoint","sequence",next)
	for file: String in FILES:
		var path := folder.path_join(file)
		var input := FileAccess.open(path,FileAccess.READ)
		if input == null:
			return 0
		var data := input.get_as_text()
		input.close()
		var source := ConfigFile.new()
		if source.parse(data) != OK:
			return 0
		cfg.set_value(file,"data",data)
		cfg.set_value(file,"hash",data.sha256_text())
	var path := folder.path_join(CHECKPOINTS[next % CHECKPOINTS.size()])
	return next if replace_text(path,cfg.encode_to_text()) else 0

static func latest_checkpoint(folder: String) -> Dictionary:
	var latest := {}
	for file: String in CHECKPOINTS:
		var path := folder.path_join(file)
		if not FileAccess.file_exists(path):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK:
			continue
		var sequence = cfg.get_value("checkpoint","sequence",0)
		if not sequence is int or sequence <= latest.get("sequence",0):
			continue
		var copies := {}
		for name_: String in FILES:
			var data = cfg.get_value(name_,"data",false)
			if data is String and data.sha256_text() == cfg.get_value(name_,"hash",""):
				var source := ConfigFile.new()
				if source.parse(data) == OK:
					copies[name_] = {"data":data,"hash":data.sha256_text()}
		if copies.size() == FILES.size():
			latest = {"sequence":sequence,"copies":copies}
	return latest

static func restore(folder: String) -> Dictionary:
	var saved := latest_checkpoint(folder)
	var result := {"sequence":saved.get("sequence",0),"recovered":false,"error":false}
	if saved.is_empty():
		return result
	for file: String in FILES:
		var copy: Dictionary = saved.copies[file]
		var path := folder.path_join(file)
		if FileAccess.file_exists(path) and FileAccess.get_sha256(path) == copy.hash:
			continue
		if not replace_text(path,copy.data):
			result.error = true
			return result
		result.recovered = true
	return result

static func replace_text(path: String, data: String) -> bool:
	var temporary := path+".tmp"
	var output := FileAccess.open(temporary,FileAccess.WRITE)
	if output == null:
		return false
	output.store_string(data)
	output.flush()
	var written := output.get_error() == OK
	output.close()
	return written and FileAccess.get_sha256(temporary) == data.sha256_text() \
		and DirAccess.rename_absolute(temporary,path) == OK

static func selected(root: String) -> Dictionary:
	var index := root.path_join(INDEX)
	var selection := {"exists":false,"folder":root,"error":""}
	if not FileAccess.file_exists(index):
		return legacy(root)

	selection.exists = true
	var cfg := ConfigFile.new()
	if cfg.load(index) != OK or cfg.get_value("town","version",0) != VERSION:
		selection.error = "The active town index could not be read."
		return selection
	var slot = cfg.get_value("town","slot","")
	if slot == "legacy":
		return legacy(root)
	if not slot is String or not valid_slot(slot):
		selection.error = "The active town location is invalid."
		return selection
	selection.folder = root.path_join(GENERATIONS).path_join(slot)
	if not readable(selection.folder,true):
		selection.error = "The active town is missing files or could not be read."
	return selection

static func legacy(root: String) -> Dictionary:
	var exists := (FILES + CHECKPOINTS).any(func(file): return FileAccess.file_exists(root.path_join(file)))
	var error := "The original city could not be read." if exists and not readable(root,false) else ""
	return {"exists":exists,"folder":root,"error":error}

static func valid_slot(slot: String) -> bool:
	return slot.length() == 24 and slot.is_valid_hex_number(false)

static func cities(root: String) -> Array[String]:
	var folders: Array[String] = []
	if legacy(root).exists:
		folders.append(root)
	var directory := root.path_join(GENERATIONS)
	for slot: String in DirAccess.get_directories_at(directory) if DirAccess.dir_exists_absolute(directory) else []:
		if valid_slot(slot):
			var folder := directory.path_join(slot)
			if readable(folder,true):
				folders.append(folder)
	folders.sort_custom(func(a: String,b: String): return updated(a) > updated(b))
	return folders

static func updated(folder: String) -> int:
	var latest := 0
	for file: String in FILES:
		var path := folder.path_join(file)
		if FileAccess.file_exists(path):
			latest = maxi(latest,FileAccess.get_modified_time(path))
	return latest

static func city_name(folder: String) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(folder.path_join(DETAILS)) == OK:
		var label = cfg.get_value("city","name","")
		if label is String and not label.strip_edges().is_empty():
			return label.strip_edges().left(NAME_LIMIT)
	return DEFAULT_NAME

static func name_city(folder: String, label: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("city","name",label)
	return cfg.save(folder.path_join(DETAILS)) == OK

static func readable(folder: String, require_all: bool) -> bool:
	var count := 0
	for file: String in FILES:
		var path := folder.path_join(file)
		if not FileAccess.file_exists(path):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK:
			return not latest_checkpoint(folder).is_empty()
		count += 1
	if count == FILES.size() or (not require_all and count > 0):
		return true
	return not latest_checkpoint(folder).is_empty()

static func stage(root: String) -> String:
	var slot := Crypto.new().generate_random_bytes(12).hex_encode()
	var folder := root.path_join(GENERATIONS).path_join(slot)
	return folder if DirAccess.make_dir_recursive_absolute(folder) == OK else ""

static func activate(root: String, folder: String) -> bool:
	var slot := folder.get_file()
	if folder == root:
		if not legacy(root).exists or not readable(folder,false):
			return false
		slot = "legacy"
	elif folder.get_base_dir() != root.path_join(GENERATIONS) or not valid_slot(slot) or not readable(folder,true):
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("town","version",VERSION)
	cfg.set_value("town","slot",slot)
	var index := root.path_join(INDEX)
	var temporary := index+"."+Crypto.new().generate_random_bytes(8).hex_encode()+".tmp"
	# Publish the new town only after all three files are ready.
	if cfg.save(temporary) == OK and DirAccess.rename_absolute(temporary,index) == OK:
		return true
	DirAccess.remove_absolute(temporary)
	return false

static func discard_stage(folder: String) -> void:
	for file: String in FILES + CHECKPOINTS + [DETAILS]:
		DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder.path_join(file+".tmp"))
	DirAccess.remove_absolute(folder)
