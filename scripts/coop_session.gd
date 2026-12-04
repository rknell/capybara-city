extends Node

signal changed
signal movie_changed(path: String)
signal studio_event(payload: Dictionary)
signal cue_received(text: String)

const Runtime = preload("res://scripts/coop_runtime.gd")
const Wire = preload("res://scripts/coop_transport.gd")
const Document = preload("res://scripts/coop_document.gd")
const World = preload("res://scripts/coop_world.gd")
const Saves = preload("res://scripts/coop_saves.gd")
const Movies = preload("res://scripts/coop_movies.gd")

var shell
var town
var pass_store
var runtime := Runtime.new()
var wire := Wire.new()
var movies := Movies.new()
var role := ""
var code := ""
var host_address := ""
var token := ""
var room_id := ""
var version_id := ""
var parent_version := ""
var checkpoint_pending := false
var active := false
var admitted := false
var peer_ready := false
var peer_allows_media := false
var approval_needed := false
var message := ""
var revision := 0
var base := {}
var waiting := {}
var last_layout := {}
var undos: Array = []
var applying := false
var clock := 0.0
var motion_clock := 0.0
var movie_clock := 0.0
var retry_at := 0
var retry_until := 0
var leaving := false
var linked_studio: WeakRef
var remote_takes := {}
var local_takes := {}

func setup(start, store) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	shell = start
	pass_store = store
	if store.store == "playtest" and store.relay_url == "lan://":
		wire.free()
		wire = preload("res://scripts/coop_lan.gd").new()
	add_child(wire)
	wire.control.connect(_control)
	wire.received.connect(_data)
	wire.disconnected.connect(_lost)
	wire.failure.connect(tell)
	pass_store.hosting_proof.connect(_open_host)

func tell(text: String) -> void:
	message = text
	changed.emit()

func host() -> void:
	if not role.is_empty() or not is_instance_valid(shell.town):
		return
	town = shell.town
	if not town.quick_save():
		tell("Save the city before inviting a friend.")
		return
	pass_store.request_proof()

func _open_host(proof: Dictionary) -> void:
	if not role.is_empty() or not is_instance_valid(town):
		return
	room_id = Saves.identity(town.checkpoint_folder)
	if room_id.is_empty():
		tell("Could not save the shared city.")
		return
	parent_version = Saves.head(town.checkpoint_folder)
	version_id = Crypto.new().generate_random_bytes(12).hex_encode()
	role = "host"
	_connect({"op":"host","proof":proof})

func join(invitation: String, address := "") -> void:
	if not role.is_empty() or not pass_store.can_go_online():
		tell("Multiplayer is unavailable.")
		return
	code = invitation.strip_edges().to_upper().replace("-","").replace(" ","")
	if code.length() != 8:
		tell("Enter the eight-character invite code.")
		return
	role = "guest"
	var request := {"op":"join","code":code}
	if pass_store.relay_url == "lan://" and not address.strip_edges().is_empty():
		request["address"] = address.strip_edges()
	_connect(request)

func _connect(request: Dictionary) -> void:
	if wire.connect_room(pass_store.relay_url,request) != OK:
		finish("Could not open the multiplayer service.")
	else:
		tell("Connecting to the private room…")

func _control(event: Dictionary) -> void:
	match event.get("op",""):
		"error": finish(str(event.get("message","Unable to join the room.")))
		"ended": finish("The session ended. Both players keep their saved work.")
		"created":
			code = event.code
			token = event.token
			host_address = event.get("address","")
			tell("Share this code with a friend on the same network. It expires in ten minutes." if pass_store.relay_url == "lan://" else "Share this code with one friend. It expires in ten minutes.")
		"waiting": tell("Waiting for your friend to let you in…")
		"request":
			approval_needed = true
			tell("A friend wants to join your city.")
		"withdrawn":
			approval_needed = false
			tell("The joining player left.")
		"accepted":
			token = event.token
			admitted = true
			tell("Opening the shared city…")
		"peer_joined":
			admitted = true
			_begin_host()
		"peer_away":
			runtime.close()
			active = false
			remote_takes.clear()
			local_takes.clear()
			if role == "guest" and is_instance_valid(town):
				town.process_mode = Node.PROCESS_MODE_DISABLED
			tell("Your friend disconnected. Holding their place for 90 seconds.")
		"resumed","peer_back":
			retry_until = 0
			if admitted and role == "host":
				_begin_host()
			else:
				tell("Reconnected to the room.")

func admit(allowed: bool) -> void:
	if not approval_needed:
		return
	approval_needed = false
	wire.command("accept" if allowed else "decline")
	tell("Preparing the shared city…" if allowed else "Invitation declined.")

func _begin_host() -> void:
	active = true
	waiting.clear()
	base = World.editable(World.capture(town))
	_attach()
	var full := World.capture(town)
	wire.transmit({"type":"start","id":room_id,"revision":revision,"name":town.city_name,"state":full,"head":version_id,"parent":parent_version})
	movies.local_changes(true)
	peer_ready = false
	tell("Playing together")

func _attach() -> void:
	runtime.bind(town,role == "host",wire.transmit)
	town.shared_guest = role == "guest"
	town.editor.shared_undo = undo
	last_layout = World.layout(town.editor).duplicate(true)
	if not town.editor.layout_changed.is_connected(_layout_changed):
		town.editor.layout_changed.connect(_layout_changed)
	if movies.folder != town.checkpoint_folder.path_join("movies"):
		movies.start(town.checkpoint_folder)
		movies.local_changes(true)
	_link_studio()

func _link_studio() -> void:
	var studio = town.get("movie_studio")
	if not is_instance_valid(studio) or (linked_studio != null and linked_studio.get_ref() == studio):
		return
	linked_studio = weakref(studio)
	if studio.has_signal("project_saved"):
		studio.project_saved.connect(_saved_film)

func _saved_film(path: String) -> void:
	if active and not applying:
		_publish_movies(true,path.get_file().get_basename())

func _publish_movies(force: bool, only := "") -> void:
	if not peer_ready:
		return
	for edit in movies.local_changes(force,only):
		if _shareable_movie(edit.id):
			wire.transmit(edit)

func _shareable_movie(id: String) -> bool:
	var film: Dictionary = movies.known.get(id,{})
	return film.get("media",{}).is_empty() or (peer_allows_media and pass_store.can_share_voice())

func _layout_changed() -> void:
	if not is_instance_valid(town):
		return
	var now := World.layout(town.editor).duplicate(true)
	if not applying and active and not last_layout.is_empty():
		var inverse := Document.differences(now,last_layout)
		if not inverse.is_empty():
			undos.append(inverse)
			if undos.size() > 50:
				undos.pop_front()
	last_layout = now

func undo() -> void:
	if undos.is_empty() or not active:
		return
	var state := World.layout(town.editor)
	var merged := Document.merge(state,undos.back())
	if merged.is_empty():
		town.editor.status = "Your friend changed this area. The edit was kept."
		undos.pop_back()
		return
	applying = true
	if World.apply_layout(town.editor,merged.data):
		undos.pop_back()
		town.editor.status = "Your edit was undone"
	applying = false

func _process(delta: float) -> void:
	if retry_at != 0 and Time.get_ticks_msec() >= retry_at:
		retry_at = 0
		if Time.get_ticks_msec() >= retry_until:
			finish("The room expired. Your last shared save is available.")
		else:
			_connect({"op":"resume","code":code,"role":role,"token":token})
	if not active or not is_instance_valid(town):
		return
	_link_studio()
	runtime.tick(delta)
	clock += delta
	motion_clock += delta
	movie_clock += delta
	if motion_clock >= .12 and wire.outgoing.size() < 4:
		motion_clock = 0.0
		_send_motion()
	if clock >= .8 and wire.outgoing.size() < 5:
		clock = 0.0
		_publish()
	if movie_clock >= 2.0 and wire.outgoing.size() < 3:
		movie_clock = 0.0
		_publish_movies(false)

func _publish() -> void:
	if not waiting.is_empty() or base.is_empty():
		return
	var state := World.editable(World.capture(town))
	var edits := Document.differences(base,state)
	if edits.is_empty():
		return
	if role == "host":
		revision += 1
		base = state
		wire.transmit({"type":"commit","revision":revision,"edits":edits,"id":""})
	else:
		var id := Crypto.new().generate_random_bytes(12).hex_encode()
		waiting = {"id":id,"state":state}
		wire.transmit({"type":"propose","id":id,"edits":edits})

func _data(packet: Dictionary) -> void:
	if not admitted:
		return
	match packet.type:
		"start":
			if role == "guest":
				_receive_start(packet)
		"capabilities":
			if active:
				peer_allows_media = packet.get("voice") == true
				peer_ready = true
				if role == "host":
					wire.transmit({"type":"capabilities","voice":pass_store.can_share_voice()})
					for id in movies.known:
						if _shareable_movie(id):
							wire.transmit(movies.snapshot(id))
		"propose":
			if active and role == "host" and packet.get("edits") is Array and packet.get("id") is String:
				_publish()
				var accepted := _merge_proposal(packet.edits)
				if accepted.has("data") and _apply(base,accepted.data):
					var committed := World.editable(World.capture(town))
					var changes := Document.differences(base,committed)
					base = committed
					revision += 1
					wire.transmit({"type":"ack","revision":revision,"id":packet.id,"edits":changes,"conflict":accepted.conflict})
				else:
					wire.transmit({"type":"reject","revision":revision,"id":packet.id,"state":base})
		"commit","ack","reject":
			if active and role == "guest":
				_receive_commit(packet)
		"resync":
			if role == "host" and active:
				_begin_host()
		"checkpoint":
			if active:
				_publish()
				_publish_movies(true)
				wire.transmit({"type":"saved","revision":revision,"ok":_checkpoint()})
		"saved":
			if active and checkpoint_pending:
				checkpoint_pending = false
				if packet.get("ok") != true:
					tell("Your friend’s device could not save its copy.")
				elif _checkpoint():
					tell("City saved on both devices.")
		"activity":
			if active:
				runtime.receive(packet)
		"motion":
			if active:
				_receive_motion(packet)
		"movie":
			if active and packet.get("id") is String and packet.get("edits") is Array:
				_receive_movie(packet)
		"movie_requested":
			if active and role == "host" and movies.known.has(packet.get("id")) and _shareable_movie(packet.id):
				wire.transmit(movies.snapshot(packet.id))
		"cue":
			if active and packet.get("text") in ["Ready","Action","Cut"]:
				cue_received.emit(packet.text)
				tell("Your friend: "+packet.text)
		"studio":
			if active and packet.get("payload") is Dictionary:
				_studio_event(packet.payload)

func _merge_proposal(edits: Array) -> Dictionary:
	# One build stroke is atomic. Background activity updates must not cancel it.
	var groups := {}
	for edit in edits:
		if not edit is Array or edit.size() != 3 or not edit[0] is Array or edit[0].is_empty():
			return {}
		var path: Array = edit[0]
		var group := "town"
		if path[0] == "plots":
			group = "construction"
		elif path.size() == 5 and path[0] == "home" and path[2] == "routines" and path[4] in ["activity_history","recent_leisure"]:
			group = "performance "+str(path[3])+str(path[4])
		groups.get_or_add(group,[]).append(edit)
	var candidate := base
	var conflict := false
	for group in groups:
		var merged := Document.merge(candidate,groups[group])
		if merged.is_empty():
			conflict = conflict or group in ["town","construction"]
		else:
			candidate = merged.data
	return {"data":candidate,"conflict":conflict}

func _receive_start(packet: Dictionary) -> void:
	if not packet.get("id") is String or not packet.get("state") is Dictionary or not packet.get("name") is String or not packet.get("revision") is int:
		return
	var head = packet.get("head")
	var parent = packet.get("parent","")
	if not Movies.valid_id(packet.id) or not head is String or not Movies.valid_id(head) or not parent is String or (not parent.is_empty() and not Movies.valid_id(parent)) or not World.valid_document(packet.state):
		finish("The received city could not be opened.")
		return
	revision = packet.revision
	var preserved: Array = []
	if is_instance_valid(town) and room_id == packet.id and not base.is_empty():
		var current := World.editable(World.capture(town))
		preserved = Document.differences(base,current)
		var next := World.editable(packet.state)
		if not _apply(current,next):
			finish("The shared city could not be restored.")
			return
	else:
		var folder := Saves.receive(shell.save_root,packet.id,revision,packet.name,packet.state,packet.head,packet.get("parent",""))
		if folder.is_empty():
			finish("The received city could not be saved.")
			return
		town = shell._open_town(folder,false,packet.name)
		if not is_instance_valid(town):
			finish("The shared city could not be opened.")
			return
		shell._enter(town)
	room_id = packet.id
	version_id = packet.head
	parent_version = packet.get("parent","")
	base = World.editable(packet.state)
	if not preserved.is_empty():
		_reapply(base,preserved)
	waiting.clear()
	active = true
	town.process_mode = Node.PROCESS_MODE_INHERIT
	_attach()
	wire.transmit({"type":"capabilities","voice":pass_store.can_share_voice()})
	tell("Playing together")

func _apply(before: Dictionary, after: Dictionary) -> bool:
	applying = true
	var ok := World.apply(town,before,after)
	applying = false
	return ok

func _receive_commit(packet: Dictionary) -> void:
	if not packet.get("revision") is int or packet.revision < revision:
		return
	var next: Dictionary
	if packet.type in ["commit","ack"]:
		if packet.type == "ack" and packet.get("id") != waiting.get("id"):
			return
		if not packet.get("edits") is Array:
			return
		var merged := Document.merge(base,packet.edits)
		if merged.is_empty():
			wire.transmit({"type":"resync"})
			return
		next = merged.data
	elif packet.get("state") is Dictionary and packet.get("id") == waiting.get("id"):
		next = packet.state
	else:
		return
	var current := World.editable(World.capture(town))
	var prior: Dictionary = waiting.state if packet.type in ["ack","reject"] and not waiting.is_empty() else base
	var extra := Document.differences(prior,current)
	if packet.type == "reject" or packet.get("conflict") == true:
		tell("A simultaneous edit conflicted. Your friend's version was kept.")
	if packet.type in ["ack","reject"]:
		waiting.clear()
	var desired := next
	if not extra.is_empty():
		desired = _with_local(next,extra)
	if _apply(current,desired):
		base = next
		revision = packet.revision

func _with_local(snapshot: Dictionary, edits: Array) -> Dictionary:
	var merged := Document.merge(snapshot,edits)
	if not merged.is_empty():
		return merged.data
	var stable := snapshot
	for edit in edits:
		var change := Document.merge(stable,[edit])
		if not change.is_empty():
			stable = change.data
	return stable

func _reapply(snapshot: Dictionary, edits: Array) -> void:
	_apply(snapshot,_with_local(snapshot,edits))

func _send_motion() -> void:
	var claim = town.home.controlled
	if town.view == town.View.DRESS:
		claim = town.selected
	var actors := {}
	for member in town.residents:
		var host_drives: bool = runtime.drives_actor(member)
		if role == "guest" and (member != claim or host_drives):
			continue
		if role == "host" and member == town.home.remote_controlled and not host_drives:
			continue
		var routine = town.home.routines[member]
		actors[member.resident_id] = [member.position,member.visual.rotation,member.sitting,
			member.sit_anchor,member.velocity.length_squared() > .025,routine.message,routine.needs,runtime.pose(member)]
	wire.transmit({"type":"motion","claim":claim.resident_id if claim else "","actors":actors,"clock":town.home.game_time})

func _receive_motion(packet: Dictionary) -> void:
	if not packet.get("actors") is Dictionary or not packet.get("claim") is String or packet.actors.size() > 256:
		return
	var remote = town.home.residents_by_id.get(packet.claim)
	var local = town.home.controlled if town.view != town.View.DRESS else town.selected
	if remote != null and remote == local:
		if role == "host":
			remote = null
		else:
			town.set_view(town.View.TOWN)
			local = null
			tell("Your friend is playing this capybara.")
	town.home.remote_controlled = remote
	if role == "guest" and packet.get("clock") is float and is_finite(packet.clock):
		town.home.game_time = maxf(0.0,packet.clock)
	for id in packet.actors:
		var actor = town.home.residents_by_id.get(id)
		if actor == null:
			continue
		var host_drives: bool = runtime.drives_actor(actor)
		if (actor == local and not (role == "guest" and host_drives)) or (role == "host" and (actor != remote or host_drives)):
			continue
		var pose = packet.actors[id]
		if not pose is Array or pose.size() not in [7,8] or not pose[0] is Vector3 or not pose[0].is_finite() or not pose[1] is Vector3 or not pose[1].is_finite() or not pose[3] is Vector3 or not pose[3].is_finite():
			continue
		var previous: Vector3 = actor.position
		actor.position = town._keep_on_island(pose[0],.36)
		actor.visual.rotation = pose[1]
		actor.sitting = pose[2] == true
		actor.sit_anchor = pose[3]
		actor.animate_walk(pose[4] == true,.12)
		if pose.size() == 8 and pose[7] is Dictionary:
			runtime.apply_pose(actor,pose[7])
		if pose[4] == true and not actor.sitting and actor != town.remote_pickup and actor.visual.rotation.x > -1.0:
			town.garden.track_mud(actor,previous)
		if pose[5] is String:
			town.home.routines[actor].message = pose[5].left(240)
		if pose[6] is Dictionary:
			for need in town.home.routines[actor].needs:
				var value = pose[6].get(need)
				if value is float and is_finite(value):
					town.home.routines[actor].needs[need] = clampf(value,0.0,100.0)

func _receive_movie(packet: Dictionary) -> void:
	var id: String = packet.id
	if not Movies.valid_id(id):
		return
	_publish_movies(true,id)
	if role == "guest" and packet.get("snapshot") == true:
		var previous = movies.known.get(id)
		if previous != null:
			var next := Document.merge({},packet.edits)
			if next.is_empty():
				return
			if previous == next.data:
				return
			if not movies.keep_conflicting_copy(id):
				tell("Could not preserve the local movie revision.")
				return
		movies.known.erase(id)
	var path := movies.receive(id,packet.edits,pass_store.can_share_voice())
	if path.is_empty():
		if role == "host" and movies.known.has(id) and _shareable_movie(id):
			wire.transmit(movies.snapshot(id))
		elif role == "guest" and not packet.get("snapshot",false):
			wire.transmit({"type":"movie_requested","id":id})
		return
	applying = true
	movie_changed.emit(path)
	applying = false

func save_shared(notify_peer := true) -> bool:
	if not active or not is_instance_valid(town):
		return false
	var studio = town.movie_studio
	if is_instance_valid(studio) and studio.dirty and not studio.busy() and not is_instance_valid(studio.incoming_revision):
		if not studio.save_project():
			return false
	_publish()
	_publish_movies(true)
	if not _checkpoint():
		return false
	if notify_peer:
		checkpoint_pending = true
		wire.transmit({"type":"checkpoint"})
	return true

func _checkpoint() -> bool:
	if not town.quick_save() or not Saves.remember(town.checkpoint_folder,room_id,revision,version_id):
		tell("Could not checkpoint the shared city.")
		return false
	return true

func cue(text: String) -> void:
	if active and text in ["Ready","Action","Cut"]:
		wire.transmit({"type":"cue","text":text})

func send_studio_event(payload: Dictionary) -> void:
	if not active:
		return
	var track := _take_track(payload)
	if track.is_empty():
		return
	if payload.get("kind") == "take_start":
		if remote_takes.has(track):
			return
		local_takes[track] = payload.get("take")
	elif payload.get("kind") == "take_end":
		local_takes.erase(track)
	wire.transmit({"type":"studio","payload":payload})

func _take_track(payload: Dictionary) -> String:
	for key in ["movie","shot","actor","take"]:
		if not payload.get(key) is String or payload[key].length() > 120:
			return ""
	return JSON.stringify([payload.movie,payload.shot,payload.actor])

func _studio_event(payload: Dictionary) -> void:
	var kind = payload.get("kind")
	var track := _take_track(payload)
	if track.is_empty():
		return
	if kind == "take_start":
		if (local_takes.has(track) and role == "host") or remote_takes.size() >= 32:
			return
		remote_takes[track] = payload.take
		tell("Your friend is recording a take.")
	elif kind in ["take_pose","take_end"]:
		if remote_takes.get(track) != payload.take:
			return
		if kind == "take_end":
			remote_takes.erase(track)
	else:
		return
	studio_event.emit(payload)

func _lost() -> void:
	runtime.close()
	remote_takes.clear()
	local_takes.clear()
	if leaving:
		finish("Left the session. Your shared work is saved.")
		return
	if role.is_empty():
		return
	active = false
	if is_instance_valid(town) and role == "guest":
		town.process_mode = Node.PROCESS_MODE_DISABLED
	if token.is_empty():
		finish("Could not connect to the multiplayer service.")
		return
	if retry_until == 0:
		retry_until = Time.get_ticks_msec()+90000
	retry_at = Time.get_ticks_msec()+1500
	tell("Reconnecting to the private room…")

func leave() -> void:
	if leaving:
		return
	leaving = true
	if active:
		save_shared()
		# Wait for queued data and the authoritative receipt before closing the room.
		var timeout := Time.get_ticks_msec()+8000
		while (not wire.outgoing.is_empty() or not waiting.is_empty() or checkpoint_pending) and wire.opened and Time.get_ticks_msec() < timeout:
			await get_tree().process_frame
	wire.command("leave")
	var timeout := Time.get_ticks_msec()+2500
	while not role.is_empty() and wire.opened and Time.get_ticks_msec() < timeout:
		await get_tree().process_frame
	if not role.is_empty():
		finish("Left the session. Your shared work is saved.")

func finish(reason: String) -> void:
	var guest := role == "guest"
	runtime.close()
	if is_instance_valid(town):
		if is_instance_valid(town.movie_studio):
			town.movie_studio.preserve_before_session_exit()
		town.editor.shared_undo = Callable()
		town.home.remote_controlled = null
		town.shared_guest = false
		town.process_mode = Node.PROCESS_MODE_DISABLED if is_instance_valid(town.movie_studio) else Node.PROCESS_MODE_INHERIT
		if town.editor.layout_changed.is_connected(_layout_changed):
			town.editor.layout_changed.disconnect(_layout_changed)
		if admitted and not room_id.is_empty():
			_checkpoint()
	wire.shut()
	role = ""
	code = ""
	host_address = ""
	token = ""
	room_id = ""
	version_id = ""
	parent_version = ""
	checkpoint_pending = false
	active = false
	leaving = false
	admitted = false
	peer_ready = false
	peer_allows_media = false
	approval_needed = false
	retry_at = 0
	retry_until = 0
	waiting.clear()
	base.clear()
	undos.clear()
	local_takes.clear()
	remote_takes.clear()
	movies = Movies.new()
	town = null
	linked_studio = null
	if guest and is_instance_valid(shell.town) and not pass_store.full_game:
		shell._return_after_guest()
	tell(reason)
