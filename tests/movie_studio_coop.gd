extends SceneTree

const TOWN = preload("res://scenes/town.tscn")
const Session = preload("res://scripts/coop_session.gd")
const Wire = preload("res://scripts/coop_transport.gd")
const Film = preload("res://scripts/movie_project.gd")

class LocalWire extends Wire:
	var other
	func transmit(packet: Dictionary) -> void:
		if other!=null and packet.get("type")=="studio":
			# Run production peer admission and Variant serialization for each live performance cue.
			var copy: Dictionary = bytes_to_var(var_to_bytes(packet))
			other._studio_event(copy.payload)

class Pass extends Node:
	func can_share_voice() -> bool: return true

class Shell extends Node:
	var coop_session
	var town

var failures := 0
var prefix := ""

func _initialize() -> void:
	run.call_deferred()

func check(value: bool,label: String) -> void:
	if not value:
		failures += 1
		printerr("FAIL ",label)

func make_peer(role: String) -> Shell:
	var shell := Shell.new()
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(640,400)
	root.add_child(viewport)
	viewport.add_child(shell)
	var session = Session.new()
	shell.coop_session = session
	session.wire.free()
	session.wire = LocalWire.new()
	session.add_child(session.wire)
	session.active = true
	session.role = role
	session.pass_store = Pass.new()
	session.add_child(session.pass_store)
	shell.add_child(session)
	session.set_process(false)
	var town = TOWN.instantiate()
	shell.town = town
	town.checkpoint_folder = prefix+"-"+role
	town.editor.path = ""
	town.home.path = ""
	town.wardrobe_save_path = ""
	shell.add_child(town)
	session.town = town
	town._open_movie_studio()
	return shell

func remove_tree(path: String) -> void:
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(file))
	for folder in DirAccess.get_directories_at(path): remove_tree(path.path_join(folder))
	DirAccess.remove_absolute(path)

func run() -> void:
	prefix = "user://movie-coop-test-%d" % OS.get_process_id()
	var host := make_peer("host")
	var guest := make_peer("guest")
	guest.coop_session.wire.other = host.coop_session
	host.coop_session.wire.other = guest.coop_session
	var a = host.town.movie_studio
	var b = guest.town.movie_studio
	b.open_project(a.project)
	check(a.save_project() and b.save_project(),"both editors open the same saved production")
	var first_clock: float = host.town.home.game_time
	for i in 4: await physics_frame
	check(host.town.home.game_time>first_clock,"authoritative town continues while host is directing")
	var at := 5
	a.jump_to(at)
	b.jump_to(at)
	var actor: String = a.actor_id
	var events := []
	a.take_recording_changed.connect(func(active,id): events.append([active,id]))
	b.take_recording_changed.connect(func(active,id): events.append([active,id]))
	var unedited_camera: Array = a.shot().camera.duplicate(true)
	a.inspector.begin_take(actor)
	check(guest.coop_session.remote_takes.values().has(a.take.id) and b.remote_takes.has(a.take.id),"guest gets live actor recording indicator")
	b.inspector.begin_take("camera")
	check(host.coop_session.remote_takes.values().has(b.take.id) and a.remote_takes.has(b.take.id),"host gets live camera recording indicator")
	for tick in 3:
		a.inspector.move_dir = Vector2.RIGHT
		a.inspector.advance_take(.10)
		b.inspector.move_dir = Vector2.UP
		b.inspector.advance_take(.10)
	check(a.stage.camera.position.distance_to(unedited_camera[0].position)>.05,"host sees guest camera movement while playing own role")
	a.inspector.finish_take()
	b.inspector.finish_take()
	a.inspector.keep_take()
	b.inspector.keep_take()
	check(a.shot().actors==b.shot().actors and a.shot().actors[actor].size()>1,"single kept performance matches on both peers")
	check(a.shot().camera==b.shot().camera and a.shot().camera!=unedited_camera,"both peers keep identical camera take")
	check(a.shot().takes==b.shot().takes,"saved alternate takes match across peers")
	check(a.remote_takes.is_empty() and b.remote_takes.is_empty() and events.size()==4,"finished recordings release role and camera claims")
	b.inspector.begin_take("camera")
	b.inspector.advance_take(.2)
	b.inspector.finish_take()
	var before: Array = a.shot().camera.duplicate(true)
	b.inspector.discard_take()
	check(a.shot().camera==before and a.remote_takes.is_empty(),"discarding a shared camera take preserves previous cut")
	b.select_shot(1)
	b.inspector.begin_take("camera")
	a.inspector.begin_take("camera")
	check(not a.take.is_empty() and not b.take.is_empty(),"same role can perform independently on different storyboard cards")
	for studio in [a,b]:
		studio.inspector.finish_take()
		studio.inspector.discard_take()
	b.select_shot(0)
	b.inspector.begin_take(actor)
	b.inspector.advance_take(.1)
	b.preserve_before_session_exit()
	check(FileAccess.file_exists(b.recovery_path()),"forced guest exit preserves unfinished role as portable movie")
	b.inspector.discard_take()
	a.leave()
	b.leave()
	# A new paid session with the guest's saved city independently reopens its local film.
	guest.coop_session.active = false
	guest.coop_session.role = ""
	await process_frame
	guest.town._open_movie_studio(false)
	var resumed = guest.town.movie_studio
	check(not resumed.read_only and resumed.shot().camera==before,"returning full-game owner can independently reopen the saved collaboration")
	resumed.inspector.actor_change("pose","Wave")
	check(resumed.save_project(),"guest's collaborative film remains editable and saveable in a paid session")
	resumed.leave()
	host.get_parent().queue_free()
	guest.get_parent().queue_free()
	await process_frame
	remove_tree(prefix+"-host")
	remove_tree(prefix+"-guest")
	print("MOVIE CO-OP ", "PASS" if failures==0 else "FAILED")
	quit(1 if failures else 0)
