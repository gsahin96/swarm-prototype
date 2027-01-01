extends SceneTree
## Five players over a bad line, without real sockets.
## godot --headless --path . --script res://tests/test_net.gd

var failed := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL  ", what)


## Delivers packets late, out of order, or not at all. Reliable ones always arrive, in order.
class BadLine:
	var now := 0.0
	var lag := 0.05
	var jitter := 0.02
	var loss := 0.03
	var rng := RandomNumberGenerator.new()
	var host: HostSession
	var clients := {}
	var queue: Array[Dictionary] = []
	var last_reliable := {}
	var bytes_down := 0

	func to_client(peer: int, b: PackedByteArray, reliable: bool) -> void:
		bytes_down += b.size() + 28
		_post(peer, b, reliable)

	func to_host(from: int, b: PackedByteArray, reliable: bool) -> void:
		_post(-from, b, reliable)

	func _post(way: int, b: PackedByteArray, reliable: bool) -> void:
		var at := now + lag + rng.randf() * jitter
		if rng.randf() < loss:
			if not reliable:
				return
			at += lag * 3.0
		if reliable:
			at = maxf(at, last_reliable.get(way, 0.0))
			last_reliable[way] = at
		queue.append({"at": at, "way": way, "b": b})

	func deliver() -> void:
		var due := queue.filter(func(m: Dictionary) -> bool: return m["at"] <= now)
		queue = queue.filter(func(m: Dictionary) -> bool: return m["at"] > now)
		due.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return a["at"] < c["at"])
		for m in due:
			if m["way"] < 0:
				host.receive(-m["way"], m["b"])
			elif clients.has(m["way"]):
				clients[m["way"]].receive(1, m["b"])


var line: BadLine
var host: HostSession
var bots := {}


func add_client(peer: int, called: String, hero: int, secret := 77, perks: Array[int] = []) -> ClientSession:
	var c := ClientSession.new()
	if not perks.is_empty():
		c.my_perks = perks
	c.my_name = called
	c.my_hero = hero
	c.send = func(_to: int, b: PackedByteArray, r: bool) -> void: line.to_host(peer, b, r)
	line.clients[peer] = c
	bots[peer] = Bot.new(peer, 2.0)
	c.hello(secret)
	return c


func room(friends: int, lag := 0.05, jitter := 0.02, loss := 0.03) -> void:
	line = BadLine.new()
	line.rng.seed = 5
	line.lag = lag
	line.jitter = jitter
	line.loss = loss
	host = HostSession.new("Ev", 0)
	host.secret = 77
	host.send = line.to_client
	host.clock = func() -> int: return int(line.now * 1000.0)
	line.host = host
	bots = {1: Bot.new(1, 2.0)}
	for i in friends:
		add_client(10 + i, "Arkadas", (i + 5) % Hero.COUNT)      # barbarian, necromancer, shaman, druid
	wait(1.0)


func wait(seconds: float) -> void:
	for k in int(seconds * 60.0):
		line.now += 1.0 / 60.0
		line.deliver()


func command(sim: RunSim, slot: int, bot: Bot) -> PlayerCommand:
	var c := bot.decide(sim, slot) if sim.phase == RunSim.Phase.PLAYING and sim.players[slot].alive else PlayerCommand.new()
	if sim.phase == RunSim.Phase.CHOOSING and not sim.players[slot].offers.is_empty():
		c.pick = 1 + sim.players[slot].picks % 3
	return c


## `tough` keeps everybody on their feet, on the host and all copies alike.
func play(seconds: float, tough := true) -> void:
	for k in int(seconds * 60.0):
		line.now += 1.0 / 60.0
		line.deliver()
		if tough:
			_heal(host.sim)
		host.step(command(host.sim, 0, bots[1]))
		for peer: int in line.clients:
			var c: ClientSession = line.clients[peer]
			if c.running:
				c.step(command(c.sim, c.slot, bots[peer]), func() -> void:
					if tough: _heal(c.sim))


func _heal(sim: RunSim) -> void:
	for p in sim.players:
		if p.alive:
			p.hp = p.max_hp


## Compares a client with the host at the same frame. They also have to see the same hour of the day.
func agrees(c: ClientSession) -> bool:
	for k in 240:
		if c.frame >= host.frame:
			break
		line.now += 1.0 / 60.0
		line.deliver()
		host._send_frames(host.slots[c.slot])
		c.step(PlayerCommand.new(), func() -> void: _heal(c.sim))
	_heal(host.sim)
	return c.frame == host.frame and Snapshot.fingerprint(c.sim) == Snapshot.fingerprint(host.sim) and Arena.hour_of(c.sim) == Arena.hour_of(host.sim)


func _initialize() -> void:
	# "-- part=2": only every third test, so that three of these can run side by side (tests/test_net.sh)
	var all: Array[Callable] = [five_players, room_outlives_the_run, leaving_and_returning, maps_and_unlocks, drift_is_repaired, keys_arrive_once,
			lobby, host_breaks_off, strangers, codes_and_versions, finding_rooms, beacons_meet]
	var part := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = int(a.trim_prefix("part="))
	for i in all.size():
		if part < 0 or i % 3 == part:
			all[i].call()
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


func lobby() -> void:
	room(4)
	check(host.slots.size() == 5, "five fit into a room")
	check(host.names() == ["Ev", "Arkadas", "Arkadas 2", "Arkadas 3", "Arkadas 4"], "equal names are told apart: %s" % [host.names()])
	var late := [""]
	add_client(30, "Alti", 0).refused.connect(func(why: String) -> void: late[0] = why)
	wait(1.0)
	check("dolu" in late[0], "the sixth is turned away")
	var c: ClientSession = line.clients[10]
	c.set_hero(2, Wire.Seat.READY)
	wait(0.5)
	check(host.slots[c.slot]["hero"] == 2 and host.slots[c.slot]["state"] == Wire.Seat.READY and line.clients[11].list[c.slot]["hero"] == 2, "everybody sees a change of class")
	var wrong := [""]
	line.clients.erase(30)
	add_client(31, "Yanlis", 0, 5).refused.connect(func(why: String) -> void: wrong[0] = why)
	wait(1.0)
	check("Kod" in wrong[0], "a wrong code is refused")


func five_players() -> void:
	room(4)
	host.start(1234)
	wait(0.3)
	line.bytes_down = 0
	play(75.0)
	var same := true
	for peer: int in line.clients:
		same = same and agrees(line.clients[peer])
	check(same, "after 75 s on a bad line all five computers have the same game")
	check(host.repairs == 0, "without a single repair")
	check(host.sim.players[0].level > 5 and host.sim.kills > 100, "and they really played (level %d, %d kills)" % [host.sim.players[0].level, host.sim.kills])
	var kbit := line.bytes_down * 8.0 / 75.0 / 1000.0
	print("      upload for the host with four friends: %.0f kbit/s, reserve %.1f frames" % [kbit, line.clients[10].reserve])
	check(kbit < 900.0, "the host needs little upload")


## The host picks place and difficulty; what everyone has unlocked travels along.
func maps_and_unlocks() -> void:
	room(1)
	add_client(20, "Usta", Hero.ROGUE, 77, Perks.pack([5], [&"golem", &"slot5"]))
	wait(1.0)
	host.map = Maps.KEEP
	host.level = 1
	host.start(99)
	wait(0.3)
	play(20.0)
	var c: ClientSession = line.clients[20]
	var p := c.sim.players[c.slot]
	check(c.sim.map == Maps.KEEP and c.sim.level == 1 and host.sim.map == Maps.KEEP, "all are in the place the host chose")
	check(&"bell" in p.locked and not &"golem" in p.locked and p.passive_slots == Arsenal.PASSIVE_SLOTS - 1, "with what they have unlocked themselves")
	check(agrees(c) and agrees(line.clients[10]) and host.repairs == 0, "and all still have the same game")


func keys_arrive_once() -> void:
	room(1, 0.08, 0.04, 0.15)
	host.start(5)
	wait(0.5)
	var c: ClientSession = line.clients[10]
	var casts := [0, 0]
	var silent := PlayerCommand.new()
	silent.auto_aim = false
	for k in 60 * 40:
		line.now += 1.0 / 60.0
		line.deliver()
		_heal(host.sim)
		var before := host.sim.players[1].skill_wait
		host.step(silent)
		if host.sim.players[1].skill_wait > before:
			casts[1] += 1
		var mine := PlayerCommand.new()
		mine.auto_aim = false
		if k % 600 == 100:                 # one short press every ten seconds
			mine.cast = true
			casts[0] += 1
		if c.sim.phase == RunSim.Phase.CHOOSING:
			mine.pick = 1
		if host.sim.phase == RunSim.Phase.CHOOSING:
			silent.pick = 1
		else:
			silent.pick = 0
		c.step(mine, func() -> void: _heal(c.sim))
	check(casts[0] == casts[1], "with 15 %% loss every key press counts exactly once (%d of %d)" % [casts[1], casts[0]])


func drift_is_repaired() -> void:
	room(2)
	host.start(9)
	wait(0.3)
	play(20.0)
	var c: ClientSession = line.clients[10]
	c.sim.horde.px[0] += 0.5
	c.sim.players[0].xp += 3
	play(6.0)
	check(host.repairs >= 1, "a computer that drifted off is noticed")
	check(agrees(c), "and gets the right game back")
	check(agrees(line.clients[11]), "the others are not disturbed")


func leaving_and_returning() -> void:
	room(2)
	host.start(21)
	wait(0.3)
	play(25.0)
	var seat: int = line.clients[11].slot
	var called: String = host.names()[seat]
	line.clients.erase(11)
	host.dropped(11)
	play(5.0)
	check(host.sim.players[seat].gone and host.sim.party() == 2, "someone who leaves no longer counts for the difficulty")
	check(agrees(line.clients[10]), "the rest play on together")
	var back := add_client(40, called, 0)
	wait(1.0)
	play(5.0)
	check(back.running and back.slot == seat and not host.sim.players[seat].gone, "coming back gives the old seat")
	play(25.0)
	check(host.sim.players[seat].alive, "and after a while the character gets up")
	check(agrees(back), "with the same game as everyone")


## Everybody falls, reads, shops and plays again: the room, the seats and the code stay the same.
func room_outlives_the_run() -> void:
	room(2)
	host.start(33)
	wait(0.3)
	play(15.0)
	var a: ClientSession = line.clients[10]
	var b: ClientSession = line.clients[11]
	# The friends are a few frames behind. They catch up first, or they would live through those without being healed.
	check(agrees(a) and agrees(b), "the first run is the same for all")
	_all_fall(45.0)
	check(host.sim.phase == RunSim.Phase.LOST and a.sim.phase == RunSim.Phase.LOST and b.sim.phase == RunSim.Phase.LOST, "everybody sees the end of the run")
	check(not host.running and host.slots.size() == 3 and host.slots.all(func(s: Dictionary) -> bool: return s["state"] == Wire.Seat.REPORT), "then the room is open again by itself, with the same people in it")
	check(not a.running and a.list.size() == 3, "and the friends know it")
	a.set_hero(Hero.PRIEST, Wire.Seat.SMITH)
	a.set_perks(Perks.pack([4, 2], [&"golem"]))
	wait(0.4)
	check(b.list[a.slot]["state"] == Wire.Seat.SMITH and b.list[a.slot]["hero"] == Hero.PRIEST, "who goes shopping is seen by the others")
	host.slots[0]["perks"] = Perks.pack([1], [])
	add_client(50, "Yeni", Hero.ROGUE)
	host.set_place(Maps.DESERT, 1)
	wait(0.6)
	check(host.slots.size() == 4 and line.clients[50].list.size() == 4, "a new friend walks in between two runs")
	check(a.map == Maps.DESERT and a.level == 1, "all see where the next one goes")
	host.start(34)
	wait(0.4)
	play(12.0)
	var p := host.sim.players
	var plain := PlayerState.new().might
	check(a.running and p[a.slot].hero == Hero.PRIEST and is_equal_approx(p[a.slot].might, plain + 0.12) and p[a.slot].max_hp > p[b.slot].max_hp - 60.0, "the next run is played with what was bought in between (%.2f)" % p[a.slot].might)
	check(is_equal_approx(p[0].might, plain + 0.03) and is_equal_approx(p[b.slot].might, plain), "by everybody for himself: %.2f, %.2f, %.2f" % [p[0].might, p[a.slot].might, p[b.slot].might])
	check([a, b, line.clients[50]].all(func(c: ClientSession) -> bool: return agrees(c)) and host.repairs == 0, "and all computers have the same game")
	# somebody who hears nothing of the end still gets it
	var deaf: ClientSession = b
	line.clients.erase(11)
	_all_fall(45.0)
	line.clients[11] = deaf
	wait(1.0)
	check(not host.running and host.slots.size() == 4, "one slow friend does not hold the room back")


## Without help nobody gets up; `_heal` is left out.
func _all_fall(seconds: float) -> void:
	for k in int(seconds * 60.0):
		line.now += 1.0 / 60.0
		line.deliver()
		if host.running:
			host.step(PlayerCommand.new())
			_drain(host.sim)
		for peer: int in line.clients:
			var c: ClientSession = line.clients[peer]
			if c.running:
				c.step(PlayerCommand.new(), func() -> void: _drain(c.sim))


## The same loss on every computer at the same step, so they stay alike.
func _drain(sim: RunSim) -> void:
	for p in sim.players:
		if sim.step % 60 == 0 and p.alive:
			p.hp = minf(p.hp, 0.01)
			p.regen = 0.0


func host_breaks_off() -> void:
	room(2)
	host.start(8)
	wait(0.3)
	play(5.0)
	host.back_to_lobby()
	wait(0.5)
	check(not host.running and line.clients.values().all(func(c: ClientSession) -> bool: return not c.running and c.list.size() == 3), "the host may end a run early and all are back in the lobby")
	host.start(9)
	wait(0.4)
	play(3.0)
	check(line.clients.values().all(func(c: ClientSession) -> bool: return c.running and agrees(c)), "from where the next one starts")


func finding_rooms() -> void:
	var info := {"port": 24680, "secret": 4711, "players": 3, "running": true, "seconds": 452.0, "map": 2, "level": 1}
	var b := Beacon.write_answer("Gökçe Şığ", info, Beacon.YOUR_SEAT)
	var back := Beacon.read_answer(b)
	check(back["name"] == "Gökçe Şığ" and back["port"] == 24680 and back["secret"] == 4711 and back["players"] == 3 and back["running"] and back["seconds"] == 452 and back["map"] == 2
			and back["same"] and back["version"] == Wire.version() and back["flags"] == Beacon.YOUR_SEAT, "a room describes itself: %s" % [back])
	check(b.size() <= Beacon.write_ask("x").size(), "an answer is never longer than the question")
	check(Beacon.read_ask(Beacon.write_ask("Ömer"))["name"] == "Ömer", "and who asks says his name")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for k in 3000:
		var junk := PackedByteArray()
		junk.resize([Beacon.ASK_BYTES, rng.randi() % 200][k % 2])
		for i in junk.size():
			junk[i] = rng.randi() & 0xFF
		if junk.size() >= 5 and k % 4 == 0:
			junk.encode_u32(0, Beacon.MAGIC)
			junk[4] = 1 + k % 2
		Beacon.read_ask(junk)
		Beacon.read_answer(junk)
	check(Wire.read_text("Çağrı 日本 🐉".to_utf8_buffer()) == "Çağrı 日本 🐉" and Wire.read_text(PackedByteArray([0xC3])) == "" and Wire.read_text(PackedByteArray([0x41, 0xFF, 0x42])) == ""
			and Wire.read_text(PackedByteArray([0xED, 0xA0, 0x80])) == "" and Wire.read_text(PackedByteArray([0xE0, 0x80, 0x80])) == "", "names in any script are read, broken bytes are not")
	check(Beacon.read_answer(PackedByteArray()).is_empty() and Beacon.read_ask(b).is_empty(), "nonsense is not taken for a room")
	check(Beacon.near("100.80.1.2") and Beacon.near("192.168.1.9") and Beacon.near("26.4.5.6") and not Beacon.near("85.100.1.1") and not Beacon.near("::1") and not Beacon.near("x"), "strangers from the internet get no answer")
	var said := '{"BackendState":"Running","Peer":{"a":{"Online":true,"TailscaleIPs":["100.90.1.1","fd7a::1"]},"b":{"Online":false,"TailscaleIPs":["100.90.1.2"]},"c":{"Online":true,"TailscaleIPs":["fd7a::2","100.90.1.3"]},"d":5,"e":{"Online":"yes"},"f":{"Online":true,"TailscaleIPs":[7,"85.1.1.1"]}}}'
	check(Beacon.peers_in(said) == PackedStringArray(["100.90.1.1", "100.90.1.3"]), "friends who are online in Tailscale are found: %s" % [Beacon.peers_in(said)])
	check(Beacon.peers_in("").is_empty() and Beacon.peers_in("[1,2]").is_empty() and Beacon.peers_in("{\"Peer\":null}").is_empty() and Beacon.peers_in("hata").is_empty(), "and nothing goes wrong without it")
	var where := Beacon.addresses(PackedStringArray(["192.168.1.20", "100.90.1.9", "26.1.2.3", "fe80::1", "127.0.0.1"]), PackedStringArray(["100.90.1.1"]), PackedStringArray(["100.90.1.1", "10.0.0.4"]))
	check(where == PackedStringArray(["127.0.0.1", "192.168.1.255", "26.255.255.255", "100.90.1.1", "10.0.0.4"]), "it asks at home, in the VPN and at friends: %s" % [where])


## Two games on this computer, with real sockets.
func beacons_meet() -> void:
	var home := Beacon.new()
	var guest := Beacon.new()
	for b: Beacon in [home, guest]:
		b.only_here = true
	home.my_name = "Ev"
	guest.my_name = "Misafir"
	guest.seeking = true
	home.show_room({"port": 24680, "secret": 99, "players": 1, "running": false, "seconds": 0, "map": 0, "level": 0, "names": ["Ev"], "seats": []})
	var called := [""]
	guest.invited.connect(func(r: Dictionary) -> void: called[0] = r["name"])
	var meet := func(seconds: float) -> void:
		for k in int(seconds * 20.0):
			for b: Beacon in [home, guest]:
				b._process(0.05)
			OS.delay_msec(2)
	meet.call(4.0)
	var found := guest.rooms.filter(func(r: Dictionary) -> bool: return r["secret"] == 99)
	check(found.size() == 1 and found[0]["name"] == "Ev" and found[0]["ip"] == "127.0.0.1", "a friend's open room shows up by itself")
	check(home.visitors.any(func(v: Dictionary) -> bool: return v["name"] == "Misafir"), "and the host sees who is around")
	check(called[0] == "", "nobody is called without being asked")
	home.call_in(home.visitors.filter(func(v: Dictionary) -> bool: return v["name"] == "Misafir")[0])
	meet.call(4.0)
	check(called[0] == "Ev", "an invitation reaches him")
	home.room["seats"] = ["Misafir"]
	home.room["running"] = true
	meet.call(4.0)
	found = guest.rooms.filter(func(r: Dictionary) -> bool: return r["secret"] == 99)
	check(found[0]["running"] and found[0]["flags"] & Beacon.YOUR_SEAT, "a kept seat is offered again")
	home.hide_room()
	meet.call(8.0)
	check(guest.rooms.filter(func(r: Dictionary) -> bool: return r["secret"] == 99).is_empty(), "a closed room disappears")
	home.free()
	guest.free()


func strangers() -> void:
	room(1)
	host.start(3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for k in 3000:
		var b := PackedByteArray()
		for i in rng.randi() % 40:
			b.append(rng.randi() & 0xFF)
		if not b.is_empty() and k % 2 == 0:
			b[0] = [Wire.HELLO, Wire.INPUT, Wire.CHECK, Wire.HERO][k % 4]
		host.receive([10, 99][k % 2], b)
	play(3.0)
	check(host.running and host.slots.size() == 2, "nonsense from outside does no harm")


func codes_and_versions() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var right := true
	for k in 400:
		var ip := "%d.%d.%d.%d" % [rng.randi() & 255, rng.randi() & 255, rng.randi() & 255, rng.randi() & 255]
		var port := rng.randi() & 0xFFFF
		var secret := rng.randi() & 0xFFFF
		var back := Link.read_code(" " + Link.make_code(ip, port, secret).to_lower() + " ")
		right = right and back.get("ip") == ip and back.get("port") == port and back.get("secret") == secret
	check(right, "room codes survive being typed in small letters with spaces")
	check(Link.read_code("ABCD-EFGH") == {} and Link.read_code("çok gizli kod!") == {}, "other text is not taken for a code")
	check(Link.is_private("100.72.1.1") and Link.is_private("192.168.1.5") and not Link.is_private("85.100.1.1"), "shared addresses are recognised")
	room(0)
	var why := [""]
	var old := add_client(50, "Eski", 0)
	old.refused.connect(func(w: String) -> void: why[0] = w)
	line.queue.clear()
	var b := PackedByteArray([Wire.HELLO, 0, 0, 0, 0, 0])
	b.encode_u16(1, Wire.protocol() ^ 1)
	b.encode_u16(3, 77)
	host.receive(50, b)
	wait(0.5)
	check("Sürüm" in why[0] and host.slots.size() == 1, "another version is refused with a reason")
