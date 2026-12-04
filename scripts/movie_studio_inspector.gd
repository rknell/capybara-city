extends RefCounted

const Film = preload("res://scripts/movie_project.gd")
const Resident = preload("res://scripts/resident.gd")
const Format = preload("res://scripts/movie_format.gd")
const Sound = preload("res://scripts/movie_audio.gd")
const TRACKS := {
	"First light":"res://assets/audio/score/first-light.ogg",
	"Morning market":"res://assets/audio/score/morning-market.ogg",
	"Pondside picnic":"res://assets/audio/score/pondside-picnic.ogg",
	"Lantern walk":"res://assets/audio/score/lantern-walk.ogg",
	"Rain":"res://assets/audio/rain-in-the-garden.ogg",
	"Pond":"res://assets/audio/pond-trickle.ogg"}
var studio
var drag_at := Vector2.ZERO
var dragging := false
var dragged := false
var lens := {}
var move_dir := Vector2.ZERO
var take_pose := "Stand"
var voice_start := 0
var voice_shot := 0
var last_view_id := ""
var cut_mode := false
var route_frames := 45
var edit_line := -1
var edit_sound := -1

func draw(box: Control) -> void:
	if studio.exporting: return
	if last_view_id != studio.shot().id:
		edit_line = -1
		edit_sound = -1
		last_view_id = studio.shot().id
	if not studio.take.is_empty() or not studio.pending_take.is_empty():
		_take_panel(box)
		return
	if studio.voice_recording:
		studio.label(box,"● Recording voice")
		studio.button(box,"Finish voice recording",stop_voice)
		studio.button(box,"Discard voice recording",func():
			studio.audio.cancel_recording()
			studio.audio.stop_playback()
			studio.voice_recording = false
			studio.refresh())
		return
	if studio.read_only:
		var message: Label = studio.label(box,"Play, scrub or export this saved movie.")
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for data in studio.shot().dialogue:
			var line: Label = studio.label(box,studio.actor_name(data.actor)+"  ·  "+data.text)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	match studio.tab:
		"Shot": _shot_panel(box)
		"Cast": _cast_panel(box)
		"Camera": _camera_panel(box)
		"Lines": _line_panel(box)
		"Sound": _sound_panel(box)

func field(box: Control,title: String,value: String) -> LineEdit:
	studio.label(box,title)
	var edit := LineEdit.new()
	edit.accessibility_name = title
	edit.placeholder_text = title
	edit.text = value
	edit.max_length = 240
	edit.custom_minimum_size.y = 43
	box.add_child(edit)
	return edit

func number(box: Control,title: String,value: float,low: float,high: float,step := 1.0) -> SpinBox:
	var row := HBoxContainer.new()
	box.add_child(row)
	var name: Label = studio.label(row,title)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var edit := SpinBox.new()
	edit.min_value = low
	edit.max_value = high
	edit.step = step
	edit.value = value
	edit.accessibility_name = title
	edit.custom_minimum_size = Vector2(113,42)
	row.add_child(edit)
	return edit

func options(box: Control,title: String,labels: Array,current: String,select := Callable()) -> OptionButton:
	if title!="Actor": studio.label(box,title)
	var choose := OptionButton.new()
	choose.accessibility_name = title
	choose.custom_minimum_size.y = 42
	for text in labels: choose.add_item(str(text))
	choose.select(maxi(labels.find(current),0))
	box.add_child(choose)
	if select.is_valid():
		choose.item_selected.connect(func(index): select.call(labels[index]))
	return choose

func _shot_panel(box: Control) -> void:
	var shot: Dictionary = studio.shot()
	var title := field(box,"Movie title",studio.project.title)
	var scene := field(box,"Scene name",shot.get("scene","Scene 1"))
	var name := field(box,"Shot name",shot.name)
	var duration := number(box,"Shot length (seconds)",shot.frames/30.0,1.0/30,600,1.0/30)
	var ratio := options(box,"Movie format",["16:9","9:16"],studio.project.aspect)
	var hour := number(box,"Hour of day",shot.get("hour",studio.project.set.time),0,23.99,.25)
	var floor_level := number(box,"Floor (-1 shows all)",shot.get("story",-1),-1,Film.Editor.MAX_STORIES-1)
	var roofs := CheckBox.new()
	roofs.text = "Show roofs"
	roofs.button_pressed = shot.get("roofs",false)
	box.add_child(roofs)
	studio.button(box,"Apply shot settings",func():
		var frames := clampi(roundi(duration.value*30),1,18000)
		if title.text.strip_edges().is_empty() or name.text.strip_edges().is_empty():
			studio.status.text = "Give the movie and shot a name."
			return
		var apply := func():
			studio.push_edit()
			studio.project.title = title.text.strip_edges().left(80)
			shot.scene = scene.text.strip_edges().left(80)
			shot.name = name.text.strip_edges().left(80)
			shot.hour = hour.value
			shot.story = roundi(floor_level.value)
			shot.roofs = roofs.button_pressed
			studio.project.aspect = ratio.get_item_text(ratio.selected)
			trim_shot(shot,frames)
			studio.resize_preview()
			studio.changed("Shot settings saved")
		if frames < int(shot.frames):
			studio.confirm("Shorten shot","Cues beyond the new ending will be trimmed.",apply,"Shorten")
		else: apply.call())
	var row = studio.list_row(box)
	studio.button(row,"Duplicate",duplicate_shot)
	studio.button(row,"Move left",move_shot.bind(-1)).disabled = studio.shot_index==0
	studio.button(row,"Move right",move_shot.bind(1)).disabled = studio.shot_index==studio.project.shots.size()-1
	studio.button(row,"Delete shot",func(): studio.confirm("Delete shot",shot.name,remove_shot,"Delete")).disabled = studio.project.shots.size()==1
	studio.button(row,"Add marker",func():
		studio.push_edit()
		shot.markers.append({"frame":studio.frame,"name":"Mark %d" % (shot.markers.size()+1)})
		studio.changed())
	for marker in shot.markers:
		studio.button(box,"%s   %s" % [studio.time_text(marker.frame),marker.name],studio.jump_to.bind(marker.frame))

func trim_shot(shot: Dictionary,frames: int) -> void:
	if frames>=int(shot.frames):
		shot.frames = frames
		return
	for id in shot.actors:
		var last: Dictionary = studio.film.actor_at(studio.shot_index,frames-1,id)
		shot.actors[id] = shot.actors[id].filter(func(k): return k.frame<frames)
		last.frame = frames-1
		Film.put_key(shot.actors[id],last)
	var last: Dictionary = studio.film.camera_at(studio.shot_index,frames-1)
	last.frame = frames-1
	shot.camera = shot.camera.filter(func(k): return k.frame<frames)
	Film.put_key(shot.camera,last)
	for lane in ["dialogue","audio"]:
		shot[lane] = shot[lane].filter(func(cue): return cue.start<frames)
		for cue in shot[lane]: cue.end = mini(cue.end,frames)
	shot.markers = shot.markers.filter(func(marker): return marker.frame<frames)
	for entry in shot.takes:
		entry.keys = entry.keys.filter(func(k): return k.frame<frames)
		entry.end = mini(frames,entry.get("end",frames))
	shot.takes = shot.takes.filter(func(item): return not item.keys.is_empty() and item.start<frames)
	shot.frames = frames

func duplicate_shot() -> void:
	studio.push_edit()
	var copy: Dictionary = studio.shot().duplicate(true)
	copy.id = Film.new_id()
	copy.name = str(copy.name).left(74)+" copy"
	studio.project.shots.insert(studio.shot_index+1,copy)
	studio.shot_index += 1
	studio.changed()

func move_shot(direction: int) -> void:
	var to := clampi(studio.shot_index+direction,0,studio.project.shots.size()-1)
	if to==studio.shot_index: return
	studio.push_edit()
	var moving: Dictionary = studio.project.shots.pop_at(studio.shot_index)
	studio.project.shots.insert(to,moving)
	studio.shot_index = to
	studio.changed()

func remove_shot() -> void:
	if studio.project.shots.size()<2: return
	studio.push_edit()
	studio.project.shots.remove_at(studio.shot_index)
	studio.frame = 0
	studio.changed()

func _cast_picker(box: Control) -> void:
	studio.label(box,"Actor")
	var names := []
	var ids := []
	for member in studio.project.cast:
		ids.append(member.id)
		names.append(member.name)
	var picker := options(box,"Actor",names,studio.actor_name(studio.actor_id))
	for i in studio.project.cast.size():
		var model = studio.stage.actors.get(studio.project.cast[i].id)
		# Town portraits are cached for live residents; avoid caching stage clones across projects.
		for resident in studio.town.residents:
			if resident.resident_id==studio.project.cast[i].id and model!=null:
				picker.set_item_icon(i,studio.town.hud.resident_portrait(resident))
				break
	picker.add_theme_constant_override("icon_max_width",38)
	picker.item_selected.connect(func(index):
		studio.actor_id = ids[index]
		studio.guide = ""
		studio.draw_inspector())

func actor_key() -> Dictionary:
	var key: Dictionary = studio.film.actor_at(studio.shot_index,studio.frame,studio.actor_id)
	if not key.is_empty(): key.frame = studio.frame
	return key

func actor_change(property: String,value) -> void:
	var key := actor_key()
	if key.is_empty(): return
	studio.push_edit()
	key[property] = value
	if property=="yaw": key.look_at = ""
	Film.put_key(studio.shot().actors[studio.actor_id],key)
	studio.changed()

func _cast_panel(box: Control) -> void:
	_cast_picker(box)
	var shot: Dictionary = studio.shot()
	if not shot.actors.has(studio.actor_id):
		studio.button(box,"Cast in this shot",func():
			var member: Dictionary = studio.film.cast_member(studio.actor_id)
			if member.is_empty(): return
			studio.push_edit()
			var key := Film.default_actor(member)
			key.position = studio.project.set.focus
			shot.actors[studio.actor_id] = [key]
			studio.changed())
		return
	var key := actor_key()
	var pose := options(box,"Pose",Film.POSES,key.pose,func(value): actor_change("pose",value))
	pose.tooltip_text = "Pose at this frame"
	if key.pose == Film.Format.Watering.POSE:
		if studio.project.set.rain:
			studio.label(box,"Watering is skipped on rainy sets.")
		else:
			studio.label(box,"Face the actor toward a window planter from a step back. The clip runs for five seconds.")
	options(box,"Expression",Resident.EXPRESSIONS,Resident.EXPRESSIONS[clampi(key.expression,0,Resident.EXPRESSIONS.size()-1)],func(value):
		actor_change("expression",Resident.EXPRESSIONS.find(value)))
	options(box,"Held prop",Film.PROPS,key.prop,func(value): actor_change("prop",value))
	var gaze_names := ["Face mark"]
	var gaze_ids := [""]
	for id in shot.actors:
		if id!=studio.actor_id:
			gaze_ids.append(id)
			gaze_names.append("Look at "+studio.actor_name(id))
	var gaze := options(box,"Look at",gaze_names,gaze_names[maxi(gaze_ids.find(key.look_at),0)])
	gaze.item_selected.connect(func(index): actor_change("look_at",gaze_ids[index]))
	var row = studio.list_row(box)
	studio.button(row,"Move to mark",func(): arm("place"))
	studio.button(row,"Face mark",func(): arm("face"))
	studio.button(row,"Step up",func(): actor_change("position",key.position+Vector3.UP*.20))
	studio.button(row,"Step down",func(): actor_change("position",key.position-Vector3.UP*.20))
	var length := number(box,"Walk duration (seconds)",route_frames/30.0,.1,60,.1)
	studio.button(box,"Walk to mark",func():
		route_frames=roundi(length.value*30)
		arm("walk"))
	if studio.guide in ["place","face","walk"]: studio.label(box,"Tap a spot in the movie frame.")
	if key.prop!="None" and shot.actors.size()>1:
		var partners := []
		var partner_ids := []
		for id in shot.actors:
			if id!=studio.actor_id:
				partners.append(studio.actor_name(id))
				partner_ids.append(id)
		var receiver := options(box,"Give held prop to",partners,partners[0])
		studio.button(box,"Hand over "+str(key.prop),func(): handoff_prop(partner_ids[receiver.selected]))
	studio.button(box,"Record actor take",begin_take.bind(studio.actor_id))
	_key_list(box,shot.actors[studio.actor_id],studio.actor_id)
	studio.button(box,"Remove from shot",func():
		if shot.actors.size()==1:
			studio.status.text = "Keep one actor on set."
			return
		studio.confirm("Remove actor","Remove %s and their cues from this shot?" % studio.actor_name(studio.actor_id),func():
			studio.push_edit()
			var id: String = studio.actor_id
			shot.actors.erase(id)
			shot.dialogue = shot.dialogue.filter(func(cue): return cue.actor!=id)
			shot.takes = shot.takes.filter(func(t): return t.target!=id)
			for track in shot.actors.values():
				for mark in track:
					if mark.get("look_at","")==id: mark.look_at = ""
			for cam in shot.camera:
				if cam.get("actor","")==id:
					cam.actor = ""
					cam.mode = "free"
			studio.changed(),"Remove"))

func handoff_prop(receiver_id: String) -> void:
	var shot: Dictionary = studio.shot()
	var from := actor_key()
	var to: Dictionary = studio.film.actor_at(studio.shot_index,studio.frame,receiver_id)
	if from.is_empty() or to.is_empty() or from.prop=="None" or receiver_id==studio.actor_id: return
	if to.prop!="None":
		studio.status.text = studio.actor_name(receiver_id)+" needs a free paw."
		return
	if from.position.distance_to(to.position)>2.2:
		studio.status.text = "Move the two actors within paw's reach first."
		return
	studio.push_edit()
	var prop: String = from.prop
	var at: int = studio.frame
	var approach := maxi(0,at-6)
	for id in [studio.actor_id,receiver_id]:
		var reach: Dictionary = studio.film.actor_at(studio.shot_index,approach,id)
		reach.frame = approach
		reach.pose = "Point"
		reach.look_at = receiver_id if id==studio.actor_id else studio.actor_id
		Film.put_key(shot.actors[id],reach)
	from.frame = at
	to.frame = at
	from.prop = "None"
	to.prop = prop
	from.pose = "Point"
	to.pose = "Point"
	from.look_at = receiver_id
	to.look_at = studio.actor_id
	Film.put_key(shot.actors[studio.actor_id],from)
	Film.put_key(shot.actors[receiver_id],to)
	studio.changed("Handed "+prop+" to "+studio.actor_name(receiver_id))

func arm(value: String) -> void:
	studio.stop()
	studio.guide = value
	if value=="camera":
		lens = studio.film.camera_at(studio.shot_index,studio.frame).duplicate()
		lens.frame = studio.frame
		lens.mode = "free"
		lens.actor = ""
		lens.position = studio.stage.camera.position
		lens.rotation = studio.stage.camera.quaternion
	studio.draw_inspector()

func _camera_panel(box: Control) -> void:
	_cast_picker(box)
	var transition := options(box,"Next camera change",["Move to","Cut to"],"Cut to" if cut_mode else "Move to")
	transition.item_selected.connect(func(index): cut_mode = index==1)
	var row = studio.list_row(box)
	for name in ["Wide","Two-shot","Close-up","Over shoulder","Follow","Director POV"]:
		studio.button(row,name,camera_preset.bind(name))
	if studio.guide=="camera":
		var hint: Label = studio.label(box,"Drag to aim. WASD flies, Q/E lowers or raises. The arrows also move the camera.")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_direction_buttons(box,func(dx,dz): lens_move(dx,dz))
		var heights = studio.list_row(box)
		studio.button(heights,"Raise",func(): lens.position.y+=.35; preview_lens())
		studio.button(heights,"Lower",func(): lens.position.y-=.35; preview_lens())
		studio.button(heights,"Zoom in",func(): lens.fov=clampf(lens.fov-5,20,100); preview_lens())
		studio.button(heights,"Zoom out",func(): lens.fov=clampf(lens.fov+5,20,100); preview_lens())
		studio.button(box,"Cut to this framing" if cut_mode else "Set camera key",func():
			var key := lens.duplicate()
			studio.guide = ""
			save_camera(key))
		studio.button(box,"Cancel framing",func():
			studio.guide = ""
			studio.refresh())
	else:
		studio.button(box,"Free camera · frame a key",arm.bind("camera"))
	studio.button(box,"Record moving camera",begin_take.bind("camera"))
	_key_list(box,studio.shot().camera,"camera")

func _direction_buttons(box: Control,callback: Callable) -> void:
	var row = studio.list_row(box)
	for item in [["←", -1,0],["↑",0,-1],["↓",0,1],["→",1,0]]:
		studio.button(row,item[0],callback.bind(item[1],item[2]))

func _key_list(box: Control,keys: Array,target: String) -> void:
	var current: Dictionary = {}
	for key in keys:
		if key.frame == studio.frame: current = key
	var group = studio.list_row(box)
	var nearby: int = keys.bsearch_custom(studio.frame,func(entry,at): return entry.frame<at)
	for index in range(maxi(0,nearby-3),mini(keys.size(),nearby+4)):
		var key: Dictionary = keys[index]
		studio.button(group,studio.time_text(key.frame),studio.jump_to.bind(key.frame))
	if not current.is_empty():
		if target=="camera":
			var cut := CheckBox.new()
			cut.text = "Hard cut at this key"
			cut.button_pressed = current.get("cut",false)
			box.add_child(cut)
			cut.toggled.connect(func(on):
				studio.push_edit()
				current.cut = on
				studio.changed())
		var timing := number(box,"Keyframe",current.frame,0,studio.shot().frames-1)
		studio.button(box,"Move key to frame",func():
			var at := roundi(timing.value)
			if keys.any(func(k): return k.frame==at):
				studio.status.text="Choose an empty frame."
				return
			studio.push_edit()
			keys.erase(current)
			current.frame=at
			Film.put_key(keys,current)
			studio.frame=at
			studio.changed())
		options(box,"Move to next key",["smooth","linear","hold"],current.get("ease","linear"),func(value):
			studio.push_edit()
			current.ease = value
			studio.changed())
		if keys.size()>1:
			studio.button(box,"Remove this key",func():
				studio.push_edit()
				keys.erase(current)
				studio.changed())
	for item in studio.shot().takes:
		if item.target == target:
			studio.button(box,"Use "+str(item.name),func():
				studio.push_edit()
				if target=="camera": studio.shot().camera = item.keys.duplicate(true)
				else: studio.shot().actors[target] = item.keys.duplicate(true)
				studio.changed())

func camera_preset(preset: String) -> void:
	var shot: Dictionary = studio.shot()
	var subject: Dictionary = studio.film.actor_at(studio.shot_index,studio.frame,studio.actor_id)
	if subject.is_empty() and preset!="Wide":
		studio.status.text = "Add this actor to the shot first."
		return
	var center: Vector3 = studio.project.set.focus+Vector3.UP
	var actors: Array = shot.actors.keys()
	if not actors.is_empty():
		center = Vector3.ZERO
		for id in actors: center += studio.film.actor_at(studio.shot_index,studio.frame,id).position
		center = center/actors.size()+Vector3.UP
	var camera_key: Dictionary
	match preset:
		"Director POV":
			camera_key = studio.film.camera_at(studio.shot_index,studio.frame).duplicate()
			camera_key.mode = "pov"
			camera_key.actor = studio.actor_id
		"Follow":
			camera_key = Film.frame_camera(subject.position+Vector3.UP,Vector3(2.5,1.2,4))
			camera_key.mode = "follow"
			camera_key.actor = studio.actor_id
		"Close-up": camera_key = Film.frame_camera(subject.position+Vector3.UP,Vector3(.36,.12,2.1).rotated(Vector3.UP,subject.yaw))
		"Over shoulder":
			var partner: Vector3 = subject.position+Vector3.FORWARD
			for id in actors:
				if id!=studio.actor_id:
					partner = studio.film.actor_at(studio.shot_index,studio.frame,id).position
					break
			var target: Vector3 = partner + Vector3.UP
			var direction: Vector3 = subject.position - partner
			direction.y = 0
			if direction.length_squared()<.01: direction = Vector3.BACK
			var offset: Vector3 = direction + direction.normalized()*.75+Vector3.UP*.35+direction.normalized().cross(Vector3.UP)*.52
			camera_key = Film.frame_camera(target,offset)
		"Two-shot":
			var radius := 0.0
			for id in actors:
				var origin: Vector3 = studio.film.actor_at(studio.shot_index,studio.frame,id).position
				radius = maxf(radius,Vector2(origin.x-center.x,origin.z-center.z).length())
			camera_key = Film.frame_camera(center,Vector3(0,.35,maxf(3.8,radius*2.5)))
		_: camera_key = Film.frame_camera(center,Vector3(2.7,2.3,6.5))
	if preset=="Director POV":
		studio.push_edit()
		var operator := actor_key()
		operator.pose = "Hold camera"
		operator.prop = "Camera"
		Film.put_key(shot.actors[studio.actor_id],operator)
		camera_key.frame = studio.frame
		camera_key.cut = cut_mode
		Film.put_key(shot.camera,camera_key)
		studio.changed()
	else: save_camera(camera_key)

func save_camera(key: Dictionary) -> void:
	studio.push_edit()
	key.frame = studio.frame
	key.cut = cut_mode
	Film.put_key(studio.shot().camera,key)
	studio.changed()

func lens_move(dx: int,dz: int) -> void:
	var v := Basis(lens.rotation)*Vector3(dx,0,dz)
	lens.position += v*.4
	preview_lens()

func fly_camera(delta: float) -> void:
	if lens.is_empty(): return
	var focus = studio.get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	var direction := Vector3(
		int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_E))-int(Input.is_physical_key_pressed(KEY_Q)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	if direction.length_squared()<.01: return
	lens.position += Basis(lens.rotation)*direction.normalized()*delta*4
	preview_lens()

func preview_lens() -> void:
	studio.stage.camera.position = lens.position
	studio.stage.camera.quaternion = lens.rotation
	studio.stage.camera.fov = lens.fov

func _line_panel(box: Control) -> void:
	var lines: Array = studio.shot().dialogue
	if edit_line>=lines.size(): edit_line = -1
	for index in lines.size():
		var cue: Dictionary = lines[index]
		studio.button(box,"%s  %s" % [studio.time_text(cue.start),str(cue.text).left(23)],func():
			edit_line = index
			studio.jump_to(cue.start))
	var selected: Dictionary = lines[edit_line] if edit_line>=0 else {}
	var speakers := ["Narrator"]
	var ids := [""]
	for id in studio.shot().actors:
		ids.append(id)
		speakers.append(studio.actor_name(id))
	var speaker := options(box,"Speaker",speakers,speakers[maxi(ids.find(selected.get("actor",studio.actor_id)),0)])
	var text := field(box,"Dialogue or narration",selected.get("text",""))
	var style := options(box,"Caption style",["Subtitle","Speech bubble"],"Speech bubble" if selected.get("style","")=="bubble" else "Subtitle")
	var frames: int = studio.shot().frames
	var start := number(box,"In frame",selected.get("start",studio.frame),0,frames-1)
	var end := number(box,"Out frame",selected.get("end",mini(frames,studio.frame+60)),1,frames)
	studio.button(box,"Update line" if edit_line>=0 else "Add line",func():
		var value: String = text.text.strip_edges()
		if value.is_empty() or end.value<=start.value:
			studio.status.text = "Enter a line and an out frame after its start."
			return
		var id: String = ids[speaker.selected]
		var data := {"actor":id,"text":value,"start":roundi(start.value),"end":roundi(end.value),
			"style":"bubble" if style.selected==1 and id!="" else "subtitle"}
		studio.push_edit()
		if edit_line>=0: lines[edit_line] = data
		else: lines.append(data)
		edit_line = -1
		studio.changed("Line saved"))
	if edit_line>=0:
		var row = studio.list_row(box)
		studio.button(row,"New line",func(): edit_line=-1; studio.draw_inspector())
		studio.button(row,"Delete line",func():
			studio.push_edit()
			lines.remove_at(edit_line)
			edit_line = -1
			studio.changed())

func _sound_panel(box: Control) -> void:
	var clips: Array = studio.shot().audio
	if edit_sound>=clips.size(): edit_sound = -1
	for index in clips.size():
		var clip: Dictionary = clips[index]
		studio.button(box,"%s   %s" % [studio.time_text(clip.start),clip.get("name","Audio")],func():
			edit_sound = index
			studio.jump_to(clip.start))
	if edit_sound>=0:
		var clip: Dictionary = clips[edit_sound]
		var frames: int = studio.shot().frames
		var start := number(box,"In frame",clip.start,0,frames-1)
		var end := number(box,"Out frame",clip.end,1,frames)
		var offset := number(box,"Source offset (frames)",clip.get("offset",0),0,648000)
		var gain := number(box,"Volume (dB)",clip.get("gain_db",0),-60,6,.5)
		var loop := CheckBox.new()
		loop.text = "Loop audio"
		loop.button_pressed = clip.get("loop",false)
		box.add_child(loop)
		studio.button(box,"Update sound",func():
			if start.value>=end.value:
				studio.status.text = "Choose an out frame after the start."
				return
			studio.push_edit()
			clip.merge({"start":roundi(start.value),"end":roundi(end.value),"offset":roundi(offset.value),
				"gain_db":gain.value,"loop":loop.button_pressed},true)
			studio.changed())
		studio.button(box,"Delete sound",func():
			studio.push_edit()
			clips.remove_at(edit_sound)
			edit_sound = -1
			studio.changed())
	var choose := options(box,"Music or ambience",TRACKS.keys(),"First light")
	studio.button(box,"Add music or ambience",func():
		var title: String = choose.get_item_text(choose.selected)
		add_sound(TRACKS[title],title,true))
	studio.button(box,"Import audio…",func():
		studio.choose_file("Choose voice, music or effects","",["*.wav,*.ogg,*.mp3 ; Audio"],import_sound))
	studio.button(box,"Record voice…",func():
		studio.confirm("Record your voice","Your microphone will record audio for this shot.",start_voice,"Start recording"))

func add_sound(ref: String,title: String,loop: bool,length := 0) -> void:
	studio.push_edit()
	var frames: int = studio.shot().frames
	var end := mini(frames,studio.frame+length) if length>0 else frames
	studio.shot().audio.append({"media":ref,"name":title.left(80),"start":studio.frame,"end":end,
		"offset":0,"gain_db":-10.0 if loop else 0.0,"loop":loop})
	edit_sound = studio.shot().audio.size()-1
	studio.changed("Audio added")

func import_sound(path: String) -> void:
	if not studio.can_share_audio():
		studio.status.text = "This player can use the built-in soundtrack in a shared room."
		return
	var stream = Sound.stream_at(path)
	if stream==null:
		studio.status.text = "Choose playable WAV, Ogg or MP3 audio."
		return
	var ref: String = studio.film.add_audio(path)
	if ref.is_empty():
		studio.status.text = studio.film.error_message
		return
	add_sound(ref,path.get_file().get_basename(),false,maxi(1,ceili(stream.get_length()*30)))

func start_voice() -> void:
	if not studio.can_share_audio():
		studio.status.text = "Voice recording is unavailable for this player in a shared room."
		return
	studio.stop()
	var err: Error = studio.audio.start_recording()
	if err!=OK:
		studio.status.text = studio.audio.last_error if not studio.audio.last_error.is_empty() else "Microphone unavailable · "+error_string(err)
		return
	voice_shot = studio.shot_index
	voice_start = studio.frame
	studio.voice_recording = true
	studio.voice_elapsed = 0.0
	studio.audio.play_at_frame(studio.film.audio_cues(),studio.absolute_frame())
	studio.status.text = "● Recording microphone"
	studio.draw_inspector()

func stop_voice() -> void:
	if not studio.voice_recording: return
	studio.voice_recording = false
	studio.audio.stop_playback()
	var path: String = studio.audio.finish_recording("user://movie-voice-temp")
	studio.seek(voice_shot,voice_start)
	if not path.is_empty():
		import_sound(path)
		DirAccess.remove_absolute(path)
	else:
		studio.status.text = "No microphone audio was captured."
	studio.draw_inspector()

func preview_input(event: InputEvent) -> void:
	if studio.read_only or studio.exporting or studio.voice_recording: return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging = true
				dragged = false
				drag_at = event.position
			elif dragging:
				dragging = false
				if not dragged and studio.take.is_empty() and studio.guide in ["place","face","walk"]:
					place_mark(event.position)
				move_dir = Vector2.ZERO
			studio.preview.accept_event()
		elif event.pressed and studio.guide=="camera" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			lens_move(0,-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventMouseMotion and dragging:
		dragged = dragged or drag_at.distance_to(event.position)>5
		if not studio.take.is_empty():
			if drag_at.x<studio.preview.size.x*.45:
				move_dir = ((event.position-drag_at)/70.0).limit_length(1)
			elif studio.take.target=="camera":
				var live: Dictionary = studio.take.value
				turn_lens(live,event.relative)
			else:
				studio.take.value.yaw -= event.relative.x*.009
		elif studio.guide=="camera":
			turn_lens(lens,event.relative)
			preview_lens()
		studio.preview.accept_event()

func turn_lens(value: Dictionary,relative: Vector2) -> void:
	var angles: Vector3 = Basis(value.rotation).get_euler()
	angles.y -= relative.x*.006
	angles.x = clampf(angles.x-relative.y*.006,-1.53,1.53)
	value.rotation = Basis.from_euler(angles).get_rotation_quaternion()

func place_mark(at: Vector2) -> void:
	var key := actor_key()
	if key.is_empty(): return
	var size: Vector2 = studio.preview.size
	if size.x<=0 or size.y<=0: return
	var pixel := at/size*Vector2(studio.film_view.size)
	var origin: Vector3 = studio.stage.camera.project_ray_origin(pixel)
	var dir: Vector3 = studio.stage.camera.project_ray_normal(pixel)
	var mark: Variant = Plane(Vector3.UP,float(key.position.y)).intersects_ray(origin,dir)
	if mark==null:
		studio.status.text = "Tap visible ground in front of the camera."
		return
	if absf(mark.x)>90 or absf(mark.z)>90:
		studio.status.text = "Choose a mark inside the town."
		return
	var property: String = studio.guide
	studio.guide = ""
	if property=="walk":
		bake_walk(key,mark)
	elif property=="face":
		var towards: Vector3 = mark-key.position
		actor_change("yaw",atan2(towards.x,towards.z))
	else:
		actor_change("position",mark)

func bake_walk(start: Dictionary,target: Vector3) -> void:
	var path: Array = studio.stage.walk_path(start.position,target)
	if path.is_empty():
		studio.status.text = "No clear walking route to that mark."
		return
	var stop := mini(int(studio.shot().frames)-1,int(studio.frame)+route_frames)
	if stop<=int(studio.frame):
		studio.status.text = "Place the walk before the end of the shot."
		return
	var distance := 0.0
	var previous: Vector3 = start.position
	for pos: Vector3 in path:
		distance += previous.distance_to(pos)
		previous = pos
	if distance<.02: return
	studio.push_edit()
	var lane: Array = studio.shot().actors[studio.actor_id].filter(func(k): return k.frame<studio.frame or k.frame>stop)
	var key := start.duplicate()
	key.pose = "Walk"
	key.ease = "linear"
	key.frame = studio.frame
	var traveled := 0.0
	for pos: Vector3 in path:
		var delta: Vector3 = pos-key.position
		if delta.length()<.001: continue
		key.yaw = atan2(delta.x,delta.z)
		Film.put_key(lane,key)
		traveled += delta.length()
		key.frame = roundi(lerpf(studio.frame,stop,traveled/distance))
		key.position = pos
	key.frame = stop
	key.pose = "Stand"
	Film.put_key(lane,key)
	studio.shot().actors[studio.actor_id] = lane
	studio.changed("Walk recorded to the timeline")

func take_lane(target: String,shot: Dictionary) -> Array:
	return shot.camera if target=="camera" else shot.actors.get(target,[])

func replace_lane(target: String,shot: Dictionary,keys: Array) -> void:
	if target=="camera": shot.camera = keys
	else: shot.actors[target] = keys

func begin_take(target: String) -> void:
	if studio.busy() or studio.read_only: return
	studio.stop()
	var shot: Dictionary = studio.shot()
	if target!="camera" and not shot.actors.has(target): return
	for other in studio.remote_takes.values():
		if other.target == target and other.shot == shot.id:
			studio.status.text = "Another performer is recording this role."
			return
	if studio.frame>=int(shot.frames)-1: studio.seek(studio.shot_index,0)
	var key: Dictionary = studio.film.camera_at(studio.shot_index,studio.frame) if target=="camera" else studio.film.actor_at(studio.shot_index,studio.frame,target)
	if target=="camera":
		key.mode = "free"
		key.cut = false
		key.actor = ""
		key.position = studio.stage.camera.position
		key.rotation = studio.stage.camera.quaternion
	key.frame = studio.frame
	key.ease = "linear"
	studio.guide = ""
	move_dir = Vector2.ZERO
	take_pose = key.get("pose","Stand")
	if take_pose=="Walk": take_pose = "Stand"
	if (studio.dirty or studio.project_path.is_empty()) and not studio.save_project(): return
	var id := Film.new_id()
	studio.take = {"id":id,"target":target,"start":studio.frame,"elapsed":0.0,"keys":[key.duplicate()],
		"value":key,"base":take_lane(target,shot).duplicate(true)}
	studio.take_recording_changed.emit(true,target)
	studio.broadcast({"kind":"take_start","take":id,"actor":target,"frame":studio.frame})
	studio.broadcast({"kind":"take_pose","take":id,"actor":target,"frame":studio.frame,"key":key.duplicate()})
	studio.status.text = "● Recording "+("camera" if target=="camera" else studio.actor_name(target))
	studio.draw_inspector()
	studio.audio.play_at_frame(studio.film.audio_cues(),studio.absolute_frame())

func _take_panel(box: Control) -> void:
	if studio.take.is_empty():
		studio.label(box,"Review this take")
		studio.button(box,"▶ Replay take",func():
			studio.stop()
			studio.accumulator = 0
			studio.reviewing_take = true
			review_frame(studio.pending_take.start)
			studio.audio.play_at_frame(studio.film.audio_cues(),studio.absolute_frame()))
		studio.button(box,"Keep take",keep_take)
		studio.button(box,"Try again",func():
			var target: String = studio.pending_take.target
			var start: int = studio.pending_take.start
			discard_take()
			studio.seek(studio.shot_index,start)
			begin_take(target))
		studio.button(box,"Discard take",discard_take)
		return
	var target: String = studio.take.target
	var note: Label = studio.label(box,"● Recording · "+("Camera" if target=="camera" else studio.actor_name(target)))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hint: Label = studio.label(box,"WASD moves. Drag the left of the frame to move, or the right to turn.")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if target!="camera":
		options(box,"Perform pose",Film.POSES,take_pose,func(value): take_pose=value)
		options(box,"Expression",Resident.EXPRESSIONS,Resident.EXPRESSIONS[studio.take.value.expression],func(value):
			studio.take.value.expression = Resident.EXPRESSIONS.find(value))
	else:
		var row = studio.list_row(box)
		studio.button(row,"Raise",func(): studio.take.value.position.y+=.2)
		studio.button(row,"Lower",func(): studio.take.value.position.y-=.2)
	studio.button(box,"■ Stop take",finish_take)

func advance_take(delta: float) -> void:
	var recording: Dictionary = studio.take
	recording.elapsed += delta*30
	var last: int = studio.shot().frames-1
	var next := mini(last,int(recording.start)+floori(recording.elapsed))
	if next<=studio.frame: return
	var direction := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	direction = (direction+move_dir).limit_length(1)
	var value: Dictionary = recording.value
	var scale: float = (next-studio.frame)/30.0 * 3
	var basis: Basis = studio.stage.camera.basis
	if recording.target=="camera":
		basis = Basis(value.rotation)
		value.position += basis*Vector3(direction.x,0,direction.y)*scale
		if Input.is_physical_key_pressed(KEY_Q): value.position.y-=scale
		if Input.is_physical_key_pressed(KEY_E): value.position.y+=scale
	else:
		var motion := basis*Vector3(direction.x,0,direction.y)
		motion.y = 0
		if motion.length_squared()>.001:
			motion = motion.normalized()*direction.length()
			value.position += motion*scale
			value.yaw = atan2(motion.x,motion.z)
			value.pose = "Walk"
		else: value.pose = take_pose
	value.frame = next
	# Keep a short interval between movement samples, and capture the exact stop frame.
	if next-int(recording.keys.back().frame)>=3 or next==last:
		recording.keys.append(value.duplicate())
		studio.broadcast({"kind":"take_pose","take":recording.id,"actor":recording.target,"frame":next,"key":value.duplicate()})
	preview_take(recording,next)
	if next==last: finish_take()

func preview_take(recording: Dictionary,at: int) -> void:
	var shot: Dictionary = studio.shot()
	var target: String = recording.target
	var temporary: Array = [recording.value]
	if target != "camera" and recording.value.pose == Film.Format.Watering.POSE:
		temporary = recording.keys.duplicate()
		Film.put_key(temporary,recording.value)
	var original := take_lane(target,shot)
	replace_lane(target,shot,temporary)
	studio.seek(studio.shot_index,at)
	replace_lane(target,shot,original)

func review_frame(at: int) -> void:
	var pending: Dictionary = studio.pending_take
	if pending.is_empty(): return
	var shot: Dictionary = studio.shot()
	var previous := take_lane(pending.target,shot)
	replace_lane(pending.target,shot,pending.keys)
	studio.seek(studio.shot_index,at)
	replace_lane(pending.target,shot,previous)

func finish_take() -> void:
	if studio.take.is_empty(): return
	var recording: Dictionary = studio.take
	studio.take = {}
	studio.audio.stop_playback()
	recording.end = studio.frame+1
	Film.put_key(recording.keys,recording.value)
	studio.pending_take = recording
	studio.broadcast({"kind":"take_pose","take":recording.id,"actor":recording.target,"frame":studio.frame,"key":recording.value.duplicate(),"stopped":true})
	studio.backup_take()
	studio.take_recording_changed.emit(false,recording.target)
	move_dir = Vector2.ZERO
	dragging = false
	studio.status.text = "Take stopped · keep, retry or discard"
	studio.draw_inspector()

func combine_take(base: Array,recorded: Array,start: int,end: int) -> Array:
	var all: Array = base.filter(func(k): return k.frame<start or k.frame>=end)
	for key in recorded: Film.put_key(all,key)
	return all

func apply_take(shot: Dictionary,target: String,id: String,start: int,end: int,recorded: Array) -> void:
	var base := take_lane(target,shot)
	if shot.takes.all(func(t): return t.target!=target):
		shot.takes.append({"id":(str(shot.id)+target).sha256_text().left(24),"name":"Original performance","target":target,
			"start":0,"end":int(shot.frames),"keys":base.duplicate(true)})
	var merged := combine_take(base,recorded,start,end)
	var count: int = shot.takes.filter(func(t): return t.target==target).size()
	shot.takes.append({"id":id,"target":target,"name":"Take %d" % count,"start":start,"end":end,"keys":merged.duplicate(true)})
	replace_lane(target,shot,merged)

func keep_take() -> void:
	if studio.pending_take.is_empty(): return
	var data: Dictionary = studio.pending_take
	studio.pending_take = {}
	studio.push_edit()
	apply_take(studio.shot(),data.target,data.id,data.start,data.end,data.keys)
	studio.broadcast({"kind":"take_end","take":data.id,"actor":data.target,"frame":data.end-1,"keep":true})
	studio.changed("Performance saved")
	if studio.save_project(): studio.clear_take_recovery()

func discard_take() -> void:
	if studio.pending_take.is_empty(): return
	studio.stop()
	var data: Dictionary = studio.pending_take
	studio.pending_take = {}
	studio.broadcast({"kind":"take_end","take":data.id,"actor":data.target,"frame":data.end-1,"keep":false})
	studio.frame = data.start
	studio.refresh()
	studio.clear_take_recovery()
	studio.status.text = "Take discarded"

func receive_take(payload: Dictionary) -> void:
	var shot_index := -1
	for i in studio.project.shots.size():
		if studio.project.shots[i].id==payload.get("shot",""): shot_index=i
	if shot_index<0: return
	var shot: Dictionary = studio.project.shots[shot_index]
	var id: Variant = payload.get("take")
	var target: Variant = payload.get("actor")
	var at: Variant = payload.get("frame")
	if not id is String or id.length()!=24 or not id.is_valid_hex_number() or not target is String or (target!="camera" and not shot.actors.has(target)): return
	if not at is int or at<0 or at>=shot.frames: return
	match payload.get("kind",""):
		"take_start":
			if studio.remote_takes.size()>=8: return
			var my_take: Dictionary = studio.take if not studio.take.is_empty() else studio.pending_take
			if shot_index==studio.shot_index and my_take.get("target")==target:
				if not is_instance_valid(studio.coop_session) or studio.coop_session.role!="guest": return
				if not studio.take.is_empty(): finish_take()
				studio.stop()
				var interrupted: Dictionary = studio.pending_take
				studio.broadcast({"kind":"take_end","take":interrupted.id,"actor":target,"frame":interrupted.end-1,"keep":false})
				studio.pending_take = {}
				studio.status.text = "The director is recording this role. Your take was backed up."
				studio.draw_inspector()
			studio.remote_takes[id] = {"shot":shot.id,"target":target,"start":at,"keys":[]}
			studio.status.text = "● "+studio.actor_name(target)+" is recording"
		"take_pose":
			var received: Dictionary = studio.remote_takes.get(id,{})
			if received.is_empty() or received.target!=target or received.shot!=shot.id: return
			var key: Variant = payload.get("key")
			if not key is Dictionary or key.get("frame",-1)!=at: return
			var ids := {}
			for member in studio.project.cast: ids[member.id] = true
			if not Format._keys([key],target=="camera",shot.frames,ids) or at<received.start: return
			Film.put_key(received.keys,key)
			if payload.get("stopped",false):
				studio.status.text = "Your collaborator is reviewing their take."
			if studio.take.is_empty() and not studio.playing and studio.shot_index==shot_index:
				preview_take({"target":target,"value":key,"keys":received.keys},at)
		"take_end":
			var received: Dictionary = studio.remote_takes.get(id,{})
			if received.is_empty() or received.target!=target or received.shot!=shot.id: return
			studio.remote_takes.erase(id)
			if payload.get("keep",false)==true and not received.keys.is_empty() and at>=received.start and shot.takes.all(func(t): return t.id!=id):
				studio.undo_stack.clear()
				studio.redo_stack.clear()
				apply_take(shot,target,id,received.start,at+1,received.keys)
				studio.changed("Collaborator's performance saved")
			else:
				studio.seek(studio.shot_index,studio.frame)
				studio.status.text = "Collaborator ended their take"
