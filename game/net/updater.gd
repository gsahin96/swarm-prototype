class_name Updater
extends Node
## Keeps the game up to date by itself. Asks the project's page on GitHub for the newest release, fetches the pieces of it
## that are not here yet (see Pieces), checks the sum of the whole file and puts it in the place of the running exe.
## A release has three files: the exe, version.json and pieces.bin (tools/make_release.gd). Nothing else is ever run or
## written, the address is fixed, and without a connection the game simply plays as it is.

signal found                        ## there is a newer version
signal finished                     ## it lies in place: start again

enum State { IDLE, ASKING, KNOWN, LOADING, READY, FAILED }

const HOME := "https://github.com/gsahin96/swarm-prototype/releases"
const EXE := "SwarmPrototype.exe"
const MOST := 1 << 30               ## no game is bigger than this
const TRIES := 3

var home := HOME                    ## tests have their own
var mine := Wire.version()
var target := OS.get_executable_path()
var state := State.IDLE
var newer := ""                     ## the version that waits
var size := 0
var sum := ""
var step := ""                      ## what it is doing, to be read
var why := ""                       ## it did not work
var got := 0                        ## bytes fetched
var need := 0                       ## of so many
var patience := 20.0                ## seconds without a single byte
var asked := -1.0e9                 ## when it last looked, in seconds
var _turn := 0                      ## goes up when somebody changes their mind


## Only the finished game replaces itself, never the editor; bots and tests only when told to.
static func wanted(args: Dictionary) -> bool:
	return "update" in args or (OS.has_feature("template") and OS.get_name() == "Windows" and not "bot" in args)


## Looks for a newer version, unless it did so in the last `pause` seconds.
func check(pause := 0.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not state in [State.IDLE, State.KNOWN, State.FAILED] or now - asked < pause:
		return
	asked = now
	var before := state
	state = State.ASKING
	var turn := _turn
	var b := await _get_file("%s/latest/download/version.json" % home, 4096)
	if turn != _turn:
		return
	state = before
	var told := read_version(b)
	if told.is_empty() or not is_newer(told["version"], mine):
		return
	newer = told["version"]
	size = told["size"]
	sum = told["sha256"]
	state = State.KNOWN
	found.emit()


## What version.json says, or nothing if it is not what it should be.
static func read_version(b: PackedByteArray) -> Dictionary:
	var json := JSON.new()
	if b.is_empty() or json.parse(b.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	var version: Variant = d.get("version")
	var long: Variant = d.get("size")
	var hash: Variant = d.get("sha256")
	if not version is String or not hash is String or not (long is float or long is int):
		return {}
	if _numbers(version).is_empty() or long < 1024 or long > MOST or (hash as String).length() != 64 or not (hash as String).is_valid_hex_number():
		return {}
	return {"version": version, "size": int(long), "sha256": (hash as String).to_lower()}


## "0.13.1" -> [0, 13, 1]; nothing for anything else, since it becomes part of an address.
static func _numbers(version: String) -> Array[int]:
	var out: Array[int] = []
	var parts := version.split(".")
	if parts.size() != 3 or version.length() > 12:
		return out
	for p in parts:
		for c in p:
			if not c in "0123456789":
				return [] as Array[int]
		if p == "":
			return [] as Array[int]
		out.append(int(p))
	return out


static func is_newer(a: String, than: String) -> bool:
	var x := _numbers(a)
	var y := _numbers(than)
	if x.is_empty() or y.is_empty():
		return false
	for i in 3:
		if x[i] != y[i]:
			return x[i] > y[i]
	return false


## Brings the newer version. Ends with `finished`, or in FAILED with the reason in `why`; the running game stays as it is.
func fetch() -> void:
	if not state in [State.KNOWN, State.FAILED, State.ASKING] or newer == "":
		return
	_turn += 1
	var turn := _turn
	state = State.LOADING
	why = ""
	got = 0
	need = 0
	var fresh := "%s.%d.%d.new" % [target, OS.get_process_id(), turn]
	var said := await _bring(fresh, turn)
	if turn != _turn:
		DirAccess.remove_absolute(fresh)
		return
	if said == "":
		step = "Yerine konuyor"
		for n in 10:                            # a virus scanner may still be reading it
			if swap(target, fresh):
				state = State.READY
				finished.emit()
				return
			await get_tree().create_timer(0.3).timeout
		said = "Yeni sürüm indi ama oyunun klasörüne yazılamadı."
	DirAccess.remove_absolute(fresh)
	why = said
	state = State.FAILED


## Never mind: play on with what is here.
func cancel() -> void:
	if state == State.LOADING:
		_turn += 1
		state = State.KNOWN


## Returns what went wrong, or nothing.
func _bring(fresh: String, turn: int) -> String:
	var at := "%s/download/v%s" % [home, newer]
	step = "Eldeki dosyalara bakılıyor"
	var list := Pieces.from_bytes(await _get_file(at + "/pieces.bin", 1 << 22), size)
	if turn != _turn:
		return ""
	for whole: bool in [false, true]:          # once more from nothing, should the pieces not fit together
		var plan := {"copy": [], "fetch": Pieces.parts([[0, size]] as Array[Array])}
		if not whole:
			if list.is_empty():
				continue
			plan = await _aside(func() -> Dictionary: return Pieces.plan(list, Pieces.of(target)))
		step = "Eldeki dosyalara bakılıyor"
		if turn != _turn:
			return ""
		if not await _aside(Pieces.begin.bind(fresh, size, target, plan["copy"])):
			return "Oyunun klasörüne yazılamıyor ya da disk dolu."
		step = "İndiriliyor"
		got = 0
		need = 0
		for part: Array in plan["fetch"]:
			need += part[1]
		for part: Array in plan["fetch"]:
			var b := PackedByteArray()
			for n in TRIES:
				b = await _get_file("%s/%s" % [at, EXE], part[1], part[0])
				if turn != _turn:
					return ""
				if b.size() == part[1]:
					break
				await get_tree().create_timer(1.0).timeout
			if b.size() != part[1]:
				return "İndirme yarıda kaldı. İnternet bağlantını denetle."
			var f := FileAccess.open(fresh, FileAccess.READ_WRITE)
			if f == null:
				return "Oyunun klasörüne yazılamıyor ya da disk dolu."
			f.seek(part[0])
			var stored := f.store_buffer(b)
			f.close()
			if not stored:
				return "Oyunun klasörüne yazılamıyor ya da disk dolu."
			got += b.size()
		step = "Denetleniyor"
		var is_sum: String = await _aside(func() -> String: return FileAccess.get_sha256(fresh))
		if is_sum == sum:
			return ""
	return "İndirilen dosya bozuk çıktı, kullanılmadı."


var _loading: HTTPRequest


## A whole file, at most `most` bytes; or, with `from`, exactly `most` bytes of it. Empty if that does not work.
func _get_file(url: String, most: int, from := -1) -> PackedByteArray:
	var turn := _turn
	var ask := HTTPRequest.new()
	ask.use_threads = false         # with threads, a server that takes the question and then says nothing stops the whole game
	ask.accept_gzip = false
	ask.body_size_limit = most
	ask.download_chunk_size = 1 << 20
	add_child(ask)
	var answer := []
	ask.request_completed.connect(func(result: int, code: int, _head: PackedStringArray, body: PackedByteArray) -> void:
		answer.assign([result, code, body]))
	var head := PackedStringArray() if from < 0 else PackedStringArray(["Range: bytes=%d-%d" % [from, from + most - 1]])
	_loading = ask
	if ask.request(url, head) == OK:
		var last := 0
		var moved := Time.get_ticks_msec()
		while answer.is_empty() and turn == _turn and Time.get_ticks_msec() - moved < patience * 1000.0:
			await get_tree().process_frame
			if ask.get_downloaded_bytes() != last:
				last = ask.get_downloaded_bytes()
				moved = Time.get_ticks_msec()
		if answer.is_empty():
			ask.cancel_request()
	_loading = null
	ask.queue_free()
	if answer.is_empty() or answer[0] != HTTPRequest.RESULT_SUCCESS or answer[1] != (200 if from < 0 else 206):
		return PackedByteArray()
	return answer[2]


## Bytes so far, with those of the part that is on its way.
func here() -> int:
	return mini(got + (maxi(_loading.get_downloaded_bytes(), 0) if _loading and step == "İndiriliyor" else 0), need)


## Does long work beside the game, so the picture does not freeze.
func _aside(work: Callable) -> Variant:
	var t := Thread.new()
	t.start(work)
	while t.is_alive():
		await get_tree().process_frame
	return t.wait_to_finish()


## Puts `fresh` in the place of `exe`. Windows lets a running program be renamed, though not overwritten. If anything goes
## wrong the old one is back in its place.
static func swap(exe: String, fresh: String) -> bool:
	var old := exe + ".old"
	for n in 20:
		if not FileAccess.file_exists(old) or DirAccess.remove_absolute(old) == OK:
			break
		old = "%s.%d.old" % [exe, n]           # somebody is still playing the one before
	if DirAccess.rename_absolute(exe, old) != OK:
		return false
	if DirAccess.rename_absolute(fresh, exe) != OK:
		DirAccess.rename_absolute(old, exe)
		return false
	return true


## Clears away what an update left behind. The one before may still be closing, so it is tried for a while.
func tidy() -> void:
	for n in 15:
		var left := false
		var called := target.get_file()
		for name in DirAccess.get_files_at(target.get_base_dir()):
			var path := target.get_base_dir().path_join(name)
			if name.begins_with(called + ".") and (name.ends_with(".old") or (name.ends_with(".new") and
					Time.get_unix_time_from_system() - FileAccess.get_modified_time(path) > 600.0)):    # a fresh one may be somebody's who updates right now
				left = DirAccess.remove_absolute(path) != OK or left
		if not left:
			return
		await get_tree().create_timer(2.0).timeout


## Starts the game again as it was started, now the new one. `updated` keeps a wrong release from doing this for ever.
func start_again() -> bool:
	var own := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("updated"))
	var engine := OS.get_cmdline_args()
	if DisplayServer.get_name() == "headless" and not "--headless" in engine:      # Godot does not hand that one on
		engine.append("--headless")
	return OS.create_process(target, engine + PackedStringArray(["--", "updated=" + newer] + own)) > 0
