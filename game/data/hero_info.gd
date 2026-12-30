class_name HeroInfo
extends RefCounted
## What the player reads about each class. Order = Hero ids.

static var LIST: Array[Dictionary] = [
	{"name": "Büyücü", "role": "Alan büyüsü ve sürü kontrolü", "shot": "Füze",
		"weapon": "Arkan füzeler",
		"passive": "Büyü Akışı: E veya R kullanınca füzeler %d saniye boyunca %%%d daha hızlı çıkar" % [MageHero.FLOW_SECONDS, roundi((MageHero.FLOW_RATE - 1.0) * 100.0)],
		"skill": "Meteor: farenin olduğu yere düşer",
		"ultimate": "Buz Çağı: çevrendeki sürüyü dondurur",
		"keys": "E fareye meteor   ·   R Buz Çağı",
		"unlocked": "Buz Çağı açıldı: sıkışınca R'ye bas",
		"tone": Color(0.4, 0.85, 1.0), "special": Color(0.86, 0.6, 1.0)},
	{"name": "Okçu", "role": "Hareketli, uzun menzilli", "shot": "Ok",
		"weapon": "Delici oklar",
		"passive": "Avcı Adımı: %d metre koşunca sıradaki ok dev bir oka dönüşür" % 12,
		"skill": "Sıçrayan Atış: hasar almadan sıçrar, fareye ok yelpazesi atar",
		"ultimate": "Ok Yağmuru: farenin olduğu yere ok yağar, düşmanlar yavaşlar",
		"keys": "E Sıçrayan Atış   ·   R Ok Yağmuru",
		"unlocked": "Ok Yağmuru açıldı: R ile fareye ok yağdır",
		"tone": Color(0.5, 1.0, 0.45), "special": Color(1.0, 0.8, 0.3)},
	{"name": "Savaşçı", "role": "Yakın dövüş, dayanıklı, devlere karşı güçlü", "shot": "Kılıç",
		"weapon": "Geniş kılıç savuruşu",
		"passive": "Savaş Öfkesi: vurdukça öfke dolar, dolunca 5 saniye tam daire savurur ve can yeniler",
		"skill": "Kalkan Hücumu: fareye doğru koşar, yoldakileri devirir",
		"ultimate": "Meydan Okuma: çevredekileri kendine çeker, az hasar alır",
		"keys": "E Kalkan Hücumu   ·   R Meydan Okuma",
		"unlocked": "Meydan Okuma açıldı: R ile sürüyü üstüne çek",
		"tone": Color(1.0, 0.62, 0.3), "special": Color(1.0, 0.25, 0.2)}]
