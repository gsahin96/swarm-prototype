class_name MageHero
extends Hero
## Missiles, meteor (E), ice age (R). Passive "Büyü Akışı": casting speeds up the missiles.

const FLOW_SECONDS := 3.0
const FLOW_RATE := 1.5
const METEORS := 3              ## once evolved
const METEOR_GAP := 0.28
const CRATER := 2.4             ## metres whoever a meteor kills is thrown, as Horde._throw counts them


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	p.flow = maxf(p.flow - RunSim.TICK, 0.0)


func fire_rate(p: PlayerState) -> float:
	return FLOW_RATE if p.flow > 0.0 else 1.0


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	fan(sim, slot, p.bolt_count + p.extra, 9.0, p.facing)


func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	# Always where the cursor is: auto aim is for the missiles only.
	var at := target(p, c)
	var evolved := p.evolved(&"meteor")
	p.flow = FLOW_SECONDS
	for n in METEORS if evolved else 1:
		var spot := at + Exact.from_angle(sim.fight_rng.randf() * TAU) * p.meteor_radius * 0.75 if n > 0 else at
		sim.meteors.append({"at": spot, "radius": p.meteor_radius * p.area, "damage": p.meteor_damage,
				"lands": sim.time + RunSim.METEOR_DELAY + n * METEOR_GAP, "by": slot, "burns": evolved})
		sim.warnings.append({"at": spot, "radius": p.meteor_radius * p.area, "delay": RunSim.METEOR_DELAY + n * METEOR_GAP, "by": slot})


func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.flow = FLOW_SECONDS
	burst(sim, slot, p.pos, p.ice_seconds * p.lasting)
	if p.evolved(&"ice"):
		sim.later.append({"time": sim.time + p.ice_seconds * p.lasting, "what": &"ice", "by": slot, "at": p.pos})


static func burst(sim: RunSim, slot: int, at: Vector2, seconds: float) -> void:
	var p := sim.players[slot]
	var r := p.ice_radius * Sockets.wide(p, Stones.R)
	sim.horde.freeze_area(at, r, seconds)
	sim.blast(slot, &"ice", at, r, p.ice_damage)
	sim.novas.append({"at": at, "radius": r, "seconds": seconds, "by": slot})


func passive_share(p: PlayerState) -> float:
	return p.flow / FLOW_SECONDS


func passive_on(p: PlayerState) -> bool:
	return p.flow > 0.0
