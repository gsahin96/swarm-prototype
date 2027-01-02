class_name Past
extends RefCounted
## A finished run as a few plain values, and back: Progress keeps them, the results page shows them like the run that
## just ended. Everything is written by name, so later versions can still read it; what they no longer know is left out.

const KEPT := 100                   ## runs; older ones make room
const LEAST := 60.0                 ## a run left sooner than this is not worth a line


static func note(sim: RunSim, slot: int, names: Array) -> Dictionary:
	var end := "won" if sim.phase == RunSim.Phase.WON else "lost" if sim.phase == RunSim.Phase.LOST else "left"
	var king := clampf(sim.horde.hp[Boss.INDEX] / sim.boss.max_hp, 0.0, 1.0) if sim.boss and end != "won" else -1.0
	var people := []
	for i in sim.players.size():
		var p := sim.players[i]
		var dealt := {}
		for part in Report.sources(sim, i):
			dealt[str(part[1])] = roundi(part[0])
		people.append({"name": str(names[i]) if i < names.size() else "", "hero": HeroInfo.KEYS[p.hero], "level": p.level, "kills": p.kills, "gold": int(p.gold), "felled": str(p.felled_by),
				"ranks": _plain(p.ranks), "weapons": p.weapons.map(func(id: StringName) -> String: return str(id)), "passives": p.passives.map(func(id: StringName) -> String: return str(id)),
				"dealt": dealt, "stones": p.sockets.map(func(id: StringName) -> String: return str(id)), "tiers": p.tiers.map(func(n: int) -> int: return n), "finds": p.finds.map(func(id: StringName) -> String: return str(id)), "given": _given(sim, i),
				"healed": _plain(p.healed), "warded": _plain(p.warded), "gave": [roundi(p.healed_friends), roundi(p.warded_friends)]})
	return {"run": sim.spawn_rng.seed, "when": int(Time.get_unix_time_from_system()), "version": Wire.version(), "map": sim.map, "level": sim.level, "time": snappedf(sim.time, 0.1), "end": end,
			"king": snappedf(king, 0.001), "slot": slot, "players": people}


## What his stones gave, those that do not stand among the damage, the healing or the shields.
static func _given(sim: RunSim, slot: int) -> Dictionary:
	var out := {}
	for id in sim.players[slot].sockets:
		if id == &"coral" or id != &"" and not sim.players[slot].healed.has(id) and not sim.players[slot].warded.has(id) and Arsenal.type(id) == Arsenal.Type.NONE:
			out[str(id)] = roundi(Sockets.gave(sim, slot, id))
	return out


static func _plain(book: Dictionary) -> Dictionary:
	var out := {}
	for id: StringName in book:
		if book[id] >= 1.0:
			out[str(id)] = roundi(book[id])
	return out


## Only what can be shown; the file may come from another version or be damaged.
static func clean(saved: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if saved is Array:
		for one: Variant in saved:
			if one is Dictionary and one.get("players") is Array and not one["players"].is_empty() and one["players"].size() <= Party.MAX_PLAYERS \
					and one["players"].all(func(p: Variant) -> bool: return p is Dictionary) and out.size() < KEPT:
				out.append(one)
	return out


static func hero(who: Dictionary) -> int:
	return maxi(HeroInfo.KEYS.find(str(who.get("hero", ""))), 0)


static func slot(run: Dictionary) -> int:
	return clampi(int(run.get("slot", 0)), 0, run["players"].size() - 1)


static func dealt(who: Dictionary) -> float:
	var sum := 0.0
	for id: String in who.get("dealt", {}):
		sum += float(who["dealt"][id])
	return sum


## The run as the results page wants it. It only looks like one: nobody may tick it.
static func revive(run: Dictionary) -> RunSim:
	var heroes: Array[int] = []
	for who: Dictionary in run["players"]:
		heroes.append(hero(who))
	var sim := RunSim.new(0, heroes, [], int(run.get("level", 0)), int(run.get("map", 0)))
	sim.time = float(run.get("time", 0.0))
	sim.phase = RunSim.Phase.WON if run.get("end", "") == "won" else RunSim.Phase.LOST
	if float(run.get("king", -1.0)) >= 0.0:
		sim.boss = Boss.new(0, sim.time, heroes.size(), sim.level, sim.map)
		sim.horde.hp[Boss.INDEX] = sim.boss.max_hp * float(run["king"])
	for i in heroes.size():
		var who: Dictionary = run["players"][i]
		var p := sim.players[i]
		p.level = int(who.get("level", 1))
		p.kills = int(who.get("kills", 0))
		p.gold = float(who.get("gold", 0))
		p.felled_by = StringName(str(who.get("felled", "")))
		p.ranks.clear()
		for id in _known(who.get("ranks", {}), false):
			p.ranks[id] = clampi(int(who["ranks"][str(id)]), 1, Arsenal.top(id))
		p.weapons.assign(_known(who.get("weapons", []), false).filter(func(id: StringName) -> bool: return p.ranks.has(id)).slice(0, Arsenal.WEAPON_SLOTS))
		p.passives.assign(_known(who.get("passives", []), false).filter(func(id: StringName) -> bool: return p.ranks.has(id)).slice(0, Arsenal.PASSIVE_SLOTS))
		_sockets(p, who)
		p.finds.assign(_known(who.get("finds", []), false).filter(func(id: StringName) -> bool: return Stones.DATA.has(id)))
		for id in _known(who.get("given", {}), false):
			if id == &"coral":
				p.grown[0] = float(who["given"][str(id)])
			else:
				p.gave[id] = float(who["given"][str(id)])
		for id in _known(who.get("dealt", {}), false):
			sim.horde.tally[i * Horde.SOURCES + Arsenal.index(id)] = float(who["dealt"][str(id)])
		for id in _known(who.get("healed", {}), true):
			p.healed[id] = float(who["healed"][str(id)])
		for id in _known(who.get("warded", {}), true):
			p.warded[id] = float(who["warded"][str(id)])
		var gave: Array = who.get("gave", [0, 0])
		p.healed_friends = float(gave[0])
		p.warded_friends = float(gave[1])
	return sim


## Six names, "" for an empty socket, and their tiers. Runs from before the stones have neither.
static func _sockets(p: PlayerState, who: Dictionary) -> void:
	var stones: Variant = who.get("stones", [])
	var tiers: Variant = who.get("tiers", [])
	if not stones is Array or not tiers is Array:
		return
	for i in mini(p.sockets.size(), stones.size()):
		var id := StringName(str(stones[i]))
		if Stones.DATA.has(id):
			p.sockets[i] = id
			p.tiers[i] = clampi(int(tiers[i]), 1, Stones.TIERS) if i < tiers.size() and (tiers[i] is int or tiers[i] is float) else 1


## The names this version still has something to say about.
static func _known(ids: Variant, care: bool) -> Array[StringName]:
	var out: Array[StringName] = []
	for one: Variant in ids:
		var id := StringName(str(one))
		if Arsenal.LIST.has(id) or (care and (id == Care.PASSIVE or Care.LIST.has(id) or Boons.LIST.has(id))):
			out.append(id)
	return out


const MONTHS: Array[String] = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]


## "Bugün 17:05", "Dün 21:40", "28 Aralık 21:40", and with the year once that is over. `east` = seconds ahead of Greenwich.
static func date(when: int, now: int, east: int) -> String:
	var then := Time.get_datetime_dict_from_unix_time(when + east)
	var today := Time.get_datetime_dict_from_unix_time(now + east)
	var days := floori((now + east) / 86400.0) - floori((when + east) / 86400.0)
	var clock := "%02d:%02d" % [then["hour"], then["minute"]]
	if days == 0:
		return "Bugün " + clock
	if days == 1:
		return "Dün " + clock
	return "%d %s%s %s" % [then["day"], MONTHS[int(then["month"]) - 1], "" if then["year"] == today["year"] else " %d" % then["year"], clock]


static func date_of(run: Dictionary) -> String:
	return date(int(run.get("when", 0)), int(Time.get_unix_time_from_system()), int(Time.get_time_zone_from_system()["bias"]) * 60)


## "Zafer", "Yenilgi" or "Yarıda kaldı", and its colour.
static func verdict(run: Dictionary) -> Array:
	match run.get("end", ""):
		"won": return ["Zafer", Look.GOLD]
		"left": return ["Yarıda kaldı", Look.DIM]
	return ["Yenilgi", Look.RED]
