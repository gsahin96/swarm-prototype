class_name PriestHero
extends Hero
## Bouncing orbs of light, holy ground (E), miracle (R).
## Passive "İnanç": every hit builds faith; a full bar bursts into light that heals friends and burns foes.

const FAITH_RADIUS := 8.0
const FAITH_HEAL := 0.07        ## share of full health
const FAITH_DAMAGE := 2.2       ## times an orb


func setup(p: PlayerState) -> void:
	p.regen = 0.5
	p.bolt_speed = 15.0
	p.bolt_life = 1.1
	p.aim_range = 14.0


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	p.faith += sim.bolts.struck_by[slot]
	if p.faith >= p.faith_needed:
		p.faith = 0.0
		for other in sim.players:
			if other.alive and other.pos.distance_to(p.pos) < FAITH_RADIUS:
				other.heal(other.max_hp * FAITH_HEAL, Care.PASSIVE, p)
		sim.blast(slot, &"orbs", p.pos, 4.5 * p.area, p.bolt_damage * FAITH_DAMAGE, 5.0)
		sim.bursts.append({"at": p.pos, "radius": 4.5 * p.area, "kind": &"holy", "by": slot})


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	fan(sim, slot, p.bolt_count + p.extra, 22.0, p.facing)


## Holy ground around himself that walks with him (RunSim._tick_zones): friends inside heal, enemies burn.
func skill(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var z := sim.add_zone(&"ward", &"ward", slot, p.pos, p.ward_radius * p.area, p.ward_damage, 0.5,
			p.ward_seconds * p.lasting, p.evolved(&"ward"))
	z["heal"] = p.ward_heal


## Heals and shields everybody near, and puts the fallen back on their feet.
func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	shine(sim, slot, p.pos)
	if p.evolved(&"miracle"):
		sim.later.append({"time": sim.time + 0.7, "what": &"miracle", "by": slot, "at": p.pos})


static func shine(sim: RunSim, slot: int, at: Vector2) -> void:
	var p := sim.players[slot]
	for i in sim.players.size():
		var other := sim.players[i]
		if other.gone or other.pos.distance_to(at) > p.miracle_radius:
			continue
		if not other.alive:
			sim.get_up(i)
		other.heal(other.max_hp * p.miracle_heal, &"miracle", p)
		other.shelter(p.miracle_shield * Sockets.long(p, Stones.R), &"miracle", slot)
	sim.blast(slot, &"miracle", at, p.miracle_radius * Sockets.wide(p, Stones.R), p.miracle_damage, 14.0)
	sim.miracles.append({"at": at, "radius": p.miracle_radius * Sockets.wide(p, Stones.R), "by": slot})


func passive_share(p: PlayerState) -> float:
	return p.faith / p.faith_needed


func passive_on(p: PlayerState) -> bool:
	return p.faith > p.faith_needed * 0.85
