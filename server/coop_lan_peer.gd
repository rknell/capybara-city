extends SceneTree
## Counterpart for the two-process LAN transport test. Each process owns one socket.

const Lan = preload("res://scripts/coop_lan.gd")
const Save = preload("res://scripts/town_save.gd")

var wire := Lan.new()
var events: Array[Dictionary] = []
var packets: Array[Dictionary] = []
var dropped := false
var exchange := ""
var failure := ""

func _initialize() -> void:
	run.call_deferred()

func wait_for(check: Callable, label_text: String) -> bool:
	var deadline := Time.get_ticks_msec()+12000
	while failure.is_empty() and not check.call() and Time.get_ticks_msec()<deadline: await process_frame
	if not failure.is_empty() or not check.call():
		printerr("Failed ",label_text," ",failure," events ",events)
		quit(1)
		return false
	return true

func next_event(op: String) -> Dictionary:
	if not await wait_for(func(): return events.any(func(e): return e.op==op),op): return {}
	for i in events.size():
		if events[i].op==op: return events.pop_at(i)
	return {}

func payload() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(150000)
	for i in bytes.size(): bytes[i] = i%251
	return bytes

func host_test() -> bool:
	if wire.connect_room("lan://",{"op":"host","proof":{"store":"appstore"}})!=ERR_UNAUTHORIZED: return false
	if wire.connect_room("lan://",{"op":"host","proof":{"store":"playtest"}})!=OK: return false
	var info := await next_event("created")
	if info.is_empty() or info.code.length()!=8 or info.address.is_empty(): return false
	var file := exchange.path_join("room.json")
	if not Save.replace_text(file,JSON.stringify(info)): return false
	if (await next_event("request")).is_empty(): return false
	if wire.connected_peer or wire.admitted: return false
	wire.command("decline")
	if (await next_event("request")).is_empty(): return false
	wire.command("accept")
	if (await next_event("peer_joined")).is_empty(): return false
	if not await wait_for(func(): return not packets.is_empty(),"chunked movie transfer"): return false
	if packets.pop_front()!={"type":"movie","bytes":payload()}: return false
	wire.transmit({"type":"received_movie"})
	if (await next_event("peer_away")).is_empty(): return false
	if (await next_event("peer_back")).is_empty(): return false
	if not await wait_for(func(): return not packets.is_empty(),"resumed data"): return false
	if packets.pop_front()!={"type":"return"}: return false
	wire.transmit({"type":"ready"})
	return not (await next_event("ended")).is_empty()

func guest_test() -> bool:
	var file := exchange.path_join("room.json")
	if not await wait_for(func(): return FileAccess.file_exists(file),"host invitation"): return false
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	var join := {"op":"join","code":info.code}
	if OS.get_environment("CAPY_LAN_ADDRESS")=="1": join.address = info.address
	elif not info.discovery: return false
	var public_request := {"op":"join","code":info.code,"address":"192.0.2.4"}
	if wire.connect_room("lan://",public_request)!=ERR_INVALID_PARAMETER or wire.started: return false
	if wire.connect_room("lan://",join)!=OK: return false
	if (await next_event("waiting")).is_empty(): return false
	if (await next_event("error")).is_empty(): return false
	wire.shut()
	await create_timer(.4).timeout
	if wire.connect_room("lan://",join)!=OK: return false
	if (await next_event("waiting")).is_empty(): return false
	var admission := await next_event("accepted")
	if admission.is_empty() or str(admission.token).length()<32: return false
	wire.transmit({"type":"movie","bytes":payload()})
	if not await wait_for(func(): return not packets.is_empty(),"receipt"): return false
	if packets.pop_front().type!="received_movie": return false
	wire.socket.close(1001,"App backgrounded")
	if not await wait_for(func(): return dropped,"guest disconnect"): return false
	await create_timer(.3).timeout
	# The session only promises a code and token on resume. Use the last direct address.
	if wire.connect_room("lan://",{"op":"resume","code":info.code,"role":"guest","token":admission.token})!=OK: return false
	if (await next_event("resumed")).is_empty(): return false
	wire.transmit({"type":"return"})
	if not await wait_for(func(): return not packets.is_empty(),"returned guest receipt"): return false
	if packets.pop_front().type!="ready": return false
	wire.command("leave")
	return not (await next_event("ended")).is_empty()

func run() -> void:
	exchange = OS.get_environment("CAPY_TEST_EXCHANGE")
	root.add_child(wire)
	wire.control.connect(func(event): events.append(event))
	wire.received.connect(func(packet): packets.append(packet))
	wire.disconnected.connect(func(): dropped=true)
	wire.failure.connect(func(reason): failure=reason)
	var host := "--host" in OS.get_cmdline_user_args()
	var ok := await host_test() if host else await guest_test()
	wire.shut()
	if ok: print("LAN PASS ", "host" if host else "guest")
	else: printerr("LAN FAIL ", "host" if host else "guest", " · ", events)
	quit(0 if ok else 1)
