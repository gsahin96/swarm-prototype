class_name Perils
extends RefCounted
## What can bring a player down, and its name for the screens that say so.

const LIST: Dictionary[StringName, String] = {&"horde": "Sürü", &"brute": "İri canavar", &"caster": "Büyücü", &"keg": "Barut fıçısı", &"elite": "Seçkin dev",
		&"warlord": "Kara Şövalye", &"slayer": "Cellat", &"siege": "Kuşatma çemberinin dışı", &"chain": "Zincirli Çember'in dışı", &"wave": "Ölüm Dalgası",
		&"lava": "Kapanan alev çemberi", &"rite": "Kralın şartı", &"doom": "Kıyamet"}


## The name of a cause; the king's is that of his map. Empty if nobody knows.
static func called(cause: StringName, map: int) -> String:
	return Maps.LIST[map]["boss"] if cause == &"boss" else LIST.get(cause, "")


## After a defeat: how near it was, or that the horde alone was enough.
static func verdict(sim: RunSim) -> String:
	if sim.boss == null:
		return "Sürü bu kez galip geldi"
	var left := sim.horde.hp[Boss.INDEX] / sim.boss.max_hp
	return "%s %%%d canla ayakta kaldı" % [Maps.LIST[sim.map]["boss"], clampi(ceili(left * 100.0), 1, 100)]


static func line(sim: RunSim, slot: int) -> String:
	var by := called(sim.players[slot].felled_by, sim.map)
	return "Seni düşüren: %s" % by if by != "" else ""


## Who it is when an enemy of this type strikes with his own hands.
static func of_type(sim: RunSim, type: int) -> StringName:
	match type:
		EnemyTypes.BRUTE: return &"brute"
		EnemyTypes.ELITE: return &"elite"
		EnemyTypes.WARLORD: return &"slayer" if sim.slayer != 0 and sim.horde.count[EnemyTypes.WARLORD] == 1 else &"warlord"
		EnemyTypes.BOSS: return &"boss"
	return &"horde"
