class_name Structure
extends RefCounted
## The great structure of a map: stand on its ring to wake it up. The keep has none, only the rising lava.

const RADIUS := 3.4
const NEED: Array[float] = [3.0, 0.0, 2.2, 0.0]
const REST: Array[float] = [60.0, 0.0, 48.0, 0.0]
const FOUNTAIN_HEAL := 0.5
const FIRE_SECONDS := 30.0          ## the trebuchet
const FIRE_EVERY := 0.55
const POWDER_EVERY := 45.0
const FREEZE_RADIUS := 24.0
const FREEZE_SECONDS := 3.5

const SPOTS := [[Vector2.ZERO], [Vector2.ZERO], [Vector2(-25, 3), Vector2(25, -3)], []]

var kind := 0
var charge := PackedFloat32Array()      ## seconds of standing so far, per spot
var ready_at := PackedFloat32Array()    ## sim time when it can be used again
var firing_until := 0.0
var gunner := 0                         ## who brought the powder: the stones fly in his name
var next_stone := 0.0
var next_powder := 40.0


func _init(map := 0) -> void:
	kind = map
	charge.resize(spots().size())
	ready_at.resize(spots().size())


func spots() -> Array:
	return SPOTS[kind]


func tick(sim: RunSim) -> void:
	if kind == Maps.DESERT:
		_trebuchet(sim)
		return
	for i in spots().size():
		if sim.time < ready_at[i]:
			continue
		var standing := 0
		for p in sim.players:
			if p.alive and p.pos.distance_to(spots()[i]) < RADIUS:
				standing += 1
		charge[i] = clampf(charge[i] + (RunSim.TICK * (1.0 + 0.5 * (standing - 1)) if standing > 0 else -RunSim.TICK * 0.5), 0.0, NEED[kind])
		if charge[i] >= NEED[kind]:
			charge[i] = 0.0
			ready_at[i] = sim.time + REST[kind]
			_wake(sim, spots()[i])


func _wake(sim: RunSim, at: Vector2) -> void:
	if kind == Maps.COURT:
		for slot in sim.players.size():
			var p := sim.players[slot]
			if p.alive:
				p.heal(p.max_hp * FOUNTAIN_HEAL, &"fountain")
				sim.taken.append({"kind": Loot.POTION, "at": p.pos, "slot": slot, "amount": p.max_hp * FOUNTAIN_HEAL})
		sim.bursts.append({"at": at, "radius": 9.0, "kind": &"holy", "by": RunSim.NOBODY})
		sim.news.append(&"fountain")
	elif kind == Maps.VAULT:
		sim.horde.freeze_area(at, FREEZE_RADIUS, FREEZE_SECONDS)
		sim.novas.append({"at": at, "radius": FREEZE_RADIUS, "seconds": FREEZE_SECONDS, "by": RunSim.NOBODY})
		sim.news.append(&"runes")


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
