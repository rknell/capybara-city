extends RefCounted

# A change includes its old value, so unrelated edits commute and stale edits fail together.
static func differences(before: Dictionary, after: Dictionary, path: Array = []) -> Array:
	var edits := []
	for key in before:
		var here := path + [key]
		if not after.has(key):
			edits.append([here,[before[key]],[]])
		elif before[key] is Dictionary and after[key] is Dictionary:
			edits.append_array(differences(before[key],after[key],here))
		elif before[key] != after[key]:
			edits.append([here,[before[key]],[after[key]]])
	for key in after:
		if not before.has(key):
			edits.append([path+[key],[],[after[key]]])
	return edits

static func merge(source: Dictionary, edits: Array) -> Dictionary:
	if edits.size() > 100000:
		return {}
	var next := source.duplicate(true)
	for edit in edits:
		if not edit is Array or edit.size() != 3 or not edit[0] is Array or edit[0].is_empty() or edit[0].size() > 24:
			return {}
		if not edit[1] is Array or not edit[2] is Array or edit[1].size() > 1 or edit[2].size() > 1:
			return {}
		var path: Array = edit[0]
		var parent := next
		for index in path.size()-1:
			if not parent.get(path[index]) is Dictionary:
				return {}
			parent = parent[path[index]]
		var key = path.back()
		var old: Array = [parent[key]] if parent.has(key) else []
		if old == edit[2]:
			continue
		if old != edit[1]:
			return {}
		if edit[2].is_empty():
			parent.erase(key)
		else:
			parent[key] = edit[2][0]
	return {"data":next}

static func sections(cfg: ConfigFile) -> Dictionary:
	var data := {}
	for section in cfg.get_sections():
		var values := {}
		for key in cfg.get_section_keys(section):
			values[key] = cfg.get_value(section,key)
		data[section] = values
	return data

static func as_config(sections_: Dictionary) -> ConfigFile:
	var cfg := ConfigFile.new()
	for section in sections_:
		if not section is String or not section.replace("-","_").is_valid_identifier() or not sections_[section] is Dictionary:
			return null
		for key in sections_[section]:
			if not key is String or not key.is_valid_identifier():
				return null
			cfg.set_value(section,key,sections_[section][key])
	return cfg
