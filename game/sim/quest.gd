class_name Quest
extends RefCounted
## A tower and what it starts. First somebody stands in its ring to take it. The commander's tower then gives
## a boon at once, the sage's sets a task for an ancient power, the cursed one a trial for experience, gold and chests.

enum Family { BOON, TASK, TRIAL }
enum { HOLD, RACE, ROLL, SUPPLY, FAIRIES, HUNT, SIEGE, CHAIN, WAVE, DARK, SLAYER }

const TASKS: Array[int] = [HOLD, RACE, ROLL, SUPPLY, FAIRIES]
const TRIALS: Array[int] = [HUNT, SIEGE, CHAIN, WAVE, DARK, SLAYER]
const TOWER_RADIUS := 3.2
const TOWER_NEED := 1.8
const TOWER_LASTS := 55.0
const SHOW_SECONDS := 2.5           ## the announcement; nothing counts yet, but for the hunt

const LIMIT: Array[float] = [40.0, 32.0, 48.0, 60.0, 45.0, 32.0, 40.0, 30.0, 40.0, 40.0, 55.0]
const NAMES: Array[String] = ["SANCAĞI SAVUN", "İŞARET ATEŞLERİ", "GÜLLE YUVARLA", "ERZAK TOPLA", "HAYLAZ PERİLER",
		"KAN SINAMASI", "KUŞATMA", "ZİNCİRLİ ÇEMBER", "ÖLÜM DALGASI", "KARANLIK ÇÖKTÜ", "CELLAT"]
const TEXTS: Array[String] = ["Sancak yükselene kadar çemberde kal", "Süre bitmeden bütün ateşlere sırayla ulaş", "Gülleleri iterek hedef çembere yuvarla",
		"Dağılan çuvalları topla, kuleye geri getir", "Kaçan perileri yakala", "Süre bitmeden yeterince düşman öldür", "Çemberden çıkma ve ayakta kal",
		"Gezen çemberin içinde kal, zincir seni bırakmaz", "Kaç! Dalga sana yetişmesin", "Işık söndü. Sabaha kadar dayan", "Süre bitmeden Cellat'ı devir"]

const HOLD_RADIUS := 5.0
const HOLD_NEED := 12.0
const RACE_POINTS := 5
const RACE_STEP := 13.0
const BALLS := 2
const BALL_RADIUS := 0.95
const GOAL_RADIUS := 3.4
const SACKS := 8
const SACKS_CARRIED := 3
const FAIRY_COUNT := 5
const SIEGE_RADIUS := 8.5
const SIEGE_NEED := 18.0
const CHAIN_RADIUS := 6.0
const CHAIN_NEED := 20.0
const WAVE_SPEED := 4.5
const WAVE_REACH := 33.0
const DARK_NEED := 24.0
const DARK_SIGHT := 7.0
const BOUND_NEAR := 10.0          ## whoever stands this far outside the siege or the chained ring still makes it in before it burns
const LAST_CALL := 25.0           ## the last tower falls this long before the king comes, or nobody could finish what it starts

var family := Family.TASK
var kind := HOLD
var tower := Vector2.ZERO
var taken := false                  ## the tower is ours, the task is on
var hold := 0.0                     ## seconds of standing at the tower
var boon := &""
var born := 0.0
var until := 0.0
var progress := 0.0                 ## seconds, beacons, balls, sacks, fairies or kills so far
var goal := 1.0
var radius := HOLD_RADIUS
var points: Array[Vector2] = []     ## beacons, sacks; or the one place that counts
var movers: Array[Dictionary] = []  ## balls and fairies: at, was, vel, done
var drift := Vector2.RIGHT          ## the chained ring's way
var caught := 0                     ## hit by the death wave, one bit per player
var bound := 0                      ## held by the siege or the chained ring, one bit per player: who was near when it began or stepped in later
var foe := 0                        ## uid of the executioner
var kills_before := 0


func _init(which_family := Family.TASK, which := HOLD, at := Vector2.ZERO, time := 0.0) -> void:
	family = which_family
	kind = which
	tower = at
	born = time
	until = minf(time + TOWER_LASTS, Waves.RUN_SECONDS - LAST_CALL)
	points = [at]


## Where to go now, or INF.
func target() -> Vector2:
	if not taken:
		return tower
	match kind:
		HOLD, SIEGE, CHAIN: return points[0]
		RACE: return points[mini(int(progress), points.size() - 1)]
		ROLL: return points[0]
	return Vector2.INF


## 0 = still going, 1 = done, -1 = failed
func tick(sim: RunSim) -> int:
	if not taken:
		return _tower(sim)
	if kind == SIEGE or kind == CHAIN:
		_bind(sim, radius)
	if sim.time < born + SHOW_SECONDS and kind != WAVE and kind != HUNT:
		return 0
	match kind:
		HOLD: progress += RunSim.TICK * minf(_inside(sim, points[0], radius), 1.6)
		RACE: progress += 1.0 if _inside(sim, target(), 2.6) > 0.0 else 0.0
		ROLL: _roll(sim)
		SUPPLY: _supply(sim)
		FAIRIES: _fairies(sim)
		HUNT: progress = sim.kills - kills_before
		SIEGE:
			_punish(sim)
			progress += RunSim.TICK if _inside(sim, points[0], radius) > 0.0 else 0.0
		CHAIN:
			var next := points[0] + drift * RunSim.TICK * 1.7
			if sim.horde.terrain.edge(next) > -4.5:      # never out of reach: back towards the tower
				drift = Exact.turned((tower - next).normalized(), 0.5 if int(sim.time) % 2 == 0 else -0.5) if next.distance_to(tower) > 2.0 else -drift
				next = points[0] + drift * RunSim.TICK * 1.7
			points[0] = next
			_punish(sim)
			progress += RunSim.TICK if _inside(sim, points[0], radius) > 0.0 else 0.0
		WAVE: return _wave(sim)
		DARK: progress += RunSim.TICK
		SLAYER:
			progress = 0.0 if sim.lives(foe) else 1.0
	if progress >= goal:
		return 1
	return -1 if sim.time >= until else 0


## 1 for the first player in the circle, 0.3 for each other.
static func _inside(sim: RunSim, at: Vector2, r: float) -> float:
	var n := 0
	for p in sim.players:
		if p.alive and p.pos.distance_to(at) < r:
			n += 1
	return 0.0 if n == 0 else 1.0 + 0.3 * (n - 1)


func _tower(sim: RunSim) -> int:
	var here := _inside(sim, tower, TOWER_RADIUS)
	hold = maxf(hold + (RunSim.TICK * here if here > 0.0 else -RunSim.TICK * 0.5), 0.0)
	if hold < TOWER_NEED:
		return -1 if sim.time >= until else 0
	if family == Family.BOON:
		return 1
	taken = true
	born = sim.time
	until = minf(born + SHOW_SECONDS + LIMIT[kind], Waves.RUN_SECONDS)      # the king waits for nobody
	_start(sim)
	sim.news.append(&"quest_new")
	return 0


func _start(sim: RunSim) -> void:
	var rng := sim.loot.rng
	match kind:
		HOLD: goal = HOLD_NEED
		RACE:
			goal = RACE_POINTS
			points.clear()
			var at := tower
			var turn := rng.randf() * TAU
			for n in RACE_POINTS:
				turn += rng.randf_range(-1.1, 1.1)
				var next := _spot(at, turn, RACE_STEP)
				for other in 7:                             # over the edge: some other way
					if sim.horde.terrain.edge(next) < -3.0:
						break
					turn += 0.9
					next = _spot(at, turn, RACE_STEP)
				at = sim.horde.terrain.settle(next, 3.0, 1.5)
				points.append(at)
		ROLL:
			goal = BALLS
			radius = GOAL_RADIUS
			points = [sim.free_spot(tower, 12.0, 15.0)]
			for n in BALLS:
				var at := sim.horde.terrain.settle(tower + Exact.from_angle(n * PI + 0.6) * 4.5, 1.5, BALL_RADIUS)
				movers.append({"at": at, "was": at, "vel": Vector2.ZERO, "done": false})
		SUPPLY:
			goal = SACKS
			points.clear()
			for n in SACKS:
				points.append(sim.free_spot(tower, 7.0, 19.0))
			for p in sim.players:
				p.sacks = 0
		FAIRIES:
			goal = FAIRY_COUNT
			for n in FAIRY_COUNT:
				var at := sim.free_spot(tower, 6.0, 15.0)
				movers.append({"at": at, "was": at, "vel": Exact.from_angle(rng.randf() * TAU) * 3.0, "done": false})
		HUNT:                                # counts at once: whoever sees hundreds fall and a nought thinks it is broken
			goal = roundf(20.0 + Waves.target_alive(sim.time, sim.party()) * 0.9)
			kills_before = sim.kills
			until = minf(born + LIMIT[HUNT], Waves.RUN_SECONDS)
		SIEGE:
			goal = SIEGE_NEED
			radius = SIEGE_RADIUS
			_bind(sim, radius + BOUND_NEAR)
			sim.ring()
		CHAIN:
			goal = CHAIN_NEED
			radius = CHAIN_RADIUS
			_bind(sim, radius + BOUND_NEAR)
			drift = Exact.from_angle(rng.randf() * TAU)
		WAVE: goal = WAVE_REACH
		DARK:
			goal = DARK_NEED
			sim.ring()
		SLAYER:
			sim.slayer_health = sim.giant_health(EnemyTypes.WARLORD) * 0.45
			var i := sim.horde.spawn(EnemyTypes.WARLORD, tower + Vector2(0, -2.5), sim.slayer_health)
			foe = sim.horde.uid[i] if i >= 0 else 0
			sim.slayer = foe


static func _spot(from: Vector2, angle: float, far: float) -> Vector2:
	return from + Exact.from_angle(angle) * far


## Friends far away go on with what they are doing: nobody can run across the map before he burns. Falling sets free.
func _bind(sim: RunSim, near: float) -> void:
	for slot in sim.players.size():
		var p := sim.players[slot]
		if not p.alive:
			bound &= ~(1 << slot)
		elif p.pos.distance_to(points[0]) < near:
			bound |= 1 << slot


## Outside the circle the health of those it holds runs out.
func _punish(sim: RunSim) -> void:
	for slot in sim.players.size():
		if outside(sim, slot):
			sim.hurt_player(slot, sim.players[slot].max_hp * 0.12 * RunSim.TICK, true, &"siege" if kind == SIEGE else &"chain")       # armour does not help out there


## This player burns because the ring holds him and he is not in it.
func outside(sim: RunSim, slot: int) -> bool:
	var p := sim.players[slot]
	return taken and (kind == SIEGE or kind == CHAIN) and sim.time >= born + SHOW_SECONDS and p.alive and bound & (1 << slot) and p.pos.distance_to(points[0]) > radius


func _roll(sim: RunSim) -> void:
	for m in movers:
		var at: Vector2 = m["at"]
		var vel: Vector2 = m["vel"]
		m["was"] = at
		if m["done"]:
			continue
		for p in sim.players:
			var way := at - p.pos
			if p.alive and way.length() < BALL_RADIUS + 0.55:
				vel = way.normalized() * maxf(p.speed * 1.35, 7.0)
		at = sim.horde.terrain.settle(at + vel * RunSim.TICK, 1.5, BALL_RADIUS)
		m["at"] = at
		m["vel"] = vel * 0.975
		if at.distance_to(points[0]) < radius - 0.4:
			m["done"] = true
			progress += 1.0


func _supply(sim: RunSim) -> void:
	for p in sim.players:
		if not p.alive:
			p.sacks = 0
			continue
		if p.sacks > 0 and p.pos.distance_to(tower) < TOWER_RADIUS:
			progress += p.sacks
			p.sacks = 0
		for i in range(points.size() - 1, -1, -1):
			if p.sacks < SACKS_CARRIED and p.pos.distance_to(points[i]) < 1.4:
				p.sacks += 1
				points.remove_at(i)
	# What somebody lost by falling lies at the tower again, so the task can always be finished.
	var about := points.size() + int(progress)
	for p in sim.players:
		about += p.sacks
	if about < SACKS:
		points.append(sim.free_spot(tower, 5.0, 12.0))


func _fairies(sim: RunSim) -> void:
	for m in movers:
		var at: Vector2 = m["at"]
		m["was"] = at
		if m["done"]:
			continue
		var vel: Vector2 = m["vel"]
		for p in sim.players:
			var way := at - p.pos
			if not p.alive:
				continue
			if way.length() < 1.25:
				m["done"] = true
				progress += 1.0
			elif way.length() < 5.0:
				vel = (vel + way.normalized() * 0.9).limit_length(4.7)
		var next := at + vel * RunSim.TICK
		if sim.horde.terrain.edge(next) > -2.5 or next.distance_to(tower) > 24.0:
			vel = (tower - at).normalized() * 4.0
		m["vel"] = Exact.turned(vel, 0.02 if int(sim.time) % 2 == 0 else -0.02)
		m["at"] = at + (m["vel"] as Vector2) * RunSim.TICK


## A ring grows from the tower. Whoever it reaches loses half of his health, once; one untouched player is enough.
func _wave(sim: RunSim) -> int:
	if sim.time < born + SHOW_SECONDS * 0.6:
		return 0
	var before := progress
	progress += WAVE_SPEED * RunSim.TICK
	var untouched := false
	for slot in sim.players.size():
		var p := sim.players[slot]
		var far := p.pos.distance_to(tower)
		if p.alive and not caught & (1 << slot) and far < progress and far >= before - 0.6 and p.dash_left <= 0.0:
			caught |= 1 << slot
			sim.hurt_player(slot, p.max_hp * 0.5, true, &"wave")
		untouched = untouched or (p.alive and not caught & (1 << slot))
	if not untouched:
		return -1
	return 1 if progress >= goal else 0
