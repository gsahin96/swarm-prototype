class_name BarbarianHero
extends Hero
## One axe as big as himself: slow, wide, and whoever it meets leaves the ground (Horde.heave). A leap that shakes everybody
## around off his feet (E), a fury that cannot be killed (R).
## Passive "Kan Öfkesi": the less health he has left, the faster he strikes and runs. Every enemy hit gives some back.

const FURY_RATE := 0.6         ## extra attack speed with no health left
const FURY_FEET := 0.14
const MAX_HEALED_HITS := 8
const GIANT_SLAYER := 1.6
const LEAP_SECONDS := 0.5
const LEAP_RANGE := 9.0
const EXTRA_ARC := 35.0
const WRATH_RATE := 2.1         ## one blow for every turn he makes, see period
const WAVES := 3                ## evolved leap

# What his blows do to those they meet: seconds in the air, metres back.
const AIR := 0.6
const AIR_SHARE := 0.42         ## but never more of the time between two blows than this: they touch the ground in between
const AIR_WRATH := 0.75         ## in his fury they hardly do
const BACK := 3.0
const LEAP_AIR := 0.9           ## next to where he lands
const LEAP_RIM := 0.5           ## at the edge of what it hurts
const SHOCK := 1.4              ## this many times as far the ground still shakes: nobody is hurt there, but everybody stumbles
const SHOCK_AIR := 0.3
const KING_WIDE := 1.6         ## the king is that much nearer than his middle
const RIPPLE_EVERY := 2         ## evolved axe: every second swing breaks the ground
const RIPPLE := 3.4             ## metres beyond his reach
const RIPPLE_SHARE := 0.5
const RIPPLE_LATE := 0.14


func setup(p: PlayerState) -> void:
	p.max_hp = 110.0
	p.hp = 110.0
	p.regen = 0.2
	p.aim_range = 4.5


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
				var near := sim.horde._around(p.pos, 7.0 * p.area)
				sim.blast(slot, &"wrath", p.pos, 7.0 * p.area, p.wrath_damage * 4.0, 0.0)
				_shake_off(sim, near, p.pos, 7.0 * p.area, 0.0, Arsenal.HEFT[&"wrath"] / 60.0)
				sim.bursts.append({"at": p.pos, "radius": 7.0 * p.area, "kind": &"fury", "by": slot})
	if p.dash_left > 0.0 and p.dash_left <= RunSim.TICK:
		quake(sim, slot, p.pos, 1.0)
		if p.evolved(&"slam"):
			for n in WAVES - 1:
				sim.later.append({"time": sim.time + 0.28 * (n + 1), "what": &"quake", "by": slot, "at": p.pos, "size": 1.0 + 0.45 * (n + 1)})


## Seconds from one blow to the next as he is now.
static func period(p: PlayerState) -> float:
	return p.bolt_interval / Hero.of(p.hero).pace(p)


static func quake(sim: RunSim, slot: int, at: Vector2, size: float) -> void:
	var p := sim.players[slot]
	var h := sim.horde
	var r := p.slam_radius * Sockets.wide(p, Stones.E) * size
	h.slow_area(at, r, 1.5)          # first, or a moonstone would find nobody slowed
	var near := h._around(at, r * SHOCK)
	sim.blast(slot, &"slam", at, r, p.slam_damage * (1.0 if size == 1.0 else 0.5), 0.0)
	_shake_off(sim, near, at, r, r * SHOCK, Arsenal.HEFT[&"slam"] / 60.0)
	sim.bursts.append({"at": at, "radius": r, "kind": &"quake", "by": slot})


## Everybody within `r` goes up, the nearer the higher, the dead away from it; from there to `rim` the ground only makes them stumble.
static func _shake_off(sim: RunSim, near: PackedInt32Array, at: Vector2, r: float, rim: float, wait: float) -> void:
	var h := sim.horde
	for i in near:
		var d := Vector2(h.px[i], h.pz[i]) - at
		var off := maxf(d.length() - h.rad[i], 0.0)
		d = d.normalized()
		if off < r:
			h.send(i, d, lerpf(LEAP_AIR, LEAP_RIM, off / r), BACK if h.state[i] != Horde.ALIVE else 0.0, wait)
		elif off < rim:
			h.toss(i, lerpf(SHOCK_AIR, SHOCK_AIR * 0.6, (off - r) / (rim - r)), d * 0.3, (off - r) * 0.03)       # the shock runs outwards


## The ground breaks where the evolved axe went round, and it goes on beyond it.
static func ripple(sim: RunSim, slot: int, at: Vector2, inner: float, outer: float) -> void:
	var h := sim.horde
	var p := sim.players[slot]
	var power := sim.blow(slot)
	h.source = Arsenal.index(&"cleave")
	var struck := PackedInt32Array()
	h.damage_ring(at, inner, outer, p.bolt_damage * RIPPLE_SHARE * power, 0.0, struck, slot)
	sim.horde.loud = false
	for i in h._around(at, outer):
		if struck.has(h.uid[i]):
			h.toss(i, AIR * 0.8, (Vector2(h.px[i], h.pz[i]) - at).normalized() * 0.6)
	sim.bursts.append({"at": at, "radius": outer, "kind": &"ripple", "by": slot})


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var wild := p.wrath_left > 0.0
	var arc := 360.0 if wild else minf(p.blade_arc + p.extra * EXTRA_ARC, 360.0)
	var far := WarriorHero.reach(p) * (1.15 if wild else 1.0)
	p.aim_range = far + (0.3 if sim.boss == null else KING_WIDE)         # he never swings at nobody: the next blow is a long way off
	var power := sim.blow(slot)
	p.strikes += 1
	sim.horde.source = Arsenal.index(&"wrath" if wild else &"cleave")
	var way := 1.0 if wild or p.strikes % 2 == 0 else -1.0
	var air := minf(AIR, period(p) * (AIR_WRATH if wild else AIR_SHARE))
	var hits := sim.horde.heave(p.pos, p.facing, deg_to_rad(arc), far, (p.bolt_damage + p.wrath_damage if wild else p.bolt_damage) * power, GIANT_SLAYER, way, air, BACK, Arsenal.HEFT[&"wrath" if wild else &"cleave"] / 60.0, slot)
	sim.horde.loud = false
	p.steal(mini(hits, MAX_HEALED_HITS) * p.lifesteal, &"wrath" if wild else &"cleave", sim.time)
	sim.swings.append({"slot": slot, "arc": arc, "reach": far, "raging": wild, "evolved": p.evolved(&"cleave"), "way": way, "hits": hits})
	if p.evolved(&"cleave") and p.strikes % RIPPLE_EVERY == 0:
		sim.later.append({"time": sim.time + RIPPLE_LATE, "what": &"ripple", "by": slot, "at": p.pos, "from": far, "to": far + RIPPLE})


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
