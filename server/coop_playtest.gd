extends SceneTree

const Entry = preload("res://scenes/start.tscn")
const Film = preload("res://scripts/movie_project.gd")
const Save = preload("res://scripts/town_save.gd")

var menu
var host := false
var exchange := ""

func _initialize() -> void:
	host = "--host" in OS.get_cmdline_user_args()
	exchange = OS.get_environment("CAPY_TEST_EXCHANGE")
	call_deferred("run")

func mark(key: String, value := "ok") -> void:
	Save.replace_text(exchange.path_join(key),value)

func wait_until(check: Callable, label_: String) -> bool:
	var until := Time.get_ticks_msec()+45000
	while not check.call() and Time.get_ticks_msec() < until:
		await process_frame
	if check.call():
		return true
	printerr("FAILED ",label_," · ",menu.coop_session.message)
	quit(1)
	return false

func file_exists(key: String) -> bool:
	return FileAccess.file_exists(exchange.path_join(key))

func run() -> void:
	menu = Entry.instantiate()
	root.add_child(menu)
	await process_frame
	var session = menu.coop_session
	if host:
		menu._request_new()
		menu.name_field.text = "Cinema town"
		menu._create_town()
		session.host()
		if not await wait_until(func(): return session.code.length()==8,"create room"): return
		mark("code",session.code)
		if not await wait_until(func(): return session.approval_needed,"join request"): return
		session.admit(true)
	else:
		if menu.guest_pass.full_game:
			printerr("Expected guest edition")
			quit(1)
			return
		if not await wait_until(func(): return file_exists("code"),"invite"): return
		session.join(FileAccess.get_file_as_string(exchange.path_join("code")))
	if not await wait_until(func(): return session.active and menu.town != null,"enter shared town"): return
	var town = menu.town
	var mine := Vector4i(0,29 if host else 31,20,1)
	var theirs := Vector4i(0,31 if host else 29,20,1)
	var n: Dictionary = town.editor.pieces.duplicate()
	n[mine] = ["Bench",0]
	town.editor.apply(n)
	if not town.editor.pieces.has(mine):
		printerr("FAILED local bench placement: ",town.editor.status)
		quit(1)
		return
	if OS.has_environment("CAPY_COOP_TRACE"):
		session.wire.received.connect(func(packet):
			if packet.type in ["ack","reject","propose","commit"]:
				var changes = packet.get("edits",[]).map(func(edit): return str(edit[0]))
				print("sync ",packet.type," ",changes.slice(0,8)," bench ",town.editor.pieces.has(mine),"/",town.editor.pieces.has(theirs)," revision ", session.revision))
	if not await wait_until(func(): return town.editor.pieces.has(theirs),"simultaneous build"): return
	town.pick_resident(town.residents[0 if host else 1])
	town.set_view(town.View.PLAY)
	if not await wait_until(func(): return town.home.remote_controlled == town.residents[1 if host else 0],"independent residents"): return
	if host:
		town.editor.undo()
		if not await wait_until(func(): return not town.editor.pieces.has(mine) and town.editor.pieces.has(theirs),"local undo"): return
		if not await wait_until(func(): return file_exists("guest_verified"),"guest file"): return
	else:
		if not await wait_until(func(): return not town.editor.pieces.has(theirs) and town.editor.pieces.has(mine),"friend undo"): return
		session.save_shared()
		if not await wait_until(func(): return session.waiting.is_empty(),"save acknowledgement"): return
		mark("guest_verified")
	if not await check_movie_exchange(session,town):
		printerr("FAILED shared movie exchange")
		quit(1)
		return
	if not await check_reconnect(session): return
	if host:
		session.save_shared()
		mark("host_verified")
	else:
		if not await wait_until(func(): return file_exists("host_verified"),"owner checkpoint"): return
	if host:
		await session.leave()
	else:
		if not await wait_until(func(): return menu.town == null and session.role.is_empty(),"guest returns to title"): return
		var saved := Save.selected(menu.save_root)
		if not saved.exists or Save.city_name(saved.folder) != "Cinema town":
			printerr("Missing guest checkpoint")
			quit(1)
			return
		# Simulate a verified store upgrade, then prove the guest can host the same city.
		menu.guest_pass.full_game = true
		menu._resume()
		if not is_instance_valid(menu.town) or not menu.town.editor.pieces.has(mine):
			printerr("Upgrade failed to keep the guest's work")
			quit(1)
			return
		session.host()
		if not await wait_until(func(): return session.code.length() == 8,"guest becomes owner"): return
		await session.leave()
	menu.free()
	await create_timer(.2).timeout
	print("COOP PLAYTEST PASSED ", "host" if host else "guest")
	quit(0)


func check_movie_exchange(session, town) -> bool:
	var id: String
	var path: String
	if host:
		var movie := Film.new()
		movie.create(town,"Shared shoot","16:9",true)
		id = movie.data.id
		path = Film.library_folder(town).path_join(id+".capymovie")
		if movie.save_to(path) != OK: return false
		mark("movie",id)
		session._saved_film(path)
	else:
		if not await wait_until(func(): return file_exists("movie"),"shared movie"): return false
		id = FileAccess.get_file_as_string(exchange.path_join("movie"))
		path = Film.library_folder(town).path_join(id+".capymovie")
		if not await wait_until(func(): return FileAccess.file_exists(path),"movie on guest"): return false
	mark("movie_ready_"+("host" if host else "guest"))
	if not await wait_until(func(): return file_exists("movie_ready_"+("guest" if host else "host")),"movie on both devices"): return false
	var movie := Film.new()
	if movie.load_from(path) != OK: return false
	movie.data.shots[0 if host else 1].name = "Owner shot" if host else "Guest shot"
	if movie.save_to(path) != OK: return false
	session._saved_film(path)
	return await wait_until(func():
		var updated := Film.new()
		return updated.load_from(path)==OK and updated.data.shots[0].name=="Owner shot" and updated.data.shots[1].name=="Guest shot","concurrent movie edits")

func check_reconnect(session) -> bool:
	var code: String = session.code
	if not host:
		# Disconnect the actual WebSocket, preserving the guest's local library and role.
		session.wire.socket.close(1001,"App backgrounded")
		if not await wait_until(func(): return not session.active,"connection interruption"): return false
		if not await wait_until(func(): return session.active and session.code==code,"resumed same room"): return false
		mark("resumed")
	else:
		if not await wait_until(func(): return file_exists("resumed"),"other player reconnects"): return false
	return true
