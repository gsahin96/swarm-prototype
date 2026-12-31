class_name Beacon
extends Node
## Lets friends see each other's rooms without sending codes. A game in the lobby asks around ("who has a room?")
## in the home network and at everybody in the same Tailscale, Radmin or Hamachi; whoever has an open room answers.
## Nothing here goes to a server, and strangers from the internet get no answer. Everything read may be nonsense.

signal changed                      ## rooms or visitors are different from before
signal invited(room: Dictionary)

const PORTS: Array[int] = [24670, 24671, 24672]      ## the later ones for more games on one computer
const MAGIC := 0x4D525753           ## "SWRM"
enum { ASK = 1, ANSWER = 2 }
enum { YOUR_SEAT = 1, INVITED = 2 }
const ASK_BYTES := 96               ## as long as the longest answer, so nobody can use us to flood others
const HEAD := 28
const EVERY := 1.5
const FORGET := 6.0
const PEERS_EVERY := 15.0
const MOST := 64                    ## addresses, rooms or visitors kept

var my_name := ""
var seeking := false                ## asks around, only in the lobby
var only_here := false              ## tests stay on this computer
var room := {}                      ## mine, while friends may see it: port, secret, players, running, seconds, map, level, seats
var rooms: Array[Dictionary] = []   ## found: ip, port, secret, name, players, running, seconds, map, level, version, same, mine (seat kept)
var visitors: Array[Dictionary] = []     ## friends whose game is looking at my room: ip, name
var known: PackedStringArray = []   ## addresses of rooms joined before
var peers: PackedStringArray = []   ## who is online in Tailscale
var _ear: PacketPeerUDP             ## answers for my room
var _mouth: PacketPeerUDP           ## asks for others
var _wait := 0.0
var _peers_wait := 0.0
var _calls := {}                    ## visitor key -> invited until
var _seen_calls := {}
var _thread: Thread
var _now := 0.0


func _process(dt: float) -> void:
	_now += dt
	_answer_all()
	_ask_all(dt)
	_forget()


func _exit_tree() -> void:
	hide_room()
	if _mouth:
		_mouth.close()
	if _thread:
		_thread.wait_to_finish()


# --- my room ----------------------------------------------------------------------------------

func show_room(info: Dictionary) -> void:
	room = info
	if _ear == null:
		_ear = PacketPeerUDP.new()
		for port in PORTS:
			if _ear.bind(port) == OK:
				return
		_ear = null


func hide_room() -> void:
	room = {}
	if _ear:
		_ear.close()
	_ear = null
	if not visitors.is_empty():
		visitors.clear()
		changed.emit()


## The visitor sees a question on the screen the next time his game asks.
func call_in(visitor: Dictionary) -> void:
	_calls[_key(visitor)] = _now + 12.0


func calling(visitor: Dictionary) -> bool:
	return _calls.get(_key(visitor), 0.0) > _now


func _key(visitor: Dictionary) -> String:
	return "%s %s" % [visitor["ip"], visitor["name"]]


func _answer_all() -> void:
	if _ear == null:
		return
	for k in mini(_ear.get_available_packet_count(), 40):
		var b := _ear.get_packet()
		var ip := _ear.get_packet_ip()
		var ask := read_ask(b)
		if ask.is_empty() or room.is_empty() or not near(ip) or (only_here and ip != "127.0.0.1"):
			continue
		var who := {"ip": ip, "name": ask["name"], "at": _now}
		if not ask["name"] in room.get("names", []):
			_remember(visitors, who, ["ip", "name"])
		var flags := (YOUR_SEAT if ask["name"] in room.get("seats", []) else 0) | (INVITED if calling(who) else 0)
		_ear.set_dest_address(ip, _ear.get_packet_port())
		_ear.put_packet(write_answer(my_name, room, flags))


# --- other rooms --------------------------------------------------------------------------------

func _ask_all(dt: float) -> void:
	if not seeking:
		return
	if _mouth == null:
		_mouth = PacketPeerUDP.new()
		_mouth.set_broadcast_enabled(true)
		if _mouth.bind(0) != OK:
			_mouth = null
			seeking = false
			return
	for k in mini(_mouth.get_available_packet_count(), 40):
		var b := _mouth.get_packet()
		var ip := _mouth.get_packet_ip()
		var found := read_answer(b)
		if found.is_empty() or not near(ip) or (found["secret"] == room.get("secret", -1) and found["port"] == room.get("port", -1)):
			continue
		found["ip"] = ip
		found["at"] = _now
		_remember(rooms, found, ["secret", "port", "name"])
		if found["flags"] & INVITED and _seen_calls.get(found["secret"], 0.0) < _now and not found["running"]:
			_seen_calls[found["secret"]] = _now + 25.0
			invited.emit(found)
	_peers_wait -= dt
	if _peers_wait <= 0.0 and _thread == null and not only_here:
		_peers_wait = PEERS_EVERY
		_look_for_peers()
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = EVERY
	var ask := write_ask(my_name)
	for ip in addresses(IP.get_local_addresses(), peers, known) if not only_here else PackedStringArray(["127.0.0.1"]):
		for port in PORTS:
			_mouth.set_dest_address(ip, port)
			_mouth.put_packet(ask)


## Everywhere a friend's game may be: this computer, the whole home network, and each friend in the VPN by name,
## because Tailscale carries no calls to everybody.
static func addresses(own: PackedStringArray, friends: PackedStringArray, before: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray(["127.0.0.1"])
	for ip in own:
		var p := ip.split(".")
		if p.size() != 4 or p[0] == "127" or not near(ip):
			continue
		var all := "%s.%s.%s.255" % [p[0], p[1], p[2]]
		if p[0] == "26" or p[0] == "25":
			all = p[0] + ".255.255.255"
		elif p[0] == "100":
			continue
		if not all in out:
			out.append(all)
	for ip in friends + before:
		if near(ip) and not ip in out and out.size() < MOST:
			out.append(ip)
	return out


## The home, or a private network of friends. Nobody else is asked or answered.
static func near(ip: String) -> bool:
	return ip.is_valid_ip_address() and not ":" in ip and (Link.is_private(ip) or ip.begins_with("26.") or ip.begins_with("25."))


## Keeps one entry per friend, the newest.
func _remember(list: Array[Dictionary], entry: Dictionary, same: Array) -> void:
	for i in list.size():
		if same.all(func(k: String) -> bool: return list[i][k] == entry[k]):
			var old := list[i]
			# One room is often reachable in two ways: stay with the first as long as it answers.
			if old["ip"] != entry["ip"] and _now - float(old["at"]) < EVERY * 2.5:
				return
			list[i] = entry
			if not _alike(old, entry):
				changed.emit()
			return
	if list.size() < MOST:
		list.append(entry)
		changed.emit()


func _alike(a: Dictionary, b: Dictionary) -> bool:
	return a.keys().all(func(k: String) -> bool: return k == "at" or k == "seconds" or a[k] == b.get(k))


func _forget() -> void:
	for list: Array[Dictionary] in [rooms, visitors]:
		for i in range(list.size() - 1, -1, -1):
			if _now - float(list[i]["at"]) > FORGET:
				list.remove_at(i)
				changed.emit()


# --- Tailscale ------------------------------------------------------------------------------------

## Asking the Tailscale program takes a moment, so it happens aside.
func _look_for_peers() -> void:
	if not Array(IP.get_local_addresses()).any(func(ip: String) -> bool: return ip.begins_with("100.") and Link.is_private(ip)):
		return
	var program := OS.get_environment("ProgramFiles").path_join("Tailscale/tailscale.exe")
	if not FileAccess.file_exists(program):
		program = "tailscale"
	_thread = Thread.new()
	_thread.start(func() -> void:
		var said := []
		OS.execute(program, ["status", "--json"], said)
		_got_peers.call_deferred(peers_in("".join(said))))


func _got_peers(list: PackedStringArray) -> void:
	peers = list
	_thread.wait_to_finish()
	_thread = null


## The addresses of all computers that are online right now.
static func peers_in(json: String) -> PackedStringArray:
	var out := PackedStringArray()
	var reader := JSON.new()
	if json == "" or reader.parse(json) != OK or not reader.data is Dictionary:
		return out
	var all: Variant = (reader.data as Dictionary).get("Peer")
	if not all is Dictionary:
		return out
	for one: Variant in (all as Dictionary).values():
		if not one is Dictionary or not one.get("Online") is bool or not one["Online"] or not one.get("TailscaleIPs") is Array:
			continue
		for ip: Variant in one["TailscaleIPs"]:
			if ip is String and near(ip) and out.size() < MOST:
				out.append(ip)
				break
	return out


# --- bytes ----------------------------------------------------------------------------------------

static func write_ask(called: String) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(ASK_BYTES)
	b.encode_u32(0, MAGIC)
	b[4] = ASK
	_put_name(b, called)
	return b


static func read_ask(b: PackedByteArray) -> Dictionary:
	if b.size() != ASK_BYTES or b.decode_u32(0) != MAGIC or b[4] != ASK:
		return {}
	return {"name": _get_name(b)}


static func write_answer(called: String, info: Dictionary, flags: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(ASK_BYTES)
	b.encode_u32(0, MAGIC)
	b[4] = ANSWER
	b[5] = flags
	b.encode_u16(6, Wire.protocol())
	b.encode_u16(8, info["port"])
	b.encode_u16(10, info["secret"])
	b.encode_u16(12, clampi(int(info["seconds"]), 0, 0xFFFF))
	b[14] = info["players"]
	b[15] = int(info["running"])
	b[16] = info["map"]
	b[17] = info["level"]
	var version := Wire.version().to_ascii_buffer().slice(0, 9)
	for i in version.size():
		b[18 + i] = version[i]
	_put_name(b, called)
	return b


static func read_answer(b: PackedByteArray) -> Dictionary:
	if b.size() != ASK_BYTES or b.decode_u32(0) != MAGIC or b[4] != ANSWER:
		return {}
	var version := ""
	for i in 9:
		if b[18 + i] in range(46, 58):       # figures and dots
			version += char(b[18 + i])
	return {"flags": b[5], "same": b.decode_u16(6) == Wire.protocol(), "port": b.decode_u16(8), "secret": b.decode_u16(10), "seconds": b.decode_u16(12),
			"players": clampi(b[14], 1, Party.MAX_PLAYERS), "running": b[15] != 0, "map": Maps.clean(b[16]), "level": clampi(b[17], 0, Difficulty.NAMES.size() - 1),
			"version": version, "name": _get_name(b)}


static func _put_name(b: PackedByteArray, called: String) -> void:
	var raw := Wire.clean_name(called).to_utf8_buffer()
	b[HEAD - 1] = mini(raw.size(), ASK_BYTES - HEAD)
	for i in b[HEAD - 1]:
		b[HEAD + i] = raw[i]


static func _get_name(b: PackedByteArray) -> String:
	return Wire.clean_name(b.slice(HEAD, HEAD + mini(b[HEAD - 1], ASK_BYTES - HEAD)).get_string_from_utf8())
