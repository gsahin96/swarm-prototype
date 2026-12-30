class_name Upgrades
extends RefCounted
## Level-up choices. `hero` limits a card to one class. Ids are stable; saves and co-op refer to them.

const LIST := {
	&"bolt_damage": {"hero": Hero.MAGE, "name": "Güçlü Füze", "text": "Füze hasarı +%25", "max": 6},
	&"bolt_rate": {"hero": Hero.MAGE, "name": "Hızlı Büyü", "text": "Füzeler %12 daha sık çıkar", "max": 6},
	&"bolt_count": {"hero": Hero.MAGE, "name": "Çoklu Füze", "text": "Her atışta +1 füze", "max": 3},
	&"bolt_pierce": {"hero": Hero.MAGE, "name": "Delici Füze", "text": "Füze +1 düşmanı delip geçer", "max": 2},
	&"bolt_splash": {"hero": Hero.MAGE, "name": "Patlayan Füze", "text": "Füzeler çevreye de hasar verir, alan büyür", "max": 4},
	&"meteor_damage": {"hero": Hero.MAGE, "name": "Kızgın Meteor", "text": "Meteor hasarı +%40", "max": 5},
	&"meteor_radius": {"hero": Hero.MAGE, "name": "Dev Meteor", "text": "Meteor alanı +%15", "max": 4},
	&"meteor_cooldown": {"hero": Hero.MAGE, "name": "Çabuk Meteor", "text": "Meteor %15 daha çabuk dolar", "max": 5},
	&"ice_power": {"hero": Hero.MAGE, "name": "Derin Don", "text": "Buz Çağı hasarı +%40, donma +0,5 sn", "max": 4, "level": PlayerState.ULT_LEVEL},
	&"ice_cooldown": {"hero": Hero.MAGE, "name": "Sonsuz Kış", "text": "Buz Çağı %15 daha çabuk dolar", "max": 4, "level": PlayerState.ULT_LEVEL},
	&"move_speed": {"name": "Rüzgâr Adımı", "text": "Hareket hızı +%8", "max": 4},
	&"max_hp": {"name": "Yaşam Özü", "text": "Azami can +25 ve 25 can yeniler", "max": 5},
	&"regen": {"name": "Yenilenme", "text": "Saniyede +0,6 can", "max": 5},
	&"armor": {"name": "Sağlam Zırh", "text": "Alınan her darbe 1,5 azalır (en çok dörtte üçü)", "max": 5},
	&"pickup": {"name": "Kristal Mıknatısı", "text": "Toplama alanı +%35", "max": 4},
	&"arrow_damage": {"hero": Hero.ARCHER, "name": "Sert Yay", "text": "Ok hasarı +%25", "max": 6},
	&"arrow_rate": {"hero": Hero.ARCHER, "name": "Çevik Eller", "text": "Oklar %12 daha sık çıkar", "max": 6},
	&"arrow_count": {"hero": Hero.ARCHER, "name": "Çoklu Ok", "text": "Her atışta +1 ok", "max": 3},
	&"arrow_pierce": {"hero": Hero.ARCHER, "name": "Zırh Delen", "text": "Ok +1 düşmanı daha delip geçer", "max": 3},
	&"crit": {"hero": Hero.ARCHER, "name": "Keskin Göz", "text": "Kritik şansı +%12, kritik atış iki kat vurur", "max": 4},
	&"stride": {"hero": Hero.ARCHER, "name": "Uzun Koşu", "text": "Dev ok için %15 daha az koşman yeter", "max": 3},
	&"leap_power": {"hero": Hero.ARCHER, "name": "Geniş Yelpaze", "text": "Sıçrayan Atış +2 ok atar, hasarı +%15", "max": 4},
	&"leap_cooldown": {"hero": Hero.ARCHER, "name": "Hafif Adımlar", "text": "Sıçrayan Atış %15 daha çabuk dolar", "max": 5},
	&"rain_power": {"hero": Hero.ARCHER, "name": "Ok Fırtınası", "text": "Ok Yağmuru hasarı +%40, alanı +%8", "max": 4, "level": PlayerState.ULT_LEVEL},
	&"rain_cooldown": {"hero": Hero.ARCHER, "name": "Dinmeyen Yağmur", "text": "Ok Yağmuru %15 daha çabuk dolar", "max": 4, "level": PlayerState.ULT_LEVEL},
	&"blade_damage": {"hero": Hero.WARRIOR, "name": "Bilenmiş Kılıç", "text": "Kılıç hasarı +%25", "max": 6},
	&"blade_rate": {"hero": Hero.WARRIOR, "name": "Seri Savuruş", "text": "Kılıç %12 daha sık savrulur", "max": 6},
	&"blade_reach": {"hero": Hero.WARRIOR, "name": "Uzun Kılıç", "text": "Kılıcın menzili +%12", "max": 4},
	&"blade_arc": {"hero": Hero.WARRIOR, "name": "Geniş Savuruş", "text": "Savuruş açısı +40 derece", "max": 3},
	&"lifesteal": {"hero": Hero.WARRIOR, "name": "Kan Bağı", "text": "Vurduğun her düşman +0,1 can yeniler", "max": 4},
	&"rage": {"hero": Hero.WARRIOR, "name": "Çabuk Öfke", "text": "Savaş Öfkesi %15 daha az vuruşla dolar", "max": 4},
	&"charge_power": {"hero": Hero.WARRIOR, "name": "Koçbaşı", "text": "Kalkan Hücumu hasarı +%40, genişliği +%12", "max": 4},
	&"charge_cooldown": {"hero": Hero.WARRIOR, "name": "Durdurulamaz", "text": "Kalkan Hücumu %15 daha çabuk dolar", "max": 5},
	&"roar_power": {"hero": Hero.WARRIOR, "name": "Sarsılmaz", "text": "Meydan Okuma koruması +1 sn, hasarı +%40", "max": 4, "level": PlayerState.ULT_LEVEL},
	&"roar_cooldown": {"hero": Hero.WARRIOR, "name": "Gür Ses", "text": "Meydan Okuma %15 daha çabuk dolar", "max": 4, "level": PlayerState.ULT_LEVEL}}
## Offered when everything else is maxed out.
const HEAL := &"heal"
const HEAL_INFO := {"name": "Şifa", "text": "30 can yeniler", "max": 0}


static func info(id: StringName) -> Dictionary:
	return HEAL_INFO if id == HEAL else LIST[id]


static func allowed(p: PlayerState, id: StringName) -> bool:
	return p.level >= int(LIST[id].get("level", 1)) and int(LIST[id].get("hero", p.hero)) == p.hero


static func roll_offers(p: PlayerState, rng: RandomNumberGenerator, amount: int) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id: StringName in LIST:
		if p.rank(id) < int(LIST[id]["max"]) and allowed(p, id):
			pool.append(id)
	var out: Array[StringName] = []
	while out.size() < amount and not pool.is_empty():
		var at := rng.randi() % pool.size()
		out.append(pool[at])
		pool.remove_at(at)
	if out.is_empty():
		out.append(HEAL)
	return out


static func apply(p: PlayerState, id: StringName) -> void:
	p.ranks[id] = p.rank(id) + 1
	match id:
		&"bolt_damage": p.bolt_damage *= 1.25
		&"bolt_rate": p.bolt_interval /= 1.12
		&"bolt_count": p.bolt_count += 1
		&"bolt_pierce": p.bolt_pierce += 1
		&"bolt_splash": p.bolt_splash = 1.1 if p.bolt_splash == 0.0 else p.bolt_splash + 0.25
		&"meteor_damage": p.meteor_damage *= 1.4
		&"meteor_radius": p.meteor_radius *= 1.15
		&"meteor_cooldown": p.skill_cooldown *= 0.85
		&"ice_power":
			p.ice_damage *= 1.4
			p.ice_seconds += 0.5
		&"ice_cooldown": p.ult_cooldown *= 0.85
		&"move_speed": p.speed *= 1.08
		&"max_hp":
			p.max_hp += 25.0
			p.heal(25.0)
		&"regen": p.regen += 0.6
		&"armor": p.armor += 1.5
		&"pickup": p.pickup *= 1.35
		&"arrow_damage": p.bolt_damage *= 1.25
		&"arrow_rate": p.bolt_interval /= 1.12
		&"arrow_count": p.bolt_count += 1
		&"arrow_pierce": p.bolt_pierce += 1
		&"crit": p.crit += 0.12
		&"stride": p.stride_needed *= 0.85
		&"leap_power":
			p.leap_arrows += 2
			p.leap_power *= 1.15
		&"leap_cooldown": p.skill_cooldown *= 0.85
		&"rain_power":
			p.rain_damage *= 1.4
			p.rain_radius *= 1.08
		&"rain_cooldown": p.ult_cooldown *= 0.85
		&"blade_damage": p.bolt_damage *= 1.25
		&"blade_rate": p.bolt_interval /= 1.12
		&"blade_reach":
			p.blade_reach *= 1.12
			p.aim_range = p.blade_reach + 1.3
		&"blade_arc": p.blade_arc += 40.0
		&"lifesteal": p.lifesteal += 0.1
		&"rage": p.rage_needed *= 0.85
		&"charge_power":
			p.charge_damage *= 1.4
			p.charge_width *= 1.12
		&"charge_cooldown": p.skill_cooldown *= 0.85
		&"roar_power":
			p.guard_seconds += 1.0
			p.roar_damage *= 1.4
		&"roar_cooldown": p.ult_cooldown *= 0.85
		HEAL: p.heal(30.0)
