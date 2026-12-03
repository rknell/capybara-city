extends Node

signal control(message: Dictionary)
signal received(message: Dictionary)
signal disconnected
signal failure(reason: String)

const PART := 48 * 1024
const MAX_BYTES := 176 * 1024 * 1024
var socket := WebSocketPeer.new()
var hello := {}
var outgoing: Array[PackedByteArray] = []
var offset := 0
var incoming := PackedByteArray()
var expected := 0
var started := false
var opened := false

func connect_room(url: String, request: Dictionary) -> Error:
	shut()
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = 2 * 1024 * 1024
	socket.outbound_buffer_size = 2 * 1024 * 1024
	socket.max_queued_packets = 256
	hello = request.duplicate()
	hello.version = 1
	if not url.begins_with("wss://") and url.get_slice("/",2).get_slice(":",0) not in ["127.0.0.1","localhost"]:
		return ERR_INVALID_PARAMETER
	var err := socket.connect_to_url(url)
	started = err == OK
	return err

func command(op: String) -> void:
	if opened:
		socket.send_text(JSON.stringify({"op":op}))

func transmit(message: Dictionary) -> void:
	if not opened:
		return
	var bytes := var_to_bytes(message)
	if bytes.size() > MAX_BYTES:
		failure.emit("The shared file is too large to transfer.")
		return
	outgoing.append(bytes)

func _process(_delta: float) -> void:
	if not started:
		return
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED and socket.get_available_packet_count() == 0:
		shut()
		disconnected.emit()
		return
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN and socket.get_available_packet_count() == 0:
		return
	if not opened:
		opened = true
		socket.send_text(JSON.stringify(hello))
	while socket.get_available_packet_count() > 0:
		var packet := socket.get_packet()
		if socket.was_string_packet():
			var value = JSON.parse_string(packet.get_string_from_utf8())
			if value is Dictionary:
				control.emit(value)
		elif not receive_frame(packet):
			socket.close(1002,"Invalid transfer")
			return
		if not started:
			return
	flush_frames()

func receive_frame(packet: PackedByteArray) -> bool:
	if packet.size()<8:
		return false
	var total := packet.decode_u32(0)
	if total <= 0 or total > MAX_BYTES or packet.decode_u32(4) != incoming.size() or (expected != 0 and total != expected) or incoming.size()+packet.size()-8 > total:
		return false
	expected = total
	incoming.append_array(packet.slice(8))
	if incoming.size() == expected:
		var value = bytes_to_var(incoming)
		incoming = PackedByteArray()
		expected = 0
		if value is Dictionary and value.get("type") is String:
			received.emit(value)
	return true

func flush_frames() -> void:
	for loop in 16:
		if outgoing.is_empty() or socket.get_current_outbound_buffered_amount() > 512*1024:
			break
		var bytes := outgoing[0]
		var length := mini(PART,bytes.size()-offset)
		var packet := PackedByteArray()
		packet.resize(8)
		packet.encode_u32(0,bytes.size())
		packet.encode_u32(4,offset)
		packet.append_array(bytes.slice(offset,offset+length))
		if socket.send(packet) != OK:
			break
		offset += length
		if offset == bytes.size():
			outgoing.pop_front()
			offset = 0

func shut() -> void:
	if opened:
		socket.close()
		socket.poll()
	started = false
	opened = false
	incoming = PackedByteArray()
	outgoing.clear()
	offset = 0
	expected = 0
