class_name Upgrades
extends RefCounted
## Which cards are offered, and what taking one does.

const THIRST := 0.03             ## share of the damage that comes back, see RunSim._drink
const THIRST_TOP := 4.5          ## health a second
const BRIM := 0.3                ## of full health
const BRIM_LEECH := 0.015
const BRIM_TOP := 2.0
const GLUTTON_LEECH := 0.015
const GLUTTON_TOP := 2.0
const FORT_ARMOR := 5.0         ## "Yürüyen Kale"


static func starter(p: PlayerState) -> void:
	for id: StringName in [Arsenal.HERO_WEAPON[p.hero], Arsenal.HERO_SKILL[p.hero], Arsenal.HERO_ULT[p.hero]]:
		apply(p, id)


## Ready to evolve: every rank learnt, and a weapon also needs its passive.
static func can_evolve(p: PlayerState, id: StringName) -> bool:
	return p.rank(id) == Arsenal.TOP and (not Arsenal.LIST[id].has("pair") or p.rank(Arsenal.LIST[id]["pair"]) > 0)


static func allowed(p: PlayerState, id: StringName) -> bool:
	var info: Dictionary = Arsenal.LIST[id]
	var have := p.rank(id)
	if int(info.get("hero", p.hero)) != p.hero or have >= Arsenal.top(id) or (have == 0 and id in p.locked):
		return false
	match info["kind"]:
		Arsenal.Kind.WEAPON:
			if have == 0:
				return p.weapons.size() < Arsenal.WEAPON_SLOTS
			return have < Arsenal.TOP or can_evolve(p, id)
		Arsenal.Kind.ULT:
			return p.level >= PlayerState.ULT_LEVEL
		Arsenal.Kind.PASSIVE:
			return have > 0 or (p.passives.size() < p.passive_slots and useful(p, id))
	return true


## Nobody is offered more of a kind of damage that nothing of his deals.
static func useful(p: PlayerState, id: StringName) -> bool:
	if id != &"might" and id != &"sorcery":
		return true
	var type := Arsenal.Type.PHYSICAL if id == &"might" else Arsenal.Type.SORCERY
	return Arsenal.HERO_TYPE[p.hero] == type or p.weapons.any(func(w: StringName) -> bool: return Arsenal.type(w) == type)


## What you already carry comes up more often than something new. However many weapons are unlocked, `fresh`
## of them, together they come up equally often: a bigger choice must not make every build thinner.
## What suits the class comes up more often, in hundredths: a mage and a warrior should not end up with the same weapons.
## And what the stones in his sockets call for (Stones.CALLS): two mages should not either.
static func weight(p: PlayerState, id: StringName, fresh := 10) -> int:
	match Arsenal.kind(id):
		Arsenal.Kind.WEAPON: return 5000 if p.rank(id) > 0 else 200 * leaning(p, id) / maxi(fresh, 10)
		Arsenal.Kind.PASSIVE: return 3000 if p.rank(id) > 0 else 20 * leaning(p, id)
	return 3000


const FOND := 260
const OWN := 130
const OTHER := 45
const OWN_MIGHT := 170
const OTHER_MIGHT := 20
const CALM := 250
const RESTLESS := 60


static func leaning(p: PlayerState, id: StringName) -> int:
	if Stones.calling(p, id) == 0:
		return _leaning(p, id)
	return int(_leaning(p, id) * (Stones.CALL_PASSIVE if Arsenal.kind(id) == Arsenal.Kind.PASSIVE else float(Stones.CALL)))


static func _leaning(p: PlayerState, id: StringName) -> int:
	var mine := Arsenal.HERO_TYPE[p.hero]
	match id:
		&"might": return OWN_MIGHT if mine == Arsenal.Type.PHYSICAL else OTHER_MIGHT
		&"sorcery": return OWN_MIGHT if mine == Arsenal.Type.SORCERY else OTHER_MIGHT
	if Arsenal.kind(id) == Arsenal.Kind.PASSIVE:
		return CALM if Traits.calm(p.hero, id) else RESTLESS
	if Arsenal.kind(id) != Arsenal.Kind.WEAPON or Arsenal.LIST[id].has("hero"):
		return 100
	return FOND if Traits.fond(p.hero, id) else (OWN if Arsenal.type(id) == mine else OTHER)


## Anything ready to evolve? Then it is worth opening a chest.
static func due(p: PlayerState) -> bool:
	return p.ranks.keys().any(func(id: StringName) -> bool: return Arsenal.LIST[id].has("evo") and can_evolve(p, id))


## Three cards for a level. A chest shows a single one: an evolution if one is due, and evolutions come from nowhere else.
## `refused`: what was just sent away with the dice does not come back at once, as long as there is enough else.
static func roll_offers(p: PlayerState, rng: RandomNumberGenerator, amount: int, chest := false, refused: Array[StringName] = []) -> Array[StringName]:
	var out: Array[StringName] = []
	var pool: Array[StringName] = []
	for id: StringName in Arsenal.LIST:
		if Arsenal.kind(id) < Arsenal.Kind.RUNE and allowed(p, id):
			if p.rank(id) == Arsenal.TOP and Arsenal.top(id) == Arsenal.EVOLVED:
				if chest and out.is_empty():
					out.append(id)
			elif not chest or p.rank(id) > 0:
				pool.append(id)
	_send_away(pool, refused, amount)
	if chest:
		amount = 1
		if out.is_empty() and pool.is_empty():
			return roll_offers(p, rng, 1) if p.weapons.size() < Arsenal.WEAPON_SLOTS else ([&"heal", &"gold"] as Array[StringName])
	var fresh := pool.filter(func(id: StringName) -> bool: return Arsenal.kind(id) == Arsenal.Kind.WEAPON and p.rank(id) == 0).size()
	while out.size() < amount and not pool.is_empty():
		var total := 0
		for id in pool:
			total += weight(p, id, fresh)
		var roll := rng.randi() % total
		var at := 0
		while roll >= weight(p, pool[at], fresh):
			roll -= weight(p, pool[at], fresh)
			at += 1
		out.append(pool[at])
		pool.remove_at(at)
	if out.is_empty():
		out.append_array([&"heal", &"gold"])
	return out


## The sage's stone gives one player two more picks, so with friends it stays away: they would only wait.
static func roll_runes(p: PlayerState, rng: RandomNumberGenerator, amount: int, friends := false, refused: Array[StringName] = []) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id: StringName in Arsenal.LIST:
		if Arsenal.kind(id) == Arsenal.Kind.RUNE and p.rank(id) == 0 and not (friends and id == &"sage"):
			pool.append(id)
	_send_away(pool, refused, amount)
	var out: Array[StringName] = []
	while out.size() < amount and not pool.is_empty():
		var at := rng.randi() % pool.size()
		out.append(pool[at])
		pool.remove_at(at)
	return out


static func _send_away(pool: Array[StringName], refused: Array[StringName], amount: int) -> void:
	for id in refused:
		if pool.size() > amount:
			pool.erase(id)


static func apply(p: PlayerState, id: StringName) -> void:
	var info: Dictionary = Arsenal.LIST[id]
	if info["kind"] == Arsenal.Kind.GIFT:
		if id == &"heal":
			p.heal(p.max_hp * 0.25, id)
		else:
			p.gold += 25
		return
	var rank := p.rank(id) + 1
	p.ranks[id] = rank
	match info["kind"]:
		Arsenal.Kind.PASSIVE:
			if rank == 1:
				p.passives.append(id)
			for field: String in info["add"]:
				p.set(field, p.get(field) + info["add"][field])
			if id == &"max_hp":
				p.heal(25.0, id)
		Arsenal.Kind.RUNE:
			_rune(p, id)
		_:
			if rank == 1 and info["kind"] == Arsenal.Kind.WEAPON:
				p.weapons.append(id)
				p.gear_wait[id] = 0.4
			if info.has("hero"):
				var now := Arsenal.stats(id, rank)
				for field: String in now:
					p.set(field, now[field])


static func _rune(p: PlayerState, id: StringName) -> void:
	match id:
		&"glass":
			p.might += 0.45
			p.max_hp *= 0.7
			p.hp = minf(p.hp, p.max_hp)
		&"bulwark": p.armor += FORT_ARMOR
		&"flurry":
			p.extra += 3
			p.might -= 0.25
		&"giant":
			p.area += 0.3
			p.max_hp += 40.0
			p.heal(40.0, id)
			p.speed *= 0.94
		&"sage": p.pending_levels += 2
		&"thirst":
			p.leech += THIRST
			p.leech_top += THIRST_TOP
			p.max_hp *= 0.85
			p.hp = minf(p.hp, p.max_hp)
		&"brim":
			p.leech += BRIM_LEECH
			p.leech_top += BRIM_TOP
			p.brim = BRIM
		&"glutton":
			p.leech += GLUTTON_LEECH
			p.leech_top += GLUTTON_TOP
		&"small":
			p.max_hp *= 0.8
			p.hp = minf(p.hp, p.max_hp)
			p.speed *= 1.14
			p.haste += 0.16
		&"mania":
			p.might -= 0.15
			p.mark_level = p.level
		&"momentum": p.mark_level = p.level
		&"heavy":
			p.might += 0.45
			p.haste -= 0.22
		&"overdrive":
			p.max_hp *= 0.5
			p.hp = minf(p.hp, p.max_hp)
		&"vacuum": p.pickup *= 0.5
		&"scholar": p.wisdom += 0.08
		&"sprinter":
			p.mark_speed = p.speed
			p.speed *= 1.08
		&"timeless": p.lasting += 0.55
		&"master":
			p.crit += 0.12
			p.crit_power = 3.0
