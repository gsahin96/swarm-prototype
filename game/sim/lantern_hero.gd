class_name LanternHero
extends Hero
## A sickle on a chain that reaps in a wide half circle, a hook that drags a whole line to his feet (E), five walls of light (R).
## Passive "Ruh Feneri": the dead light his lantern. Every soul in it is a little armour and a little damage, for the rest of the run.

const GIANT_SLAYER := 1.7
const EXTRA_ARC := 30.0
const SOUL_NEEDED := 13         ## kills for one soul
const SOUL_ARMOR := 0.11
const SOUL_MIGHT := 0.006
const SOUL_TOP := 60
const HOOK_HALF := 1.1
const HOOK_HOLD := 1.1
const HOOK_SHIELD := 1.6        ## for everyone it brings
const HOOK_SHIELD_TOP := 0.3    ## of full health
const WALL := 0.75              ## half the thickness of a wall
const WALL_AGAIN := 1.1         ## seconds until the same wall can hurt the same enemy again


func setup(p: PlayerState) -> void:
	p.max_hp = 122.0
	p.hp = 122.0
	p.regen = 0.3
	p.armor = 0.5
	p.aim_range = 5.2


func on_kill(p: PlayerState) -> void:
	p.dead += 1
	if p.dead < SOUL_NEEDED or p.soul >= SOUL_TOP:
		return
	p.dead = 0
	p.soul += 1
	p.armor += SOUL_ARMOR
	p.might += SOUL_MIGHT


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	p.strikes += 1
	var far := WarriorHero.reach(p)
	p.aim_range = far + 0.8
	var arc := minf(p.blade_arc + p.extra * EXTRA_ARC, 360.0)
	var power := sim.blow(slot)
	sim.horde.source = Arsenal.index(&"sickle")
	# The blade at the end of the chain bites harder than the chain.
	sim.horde.damage_arc(p.pos, p.facing, deg_to_rad(arc), far, p.bolt_damage * power, GIANT_SLAYER, -2.5, slot)
	sim.horde.loud = false
	if p.evolved(&"sickle"):
		for n in 2:
			var i := sim.bolts.launch(p.pos, Exact.facing(p.facing + (n - 0.5) * 0.9) * 13.0, 0.75, p.bolt_damage * 0.6 * power, slot, Bolts.SKULL, true)
			if i >= 0:
				sim.bolts.homing[i] = 1
				sim.bolts.pierce[i] = 3
				sim.bolts.from[i] = Arsenal.index(&"sickle")
	sim.swings.append({"slot": slot, "arc": arc, "reach": far, "raging": false, "evolved": p.evolved(&"sickle")})


## Flies out in a straight line; on its way back it brings along everybody it has caught.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var dir := (target(p, c) - p.pos).normalized()
	if dir == Vector2.ZERO:
		dir = Exact.facing(p.facing)
	p.facing = Exact.yaw_of(dir)
	var hooks := 3 if p.evolved(&"hook") else 1
	var caught := 0
	for n in hooks:
		var way := Exact.turned(dir, (n - (hooks - 1) * 0.5) * 0.42)
		var power := sim.blow(slot)
		sim.horde.source = Arsenal.index(&"hook")
		caught += sim.horde.reel(p.pos, way, p.hook_reach * (0.75 + 0.25 * p.area), HOOK_HALF * p.area, p.hook_damage * power, HOOK_HOLD * p.lasting, slot)
		sim.horde.loud = false
		sim.threads.append({"from": p.pos + way * p.hook_reach * (0.75 + 0.25 * p.area), "at": p.pos, "by": slot, "kind": &"hook"})
	if caught > 0:
		p.shield_to(maxf(p.shield, minf(p.shield + caught * HOOK_SHIELD, p.max_hp * HOOK_SHIELD_TOP)), &"hook")
		p.shield_until = maxf(p.shield_until, sim.time + 5.0)


## Five walls around him. Whoever walks through one is burnt and can hardly go on.
func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var r := p.wall_radius * (0.7 + 0.3 * p.area)
	var z := sim.add_zone(&"walls", &"walls", slot, p.pos, r, p.wall_damage, 0.1, p.wall_seconds * p.lasting, p.evolved(&"walls"))
	z["hit"] = PackedInt32Array()
	z["again"] = sim.time + WALL_AGAIN
	for other in sim.players:
		if other.alive and other.pos.distance_to(p.pos) < r:
			other.shield_to(maxf(other.shield, minf(other.shield + other.max_hp * 0.15, other.max_hp * 0.5)), &"walls", slot)
			other.shield_until = maxf(other.shield_until, sim.time + 6.0)
	sim.bursts.append({"at": p.pos, "radius": r, "kind": &"spirit", "by": slot})


static func stand(sim: RunSim, z: Dictionary) -> void:
	var slot: int = z["by"]
	var at: Vector2 = z["at"]
	var r: float = z["radius"]
	if sim.time >= float(z["again"]):
		z["again"] = sim.time + WALL_AGAIN
		z["hit"] = PackedInt32Array()
	var hit: PackedInt32Array = z["hit"]
	var power := sim.blow(slot)
	sim.horde.source = Arsenal.index(&"walls")
	sim.horde.damage_ring(at, r - WALL, r + WALL, float(z["damage"]) * power, 0.0, hit, slot)
	sim.horde.loud = false
	z["hit"] = hit
	sim.horde.slow_ring(at, r - WALL, r + WALL, 1.6)


static func fall(sim: RunSim, z: Dictionary) -> void:
	sim.blast(z["by"], &"walls", z["at"], float(z["radius"]) * 1.15, float(z["damage"]) * 1.6, -8.0)
	sim.bursts.append({"at": z["at"], "radius": float(z["radius"]) * 1.15, "kind": &"spirit", "by": z["by"]})


func passive_share(p: PlayerState) -> float:
	return 1.0 if p.soul >= SOUL_TOP else p.dead / float(SOUL_NEEDED)


func passive_on(p: PlayerState) -> bool:
	return p.soul >= SOUL_TOP
