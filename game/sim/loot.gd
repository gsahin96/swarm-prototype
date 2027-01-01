class_name Loot
extends RefCounted
## Things lying around: gold, potions, magnets, dragon fire, chests, crates to smash, healing fountains.

enum { COIN, PURSE, POTION, MAGNET, FIRE, CHEST, CRATE, SOUL, POWDER, FLOWER }

const CAP := 140
const TOUCH := 1.3
const FOUNTAIN_RADIUS := 2.4
const FOUNTAIN_REST := 50.0
const FOUNTAIN_HEAL := 0.4
const POTION_HEAL := 0.3
const FLOWER_HEAL := 0.08           ## the druid's
const CRATES := 14
const CRATE_EVERY := 7.0
const COIN_CHANCE := 0.012          ## per ordinary enemy
const FIRE_RADIUS := 19.0

## {id, kind, at, was (last tick), to (slot it flies to, or -1), pull (speed)}, and by, from if somebody's power brought it
var items: Array[Dictionary] = []
var wells: Array[Vector2] = []              ## healing fountains, none at the king's place
var fountains := PackedFloat32Array()       ## sim time when each one is full again
var next_crate := 0.0
var rng := RandomNumberGenerator.new()


func _init(seed_value := 0, terrain: Terrain = null) -> void:
	rng.seed = seed_value
	if terrain:
		wells.assign(Maps.WELLS[terrain.map])
		fountains.resize(wells.size())
		for i in CRATES:
			_place_crate(terrain)


func _place_crate(terrain: Terrain) -> void:
	var at := Vector2.ZERO
	for attempt in 60:
		at = Vector2(rng.randf_range(-47.0, 47.0), rng.randf_range(-47.0, 47.0))
		if at.distance_to(Maps.HOMES[terrain.map]) > 9.0 and terrain.edge(at) < -2.5:
			break
	at = terrain.settle(at, 1.5, 0.9)
	items.append({"id": rng.randi(), "kind": CRATE, "at": at, "was": at, "to": -1, "pull": 0.0})


## `by` and `from`: whose passive or power it comes from; what it heals is counted there.
func drop(sim: RunSim, kind: int, at: Vector2, by := -1, from := &"") -> void:
	if items.size() >= CAP and kind < POTION:
		return
	at = sim.horde.terrain.settle(at, 1.2, 0.6)
	items.append({"id": sim.next_id(), "kind": kind, "at": at, "was": at, "to": -1, "pull": 7.0})
	if by >= 0:
		items[-1]["by"] = by
		items[-1]["from"] = from


## What an enemy leaves behind.
func from_enemy(sim: RunSim, type: int, at: Vector2, killer: PlayerState) -> void:
	match type:
		EnemyTypes.ELITE:
			drop(sim, CHEST, at)
			drop(sim, PURSE, at + Vector2(1.2, 0.4))
		EnemyTypes.WARLORD:
			drop(sim, CHEST, at)
			for n in 4:
				drop(sim, PURSE, at + Exact.from_angle(n * TAU / 4.0) * 1.8)
		_:
			var chance := COIN_CHANCE * (2.0 if killer.rank(&"midas") > 0 else 1.0)
			if rng.randf() < chance:
				drop(sim, COIN, at)
			elif rng.randf() < 0.0012:
				drop(sim, [POTION, POTION, MAGNET, FIRE][rng.randi() % 4], at)


func tick(sim: RunSim) -> void:
	if sim.time >= next_crate and sim.boss == null:
		next_crate = sim.time + CRATE_EVERY
		if items.filter(func(d: Dictionary) -> bool: return d["kind"] == CRATE).size() < CRATES:
			_place_crate(sim.horde.terrain)
	for i in wells.size():
		if sim.time >= fountains[i]:
			_drink(sim, i)
	for i in range(items.size() - 1, -1, -1):
		if _tick_item(sim, items[i]):
			items.remove_at(i)


func _drink(sim: RunSim, i: int) -> void:
	var served := false
	for p in sim.players:
		if p.alive and p.hp < p.max_hp * 0.98 and p.pos.distance_to(wells[i]) < FOUNTAIN_RADIUS:
			served = true
	if not served:
		return
	fountains[i] = sim.time + FOUNTAIN_REST
	for slot in sim.players.size():
		var p := sim.players[slot]
		if p.alive and p.pos.distance_to(wells[i]) < FOUNTAIN_RADIUS * 2.0:
			p.heal(p.max_hp * FOUNTAIN_HEAL, &"fountain")
			sim.taken.append({"kind": POTION, "at": p.pos, "slot": slot, "amount": p.max_hp * FOUNTAIN_HEAL})


## True once it is used up.
func _tick_item(sim: RunSim, d: Dictionary) -> bool:
	var kind: int = d["kind"]
	var at: Vector2 = d["at"]
	d["was"] = at
	if int(d["to"]) >= 0:
		var p := sim.players[d["to"]]
		if not p.alive:
			d["to"] = -1
			return false
		d["pull"] = float(d["pull"]) + 40.0 * RunSim.TICK
		var way := p.pos - at
		var stride: float = float(d["pull"]) * RunSim.TICK
		if way.length() > stride + 0.4:
			d["at"] = at + way.normalized() * stride
			return false
		_take(sim, d["to"], kind, p.pos, d)
		return true
	for slot in sim.players.size():
		var p := sim.players[slot]
		if not p.alive:
			continue
		var far := p.pos.distance_to(at)
		if kind <= PURSE:
			if far < p.pickup:
				d["to"] = slot
		elif kind == CRATE:
			if far < TOUCH:
				_smash(sim, at)
				return true
		elif far < TOUCH and (kind != POTION or p.hp < p.max_hp or p.ranks.has(&"tonic")) and (kind != POWDER or p.carrying == &"") and (kind != FLOWER or p.hp < p.max_hp):
			_take(sim, slot, kind, at, d)
			return true
	return false


## Everything lying around flies to this player.
func vacuum(sim: RunSim, slot: int) -> void:
	for i in sim.gems.count:
		if sim.gems.owner[i] < 0:
			sim.gems.owner[i] = slot
			sim.gems.pull[i] = 16.0
	for d in items:
		if int(d["kind"]) <= PURSE and int(d["to"]) < 0:
			d["to"] = slot


func _smash(sim: RunSim, at: Vector2) -> void:
	sim.taken.append({"kind": CRATE, "at": at, "slot": 0, "amount": 0.0})
	var roll := rng.randf()
	if roll < 0.4:
		drop(sim, PURSE, at)
	elif roll < 0.7:
		drop(sim, POTION, at)
	elif roll < 0.87:
		drop(sim, MAGNET, at)
	else:
		drop(sim, FIRE, at)


func _take(sim: RunSim, slot: int, kind: int, at: Vector2, d := {}) -> void:
	var p := sim.players[slot]
	var giver := sim.players[int(d.get("by", slot))]
	var amount := 0.0
	match kind:
		COIN, PURSE:
			amount = 1.0 if kind == COIN else 8.0
			sim.add_gold(amount)
		POTION:
			amount = p.max_hp * POTION_HEAL
			var from: StringName = d.get("from", &"potion")
			p.heal(amount, from, giver)
			if p.ranks.has(&"tonic"):
				p.regen += 0.5
				p.tonic += 0.5
			for other in sim.players:                       # friends get their share wherever they are
				if other != p and other.alive:
					other.heal(other.max_hp * POTION_HEAL * 0.5, from, giver)
		FLOWER:
			amount = p.max_hp * FLOWER_HEAL
			p.heal(amount, Care.PASSIVE, giver)
		MAGNET: vacuum(sim, slot)
		SOUL:
			amount = 1.0
			for other in sim.players:                       # everybody, or the party would level apart
				other.xp += int(other.xp_needed() * 1.6)
			sim.level_up()
		POWDER: p.carrying = &"powder"
		FIRE:
			sim.blast(slot, &"dragonfire", p.pos, FIRE_RADIUS, 55.0 * Waves.hp_scale(minf(sim.time, Waves.RUN_SECONDS)), 12.0)
			sim.bursts.append({"at": p.pos, "radius": FIRE_RADIUS, "kind": &"dragon", "by": slot})
		CHEST:
			for other in sim.players:
				if not other.gone:
					other.pending_chests += 1
					other.collected += 1
	sim.taken.append({"kind": kind, "at": at, "slot": slot, "amount": amount})
