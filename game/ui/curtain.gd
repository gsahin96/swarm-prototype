class_name Curtain
extends Control
## Short full-screen pictures: who goes where when a run starts, victory or defeat when it ends, and what was unlocked.
## It never holds the game up and needs no answer, except for unlocks, which wait for a click.

const TIPS: Array[String] = ["Evrim yalnızca sandıktan çıkar. Silahın hazır olana kadar sandığı yerde bırakabilirsin.", "Kırmızı düşmanındır: çember dolunca vurur, dolmadan çık.",
		"Can çeşmeleri haritada yeşil artıyla görünür.", "Mavi kule kısa süreli güç, sarı kule kalıcı güç, mor kule sandık verir.", "Bir pasif birden çok silahı evrimleştirebilir. Tab tuşuyla bak.",
		"Tahta sandıkların üstüne yürü: altın, iksir, mıknatıs ya da ejder ateşi çıkar.", "Kral dövüşünde mavi mühür seni kurtarır: içinde üç saniye dur.",
		"Silahını, E'ni ve R'ni evrimleştirenin sırtında kanatlar açılır.", "Paladinin ışık kalesine düşman mermisi giremez. Dara düşen içeri koşsun.",
		"Ozanın yanında dur: her dördüncü ezgisi seni hızlandırır.", "Keşişin uçan tekmesi birikir. Hepsini birden harcama, birini kaçmaya sakla."]

var mode := ""
var left := 0.0
var total := 1.0
var sim: RunSim
var slot := 0
var names: Array = []
var tip := ""
var queue: Array[Dictionary] = []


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


func _open(what: String, seconds: float) -> void:
	mode = what
	left = seconds
	total = seconds
	show()
	queue_redraw()


func close() -> void:
	queue.clear()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func _process(dt: float) -> void:
	if not visible:
		return
	left -= dt
	if left <= 0.0 and mode != "unlock":
		hide()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and mode == "unlock" and total - left > 0.35:
		next()


func next() -> void:
	queue.pop_front()
	if queue.is_empty():
		close()
	else:
		_open("unlock", 1.0)


func _draw() -> void:
	var a := clampf(left * 2.5, 0.0, 1.0) if mode != "unlock" else 1.0
	var t := total - left
	var mid := size * 0.5
	match mode:
		"start": _start(a, t, mid)
		"unlock": _unlock(t, mid)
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
	for i in n:
		var born := clampf(t * 4.0 - i * 0.35, 0.0, 1.0)
		var who := HeroInfo.LIST[sim.players[i].hero]
		var tone: Color = who["tone"]
		var r := Rect2(mid.x + (i - (n - 1) * 0.5) * 270.0 - 122, 370 + 40.0 * (1.0 - born), 244, 380)
		var night := Color(0.015, 0.02, 0.035, a * born)
		draw_rect(r, night)
		Look.face(self, sim.players[i].hero, Rect2(r.position, Vector2(r.size.x, 300)), Color(1, 1, 1, a * born), 1.25)
		draw_polygon(PackedVector2Array([r.position + Vector2(0, 170), r.position + Vector2(r.size.x, 170), r.position + Vector2(r.size.x, 300), r.position + Vector2(0, 300)]), PackedColorArray([Color(night, 0.0), Color(night, 0.0), night, night]))
		draw_rect(r, Color(Look.EDGE.lerp(tone, 0.4), a * born), false, 2.5)
		draw_line(r.position + Vector2(40, 284), r.position + Vector2(r.size.x - 40, 284), Color(Look.EDGE, a * born), 1.5)
		Look.words(self, r.position + Vector2(122, 262), names[i] if i < names.size() else "", 28, Color(Look.TEXT, a * born))
		Look.words(self, r.position + Vector2(122, 316), who["name"], 24, Color(tone, a * born), HORIZONTAL_ALIGNMENT_CENTER, Look.title())
		draw_texture_rect(Look.icon(Arsenal.HERO_WEAPON[sim.players[i].hero]), Rect2(r.position + Vector2(100, 328), Vector2(44, 44)), false, Color(tone, a * born))
	Look.words(self, Vector2(mid.x, size.y - 110), tip, 25, Color(Look.DIM, a), HORIZONTAL_ALIGNMENT_CENTER, Look.plain())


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

