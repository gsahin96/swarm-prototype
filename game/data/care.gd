class_name Care
extends RefCounted
## What keeps a player alive: names and icons of the sources that have no card of their own, and what his health per
## second and his armour are made of. Only the table after a run reads this, no rule depends on it.

const PASSIVE := &"passive"     ## the class's own, see HeroInfo

const LIST := {
	&"born_regen": {"name": "Doğal yenilenme", "icon": "max_hp"},
	&"born_armor": {"name": "Doğal zırh", "icon": "bulwark"},
	&"smith_regen": {"name": "Demirci dinçliği", "icon": "regen"},
	&"smith_armor": {"name": "Demirci zırhı", "icon": "armor"},
	&"level": {"name": "Seviye atlama", "icon": "feast"},
	&"potion": {"name": "İksir", "icon": "heal"},
	&"fountain": {"name": "Can çeşmesi", "icon": "fountain"}}


## [[source, health per second], ...], together p.regen.
static func regen(p: PlayerState) -> Array[Array]:
	var card: float = Arsenal.LIST[&"regen"]["add"]["regen"] * p.rank(&"regen")
	var heart := minf(p.max_hp * Powers.HEART_REGEN, p.t_regen) if p.ranks.has(&"overdrive") else 0.0
	return [[&"regen", card], [&"tonic", p.tonic], [&"overdrive", heart], [&"wheel", p.t_regen - heart],
			[&"born_regen", p.born_regen], [&"smith_regen", p.regen - p.t_regen - p.tonic - card - p.born_regen]]


## [[source, points], ...], together p.armor.
static func armor(p: PlayerState) -> Array[Array]:
	var card: float = Arsenal.LIST[&"armor"]["add"]["armor"] * p.rank(&"armor")
	var fort := Upgrades.FORT_ARMOR if p.ranks.has(&"bulwark") else 0.0
	return [[&"armor", card], [&"bulwark", fort], [&"plates", p.t_armor],
			[&"born_armor", p.born_armor], [&"smith_armor", p.armor - p.t_armor - fort - card - p.born_armor]]
