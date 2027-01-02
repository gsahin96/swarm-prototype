class_name MonkHero
extends Hero
## Quick fists with a spinning kick at the end of every four, a flying kick he can use several times in a row (E),
## a dragon of spirit that circles him (R).
## Passive "İç Güç": after every flying kick his fists are faster and harder for a moment.

const FINISHER := 4             ## every fourth blow goes all the way round
const FINISH_POWER := 1.9
const GIANT_SLAYER := 1.7
const EXTRA_ARC := 35.0
const KICK_SECONDS := 0.24
const KICK_SPEED := 27.0        ## about 6.5 m, untouchable on the way
const FOCUS_SECONDS := 2.2
const FOCUS_RATE := 1.32
const FOCUS_POWER := 1.2
const WYRM_EVERY := 0.12
const WYRM_BODY := 3            ## places along its body that hurt
const WYRM_RADIUS := 1.35


func setup(p: PlayerState) -> void:
	p.max_hp = 105.0
	p.hp = 105.0
	p.regen = 0.3
	p.crit = 0.06
	p.aim_range = 4.0


func fire_rate(p: PlayerState) -> float:
	return FOCUS_RATE if p.focus_left > 0.0 else 1.0


func run_speed(p: PlayerState) -> float:
	return p.speed * (1.08 if p.focus_left > 0.0 else 1.0)


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	p.focus_left = maxf(p.focus_left - RunSim.TICK, 0.0)
	if p.dash_left > 0.0:
		var power := sim.blow(slot)
		sim.horde.source = Arsenal.index(&"kick")
		sim.horde.damage_charge(p.pos, p.dash_dir, p.kick_width * Sockets.wide(p, Stones.E), p.kick_damage * power, p.charge_hit, slot)
		sim.horde.loud = false
		if p.dash_left <= RunSim.TICK and p.evolved(&"kick"):
			sim.add_zone(&"whirl", &"kick", slot, p.pos, 3.0 * Sockets.wide(p, Stones.E), p.kick_damage * 0.6, 0.3, 1.8 * Sockets.long(p, Stones.E), true)
	if p.wyrm_left <= 0.0:
		return
	var before := p.wyrm_left
	p.wyrm_left = maxf(p.wyrm_left - RunSim.TICK, 0.0)
	if int(before / WYRM_EVERY) == int(p.wyrm_left / WYRM_EVERY):
		return
	for n in wyrms(p):
		for k in WYRM_BODY:
			sim.blast(slot, &"wyrm", p.pos + wyrm_place(p, sim.time, n, k * 0.55), WYRM_RADIUS * p.area, p.wyrm_damage, 3.0)


static func wyrms(p: PlayerState) -> int:
	return 2 if p.evolved(&"wyrm") else 1


## Where dragon `n` is, seen from the monk, `back` radians behind its head. The view asks the same.
static func wyrm_place(p: PlayerState, time: float, n: int, back: float) -> Vector2:
	var a := time * 3.4 - back
	var far := (4.0 + 1.3 * Exact.sine(a * 0.5 + 0.7)) * (0.7 + 0.3 * p.area)
	return Exact.from_angle(a + n * PI) * far


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	p.strikes += 1
	var last := p.strikes % FINISHER == 0
	var focused := p.focus_left > 0.0
	var arc := 360.0 if last else minf(p.blade_arc + p.extra * EXTRA_ARC, 360.0)
	var far := WarriorHero.reach(p) * (1.25 if last else 1.0)
	p.aim_range = WarriorHero.reach(p) + 1.2
	var power := sim.blow(slot) * (FOCUS_POWER if focused else 1.0)
	sim.horde.source = Arsenal.index(&"fists")
	var hits := sim.horde.damage_arc(p.pos, p.facing, deg_to_rad(arc), far, p.bolt_damage * power * (FINISH_POWER if last else 1.0), GIANT_SLAYER, 6.0 if last else 1.0, slot)
	if last and p.evolved(&"fists"):
		var ahead := Exact.facing(p.facing)
		for n in 1 + p.extra / 2:
			var way := Exact.turned(ahead, (n - (p.extra / 2) * 0.5) * 0.4)
			var i := sim.bolts.launch(p.pos + way * 1.2, way * 17.0, 0.6, p.bolt_damage * 1.6 * power, slot, Bolts.PALM, true)
			if i >= 0:
				sim.bolts.pierce[i] = 1000
				sim.bolts.reach[i] = 1.1 * p.area
				sim.bolts.from[i] = Arsenal.index(&"fists")
	sim.horde.loud = false
	p.steal(mini(hits, 4) * p.lifesteal, &"fists", sim.time)
	sim.swings.append({"slot": slot, "arc": arc, "reach": far, "raging": false, "evolved": p.evolved(&"fists")})


## Feet first at the cursor, through everyone.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var dir := (target(p, c) - p.pos).normalized()
	if dir == Vector2.ZERO:
		dir = Exact.facing(p.facing)
	p.facing = Exact.yaw_of(dir)
	p.dash_left = KICK_SECONDS
	p.dash_speed = KICK_SPEED
	p.dash_dir = dir
	p.charge_hit.clear()
	p.focus_left = FOCUS_SECONDS + KICK_SECONDS
	p.strikes = FINISHER - 1            # he lands in a spinning kick
	p.bolt_wait = minf(p.bolt_wait, KICK_SECONDS)
	sim.leaps.append({"at": p.pos, "dir": dir, "hero": MONK, "by": slot})


func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.wyrm_left = p.wyrm_seconds * p.lasting
	sim.blast(slot, &"wyrm", p.pos, 4.5 * p.area, p.wyrm_damage * 2.0, 12.0)
	sim.bursts.append({"at": p.pos, "radius": 4.5 * p.area, "kind": &"spirit", "by": slot})


func passive_share(p: PlayerState) -> float:
	return clampf(p.focus_left / FOCUS_SECONDS, 0.0, 1.0)


func passive_on(p: PlayerState) -> bool:
	return p.focus_left > 0.0
