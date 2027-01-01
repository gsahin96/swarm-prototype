class_name ShamanHero
extends Hero
## Lightning that jumps from enemy to enemy, totems that strike on their own (E), a storm around him (R).
## Passive "Ataların Öfkesi": lightning fills it; once full the shaman and all his totems shake the ground together.

const JUMP := 5.5               ## metres
const CONE := 0.7               ## radians to either side of where he looks
const SLAM_RADIUS := 4.2
const SLAM_POWER := 2.4         ## times a bolt
const SLAM_HEAL := 0.05
const TOTEM_REACH := 7.5
const TOTEM_EVERY := 0.85
const STORM_EVERY := 0.16
const STORM_RADIUS := 11.0
const STORM_FEET := 1.2


func setup(p: PlayerState) -> void:
	p.regen = 0.5
	p.aim_range = 13.0


func run_speed(p: PlayerState) -> float:
	return p.speed * (STORM_FEET if p.storm_left > 0.0 else 1.0)


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	if p.spirits >= p.spirits_needed:
		p.spirits = 0
		p.heal(p.max_hp * SLAM_HEAL, Care.PASSIVE)
		_shake(sim, slot, p.pos)
		for d in sim.pets:
			if d["kind"] == &"totem" and d["by"] == slot:
				_shake(sim, slot, d["at"])
	if p.storm_left <= 0.0:
		return
	var before := p.storm_left
	p.storm_left = maxf(p.storm_left - RunSim.TICK, 0.0)
	if int(before / STORM_EVERY) == int(p.storm_left / STORM_EVERY):
		return
	var near := sim.horde.within(p.pos, STORM_RADIUS * p.area)
	if near.is_empty():
		return
	var j := near[sim.fight_rng.randi() % near.size()]
	var at := Vector2(sim.horde.px[j], sim.horde.pz[j])
	sim.blast(slot, &"storm", at, 1.6 * p.area, p.storm_damage, 2.0)
	sim.zaps.append({"from": Vector2.INF, "at": at, "evolved": p.evolved(&"storm"), "by": slot})
	if p.evolved(&"storm"):
		sim.horde.slow_area(at, 2.4 * p.area, 1.2)


static func _shake(sim: RunSim, slot: int, at: Vector2) -> void:
	var p := sim.players[slot]
	sim.blast(slot, &"chain", at, SLAM_RADIUS * p.area, p.bolt_damage * SLAM_POWER, 8.0)
	sim.bursts.append({"at": at, "radius": SLAM_RADIUS * p.area, "kind": &"spirit", "by": slot})


## Whoever is closest to where he looks, then on to the next.
func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var h := sim.horde
	var ahead := Exact.facing(p.facing)
	var struck := PackedInt32Array()
	var fine := p.evolved(&"chain")
	for n in p.bolt_count + p.extra:
		var best := -1
		var most := INF
		for j in h.within(p.pos, p.aim_range):
			var way := Vector2(h.px[j], h.pz[j]) - p.pos
			if h.uid[j] in struck or (way.length() > 1.5 and Exact.angle_between(ahead, way) > CONE):
				continue
			if way.length() < most:
				most = way.length()
				best = j
		var from := p.pos
		if best < 0:
			if n == 0:                      # nobody there: it fizzles out in the air
				sim.zaps.append({"from": from, "at": p.pos + ahead * 6.0, "evolved": fine, "by": slot})
			return
		var power := sim.blow(slot)
		for k in p.chain_jumps + 1:
			var at := Vector2(h.px[best], h.pz[best])
			struck.append(h.uid[best])
			sim.zaps.append({"from": from, "at": at, "evolved": fine, "by": slot})
			h.source = Arsenal.index(&"chain")
			h.damage(best, p.bolt_damage * power, (at - from).normalized() * 1.5, slot)
			p.spirits += 1
			from = at
			best = h.nearest(at, JUMP * p.area, struck)
			if best < 0:
				break
		h.loud = false
		if fine:
			sim.blast(slot, &"chain", from, 2.2 * p.area, p.bolt_damage * 1.5, 4.0)
			sim.zaps.append({"from": Vector2.INF, "at": from, "evolved": true, "by": slot})


## Plants a totem at the cursor; the oldest one gives way.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var mine := sim.pets.filter(func(d: Dictionary) -> bool: return d["kind"] == &"totem" and d["by"] == slot)
	while mine.size() >= p.totem_count:
		sim.pets.erase(mine.pop_front())
	var at := sim.horde.terrain.push(p.pos + (target(p, c) - p.pos).limit_length(11.0), 0.6)
	sim.pets.append({"id": sim.next_id(), "kind": &"totem", "by": slot, "at": at, "was": at, "yaw": 0.0, "next": sim.time + 0.3, "foe": -1, "uid": 0, "done": 0.0,
			"source": &"totem", "born": sim.time, "until": sim.time + p.totem_seconds * p.lasting})
	sim.blast(slot, &"totem", at, 2.4 * p.area, p.totem_damage, 8.0)
	sim.bursts.append({"at": at, "radius": 2.4 * p.area, "kind": &"quake", "by": slot})


func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.storm_left = p.storm_seconds * p.lasting


func passive_share(p: PlayerState) -> float:
	return minf(float(p.spirits) / p.spirits_needed, 1.0)


func passive_on(p: PlayerState) -> bool:
	return p.spirits > p.spirits_needed * 0.85 or p.storm_left > 0.0
