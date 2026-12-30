class_name WarriorHero
extends Hero
## Wide sword swings, shield charge (E), challenge (R).
## Passive "Savaş Öfkesi": every enemy hit builds rage; a full bar gives a few seconds of full-circle, healing swings.

const RAGE_RATE := 1.25
const RAGE_HEAL := 0.2          ## per enemy hit while raging
const MAX_HEALED_HITS := 5      ## per swing, so a crowd is not endless health
const GIANT_SLAYER := 2.5       ## sword damage against elites and the boss, whom he fights toe to toe
const CHARGE_SECONDS := 0.34
const CHARGE_SPEED := 25.0      ## about 8.5 m, untouchable on the way
const GUARD_SHARE := 0.4        ## damage ignored after the challenge


func setup(p: PlayerState) -> void:
	p.max_hp = 120.0
	p.hp = 120.0
	p.regen = 0.2
	p.armor = 0.0
	p.bolt_damage = 19.0
	p.bolt_interval = 1.0
	p.aim_range = 4.6
	p.skill_cooldown = 8.0


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	p.rage_left = maxf(p.rage_left - RunSim.TICK, 0.0)
	p.guard_left = maxf(p.guard_left - RunSim.TICK, 0.0)
	if p.dash_left > 0.0:
		sim.horde.damage_charge(p.pos, p.dash_dir, p.charge_width, p.charge_damage, p.charge_hit, slot)


func fire_rate(p: PlayerState) -> float:
	return RAGE_RATE if p.rage_left > 0.0 else 1.0


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var raging := p.rage_left > 0.0
	var arc := 360.0 if raging else p.blade_arc
	var hits := sim.horde.damage_arc(p.pos, p.facing, deg_to_rad(arc), p.blade_reach, p.bolt_damage, GIANT_SLAYER, 1.5, slot)
	sim.swings.append({"slot": slot, "arc": arc, "reach": p.blade_reach, "raging": raging})
	p.heal(mini(hits, MAX_HEALED_HITS) * (p.lifesteal + (RAGE_HEAL if raging else 0.0)))
	if not raging:
		p.rage += hits
		if p.rage >= p.rage_needed:
			p.rage = 0.0
			p.rage_left = p.rage_seconds


## Runs at the cursor behind the shield and knocks everyone aside once.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var dir := (target(p, c) - p.pos).normalized()
	if dir == Vector2.ZERO:
		dir = Exact.facing(p.facing)
	p.facing = Exact.yaw_of(dir)
	p.dash_left = CHARGE_SECONDS
	p.dash_speed = CHARGE_SPEED
	p.dash_dir = dir
	p.charge_hit.clear()
	sim.leaps.append({"at": p.pos, "dir": dir, "hero": WARRIOR})


## Drags everyone near to him and shrugs off most damage for a while.
func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.guard_left = p.guard_seconds
	sim.horde.pull_area(p.pos, p.roar_radius)
	sim.horde.damage_area(p.pos, p.roar_radius, p.roar_damage, 0.0, slot)
	sim.roars.append({"at": p.pos, "radius": p.roar_radius})


func passive_share(p: PlayerState) -> float:
	return p.rage_left / p.rage_seconds if p.rage_left > 0.0 else p.rage / p.rage_needed


func passive_on(p: PlayerState) -> bool:
	return p.rage_left > 0.0
