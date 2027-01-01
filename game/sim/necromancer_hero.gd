class_name NecromancerHero
extends Hero
## Souls that hunt on their own, a spear of bone (E), the army of the dead (R).
## Passive "Ölüleri Çağır": every few kills a skeleton rises and fights for him. Whoever it strikes stops to fight back.

const GUARDS := 4               ## how many the passive keeps standing
const GUARD_SECONDS := 16.0
const GUARD_POWER := 1.8       ## times a soul bolt
const SPEAR_SPEED := 27.0


func setup(p: PlayerState) -> void:
	p.max_hp = 95.0
	p.hp = 95.0
	p.bolt_speed = 15.0
	p.bolt_life = 1.15
	p.aim_range = 15.0


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	if p.dead < p.dead_needed:
		return
	var guards := 0
	for d in sim.pets:
		if d["kind"] == &"bones" and d["by"] == slot and d["source"] == &"souls":
			guards += 1
	if guards >= GUARDS:
		p.dead = p.dead_needed      # the next one rises as soon as there is room
		return
	p.dead = 0
	raise(sim, slot, &"souls", GUARD_SECONDS * p.lasting, 1.5)


static func raise(sim: RunSim, slot: int, source: StringName, seconds: float, far: float) -> void:
	var p := sim.players[slot]
	var at := sim.horde.terrain.push((p.pos + Exact.from_angle(sim.fight_rng.randf() * TAU) * far).clampf(-RunSim.ARENA, RunSim.ARENA), 0.5)
	sim.pets.append({"id": sim.next_id(), "kind": &"bones", "by": slot, "at": at, "was": at, "yaw": p.facing, "next": sim.time + 0.5, "foe": -1, "uid": 0, "done": 0.0,
			"source": source, "born": sim.time, "until": sim.time + seconds})
	sim.bursts.append({"at": at, "radius": 1.3, "kind": &"claw", "by": slot})


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	fan(sim, slot, p.bolt_count + p.extra, 26.0, p.facing)


## Goes through everything in its way.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var way := target(p, c) - p.pos
	var yaw := Exact.yaw_of(way) if way.length() > 0.1 else p.facing
	p.facing = yaw
	var power := sim.blow(slot)
	for n in p.spear_count:
		var ahead := Exact.facing(yaw + (n - (p.spear_count - 1) * 0.5) * 0.24)
		var i := sim.bolts.launch(p.pos + ahead * 0.8, ahead * SPEAR_SPEED, 0.6, p.spear_damage * power, slot, Bolts.SPEAR, p.evolved(&"spear"))
		if i >= 0:
			sim.bolts.pierce[i] = 1000
			sim.bolts.reach[i] = 1.05 * p.area
			sim.bolts.splash[i] = 2.0 * p.area if p.evolved(&"spear") else 0.0
			sim.bolts.loud[i] = 1 if sim.horde.loud else 0
			sim.bolts.from[i] = Arsenal.index(&"spear")
	sim.horde.loud = false


func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	for n in p.army_count:
		raise(sim, slot, &"army", p.army_seconds * p.lasting, 2.0 + n % 3)
	sim.bursts.append({"at": p.pos, "radius": 5.0, "kind": &"shadow", "by": slot})


func on_kill(p: PlayerState) -> void:
	p.dead += 1


func passive_share(p: PlayerState) -> float:
	return minf(float(p.dead) / p.dead_needed, 1.0)


func passive_on(p: PlayerState) -> bool:
	return p.dead >= p.dead_needed
