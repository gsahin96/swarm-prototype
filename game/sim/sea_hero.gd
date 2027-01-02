class_name SeaHero
extends Hero
## Arms of the deep rise beside whoever she points at and come down on a whole line (weapon). She plants one wherever she wants
## and calls all of them to strike (E); the idol driven into the ground brings up a ring of them (R).
## Passive "Derinlerin Çocukları": enough blows and another arm grows where she stands. It strikes along with her.

const LENGTH := 4.8
const HALF := 0.95
const GIANT_SLAYER := 1.5
const STANDING := 3             ## arms the passive keeps
const STAND_SECONDS := 14.0
const STAND_REACH := 6.5
const STAND_SHARE := 0.55       ## of her own blow
const TIDE_NEEDED := 26.0
const TIDE_HITS := 5            ## of one blow count at most
const CALL_RADIUS := 2.7
const KRAKEN_EVERY := 0.95
const KRAKEN_HEAL := 1.0
const KRAKEN_MOUTHS := 15
const DRINK := 4                ## enemies a blow may feed her with


func setup(p: PlayerState) -> void:
	p.max_hp = 115.0
	p.hp = 115.0
	p.regen = 0.25
	p.armor = 0.5
	p.aim_range = 8.0


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	if p.tide_hits < TIDE_NEEDED:
		return
	var here := 0
	for d in sim.pets:
		if d["kind"] == &"tentacle" and d["by"] == slot and d["source"] == &"tentacles":
			here += 1
	if here >= STANDING:
		p.tide_hits = TIDE_NEEDED
		return
	p.tide_hits = 0.0
	plant(sim, slot, &"tentacles", p.pos + Exact.from_angle(sim.fight_rng.randf() * TAU) * 1.8, STAND_SECONDS * p.lasting)


static func plant(sim: RunSim, slot: int, source: StringName, at: Vector2, seconds: float) -> void:
	at = sim.horde.terrain.push(sim.horde.terrain.keep(at, 0.6), 0.6)
	sim.pets.append({"id": sim.next_id(), "kind": &"tentacle", "by": slot, "at": at, "was": at, "yaw": 0.0, "next": sim.time + 0.4, "foe": -1, "uid": 0, "done": -9.0,
			"source": source, "born": sim.time, "until": sim.time + seconds})
	sim.bursts.append({"at": at, "radius": 1.2, "kind": &"splash", "by": slot})


## One arm comes down from `at` along `way`. Whoever it strikes feeds her a little.
static func slam(sim: RunSim, slot: int, id: StringName, at: Vector2, way: Vector2, damage: float, evolved: bool) -> int:
	var p := sim.players[slot]
	var part := [&"depths", &"kraken"].find(id) + 1          # E, R or her own weapon
	var area := Sockets.wide(p, part) if part > 0 else p.area
	var long := LENGTH * (0.75 + 0.25 * area) * (1.25 if evolved else 1.0)
	var power := sim.blow(slot)
	sim.horde.source = Arsenal.index(id)
	var hits := sim.horde.damage_beam(at, way, long, HALF * area, damage * power, 4.0, slot)
	sim.horde.loud = false
	if evolved:
		sim.horde.slow_area(at + way * long * 0.6, long * 0.6, 0.8)
	sim.slams.append({"at": at, "dir": way, "length": long, "by": slot, "evolved": evolved})
	if p.alive:
		p.steal(mini(hits, DRINK) * p.lifesteal, &"tentacles", sim.time)
	return hits


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var h := sim.horde
	var evolved := p.evolved(&"tentacles")
	var struck := PackedInt32Array()
	for n in p.bolt_count + p.extra:
		var goal := p.pos + Exact.facing(p.facing) * 3.5
		var j := h.nearest(p.pos, p.aim_range, struck) if n > 0 or p.auto_aim else h.nearest(goal, 4.0)
		if j < 0 and n > 0:
			break
		if j >= 0:
			if n == 0 and p.auto_aim:
				j = sim._prefer_boss(p, j)
			struck.append(h.uid[j])
			goal = Vector2(h.px[j], h.pz[j])
		var way := (goal - p.pos).normalized() if goal.distance_to(p.pos) > 0.2 else Exact.facing(p.facing)
		way = Exact.turned(way, (sim.fight_rng.randf() - 0.5) * 0.5)
		p.tide_hits += mini(slam(sim, slot, &"tentacles", goal - way * LENGTH * 0.45, way, p.bolt_damage, evolved), TIDE_HITS)
	for d in sim.pets:
		if d["kind"] == &"tentacle" and d["by"] == slot and d["source"] == &"tentacles":
			_strike(sim, d, p.bolt_damage * STAND_SHARE)


## A standing arm strikes the nearest enemy within its reach, by itself or because her E says so.
static func _strike(sim: RunSim, d: Dictionary, damage: float, called := &"") -> bool:
	var at: Vector2 = d["at"]
	var j := sim.horde.nearest(at, STAND_REACH)
	if j < 0:
		return false
	var way := (Vector2(sim.horde.px[j], sim.horde.pz[j]) - at).normalized()
	if way == Vector2.ZERO:
		way = Vector2(0, 1)
	d["yaw"] = Exact.yaw_of(way)
	d["done"] = sim.time
	slam(sim, d["by"], called if called != &"" else d["source"], at, way, damage, sim.players[d["by"]].evolved(d["source"]))
	return true


## Called by Pets for every standing arm, every tick. Those of the kraken need no order.
static func stand(sim: RunSim, d: Dictionary) -> void:
	if d["source"] != &"kraken" or sim.time < float(d["next"]):
		return
	var p := sim.players[d["by"]]
	d["next"] = sim.time + (KRAKEN_EVERY / p.haste if _strike(sim, d, p.kraken_damage) else 0.2)


## Another arm at the cursor, and every arm she has strikes at once.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var at := sim.horde.terrain.keep(target(p, c), 0.6)
	at = p.pos + (at - p.pos).limit_length(11.0)
	var r := CALL_RADIUS * p.area
	for n in 3 if p.evolved(&"depths") else 1:
		plant(sim, slot, &"tentacles", at + (Exact.from_angle(n * TAU / 3.0) * 2.2 if p.evolved(&"depths") else Vector2.ZERO), STAND_SECONDS * 0.6 * p.lasting)
	sim.horde.pull_area(at, r * 1.7)
	sim.blast(slot, &"depths", at, r, p.tide_damage, 0.0)
	sim.bursts.append({"at": at, "radius": r, "kind": &"splash", "by": slot})
	for d in sim.pets:
		if d["kind"] == &"tentacle" and d["by"] == slot and d["source"] == &"tentacles" and float(d["born"]) < sim.time:
			_strike(sim, d, p.tide_damage * 0.6, &"depths")


func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var r := p.kraken_radius * p.area
	var hits := sim.blast(slot, &"kraken", p.pos, r, p.kraken_damage * 2.5, 9.0)
	p.steal(mini(hits, KRAKEN_MOUTHS) * KRAKEN_HEAL, &"kraken", sim.time)
	for n in p.kraken_arms:
		plant(sim, slot, &"kraken", p.pos + Exact.from_angle(n * TAU / p.kraken_arms) * r * 0.62, p.kraken_seconds * p.lasting)
	sim.bursts.append({"at": p.pos, "radius": r, "kind": &"splash", "by": slot})
	sim.roars.append({"at": p.pos, "radius": r, "by": slot})


func passive_share(p: PlayerState) -> float:
	return minf(p.tide_hits / TIDE_NEEDED, 1.0)


func passive_on(p: PlayerState) -> bool:
	return p.tide_hits >= TIDE_NEEDED
