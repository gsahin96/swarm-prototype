class_name Hazards
extends RefCounted
## What the kings fill their place of battle with beside plain blows: rings that run outwards, beams that turn, pools and saws
## that stay, and the edge that closes in. No state of its own: everything lies in sim.hoops, sim.beams, sim.pools and
## sim.closing. All of it is shown before it hurts.

const HOOP_WIDTH := 1.1
const AGAIN := 0.5                  ## seconds until the same beam or pool hurts the same player again


## A ring that runs over the ground. `gaps`: angles where one can pass, each `open` radians to both sides.
static func hoop(sim: RunSim, at: Vector2, speed: float, reach: float, damage: float, gaps: Array = [], open := 0.0) -> void:
	sim.hoops.append({"id": sim.next_id(), "at": at, "r": 1.0, "was": 1.0, "speed": speed, "reach": reach, "damage": damage, "gaps": gaps, "open": open, "caught": 0})


## A beam from the king that turns; for the first `warning` seconds it only shows where it will begin.
static func beam(sim: RunSim, at: Vector2, angle: float, spin: float, length: float, half: float, damage: float, warning: float, seconds: float) -> void:
	sim.beams.append({"id": sim.next_id(), "at": at, "angle": angle, "was": angle, "spin": spin, "length": length, "half": half, "damage": damage,
			"born": sim.time, "from": sim.time + warning, "until": sim.time + warning + seconds, "again": PackedFloat32Array([0, 0, 0, 0, 0])})


## Ground that hurts. `kind`: lava, ink, blood, spore, ice, whirl (drags everybody in) or saw (`vel`: it moves and bounces off the edge).
static func pool(sim: RunSim, kind: StringName, at: Vector2, radius: float, damage: float, warning: float, seconds: float, vel := Vector2.ZERO) -> void:
	sim.pools.append({"id": sim.next_id(), "kind": kind, "at": at, "was": at, "radius": radius, "damage": damage, "born": sim.time, "from": sim.time + warning,
			"until": sim.time + warning + seconds, "vel": vel, "again": PackedFloat32Array([0, 0, 0, 0, 0])})


static func clear(sim: RunSim) -> void:
	sim.hoops.clear()
	sim.beams.clear()
	sim.pools.clear()


static func tick(sim: RunSim) -> void:
	for i in range(sim.hoops.size() - 1, -1, -1):
		var h := sim.hoops[i]
		h["was"] = h["r"]
		h["r"] = float(h["r"]) + float(h["speed"]) * RunSim.TICK
		if float(h["r"]) > float(h["reach"]):
			sim.hoops.remove_at(i)
			continue
		for slot in sim.players.size():
			var p := sim.players[slot]
			if p.alive and not int(h["caught"]) & (1 << slot) and absf(p.pos.distance_to(h["at"]) - float(h["r"])) < HOOP_WIDTH * 0.5 + 0.2 and not through(h, p.pos):
				h["caught"] = int(h["caught"]) | 1 << slot
				sim.hurt_player(slot, h["damage"], false, &"boss")
	for i in range(sim.beams.size() - 1, -1, -1):
		var b := sim.beams[i]
		if sim.time >= float(b["until"]):
			sim.beams.remove_at(i)
			continue
		b["was"] = b["angle"]
		if sim.time < float(b["from"]):
			continue
		b["angle"] = float(b["angle"]) + float(b["spin"]) * RunSim.TICK
		var dir := Exact.from_angle(b["angle"])
		for slot in sim.players.size():
			var way: Vector2 = sim.players[slot].pos - (b["at"] as Vector2)
			var along := way.dot(dir)
			if along > 0.0 and along < float(b["length"]) and absf(way.cross(dir)) < float(b["half"]) + 0.2:
				_hurt(sim, slot, b)
	for i in range(sim.pools.size() - 1, -1, -1):
		var q := sim.pools[i]
		if sim.time >= float(q["until"]):
			sim.pools.remove_at(i)
			continue
		var at: Vector2 = q["at"]
		q["was"] = at
		if sim.time < float(q["from"]):
			continue
		var vel: Vector2 = q["vel"]
		if vel != Vector2.ZERO:
			var next := at + vel * RunSim.TICK
			if sim.horde.terrain.edge(next) > -float(q["radius"]) * 0.8:
				var wall := sim.horde.terrain.outwards(next)
				if vel.dot(wall) > 0.0:
					q["vel"] = vel - wall * vel.dot(wall) * 2.0
			at = next
			q["at"] = at
		for slot in sim.players.size():
			var p := sim.players[slot]
			if not p.alive:
				continue
			var far := p.pos.distance_to(at)
			if q["kind"] == &"whirl" and far < float(q["radius"]) * 2.6 and far > 0.5 and p.dash_left <= 0.0:
				p.pos += (at - p.pos) / far * 2.5 * RunSim.TICK
			if far < float(q["radius"]):
				_hurt(sim, slot, q)
	if sim.closing < INF:
		sim.closing = maxf(sim.closing - 1.3 * RunSim.TICK, sim.closing_to)
		for slot in sim.players.size():
			var p := sim.players[slot]
			if p.alive and p.pos.length() > sim.closing:
				sim.hurt_player(slot, p.max_hp * 0.25 * RunSim.TICK, true, &"lava")       # armour does not help


static func _hurt(sim: RunSim, slot: int, d: Dictionary) -> void:
	var again: PackedFloat32Array = d["again"]
	if sim.time < again[slot] or not sim.players[slot].alive:
		return
	again[slot] = sim.time + AGAIN
	d["again"] = again
	sim.hurt_player(slot, d["damage"], false, &"boss")


## In one of the gaps of a ring?
static func through(h: Dictionary, at: Vector2) -> bool:
	var way: Vector2 = at - (h["at"] as Vector2)
	for a: float in h["gaps"]:
		if Exact.angle_between(Exact.from_angle(a), way) < float(h["open"]):
			return true
	return false
