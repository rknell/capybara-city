extends "res://scripts/coop_transport.gd"
## The standalone build can invite a second player on trusted local IPv4 Wi-Fi.
## No relay, public room listing, or router port forwarding is required.

const DISCOVERY_PORT := 41872
const GAME_PORT := 41873
const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const INVITE_MS := 600000
const RESUME_MS := 90000
const SERVICE := "capybara-city-lan-1"

var listener := TCPServer.new()
var discovery := PacketPeerUDP.new()
var role := ""
var invite_code := ""
var invite_address := ""
var game_port := GAME_PORT
var admitted := false
var pending := false
var connected_peer := false
var has_link := false
var sent_hello := false
var discovery_enabled := false
var nonce := ""
var guest_token := ""
var expires := 0
var held_until := 0
var link_deadline := 0
var next_query := 0
var closing_at := 0
var ending := false

static func _local_ip(address: String) -> bool:
	if not address.is_valid_ip_address() or address.contains(":"): return false
	var octets := address.split(".")
	if octets.size()!=4: return false
	var a := octets[0].to_int()
	var b := octets[1].to_int()
	return a==10 or a==127 or (a==192 and b==168) or (a==172 and b>=16 and b<=31) or (a==169 and b==254)

static func _addresses(port: int) -> Array[String]:
	var result: Array[String] = []
	for address in IP.get_local_addresses():
		if _local_ip(address) and not address.begins_with("127."):
			result.append("%s:%d" % [address,port])
	if result.is_empty(): result.append("127.0.0.1:%d"%port)
	return result

static func _code() -> String:
	var result := ""
	for byte in Crypto.new().generate_random_bytes(8):
		result+=ALPHABET[byte%ALPHABET.length()]
	return result

func connect_room(url: String, request: Dictionary) -> Error:
	var previous := invite_address if request.get("op")=="resume" and request.get("code")==invite_code else ""
	shut()
	if not url.begins_with("lan://"): return ERR_INVALID_PARAMETER
	role = "host" if request.get("op")=="host" else "guest"
	hello = request.duplicate()
	hello.erase("address")
	hello.version = 1
	if role=="host": return _host(request)
	if request.get("op") not in ["resume","join"]: return ERR_INVALID_PARAMETER
	invite_code = str(request.get("code","")).to_upper()
	if invite_code.length()!=8: return ERR_INVALID_PARAMETER
	var address: String = str(request.get("address",url.trim_prefix("lan://"))).strip_edges()
	expires = Time.get_ticks_msec()+9000
	if address.is_empty(): address = previous
	if address.is_empty():
		var err := discovery.bind(0,"0.0.0.0")
		if err!=OK: return err
		discovery_enabled = true
		started = true
		discovery.set_broadcast_enabled(true)
		nonce = Crypto.new().generate_random_bytes(16).hex_encode()
		next_query = 0
		return OK
	var pieces := address.split(":")
	if pieces.size()>2 or not _local_ip(pieces[0]): return ERR_INVALID_PARAMETER
	var port := GAME_PORT if pieces.size()==1 else pieces[1].to_int()
	if port<1 or port>65535 or (pieces.size()==2 and not pieces[1].is_valid_int()): return ERR_INVALID_PARAMETER
	var error := _connect_guest(pieces[0],port)
	started = error==OK
	return error

func _host(request: Dictionary) -> Error:
	if not request.get("proof") is Dictionary or request.proof.get("store")!="playtest": return ERR_UNAUTHORIZED
	var err := ERR_ALREADY_IN_USE
	for port in range(GAME_PORT,GAME_PORT+16):
		err = listener.listen(port,"0.0.0.0")
		if err==OK:
			game_port = port
			break
	if err!=OK: return err
	discovery_enabled = discovery.bind(DISCOVERY_PORT,"0.0.0.0")==OK
	invite_code = _code()
	var addresses := _addresses(game_port)
	invite_address = addresses[0]
	expires = Time.get_ticks_msec()+INVITE_MS
	opened = true
	started = true
	_created.call_deferred({"op":"created","code":invite_code,"token":Crypto.new().generate_random_bytes(24).hex_encode(),
		"address":invite_address,"addresses":addresses,"discovery":discovery_enabled})
	return OK

func _created(event: Dictionary) -> void:
	if started and role=="host" and invite_code==event.code: control.emit(event)

func _socket() -> WebSocketPeer:
	var peer := WebSocketPeer.new()
	peer.inbound_buffer_size = 2*1024*1024
	peer.outbound_buffer_size = 2*1024*1024
	peer.max_queued_packets = 256
	return peer

func _connect_guest(ip: String,port: int) -> Error:
	socket = _socket()
	var err := socket.connect_to_url("ws://%s:%d"%[ip,port])
	if err==OK:
		has_link = true
		invite_address = "%s:%d"%[ip,port]
		link_deadline = Time.get_ticks_msec()+7000
	return err

func _proof(label: String) -> String:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256,invite_code.to_utf8_buffer(),label.to_utf8_buffer()).hex_encode()

func _discover(now: int) -> void:
	if not discovery_enabled: return
	if role=="guest" and not has_link and now>=next_query:
		next_query = now+800
		var seek := JSON.stringify({"service":SERVICE,"n":nonce,"seek":_proof("seek/"+nonce)}).to_utf8_buffer()
		for target in ["255.255.255.255","127.0.0.1"]:
			discovery.set_dest_address(target,DISCOVERY_PORT)
			discovery.put_packet(seek)
	for i in mini(12,discovery.get_available_packet_count()):
		var packet := discovery.get_packet()
		var ip := discovery.get_packet_ip()
		var port := discovery.get_packet_port()
		if packet.size()>512 or not _local_ip(ip): continue
		var data: Variant = JSON.parse_string(packet.get_string_from_utf8())
		if not data is Dictionary or data.get("service")!=SERVICE: continue
		var challenge: Variant = data.get("n")
		if not challenge is String or challenge.length()!=32 or not challenge.is_valid_hex_number(false): continue
		if role=="host" and not has_link and (not admitted or now<held_until):
			if data.get("seek")!=_proof("seek/"+challenge): continue
			discovery.set_dest_address(ip,port)
			discovery.put_packet(JSON.stringify({"service":SERVICE,"n":challenge,"port":game_port,
				"reply":_proof("found/%s/%d"%[challenge,game_port])}).to_utf8_buffer())
		elif role=="guest" and not has_link and challenge==nonce:
			if typeof(data.get("port")) not in [TYPE_INT,TYPE_FLOAT]: continue
			var found := int(data.port)
			if found>0 and found<=65535 and data.get("reply")==_proof("found/%s/%d"%[nonce,found]):
				_connect_guest(ip,found)
				break

func _accept(now: int) -> void:
	for i in 4:
		if not listener.is_connection_available(): return
		var stream := listener.take_connection()
		if stream==null: continue
		if has_link or not _local_ip(stream.get_connected_host()):
			stream.disconnect_from_host()
			continue
		socket = _socket()
		if socket.accept_stream(stream)!=OK:
			stream.disconnect_from_host()
			continue
		has_link = true
		link_deadline = now+6000

func _process(_delta: float) -> void:
	if not started: return
	var now := Time.get_ticks_msec()
	_discover(now)
	if role=="host":
		if (not admitted and now>expires) or (held_until!=0 and now>held_until):
			if has_link: _text({"op":"ended"})
			control.emit({"op":"ended"})
			if started: shut()
			return
		_accept(now)
	elif not has_link and now>=expires:
		started = false
		if hello.get("op")=="resume":
			disconnected.emit()
		else:
			control.emit({"op":"error","message":"Could not find that local room. Enter its displayed local address and code, and check both players use the same network."})
		return
	if not has_link: return
	socket.poll()
	if closing_at!=0 and now>=closing_at:
		_drop_link()
		if ending:
			ending = false
			control.emit({"op":"ended"})
		return
	if socket.get_ready_state()==WebSocketPeer.STATE_CLOSED and socket.get_available_packet_count()==0:
		var was_ending := ending
		_drop_link()
		if was_ending:
			control.emit({"op":"ended"})
		elif role=="guest":
			opened = false
			started = false
			disconnected.emit()
		elif pending:
			pending = false
			control.emit({"op":"withdrawn"})
		elif admitted and held_until==0:
			held_until = now+RESUME_MS
			control.emit({"op":"peer_away"})
		return
	if link_deadline!=0 and now>link_deadline:
		if role=="host": _reject("The connection timed out.")
		else:
			_drop_link()
			started = false
			disconnected.emit()
		return
	if socket.get_ready_state()!=WebSocketPeer.STATE_OPEN: return
	if role=="guest" and not sent_hello:
		opened = true
		sent_hello = true
		_text(hello)
	while socket.get_available_packet_count()>0 and closing_at==0:
		var data := socket.get_packet()
		if socket.was_string_packet():
			if data.size()>2048:
				_reject("Invalid room message.")
				return
			var control_message: Variant = JSON.parse_string(data.get_string_from_utf8())
			if control_message is Dictionary: _handle(control_message,now)
		elif not connected_peer or not receive_frame(data):
			_reject("Invalid room transfer.")
		if not started: return
	if connected_peer and closing_at==0: flush_frames()

func _handle(message: Dictionary,now: int) -> void:
	var op: Variant = message.get("op")
	if role=="guest":
		if op not in ["waiting","accepted","resumed","error","ended"]: return
		if op=="accepted" and (not message.get("token") is String or message.token.length()!=64): return
		link_deadline = 0
		if op in ["accepted","resumed"]:
			connected_peer = true
			admitted = true
		control.emit(message)
		return
	if op=="leave":
		if connected_peer:
			_end_room()
		elif pending:
			pending = false
			_reject("The request was withdrawn.")
			control.emit({"op":"withdrawn"})
		return
	if connected_peer or pending: return
	if message.get("version")!=1 or message.get("code")!=invite_code:
		_reject("That invitation does not match this room.")
	elif op=="join" and not admitted and now<=expires:
		pending = true
		link_deadline = 0
		_text({"op":"waiting"})
		control.emit({"op":"request"})
	elif op=="resume" and admitted and message.get("role")=="guest" and now<=held_until and not guest_token.is_empty() and message.get("token")==guest_token:
		connected_peer = true
		link_deadline = 0
		held_until = 0
		_text({"op":"resumed","active":true})
		control.emit({"op":"peer_back"})
	else:
		_reject("This room is closed or that return invitation expired.")

func _text(data: Dictionary) -> void:
	if has_link and socket.get_ready_state()==WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify(data))
		socket.poll()

func command(op: String) -> void:
	if role=="host":
		if op=="accept" and pending:
			guest_token = Crypto.new().generate_random_bytes(32).hex_encode()
			pending = false
			admitted = true
			connected_peer = true
			_text({"op":"accepted","token":guest_token})
			control.emit({"op":"peer_joined"})
		elif op=="decline" and pending:
			pending = false
			_reject("The host declined the invitation.")
		elif op=="leave":
			_end_room()
	elif op=="leave":
		_text({"op":"leave"})
		if not has_link: control.emit({"op":"ended"})

func _end_room() -> void:
	if not has_link:
		control.emit({"op":"ended"})
		return
	_text({"op":"ended"})
	closing_at = Time.get_ticks_msec()+250
	ending = true

func _reject(reason: String) -> void:
	_text({"op":"error","message":reason})
	link_deadline = 0
	closing_at = Time.get_ticks_msec()+200
	if connected_peer:
		ending = true
	elif pending:
		pending = false
		control.emit({"op":"withdrawn"})

func _drop_link() -> void:
	if has_link:
		if socket.get_ready_state()==WebSocketPeer.STATE_OPEN: socket.close()
		socket.poll()
	has_link = false
	connected_peer = false
	sent_hello = false
	link_deadline = 0
	closing_at = 0
	incoming = PackedByteArray()
	expected = 0
	offset = 0
	outgoing.clear()

func shut() -> void:
	_drop_link()
	listener.stop()
	discovery.close()
	discovery_enabled = false
	role = ""
	invite_code = ""
	invite_address = ""
	opened = false
	started = false
	guest_token = ""
	held_until = 0
	pending = false
	admitted = false
	ending = false

func _exit_tree() -> void:
	shut()
