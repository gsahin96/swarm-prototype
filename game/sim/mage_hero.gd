class_name MageHero
extends Hero
## Missiles, meteor (E), ice age (R). Passive "Büyü Akışı": casting speeds up the missiles.

const FLOW_SECONDS := 3.0
const FLOW_RATE := 1.5


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	p.flow = maxf(p.flow - RunSim.TICK, 0.0)


func fire_rate(p: PlayerState) -> float:
	return FLOW_RATE if p.flow > 0.0 else 1.0


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	fan(sim, slot, p.bolt_count, 9.0, p.facing)


func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	# Always where the cursor is: auto aim is for the missiles only.
	var at := target(p, c)
	p.flow = FLOW_SECONDS
	sim.meteors.append({"at": at, "radius": p.meteor_radius, "damage": p.meteor_damage,
			"lands": sim.time + RunSim.METEOR_DELAY, "by": slot})
	sim.warnings.append({"at": at, "radius": p.meteor_radius})


func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.flow = FLOW_SECONDS
	sim.horde.freeze_area(p.pos, p.ice_radius, p.ice_seconds)
	sim.horde.damage_area(p.pos, p.ice_radius, p.ice_damage, 0.0, slot)
	sim.novas.append({"at": p.pos, "radius": p.ice_radius, "seconds": p.ice_seconds})


func passive_share(p: PlayerState) -> float:
	return p.flow / FLOW_SECONDS


func passive_on(p: PlayerState) -> bool:
	return p.flow > 0.0
