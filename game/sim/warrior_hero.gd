class_name WarriorHero
extends Hero
## Wide sword swings, shield charge (E), challenge (R).
## Passive "Savaş Öfkesi": every enemy hit builds rage; a full bar gives a few seconds of full-circle, healing swings.

const RAGE_RATE := 1.25
const RAGE_HEAL := 0.16          ## per enemy hit while raging
const MAX_HEALED_HITS := 5      ## per swing, so a crowd is not endless health
const GIANT_SLAYER := 1.8       ## sword damage against elites and the boss, whom he fights toe to toe
const CHARGE_SECONDS := 0.34
const CHARGE_SPEED := 25.0      ## about 8.5 m, untouchable on the way
const GUARD_SHARE := 0.6        ## damage ignored after the challenge
const TAUNT := 12.0             ## metres by which he seems nearer to every enemy while it lasts
const SHIELD_ARMOR := 4.0       ## health of the charge's shield for every point of armour
const SHIELD_SECONDS := 4.0
const EXTRA_ARC := 35.0         ## degrees for every extra missile others would get
const WAVE_DAMAGE := 0.7        ## the evolved sword's wave, share of a swing


func setup(p: PlayerState) -> void:
	p.max_hp = 120.0
	p.hp = 120.0
	p.regen = 0.2
	p.armor = 0.5                   # matters most early on, where he needs it
	p.aim_range = 4.6


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	p.rage_left = maxf(p.rage_left - RunSim.TICK, 0.0)
	var guarded := p.guard_left
	p.guard_left = maxf(p.guard_left - RunSim.TICK, 0.0)
	if p.guard_left > 0.0 and p.evolved(&"roar") and int(guarded) != int(p.guard_left):
		sim.blast(slot, &"roar", p.pos, 5.5 * Sockets.wide(p, Stones.R), p.roar_damage * 0.4, 9.0)
		sim.roars.append({"at": p.pos, "radius": 5.5 * Sockets.wide(p, Stones.R), "by": slot})
	if p.dash_left > 0.0:
		var power := sim.blow(slot)
		sim.horde.source = Arsenal.index(&"charge")
		sim.horde.damage_charge(p.pos, p.dash_dir, p.charge_width * Sockets.wide(p, Stones.E), p.charge_damage * power, p.charge_hit, slot)
		sim.horde.loud = false
		if p.dash_left <= RunSim.TICK and p.evolved(&"charge"):
			sim.blast(slot, &"charge", p.pos, 5.0 * Sockets.wide(p, Stones.E), p.charge_damage * 2.0, 16.0)
			sim.bursts.append({"at": p.pos, "radius": 5.0 * Sockets.wide(p, Stones.E), "kind": &"quake", "by": slot})


func fire_rate(p: PlayerState) -> float:
	return RAGE_RATE if p.rage_left > 0.0 else 1.0


static func reach(p: PlayerState) -> float:
	return p.blade_reach * (1.0 + (p.area - 1.0) * 0.6)


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var raging := p.rage_left > 0.0
	var arc := 360.0 if raging else minf(p.blade_arc + p.extra * EXTRA_ARC, 360.0)
	var far := reach(p)
	p.aim_range = far + 1.3
	var power := sim.blow(slot)
	sim.horde.source = Arsenal.index(&"blade")
	var hits := sim.horde.damage_arc(p.pos, p.facing, deg_to_rad(arc), far, p.bolt_damage * power, GIANT_SLAYER, 1.5, slot)
	if p.evolved(&"blade"):
		var ahead := Exact.facing(p.facing)
		var n := sim.bolts.launch(p.pos + ahead * 1.2, ahead * 17.0, 0.55, p.bolt_damage * WAVE_DAMAGE * power, slot, Bolts.WAVE, true)
		if n >= 0:
			sim.bolts.pierce[n] = 1000
			sim.bolts.reach[n] = 1.7 * p.area
			sim.bolts.from[n] = Arsenal.index(&"blade")
	sim.horde.loud = false
	sim.swings.append({"slot": slot, "arc": arc, "reach": far, "raging": raging, "evolved": p.evolved(&"blade")})
	var rage_heal := RAGE_HEAL if raging else 0.0
	p.heal_mixed(mini(hits, MAX_HEALED_HITS) * (p.lifesteal + rage_heal), [[&"blade", p.lifesteal], [Care.PASSIVE, rage_heal]])
	if not raging:
		p.rage += hits
		if p.rage >= p.rage_needed:
			p.rage = 0.0
			p.rage_left = p.rage_seconds


## Runs at the cursor behind the shield and knocks everyone aside once. The shield stays up for a while and is as good as
## his health and armour are.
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
	p.shield_to(maxf(p.bare(), p.max_hp * p.charge_shield * 0.01 + p.armor * SHIELD_ARMOR), &"charge")
	p.shield_until = maxf(p.shield_until, sim.time + SHIELD_SECONDS * p.lasting)
	sim.leaps.append({"at": p.pos, "dir": dir, "hero": WARRIOR, "by": slot})


## Drags everyone near to him and shrugs off most damage for a while.
func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.guard_left = p.guard_seconds * p.lasting
	sim.horde.pull_area(p.pos, p.roar_radius * p.area)
	sim.blast(slot, &"roar", p.pos, p.roar_radius * p.area, p.roar_damage)
	sim.roars.append({"at": p.pos, "radius": p.roar_radius * p.area, "by": slot})


func passive_share(p: PlayerState) -> float:
	return p.rage_left / p.rage_seconds if p.rage_left > 0.0 else p.rage / p.rage_needed


func passive_on(p: PlayerState) -> bool:
	return p.rage_left > 0.0
