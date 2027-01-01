class_name PlacesPage
extends RefCounted
## Choosing where to go: the whole land with its four places, how hard it should be, and what the commander knows about it.

## Where each place lies on the painted map, 0 to 1.
const SPOTS: Array[Vector2] = [Vector2(0.273, 0.7), Vector2(0.79, 0.665), Vector2(0.248, 0.235), Vector2(0.77, 0.21)]
const KNOWN: Array[String] = ["Burası bir zamanlar kralların bahçesiydi. Şimdi Kemik Kral'ın askerleri dolaşıyor. Çeşmeye yakın dur, seni ayakta tutar.",
		"Kumun altında koca bir şehir yatıyor, bir de onu yutan dev. Barut fıçısını görürsen Mancınık'a taşı, gerisini o halleder.",
		"Güneş görmeyen bir mezar. Soğuk seni yavaşlatmaz ama onları durdurur: Buz Rünlerini uyandırmayı unutma.",
		"Son kale, son kral. Ejder yaralanınca lav yükselir. O an geldiğinde batıya koş, arkana bakma."]


static func draw(s: RoomScreen, main: Rect2) -> void:
	var world := Look.art("world")
	var tall := main.size.x * world.get_height() / world.get_width()
	var land := Rect2(0, 100.0 + (main.size.y - 330.0 - tall) * 0.5, main.size.x, tall)
	s.draw_texture_rect(world, land, false)
	var top := maxf(land.position.y, 0.0)
	s.draw_rect(Rect2(0, 0, main.size.x, top), Stage.NIGHT)
	s.shade_down(Rect2(0, top, main.size.x, 170), Stage.NIGHT, Color(Stage.NIGHT, 0.0))
	s.shade(Rect2(0, 78, 640, 132), Color(Stage.NIGHT, 0.9), Color(Stage.NIGHT, 0.0))
	s.shade_down(Rect2(0, main.end.y - 400, main.size.x, 230), Color(Stage.NIGHT, 0.0), Color(Stage.NIGHT, 0.97))
	s.draw_rect(Rect2(0, main.end.y - 170, main.size.x, 170), Color(Stage.NIGHT, 0.97))
	s.say(Vector2(36, 66), "Harita seç", 40, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.round_button(&"close", Vector2(main.end.x - 46, 50), 22, s.go.bind(RoomScreen.Page.LOBBY))
	_levels(s)
	_commander(s, Rect2(main.get_center().x - 250, 96, 500, 250))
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


static func _commander(s: RoomScreen, r: Rect2) -> void:
	var info := Maps.LIST[s.map]
	var tall := s.tell(r.position + Vector2(118, 74), r.size.x - 140, KNOWN[s.map], 20, Color(1, 1, 1, 0.0))
	var sights := "Görülecek yerler: %s" % ", ".join(Maps.SITES[s.map].map(func(site: Dictionary) -> String: return site["name"]))
	var more := s.tell(r.position + Vector2(118, 74), r.size.x - 140, sights, 18, Color(1, 1, 1, 0.0))
	var box := Rect2(r.position + Vector2(96, 0), Vector2(r.size.x - 96, tall + more + 126))
	s.draw_polygon(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), Vector2(box.end.x, box.end.y - 20), Vector2(box.end.x - 20, box.end.y), Vector2(box.position.x + 24, box.end.y), Vector2(box.position.x, box.end.y + 22)]),
			PackedColorArray([Color(0.05, 0.1, 0.2, 0.95), Color(0.04, 0.2, 0.24, 0.95), Color(0.04, 0.2, 0.24, 0.95), Color(0.04, 0.2, 0.24, 0.95), Color(0.05, 0.1, 0.2, 0.95), Color(0.05, 0.1, 0.2, 0.95)]))
	Look.face(s, Hero.WARRIOR, Rect2(r.position, Vector2(92, 92)))
	s.draw_rect(Rect2(r.position, Vector2(92, 92)), Color(0.45, 0.7, 1.0), false, 2.0)
	s.say(box.position + Vector2(22, 36), "Komutan Aybars", 21, Color(0.6, 0.8, 1.0), HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.tell(box.position + Vector2(22, 72), r.size.x - 140, KNOWN[s.map], 20, Look.TEXT)
	s.tell(box.position + Vector2(22, 84 + tall), r.size.x - 140, sights, 18, Look.DIM)
	s.say(Vector2(box.position.x + 22, box.end.y - 18), "10:00'da %s" % info["boss"], 19, Look.RED)


static func _mark(s: RoomScreen, land: Rect2, i: int) -> void:
	var at := land.position + SPOTS[i] * land.size
	var may := i <= s.maps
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
	var wide := (main.size.x - 72.0 - 3 * 18.0) / 4.0
	for i in Maps.LIST.size():
		var info := Maps.LIST[i]
		var may := i <= s.maps
		var here := i == s.map
		var tall := 226.0 if here else 170.0
		var r := Rect2(36 + i * (wide + 18.0), main.end.y - 32 - tall, wide, tall)
		var id := StringName("map%d" % i)
		var lit := s.area(id, r, (func() -> void:
			if here:
				s.go(RoomScreen.Page.LOBBY)
			else:
				s.map_asked.emit(i)) if may else Callable())
		s.picture(Look.art("map%d" % i), r, Vector2(0.5, 0.5), Color.WHITE.darkened(0.08 - 0.08 * lit) if may else Color(0.22, 0.24, 0.3))
		s.shade_down(Rect2(r.position + Vector2(0, r.size.y - 84), Vector2(r.size.x, 84)), Color(Stage.NIGHT, 0.0), Color(Stage.NIGHT, 0.95))
		s.draw_rect(r, Look.GOLD if here else Stage.LINE.lerp(Look.GOLD, lit), false, 3.0 if here else 1.5)
		s.say(Vector2(r.position.x + 16, r.end.y - 18), info["name"], 23, Look.TEXT if may else Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
		if not may:
			s.draw_texture_rect(Look.icon("locked"), Rect2(r.get_center() - Vector2(22, 34), Vector2(44, 44)), false, Look.GOLD.darkened(0.2))
			s.say(Vector2(r.get_center().x, r.get_center().y + 34), "Önce %s'%s devir" % [Maps.LIST[i - 1]["boss"], ["ı", "ni", "ni", "nu"][i - 1]], 18, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
