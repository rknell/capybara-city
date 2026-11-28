extends RefCounted

const VERSION := 1
const FILES := ["plots.cfg","home.cfg","wardrobe.cfg"]
const INDEX := "active-town.cfg"
const GENERATIONS := "towns"

static func selected(root: String) -> Dictionary:
	var index := root.path_join(INDEX)
	var selection := {"exists":false,"folder":root,"error":""}
	if not FileAccess.file_exists(index):
		for file: String in FILES:
			if FileAccess.file_exists(root.path_join(file)):
				selection.exists = true
		if selection.exists and not readable(root,false):
			selection.error = "The existing town could not be read."
		return selection

	selection.exists = true
	var cfg := ConfigFile.new()
	if cfg.load(index) != OK or cfg.get_value("town","version",0) != VERSION:
		selection.error = "The active town index could not be read."
		return selection
	var slot = cfg.get_value("town","slot","")
	if not slot is String or slot.length() != 24 or not slot.is_valid_hex_number(false):
		selection.error = "The active town location is invalid."
		return selection
	selection.folder = root.path_join(GENERATIONS).path_join(slot)
	if not readable(selection.folder,true):
		selection.error = "The active town is missing files or could not be read."
	return selection

static func readable(folder: String, require_all: bool) -> bool:
	for file: String in FILES:
		var path := folder.path_join(file)
		if not require_all and not FileAccess.file_exists(path):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK:
			return false
	return true

static func stage(root: String) -> String:
	var slot := Crypto.new().generate_random_bytes(12).hex_encode()
	var folder := root.path_join(GENERATIONS).path_join(slot)
	return folder if DirAccess.make_dir_recursive_absolute(folder) == OK else ""

static func activate(root: String, folder: String) -> bool:
	if not readable(folder,true):
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("town","version",VERSION)
	cfg.set_value("town","slot",folder.get_file())
	var index := root.path_join(INDEX)
	var temporary := index+"."+folder.get_file()+".tmp"
	# Publish the new town only after all three files are ready.
	if cfg.save(temporary) == OK and DirAccess.rename_absolute(temporary,index) == OK:
		return true
	DirAccess.remove_absolute(temporary)
	return false

static func discard_stage(folder: String) -> void:
	for file: String in FILES:
		DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder.path_join(file+".tmp"))
	DirAccess.remove_absolute(folder)
