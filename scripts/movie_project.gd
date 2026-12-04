extends RefCounted

const Resident = preload("res://scripts/resident.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Format = preload("res://scripts/movie_format.gd")
const FPS := 30
const VERSION := 1
const POSES := Format.POSES
const PROPS := Format.PROPS
const MAGIC := "CAPYMOV1"
const MAX_FILE := 160 * 1024 * 1024

var data := {}
var error_message := ""

static func new_id() -> String:
	return Crypto.new().generate_random_bytes(12).hex_encode()

static func library_folder(town) -> String:
	return town.checkpoint_folder.path_join("movies") if not town.checkpoint_folder.is_empty() else "user://movies"

static func snapshot_actor(resident: Resident) -> Dictionary:
	return {"id":resident.resident_id,"name":resident.resident_name,"position":resident.position,
		"yaw":resident.visual.rotation.y,"appearance":{"coat":resident.coat_color,
		"child":resident.is_child,"shape":resident.body_shape,"fur":resident.fur_pattern,
		"accents":resident.fur_accents.duplicate(),"clothes":resident.clothes,"extra":resident.extra,
		"uniform":resident.uniform,"uniform_extra":resident.uniform_extra,"role":resident.uniform_role,
		"style":"" if resident.uniform_style == Resident.NO_WORKWEAR else resident.uniform_style,
		"casual":resident.wearing_casual or resident.uniform_style == Resident.NO_WORKWEAR,"cape":resident.cape,"shoes":resident.shoes,
		"charms":resident.croc_charms,"blush":resident.has_blush,"expression":resident.expression,
		"sticker":resident.clinic_sticker,"swimsuit":resident.wearing_swimsuit,"jersey":resident.sports_jersey,
		"makeup":resident.makeup_image.save_png_to_buffer() if resident.makeup_image != null else PackedByteArray()}}

func create(town, title: String, aspect := "16:9", conversation := false) -> void:
	var cast := []
	for resident in town.residents:
		cast.append(snapshot_actor(resident))
	var focus: Vector3 = town.town_focus
	if town.selected != null and town.view != town.View.TOWN:
		focus = town.selected.position
	var clearance := Rect2i()
	if conversation:
		var mark := _opening_mark(town.editor,focus)
		focus = Editor.center(mark)
		clearance = Rect2i(mark+Vector2i(-4,-2),Vector2i(9,12))
	var set_snapshot := {"pieces":town.editor.pieces.duplicate(true),"structures":{},
		"off":town.editor.unpowered_fixtures.duplicate(true),"time":town.home.game_time/town.home.HOUR,
		"light":clampf(town.daylight,0,1),"rain":town.Garden.weather_at(town.home.game_time,town.home.HOUR) == town.Garden.Weather.RAIN,
		"focus":focus,"forest":not town.neighborhood.forest_batches.is_empty()}
	if clearance.has_area():
		set_snapshot["clearing"] = clearance
	for id in town.editor.structures:
		var site: Dictionary = town.editor.structures[id]
		set_snapshot.structures[id] = {"type":site.type,"cell":site.cell,
			"footprint":site.get("footprint",town.editor.venue_boundaries.get(id,{}).get("tiles",{})).duplicate()}
	data = {"version":VERSION,"id":new_id(),"title":title,"aspect":aspect,"set":set_snapshot,
		"cast":cast,"shots":[],"media":{}}
	var opening := new_shot("Opening",90)
	if conversation:
		opening.camera[0] = frame_camera(focus+Vector3.UP*.88,Vector3(0,.50,5.8))
	for i in mini(2,cast.size()):
		var actor: Dictionary = cast[i]
		var position := focus + Vector3(-.66 if i == 0 else .66,0,0)
		var key := default_actor(actor)
		key.position = position
		key.yaw = .68 if i == 0 else -.68
		opening.actors[actor.id] = [key]
	if conversation and cast.size() >= 2:
		opening.name = "The invitation"
		opening.actors[cast[0].id][0].pose = "Wave"
		var cut := frame_camera(opening.actors[cast[0].id][0].position+Vector3.UP*.97,Vector3(.67,.24,2.8))
		cut.frame = 48
		cut.cut = true
		opening.camera.append(cut)
		opening.dialogue.append({"start":8,"end":78,"actor":cast[0].id,"text":"Coming with me?","style":"bubble"})
		var reverse := new_shot("A surprise",75,0)
		reverse.actors[cast[0].id][0].pose = "Stand"
		reverse.actors[cast[1].id][0].expression = 2
		var target: Vector3 = reverse.actors[cast[1].id][0].position + Vector3.UP*1.03
		reverse.camera[0] = frame_camera(target,Vector3(-.85,.25,2.9))
		reverse.dialogue.append({"start":8,"end":70,"actor":cast[1].id,"text":"I thought you’d never ask!","style":"subtitle"})
		var ending := new_shot("Together",75,1)
		ending.camera[0] = frame_camera(focus+Vector3.UP*.85,Vector3(.32,.72,6.0))
		ending.actors[cast[0].id][0].pose = "Point"
		ending.dialogue.append({"start":5,"end":65,"actor":cast[0].id,"text":"Then let's go!","style":"subtitle"})

static func _opening_mark(editor, focus: Vector3) -> Vector2i:
	var start := Editor.cell_at(focus)
	# Leave a corridor for the cast, two-shot lens and both reverse angles.
	for radius in 18:
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(z)) != radius:
					continue
				var tile := start+Vector2i(x,z)
				if _has_sightline(editor,tile):
					return tile
	return start

static func _has_sightline(editor, tile: Vector2i) -> bool:
	for dx in range(-2,3):
		for dz in range(-1,9):
			var here := tile+Vector2i(dx,dz)
			if not Editor.on_board(here) or editor.occupied_cells.has(here) or editor.building_owner_at.has(here):
				return false
			if editor.pieces.has(Vector4i(0,here.x,here.y,2)) or editor.pieces.has(Vector4i(0,here.x,here.y,3)):
				return false
	return true

static func frame_camera(target: Vector3, offset: Vector3) -> Dictionary:
	var direction := -offset.normalized()
	var up := Vector3.FORWARD if absf(direction.dot(Vector3.UP)) > .999 else Vector3.UP
	return {"frame":0,"position":target+offset,"rotation":Basis.looking_at(direction,up).get_rotation_quaternion(),
		"fov":49.0,"mode":"free","actor":"","ease":"smooth"}

static func default_actor(actor: Dictionary) -> Dictionary:
	return {"frame":0,"position":actor.position,"yaw":actor.yaw,"pose":"Stand",
		"expression":actor.appearance.expression,"prop":"None","look_at":"","ease":"linear"}

func new_shot(label: String, frames := 90, from_shot := -1) -> Dictionary:
	var camera := frame_camera(data.set.focus+Vector3.UP*.93,Vector3(0,.65,4.2))
	var shot := {"id":new_id(),"name":label,"scene":"Scene 1","frames":maxi(1,frames),"actors":{},
		"camera":[camera],"dialogue":[],"audio":[],"markers":[],"takes":[]}
	if from_shot >= 0 and from_shot < data.shots.size():
		var previous: Dictionary = data.shots[from_shot]
		var last := int(previous.frames)-1
		shot.scene = previous.get("scene","Scene 1")
		var lens := camera_at(from_shot,last)
		for setting in ["story","roofs","hour"]:
			if previous.has(setting):
				shot[setting] = previous[setting]
		lens.frame = 0
		shot.camera = [lens]
		for id in previous.actors:
			var actor := actor_at(from_shot,last,id)
			if not actor.is_empty():
				actor.frame = 0
				shot.actors[id] = [actor]
	data.shots.append(shot)
	return shot

static func put_key(keys: Array, key: Dictionary) -> void:
	var index := keys.bsearch_custom(key.frame,func(entry,frame): return entry.frame < frame)
	if index < keys.size() and keys[index].frame == key.frame:
		keys[index] = key.duplicate(true)
	else:
		keys.insert(index,key.duplicate(true))

func duration_frames() -> int:
	var total := 0
	for shot in data.get("shots",[]):
		total += int(shot.frames)
	return total

func locate(frame: int) -> Vector2i:
	var local := maxi(frame,0)
	for i in data.shots.size():
		if local < data.shots[i].frames:
			return Vector2i(i,local)
		local -= int(data.shots[i].frames)
	var last: int = data.shots.size()-1
	return Vector2i(last,int(data.shots[last].frames)-1) if last >= 0 else Vector2i(-1,0)

func cast_member(id: String) -> Dictionary:
	for actor in data.cast:
		if actor.id == id:
			return actor
	return {}

static func _sample_keys(keys: Array, frame: int, base: Dictionary) -> Dictionary:
	var result := base.duplicate()
	if keys.is_empty():
		return result
	var end := keys.bsearch_custom(frame,func(entry,value): return entry.frame <= value)
	var index := maxi(0,end-1)
	var first: Dictionary = keys[index]
	result.merge(first,true)
	if end == 0 or end >= keys.size() or first.get("ease","linear") == "hold":
		return result
	var second: Dictionary = keys[end]
	if second.get("cut",false):
		return result
	var t := inverse_lerp(float(first.frame),float(second.frame),float(frame))
	if first.get("ease","linear") == "smooth":
		t = smoothstep(0.0,1.0,t)
	if second.has("position"):
		result.position = result.position.lerp(second.position,t)
	if second.has("rotation"):
		result.rotation = result.rotation.slerp(second.rotation,t).normalized()
	if second.has("yaw"):
		result.yaw = lerp_angle(result.yaw,second.yaw,t)
	if second.has("fov"):
		result.fov = lerpf(result.fov,second.fov,t)
	return result

func actor_at(index: int, frame: int, id: String) -> Dictionary:
	var actor := cast_member(id)
	var keys: Array = data.shots[index].actors.get(id,[])
	if actor.is_empty() or keys.is_empty():
		return {}
	return _sample_keys(keys,frame,default_actor(actor))

func camera_at(index: int, frame: int) -> Dictionary:
	var base := frame_camera(data.set.focus+Vector3.UP,Vector3(0,.65,4.2))
	return _sample_keys(data.shots[index].camera,frame,base)

func sample(index: int, frame: int) -> Dictionary:
	var shot: Dictionary = data.shots[index]
	var local := clampi(frame,0,shot.frames-1)
	var actors := {}
	for id in shot.actors:
		var actor := actor_at(index,local,id)
		if not actor.is_empty():
			if actor.pose == Format.Watering.POSE:
				var keys: Array = shot.actors[id]
				var start := keys.bsearch_custom(actor.frame,func(key,value): return key.frame < value)
				while start > 0 and local-int(keys[start].frame) < Format.Watering.SECONDS*FPS \
						and keys[start-1].get("pose","Stand") == actor.pose:
					start -= 1
				actor.pose_elapsed = maxf(0.0,float(local-int(keys[start].frame))/FPS)
			actors[id] = actor
	var dialogue := []
	for cue in shot.dialogue:
		if cue.start <= local and local < cue.end:
			dialogue.append(cue)
	return {"actors":actors,"camera":camera_at(index,local),"dialogue":dialogue}

static func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var sha := HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(bytes)
	return sha.finish()

func _fail(reason: String, code: Error) -> Error:
	error_message = reason
	return code

func save_to(path: String) -> Error:
	if not Format.valid(data):
		return _fail("The movie contains an invalid scene or media reference.",ERR_INVALID_DATA)
	var bytes := var_to_bytes(data)
	if bytes.size() > MAX_FILE:
		return _fail("This movie exceeds the portable file size limit.",ERR_OUT_OF_MEMORY)
	var directory := path.get_base_dir()
	var err := DirAccess.make_dir_recursive_absolute(directory)
	if err != OK:
		return _fail("Could not create the movie folder.",err)
	var temporary := path+"."+new_id()+".tmp"
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file == null:
		return _fail("Could not open the movie for writing.",FileAccess.get_open_error())
	file.store_buffer(MAGIC.to_ascii_buffer())
	file.store_buffer(_digest(bytes))
	file.store_buffer(bytes)
	file.flush()
	err = file.get_error()
	file.close()
	if err == OK:
		err = DirAccess.rename_absolute(temporary,path)
	if err != OK:
		DirAccess.remove_absolute(temporary)
		return _fail("Could not finish saving the movie.",err)
	error_message = ""
	return OK

func load_from(path: String) -> Error:
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null:
		return _fail("Could not open the movie.",FileAccess.get_open_error())
	if file.get_length() <= 40 or file.get_length() > MAX_FILE+40 or file.get_buffer(8).get_string_from_ascii() != MAGIC:
		return _fail("This file is not a supported Capybara City movie.",ERR_FILE_UNRECOGNIZED)
	var digest := file.get_buffer(32)
	var bytes := file.get_buffer(file.get_length()-40)
	file.close()
	if digest != _digest(bytes):
		return _fail("The movie is damaged or incomplete.",ERR_FILE_CORRUPT)
	# Object decoding must stay disabled for files received from another player.
	var decoded: Variant = bytes_to_var(bytes)
	if not Format.valid(decoded,true):
		return _fail("The movie contains unsupported or damaged instructions.",ERR_INVALID_DATA)
	data = decoded
	error_message = ""
	return OK

func add_audio(path: String) -> String:
	var format := path.get_extension().to_lower()
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null or not format in ["wav","mp3","ogg"] or file.get_length() <= 0 or file.get_length() > Format.MAX_MEDIA:
		error_message = "Choose a WAV, MP3 or Ogg audio file up to 128 MiB."
		return ""
	var bytes := file.get_buffer(file.get_length())
	var id := _digest(bytes).hex_encode()
	if not Format.valid_media(format,bytes):
		error_message = "The selected file has an unsupported audio header."
		return ""
	data.media[id] = {"name":path.get_file(),"format":format,"bytes":bytes}
	error_message = ""
	return id

func audio_path(ref: String) -> String:
	if Format.builtin_audio(ref):
		return ref
	if not data.media.has(ref):
		return ""
	var entry: Dictionary = data.media[ref]
	var folder := "user://movie-audio-cache"
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ""
	var path := folder.path_join(ref+"."+entry.format)
	if FileAccess.file_exists(path) and FileAccess.get_sha256(path) == ref:
		return path
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null:
		return ""
	file.store_buffer(entry.bytes)
	file.flush()
	return path if file.get_error() == OK else ""

func audio_cues() -> Array:
	var cues := []
	var first := 0
	for shot in data.shots:
		for clip in shot.audio:
			var start := maxi(0,clip.start)
			var end := mini(shot.frames,clip.end)
			if end <= start:
				continue
			var ref: String = clip.get("media","")
			var cue := {"start_frame":first+start,"duration_frames":end-start,
				"source_frame":int(clip.get("offset",0)),"gain_db":float(clip.get("gain_db",0.0)),
				"loop":clip.get("loop",false)}
			if data.media.has(ref):
				cue.bytes = data.media[ref].bytes
				cue.format = data.media[ref].format
			elif Format.builtin_audio(ref):
				cue.path = ref
			else:
				continue
			cues.append(cue)
		first += int(shot.frames)
	return cues
