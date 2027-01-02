class_name Care
extends RefCounted
## What keeps a player alive: names, texts and icons of the sources that have no card of their own, and what his health per
## second and his armour are made of. Only the table after a run reads this, no rule depends on it.

const PASSIVE := &"passive"     ## the class's own, see HeroInfo

const LIST := {
	&"born_regen": {"name": "Doğal yenilenme", "text": "Kahramanının kendiliğinden yenilediği can", "icon": "max_hp"},
	&"born_armor": {"name": "Doğal zırh", "text": "Kahramanının kendi zırhı, aldığı her darbeyi azaltır", "icon": "bulwark"},
	&"smith_regen": {"name": "Demirci dinçliği", "text": "Demirciden aldığın güçlendirmenin yenilediği can", "icon": "regen"},
	&"smith_armor": {"name": "Demirci zırhı", "text": "Demirciden aldığın zırh, her darbeyi azaltır", "icon": "armor"},
	&"level": {"name": "Seviye atlama", "text": "Her seviye atlayışta biraz can dolar", "icon": "feast"},
	&"potion": {"name": "İksir", "text": "Yerden toplanan can iksirleri", "icon": "heal"},
	&"rite": {"name": "Kralın şartı", "text": "Kralın istediğini yapınca dolan can", "icon": "seal"},
	&"fountain": {"name": "Can çeşmesi", "text": "Yaralıyken yanına gidince can veren çeşmeler", "icon": "fountain"}}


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
	var souls := p.soul * LanternHero.SOUL_ARMOR
	return [[&"armor", card], [&"bulwark", fort], [&"plates", p.t_armor - p.t_jade], [&"jade", p.t_jade], [PASSIVE, souls],
			[&"born_armor", p.born_armor], [&"smith_armor", p.armor - p.t_armor - fort - card - souls - p.born_armor]]
