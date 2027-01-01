class_name PastPage
extends RefCounted
## The runs played on this computer, the last one on top; a click opens its results again.

const TABS: Array[String] = ["Hepsi", "Zaferler", "Birlikte"]
const ROW := 98.0
const FROM := 196.0                 ## where the list begins


static func list(tab: int) -> Array[Dictionary]:
	return Progress.past.filter(func(run: Dictionary) -> bool:
		match tab:
			1: return run.get("end", "") == "won"
			2: return run["players"].size() > 1
		return true)


static func draw(s: RoomScreen, main: Rect2) -> void:
	s.picture(Look.art("world"), main, Vector2(0.5, 0.5), Color(0.3, 0.32, 0.38), 1.1)
	s.draw_rect(main, Color(Stage.NIGHT, 0.72))
	s.say(Vector2(38, 70), "Geçmiş", 42, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.round_button(&"close", Vector2(main.end.x - 54, 54), 21, s.go.bind(RoomScreen.Page.LOBBY))
	var won := list(1).size()
	s.say(Vector2(40, 104), "%d tur   ·   %d zafer   ·   Bu bilgisayardaki son %d tur saklanır" % [Progress.past.size(), won, Past.KEPT], 20, Look.DIM)
	for i in TABS.size():
		var t := Rect2(38 + i * 142.0, 124, 134, 42)
		var lit := s.area(StringName("past_tab%d" % i), t, func() -> void:
			s.past_tab = i
			s.scroll = 0)
		s.say(t.get_center() + Vector2(0, 8), TABS[i], 22, Look.GOLD if s.past_tab == i else Look.DIM.lerp(Look.TEXT, lit), HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
		if s.past_tab == i:
			s.draw_rect(Rect2(t.position.x, t.end.y - 2, t.size.x, 3), Look.GOLD)
	var end := main.end.x - 38.0
	for head: Array in [[472.0, "Süre"], [372.0, "Hasarın"], [264.0, "Öldürme"]]:
		s.say(Vector2(end - head[0], 186), head[1], 18, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var all := list(s.past_tab)
	var fit := int((main.size.y - FROM - 30.0) / ROW)
	s.scroll = clampi(s.scroll, 0, maxi(all.size() - fit, 0))
	for n in mini(fit, all.size()):
		_row(s, all[n + s.scroll], n + s.scroll, Rect2(38, FROM + n * ROW, main.size.x - 76 - (20 if all.size() > fit else 0), ROW - 8))
	if all.is_empty():
		s.say(Vector2(main.get_center().x, main.get_center().y - 20), "Henüz kayıtlı tur yok" if Progress.past.is_empty() else "Burada gösterilecek tur yok", 30, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
		if Progress.past.is_empty():
			s.say(Vector2(main.get_center().x, main.get_center().y + 20), "Bundan sonra oynadığın her tur burada durur.", 21, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	if all.size() > fit:
		var track := Rect2(end - 6, FROM, 6, fit * ROW - 8)
		s.draw_rect(track, Color(1, 1, 1, 0.06))
		s.draw_rect(Rect2(track.position + Vector2(0, track.size.y * s.scroll / all.size()), Vector2(6, track.size.y * fit / all.size())), Look.EDGE)


static func _row(s: RoomScreen, run: Dictionary, n: int, r: Rect2) -> void:
	var lit := s.area(StringName("past%d" % n), r, s.show_past.bind(run))
	var people: Array = run["players"]
	var mine: Dictionary = people[Past.slot(run)]
	var map := Maps.clean(int(run.get("map", 0)))
	var end: Array = Past.verdict(run)
	s.draw_rect(r, Color(0.015, 0.03, 0.045, 0.93).lerp(Color(0.07, 0.085, 0.09, 0.95), lit))
	s.picture(Look.art("map%d" % map), Rect2(r.position, Vector2(210, r.size.y)), Vector2(0.5, 0.5), Color(0.75, 0.75, 0.78).lerp(Color.WHITE, lit))
	s.shade(Rect2(r.position + Vector2(60, 0), Vector2(150, r.size.y)), Color(0.015, 0.03, 0.045, 0.0), Color(0.02, 0.035, 0.05, 1.0))
	s.draw_rect(Rect2(r.position, Vector2(5, r.size.y)), end[1])
	s.draw_rect(r, Stage.LINE.darkened(0.35).lerp(Look.GOLD, lit), false, 1.5)
	var x := r.position.x + 226.0
	s.say(Vector2(x, r.position.y + 42), end[0], 26, end[1], HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.say(Vector2(x, r.position.y + 70), "%s   ·   %s" % [Maps.LIST[map]["name"], Difficulty.NAMES[clampi(int(run.get("level", 0)), 0, Difficulty.NAMES.size() - 1)]], 19, Look.DIM)
	x += 250.0
	var room := minf((s.size.x - RoomScreen.SOCIAL - 38.0 - 520.0 - x) / Party.MAX_PLAYERS, 130.0)
	for i in people.size():
		var who: Dictionary = people[i]
		var me: bool = i == Past.slot(run)
		var mid := Vector2(x + room * (i + 0.5), r.position.y + 35)
		Look.round_face(s, Past.hero(who), mid, 24)
		s.draw_arc(mid, 25, 0, TAU, 40, Look.GOLD if me else HeroInfo.LIST[Past.hero(who)]["tone"], 2.5 if me else 1.5, true)
		s.say_in(room - 10, Vector2(mid.x, r.position.y + 80), str(who.get("name", "")), 16, Look.GOLD if me else Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	var right := s.size.x - RoomScreen.SOCIAL - 38.0
	for part: Array in [[472.0, Look.clock(float(run.get("time", 0.0)))], [372.0, Look.thousands(Past.dealt(mine))], [264.0, Look.thousands(float(mine.get("kills", 0)))]]:
		s.say(Vector2(right - part[0], r.position.y + 54), part[1], 24, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
	s.say(Vector2(right - 40, r.position.y + 42), Past.date_of(run), 20, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	s.say(Vector2(right - 40, r.position.y + 69), "Sonuçları aç", 18, Look.GOLD if lit > 0.5 else Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
