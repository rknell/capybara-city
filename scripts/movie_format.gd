extends RefCounted
## Validation of portable, data-only movie files before building the scene.

const Resident = preload("res://scripts/resident.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Watering = preload("res://scripts/planter_watering.gd")
const MAX_MEDIA := 128 * 1024 * 1024 # Ten minutes of 48 kHz stereo PCM fits in one take.
const MAX_FRAMES := 30 * 60 * 60 * 8
const POSES := ["Stand","Walk","Sit","Wave","Point","Talk","Hold camera",Watering.POSE]
const PROPS := ["None","Mandarin","Cup","Letter","Camera"]

static func _text(value: Variant, limit: int) -> bool:
	return value is String and value.length() <= limit

static func _integer(value: Variant, low: int, high: int) -> bool:
	return value is int and value >= low and value <= high

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high

static func _position(value: Variant) -> bool:
	return value is Vector3 and value.is_finite() and value.length_squared() < 100000000

static func _id(value: Variant) -> bool:
	return value is String and value.length() == 24 and value.is_valid_hex_number(false)

static func _board_key(key: Variant) -> bool:
	return key is Vector4i and key.x == 0 and key.w >= 0 and key.w <= Editor.CEILING_LAYER and Editor.on_board(Vector2i(key.y,key.z))

static func _piece(item: Variant) -> bool:
	if not item is Array or item.size() < 2 or item.size() > 4 or not _text(item[0],160) or not _integer(item[1],0,3):
		return false
	var name_: String = item[0]
	if not (name_ in Editor.TOOLS or Editor.is_custom_wall_paint(name_) or Editor.Signs.designs.has(name_) or Editor.EntranceSigns.designs.has(name_) or Editor.EntranceSigns.placards.has(name_)):
		return false
	if item.size() == 2:
		return true
	if name_ == Editor.Toys.SLIME and item.size() == 3:
		return Editor.Toys.valid_recipe(item[2])
	if name_ in Editor.SCOOTERS:
		return item.size() == 3 and Editor.valid_scooter_pose(item[2])
	if name_ in Editor.Signs.CUSTOM:
		return item.size() == 3 and Editor.Signs.valid_custom_design(item[2])
	if name_ in Editor.Facilities.RUG_STYLES:
		return item[2] is Vector2i and Editor.clamp_rug_size(item[2],name_) == item[2] and (item.size() == 3 or item[3] is Color)
	if item.size() == 4:
		return name_ in Editor.Facilities.BEDS and _text(item[2],160) and item[3] in Editor.HomeArt.BEDDING_COLORS
	if name_ == Editor.Christmas.TREE:
		return Editor.Christmas.valid_lights(item[2])
	if (name_ in Editor.WINDOWS and Editor.window_has_finish(item)) or Editor.valid_light_settings(item[2]):
		return true
	return ((name_ in Editor.PERSISTENT_PIECES and _text(item[2],256)) or (name_ == "Register" and item[2] is int)
		or (name_ in Editor.GATES and item[2] is bool) or (Editor.is_wall_finish(name_) and Editor.is_wall_finish(item[2]))
		or (name_ in Editor.WIDENABLE_FIXTURES and item[2] == "wide") or Editor.wide_tv(item)
		or (not Editor.default_sign_text(name_).is_empty() and Editor.valid_sign_text(item[2])))

static func _valid_set(set_: Variant) -> bool:
	if not set_ is Dictionary or not set_.get("pieces") is Dictionary or set_.pieces.size() > 30000 or not set_.get("structures") is Dictionary or set_.structures.size() > 1024 or not set_.get("off") is Dictionary or set_.off.size() > 30000:
		return false
	if not _number(set_.get("time"),-1e8,1e8) or not _number(set_.get("light"),0,1) or not set_.get("rain") is bool or not set_.get("forest") is bool or not _position(set_.get("focus")):
		return false
	if set_.has("clearing") and (not set_.clearing is Rect2i or set_.clearing.size.x < 0 or set_.clearing.size.y < 0 or set_.clearing.size.x > 24 or set_.clearing.size.y > 24):
		return false
	for key in set_.pieces:
		if not _board_key(key) or not _piece(set_.pieces[key]):
			return false
	for key in set_.off:
		if not _board_key(key):
			return false
	for id in set_.structures:
		var site: Variant = set_.structures[id]
		if not _text(id,160) or not site is Dictionary or not site.get("cell") is Vector2i or not Editor.on_board(site.cell) or not (site.get("type") in Editor.Facilities.TYPES or site.get("type") == Editor.BLANK_ROOM):
			return false
		if not site.get("footprint") is Dictionary or site.footprint.size() > 30000:
			return false
		for cell in site.footprint:
			if not cell is Vector2i or not Editor.on_board(cell):
				return false
	return true

static func _appearance(a: Variant, decode_image: bool) -> bool:
	if not a is Dictionary or not _text(a.get("coat"),9) or not Color.html_is_valid(a.coat) or not a.get("shape") is Vector2 or not a.shape.is_finite():
		return false
	if not a.get("accents") is PackedColorArray or a.accents.size() != 2 or not a.get("charms") is Vector3i or not a.get("makeup") is PackedByteArray:
		return false
	for key in ["child","casual","blush","swimsuit"]:
		if not a.get(key) is bool:
			return false
	if not _integer(a.get("cape",0),0,Resident.CAPE_CHOICES.size()-1):
		return false
	var picks := {"clothes":[0,Resident.CLOTHES.size()-1],"extra":[0,Resident.extra_choices().size()-1],
		"uniform":[-1,Resident.CLOTHES.size()-1],"uniform_extra":[-1,Resident.extra_choices().size()-1],
		"expression":[0,Resident.EXPRESSIONS.size()-1],"fur":[0,Resident.FUR_PATTERNS.size()-1],
		"sticker":[0,Resident.Clinic.STICKERS.size()],"shoes":[0,Resident.Shoes.STYLES.size()-1]}
	for key in picks:
		if not _integer(a.get(key),picks[key][0],picks[key][1]):
			return false
	if not _text(a.get("style"),120) or not _text(a.get("role"),120) or not _text(a.get("jersey"),9):
		return false
	if not a.style.is_empty() and not Resident.Wardrobe.WORKWEAR.get(a.role,{}).has(a.style):
		return false
	if not a.jersey.is_empty() and not Color.html_is_valid(a.jersey):
		return false
	var makeup: PackedByteArray = a.makeup
	if not makeup.is_empty():
		var size := Resident.MAKEUP_SIZE
		if makeup.size() > 5*size*size or makeup.slice(16,24) != PackedByteArray([0,0,size>>8,size&255,0,0,size>>8,size&255]):
			return false
		if decode_image and Image.new().load_png_from_buffer(makeup) != OK:
			return false
	return true

static func _keys(keys: Variant, camera: bool, frames: int, ids: Dictionary) -> bool:
	if not keys is Array or keys.size() > MAX_FRAMES:
		return false
	var last := -1
	for k in keys:
		if not k is Dictionary or not _integer(k.get("frame"),last+1,frames-1) or not _position(k.get("position")) or k.get("ease","linear") not in ["linear","smooth","hold"]:
			return false
		last = k.frame
		if camera:
			var q: Variant = k.get("rotation")
			if not k.get("cut",false) is bool or not q is Quaternion or not q.is_finite() or not q.is_normalized() or not _number(k.get("fov"),1,175) or k.get("mode","free") not in ["free","pov","follow"]:
				return false
			if k.get("actor","") != "" and not ids.has(k.get("actor")):
				return false
		else:
			if not _number(k.get("yaw"),-1e6,1e6) or k.get("pose","Stand") not in POSES or k.get("prop","None") not in PROPS or not _integer(k.get("expression",0),0,Resident.EXPRESSIONS.size()-1):
				return false
			if k.get("look_at","") != "" and not ids.has(k.get("look_at")):
				return false
	return true

static func builtin_audio(ref: Variant) -> bool:
	if not _text(ref,200) or not ref.begins_with("res://assets/audio/") or ref.simplify_path() != ref or ref.get_extension() != "ogg":
		return false
	return ResourceLoader.exists(ref,"AudioStream")

static func valid_media(format: String, bytes: PackedByteArray) -> bool:
	if bytes.size() < 4 or bytes.size() > MAX_MEDIA:
		return false
	match format:
		"wav": return bytes.size() >= 12 and bytes.slice(0,4).get_string_from_ascii() == "RIFF" and bytes.slice(8,12).get_string_from_ascii() == "WAVE"
		"ogg": return bytes.slice(0,4).get_string_from_ascii() == "OggS"
		"mp3": return bytes.slice(0,3).get_string_from_ascii() == "ID3" or (bytes[0] == 255 and (bytes[1] & 224) == 224)
	return false

static func _time_range(cue: Variant, frames: int) -> bool:
	return cue is Dictionary and _integer(cue.get("start"),0,frames-1) and _integer(cue.get("end"),cue.start+1,frames)

static func _shot(s: Variant, ids: Dictionary, media: Dictionary) -> bool:
	if not s is Dictionary or not _id(s.get("id")) or not _text(s.get("name"),256) or not _text(s.get("scene",""),256) or not _integer(s.get("frames"),1,MAX_FRAMES):
		return false
	if not _keys(s.get("camera"),true,s.frames,ids) or s.camera.is_empty() or not s.get("actors") is Dictionary:
		return false
	for id in s.actors:
		if not ids.has(id) or not _keys(s.actors[id],false,s.frames,ids):
			return false
	if not s.get("dialogue") is Array or not s.get("audio") is Array or s.dialogue.size() > 20000 or s.audio.size() > 20000:
		return false
	for cue in s.dialogue:
		if not _time_range(cue,s.frames) or not _text(cue.get("text"),4096) or (cue.get("actor","") != "" and not ids.has(cue.actor)) or cue.get("style") not in ["subtitle","bubble"]:
			return false
	for cue in s.audio:
		if not _time_range(cue,s.frames) or not _text(cue.get("media"),256) or not (media.has(cue.media) or builtin_audio(cue.media)) or not _integer(cue.get("offset",0),0,MAX_FRAMES) or not _number(cue.get("gain_db",0),-100,24) or not cue.get("loop",false) is bool:
			return false
	if not s.get("markers",[]) is Array or not s.get("takes",[]) is Array or s.get("takes",[]).size() > 2048:
		return false
	for marker in s.get("markers",[]):
		if not marker is Dictionary or not _integer(marker.get("frame"),0,s.frames-1) or not _text(marker.get("name"),256):
			return false
	for take in s.get("takes",[]):
		if not take is Dictionary or not _id(take.get("id")) or not _text(take.get("name"),256) or not _integer(take.get("start"),0,s.frames-1) or not _integer(take.get("end"),take.start,s.frames):
			return false
		var target: Variant = take.get("target")
		if (target != "camera" and not ids.has(target)) or not _keys(take.get("keys"),target == "camera",s.frames,ids):
			return false
	if not _number(s.get("hour",0),0,24) or not _integer(s.get("story",-1),-1,Editor.MAX_STORIES-1) or not s.get("roofs",false) is bool:
		return false
	return true

static func valid(value: Variant, check_contents := false) -> bool:
	if not value is Dictionary or value.get("version") != 1 or not _id(value.get("id")) or not _text(value.get("title"),256) or value.get("aspect") not in ["16:9","9:16","1:1"] or not _valid_set(value.get("set")):
		return false
	if not value.get("cast") is Array or value.cast.size() > 256 or not value.get("shots") is Array or value.shots.is_empty() or value.shots.size() > 4096 or not value.get("media") is Dictionary or value.media.size() > 2048:
		return false
	var ids := {}
	for actor in value.cast:
		if not actor is Dictionary or not _text(actor.get("id"),160) or actor.id.is_empty() or ids.has(actor.id) or not _text(actor.get("name"),160) or not _position(actor.get("position")) or not _number(actor.get("yaw"),-1e6,1e6) or not _appearance(actor.get("appearance"),check_contents):
			return false
		ids[actor.id] = true
	for id in value.media:
		var m: Variant = value.media[id]
		if not id is String or id.length() != 64 or not id.is_valid_hex_number(false) or not m is Dictionary or not _text(m.get("name"),255) or not m.get("bytes") is PackedByteArray or not _text(m.get("format"),3) or not valid_media(m.format,m.bytes):
			return false
		if check_contents:
			var sha := HashingContext.new()
			sha.start(HashingContext.HASH_SHA256)
			sha.update(m.bytes)
			if sha.finish().hex_encode() != id:
				return false
	var shot_ids := {}
	var frames := 0
	for s in value.shots:
		if not _shot(s,ids,value.media) or shot_ids.has(s.id):
			return false
		frames += int(s.frames)
		shot_ids[s.id] = true
	return frames <= MAX_FRAMES
