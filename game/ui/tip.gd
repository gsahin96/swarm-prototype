class_name Tip
extends Control
## Explains whatever weapon, ability, passive or ancient power lies under the cursor: in a run while Tab or Esc shows the
## details or cards are being chosen, and with over() on any other page that notes its icons (see Look.note).

const WIDE := 372.0                 ## of the text
const EDGE := 16.0
const KINDS: Array[String] = ["Silah", "E yeteneği", "R yeteneği", "Pasif", "Kadim güç", "Hediye", "Taş"]      ## order = Arsenal.Kind

var hud: Hud
var pointed := Vector2(-1, -1)      ## tests and pictures put the cursor here


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	visible = hud.visible and hud.sim != null and (hud.details or hud.sim.phase == RunSim.Phase.CHOOSING)
	if visible:
		queue_redraw()


func _draw() -> void:
	over(self, size, pointed if pointed.x >= 0.0 else get_local_mouse_position(), hud.sim)


## Paints the explanation of what `c` noted under `m`, if anything. `sim` may be null: then it only says what a thing is.
static func over(c: CanvasItem, room: Vector2, m: Vector2, sim: RunSim) -> bool:
	for i in range(Look.spots.size() - 1, -1, -1):
		var spot := Look.spots[i]
		if (spot[0] as Rect2).has_point(m):
			_paint(c, room, m, about(sim, spot[3], spot[1], spot[2], spot[4], spot[5] if spot.size() > 5 else -1))
			return true
	return false


## All there is to say: title, kind, text, lines ([name, number]), foot, tone. `rows` go below the rest.
static func about(sim: RunSim, slot: int, id: StringName, rank: int, rows: Array = [], hero := -1) -> Dictionary:
	var p := sim.players[slot] if sim else null
	var out := {"title": "Diğerleri", "kind": "", "text": "Listeye sığmayanlar", "lines": [], "foot": "", "tone": Look.DIM}
	var lines: Array = out["lines"]
	if id == Care.PASSIVE:
		var who := HeroInfo.LIST[p.hero]
		out.merge({"title": str(who["passive"]).get_slice(":", 0), "kind": "%s pasifi" % who["name"], "text": _sentence(str(who["passive"]).get_slice(": ", 1)), "tone": who["special"]}, true)
	elif Care.LIST.has(id):
		out.merge({"title": Care.LIST[id]["name"], "text": Care.LIST[id]["text"], "tone": Look.GREEN}, true)
	elif Boons.LIST.has(id):
		out.merge({"title": Boons.LIST[id]["name"], "kind": "Komutan desteği", "text": Boons.LIST[id]["text"], "tone": Look.BOON}, true)
	elif BuildPanel.NUMBERS.has(id):
		out.merge({"title": BuildPanel.NUMBERS[id]["name"], "text": BuildPanel.NUMBERS[id]["text"], "tone": Look.GOLD}, true)
	elif BuildPanel.SWITCH.has(id):
		out.merge({"title": BuildPanel.SWITCH[id]["name"], "text": BuildPanel.SWITCH[id]["text"], "tone": Look.GREEN if id == &"fx_on" else Look.DIM}, true)
	elif Stones.DATA.has(id):
		_stone(out, id, rank / 10, rank % 10, p.hero if p else hero, p)
	elif id != &"":
		_learnt(out, p, id, rank)
	if p and id != &"":
		_done(lines, sim, slot, id)
	lines.append_array(rows)
	return out


## A stone in E (1) or R (2) of this hero, or what it does in general (0).
static func _stone(out: Dictionary, id: StringName, part: int, tier: int, hero: int, p: PlayerState) -> void:
	var at := clampi(tier, 1, Stones.TIERS)
	out.merge({"title": Arsenal.LIST[id]["name"], "kind": "%s taşı   ·   %s. kademe" % [Stones.GROUPS[Stones.DATA[id]["group"]], Stones.ROMAN[at]], "tone": Look.tone(id), "text": Arsenal.LIST[id]["text"]}, true)
	if part > 0 and hero >= 0:
		out["kind"] += "   ·   %s'de" % ("E" if part == Stones.E else "R")
		out["text"] = Stones.says(id, part, at, hero, p.level, p.area, p.lasting) if p else Stones.says(id, part, at, hero)
		var but := Stones.why_not(hero, part, id)
		if but != "":
			out["text"] += ". " + but
	out["foot"] = "Kartlarda daha sık çıkarır: %s, %s" % Stones.CALLS[id].map(func(of: StringName) -> String: return Arsenal.LIST[of]["name"])


## A weapon, ability, passive or power as it is at `rank`; 0 = not learnt yet.
static func _learnt(out: Dictionary, p: PlayerState, id: StringName, rank: int) -> void:
	var info: Dictionary = Arsenal.LIST[id]
	var kind := Arsenal.kind(id)
	var at := maxi(rank, 1)
	var evolved := rank >= Arsenal.EVOLVED
	out.merge({"title": Arsenal.title(id, at), "kind": "Haritadan" if Look.BORROWED.has(id) else KINDS[kind], "text": Arsenal.words(id, at), "tone": Look.tone(id, at)}, true)
	if rank > 0 and Arsenal.top(id) > 1:
		out["kind"] += "   ·   " + ("evrimleşti" if evolved else "%d. kademe" % rank)
	if rank > 0 and info.has("ranks"):
		var now := Arsenal.stats(id, rank)
		for k: String in now:
			if Arsenal.LABELS.has(k) and float(now[k]) < 900.0 and float(now[k]) != 0.0:
				out["lines"].append([Arsenal.LABELS[k][0], Arsenal.measured(now[k], Arsenal.LABELS[k][1])])
	if rank == 0 and p and id in p.locked:
		out["foot"] = "Kilitli: Hedefler sayfasından açılır"
	elif info.has("pair"):
		var pair: StringName = info["pair"]
		if evolved:
			out["foot"] = "%s + %s ile evrimleşti" % [info["name"], Arsenal.LIST[pair]["name"]]
		else:
			out["foot"] = "Evrim: 5. kademe + %s%s + sandık" % [Arsenal.LIST[pair]["name"], " (var)" if p and p.rank(pair) > 0 else ""]
	elif info.has("evo"):
		out["foot"] = "%s evrimleşti" % info["name"] if evolved else "Evrim: 5. kademe + sandık"
	elif kind == Arsenal.Kind.PASSIVE and rank > 1:
		out["foot"] = "Toplam: " + total(info["text"], rank)
	if info.has("evo_text") and not evolved and not out["foot"].begins_with("Kilitli"):
		out["foot"] += "\n%s: %s" % [info["evo_name"], info["evo_text"]]


## What it did in this run, for whoever carried it.
static func _done(lines: Array, sim: RunSim, slot: int, id: StringName) -> void:
	var p := sim.players[slot]
	if Arsenal.LIST.has(id):
		var dealt := sim.horde.tally[slot * Horde.SOURCES + Arsenal.index(id)]
		if dealt >= 1.0:
			lines.append(["Verdiği hasar", "%s   %s" % [Look.thousands(dealt), Report.percent(dealt / maxf(Report.total(sim, slot), 1.0))]])
			lines.append(["Dakikada", Look.thousands(dealt / maxf(sim.time / 60.0, 0.1))])
	if Stones.MEASURE.has(id):
		if id in p.sockets:
			var gave := Sockets.gave(sim, slot, id)
			lines.append([Stones.MEASURE[id][0], (Look.thousands(gave) if gave >= 1.0 or gave == 0.0 else "0") + str(Stones.MEASURE[id][1])])
		return
	for part: Array in [["Yenilediği can", p.healed], ["Soğurduğu hasar", p.warded]]:
		if float(part[1].get(id, 0.0)) >= 1.0:
			lines.append([part[0], Look.thousands(part[1][id])])


## "Azami can +25" taken four times: "Azami can +100". The first number of a passive's text counts once per rank.
static func total(text: String, rank: int) -> String:
	var number := RegEx.create_from_string("\\d+(,\\d+)?")
	var found := number.search(text)
	if found == null:
		return text
	return text.left(found.get_start()) + Arsenal.number(snappedf(float(found.get_string().replace(",", ".")) * rank, 0.01)) + text.substr(found.get_end())


static func _sentence(what: String) -> String:
	return Look.caps(what.left(1)) + what.substr(1)


static func _paint(c: CanvasItem, room: Vector2, m: Vector2, says: Dictionary) -> void:
	var font := Look.plain()
	var tone: Color = says["tone"]
	var lines: Array = says["lines"]
	var tall := font.get_multiline_string_size(says["text"], HORIZONTAL_ALIGNMENT_LEFT, WIDE, 19).y
	var foot := 0.0
	if says["foot"] != "":
		foot = font.get_multiline_string_size(says["foot"], HORIZONTAL_ALIGNMENT_LEFT, WIDE, 18).y + 8.0
	var head := 40.0 + (24.0 if says["kind"] != "" else 0.0)
	var box := Rect2(m + Vector2(20, 20), Vector2(WIDE + EDGE * 2.0, head + tall + 14.0 + lines.size() * 25.0 + foot))
	if box.end.x > room.x - 8.0:                # beside the cursor, never under it
		box.position.x = m.x - box.size.x - 14.0
	if box.end.y > room.y - 8.0 and m.y - box.size.y - 40.0 > 8.0:          # or above it, clear of the row it is in
		box.position.y = m.y - box.size.y - 40.0
	box.position = box.position.clamp(Vector2(8, 8), (room - box.size - Vector2(8, 8)).max(Vector2(8, 8)))
	if Look.written != null:
		Look.written = Look.written.filter(func(w: Array) -> bool: return not box.intersects(w[0]))
	Look.panel(c, box, 12.0, Color(0.03, 0.03, 0.06, 0.98), tone)
	var x := box.position.x + EDGE
	var end := box.end.x - EDGE
	var y := box.position.y
	var px := 23
	while px > 15 and Look.title().get_string_size(Look.caps(says["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > WIDE:
		px -= 1
	Look.words(c, Vector2(x, y + 33), says["title"], px, tone.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	if says["kind"] != "":
		Look.words(c, Vector2(x, y + 57), says["kind"], 17, Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, font)
	y += head + 20.0
	_several(c, Vector2(x, y), says["text"], 19, Look.TEXT)
	y += tall + 7.0
	for line: Array in lines:
		Look.words(c, Vector2(x, y), line[0], 18, Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, font)
		Look.words(c, Vector2(end, y), line[1], 19, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 25.0
	if foot > 0.0:
		_several(c, Vector2(x, y + 5.0), says["foot"], 18, Look.GREEN)


static func _several(c: CanvasItem, at: Vector2, what: String, px: int, tint: Color) -> void:
	c.draw_multiline_string(Look.plain(), at, what, HORIZONTAL_ALIGNMENT_LEFT, WIDE, px, -1, tint)
	if Look.written != null:
		var size := Look.plain().get_multiline_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, WIDE, px)
		Look.written.append([Rect2(at.x, at.y - px * 0.72, size.x, size.y - px * 0.4), what, c])
