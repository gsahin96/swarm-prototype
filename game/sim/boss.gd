class_name Boss
extends RefCounted
## The king of a map. His body is an ordinary horde entry, so missiles, meteors and ice just work.
## This class only decides his special moves. Every one is shown on the ground before it lands.
## kind = Maps id: the Bone King, the Sand Colossus, the Winter Lich, the Dragon Lord.

enum Move { SLAM, SPIKES, SHARDS, SUMMON, BURROW, QUAKE, SPIT, CROSS, BLINK, TOMBS, BREATH, METEORS, CHARGE }

const MOVES := [[Move.SLAM, Move.SPIKES, Move.SHARDS, Move.SUMMON], [Move.BURROW, Move.QUAKE, Move.SPIT, Move.SUMMON],
		[Move.CROSS, Move.BLINK, Move.TOMBS, Move.SUMMON], [Move.BREATH, Move.METEORS, Move.CHARGE, Move.SUMMON]]
## Who comes when he calls: two kinds, the second one every third time.
const HELPERS := [[EnemyTypes.GRUNT, EnemyTypes.RUNNER], [EnemyTypes.RUNNER, EnemyTypes.BRUTE], [EnemyTypes.GRUNT, EnemyTypes.CASTER], [EnemyTypes.GRUNT, EnemyTypes.BOMBER]]
const TOUGHER: Array[float] = [1.0, 1.08, 1.15, 1.3]

const INDEX := EnemyTypes.BOSS * Horde.SEG      ## there is only ever one
const HEALTH := 200000.0
const FURY_BELOW := 0.5                         ## share of health where the second phase starts
const ENRAGE_AFTER := 140.0
const DOOM_AFTER := 75.0                        ## once enraged, this long until nobody survives
const DOOM_WARNING := 15.0
const SLAM_RADIUS := 4.2
const SLAM_WARNING := 0.95
const SLAM_DAMAGE := 42.0
const SPIKE_LENGTH := 26.0
const SPIKE_HALF_WIDTH := 1.5
const SPIKE_WARNING := 0.85
const SPIKE_DAMAGE := 36.0
const SHARD_SPEED := 7.5
const SHARD_DAMAGE := 16.0
const BURIED := 1.7
## An ancient seal lights up now and then: whoever stands in it long enough strikes the king down for a moment.
const SEAL_FIRST := 14.0
const SEAL_EVERY := 26.0
const SEAL_LASTS := 15.0
const SEAL_RADIUS := 2.8
const SEAL_NEED := 3.0
const SEAL_SHARE := 0.05                        ## of his full health
const SEAL_STUN := 4.0
const CAGE := 24.0                              ## the arena closes around him

var kind := 0
var born := 0.0
var blow := 1.0                                 ## harder hits against a party
var max_hp := HEALTH
var furious := false
var enraged := false
var rage_from := 0.0                            ## the clock to his rage starts here
var doom_told := false
var next_move := 0.0
var last_move := -1
var rng := RandomNumberGenerator.new()
## Things that happen a little later: time, what (circle, line, shards, place), at (INF = at the nearest player), turn, ...
var planned: Array[Dictionary] = []
var buried_until := 0.0
var seal := Vector2.INF                         ## where one is lit right now
var seal_until := 0.0
var seal_charge := 0.0
var next_seal := 0.0
var stunned_until := 0.0


func _init(seed_value := 0, time := 0.0, player_count := 1, level := 0, map := 0) -> void:
	rng.seed = seed_value
	kind = map
	born = time
	rage_from = time
	next_move = time + 1.5
	blow = Party.pick(Party.DAMAGE, player_count)
	max_hp = HEALTH * TOUGHER[kind] * Party.pick(Party.BOSS_HEALTH, player_count) * Difficulty.HEALTH[level]
	next_seal = time + SEAL_FIRST


func anger(time: float) -> float:
	return blow * (1.0 + 0.04 * maxf(time - rage_from - ENRAGE_AFTER, 0.0))


## Seconds until nobody survives.
func doom_in(time: float) -> float:
	return rage_from + ENRAGE_AFTER + DOOM_AFTER - time


func tick(sim: RunSim) -> void:
	var h := sim.horde
	var here := Vector2(h.px[INDEX], h.pz[INDEX])
	if not furious and h.hp[INDEX] < max_hp * FURY_BELOW:
		furious = true
		next_move = sim.time + 1.5
		sim.news.append(&"boss_furious")
		if kind == Maps.KEEP:                   # the lava rises: he starts over, and nobody is held here any longer
			rage_from = sim.time
			enraged = false
			sim.flood = RunSim.ARENA
			sim.cage_at = Vector2.INF
			sim.news.append(&"flood")
	if not enraged and sim.time - rage_from > ENRAGE_AFTER:
		enraged = true
		sim.news.append(&"boss_enraged")
	if enraged and not doom_told and doom_in(sim.time) < DOOM_WARNING:
		doom_told = true
		sim.news.append(&"doom")
	if doom_in(sim.time) <= 0.0:
		for slot in sim.players.size():
			sim.players[slot].safe_left = 0.0
			sim.hurt_player(slot, 1e6, false, &"doom")
		return
	_tick_seal(sim, here)
	var stunned := sim.time < stunned_until
	if sim.time >= next_move and not stunned:
		_start_move(sim, here)
	h.boss_shell = sim.time < buried_until
	h.boss_holds = stunned or h.boss_shell or not planned.is_empty() or sim.strikes.any(func(s: Dictionary) -> bool: return s["boss"])
	for i in range(planned.size() - 1, -1, -1):
		if sim.time >= float(planned[i]["time"]):
			var plan := planned[i]
			planned.remove_at(i)
			_do(sim, plan, Vector2(h.px[INDEX], h.pz[INDEX]))


func _tick_seal(sim: RunSim, here: Vector2) -> void:
	if seal == Vector2.INF:
		if sim.time < next_seal:
			return
		next_seal = sim.time + SEAL_EVERY
		var way := Exact.from_angle(rng.randf() * TAU) * 11.0
		seal = (here + way).clampf(-RunSim.ARENA + 5.0, RunSim.ARENA - 5.0)
		if sim.cage_at != Vector2.INF and seal.distance_to(sim.cage_at) > CAGE - 4.0:
			seal = sim.cage_at + (seal - sim.cage_at).normalized() * (CAGE - 4.0)
		if sim.flood < INF:
			seal.x = minf(seal.x, RunSim.FLOOD_STOP - 4.0)
		seal = sim.horde.terrain.push(seal, 1.0)
		seal_until = sim.time + SEAL_LASTS
		seal_charge = 0.0
		sim.news.append(&"seal_here")
		return
	var inside: Array[int] = []
	for slot in sim.players.size():
		if sim.players[slot].alive and sim.players[slot].pos.distance_to(seal) < SEAL_RADIUS:
			inside.append(slot)
	seal_charge = maxf(seal_charge + (inside.size() * RunSim.TICK if inside else -RunSim.TICK * 0.3), 0.0)
	if seal_charge >= SEAL_NEED:
		sim.zaps.append({"from": seal, "at": here, "evolved": true, "by": RunSim.NOBODY})
		sim.zaps.append({"from": Vector2.INF, "at": here, "evolved": true, "by": RunSim.NOBODY})
		seal = Vector2.INF
		stunned_until = sim.time + SEAL_STUN
		next_move = stunned_until + 0.5
		planned.clear()
		buried_until = 0.0
		sim.horde.boss_shell = false
		sim.news.append(&"seal_broken")
		sim.seals_done += 1
		sim.horde.source = Arsenal.index(&"seal")
		for slot in inside:                     # shared by those who stood in it
			sim.horde.damage(INDEX, max_hp * SEAL_SHARE / inside.size(), Vector2.ZERO, slot)
	elif sim.time > seal_until:
		seal = Vector2.INF


func _circle(when: float, at := Vector2.INF, radius := SLAM_RADIUS, delay := SLAM_WARNING, damage := SLAM_DAMAGE) -> void:
	planned.append({"time": when, "what": &"circle", "at": at, "radius": radius, "delay": delay, "damage": damage, "turn": 0.0})


func _line(when: float, turn: float, length := SPIKE_LENGTH, half := SPIKE_HALF_WIDTH, delay := SPIKE_WARNING, absolute := false) -> void:
	planned.append({"time": when, "what": &"line", "at": Vector2.INF, "turn": turn, "length": length, "radius": half, "delay": delay, "damage": SPIKE_DAMAGE, "absolute": absolute})


func _start_move(sim: RunSim, here: Vector2) -> void:
	var list: Array = MOVES[kind]
	var pick := rng.randi() % list.size()
	if pick == last_move:
		pick = (pick + 1) % list.size()
	last_move = pick
	var now := sim.time
	var rest := 2.1
	if enraged:
		rest = 0.9
	elif furious:
		rest = 1.5
	sim.horde.boss_swing()
	match list[pick]:
		Move.SLAM:
			for n in 3 if furious else 1:
				_circle(now + n * 0.45)
			rest += SLAM_WARNING
		Move.SPIKES:
			for turn: float in [-0.42, 0.0, 0.42] if furious else [0.0]:
				_line(now, turn)
			rest += SPIKE_WARNING
		Move.SHARDS:
			_shards(sim, here, 22 if furious else 14, TAU, rng.randf() * TAU)
		Move.SUMMON:
			for n in 16 if furious else 10:
				var t: int = HELPERS[kind][1 if n % 3 == 0 else 0]
				var at := here + Exact.from_angle(rng.randf() * TAU) * rng.randf_range(3.5, 7.0)
				sim.horde.spawn(t, at, EnemyTypes.HP[t] * Waves.hp_scale(Waves.RUN_SECONDS))
		Move.BURROW:
			# Under the ground nothing hurts him; he comes up below somebody.
			for n in 2 if furious else 1:
				var when := now + 0.5 + n * (BURIED + 0.6)
				planned.append({"time": when, "what": &"dive"})
				planned.append({"time": when + BURIED - 1.0, "what": &"rise", "at": Vector2.INF})
			rest += (BURIED + 1.0) * (2.0 if furious else 1.0)
		Move.QUAKE:
			for circle in 3 if furious else 2:
				var amount := 6 + circle * 5
				for n in amount:
					_circle(now + circle * 0.55, here + Exact.from_angle(n * TAU / amount + circle * 0.3) * (4.5 + circle * 5.0), 2.5, 1.0, SPIKE_DAMAGE)
			rest += 2.0
		Move.SPIT:
			for n in 3 if furious else 2:
				planned.append({"time": now + n * 0.4, "what": &"shards", "amount": 9, "spread": 1.2})
		Move.CROSS:
			for n in 4:
				_line(now, n * PI * 0.5, 20.0, 1.4, 0.9, true)
			for n in 4:
				_line(now + 0.65, n * PI * 0.5 + PI * 0.25, 20.0, 1.4, 0.9, true)
			if furious:
				for n in 4:
					_line(now + 1.3, n * PI * 0.5, 20.0, 1.4, 0.9, true)
			rest += 1.9
		Move.BLINK:
			planned.append({"time": now + 0.25, "what": &"blink"})
			planned.append({"time": now + 0.7, "what": &"shards", "amount": 20 if furious else 12, "spread": TAU})
			rest += 0.7
		Move.TOMBS:
			for n in 6 if furious else 4:
				_circle(now + n * 0.42, Vector2.INF, 2.8, 0.85, SPIKE_DAMAGE)
			rest += 1.8
		Move.BREATH:
			for n in 7 if furious else 5:
				_line(now + n * 0.16, (n - (3 if furious else 2)) * 0.27, 21.0, 1.7, 0.85)
			rest += 1.8
		Move.METEORS:
			for n in 14 if furious else 9:
				_circle(now + n * 0.12, sim.prey(here) + Exact.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 8.5), 2.7, 1.05, SPIKE_DAMAGE)
			rest += 1.6
		Move.CHARGE:
			for n in 3 if furious else 1:
				planned.append({"time": now + n * 1.25, "what": &"charge"})
			rest += 1.3 * (3.0 if furious else 1.0)
	next_move = now + rest


func _shards(sim: RunSim, here: Vector2, amount: int, spread: float, start: float) -> void:
	for n in amount:
		var way := Exact.from_angle(start + n * spread / amount)
		sim.shots.throw(here + way * 2.0, way * SHARD_SPEED, SHARD_DAMAGE * anger(sim.time), 1 if kind == Maps.VAULT else (2 if kind == Maps.KEEP else 0), true)


func _do(sim: RunSim, plan: Dictionary, here: Vector2) -> void:
	var aim := sim.prey(here)
	var to := (aim - here).normalized()
	match plan["what"]:
		&"circle":
			var at: Vector2 = plan["at"]
			sim.add_strike(aim if at == Vector2.INF else at.clampf(-RunSim.ARENA, RunSim.ARENA), plan["radius"], plan["delay"], float(plan["damage"]) * anger(sim.time), true)
		&"line":
			var dir := Exact.from_angle(plan["turn"]) if plan["absolute"] else Exact.turned(to, plan["turn"])
			sim.add_line(here, dir, plan["length"], plan["radius"], plan["delay"], float(plan["damage"]) * anger(sim.time), true)
		&"shards":
			var spread: float = plan["spread"]
			_shards(sim, here, plan["amount"], spread, Exact.atan2_of(to.y, to.x) - spread * 0.5 if spread < TAU else rng.randf() * TAU)
		&"dive":
			buried_until = sim.time + BURIED + 0.1
			sim.bursts.append({"at": here, "radius": 4.0, "kind": &"quake", "by": RunSim.FOE})
		&"rise":
			sim.horde.place(INDEX, aim)
			sim.add_strike(aim, 5.0, 1.0, SLAM_DAMAGE * anger(sim.time), true)
		&"blink":
			sim.bursts.append({"at": here, "radius": 3.0, "kind": &"winter", "by": RunSim.FOE})
			var next := sim.free_spot(aim, 7.0, 11.0)
			if sim.cage_at != Vector2.INF and next.distance_to(sim.cage_at) > CAGE - 2.0:
				next = sim.cage_at + (next - sim.cage_at).normalized() * (CAGE - 2.0)
			sim.horde.place(INDEX, next)
			sim.bursts.append({"at": next, "radius": 3.0, "kind": &"winter", "by": RunSim.FOE})
		&"charge":
			sim.add_line(here, to, 17.0, 2.3, 0.8, SLAM_DAMAGE * anger(sim.time), true)
			planned.append({"time": sim.time + 0.8, "what": &"land", "at": here + to * 15.0})
		&"land":
			sim.horde.place(INDEX, (plan["at"] as Vector2).clampf(-RunSim.ARENA, RunSim.ARENA))
			sim.bursts.append({"at": plan["at"], "radius": 4.5, "kind": &"dragon" if furious else &"fire", "by": RunSim.FOE})


## Is this point inside the strike? `margin` widens it, for players' own size.
static func covers(strike: Dictionary, point: Vector2, margin := 0.0) -> bool:
	var at: Vector2 = strike["at"]
	if strike["line"]:
		var end := at + (strike["dir"] as Vector2) * float(strike.get("length", SPIKE_LENGTH))
		at = Geometry2D.get_closest_point_to_segment(point, at, end)
	return point.distance_to(at) < float(strike["radius"]) + margin
