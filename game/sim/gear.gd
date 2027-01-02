class_name Gear
extends RefCounted
## The weapons every class can learn. No state of its own: ranks and timers live in PlayerState,
## whatever stays in the world lives in RunSim.

const PULSE := 6                    ## axes and hammers cut every this many ticks
const FUSE := 1.1
const FLASK_FLIGHT := 0.5
const DIVE := 0.28
const BAT_FLIGHT := 0.42


static func tick(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	for n in range(1, p.weapons.size()):
		var id := p.weapons[n]
		var s := Arsenal.stats(id, p.rank(id))
		if id == &"axes":
			if sim.step % PULSE == 0:
				for k in axe_count(p, s):
					sim.blast(slot, id, p.pos + axe_offset(p, s, k, sim.time), float(s["size"]) * p.area, s["damage"], 2.0)
			continue
		if id == &"golem" or id == &"fairy":            # they look after themselves, see Pets
			continue
		if id == &"trail":
			_trail(sim, slot, s)
			continue
		if id == &"breath" and p.breath_until > sim.time:
			_breathe(sim, slot, s)
		var wait := p.gear_wait[id] - RunSim.TICK * p.haste
		if wait <= 0.0:
			wait = s["every"]
			if not _use(sim, slot, id, s, p.evolved(id)):
				wait = 0.2                      # nobody there: look again soon
		p.gear_wait[id] = wait


static func axe_count(p: PlayerState, s: Dictionary) -> int:
	return int(s["count"]) + p.extra


## Where axe `k` is, seen from its owner. The view asks the same question between ticks.
static func axe_offset(p: PlayerState, s: Dictionary, k: int, time: float) -> Vector2:
	var amount := axe_count(p, s)
	var reach: float = float(s["reach"]) * p.area
	var angle := time * float(s["spin"])
	if p.evolved(&"axes") and k % 2 == 1:          # the inner ring turns the other way
		reach *= 0.58
		angle = -angle
	return Exact.from_angle(angle + k * TAU / amount) * reach


static func hammer_place(h: Dictionary, time: float) -> Vector2:
	var t := time - float(h["born"])
	return (h["from"] as Vector2) + Exact.from_angle(float(h["angle"]) + t * 3.6) * (0.8 + t * 2.3)


## True if it did something.
static func _use(sim: RunSim, slot: int, id: StringName, s: Dictionary, evolved: bool) -> bool:
	var p := sim.players[slot]
	var h := sim.horde
	var amount := int(s.get("count", 1)) + p.extra
	var size: float = float(s.get("size", 0.0)) * p.area
	match id:
		&"lightning":
			var near := h.within(p.pos, 13.0)
			if near.is_empty():
				return false
			for n in amount:
				var j := near[sim.fight_rng.randi() % near.size()]
				_zap(sim, slot, id, Vector2(h.px[j], h.pz[j]), size, s["damage"], int(s.get("chain", 0)))
		&"aura":
			var hits := sim.blast(slot, id, p.pos, size, s["damage"])
			if evolved:
				h.slow_area(p.pos, size, 0.6)
				p.heal(mini(hits, 8) * 0.06, id)
		&"daggers":
			var j := h.nearest(p.pos, 14.0)
			if j < 0:
				return false
			var ahead := Exact.yaw_of(Vector2(h.px[j], h.pz[j]) - p.pos)
			for n in amount:
				var i := _launch(sim, slot, id, ahead + (n - (amount - 1) * 0.5) * 0.16, 19.0, 0.75 if not evolved else 1.5, s["damage"], Bolts.KNIFE, evolved)
				if i >= 0:
					sim.bolts.pierce[i] = s["pierce"]
					sim.bolts.homing[i] = 1 if evolved else 0
		&"hammer":
			var from := sim.fight_rng.randf() * TAU
			for n in amount:
				sim.hammers.append({"id": sim.next_id(), "from": p.pos, "angle": from + n * TAU / amount, "born": sim.time, "until": sim.time + float(s["seconds"]) * p.lasting,
						"size": size, "damage": s["damage"], "by": slot, "evolved": evolved})
		&"keg":
			for n in amount:
				var at := p.pos + Exact.from_angle(sim.fight_rng.randf() * TAU) * (0.0 if n == 0 else 2.4)
				sim.fuses.append({"id": sim.next_id(), "what": &"keg", "at": at, "from": p.pos, "radius": size, "damage": s["damage"], "born": sim.time,
						"lands": sim.time + FUSE + n * 0.12, "by": slot, "evolved": evolved, "seconds": float(s.get("seconds", 0.0)) * p.lasting, "enemy": -1, "uid": 0})
		&"frost":
			sim.blast(slot, id, p.pos, size, s["damage"], 5.0)
			if evolved:
				h.freeze_area(p.pos, size, float(s["seconds"]) * p.lasting)
			else:
				h.slow_area(p.pos, size, float(s["seconds"]) * p.lasting)
			sim.bursts.append({"at": p.pos, "radius": size, "kind": &"winter" if evolved else &"frost", "by": slot})
		&"crossbow":
			for n in amount:
				var i := _launch(sim, slot, id, p.facing + (n - (amount - 1) * 0.5) * 0.2, 25.0, 0.95, s["damage"], Bolts.LANCE, evolved)
				if i >= 0:
					sim.bolts.pierce[i] = 1000
					sim.bolts.reach[i] = size
					sim.bolts.splash[i] = 1.3 * p.area if evolved else 0.0
		&"flask":
			var near := h.within(p.pos, 11.0)
			if near.is_empty():
				return false
			for n in amount:
				var j := near[sim.fight_rng.randi() % near.size()]
				sim.fuses.append({"id": sim.next_id(), "what": &"flask", "at": Vector2(h.px[j], h.pz[j]), "from": p.pos, "radius": size, "damage": s["damage"], "born": sim.time,
						"lands": sim.time + FLASK_FLIGHT, "by": slot, "evolved": evolved, "seconds": float(s["seconds"]) * p.lasting, "enemy": -1, "uid": 0})
		&"raven":
			var near := h.within(p.pos, 13.0)
			if near.is_empty():
				return false
			for n in amount:
				# The toughest of a handful, so everybody is not after the same one.
				var best := near[sim.fight_rng.randi() % near.size()]
				for k in 12:
					var j := near[sim.fight_rng.randi() % near.size()]
					if h.hp[j] > h.hp[best]:
						best = j
				sim.fuses.append({"id": sim.next_id(), "what": &"raven", "at": Vector2(h.px[best], h.pz[best]), "from": p.pos, "radius": maxf(size, 0.7), "damage": s["damage"], "born": sim.time,
						"lands": sim.time + DIVE + n * 0.07, "by": slot, "evolved": evolved, "seconds": 0.0, "enemy": best, "uid": h.uid[best]})
		&"bats":
			var near := h.within(p.pos, 11.0)
			if near.is_empty():
				return false
			for n in amount:
				var j := near[sim.fight_rng.randi() % near.size()]
				if sim.boss and n % 2 == 0 and h.state[Boss.INDEX] == Horde.ALIVE and Vector2(h.px[Boss.INDEX], h.pz[Boss.INDEX]).distance_to(p.pos) < 11.0:
					j = Boss.INDEX
				sim.fuses.append({"id": sim.next_id(), "what": &"bats", "at": Vector2(h.px[j], h.pz[j]), "from": p.pos, "radius": maxf(size, 0.9), "damage": s["damage"], "born": sim.time,
						"lands": sim.time + BAT_FLIGHT + n * 0.05, "by": slot, "evolved": evolved, "seconds": s["heal"], "enemy": j, "uid": h.uid[j]})
		&"chalice":
			var near := h.within(p.pos, size)
			if near.is_empty():
				return false
			var drunk := 0
			while drunk < amount and not near.is_empty():
				var n := sim.fight_rng.randi() % near.size()
				var j := near[n]
				near.remove_at(n)
				drunk += 1
				var at := Vector2(h.px[j], h.pz[j])
				var power := sim.blow(slot)
				h.source = Arsenal.index(id)
				h.damage(j, float(s["damage"]) * power, (p.pos - at).normalized() * 2.0, slot)
				h.loud = false
				sim.threads.append({"from": at, "at": p.pos, "by": slot, "kind": &"feast" if evolved else &"blood"})
			p.steal(drunk * float(s["heal"]), id, sim.time)
			if evolved:
				for other in sim.players:
					if other != p and other.alive and other.pos.distance_to(p.pos) < 9.0:
						other.heal(drunk * float(s["heal"]) * 0.5, id, p)
		&"boomerang":
			var j := h.nearest(p.pos, 15.0)
			if j < 0:
				return false
			var ahead := Exact.yaw_of(Vector2(h.px[j], h.pz[j]) - p.pos)
			for n in amount:
				var i := _launch(sim, slot, id, ahead + (n - (amount - 1) * 0.5) * 0.5, 15.0, 0.62, s["damage"], Bolts.BLADE, evolved)
				if i >= 0:
					sim.bolts.pierce[i] = 1000
					sim.bolts.reach[i] = 0.75 * p.area
					sim.bolts.returning[i] = 1
					sim.bolts.split[i] = 4 if evolved else 0
		&"bouncer":
			var j := h.nearest(p.pos, 14.0)
			if j < 0:
				return false
			var ahead := Exact.yaw_of(Vector2(h.px[j], h.pz[j]) - p.pos)
			for n in amount:
				var i := _launch(sim, slot, id, ahead + (n - (amount - 1) * 0.5) * 0.7, 13.0, 1.3, s["damage"], Bolts.BALL, evolved)
				if i >= 0:
					sim.bolts.bounce[i] = s["bounces"]
					sim.bolts.reach[i] = 0.5
					sim.bolts.splash[i] = size
		&"cavalry":
			var dir := Exact.from_angle(sim.fight_rng.randf() * TAU)
			sim.riders.append({"id": sim.next_id(), "at": p.pos - dir * 17.0, "was": p.pos - dir * 17.0, "dir": dir, "until": sim.time + 2.2, "next": sim.time, "by": slot,
					"size": size, "damage": s["damage"], "evolved": evolved, "hit": PackedInt32Array()})
		&"breath":
			p.breath_until = sim.time + float(s["seconds"]) * p.lasting
		&"icearmor":
			if p.ice_ready:
				return false
			p.ice_ready = true
		&"crescent":
			for n in amount:
				for side: float in [-1.0, 1.0]:
					var i := sim.bolts.launch(p.pos - Vector2(side * n * 1.6, 0), Vector2(side * 15.0, 0), 0.95 if not evolved else 1.2, float(s["damage"]) * sim.blow(slot), slot, Bolts.CRESCENT, evolved)
					if i >= 0:
						sim.bolts.from[i] = Arsenal.index(id)
						sim.bolts.loud[i] = 1 if h.loud else 0
						sim.bolts.pierce[i] = 1000
						sim.bolts.reach[i] = size
					h.loud = false
		&"bell":
			sim.later.append({"time": sim.time + 1.5, "what": &"bell", "by": slot, "at": p.pos})
			sim.warnings_bell.append({"at": p.pos, "by": slot})
		&"vortex":
			for n in amount:
				for side: float in [1.0, -1.0] if evolved else [1.0]:
					var i := _launch(sim, slot, id, side * sim.time * 1.7 + n * TAU / amount, 14.0, 0.85, s["damage"], Bolts.SPHERE, side < 0.0)
					if i >= 0:
						sim.bolts.pierce[i] = 1000
						sim.bolts.reach[i] = 0.45 * p.area
	return true


## Creatures hit harder for the friend of beasts.
static func pet(p: PlayerState) -> float:
	return (1.6 if p.ranks.has(&"beast") else 1.0) * p.tamer


static func _trail(sim: RunSim, slot: int, s: Dictionary) -> void:
	var p := sim.players[slot]
	if p.trail_at != Vector2.INF and p.pos.distance_to(p.trail_at) < 1.3:
		return
	p.trail_at = p.pos
	sim.add_zone(&"trail", &"trail", slot, p.pos, float(s["size"]) * p.area, s["damage"], 0.4, float(s["seconds"]) * p.lasting, p.evolved(&"trail"))


static func _breathe(sim: RunSim, slot: int, s: Dictionary) -> void:
	if sim.step % 12 != 0:
		return
	var p := sim.players[slot]
	var reach: float = float(s["reach"]) * p.area
	var power := sim.blow(slot)
	sim.horde.source = Arsenal.index(&"breath")
	sim.horde.damage_arc(p.pos, p.facing, 1.05, reach, float(s["damage"]) * power, 1.0, 0.5, slot)
	sim.horde.loud = false
	if p.evolved(&"breath"):
		var ahead := p.pos + Exact.facing(p.facing) * reach * 0.55
		sim.horde.slow_area(ahead, reach * 0.45, 0.8)
		if p.breath_until - sim.time < 0.22:
			sim.horde.freeze_area(ahead, reach * 0.45, 1.4)


static func _ride(sim: RunSim) -> void:
	for i in range(sim.riders.size() - 1, -1, -1):
		var r := sim.riders[i]
		if sim.time >= float(r["until"]):
			sim.riders.remove_at(i)
			continue
		var slot: int = r["by"]
		var dir: Vector2 = r["dir"]
		r["was"] = r["at"]
		r["at"] = (r["at"] as Vector2) + dir * 17.0 * RunSim.TICK
		var at: Vector2 = r["at"]
		if sim.step % 2 == 0 and absf(at.x) < Horde.HALF - 6.0 and absf(at.y) < Horde.HALF - 6.0:
			var power := sim.blow(slot) * pet(sim.players[slot])
			sim.horde.source = Arsenal.index(&"cavalry")
			sim.horde.damage_charge(at, dir, r["size"], float(r["damage"]) * power, r["hit"], slot)
			sim.horde.loud = false
		if r["evolved"] and sim.time >= float(r["next"]):
			r["next"] = sim.time + 0.28
			sim.blast(slot, &"cavalry", at - dir * 1.5, 2.4, float(r["damage"]) * 0.35 * pet(sim.players[slot]), 8.0)
			sim.bursts.append({"at": at - dir * 1.5, "radius": 2.4, "kind": &"fire", "by": slot})
			if sim.fight_rng.randf() < 0.12:
				sim.loot.drop(sim, Loot.COIN, at)


static func _launch(sim: RunSim, slot: int, id: StringName, angle: float, speed: float, seconds: float, damage: float, kind: int, evolved: bool) -> int:
	var p := sim.players[slot]
	var i := sim.bolts.launch(p.pos + Exact.facing(angle) * 0.6, Exact.facing(angle) * speed, seconds, damage * sim.blow(slot), slot, kind, evolved)
	if i >= 0:
		sim.bolts.from[i] = Arsenal.index(id)
		sim.bolts.loud[i] = 1 if sim.horde.loud else 0
	sim.horde.loud = false
	return i


static func _zap(sim: RunSim, slot: int, id: StringName, at: Vector2, size: float, damage: float, chain: int) -> void:
	sim.zaps.append({"from": Vector2.INF, "at": at, "evolved": chain > 0, "by": slot})
	sim.blast(slot, id, at, size, damage)
	var struck := PackedInt32Array()
	var from := at
	for n in chain:
		var j := sim.horde.nearest(from, 6.0, struck)
		if j < 0:
			return
		struck.append(sim.horde.uid[j])
		var next := Vector2(sim.horde.px[j], sim.horde.pz[j])
		if next.distance_to(from) > 0.3:
			sim.zaps.append({"from": from, "at": next, "evolved": true, "by": slot})
		sim.blast(slot, id, next, 0.5, damage * 0.6)
		from = next


## Kegs, flasks and birds on their way, and hammers in flight.
static func tick_world(sim: RunSim) -> void:
	_ride(sim)
	for i in range(sim.fuses.size() - 1, -1, -1):
		var f := sim.fuses[i]
		if sim.time < float(f["lands"]):
			continue
		sim.fuses.remove_at(i)
		var slot: int = f["by"]
		var at: Vector2 = f["at"]
		match f["what"]:
			&"keg":
				sim.blast(slot, &"keg", at, f["radius"], f["damage"], 13.0)
				sim.bursts.append({"at": at, "radius": f["radius"], "kind": &"fire", "by": slot})
				if f["evolved"]:
					sim.add_zone(&"fire", &"keg", slot, at, float(f["radius"]) * 0.9, float(f["damage"]) * 0.13, 0.4, f["seconds"], true)
			&"flask":
				sim.add_zone(&"poison", &"flask", slot, at, f["radius"], f["damage"], 0.4, f["seconds"], f["evolved"])
			&"clockbomb": TimeHero.boom(sim, f)
			&"toadking": RocketHero.boom(sim, f)
			&"toadling":
				sim.blast(slot, &"toadking", at, f["radius"], f["damage"], 8.0)
				sim.bursts.append({"at": at, "radius": f["radius"], "kind": &"firework", "by": slot})
			&"bats":
				var j: int = f["enemy"]
				if sim.horde.uid[j] == int(f["uid"]) and sim.horde.state[j] == Horde.ALIVE:
					at = Vector2(sim.horde.px[j], sim.horde.pz[j])
				var bitten := sim.blast(slot, &"bats", at, f["radius"], float(f["damage"]) * pet(sim.players[slot]), 2.0)
				if f["evolved"]:
					sim.horde.slow_area(at, f["radius"], 1.0)
				if bitten > 0:
					sim.players[slot].steal(f["seconds"], &"bats", sim.time)
					sim.threads.append({"from": at, "at": sim.players[slot].pos, "by": slot, "kind": &"bat"})
			&"stone":
				sim.blast(slot, &"trebuchet", at, f["radius"], f["damage"], 14.0)
				sim.bursts.append({"at": at, "radius": f["radius"], "kind": &"quake", "by": RunSim.NOBODY})
			&"raven":
				var j: int = f["enemy"]
				if sim.horde.uid[j] == int(f["uid"]) and sim.horde.state[j] == Horde.ALIVE:
					at = Vector2(sim.horde.px[j], sim.horde.pz[j])
				sim.blast(slot, &"raven", at, f["radius"], float(f["damage"]) * pet(sim.players[slot]), 4.0)
				sim.bursts.append({"at": at, "radius": maxf(f["radius"], 0.9), "kind": &"spirit" if f["evolved"] else &"claw", "by": slot})
	for i in range(sim.hammers.size() - 1, -1, -1):
		var m := sim.hammers[i]
		if sim.time >= float(m["until"]):
			sim.hammers.remove_at(i)
		elif sim.step % PULSE == 0:
			var at := hammer_place(m, sim.time)
			sim.blast(m["by"], &"hammer", at, m["size"], m["damage"], 5.0)
			if m["evolved"] and sim.step % (PULSE * 4) == 0:
				_zap(sim, m["by"], &"hammer", at, 1.6, float(m["damage"]) * 0.7, 0)
