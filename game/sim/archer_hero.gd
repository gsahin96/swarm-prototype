class_name ArcherHero
extends Hero
## Piercing arrows, leaping shot (E), rain of arrows (R).
## Passive "Avcı Adımı": after enough running, the next shot holds a giant arrow.

const LEAP_SECONDS := 0.22
const LEAP_SPEED := 27.0        ## about 6 m, untouchable on the way
const LEAP_SPREAD := 11.0
const LEAP_DAMAGE := 0.8        ## share of a normal arrow
const RAIN_EVERY := 0.25


func setup(p: PlayerState) -> void:
	p.max_hp = 90.0
	p.hp = 90.0
	p.bolt_speed = 30.0
	p.bolt_life = 0.72
	p.aim_range = 20.0
	p.crit = 0.1


func tick(sim: RunSim, slot: int, ran: float) -> void:
	var p := sim.players[slot]
	p.stride = minf(p.stride + ran, p.stride_needed)


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var giant := passive_on(p)
	var amount := p.bolt_count + p.extra
	if giant:
		p.stride = 0.0
	fan(sim, slot, amount, 7.0, p.facing, 1.0, amount / 2 if giant else -1)


## Leaps the way the player runs, or away from the cursor, and looses a fan of arrows at the cursor.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var to_aim := (target(p, c) - p.pos).normalized()
	p.dash_left = LEAP_SECONDS
	p.dash_speed = LEAP_SPEED
	p.dash_dir = c.move.normalized() if p.moving else -to_aim
	if to_aim != Vector2.ZERO:
		p.facing = Exact.yaw_of(to_aim)
	sim.bolts.source = Arsenal.index(&"leap")
	fan(sim, slot, p.leap_arrows + p.extra, minf(LEAP_SPREAD, 160.0 / p.leap_arrows), p.facing, LEAP_DAMAGE * p.leap_power)
	sim.bolts.source = -1
	sim.leaps.append({"at": p.pos, "dir": p.dash_dir, "hero": ARCHER, "by": slot})
	if p.evolved(&"leap"):
		sim.blast(slot, &"leap", p.pos, 3.4 * p.area, p.bolt_damage * 2.0, 10.0)
		sim.add_zone(&"fire", &"leap", slot, p.pos, 3.0 * p.area, p.bolt_damage * 0.45, 0.4, 3.0 * p.lasting, true)
		sim.bursts.append({"at": p.pos, "radius": 3.4 * p.area, "kind": &"fire", "by": slot})


func ultimate(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	sim.rains.append({"id": sim.next_id(), "at": target(p, c), "radius": p.rain_radius * p.area, "damage": p.rain_damage,
			"until": sim.time + p.rain_seconds * p.lasting, "seconds": p.rain_seconds * p.lasting, "next": sim.time + 0.3, "by": slot, "fire": p.evolved(&"rain")})


func passive_share(p: PlayerState) -> float:
	return p.stride / p.stride_needed


func passive_on(p: PlayerState) -> bool:
	return p.stride >= p.stride_needed
