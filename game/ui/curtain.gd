class_name Curtain
extends Control
## Short full-screen pictures: who goes where when a run starts, victory or defeat when it ends, the stones that were found
## and what was unlocked. It never holds the game up and needs no answer, except for the last two, which wait for a click.

const TIPS: Array[String] = ["Evrim yalnızca sandıktan çıkar. Silahın hazır olana kadar sandığı yerde bırakabilirsin.", "Kırmızı düşmanındır: çember dolunca vurur, dolmadan çık.",
		"Can çeşmeleri haritada yeşil artıyla görünür.", "Mavi kule kısa süreli güç, sarı kule kalıcı güç, mor kule sandık verir.", "Bir pasif birden çok silahı evrimleştirebilir. Tab tuşuyla bak.",
		"Tahta sandıkların üstüne yürü: altın, iksir, mıknatıs ya da ejder ateşi çıkar.", "Kral dövüşünde mavi mühür seni kurtarır: içinde üç saniye dur.",
		"Silahını, E'ni ve R'ni evrimleştirenin sırtında kanatlar açılır.", "Paladinin ışık kalesine düşman mermisi giremez. Dara düşen içeri koşsun.",
		"Ozanın yanında dur: her dördüncü ezgisi seni hızlandırır.", "Keşişin uçan tekmesi birikir. Hepsini birden harcama, birini kaçmaya sakla.",
		"Kudret yalnızca fiziksel hasarı, Büyü Gücü yalnızca yetenek hasarını artırır. Kartın üstünde hangisi olduğu yazar.",
		"Kara Şövalye ve krallar taş düşürür. Turdan önce üçünü E'ne, üçünü R'ne tak.",
		"Aynı taştan üç tane bulursan ikinci, altı tane bulursan üçüncü kademeye çıkar.",
		"Kartta \"Yatkın\" yazan silah, senin sınıfının elinde %20 daha sert vurur."]
const WAITS: Array[String] = ["stones", "unlock"]       ## these stay until somebody clicks

var mode := ""
var left := 0.0
var total := 1.0
var sim: RunSim
var slot := 0
var names: Array = []
var tip := ""
var queue: Array[Dictionary] = []
var found: Array[Dictionary] = []           ## stones on the page, every kind once: id, was, tier, gold, more


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func start(run: RunSim, called: Array) -> void:
	sim = run
	names = called
	tip = TIPS.pick_random()
	_open("start", 2.6)


func finish(run: RunSim, seat := 0) -> void:
	sim = run
	slot = seat
	_open("won" if run.phase == RunSim.Phase.WON else "lost", 2.2)


func unlocks(list: Array[Dictionary]) -> void:
	queue = list.duplicate()
	if not queue.is_empty():
		_open("unlock", 1.0)
		mouse_filter = Control.MOUSE_FILTER_STOP


## The stones a run brought, all on one page. `list` as in Progress.found.
func stones(list: Array[Dictionary]) -> void:
	found = gathered(list)
	if not found.is_empty():
		_open("stones", 1.0)
		mouse_filter = Control.MOUSE_FILTER_STOP


## First the stones, a click later what was unlocked. Either may be empty.
func show_finds(finds: Array[Dictionary], fresh: Array[Dictionary]) -> void:
	if finds.is_empty():
		unlocks(fresh)
		return
	queue = fresh.duplicate()
	stones(finds)


## The same stone found twice becomes one: {id, was, tier, gold, more: how many count towards the next tier}.
static func gathered(list: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in list:
		var same := out.filter(func(o: Dictionary) -> bool: return o["id"] == d["id"])
		if same.is_empty():
			out.append({"id": d["id"], "was": d["was"], "tier": d["tier"], "gold": d["gold"], "more": 1 if int(d["gold"]) == 0 else 0})
		else:
			same[0]["tier"] = maxi(same[0]["tier"], d["tier"])
			same[0]["gold"] += d["gold"]
			same[0]["more"] += 1 if int(d["gold"]) == 0 else 0
	return out


## It is there until somebody clicks or presses a key.
func waiting() -> bool:
	return visible and mode in WAITS


func _open(what: String, seconds: float) -> void:
	mode = what
	left = seconds
	total = seconds
	show()
	queue_redraw()


func close() -> void:
	queue.clear()
	found.clear()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func _process(dt: float) -> void:
	if not visible:
		return
	left -= dt
	if left <= 0.0 and not mode in WAITS:
		hide()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		on()


## The page has been read. Not in its first moment: that click was meant for something else.
func on() -> void:
	if waiting() and total - left > 0.35:
		next()


func next() -> void:
	if mode == "stones":
		found.clear()
	else:
		queue.pop_front()
	if queue.is_empty():
		close()
	else:
		_open("unlock", 1.0)


func _draw() -> void:
	var a := clampf(left * 2.5, 0.0, 1.0) if not mode in WAITS else 1.0
	var t := total - left
	var mid := size * 0.5
	match mode:
		"start": _start(a, t, mid)
		"unlock": _unlock(t, mid)
		"stones": _stones(t, mid)
		_:
			var won := mode == "won"
			var tone := Look.GOLD if won else Color(0.9, 0.25, 0.25)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.04, 0.8 * a))
			var grow := 1.0 + 0.6 * exp(-t * 7.0)
			for n in 18:
				var way := Vector2.from_angle(n * TAU / 18.0 + t * 0.12)
				draw_colored_polygon(PackedVector2Array([mid, mid + way.rotated(-0.05) * 900.0, mid + way.rotated(0.05) * 900.0]), Color(tone, 0.07 * a))
			draw_texture_rect(Look.icon("trophy" if won else "kills"), Rect2(mid - Vector2(90, 220) * grow, Vector2(180, 180) * grow), false, Color(tone, a))
			Look.words(self, mid + Vector2(0, 60), "Zafer" if won else "Yenilgi", int(110 * grow), Color(tone, a), HORIZONTAL_ALIGNMENT_CENTER, Look.title(), 14)
			Look.words(self, mid + Vector2(0, 120), "%s devrildi" % Maps.LIST[sim.map]["boss"] if won else Perils.verdict(sim), 30, Color(Look.TEXT, a), HORIZONTAL_ALIGNMENT_CENTER, Look.plain())
			if not won:
				Look.words(self, mid + Vector2(0, 166), Perils.line(sim, slot), 26, Color(tone.lightened(0.35), a), HORIZONTAL_ALIGNMENT_CENTER, Look.plain())


## The map's name, everybody's portrait card, and a piece of advice.
func _start(a: float, t: float, mid: Vector2) -> void:
	var info := Maps.LIST[sim.map]
	var back := Look.art("map%d" % sim.map)
	var k := maxf(size.x / back.get_width(), size.y / back.get_height()) * (1.12 - 0.03 * t)
	draw_texture_rect(back, Rect2(mid - back.get_size() * k * 0.5, back.get_size() * k), false, Color(0.5, 0.52, 0.6, a))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.03, 0.45 * a))
	draw_texture_rect(Look.icon("map%d" % sim.map), Rect2(mid.x - 45, 96, 90, 90), false, Color(info["glow"], a))
	Look.words(self, Vector2(mid.x, 262), info["name"], 64, Color(Look.GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, Look.title(), 10)
	Look.words(self, Vector2(mid.x, 306), "%s   ·   %s   ·   10:00'da %s" % [Difficulty.NAMES[sim.level], Scenery.HOUR_NAMES[sim.map][Arena.hour_of(sim)], info["boss"]], 26, Color(Look.TEXT, a), HORIZONTAL_ALIGNMENT_CENTER, Look.plain())
	var n := sim.players.size()
	var gems := sim.players.any(func(p: PlayerState) -> bool: return p.stones() > 0)
	for i in n:
		var born := clampf(t * 4.0 - i * 0.35, 0.0, 1.0)
		var who := HeroInfo.LIST[sim.players[i].hero]
		var tone: Color = who["tone"]
		var r := Rect2(mid.x + (i - (n - 1) * 0.5) * 270.0 - 122, 370 + 40.0 * (1.0 - born), 244, 420 if gems else 380)
		var night := Color(0.015, 0.02, 0.035, a * born)
		draw_rect(r, night)
		Look.face(self, sim.players[i].hero, Rect2(r.position, Vector2(r.size.x, 300)), Color(1, 1, 1, a * born), 1.25)
		draw_polygon(PackedVector2Array([r.position + Vector2(0, 170), r.position + Vector2(r.size.x, 170), r.position + Vector2(r.size.x, 300), r.position + Vector2(0, 300)]), PackedColorArray([Color(night, 0.0), Color(night, 0.0), night, night]))
		draw_rect(r, Color(Look.EDGE.lerp(tone, 0.4), a * born), false, 2.5)
		draw_line(r.position + Vector2(40, 284), r.position + Vector2(r.size.x - 40, 284), Color(Look.EDGE, a * born), 1.5)
		var called: String = str(names[i]) if i < names.size() else ""
		var px := 28
		while px > 12 and Look.bold().get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x - 16.0:
			px -= 1
		Look.words(self, r.position + Vector2(122, 262), called, px, Color(Look.TEXT, a * born))
		Look.words(self, r.position + Vector2(122, 316), who["name"], 24, Color(tone, a * born), HORIZONTAL_ALIGNMENT_CENTER, Look.title())
		draw_texture_rect(Look.icon(Arsenal.HERO_WEAPON[sim.players[i].hero]), Rect2(r.position + Vector2(100, 328), Vector2(44, 44)), false, Color(tone, a * born))
		if gems:
			_carried(r.position + Vector2(122, 394), sim.players[i], a * born)
	Look.words(self, Vector2(mid.x, size.y - 110), tip, 25, Color(Look.DIM, a), HORIZONTAL_ALIGNMENT_CENTER, Look.plain())


## The stones somebody brings along in one row, those of E, a gap, those of R.
func _carried(at: Vector2, p: PlayerState, a: float) -> void:
	for n in p.sockets.size():
		var mid := at + Vector2((n - 2.5) * 33.0 + (-8.0 if n < Stones.SLOTS else 8.0), 0)
		if p.sockets[n] == &"":
			draw_arc(mid, 5.0, 0, TAU, 20, Color(Look.EDGE, 0.5 * a), 1.5, true)
			continue
		var tone := Look.tone(p.sockets[n])
		draw_circle(mid, 15.0, Color(0.01, 0.014, 0.024, a))
		draw_texture_rect(Look.picture(p.sockets[n]), Rect2(mid - Vector2(13, 13), Vector2(26, 26)), false, Color(1, 1, 1, a))
		draw_arc(mid, 15.0, 0, TAU, 32, Color(tone.darkened(0.25), a), 1.5, true)


static var _glow: GradientTexture2D


## A soft round light, to be tinted.
static func glow() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.width = 128
		_glow.height = 128
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(0.5, 0.0)
	return _glow


## Everything that fell, large, each in its own light.
func _stones(t: float, mid: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.016, 0.018, 0.036, 0.98))
	var n := found.size()
	var columns := n if n <= 5 else (ceili(n / 2.0) if n <= 14 else 7)
	var rows := ceili(float(n) / columns)
	var cell := Vector2(minf((size.x - 120.0) / columns, [330.0, 290.0, 236.0][rows - 1]), [440.0, 340.0, 244.0][rows - 1])
	var radius: float = [104.0, 74.0, 46.0][rows - 1] if n > 1 else 122.0
	var top := mid.y - cell.y * rows * 0.5 + 24.0
	draw_texture_rect(glow(), Rect2(mid - Vector2(size.x * 0.62, size.y * 0.66), Vector2(size.x * 1.24, size.y * 1.32)), false, Color(0.2, 0.19, 0.4, 0.3))
	var word := "Bir taş buldun" if n == 1 and int(found[0]["more"]) < 2 else "Bulduğun taşlar"
	Look.words(self, Vector2(mid.x, top - 84.0), word, 46, Color(Look.GOLD, minf(t * 4.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, Look.title(), 0)
	for side: float in [-1.0, 1.0]:
		var line := Rect2(mid.x, top - 47.0, side * 440.0, 2.0)
		draw_polygon(PackedVector2Array([line.position, Vector2(line.end.x, line.position.y), line.end, Vector2(line.position.x, line.end.y)]), PackedColorArray([Color(Look.GOLD, 0.7), Color(Look.GOLD, 0.0), Color(Look.GOLD, 0.0), Color(Look.GOLD, 0.7)]))
	for i in n:
		var row := i / columns
		var here := mini(n - row * columns, columns)
		var at := Vector2(mid.x + (i % columns - (here - 1) * 0.5) * cell.x, top + row * cell.y + radius + 24.0)
		_found(found[i], at, radius, cell.x - 26.0, rows, clampf(t * 3.0 - i * (0.22 if n <= 6 else 0.09), 0.0, 1.0), t + i * 0.9)
	var foot := minf(top + cell.y * rows + 46.0, size.y - 74.0)
	Look.words(self, Vector2(mid.x, foot), "Taşlarını lobide kahramanının E'sine ve R'sine takarsın", 23, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.plain(), 0)
	Look.words(self, Vector2(mid.x, foot + 44.0), "Devam etmek için tıkla", 24, Color(Look.TEXT, 0.72 + 0.22 * sin(t * 2.2)), HORIZONTAL_ALIGNMENT_CENTER, Look.plain(), 0)


## One of them: the gem, its name, what this find has changed, and with room enough what it does.
func _found(d: Dictionary, at: Vector2, radius: float, room: float, rows: int, born: float, t: float) -> void:
	if born <= 0.0:
		return
	var id: StringName = d["id"]
	var tone := Look.tone(id)
	var grown := 1.0 - pow(1.0 - born, 3.0)
	var special := int(d["was"]) == 0 or int(d["tier"]) > int(d["was"])
	var wide := radius * (1.85 if special else 1.55)        # its light on the dark behind it, stronger for news
	draw_texture_rect(glow(), Rect2(at - Vector2(wide, wide), Vector2(wide, wide) * 2.0), false, Color(tone, (0.5 if special else 0.28) * born))
	if special:
		for k in 9:                         # a few slow rays that fade out
			var way := Vector2.from_angle(k * TAU / 9.0 + t * 0.07)
			var long := radius * (1.5 + 0.16 * sin(t * 0.9 + k * 2.1))
			var out := Color(tone.lightened(0.4), 0.0)
			draw_polygon(PackedVector2Array([at, at + way.rotated(-0.11) * long, at + way.rotated(0.11) * long]), PackedColorArray([Color(out, 0.34 * born), out, out]))
	var px := radius * (0.72 + 0.28 * grown)
	var float_by := Vector2(0, sin(t * 1.3) * radius * 0.025)
	draw_texture_rect(Look.picture(id), Rect2(at + float_by - Vector2(px, px), Vector2(px, px) * 2.0), false, Color(1, 1, 1, born))
	var y := at.y + radius
	if born > 0.5:
		Look.tier_marks(self, Vector2(at.x, y + 14.0), [8.0, 7.0, 5.5][rows - 1], d["tier"], tone, Stones.TIERS)
	var called: String = Arsenal.LIST[id]["name"]
	var size_of := [29, 24, 19][rows - 1] as int
	while size_of > 13 and Look.title().get_string_size(Look.caps(called), HORIZONTAL_ALIGNMENT_LEFT, -1, size_of).x > room:
		size_of -= 1
	y += [60.0, 52.0, 40.0][rows - 1]
	Look.words(self, Vector2(at.x, y), called, size_of, Color(tone.lightened(0.35), born), HORIZONTAL_ALIGNMENT_CENTER, Look.title(), 0)
	y += [33.0, 28.0, 23.0][rows - 1]
	var line := news_of(d)
	Look.words(self, Vector2(at.x, y), line, [23, 20, 17][rows - 1], Color(Look.GOLD if special else Look.TEXT, born), HORIZONTAL_ALIGNMENT_CENTER, null, 0)
	if rows < 3:
		_middle(Vector2(at.x, y + [34.0, 27.0][rows - 1]), Arsenal.LIST[id]["text"], [20, 17][rows - 1], room, Color(Look.DIM, born))


## What a find has changed: "Yeni taş", "II. kademe", "+1 (2/3)" on the way to the next tier, or gold for one too many.
static func news_of(d: Dictionary) -> String:
	var parts: Array[String] = []
	var tier: int = d["tier"]
	if int(d["was"]) == 0:
		parts.append("Yeni taş")
	if tier > maxi(int(d["was"]), 1):
		parts.append("%s. kademe" % Stones.ROMAN[tier])
	if parts.is_empty() and int(d["more"]) > 0:
		parts.append("+%d  (%d/%d)" % [d["more"], Progress.copies(d["id"]), Stones.NEED[mini(tier, Stones.TIERS - 1)]])
	if int(d["gold"]) > 0:
		parts.append("+%d altın" % d["gold"])
	return "  ·  ".join(parts)


## Lines around a middle, in the plain font.
func _middle(at: Vector2, what: String, px: int, room: float, tint: Color) -> void:
	var font := Look.plain()
	draw_multiline_string(font, at - Vector2(room * 0.5, 0), what, HORIZONTAL_ALIGNMENT_CENTER, room, px, -1, tint)
	if Look.written != null:
		Look.written.append([Rect2(at.x - room * 0.5, at.y - px * 0.72, room, font.get_multiline_string_size(what, HORIZONTAL_ALIGNMENT_CENTER, room, px).y - px * 0.4), what, self])


func _unlock(t: float, mid: Vector2) -> void:
	if queue.is_empty():
		return
	var d := queue[0]
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.05, 0.94))
	draw_line(Vector2(0, mid.y - 270), Vector2(size.x, mid.y - 270), Look.EDGE, 2.0)
	draw_line(Vector2(0, mid.y + 270), Vector2(size.x, mid.y + 270), Look.EDGE, 2.0)
	Look.words(self, Vector2(mid.x, mid.y - 300), d["name"], 40, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	Look.words(self, Vector2(mid.x, mid.y - 225), d["text"], 26, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.plain())
	for n in 14:
		var way := Vector2.from_angle(n * TAU / 14.0 + t * 0.25)
		draw_colored_polygon(PackedVector2Array([mid - Vector2(0, 40), mid - Vector2(0, 40) + way.rotated(-0.07) * 230.0, mid - Vector2(0, 40) + way.rotated(0.07) * 230.0]), Color(1.0, 0.8, 0.35, 0.12))
	var grow := 1.0 + 0.5 * exp(-t * 9.0)
	var id: StringName = d.get("open", &"")
	var prize := Progress.prize(id)
	var icon := Look.icon(prize["icon"] if id != &"" else "chest")
	var tone: Color = prize["tone"]
	var r := Rect2(mid - Vector2(95, 135) * grow, Vector2(190, 190) * grow)
	draw_rect(r, Color(0.05, 0.05, 0.08))
	draw_rect(r, tone, false, 3.0)
	if str(id).begins_with("hero"):
		Look.face(self, int(str(id).trim_prefix("hero")), r, Color.WHITE, 2.1)
		draw_rect(r, tone, false, 3.0)
	else:
		draw_texture_rect(icon, r.grow(-18), false, tone.lightened(0.25))
	var what: String = prize["full"]
	Look.words(self, Vector2(mid.x, mid.y + 118), what, 36, tone, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	if what != "":
		Look.words(self, Vector2(mid.x, mid.y + 152), "Açıldı", 22, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.plain())
	Look.words(self, Vector2(mid.x, mid.y + 205), "+%d altın" % d["gold"], 28, Look.GOLD)
	Look.words(self, Vector2(mid.x, mid.y + 320), "Devam etmek için tıkla" + ("  (%d kaldı)" % (queue.size() - 1) if queue.size() > 1 else ""), 24, Color(Look.TEXT, 0.6 + 0.4 * sin(t * 4.0)), HORIZONTAL_ALIGNMENT_CENTER, Look.plain())

