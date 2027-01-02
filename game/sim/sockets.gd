class_name Sockets
extends RefCounted
## What the stones in E and R do in a run. Nothing is kept here: what is in the sockets and what it has left behind for the next
## seconds lies in PlayerState, what has to be known at every single blow in Horde (see `force`, `part_of`, `gems`).

const NEAR := 9.0                    ## friends this close get their share
const FRIEND := 0.5
const EVERY := 0.3                   ## the whirl of the opal
## What Horde keeps about the stones of each ability, in its `gems`.
enum { LOW, BIG, HELD, EDGE, PRICE, SLOW, GEMS }


## The stones a player brings along, from what Perks packed: owned tiers and six sockets.
static func fit(p: PlayerState, owned: PackedByteArray, sockets: Array) -> void:
	p.owned = owned
	for i in p.sockets.size():
		var id: StringName = sockets[i] if i < sockets.size() else &""
		p.sockets[i] = id
		p.tiers[i] = maxi(owned[Stones.index(id)], 1) if id != &"" else 0
	for part: int in [Stones.E, Stones.R]:
		p.quick[part - 1] = value(p, part, &"sapphire", "share")


## The tier of a stone in this ability, 0 = it is not there.
static func tier(p: PlayerState, part: int, id: StringName) -> int:
	for i in range((part - 1) * Stones.SLOTS, part * Stones.SLOTS):
		if p.sockets[i] == id:
			return p.tiers[i]
	return 0


## One number of it, or 0 without it.
static func value(p: PlayerState, part: int, id: StringName, field: String) -> float:
	var t := tier(p, part, id)
	return Stones.number(id, part, t, field, p.hero) if t > 0 else 0.0


## Uses E or R, with everything its stones add before and after.
static func cast(sim: RunSim, slot: int, part: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var hero := Hero.of(p.hero)
	if p.stones() == 0:
		if part == Stones.E:
			hero.skill(sim, slot, c)
		else:
			hero.ultimate(sim, slot, c)
		return
	var b := slot * 2 + part - 1
	p.ambered[part - 1] = 0.0
	p.bled[part - 1] = 0.0
	sim.horde.armed[b] = 1 if tier(p, part, &"ruby") + tier(p, part, &"opal") > 0 else 0
	_sharpen(p, part)
	forge(sim, slot)
	var area := p.area
	var lasting := p.lasting
	var star := value(p, part, &"starstone", "share")
	p.area *= 1.0 + star
	p.lasting = long(p, part)
	p.casting = part
	p.used[part - 1] = sim.time
	if part == Stones.E:
		hero.skill(sim, slot, c)
	else:
		hero.ultimate(sim, slot, c)
	p.casting = 0
	p.area = area
	p.lasting = lasting
	if part == Stones.R and star > 0.0:         # a transformation reads the numbers as it goes on, its last blow as well
		p.star = star
		p.star_left = _running(p) + RunSim.TICK * 1.5 if _running(p) > 0.0 else 0.0
	if star > 0.0:
		p.thank(&"starstone", 1.0)
	# The onyx is paid afterwards: turning back the time must not bring the price back.
	p.hp = maxf(p.hp - p.max_hp * value(p, part, &"onyx", "cost"), minf(p.hp, 1.0))
	_give(sim, slot, part)


## How far E or R reaches, for what happens after the use: a landing, a trap, a totem, the second wave. While it is being used, and
## while an R goes on from tick to tick, the starstone is in p.area already.
static func wide(p: PlayerState, part: int) -> float:
	if p.casting == part or (part == Stones.R and p.star_left > 0.0):
		return p.area
	return p.area * (1.0 + value(p, part, &"starstone", "share"))


## The same for how long it lasts.
static func long(p: PlayerState, part: int) -> float:
	return p.lasting if p.casting == part or Stones.ability(p.hero, part) in Stones.SHELTERS else p.lasting * (1.0 + value(p, part, &"starstone", "share"))


## What an earlier use left burning does not set off the ruby and the opal of the last one: those wait for where that one
## strikes. Returns what has to be armed again afterwards, or -1.
static func hush(sim: RunSim, z: Dictionary) -> int:
	var slot: int = z["by"]
	if slot < 0 or slot >= sim.players.size():
		return -1
	var part := sim.horde.part_of[slot * Horde.SOURCES + Arsenal.index(z["source"])]
	if part == 0 or float(z["born"]) >= sim.players[slot].used[part - 1] or sim.horde.armed[slot * 2 + part - 1] == 0:
		return -1
	sim.horde.armed[slot * 2 + part - 1] = 0
	return slot * 2 + part - 1


## How long the R that was just used will go on, if it is one that works from tick to tick.
static func _running(p: PlayerState) -> float:
	match p.hero:
		Hero.ROGUE: return p.dance_left
		Hero.BARBARIAN: return p.wrath_left
		Hero.SHAMAN: return p.storm_left
		Hero.DRUID: return p.bear_left
		Hero.MONK: return p.wyrm_left
		Hero.BARD: return p.finale_left
		Hero.EXILE: return p.whole_left
	return 0.0


## The tiger's eye and the amethyst. The stronger one of two that overlap counts, the longer time stays.
static func _sharpen(p: PlayerState, part: int) -> void:
	for n in 2:
		var id: StringName = [&"tigereye", &"amethyst"][n]
		if tier(p, part, id) > 0:
			p.keen_share[n] = maxf(value(p, part, id, "share"), p.keen_share[n] if p.keen_left[n] > 0.0 else 0.0)
			p.keen_left[n] = maxf(p.keen_left[n], value(p, part, id, "seconds"))


static func _give(sim: RunSim, slot: int, part: int) -> void:
	var p := sim.players[slot]
	var heal := value(p, part, &"emerald", "share")
	var shield := value(p, part, &"pearl", "share")
	if heal + shield > 0.0:
		for i in sim.players.size():
			var other := sim.players[i]
			if not other.alive or other.pos.distance_to(p.pos) > NEAR:
				continue
			var share := 1.0 if i == slot else FRIEND
			if heal > 0.0:
				other.heal(other.max_hp * heal * share, &"emerald", null if i == slot else p)
			if shield > 0.0:
				# It comes on top of every other shield, but the same pearl is made whole again and not piled up with every use.
				var more: float = other.max_hp * shield * share - other.shield_parts.get(&"pearl", 0.0)
				if more > 0.0:
					other.shield_to(maxf(other.shield, minf(other.shield + more, other.max_hp)), &"pearl", slot)
					other.pearl_until = sim.time + value(p, part, &"pearl", "seconds")
			sim.gleams.append({"at": other.pos, "id": &"emerald" if heal > 0.0 else &"pearl", "by": slot, "slot": i})
	if tier(p, part, &"jade") > 0:
		p.jade_armor = maxf(value(p, part, &"jade", "armor"), p.jade_armor if p.jade_left > 0.0 else 0.0)
		p.jade_feet = maxf(value(p, part, &"jade", "feet"), p.jade_feet if p.jade_left > 0.0 else 0.0)
		p.jade_left = maxf(p.jade_left, value(p, part, &"jade", "seconds"))
		sim.gleams.append({"at": p.pos, "id": &"jade", "by": slot, "slot": slot})
	if tier(p, part, &"coral") > 0:
		var more := minf(value(p, part, &"coral", "health"), value(p, part, &"coral", "top") - p.grown[part - 1])
		if more > 0.0:
			p.grown[part - 1] += more
			p.max_hp += more
			p.heal(more, &"coral")
	if tier(p, part, &"lapis") > 0:
		if part == Stones.E:
			var sooner := minf(value(p, part, &"lapis", "share") * float(Arsenal.stats(Arsenal.HERO_SKILL[p.hero], 1)["skill_cooldown"]), p.ult_wait)
			p.ult_wait -= sooner
			p.thank(&"lapis", sooner / p.recovery(Stones.R))
		else:
			p.thank(&"lapis", p.skill_wait / p.recovery(Stones.E))
			p.charges = p.charge_top
			p.skill_wait = 0.0
			p.rush = value(p, part, &"lapis", "share")
			p.rush_left = value(p, part, &"lapis", "seconds")
	if tier(p, part, &"flint") > 0:
		_scatter(sim, slot, part)


## Shards of flint fly off to all sides.
static func _scatter(sim: RunSim, slot: int, part: int) -> void:
	var p := sim.players[slot]
	var amount := int(value(p, part, &"flint", "count"))
	var power := sim.blow(slot) * value(p, part, &"flint", "damage") * Stones.growth(p.level)
	for n in amount:
		var way := Exact.from_angle(n * TAU / amount + p.facing)
		var i := sim.bolts.launch(p.pos + way * 0.6, way * 19.0, 0.42 if part == Stones.E else 0.62, power, slot, Bolts.SPLINTER, part == Stones.R)
		if i >= 0:
			sim.bolts.pierce[i] = 3
			sim.bolts.from[i] = Arsenal.index(&"flint")
			sim.bolts.loud[i] = 1 if sim.horde.loud else 0
	sim.horde.loud = false


## What a stone has given this player in this run, in its own measure: see Stones.MEASURE.
static func gave(sim: RunSim, slot: int, id: StringName) -> float:
	var p := sim.players[slot]
	match id:
		&"coral": return p.grown[0] + p.grown[1]
		&"ruby", &"flint", &"opal": return sim.horde.tally[slot * Horde.SOURCES + Arsenal.index(id)]
		&"emerald", &"bloodstone": return p.healed.get(id, 0.0)
		&"pearl", &"jade": return p.warded.get(id, 0.0)
	return sim.horde.gifts[slot * Stones.KEYS.size() + Stones.index(id)] + p.gave.get(id, 0.0)


## Every tick, before the player does anything: what the last uses left behind runs out.
static func tick(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	for n in 2:
		p.keen_left[n] = maxf(p.keen_left[n] - RunSim.TICK, 0.0)
	p.jade_left = maxf(p.jade_left - RunSim.TICK, 0.0)
	p.star_left = maxf(p.star_left - RunSim.TICK, 0.0)
	p.rush_left = maxf(p.rush_left - RunSim.TICK, 0.0)
	# What a tick does on top of a plain one is waiting that somebody without the stone still has before him.
	if p.skill_wait > 0.0:
		p.thank(&"sapphire", RunSim.TICK * p.quick[0])
		p.thank(&"lapis", RunSim.TICK * p.rush if p.rush_left > 0.0 else 0.0)
	if p.ult_wait > 0.0:
		p.thank(&"sapphire", RunSim.TICK * p.quick[1])
	forge(sim, slot)


## Writes what every weapon's damage is multiplied with into the horde's table, whenever something about it has changed.
static func forge(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var h := sim.horde
	var tiger := 1.0 + (p.keen_share[0] if p.keen_left[0] > 0.0 else 0.0)
	var violet := 1.0 + (p.keen_share[1] if p.keen_left[1] > 0.0 else 0.0)
	var steel := maxf(p.physical, 0.1) * tiger
	var magic := maxf(p.sorcery, 0.1) * violet
	var blade := 1.0 if p.hero == Hero.EXILE and p.whole_left > 0.0 else 0.0
	var k := slot * Horde.FORGED
	if h.forged[k] == steel and h.forged[k + 1] == magic and h.forged[k + 2] == blade and h.forged[k + 3] == p.crit_power and h.forged[k + 4] == p.crit:
		return
	h.forged[k] = steel
	h.forged[k + 1] = magic
	h.forged[k + 2] = blade
	h.forged[k + 3] = p.crit_power
	h.forged[k + 4] = p.crit
	var at := slot * Horde.SOURCES
	var n := 0
	for id: StringName in Arsenal.LIST:
		var power: float = [1.0, steel, magic][Arsenal.type(id)]
		if Traits.fond(p.hero, id):
			power *= Traits.FOND
		h.force[at + n] = power
		h.lift[at + n] = [1.0, tiger, violet][Arsenal.type(id)]
		n += 1
	h.part_of[at + Arsenal.index(Arsenal.HERO_SKILL[p.hero])] = Stones.E
	h.part_of[at + Arsenal.index(Arsenal.HERO_ULT[p.hero])] = Stones.R
	if p.hero == Hero.EXILE:                # while his sword is whole every blow of it belongs to R
		h.part_of[at + Arsenal.index(&"runeblade")] = Stones.R if blade > 0.0 else 0
	for part: int in [Stones.E, Stones.R]:
		var g := (slot * 2 + part - 1) * GEMS
		h.gems[g + LOW] = value(p, part, &"obsidian", "share")
		h.gems[g + BIG] = value(p, part, &"garnet", "share")
		h.gems[g + HELD] = value(p, part, &"moonstone", "share")
		h.gems[g + PRICE] = value(p, part, &"onyx", "share")
		h.gems[g + EDGE] = minf(value(p, part, &"quartz", "share") / maxf(1.0 - p.crit, 0.05), 1.0)      # of the blows that are not critical anyway
		h.gems[g + SLOW] = value(p, part, &"aquamarine", "seconds")
		var source := at + Arsenal.index(Stones.ability(p.hero, part))
		h.force[source] *= 1.0 + value(p, part, &"onyx", "share")
		if part == Stones.R and blade > 0.0:
			h.force[at + Arsenal.index(&"runeblade")] *= 1.0 + value(p, part, &"onyx", "share")


## Once per tick, before the dead are counted: what the blows of E and R have set free.
static func tick_world(sim: RunSim) -> void:
	var h := sim.horde
	if not h.sparks.is_empty():
		var s := h.sparks.duplicate()
		h.sparks.clear()
		for i in range(0, s.size(), 4):
			_spark(sim, int(s[i + 2]), int(s[i + 3]), Vector2(s[i], s[i + 1]))
	for slot in sim.players.size():
		var p := sim.players[slot]
		for part: int in [Stones.E, Stones.R]:
			var b := slot * 2 + part - 1
			if h.reaped[b] > 0:
				_shorten(p, part, h.reaped[b])
				h.reaped[b] = 0
			if h.drained[b] > 0.0:
				if p.alive and tier(p, part, &"bloodstone") > 0:
					var gain := minf(h.drained[b] * value(p, part, &"bloodstone", "share"), p.max_hp * value(p, part, &"bloodstone", "top") - p.bled[part - 1])
					if gain > 0.0:                          # only what he had room for counts towards the limit
						var before := p.hp + p.shield
						p.steal(gain, &"bloodstone", sim.time, BloodHero.BRIM if p.hero == Hero.BLOODLORD else 0.0)
						p.bled[part - 1] += p.hp + p.shield - before
				h.drained[b] = 0.0


## Amber: every kill brings the ability closer.
static func _shorten(p: PlayerState, part: int, kills: int) -> void:
	var each := value(p, part, &"amber", "seconds")
	if each <= 0.0:
		return
	var whole := p.skill_cooldown if part == Stones.E else p.ult_cooldown
	var gain := minf(each * kills, whole * value(p, part, &"amber", "top") - p.ambered[part - 1])
	if gain <= 0.0:
		return
	p.ambered[part - 1] += gain
	p.thank(&"amber", minf(gain, p.skill_wait if part == Stones.E else p.ult_wait) / p.recovery(part))
	if part == Stones.E:
		p.skill_wait = maxf(p.skill_wait - gain, 0.0)
	else:
		p.ult_wait = maxf(p.ult_wait - gain, 0.0)


## The first blow after a use has struck somebody here.
static func _spark(sim: RunSim, slot: int, part: int, at: Vector2) -> void:
	var p := sim.players[slot]
	if tier(p, part, &"ruby") > 0:
		var r := value(p, part, &"ruby", "size") * p.area
		sim.blast(slot, &"ruby", at, r, value(p, part, &"ruby", "damage") * Stones.growth(p.level), 5.0)
		sim.bursts.append({"at": at, "radius": r, "kind": &"ruby", "by": slot})
	if tier(p, part, &"opal") > 0:
		var r := value(p, part, &"opal", "size") * p.area
		sim.add_zone(&"whirl", &"opal", slot, at, r, value(p, part, &"opal", "damage") * Stones.growth(p.level), EVERY, value(p, part, &"opal", "seconds") * p.lasting, true)
