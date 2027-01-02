class_name RocketHero
extends Hero
## A rattling hand gun, and every few shots the toad on the shoulder spits a rocket. Toad traps that bite (E), the king of toads (R).
## Passive "Coşku": enough kills in a short time and nobody can hold the rocketeer any more, quicker feet, quicker fingers.

const ROCKET_EVERY := 7
const ROCKET_POWER := 3.0
const ROCKET_SPLASH := 2.3
const THRILL_NEEDED := 14.0
const THRILL_SECONDS := 4.5
const THRILL_RATE := 1.4
const THRILL_FEET := 1.16
const TRAP_SECONDS := 9.0
const TRAP_REACH := 1.25
const TRAP_RADIUS := 2.5
const TRAP_HOLD := 1.4
const TRAP_ARMS := 0.5          ## seconds in the air
const KING_SPEED := 20.0


func setup(p: PlayerState) -> void:
	p.max_hp = 92.0
	p.hp = 92.0
	p.bolt_speed = 27.0
	p.bolt_life = 0.5
	p.aim_range = 12.5


func fire_rate(p: PlayerState) -> float:
	return THRILL_RATE if p.thrill_left > 0.0 else 1.0


func run_speed(p: PlayerState) -> float:
	return p.speed * (THRILL_FEET if p.thrill_left > 0.0 else 1.0)


func tick(_sim: RunSim, _slot: int, _ran: float) -> void:
	var p := _sim.players[_slot]
	p.thrill_left = maxf(p.thrill_left - RunSim.TICK, 0.0)
	p.thrill = maxf(p.thrill - RunSim.TICK * 1.6, 0.0)


func on_kill(p: PlayerState) -> void:
	p.thrill += 1.0
	if p.thrill >= THRILL_NEEDED:
		p.thrill = 0.0
		p.thrill_left = THRILL_SECONDS


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	p.strikes += 1
	fan(sim, slot, p.bolt_count + p.extra, 5.0, p.facing + (sim.fight_rng.randf() - 0.5) * 0.1)
	if p.strikes % (ROCKET_EVERY - (3 if p.evolved(&"rattler") else 0)) != 0:
		return
	for n in 1 + p.extra / 3:
		var way := Exact.facing(p.facing + n * 0.35)
		var i := sim.bolts.launch(p.pos + way * 0.9, way * 15.0, 0.95, p.bolt_damage * ROCKET_POWER * (1.0 + 0.25 * (p.bolt_count - 1)) * sim.blow(slot), slot, Bolts.ROCKET, p.evolved(&"rattler"))
		if i >= 0:
			sim.bolts.from[i] = Arsenal.index(&"rattler")
			sim.bolts.loud[i] = 1 if sim.horde.loud else 0
			sim.bolts.splash[i] = ROCKET_SPLASH * p.area * (1.3 if p.evolved(&"rattler") else 1.0)
			sim.bolts.reach[i] = 0.45
			sim.bolts.heavy[i] = 1
		sim.horde.loud = false


## Toads thrown in a row across the way to the cursor. Whoever steps on one is bitten, held and blown up.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var at := target(p, c)
	at = p.pos + (at - p.pos).limit_length(11.0)
	var way := (at - p.pos).normalized()
	if way == Vector2.ZERO:
		way = Exact.facing(p.facing)
	for n in p.trap_count:
		var spot := sim.horde.terrain.keep(at + way.orthogonal() * (n - (p.trap_count - 1) * 0.5) * 2.1, 0.5)
		sim.pets.append({"id": sim.next_id(), "kind": &"trap", "by": slot, "at": spot, "was": spot, "yaw": Exact.yaw_of(way), "next": sim.time + TRAP_ARMS, "foe": -1, "uid": 0, "done": 0.0,
				"source": &"chompers", "born": sim.time, "until": sim.time + TRAP_SECONDS * p.lasting, "from": p.pos, "bites": 2 if p.evolved(&"chompers") else 1})


## Called by Pets for every trap, every tick.
static func trap(sim: RunSim, d: Dictionary) -> void:
	if sim.time < float(d["next"]):
		return
	var p := sim.players[d["by"]]
	var at: Vector2 = d["at"]
	if sim.horde.nearest(at, TRAP_REACH + 0.4) < 0:
		return
	var r := TRAP_RADIUS * Sockets.wide(p, Stones.E)
	sim.horde.freeze_area(at, r * 0.75, TRAP_HOLD * Sockets.long(p, Stones.E))
	sim.blast(d["by"], &"chompers", at, r, p.trap_damage, 4.0)
	sim.bursts.append({"at": at, "radius": r, "kind": &"firework", "by": d["by"]})
	d["bites"] = int(d["bites"]) - 1
	d["next"] = sim.time + 0.9
	if int(d["bites"]) <= 0:
		d["until"] = sim.time
		return
	var j := sim.horde.nearest(at, 8.0)             # the evolved one leaps after the next
	if j >= 0:
		d["was"] = at
		d["from"] = at
		d["born"] = sim.time
		d["next"] = sim.time + TRAP_ARMS
		d["at"] = sim.horde.terrain.keep(Vector2(sim.horde.px[j], sim.horde.pz[j]), 0.5)


## The biggest rocket there is. It comes down where the cursor was.
func ultimate(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var at := sim.horde.terrain.keep(target(p, c), 0.5)
	p.facing = Exact.yaw_of(at - p.pos) if at.distance_to(p.pos) > 0.3 else p.facing
	sim.fuses.append({"id": sim.next_id(), "what": &"toadking", "at": at, "from": p.pos, "radius": p.king_radius * p.area, "damage": p.king_damage, "born": sim.time,
			"lands": sim.time + 0.35 + at.distance_to(p.pos) / KING_SPEED, "by": slot, "evolved": p.evolved(&"toadking"), "seconds": 0.0, "enemy": -1, "uid": 0})
	sim.warnings.append({"at": at, "radius": p.king_radius * p.area, "delay": 0.35 + at.distance_to(p.pos) / KING_SPEED, "by": slot, "rock": false})


## Landed, see Gear.tick_world.
static func boom(sim: RunSim, f: Dictionary) -> void:
	var slot: int = f["by"]
	var at: Vector2 = f["at"]
	var r: float = f["radius"]
	sim.blast(slot, &"toadking", at, r, f["damage"], 16.0)
	sim.blast(slot, &"toadking", at, r * 0.5, float(f["damage"]) * 0.5)
	sim.bursts.append({"at": at, "radius": r, "kind": &"firework", "by": slot})
	if not f["evolved"]:
		return
	for n in 6:                                     # and its children
		var near := at + Exact.from_angle(n * TAU / 6.0) * r * 0.85
		sim.fuses.append({"id": sim.next_id(), "what": &"toadling", "at": near, "from": at, "radius": r * 0.5, "damage": float(f["damage"]) * 0.3, "born": sim.time,
				"lands": sim.time + 0.5 + n * 0.12, "by": slot, "evolved": false, "seconds": 0.0, "enemy": -1, "uid": 0})


func passive_share(p: PlayerState) -> float:
	return p.thrill_left / THRILL_SECONDS if p.thrill_left > 0.0 else p.thrill / THRILL_NEEDED


func passive_on(p: PlayerState) -> bool:
	return p.thrill_left > 0.0
