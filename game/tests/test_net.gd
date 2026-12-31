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


## Compares a client with the host at the same frame.
func agrees(c: ClientSession) -> bool:
	for k in 240:
		if c.frame >= host.frame:
			break
		line.now += 1.0 / 60.0
		line.deliver()
		host._send_frames(host.slots[c.slot])
		c.step(PlayerCommand.new(), func() -> void: _heal(c.sim))
	_heal(host.sim)
	return c.frame == host.frame and Snapshot.fingerprint(c.sim) == Snapshot.fingerprint(host.sim)


func _initialize() -> void:
	lobby()
	five_players()
	maps_and_unlocks()
	keys_arrive_once()
	drift_is_repaired()
	leaving_and_returning()
	strangers()
	codes_and_versions()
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
	c.set_hero(2, true)
	wait(0.5)
	check(host.slots[c.slot]["hero"] == 2 and host.slots[c.slot]["ready"] and line.clients[11].list[c.slot]["hero"] == 2, "everybody sees a change of class")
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
