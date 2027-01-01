extends SceneTree
## The updater against a small server of our own, with small games made up here: no window, no internet.
## godot --headless --path . --script res://tests/test_update.gd

var failed := 0
var checks := 0
var server := TCPServer.new()
var talks: Array[Dictionary] = []
var files: Dictionary[String, PackedByteArray] = {}      ## address -> what lies there
var asked: Array[String] = []
var sent := 0                       ## bytes of games given out
var spoil := 0                      ## so many answers with a wrong byte
var silent := false                 ## takes the question and says nothing
var deaf := 0                       ## so many answers that break off halfway
var folder := ""
const OLD := "0.13.0"
const NEW := "0.13.1"


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL  ", what)


func _initialize() -> void:
	folder = ProjectSettings.globalize_path("user://test_update")
	DirAccess.make_dir_recursive_absolute(folder)
	_empty()
	server.listen(0, "127.0.0.1")
	await process_frame
	_pieces()
	_words()
	await _good()
	await _bad()
	await _nothing()
	_empty()
	DirAccess.remove_absolute(folder)
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


func _empty() -> void:
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))


# --- small games --------------------------------------------------------------------------------

func _noise(seed_value: int, size: int) -> PackedByteArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var b := PackedByteArray()
	b.resize(size)
	for i in range(0, size - 3, 4):
		b.encode_u32(i, rng.randi())
	return b


func _write(called: String, b: PackedByteArray) -> String:
	var path := folder.path_join(called)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
	return path


## An engine and behind it a pack with `things` (name -> bytes), as Godot exports them.
func _game(called: String, engine: PackedByteArray, things: Dictionary) -> String:
	var packer := PCKPacker.new()
	var pack := folder.path_join("pack.tmp")
	packer.pck_start(pack)
	for name: String in things:
		packer.add_file("res://" + name, _write("thing_%s.tmp" % name, things[name]))
	packer.flush()
	var inside := FileAccess.get_file_as_bytes(pack)
	var end := PackedByteArray()
	end.resize(12)
	end.encode_u64(0, inside.size())
	end.encode_u32(8, Pieces.MAGIC)
	return _write(called, engine + inside + end)


## Puts a release on the server.
func _release(version: String, exe: String, list := true) -> void:
	var b := FileAccess.get_file_as_bytes(exe)
	files.clear()
	files["/latest/download/version.json"] = JSON.stringify({"version": version, "size": b.size(), "sha256": FileAccess.get_sha256(exe)}).to_utf8_buffer()
	files["/download/v%s/%s" % [version, Updater.EXE]] = b
	if list:
		files["/download/v%s/pieces.bin" % version] = Pieces.to_bytes(Pieces.of(exe))


func _updater(exe: String) -> Updater:
	var u := Updater.new()
	u.home = "http://127.0.0.1:%d" % server.get_local_port()
	u.mine = OLD
	u.target = exe
	u.patience = 1.5
	root.add_child(u)
	sent = 0
	spoil = 0
	deaf = 0
	silent = false
	asked.clear()
	return u


func _same(a: String, b: String) -> bool:
	return FileAccess.file_exists(a) and FileAccess.get_sha256(a) == FileAccess.get_sha256(b)


func _left(called: String) -> Array:
	return Array(DirAccess.get_files_at(folder)).filter(func(n: String) -> bool: return n.begins_with(called + "."))


# --- the server ---------------------------------------------------------------------------------

func _process(_dt: float) -> bool:
	while server.is_connection_available():
		talks.append({"peer": server.take_connection(), "text": ""})
	for t: Dictionary in talks:
		var peer: StreamPeerTCP = t["peer"]
		peer.poll()
		if t["text"] == null or peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			continue
		if peer.get_available_bytes() > 0:
			t["text"] += peer.get_utf8_string(peer.get_available_bytes())
		if "\r\n\r\n" in t["text"]:
			if not silent:
				_answer(peer, t["text"])
			t["text"] = null
	return false


func _answer(peer: StreamPeerTCP, question: String) -> void:
	var path := question.get_slice(" ", 1)
	asked.append(path)
	if not path.begins_with("/moved"):             # as GitHub does: the file itself lies elsewhere
		peer.put_data(("HTTP/1.1 302 Found\r\nLocation: http://127.0.0.1:%d/moved%s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % [server.get_local_port(), path]).to_utf8_buffer())
		peer.disconnect_from_host()
		return
	path = path.trim_prefix("/moved")
	if not files.has(path):
		peer.put_data("HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_utf8_buffer())
		peer.disconnect_from_host()
		return
	var body := files[path]
	var head := "200 OK"
	for line in question.split("\r\n"):
		if line.to_lower().begins_with("range: bytes="):
			var ends := line.get_slice("=", 1).split("-")
			body = body.slice(int(ends[0]), int(ends[1]) + 1)
			head = "206 Partial Content"
	if path.ends_with(".exe"):
		sent += body.size()
		if spoil > 0:
			spoil -= 1
			body[body.size() / 2] = body[body.size() / 2] ^ 0xFF
	var long := body.size()
	if path.ends_with(".exe") and deaf > 0:
		deaf -= 1
		body = body.slice(0, long / 2)
	peer.put_data(("HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [head, long]).to_utf8_buffer())
	peer.put_data(body)
	peer.disconnect_from_host()


# --- checks -------------------------------------------------------------------------------------

func _pieces() -> void:
	var engine := _noise(1, 400000)
	var things := {}
	for i in 30:
		things["a%02d" % i] = _noise(100 + i, 3000 + i * 1700)
	var one := _game("one", engine, things)
	var all := Pieces.of(one)
	check(all.size() > 36, "a game falls into pieces (%d)" % all.size())
	var size := FileAccess.get_file_as_bytes(one).size()
	check(Pieces.from_bytes(Pieces.to_bytes(all), size) == all, "the list survives being written and read")
	var b := FileAccess.get_file_as_bytes(one)
	check(all.all(func(p: Array) -> bool: return Pieces.md5_of(b.slice(p[0], p[0] + p[1])) == p[2]), "and every sum is right")
	check(Pieces.plan(all, all)["fetch"].is_empty(), "nothing to fetch for the same game")
	check(Pieces.begin(folder.path_join("copy"), size, one, Pieces.plan(all, all)["copy"]) and _same(folder.path_join("copy"), one), "put together from its own pieces it is the same, byte by byte")
	check(Pieces.from_bytes(PackedByteArray([1, 2, 3]), size).is_empty() and Pieces.from_bytes(_noise(5, 240), size).is_empty() and Pieces.from_bytes(Pieces.to_bytes(all), size - 20).is_empty(), "a list that cannot be true is not believed")
	check(Pieces.parts([[10, Pieces.PART * 2 + 5]] as Array[Array]) == ([[10, Pieces.PART], [10 + Pieces.PART, Pieces.PART], [10 + Pieces.PART * 2, 5]] as Array[Array]), "big pieces come in parts")
	check(not Pieces.of(_write("odd", _noise(9, 70000) + PackedByteArray([255, 255, 255, 255, 255, 255, 255, 127, 71, 68, 80, 67]))).is_empty(), "a broken pack is cut into plain blocks")
	check(Pieces.of(folder.path_join("nowhere")).is_empty(), "no file, no pieces")


func _words() -> void:
	check(Updater.is_newer("0.13.1", "0.13.0") and Updater.is_newer("0.13.10", "0.13.9") and Updater.is_newer("1.0.0", "0.99.99"), "newer is newer")
	check(not Updater.is_newer("0.13.0", "0.13.0") and not Updater.is_newer("0.12.9", "0.13.0") and not Updater.is_newer("x", "0.13.0") and not Updater.is_newer("0.14", "0.13.0"), "the same, older or nonsense is not")
	var good := {"version": "1.2.3", "size": 5000, "sha256": "ab".repeat(32)}
	check(Updater.read_version(JSON.stringify(good).to_utf8_buffer())["size"] == 5000, "a proper version.json is read")
	for bad: Array in [["version", "../../x"], ["version", "1.2.3/../9"], ["version", 3], ["version", "-1.2.3"], ["size", "big"], ["size", -5], ["size", 1.0e15], ["sha256", "zz"], ["sha256", "0x" + "ab".repeat(31)], ["sha256", null]]:
		var d := good.duplicate()
		d[bad[0]] = bad[1]
		check(Updater.read_version(JSON.stringify(d).to_utf8_buffer()).is_empty(), "%s %s is refused" % bad)
	check(Updater.read_version("<html>".to_utf8_buffer()).is_empty() and Updater.read_version("[1]".to_utf8_buffer()).is_empty() and Updater.read_version(PackedByteArray()).is_empty(), "and so is anything that is no list of facts")
	check(not Updater.wanted({}) and not Updater.wanted({"bot": "1"}) and Updater.wanted({"update": "1"}), "the editor does not replace itself")


func _good() -> void:
	var engine := _noise(1, 400000)
	var things := {}
	for i in 30:
		things["a%02d" % i] = _noise(100 + i, 3000 + i * 1700)
	var old := _game("game.exe", engine, things)
	var before := FileAccess.get_sha256(old)
	engine[70000] = engine[70000] ^ 1            # a new number inside the engine, one changed, one new, one lost picture
	things["a07"] = _noise(777, 20000)
	things["b"] = _noise(778, 9000)
	things.erase("a20")
	var new := _game("new.tmp", engine, things)
	_release(NEW, new)
	var u := _updater(old)
	var heard := [0, 0]
	u.found.connect(func() -> void: heard[0] += 1)
	u.finished.connect(func() -> void: heard[1] += 1)
	await u.check()
	check(heard[0] == 1 and u.state == Updater.State.KNOWN and u.newer == NEW, "a newer version is noticed")
	check(FileAccess.get_sha256(old) == before and sent == 0, "looking alone changes nothing")
	await u.fetch()
	check(u.state == Updater.State.READY and heard[1] == 1, "it is brought (%s)" % u.why)
	check(_same(old, new), "and is exactly the released file")
	check(FileAccess.get_sha256(old + ".old") == before, "the one before lies beside it")
	var whole := FileAccess.get_file_as_bytes(new).size()
	check(sent > 0 and sent < whole / 4 and u.got == u.need, "only what is new was fetched: %d of %d bytes" % [sent, whole])
	await u.tidy()
	check(_left("game.exe").is_empty(), "nothing is left lying around")
	u.mine = NEW
	u.state = Updater.State.IDLE
	u.newer = ""
	await u.check()
	check(u.state == Updater.State.IDLE and u.newer == "", "then it is content")
	u.asked = Time.get_ticks_msec() / 1000.0
	asked.clear()
	await u.check(60.0)
	check(asked.is_empty(), "and does not ask all the time")
	u.free()
	# Without the list of pieces, and from a game it does not understand, everything is fetched.
	for odd: bool in [false, true]:
		old = _write("game.exe", _noise(4, 50000)) if odd else _game("game.exe", _noise(1, 400000), {"x": _noise(3, 100)})
		_release(NEW, new, odd)
		u = _updater(old)
		await u.check()
		await u.fetch()
		check(_same(old, new) and sent >= whole / 2, "%s: it still arrives (%s)" % ["an unknown old game" if odd else "no list", u.why])
		u.free()
		_sweep("game.exe")


func _sweep(called: String) -> void:
	for n: String in _left(called):
		DirAccess.remove_absolute(folder.path_join(n))


func _bad() -> void:
	var things := {"a": _noise(50, 30000), "b": _noise(51, 30000)}
	var engine := _noise(1, 300000)
	var new := _game("new.tmp", engine, {"a": things["a"], "b": _noise(52, 30000)})
	for what: String in ["one wrong byte", "always a wrong byte", "broken off once", "always broken off", "a wrong sum", "nothing there"]:
		var old := _game("game.exe", engine, things)
		var before := FileAccess.get_sha256(old)
		_release(NEW, new)
		var u := _updater(old)
		var fine := what in ["one wrong byte", "broken off once"]
		match what:
			"one wrong byte": spoil = 1
			"always a wrong byte": spoil = 999
			"broken off once": deaf = 1
			"always broken off": deaf = 999
			"a wrong sum": files["/latest/download/version.json"] = JSON.stringify({"version": NEW, "size": files["/download/v%s/%s" % [NEW, Updater.EXE]].size(), "sha256": "ab".repeat(32)}).to_utf8_buffer()
			"nothing there": files.erase("/download/v%s/%s" % [NEW, Updater.EXE])
		await u.check()
		await u.fetch()
		if fine:
			check(u.state == Updater.State.READY and _same(old, new), "%s: arrives all the same (%s)" % [what, u.why])
		else:
			check(u.state == Updater.State.FAILED and u.why != "", "%s: says that it did not work" % what)
			check(FileAccess.get_sha256(old) == before and _left("game.exe").is_empty(), "%s: the game is as it was, nothing beside it" % what)
			spoil = 0
			deaf = 0
			_release(NEW, new)
			await u.check()
			await u.fetch()
			check(u.state == Updater.State.READY and _same(old, new), "%s: trying again later works (%s)" % [what, u.why])
		u.free()
		_sweep("game.exe")
	# Changing one's mind halfway, twice, and then wanting it after all.
	var mine := _game("game.exe", engine, things)
	var was := FileAccess.get_sha256(mine)
	_release(NEW, new)
	var v := _updater(mine)
	await v.check()
	for frames: int in [2, 9]:
		v.fetch()
		for n in frames:
			await process_frame
		v.cancel()
		check(v.state == Updater.State.KNOWN, "it can be put off")
	await create_timer(0.5).timeout
	check(FileAccess.get_sha256(mine) == was and _left("game.exe").is_empty(), "put off, the game is as it was")
	await v.fetch()
	check(v.state == Updater.State.READY and _same(mine, new), "and it comes when it is wanted")
	v.free()
	_sweep("game.exe")
	# A folder it may not write to.
	check(not Updater.swap(folder.path_join("nowhere.exe"), new) and FileAccess.file_exists(new), "what cannot be replaced is left alone")


func _nothing() -> void:
	var old := _game("game.exe", _noise(1, 100000), {"a": _noise(2, 1000)})
	var u := _updater(old)
	_release("0.12.0", old)
	await u.check()
	check(u.state == Updater.State.IDLE and u.newer == "", "an older release is not an update")
	files.clear()
	await u.check()
	check(u.state == Updater.State.IDLE, "no release yet: nothing happens")
	files["/latest/download/version.json"] = _noise(3, 9000)
	await u.check()
	check(u.state == Updater.State.IDLE, "nonsense: nothing happens")
	silent = true
	var from := Time.get_ticks_msec()
	await u.check()
	check(u.state == Updater.State.IDLE and Time.get_ticks_msec() - from < 4000, "a server that says nothing is not waited for")
	silent = false
	server.stop()
	await u.check()
	check(u.state == Updater.State.IDLE, "no connection: the game plays as it is")
	u.free()
