class_name Snapshot
extends RefCounted
## A whole run as bytes: for players who come back, and to repair a computer that drifted off.
## Loading changes the existing RunSim in place, so whoever draws it can keep going.

const HORDE_ARRAYS: Array[StringName] = [&"px", &"pz", &"kx", &"kz", &"hp", &"until", &"slowed", &"frozen", &"hold", &"lands", &"fly_x", &"fly_z", &"aloft", &"full", &"state", &"clip", &"uid", &"next"]


static func save(sim: RunSim) -> PackedByteArray:
	var raw := var_to_bytes(_pack(sim))
	var out := PackedByteArray()
	out.resize(4)
	out.encode_u32(0, raw.size())
	out.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
	return out


static func load_into(sim: RunSim, bytes: PackedByteArray) -> bool:
	if bytes.size() < 8:
		return false
	var size := bytes.decode_u32(0)
	if size > 16_000_000:
		return false
	var data: Variant = bytes_to_var(bytes.slice(4).decompress(size, FileAccess.COMPRESSION_ZSTD))
	if not data is Dictionary:
		return false
	_unpack(sim, data)
	sim.gems.dirty = true
	return true


## The same number on every computer as long as they agree.
static func fingerprint(sim: RunSim) -> int:
	var h := sim.horde
	var parts := [sim.step, sim.phase, sim.kills, h.next_uid, sim.spawn_rng.state, sim.offer_rng.state, sim.fight_rng.state, sim.stone_rng.state, h.rng.state,
			sim.loot.rng.state, sim.loot.items.size(), sim.shots.count, sim.strikes.size(), sim.zones.size(), sim.last_id, sim.quests_done,
			sim.quest.progress + sim.quest.hold if sim.quest else -1.0, sim.throne, sim.hoops.size(), sim.beams.size(), sim.pools.size(),
			sim.boss.stage * 10.0 + sim.boss.next_move + (sim.boss.rite.progress if sim.boss.rite else 0.0) if sim.boss else -1.0, sim.guide, sim.pets.size(), sim.riders.size(), sim.bolts.count, sim.bolts.pos.slice(0, sim.bolts.count), sim.gems.count, sim.gems.pos.slice(0, sim.gems.count)]
	for t in Horde.TYPES:
		var a := t * Horde.SEG
		var b := a + h.count[t]
		parts.append_array([h.count[t], h.px.slice(a, b), h.pz.slice(a, b), h.hp.slice(a, b), h.state.slice(a, b)])
	for p in sim.players:
		parts.append_array([p.pos, p.hp, p.xp, p.level, p.alive, p.bolt_wait, p.skill_wait, p.ult_wait, p.returns_in, p.picks, p.gold, p.ranks.size(), p.shield, p.rerolls, p.might, p.speed, p.finds.size()])
	return hash(parts)


static func _pack(o: Object) -> Dictionary:
	var out := {}
	for field in o.get_property_list():
		if not field["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var id: StringName = field["name"]
		if o is Horde and (id in HORDE_ARRAYS or id == &"buffers" or id == &"rad"):
			continue
		if o is Terrain and id in [&"field", &"gates"]:             # worked out again from the map
			continue
		out[id] = _pack_value(o.get(id))
	if o is Horde:
		out[&"parts"] = _pack_horde(o as Horde)
	return out


static func _pack_value(v: Variant) -> Variant:
	if v is RandomNumberGenerator:
		return {"rng": [v.seed, v.state]}
	if v is Object:
		return _pack(v)
	if v is Array and not v.is_empty() and v[0] is Object:
		return v.map(func(o: Object) -> Dictionary: return _pack(o))
	return v


static func _unpack(o: Object, data: Dictionary) -> void:
	for id: StringName in data:
		if id == &"parts":
			_unpack_horde(o as Horde, data[id])
			continue
		if not id in o:
			continue
		var now: Variant = o.get(id)
		var v: Variant = data[id]
		if (o is RunSim and id in [&"boss", &"quest"]) or (o is Boss and id == &"rite"):
			if v == null:
				o.set(id, null)
				continue
			if now == null:
				o.set(id, Boss.new() if id == &"boss" else (Quest.new() if id == &"quest" else Rite.new()))
			_unpack(o.get(id), v)
		elif now is RandomNumberGenerator:
			now.seed = v["rng"][0]
			now.state = v["rng"][1]
		elif now is Object:
			_unpack(now, v)
		elif now is Array and not now.is_empty() and now[0] is Object:
			for i in mini(now.size(), v.size()):
				_unpack(now[i], v[i])
		elif now is Array:
			now.assign(v)
		elif now is Dictionary:
			now.clear()
			now.merge(v)
		else:
			o.set(id, v)
	if o is Terrain:
		(o as Terrain)._measure()


## Only the living part of each segment; the rest is leftovers.
static func _pack_horde(h: Horde) -> Dictionary:
	var out := {}
	for id in HORDE_ARRAYS:
		var list := []
		for t in Horde.TYPES:
			list.append(h.get(id).slice(t * Horde.SEG, t * Horde.SEG + h.count[t]))
		out[id] = list
	var drawn := []
	for t in Horde.TYPES:
		drawn.append(h.buffers[t].slice(0, h.count[t] * Horde.STRIDE))
	out[&"buffers"] = drawn
	return out


static func _unpack_horde(h: Horde, parts: Dictionary) -> void:
	for id in HORDE_ARRAYS:
		var whole: Variant = h.get(id).slice(0, 0)
		for t in Horde.TYPES:
			var part: Variant = parts[id][t]
			part.resize(Horde.SEG)
			whole.append_array(part)
		h.set(id, whole)
	for t in Horde.TYPES:
		var b: PackedFloat32Array = parts[&"buffers"][t]
		b.resize(Horde.SEG * Horde.STRIDE)
		h.buffers[t] = b
