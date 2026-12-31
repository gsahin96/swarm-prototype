class_name DeedsPage
extends RefCounted
## Objectives in a drawer at the left: what to do, how far along, what it opens.

const TABS: Array[String] = ["Hepsi", "Silah", "Kahraman", "Zor"]
const ROW := 104.0


## What is left to do comes first, nearest to its end on top.
static func list(tab: int, hide_done: bool) -> Array[Dictionary]:
	var out := Progress.DEEDS.filter(func(d: Dictionary) -> bool:
		if hide_done and d["id"] in Progress.deeds:
			return false
		var prize := str(d.get("open", ""))
		match tab:
			1: return prize != "" and not prize.begins_with("hero")
			2: return prize.begins_with("hero")
			3: return "Zor" in str(d["text"]) or "Kâbus" in str(d["text"])
		return true)
	var worth := func(d: Dictionary) -> float: return -1.0 if d["id"] in Progress.deeds else Progress.share(d)
	var place := {}
	for i in out.size():
		place[out[i]["id"]] = i
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: float = worth.call(a)
		var y: float = worth.call(b)
		return x > y if x != y else place[a["id"]] < place[b["id"]])
	return out


static func draw(s: RoomScreen, main: Rect2) -> void:
	s.area(&"", main, s.go.bind(RoomScreen.Page.LOBBY))
	var r := Rect2(0, 0, 620, main.size.y)
	s.cover(r)
	s.draw_rect(r, Color(0.012, 0.024, 0.036, 0.985))
	s.draw_line(Vector2(r.end.x, 0), r.end, Look.EDGE, 2.0)
	s.say(Vector2(34, 62), "Hedefler", 33, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.round_button(&"close", Vector2(r.end.x - 38, 50), 19, s.go.bind(RoomScreen.Page.LOBBY))
	s.say(Vector2(34, 98), "En uzun dayanma %s   ·   Toplam %s düşman" % [Look.clock(Progress.best_time), Look.thousands(Progress.total_kills)], 19, Look.DIM)
	for i in TABS.size():
		var t := Rect2(34 + i * 112.0, 118, 106, 40)
		var lit := s.area(StringName("tab%d" % i), t, func() -> void:
			s.deed_tab = i
			s.scroll = 0)
		s.say(t.get_center() + Vector2(0, 7), TABS[i], 20, Look.GOLD if s.deed_tab == i else Look.DIM.lerp(Look.TEXT, lit), HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
		if s.deed_tab == i:
			s.draw_rect(Rect2(t.position.x + 8, t.end.y - 2, t.size.x - 16, 3), Look.GOLD)
	var tick := Rect2(490, 118, 112, 40)
	s.area(&"hide", tick, func() -> void:
		s.deed_hide = not s.deed_hide
		s.scroll = 0)
	s.draw_rect(Rect2(tick.position + Vector2(0, 12), Vector2(17, 17)), Look.GOLD if s.deed_hide else Stage.LINE, s.deed_hide)
	s.say(tick.position + Vector2(24, 27), "Biteni gizle", 16, Look.DIM)
	s.draw_line(Vector2(0, 160), Vector2(r.end.x, 160), Stage.LINE, 1.0)
	var all := list(s.deed_tab, s.deed_hide)
	var fit := int((r.size.y - 176.0) / ROW)
	s.scroll = clampi(s.scroll, 0, maxi(all.size() - fit, 0))
	for n in mini(fit, all.size()):
		_row(s, all[n + s.scroll], Rect2(0, 168 + n * ROW, r.size.x - 18, ROW))
	if all.is_empty():
		s.say(Vector2(34, 220), "Burada bitmeyen hedef kalmadı", 21, Look.GREEN)
	if all.size() > fit:
		var track := Rect2(r.end.x - 13, 170, 6, fit * ROW)
		s.draw_rect(track, Color(1, 1, 1, 0.05))
		s.draw_rect(Rect2(track.position + Vector2(0, track.size.y * s.scroll / all.size()), Vector2(6, track.size.y * fit / all.size())), Look.EDGE)


static func _row(s: RoomScreen, d: Dictionary, r: Rect2) -> void:
	var done: bool = d["id"] in Progress.deeds
	var id: StringName = d.get("open", &"")
	var prize := Progress.prize(id)
	var pic := Rect2(r.position + Vector2(34, 14), Vector2(66, 66))
	if str(id).begins_with("hero"):
		Look.face(s, int(str(id).trim_prefix("hero")), pic, Color.WHITE if done else Color(0.45, 0.48, 0.55))
	else:
		s.draw_rect(pic, Color(0.04, 0.06, 0.08))
		s.draw_texture_rect(Look.icon(prize["icon"]), pic.grow(-9), false, (prize["tone"] as Color) if done else Color(0.5, 0.52, 0.56))
	s.draw_rect(pic, Look.GOLD if done else Stage.LINE, false, 1.5)
	if done:
		s.draw_circle(pic.end - Vector2(6, 6), 12, Color(0.05, 0.3, 0.12))
		s.draw_polyline(PackedVector2Array([pic.end + Vector2(-12, -6), pic.end + Vector2(-7, -1), pic.end + Vector2(1, -11)]), Color.WHITE, 3.0, true)
	s.say(r.position + Vector2(118, 32), d["text"], 20, Look.TEXT if not done else Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.draw_rect(Rect2(r.position + Vector2(118, 45), Vector2(376, 9)), Color(0.13, 0.14, 0.16))
	s.draw_rect(Rect2(r.position + Vector2(118, 45), Vector2(376 * Progress.share(d), 9)), Look.GOLD if done else Stage.TEAL)
	var need := int(d["need"])
	s.say(Vector2(r.end.x - 14, r.position.y + 55), "%s/%s" % [_short(need if done else mini(int(Progress.best.get(d["stat"], 0)), need)), _short(need)], 18, Look.TEXT if done else Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	s.say(r.position + Vector2(118, 82), (str(prize["full"]) + "   ·   " if id != &"" else "") + "%d altın" % d["gold"], 18, Look.DIM)
	s.draw_line(Vector2(34, r.end.y - 2), Vector2(r.end.x - 14, r.end.y - 2), Color(1, 1, 1, 0.05), 1.0)


static func _short(n: int) -> String:
	return "%dB" % (n / 1000) if n >= 10000 else str(n)
