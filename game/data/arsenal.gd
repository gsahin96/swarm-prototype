class_name Arsenal
extends RefCounted
## Everything a card can give: weapons, E and R with their ranks and evolutions, passives, ancient powers.
## Ids are stable; saves and co-op refer to them.
##
## A weapon has ranks 1 to TOP; one more is its evolution, which needs the passive named in `pair`.
## `base` is rank 1, every entry of `ranks` overrides what changes, `evo` the same for the evolution.
## Entries with `hero` belong to one class: their numbers are written into PlayerState.

enum Kind { WEAPON, SKILL, ULT, PASSIVE, RUNE, GIFT, STONE }

## Every weapon, E and R deals one of two kinds of damage, and what makes one of them stronger does nothing for the other.
## What the map and the ancient powers do is neither.
enum Type { NONE, PHYSICAL, SORCERY }
const TYPES: Array[String] = ["", "Fiziksel", "Yetenek"]
const TYPE_ICONS: Array[StringName] = [&"", &"might", &"sorcery"]

const TOP := 5
const EVOLVED := TOP + 1
const WEAPON_SLOTS := 5
const PASSIVE_SLOTS := 6

const LIST := {
	# --- the classes ---------------------------------------------------------------------------
	&"missiles": {"kind": Kind.WEAPON, "hero": Hero.MAGE, "name": "Arkan Füzeler", "text": "Düşmana uçan büyü okları", "pair": &"haste",
		"base": {"bolt_damage": 17.0, "bolt_interval": 0.56, "bolt_count": 1, "bolt_pierce": 0, "bolt_splash": 0.0},
		"ranks": [{"bolt_damage": 24.0}, {"bolt_count": 2, "bolt_pierce": 1}, {"bolt_damage": 32.0, "bolt_interval": 0.48}, {"bolt_count": 3, "bolt_pierce": 2}],
		"evo": {"bolt_damage": 43.0, "bolt_count": 4, "bolt_pierce": 2, "bolt_splash": 1.7, "bolt_interval": 0.45},
		"evo_name": "Yıldız Seli", "evo_text": "Füzeler kayan yıldızlara dönüşür, her isabet çevresini patlatır"},
	&"meteor": {"kind": Kind.SKILL, "hero": Hero.MAGE, "name": "Meteor", "text": "Farenin olduğu yere düşer",
		"base": {"meteor_damage": 130.0, "meteor_radius": 3.8, "skill_cooldown": 6.0},
		"ranks": [{"meteor_damage": 200.0}, {"meteor_radius": 4.4}, {"meteor_damage": 255.0, "skill_cooldown": 5.0}, {"meteor_damage": 345.0, "meteor_radius": 4.9}],
		"evo": {"meteor_damage": 370.0}, "evo_name": "Kıyamet Taşları", "evo_text": "Art arda üç meteor düşer ve yer alev alır"},
	&"ice": {"kind": Kind.ULT, "hero": Hero.MAGE, "name": "Buz Çağı", "text": "Çevrendeki sürüyü dondurur",
		"base": {"ice_damage": 130.0, "ice_radius": 11.0, "ice_seconds": 3.0, "ult_cooldown": 45.0},
		"ranks": [{"ice_damage": 230.0}, {"ice_seconds": 3.8}, {"ult_cooldown": 37.0}, {"ice_damage": 400.0, "ice_seconds": 4.4}],
		"evo": {"ice_damage": 560.0, "ice_radius": 14.0}, "evo_name": "Ebedi Kış", "evo_text": "Buz çözülürken parçalanır ve ikinci kez vurur"},

	&"arrows": {"kind": Kind.WEAPON, "hero": Hero.ARCHER, "name": "Delici Oklar", "text": "Düşmanı delip geçen oklar", "pair": &"crit",
		"base": {"bolt_damage": 24.0, "bolt_interval": 0.8, "bolt_count": 1, "bolt_pierce": 1, "bolt_splash": 0.0},
		"ranks": [{"bolt_damage": 32.0}, {"bolt_count": 2}, {"bolt_damage": 40.0, "bolt_interval": 0.68}, {"bolt_count": 3, "bolt_pierce": 2}],
		"evo": {"bolt_damage": 55.0, "bolt_count": 4, "bolt_pierce": 4, "bolt_splash": 1.5},
		"evo_name": "Ejder Okları", "evo_text": "Oklar alev alır, deldiği her düşmanda patlar"},
	&"leap": {"kind": Kind.SKILL, "hero": Hero.ARCHER, "name": "Sıçrayan Atış", "text": "Hasar almadan sıçrar, ok yelpazesi atar",
		"base": {"leap_arrows": 5, "leap_power": 1.0, "skill_cooldown": 6.0},
		"ranks": [{"leap_arrows": 7}, {"leap_power": 1.4}, {"leap_arrows": 9, "skill_cooldown": 5.0}, {"leap_arrows": 11, "leap_power": 1.8}],
		"evo": {"leap_arrows": 15}, "evo_name": "Anka Sıçrayışı", "evo_text": "Sıçradığı yerde alev çemberi bırakır, oklar patlar"},
	&"rain": {"kind": Kind.ULT, "hero": Hero.ARCHER, "name": "Ok Yağmuru", "text": "Farenin olduğu yere ok yağar, düşmanlar yavaşlar",
		"base": {"rain_damage": 20.0, "rain_radius": 6.5, "rain_seconds": 4.0, "ult_cooldown": 45.0},
		"ranks": [{"rain_damage": 30.0}, {"rain_radius": 7.4}, {"rain_seconds": 5.0, "ult_cooldown": 37.0}, {"rain_damage": 46.0}],
		"evo": {"rain_damage": 62.0, "rain_radius": 9.0}, "evo_name": "Ejder Yağmuru", "evo_text": "Alevli oklar daha geniş alana yağar, ardından yer yanar"},

	&"blade": {"kind": Kind.WEAPON, "hero": Hero.WARRIOR, "name": "Geniş Kılıç", "text": "Önündeki herkese savurur", "pair": &"max_hp",
		"base": {"bolt_damage": 19.0, "bolt_interval": 1.0, "blade_reach": 3.3, "blade_arc": 150.0, "lifesteal": 0.0},
		"ranks": [{"bolt_damage": 26.0}, {"blade_reach": 3.8, "blade_arc": 190.0}, {"bolt_damage": 36.0, "bolt_interval": 0.86}, {"bolt_damage": 45.0, "blade_reach": 4.3, "lifesteal": 0.1}],
		"evo": {"bolt_damage": 54.0, "blade_arc": 300.0, "blade_reach": 4.8, "lifesteal": 0.12},
		"evo_name": "Titan Kılıcı", "evo_text": "Her savuruş ileriye her şeyi biçen bir dalga gönderir"},
	&"charge": {"kind": Kind.SKILL, "hero": Hero.WARRIOR, "name": "Kalkan Hücumu", "text": "Fareye koşar, yoldakileri devirir. Kalkan kazanır; canın ve zırhın arttıkça kalkan da büyür",
		"base": {"charge_damage": 50.0, "charge_width": 1.7, "skill_cooldown": 8.0, "charge_shield": 14.0},
		"ranks": [{"charge_damage": 85.0, "charge_shield": 16.0}, {"charge_width": 2.2, "charge_shield": 18.0}, {"skill_cooldown": 6.5}, {"charge_damage": 145.0, "charge_width": 2.5, "charge_shield": 22.0}],
		"evo": {"charge_damage": 175.0, "charge_shield": 25.0}, "evo_name": "Boğa Akını", "evo_text": "Hücumun sonunda yer yarılır, çevredeki herkes savrulur"},
	&"roar": {"kind": Kind.ULT, "hero": Hero.WARRIOR, "name": "Meydan Okuma", "text": "Çevredekileri kendine çeker, darbelerin %60'ını keser. Canavarlar dostlarını bırakıp sana döner",
		"base": {"roar_damage": 60.0, "roar_radius": 10.0, "guard_seconds": 5.0, "ult_cooldown": 45.0},
		"ranks": [{"roar_damage": 110.0}, {"guard_seconds": 6.5}, {"ult_cooldown": 37.0}, {"roar_damage": 180.0, "roar_radius": 12.0}],
		"evo": {"roar_damage": 220.0, "guard_seconds": 8.0}, "evo_name": "Titan Haykırışı", "evo_text": "Koruma sürdükçe her saniye yeri döven bir dalga yayılır"},

	&"orbs": {"kind": Kind.WEAPON, "hero": Hero.PRIEST, "name": "Kutsal Küreler", "text": "Düşmandan düşmana sıçrayan ışık", "pair": &"regen",
		"base": {"bolt_damage": 21.0, "bolt_interval": 0.92, "bolt_count": 1, "bolt_bounce": 2, "bolt_splash": 0.0},
		"ranks": [{"bolt_damage": 30.0}, {"bolt_count": 2}, {"bolt_damage": 38.0, "bolt_bounce": 4}, {"bolt_count": 3, "bolt_interval": 0.78}],
		"evo": {"bolt_damage": 53.0, "bolt_count": 4, "bolt_bounce": 6, "bolt_splash": 1.2},
		"evo_name": "Serafim Işığı", "evo_text": "Küreler altın meleklere dönüşür, çok daha uzun sıçrar ve parlayarak patlar"},
	&"ward": {"kind": Kind.SKILL, "hero": Hero.PRIEST, "name": "Kutsal Alan", "text": "Çevrende açılır ve seninle yürür, dostları iyileştirir, düşmanları yakar",
		"base": {"ward_damage": 15.0, "ward_radius": 4.2, "ward_seconds": 5.0, "ward_heal": 4.0, "skill_cooldown": 9.0},
		"ranks": [{"ward_damage": 24.0}, {"ward_radius": 5.0}, {"ward_heal": 6.0, "skill_cooldown": 7.5}, {"ward_damage": 38.0, "ward_seconds": 6.5}],
		"evo": {"ward_damage": 50.0, "ward_radius": 6.0, "ward_heal": 8.0}, "evo_name": "Göklerin Kapısı", "evo_text": "Alanın içindeki düşmanlara gökten ışık mızrakları iner"},
	&"miracle": {"kind": Kind.ULT, "hero": Hero.PRIEST, "name": "Mucize", "text": "Yakındaki dostları iyileştirir, kaldırır ve kısa süre korur",
		"base": {"miracle_damage": 100.0, "miracle_radius": 11.0, "miracle_heal": 0.4, "miracle_shield": 2.5, "ult_cooldown": 50.0},
		"ranks": [{"miracle_damage": 160.0}, {"miracle_shield": 3.2}, {"ult_cooldown": 41.0}, {"miracle_damage": 260.0, "miracle_heal": 0.6}],
		"evo": {"miracle_damage": 340.0, "miracle_radius": 14.0, "miracle_heal": 1.0, "miracle_shield": 4.0}, "evo_name": "Yeniden Doğuş", "evo_text": "Can tamamen dolar, ışık dalgası iki kez yayılır"},

	&"knives": {"kind": Kind.WEAPON, "hero": Hero.ROGUE, "name": "İkiz Hançerler", "text": "Hızlı, kısa menzilli hançerler", "pair": &"speed",
		"base": {"bolt_damage": 13.0, "bolt_interval": 0.52, "bolt_count": 2, "bolt_pierce": 0, "bolt_splash": 0.0},
		"ranks": [{"bolt_damage": 17.0}, {"bolt_count": 3}, {"bolt_damage": 25.0, "bolt_interval": 0.46}, {"bolt_count": 4, "bolt_pierce": 1}],
		"evo": {"bolt_damage": 37.0, "bolt_count": 5, "bolt_pierce": 1000}, "evo_name": "Ay Bıçakları", "evo_text": "Bıçaklar herkesi deler ve sana geri döner"},
	&"step": {"kind": Kind.SKILL, "hero": Hero.ROGUE, "name": "Gölge Adımı", "text": "Fareye ışınlanır, çıktığı ve vardığı yeri biçer",
		"base": {"step_damage": 50.0, "step_radius": 2.8, "skill_cooldown": 5.0},
		"ranks": [{"step_damage": 80.0}, {"step_radius": 3.3}, {"step_damage": 110.0, "skill_cooldown": 4.2}, {"step_damage": 155.0, "step_radius": 3.8}],
		"evo": {"step_damage": 190.0}, "evo_name": "Gölge İkiz", "evo_text": "Çıktığı yerde bıçak savuran bir gölge kalır"},
	&"dance": {"kind": Kind.ULT, "hero": Hero.ROGUE, "name": "Hançer Dansı", "text": "Dokunulmaz olur, çevredekileri art arda biçer",
		"base": {"dance_damage": 60.0, "dance_seconds": 2.4, "dance_targets": 2, "ult_cooldown": 45.0},
		"ranks": [{"dance_damage": 95.0}, {"dance_seconds": 3.0}, {"ult_cooldown": 37.0}, {"dance_damage": 150.0, "dance_targets": 3}],
		"evo": {"dance_damage": 200.0, "dance_targets": 5, "dance_seconds": 3.6}, "evo_name": "Ölüm Valsi", "evo_text": "Gölgeler aynı anda beş düşmana saldırır"},

	&"cleave": {"kind": Kind.WEAPON, "hero": Hero.BARBARIAN, "name": "Dev Balta", "text": "Ağır ağır savurur, çevresindeki herkesi havaya kaldırır. Kimi ilk kez vurursa geri fırlatır. Her isabet biraz can verir", "pair": &"might",
		"base": {"bolt_damage": 38.0, "bolt_interval": 1.85, "blade_reach": 4.2, "blade_arc": 190.0, "lifesteal": 0.06},
		"ranks": [{"bolt_damage": 50.0}, {"blade_reach": 4.8, "blade_arc": 220.0}, {"bolt_damage": 70.0, "bolt_interval": 1.7}, {"bolt_damage": 88.0, "blade_reach": 5.3, "lifesteal": 0.1}],
		"evo": {"bolt_damage": 112.0, "blade_arc": 360.0, "blade_reach": 5.8, "lifesteal": 0.09},
		"evo_name": "Dağ Kıran", "evo_text": "Kendi çevresinde tam döner. Her ikinci savuruşta yer yarılır, sarsıntı dışarıya yayılır ve yine havaya kaldırır"},
	&"slam": {"kind": Kind.SKILL, "hero": Hero.BARBARIAN, "name": "Yer Yaran", "text": "Fareye sıçrar, indiği yeri yarar. Yakındakiler havaya fırlar, çevredekiler sendeler",
		"base": {"slam_damage": 130.0, "slam_radius": 3.6, "skill_cooldown": 9.0},
		"ranks": [{"slam_damage": 200.0}, {"slam_radius": 4.2}, {"slam_damage": 270.0, "skill_cooldown": 8.0}, {"slam_damage": 320.0, "slam_radius": 4.6}],
		"evo": {"slam_damage": 330.0}, "evo_name": "Deprem", "evo_text": "İndiği yerden dışa doğru üç sarsıntı dalgası yayılır"},
	&"wrath": {"kind": Kind.ULT, "hero": Hero.BARBARIAN, "name": "Ölümsüz Öfke", "text": "Kısa süre hiçbir şey öldüremez, baltasıyla döner, yaklaşan havaya uçar",
		"base": {"wrath_damage": 26.0, "wrath_seconds": 4.0, "ult_cooldown": 65.0},
		"ranks": [{"wrath_damage": 38.0}, {"wrath_seconds": 4.8}, {"ult_cooldown": 56.0}, {"wrath_damage": 56.0, "wrath_seconds": 5.5}],
		"evo": {"wrath_damage": 72.0, "wrath_seconds": 6.5}, "evo_name": "Kızıl Kıyamet", "evo_text": "Öfke biterken biriken güç patlar ve canının yarısı dolar"},

	&"souls": {"kind": Kind.WEAPON, "hero": Hero.NECROMANCER, "name": "Ruh Oku", "text": "Düşmanı kendi arayan ruhlar", "pair": &"lasting",
		"base": {"bolt_damage": 20.0, "bolt_interval": 0.74, "bolt_count": 1, "bolt_pierce": 0, "bolt_splash": 0.0},
		"ranks": [{"bolt_damage": 27.0}, {"bolt_count": 2}, {"bolt_damage": 34.0, "bolt_interval": 0.64}, {"bolt_count": 3, "bolt_pierce": 1}],
		"evo": {"bolt_damage": 41.0, "bolt_count": 4, "bolt_pierce": 2, "bolt_splash": 1.4},
		"evo_name": "Lanetli Ruhlar", "evo_text": "Ruhlar düşmandan düşmana avlanır, her isabette lanet patlar"},
	&"spear": {"kind": Kind.SKILL, "hero": Hero.NECROMANCER, "name": "Kemik Mızrağı", "text": "Yolundaki herkesi delip geçer",
		"base": {"spear_damage": 90.0, "spear_count": 1, "skill_cooldown": 6.5},
		"ranks": [{"spear_damage": 140.0}, {"spear_count": 2}, {"spear_damage": 190.0, "skill_cooldown": 5.5}, {"spear_count": 3, "spear_damage": 230.0}],
		"evo": {"spear_damage": 270.0, "spear_count": 5}, "evo_name": "Kemik Fırtınası", "evo_text": "Beş mızrak yelpaze gibi açılır, her saplanış çevresini parçalar"},
	&"army": {"kind": Kind.ULT, "hero": Hero.NECROMANCER, "name": "Ölüler Ordusu", "text": "Yerden senin için savaşan iskeletler kalkar",
		"base": {"army_damage": 36.0, "army_count": 6, "army_seconds": 12.0, "ult_cooldown": 50.0},
		"ranks": [{"army_damage": 52.0}, {"army_count": 8}, {"ult_cooldown": 41.0}, {"army_damage": 78.0, "army_count": 10}],
		"evo": {"army_damage": 100.0, "army_count": 14, "army_seconds": 15.0}, "evo_name": "Kemik Lejyonu", "evo_text": "Daha büyük bir ordu kalkar, askerler dağılırken patlar"},

	&"chain": {"kind": Kind.WEAPON, "hero": Hero.SHAMAN, "name": "Zincir Şimşek", "text": "Düşmandan düşmana atlayan şimşek", "pair": &"count",
		"base": {"bolt_damage": 25.0, "bolt_interval": 0.88, "bolt_count": 1, "chain_jumps": 2},
		"ranks": [{"bolt_damage": 33.0}, {"chain_jumps": 4}, {"bolt_damage": 41.0, "bolt_interval": 0.78}, {"bolt_count": 2, "chain_jumps": 5}],
		"evo": {"bolt_damage": 48.0, "bolt_count": 3, "chain_jumps": 8},
		"evo_name": "Yıldırım Ağı", "evo_text": "Şimşek çok daha uzağa atlar, son düşmana gökten yıldırım iner"},
	&"totem": {"kind": Kind.SKILL, "hero": Hero.SHAMAN, "name": "Ata Totemi", "text": "Fareye, çevresini döven bir totem diker",
		"base": {"totem_damage": 34.0, "totem_count": 1, "totem_seconds": 10.0, "skill_cooldown": 8.0},
		"ranks": [{"totem_damage": 50.0}, {"totem_count": 2}, {"totem_seconds": 12.0, "skill_cooldown": 6.5}, {"totem_damage": 78.0}],
		"evo": {"totem_damage": 104.0, "totem_count": 3, "totem_seconds": 15.0}, "evo_name": "Atalar Meclisi", "evo_text": "Üç totem birden durur, vuruşları düşmanı yavaşlatır"},
	&"storm": {"kind": Kind.ULT, "hero": Hero.SHAMAN, "name": "Fırtına Ruhu", "text": "Çevrene durmadan yıldırım düşer, daha hızlı koşarsın",
		"base": {"storm_damage": 34.0, "storm_seconds": 5.0, "ult_cooldown": 48.0},
		"ranks": [{"storm_damage": 50.0}, {"storm_seconds": 6.0}, {"ult_cooldown": 39.0}, {"storm_damage": 76.0}],
		"evo": {"storm_damage": 98.0, "storm_seconds": 7.5}, "evo_name": "Fırtınanın Efendisi", "evo_text": "Yıldırımlar yavaşlatır, fırtına sürerken totemler iki kat hızlı vurur"},

	&"brambles": {"kind": Kind.WEAPON, "hero": Hero.DRUID, "name": "Diken Kökü", "text": "Önünde yerden art arda diken fışkırır", "pair": &"area",
		"base": {"bolt_damage": 21.0, "bolt_interval": 0.9, "bolt_count": 1, "thorn_reach": 3},
		"ranks": [{"bolt_damage": 29.0}, {"thorn_reach": 4}, {"bolt_damage": 40.0, "bolt_interval": 0.78}, {"bolt_count": 2}],
		"evo": {"bolt_damage": 57.0, "bolt_count": 3, "thorn_reach": 5},
		"evo_name": "Dikenli Orman", "evo_text": "Dikenler üç kola ayrılır, değdiği herkes yavaşlar"},
	&"vines": {"kind": Kind.SKILL, "hero": Hero.DRUID, "name": "Sarmaşık", "text": "Kökler düşmanları oldukları yere bağlar",
		"base": {"vine_damage": 16.0, "vine_radius": 4.4, "vine_seconds": 3.0, "skill_cooldown": 9.0},
		"ranks": [{"vine_damage": 25.0}, {"vine_radius": 5.2}, {"vine_seconds": 3.8, "skill_cooldown": 7.5}, {"vine_damage": 42.0}],
		"evo": {"vine_damage": 54.0, "vine_radius": 6.0}, "evo_name": "Yutan Orman", "evo_text": "Kökler çevreye iki kez daha yayılır"},
	&"bear": {"kind": Kind.ULT, "hero": Hero.DRUID, "name": "Ayı Biçimi", "text": "Kalın postlu bir ayıya dönüşür, pençeyle savurur",
		"base": {"bear_damage": 55.0, "bear_seconds": 8.0, "ult_cooldown": 50.0},
		"ranks": [{"bear_damage": 80.0}, {"bear_seconds": 10.0}, {"ult_cooldown": 41.0}, {"bear_damage": 120.0}],
		"evo": {"bear_damage": 155.0, "bear_seconds": 12.0}, "evo_name": "Kadim Ayı", "evo_text": "Dev bir ayıya dönüşür, her kükreyişi sürüyü yerine çiviler"},

	&"mace": {"kind": Kind.WEAPON, "hero": Hero.PALADIN, "name": "Işık Gürzü", "text": "Önünde yeri döver. Zırhın gürze ağırlık katar", "pair": &"armor",
		"base": {"bolt_damage": 27.0, "bolt_interval": 1.0, "bolt_count": 1, "smash_reach": 1.9, "smash_radius": 2.1},
		"ranks": [{"bolt_damage": 35.0}, {"smash_radius": 2.4}, {"bolt_damage": 43.0, "bolt_interval": 0.9}, {"bolt_count": 2, "bolt_damage": 46.0}],
		"evo": {"bolt_damage": 52.0, "smash_radius": 2.7},
		"evo_name": "Güneş Gürzü", "evo_text": "Her vuruştan üç yöne art arda ışık patlamaları yürür"},
	&"discus": {"kind": Kind.SKILL, "hero": Hero.PALADIN, "name": "Dönen Kalkan", "text": "Düşmandan düşmana seker ve koluna döner, her isabeti sana kalkan verir",
		"base": {"discus_damage": 48.0, "discus_bounces": 4, "discus_count": 1, "skill_cooldown": 6.5},
		"ranks": [{"discus_damage": 74.0}, {"discus_bounces": 6}, {"discus_damage": 104.0, "skill_cooldown": 5.5}, {"discus_bounces": 8, "discus_damage": 135.0}],
		"evo": {"discus_count": 3, "discus_damage": 150.0}, "evo_name": "Göklerin Kalkanı", "evo_text": "Üç kalkan birden fırlar ve sürünün içinde seker"},
	&"fort": {"kind": Kind.ULT, "hero": Hero.PALADIN, "name": "Işık Kalesi", "text": "İçindeki dostlar yarım hasar alır, düşman mermileri söner, düşmanlar yanar",
		"base": {"fort_damage": 24.0, "fort_radius": 5.5, "fort_seconds": 6.0, "ult_cooldown": 48.0},
		"ranks": [{"fort_damage": 38.0}, {"fort_seconds": 7.5}, {"fort_radius": 6.5, "ult_cooldown": 40.0}, {"fort_damage": 60.0}],
		"evo": {"fort_damage": 78.0, "fort_radius": 7.5}, "evo_name": "Göklerin Kalesi", "evo_text": "Kale dağılırken içindeki bütün ışık patlar"},

	&"fists": {"kind": Kind.WEAPON, "hero": Hero.MONK, "name": "Demir Yumruk", "text": "Çok hızlı yumruklar, her dördüncüsü tam daire bir tekme", "pair": &"crit",
		"base": {"bolt_damage": 10.5, "bolt_interval": 0.46, "bolt_count": 1, "blade_reach": 2.6, "blade_arc": 120.0, "lifesteal": 0.04},
		"ranks": [{"bolt_damage": 13.5}, {"blade_reach": 3.1, "blade_arc": 150.0}, {"bolt_damage": 17.0, "bolt_interval": 0.41}, {"bolt_damage": 21.0, "blade_reach": 3.5, "lifesteal": 0.07}],
		"evo": {"bolt_damage": 27.0, "blade_reach": 3.9, "blade_arc": 180.0},
		"evo_name": "Ejder Yumruğu", "evo_text": "Her dördüncü vuruş ileriye bir ejder başı fırlatır"},
	&"kick": {"kind": Kind.SKILL, "hero": Hero.MONK, "name": "Uçan Tekme", "text": "Yoldaki herkesi devirir, birkaç hakkı birikir",
		"base": {"kick_damage": 42.0, "kick_width": 1.5, "charge_top": 2, "skill_cooldown": 4.5},
		"ranks": [{"kick_damage": 66.0}, {"charge_top": 3}, {"kick_damage": 92.0, "skill_cooldown": 3.8}, {"kick_damage": 125.0, "kick_width": 1.9}],
		"evo": {"kick_damage": 145.0}, "evo_name": "Kasırga Tekmesi", "evo_text": "İndiği yerde düşmanları içine çeken bir hortum kalır"},
	&"wyrm": {"kind": Kind.ULT, "hero": Hero.MONK, "name": "Ruh Ejderi", "text": "Çevrende dönen bir ejder değdiği herkesi yakar",
		"base": {"wyrm_damage": 24.0, "wyrm_seconds": 7.0, "ult_cooldown": 46.0},
		"ranks": [{"wyrm_damage": 36.0}, {"wyrm_seconds": 8.5}, {"ult_cooldown": 38.0}, {"wyrm_damage": 56.0}],
		"evo": {"wyrm_damage": 66.0, "wyrm_seconds": 10.0}, "evo_name": "İkiz Ejder", "evo_text": "Karşılıklı iki ejder döner"},

	&"notes": {"kind": Kind.WEAPON, "hero": Hero.BARD, "name": "Neşeli Notalar", "text": "Herkesi delip geçen notalar", "pair": &"wisdom",
		"base": {"bolt_damage": 19.0, "bolt_interval": 0.82, "bolt_count": 2, "bolt_pierce": 1, "bolt_splash": 0.0},
		"ranks": [{"bolt_damage": 26.0}, {"bolt_count": 3}, {"bolt_damage": 34.0, "bolt_pierce": 3}, {"bolt_count": 4, "bolt_interval": 0.72}],
		"evo": {"bolt_damage": 44.0, "bolt_count": 5, "bolt_pierce": 5, "bolt_splash": 1.2},
		"evo_name": "Efsane Ezgi", "evo_text": "Notalar altına döner, değdiği yerde çınlayıp patlar; nakarat çok daha geniş yayılır"},
	&"resound": {"kind": Kind.SKILL, "hero": Hero.BARD, "name": "Yankı", "text": "Dışa yayılan ses halkası, sonra geri döner ve ikinci kez vurur",
		"base": {"echo_damage": 42.0, "echo_radius": 7.0, "skill_cooldown": 7.0},
		"ranks": [{"echo_damage": 66.0}, {"echo_radius": 8.5}, {"echo_damage": 92.0, "skill_cooldown": 6.0}, {"echo_damage": 128.0, "echo_radius": 9.5}],
		"evo": {"echo_damage": 140.0, "echo_radius": 11.0}, "evo_name": "Sonsuz Yankı", "evo_text": "Üç halka art arda yayılır ve döner"},
	&"finale": {"kind": Kind.ULT, "hero": Hero.BARD, "name": "Büyük Final", "text": "Çevrendeki sürü dans etmekten başka bir şey yapamaz, dostların iyileşir",
		"base": {"finale_damage": 32.0, "finale_radius": 8.0, "finale_seconds": 4.0, "ult_cooldown": 50.0},
		"ranks": [{"finale_damage": 48.0}, {"finale_seconds": 5.0}, {"ult_cooldown": 41.0}, {"finale_damage": 74.0, "finale_radius": 9.5}],
		"evo": {"finale_damage": 94.0, "finale_seconds": 6.0}, "evo_name": "Alkış Tufanı", "evo_text": "Her vuruşta sürünün içinde havai fişekler patlar"},

	&"siphon": {"kind": Kind.WEAPON, "hero": Hero.BLOODLORD, "name": "Kan Çekişi", "text": "En yakın düşmanların canını sana çeker", "pair": &"drain",
		"base": {"bolt_damage": 23.0, "bolt_interval": 0.82, "bolt_count": 2, "lifesteal": 0.4},
		"ranks": [{"bolt_damage": 32.0}, {"bolt_count": 3}, {"bolt_damage": 43.0, "bolt_interval": 0.72}, {"bolt_count": 4, "lifesteal": 0.5}],
		"evo": {"bolt_damage": 56.0, "bolt_count": 5, "lifesteal": 0.55},
		"evo_name": "Kızıl Ziyafet", "evo_text": "Çekilen her düşman patlar, çaldığın canın bir kısmı yakındaki dostlara da gider"},
	&"pool": {"kind": Kind.SKILL, "hero": Hero.BLOODLORD, "name": "Kan Gölü", "text": "Yere karışırsın: dokunulmaz ve hızlı olur, üstünden geçtiklerinin canını çalarsın",
		"base": {"pool_damage": 20.0, "pool_radius": 2.5, "pool_seconds": 1.4, "skill_cooldown": 10.0},
		"ranks": [{"pool_damage": 31.0}, {"pool_radius": 3.0}, {"pool_damage": 43.0, "skill_cooldown": 8.5}, {"pool_damage": 60.0, "pool_seconds": 1.8}],
		"evo": {"pool_damage": 74.0, "pool_radius": 3.4}, "evo_name": "Kan Denizi", "evo_text": "Çıktığın yerde sana can veren geniş bir göl kalır"},
	&"plague": {"kind": Kind.ULT, "hero": Hero.BLOODLORD, "name": "Kan Vebası", "text": "Farenin olduğu yerdekilere bulaşır, sonra hepsinde patlar ve canlarını sana getirir",
		"base": {"plague_damage": 160.0, "plague_radius": 5.5, "ult_cooldown": 45.0},
		"ranks": [{"plague_damage": 260.0}, {"plague_radius": 6.5}, {"ult_cooldown": 37.0}, {"plague_damage": 430.0}],
		"evo": {"plague_damage": 560.0, "plague_radius": 7.5}, "evo_name": "Kızıl Mahşer", "evo_text": "Veba patlayınca daha geniş bir alanda ikinci kez patlar"},

	&"runeblade": {"kind": Kind.WEAPON, "hero": Hero.EXILE, "name": "Rün Kılıcı", "text": "Ağır, geniş kılıç darbeleri", "pair": &"lasting",
		"base": {"bolt_damage": 20.0, "bolt_interval": 0.84, "blade_reach": 3.2, "blade_arc": 150.0},
		"ranks": [{"bolt_damage": 27.0}, {"blade_reach": 3.6, "blade_arc": 180.0}, {"bolt_damage": 36.0, "bolt_interval": 0.74}, {"bolt_damage": 45.0, "blade_reach": 4.0}],
		"evo": {"bolt_damage": 54.0, "blade_arc": 260.0, "blade_reach": 4.4},
		"evo_name": "Kırık Andın Kılıcı", "evo_text": "Her ikinci darbe ileriye üç ışık parçası savurur"},
	&"wings": {"kind": Kind.SKILL, "hero": Hero.EXILE, "name": "Kırık Kanatlar", "text": "Fareye atılıp biçer, üç kez art arda. Üçüncüsü düşmanları yere serer ve kalkan verir",
		"base": {"wing_damage": 36.0, "wing_radius": 2.2, "charge_top": 3, "skill_cooldown": 3.6},
		"ranks": [{"wing_damage": 56.0}, {"wing_radius": 2.6}, {"wing_damage": 78.0, "skill_cooldown": 3.0}, {"wing_damage": 108.0}],
		"evo": {"wing_damage": 128.0, "wing_radius": 2.9}, "evo_name": "Fırtına Kanatları", "evo_text": "Üçüncü atılış düşmanları içine çeken bir hortum bırakır"},
	&"reforge": {"kind": Kind.ULT, "hero": Hero.EXILE, "name": "Yeminin Dönüşü", "text": "Kılıç bütünlenir: daha uzun, daha ağır. Sonunda rüzgâr olup sürünün üstüne iner",
		"base": {"whole_damage": 120.0, "whole_seconds": 9.0, "ult_cooldown": 46.0},
		"ranks": [{"whole_damage": 190.0}, {"whole_seconds": 11.0}, {"ult_cooldown": 38.0}, {"whole_damage": 310.0}],
		"evo": {"whole_damage": 380.0, "whole_seconds": 13.0}, "evo_name": "Sürgünün Fırtınası", "evo_text": "Son rüzgâr yalnız ileriye değil, her yana esip biçer"},

	&"rattler": {"kind": Kind.WEAPON, "hero": Hero.ROCKETEER, "name": "Takırdak", "text": "Çok hızlı tabanca. Her yedinci atışta omzundaki kurbağa bir roket tükürür", "pair": &"haste",
		"base": {"bolt_damage": 10.0, "bolt_interval": 0.3, "bolt_count": 1, "bolt_pierce": 0, "bolt_splash": 0.0},
		"ranks": [{"bolt_damage": 14.0}, {"bolt_count": 2}, {"bolt_damage": 17.5, "bolt_interval": 0.27}, {"bolt_count": 3, "bolt_pierce": 1}],
		"evo": {"bolt_damage": 22.0, "bolt_interval": 0.25, "bolt_count": 3, "bolt_pierce": 2}, "evo_name": "Kurbağa Yağmuru", "evo_text": "Kurbağa her dördüncü atışta, daha büyük roketler tükürür"},
	&"chompers": {"kind": Kind.SKILL, "hero": Hero.ROCKETEER, "name": "Kapan Kurbağalar", "text": "Fareye sıra sıra kurbağa atar. Basanı ısırır, tutar ve patlar",
		"base": {"trap_damage": 62.0, "trap_count": 3, "skill_cooldown": 8.0},
		"ranks": [{"trap_damage": 96.0}, {"trap_count": 4}, {"trap_damage": 132.0, "skill_cooldown": 6.5}, {"trap_damage": 180.0, "trap_count": 5}],
		"evo": {"trap_damage": 205.0}, "evo_name": "Zıplayan Kapanlar", "evo_text": "Isıran kurbağa en yakın düşmana zıplar ve bir kez daha ısırır"},
	&"toadking": {"kind": Kind.ULT, "hero": Hero.ROCKETEER, "name": "Koca Kurbağa", "text": "Fareye dev bir roket uçurur, düştüğü yerde havai fişek gibi patlar",
		"base": {"king_damage": 250.0, "king_radius": 5.5, "ult_cooldown": 44.0},
		"ranks": [{"king_damage": 400.0}, {"king_radius": 6.5}, {"ult_cooldown": 36.0}, {"king_damage": 640.0}],
		"evo": {"king_damage": 780.0, "king_radius": 7.5}, "evo_name": "Kurbağa Kral", "evo_text": "Patlayınca çevresine altı küçük roket daha saçılır"},

	&"sickle": {"kind": Kind.WEAPON, "hero": Hero.WARDEN, "name": "Zincirli Orak", "text": "Zincirin ucunda geniş bir yay çizer, düşmanı sana doğru çeker", "pair": &"armor",
		"base": {"bolt_damage": 28.0, "bolt_interval": 1.05, "blade_reach": 4.2, "blade_arc": 170.0},
		"ranks": [{"bolt_damage": 39.0}, {"blade_reach": 4.8, "blade_arc": 200.0}, {"bolt_damage": 53.0, "bolt_interval": 0.92}, {"bolt_damage": 67.0, "blade_reach": 5.2}],
		"evo": {"bolt_damage": 82.0, "blade_arc": 300.0, "blade_reach": 5.7},
		"evo_name": "Ruh Biçen", "evo_text": "Her savuruştan düşmanı kendi arayan iki ruh kopar"},
	&"hook": {"kind": Kind.SKILL, "hero": Hero.WARDEN, "name": "Ruh Kancası", "text": "Fareye doğru fırlar, çizgideki herkesi ayağına çeker ve tutar. Her çekilen kalkan verir",
		"base": {"hook_damage": 58.0, "hook_reach": 9.0, "skill_cooldown": 8.0},
		"ranks": [{"hook_damage": 94.0}, {"hook_reach": 11.0}, {"hook_damage": 130.0, "skill_cooldown": 6.5}, {"hook_damage": 180.0}],
		"evo": {"hook_damage": 205.0, "hook_reach": 12.0}, "evo_name": "Üç Kanca", "evo_text": "Üç kanca birden yelpaze gibi açılır"},
	&"walls": {"kind": Kind.ULT, "hero": Hero.WARDEN, "name": "Beş Duvar", "text": "Çevrene ışıktan beş duvar diker. Geçen ağır yaralanır ve yavaşlar, içerideki dostlar kalkan alır",
		"base": {"wall_damage": 84.0, "wall_radius": 5.5, "wall_seconds": 6.0, "ult_cooldown": 46.0},
		"ranks": [{"wall_damage": 132.0}, {"wall_seconds": 7.5}, {"ult_cooldown": 38.0}, {"wall_damage": 216.0, "wall_radius": 6.5}],
		"evo": {"wall_damage": 264.0, "wall_seconds": 9.0}, "evo_name": "Ruhlar Zindanı", "evo_text": "Duvarlar yıkılırken içeri doğru patlar"},

	&"clockbomb": {"kind": Kind.WEAPON, "hero": Hero.CHRONIST, "name": "Saatli Bomba", "text": "Sürünün ortasına düşer, bir an sonra patlar", "pair": &"area",
		"base": {"bolt_damage": 27.0, "bolt_interval": 0.98, "bolt_count": 1, "bolt_splash": 2.0},
		"ranks": [{"bolt_damage": 37.0}, {"bolt_count": 2}, {"bolt_damage": 47.0, "bolt_splash": 2.3}, {"bolt_count": 3, "bolt_interval": 0.86}],
		"evo": {"bolt_damage": 46.0, "bolt_count": 4, "bolt_splash": 2.5}, "evo_name": "Kırık Saatler", "evo_text": "Her bomba iki kez patlar ve düşmanı yavaşlatır"},
	&"warp": {"kind": Kind.SKILL, "hero": Hero.CHRONIST, "name": "Zaman Yarığı", "text": "Fareye açılır: içindeki düşmanlar ağırlaşır, dostların koşma ve saldırı hızı artar",
		"base": {"warp_damage": 10.0, "warp_radius": 4.0, "warp_seconds": 4.0, "skill_cooldown": 9.0},
		"ranks": [{"warp_damage": 16.0}, {"warp_radius": 4.8}, {"warp_seconds": 5.0, "skill_cooldown": 7.5}, {"warp_damage": 27.0, "warp_radius": 5.4}],
		"evo": {"warp_damage": 34.0, "warp_seconds": 5.5}, "evo_name": "Duran Zaman", "evo_text": "Yarık kapanırken içindeki herkes donar ve ağır yaralanır"},
	&"rewind": {"kind": Kind.ULT, "hero": Hero.CHRONIST, "name": "Geri Sar", "text": "4 saniye önceki yerine döner. O arada kaybettiğin can geri gelir, 14 m içindeki dostlarınkinin de %60'ı. Ayrıldığın ve vardığın yer hasar alır",
		"base": {"rewind_damage": 130.0, "rewind_radius": 5.0, "rewind_heal": 0.0, "ult_cooldown": 42.0},
		"ranks": [{"rewind_damage": 210.0}, {"rewind_heal": 0.15}, {"ult_cooldown": 34.0}, {"rewind_damage": 340.0, "rewind_radius": 6.0}],
		"evo": {"rewind_damage": 430.0, "rewind_heal": 0.3}, "evo_name": "Sonsuz Döngü", "evo_text": "Döndüğün yerdeki herkes donar, E hemen dolar"},

	&"tentacles": {"kind": Kind.WEAPON, "hero": Hero.SEER, "name": "Derinin Kolları", "text": "Düşmanın yanında bir dokunaç yükselir ve boylu boyunca iner, sana biraz can verir", "pair": &"sorcery",
		"base": {"bolt_damage": 27.0, "bolt_interval": 0.96, "bolt_count": 1, "lifesteal": 0.14},
		"ranks": [{"bolt_damage": 36.0}, {"bolt_count": 2}, {"bolt_damage": 48.0, "bolt_interval": 0.86}, {"bolt_damage": 60.0, "lifesteal": 0.2}],
		"evo": {"bolt_damage": 74.0, "bolt_count": 3}, "evo_name": "Kraken'in Elleri", "evo_text": "Dokunaçlar büyür, indiği yerdekileri yavaşlatır"},
	&"depths": {"kind": Kind.SKILL, "hero": Hero.SEER, "name": "Derinin Çağrısı", "text": "Fareye bir dokunaç diker, çevresini içine çeker. Bütün dokunaçların aynı anda vurur",
		"base": {"tide_damage": 52.0, "skill_cooldown": 7.5},
		"ranks": [{"tide_damage": 84.0}, {"skill_cooldown": 6.5}, {"tide_damage": 122.0}, {"tide_damage": 168.0, "skill_cooldown": 5.5}],
		"evo": {"tide_damage": 185.0}, "evo_name": "Kabaran Derinlik", "evo_text": "Üç dokunaç birden yükselir"},
	&"kraken": {"kind": Kind.ULT, "hero": Hero.SEER, "name": "Kraken Uyanıyor", "text": "Putu yere indirir: çevrende kendi başına vuran dokunaçlar yükselir, her isabet can verir",
		"base": {"kraken_damage": 36.0, "kraken_radius": 5.0, "kraken_arms": 4, "kraken_seconds": 7.0, "ult_cooldown": 48.0},
		"ranks": [{"kraken_damage": 55.0}, {"kraken_arms": 5}, {"kraken_seconds": 8.5, "ult_cooldown": 40.0}, {"kraken_damage": 86.0}],
		"evo": {"kraken_damage": 105.0, "kraken_arms": 7, "kraken_radius": 6.0}, "evo_name": "Dipsiz Öfke", "evo_text": "Yedi dev dokunaç yükselir, indikleri yerdekileri yavaşlatır"},

	# --- weapons for everyone ------------------------------------------------------------------
	&"axes": {"kind": Kind.WEAPON, "name": "Dönen Baltalar", "text": "Çevrende dönen baltalar", "pair": &"speed",
		"base": {"damage": 16.0, "count": 2, "reach": 2.7, "size": 0.8, "spin": 3.2},
		"ranks": [{"damage": 22.0}, {"count": 3}, {"damage": 30.0, "reach": 3.2}, {"count": 4}],
		"evo": {"damage": 46.0, "count": 6, "reach": 3.8, "size": 1.0, "spin": 4.0},
		"evo_name": "Kan Kasırgası", "evo_text": "Kızgın baltalardan iki halka ters yönlere döner"},
	&"lightning": {"kind": Kind.WEAPON, "name": "Yıldırım Tılsımı", "text": "Rastgele düşmanlara yıldırım düşer", "pair": &"haste",
		"base": {"damage": 36.0, "every": 2.4, "count": 2, "size": 1.4},
		"ranks": [{"count": 3}, {"damage": 52.0}, {"count": 4, "every": 2.1}, {"damage": 72.0}],
		"evo": {"damage": 95.0, "count": 6, "every": 1.9, "chain": 3},
		"evo_name": "Gök Gazabı", "evo_text": "Her yıldırım çevredeki üç düşmana daha sıçrar"},
	&"aura": {"kind": Kind.WEAPON, "name": "Kutsal Hale", "text": "Yakınındaki düşmanları yakan ışık halkası", "pair": &"regen",
		"base": {"damage": 9.0, "every": 0.5, "size": 2.7},
		"ranks": [{"damage": 14.0}, {"size": 3.2}, {"damage": 21.0}, {"damage": 33.0, "size": 3.7}],
		"evo": {"damage": 54.0, "size": 4.8},
		"evo_name": "Güneş Tacı", "evo_text": "Halkanın içinde ölenler patlar, halka sana can verir"},
	&"daggers": {"kind": Kind.WEAPON, "name": "Fırlatma Bıçakları", "text": "En yakın düşmana bıçak yelpazesi", "pair": &"count",
		"base": {"damage": 18.0, "every": 1.3, "count": 3, "pierce": 0},
		"ranks": [{"count": 4}, {"damage": 26.0}, {"count": 5, "pierce": 1}, {"damage": 35.0, "every": 1.05}],
		"evo": {"damage": 48.0, "count": 8, "pierce": 2},
		"evo_name": "Hayalet Bıçaklar", "evo_text": "Bıçaklar hayalete dönüşür ve düşmanı kendisi bulur"},
	&"hammer": {"kind": Kind.WEAPON, "name": "Kutsal Çekiç", "text": "Senden dışarı doğru sarmal çizen çekiç", "pair": &"area",
		"base": {"damage": 26.0, "every": 3.0, "count": 1, "size": 0.9, "seconds": 2.6},
		"ranks": [{"damage": 33.0}, {"count": 2}, {"damage": 38.0, "seconds": 3.1}, {"count": 3}],
		"evo": {"damage": 47.0, "count": 4, "size": 1.35, "seconds": 3.4},
		"evo_name": "Yargı Çekici", "evo_text": "Dev altın çekiçler geçtiği yere yıldırım düşürür"},
	&"keg": {"kind": Kind.WEAPON, "name": "Barut Fıçısı", "text": "Ardında patlayan fıçılar bırakır", "pair": &"lasting",
		"base": {"damage": 58.0, "every": 3.2, "count": 1, "size": 2.8},
		"ranks": [{"damage": 82.0}, {"count": 2}, {"size": 3.3}, {"damage": 118.0}],
		"evo": {"damage": 150.0, "count": 3, "size": 3.8, "seconds": 3.5},
		"evo_name": "Ejder Fıçısı", "evo_text": "Patlayan fıçılar yeri ateşe verir"},
	&"frost": {"kind": Kind.WEAPON, "name": "Buz Halkası", "text": "Çevrene yayılan soğuk dalga yavaşlatır", "pair": &"armor",
		"base": {"damage": 34.0, "every": 4.6, "size": 4.4, "seconds": 1.5},
		"ranks": [{"damage": 52.0}, {"size": 5.2}, {"every": 3.8}, {"damage": 95.0, "size": 5.9}],
		"evo": {"damage": 165.0, "size": 7.0, "every": 3.4, "seconds": 1.1},
		"evo_name": "Kara Kış", "evo_text": "Dalga düşmanları olduğu yerde dondurur"},
	&"crossbow": {"kind": Kind.WEAPON, "name": "Kuşatma Arbaleti", "text": "Baktığın yöne her şeyi delen dev cıvata", "pair": &"might",
		"base": {"damage": 62.0, "every": 2.6, "count": 1, "size": 0.8},
		"ranks": [{"damage": 88.0}, {"every": 2.2}, {"damage": 122.0}, {"count": 2}],
		"evo": {"damage": 116.0, "count": 3, "size": 1.0},
		"evo_name": "Ejderha Balistası", "evo_text": "Üç alevli cıvata, her isabette patlar"},
	&"flask": {"kind": Kind.WEAPON, "name": "Zehir Şişesi", "text": "Kalabalığa atılır, zehirli göl bırakır", "pair": &"pickup",
		"base": {"damage": 8.0, "every": 4.2, "count": 1, "size": 2.3, "seconds": 4.0},
		"ranks": [{"damage": 12.0}, {"count": 2}, {"size": 2.8}, {"damage": 17.0, "seconds": 5.0}],
		"evo": {"damage": 25.0, "count": 3, "size": 3.6},
		"evo_name": "Veba Kazanı", "evo_text": "Göller büyür ve içindekileri bataklık gibi tutar"},
	&"raven": {"kind": Kind.WEAPON, "name": "Savaş Kuzgunu", "text": "En dayanıklı düşmana dalar", "pair": &"wisdom",
		"base": {"damage": 48.0, "every": 1.5, "count": 1, "size": 0.0},
		"ranks": [{"damage": 68.0}, {"every": 1.2}, {"count": 2}, {"damage": 96.0}],
		"evo": {"damage": 130.0, "count": 3, "size": 2.0},
		"evo_name": "Ruh Kartalları", "evo_text": "Üç hayalet kartal, daldığı yerde patlar"},

	&"boomerang": {"kind": Kind.WEAPON, "name": "Savaş Bumerangı", "text": "Gidip geri dönen, herkesi delen bıçak", "pair": &"crit",
		"base": {"damage": 22.0, "every": 2.6, "count": 1},
		"ranks": [{"count": 2}, {"damage": 31.0}, {"count": 3, "every": 2.2}, {"damage": 42.0}],
		"evo": {"damage": 62.0, "count": 4}, "evo_name": "Dörtlü Kasırga", "evo_text": "Bumeranglar dönerken dört küçük bıçağa bölünür"},
	&"bouncer": {"kind": Kind.WEAPON, "name": "Seken Gülle", "text": "Düşmandan düşmana sekip patlar", "pair": &"count",
		"base": {"damage": 26.0, "every": 3.0, "count": 1, "bounces": 3, "size": 1.8},
		"ranks": [{"damage": 36.0}, {"bounces": 5}, {"damage": 48.0, "every": 2.4}, {"count": 2}],
		"evo": {"damage": 47.0, "bounces": 11, "size": 2.1}, "evo_name": "Sonsuz Gülle", "evo_text": "Vuracak düşman kaldıkça sekmeye devam eder"},
	&"cavalry": {"kind": Kind.WEAPON, "name": "Hayalet Süvariler", "text": "Ekranı boydan boya geçen süvari alayı", "pair": &"might",
		"base": {"damage": 90.0, "every": 9.0, "size": 2.2},
		"ranks": [{"damage": 140.0}, {"every": 7.5}, {"damage": 210.0}, {"every": 6.0, "size": 2.6}],
		"evo": {"damage": 260.0, "every": 5.0}, "evo_name": "Kıyamet Alayı", "evo_text": "Ardında patlamalar bırakır, ezdiği düşmanlardan altın düşer"},
	&"breath": {"kind": Kind.WEAPON, "name": "Alev Boynuzu", "text": "Baktığın yöne alev üfler", "pair": &"sorcery",
		"base": {"damage": 15.0, "every": 4.5, "seconds": 2.2, "reach": 5.0},
		"ranks": [{"damage": 21.0}, {"reach": 5.8}, {"damage": 31.0, "seconds": 2.6}, {"damage": 46.0}],
		"evo": {"damage": 72.0, "reach": 7.0, "seconds": 3.4}, "evo_name": "Ejder Soluğu", "evo_text": "Mavi alev düşmanları yavaşlatır, sonunda olduğu yere çiviler"},
	&"icearmor": {"kind": Kind.WEAPON, "name": "Buz Zırhı", "text": "Sıradaki darbeyi yutar, çevreyi dondurur", "pair": &"armor",
		"base": {"damage": 70.0, "every": 15.0, "size": 4.8, "seconds": 1.8},
		"ranks": [{"damage": 120.0}, {"every": 12.0}, {"size": 5.8, "seconds": 2.4}, {"damage": 210.0, "every": 9.5}],
		"evo": {"damage": 320.0, "every": 8.0, "size": 6.8}, "evo_name": "Buzul Kalkan", "evo_text": "Kırılınca kalkan verir, kalkan bitince bir kez daha dondurur"},
	&"crescent": {"kind": Kind.WEAPON, "name": "Hilal Dalgaları", "text": "Sağa ve sola biçen hilaller", "pair": &"haste",
		"base": {"damage": 30.0, "every": 3.2, "count": 1, "size": 1.3},
		"ranks": [{"damage": 42.0}, {"count": 2}, {"damage": 56.0, "every": 2.6}, {"size": 1.7}],
		"evo": {"damage": 72.0, "count": 3, "size": 2.4}, "evo_name": "Şafak Işını", "evo_text": "Hilaller iki yana uzanan dev ışık duvarlarına dönüşür"},
	&"trail": {"kind": Kind.WEAPON, "name": "Zehirli İz", "text": "Koştuğun yerde zehir bulutu kalır", "pair": &"speed",
		"base": {"damage": 7.0, "seconds": 2.2, "size": 1.3},
		"ranks": [{"damage": 11.0}, {"seconds": 3.2}, {"damage": 15.0, "size": 1.6}, {"damage": 23.0}],
		"evo": {"damage": 42.0, "size": 1.9, "seconds": 4.0}, "evo_name": "Veba Adımları", "evo_text": "Bulutlar sana koşma hızı ve küçük bir kalkan verir"},
	&"golem": {"kind": Kind.WEAPON, "name": "Taş Golem", "text": "Yanında savaşan taş dost", "pair": &"max_hp",
		"base": {"damage": 52.0, "every": 1.1, "size": 2.1},
		"ranks": [{"damage": 78.0}, {"size": 2.6}, {"damage": 115.0}, {"every": 0.8}],
		"evo": {"damage": 265.0, "size": 3.2, "every": 0.75}, "evo_name": "Dağ Devi", "evo_text": "Golem devleşir, her yumruğu yeri sarsar"},
	&"bell": {"kind": Kind.WEAPON, "name": "Kıyamet Çanı", "text": "Uzun aralıklarla çalar, sesi sürüyü ezip havaya savurur", "pair": &"wisdom",
		"base": {"damage": 260.0, "every": 50.0},
		"ranks": [{"damage": 360.0}, {"every": 44.0}, {"damage": 480.0}, {"every": 37.0}],
		"evo": {"damage": 700.0, "every": 30.0}, "evo_name": "Mahşer Çanı", "evo_text": "Çanın öldürdükleri daha değerli kristal ve altın bırakır"},
	&"vortex": {"kind": Kind.WEAPON, "name": "Girdap Asası", "text": "Çevrende dönerek ateş eden küreler", "pair": &"sorcery",
		"base": {"damage": 11.0, "every": 0.34, "count": 1},
		"ranks": [{"damage": 15.0}, {"every": 0.28}, {"count": 2}, {"damage": 21.0}],
		"evo": {"damage": 25.0, "count": 2, "every": 0.25}, "evo_name": "Fırtına Çarkı", "evo_text": "Ters yöne dönen ikinci bir küre akını başlar"},
	&"fairy": {"kind": Kind.WEAPON, "name": "Orman Perisi", "text": "Düşmana çarpar, kristalleri sana taşır", "pair": &"pickup",
		"base": {"damage": 28.0, "every": 0.8, "size": 1.1},
		"ranks": [{"damage": 42.0}, {"every": 0.65}, {"damage": 72.0}, {"size": 1.6}],
		"evo": {"damage": 145.0, "every": 0.5, "size": 1.8}, "evo_name": "Peri Kraliçesi", "evo_text": "Yeterince hasar verince iksir düşürür"},

	&"bats": {"kind": Kind.WEAPON, "name": "Kan Yarasaları", "text": "Düşmana dalan yarasalar. Her ısırık sana biraz can getirir", "pair": &"drain",
		"base": {"damage": 22.0, "every": 1.7, "count": 2, "heal": 0.5},
		"ranks": [{"count": 3}, {"damage": 32.0}, {"every": 1.4, "heal": 0.6}, {"damage": 44.0, "count": 4}],
		"evo": {"damage": 60.0, "count": 6, "heal": 0.7, "size": 1.4}, "evo_name": "Gece Sürüsü", "evo_text": "Altı yarasa birden dalar, ısırdıkları yavaşlar"},
	&"chalice": {"kind": Kind.WEAPON, "name": "Kan Kadehi", "text": "Çevrendeki düşmanların canını sana çeker", "pair": &"max_hp",
		"base": {"damage": 24.0, "every": 3.4, "count": 5, "size": 5.5, "heal": 0.45},
		"ranks": [{"count": 7}, {"damage": 36.0}, {"every": 2.8, "size": 6.3}, {"damage": 52.0, "count": 9}],
		"evo": {"damage": 72.0, "count": 14, "size": 7.5, "heal": 0.5}, "evo_name": "Kanlı Kâse", "evo_text": "Çok daha fazla düşmandan içer, yakındaki dostlara da yarısını verir"},

	# --- passives ------------------------------------------------------------------------------
	&"might": {"kind": Kind.PASSIVE, "name": "Kudret", "text": "Fiziksel hasarın +%10", "add": {"physical": 0.1}},
	&"sorcery": {"kind": Kind.PASSIVE, "name": "Büyü Gücü", "text": "Yetenek hasarın +%10", "add": {"sorcery": 0.1}},
	&"haste": {"kind": Kind.PASSIVE, "name": "Çabuk Eller", "text": "Silahlar ve yetenekler %6 hızlanır", "add": {"haste": 0.06}},
	&"count": {"kind": Kind.PASSIVE, "name": "Çoğalma", "text": "+1 füze, ok, balta, fıçı...", "add": {"extra": 1}, "top": 2},
	&"area": {"kind": Kind.PASSIVE, "name": "Genişlik", "text": "Etki alanları +%10", "add": {"area": 0.1}},
	&"lasting": {"kind": Kind.PASSIVE, "name": "Kalıcılık", "text": "Etkiler %15 uzun sürer", "add": {"lasting": 0.15}},
	&"crit": {"kind": Kind.PASSIVE, "name": "Keskin Göz", "text": "İki kat vurma şansı +%6", "add": {"crit": 0.06}},
	&"armor": {"kind": Kind.PASSIVE, "name": "Sağlam Zırh", "text": "Her darbe 1,5 azalır", "add": {"armor": 1.5}},
	&"max_hp": {"kind": Kind.PASSIVE, "name": "Yaşam Özü", "text": "Azami can +25", "add": {"max_hp": 25.0}},
	&"regen": {"kind": Kind.PASSIVE, "name": "Yenilenme", "text": "Saniyede +0,6 can", "add": {"regen": 0.6}},
	&"pickup": {"kind": Kind.PASSIVE, "name": "Mıknatıs", "text": "Toplama alanı +%30", "add": {"pickup": 0.8}},
	&"speed": {"kind": Kind.PASSIVE, "name": "Rüzgâr Adımı", "text": "Koşma hızın +%6", "add": {"speed": 0.34}},
	&"drain": {"kind": Kind.PASSIVE, "name": "Can Çalma", "text": "Verdiğin hasarın %1'i can olarak döner, saniyede en çok 1 can. Canın azken iki kat", "add": {"leech": 0.01, "leech_top": 1.0}},
	&"wisdom": {"kind": Kind.PASSIVE, "name": "Bilgelik", "text": "Kazanılan deneyim +%8 (takımda bölüşülür)", "add": {"wisdom": 0.08}},

	# --- ancient powers, the reward for a quest ------------------------------------------------
	&"glass": {"kind": Kind.RUNE, "name": "Cam Kılıç", "text": "Hasarın +%45, azami canın %30 azalır"},
	&"bulwark": {"kind": Kind.RUNE, "name": "Yürüyen Kale", "text": "+5 zırh. Her zırh puanı hasarına %2 ekler"},
	&"flurry": {"kind": Kind.RUNE, "name": "Çılgın Yağmur", "text": "Her silaha +3 mermi, ama hasarın %25 azalır"},
	&"giant": {"kind": Kind.RUNE, "name": "Dev Kanı", "text": "Etki alanları +%30, can +40, koşma hızın %6 azalır"},
	&"wind": {"kind": Kind.RUNE, "name": "Rüzgârın Çocuğu", "text": "Koşarken hasarın +%30, dururken %15 azalır"},
	&"midas": {"kind": Kind.RUNE, "name": "Altın Kalp", "text": "Topladığın her altın 1,5 can verir. Daha çok altın düşer"},
	&"phoenix": {"kind": Kind.RUNE, "name": "Anka Tüyü", "text": "Bir kez, düştüğünde yarı canla küllerinden doğarsın"},
	&"thorns": {"kind": Kind.RUNE, "name": "Dikenli Zırh", "text": "Darbe aldığında çevrendekiler ağır yaralanır"},
	&"vampire": {"kind": Kind.RUNE, "name": "Kan Yemini", "text": "Öldürdüğün düşmanlar sana can verir"},
	&"sage": {"kind": Kind.RUNE, "name": "Bilgenin Öğüdü", "text": "Hemen iki güçlendirme daha seçersin"},
	&"master": {"kind": Kind.RUNE, "name": "Kılıç Ustası", "text": "Kritik şansı +%12, kritikler üç kat vurur"},
	&"echo": {"kind": Kind.RUNE, "name": "Zaman Kırığı", "text": "E ve R %35 daha çabuk dolar"},
	&"plates": {"kind": Kind.RUNE, "name": "Kabuk Bağlayan", "text": "Her darbe 7 sn boyunca +1,5 zırh verir, 8 kez birikir"},
	&"small": {"kind": Kind.RUNE, "name": "Ufak Tefek", "text": "Küçülürsün: canın %20 azalır, %14 hızlı koşar, %16 hızlı saldırırsın"},
	&"mania": {"kind": Kind.RUNE, "name": "Mermi Tutkusu", "text": "Hasarın %15 azalır, bundan sonraki her 6 seviyede +1 mermi"},
	&"collector": {"kind": Kind.RUNE, "name": "Sandık Avcısı", "text": "Bundan sonra açılan her sandık hasarına %5 ekler"},
	&"feast": {"kind": Kind.RUNE, "name": "Kutlama", "text": "Seviye atlayınca 8 sn hasarın, alanın, koşma ve saldırı hızın artar"},
	&"wheel": {"kind": Kind.RUNE, "name": "Kader Çarkı", "text": "Her 8 sn başka bir güç: koşma hızı, saldırı hızı, alan, mermi, can"},
	&"bloom": {"kind": Kind.RUNE, "name": "Büyüyen Öfke", "text": "Kritik vurdukça alanın 5 sn boyunca %60'a kadar büyür"},
	&"nomad": {"kind": Kind.RUNE, "name": "Göçebe", "text": "Koştuğun her 150 metre hasar, can ve alan kazandırır"},
	&"tax": {"kind": Kind.RUNE, "name": "Ölüm Vergisi", "text": "Ölen düşmanların bazıları patlar ve altın saçar"},
	&"tide": {"kind": Kind.RUNE, "name": "Gelgit", "text": "Saldırı hızın sürekli değişir: %20 yavaş ile %60 hızlı arası"},
	&"hunter": {"kind": Kind.RUNE, "name": "Dev Avcısı", "text": "Dev düşmanlara +%30 hasar. Ölünce dev bombaya dönüşürler"},
	&"beast": {"kind": Kind.RUNE, "name": "Canavar Dostu", "text": "Yanında dövüşen her yaratık (golem, peri, kuzgun, süvari, yarasa, iskelet, totem) +%60 vurur"},
	&"scholar": {"kind": Kind.RUNE, "name": "Kan Kokusu", "text": "+%8 deneyim (takımda bölüşülür). Topladığın her kristal kısa süre hasar ve koşma hızı verir"},
	&"momentum": {"kind": Kind.RUNE, "name": "Yuvarlanan Kaya", "text": "Koşma hızın %12 azalır, ama her seviyede %2 artar"},
	&"heavy": {"kind": Kind.RUNE, "name": "Ağır El", "text": "Hasarın +%45, saldırı hızın %22 azalır"},
	&"statue": {"kind": Kind.RUNE, "name": "Heykel", "text": "Durdukça saldırı hızın artar ama canın erir. Koşunca sıfırlanır"},
	&"sniper": {"kind": Kind.RUNE, "name": "Keskin Nişancı", "text": "Uzaktaki düşmana %35'e kadar fazla hasar"},
	&"brawler": {"kind": Kind.RUNE, "name": "Göğüs Göğüse", "text": "Yakındaki düşmana %25'e kadar fazla hasar"},
	&"overdrive": {"kind": Kind.RUNE, "name": "Çılgın Kalp", "text": "Azami canın %50 azalır, saniyede canının %6'sı dolar"},
	&"picnic": {"kind": Kind.RUNE, "name": "Kanlı Sofra", "text": "Ölen düşmanlardan ara sıra iksir düşer"},
	&"vacuum": {"kind": Kind.RUNE, "name": "Büyük Çekim", "text": "Toplama alanın yarıya iner, her 45 sn bütün kristaller sana gelir"},
	&"tonic": {"kind": Kind.RUNE, "name": "Şifalı Kök", "text": "İçtiğin her iksir kalıcı olarak saniyede +0,5 can verir"},
	&"sprinter": {"kind": Kind.RUNE, "name": "Koçbaşı", "text": "Koşma hızın %8 artar. Kazandığın her %1 koşma hızı hasarına %0,8 ekler"},
	&"timeless": {"kind": Kind.RUNE, "name": "Zamansız", "text": "Bütün etkiler %55 uzun sürer"},
	&"thirst": {"kind": Kind.RUNE, "name": "Kana Susamış", "text": "Verdiğin hasarın %3'ü can olarak döner (saniyede en çok 4,5). Azami canın %15 azalır"},
	&"brim": {"kind": Kind.RUNE, "name": "Taşan Kadeh", "text": "Verdiğin hasarın %1,5'i can olarak döner. Canın doluyken çaldığın can kalkan olur"},
	&"glutton": {"kind": Kind.RUNE, "name": "Doymak Bilmez", "text": "Verdiğin hasarın %1,5'i can olarak döner. Çaldığın her 40 can hasarını kalıcı olarak %1 artırır, en çok %40"},
	&"dragonfire": {"kind": Kind.GIFT, "name": "Ejder Nefesi", "text": "Ekrandaki düşmanları yakar"},
	&"powder": {"kind": Kind.GIFT, "name": "Barutçu fıçıları", "text": "Barutçuların bıraktığı fıçılar sürüyü de yaralar"},
	&"trebuchet": {"kind": Kind.GIFT, "name": "Mancınık", "text": "Barutu son getirenin adına sürünün üstüne kaya yağdırır"},
	&"seal": {"kind": Kind.GIFT, "name": "Kadim Mühür", "text": "Uyanınca kralın canından %4 koparır. İçinde duranlar arasında bölüşülür"},
	&"windgate": {"kind": Kind.GIFT, "name": "Rüzgâr Kapısı", "text": "Adanın öbür ucuna fırlatır, inilen yer sarsılır"},
	&"lighthouse": {"kind": Kind.GIFT, "name": "Deniz Feneri", "text": "Yakanın adına döner, ışığının değdiği herkesi kavurur"},
	&"clockhand": {"kind": Kind.GIFT, "name": "Yelkovan", "text": "Kolu çevirenin adına döner, önüne geleni biçer"},
	&"greatbell": {"kind": Kind.GIFT, "name": "Büyük Çan", "text": "Üç kez çalar, her vuruşu sürüyü sersemletir"},
	&"guide": {"kind": Kind.GIFT, "name": "Komutan Aybars", "text": "Haritada dolaşır, yanına gelen düşmana ateş eder. Vurdukları en yakınındaki oyuncuya yazılır"},

	# --- when nothing is left to learn ---------------------------------------------------------
	&"heal": {"kind": Kind.GIFT, "name": "Şifa", "text": "Canının dörtte birini yeniler"},
	&"gold": {"kind": Kind.GIFT, "name": "Altın Kesesi", "text": "+25 altın"},
	&"ruby": {"kind": Kind.STONE, "name": "Yakut", "text": "İlk vurduğu yerde alev patlar", "type": Type.SORCERY},
	&"flint": {"kind": Kind.STONE, "name": "Çakmaktaşı", "text": "Kullanınca çevrene taş kıymıkları saçılır", "type": Type.PHYSICAL},
	&"tigereye": {"kind": Kind.STONE, "name": "Kaplangözü", "text": "Kullanınca bir süre fiziksel hasarın artar"},
	&"amethyst": {"kind": Kind.STONE, "name": "Ametist", "text": "Kullanınca bir süre yetenek hasarın artar"},
	&"obsidian": {"kind": Kind.STONE, "name": "Obsidyen", "text": "Yaralı düşmana daha sert vurur"},
	&"garnet": {"kind": Kind.STONE, "name": "Lal", "text": "Devlere ve krala daha sert vurur"},
	&"moonstone": {"kind": Kind.STONE, "name": "Aytaşı", "text": "Yavaşlamış, donmuş ya da tutulmuş düşmana daha sert vurur"},
	&"quartz": {"kind": Kind.STONE, "name": "Gül Kuvarsı", "text": "Kritik şansı artar"},
	&"onyx": {"kind": Kind.STONE, "name": "Oniks", "text": "Canından alır, hasarını artırır"},
	&"sapphire": {"kind": Kind.STONE, "name": "Safir", "text": "Daha çabuk dolar"},
	&"amber": {"kind": Kind.STONE, "name": "Kehribar", "text": "Öldürdükçe dolması kısalır"},
	&"lapis": {"kind": Kind.STONE, "name": "Lacivert Taşı", "text": "E ile R birbirini doldurur"},
	&"emerald": {"kind": Kind.STONE, "name": "Zümrüt", "text": "Kullanınca sana ve yakındaki dostlarına can verir"},
	&"pearl": {"kind": Kind.STONE, "name": "İnci", "text": "Kullanınca sana ve yakındaki dostlarına kalkan verir"},
	&"bloodstone": {"kind": Kind.STONE, "name": "Kantaşı", "text": "Verdiği hasarın bir payı can olarak döner"},
	&"jade": {"kind": Kind.STONE, "name": "Yeşim", "text": "Kullanınca bir süre zırh ve koşma hızı verir"},
	&"coral": {"kind": Kind.STONE, "name": "Mercan", "text": "Her kullanış bu turda azami canını büyütür"},
	&"aquamarine": {"kind": Kind.STONE, "name": "Akuamarin", "text": "Vurduğu düşmanlar yavaşlar"},
	&"opal": {"kind": Kind.STONE, "name": "Opal", "text": "İlk vurduğu yerde düşmanları çeken ve yaralayan bir girdap açılır", "type": Type.SORCERY},
	&"starstone": {"kind": Kind.STONE, "name": "Yıldıztaşı", "text": "Alanı ve süresi büyür"}}

## Which E, R and weapon each class starts with. Order = Hero ids.
const HERO_WEAPON: Array[StringName] = [&"missiles", &"arrows", &"blade", &"orbs", &"knives", &"cleave", &"souls", &"chain", &"brambles", &"mace", &"fists", &"notes",
		&"siphon", &"runeblade", &"rattler", &"sickle", &"clockbomb", &"tentacles"]
const HERO_SKILL: Array[StringName] = [&"meteor", &"leap", &"charge", &"ward", &"step", &"slam", &"spear", &"totem", &"vines", &"discus", &"kick", &"resound",
		&"pool", &"wings", &"chompers", &"hook", &"warp", &"depths"]
const HERO_ULT: Array[StringName] = [&"ice", &"rain", &"roar", &"miracle", &"dance", &"wrath", &"army", &"storm", &"bear", &"fort", &"wyrm", &"finale",
		&"plague", &"reforge", &"toadking", &"walls", &"rewind", &"kraken"]
const PASSIVES: Array[StringName] = [&"might", &"sorcery", &"haste", &"count", &"area", &"lasting", &"crit", &"armor", &"max_hp", &"regen", &"pickup", &"speed", &"drain", &"wisdom"]
const COMMON: Array[StringName] = [&"axes", &"lightning", &"aura", &"daggers", &"hammer", &"keg", &"frost", &"crossbow", &"flask", &"raven",
		&"boomerang", &"bouncer", &"cavalry", &"breath", &"icearmor", &"crescent", &"trail", &"golem", &"bell", &"vortex", &"fairy", &"bats", &"chalice"]
## Creatures that fight for you.
const PETS: Array[StringName] = [&"golem", &"fairy", &"raven", &"cavalry", &"bats"]
## What kind of damage a class deals with its own weapon, E and R, and which common weapons are physical. The others are not.
const HERO_TYPE: Array[int] = [Type.SORCERY, Type.PHYSICAL, Type.PHYSICAL, Type.SORCERY, Type.PHYSICAL, Type.PHYSICAL, Type.SORCERY, Type.SORCERY, Type.SORCERY,
		Type.PHYSICAL, Type.PHYSICAL, Type.SORCERY, Type.SORCERY, Type.PHYSICAL, Type.PHYSICAL, Type.PHYSICAL, Type.SORCERY, Type.SORCERY]
const STEEL: Array[StringName] = [&"axes", &"daggers", &"keg", &"crossbow", &"raven", &"boomerang", &"bouncer", &"cavalry", &"crescent", &"golem", &"bats"]

## What the numbers are called on a card: label, unit.
const LABELS := {
	"damage": ["Hasar", ""], "bolt_damage": ["Hasar", ""], "meteor_damage": ["Hasar", ""], "ice_damage": ["Hasar", ""], "rain_damage": ["Hasar", ""],
	"charge_damage": ["Hasar", ""], "roar_damage": ["Hasar", ""], "ward_damage": ["Hasar", ""], "miracle_damage": ["Hasar", ""],
	"step_damage": ["Hasar", ""], "dance_damage": ["Hasar", ""], "leap_power": ["Ok gücü", " kat"],
	"count": ["Adet", ""], "bolt_count": ["Adet", ""], "leap_arrows": ["Ok sayısı", ""], "dance_targets": ["Hedef", ""],
	"every": ["Bekleme", " sn"], "bolt_interval": ["Bekleme", " sn"], "skill_cooldown": ["Bekleme", " sn"], "ult_cooldown": ["Bekleme", " sn"],
	"size": ["Alan", " m"], "meteor_radius": ["Alan", " m"], "ice_radius": ["Alan", " m"], "rain_radius": ["Alan", " m"], "ward_radius": ["Alan", " m"],
	"step_radius": ["Alan", " m"], "roar_radius": ["Alan", " m"], "miracle_radius": ["Alan", " m"], "bolt_splash": ["Patlama", " m"],
	"charge_width": ["Genişlik", " m"], "charge_shield": ["Kalkan", "% can"], "reach": ["Menzil", " m"], "blade_reach": ["Menzil", " m"], "blade_arc": ["Açı", "°"],
	"bounces": ["Sekme", ""], "pierce": ["Delme", ""], "bolt_pierce": ["Delme", ""], "bolt_bounce": ["Sıçrama", ""], "lifesteal": ["Vuruşta can", ""],
	"seconds": ["Süre", " sn"], "ice_seconds": ["Donma", " sn"], "rain_seconds": ["Süre", " sn"], "guard_seconds": ["Koruma", " sn"],
	"ward_seconds": ["Süre", " sn"], "ward_heal": ["Şifa", "/sn"], "miracle_heal": ["Şifa", "%"], "miracle_shield": ["Koruma", " sn"], "dance_seconds": ["Süre", " sn"],
	"slam_damage": ["Hasar", ""], "slam_radius": ["Alan", " m"], "wrath_damage": ["Ek hasar", ""], "wrath_seconds": ["Süre", " sn"],
	"spear_damage": ["Hasar", ""], "spear_count": ["Adet", ""], "army_damage": ["Hasar", ""], "army_count": ["Asker", ""], "army_seconds": ["Süre", " sn"],
	"chain_jumps": ["Atlama", ""], "totem_damage": ["Hasar", ""], "totem_count": ["Totem", ""], "totem_seconds": ["Süre", " sn"],
	"storm_damage": ["Hasar", ""], "storm_seconds": ["Süre", " sn"], "thorn_reach": ["Uzunluk", " diken"],
	"vine_damage": ["Hasar", ""], "vine_radius": ["Alan", " m"], "vine_seconds": ["Süre", " sn"], "bear_damage": ["Hasar", ""], "bear_seconds": ["Süre", " sn"],
	"smash_radius": ["Alan", " m"], "smash_reach": ["Menzil", " m"], "discus_damage": ["Hasar", ""], "discus_bounces": ["Sekme", ""], "discus_count": ["Kalkan", ""],
	"fort_damage": ["Hasar", ""], "fort_radius": ["Alan", " m"], "fort_seconds": ["Süre", " sn"],
	"kick_damage": ["Hasar", ""], "kick_width": ["Genişlik", " m"], "charge_top": ["Hak", ""], "wyrm_damage": ["Hasar", ""], "wyrm_seconds": ["Süre", " sn"],
	"echo_damage": ["Hasar", ""], "echo_radius": ["Alan", " m"], "finale_damage": ["Hasar", ""], "finale_radius": ["Alan", " m"], "finale_seconds": ["Süre", " sn"],
	"heal": ["Çalınan can", ""], "pool_damage": ["Hasar", ""], "pool_radius": ["Alan", " m"], "pool_seconds": ["Süre", " sn"], "plague_damage": ["Hasar", ""], "plague_radius": ["Alan", " m"],
	"wing_damage": ["Hasar", ""], "wing_radius": ["Alan", " m"], "whole_damage": ["Hasar", ""], "whole_seconds": ["Süre", " sn"],
	"trap_damage": ["Hasar", ""], "trap_count": ["Kurbağa", ""], "king_damage": ["Hasar", ""], "king_radius": ["Alan", " m"],
	"hook_damage": ["Hasar", ""], "hook_reach": ["Menzil", " m"], "wall_damage": ["Hasar", ""], "wall_radius": ["Alan", " m"], "wall_seconds": ["Süre", " sn"],
	"warp_damage": ["Hasar", ""], "warp_radius": ["Alan", " m"], "warp_seconds": ["Süre", " sn"], "rewind_damage": ["Hasar", ""], "rewind_radius": ["Alan", " m"], "rewind_heal": ["Ek can", "%"],
	"tide_damage": ["Hasar", ""], "kraken_damage": ["Hasar", ""], "kraken_radius": ["Alan", " m"], "kraken_arms": ["Dokunaç", ""], "kraken_seconds": ["Süre", " sn"]}

static var _stats := {}


static func kind(id: StringName) -> int:
	return LIST[id]["kind"]


## Physical or ability damage, or neither.
static func type(id: StringName) -> int:
	var info: Dictionary = LIST[id]
	if info.has("hero"):
		return HERO_TYPE[info["hero"]]
	match info["kind"]:
		Kind.WEAPON: return Type.PHYSICAL if id in STEEL else Type.SORCERY
		Kind.STONE: return info.get("type", Type.NONE)
	return Type.NONE


## How many times this can be taken, the evolution included.
static func top(id: StringName) -> int:
	match kind(id):
		Kind.WEAPON, Kind.SKILL, Kind.ULT: return EVOLVED
		Kind.PASSIVE: return LIST[id].get("top", TOP)
		Kind.RUNE: return 1
		Kind.STONE: return Stones.TIERS
	return 0


## All numbers of a weapon, E or R at `rank`. Shared: do not change the result.
static func stats(id: StringName, rank: int) -> Dictionary:
	var key := "%s%d" % [id, rank]
	if not _stats.has(key):
		var info: Dictionary = LIST[id]
		var out: Dictionary = info["base"].duplicate()
		for i in mini(rank - 1, TOP - 1):
			out.merge(info["ranks"][i], true)
		if rank >= EVOLVED:
			out.merge(info["evo"], true)
		_stats[key] = out
	return _stats[key]


## Name and text as they are at `rank`.
static func title(id: StringName, rank: int) -> String:
	return LIST[id]["evo_name"] if rank >= EVOLVED and LIST[id].has("evo_name") else LIST[id]["name"]


static func words(id: StringName, rank: int) -> String:
	var text: String = LIST[id]["evo_text"] if rank >= EVOLVED and LIST[id].has("evo_text") else LIST[id]["text"]
	return text.replace("+%", "+\u2060%")          # a word joiner: no line ends between the two


## [[label, before, after], ...] for the step from `rank` to the next one.
static func changes(id: StringName, rank: int) -> Array:
	var out := []
	if rank < 1 or rank >= EVOLVED or not LIST[id].has("ranks"):
		return out
	var old := stats(id, rank)
	var new := stats(id, rank + 1)
	for k: String in new:
		if new[k] != old.get(k) and LABELS.has(k) and float(new[k]) < 900.0:
			var unit: String = LABELS[k][1]
			out.append([LABELS[k][0], measured(old.get(k, 0), unit), measured(new[k], unit)])
	return out


## With its unit; a share is told in hundredths.
static func measured(v: Variant, unit: String) -> String:
	if unit == "% can":
		return "%%%s can" % number(v)
	return "%" + number(snappedf(float(v) * 100.0, 0.1)) if unit == "%" else number(v) + unit


static func number(v: Variant) -> String:
	var f := float(v)
	return str(int(f)) if is_equal_approx(f, roundf(f)) else ("%.2f" % f).rstrip("0").replace(".", ",")


static var _places := {}
static var _types := PackedByteArray()


## The kind of damage of what stands at this position in LIST.
static func type_at(place: int) -> int:
	if _types.is_empty():
		for id: StringName in LIST:
			_types.append(type(id))
	return _types[place]


## How long a blow of this weapon stands still in whoever it hits, in sixtieths of a second. For the eye only: the rules go on.
## The paladin, the barbarian, the rogue and the mage's meteor; every other blow goes through as before.
const HEFT := {&"meteor": 4, &"mace": 4, &"discus": 2, &"cleave": 7, &"slam": 7, &"wrath": 3, &"knives": 1, &"step": 2}


static func hefts() -> PackedByteArray:
	var out := PackedByteArray()
	for id: StringName in LIST:
		out.append(HEFT.get(id, 0))
	return out


## How whoever this weapon kills leaves the world, for the eye only. The others lie down and crumble.
enum { CRUMBLE, LIGHT, BURN }
const ENDS := {&"missiles": LIGHT, &"meteor": BURN}


static func ends() -> PackedByteArray:
	var out := PackedByteArray()
	for id: StringName in LIST:
		out.append(ENDS.get(id, CRUMBLE))
	return out


## Position in LIST, for tallying damage by weapon.
static func index(id: StringName) -> int:
	if _places.is_empty():
		for k: StringName in LIST:
			_places[k] = _places.size()
	return _places[id]
