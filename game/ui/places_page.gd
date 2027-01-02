class_name PlacesPage
extends RefCounted
## Choosing where to go: the whole land with its nine places, how hard it should be, and what the commander knows about it.

## Where each place lies on the painted map, 0 to 1.
const SPOTS: Array[Vector2] = [Vector2(0.223, 0.745), Vector2(0.798, 0.75), Vector2(0.235, 0.2), Vector2(0.79, 0.19), Vector2(0.512, 0.17),
		Vector2(0.5, 0.83), Vector2(0.212, 0.47), Vector2(0.5, 0.49), Vector2(0.803, 0.46)]
const KNOWN: Array[String] = ["Burası bir zamanlar kralların bahçesiydi. Şimdi Kemik Kral'ın askerleri dolaşıyor. Çeşmeye yakın dur, seni ayakta tutar.",
		"Kumun altında koca bir şehir yatıyor, bir de onu yutan dev. Barut fıçısını görürsen Mancınık'a taşı, gerisini o halleder.",
		"Güneş görmeyen bir mezar. Soğuk seni yavaşlatmaz ama onları durdurur: Buz Rünlerini uyandırmayı unutma.",
		"Son kale, son kral. Ejder Lordu alanı ateşle daraltır. O an geldiğinde ortada kal, arkana bakma.",
		"Aşağısı görünmüyor, sakın bakma. Sürü bulutların içinden tırmanır, kenarda oyalanma. Rüzgâr Kapısı'nın üstünde durursan seni adanın öbür ucuna uçurur.",
		"Deniz bir gecede yükseldi, inmedi. Feneri yakan olursa ışığı hâlâ dönüyor. Derindeki şey ışıktan hoşlanmaz.",
		"Ağaçlar yer değiştirir, mantarlar fısıldar. Peri Halkası'nda durursan sürü dansa kalkar. Gülme, çok işe yarıyor.",
		"Bu saati kimin kurduğunu kimse bilmiyor. Kollardan birini çevirirsen yelkovan döner. Yerini iyi seç, yelkovan dost tanır ama sen yine de çekil.",
		"Ay burada hiç batmaz. Kontes misafir sever, misafirleri pek dönmez. Büyük Çan'ı çal, hortlaklar sersemler."]
const SIDE := 430.0                ## the column on the left: how hard, and the commander


static func draw(s: RoomScreen, main: Rect2) -> void:
	var world := Look.art("world")
	var wide := main.size.x - SIDE * 0.5
	var land := Rect2(main.end.x - wide, 0, wide, wide * world.get_height() / world.get_width())
	land.position.y = (main.end.y - 180.0 - land.size.y) * 0.5
	s.draw_rect(Rect2(Vector2.ZERO, main.end), Stage.NIGHT)
	s.draw_texture_rect(world, land, false)
	s.shade(Rect2(land.position.x - 1, 0, 240, main.end.y), Stage.NIGHT, Color(Stage.NIGHT, 0.0))
	s.shade_down(Rect2(0, land.position.y - 1, main.size.x, 90), Stage.NIGHT, Color(Stage.NIGHT, 0.0))
	s.shade_down(Rect2(0, land.end.y - 109, main.size.x, 110), Color(Stage.NIGHT, 0.0), Stage.NIGHT)
	s.say(Vector2(36, 66), "Harita seç", 40, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.round_button(&"close", Vector2(main.end.x - 46, 50), 22, s.go.bind(RoomScreen.Page.LOBBY))
	_levels(s)
	_commander(s, Vector2(36, 238))
	for i in Maps.LIST.size():
		_mark(s, land, i)
	_places(s, main)


## One, two or three skulls.
static func _levels(s: RoomScreen) -> void:
	for i in Difficulty.NAMES.size():
		var r := Rect2(36 + i * 128.0, 92, 118, 46)
		var may := i <= s.opened
		var lit := s.area(StringName("level%d" % i), r, s.level_asked.emit.bind(i) if may else Callable())
		s.plate(r, lit, i == s.level, Color(0.02, 0.035, 0.05, 0.9))
		for n in i + 1:
			s.draw_texture_rect(Look.icon("kills" if may else "locked"), Rect2(r.get_center() + Vector2((n - i * 0.5) * 28.0 - 13, -13), Vector2(26, 26)), false, Look.GOLD if i == s.level else (Look.TEXT if may else Color(0.4, 0.42, 0.45)))
	s.say(Vector2(38, 170), "Zorluk: %s" % Difficulty.NAMES[s.level], 21, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.say(Vector2(38, 196), Difficulty.TEXTS[s.level] if s.opened >= 2 else "%s. Sonraki zorluk zaferle açılır" % Difficulty.TEXTS[s.level], 18, Look.TEXT.darkened(0.12))


static func _commander(s: RoomScreen, at: Vector2) -> void:
	var info := Maps.LIST[s.map]
	var wide := SIDE - 56.0
	var inner := wide - 44.0
	var sights := "Görülecek yerler: %s" % ", ".join(Maps.SITES[s.map].map(func(site: Dictionary) -> String: return site["name"]))
	var clear := Color(1, 1, 1, 0.0)
	var words := s.tell(at, inner, KNOWN[s.map], 20, clear)
	var more := s.tell(at, inner, sights, 18, clear)
	var box := Rect2(at, Vector2(wide, 156 + words + more + 54))
	s.draw_polygon(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), Vector2(box.end.x, box.end.y - 20), Vector2(box.end.x - 20, box.end.y), Vector2(box.position.x, box.end.y)]),
			PackedColorArray([Color(0.05, 0.1, 0.2, 0.95), Color(0.04, 0.2, 0.24, 0.95), Color(0.04, 0.2, 0.24, 0.95), Color(0.04, 0.2, 0.24, 0.95), Color(0.05, 0.1, 0.2, 0.95)]))
	s.say(at + Vector2(22, 44), info["name"], 30, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	var face := Rect2(at + Vector2(22, 64), Vector2(64, 64))
	Look.face(s, Hero.WARRIOR, face)
	s.draw_rect(face, Color(0.45, 0.7, 1.0), false, 2.0)
	s.say(at + Vector2(102, 104), "Komutan Aybars", 21, Color(0.6, 0.8, 1.0), HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.tell(at + Vector2(22, 158), inner, KNOWN[s.map], 20, Look.TEXT)
	s.tell(at + Vector2(22, 170 + words), inner, sights, 18, Look.DIM)
	s.say(Vector2(at.x + 22, box.end.y - 18), "10:00'da %s" % info["boss"], 20, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())


static func _mark(s: RoomScreen, land: Rect2, i: int) -> void:
	var at := land.position + SPOTS[i] * land.size
	var may := Maps.open(i, s.maps)
	var here := i == s.map
	var tone: Color = Maps.LIST[i]["glow"]
	var lit := s.area(StringName("spot%d" % i), Rect2(at - Vector2(70, 60), Vector2(140, 120)), s.map_asked.emit.bind(i) if may else Callable())
	var beat := 0.5 + 0.5 * sin(s.clock * 3.0)
	if may:
		for n in 3:
			s.draw_arc(at, 40.0 + n * 9.0 + (6.0 * beat if here else 0.0), 0, TAU, 48, Color(tone, (0.55 if here else 0.2 + 0.4 * lit) / (n + 1)), 4.0, true)
	s.draw_circle(at, 33, Color(0.01, 0.02, 0.03, 0.9))
	s.draw_arc(at, 33, 0, TAU, 48, Look.GOLD if here else (tone if may else Color(0.35, 0.36, 0.4)), 3.0, true)
	s.draw_texture_rect(Look.icon("map%d" % i if may else "locked"), Rect2(at - Vector2(21, 21), Vector2(42, 42)), false, tone.lightened(0.2) if may else Color(0.5, 0.5, 0.54))
	Look.words(s, at + Vector2(0, 62), Maps.LIST[i]["name"], 20, Look.GOLD if here else (Look.TEXT if may else Color(0.8, 0.81, 0.86)), HORIZONTAL_ALIGNMENT_CENTER, Look.bold(), 8)


static func _places(s: RoomScreen, main: Rect2) -> void:
	var wide := (main.size.x - 72.0 - 8 * 12.0) / 9.0
	for i in Maps.LIST.size():
		var info := Maps.LIST[i]
		var may := Maps.open(i, s.maps)
		var here := i == s.map
		var tall := 152.0 if here else 124.0
		var r := Rect2(36 + i * (wide + 12.0), main.end.y - 26 - tall, wide, tall)
		var id := StringName("map%d" % i)
		var lit := s.area(id, r, (func() -> void:
			if here:
				s.go(RoomScreen.Page.LOBBY)
			else:
				s.map_asked.emit(i)) if may else Callable())
		s.picture(Look.art("map%d" % i), r, Vector2(0.5, 0.5), Color.WHITE.darkened(0.08 - 0.08 * lit) if may else Color(0.22, 0.24, 0.3))
		s.shade_down(Rect2(r.position + Vector2(0, r.size.y - 64), Vector2(r.size.x, 64)), Color(Stage.NIGHT, 0.0), Color(Stage.NIGHT, 0.95))
		s.draw_rect(r, Look.GOLD if here else Stage.LINE.lerp(Look.GOLD, lit), false, 3.0 if here else 1.5)
		s.say_in(r.size.x - 16, Vector2(r.get_center().x, r.end.y - 14), info["name"], 19, Look.TEXT if may else Look.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
		if not may:
			s.draw_texture_rect(Look.icon("locked"), Rect2(r.get_center() - Vector2(16, 48), Vector2(32, 32)), false, Look.GOLD.darkened(0.2))
			s.say_in(r.size.x - 14, Vector2(r.get_center().x, r.get_center().y + 10), "Önce %s'%s devir" % [Maps.LIST[i - 1]["boss"], ["ı", "ni", "ni"][i - 1]], 17, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
