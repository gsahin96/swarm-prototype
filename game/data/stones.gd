class_name Stones
extends RefCounted
## The gems that kings and giants leave behind. Three go into a hero's E and three into his R before a run, see Sockets for
## what they do. Names are kept by the save and travel to friends by their place in KEYS: never change or reorder them,
## add new ones at the end.

const E := 1
const R := 2
const KEYS: Array[StringName] = [&"ruby", &"flint", &"tigereye", &"amethyst", &"obsidian", &"garnet", &"moonstone", &"quartz", &"onyx",
		&"sapphire", &"amber", &"lapis", &"emerald", &"pearl", &"bloodstone", &"jade", &"coral", &"aquamarine", &"opal", &"starstone"]
const SLOTS := 3                     ## for each of the two abilities
const TIERS := 3
const NEED: Array[int] = [1, 3, 6]   ## how many of the same make the first, second and third tier
const GROW: Array[float] = [1.0, 1.35, 1.7]
const SPARE_GOLD := 60               ## for one more than the third tier needs
const ROMAN: Array[String] = ["", "I", "II", "III"]
const SEATS := 32                    ## as many kinds fit into what travels, see Perks

# --- where they come from -----------------------------------------------------------------------
const KNIGHT := 1                    ## the black knight leaves this many for everybody
const GATE := 1                      ## a king who is driven into his next phase
const KING: Array[int] = [1, 2, 3]   ## and who falls, by difficulty
const LUCK: Array[float] = [0.14, 0.18, 0.24]           ## the chance of every other giant
const FIRST: Array[StringName] = [&"ruby", &"flint", &"emerald"]        ## everybody starts with these
## What older runs earn when this version is started for the first time: one for every map won, one for the knight.
const THANKS: Array[StringName] = [&"sapphire", &"tigereye", &"amethyst", &"pearl", &"obsidian", &"amber", &"jade", &"aquamarine", &"quartz", &"bloodstone"]

enum Group { HARM, FLOW, GUARD, HOLD }
const GROUPS: Array[String] = ["Hasar", "Dolum", "Koruma", "Denetim"]

## Numbers for E and for R at the first tier. What `grow` names becomes stronger with the tier, a bare number of damage
## also with the player's level. `beat`: these numbers are for an E of six seconds; a quicker one gives less each time.
const DATA := {
	&"ruby": {"group": Group.HARM, "tone": Color(1.0, 0.33, 0.27), "e": {"damage": 26.0, "size": 2.7}, "r": {"damage": 95.0, "size": 5.0}, "grow": ["damage"], "beat": ["damage"],
		"says": "İlk vurduğu yerde {size} m'lik alev patlar: {damage} yetenek hasarı"},
	&"flint": {"group": Group.HARM, "tone": Color(0.72, 0.74, 0.8), "e": {"damage": 15.0, "count": 10}, "r": {"damage": 38.0, "count": 20}, "grow": ["damage"], "beat": ["damage"],
		"says": "Çevrene {count} taş kıymığı saçılır, her biri {damage} fiziksel hasar verir ve delip geçer"},
	&"tigereye": {"group": Group.HARM, "tone": Color(0.96, 0.68, 0.24), "e": {"share": 0.1, "seconds": 3.0}, "r": {"share": 0.25, "seconds": 9.0}, "grow": ["share"], "beat": ["seconds"],
		"says": "{seconds} sn boyunca fiziksel hasarın {share%} artar"},
	&"amethyst": {"group": Group.HARM, "tone": Color(0.72, 0.42, 1.0), "e": {"share": 0.1, "seconds": 3.0}, "r": {"share": 0.25, "seconds": 9.0}, "grow": ["share"], "beat": ["seconds"],
		"says": "{seconds} sn boyunca yetenek hasarın {share%} artar"},
	&"obsidian": {"group": Group.HARM, "tone": Color(0.5, 0.47, 0.66), "e": {"share": 0.55}, "r": {"share": 0.75}, "grow": ["share"],
		"says": "Canı yarının altına inmiş düşmana {share%} fazla vurur"},
	&"garnet": {"group": Group.HARM, "tone": Color(0.86, 0.2, 0.42), "e": {"share": 0.6}, "r": {"share": 0.8}, "grow": ["share"],
		"says": "Seçkinlere, Kara Şövalye'ye ve krala {share%} fazla vurur"},
	&"moonstone": {"group": Group.HARM, "tone": Color(0.78, 0.86, 1.0), "e": {"share": 0.45}, "r": {"share": 0.6}, "grow": ["share"],
		"says": "Yavaşlamış, donmuş ya da tutulmuş düşmana {share%} fazla vurur"},
	&"quartz": {"group": Group.HARM, "tone": Color(1.0, 0.72, 0.84), "e": {"share": 0.24}, "r": {"share": 0.34}, "grow": ["share"],
		"says": "Bu yeteneğin kritik şansı {share%} artar"},
	&"onyx": {"group": Group.HARM, "tone": Color(0.62, 0.64, 0.72), "e": {"share": 0.45, "cost": 0.04}, "r": {"share": 0.65, "cost": 0.12}, "grow": ["share"], "beat": ["cost"],
		"says": "Hasarı {share%} artar, ama her kullanış azami canının {cost%} kadarını götürür. Öldürmez"},
	&"sapphire": {"group": Group.FLOW, "tone": Color(0.3, 0.55, 1.0), "e": {"share": 0.15}, "r": {"share": 0.17}, "grow": ["share"],
		"says": "{share%} daha çabuk dolar"},
	&"amber": {"group": Group.FLOW, "tone": Color(1.0, 0.76, 0.2), "e": {"seconds": 0.06, "top": 0.15}, "r": {"seconds": 0.2, "top": 0.15}, "grow": ["seconds", "top"],
		"says": "Öldürdüğü her düşman ve krala her vuruşu dolmasını {seconds} sn kısaltır, bir kullanışta en çok {top%}"},
	&"lapis": {"group": Group.FLOW, "tone": Color(0.36, 0.44, 0.95), "e": {"share": 0.14}, "r": {"seconds": 8.0, "share": 0.4}, "grow": ["share"],
		"says": "Her kullanış R'yi {sooner} sn öne çeker", "says_r": "E hemen dolar ve {seconds} sn boyunca {share%} daha çabuk dolar"},
	&"emerald": {"group": Group.GUARD, "tone": Color(0.25, 0.9, 0.5), "e": {"share": 0.05}, "r": {"share": 0.25}, "grow": ["share"], "beat": ["share"],
		"says": "Azami canının {share%} kadarı dolar, yakındaki dostlarınınki de yarısı kadar"},
	&"pearl": {"group": Group.GUARD, "tone": Color(0.95, 0.94, 0.9), "e": {"share": 0.06, "seconds": 4.0}, "r": {"share": 0.26, "seconds": 8.0}, "grow": ["share"], "beat": ["share"],
		"says": "{seconds} sn süren, azami canının {share%} kadarı bir kalkan verir, yakındaki dostlarına da yarısını"},
	&"bloodstone": {"group": Group.GUARD, "tone": Color(0.78, 0.3, 0.36), "e": {"share": 0.03, "top": 0.05}, "r": {"share": 0.03, "top": 0.2}, "grow": ["share", "top"], "beat": ["top"],
		"says": "Verdiği hasarın {share%} kadarı can olarak döner, bir kullanışta en çok azami canının {top%} kadarı"},
	&"jade": {"group": Group.GUARD, "tone": Color(0.45, 0.85, 0.66), "e": {"armor": 4.0, "feet": 0.12, "seconds": 3.0}, "r": {"armor": 7.0, "feet": 0.16, "seconds": 8.0}, "grow": ["armor"], "beat": ["seconds"],
		"says": "{seconds} sn boyunca {armor} zırh ve {feet%} koşma hızı kazanırsın"},
	&"coral": {"group": Group.GUARD, "tone": Color(1.0, 0.56, 0.44), "e": {"health": 0.8, "top": 40.0}, "r": {"health": 6.0, "top": 40.0}, "grow": ["health", "top"], "beat": ["health"],
		"says": "Her kullanış bu tur boyunca azami canını {health} artırır, en çok {top}"},
	&"aquamarine": {"group": Group.HOLD, "tone": Color(0.4, 0.92, 0.95), "e": {"seconds": 1.4}, "r": {"seconds": 2.6}, "grow": ["seconds"],
		"says": "Vurduğu düşmanlar {seconds} sn yavaşlar"},
	&"opal": {"group": Group.HOLD, "tone": Color(0.72, 1.0, 0.86), "e": {"damage": 4.0, "size": 2.1, "seconds": 1.2}, "r": {"damage": 7.0, "size": 3.4, "seconds": 2.8}, "grow": ["damage"], "beat": ["seconds"],
		"says": "İlk vurduğu yerde {seconds} sn süren {size} m'lik girdap sürüyü içine çeker, 0,3 sn arayla {damage} yetenek hasarı verir"},
	&"starstone": {"group": Group.HOLD, "tone": Color(1.0, 0.93, 0.55), "e": {"share": 0.12}, "r": {"share": 0.16}, "grow": ["share"],
		"says": "Alanı ve süresi {share%} artar"}}

## Abilities with nothing to widen or to draw out.
const NO_ROOM: Array[StringName] = [&"leap", &"discus"]
## Abilities that do next to nothing of the hero's damage: what makes them hit harder gives little.
const NO_BITE: Array[StringName] = [&"rewind", &"miracle", &"step", &"pool"]
## While these go on nobody can hurt or kill the hero. Stones that bring an ability back sooner do less for them and the
## starstone does not draw them out, or he would never be in danger again.
const SHELTERS: Array[StringName] = [&"pool", &"wrath", &"dance", &"miracle"]
const SHELTERED := 0.4
## Abilities that do a good part of all the hero's damage (measured, notlar/denge.md): what sharpens one of them pays best here.
const BITES: Array[StringName] = [&"warp", &"vines", &"slam", &"wrath", &"spear", &"army", &"meteor", &"ice", &"resound", &"chompers", &"leap", &"rain", &"reforge", &"plague"]
## An R that changes the hero himself for a while: a starstone in it widens everything he does until it ends.
const CHANGES: Array[StringName] = [&"dance", &"wrath", &"storm", &"bear", &"wyrm", &"finale", &"reforge"]
## Classes whose own shield stands most of the time.
const SHIELDED: Array[int] = [Hero.WARRIOR, Hero.PALADIN]

## The weapon and the passive that turn up on the cards more often with this stone: what is put in before a run has a say in
## what becomes of the hero.
const CALLS := {
	&"ruby": [&"breath", &"area"], &"flint": [&"daggers", &"count"], &"tigereye": [&"axes", &"might"], &"amethyst": [&"lightning", &"sorcery"],
	&"obsidian": [&"crescent", &"crit"], &"garnet": [&"crossbow", &"might"], &"moonstone": [&"frost", &"lasting"], &"quartz": [&"raven", &"crit"],
	&"onyx": [&"keg", &"drain"], &"sapphire": [&"boomerang", &"haste"], &"amber": [&"cavalry", &"wisdom"], &"lapis": [&"fairy", &"haste"],
	&"emerald": [&"aura", &"regen"], &"pearl": [&"icearmor", &"armor"], &"bloodstone": [&"bats", &"drain"], &"jade": [&"golem", &"speed"],
	&"coral": [&"chalice", &"max_hp"], &"aquamarine": [&"flask", &"lasting"], &"opal": [&"vortex", &"area"], &"starstone": [&"bell", &"pickup"]}
const CALL := 4                      ## times as often
const CALL_PASSIVE := 2.5            ## passives are fewer: the same one would lie on every second screen

## What a stone has done is told in this measure at the end of a run; the others say how much damage it was.
const MEASURE := {&"sapphire": ["Kısalttığı bekleme", " sn"], &"amber": ["Kısalttığı bekleme", " sn"], &"lapis": ["Kısalttığı bekleme", " sn"],
	&"emerald": ["Yenilediği can", ""], &"bloodstone": ["Yenilediği can", ""], &"pearl": ["Soğurduğu hasar", ""], &"jade": ["Soğurduğu hasar", ""],
	&"coral": ["Kattığı azami can", ""], &"aquamarine": ["Yavaşlattığı düşman", ""], &"starstone": ["Büyüttüğü kullanış", ""],
	&"tigereye": ["Kattığı hasar", ""], &"amethyst": ["Kattığı hasar", ""], &"obsidian": ["Kattığı hasar", ""], &"garnet": ["Kattığı hasar", ""],
	&"moonstone": ["Kattığı hasar", ""], &"quartz": ["Kattığı hasar", ""], &"onyx": ["Kattığı hasar", ""]}
## Abilities that slow, freeze or hold by themselves: the moonstone always finds somebody.
const HOLDS: Array[StringName] = [&"ice", &"rain", &"vines", &"pool", &"plague", &"chompers", &"hook", &"walls", &"warp", &"finale", &"fort", &"ward", &"wings", &"charge", &"slam", &"kick"]


static func index(id: StringName) -> int:
	return KEYS.find(id)


## The tier that this many of the same make, 0 = none.
static func tier_of(copies: int) -> int:
	var out := 0
	for need in NEED:
		out += 1 if copies >= need else 0
	return out


static func ability(hero: int, part: int) -> StringName:
	return Arsenal.HERO_SKILL[hero] if part == E else Arsenal.HERO_ULT[hero]


## How much of what is given at every use a hero's E gives, by how often he can use it. R: always all of it.
static func beat(hero: int, part: int) -> float:
	return clampf(float(Arsenal.stats(Arsenal.HERO_SKILL[hero], 1)["skill_cooldown"]) / 6.0, 0.5, 1.5) if part == E else 1.0


## One number of a stone as it works for this hero. Damage is for the first level, see growth().
static func number(id: StringName, part: int, tier: int, field: String, hero: int) -> float:
	var d: Dictionary = DATA[id]
	var out := float(d["e" if part == E else "r"][field])
	if field in d["grow"]:
		out *= GROW[clampi(tier, 1, TIERS) - 1]
	if ability(hero, 3 - part if id == &"lapis" else part) in SHELTERS and (id == &"sapphire" or id == &"lapis" and field == "share" or id == &"amber" and field == "top"):
		out *= SHELTERED
	return out * beat(hero, part) if field in d.get("beat", []) else out


## Damage of the stones themselves grows with the level, and more and more: so do the weapons, with their ranks and evolutions.
static func growth(level: int) -> float:
	return 1.0 + 0.15 * (level - 1) + 0.003 * (level - 1) * (level - 1)


## What it does in this ability, with the numbers of this hero.
## `area` and `lasting` are what he has of both in a run.
static func says(id: StringName, part: int, tier: int, hero: int, level := 1, area := 1.0, lasting := 1.0) -> String:
	var d: Dictionary = DATA[id]
	var out: String = d["says_r"] if part == R and d.has("says_r") else d["says"]
	if id == &"starstone":
		out = _stretched(ability(hero, part))
	var numbers: Dictionary = d["e" if part == E else "r"]
	for field: String in numbers:
		var n := number(id, part, tier, field, hero) * (area if field == "size" else lasting if field == "seconds" and id == &"opal" else 1.0)
		out = out.replace("{%s%%}" % field, "%" + Arsenal.number(snappedf(n * 100.0, 0.5 if n < 0.1 else 1.0)))
		out = out.replace("{%s}" % field, Arsenal.number(snappedf(n * growth(level), 1.0) if field == "damage" else snappedf(n, 1.0 if n >= 10.0 else (0.1 if n >= 1.0 else 0.01))))
	if "{sooner}" in out:
		out = out.replace("{sooner}", Arsenal.number(snappedf(number(id, part, tier, "share", hero) * float(Arsenal.stats(Arsenal.HERO_SKILL[hero], 1)["skill_cooldown"]), 0.1)))
	return out


## What the starstone does is not the same for every ability.
static func _stretched(a: StringName) -> String:
	if a == &"walls":                    # only a third of it reaches them
		return "Süresi {share%} artar, duvarlar biraz daha uzağa dikilir"
	if a in CHANGES:
		return ("" if a in SHELTERS else "Süresi {share%} artar. ") + "O sürerken bütün etki alanların {share%} büyür"
	return "Alanı {share%} artar" if a in SHELTERS else "Alanı ve süresi {share%} artar"


## Why it is of little use in this ability, "" if it is not.
static func why_not(hero: int, part: int, id: StringName) -> String:
	if fit(hero, part, id) > 0:
		return ""
	match id:
		&"tigereye": return "Ama bu sınıfın E'si de R'si de fiziksel vurmaz"
		&"amethyst": return "Ama bu sınıfın E'si de R'si de fiziksel vurur"
		&"aquamarine": return "Ama bu yetenek zaten yavaşlatıyor ya da tutuyor"
		&"starstone": return "Ama bu yeteneğin büyüyecek bir alanı yok"
		&"emerald": return "Ama Mucize evrimleşince canı zaten doldurur"
	return "Ama bu yetenek çok az hasar verir"


## How many of his stones call for this weapon or passive.
static func calling(p: PlayerState, id: StringName) -> int:
	var out := 0
	for stone in p.sockets:
		if stone != &"" and id in CALLS[stone]:
			out += 1
	return out


## How well it goes with this ability: 0 little use, 1 good, 2 made for it.
static func fit(hero: int, part: int, id: StringName) -> int:
	var a := ability(hero, part)
	var steel := Arsenal.HERO_TYPE[hero] == Arsenal.Type.PHYSICAL
	match id:
		&"ruby": return 1 if steel else 2
		&"flint": return 2 if steel else 1
		&"tigereye": return 2 if steel else 0
		&"amethyst": return 0 if steel else 2
		&"obsidian", &"garnet", &"quartz", &"onyx": return 0 if a in NO_BITE else (2 if a in BITES else 1)
		&"moonstone": return (2 if a in HOLDS else 1) if not a in NO_BITE or a in HOLDS else 0
		&"starstone": return 0 if a in NO_ROOM else 1
		&"aquamarine": return 0 if a in HOLDS else 1
		&"emerald": return 0 if a == &"miracle" else 1
		&"opal": return 2 if Traits.LIST[hero]["far"] == false and not hero in SHIELDED else 1
		&"pearl": return 2 if Traits.LIST[hero]["far"] == false and not hero in SHIELDED else 1
		&"jade": return 2 if Traits.LIST[hero]["far"] == false else 1
	return 1


## Six stones that go well with this hero, out of those with a tier in `tiers`: what fits best, then what has come furthest,
## and in one ability rather three different things than three times the same. What calls the class's own favourite weapon or
## passive comes first, so that every class is offered a set of its own.
static func suggest(hero: int, tiers: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = [&"", &"", &"", &"", &"", &""]
	for place: int in [0, 3, 1, 4, 2, 5]:
		var part := E if place < SLOTS else R
		var best := -INF
		var chosen := &""
		for i in KEYS.size():
			var id := KEYS[i]
			if int(tiers.get(id, 0)) == 0 or id in out:
				continue
			var worth := fit(hero, part, id) * 3.0 + int(tiers[id]) * 1.5 + _kin(hero, id) + float((i * 7 + hero * 3 + part) % KEYS.size()) * 0.05
			for n in range((part - 1) * SLOTS, part * SLOTS):
				if out[n] != &"" and DATA[out[n]]["group"] == DATA[id]["group"]:
					worth -= 2.0
			if worth > best:
				best = worth
				chosen = id
		out[place] = chosen
	return out


static func _kin(hero: int, id: StringName) -> float:
	var out := 0.0
	if Traits.fond(hero, CALLS[id][0]):
		out += 2.5
	elif Arsenal.type(CALLS[id][0]) != Arsenal.HERO_TYPE[hero]:
		out -= 1.0
	return out + (1.5 if Traits.calm(hero, CALLS[id][1]) else 0.0)


## Which one falls for this player: rather one he does not have yet, or not often.
static func draw(p: PlayerState, rng: RandomNumberGenerator) -> StringName:
	var total := 0
	for i in KEYS.size():
		total += _pull(p, i)
	var roll := rng.randi() % total
	for i in KEYS.size():
		roll -= _pull(p, i)
		if roll < 0:
			return KEYS[i]
	return KEYS[0]


static func _pull(p: PlayerState, i: int) -> int:
	var tier := p.owned[i] if i < p.owned.size() else 0
	return maxi([16, 8, 4, 1][tier] >> mini(p.finds.count(KEYS[i]), 4), 1)
