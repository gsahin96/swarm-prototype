class_name Boss
extends RefCounted
## The Bone King. His body is an ordinary horde entry, so missiles, meteors and ice just work.
## This class only decides his special moves. Every one is shown on the ground before it lands.

enum Move { SLAM, SPIKES, SHARDS, SUMMON }

const INDEX := EnemyTypes.BOSS * Horde.SEG      ## there is only ever one
const HEALTH := 24000.0
const FURY_BELOW := 0.5                         ## share of health where the second phase starts
const ENRAGE_AFTER := 120.0
const SLAM_RADIUS := 4.2
const SLAM_WARNING := 0.95
const SLAM_DAMAGE := 42.0
const SPIKE_LENGTH := 26.0
const SPIKE_HALF_WIDTH := 1.5
const SPIKE_WARNING := 0.85
const SPIKE_DAMAGE := 36.0
const SHARD_SPEED := 7.5
const SHARD_LIFE := 4.5
const SHARD_RADIUS := 0.45
const SHARD_DAMAGE := 16.0
const MAX_SHARDS := 200

var born := 0.0
var blow := 1.0                                 ## harder hits against a party
var max_hp := HEALTH
var furious := false
var enraged := false
var next_move := 0.0
var last_move := -1
var next_id := 1
var rng := RandomNumberGenerator.new()
## Moves that still have to pick their spot: {time, kind, turn}
var planned: Array[Dictionary] = []
## Shown on the ground, about to land: {id, line, at, dir, radius, lands, damage}
var strikes: Array[Dictionary] = []
var shards := 0
var shard_pos := PackedVector2Array()
var shard_vel := PackedVector2Array()
var shard_left := PackedFloat32Array()
var shard_buffer := PackedFloat32Array()


func _init(seed_value := 0, time := 0.0, player_count := 1) -> void:
	rng.seed = seed_value
	born = time
	next_move = time + 1.5
	blow = Party.pick(Party.DAMAGE, player_count)
	max_hp = HEALTH * Party.pick(Party.BOSS_HEALTH, player_count)
	shard_pos.resize(MAX_SHARDS)
	shard_vel.resize(MAX_SHARDS)
	shard_left.resize(MAX_SHARDS)
	shard_buffer.resize(MAX_SHARDS * 16)


func anger(time: float) -> float:
	return blow * (1.0 + 0.04 * maxf(time - born - ENRAGE_AFTER, 0.0))


func tick(sim: RunSim) -> void:
	var h := sim.horde
	var here := Vector2(h.px[INDEX], h.pz[INDEX])
	if not furious and h.hp[INDEX] < max_hp * FURY_BELOW:
		furious = true
		next_move = sim.time + 1.0
		sim.news.append(&"boss_furious")
	if not enraged and sim.time - born > ENRAGE_AFTER:
		enraged = true
		sim.news.append(&"boss_enraged")
	if sim.time >= next_move:
		_start_move(sim, here)
	h.boss_holds = not planned.is_empty() or not strikes.is_empty()
	for i in range(planned.size() - 1, -1, -1):
		if sim.time >= float(planned[i]["time"]):
			_place_strike(sim, planned[i], here)
			planned.remove_at(i)
	for i in range(strikes.size() - 1, -1, -1):
		if sim.time >= float(strikes[i]["lands"]):
			_land(sim, strikes[i])
			strikes.remove_at(i)
	_tick_shards(sim)


func _start_move(sim: RunSim, here: Vector2) -> void:
	var pick := rng.randi() % Move.size()
	if pick == last_move:
		pick = (pick + 1) % Move.size()
	last_move = pick
	var rest := 2.1
	if enraged:
		rest = 0.9
	elif furious:
		rest = 1.5
	sim.horde.boss_swing()
	match pick:
		Move.SLAM:
			for n in 3 if furious else 1:
				planned.append({"time": sim.time + n * 0.45, "line": false, "turn": 0.0})
			rest += SLAM_WARNING
		Move.SPIKES:
			for turn: float in [-0.42, 0.0, 0.42] if furious else [0.0]:
				planned.append({"time": sim.time, "line": true, "turn": turn})
			rest += SPIKE_WARNING
		Move.SHARDS:
			var amount := 22 if furious else 14
			var start := rng.randf() * TAU
			for n in amount:
				_throw_shard(here, start + n * TAU / amount)
		Move.SUMMON:
			for n in 16 if furious else 10:
				var t := EnemyTypes.RUNNER if n % 3 == 0 else EnemyTypes.GRUNT
				var at := here + Exact.from_angle(rng.randf() * TAU) * rng.randf_range(3.5, 7.0)
				sim.horde.spawn(t, at, EnemyTypes.HP[t] * Waves.hp_scale(Waves.RUN_SECONDS))
	next_move = sim.time + rest


func _place_strike(sim: RunSim, plan: Dictionary, here: Vector2) -> void:
	var aim := sim.nearest_player(here)
	var line: bool = plan["line"]
	var dir := Exact.turned((aim - here).normalized(), float(plan["turn"]))
	var strike := {"id": next_id, "line": line, "at": here if line else aim, "dir": dir,
			"radius": SPIKE_HALF_WIDTH if line else SLAM_RADIUS,
			"lands": sim.time + (SPIKE_WARNING if line else SLAM_WARNING),
			"damage": SPIKE_DAMAGE if line else SLAM_DAMAGE}
	next_id += 1
	strikes.append(strike)
	sim.dangers.append(strike)


## Is this point inside the strike? `margin` widens it, for players' own size.
static func covers(strike: Dictionary, point: Vector2, margin := 0.0) -> bool:
	var at: Vector2 = strike["at"]
	if strike["line"]:
		var end := at + (strike["dir"] as Vector2) * SPIKE_LENGTH
		at = Geometry2D.get_closest_point_to_segment(point, at, end)
	return point.distance_to(at) < float(strike["radius"]) + margin


func _land(sim: RunSim, strike: Dictionary) -> void:
	sim.landed.append(strike)
	for slot in sim.players.size():
		if covers(strike, sim.players[slot].pos, PlayerState.RADIUS * 0.5):
			sim.hurt_player(slot, float(strike["damage"]) * anger(sim.time))


func _throw_shard(from: Vector2, angle: float) -> void:
	if shards >= MAX_SHARDS:
		return
	shard_vel[shards] = Exact.from_angle(angle) * SHARD_SPEED
	shard_pos[shards] = from + Exact.from_angle(angle) * 2.0
	shard_left[shards] = SHARD_LIFE
	_write_shard(shards, shard_pos[shards])
	shards += 1


func _tick_shards(sim: RunSim) -> void:
	var i := shards - 1
	while i >= 0:
		var old := shard_pos[i]
		shard_pos[i] = old + shard_vel[i] * RunSim.TICK
		shard_left[i] -= RunSim.TICK
		var gone := shard_left[i] <= 0.0
		for slot in sim.players.size():
			var p := sim.players[slot]
			if p.alive and not gone and p.pos.distance_to(shard_pos[i]) < SHARD_RADIUS + PlayerState.RADIUS:
				sim.hurt_player(slot, SHARD_DAMAGE * anger(sim.time))
				gone = true
		if gone:
			shards -= 1
			shard_pos[i] = shard_pos[shards]
			shard_vel[i] = shard_vel[shards]
			shard_left[i] = shard_left[shards]
			for o in 16:
				shard_buffer[i * 16 + o] = shard_buffer[shards * 16 + o]
		else:
			_write_shard(i, old)
		i -= 1


func _write_shard(i: int, old: Vector2) -> void:
	var k := i * 16
	var d := shard_vel[i] / SHARD_SPEED
	shard_buffer[k] = d.y
	shard_buffer[k + 2] = d.x
	shard_buffer[k + 3] = shard_pos[i].x
	shard_buffer[k + 5] = 1.0
	shard_buffer[k + 7] = 1.0
	shard_buffer[k + 8] = -d.x
	shard_buffer[k + 10] = d.y
	shard_buffer[k + 11] = shard_pos[i].y
	shard_buffer[k + 12] = old.x - shard_pos[i].x
	shard_buffer[k + 13] = old.y - shard_pos[i].y
