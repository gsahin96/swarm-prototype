class_name BarbarianHero
extends Hero
## Two axes in quick turns, a leap that splits the ground (E), a fury that cannot be killed (R).
## Passive "Kan Öfkesi": the less health he has left, the faster he strikes and runs. Every enemy hit gives some back.

const FURY_RATE := 0.6         ## extra attack speed with no health left
const FURY_FEET := 0.14
const MAX_HEALED_HITS := 5
const GIANT_SLAYER := 1.6
const LEAP_SECONDS := 0.38
const LEAP_RANGE := 9.0
const EXTRA_ARC := 35.0
const WRATH_RATE := 1.4
const AXES_EVERY := 3           ## evolved: every third swing throws axes
const WAVES := 3                ## evolved leap


func setup(p: PlayerState) -> void:
	p.max_hp = 110.0
	p.hp = 110.0
	p.regen = 0.2
	p.aim_range = 4.4


static func missing(p: PlayerState) -> float:
	return clampf(1.0 - p.hp / p.max_hp, 0.0, 1.0)


func fire_rate(p: PlayerState) -> float:
	return (1.0 + FURY_RATE * missing(p)) * (WRATH_RATE if p.wrath_left > 0.0 else 1.0)


func run_speed(p: PlayerState) -> float:
	return p.speed * (1.0 + FURY_FEET * missing(p))


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	if p.wrath_left > 0.0:
		p.wrath_left -= RunSim.TICK
		if p.wrath_left <= 0.0:
			p.wrath_left = 0.0
			if p.evolved(&"wrath"):
				p.heal(p.max_hp * 0.5, &"wrath")
				sim.blast(slot, &"wrath", p.pos, 7.0 * p.area, p.wrath_damage * 4.0, 18.0)
				sim.bursts.append({"at": p.pos, "radius": 7.0 * p.area, "kind": &"fury", "by": slot})
	if p.dash_left > 0.0 and p.dash_left <= RunSim.TICK:
		quake(sim, slot, p.pos, 1.0)
		if p.evolved(&"slam"):
			for n in WAVES - 1:
				sim.later.append({"time": sim.time + 0.28 * (n + 1), "what": &"quake", "by": slot, "at": p.pos, "size": 1.0 + 0.45 * (n + 1)})


static func quake(sim: RunSim, slot: int, at: Vector2, size: float) -> void:
	var p := sim.players[slot]
	var r := p.slam_radius * Sockets.wide(p, Stones.E) * size
	sim.horde.slow_area(at, r, 1.5)          # first, or a moonstone would find nobody slowed
	sim.blast(slot, &"slam", at, r, p.slam_damage * (1.0 if size == 1.0 else 0.5), 14.0)
	sim.bursts.append({"at": at, "radius": r, "kind": &"quake", "by": slot})


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var wild := p.wrath_left > 0.0
	var arc := 360.0 if wild else minf(p.blade_arc + p.extra * EXTRA_ARC, 360.0)
	var far := WarriorHero.reach(p) * (1.15 if wild else 1.0)
	p.aim_range = far + 1.3
	var power := sim.blow(slot)
	sim.horde.source = Arsenal.index(&"wrath" if wild else &"cleave")
	var hits := sim.horde.damage_arc(p.pos, p.facing, deg_to_rad(arc), far, (p.bolt_damage + p.wrath_damage if wild else p.bolt_damage) * power, GIANT_SLAYER, 1.5, slot)
	sim.horde.loud = false
	p.steal(mini(hits, MAX_HEALED_HITS) * p.lifesteal, &"wrath" if wild else &"cleave", sim.time)
	sim.swings.append({"slot": slot, "arc": arc, "reach": far, "raging": wild, "evolved": p.evolved(&"cleave")})
	p.strikes += 1
	if p.evolved(&"cleave") and p.strikes % AXES_EVERY == 0:
		for n in 4:
			var i := sim.bolts.launch(p.pos, Exact.facing(p.facing + n * PI * 0.5) * 15.0, 0.6, p.bolt_damage * 0.8 * power, slot, Bolts.BLADE, false)
			if i >= 0:
				sim.bolts.pierce[i] = 1000
				sim.bolts.reach[i] = 0.7 * p.area
				sim.bolts.from[i] = Arsenal.index(&"cleave")


## Through the air to the cursor; the ground breaks where he lands.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var way := (target(p, c) - p.pos).limit_length(LEAP_RANGE)
	if way.length() < 0.5:
		way = Exact.facing(p.facing) * 0.5
	p.facing = Exact.yaw_of(way)
	p.dash_left = LEAP_SECONDS - RunSim.TICK * 0.5
	p.dash_dir = way.normalized()
	p.dash_speed = way.length() / LEAP_SECONDS
	sim.leaps.append({"at": p.pos, "dir": p.dash_dir, "hero": BARBARIAN, "by": slot})


## Nothing can kill him while it lasts, see RunSim.hurt_player.
func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.wrath_left = p.wrath_seconds * p.lasting
	sim.roars.append({"at": p.pos, "radius": 5.0, "by": slot})


func passive_share(p: PlayerState) -> float:
	return missing(p)


func passive_on(p: PlayerState) -> bool:
	return missing(p) > 0.5 or p.wrath_left > 0.0
