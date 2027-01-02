class_name Traits
extends RefCounted
## What every class is good at and what it is bad at. `add` comes on top of what the class starts with (Hero.setup), `fond` are
## the two common weapons it handles best: they come up more often and hit harder. `calm` are the three passives that suit it,
## beside the one for its kind of damage: they only come up more often. The selection page shows all of it in
## plus and minus, worked out from the real numbers, so it can not say anything else than the rules do.
## Running speed is the same for everybody and stays so.

const FOND := 1.2                    ## how much harder the favourite weapons hit

const LIST: Array[Dictionary] = [
	{"far": true, "hard": 0, "fond": [&"lightning", &"breath"], "calm": [&"haste", &"area", &"wisdom"], "add": {"sorcery": 0.12, "physical": -0.25, "area": 0.1, "regen": -0.2}},
	{"far": true, "hard": 1, "fond": [&"crossbow", &"daggers"], "calm": [&"crit", &"count", &"speed"], "add": {"physical": 0.1, "sorcery": -0.25, "pickup": 0.52}},
	{"far": false, "hard": 0, "fond": [&"axes", &"golem"], "calm": [&"max_hp", &"armor", &"speed"], "add": {"physical": 0.1, "sorcery": -0.25}},
	{"far": true, "hard": 0, "fond": [&"aura", &"hammer"], "calm": [&"regen", &"area", &"lasting"], "add": {"sorcery": 0.08, "physical": -0.25, "lasting": 0.12, "mercy": 0.15, "haste": -0.06}},
	{"far": true, "hard": 2, "fond": [&"daggers", &"boomerang"], "calm": [&"speed", &"crit", &"count"], "add": {"physical": 0.08, "sorcery": -0.25, "haste": 0.07, "area": -0.08}},
	{"far": false, "hard": 1, "fond": [&"axes", &"bats"], "calm": [&"drain", &"speed", &"max_hp"], "add": {"physical": 0.15, "sorcery": -0.3, "pickup": -0.26}},
	{"far": true, "hard": 1, "fond": [&"flask", &"bell"], "calm": [&"lasting", &"wisdom", &"pickup"], "add": {"sorcery": 0.08, "physical": -0.25, "lasting": 0.1, "tamer": 0.12}},
	{"far": true, "hard": 1, "fond": [&"lightning", &"vortex"], "calm": [&"count", &"haste", &"lasting"], "add": {"sorcery": 0.1, "physical": -0.25, "lasting": 0.1, "haste": -0.05}},
	{"far": true, "hard": 1, "fond": [&"fairy", &"trail"], "calm": [&"area", &"regen", &"pickup"], "add": {"sorcery": 0.08, "physical": -0.25, "area": 0.08, "haste": -0.05}},
	{"far": false, "hard": 0, "fond": [&"bouncer", &"golem"], "calm": [&"armor", &"max_hp", &"count"], "add": {"physical": 0.08, "sorcery": -0.2, "armor": 0.5, "haste": -0.05}},
	{"far": false, "hard": 2, "fond": [&"crescent", &"raven"], "calm": [&"crit", &"haste", &"drain"], "add": {"physical": 0.08, "sorcery": -0.25, "haste": 0.07, "area": -0.08}},
	{"far": true, "hard": 1, "fond": [&"bell", &"fairy"], "calm": [&"wisdom", &"pickup", &"lasting"], "add": {"sorcery": 0.1, "physical": -0.25, "lasting": 0.12, "pickup": 0.52}},
	{"far": true, "hard": 2, "fond": [&"chalice", &"trail"], "calm": [&"drain", &"max_hp", &"speed"], "add": {"sorcery": 0.1, "physical": -0.25, "leech": 0.006, "leech_top": 0.6}},
	{"far": false, "hard": 2, "fond": [&"crescent", &"boomerang"], "calm": [&"lasting", &"crit", &"haste"], "add": {"physical": 0.08, "sorcery": -0.25, "pickup": -0.39}},
	{"far": true, "hard": 1, "fond": [&"keg", &"bouncer"], "calm": [&"haste", &"count", &"area"], "add": {"physical": 0.1, "sorcery": -0.25, "area": 0.1}},
	{"far": false, "hard": 1, "fond": [&"raven", &"cavalry"], "calm": [&"armor", &"wisdom", &"regen"], "add": {"physical": 0.12, "sorcery": -0.25, "lasting": 0.12, "pickup": -0.26}},
	{"far": true, "hard": 2, "fond": [&"vortex", &"frost"], "calm": [&"area", &"haste", &"lasting"], "add": {"sorcery": 0.08, "physical": -0.25, "ready": 0.1, "lasting": 0.1}},
	{"far": true, "hard": 1, "fond": [&"frost", &"icearmor"], "calm": [&"armor", &"area", &"regen"], "add": {"sorcery": 0.08, "physical": -0.25, "area": 0.08, "pickup": -0.39}}]

const HARD: Array[String] = ["Kolay", "Orta", "Zor"]

## What can be good or bad, in the order it is listed: field, what it is called, and whether it counts as a share of the usual.
const WORDS: Array[Array] = [["physical", "fiziksel hasar", true], ["sorcery", "yetenek hasarı", true], ["max_hp", "azami can", false], ["armor", "zırh", false],
		["crit", "kritik şansı", true], ["haste", "saldırı hızı", true], ["area", "etki alanı", true], ["lasting", "etki süresi", true], ["ready", "E ve R dolma hızı", true],
		["tamer", "yardımcıların hasarı", true], ["mercy", "verdiğin şifa", true], ["leech", "vurdukça can çalma", true], ["regen", "can yenilenmesi", true], ["pickup", "toplama alanı", true]]


static func apply(p: PlayerState) -> void:
	for field: String in LIST[p.hero]["add"]:
		p.set(field, p.get(field) + LIST[p.hero]["add"][field])
	p.hp = p.max_hp
	p.born_leech = p.leech


static func fond(hero: int, id: StringName) -> bool:
	return id in LIST[hero]["fond"]


static func calm(hero: int, id: StringName) -> bool:
	return id in LIST[hero]["calm"]


## [["+%12 yetenek hasarı", true], ...]: the good ones first. The favourite weapons are not among them.
static func lines(hero: int) -> Array[Array]:
	var usual := PlayerState.new()
	var p := PlayerState.new()
	p.hero = hero
	Hero.of(hero).setup(p)
	apply(p)
	var good: Array[Array] = []
	var bad: Array[Array] = []
	for w in WORDS:
		var is_share: bool = w[2]
		var gap: float = float(p.get(w[0])) - float(usual.get(w[0]))
		if is_share and float(usual.get(w[0])) > 0.0:
			gap /= float(usual.get(w[0]))
		if absf(gap) < 0.001:
			continue
		var size := "%" + Arsenal.number(snappedf(absf(gap) * 100.0, 0.1 if absf(gap) < 0.01 else 1.0)) if is_share else Arsenal.number(snappedf(absf(gap), 0.1))
		(good if gap > 0.0 else bad).append([("+" if gap > 0.0 else "−") + "\u2060" + size + " " + str(w[1]), gap > 0.0])
	return good + bad
