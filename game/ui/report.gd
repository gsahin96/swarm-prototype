class_name Report
extends RefCounted
## After a run: the whole party in a table with the stones they carried, below it what every weapon and ability of everybody
## did and which stones fell for them, what kept them alive, or the objectives.
## The room stays as it is behind this page.

const ROW := 74.0
const BAR := 44.0                   ## a line of the damage table; closer together when there are many
const TIGHT := 29.0
const TABS: Array[Array] = [[&"damage", "Hasar dökümü"], [&"guard", "Savunma dökümü"], [&"goals", "Hedefler"]]
const FINDS := 38.0                 ## the line with the stones that fell, at the foot of a player's damage
const BESIDE := 640.0               ## a player's box this wide shows health and protection side by side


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


static func percent(share: float) -> String:
	return "%%%d" % roundi(share * 100.0) if share >= 0.005 else "<%1"


## What gave health back or kept damage away, the best first: [amount, id]. `book` is p.healed or p.warded.
static func care(book: Dictionary[StringName, float]) -> Array[Array]:
	var out: Array[Array] = []
	for id in book:
		if book[id] >= 1.0:
			out.append([book[id], id])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and str(a[1]) < str(b[1])))
	return out


static func care_total(book: Dictionary[StringName, float]) -> float:
	var sum := 0.0
	for id in book:
		sum += book[id]
	return sum


static func draw(s: RoomScreen, main: Rect2) -> void:
	var sim: RunSim = s.report["sim"]
	var won := sim.phase == RunSim.Phase.WON
	var past: Dictionary = s.report.get("past", {})
	var end: Array = Past.verdict(past) if not past.is_empty() else ["Zafer", Look.GOLD] if won else ["Yenilgi", Look.RED]
	s.picture(Look.art("map%d" % sim.map), main, Vector2(0.5, 0.5), Color(0.34, 0.36, 0.42), 1.25)
	s.draw_rect(main, Color(Stage.NIGHT, 0.62))
	s.draw_texture_rect(Look.icon("trophy" if won else "kills"), Rect2(38, 28, 66, 66), false, end[1])
	s.say(Vector2(124, 66), end[0], 42, end[1], HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.say(Vector2(126, 98), "%s   ·   %s   ·   %s" % [Maps.LIST[sim.map]["name"], Difficulty.NAMES[sim.level], Look.clock(sim.time)] + ("" if past.is_empty() else "   ·   " + Past.date_of(past)), 21, Look.DIM)
	if not won and past.get("end", "") != "left":
		s.say(Vector2(main.end.x - 40, 66), Perils.verdict(sim), 23, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		s.say(Vector2(main.end.x - 40, 98), Perils.line(sim, s.report["slot"]), 21, Look.RED.lightened(0.25), HORIZONTAL_ALIGNMENT_RIGHT)
	s.draw_line(Vector2(38, 116), Vector2(main.end.x - 38, 116), Stage.LINE, 1.5)
	var y := _party(s, main, 126.0, sim)
	for i in TABS.size() - (0 if past.is_empty() else 1):      # the objectives are only news right after a run
		var tab := Rect2(38 + i * 216.0, y + 12, 206, 44)
		var id: StringName = TABS[i][0]
		var on: bool = id == s.report["tab"]
		var lit := s.area(id, tab, func() -> void: s.report["tab"] = id)
		s.say(tab.get_center() + Vector2(0, 8), TABS[i][1], 23, Look.GOLD if on else Look.DIM.lerp(Look.TEXT, lit), HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
		if on:
			s.draw_rect(Rect2(tab.position.x, tab.end.y - 1, tab.size.x, 3), Look.GOLD)
	var hint := s.say(Vector2(main.end.x - 40, y + 41), "Bir yeteneğin üstüne gel, ne yaptığını oku", 18, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	if s.report["tab"] == &"damage":
		var x := main.end.x - 40.0 - hint - 34.0        # what the dots on the pictures mean
		for type: int in [Arsenal.Type.SORCERY, Arsenal.Type.PHYSICAL]:
			x -= s.say(Vector2(x, y + 41), Arsenal.TYPES[type], 18, Look.HARM[type], HORIZONTAL_ALIGNMENT_RIGHT) + 12.0
			_dot(s, Vector2(x, y + 35), type)
			x -= 24.0
	var rest := Rect2(38, y + 68, main.size.x - 76, main.end.y - 124 - (y + 68))
	match s.report["tab"]:
		&"damage": _damage(s, rest, sim)
		&"guard": _guard(s, rest, sim)
		_: _goals(s, rest)
	_bottom(s, main)


static func _party(s: RoomScreen, main: Rect2, y: float, sim: RunSim) -> float:
	var end := main.end.x - 38
	var minutes := maxf(sim.time / 60.0, 0.1)
	var all := 0.0
	for i in sim.players.size():
		all += total(sim, i)
	var gems := sim.players.any(func(p: PlayerState) -> bool: return p.stones() > 0)
	for head: Array in [[512.0, "Hasar"], [352.0, "Yenileme"], [246.0, "Soğurma"], [142.0, "Öldürme"], [48.0, "Altın"]]:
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
		Look.whose = i
		BuildPanel.kit(s, Vector2(r.position.x + 424, y + 14), p, 40.0, true, -15.0 if gems else 0.0)
		if gems:                             # below the passives, which move up for them
			for part: int in [Stones.E, Stones.R]:
				BuildPanel.socket_row(s, Vector2(r.position.x + 676 + (part - 1) * 109.0, y + 52), p, part, 11.0, 14, false)
		var dealt := total(sim, i)
		for part: Array in [[512.0, dealt, Look.TEXT], [352.0, care_total(p.healed), Look.GREEN], [246.0, care_total(p.warded), Look.SHIELD], [142.0, p.kills, Look.TEXT], [48.0, p.gold, Look.GOLD]]:
			s.say(Vector2(end - part[0], y + 34), Look.thousands(part[1]), 23, part[2], HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
			s.say(Vector2(end - part[0], y + 57), "%s / dk" % Look.thousands(part[1] / minutes), 16, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		if sim.players.size() > 1:
			s.say(Vector2(end - 426, y + 34), "%%%d" % roundi(100.0 * dealt / maxf(all, 1.0)), 18, Stage.TEAL, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
		y += ROW
	return y


## A column for each player: every weapon, ability and power with its share.
static func _damage(s: RoomScreen, r: Rect2, sim: RunSim) -> void:
	var n := sim.players.size()
	var most := 1
	for i in n:
		most = maxi(most, sources(sim, i).size())
	var foot := FINDS if sim.players.any(func(p: PlayerState) -> bool: return not p.finds.is_empty()) else 0.0
	var bar := clampf((r.size.y - 60.0 - foot) / most, TIGHT, BAR)
	var fit := int((r.size.y - 60.0 - foot) / bar)
	for one in _boxes(s, r, sim):
		var i: int = one[0]
		var box: Rect2 = one[1]
		var sum := total(sim, i)
		_head(s, box, sim, i, Look.thousands(sum))
		Look.whose = i
		_bars(s, Rect2(box.position + Vector2(12, 54), Vector2(box.size.x - 24, 0)), sim.players[i], sources(sim, i), sum, bar, fit)
		if sources(sim, i).is_empty():
			s.say(box.position + Vector2(20, 84), "Hiç hasar vermedi", 19, Look.DIM)
		if not sim.players[i].finds.is_empty():
			_fallen(s, Rect2(box.position.x, box.end.y - FINDS, box.size.x, FINDS), sim.players[i])


## The stones that fell for somebody in this run, every kind once.
static func _fallen(s: RoomScreen, r: Rect2, p: PlayerState) -> void:
	s.draw_rect(Rect2(r.position.x + 12, r.position.y, r.size.x - 24, 1), Stage.LINE.darkened(0.2))
	var x := r.position.x + 14.0
	x += s.say(Vector2(x, r.position.y + 25), "Düşen taşlar" if r.size.x > 320.0 else "Taşlar", 17, Look.DIM) + 12.0
	var kinds: Array[StringName] = []
	for id in p.finds:
		if not id in kinds:
			kinds.append(id)
	for n in kinds.size():
		var amount := p.finds.count(kinds[n])
		var times := "×%d" % amount if amount > 1 else ""
		var wide := 30.0 + (Look.bold().get_string_size(times, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 4.0 if amount > 1 else 0.0)
		if x + wide > r.end.x - (12.0 if n == kinds.size() - 1 else 44.0):
			s.say(Vector2(x, r.position.y + 25), "+%d" % (kinds.size() - n), 17, Look.TEXT)
			return
		Look.socket(s, Vector2(x + 13, r.position.y + 19), 12.5, kinds[n], 1, 0, p.hero, 0.0, false)
		if amount > 1:
			s.say(Vector2(x + 28, r.position.y + 25), times, 15, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		x += wide


## The colour of one of the two kinds of damage.
static func _dot(c: CanvasItem, at: Vector2, type: int) -> void:
	c.draw_circle(at, 6.0, Color(0.01, 0.015, 0.03))
	c.draw_circle(at, 4.2, Look.HARM[type])


## The same columns again: where health came from, and what kept damage away.
static func _guard(s: RoomScreen, r: Rect2, sim: RunSim) -> void:
	var beside := false
	var most := 1
	for one in _boxes(s, r, sim):
		var p := sim.players[one[0]]
		beside = (one[1] as Rect2).size.x >= BESIDE
		var a := maxi(care(p.healed).size(), 1)
		var b := maxi(care(p.warded).size(), 1)
		most = maxi(most, maxi(a, b) if beside else a + b)
	var room := r.size.y - (54.0 + 36.0 + 6.0 if beside else 54.0 + 2.0 * 36.0 + 6.0)
	var bar := clampf(room / most, TIGHT, BAR)
	var fit := int(room / bar)
	for one in _boxes(s, r, sim):
		var i: int = one[0]
		var box: Rect2 = one[1]
		var p := sim.players[i]
		var given := p.healed_friends + p.warded_friends
		_head(s, box, sim, i, "Dostlarına %s" % Look.thousands(given) if given >= 1.0 else "", Look.GREEN)
		Look.whose = i
		var healed := care(p.healed)
		var warded := care(p.warded)
		var wide := (box.size.x - 24.0 - 28.0) * 0.5 if beside else box.size.x - 24.0
		var at := box.position + Vector2(12, 54)
		var upper := fit if beside else mini(maxi(healed.size(), 1), maxi(fit - maxi(warded.size(), 1), fit / 2))
		var used := _part(s, Rect2(at, Vector2(wide, 0)), p, "Yenilenen can", Look.GREEN, healed, care_total(p.healed), bar, upper)
		at += Vector2(wide + 28.0, 0) if beside else Vector2(0, used)
		_part(s, Rect2(at, Vector2(wide, 0)), p, "Soğurulan hasar", Look.SHIELD, warded, care_total(p.warded), bar, fit if beside else fit - upper)


## A heading with its sum and the bars below it. Returns how high it all is.
static func _part(s: RoomScreen, r: Rect2, p: PlayerState, called: String, tone: Color, all: Array[Array], sum: float, bar: float, fit: int) -> float:
	s.draw_rect(Rect2(r.position, Vector2(r.size.x, 27)), Color(tone, 0.1))
	s.draw_rect(Rect2(r.position, Vector2(3, 27)), tone)
	s.say(r.position + Vector2(12, 20), called, 18, tone, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.say(Vector2(r.end.x - 4, r.position.y + 20), Look.thousands(sum), 19, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	if all.is_empty():
		s.say(r.position + Vector2(12, 54), "Yok", 17, Look.DIM)
	_bars(s, Rect2(r.position + Vector2(0, 33), r.size), p, all, sum, bar, fit)
	return 36.0 + bar * clampi(all.size(), 1, fit)


## A box for every player, mine first: [slot, place].
static func _boxes(s: RoomScreen, r: Rect2, sim: RunSim) -> Array[Array]:
	var n := sim.players.size()
	var order := range(n)
	order.erase(s.report["slot"])
	order.push_front(s.report["slot"])
	var gap := 16.0
	var wide := minf((r.size.x - gap * (n - 1)) / n, 900.0)
	var out: Array[Array] = []
	for k in n:
		out.append([order[k], Rect2(r.position.x + k * (wide + gap), r.position.y, wide, r.size.y)])
	return out


static func _head(s: RoomScreen, box: Rect2, sim: RunSim, i: int, right: String, tint := Look.TEXT) -> void:
	var hero := sim.players[i].hero
	s.draw_rect(box, Color(0.015, 0.03, 0.045, 0.88))
	s.draw_rect(box, Look.GOLD.darkened(0.35) if i == s.report["slot"] else Stage.LINE.darkened(0.3), false, 1.5)
	Look.round_face(s, hero, box.position + Vector2(30, 27), 19)
	var px := 20 if tint == Look.TEXT else 17
	s.say_in(box.size.x - 84 - Look.bold().get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, box.position + Vector2(58, 35), str(s.report["names"][i]) if i < s.report["names"].size() else "", 20, HeroInfo.LIST[hero]["tone"], HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.say(Vector2(box.end.x - 14, box.position.y + 35), right, px, tint, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())


## One line for each of `all`, the best first; what does not fit is added up in the last line.
static func _bars(s: RoomScreen, r: Rect2, p: PlayerState, all: Array[Array], sum: float, bar: float, fit: int) -> void:
	var y := r.position.y
	for m in mini(all.size(), fit):
		var last := m == fit - 1 and all.size() > fit
		var amount: float = all[m][0]
		var id: StringName = all[m][1]
		var rows := []
		if last:
			id = &""
			amount = 0.0
			for rest in range(m, all.size()):
				amount += all[rest][0]
				rows.append([_look(p, all[rest][1])[0], Look.thousands(all[rest][0])])
		var place := Rect2(r.position.x, y, r.size.x, bar - 5)
		Look.note(s, place, id, _rank(p, id), rows)
		if place.has_point(s.cursor()):
			s.draw_rect(place.grow_individual(4, 2, 4, 2), Color(1, 1, 1, 0.05))
		_bar(s, place, p, id, amount, amount / maxf(sum, 1.0), float(all[0][0]) / maxf(sum, 1.0))
		y += bar


## What the cursor has to know about it beside its name: how far it was learnt, or where a stone sat and its tier (see Look.socket).
static func _rank(p: PlayerState, id: StringName) -> int:
	var place := p.sockets.find(id) if id != &"" else -1
	return (place / Stones.SLOTS + 1) * 10 + p.tiers[place] if place >= 0 else maxi(p.rank(id), 1)


## Name, icon and colour of whatever did something for or against somebody.
static func _look(p: PlayerState, id: StringName) -> Array:
	var rank := maxi(p.rank(id), 1)
	if id == &"":
		return ["Diğerleri", null, Look.DIM]
	if id == Care.PASSIVE:
		return [str(HeroInfo.LIST[p.hero]["passive"]).get_slice(":", 0), Look.icon("hero%d" % p.hero), HeroInfo.LIST[p.hero]["special"]]
	if Care.LIST.has(id):
		return [Care.LIST[id]["name"], Look.icon(Care.LIST[id]["icon"]), Look.DIM if str(id).begins_with("born") or str(id).begins_with("smith") else Look.GREEN]
	if Boons.LIST.has(id):
		return [Boons.LIST[id]["name"], Look.icon(Boons.LIST[id]["icon"]), Look.BOON]
	return [Arsenal.title(id, rank), Look.picture(id, rank), Look.tone(id, rank)]


static func _bar(s: RoomScreen, r: Rect2, p: PlayerState, id: StringName, amount: float, share: float, most: float) -> void:
	var seen := _look(p, id)
	var tone: Color = seen[2]
	var pic := Rect2(r.position, Vector2(r.size.y, r.size.y))
	if seen[1]:
		s.draw_rect(pic, tone.darkened(0.8))
		var gem := Stones.DATA.has(id)               # painted, not drawn in one colour
		s.draw_texture_rect(seen[1], pic.grow(-1 if gem else -4), false, Color.WHITE if gem else tone.lightened(0.25))
		s.draw_rect(pic, tone.darkened(0.3), false, 1.5)
		if s.report["tab"] == &"damage" and id != &"" and Arsenal.LIST.has(id) and Arsenal.type(id) > 0:
			_dot(s, Vector2(pic.end.x - 1.0, pic.position.y + 2.0), Arsenal.type(id))
	var x := pic.end.x + 9
	var wide := r.end.x - x
	var right := "%s   %s" % [Look.thousands(amount), percent(share)]
	var room := wide - Look.bold().get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x - 12
	var line := r.position.y + r.size.y * 0.5 + 1.0
	s.say_in(room, Vector2(x, line), seen[0], 18 if r.size.y > 32.0 else 16)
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
	if s.report.has("past"):
		s.main_button(&"main", mid, "Geçmişe dön", s.leave_past, 360.0)
		return
	s.main_button(&"main", mid, "Tekrar oyna", s.again_asked.emit, 360.0)
	if s.party and s.seats.size() > 1:
		s.round_button(&"leave", mid - Vector2(226, -4), 25, s.leave_asked.emit)
		var back := s.seats.filter(func(w: Dictionary) -> bool: return w["state"] != Wire.Seat.REPORT).size()
		s.say(mid + Vector2(206, 8), "%d / %d lobide" % [back, s.seats.size()], 20, Look.GREEN if back > 0 else Look.DIM)
	if s.hosting:
		s.button(&"restart", Rect2(main.end.x - 338, mid.y - 24, 300, 50), "Hemen yeniden başlat   R", s.start_asked.emit, 19)
	s.say(Vector2(38, mid.y + 8), "Demirci ve hedefler lobide", 18, Look.DIM)
