class_name Structure
extends RefCounted
## The great structure of a map: stand on its ring to wake it up. The keep has none, and at the king's place all of them are silent.

const RADIUS := 3.4
## By map: seconds of standing, and seconds of rest afterwards.
const NEED: Array[float] = [3.0, 0.0, 2.2, 0.0, 0.5, 2.8, 2.4, 2.4, 2.6]
const REST: Array[float] = [60.0, 0.0, 48.0, 0.0, 7.0, 75.0, 52.0, 62.0, 55.0]
const FIRST := 20.0                 ## none of them works before that
const FOUNTAIN_HEAL := 0.5
const FIRE_SECONDS := 30.0          ## the trebuchet
const FIRE_EVERY := 0.55
const POWDER_EVERY := 45.0
const FREEZE_RADIUS := 24.0
const FREEZE_SECONDS := 3.5
const WIND_SPEED := 32.0            ## the gates of the isles throw people over the clouds
const WIND_RADIUS := 6.5
const LIGHT_SECONDS := 10.0         ## the lighthouse: two turns
const LIGHT_SPIN := 1.257
const LIGHT_AT := Vector2(0, -39)
const HAND_SECONDS := 6.0           ## the hand of the great clock: one turn and a half
const HAND_SPIN := 1.571
const DANCE_RADIUS := 25.0
const DANCE_SECONDS := 5.0
const BELL_RADIUS := 24.0
const BELL_STROKES := 3

const SPOTS := [[Vector2.ZERO], [Vector2.ZERO], [Vector2(-25, 3), Vector2(25, -3)], [],
		[Vector2(0, -6), Vector2(0, -28), Vector2(30, -8), Vector2(20, 26), Vector2(-20, 26), Vector2(-30, -8)],
		[Vector2(0, -28)], [Vector2.ZERO], [Vector2(-17, 0), Vector2(17, 0)], [Vector2(0, -8)]]

var kind := 0
var shut := false
var charge := PackedFloat32Array()      ## seconds of standing so far, per spot
var ready_at := PackedFloat32Array()    ## sim time when it can be used again
var firing_until := 0.0
var gunner := 0                         ## who brought the powder or woke it: what it does is done in his name
var next_stone := 0.0
var next_powder := 40.0
var sweep := 0.0                        ## angle of the light or the hand
var strokes := 0                        ## of the bell, still to come
var next_stroke := 0.0


func _init(map := 0) -> void:
	kind = map
	sweep = -PI * 0.5 if map == Maps.GEARS else PI * 0.5
	charge.resize(spots().size())
	ready_at.resize(spots().size())
	if map != Maps.ISLES:
		ready_at.fill(FIRST)                 # the party appears on top of some of them, before anybody could use the help


func spots() -> Array:
	return [] if shut else SPOTS[kind]


func close() -> void:
	shut = true
	firing_until = 0.0
	strokes = 0


## Is its beam going round right now?
func sweeping(time: float) -> bool:
	return (kind == Maps.HARBOUR or kind == Maps.GEARS) and time < firing_until


func tick(sim: RunSim) -> void:
	if shut:
		return
	if kind == Maps.DESERT:
		_trebuchet(sim)
		return
	for i in spots().size():
		if sim.time < ready_at[i]:
			continue
		var standing := 0
		var who := 0
		for slot in sim.players.size():
			var p := sim.players[slot]
			if kind == Maps.ISLES and p.moving:          # the gates lie on the roads: they only take who stops on them
				continue
			if p.alive and p.pos.distance_to(spots()[i]) < (RADIUS if kind != Maps.ISLES else 2.2) and p.dash_left <= 0.0:
				who = slot if standing == 0 else who
				standing += 1
		charge[i] = clampf(charge[i] + (RunSim.TICK * (1.0 + 0.5 * (standing - 1)) if standing > 0 else -RunSim.TICK * 0.5), 0.0, NEED[kind])
		if charge[i] >= NEED[kind] - 0.001:          # kept in half precision: 2.8 is a little less there
			charge[i] = 0.0
			ready_at[i] = sim.time + REST[kind]
			gunner = who
			_wake(sim, i)
	if sweeping(sim.time):
		_sweep(sim)
	if strokes > 0 and sim.time >= next_stroke:
		_stroke(sim)


func _wake(sim: RunSim, i: int) -> void:
	var at: Vector2 = spots()[i]
	match kind:
		Maps.COURT:
			for slot in sim.players.size():
				var p := sim.players[slot]
				if p.alive:
					p.heal(p.max_hp * FOUNTAIN_HEAL, &"fountain")
					sim.taken.append({"kind": Loot.POTION, "at": p.pos, "slot": slot, "amount": p.max_hp * FOUNTAIN_HEAL})
			sim.bursts.append({"at": at, "radius": 9.0, "kind": &"holy", "by": RunSim.NOBODY})
			sim.news.append(&"fountain")
		Maps.VAULT:
			sim.horde.freeze_area(at, FREEZE_RADIUS, FREEZE_SECONDS)
			sim.novas.append({"at": at, "radius": FREEZE_RADIUS, "seconds": FREEZE_SECONDS, "by": RunSim.NOBODY})
			sim.news.append(&"runes")
		Maps.ISLES: _throw(sim, i)
		Maps.HARBOUR:
			firing_until = maxf(firing_until, sim.time) + LIGHT_SECONDS
			sim.news.append(&"lighthouse")
		Maps.GEARS:
			firing_until = maxf(firing_until, sim.time) + HAND_SECONDS
			sim.news.append(&"clockhand")
		Maps.WOOD:
			sim.horde.dance_area(at, DANCE_RADIUS, DANCE_SECONDS)
			sim.novas.append({"at": at, "radius": DANCE_RADIUS, "seconds": DANCE_SECONDS, "by": RunSim.NOBODY, "kind": &"fairies"})
			sim.news.append(&"fairyring")
		Maps.CATHEDRAL:
			strokes = BELL_STROKES
			next_stroke = sim.time + 0.3
			sim.news.append(&"greatbell")


## Everybody on the gate flies: from the middle to the island he looks at, from an island back to the middle. Where he comes
## down the ground shakes (RunSim._tick_later).
func _throw(sim: RunSim, i: int) -> void:
	for slot in sim.players.size():
		var p := sim.players[slot]
		if not p.alive or p.pos.distance_to(spots()[i]) >= 2.2 or p.dash_left > 0.0:
			continue
		var to: Vector2 = Maps.HOMES[kind]
		if i == 0:
			var best := -2.0
			for k in range(1, SPOTS[kind].size()):
				var way: Vector2 = (SPOTS[kind][k] - p.pos).normalized()
				var looks := Exact.facing(p.facing).dot(way)
				if looks > best:
					best = looks
					to = SPOTS[kind][k] + way * 3.6         # past the gate there, or it would throw him back at once
		to = sim.horde.terrain.settle(to, 1.0)
		var way := to - p.pos
		p.dash_dir = way.normalized()
		p.dash_speed = WIND_SPEED
		p.dash_left = way.length() / WIND_SPEED
		p.shelter(p.dash_left + 0.4, &"windgate", slot)
		sim.later.append({"time": sim.time + p.dash_left, "what": &"windfall", "by": slot, "at": to})
		sim.leaps.append({"at": p.pos, "dir": p.dash_dir, "hero": p.hero, "by": slot, "wind": true})
	sim.bursts.append({"at": spots()[i], "radius": 3.0, "kind": &"gust", "by": RunSim.NOBODY})
	ready_at[i] = sim.time + REST[kind]
	sim.news.append(&"windgate")


## The light of the harbour burns whoever it passes over, the hand of the clock mows them down.
func _sweep(sim: RunSim) -> void:
	sweep += (LIGHT_SPIN if kind == Maps.HARBOUR else HAND_SPIN) * RunSim.TICK
	if sim.step % 5 != 0:
		return
	var from := LIGHT_AT if kind == Maps.HARBOUR else Vector2.ZERO
	sim.horde.source = Arsenal.index(&"lighthouse" if kind == Maps.HARBOUR else &"clockhand")
	var harm := (30.0 if kind == Maps.HARBOUR else 46.0) * Waves.hp_scale(minf(sim.time, Waves.RUN_SECONDS))
	sim.horde.damage_beam(from, Exact.from_angle(sweep), 92.0 if kind == Maps.HARBOUR else 46.0, 1.7 if kind == Maps.HARBOUR else 1.1, harm, 3.0 if kind == Maps.HARBOUR else 11.0, gunner)


## Three strokes: each hurts and leaves everybody within its sound standing there.
func _stroke(sim: RunSim) -> void:
	strokes -= 1
	next_stroke = sim.time + 1.1
	var at: Vector2 = spots()[0]
	sim.horde.source = Arsenal.index(&"greatbell")
	sim.horde.damage_area(at, BELL_RADIUS, 36.0 * Waves.hp_scale(minf(sim.time, Waves.RUN_SECONDS)), 5.0, gunner)
	sim.horde.root_area(at, BELL_RADIUS, 1.5)
	sim.bursts.append({"at": at, "radius": BELL_RADIUS, "kind": &"holy", "by": RunSim.NOBODY})


## Somebody has to bring powder; then it rains rocks for a while.
func _trebuchet(sim: RunSim) -> void:
	if sim.time >= next_powder and sim.boss_arrives == INF:
		next_powder = sim.time + POWDER_EVERY
		if sim.loot.items.filter(func(d: Dictionary) -> bool: return d["kind"] == Loot.POWDER).size() < 2:
			sim.loot.drop(sim, Loot.POWDER, sim.free_spot(Vector2.ZERO, 14.0, 30.0))
			sim.news.append(&"powder")
	for slot in sim.players.size():
		var p := sim.players[slot]
		if p.alive and p.carrying == &"powder" and p.pos.distance_to(Vector2.ZERO) < RADIUS:
			p.carrying = &""
			firing_until = maxf(firing_until, sim.time) + FIRE_SECONDS        # a second keg adds to the first
			gunner = slot
			sim.news.append(&"trebuchet")
	if sim.time > firing_until or sim.time < next_stone:
		return
	next_stone = sim.time + FIRE_EVERY
	var living := sim.players.filter(func(p: PlayerState) -> bool: return p.alive)
	if living.is_empty():
		return
	var slot := sim.players.find(living[sim.fight_rng.randi() % living.size()])
	var near := sim.horde.within(sim.players[slot].pos, 17.0)
	if near.is_empty():
		return
	var j := near[sim.fight_rng.randi() % near.size()]
	sim.fuses.append({"id": sim.next_id(), "what": &"stone", "at": Vector2(sim.horde.px[j], sim.horde.pz[j]), "from": Vector2.ZERO, "radius": 3.2,
			"damage": 75.0 * Waves.hp_scale(minf(sim.time, Waves.RUN_SECONDS)), "born": sim.time, "lands": sim.time + 0.9, "by": gunner, "evolved": false, "seconds": 0.0, "enemy": -1, "uid": 0})
