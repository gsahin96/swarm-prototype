class_name ClientSession
extends RefCounted
## A friend in somebody else's room: sends keys, receives the ordered list and plays it.

signal roster_changed
signal started
signal refused(why: String)
signal lobby
signal repaired

const HOST := 1
const CALM := 2                     ## frames kept in reserve on a good connection
const NERVOUS := 9

var send: Callable
var my_name := ""
var my_hero := 0
var my_perks: Array[int] = []
var state := Wire.Seat.CHOOSING
var slot := 0
var list: Array = []                ## roster in the lobby
var map := 0                        ## where the host wants to go next
var level := 0
var names: Array = []
var sim: RunSim
var running := false
var sent_away := false              ## the host has said why; no use in trying again
var frame := 0
var inbox := {}                     ## frame number -> line
var reserve := float(CALM)          ## how many frames we like to have waiting
var starved := 0                    ## ticks in a row without anything to play
var seq := 0
var casts := 0
var ults := 0
## Keys already pressed but not yet back from the host: [seq, move].
var unseen: Array[Array] = []
var delay_ms := 0.0
var _sent_at := {}


func hello(secret: int) -> void:
	var b := PackedByteArray([Wire.HELLO, 0, 0, 0, 0, my_hero])
	b.encode_u16(1, Wire.protocol())
	b.encode_u16(3, secret)
	b.append_array(PackedByteArray(Perks.clean(my_perks)))
	b.append_array(my_name.to_utf8_buffer())
	send.call(HOST, b, true)


func set_hero(hero: int, what: int) -> void:
	my_hero = hero
	state = what
	send.call(HOST, PackedByteArray([Wire.HERO, hero, what]), true)


## After shopping: the next run is played with these.
func set_perks(perks: Array[int]) -> void:
	my_perks = perks
	var b := PackedByteArray([Wire.PERKS])
	b.append_array(PackedByteArray(Perks.clean(perks)))
	send.call(HOST, b, true)


func over() -> bool:
	return sim != null and (sim.phase == RunSim.Phase.LOST or sim.phase == RunSim.Phase.WON)


func receive(_peer: int, b: PackedByteArray) -> void:
	if b.is_empty():
		return
	match b[0]:
		Wire.REFUSED:
			sent_away = true
			refused.emit(str(Wire.unpack(b)))
		Wire.ROSTER:
			var r: Dictionary = Wire.unpack(b)
			slot = r["you"]
			list = r["list"]
			map = r["map"]
			level = r["level"]
			my_name = list[slot]["name"]
			state = list[slot]["state"]
			running = false              # the room only talks like this between runs
			roster_changed.emit()
		Wire.START:
			_start(Wire.unpack(b))
		Wire.LOBBY:
			running = false
			state = Wire.Seat.CHOOSING
			lobby.emit()
		Wire.FRAMES:
			if running:
				_frames(b)
		Wire.STATE:
			if running:
				var s: Dictionary = Wire.unpack(b)
				if int(s["frame"]) >= frame and Snapshot.load_into(sim, s["run"]):
					frame = s["frame"]
					for old: int in inbox.keys():
						if old < frame:
							inbox.erase(old)
					repaired.emit()


func _start(info: Dictionary) -> void:
	slot = info["slot"]
	names = info["names"]
	var heroes: Array[int] = []
	heroes.assign(info["heroes"])
	my_hero = heroes[slot]
	sim = RunSim.new(info["seed"], heroes, info["perks"], info["level"], info["map"])
	frame = 0
	inbox.clear()
	unseen.clear()
	_sent_at.clear()
	starved = 0
	reserve = CALM
	running = true
	started.emit()


func _frames(b: PackedByteArray) -> void:
	var amount := b[1]
	var players := b[2]
	var from := b.decode_u32(3)
	var wide := players * Wire.COMMAND_BYTES
	if players != sim.players.size() or b.size() != 7 + amount * wide:
		return
	for k in amount:
		if from + k >= frame:
			inbox[from + k] = b.slice(7 + k * wide, 7 + (k + 1) * wide)


## Call once per 1/60 s. Plays 0, 1 or more ticks and calls `played` after each.
func step(mine: PlayerCommand, played: Callable) -> void:
	_send_input(mine)
	if over():
		return
	var waiting := 0
	while waiting < 90 and inbox.has(frame + waiting):
		waiting += 1
	if waiting == 0:
		starved += 1
		if starved == 1:
			reserve = minf(reserve + 1.0, NERVOUS)      # the line is shaky: keep more in hand
		return
	starved = 0
	reserve = maxf(reserve - 0.002, CALM)
	var ticks := 1
	if waiting > 40:
		ticks = 6
	elif waiting > reserve + 6.0:
		ticks = 2
	elif waiting > reserve + 1.0 and seq % 6 == 0:
		ticks = 2                                        # drift back slowly, nobody notices
	elif waiting < reserve - 1.0 and seq % 8 == 0:
		ticks = 0
	for k in mini(ticks, waiting):
		var line: PackedByteArray = inbox[frame]
		inbox.erase(frame)
		sim.tick(HostSession.read_line(line, sim.players.size()))
		frame += 1
		_seen(Wire.seq_of(line, slot * Wire.COMMAND_BYTES))
		if frame % HostSession.CHECK_EVERY == 0:
			var c := PackedByteArray([Wire.CHECK])
			c.resize(13)
			c.encode_u32(1, frame)
			c.encode_s64(5, Snapshot.fingerprint(sim))
			send.call(HOST, c, true)
		played.call()


func _send_input(mine: PlayerCommand) -> void:
	seq = (seq + 1) & 0xFFFF
	if mine.cast:
		casts = (casts + 1) & 0xFF
	if mine.ultimate:
		ults = (ults + 1) & 0xFF
	var plain := PlayerCommand.new()
	plain.move = mine.move
	plain.aim = mine.aim
	plain.auto_aim = mine.auto_aim
	var b := PackedByteArray([Wire.INPUT, 0, 0, 0, 0])
	b.encode_u32(1, frame)
	b.append_array(Wire.put_command(plain, seq))
	b.append_array(PackedByteArray([casts, ults, mine.pick, 0, 0, 0]))
	b.encode_u16(5 + Wire.COMMAND_BYTES + 3, sim.players[slot].picks)
	send.call(HOST, b, false)
	unseen.append([seq, mine.move.limit_length(1.0)])
	_sent_at[seq] = Time.get_ticks_msec()
	if unseen.size() > 90:
		unseen.pop_front()


## Forgets keys the host has worked in, and measures how long that took.
func _seen(upto: int) -> void:
	while not unseen.is_empty() and ((upto - int(unseen[0][0])) & 0xFFFF) < 0x8000:
		unseen.pop_front()
	if _sent_at.has(upto):
		delay_ms = lerpf(delay_ms, Time.get_ticks_msec() - int(_sent_at[upto]), 0.1)
	if _sent_at.size() > 200:
		_sent_at.clear()


## Where my own character will be once the host has seen all my keys. Drawing it there hides the delay.
func lead() -> Vector2:
	var p := sim.players[slot]
	if not p.alive or p.dash_left > 0.0 or sim.phase != RunSim.Phase.PLAYING:
		return Vector2.ZERO
	var ahead := Vector2.ZERO
	for u in unseen:
		ahead += (u[1] as Vector2) * Hero.of(p.hero).run_speed(p) * RunSim.TICK
	return sim.horde.terrain.keep(p.pos + ahead, PlayerState.RADIUS) - p.pos
