class_name Perks
extends RefCounted
## Permanent upgrades from the blacksmith, bought with gold between runs.
## A player's ranks travel to the others as one byte each, in this order.

const LIST: Array[Dictionary] = [
	{"id": &"might", "name": "Bileme", "text": "Bütün hasarın +%3", "field": "might", "add": 0.03, "top": 5, "price": 120},
	{"id": &"max_hp", "name": "Dayanıklılık", "text": "Azami can +6", "field": "max_hp", "add": 6.0, "top": 5, "price": 90},
	{"id": &"armor", "name": "Zırh Ustalığı", "text": "Her darbe 0,3 azalır", "field": "armor", "add": 0.3, "top": 5, "price": 140},
	{"id": &"regen", "name": "Dinçlik", "text": "Saniyede +0,1 can", "field": "regen", "add": 0.1, "top": 5, "price": 110},
	{"id": &"speed", "name": "İyi Çizmeler", "text": "Koşma hızı +%1,5", "field": "speed", "add": 0.084, "top": 3, "price": 200},
	{"id": &"pickup", "name": "Uzun Kollar", "text": "Toplama alanı +%10", "field": "pickup", "add": 0.26, "top": 4, "price": 80},
	{"id": &"haste", "name": "Talim", "text": "Silahlar ve yetenekler %2 hızlanır", "field": "haste", "add": 0.02, "top": 5, "price": 150},
	{"id": &"wisdom", "name": "Kütüphane", "text": "Kazanılan deneyim +%3 (takımda bölüşülür)", "field": "wisdom", "add": 0.03, "top": 5, "price": 130},
	{"id": &"greed", "name": "Pazarlık", "text": "Kazanılan altın +%10", "field": "greed", "add": 0.1, "top": 5, "price": 100},
	{"id": &"area", "name": "Geniş Kucak", "text": "Etki alanları +%3", "field": "area", "add": 0.03, "top": 4, "price": 160},
	{"id": &"lasting", "name": "Sabır", "text": "Etkiler %4 uzun sürer", "field": "lasting", "add": 0.04, "top": 4, "price": 120},
	{"id": &"crit", "name": "Keskin Bakış", "text": "Kritik şansı +%2", "field": "crit", "add": 0.02, "top": 4, "price": 170},
	{"id": &"boon", "name": "Komutanın Dostu", "text": "Komutan desteği %20 uzun sürer", "field": "boon_time", "add": 0.2, "top": 3, "price": 150},
	{"id": &"dice", "name": "Hileli Zar", "text": "Her turda +1 yeniden çekme hakkı", "field": "rerolls", "add": 1, "top": 4, "price": 220},
	{"id": &"count", "name": "Yedek Sadak", "text": "Bütün silahlara +1 mermi", "field": "extra", "add": 1, "top": 1, "price": 2500},
	{"id": &"spirit", "name": "Ruh Gücü", "text": "Hasar +%1, saldırı hızı +%0,5. Sonu yok", "field": "spirit", "add": 1, "top": 100, "price": 400}]

## What objectives open, one bit each, sent along with the ranks. Without a list everything is open.
const LOCKS: Array[StringName] = [&"boomerang", &"bouncer", &"cavalry", &"breath", &"icearmor", &"crescent", &"trail", &"golem", &"bell", &"vortex", &"fairy",
		&"wisdom", &"slot5", &"slot6"]
const LOCK_BYTES := 2
## Behind them: how far every stone has come, two bits each, and what sits in the six sockets of the hero chosen.
const STONE_BYTES := Stones.SEATS / 4
const SOCKET_BYTES := Stones.SLOTS * 2


static func size() -> int:
	return LIST.size() + LOCK_BYTES + STONE_BYTES + SOCKET_BYTES


static func price(index: int, rank: int) -> int:
	return int(LIST[index]["price"]) + (int(LIST[index]["price"]) * rank if LIST[index]["id"] != &"spirit" else rank * 20)


## What `rank` ranks add up to, in words.
static func gain(index: int, rank: int) -> String:
	var perk := LIST[index]
	var sum := float(perk["add"]) * rank
	match perk["id"]:
		&"max_hp": return "+%d can" % roundi(sum)
		&"armor": return "%s zırh" % Arsenal.number(snappedf(sum, 0.1))
		&"regen": return "+%s can/sn" % Arsenal.number(snappedf(sum, 0.1))
		&"speed": return "+%%%s" % Arsenal.number(snappedf(1.5 * rank, 0.1))
		&"pickup": return "+%%%d" % (10 * rank)
		&"dice": return "+%d zar" % rank
		&"count": return "+%d mermi" % rank
		&"spirit": return "Kademe %d" % rank
	return "+%%%d" % roundi(sum * 100.0)


## Ranks and locks as they travel: one number per perk, then the opened things as bits, then the stones: `tiers` by name,
## `sockets` the names in E and R, &"" for an empty one.
static func pack(ranks: Array, opened: Array, tiers := {}, sockets: Array = []) -> Array[int]:
	var bits := 0
	for i in LOCKS.size():
		if LOCKS[i] in opened:
			bits |= 1 << i
	var out := clean(ranks)
	out[LIST.size()] = bits & 255
	out[LIST.size() + 1] = bits >> 8
	var from := LIST.size() + LOCK_BYTES
	for i in Stones.KEYS.size():
		out[from + i / 4] |= clampi(int(tiers.get(Stones.KEYS[i], 0)), 0, Stones.TIERS) << (i % 4) * 2
	for i in mini(sockets.size(), SOCKET_BYTES):
		out[from + STONE_BYTES + i] = Stones.index(sockets[i]) + 1
	return clean(out)


static func _tier(ranks: Array[int], stone: int) -> int:
	return (ranks[LIST.size() + LOCK_BYTES + stone / 4] >> (stone % 4) * 2) & 3


## The stones in the sockets, by name.
static func sockets(ranks: Array[int]) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in SOCKET_BYTES:
		var n := ranks[LIST.size() + LOCK_BYTES + STONE_BYTES + i]
		out.append(Stones.KEYS[n - 1] if n > 0 else &"")
	return out


## The tier of every stone, in the order of Stones.KEYS.
static func owned(ranks: Array[int]) -> PackedByteArray:
	var out := PackedByteArray()
	for i in Stones.KEYS.size():
		out.append(_tier(ranks, i))
	return out


## May come from a stranger's computer: right length, nothing beyond the top.
static func clean(ranks: Array) -> Array[int]:
	var out: Array[int] = []
	for i in size():
		var top: int = LIST[i]["top"] if i < LIST.size() else 255
		out.append(clampi(int(ranks[i]) if i < ranks.size() else 0, 0, top))
	var seen := {}                          # only what he owns, and nothing twice in one hero
	for i in range(size() - SOCKET_BYTES, size()):
		var n := out[i]
		if n > Stones.KEYS.size() or seen.has(n) or (n > 0 and _tier(out, n - 1) == 0):
			out[i] = 0
		elif n > 0:
			seen[n] = true
	return out


static func apply(p: PlayerState, ranks: Array) -> void:
	var safe := clean(ranks)
	for i in LIST.size():
		var perk := LIST[i]
		p.set(perk["field"], p.get(perk["field"]) + perk["add"] * safe[i])
	p.might += p.spirit * 0.01
	p.haste += p.spirit * 0.005
	p.hp = p.max_hp
	if ranks.size() < size():
		return
	var bits := safe[LIST.size()] | safe[LIST.size() + 1] << 8
	p.passive_slots = Arsenal.PASSIVE_SLOTS
	for i in LOCKS.size():
		if bits & (1 << i):
			continue
		if LOCKS[i] in [&"slot5", &"slot6"]:
			p.passive_slots -= 1
		else:
			p.locked.append(LOCKS[i])
	Sockets.fit(p, owned(safe), sockets(safe))
