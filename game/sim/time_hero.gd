class_name TimeHero
extends Hero
## Ticking bombs that land among the horde (weapon), a place where time runs differently (E), four seconds taken back (R).
## Passive "Biriken Zaman": whatever his bombs strike fills the hourglass. When it turns, E and R of the whole party come back sooner.

const FLIGHT := 0.4
const FUSE := 0.45
const SAND_NEEDED := 55.0
const SAND_HITS := 6            ## of one bomb count at most
const SAND_GIFT := 1.6          ## seconds off every cooldown
const SAND_RANGE := 14.0
const WARP_EVERY := 0.25
const WARP_HASTE := 0.28        ## see Powers
const WARP_FEET := 0.16
const TRACE_EVERY := 0.25
const TRACE := 16               ## places remembered: four seconds
const FRIEND_RANGE := 14.0


func setup(p: PlayerState) -> void:
	p.max_hp = 95.0
	p.hp = 95.0
	p.regen = 0.3
	p.aim_range = 12.0


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	if p.sand >= SAND_NEEDED:
		p.sand = 0.0
		for other in sim.players:
			if other.alive and other.pos.distance_to(p.pos) < SAND_RANGE:
				other.skill_wait = maxf(other.skill_wait - SAND_GIFT, 0.0)
				other.ult_wait = maxf(other.ult_wait - SAND_GIFT, 0.0)
		sim.bursts.append({"at": p.pos, "radius": 2.6, "kind": &"clock", "by": slot})


## Where everybody was, a quarter of a second apart. Written for the whole party, because he takes them back along.
static func remember(sim: RunSim) -> void:
	if sim.step % int(TRACE_EVERY / RunSim.TICK) != 0 or not sim.players.any(func(p: PlayerState) -> bool: return p.hero == CHRONIST):
		return
	for p in sim.players:
		p.trace.append(Vector3(p.pos.x, p.hp if p.alive else 0.0, p.pos.y))
		if p.trace.size() > TRACE:
			p.trace.remove_at(0)


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var h := sim.horde
	var struck := PackedInt32Array()
	for n in p.bolt_count + p.extra:
		var at := p.pos + Exact.facing(p.facing) * 5.0
		if n == 0 and p.auto_aim:
			var j := h.nearest(p.pos, p.aim_range)
			if j >= 0:
				j = sim._prefer_boss(p, j)
				at = Vector2(h.px[j], h.pz[j])
		elif n > 0:                                 # the others look for a crowd of their own
			var near := h.within(p.pos, p.aim_range * 0.85)
			if near.is_empty():
				break
			var j := near[sim.fight_rng.randi() % near.size()]
			if struck.has(j):
				continue
			struck.append(j)
			at = Vector2(h.px[j], h.pz[j])
		else:
			var j := h.nearest(at, 5.0)
			if j >= 0:
				at = Vector2(h.px[j], h.pz[j])
		sim.fuses.append({"id": sim.next_id(), "what": &"clockbomb", "at": at, "from": p.pos, "radius": p.bolt_splash * p.area, "damage": p.bolt_damage, "born": sim.time,
				"lands": sim.time + FLIGHT + FUSE + n * 0.06, "by": slot, "evolved": p.evolved(&"clockbomb"), "seconds": 0.0, "enemy": -1, "uid": 0})


## A bomb goes off, see Gear.tick_world. An evolved one does it twice.
static func boom(sim: RunSim, f: Dictionary) -> void:
	var slot: int = f["by"]
	var at: Vector2 = f["at"]
	var again: bool = f["evolved"]
	var hits := sim.blast(slot, &"clockbomb", at, f["radius"], f["damage"], 2.0)
	sim.players[slot].sand += mini(hits, SAND_HITS)
	sim.bursts.append({"at": at, "radius": f["radius"], "kind": &"clock", "by": slot})
	if sim.players[slot].evolved(&"clockbomb"):
		sim.horde.slow_area(at, f["radius"], 1.2)
	if again:
		var twin := f.duplicate()
		twin["id"] = sim.next_id()
		twin["evolved"] = false
		twin["from"] = at
		twin["born"] = sim.time
		twin["lands"] = sim.time + FUSE
		sim.fuses.append(twin)


## Time runs slowly for them and quickly for us.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var at := sim.horde.terrain.keep(target(p, c), 0.5)
	at = p.pos + (at - p.pos).limit_length(12.0)
	sim.add_zone(&"warp", &"warp", slot, at, p.warp_radius * p.area, p.warp_damage, WARP_EVERY, p.warp_seconds * p.lasting, p.evolved(&"warp"))


## Back to where he stood four seconds ago, with the health he had then; friends near him get theirs back as well.
func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	sim.blast(slot, &"rewind", p.pos, p.rewind_radius * p.area * 0.8, p.rewind_damage * 0.5, 10.0)
	sim.bursts.append({"at": p.pos, "radius": p.rewind_radius * p.area * 0.8, "kind": &"clock", "by": slot})
	for other in sim.players:
		if not other.alive or (other != p and other.pos.distance_to(p.pos) > FRIEND_RANGE):
			continue
		var best := 0.0
		for past in other.trace:
			best = maxf(best, past.y)
		best = minf(best + other.max_hp * p.rewind_heal, other.max_hp)
		if best > other.hp:
			other.heal((best - other.hp) * (1.0 if other == p else 0.6), &"rewind", null if other == p else p)
	if not p.trace.is_empty():
		var was := p.trace[0]
		var back := sim.horde.terrain.keep(Vector2(was.x, was.z), PlayerState.RADIUS)
		sim.threads.append({"from": p.pos, "at": back, "by": slot, "kind": &"rewind"})
		p.pos = back
		p.prev_pos = back
	p.trace.clear()
	p.shelter(0.8, &"rewind", slot)
	sim.blast(slot, &"rewind", p.pos, p.rewind_radius * p.area, p.rewind_damage, 12.0)
	if p.evolved(&"rewind"):
		sim.horde.freeze_area(p.pos, p.rewind_radius * p.area * 1.3, 2.4 * p.lasting)
		p.skill_wait = 0.0
	sim.bursts.append({"at": p.pos, "radius": p.rewind_radius * p.area, "kind": &"clock", "by": slot})


func passive_share(p: PlayerState) -> float:
	return minf(p.sand / SAND_NEEDED, 1.0)


func passive_on(p: PlayerState) -> bool:
	return p.sand >= SAND_NEEDED * 0.85
