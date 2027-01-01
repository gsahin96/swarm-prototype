class_name DruidHero
extends Hero
## Thorns that break out of the ground in a line, roots that hold a crowd (E), the shape of a bear (R).
## Passive "Şifa Çiçekleri": every few kills a flower opens; whoever steps on it is healed, friends too.

const STEP := 2.1               ## metres between two thorns of a line
const THORN_RADIUS := 1.35
const FLOWERS := 6              ## most lying around
const BEAR_RATE := 1.45
const BEAR_FEET := 1.12
const BEAR_HIDE := 0.6          ## shield, share of full health
const BEAR_REACH := 3.7
const BEAR_ARC := 180.0
const BEAR_HEAL := 0.18         ## per enemy hit
const ROAR_EVERY := 2.5


func setup(p: PlayerState) -> void:
	p.max_hp = 105.0
	p.hp = 105.0
	p.regen = 0.5
	p.aim_range = 7.5


func fire_rate(p: PlayerState) -> float:
	return BEAR_RATE if p.bear_left > 0.0 else 1.0


func run_speed(p: PlayerState) -> float:
	return p.speed * (BEAR_FEET if p.bear_left > 0.0 else 1.0)


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	if p.blossoms >= p.blossoms_needed:
		p.blossoms = 0
		if sim.loot.items.filter(func(d: Dictionary) -> bool: return d["kind"] == Loot.FLOWER).size() < FLOWERS:
			sim.loot.drop(sim, Loot.FLOWER, sim.horde.terrain.push(p.pos + Exact.from_angle(sim.fight_rng.randf() * TAU) * 3.5, 0.8), slot, Care.PASSIVE)
	if p.bear_left <= 0.0:
		return
	var before := p.bear_left
	p.bear_left = maxf(p.bear_left - RunSim.TICK, 0.0)
	if p.bear_left > 0.0 and p.evolved(&"bear") and int(before / ROAR_EVERY) != int(p.bear_left / ROAR_EVERY):
		sim.blast(slot, &"bear", p.pos, 6.5 * p.area, p.bear_damage * 0.6, 5.0)
		sim.horde.root_area(p.pos, 6.5 * p.area, 1.0)
		sim.roars.append({"at": p.pos, "radius": 6.5 * p.area, "by": slot})


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	if p.bear_left > 0.0:
		var far := BEAR_REACH * (1.0 + (p.area - 1.0) * 0.6)
		p.aim_range = far + 1.3
		sim.horde.source = Arsenal.index(&"bear")
		var hits := sim.horde.damage_arc(p.pos, p.facing, deg_to_rad(BEAR_ARC), far, p.bear_damage * sim.blow(slot), 2.0, 3.0, slot)
		sim.horde.loud = false
		p.heal(mini(hits, 5) * BEAR_HEAL, &"bear")
		sim.swings.append({"slot": slot, "arc": BEAR_ARC, "reach": far, "raging": false, "evolved": true})
		return
	p.aim_range = STEP * p.thorn_reach + 1.2
	var power := sim.blow(slot)
	sim.horde.loud = false
	var arms := p.bolt_count + p.extra
	for n in arms:
		var ahead := Exact.facing(p.facing + (n - (arms - 1) * 0.5) * 0.5)
		for k in p.thorn_reach:
			sim.later.append({"time": sim.time + 0.05 * k, "what": &"thorn", "by": slot, "at": p.pos + ahead * STEP * (k + 1), "damage": p.bolt_damage * power})


static func thorn(sim: RunSim, slot: int, at: Vector2, damage: float) -> void:
	var p := sim.players[slot]
	var r := THORN_RADIUS * p.area
	sim.horde.source = Arsenal.index(&"brambles")
	sim.horde.damage_area(at, r, damage, 2.0, slot)
	if p.evolved(&"brambles"):
		sim.horde.slow_area(at, r * 1.3, 1.4)
	sim.thorns.append({"at": at, "radius": r, "evolved": p.evolved(&"brambles"), "by": slot})


## Roots at the cursor hold everyone but the giants' king.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var at := p.pos + (target(p, c) - p.pos).limit_length(12.0)
	grow(sim, slot, at, 1.0)
	if p.evolved(&"vines"):
		for n in 2:
			sim.later.append({"time": sim.time + p.vine_seconds * p.lasting * 0.6 * (n + 1), "what": &"vines", "by": slot,
					"at": (at + Exact.from_angle(sim.fight_rng.randf() * TAU) * p.vine_radius * 1.3).clampf(-RunSim.ARENA, RunSim.ARENA)})


static func grow(sim: RunSim, slot: int, at: Vector2, size: float) -> void:
	var p := sim.players[slot]
	var r := p.vine_radius * p.area * size
	sim.add_zone(&"vines", &"vines", slot, at, r, p.vine_damage, 0.5, p.vine_seconds * p.lasting, p.evolved(&"vines"))
	sim.horde.root_area(at, r, 0.6)


func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.bear_left = p.bear_seconds * p.lasting
	p.shield_to(maxf(p.shield, p.max_hp * BEAR_HIDE), &"bear")
	p.shield_until = maxf(p.shield_until, sim.time + p.bear_left)
	p.bolt_wait = minf(p.bolt_wait, 0.15)
	sim.blast(slot, &"bear", p.pos, 5.0 * p.area, p.bear_damage, 12.0)
	sim.roars.append({"at": p.pos, "radius": 5.0 * p.area, "by": slot})


func on_kill(p: PlayerState) -> void:
	p.blossoms += 1


func passive_share(p: PlayerState) -> float:
	return minf(float(p.blossoms) / p.blossoms_needed, 1.0)


func passive_on(p: PlayerState) -> bool:
	return p.bear_left > 0.0
