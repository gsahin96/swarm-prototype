class_name Boss
extends RefCounted
## The king of a map, fought at a place of his own where nobody else comes (RunSim._cross). His body is an ordinary horde entry,
## so missiles, meteors and ice just work. This class decides what he does: every blow is shown on the ground before it lands.
## Three phases. Between two of them nothing hurts him while he demands something from everybody (Rite).
## kind = Maps id; what each of them can do is in Kings.

enum Move { SLAM, SPIKES, SHARDS, BURROW, QUAKE, SPIT, CROSS, BLINK, TOMBS, BREATH, METEORS, CHARGE, HOOP, SPIRAL, CLAP, WHIRL, GRID, POOLS, BEAMS, FEATHERS, ARMS, SAWS }

const INDEX := EnemyTypes.BOSS * Horde.SEG      ## there is only ever one
const HEALTH := 320000.0
const PHASES := 3
const GATES: Array[float] = [0.68, 0.34]        ## share of health where the next phase begins
const INTRO := 2.6                              ## seconds he takes to arrive
const ENRAGE_AFTER := 240.0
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
const HOOP_DAMAGE := 30.0
const BEAM_DAMAGE := 18.0
const POOL_DAMAGE := 12.0
const BURIED := 1.7
const RITE_FIRST := 16.0                        ## seconds into a phase
const RITE_EVERY := 27.0
const RITE_REST := 2.5                          ## between the end of one demand and the next, whatever his health says
const RITE_STUN := 5.0                          ## when all did what he asked for
const WEAK := 1.35                              ## and meanwhile every blow counts this much more
## An ancient seal lights up now and then: whoever stands in it long enough strikes the king down for a moment.
const SEAL_FIRST := 12.0
const SEAL_EVERY := 38.0
const SEAL_LASTS := 14.0
const SEAL_RADIUS := 2.8
const SEAL_NEED := 3.0
const SEAL_SHARE := 0.04                        ## of his full health
const SEAL_STUN := 4.0
const CREDITS := 420.0                          ## nobody else dies here: this share of his health counts as a kill, for passives that live on kills

var kind := 0
var born := 0.0
var blow := 1.0                                 ## harder hits against a party
var max_hp := HEALTH
var stage := 0                                  ## the phase, from 0
var furious := false                            ## the last one
var enraged := false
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
var weak_until := 0.0
var rite: Rite = null                           ## what he demands right now
var at_gate := false                            ## and the next phase waits for it
var next_rite := 0.0
var rest_until := 0.0                           ## no demand before that
var failed := -1                                ## the last demand that was not met (Rite.SQUARES...) and because of whom, a bit per player
var failed_by := 0
var rites_seen := 0
var credit := PackedFloat64Array([0, 0, 0, 0, 0])      ## damage per player that has not become a kill yet
var tallied := PackedFloat64Array([0, 0, 0, 0, 0])


func _init(seed_value := 0, time := 0.0, player_count := 1, level := 0, map := 0) -> void:
	rng.seed = seed_value
	kind = map
	born = time
	next_move = time + INTRO + 0.6
	blow = Party.pick(Party.KING_DAMAGE, player_count)
	max_hp = HEALTH * float(Kings.of(kind)["tough"]) * Party.pick(Party.KING_HEALTH, player_count) * Difficulty.HEALTH[level]
	next_seal = time + SEAL_FIRST
	next_rite = time + INTRO + RITE_FIRST


func anger(time: float) -> float:
	return blow * (1.0 + 0.1 * stage + 0.04 * maxf(time - born - ENRAGE_AFTER, 0.0))


## Seconds until nobody survives.
func doom_in(time: float) -> float:
	return born + ENRAGE_AFTER + DOOM_AFTER - time


func here(sim: RunSim) -> Vector2:
	return Vector2(sim.horde.px[INDEX], sim.horde.pz[INDEX])


func seat() -> Vector2:
	return Kings.SEAT if Kings.seated(kind) else Vector2.ZERO


func tick(sim: RunSim) -> void:
	var h := sim.horde
	_credit(sim)
	if sim.time < born + INTRO:
		h.boss_shell = true
		h.boss_holds = true
		return
	if not enraged and sim.time - born > ENRAGE_AFTER:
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
	if stage < PHASES - 1:                       # what a stun brings is kept, but no phase is skipped
		h.hp[INDEX] = maxf(h.hp[INDEX], max_hp * (GATES[stage] - 0.16))
	var free := rite == null and sim.time >= stunned_until and sim.time >= rest_until
	if free and stage < PHASES - 1 and h.hp[INDEX] <= max_hp * GATES[stage]:
		_demand(sim, Kings.of(kind)["gates"][stage], true)
	elif free and sim.time >= next_rite and planned.is_empty():
		var list: Array = Kings.of(kind)["rites"]
		_demand(sim, list[rites_seen % list.size()], false)
	if rite:
		_tick_rite(sim)
	else:
		_tick_seal(sim)
	var stunned := sim.time < stunned_until
	if sim.time >= next_move and not stunned and rite == null:
		_start_move(sim, here(sim))
	h.boss_shell = sim.time < buried_until or (rite != null and at_gate and rite.kind != Rite.SHELL)
	h.boss_weak = WEAK if sim.time < weak_until else 1.0
	h.boss_holds = stunned or h.boss_shell or rite != null or not planned.is_empty() or Kings.seated(kind) or sim.strikes.any(func(s: Dictionary) -> bool: return s["boss"])
	for i in range(planned.size() - 1, -1, -1):
		if i < planned.size() and sim.time >= float(planned[i]["time"]):
			var plan := planned[i]
			planned.remove_at(i)
			_do(sim, plan, here(sim))


## Health taken from him counts as kills for whoever took it.
func _credit(sim: RunSim) -> void:
	for slot in sim.players.size():
		var sum := sim.horde.boss_tally[slot]
		credit[slot] += sum - tallied[slot]
		tallied[slot] = sum
		var worth := max_hp / CREDITS
		for n in 4:
			if credit[slot] < worth:
				break
			credit[slot] -= worth
			if sim.players[slot].alive:
				sim.felled(slot, EnemyTypes.GRUNT, here(sim) + Exact.from_angle(rng.randf() * TAU) * 2.5)


# --- what he demands ----------------------------------------------------------------------------

func _demand(sim: RunSim, what: int, gate: bool) -> void:
	at_gate = gate
	rites_seen += 0 if gate else 1
	_let_go(sim)
	Hazards.clear(sim)
	seal = Vector2.INF
	if gate or what == Rite.HIDE or what == Rite.ORBS:
		_jump(sim, seat())
	rite = Rite.new(what, sim.time)
	if what == Rite.SHELL:
		# What the party can do in a good half of the time, going by what it has done so far.
		var pace: float = (max_hp - sim.horde.hp[INDEX]) / maxf(sim.time - born - INTRO, 8.0)
		rite.hold = clampf(pace * Rite.LASTS[Rite.SHELL] * 0.62, max_hp * 0.01, max_hp * 0.06)
		sim.horde.boss_guard = rite.hold
	rite.start(sim, rng, here(sim))
	sim.horde.boss_swing()
	sim.news.append(&"rite")
	if gate:
		sim.news.append(&"boss_phase")


func _jump(sim: RunSim, to: Vector2) -> void:
	if here(sim).distance_to(to) > 0.5:
		sim.bursts.append({"at": here(sim), "radius": 3.0, "kind": &"foe", "by": RunSim.FOE})
		sim.horde.place(INDEX, to)
		sim.bursts.append({"at": to, "radius": 3.6, "kind": &"foe", "by": RunSim.FOE})


func _tick_rite(sim: RunSim) -> void:
	var state := rite.tick(sim)
	# On the harder runs he does not just stand and wait.
	if sim.level > 0 and state == 0 and rite.kind != Rite.STILL and int(sim.time / 1.6) != int((sim.time - RunSim.TICK) / 1.6):
		_shards(sim, here(sim), 5 + 3 * sim.level, TAU, rng.randf() * TAU)
	if state == 0:
		return
	sim.horde.boss_guard = 0.0
	if state > 0:
		sim.rites_done += 1
		sim.news.append(&"rite_done")
		stunned_until = sim.time + RITE_STUN
		weak_until = stunned_until
		_let_go(sim)
		sim.zaps.append({"from": Vector2.INF, "at": here(sim), "evolved": true, "by": RunSim.NOBODY})
		for p in sim.players:
			if p.alive:
				p.heal(p.max_hp * 0.2, &"rite")
	else:
		failed = rite.kind
		failed_by = rite.blame
		sim.news.append(&"rite_failed")
		sim.bursts.append({"at": here(sim), "radius": 7.0, "kind": &"foe", "by": RunSim.FOE})
	rite = null
	next_move = maxf(stunned_until + 0.4, sim.time + 0.9)
	next_rite = sim.time + RITE_EVERY
	rest_until = sim.time + (RITE_REST if state > 0 else RITE_REST * 2.0)        # time to get well after a price was paid
	next_seal = maxf(next_seal, sim.time + 9.0)
	if at_gate:
		at_gate = false
		stage += 1
		sim.drop_stones(here(sim), Stones.GATE)
		furious = stage == PHASES - 1
		sim.news.append(&"boss_furious" if furious else &"boss_angry")
		if furious and Kings.of(kind).has("closes"):
			sim.closing = 25.0
			sim.closing_to = Kings.of(kind)["closes"]
			sim.news.append(&"flood")


## Whatever he was about to do does not come: he is stunned, or demands something. Only what lies on the ground stays.
func _let_go(sim: RunSim) -> void:
	planned.clear()
	for i in range(sim.strikes.size() - 1, -1, -1):
		if sim.strikes[i]["boss"]:
			sim.cancelled.append(sim.strikes[i])
			sim.strikes.remove_at(i)
	sim.beams.clear()
	sim.hoops.clear()


func _tick_seal(sim: RunSim) -> void:
	if seal == Vector2.INF:
		if sim.time < next_seal or next_rite - sim.time < 6.0:
			return
		next_seal = sim.time + SEAL_EVERY
		seal = sim.horde.terrain.keep(here(sim) + Exact.from_angle(rng.randf() * TAU) * 11.0, 4.0)
		if sim.closing < INF and seal.length() > sim.closing - 4.0:
			seal = seal.normalized() * (sim.closing - 4.0)
		if seal.distance_to(here(sim)) < 5.0:
			seal = here(sim) + (Vector2.ZERO - here(sim)).normalized() * 9.0 if here(sim).length() > 1.0 else Vector2(9, 0)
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
		sim.zaps.append({"from": seal, "at": here(sim), "evolved": true, "by": RunSim.NOBODY})
		sim.zaps.append({"from": Vector2.INF, "at": here(sim), "evolved": true, "by": RunSim.NOBODY})
		seal = Vector2.INF
		stunned_until = sim.time + SEAL_STUN
		next_move = stunned_until + 0.5
		buried_until = 0.0
		sim.horde.boss_shell = false
		_let_go(sim)
		sim.news.append(&"seal_broken")
		sim.seals_done += 1
		sim.horde.source = Arsenal.index(&"seal")
		for slot in inside:                     # shared by those who stood in it
			sim.horde.damage(INDEX, max_hp * SEAL_SHARE / inside.size(), Vector2.ZERO, slot)
	elif sim.time > seal_until:
		seal = Vector2.INF


# --- what he does -------------------------------------------------------------------------------

func _circle(when: float, at := Vector2.INF, radius := SLAM_RADIUS, delay := SLAM_WARNING, damage := SLAM_DAMAGE) -> void:
	planned.append({"time": when, "what": &"circle", "at": at, "radius": radius, "delay": delay, "damage": damage, "turn": 0.0})


func _line(when: float, turn: float, length := SPIKE_LENGTH, half := SPIKE_HALF_WIDTH, delay := SPIKE_WARNING, absolute := false, from := Vector2.INF, damage := SPIKE_DAMAGE) -> void:
	planned.append({"time": when, "what": &"line", "at": from, "turn": turn, "length": length, "radius": half, "delay": delay, "damage": damage, "absolute": absolute})


func _start_move(sim: RunSim, at: Vector2) -> void:
	var list: Array = Kings.of(kind)["moves"][stage]
	var pick := rng.randi() % list.size()
	if int(list[pick]) == last_move:
		pick = (pick + 1) % list.size()
	last_move = list[pick]
	var now := sim.time
	var rest: float = [1.9, 1.5, 1.2][stage]
	if enraged:
		rest = 0.9
	sim.horde.boss_swing()
	match int(list[pick]):
		Move.SLAM:
			for n in 1 + stage:
				_circle(now + n * 0.45)
			rest += SLAM_WARNING
		Move.SPIKES:
			for turn: float in [0.0] if stage == 0 else ([-0.42, 0.0, 0.42] if stage == 1 else [-0.8, -0.4, 0.0, 0.4, 0.8]):
				_line(now, turn)
			rest += SPIKE_WARNING
		Move.SHARDS:
			_shards(sim, at, 14 + 4 * stage, TAU, rng.randf() * TAU)
		Move.BURROW:
			# Under the ground nothing hurts him; he comes up below somebody.
			for n in mini(1 + stage, 2):
				var when := now + 0.5 + n * (BURIED + 0.6)
				planned.append({"time": when, "what": &"dive"})
				planned.append({"time": when + BURIED - 1.0, "what": &"rise", "at": Vector2.INF})
			rest += (BURIED + 1.0) * mini(1 + stage, 2)
		Move.QUAKE:
			for circle in 2 + mini(stage, 1):
				var amount := 6 + circle * 5
				for n in amount:
					_circle(now + circle * 0.55, at + Exact.from_angle(n * TAU / amount + circle * 0.3) * (4.5 + circle * 5.0), 2.5, 1.0, SPIKE_DAMAGE)
			rest += 2.0
		Move.SPIT:
			for n in 2 + stage:
				planned.append({"time": now + n * 0.4, "what": &"shards", "amount": 9, "spread": 1.2})
		Move.CROSS:
			for n in 4:
				_line(now, n * PI * 0.5, 24.0, 1.4, 0.95, true)
			for n in 4:
				_line(now + 0.7, n * PI * 0.5 + PI * 0.25, 24.0, 1.4, 0.95, true)
			if stage > 1:
				for n in 4:
					_line(now + 1.4, n * PI * 0.5, 24.0, 1.4, 0.95, true)
			rest += 2.0
		Move.BLINK:
			planned.append({"time": now + 0.25, "what": &"blink"})
			planned.append({"time": now + 0.7, "what": &"shards", "amount": 12 + 4 * stage, "spread": TAU})
			if stage > 1:
				planned.append({"time": now + 1.3, "what": &"blink"})
				_circle(now + 1.4)
			rest += 0.9 + 0.5 * stage
		Move.TOMBS:
			for n in 4 + stage:
				_circle(now + n * 0.42, Vector2.INF, 2.8, 0.85, SPIKE_DAMAGE)
			rest += 1.8
		Move.BREATH:
			for n in 5 + 2 * mini(stage, 1):
				_line(now + n * 0.16, (n - (2 + mini(stage, 1))) * 0.27, 23.0, 1.7, 0.85)
			rest += 1.8
		Move.METEORS:
			for n in 9 + 4 * stage:
				_circle(now + n * 0.12, sim.horde.terrain.keep(sim.prey(at) + Exact.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 8.5), 0.0), 2.7, 1.05, SPIKE_DAMAGE)
			rest += 1.6
		Move.CHARGE:
			for n in [1, 2, 3][stage]:
				planned.append({"time": now + n * 1.25, "what": &"charge"})
			rest += 1.3 * (1.0 + stage)
		Move.HOOP:
			for n in 1 + stage:
				planned.append({"time": now + 0.35 + n * 1.15, "what": &"hoop"})
			rest += 1.4 + 0.9 * stage
		Move.SPIRAL:
			var from := rng.randf() * TAU
			for n in 16 + 6 * stage:
				planned.append({"time": now + 0.3 + n * 0.1, "what": &"spiral", "turn": from + n * 0.41})
			rest += 2.2 + 0.5 * stage
		Move.CLAP:
			# One half of the place, then the other.
			var way := Exact.from_angle(rng.randf() * TAU)
			var first := 1.0 if sim.prey(at).cross(way) < 0.0 else -1.0
			for n in 2 + mini(stage - 1, 1):
				var side := first if n % 2 == 0 else -first
				_line(now + n * 1.25, Exact.atan2_of(way.y, way.x), 54.0, 12.2, 1.5, true, way.orthogonal() * -12.6 * side - way * 27.0, SLAM_DAMAGE)
			rest += 3.2 + 0.6 * stage
		Move.WHIRL:
			var eye := sim.horde.terrain.keep(sim.prey(at) + Exact.from_angle(rng.randf() * TAU) * 4.0, 4.0)
			Hazards.pool(sim, &"whirl", eye, 2.6, POOL_DAMAGE * anger(now), 1.0, 4.5)
			_circle(now + 2.6, eye, 6.0, 1.5, SLAM_DAMAGE)
			rest += 2.4
		Move.GRID:
			# Lanes across the whole place with room between them; then where the room was.
			var turn := rng.randf() * PI
			var way := Exact.from_angle(turn)
			for wave in 2 + mini(stage, 1):
				for n in range(-4, 5):
					var across := n * 6.4 + (3.2 if wave % 2 == 1 else 0.0)
					if absf(across) < 24.0:
						_line(now + wave * 1.15, turn, 50.0, 1.45, 1.1, true, way.orthogonal() * across - way * 25.0)
			rest += 2.6 + 0.6 * mini(stage, 1)
		Move.POOLS:
			for n in 3 + stage * 2:
				planned.append({"time": now + n * 0.35, "what": &"pool", "at": Vector2.INF if n % 2 == 0 else sim.horde.terrain.keep(sim.prey(at) + Exact.from_angle(rng.randf() * TAU) * rng.randf_range(3.0, 8.0), 1.0)})
			rest += 1.0 + 0.5 * stage
		Move.BEAMS:
			var arms: int = [2, 3, 4][stage]
			var from := rng.randf() * TAU
			var spin := (0.62 + 0.08 * stage) * (1.0 if rng.randf() < 0.5 else -1.0)
			for n in arms:
				Hazards.beam(sim, at, from + n * TAU / arms, spin, 27.0, 0.75, BEAM_DAMAGE * anger(now), 1.4, 4.2 + stage)
			planned.append({"time": now + 5.4 + stage, "what": &"rest"})            # he stands still as long as they turn
			rest += 5.2 + stage
		Move.FEATHERS:
			for n in 3 + stage:
				planned.append({"time": now + 0.25 + n * 0.42, "what": &"shards", "amount": 7 + 2 * stage, "spread": 1.5 + 0.25 * stage, "offset": 0.1 if n % 2 == 1 else 0.0, "fast": 1.25})
			rest += 1.6 + 0.3 * stage
		Move.ARMS:
			# Out of the edge, across whoever stands there.
			for n in 3 + 2 * stage:
				planned.append({"time": now + n * 0.38, "what": &"arm"})
			rest += 1.6 + 0.6 * stage
		Move.SAWS:
			for n in 2 + stage:
				var way := Exact.from_angle(rng.randf() * TAU)
				Hazards.pool(sim, &"saw", at + way * 3.5, 1.7, SPIKE_DAMAGE * 0.7 * anger(now), 1.0, 9.0, way * (6.0 + stage))
			rest += 1.4
	next_move = now + rest


func _shards(sim: RunSim, at: Vector2, amount: int, spread: float, start: float, fast := 1.0) -> void:
	for n in amount:
		var way := Exact.from_angle(start + n * spread / amount)
		sim.shots.throw(at + way * 2.0, way * SHARD_SPEED * fast, SHARD_DAMAGE * anger(sim.time), int(Kings.of(kind)["shot"]), true)


func _do(sim: RunSim, plan: Dictionary, at: Vector2) -> void:
	var aim := sim.prey(at)
	var to := (aim - at).normalized()
	match plan["what"]:
		&"circle":
			var where: Vector2 = plan["at"]
			sim.add_strike(aim if where == Vector2.INF else where, plan["radius"], plan["delay"], float(plan["damage"]) * anger(sim.time), true)
		&"line":
			var dir := Exact.from_angle(plan["turn"]) if plan["absolute"] else Exact.turned(to, plan["turn"])
			sim.add_line(at if plan["at"] == Vector2.INF else plan["at"], dir, plan["length"], plan["radius"], plan["delay"], float(plan["damage"]) * anger(sim.time), true)
		&"shards":
			var spread: float = plan["spread"]
			_shards(sim, at, plan["amount"], spread, Exact.atan2_of(to.y, to.x) - spread * 0.5 + float(plan.get("offset", 0.0)) if spread < TAU else rng.randf() * TAU, plan.get("fast", 1.0))
		&"spiral":
			for arm in 2:
				var way := Exact.from_angle(float(plan["turn"]) + arm * PI)
				sim.shots.throw(at + way * 2.0, way * SHARD_SPEED * 0.9, SHARD_DAMAGE * anger(sim.time), int(Kings.of(kind)["shot"]), true)
		&"hoop":
			var gaps := []
			for n in 3:
				gaps.append(rng.randf() * TAU / 3.0 + n * TAU / 3.0)
			Hazards.hoop(sim, at, 8.5, 30.0, HOOP_DAMAGE * anger(sim.time), gaps, 0.42)
			sim.horde.boss_swing()
		&"pool":
			var where: Vector2 = plan["at"]
			Hazards.pool(sim, Kings.of(kind)["pool"], aim if where == Vector2.INF else where, 2.5 + 0.25 * stage, POOL_DAMAGE * anger(sim.time), 1.0, 8.0)
		&"arm":
			var side := Exact.from_angle(rng.randf() * TAU)
			var root := sim.horde.terrain.keep(aim + side * 50.0, -1.5)
			var living := Rite.living(sim)
			if not living.is_empty():               # not always the same one
				aim = sim.players[living[rng.randi() % living.size()]].pos
			sim.add_line(root, (aim - root).normalized() if aim.distance_to(root) > 0.5 else -side, 24.0, 1.5, 1.0, SPIKE_DAMAGE * anger(sim.time), true)
		&"dive":
			buried_until = sim.time + BURIED + 0.1
			sim.bursts.append({"at": at, "radius": 4.0, "kind": &"quake", "by": RunSim.FOE})
		&"rise":
			sim.horde.place(INDEX, aim)
			sim.add_strike(aim, 5.0, 1.0, SLAM_DAMAGE * anger(sim.time), true)
		&"blink":
			sim.bursts.append({"at": at, "radius": 3.0, "kind": &"foe", "by": RunSim.FOE})
			var next := sim.horde.terrain.keep(aim + Exact.from_angle(rng.randf() * TAU) * rng.randf_range(7.0, 11.0), 3.0)
			if sim.closing < INF and next.length() > sim.closing - 2.0:
				next = next.normalized() * (sim.closing - 2.0)
			sim.horde.place(INDEX, next)
			sim.bursts.append({"at": next, "radius": 3.0, "kind": &"foe", "by": RunSim.FOE})
		&"charge":
			sim.add_line(at, to, 17.0, 2.3, 0.8, SLAM_DAMAGE * anger(sim.time), true)
			planned.append({"time": sim.time + 0.8, "what": &"land", "at": sim.horde.terrain.keep(at + to * 15.0, 2.0)})
		&"land":
			sim.horde.place(INDEX, plan["at"])
			sim.bursts.append({"at": plan["at"], "radius": 4.5, "kind": &"foe", "by": RunSim.FOE})


## Is this point inside the strike? `margin` widens it, for players' own size.
static func covers(strike: Dictionary, point: Vector2, margin := 0.0) -> bool:
	var at: Vector2 = strike["at"]
	if strike["line"]:
		var dir: Vector2 = strike["dir"]
		if float(strike["radius"]) > 6.0:             # half of the place: a straight edge, not a round end
			var way := point - at
			return absf(way.cross(dir)) < float(strike["radius"]) + margin and way.dot(dir) > 0.0 and way.dot(dir) < float(strike["length"])
		var end := at + dir * float(strike.get("length", SPIKE_LENGTH))
		at = Geometry2D.get_closest_point_to_segment(point, at, end)
	return point.distance_to(at) < float(strike["radius"]) + margin
