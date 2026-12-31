class_name Maps
extends RefCounted
## The four places a run can happen in. Each has its own great structure and its own king.

enum { COURT, DESERT, VAULT, KEEP }

const LIST: Array[Dictionary] = [
	{"name": "Kadim Avlu", "boss": "Kemik Kral", "text": "Yıkık bir sarayın avlusu. Ortadaki Ulu Çeşme'nin başında dur, dolunca herkes iyileşir.",
		"rocks": 14, "stone": Color(0.36, 0.38, 0.46), "low": Color(0.17, 0.19, 0.24), "high": Color(0.24, 0.26, 0.31), "growth": Color(0.13, 0.23, 0.16),
		"sun": Color(1.0, 0.93, 0.82), "sky": Color(0.45, 0.55, 0.8), "glow": Color(0.3, 0.7, 1.0), "tint": Color(1, 1, 1)},
	{"name": "Kızıl Çöl", "boss": "Kum Devi", "text": "Kum altında kalmış bir şehir. Barut fıçısını Mancınık'a taşı, sürünün üstüne kaya yağdırsın.",
		"rocks": 17, "stone": Color(0.62, 0.44, 0.28), "low": Color(0.42, 0.28, 0.17), "high": Color(0.55, 0.38, 0.23), "growth": Color(0.34, 0.2, 0.12),
		"sun": Color(1.0, 0.82, 0.6), "sky": Color(0.75, 0.6, 0.5), "glow": Color(1.0, 0.6, 0.2), "tint": Color(1.15, 0.95, 0.72)},
	{"name": "Buz Mahzeni", "boss": "Karakış Lichi", "text": "Yer altında donmuş bir mezar. İki Buz Rünü'nden birinde dur, çevredeki bütün sürü donsun.",
		"rocks": 18, "stone": Color(0.42, 0.55, 0.68), "low": Color(0.12, 0.18, 0.27), "high": Color(0.2, 0.29, 0.4), "growth": Color(0.3, 0.45, 0.58),
		"sun": Color(0.7, 0.85, 1.0), "sky": Color(0.35, 0.5, 0.85), "glow": Color(0.5, 0.9, 1.0), "tint": Color(0.78, 0.95, 1.25)},
	{"name": "Kül Kalesi", "boss": "Ejder Lordu", "text": "Lav denizinin kıyısındaki son kale. Ejder Lordu yaralanınca lav yükselir, kıyıdan kaç!",
		"rocks": 16, "stone": Color(0.26, 0.21, 0.22), "low": Color(0.12, 0.09, 0.1), "high": Color(0.19, 0.14, 0.14), "growth": Color(0.4, 0.1, 0.03),
		"sun": Color(1.0, 0.68, 0.5), "sky": Color(0.65, 0.35, 0.35), "glow": Color(1.0, 0.3, 0.08), "tint": Color(1.25, 0.78, 0.7)}]


## Health of common enemies and giants there: each place asks for a little more than the last.
const TOUGH: Array[float] = [1.0, 1.07, 1.14, 1.22]


static func clean(map: int) -> int:
	return clampi(map, 0, LIST.size() - 1)
