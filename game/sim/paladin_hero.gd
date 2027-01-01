class_name PaladinHero
extends Hero
## A mace that breaks the ground in front of him, a thrown shield that leaps from foe to foe (E), a fortress of light (R).
## Passive "Kutsal Yemin": his armour gives weight to the mace, and enough hits put a shield around him and his friends.

const OATH_RADIUS := 9.0
const OATH_SHIELD := 0.12       ## share of full health
const OATH_HITS := 5            ## of one blow count at most, or a crowd would keep him whole for ever
const OATH_SECONDS := 6.0
const ARMOR_POWER := 0.04       ## damage for every point of armour
const GIANT_SLAYER := 1.7
const AFTERSHOCK := 0.6         ## what smashes further ahead are worth
const CATCH := 1.0              ## shield for every enemy the thrown one strikes
const CATCH_TOP := 0.2          ## share of full health it can add up to
const FORT_SHARE := 0.5         ## damage that does not get into the fortress


func setup(p: PlayerState) -> void:
	p.max_hp = 110.0
	p.hp = 110.0
	p.regen = 0.2
	p.armor = 0.5
	p.aim_range = 4.4


static func weight(p: PlayerState) -> float:
	return 1.0 + p.armor * ARMOR_POWER


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	var caught := sim.bolts.struck_by[slot]
	if caught > 0:
		var most := maxf(p.shield, p.max_hp * CATCH_TOP)
		p.shield_to(minf(p.shield + CATCH * caught, most), &"discus")
		p.shield_until = maxf(p.shield_until, sim.time + 5.0)
		p.oath += caught
	if p.oath < p.oath_needed:
		return
	p.oath = 0.0
	for other in sim.players:
		if other.alive and other.pos.distance_to(p.pos) < OATH_RADIUS:
			other.shield_to(maxf(other.shield, minf(other.shield + other.max_hp * OATH_SHIELD, other.max_hp * 0.6)), Care.PASSIVE, slot)
			other.shield_until = maxf(other.shield_until, sim.time + OATH_SECONDS)
	sim.blast(slot, &"mace", p.pos, 4.0 * p.area, p.bolt_damage * 1.2 * weight(p), 4.0)
	sim.bursts.append({"at": p.pos, "radius": 4.0 * p.area, "kind": &"holy", "by": slot})


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	p.aim_range = p.smash_reach + p.smash_radius * p.area + 0.5
	smash(sim, slot, 0, p.facing)
	var arms := [0.0, -0.75, 0.75] if p.evolved(&"mace") else [0.0]
	var more := p.bolt_count - 1 + p.extra + (1 if p.evolved(&"mace") else 0)
	for a: float in arms:
		for n in more:
			sim.later.append({"time": sim.time + 0.1 * (n + 1), "what": &"smash", "by": slot, "at": p.pos, "yaw": p.facing + a, "n": n + 1})


## Smash number `n`, each further ahead than the one before.
static func smash(sim: RunSim, slot: int, n: int, yaw: float, from := Vector2.INF) -> void:
	var p := sim.players[slot]
	var r := p.smash_radius * p.area * (1.0 if n == 0 else 0.8)
	var at := (p.pos if from == Vector2.INF else from) + Exact.facing(yaw) * (p.smash_reach + r * 1.35 * n)
	var power := sim.blow(slot) * weight(p) * (1.0 if n == 0 else AFTERSHOCK)
	sim.horde.source = Arsenal.index(&"mace")
	p.oath += mini(sim.horde.damage_area(at, r, p.bolt_damage * power, 1.0, slot, -1, GIANT_SLAYER), OATH_HITS)
	sim.horde.loud = false
	sim.bursts.append({"at": at, "radius": r, "kind": &"smite", "by": slot})


## Flies at the cursor, leaps on from everyone it strikes, and comes back to his arm.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var dir := (target(p, c) - p.pos).normalized()
	if dir == Vector2.ZERO:
		dir = Exact.facing(p.facing)
	p.facing = Exact.yaw_of(dir)
	for n in p.discus_count:
		var way := Exact.turned(dir, (n - (p.discus_count - 1) * 0.5) * 0.5)
		var i := sim.bolts.launch(p.pos + way * 0.8, way * 20.0, 0.6, p.discus_damage * sim.blow(slot) * weight(p), slot, Bolts.SHIELD, p.evolved(&"discus"))
		if i >= 0:
			sim.bolts.from[i] = Arsenal.index(&"discus")
			sim.bolts.loud[i] = 1 if sim.horde.loud else 0
			sim.bolts.bounce[i] = p.discus_bounces
			sim.bolts.returning[i] = 1
			sim.bolts.reach[i] = 0.75 * p.area
		sim.horde.loud = false


## Holds where he stands: friends inside take half, missiles go out at its edge, enemies burn and can hardly move.
func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	sim.add_zone(&"fort", &"fort", slot, p.pos, p.fort_radius * p.area, p.fort_damage, 0.5, p.fort_seconds * p.lasting, p.evolved(&"fort"))
	sim.blast(slot, &"fort", p.pos, p.fort_radius * p.area, p.fort_damage * 2.0, 16.0)
	sim.miracles.append({"at": p.pos, "radius": p.fort_radius * p.area, "by": slot})


func passive_share(p: PlayerState) -> float:
	return minf(p.oath / p.oath_needed, 1.0)


func passive_on(p: PlayerState) -> bool:
	return p.oath > p.oath_needed * 0.85
