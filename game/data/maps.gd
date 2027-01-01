class_name Maps
extends RefCounted
## The four places a run can happen in. Each has its own great structure and its own king.

enum { COURT, DESERT, VAULT, KEEP }

const LIST: Array[Dictionary] = [
	{"name": "Kadim Avlu", "boss": "Kemik Kral", "pack": "Goblin", "text": "Yıkık bir sarayın avlusu. Ortadaki Ulu Çeşme'nin başında dur, dolunca herkes iyileşir.",
		"rocks": 8, "stone": Color(0.36, 0.38, 0.46), "low": Color(0.17, 0.19, 0.24), "high": Color(0.24, 0.26, 0.31), "growth": Color(0.13, 0.23, 0.16),
		"sun": Color(1.0, 0.93, 0.82), "sky": Color(0.45, 0.55, 0.8), "glow": Color(0.3, 0.7, 1.0), "tint": Color(1, 1, 1)},
	{"name": "Kızıl Çöl", "boss": "Kum Devi", "pack": "Çakal", "text": "Kum altında kalmış bir şehir. Barut fıçısını Mancınık'a taşı, sürünün üstüne kaya yağdırsın.",
		"rocks": 8, "stone": Color(0.62, 0.44, 0.28), "low": Color(0.42, 0.28, 0.17), "high": Color(0.55, 0.38, 0.23), "growth": Color(0.34, 0.2, 0.12),
		"sun": Color(1.0, 0.82, 0.6), "sky": Color(0.75, 0.6, 0.5), "glow": Color(1.0, 0.6, 0.2), "tint": Color(1.15, 0.95, 0.72)},
	{"name": "Buz Mahzeni", "boss": "Karakış Lichi", "pack": "Buz cini", "text": "Yer altında donmuş bir mezar. İki Buz Rünü'nden birinde dur, çevredeki bütün sürü donsun.",
		"rocks": 10, "stone": Color(0.42, 0.55, 0.68), "low": Color(0.12, 0.18, 0.27), "high": Color(0.2, 0.29, 0.4), "growth": Color(0.3, 0.45, 0.58),
		"sun": Color(0.7, 0.85, 1.0), "sky": Color(0.35, 0.5, 0.85), "glow": Color(0.5, 0.9, 1.0), "tint": Color(0.78, 0.95, 1.25)},
	{"name": "Kül Kalesi", "boss": "Ejder Lordu", "pack": "Ateş cini", "text": "Lav denizinin kıyısındaki son kale. Ejder Lordu yaralanınca lav yükselir, kıyıdan kaç!",
		"rocks": 9, "stone": Color(0.26, 0.21, 0.22), "low": Color(0.12, 0.09, 0.1), "high": Color(0.19, 0.14, 0.14), "growth": Color(0.4, 0.1, 0.03),
		"sun": Color(1.0, 0.68, 0.5), "sky": Color(0.65, 0.35, 0.35), "glow": Color(1.0, 0.3, 0.08), "tint": Color(1.25, 0.78, 0.7)}]


## Health of common enemies and giants there: each place asks for a little more than the last.
const TOUGH: Array[float] = [1.0, 1.07, 1.14, 1.22]

## The places that give each map its corners: model, name, where it lies, and what of it stands in the way (x, z from its middle, radius).
## The models are in tools/models/sites.py and always face the camera.
const SITES: Array[Array] = [
	[{"model": "site_court_0", "name": "Işık Tapınağı", "at": Vector2(0, -34), "stones": [Vector3(-6.2, -5, 0.85), Vector3(6.2, -5, 0.85), Vector3(-6.2, 0.4, 0.85), Vector3(6.2, 0.4, 0.85), Vector3(-6.2, 5.6, 0.85), Vector3(6.2, 5.6, 0.85), Vector3(0, -6.4, 1.5)]},
		{"model": "site_court_1", "name": "Sessiz Mezarlık", "at": Vector2(-35, 0), "stones": [Vector3(0, -3.4, 2.4), Vector3(-2.7, 5.2, 0.5), Vector3(-5.2, -2.7, 0.55), Vector3(5.2, -3.1, 0.55), Vector3(-4.6, 2.1, 0.55), Vector3(0.4, 3.1, 0.55), Vector3(5, 1.9, 0.55)]},
		{"model": "site_court_2", "name": "Gül Bahçesi", "at": Vector2(35, 0), "stones": [Vector3(0, 0, 0.9), Vector3(3, 5.2, 0.95), Vector3(6, 0, 0.95), Vector3(3, -5.2, 0.95), Vector3(-3, -5.2, 0.95), Vector3(-6, 0, 0.95), Vector3(-3, 5.2, 0.95)]},
		{"model": "site_court_3", "name": "Devrilmiş Muhafız", "at": Vector2(1, 34), "stones": [Vector3(-1.6, -2.2, 1.6), Vector3(4.2, 1.4, 0.8), Vector3(-4.6, 3, 1.55), Vector3(2.2, -4.4, 0.55)]}],
	[{"model": "site_desert_0", "name": "Kadim Kemikler", "at": Vector2(-37, 2), "stones": [Vector3(0, 7.4, 1.6), Vector3(-3.7, 3.4, 0.5), Vector3(3.7, 3.4, 0.5), Vector3(-4.1, 0.1, 0.5), Vector3(4.1, 0.1, 0.5), Vector3(-4.05, -3.2, 0.5), Vector3(4.05, -3.2, 0.5), Vector3(-3.5, -6.5, 0.45), Vector3(3.5, -6.5, 0.45), Vector3(-2.8, -9.8, 0.4), Vector3(2.8, -9.8, 0.4)]},
		{"model": "site_desert_1", "name": "Vaha", "at": Vector2(36, 1), "stones": [Vector3(-5, -2.6, 0.45), Vector3(5.2, -1.6, 0.45), Vector3(2.4, 4.6, 0.45)]},
		{"model": "site_desert_2", "name": "Bezirgân Pazarı", "at": Vector2(0, 35), "stones": [Vector3(-4.6, -2.4, 1.7), Vector3(4.4, -3, 1.7), Vector3(0.2, 4.6, 1.55), Vector3(-6.35, 2, 0.65), Vector3(6.4, 0.8, 1.0)]},
		{"model": "site_desert_3", "name": "Unutulmuş Kral", "at": Vector2(1, -35), "stones": [Vector3(-1.6, -2.2, 1.8), Vector3(4.2, 1.4, 0.8), Vector3(-4.6, 3, 1.55), Vector3(2.2, -4.4, 0.55)]}],
	[{"model": "site_vault_0", "name": "Donmuş Taht", "at": Vector2(0, -34), "stones": [Vector3(0, -6.8, 2.0), Vector3(-4.6, -3.4, 0.85), Vector3(4.6, -3.4, 0.85), Vector3(-4.6, 1.2, 0.85), Vector3(4.6, 1.2, 0.85), Vector3(-4.6, 5.8, 0.85), Vector3(4.6, 5.8, 0.85)]},
		{"model": "site_vault_1", "name": "Beşler Mezarı", "at": Vector2(0, 34), "stones": [Vector3(0, 0, 0.75), Vector3(5.21, 2.54, 1.1), Vector3(4.92, -3.07, 1.1), Vector3(0, -5.8, 1.1), Vector3(-4.92, -3.07, 1.1), Vector3(-5.21, 2.54, 1.1)]},
		{"model": "site_vault_2", "name": "Uyuyan Yılan", "at": Vector2(0, 0), "stones": []}],
	[{"model": "site_keep_0", "name": "Ejder Sunağı", "at": Vector2(0, -34), "stones": [Vector3(0, -5.6, 1.9), Vector3(-5.2, -2.4, 0.65), Vector3(5.2, -2.4, 0.65), Vector3(-5.2, 3.6, 0.65), Vector3(5.2, 3.6, 0.65)]},
		{"model": "site_keep_1", "name": "Kor Demirhane", "at": Vector2(35, 0), "stones": [Vector3(0, -4.2, 2.0), Vector3(-3.6, 1.4, 0.75), Vector3(4.6, -0.4, 0.75), Vector3(3.8, 4, 0.75), Vector3(-4.8, -1.6, 0.55)]},
		{"model": "site_keep_2", "name": "Mahkûm Kafesleri", "at": Vector2(-35, 0), "stones": [Vector3(0, 0, 1.9), Vector3(-4.8, -1.6, 0.65), Vector3(4.6, -2.4, 0.65), Vector3(0.2, 4.4, 0.65)]},
		{"model": "site_keep_3", "name": "Yıkık Kapı", "at": Vector2(0, 34), "stones": [Vector3(-5, 0, 1.7), Vector3(5, 0, 1.5), Vector3(-8.6, 2.2, 0.5), Vector3(8.6, 2.2, 0.5)]}]]
const SITE_WIDE := 7.5          ## no other rock closer to its middle than this and a gap


static func clean(map: int) -> int:
	return clampi(map, 0, LIST.size() - 1)
