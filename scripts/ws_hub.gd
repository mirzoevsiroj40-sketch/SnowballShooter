extends RefCounted

## Plain WebSocket server on $PORT. GET /health shares that port for Railway.

const WS_GUID := "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

var tcp := TCPServer.new()
var peers: Dictionary = {}
var next_id := 2


func listen(port: int) -> Error:
	return tcp.listen(port, "*")


func poll() -> void:
	while tcp.is_connection_available():
		var stream := tcp.take_connection()
		stream.set_no_delay(true)
		var peer_id := next_id
		next_id += 1
		peers[peer_id] = {
			"stream": stream,
			"buffer": PackedByteArray(),
			"open": false,
			"messages": [],
			"closed": false,
		}
	var drop: Array = []
	for peer_id in peers.keys():
		var peer: Dictionary = peers[peer_id]
		var stream: StreamPeerTCP = peer.stream
		stream.poll()
		if stream.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			drop.append(peer_id)
			continue
		var available := stream.get_available_bytes()
		if available > 0:
			var chunk: Array = stream.get_partial_data(available)
			if int(chunk[0]) == OK:
				peer.buffer = peer.buffer + chunk[1]
		if not bool(peer.open):
			_finish_handshake(peer)
		if bool(peer.open):
			_read_frames(peer)
		if bool(peer.closed):
			drop.append(peer_id)
		peers[peer_id] = peer
	for peer_id in drop:
		peers.erase(peer_id)


func take_messages(peer_id: int) -> Array:
	if not peers.has(peer_id):
		return []
	var peer: Dictionary = peers[peer_id]
	var messages: Array = peer.messages
	peer.messages = []
	peers[peer_id] = peer
	return messages


func send_text(peer_id: int, text: String) -> void:
	if not peers.has(peer_id):
		return
	var peer: Dictionary = peers[peer_id]
	if not bool(peer.open):
		return
	var payload := text.to_utf8_buffer()
	var frame := PackedByteArray()
	frame.append(0x81)
	if payload.size() < 126:
		frame.append(payload.size())
	elif payload.size() < 65536:
		frame.append(126)
		frame.append((payload.size() >> 8) & 0xFF)
		frame.append(payload.size() & 0xFF)
	else:
		return
	frame.append_array(payload)
	var stream: StreamPeerTCP = peer.stream
	stream.put_data(frame)


func peer_ids() -> Array:
	var ids: Array = []
	for peer_id in peers.keys():
		if bool(peers[peer_id].open):
			ids.append(int(peer_id))
	return ids


func drop(peer_id: int) -> void:
	if peers.has(peer_id):
		var stream: StreamPeerTCP = peers[peer_id].stream
		stream.disconnect_from_host()
		peers.erase(peer_id)


func _finish_handshake(peer: Dictionary) -> void:
	var text := (peer.buffer as PackedByteArray).get_string_from_utf8()
	var end := text.find("\r\n\r\n")
	if end < 0:
		return
	var header := text.substr(0, end)
	peer.buffer = (peer.buffer as PackedByteArray).slice(end + 4)
	var stream: StreamPeerTCP = peer.stream
	if header.begins_with("GET /health") or header.begins_with("GET /health "):
		var body := "ok"
		var response := "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok"
		stream.put_data(response.to_utf8_buffer())
		peer.closed = true
		return
	var key := _header_value(header, "Sec-WebSocket-Key")
	if key.is_empty():
		peer.closed = true
		return
	var accept := _accept_key(key)
	var response := "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: %s\r\n\r\n" % accept
	stream.put_data(response.to_utf8_buffer())
	peer.open = true


func _read_frames(peer: Dictionary) -> void:
	var buffer: PackedByteArray = peer.buffer
	while buffer.size() >= 2:
		var second := buffer[1]
		var masked := (second & 0x80) != 0
		var length := second & 0x7F
		var offset := 2
		if length == 126:
			if buffer.size() < 4:
				break
			length = (buffer[2] << 8) | buffer[3]
			offset = 4
		elif length == 127:
			peer.closed = true
			break
		var mask_size := 4 if masked else 0
		if buffer.size() < offset + mask_size + length:
			break
		var mask := PackedByteArray()
		if masked:
			mask = buffer.slice(offset, offset + 4)
			offset += 4
		var payload := buffer.slice(offset, offset + length)
		if masked:
			for i in payload.size():
				payload[i] = payload[i] ^ mask[i % 4]
		var opcode := buffer[0] & 0x0F
		buffer = buffer.slice(offset + length)
		if opcode == 0x8:
			peer.closed = true
			break
		if opcode == 0x1 or opcode == 0x2:
			peer.messages.append(payload.get_string_from_utf8())
	peer.buffer = buffer


func _header_value(header: String, name: String) -> String:
	for line in header.split("\r\n"):
		if line.to_lower().begins_with(name.to_lower() + ":"):
			return line.substr(line.find(":") + 1).strip_edges()
	return ""


func _accept_key(key: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA1)
	ctx.update((key + WS_GUID).to_utf8_buffer())
	return Marshalls.raw_to_base64(ctx.finish())
