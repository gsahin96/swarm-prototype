class_name BloodHero
extends Hero
## Draws the life out of whoever is near (weapon), sinks into a pool nobody can touch (E), a plague that bursts and feeds him (R).
## Passive "Kan Kadehi": everything he drains fills the cup. When it is full the next draught takes from everybody around him,
## twice as much. What he steals with full health becomes a shield.

const SPLASH := 1.4            ## those beside the victim bleed as well
const SPLASH_SHARE := 0.6
const FEAST_TARGETS := 14
const KING_SHARE := 0.55             ## whoever finds nobody else drinks from the king again, for this much
const FEAST_POWER := 1.8
const FEAST_RANGE := 1.25
const POOL_EVERY := 0.25
const POOL_FEET := 1.3
const POOL_HEAL := 0.35         ## for every enemy in it, at most this many a time
const POOL_MOUTHS := 5
const PLAGUE_SECONDS := 2.6
const PLAGUE_HEAL := 1.6        ## for every enemy it bursts on
const PLAGUE_MOUTHS := 14
const BRIM := 0.25              ## of full health, the shield made of what was too much


func setup(p: PlayerState) -> void:
	p.max_hp = 96.0
	p.hp = 96.0
	p.regen = 0.1
	p.aim_range = 7.5


func run_speed(p: PlayerState) -> float:
	return p.speed * (POOL_FEET if p.pool_left > 0.0 else 1.0)


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	if p.pool_left <= 0.0:
		return
	p.pool_left = maxf(p.pool_left - RunSim.TICK, 0.0)
	p.shelter(0.1, &"pool", slot)
	p.bolt_wait = maxf(p.bolt_wait, 0.12)            # no hands down there
	if p.pool_left <= 0.0 and p.evolved(&"pool"):
		sim.add_zone(&"blood", &"pool", slot, p.pos, p.pool_radius * Sockets.wide(p, Stones.E) * 1.35, p.pool_damage, POOL_EVERY * 2.0, 4.0 * Sockets.long(p, Stones.E), true)


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var feast := p.cup >= p.cup_needed
	var far := p.aim_range * (FEAST_RANGE if feast else 1.0)
	var amount := FEAST_TARGETS if feast else p.bolt_count + p.extra
	var struck := PackedInt32Array()
	var h := sim.horde
	for n in amount:
		var j := h.nearest(p.pos, far, struck)
		if j < 0:
			break
		if n == 0 and sim.boss and sim.victory_at == INF:       # the king first, if he is in reach
			j = sim._prefer_boss(p, j)
		struck.append(h.uid[j])
		var at := Vector2(h.px[j], h.pz[j])
		var id := h.uid[j]
		var power := sim.blow(slot) * (FEAST_POWER if feast else 1.0)
		h.source = Arsenal.index(&"siphon")
		h.damage(j, p.bolt_damage * power, (p.pos - at).normalized() * 1.5, slot)
		h.damage_area(at, SPLASH * p.area, p.bolt_damage * power * SPLASH_SHARE, 0.0, slot, id)
		h.loud = false
		sim.threads.append({"from": at, "at": p.pos, "by": slot, "kind": &"feast" if feast or p.evolved(&"siphon") else &"blood"})
		if p.evolved(&"siphon"):
			sim.bursts.append({"at": at, "radius": 1.5 * p.area, "kind": &"blood", "by": slot})
			h.damage_area(at, 1.5 * p.area, p.bolt_damage * power * 0.4, 1.0, slot, id)
			h.loud = false
	var king := Boss.INDEX
	if sim.boss and struck.has(h.uid[king]) and struck.size() < amount and sim.victory_at == INF:
		var again := amount - struck.size()
		h.source = Arsenal.index(&"siphon")
		h.damage(king, p.bolt_damage * sim.blow(slot) * (FEAST_POWER if feast else 1.0) * KING_SHARE * again, Vector2.ZERO, slot)
		h.loud = false
		for n in again:
			struck.append(h.uid[king])
	var drunk := struck.size() * p.lifesteal * (2.0 if feast else 1.0)
	p.steal(drunk, &"siphon", sim.time, BRIM)
	if p.evolved(&"siphon"):
		for other in sim.players:
			if other != p and other.alive and other.pos.distance_to(p.pos) < 8.0:
				other.heal(drunk * 0.35, &"siphon", p)
	if feast:
		p.cup = 0.0
		sim.bursts.append({"at": p.pos, "radius": 2.4, "kind": &"blood", "by": slot})
	else:
		p.cup += struck.size()


## Down into the blood: untouchable, quick, and whoever stands in it is drained.
func skill(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.pool_left = p.pool_seconds * p.lasting
	p.shelter(p.pool_left, &"pool", slot)
	sim.add_zone(&"pool", &"pool", slot, p.pos, p.pool_radius * p.area, p.pool_damage, POOL_EVERY, p.pool_left, p.evolved(&"pool"))
	sim.bursts.append({"at": p.pos, "radius": p.pool_radius * p.area, "kind": &"blood", "by": slot})


## Everyone in the circle bleeds; a moment later it bursts out of them and into him.
func ultimate(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var at := sim.horde.terrain.keep(target(p, c), 0.5)
	var r := p.plague_radius * p.area
	sim.add_zone(&"plague", &"plague", slot, at, r, p.plague_damage * 0.12, 0.4, PLAGUE_SECONDS, p.evolved(&"plague"))
	sim.horde.slow_area(at, r, PLAGUE_SECONDS + 0.2)        # still slow when it bursts
	sim.later.append({"time": sim.time + PLAGUE_SECONDS, "what": &"plague", "by": slot, "at": at, "size": r, "again": p.evolved(&"plague")})


static func burst(sim: RunSim, slot: int, at: Vector2, r: float, again: bool) -> void:
	var p := sim.players[slot]
	var mouths := 0
	for j in sim.horde.within(at, r):
		if mouths >= PLAGUE_MOUTHS:
			break
		if mouths % 2 == 0:
			sim.threads.append({"from": Vector2(sim.horde.px[j], sim.horde.pz[j]), "at": p.pos, "by": slot, "kind": &"feast"})
		mouths += 1
	sim.blast(slot, &"plague", at, r, p.plague_damage, 6.0)
	sim.bursts.append({"at": at, "radius": r, "kind": &"blood", "by": slot})
	if p.alive:
		p.steal(mouths * PLAGUE_HEAL, &"plague", sim.time, BRIM)
	if again:
		sim.later.append({"time": sim.time + 0.7, "what": &"plague", "by": slot, "at": at, "size": r * 1.35, "again": false})


func passive_share(p: PlayerState) -> float:
	return minf(p.cup / p.cup_needed, 1.0)


func passive_on(p: PlayerState) -> bool:
	return p.cup >= p.cup_needed
