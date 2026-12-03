extends CanvasLayer

signal closed
signal project_saved(path: String)
signal take_recording_changed(active: bool, actor: String)

const Film = preload("res://scripts/movie_project.gd")
const Stage = preload("res://scripts/movie_stage.gd")
const Exporter = preload("res://scripts/movie_export.gd")
const Sound = preload("res://scripts/movie_audio.gd")
const Inspector = preload("res://scripts/movie_studio_inspector.gd")
const TrackView = preload("res://scripts/movie_timeline_ui.gd")
const HUD = preload("res://scripts/town_hud.gd")
const FPS := 30
const PREVIEW_WIDE := Vector2i(960,540)
const PREVIEW_TALL := Vector2i(540,960)

var town
var film = Film.new()
var project: Dictionary:
	get: return film.data
var stage
var audio
var exporter
var inspector
var coop_session
var shot_index := 0
var frame := 0
var actor_id := ""
var tab := "Shot"
var project_path := ""
var library_folder := ""
var private_folder := ""
var awaiting_shared_movie := false
var read_only := false
var dirty := false
var sliding := false
var playing := false
var reviewing_take := false
var exporting := false
var voice_recording := false
var voice_elapsed := 0.0
var take := {}
var pending_take := {}
var remote_takes := {}
var incoming_revision
var clean_preview := false
var accumulator := 0.0
var save_delay := -1.0
var guide := ""
var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var thumbnails := {}
var saved_touch_emulation := false
var saved_music_mute := false
var owns_inputs := false
var screen: ColorRect
var top: HBoxContainer
var title_label: Label
var last_export_path := ""
var reveal_export: Button
var status: Label
var clock_label: Label
var play_button: Button
var tracks: Control
var timeline: HSlider
var strip: HBoxContainer
var film_view: SubViewport
var view_frame: AspectRatioContainer
var preview: TextureRect
var tools_panel: PanelContainer
var tabs: HFlowContainer
var inspector_body: VBoxContainer
var inspector_scroll: ScrollContainer
var storyboard: VBoxContainer
var history_buttons: Array[Button] = []
var dialog: FileDialog
var modal: Window
var file_action := Callable()
var pending_photo := false

func enter(source, viewer := false) -> void:
	town = source
	read_only = viewer
	layer = town.hud.layer+3
	library_folder = Film.library_folder(town)
	private_folder = library_folder.get_base_dir().path_join("private-movies")
	DirAccess.make_dir_recursive_absolute(library_folder)
	saved_touch_emulation = Input.emulate_mouse_from_touch
	Input.emulate_mouse_from_touch = true
	var music_bus := AudioServer.get_bus_index("Music")
	if music_bus >= 0:
		saved_music_mute = AudioServer.is_bus_mute(music_bus)
		AudioServer.set_bus_mute(music_bus,true)
	owns_inputs = true
	_build_ui()
	inspector = Inspector.new()
	inspector.studio = self
	audio = Sound.new()
	add_child(audio)
	exporter = Exporter.new()
	add_child(exporter)
	exporter.progress.connect(func(done: int,total: int):
		status.text = "Exporting  %d%%" % roundi(100.0*done/maxi(1,total)))
	var parent = town.get_parent()
	if parent != null and "coop_session" in parent:
		coop_session = parent.coop_session
	if is_instance_valid(coop_session):
		coop_session.movie_changed.connect(_remote_project)
		if coop_session.has_signal("changed"):
			coop_session.changed.connect(func():
				if not coop_session.active: remote_takes.clear())
		coop_session.studio_event.connect(_network_event)
		if coop_session.has_signal("cue_received"):
			coop_session.cue_received.connect(func(cue): status.text = "Director cue · "+str(cue))
	var saved := library_paths()
	if saved.is_empty() or not open_file(saved[0]):
		new_project(true)
		if is_instance_valid(coop_session) and coop_session.active and coop_session.role=="guest" and not read_only:
			awaiting_shared_movie = true
			dirty = false
			save_delay = -1.0
			status.text = "Ready for the director’s movie. You can also start your own."
	if is_instance_valid(coop_session) and coop_session.active:
		var cues := list_row(storyboard)
		for word in ["Ready","Action","Cut"]:
			button(cues,word,coop_session.cue.bind(word))
	if read_only:
		show_library()
	else:
		check_take_recovery.call_deferred()

func _build_ui() -> void:
	screen = ColorRect.new()
	screen.color = Color("312837")
	screen.theme = HUD._theme()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset := MarginContainer.new()
	screen.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","top","right","bottom"]:
		inset.add_theme_constant_override("margin_"+side,8)
	var layout := VBoxContainer.new()
	inset.add_child(layout)
	var header := PanelContainer.new()
	layout.add_child(header)
	top = HBoxContainer.new()
	header.add_child(top)
	button(top,"‹  Town",leave)
	title_label = label(top,"Movie Studio")
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(top,"Movies",show_library)
	history_buttons.append(button(top,"Undo",func(): undo_edit(false)))
	history_buttons.append(button(top,"Redo",func(): undo_edit(true)))
	button(top,"Save",save_project).visible = not read_only
	button(top,"Export",show_export)
	var work := HBoxContainer.new()
	work.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(work)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	work.add_child(left)
	view_frame = AspectRatioContainer.new()
	view_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(view_frame)
	preview = TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.mouse_filter = Control.MOUSE_FILTER_STOP
	view_frame.add_child(preview)
	preview.gui_input.connect(func(event): inspector.preview_input(event))
	film_view = SubViewport.new()
	film_view.own_world_3d = true
	film_view.gui_disable_input = true
	film_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(film_view)
	preview.texture = film_view.get_texture()
	var transport := HBoxContainer.new()
	left.add_child(transport)
	play_button = button(transport,"▶ Play",toggle_play)
	button(transport,"‹",func(): jump_to(frame-1)).accessibility_name = "Previous frame"
	timeline = HSlider.new()
	timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline.step = 1
	timeline.accessibility_name = "Shot timeline in frames"
	transport.add_child(timeline)
	timeline.drag_started.connect(func(): sliding = true)
	timeline.drag_ended.connect(func(_changed):
		sliding = false
		if not busy(): draw_inspector())
	timeline.value_changed.connect(func(value): jump_to(roundi(value)))
	button(transport,"›",func(): jump_to(frame+1)).accessibility_name = "Next frame"
	button(transport,"Tracks",func():
		tracks.visible = not tracks.visible
		tracks.queue_redraw())
	button(transport,"Frame",func(): set_clean_preview(not clean_preview)).accessibility_name = "Toggle large movie preview"
	tracks = TrackView.new()
	tracks.studio = self
	left.add_child(tracks)
	tracks.hide()
	clock_label = label(left,"")
	clock_label.add_theme_color_override("font_color",Color("fff3dc"))
	tools_panel = PanelContainer.new()
	tools_panel.custom_minimum_size.x = 330
	work.add_child(tools_panel)
	var column := VBoxContainer.new()
	tools_panel.add_child(column)
	tabs = HFlowContainer.new()
	column.add_child(tabs)
	for title in ["Shot","Cast","Camera","Lines","Sound"]:
		var item := button(tabs,title,select_tab.bind(title))
		item.toggle_mode = true
	inspector_scroll = ScrollContainer.new()
	inspector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inspector_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(inspector_scroll)
	inspector_body = VBoxContainer.new()
	inspector_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_scroll.add_child(inspector_body)
	storyboard = VBoxContainer.new()
	layout.add_child(storyboard)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 58
	storyboard.add_child(scroll)
	strip = HBoxContainer.new()
	scroll.add_child(strip)
	var footer := HBoxContainer.new()
	layout.add_child(footer)
	status = label(footer,"")
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reveal_export = button(footer,"Share video…" if OS.has_feature("ios") else "Show in folder",reveal_last_export)
	reveal_export.hide()
	status.add_theme_color_override("font_color",Color("fff3dc"))
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dialog = FileDialog.new()
	dialog.use_native_dialog = OS.has_feature("ios")
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.transient = true
	dialog.exclusive = true
	add_child(dialog)
	dialog.file_selected.connect(func(path):
		if file_action.is_valid(): file_action.call(path))

func button(parent: Control,caption: String,action: Callable) -> Button:
	var item := Button.new()
	item.text = caption
	item.accessibility_name = caption
	item.custom_minimum_size.y = HUD.TOUCH_TARGET if town.touch_layout else 36
	parent.add_child(item)
	item.pressed.connect(action)
	return item

func label(parent: Control,caption: String) -> Label:
	var item := Label.new()
	item.text = caption
	parent.add_child(item)
	return item

func list_row(parent: Control) -> HFlowContainer:
	var row := HFlowContainer.new()
	parent.add_child(row)
	return row

func clear_children(parent: Control) -> void:
	for item in parent.get_children():
		parent.remove_child(item)
		item.queue_free()

func shot() -> Dictionary:
	return project.shots[shot_index]

func actor_name(id: String) -> String:
	for member in project.cast:
		if member.id == id: return member.name
	return id

func new_project(conversation: bool) -> void:
	if dirty and not save_project(): return
	var fresh = Film.new()
	fresh.create(town,"The invitation" if conversation else "Untitled movie","16:9",conversation)
	install_film(fresh,"")
	if not read_only:
		dirty = true
		save_delay = 1.0

func duplicate_movie() -> void:
	if read_only or busy(): return
	if dirty and not save_project(): return
	var copy = Film.new()
	copy.data = project.duplicate(true)
	copy.data.id = Film.new_id()
	copy.data.title = str(copy.data.title).left(55)+" · next episode"
	install_film(copy,"")
	dirty = true
	save_project()

func install_film(value,path: String) -> void:
	stop()
	awaiting_shared_movie = false
	film = value
	project_path = path
	incoming_revision = null
	shot_index = 0
	frame = 0
	actor_id = project.cast[0].id if not project.cast.is_empty() else ""
	guide = ""
	tab = "Shot"
	thumbnails.clear()
	undo_stack.clear()
	redo_stack.clear()
	remote_takes.clear()
	pending_take.clear()
	dirty = false
	save_delay = -1.0
	_rebuild_stage()
	refresh()

func open_project(data: Dictionary) -> void:
	var incoming = Film.new()
	if dirty and not save_project(): return
	if not Film.Format.valid(data,true):
		status.text = "Could not open unsupported movie instructions."
		return
	incoming.data = data.duplicate(true)
	install_film(incoming,"")

func open_file(path: String) -> bool:
	var incoming = Film.new()
	var err: Error = incoming.load_from(path)
	if err != OK:
		status.text = "Could not open movie · " + error_string(err)
		return false
	if dirty and not save_project(): return false
	install_film(incoming,path)
	if not read_only: check_take_recovery.call_deferred()
	return true

func _rebuild_stage() -> void:
	if is_instance_valid(stage): stage.free()
	stage = Stage.new()
	film_view.add_child(stage)
	stage.build(film)
	resize_preview()

func resize_preview() -> void:
	var dims := PREVIEW_WIDE if project.aspect == "16:9" else PREVIEW_TALL
	film_view.size = dims
	view_frame.ratio = float(dims.x)/dims.y

func select_tab(value: String) -> void:
	if busy(): return
	if guide=="camera": seek(shot_index,frame)
	tab = value
	guide = ""
	draw_inspector()
	inspector_scroll.scroll_vertical = 0

func draw_inspector() -> void:
	clear_children(inspector_body)
	for item: Button in tabs.get_children():
		item.set_pressed_no_signal(item.text == tab)
	inspector.draw(inspector_body)

func refresh() -> void:
	shot_index = clampi(shot_index,0,project.shots.size()-1)
	frame = clampi(frame,0,shot().frames-1)
	title_label.text = project.title + ("  ·  View only" if read_only else "")
	draw_inspector()
	draw_strip()
	seek(shot_index,frame)
	history_buttons[0].disabled = read_only or undo_stack.is_empty()
	history_buttons[1].disabled = read_only or redo_stack.is_empty()
	_thumbnail_later()

func draw_strip() -> void:
	clear_children(strip)
	for index in project.shots.size():
		var entry: Dictionary = project.shots[index]
		var item := button(strip,"%d  %s   %.1fs" % [index+1,entry.name,entry.frames/float(FPS)],select_shot.bind(index))
		item.toggle_mode = true
		item.set_pressed_no_signal(index==shot_index)
		if thumbnails.has(entry.id):
			item.icon = thumbnails[entry.id]
			item.expand_icon = true
			item.custom_minimum_size.x = maxf(146,item.get_minimum_size().x+58)
			item.add_theme_constant_override("icon_max_width",68)
	if not read_only:
		button(strip,"+ Shot",add_shot)

func _thumbnail_later() -> void:
	if pending_photo or exporting or DisplayServer.get_name()=="headless": return
	pending_photo = true
	var id: String = shot().id
	await RenderingServer.frame_post_draw
	pending_photo = false
	if not is_instance_valid(stage) or shot().id != id or exporting or playing: return
	var pic := film_view.get_texture().get_image()
	if pic == null or pic.is_empty(): return
	var dims := Vector2i(72,40) if project.aspect=="16:9" else Vector2i(26,46)
	pic.resize(dims.x,dims.y)
	thumbnails[id] = ImageTexture.create_from_image(pic)
	draw_strip()

func select_shot(index: int) -> void:
	if busy(): return
	stop()
	shot_index = index
	frame = 0
	guide = ""
	refresh()

func add_shot() -> void:
	if busy() or read_only: return
	push_edit()
	film.new_shot("Shot %d" % (project.shots.size()+1),90,shot_index)
	shot_index = project.shots.size()-1
	frame = 0
	changed()

func seek(index: int,at: int) -> void:
	shot_index = clampi(index,0,project.shots.size()-1)
	frame = clampi(at,0,shot().frames-1)
	var original := {}
	for remote in remote_takes.values():
		if remote.shot==shot().id and not remote.keys.is_empty() and frame>=remote.start:
			original[remote.target] = inspector.take_lane(remote.target,shot())
			inspector.replace_lane(remote.target,shot(),remote.keys)
	stage.seek(shot_index,frame)
	for target in original: inspector.replace_lane(target,shot(),original[target])
	if is_instance_valid(tracks): tracks.queue_redraw()
	timeline.max_value = shot().frames-1
	timeline.set_value_no_signal(frame)
	clock_label.text = "%s   ·   %s / %s   ·   frame %d" % [shot().name,time_text(frame),time_text(shot().frames),frame]

func jump_to(at: int) -> void:
	if busy(): return
	stop()
	seek(shot_index,at)
	if not sliding: draw_inspector()

func time_text(at: int) -> String:
	return "%d:%02d.%02d" % [floori(at/1800.0),floori(at/30.0)%60,at%30]

func absolute_frame() -> int:
	var total := frame
	for index in shot_index: total += int(project.shots[index].frames)
	return total

func toggle_play() -> void:
	if busy(): return
	if playing:
		stop()
		draw_inspector()
		return
	if absolute_frame() >= film.duration_frames()-1: seek(0,0)
	guide = ""
	playing = true
	accumulator = 0.0
	play_button.text = "Ⅱ Pause"
	audio.play_at_frame(film.audio_cues(),absolute_frame())

func stop() -> void:
	reviewing_take = false
	playing = false
	accumulator = 0.0
	if is_instance_valid(audio): audio.stop_playback()
	if is_instance_valid(play_button): play_button.text = "▶ Play"

func busy() -> bool:
	return exporting or voice_recording or not take.is_empty() or not pending_take.is_empty()

func _process(delta: float) -> void:
	if not is_instance_valid(stage): return
	if town.touch_layout:
		var keyboard := DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
		HUD.fit_touch_surface(screen,keyboard)
	if is_instance_valid(incoming_revision) and not busy() and not is_instance_valid(modal):
		resolve_incoming()
	if save_delay >= 0.0 and not busy() and not is_instance_valid(incoming_revision):
		save_delay -= delta
		if save_delay < 0.0 and dirty: save_project()
	if guide=="camera" and not busy() and not playing:
		inspector.fly_camera(delta)
	if voice_recording:
		voice_elapsed += delta * FPS
		var live_at: int = inspector.voice_start + floori(voice_elapsed)
		if live_at >= shot().frames: inspector.stop_voice()
		else: seek(shot_index,live_at)
	elif not take.is_empty():
		inspector.advance_take(delta)
	elif reviewing_take:
		accumulator += delta*FPS
		var at := int(pending_take.start)+floori(accumulator)
		if at>=int(pending_take.end):
			at = int(pending_take.end)-1
			reviewing_take = false
			audio.stop_playback()
		inspector.review_frame(at)
	elif playing:
		accumulator += delta*FPS
		var step := floori(accumulator)
		if step > 0:
			accumulator -= step
			var next := absolute_frame()+step
			if next >= film.duration_frames():
				seek(project.shots.size()-1,project.shots.back().frames-1)
				stop()
				draw_inspector()
			else:
				var place: Vector2i = film.locate(next)
				var switched := shot_index != place.x
				seek(place.x,place.y)
				if switched:
					draw_strip()
					draw_inspector()

func push_edit() -> void:
	stop()
	undo_stack.append(snapshot())
	if undo_stack.size()>32: undo_stack.pop_front()
	redo_stack.clear()

func snapshot() -> Dictionary:
	return {"shots":project.shots.duplicate(true),"title":project.title,"aspect":project.aspect,
		"shot":shot_index,"frame":frame}

func undo_edit(redo: bool) -> void:
	if busy() or read_only: return
	var source := redo_stack if redo else undo_stack
	var target := undo_stack if redo else redo_stack
	if source.is_empty(): return
	stop()
	var old: Dictionary = source.pop_back()
	target.append(snapshot())
	project.shots = old.shots
	project.title = old.title
	project.aspect = old.aspect
	shot_index = old.shot
	frame = old.frame
	resize_preview()
	changed()

func changed(message := "") -> void:
	awaiting_shared_movie = false
	dirty = true
	save_delay = 0.85
	if not message.is_empty(): status.text = message
	refresh()

func save_project() -> bool:
	if read_only: return true
	if busy() or is_instance_valid(incoming_revision): return false
	var path := library_folder.path_join(project.id+".capymovie") if project_path.is_empty() else project_path
	var private_copy: bool = not can_share_audio() and not project.media.is_empty()
	if private_copy:
		path = private_folder.path_join(project.id+".capymovie")
	var err: Error = film.save_to(path)
	if err != OK:
		status.text = "Movie unsaved · "+error_string(err)
		return false
	dirty = false
	save_delay = -1.0
	project_path = path
	status.text = "Saved a private copy · "+path if private_copy else "Saved · "+str(project.title)
	if not private_copy: project_saved.emit(path)
	return true

func library_paths() -> Array[String]:
	var found: Array[String] = []
	for folder: String in [library_folder,private_folder]:
		if not DirAccess.dir_exists_absolute(folder): continue
		for file in DirAccess.get_files_at(folder):
			if file.get_extension()=="capymovie": found.append(folder.path_join(file))
	found.sort_custom(func(a,b): return FileAccess.get_modified_time(a)>FileAccess.get_modified_time(b))
	return found

func set_clean_preview(value: bool) -> void:
	clean_preview = value
	tools_panel.visible = not value
	storyboard.visible = not value

func _window(title: String) -> VBoxContainer:
	if is_instance_valid(modal): dismiss_modal()
	modal = Window.new()
	modal.title = title
	modal.transient = true
	modal.exclusive = true
	modal.min_size = Vector2i(400,225)
	add_child(modal)
	modal.close_requested.connect(dismiss_modal)
	var panel := PanelContainer.new()
	panel.theme = screen.theme
	modal.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	modal.popup_centered(Vector2i(550,350).min(Vector2i(screen.size*.90)))
	return column

func dismiss_modal() -> void:
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
		modal = null

func confirm(title: String,message: String,action: Callable,accept := "Confirm") -> void:
	var column := _window(title)
	var body := label(column,message)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(column,accept,func():
		dismiss_modal()
		action.call())
	button(column,"Cancel",dismiss_modal)

func show_library() -> void:
	if busy() or is_instance_valid(incoming_revision): return
	stop()
	var col := _window("My movies")
	var row := list_row(col)
	if not read_only:
		button(row,"New blank movie",func():
			dismiss_modal()
			new_project(false))
		button(row,"Conversation starter",func():
			dismiss_modal()
			new_project(true))
		button(row,"Duplicate for next episode",func():
			dismiss_modal()
			duplicate_movie())
	button(row,"Import instructions…",func():
		dismiss_modal()
		choose_file("Open movie instructions","",["*.capymovie ; Capybara movie"],_import_movie))
	for path in library_paths():
		var item = Film.new()
		if item.load_from(path)!=OK: continue
		button(col,"%s   ·   %s" % [item.data.title,time_text(item.duration_frames())],func():
			dismiss_modal()
			open_file(path))
	button(col,"Back to movie",dismiss_modal)

func choose_file(title: String,filename: String,filters: PackedStringArray,callback: Callable) -> void:
	file_action = callback
	dialog.title = title
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE if filename.is_empty() else FileDialog.FILE_MODE_SAVE_FILE
	dialog.filters = filters
	var directory := ProjectSettings.globalize_path("user://movies")
	if not OS.has_feature("mobile"):
		var movies := OS.get_system_dir(OS.SYSTEM_DIR_MOVIES)
		if not last_export_path.is_empty(): directory = last_export_path.get_base_dir()
		elif movies.is_absolute_path(): directory = movies.path_join("Capybara City")
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		directory = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	dialog.current_dir = directory
	dialog.current_file = filename
	dialog.popup_centered_ratio(.78)

func _import_movie(path: String) -> void:
	var incoming = Film.new()
	if incoming.load_from(path)!=OK:
		status.text = "Could not read those movie instructions."
		return
	if not can_share_audio() and not incoming.data.media.is_empty():
		status.text = "This movie contains imported audio. Open it outside the shared room."
		return
	if dirty and not save_project(): return
	incoming.data.id = Film.new_id()
	install_film(incoming,"")
	if not read_only: save_project()

func show_export() -> void:
	if exporting:
		exporter.cancel()
		return
	if busy(): return
	stop()
	var col := _window("Export movie")
	label(col,"%s  ·  %s  ·  30 fps" % [project.title,project.aspect])
	button(col,"Save 1080p video…",func():
		dismiss_modal()
		choose_file("Export video",project.title.validate_filename()+".mp4",["*.mp4 ; MP4 video"],start_export))
	button(col,"Save 720p video…",func():
		dismiss_modal()
		choose_file("Export video",project.title.validate_filename()+".mp4",["*.mp4 ; MP4 video"],func(path): start_export(path,720)))
	button(col,"Save editable instructions…",func():
		dismiss_modal()
		choose_file("Save movie instructions",project.title.validate_filename()+".capymovie",["*.capymovie ; Capybara movie"],func(path):
			var err: Error = film.save_to(path)
			if err==OK: exported_file(path,"Instructions saved")
			else: status.text = "Could not save instructions · "+error_string(err)))
	button(col,"Back",dismiss_modal)

func start_export(path: String,height := 1080) -> void:
	if busy(): return
	if dirty and not save_project(): return
	stop()
	var previous := Vector2i(shot_index,frame)
	exporting = true
	status.text = "Preparing export…"
	var export_button: Button = top.get_child(top.get_child_count()-1)
	export_button.text = "Cancel export"
	var dims := Vector2i(roundi(height*16/9.0),height)
	if project.aspect!="16:9": dims = Vector2i(dims.y,dims.x)
	var err: Error = await exporter.render(path,film_view,film.duration_frames(),func(at):
		var place: Vector2i = film.locate(at)
		stage.seek(place.x,place.y), film.audio_cues(), dims)
	exporting = false
	export_button.text = "Export"
	seek(previous.x,previous.y)
	if err==OK: exported_file(path,"Video saved")
	else: status.text = exporter.last_error

func exported_file(path: String,message: String) -> void:
	last_export_path = ProjectSettings.globalize_path(path)
	status.text = message+" · "+last_export_path
	status.tooltip_text = last_export_path
	reveal_export.visible = not OS.has_feature("mobile") or (OS.has_feature("ios") and path.get_extension().to_lower()=="mp4" and ClassDB.class_exists("CapyMovieWriter"))

func reveal_last_export() -> void:
	if FileAccess.file_exists(last_export_path):
		if OS.has_feature("ios") and ClassDB.class_exists("CapyMovieWriter"):
			var native = ClassDB.instantiate("CapyMovieWriter")
			if native.share_video(last_export_path)!=OK: status.text = "Open the saved movie in Files · "+last_export_path
			return
		if OS.shell_show_in_file_manager(last_export_path,false)==OK: return
		if OS.shell_open(last_export_path.get_base_dir())==OK: return
	status.text = "File saved at "+last_export_path

func _remote_project(path: String) -> void:
	if exporting or not FileAccess.file_exists(path): return
	if path!=project_path:
		if awaiting_shared_movie and not dirty and not busy() and open_file(path):
			status.text = "Opened the director’s shared movie"
		return
	var incoming = Film.new()
	if incoming.load_from(path)!=OK or incoming.data==project: return
	if dirty or busy():
		incoming_revision = incoming
		status.text = "A collaborator saved a newer version. Finish your take to review it."
		save_delay = -1
		return
	apply_incoming(incoming,path)

func apply_incoming(incoming,path: String) -> void:
	var at := Vector2i(shot_index,frame)
	var selected := actor_id
	var old_tab := tab
	install_film(incoming,path)
	shot_index = at.x
	frame = at.y
	actor_id = selected
	tab = old_tab
	refresh()
	status.text = "Collaborator's changes loaded"

func resolve_incoming() -> void:
	var col := _window("A collaborator saved this movie")
	var explanation := label(col,"Keep your edits as a separate movie, then choose which version to open.")
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for use_remote in [true,false]:
		button(col,"Save a copy and open shared version" if use_remote else "Work on my own copy",func():
			var incoming = incoming_revision
			var previous_path := project_path
			var previous_id: String = project.id
			var previous_title: String = project.title
			project.id = Film.new_id()
			project.title = previous_title.left(60)+" (local edit)"
			project_path = ""
			incoming_revision = null
			if not save_project():
				project.id = previous_id
				project.title = previous_title
				project_path = previous_path
				incoming_revision = incoming
				return
			dismiss_modal()
			if use_remote: apply_incoming(incoming,previous_path)
			else: refresh())

func can_share_audio() -> bool:
	return not is_instance_valid(coop_session) or not coop_session.active or coop_session.pass_store.can_share_voice()

func recovery_path() -> String:
	return library_folder.path_join(".unfinished").path_join(project.id+".capymovie")

func backup_take() -> bool:
	if pending_take.is_empty() or read_only: return true
	var candidate = Film.new()
	candidate.data = project.duplicate(true)
	var shot_copy: Dictionary = candidate.data.shots[shot_index]
	inspector.apply_take(shot_copy,pending_take.target,pending_take.id,pending_take.start,pending_take.end,pending_take.keys)
	var error: Error = candidate.save_to(recovery_path())
	if error!=OK: status.text = "Unfinished take could not be backed up · "+error_string(error)
	return error==OK

func clear_take_recovery() -> void:
	if FileAccess.file_exists(recovery_path()): DirAccess.remove_absolute(recovery_path())

func check_take_recovery() -> void:
	if read_only or not FileAccess.file_exists(recovery_path()) or is_instance_valid(modal): return
	var candidate = Film.new()
	if candidate.load_from(recovery_path())!=OK or candidate.data.id!=project.id: return
	var path := recovery_path()
	var col := _window("Unfinished recording")
	label(col,"A take from your last session is ready to review.")
	button(col,"Recover as a new movie",func():
		var original := project_path
		candidate.data.id = Film.new_id()
		candidate.data.title = str(candidate.data.title).left(62)+" (recovered take)"
		install_film(candidate,"")
		if save_project():
			DirAccess.remove_absolute(path)
			dismiss_modal()
		else:
			open_file(original))
	button(col,"Discard unfinished take",func():
		DirAccess.remove_absolute(path)
		dismiss_modal())

func broadcast(payload: Dictionary) -> void:
	if not is_instance_valid(coop_session) or not coop_session.has_method("send_studio_event"): return
	if not can_share_audio() and not project.media.is_empty(): return
	payload.movie = project.id
	payload.shot = shot().id
	coop_session.send_studio_event(payload)

func _network_event(payload: Dictionary) -> void:
	if payload.get("movie","") != project.id or exporting or read_only: return
	inspector.receive_take(payload)

func leave() -> void:
	if exporting:
		status.text = "Cancel the export to return to town."
		return
	if busy():
		status.text = "Finish or discard the take before returning to town."
		return
	if dirty and not save_project(): return
	stop()
	_restore_inputs()
	closed.emit()

func _restore_inputs() -> void:
	if not owns_inputs: return
	owns_inputs = false
	Input.emulate_mouse_from_touch = saved_touch_emulation
	var bus := AudioServer.get_bus_index("Music")
	if bus>=0: AudioServer.set_bus_mute(bus,saved_music_mute)

func preserve_before_session_exit() -> void:
	if read_only or not is_instance_valid(stage): return
	if exporting: exporter.cancel()
	if voice_recording: inspector.stop_voice()
	if not take.is_empty(): inspector.finish_take()
	if not pending_take.is_empty(): backup_take()
	if dirty:
		if is_instance_valid(incoming_revision) or not pending_take.is_empty():
			var copy = Film.new()
			copy.data = project.duplicate(true)
			copy.data.id = Film.new_id()
			copy.data.title = str(copy.data.title).left(60)+" (local edit)"
			copy.save_to(private_folder.path_join(copy.data.id+".capymovie"))
		else: save_project()

func _exit_tree() -> void:
	_restore_inputs()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and is_instance_valid(inspector):
		if not take.is_empty(): inspector.finish_take()
		if voice_recording: inspector.stop_voice()
		stop()
		if dirty and not busy(): save_project()

func _input(event: InputEvent) -> void:
	if not is_instance_valid(inspector) or (is_instance_valid(modal) and modal.visible) or (dialog!=null and dialog.visible): return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	match event.physical_keycode:
		KEY_ESCAPE:
			if not take.is_empty(): inspector.finish_take()
			elif not pending_take.is_empty(): inspector.discard_take()
			elif not guide.is_empty():
				guide = ""
				draw_inspector()
			elif clean_preview: set_clean_preview(false)
			elif playing: stop()
			else: leave()
		KEY_SPACE:
			if not take.is_empty(): inspector.finish_take()
			else: toggle_play()
		KEY_LEFT:
			if busy(): return
			jump_to(frame-1)
		KEY_RIGHT:
			if busy(): return
			jump_to(frame+1)
		KEY_Z:
			if not event.is_command_or_control_pressed(): return
			undo_edit(event.shift_pressed)
		KEY_S:
			if not event.is_command_or_control_pressed(): return
			save_project()
		_: return
	get_viewport().set_input_as_handled()
