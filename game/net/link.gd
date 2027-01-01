class_name Link
extends Node
## Real connections: ENet over UDP, room codes, and asking the router to let friends in.

signal joined(peer: int)            ## host: somebody connected; friend: we reached the host
signal left(peer: int)              ## host: somebody is gone; friend: the host is gone
signal failed
signal message(peer: int, bytes: PackedByteArray)
signal door_checked                 ## the router has answered, see `outside` and `door`

const PORT := 24680
const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"

enum Door { ASKING, OPEN, CLOSED, SHARED }

var peer: ENetMultiplayerPeer
var hosting := false
var outside := ""                   ## our address on the internet
var door := Door.ASKING
var first := PORT                   ## tests with several rooms on one computer begin elsewhere
var port := PORT
var _thread: Thread
var _jobs: Array[Callable] = []
var _mapped := false
var _reached := false
# Artificial trouble for tests: seconds, seconds, share.
var lag := 0.0
var jitter := 0.0
var loss := 0.0
var _late: Array[Dictionary] = []


func open_room(ask_router: bool) -> bool:
	close()
	peer = ENetMultiplayerPeer.new()
	# The next ports are for a second game on the same computer.
	for try in 5:
		port = first + try
		if peer.create_server(port, Party.MAX_PLAYERS + 2) == OK:
			hosting = true
			peer.peer_connected.connect(func(id: int) -> void: joined.emit(id))
			peer.peer_disconnected.connect(func(id: int) -> void: left.emit(id))
			if ask_router:
				_run(_ask_router.bind(port))
			else:
				door = Door.CLOSED
			return true
	peer = null
	return false


func join(address: String, at_port: int) -> bool:
	close()
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(address, at_port) != OK:
		peer = null
		return false
	peer.peer_connected.connect(func(id: int) -> void:
		_reached = true
		joined.emit(id))
	peer.peer_disconnected.connect(func(id: int) -> void: left.emit(id))
	return true


func close() -> void:
	if _mapped:
		_mapped = false
		_run(_shut_door.bind(port))
	if peer:
		peer.close()
	peer = null
	hosting = false
	_reached = false
	outside = ""
	door = Door.ASKING
	_late.clear()


## Talking to a router takes seconds, so it happens aside; one conversation at a time.
func _run(job: Callable) -> void:
	_jobs.append(job)
	_next_job()


func _next_job() -> void:
	if _thread:
		if _thread.is_alive():
			return
		_thread.wait_to_finish()
		_thread = null
	if not _jobs.is_empty():
		_thread = Thread.new()
		_thread.start(_jobs.pop_front())


## Gets the last words out before closing.
func flush() -> void:
	if peer and peer.host:
		for k in 4:
			peer.poll()
			peer.host.flush()
			OS.delay_msec(15)


func _exit_tree() -> void:
	close()
	while _thread or not _jobs.is_empty():       # the door must be shut before we are gone
		if _thread:
			_thread.wait_to_finish()
			_thread = null
		_next_job()


func kick(id: int) -> void:
	if peer:
		peer.disconnect_peer(id)


func send(id: int, bytes: PackedByteArray, reliable: bool) -> void:
	if peer == null:
		return
	if lag > 0.0 or loss > 0.0:
		if not reliable and randf() < loss:
			return
		_late.append({"at": Time.get_ticks_msec() + (lag + randf() * jitter) * 1000.0, "id": id, "b": bytes, "r": reliable})
		return
	_post(id, bytes, reliable)


func _post(id: int, bytes: PackedByteArray, reliable: bool) -> void:
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	peer.set_target_peer(id)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	peer.put_packet(bytes)


## Call every tick.
func poll() -> void:
	_next_job()
	if peer == null:
		return
	if not _late.is_empty():
		var now := Time.get_ticks_msec()
		var due := _late.filter(func(m: Dictionary) -> bool: return m["at"] <= now)
		_late = _late.filter(func(m: Dictionary) -> bool: return m["at"] > now)
		for m in due:
			_post(m["id"], m["b"], m["r"])
	peer.poll()
	while peer != null and peer.get_available_packet_count() > 0:
		var from := peer.get_packet_peer()
		message.emit(from, peer.get_packet())
	if peer != null and not hosting and peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		var had := _reached
		peer = null
		if not had:
			failed.emit()


# --- router -----------------------------------------------------------------------------------

func _ask_router(for_port: int) -> void:
	var upnp := UPNP.new()
	var ip := ""
	var opened := false
	upnp.discover(2500, 2, "InternetGatewayDevice")
	var gate := upnp.get_gateway()
	if gate and gate.is_valid_gateway():
		ip = upnp.query_external_address()
		opened = upnp.add_port_mapping(for_port, for_port, "Swarm co-op", "UDP") == UPNP.UPNP_RESULT_SUCCESS
	_router_answered.call_deferred(ip, opened, for_port)


func _router_answered(ip: String, opened: bool, for_port: int) -> void:
	if not hosting or for_port != port:
		if opened:
			_run(_shut_door.bind(for_port))      # the room was closed while the router was thinking
		return
	outside = ip
	_mapped = opened
	if ip == "" or not opened:
		door = Door.CLOSED
	else:
		door = Door.SHARED if is_private(ip) else Door.OPEN
	door_checked.emit()


static func _shut_door(for_port: int) -> void:
	var upnp := UPNP.new()
	upnp.discover(1500, 2, "InternetGatewayDevice")
	var gate := upnp.get_gateway()
	if gate and gate.is_valid_gateway():
		upnp.delete_port_mapping(for_port, "UDP")


## Addresses that cannot be reached from the internet, including those shared by a whole provider.
static func is_private(ip: String) -> bool:
	var p := ip.split(".")
	if p.size() != 4:
		return true
	var a := int(p[0])
	var b := int(p[1])
	return a == 10 or a == 127 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b < 32) \
			or (a == 100 and b >= 64 and b < 128) or (a == 169 and b == 254)


## This computer in its own networks: [address, what it is].
static func home_addresses() -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for ip in IP.get_local_addresses():
		var p := ip.split(".")
		if p.size() != 4 or p[0] == "127" or ip.begins_with("169.254."):
			continue
		var kind := "Aynı ev ağı"
		if p[0] == "26":
			kind = "Radmin VPN"
		elif p[0] == "25":
			kind = "Hamachi"
		elif p[0] == "100":
			kind = "Tailscale"
		out.append(PackedStringArray([ip, kind]))
	return out


# --- room codes -------------------------------------------------------------------------------

## Address, port and the room's secret as 13 easy letters: XXXX-XXXX-XXXXX
static func make_code(ip: String, at_port: int, secret: int) -> String:
	var bytes := PackedByteArray()
	for part in ip.split("."):
		bytes.append(int(part))
	bytes.append_array(PackedByteArray([at_port >> 8, at_port & 0xFF, secret >> 8, secret & 0xFF]))
	var out := ""
	var have := 0
	var bits := 0
	for b in bytes:
		have = (have << 8) | b
		bits += 8
		while bits >= 5:
			bits -= 5
			out += ALPHABET[(have >> bits) & 31]
			have &= (1 << bits) - 1
	out += ALPHABET[(have << (5 - bits)) & 31]
	return "%s-%s-%s" % [out.substr(0, 4), out.substr(4, 4), out.substr(8)]


## {ip, port, secret}, or empty when it is not a code. Forgives spaces, small letters and O/0, I/1, L/1.
static func read_code(text: String) -> Dictionary:
	var clean := ""
	for ch in text.to_upper().replace("İ", "I"):
		if ch == "O":
			ch = "0"
		elif ch == "I" or ch == "L":
			ch = "1"
		if ch in ALPHABET:
			clean += ch
		elif not ch in " -\t\r\n":
			return {}
	if clean.length() != 13:
		return {}
	var bytes := PackedByteArray()
	var have := 0
	var bits := 0
	for ch in clean:
		have = (have << 5) | ALPHABET.find(ch)
		bits += 5
		if bits >= 8:
			bits -= 8
			bytes.append((have >> bits) & 0xFF)
			have &= (1 << bits) - 1
	return {"ip": "%d.%d.%d.%d" % [bytes[0], bytes[1], bytes[2], bytes[3]], "port": bytes[4] << 8 | bytes[5], "secret": bytes[6] << 8 | bytes[7]}
