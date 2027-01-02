class_name Pets
extends RefCounted
## The stone golem and the forest fairy, the necromancer's skeletons and the shaman's totems. One entry in sim.pets each:
## {id, kind, by, at, was, yaw, next (may strike again), foe (index), uid, done (damage so far)}
## Skeletons and totems also have source (whose weapon the damage counts for), born and until.

const GOLEM_SPEED := 5.0
const FAIRY_SPEED := 9.5
const LEASH := 11.0
const FAIRY_REACH := 2.8            ## gathers crystals this far
const BONES_SPEED := 6.4
const BONES_EVERY := 0.75
const BONES_RADIUS := 1.35


static func tick(sim: RunSim) -> void:
	for slot in sim.players.size():
		var p := sim.players[slot]
		for kind: StringName in [&"golem", &"fairy"]:
			if p.ranks.has(kind) and p.alive and _find(sim, slot, kind) < 0:
				sim.pets.append({"id": sim.next_id(), "kind": kind, "by": slot, "at": p.pos + Vector2(1.5, 1.0), "was": p.pos, "yaw": 0.0, "next": 0.0, "foe": -1, "uid": 0, "done": 0.0})
	for i in range(sim.pets.size() - 1, -1, -1):
		var d := sim.pets[i]
		if d.has("until") and (sim.time >= float(d["until"]) or sim.players[d["by"]].gone):
			sim.pets.remove_at(i)
			if d["source"] == &"army" and sim.players[d["by"]].evolved(&"army"):
				sim.blast(d["by"], &"army", d["at"], 2.4, sim.players[d["by"]].army_damage * 2.0, 8.0)
				sim.bursts.append({"at": d["at"], "radius": 2.4, "kind": &"spirit", "by": d["by"]})
			continue
		match d["kind"]:
			&"bones": _bones(sim, d)
			&"totem": _totem(sim, d)
			&"trap": RocketHero.trap(sim, d)
			&"tentacle": SeaHero.stand(sim, d)
			_: _move(sim, d)


## A skeleton runs at the closest enemy near its master and hacks away.
static func _bones(sim: RunSim, d: Dictionary) -> void:
	var p := sim.players[d["by"]]
	var h := sim.horde
	var at: Vector2 = d["at"]
	d["was"] = at
	if (sim.step + int(d["id"])) % 12 == 0:
		var j := h.nearest(at, 8.0)
		if j < 0 or Vector2(h.px[j], h.pz[j]).distance_to(p.pos) > LEASH + 2.0:
			j = h.nearest(p.pos, LEASH)
		d["foe"] = j
		d["uid"] = h.uid[j] if j >= 0 else 0
	var foe: int = d["foe"]
	var alive := foe >= 0 and h.uid[foe] == int(d["uid"]) and h.state[foe] == Horde.ALIVE
	var goal := Vector2(h.px[foe], h.pz[foe]) if alive else p.pos + Exact.from_angle(float(int(d["id"]) % 7) * 0.9 + sim.time * 0.3) * 2.6
	var way := goal - at
	var far := way.length()
	var close := 0.9 + (h.rad[foe] if alive else 0.0)
	if far > close:
		at = h.terrain.push(at + way / far * minf(BONES_SPEED * RunSim.TICK, far - close * 0.9), 0.4)
		d["at"] = at
	if far > 0.1:
		d["yaw"] = Exact.yaw_of(way)
	if alive and sim.time >= float(d["next"]) and far < close + 0.6:
		d["next"] = sim.time + BONES_EVERY / p.haste
		var hurt := p.army_damage if d["source"] == &"army" else p.bolt_damage * NecromancerHero.GUARD_POWER
		sim.blast(d["by"], d["source"], at + way.normalized() * 0.7, BONES_RADIUS * (Sockets.wide(p, Stones.R) if d["source"] == &"army" else p.area), hurt * Gear.pet(p), 3.0)
		if foe / Horde.SEG < EnemyTypes.ELITE:        # busy with the skeleton instead of its master
			h.hold[foe] = maxf(h.hold[foe], h.now + 0.8)


## A totem stands still and hits whoever comes close.
static func _totem(sim: RunSim, d: Dictionary) -> void:
	var p := sim.players[d["by"]]
	if sim.time < float(d["next"]):
		return
	var area := Sockets.wide(p, Stones.E)
	var j := sim.horde.nearest(d["at"], ShamanHero.TOTEM_REACH * area)
	if j < 0:
		return
	d["next"] = sim.time + ShamanHero.TOTEM_EVERY / p.haste / (2.0 if p.storm_left > 0.0 and p.evolved(&"storm") else 1.0)
	var at := Vector2(sim.horde.px[j], sim.horde.pz[j])
	d["yaw"] = Exact.yaw_of(at - (d["at"] as Vector2))
	sim.blast(d["by"], &"totem", at, 1.9 * area, p.totem_damage * Gear.pet(p), 5.0)
	if p.evolved(&"totem"):
		sim.horde.slow_area(at, 2.4 * area, 1.5)
	sim.zaps.append({"from": d["at"], "at": at, "evolved": p.evolved(&"totem"), "by": d["by"]})
	sim.bursts.append({"at": at, "radius": 1.9 * area, "kind": &"claw", "by": d["by"]})


static func _find(sim: RunSim, slot: int, kind: StringName) -> int:
	for i in sim.pets.size():
		if sim.pets[i]["by"] == slot and sim.pets[i]["kind"] == kind:
			return i
	return -1


static func _move(sim: RunSim, d: Dictionary) -> void:
	var p := sim.players[d["by"]]
	var h := sim.horde
	var kind: StringName = d["kind"]
	var golem := kind == &"golem"
	var s := Arsenal.stats(kind, p.rank(kind))
	var evolved := p.evolved(kind)
	var at: Vector2 = d["at"]
	d["was"] = at
	if (sim.step + int(d["id"])) % 14 == 0:
		_choose(sim, d, p, golem)
	var foe: int = d["foe"]
	var alive := foe >= 0 and h.uid[foe] == int(d["uid"]) and h.state[foe] == Horde.ALIVE
	var goal := Vector2(h.px[foe], h.pz[foe]) if alive else p.pos + Exact.from_angle(sim.time * 0.8 + float(d["by"])) * 2.0
	var way := goal - at
	var far := way.length()
	var size: float = float(s["size"]) * p.area
	var close := size * 0.7 if golem else 0.5
	var speed := (GOLEM_SPEED if golem else FAIRY_SPEED) * (1.25 if evolved else 1.0)
	if far > close:
		at += way / far * minf(speed * RunSim.TICK, far - close * 0.9)
		if golem:
			at = h.terrain.push(at, 0.7)
		d["at"] = at
		d["yaw"] = Exact.yaw_of(way)
	if alive and sim.time >= float(d["next"]) and far < close + 0.8:
		d["next"] = sim.time + float(s["every"]) / p.haste
		var before := h.dealt
		sim.blast(d["by"], kind, at + way.normalized() * 0.6, size, float(s["damage"]) * Gear.pet(p), 9.0 if golem else 7.0)
		d["done"] = float(d["done"]) + h.dealt - before
		if golem:
			sim.bursts.append({"at": at + way.normalized() * 0.6, "radius": size, "kind": &"quake" if evolved else &"claw", "by": d["by"]})
		d["foe"] = -1 if not golem else foe
	if golem:
		return
	if (sim.step + int(d["id"])) % 6 == 0:
		for i in sim.gems.count:
			if sim.gems.owner[i] < 0 and sim.gems.pos[i].distance_squared_to(at) < FAIRY_REACH * FAIRY_REACH:
				sim.gems.owner[i] = d["by"]
	if evolved and float(d["done"]) > 900.0 * Waves.hp_scale(minf(sim.time, Waves.RUN_SECONDS)):
		d["done"] = 0.0
		sim.loot.drop(sim, Loot.POTION, at, d["by"], &"fairy")


## The golem goes for the toughest, the fairy for whoever is close.
static func _choose(sim: RunSim, d: Dictionary, p: PlayerState, golem: bool) -> void:
	var h := sim.horde
	var best := -1
	if golem:
		for j in h.within(p.pos, LEASH):
			if best < 0 or h.hp[j] > h.hp[best]:
				best = j
	else:
		best = h.nearest(d["at"], 7.0)
		if best >= 0 and Vector2(h.px[best], h.pz[best]).distance_to(p.pos) > LEASH:
			best = -1
	d["foe"] = best
	d["uid"] = h.uid[best] if best >= 0 else 0
