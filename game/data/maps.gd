class_name Maps
extends RefCounted
## The nine places a run can happen in. Each has its own outline, its own great structure and its own king.

enum { COURT, DESERT, VAULT, KEEP, ISLES, HARBOUR, WOOD, GEARS, CATHEDRAL }

## An outline is a list of pieces: what comes first is there, what comes later is added to it or (HOLE) cut out of it.
## [DISC, x, z, radius], [BOX, x, z, half width, half depth], [BAR, x, z, x, z, half width], [POLY, points]
enum { DISC, BOX, BAR, POLY }
const HOLE := 16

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
		"sun": Color(1.0, 0.68, 0.5), "sky": Color(0.65, 0.35, 0.35), "glow": Color(1.0, 0.3, 0.08), "tint": Color(1.25, 0.78, 0.7)},
	{"name": "Gök Adaları", "boss": "Fırtına Ankası", "pack": "Rüzgâr cini", "text": "Bulutların üstünde, köprülerle bağlı altı ada. Rüzgâr Kapısı seni adadan adaya fırlatır, indiğin yer sarsılır.",
		"rocks": 5, "stone": Color(0.66, 0.68, 0.74), "low": Color(0.3, 0.42, 0.32), "high": Color(0.42, 0.56, 0.4), "growth": Color(0.5, 0.64, 0.42),
		"sun": Color(1.0, 0.95, 0.85), "sky": Color(0.55, 0.72, 0.95), "glow": Color(0.55, 0.9, 1.0), "tint": Color(0.95, 1.05, 1.12)},
	{"name": "Batık Liman", "boss": "Derinlik Anası", "pack": "Yengeç", "text": "Denizin yuttuğu bir liman. Deniz Feneri'ni yak, ışığı döndükçe sürüyü kavursun.",
		"rocks": 6, "stone": Color(0.4, 0.46, 0.48), "low": Color(0.2, 0.25, 0.27), "high": Color(0.32, 0.38, 0.38), "growth": Color(0.16, 0.34, 0.33),
		"sun": Color(0.9, 0.92, 1.0), "sky": Color(0.4, 0.58, 0.68), "glow": Color(0.3, 0.95, 0.85), "tint": Color(0.82, 1.05, 1.08)},
	{"name": "Mantar Ormanı", "boss": "Köklerin Kraliçesi", "pack": "Kök cini", "text": "Patikalarla bağlı yedi açıklık. Peri Halkası'nda dur, bütün sürü dans etmeye başlasın.",
		"rocks": 5, "stone": Color(0.42, 0.34, 0.3), "low": Color(0.12, 0.2, 0.16), "high": Color(0.2, 0.3, 0.2), "growth": Color(0.24, 0.36, 0.2),
		"sun": Color(0.85, 0.95, 0.85), "sky": Color(0.4, 0.5, 0.75), "glow": Color(0.6, 0.45, 1.0), "tint": Color(0.9, 1.05, 0.85)},
	{"name": "Çark Kalesi", "boss": "Çarkların Efendisi", "pack": "Kurmalı asker", "text": "Uçurumun üstünde dönen dev bir saat. Kolu çevir, yelkovan dönüp önüne geleni biçsin.",
		"rocks": 6, "stone": Color(0.46, 0.36, 0.24), "low": Color(0.2, 0.17, 0.15), "high": Color(0.32, 0.26, 0.2), "growth": Color(0.4, 0.28, 0.14),
		"sun": Color(1.0, 0.86, 0.66), "sky": Color(0.6, 0.55, 0.5), "glow": Color(1.0, 0.72, 0.25), "tint": Color(1.1, 0.98, 0.82)},
	{"name": "Kızıl Katedral", "boss": "Kan Kontesi", "pack": "Hortlak", "text": "Ayın altında terk edilmiş bir katedral. Büyük Çan'ı çal, sesi sürüyü sersemletsin.",
		"rocks": 5, "stone": Color(0.36, 0.3, 0.36), "low": Color(0.16, 0.13, 0.18), "high": Color(0.26, 0.21, 0.27), "growth": Color(0.3, 0.08, 0.14),
		"sun": Color(0.78, 0.78, 1.0), "sky": Color(0.42, 0.34, 0.55), "glow": Color(0.95, 0.85, 0.5), "tint": Color(1.02, 0.86, 0.96)}]

## The ground of each map. Players never leave it on foot; the horde comes from beyond it and does not care.
const SHAPES: Array[Array] = [
	[[DISC, 0, 0, 37.5], [DISC, 0, -35, 13.5], [DISC, 0, 35, 13.5], [DISC, -35, 0, 13.5], [DISC, 35, 0, 13.5]],
	[[DISC, 0, 0, 28], [DISC, -34, 1, 15.5], [DISC, 33.5, 1, 15.5], [DISC, 0, 33.5, 15], [DISC, 0, -33, 15], [DISC, 22, -21, 13], [DISC, -24, 19, 13.5], [DISC, 23, 22, 11.5],
		[DISC, -20, -22, 11], [DISC, -35, -14, 8], [DISC, 38, 17, 7], [DISC, 15, -38, 9], [DISC, -15, 39, 8]],
	[[POLY, [50, 0, 27, -46.5, -27, -46.5, -50, 0, -27, 46.5, 27, 46.5]], [BAR | HOLE, -29, -23, -22, -31, 3.6], [BAR | HOLE, 29, -23, 22, -31, 3.6], [BAR | HOLE, -29, 23, -22, 31, 3.6], [BAR | HOLE, 29, 23, 22, 31, 3.6]],
	[[POLY, [14.6, -48, 23.3, -23.3, 48, -14.6, 48, 14.6, 23.3, 23.3, 14.6, 48, -14.6, 48, -23.3, 23.3, -48, 14.6, -48, -14.6, -23.3, -23.3, -14.6, -48]]],
	[[DISC, 0, 2, 21.5], [DISC, 0, -35, 13.5], [DISC, 37, -9, 13], [DISC, 25.5, 33, 13.5], [DISC, -25.5, 33, 13.5], [DISC, -37, -9, 13],
		[BAR, 0, 0, 0, -35, 4.6], [BAR, 0, 0, 37, -9, 4.6], [BAR, 0, 0, 25.5, 33, 4.6], [BAR, 0, 0, -25.5, 33, 4.6], [BAR, 0, 0, -37, -9, 4.6],
		[BAR, 0, -35, 37, -9, 3.9], [BAR, 37, -9, 25.5, 33, 3.9], [BAR, 25.5, 33, -25.5, 33, 3.9], [BAR, -25.5, 33, -37, -9, 3.9], [BAR, -37, -9, 0, -35, 3.9]],
	[[DISC, 0, 4, 45], [DISC | HOLE, 0, -31, 27], [BAR, 0, -6, 0, -34, 4.8], [DISC, 0, -36, 10], [BAR, -31, -25, 0, -36, 4.2], [BAR, 31, -25, 0, -36, 4.2]],
	[[DISC, 0, 0, 18], [DISC, 0, -34.5, 13], [DISC, 30, -17.3, 13], [DISC, 30, 17.3, 13], [DISC, 0, 34.5, 13], [DISC, -30, 17.3, 13], [DISC, -30, -17.3, 13],
		[BAR, 0, 0, 0, -34.5, 5], [BAR, 0, 0, 30, -17.3, 5], [BAR, 0, 0, 30, 17.3, 5], [BAR, 0, 0, 0, 34.5, 5], [BAR, 0, 0, -30, 17.3, 5], [BAR, 0, 0, -30, -17.3, 5],
		[BAR, 0, -34.5, 30, -17.3, 5], [BAR, 30, -17.3, 30, 17.3, 5], [BAR, 30, 17.3, 0, 34.5, 5], [BAR, 0, 34.5, -30, 17.3, 5], [BAR, -30, 17.3, -30, -17.3, 5], [BAR, -30, -17.3, 0, -34.5, 5]],
	[[DISC, 0, 0, 42], [BAR, 0, -38, 0, -44, 5.2], [BAR, 22.3, -30.7, 25.9, -35.6, 5.2], [BAR, 36.1, -11.7, 41.8, -13.6, 5.2], [BAR, 36.1, 11.7, 41.8, 13.6, 5.2], [BAR, 22.3, 30.7, 25.9, 35.6, 5.2],
		[BAR, 0, 38, 0, 44, 5.2], [BAR, -22.3, 30.7, -25.9, 35.6, 5.2], [BAR, -36.1, 11.7, -41.8, 13.6, 5.2], [BAR, -36.1, -11.7, -41.8, -13.6, 5.2], [BAR, -22.3, -30.7, -25.9, -35.6, 5.2],
		[DISC | HOLE, 0, 0, 11], [BAR, 0, -14, 0, 14, 4], [DISC | HOLE, 22, 22, 4.5], [DISC | HOLE, -22, 22, 4.5], [DISC | HOLE, 22, -22, 4.5], [DISC | HOLE, -22, -22, 4.5]],
	[[BOX, 0, 2, 14, 46], [BOX, 0, -10, 47, 13], [DISC, 0, -36, 15], [BOX, 32, 30, 14, 14], [BOX, -32, 30, 14, 14], [BAR, 10, 23, 24, 23, 4.8], [BAR, 10, 38, 24, 38, 4.4], [BAR, -10, 23, -24, 23, 4.8],
		[BAR, -10, 38, -24, 38, 4.4], [BAR, 33, -4, 33, 24, 5], [BAR, -33, -4, -33, 24, 5]]]

## Where the kings are fought: round places of their own around the middle, nothing else on them.
const THRONES: Array[Array] = [
	[[DISC, 0, 0, 24.5]],
	[[DISC, 0, 0, 23], [DISC, 9, 7, 16], [DISC, -10, 5, 15.5], [DISC, 2, -10, 15]],
	[[POLY, [27, 0, 13.5, -23.4, -13.5, -23.4, -27, 0, -13.5, 23.4, 13.5, 23.4]]],
	[[DISC, 0, 0, 24.5]],
	[[DISC, 0, 0, 23.5], [DISC, 0, -19, 6.5], [DISC, 18, -6, 6.5], [DISC, 11, 15.4, 6.5], [DISC, -11, 15.4, 6.5], [DISC, -18, -6, 6.5]],
	[[BOX, 0, 2, 22, 19], [DISC, 0, 0, 22.5]],
	[[DISC, 0, 0, 24]],
	[[DISC, 0, 0, 22.5], [BAR, 0, 0, 25, 0, 3.2], [BAR, 0, 0, -25, 0, 3.2], [BAR, 0, 0, 0, 25, 3.2], [BAR, 0, 0, 0, -25, 3.2], [BAR, 0, 0, 17.7, 17.7, 3.2], [BAR, 0, 0, -17.7, 17.7, 3.2], [BAR, 0, 0, 17.7, -17.7, 3.2], [BAR, 0, 0, -17.7, -17.7, 3.2]],
	[[POLY, [10.5, -25, 25, -10.5, 25, 10.5, 10.5, 25, -10.5, 25, -25, 10.5, -25, -10.5, -10.5, -25]]]]

## Where everybody starts, and the healing wells.
const HOMES: Array[Vector2] = [Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 3), Vector2(0, 14), Vector2(0, 0), Vector2(0, 17), Vector2(0, 8)]
const WELLS: Array[Array] = [
	[Vector2(-23, -21), Vector2(23, -20), Vector2(-21, 22), Vector2(22, 22)],
	[Vector2(-19, -21), Vector2(23, -21), Vector2(-24, 19), Vector2(22, 21)],
	[Vector2(-37, -10), Vector2(36, -12), Vector2(-36, 12), Vector2(37, 10)],
	[Vector2(-18, -17), Vector2(18, -18), Vector2(-17, 18), Vector2(18, 17)],
	[Vector2(38, -9), Vector2(-38, -9), Vector2(0, 19)],
	[Vector2(-35, -10), Vector2(35, -10), Vector2(-19, 33), Vector2(19, 33)],
	[Vector2(0, 35), Vector2(30, -17), Vector2(-30, -17)],
	[Vector2(-30, -16), Vector2(30, -16), Vector2(-30, 16), Vector2(30, 16)],
	[Vector2(-33, 30), Vector2(0, 40), Vector2(0, -19)]]


## Health of common enemies and giants there: each place asks for a little more than the last.
const TOUGH: Array[float] = [1.0, 1.07, 1.14, 1.22, 1.1, 1.12, 1.16, 1.2, 1.24]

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
		{"model": "site_keep_3", "name": "Yıkık Kapı", "at": Vector2(0, 34), "stones": [Vector3(-5, 0, 1.7), Vector3(5, 0, 1.5), Vector3(-8.6, 2.2, 0.5), Vector3(8.6, 2.2, 0.5)]}],
	[{"model": "site_isles_0", "name": "Rüzgâr Tapınağı", "at": Vector2(0, -38), "stones": [Vector3(-5.4, -2.4, 0.8), Vector3(5.4, -2.4, 0.8), Vector3(-5.4, 3.2, 0.8), Vector3(5.4, 3.2, 0.8), Vector3(0, -4.6, 1.5)]},
		{"model": "site_isles_1", "name": "Kaptansız Gemi", "at": Vector2(28, 36), "stones": [Vector3(-3.5, 0, 1.2), Vector3(0, 0, 1.3), Vector3(3.4, 0, 1.1)]},
		{"model": "site_isles_2", "name": "Yıldız Gözlemevi", "at": Vector2(-28, 36), "stones": [Vector3(0, 0, 2.4), Vector3(-5.2, 1.0, 0.6), Vector3(5.2, 1.0, 0.6)]}],
	[{"model": "site_harbour_0", "name": "Deniz Feneri", "at": Vector2(0, -39), "stones": [Vector3(0, 0, 2.3)]},
		{"model": "site_harbour_1", "name": "Batık Kalyon", "at": Vector2(-32, 12), "stones": [Vector3(0, -5.6, 1.25), Vector3(0, -2.0, 1.4), Vector3(0, 1.7, 1.35), Vector3(0, 5.0, 1.0)]},
		{"model": "site_harbour_2", "name": "Balıkçı Çarşısı", "at": Vector2(32, 12), "stones": [Vector3(-4.4, -3.0, 1.6), Vector3(4.2, -2.6, 1.6), Vector3(-3.6, 3.6, 1.3), Vector3(4.6, 3.8, 0.8)]},
		{"model": "site_harbour_3", "name": "Çapa Meydanı", "at": Vector2(0, 35), "stones": [Vector3(0, 0, 1.8), Vector3(-5.6, 2.2, 0.7), Vector3(5.6, 2.2, 0.7)]}],
	[{"model": "site_wood_0", "name": "Ulu Ağaç", "at": Vector2(0, -36), "stones": [Vector3(0, -1.5, 3.0), Vector3(-5.4, 2.8, 0.6), Vector3(5.4, 2.8, 0.6)]},
		{"model": "site_wood_1", "name": "Mantar Bahçesi", "at": Vector2(31, 17.5), "stones": [Vector3(-3.6, -3.2, 1.1), Vector3(3.8, -2.2, 1.4), Vector3(0.2, 3.9, 1.2)]},
		{"model": "site_wood_2", "name": "Cadı Kulübesi", "at": Vector2(-31, 17.5), "stones": [Vector3(0, -1.6, 2.6), Vector3(5.2, 1.6, 0.8), Vector3(-4.6, 3.2, 0.6)]}],
	[{"model": "site_gears_0", "name": "Kurma Kulesi", "at": Vector2(0, -31), "stones": [Vector3(0, -2.0, 2.4), Vector3(-5.2, 1.6, 0.8), Vector3(5.2, 1.6, 0.8)]},
		{"model": "site_gears_1", "name": "Buhar Kazanları", "at": Vector2(32, 0), "stones": [Vector3(-0.6, -4.2, 1.6), Vector3(0.6, 0.6, 1.6), Vector3(-0.4, 5.2, 1.3)]},
		{"model": "site_gears_2", "name": "Paslı Devler", "at": Vector2(-32, 0), "stones": [Vector3(0, -3.6, 1.5), Vector3(-1.6, 3.4, 1.7), Vector3(4.2, 1.2, 0.8)]},
		{"model": "site_gears_3", "name": "Sarkaç Avlusu", "at": Vector2(0, 32), "stones": [Vector3(-4.6, 0, 0.9), Vector3(4.6, 0, 0.9), Vector3(0, 5.2, 0.9)]}],
	[{"model": "site_cathedral_0", "name": "Kan Sunağı", "at": Vector2(0, -38), "stones": [Vector3(0, -3.4, 2.2), Vector3(-6.0, 1.2, 0.8), Vector3(6.0, 1.2, 0.8)]},
		{"model": "site_cathedral_1", "name": "Sessiz Org", "at": Vector2(-36, -10), "stones": [Vector3(-2.2, -4.8, 1.6), Vector3(2.2, -4.8, 1.6), Vector3(3.6, 3.6, 0.7), Vector3(-3.6, 3.6, 0.7)]},
		{"model": "site_cathedral_2", "name": "Aynalı Şapel", "at": Vector2(36, -10), "stones": [Vector3(-4.6, -3.4, 0.8), Vector3(4.6, -3.4, 0.8), Vector3(0, -5.0, 1.3), Vector3(-4.6, 4.2, 0.8), Vector3(4.6, 4.2, 0.8)]},
		{"model": "site_cathedral_3", "name": "Kızıl Gül Avlusu", "at": Vector2(33, 30), "stones": [Vector3(0, 0, 1.3), Vector3(-5.4, -5.4, 0.9), Vector3(5.4, -5.4, 0.9), Vector3(-5.4, 5.4, 0.9), Vector3(5.4, 5.4, 0.9)]}]]
const SITE_WIDE := 7.5          ## no other rock closer to its middle than this and a gap


## The first four open one after another, each with the fall of the king before it; the five added in 0.19.0 are open to everybody.
## `furthest` is how far somebody has come (Progress.maps).
static func open(map: int, furthest: int) -> bool:
	return map <= furthest or map > KEEP


static func clean(map: int) -> int:
	return clampi(map, 0, LIST.size() - 1)
