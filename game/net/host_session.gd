class_name HostSession
extends RefCounted
## The player who opened the room. Puts everybody's keys in order, one frame per tick, and sends
## that list around; every computer then plays the same run. Late keys never hold the others up.

signal roster_changed
signal repaired(slot: int)

const HISTORY := 1200               ## frames kept for slow or returning players, 20 s
const PER_PACKET := 24
const CHECK_EVERY := 60
const SILENT_MS := 600              ## after this a player stops running on the last known keys

var send: Callable                  ## (peer: int, bytes: PackedByteArray, reliable: bool)
var clock: Callable = Time.get_ticks_msec
var secret := 0
## Slot 0 is the host. {peer, name, hero, ready, away} + what was last heard from them.
var slots: Array[Dictionary] = []
var sim: RunSim
var running := false
var seed_value := 0
var level := 0                      ## Difficulty of the next run
var map := 0                        ## and where it happens
var frame := 0                      ## frames played so far
var first_kept := 0
var history: Array[PackedByteArray] = []
var prints := {}                    ## frame -> fingerprint
var repairs := 0


func _init(my_name: String, my_hero: int) -> void:
	slots.append(_new_slot(1, my_name, my_hero))


func _new_slot(peer: int, called: String, hero: int) -> Dictionary:
	return {"peer": peer, "name": Wire.clean_name(called), "hero": clampi(hero, 0, Hero.COUNT - 1), "ready": false, "away": false, "perks": [],
			"command": PlayerCommand.new(), "seq": 0, "casts": 0, "ults": 0, "press_cast": false, "press_ult": false,
			"pick": 0, "pick_tag": -1, "acked": 0, "heard": 0, "repair_after": 0}


func set_hero(hero: int) -> void:
	slots[0]["hero"] = clampi(hero, 0, Hero.COUNT - 1)
	_send_roster()


func names() -> Array:
	return slots.map(func(s: Dictionary) -> String: return s["name"])


func start(seed_number: int) -> void:
	# Whoever left the room meanwhile gives up the seat.
	slots = slots.filter(func(s: Dictionary) -> bool: return not s["away"])
	seed_value = seed_number
	var heroes: Array[int] = []
	for s in slots:
		heroes.append(s["hero"])
		s["acked"] = 0
		s["press_cast"] = false
		s["press_ult"] = false
		s["pick"] = 0
		s["command"] = PlayerCommand.new()
	sim = RunSim.new(seed_value, heroes, _perks(), level, map)
	running = true
	frame = 0
	first_kept = 0
	history.clear()
	prints.clear()
	for i in range(1, slots.size()):
		send.call(slots[i]["peer"], Wire.pack(Wire.START, _start_info(i)), true)
	roster_changed.emit()


func _perks() -> Array:
	return slots.map(func(s: Dictionary) -> Array: return Perks.clean(s["perks"]))


func _start_info(slot: int) -> Dictionary:
	return {"seed": seed_value, "level": level, "map": map, "perks": _perks(), "slot": slot, "names": names(), "heroes": slots.map(func(s: Dictionary) -> int: return s["hero"])}


func back_to_lobby() -> void:
	running = false
	slots = slots.filter(func(s: Dictionary) -> bool: return not s["away"])
	for i in range(1, slots.size()):
		slots[i]["ready"] = false
		send.call(slots[i]["peer"], PackedByteArray([Wire.LOBBY]), true)
	_send_roster()


## One tick of the game.
func step(mine: PlayerCommand) -> void:
	var line := PackedByteArray()
	var now: int = clock.call()
	for i in slots.size():
		line.append_array(Wire.put_command(mine, 0) if i == 0 else _command_of(i, now))
	history.append(line)
	if history.size() > HISTORY:
		history.pop_front()
		first_kept += 1
	sim.tick(read_line(line, slots.size()))
	frame += 1
	if frame % CHECK_EVERY == 0:
		prints[frame] = Snapshot.fingerprint(sim)
		prints.erase(frame - CHECK_EVERY * 12)
	if frame % 2 == 0:
		for i in range(1, slots.size()):
			if not slots[i]["away"]:
				_send_frames(slots[i])


static func read_line(line: PackedByteArray, players: int) -> Array[PlayerCommand]:
	var out: Array[PlayerCommand] = []
	for i in players:
		out.append(Wire.get_command(line, i * Wire.COMMAND_BYTES))
	return out


func _command_of(i: int, now: int) -> PackedByteArray:
	var s := slots[i]
	var c := PlayerCommand.new()
	if s["away"]:
		c.gone = true
		return Wire.put_command(c, 0)
	var last: PlayerCommand = s["command"]
	c.move = last.move if now - int(s["heard"]) < SILENT_MS else Vector2.ZERO
	c.aim = last.aim
	c.auto_aim = last.auto_aim
	c.cast = last.cast or s["press_cast"]
	c.ultimate = last.ultimate or s["press_ult"]
	if sim.phase != RunSim.Phase.CHOOSING:      # a press that arrives while cards are open waits for the game to go on
		s["press_cast"] = false
		s["press_ult"] = false
	# A pick belongs to one particular choice; an old one must not decide the next.
	if int(s["pick_tag"]) == sim.players[i].picks:
		c.pick = s["pick"]
	return Wire.put_command(c, s["seq"])


func _send_frames(s: Dictionary) -> void:
	var from: int = s["acked"]
	if from < first_kept:
		if clock.call() > int(s["repair_after"]):
			_send_state(s)
		return
	# A few packets at most; the rest follows as soon as these are confirmed.
	for packet in 4:
		var amount := mini(frame - from, PER_PACKET)
		if amount <= 0:
			return
		var b := PackedByteArray([Wire.FRAMES, amount, slots.size(), 0, 0, 0, 0])
		b.encode_u32(3, from)
		for k in amount:
			b.append_array(history[from - first_kept + k])
		send.call(s["peer"], b, false)
		from += amount


func _send_state(s: Dictionary) -> void:
	s["repair_after"] = clock.call() + 3000
	s["acked"] = frame
	send.call(s["peer"], Wire.pack(Wire.STATE, {"frame": frame, "run": Snapshot.save(sim)}), true)


func receive(peer: int, b: PackedByteArray) -> void:
	if b.is_empty():
		return
	if b[0] == Wire.HELLO:
		_hello(peer, b)
		return
	var i := slots.find_custom(func(s: Dictionary) -> bool: return s["peer"] == peer and not s["away"])
	if i <= 0:
		return
	var s := slots[i]
	match b[0]:
		Wire.HERO:
			if b.size() == 3 and not running:
				s["hero"] = clampi(b[1], 0, Hero.COUNT - 1)
				s["ready"] = b[2] == 1
				_send_roster()
		Wire.INPUT:
			if b.size() == 5 + Wire.COMMAND_BYTES + 6 and running:
				_input(s, b)
		Wire.CHECK:
			if b.size() == 13 and running:
				var at := b.decode_u32(1)
				if prints.has(at) and prints[at] != b.decode_s64(5) and clock.call() > int(s["repair_after"]):
					repairs += 1
					_send_state(s)
					repaired.emit(i)


func _input(s: Dictionary, b: PackedByteArray) -> void:
	var at := 5 + Wire.COMMAND_BYTES
	s["acked"] = clampi(maxi(b.decode_u32(1), s["acked"]), 0, frame)
	var seq := Wire.seq_of(b, 5)
	var newer := (seq - int(s["seq"])) & 0xFFFF
	if newer == 0 or newer > 0x8000:
		return                       # overtaken by a later packet
	s["seq"] = seq
	s["command"] = Wire.get_command(b, 5)
	s["heard"] = clock.call()
	if b[at] != s["casts"]:
		s["casts"] = b[at]
		s["press_cast"] = true
	if b[at + 1] != s["ults"]:
		s["ults"] = b[at + 1]
		s["press_ult"] = true
	s["pick"] = b[at + 2] & 7
	s["pick_tag"] = b.decode_u16(at + 3)


func _hello(peer: int, b: PackedByteArray) -> void:
	if b.size() < 6 or b.decode_u16(1) != Wire.protocol():
		_refuse(peer, "Sürümler farklı. Bu odanın sürümü: %s" % Wire.version())
		return
	if b.decode_u16(3) != secret:
		_refuse(peer, "Kod bu odaya ait değil.")
		return
	var from := 6 + Perks.size()
	if b.size() < from or b.size() > from + Wire.NAME_MAX * 4:
		return
	var called := Wire.clean_name(b.slice(from).get_string_from_utf8())
	if running:
		# Someone who lost the connection takes the old seat again.
		for i in range(1, slots.size()):
			if slots[i]["away"] and slots[i]["name"] == called:
				slots[i]["peer"] = peer
				slots[i]["away"] = false
				slots[i]["seq"] = 0
				slots[i]["casts"] = 0
				slots[i]["ults"] = 0
				slots[i]["heard"] = clock.call()
				send.call(peer, Wire.pack(Wire.START, _start_info(i)), true)
				_send_state(slots[i])
				roster_changed.emit()
				return
		_refuse(peer, "Oyun başladı. Bu tur bitince katılabilirsin.")
		return
	if slots.size() >= Party.MAX_PLAYERS:
		_refuse(peer, "Oda dolu.")
		return
	var taken := names()
	var base := called
	var n := 2
	while called in taken:
		called = "%s %d" % [base.left(Wire.NAME_MAX - 2), n]
		n += 1
	slots.append(_new_slot(peer, called, b[5]))
	slots[-1]["perks"] = Perks.clean(Array(b.slice(6, from)))
	_send_roster()


func _refuse(peer: int, why: String) -> void:
	send.call(peer, Wire.pack(Wire.REFUSED, why), true)


## Tells everybody that the room is gone, so nobody waits in vain.
func say_goodbye() -> void:
	for i in range(1, slots.size()):
		if not slots[i]["away"]:
			_refuse(slots[i]["peer"], "Oda sahibi odayı kapattı.")


func dropped(peer: int) -> void:
	for i in range(1, slots.size()):
		if slots[i]["peer"] == peer and not slots[i]["away"]:
			if running:
				slots[i]["away"] = true
				slots[i]["peer"] = -1
				roster_changed.emit()
			else:
				slots.remove_at(i)
				_send_roster()
			return


func roster() -> Array:
	return slots.map(func(s: Dictionary) -> Dictionary: return {"name": s["name"], "hero": s["hero"], "ready": s["ready"]})


func _send_roster() -> void:
	for i in range(1, slots.size()):
		if not slots[i]["away"]:
			send.call(slots[i]["peer"], Wire.pack(Wire.ROSTER, {"you": i, "list": roster()}), true)
	roster_changed.emit()
