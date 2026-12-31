class_name Report
extends RefCounted
## After a run: the whole party in a table, below it what every weapon and ability of everybody did, or the objectives.
## The room stays as it is behind this page.

const ROW := 74.0
const BAR := 44.0                   ## a line of the damage table; closer together when there are many
const TIGHT := 29.0


## Everything one player hurt enemies with, the best first: [damage, id].
static func sources(sim: RunSim, slot: int) -> Array[Array]:
	var out: Array[Array] = []
	for id: StringName in Arsenal.LIST:
		var n := sim.horde.tally[slot * Horde.SOURCES + Arsenal.index(id)]
		if n >= 1.0:
			out.append([n, id])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out


static func total(sim: RunSim, slot: int) -> float:
	var sum := 0.0
	for n in Horde.SOURCES:
		sum += sim.horde.tally[slot * Horde.SOURCES + n]
	return sum


static func draw(s: RoomScreen, main: Rect2) -> void:
	var sim: RunSim = s.report["sim"]
	var won := sim.phase == RunSim.Phase.WON
	s.picture(Look.art("map%d" % sim.map), main, Vector2(0.5, 0.5), Color(0.34, 0.36, 0.42), 1.25)
	s.draw_rect(main, Color(Stage.NIGHT, 0.62))
	s.draw_texture_rect(Look.icon("trophy" if won else "kills"), Rect2(38, 28, 66, 66), false, Look.GOLD if won else Look.RED)
	s.say(Vector2(124, 66), "Zafer" if won else "Yenilgi", 42, Look.GOLD if won else Look.RED, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.say(Vector2(126, 98), "%s   ·   %s   ·   %s" % [Maps.LIST[sim.map]["name"], Difficulty.NAMES[sim.level], Look.clock(sim.time)], 21, Look.DIM)
	s.draw_line(Vector2(38, 116), Vector2(main.end.x - 38, 116), Stage.LINE, 1.5)
	var y := _party(s, main, 126.0, sim)
	for i in 2:
		var tab := Rect2(38 + i * 206.0, y + 12, 196, 44)
		var on: bool = (i == 0) == s.report["damage"]
		var lit := s.area([&"damage", &"goals"][i], tab, func() -> void: s.report["damage"] = i == 0)
		s.say(tab.get_center() + Vector2(0, 8), ["Hasar dökümü", "Hedefler"][i], 23, Look.GOLD if on else Look.DIM.lerp(Look.TEXT, lit), HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
		if on:
			s.draw_rect(Rect2(tab.position.x, tab.end.y - 1, tab.size.x, 3), Look.GOLD)
	var rest := Rect2(38, y + 68, main.size.x - 76, main.end.y - 124 - (y + 68))
	if s.report["damage"]:
		_damage(s, rest, sim)
	else:
		_goals(s, rest)
	_bottom(s, main)


static func _party(s: RoomScreen, main: Rect2, y: float, sim: RunSim) -> float:
	var end := main.end.x - 38
	var minutes := maxf(sim.time / 60.0, 0.1)
	var all := 0.0
	for i in sim.players.size():
		all += total(sim, i)
	for head: Array in [[430.0, "Hasar"], [220.0, "Öldürme"], [70.0, "Altın"]]:
		s.say(Vector2(end - head[0], y + 22), head[1], 18, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	y += 32
	for i in sim.players.size():
		var p := sim.players[i]
		var who := HeroInfo.LIST[p.hero]
		var mine: bool = i == s.report["slot"]
		var r := Rect2(38, y, main.size.x - 76, ROW - 5)
		s.draw_rect(r, Color(0.015, 0.03, 0.045, 0.9) if not mine else Color(0.09, 0.075, 0.03, 0.92))
		Look.face(s, p.hero, Rect2(r.position + Vector2(66, 0), Vector2(150, r.size.y)), Color.WHITE, 2.9)
		s.shade(Rect2(r.position + Vector2(66, 0), Vector2(50, r.size.y)), Color(0.015, 0.03, 0.045), Color(0.015, 0.03, 0.045, 0.0))
		s.shade(Rect2(r.position + Vector2(150, 0), Vector2(66, r.size.y)), Color(0.015, 0.03, 0.045, 0.0), Color(0.015, 0.03, 0.045, 0.9))
		s.draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Look.GOLD if mine else Stage.TEAL)
		s.say(Vector2(r.position.x + 36, y + 45), str(p.level), 28, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
		s.say_in(186.0, Vector2(r.position.x + 232, y + 32), str(s.report["names"][i]) if i < s.report["names"].size() else "", 22, Look.GOLD if mine else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		s.say(Vector2(r.position.x + 232, y + 56), who["name"], 18, who["tone"])
		BuildPanel.kit(s, Vector2(r.position.x + 430, y + 13), p, 43.0, true)
		var dealt := total(sim, i)
		for part: Array in [[430.0, dealt, Look.TEXT], [220.0, p.kills, Look.TEXT], [70.0, p.gold, Look.GOLD]]:
			s.say(Vector2(end - part[0], y + 34), Look.thousands(part[1]), 23, part[2], HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
			s.say(Vector2(end - part[0], y + 57), "%s / dk" % Look.thousands(part[1] / minutes), 16, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		if sim.players.size() > 1:
			s.say(Vector2(end - 322, y + 34), "%%%d" % roundi(100.0 * dealt / maxf(all, 1.0)), 18, Stage.TEAL, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
		y += ROW
	return y


## A column for each player: every weapon, ability and power with its share.
static func _damage(s: RoomScreen, r: Rect2, sim: RunSim) -> void:
	var n := sim.players.size()
	var order := range(n)
	order.erase(s.report["slot"])
	order.push_front(s.report["slot"])        # mine comes first
	var gap := 16.0
	var wide := minf((r.size.x - gap * (n - 1)) / n, 900.0)
	var most := 1
	for i in n:
		most = maxi(most, sources(sim, i).size())
	var bar := clampf((r.size.y - 60.0) / most, TIGHT, BAR)
	var fit := int((r.size.y - 60.0) / bar)
	for k in n:
		var i: int = order[k]
		var p := sim.players[i]
		var who := HeroInfo.LIST[p.hero]
		var box := Rect2(r.position.x + k * (wide + gap), r.position.y, wide, r.size.y)
		s.draw_rect(box, Color(0.015, 0.03, 0.045, 0.88))
		s.draw_rect(box, Look.GOLD.darkened(0.35) if i == s.report["slot"] else Stage.LINE.darkened(0.3), false, 1.5)
		Look.round_face(s, p.hero, box.position + Vector2(30, 27), 19)
		var sum := maxf(total(sim, i), 1.0)
		s.say_in(wide - 84 - Look.bold().get_string_size(Look.thousands(sum), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, box.position + Vector2(58, 35), str(s.report["names"][i]) if i < s.report["names"].size() else "", 20, who["tone"], HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		s.say(Vector2(box.end.x - 14, box.position.y + 35), Look.thousands(sum), 20, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
		var all := sources(sim, i)
		var y := box.position.y + 54.0
		for m in mini(all.size(), fit):
			var last := m == fit - 1 and all.size() > fit
			var amount: float = all[m][0]
			if last:
				for rest in range(m + 1, all.size()):
					amount += all[rest][0]
			_bar(s, Rect2(box.position.x + 12, y, wide - 24, bar - 5), p, &"" if last else all[m][1], amount, amount / sum, float(all[0][0]) / sum)
			y += bar
		if all.is_empty():
			s.say(box.position + Vector2(20, 84), "Hiç hasar vermedi", 19, Look.DIM)


static func _bar(s: RoomScreen, r: Rect2, p: PlayerState, id: StringName, amount: float, share: float, most: float) -> void:
	var rank := maxi(p.rank(id), 1) if id != &"" else 1
	var tone := Look.tone(id, rank) if id != &"" else Look.DIM
	var pic := Rect2(r.position, Vector2(r.size.y, r.size.y))
	if id != &"":
		s.draw_rect(pic, tone.darkened(0.8))
		s.draw_texture_rect(Look.picture(id, rank), pic.grow(-4), false, tone.lightened(0.25))
		s.draw_rect(pic, tone.darkened(0.3), false, 1.5)
	var x := pic.end.x + 9
	var wide := r.end.x - x
	var right := "%s   %s" % [Look.thousands(amount), "%%%d" % roundi(share * 100.0) if share >= 0.005 else "<%1"]
	var room := wide - Look.bold().get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x - 12
	var called := Arsenal.title(id, rank) if id != &"" else "Diğerleri"
	var line := r.position.y + r.size.y * 0.5 + 1.0
	s.say_in(room, Vector2(x, line), called, 18 if r.size.y > 32.0 else 16)
	s.say(Vector2(r.end.x, line), right, 17, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	var thick := 7.0 if r.size.y > 32.0 else 5.0
	s.draw_rect(Rect2(x, r.end.y - thick - 2.0, wide, thick), Color(1, 1, 1, 0.06))
	s.draw_rect(Rect2(x, r.end.y - thick - 2.0, wide * minf(share / maxf(most, 0.001), 1.0), thick), tone)


## Fresh objectives first, then those nearest to being done.
static func goals(fresh: Array[Dictionary]) -> Array[Dictionary]:
	var out := fresh.slice(0, 6)
	var left := Progress.DEEDS.filter(func(d: Dictionary) -> bool: return not d["id"] in Progress.deeds)
	left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Progress.share(a) > Progress.share(b))
	for d: Dictionary in left:
		if out.size() < 6:
			out.append(d)
	return out


static func _goals(s: RoomScreen, r: Rect2) -> void:
	var fresh: Array[Dictionary] = s.report["fresh"]
	var wide := (r.size.x - 24.0) / 3.0
	var all := goals(fresh)
	for i in all.size():
		var d := all[i]
		var done := d in fresh
		var box := Rect2(r.position + Vector2((i % 3) * (wide + 12.0), (i / 3) * 142.0), Vector2(wide, 130))
		s.draw_rect(box, Color(0.09, 0.075, 0.03, 0.92) if done else Color(0.015, 0.03, 0.045, 0.9))
		s.draw_rect(box, Look.GOLD if done else Stage.LINE.darkened(0.3), false, 1.5)
		var id: StringName = d.get("open", &"")
		var prize := Progress.prize(id)
		var pic := Rect2(box.position + Vector2(14, 16), Vector2(66, 66))
		if str(id).begins_with("hero"):
			Look.face(s, int(str(id).trim_prefix("hero")), pic)
		else:
			s.draw_rect(pic, Color(0, 0, 0, 0.4))
			s.draw_texture_rect(Look.icon(prize["icon"]), pic.grow(-9), false, prize["tone"])
		s.draw_rect(pic, Look.GOLD if done else Stage.LINE, false, 1.5)
		s.say_in(wide - 110, box.position + Vector2(96, 38), d["text"], 19, Look.GOLD if done else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		s.draw_rect(Rect2(box.position + Vector2(96, 58), Vector2(wide - 196, 10)), Color(1, 1, 1, 0.07))
		s.draw_rect(Rect2(box.position + Vector2(96, 58), Vector2((wide - 196) * Progress.share(d), 10)), Look.GOLD if done else Stage.TEAL)
		s.say(Vector2(box.end.x - 14, box.position.y + 69), "%d / %d" % [int(d["need"]) if done else mini(int(Progress.best.get(d["stat"], 0)), int(d["need"])), d["need"]], 17, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
		s.say_in(wide - 32, box.position + Vector2(16, 112), (str(prize["full"]) + "   ·   " if id != &"" else "") + "+%d altın" % d["gold"], 18, Look.GREEN if done else Look.DIM)


static func _bottom(s: RoomScreen, main: Rect2) -> void:
	var mid := Vector2(main.get_center().x, main.end.y - 62)
	s.main_button(&"main", mid, "Tekrar oyna", s.again_asked.emit, 360.0)
	if s.party and s.seats.size() > 1:
		s.round_button(&"leave", mid - Vector2(226, -4), 25, s.leave_asked.emit)
		var back := s.seats.filter(func(w: Dictionary) -> bool: return w["state"] != Wire.Seat.REPORT).size()
		s.say(mid + Vector2(206, 8), "%d / %d lobide" % [back, s.seats.size()], 20, Look.GREEN if back > 0 else Look.DIM)
	if s.hosting:
		s.button(&"restart", Rect2(main.end.x - 338, mid.y - 24, 300, 50), "Hemen yeniden başlat   R", s.start_asked.emit, 19)
	s.say(Vector2(38, mid.y + 8), "Demirci ve hedefler lobide", 18, Look.DIM)
