class_name Hud
extends Control
## Always-on readouts, drawn in one go: hero panel, clock, quest, bosses, map, bars over heads, who is talking.

const GOLD := Look.GOLD
const TEXT := Look.TEXT
const DIM := Look.DIM
const PANEL := Look.PANEL
const HINT := "WASD hareket   ·   Fare nişan   ·   %s (6. seviye)   ·   C otomatik nişan   ·   Tab evrimler ve güçler   ·   Esc duraklat"
const HINT_SECONDS := 14.0
const TOAST_SECONDS := 3.2
const NEWS := {
	&"wave": ["%w. dalga", "Sürü geliyor"],
	&"breath": ["Dalga bitti", "Arkası gelmiyor: kalanları temizle"],
	&"friend_down": ["Bir arkadaşın düştü", "Yanına git, onu kaldır"],
	&"back_up": ["Yeniden ayakta!", ""],
	&"reborn": ["Anka küllerinden doğdu", "Bu güç bir daha çalışmaz"],
	&"boss_coming": ["Sürü dağılıyor...", ""],
	&"boss_here": ["%s", "%k  ·  burada sürü yok, yalnızca o var"],
	&"boss_angry": ["%s kızdı", "İkinci evre: yeni saldırıları var"],
	&"boss_furious": ["%s öfkeden deliye döndü", "Son evre: saldırıları sıklaşıyor"],
	&"rite_done": ["Şart yerine geldi!", "Kral sersemledi, şimdi vur"],
	&"rite_failed": ["Şart yerine gelmedi", "Bir sonrakinde ekrandaki yazıyı izle"],
	&"windgate": ["Rüzgâr Kapısı", "Rüzgâr herkesi bulutların üstünden uçuruyor"],
	&"lighthouse": ["Fener uyandı!", "Işığı döndükçe sürüyü yakıyor"],
	&"clockhand": ["Büyük yelkovan dönüyor!", "Yoluna çıkanı biçiyor"],
	&"fairyring": ["Peri halkası uyandı", "Sürü dansa kalktı, dövüşmüyor"],
	&"greatbell": ["Büyük Çan çaldı", "Her vuruşu sürüyü ezip sersemletiyor"],
	&"boss_enraged": ["%s çıldırdı", "Acele et, kıyamet yaklaşıyor"],
	&"boss_dead": ["%s devrildi", ""],
	&"doom": ["Kıyamet geliyor", "Onu hemen devir, yoksa kimse kurtulamaz"],
	&"flood": ["Alev çemberi kapanıyor!", "Ortada kal, kenarlar yanıyor"],
	&"seal_here": ["Kadim mühür belirdi", "Mavi çembere gir, mührü uyandır ve kralı sersemlet"],
	&"seal_broken": ["Mühür uyandı!", "Kral sersemledi, şimdi vur"],
	&"warlord_here": ["Kara Şövalye geldi", "Yerdeki kırmızı izlerden kaç, sandığını al"],
	&"warlord_dead": ["Kara Şövalye düştü", ""],
	&"ring": ["Etrafın sarılıyor", "Bir yerden yarıp çık"],
	&"stampede": ["%p akını!", ""],
	&"tower_boon": ["Komutanın kulesi", "Mavi kulenin çemberinde dur, geçici bir güç kazan"],
	&"tower_task": ["Bilgenin kulesi", "Sarı kulenin çemberinde dur, görevi başlat"],
	&"tower_trial": ["Lanetli kule", "Mor kulenin çemberinde dur, sınama başlasın"],
	&"tower_gone": ["Kule yıkıldı", ""],
	&"quest_done": ["Görev tamamlandı", "Kadim bir güç kazandın"],
	&"trial_done": ["Sınama geçildi", "Ruh küresi, sandıklar ve altın seni bekliyor"],
	&"quest_failed": ["Başaramadın", "Bir sonrakine hazır ol"],
	&"quest_cut": ["Görev yarım kaldı", "Kral geliyor"],
	&"fountain": ["Ulu Çeşme taştı", "Herkes iyileşti"],
	&"runes": ["Buz Rünü uyandı", "Sürü dondu"],
	&"powder": ["Barut fıçısı belirdi", "Al ve ortadaki Mancınık'a taşı"],
	&"trebuchet": ["Mancınık ateşliyor!", ""]}

var sim: RunSim
var slot := 0
var auto_aim := false
var details := false            ## Tab is held
var names: Array = []
var shown_hp := 100.0
var hurt := 0.0
var shown_boss: Dictionary[int, float] = {}     ## uid (0 = the king) -> where the pale part of his bar is
var shown_xp := 0.0
var toast := ["", ""]
var toast_left := 0.0
var toast_next: Array = []     ## what is said after this one, when two things happen at once
var rite_age := 0.0             ## seconds since a king began to demand something
var lost_line := false          ## nothing has come from the host for a while
var finds: Array[Dictionary] = []           ## stones that fell for me: id, fresh, age (below 0: still to come), place from below
var friend_finds: Array[Dictionary] = []    ## and for friends: slot, ids, age, place
static var pocket := Rect2()    ## where those cards lie at the moment, see busy()
var vignette := ColorRect.new()
var vignette_mat := ShaderMaterial.new()
var age := 0.0
var place := ""                 ## the name of the place I have just walked into for the first time
var place_left := 0.0
var places_seen: Array = []
var places_of: RunSim
var legend: RunSim              ## the run in which I have been told about my wings (see Glory)
var view: RunView               ## for places on the screen
var gray := ColorRect.new()
var dark := ColorRect.new()
var speaker := {}
var speech := ""
var speech_left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for made: Array in [[gray, "gray"], [dark, "dark"]]:
		var c: ColorRect = made[0]
		c.material = ShaderMaterial.new()
		(c.material as ShaderMaterial).shader = load("res://view/shaders/%s.gdshader" % made[1])
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.show_behind_parent = true
		c.visible = false
		add_child(c)
	vignette_mat.shader = load("res://view/shaders/vignette.gdshader")
	vignette.material = vignette_mat
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.show_behind_parent = true
	add_child(vignette)


func note_hurt(amount: float) -> void:
	if amount > 0.0:
		hurt = minf(hurt + 0.35, 1.0)


func _process(dt: float) -> void:
	if sim == null:
		return
	var p := sim.players[slot]
	age += dt
	shown_hp = lerpf(shown_hp, p.hp, 1.0 - exp(-10.0 * dt))
	var xp := float(p.xp) / p.xp_needed()
	shown_xp = lerpf(shown_xp, xp, 1.0 - exp(-12.0 * dt)) if xp >= shown_xp else xp
	hurt = move_toward(hurt, 0.0, dt * 1.6)
	toast_left = maxf(toast_left - dt, 0.0)
	if toast_left <= 0.0 and not toast_next.is_empty():
		_tell(toast_next[0], toast_next[1])
	rite_age += dt
	_age_finds(dt)
	_find_place(p, dt)
	if toast_left <= 0.0 and legend != sim and Glory.evolved(p) == 3:
		legend = sim
		Sounds.ui(&"rise")
		_tell("Efsane oldun", "Silahın, E'n ve R'n evrimleşti, kanatların açıldı")
	speech_left = maxf(speech_left - dt, 0.0)
	_veils(p, dt)
	var low := 0.35 if p.alive and p.hp < p.max_hp * 0.3 else 0.0
	vignette_mat.set_shader_parameter("strength", maxf(hurt * 0.7, low))
	queue_redraw()


var _gray := 0.0
var _dark := 0.0


## Colour drains away while I am down; darkness closes in during its trial.
func _veils(p: PlayerState, dt: float) -> void:
	_gray = move_toward(_gray, 1.0 if not p.alive and not watching() and sim.phase != RunSim.Phase.WON else 0.0, dt * 2.5)
	gray.visible = _gray > 0.0
	(gray.material as ShaderMaterial).set_shader_parameter("strength", _gray)
	var night := sim.quest != null and sim.quest.taken and sim.quest.kind == Quest.DARK
	_dark = move_toward(_dark, 1.0 if night else 0.0, dt * 1.2)
	dark.visible = _dark > 0.0
	if dark.visible and _placed():
		var m := dark.material as ShaderMaterial
		m.set_shader_parameter("centre", view.camera.unproject_position(view.heroes[view.eye()].position + Vector3(0, 0.8, 0)) / size)
		m.set_shader_parameter("aspect", size.x / size.y)
		m.set_shader_parameter("radius", Quest.DARK_SIGHT * 0.062)
		m.set_shader_parameter("strength", _dark * 0.97)


## I am down and look at a friend instead.
func watching() -> bool:
	return _placed() and view.eye() != slot


func _placed() -> bool:
	return view != null and is_instance_valid(view) and view.heroes.size() == sim.players.size()


func _draw() -> void:
	if sim == null:
		return
	var p := sim.players[slot]
	var w := size.x
	var h := size.y
	Look.noting = self
	Look.whose = slot
	Look.spots.clear()
	if view and view.veil() > 0.0:       # on the way to the king's place
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.02, view.veil()))
	if _placed():
		_heads()
	_top(w, p)
	_bosses(w)
	_quest(w)
	_burning(w, h, p)
	_hero_panel(Vector2(w * 0.5, h), p)
	_map(Rect2(w - 236, h - 236, 216, 216))
	_banner(w)
	_place_name(w)
	_speech(h)
	_finds(w, h)
	if lost_line:
		_text(Vector2(w * 0.5, 210), "Bağlantı bekleniyor...", 30, Color(1.0, 0.6, 0.4))
	if sim.time < HINT_SECONDS and not details:
		_hints(w, h, HeroInfo.LIST[p.hero])
	if details:
		BuildPanel.draw(self, sim, slot, names, view.sides if view else Sides.new())


## Why my health runs out although nobody strikes me, and that a ring far away does not hold me.
func _burning(w: float, h: float, p: PlayerState) -> void:
	var q := sim.quest
	var line := ""
	if p.alive and p.pos.length() > sim.closing:
		line = "Alevlerin içindesin, ortaya koş!"
	elif q and q.outside(sim, slot):
		line = "Çemberin dışındasın, canın eriyor. Geri dön!"
	if line != "":
		Look.words(self, Vector2(w * 0.5, h * 0.5 + 150), line, 28, Look.RED.lightened(0.15 + 0.2 * sin(age * 9.0)), HORIZONTAL_ALIGNMENT_CENTER, Look.bold(), 10)
	elif q and q.taken and q.kind in [Quest.SIEGE, Quest.CHAIN] and p.alive and not q.bound & (1 << slot):
		Look.words(self, Vector2(w * 0.5, h * 0.5 + 150), "Uzaktasın, bu çember seni bağlamıyor", 22, DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.plain(), 7)


## Where something already stands, for whatever else wants to write on the screen. With `mine` also what is said above
## that player's own panel.
static func busy(run: RunSim, size: Vector2, mine := -1) -> Array[Rect2]:
	var w := size.x
	var out: Array[Rect2] = [Rect2(w * 0.5 - 210, 0, 420, 100), Rect2(w - 330, 0, 330, 70), Rect2(w - 244, size.y - 244, 244, 244), Rect2(w * 0.5 - 374, size.y - 176, 748, 176)]
	if run.quest:
		out.append(Rect2(w * 0.5 - 250, 76, 500, 76) if run.quest.taken else Rect2(w * 0.5 - 170, 76, 340, 58))
	var bars := 1 if run.boss else knights(run).size()
	if bars > 0:
		out.append(Rect2(w * 0.5 - 482, 163.0 if run.quest else 91.0, 964, 50.0 * bars + (22.0 if run.boss else 0.0)))
	if run.boss and run.boss.rite:
		out.append(Rect2(w * 0.5 - 400, 174, 800, 104))
	if mine >= 0:
		var p := run.players[mine]
		if pocket.has_area():
			out.append(pocket)
		if p.boon != &"" or Upgrades.due(p):
			out.append(Rect2(w * 0.5 - 246, size.y - 236, 310, 60))
		if p.carrying != &"" or p.sacks > 0:
			out.append(Rect2(w * 0.5 - 190, size.y - 274, 380, 34))
	return out


func _hints(w: float, h: float, who: Dictionary) -> void:
	var a := clampf(HINT_SECONDS - sim.time, 0.0, 1.0)
	var lines := [HINT % who["keys"], "Pasif, " + str(who["passive"])]
	var wide := 0.0
	for l: String in lines:
		wide = maxf(wide, Look.plain().get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 56)
	Look.panel(self, Rect2(w * 0.5 - wide * 0.5, h - 318, wide, 86), 12.0, Color(PANEL, 0.8 * a), Color(Look.EDGE, a))
	Look.words(self, Vector2(w * 0.5, h - 284), lines[0], 22, Color(TEXT, a), HORIZONTAL_ALIGNMENT_CENTER, Look.plain())
	Look.words(self, Vector2(w * 0.5, h - 250), lines[1], 22, Color(who["special"], a), HORIZONTAL_ALIGNMENT_CENTER, Look.plain())


## Name, level and health over every player, and health over the giants, one notch per tenth.
func _heads() -> void:
	var cam := view.camera
	_gather_mends()
	var order := range(sim.players.size())      # mine last, so it lies over the others
	order.erase(view.eye())
	order.append(view.eye())
	lifts.resize(sim.players.size())
	var held: Array[Rect2] = []
	for i: int in range(order.size() - 1, -1, -1):          # mine stays over my head, the others make room, one above the other
		var who: int = order[i]
		if sim.players[who].gone or not sim.players[who].alive:
			continue
		var head := cam.unproject_position(view.heroes[who].position + Vector3(0, view.heroes[who].tall(), 0))
		var need := Rect2(head.x - 70, head.y - 22, 140, 38)
		for step in 16:
			if not held.any(func(r: Rect2) -> bool: return r.intersects(need)):
				break
			need.position.y -= 12.0
		held.append(need)
		lifts[who] = lerpf(lifts[who], head.y - 22 - need.position.y, 0.12)
	for i: int in order:
		var p := sim.players[i]
		if p.gone or not p.alive:
			continue
		var at := cam.unproject_position(view.heroes[i].position + Vector3(0, view.heroes[i].tall(), 0))
		at.y -= lifts[i]
		var tone: Color = HeroInfo.LIST[p.hero]["tone"]
		var bar := Rect2(at.x - 44, at.y, 104, 11)
		var mine := i == view.eye()
		if mine:                             # a pale frame, and the more is going on the clearer a point above it
			draw_rect(Rect2(at.x - 69, at.y - 8, 132, 27), Color(1, 1, 1, lerpf(0.35, 0.95, view.loud())), false, 2.5)
			_here(Vector2(at.x - 3, at.y - 26.0 - 4.0 * absf(sin(age * 3.0))), tone, lerpf(0.0, 1.0, view.loud()))
		Look.words(self, Vector2(at.x + 8, at.y - (12 if mine else 6)), names[i] if i < names.size() else "", 16, tone.lightened(0.3 if not mine else 0.6), HORIZONTAL_ALIGNMENT_CENTER, Look.plain(), 4)
		draw_rect(Rect2(at.x - 66, at.y - 5, 21, 21), Color(0.03, 0.03, 0.05, 0.9))
		_text(Vector2(at.x - 55.5, at.y + 11), str(p.level), 15, GOLD)
		var full := p.hp / p.max_hp
		Look.life(self, bar, p, Look.RED if full < 0.3 else (Color(0.3, 0.8, 0.35) if i == slot else Color(0.35, 0.65, 1.0)))
		_mend_numbers(i, bar.position + Vector2(bar.size.x + 8, 12))
	var h := sim.horde
	for t: int in [EnemyTypes.ELITE, EnemyTypes.WARLORD]:
		for i in range(t * Horde.SEG, t * Horde.SEG + h.count[t]):
			if h.state[i] != Horde.ALIVE:
				continue
			var most: float = giant_top.get(h.uid[i], 0.0)
			if h.hp[i] > most:
				most = h.hp[i]
				giant_top[h.uid[i]] = most
			var at := cam.unproject_position(Vector3(h.px[i], 1.95 * EnemyTypes.SCALE[t], h.pz[i]))
			if at.x < -80 or at.y < -40 or at.x > size.x + 80 or at.y > size.y + 40:
				continue
			var bar := Rect2(at.x - 70, at.y, 140, 12)
			Look.bar(self, bar, h.hp[i] / most, Color(0.85, 0.16, 0.2))
			for n in range(1, 10):
				draw_line(bar.position + Vector2(n * 14, 0), bar.position + Vector2(n * 14, 12 if n == 5 else 6), Color(0, 0, 0, 0.6), 1.5)
			_text(Vector2(at.x, at.y - 5), Look.thousands(h.hp[i]), 15, TEXT)


## A point over my own head.
func _here(at: Vector2, tone: Color, a: float) -> void:
	if a <= 0.02:
		return
	draw_colored_polygon(PackedVector2Array([at + Vector2(-31, -33), at + Vector2(31, -33), at + Vector2(0, 9)]), Color(0, 0, 0, 0.85 * a))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-22, -28), at + Vector2(22, -28), at + Vector2(0, 0)]), Color(tone.lerp(Color.WHITE, 0.55), a))


var lifts := PackedFloat32Array()    ## how far a name had to move up to clear another one
var giant_top: Dictionary[int, float] = {}

const MEND_SECONDS := 1.0           ## health is added up for so long, then it rises as one number
const MEND_LEAST := 3.0             ## less than this in that time is the usual slow recovery: nothing to show
const MEND_RISES := 1.15
var mends: Array[Dictionary] = []   ## slot, amount, born
var _mend_of: RunSim
var _mend_seen := PackedFloat32Array()      ## how much of PlayerState.mended has been dealt with
var _mend_since := PackedFloat32Array()
var _mend_at := 0.0


## Green numbers for health that comes back: holy ground reads "+8", not four times "+2". A big gift shows at once.
func _gather_mends() -> void:
	if _mend_of != sim or absf(sim.time - _mend_at) > 1.0:       # a new run, or somebody came back into one
		_mend_of = sim
		mends.clear()
		_mend_seen = PackedFloat32Array(sim.players.map(func(p: PlayerState) -> float: return p.mended))
		_mend_since.resize(sim.players.size())
		_mend_since.fill(sim.time)
	_mend_at = sim.time
	mends = mends.filter(func(m: Dictionary) -> bool: return sim.time - float(m["born"]) < MEND_RISES)
	for i in sim.players.size():
		var p := sim.players[i]
		var sum := p.mended - _mend_seen[i]
		if sum <= 0.0:
			_mend_seen[i] = p.mended             # the host's state may have corrected mine
			_mend_since[i] = sim.time
		elif sum >= p.max_hp * 0.1 or sim.time - _mend_since[i] >= MEND_SECONDS:
			_mend_seen[i] = p.mended
			_mend_since[i] = sim.time
			if sum >= MEND_LEAST:
				var last := mends.filter(func(m: Dictionary) -> bool: return m["slot"] == i and sim.time - float(m["born"]) < 0.4)
				if last.is_empty():
					mends.append({"slot": i, "amount": sum, "born": sim.time})
				else:
					last[0]["amount"] += sum


func _mend_numbers(slot_of: int, at: Vector2) -> void:
	for m in mends:
		if m["slot"] == slot_of:
			var age := clampf((sim.time - float(m["born"])) / MEND_RISES, 0.0, 1.0)
			var px := int(clampf(24.0 + float(m["amount"]) * 0.2, 24.0, 38.0) * (1.0 + 0.35 * maxf(1.0 - age * 7.0, 0.0)))
			Look.words(self, at + Vector2(0, -52.0 * age), "+%d" % roundi(m["amount"]), px, Color(0.4, 1.0, 0.42, minf((1.0 - age) * 3.5, 1.0)), HORIZONTAL_ALIGNMENT_LEFT, Look.bold(), 7)


## Somebody has something to say.
func _speech(h: float) -> void:
	if speech_left <= 0.0:
		return
	var a := clampf(speech_left * 3.0, 0.0, 1.0) * clampf((5.0 - speech_left) * 5.0, 0.0, 1.0)
	var box := Rect2(24.0 - 60.0 * (1.0 - a), h * 0.5 - 20, 470, 104)
	var tone: Color = speaker["tone"]
	Look.panel(self, box, 14.0, Color(0.04, 0.045, 0.08, 0.9 * a), Color(tone, a))
	var face := Rect2(box.position + Vector2(12, 12), Vector2(80, 80))
	draw_rect(face, Color(tone.darkened(0.75), a))
	draw_texture_rect(Look.icon(speaker["icon"]), face.grow(-8), false, Color(tone, a))
	draw_rect(face, Color(tone, a), false, 2.0)
	Look.words(self, box.position + Vector2(108, 32), speaker["name"], 20, Color(tone, a), HORIZONTAL_ALIGNMENT_LEFT)
	draw_multiline_string(Look.plain(), box.position + Vector2(108, 58), speech, HORIZONTAL_ALIGNMENT_LEFT, 350, 20, 2, Color(TEXT, a))


func talk(about: StringName) -> void:
	if not Talk.LINES.has(about):
		return
	var line: Array = Talk.LINES[about]
	speaker = Talk.WHO[line[0]]
	var choice: Array = line[1]
	if about == &"start":
		choice = choice + Talk.PLACE[sim.map] + Talk.PLACE[sim.map]
	speech = str(choice.pick_random()).replace("%p", Maps.LIST[sim.map]["pack"])
	speech_left = 5.0


## Clock in the middle; gold, kills and speed at the right.
func _top(w: float, p: PlayerState) -> void:
	var plate := Rect2(w * 0.5 - 92, -14, 184, 82)
	Look.panel(self, plate, 18.0)
	_text(Vector2(w * 0.5, 46), Look.clock(sim.time), 42, TEXT)
	_waves(Vector2(w * 0.5, 57))
	if sim.level > 0:
		_text(Vector2(w * 0.5 - 112, 34), Difficulty.NAMES[sim.level], 22, Look.RED, HORIZONTAL_ALIGNMENT_RIGHT)
	Look.panel(self, Rect2(w - 330, -12, 342, 54), 12.0)
	draw_texture_rect(Look.icon("gold"), Rect2(w - 314, 6, 28, 28), false, GOLD)
	_text(Vector2(w - 280, 30), Look.thousands(p.gold), 25, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	draw_texture_rect(Look.icon("kills"), Rect2(w - 180, 6, 28, 28), false, TEXT)
	_text(Vector2(w - 146, 30), Look.thousands(p.kills), 25, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	Look.words(self, Vector2(w - 14, 62), "%d düşman  ·  %d FPS" % [sim.horde.alive, Engine.get_frames_per_second()], 16, DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.plain())
	if sim.boss == null and sim.quest == null and sim.horde.count[EnemyTypes.WARLORD] == 0:
		var calm := sim.resting()
		Look.words(self, Vector2(w * 0.5, 92), _goal(), 22 if calm else 19, Look.GREEN if calm else DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.plain())


func _goal() -> String:
	if sim.time >= Waves.RUN_SECONDS:
		return "%s geliyor" % Maps.LIST[sim.map]["boss"]
	if sim.resting() and Waves.number(sim.time) < Waves.COUNT:
		return "Nefes al  ·  yeni dalga %s" % Look.clock(ceilf(Waves.WAVE - fmod(sim.time, Waves.WAVE)))
	return "%s'da %s geliyor" % [Look.clock(Waves.RUN_SECONDS), Maps.LIST[sim.map]["boss"]]


## Ten lights under the clock, one for each wave: gold behind us, red while it runs, green for the pause after it.
func _waves(at: Vector2) -> void:
	if sim.boss or sim.time >= Waves.RUN_SECONDS:
		return
	var now := Waves.number(sim.time)
	var t := fmod(sim.time, Waves.WAVE)
	for n in range(1, Waves.COUNT + 1):
		var r := Rect2(at.x - 79.0 + (n - 1) * 16.0, at.y, 14.0, 6.0)
		draw_rect(r.grow(1.0), Color(0, 0, 0, 0.7))
		if n < now:
			draw_rect(r, Color(GOLD, 0.75))
		elif n == now:
			var calm := t >= Waves.FIGHT
			draw_rect(r, Color(0.3, 0.27, 0.3))
			draw_rect(Rect2(r.position, Vector2(r.size.x * (1.0 - (t - Waves.FIGHT) / (Waves.WAVE - Waves.FIGHT) if calm else t / Waves.FIGHT), r.size.y)), Look.GREEN if calm else Look.RED)
		else:
			draw_rect(r, Color(0.2, 0.19, 0.22))


func _quest(w: float) -> void:
	var q := sim.quest
	if q == null:
		return
	var tone := QuestView.TINTS[q.family].lightened(0.25)
	var left := q.until - sim.time
	if not q.taken:
		var small := Rect2(w * 0.5 - 170, 76, 340, 44)
		Look.panel(self, small, 10.0, Color(0.05, 0.04, 0.07, 0.85), tone.darkened(0.3))
		Look.words(self, Vector2(w * 0.5 - 150, 105), ["Komutanın kulesi", "Bilgenin kulesi", "Lanetli kule"][q.family], 21, tone, HORIZONTAL_ALIGNMENT_LEFT)
		_text(Vector2(w * 0.5 + 154, 105), Look.clock(left), 21, Look.RED if left < 10.0 else DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		if q.hold > 0.0:
			Look.bar(self, Rect2(w * 0.5 - 160, 124, 320, 8), q.hold / Quest.TOWER_NEED, tone)
		return
	var box := Rect2(w * 0.5 - 250, 76, 500, 76)
	Look.panel(self, box, 12.0, Color(0.06, 0.045, 0.06, 0.88), tone.darkened(0.3))
	draw_texture_rect(Look.icon("quest%d" % q.kind), Rect2(box.position + Vector2(14, 14), Vector2(48, 48)), false, tone)
	var count := "%d / %d" % [int(q.progress), int(q.goal)]
	if q.kind in [Quest.HOLD, Quest.SIEGE, Quest.CHAIN, Quest.DARK]:
		count = "%d sn" % ceili(q.goal - q.progress)
	elif q.kind == Quest.WAVE:
		count = "Kaç!"
	Look.words(self, box.position + Vector2(76, 30), Quest.NAMES[q.kind], 21, tone, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	Look.bar(self, Rect2(box.position + Vector2(76, 42), Vector2(300, 16)), q.progress / q.goal, tone.darkened(0.1))
	_text(box.position + Vector2(386, 57), count, 19, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	if q.kind != Quest.DARK:              # there the seconds to last are all that matters
		_text(box.position + Vector2(484, 31), Look.clock(left), 21, Look.RED if left < 8.0 else DIM, HORIZONTAL_ALIGNMENT_RIGHT)


## Health of the king, or of the black knight and the executioner, across the top.
func _bosses(w: float) -> void:
	var y := 172.0 if sim.quest else 100.0
	if sim.boss and sim.victory_at == INF:
		var left := Boss.ENRAGE_AFTER - (sim.time - sim.boss.born)
		var note := "Çıldırmasına %s" % Look.clock(left) if left > 0.0 else "Kıyamete %s" % Look.clock(sim.boss.doom_in(sim.time))
		if sim.time < sim.boss.stunned_until:
			note = "Sersemledi!"
		_boss_bar(w, y, 0, Maps.LIST[sim.map]["boss"], sim.horde.hp[Boss.INDEX] / sim.boss.max_hp, KING_TONES[sim.map], note)
		if sim.boss.rite:
			_rite(w, y + 74)
		return
	shown_boss.erase(0)
	for g in knights(sim):
		_boss_bar(w, y, g["uid"], g["name"], g["share"], Color(0.42, 0.1, 0.42) if g["uid"] == sim.slayer else Color(0.55, 0.08, 0.12), "")
		y += 50.0


## The black knight and the executioner, whoever of them stands: uid, name, share of health.
static func knights(run: RunSim) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var from := EnemyTypes.WARLORD * Horde.SEG
	for i in range(from, from + run.horde.count[EnemyTypes.WARLORD]):
		if run.horde.state[i] == Horde.ALIVE:
			var slayer := run.horde.uid[i] == run.slayer
			out.append({"uid": run.horde.uid[i], "name": Perils.LIST[&"slayer" if slayer else &"warlord"], "share": run.horde.hp[i] / (run.slayer_health if slayer else run.warlord_health)})
	return out


func _boss_bar(w: float, y: float, id: int, called: String, share: float, tone: Color, note: String) -> void:
	shown_boss[id] = lerpf(shown_boss.get(id, 1.0), share, 0.12)
	var bar := Rect2(w * 0.5 - 400, y, 800, 26)
	var angry := sim.boss != null and sim.boss.furious
	if angry:                            # his blood boils
		tone = tone.lerp(Color(1.0, 0.16, 0.1), 0.45 + 0.25 * sin(age * (11.0 if sim.boss.enraged else 6.0)))
	Look.panel(self, bar.grow(9), 12.0)
	Look.bar(self, bar, share, tone, shown_boss[id])
	var end := bar.position.x + bar.size.x * clampf(share, 0.0, 1.0)
	draw_polygon(PackedVector2Array([Vector2(maxf(end - 60.0, bar.position.x), y), Vector2(end, y), Vector2(end, y + 26), Vector2(maxf(end - 60.0, bar.position.x), y + 26)]), PackedColorArray([Color(1, 1, 1, 0), Color(1, 0.95, 0.85, 0.4), Color(1, 0.95, 0.85, 0.4), Color(1, 1, 1, 0)]))
	for side: float in [-1.0, 1.0]:
		_diamond(Vector2(w * 0.5 + side * 411.0, y + 13), 11.0, Color(0.06, 0.05, 0.08), GOLD)
	if sim.boss:                         # at each of these marks he demands something, and the next phase begins
		for n in Boss.GATES.size():
			_diamond(Vector2(bar.position.x + bar.size.x * Boss.GATES[n], y + 29), 7.0, Look.RED if sim.boss.stage > n else Color(0.1, 0.08, 0.05), GOLD)
	var crest := Vector2(bar.position.x - 44, y + 13)
	var wide := 20.0 if sim.boss else 13.0           # two of the others may stand one below the other
	_diamond(crest, wide * 1.85, Color(0.05, 0.045, 0.07, 0.96), GOLD)
	draw_texture_rect(Look.icon("quest%d" % Quest.SLAYER if id == sim.slayer and id != 0 else "boss"), Rect2(crest - Vector2(wide, wide * 1.05), Vector2(wide, wide) * 2.0), false, GOLD if not angry else Look.RED.lightened(0.2))
	Look.words(self, Vector2(w * 0.5, y + 21), called, 21, TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	if note != "":
		Look.words(self, Vector2(w * 0.5, y + 60), note, 21, Look.RED if sim.boss and sim.boss.enraged else TEXT.darkened(0.1), HORIZONTAL_ALIGNMENT_CENTER, Look.plain(), 7)


const KING_TONES: Array[Color] = [Color(0.75, 0.1, 0.16), Color(0.82, 0.38, 0.08), Color(0.15, 0.4, 0.88), Color(0.88, 0.26, 0.05), Color(0.35, 0.5, 0.95), Color(0.05, 0.5, 0.5), Color(0.25, 0.55, 0.15), Color(0.8, 0.52, 0.12), Color(0.68, 0.02, 0.12)]


## What he demands right now: its name, what to do, how far it is and how long there is.
func _rite(w: float, y: float) -> void:
	var r := sim.boss.rite
	var tone := Look.GOLD if r.kind != Rite.SPREAD and r.kind != Rite.STILL else Color(1.0, 0.6, 0.35)
	var pop := 1.0 + 0.35 * clampf(1.0 - rite_age / 0.3, 0.0, 1.0)
	var line := r.text(Rite.living(sim).size())
	if r.kind == Rite.EYE:
		line += " (dışarıda %s sn hakkın%s var)" % [Arsenal.number(snappedf(maxf(Rite.EYE_ALLOWS * Rite.living(sim).size() - r.burnt, 0.0), 0.1)), "" if Rite.living(sim).size() == 1 else "ız"]
	var wide := maxf(Look.plain().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 120.0, 520.0)
	var box := Rect2(w * 0.5 - wide * 0.5, y, wide, 104)
	Look.panel(self, box, 14.0, Color(0.05, 0.035, 0.06, 0.74), tone)          # the king may stand behind it
	Look.words(self, Vector2(w * 0.5, y + 40), r.name(Rite.living(sim).size()), int(32 * pop), tone, HORIZONTAL_ALIGNMENT_CENTER, Look.title(), 8)
	_text(Vector2(w * 0.5, y + 70), line, 24, TEXT)
	var left := r.left(sim.time)
	var share := left / maxf(r.until - r.born, 0.1)
	Look.bar(self, Rect2(box.position + Vector2(60, 82), Vector2(wide - 120, 11)), share, Look.RED if left < 2.0 else tone)
	_text(box.position + Vector2(wide - 30, 94), str(ceili(left)), 24, Look.RED if left < 2.0 else TEXT)
	var said := ""
	match r.kind:
		Rite.SQUARES, Rite.COLOURS, Rite.SHARE, Rite.HIDE: said = "%d/%d" % [int(r.progress), int(r.goal)]
		Rite.ORBS: said = "%d/%d" % [int(r.progress), r.wanted()]
		Rite.RUNES, Rite.CHAINS: said = "%d/%d" % [int(r.progress), int(r.goal)]
		Rite.SHELL: said = "%%%d" % int(r.share() * 100.0)
	_text(box.position + Vector2(32, 94), said, 21, DIM)


func _diamond(at: Vector2, r: float, fill: Color, edge: Color) -> void:
	var shape := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	draw_colored_polygon(shape, fill)
	shape.append(shape[0])
	draw_polyline(shape, edge, 2.0, true)


## Portrait, E and R, weapons, passives, health and experience.
func _hero_panel(foot: Vector2, p: PlayerState) -> void:
	var who := HeroInfo.LIST[p.hero]
	var tone: Color = who["tone"]
	var left := foot.x - 370.0
	var box := Rect2(left + 40, foot.y - 128, 700, 142)
	Look.panel(self, box, 16.0)
	# Passives stand on top of the panel.
	for i in Arsenal.PASSIVE_SLOTS:
		var r := Rect2(box.end.x - 24 - (Arsenal.PASSIVE_SLOTS - i) * 46.0, box.position.y - 44, 40, 40)
		if i < p.passives.size():
			Look.slot(self, r, p.passives[i], p.rank(p.passives[i]))
		elif i >= p.passive_slots:
			Look.slot(self, r, &"", 0)
			draw_texture_rect(Look.icon("locked"), r.grow(-10), false, Color(0.5, 0.48, 0.45))
		else:
			Look.slot(self, r, &"", 0)
	var runes := p.ranks.keys().filter(func(id: StringName) -> bool: return Arsenal.kind(id) == Arsenal.Kind.RUNE)
	for i in runes.size():
		var r := Rect2(left + 128 + i * 40.0, box.position.y - 42, 34, 34)
		Look.note(self, r, runes[i], 1)
		draw_circle(r.get_center(), 18, Color(0.12, 0.09, 0.03))
		draw_arc(r.get_center(), 18, 0, TAU, 24, Color.from_hsv(fmod(age * 0.1 + i * 0.13, 1.0), 0.35, 1.0), 2.0, true)
		draw_texture_rect(Look.icon(runes[i]), r.grow(-5), false, Color(1.0, 0.95, 0.85))
	if p.boon != &"":
		var info: Dictionary = Boons.LIST[p.boon]
		var chip := Rect2(left + 128, box.position.y - 104, 300, 52)
		Look.note(self, chip, p.boon, 1)
		Look.panel(self, chip, 10.0, Color(0.05, 0.12, 0.25, 0.92), Look.BOON)
		draw_texture_rect(Look.icon(info["icon"]), Rect2(chip.position + Vector2(8, 7), Vector2(38, 38)), false, Color(0.75, 0.88, 1.0))
		_text(chip.position + Vector2(54, 25), info["name"], 19, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		Look.bar(self, Rect2(chip.position + Vector2(54, 33), Vector2(232, 9)), p.boon_left / (Boons.SECONDS * p.boon_time), Look.BOON)
	elif Upgrades.due(p) and not sim.throne:             # no chests where the king sits
		_text(Vector2(left + 128 + 163, box.position.y - 58), "EVRİM HAZIR: bir sandık bul", 21, Color(GOLD, 0.65 + 0.35 * sin(age * 5.0)))
	if p.carrying != &"" or p.sacks > 0:
		var what := "Barut fıçısı: Mancınık'a taşı" if p.carrying != &"" else "Çuval: %d / %d" % [p.sacks, Quest.SACKS_CARRIED]
		_text(Vector2(foot.x, box.position.y - 122), what, 22, Color(1.0, 0.7, 0.35))
	# Portrait with the passive's progress around it.
	var face := Vector2(left + 50, foot.y - 66)
	var on := Hero.of(p.hero).passive_on(p)
	Look.note(self, Rect2(face - Vector2(56, 56), Vector2(112, 112)), Care.PASSIVE, 1)
	draw_circle(face, 62, Color(0.03, 0.03, 0.05))
	draw_circle(face, 54, tone.darkened(0.72))
	Look.round_face(self, p.hero, face, 54, Color.WHITE if p.alive else Color(0.26, 0.26, 0.32))
	if not p.alive and sim.players.size() > 1:
		_text(face + Vector2(0, 17), str(ceili(p.returns_in)), 48, Color(1.0, 0.5, 0.45))
	draw_arc(face, 58, 0, TAU, 48, Look.EDGE, 7.0, true)
	var share := clampf(Hero.of(p.hero).passive_share(p), 0.0, 1.0)
	if share > 0.0:
		draw_arc(face, 58, -PI / 2, -PI / 2 + TAU * share, 48, who["special"], 9.0 if on else 6.0, true)
	draw_circle(face + Vector2(0, 54), 21, Color(0.03, 0.03, 0.05))
	draw_arc(face + Vector2(0, 54), 21, 0, TAU, 24, Look.EDGE, 2.5, true)
	_text(face + Vector2(0, 62), str(p.level), 24, GOLD)
	# E and R with their stones, and the weapons.
	var y := box.position.y + 7
	_ability(Rect2(left + 128, y, 58, 58), "E", Arsenal.HERO_SKILL[p.hero], p, p.skill_wait, p.skill_cooldown, true)
	_ability(Rect2(left + 196, y, 58, 58), "R", Arsenal.HERO_ULT[p.hero], p, p.ult_wait, p.ult_cooldown, p.level >= PlayerState.ULT_LEVEL)
	_gems(Rect2(left + 128, y, 58, 58), Stones.E, p)
	_gems(Rect2(left + 196, y, 58, 58), Stones.R, p)
	draw_line(Vector2(left + 270, y + 6), Vector2(left + 270, y + 58), Look.EDGE, 2.0)
	for i in Arsenal.WEAPON_SLOTS:
		var r := Rect2(left + 286 + i * 66.0, y, 58, 58)
		if i < p.weapons.size():
			Look.weapon(self, r, p, p.weapons[i])
		else:
			Look.slot(self, r, &"", 0)
	# Health and experience.
	var life := Rect2(left + 128, foot.y - 46, 596, 24)
	var full := clampf(p.hp / p.max_hp, 0.0, 1.0)
	var whole := Look.life(self, life, p, Color(0.8, 0.18, 0.18) if full < 0.3 else Color(0.25, 0.68, 0.3), shown_hp)
	for n in range(1, ceili(whole / 25.0)):
		var x := life.position.x + life.size.x * n * 25.0 / whole
		draw_line(Vector2(x, life.position.y), Vector2(x, life.position.y + (24 if n % 4 == 0 else 9)), Color(0, 0, 0, 0.45), 1.5)
	var rim := 10 if p.shield > 0.0 else 5         # light figures need a darker edge on the white of the shield
	Look.words(self, Vector2(life.get_center().x, life.position.y + 19), "%d / %d" % [ceili(p.hp), ceili(p.max_hp)], 20, TEXT, HORIZONTAL_ALIGNMENT_CENTER, null, rim)
	Look.words(self, Vector2(life.end.x - 8, life.position.y + 18), "+%s" % Arsenal.number(snappedf(p.regen, 0.1)), 16, Look.GREEN, HORIZONTAL_ALIGNMENT_RIGHT, null, rim)
	Look.bar(self, Rect2(left + 128, foot.y - 16, 596, 9), shown_xp, Color(0.55, 0.4, 1.0))
	Look.words(self, Vector2(box.end.x + 14, foot.y - 16), "C  Nişan: %s" % ("otomatik" if auto_aim else "fare"), 18, DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())


func _ability(r: Rect2, key: String, id: StringName, p: PlayerState, wait: float, cooldown: float, open: bool) -> void:
	Look.slot(self, r, id, p.rank(id), false)
	if key == "E" and p.charge_top > 1:
		# Several uses are saved up: a light for each; the shade is only for the next one.
		if p.charges < p.charge_top:
			Look.cooling(self, r, wait / cooldown, wait / p.recovery(Stones.E), 27 if p.charges == 0 else 21, 0.72 if p.charges == 0 else 0.45, p.charges == 0)
		if p.charges > 0:
			draw_rect(r, Color(GOLD, 0.6 + 0.4 * sin(age * 5.0)), false, 3.0)
		for n in p.charge_top:
			var at := Vector2(r.end.x - 9 - 13.0 * (p.charge_top - 1 - n), r.end.y - 9)
			draw_circle(at, 6.5, Color(0, 0, 0, 0.8))
			draw_circle(at, 4.5, GOLD if n < p.charges else Color(0.3, 0.28, 0.25))
		_text(r.position + Vector2(11, 17), key, 17, TEXT)
		return
	if not open:
		draw_rect(r, Color(0, 0, 0, 0.75))
		draw_texture_rect(Look.icon("locked"), r.grow(-16), false, DIM)
		_text(Vector2(r.get_center().x, r.end.y - 5), "Sv %d" % PlayerState.ULT_LEVEL, 15, DIM)
	elif wait > 0.0:
		Look.cooling(self, r, wait / cooldown, wait / p.recovery(Stones.E if key == "E" else Stones.R), 27, 0.72, true)
	else:
		draw_rect(r, Color(GOLD, 0.6 + 0.4 * sin(age * 5.0)), false, 3.0)
	_text(r.position + Vector2(11, 17), key, 17, TEXT if open else DIM)


## The stones of E or R along the lower edge of its box. One whose gift still runs glows.
func _gems(r: Rect2, part: int, p: PlayerState) -> void:
	var from := (part - 1) * Stones.SLOTS
	if p.sockets.slice(from, from + Stones.SLOTS).count(&"") == Stones.SLOTS:
		return
	for i in Stones.SLOTS:
		var id := p.sockets[from + i]
		var mid := Vector2(r.get_center().x + (i - 1) * 19.5, r.end.y + 6.5)
		if id == &"":
			draw_circle(mid, 3.5, Color(0, 0, 0, 0.55))
			draw_arc(mid, 3.5, 0, TAU, 14, Color(Look.EDGE, 0.45), 1.0, true)
			continue
		var runs := stone_runs(p, id)
		if runs:
			for n in 3:
				draw_circle(mid, 10.0 + n * 2.0, Color(Look.tone(id), 0.2 + 0.06 * sin(age * 3.5)))
		Look.socket(self, mid, 8.5, id, p.tiers[from + i], part, -1, 1.0 if runs else 0.0, false)


## What a stone gave with the last use of E or R has not run out yet.
static func stone_runs(p: PlayerState, id: StringName) -> bool:
	match id:
		&"tigereye": return p.keen_left[0] > 0.0
		&"amethyst": return p.keen_left[1] > 0.0
		&"jade": return p.jade_left > 0.0
		&"lapis": return p.rush_left > 0.0
		&"starstone": return p.star_left > 0.0
	return false


const FIND_SECONDS := 4.2
const FIND_APART := 0.35            ## several that fall at once come one after the other
const FINDS_SEEN := 3               ## the others wait until there is room
const FIND := Vector2(322, 78)
var _finds_of: RunSim


## Stones lie in `stones_fell` for one tick only. Called after every one of them, by announce().
func _gather_finds() -> void:
	for d in sim.stones_fell:
		var id: StringName = d["id"]
		var who := sim.players[d["slot"]]
		if d["slot"] == slot:
			var fresh := Stones.index(id) < who.owned.size() and who.owned[Stones.index(id)] == 0 and who.finds.count(id) == 1
			finds.append({"id": id, "fresh": fresh, "age": 0.0 if finds.is_empty() else minf(float(finds[-1]["age"]) - FIND_APART, 0.0), "place": float(mini(finds.size(), FINDS_SEEN - 1))})
			continue
		var with := friend_finds.filter(func(f: Dictionary) -> bool: return f["slot"] == d["slot"] and float(f["age"]) < 0.6)
		if with.is_empty():
			friend_finds.append({"slot": d["slot"], "ids": [id], "age": 0.0, "place": float(friend_finds.size())})
		else:
			with[0]["ids"].append(id)


## They wait while cards are chosen or Tab covers their corner: a find is only news once.
func _age_finds(dt: float) -> void:
	if _finds_of != sim:
		_finds_of = sim
		finds.clear()
		friend_finds.clear()
	if details or sim.phase == RunSim.Phase.CHOOSING:
		return
	for list: Array[Dictionary] in [finds, friend_finds]:
		for i in list.size():
			if i < (FINDS_SEEN if list == finds else Party.MAX_PLAYERS):
				list[i]["age"] += dt
				list[i]["place"] = lerpf(list[i]["place"], i, 1.0 - exp(-9.0 * dt))
			else:
				list[i]["age"] = maxf(list[i]["age"], -FIND_APART * (i - FINDS_SEEN + 1))       # then it will not be long
		while not list.is_empty() and float(list[0]["age"]) >= FIND_SECONDS:
			list.pop_front()


## What fell for me beside my own panel, the first one lowest, and above it a line for every friend who found something.
func _finds(w: float, h: float) -> void:
	pocket = Rect2()
	if (finds.is_empty() and friend_finds.is_empty()) or details or sim.phase == RunSim.Phase.CHOOSING:
		return
	var foot := Vector2(maxf(w * 0.5 - 390.0 - FIND.x, 12.0), h - 22.0)
	var above := 0.0
	for f in finds:
		if float(f["age"]) <= 0.0:
			continue
		var a := _shown(f["age"])
		var r := Rect2(foot - Vector2(40.0 * (1.0 - minf(float(f["age"]) * 5.0, 1.0)), FIND.y + float(f["place"]) * (FIND.y + 8.0)), FIND)
		above = maxf(above, foot.y - r.position.y + 8.0)
		_find(r, f, a)
		pocket = r if not pocket.has_area() else pocket.merge(r)
	for f in friend_finds:
		var r := Rect2(foot - Vector2(0, above + 30.0 + float(f["place"]) * 34.0), Vector2(FIND.x, 30))
		_friend_find(r, f, _shown(f["age"]))
		pocket = r if not pocket.has_area() else pocket.merge(r)


static func _shown(seconds: float) -> float:
	return clampf(seconds * 5.0, 0.0, 1.0) * clampf((FIND_SECONDS - seconds) * 2.5, 0.0, 1.0)


func _find(r: Rect2, f: Dictionary, a: float) -> void:
	var id: StringName = f["id"]
	var tone := Look.tone(id)
	Look.panel(self, r, 12.0, Color(0.03, 0.03, 0.055, 0.92 * a), Color(tone.darkened(0.2), a))
	var mid := r.position + Vector2(44, r.size.y * 0.5)
	draw_texture_rect(Curtain.glow(), Rect2(mid - Vector2(58, 58), Vector2(116, 116)).intersection(r.grow(-3)), false, Color(tone, 0.5 * a))
	var px := 31.0 * (1.0 + 0.5 * exp(-float(f["age"]) * 8.0))
	draw_texture_rect(Look.picture(id), Rect2(mid - Vector2(px, px), Vector2(px, px) * 2.0), false, Color(1, 1, 1, a))
	Look.words(self, r.position + Vector2(90, 30), "Yeni taş düştü" if f["fresh"] else "Taş düştü", 18, Color(tone.lightened(0.25), a), HORIZONTAL_ALIGNMENT_LEFT, Look.plain())
	var called: String = Arsenal.LIST[id]["name"]
	Look.words(self, r.position + Vector2(90, 59), called, _fitting(called, 25, r.size.x - 104.0), Color(TEXT, a), HORIZONTAL_ALIGNMENT_LEFT, Look.title())


func _friend_find(r: Rect2, f: Dictionary, a: float) -> void:
	var ids: Array = f["ids"]
	var called: String = str(names[f["slot"]]) if int(f["slot"]) < names.size() else "Oyuncu %d" % (int(f["slot"]) + 1)
	var what: String = Arsenal.LIST[ids[0]]["name"] if ids.size() == 1 else ""
	var px := 17
	while px > 12 and Look.plain().get_string_size(called + what, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x - 46.0 - ids.size() * 26.0:
		px -= 1
	r.size.x = 30.0 + ids.size() * 26.0 + Look.plain().get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + (Look.plain().get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 4.0 if what != "" else 0.0)
	draw_rect(r, Color(0.03, 0.03, 0.055, 0.78 * a))
	draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(HeroInfo.LIST[sim.players[f["slot"]].hero]["tone"], a))
	var x := r.position.x + 12.0
	x += Look.words(self, Vector2(x, r.position.y + 21), called, px, Color(HeroInfo.LIST[sim.players[f["slot"]].hero]["tone"], a), HORIZONTAL_ALIGNMENT_LEFT, Look.plain()) + 10.0
	for id: StringName in ids:
		draw_texture_rect(Look.picture(id), Rect2(x, r.position.y + 3, 24, 24), false, Color(1, 1, 1, a))
		x += 26.0
	if what != "":
		Look.words(self, Vector2(x + 4, r.position.y + 21), what, px, Color(TEXT, a), HORIZONTAL_ALIGNMENT_LEFT, Look.plain())


## The size at which a line in the title font fits into this room.
static func _fitting(what: String, px: int, room: float) -> int:
	while px > 14 and Look.title().get_string_size(Look.caps(what), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	return px


## The arena from above: friends, giants, loot, fountains, quest.
func _map(r: Rect2) -> void:
	Look.panel(self, r.grow(7), 14.0)
	var span := RunSim.ARENA * 2.0 if not sim.throne else 62.0      # the king's place is smaller
	if view and view.arena.chart:
		var full := view.arena.chart.get_size()
		draw_texture_rect_region(view.arena.chart, r, Rect2(full * (0.5 - 0.5 * span / (RunSim.ARENA * 2.0)), full * span / (RunSim.ARENA * 2.0)), Color(1, 1, 1, 0.94))
	else:
		draw_rect(r, Color((Maps.LIST[sim.map]["low"] as Color).lightened(0.04), 0.92))
	var put := func(at: Vector2) -> Vector2: return r.position + (at / span + Vector2(0.5, 0.5)) * r.size
	var h := sim.horde
	for rock in h.terrain.rocks:
		draw_circle(put.call(Vector2(rock.x, rock.y)), rock.z / span * r.size.x + 0.5, (Maps.LIST[sim.map]["stone"] as Color).lightened(0.12))
	for i in sim.structure.spots().size():
		var at: Vector2 = put.call(sim.structure.spots()[i])
		var ready := sim.time >= sim.structure.ready_at[i] if sim.map != Maps.DESERT else sim.time < sim.structure.firing_until
		draw_circle(at, 12, Color(0, 0, 0, 0.6))
		draw_texture_rect(Look.icon("site%d" % sim.map), Rect2(at - Vector2(10, 10), Vector2(20, 20)), false, GOLD if ready else DIM)
	for t in Horde.TYPES:
		var big := t >= EnemyTypes.ELITE
		for i in range(t * Horde.SEG, t * Horde.SEG + h.count[t], 1 if big else 3):
			if h.state[i] == Horde.ALIVE:
				var at: Vector2 = put.call(Vector2(h.px[i], h.pz[i]))
				if big:
					draw_circle(at, 6.0, Color(0, 0, 0, 0.8))
					draw_circle(at, 4.5, Color(0.8, 0.35, 1.0) if t == EnemyTypes.ELITE else Color(1.0, 0.15, 0.15))
				else:
					draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color(0.85, 0.3, 0.25, 0.65))
	for i in sim.loot.wells.size():
		var at: Vector2 = put.call(sim.loot.wells[i])
		var full := sim.time >= sim.loot.fountains[i]
		draw_circle(at, 9, Color(0.02, 0.15, 0.06) if full else Color(0.1, 0.1, 0.1))
		for bar: Rect2 in [Rect2(at - Vector2(6, 2), Vector2(12, 4)), Rect2(at - Vector2(2, 6), Vector2(4, 12))]:
			draw_rect(bar, Look.GREEN if full else Color(0.35, 0.4, 0.36))
	for d in sim.loot.items:
		var kind: int = d["kind"]
		if kind == Loot.POWDER:
			draw_texture_rect(Look.icon("keg"), Rect2((put.call(d["at"]) as Vector2) - Vector2(9, 9), Vector2(18, 18)), false, Color(1.0, 0.6, 0.25))
		elif kind == Loot.CHEST:
			draw_texture_rect(Look.icon("chest"), Rect2((put.call(d["at"]) as Vector2) - Vector2(9, 9), Vector2(18, 18)), false, GOLD)
		elif kind >= Loot.POTION:
			draw_rect(Rect2((put.call(d["at"]) as Vector2) - Vector2(2, 2), Vector2(4, 4)), Color(0.62, 0.46, 0.28) if kind == Loot.CRATE else Color(1.0, 0.7, 0.3))
	var goal := sim.quest.target() if sim.quest and sim.quest.taken else (sim.boss.seal if sim.boss else Vector2.INF)
	if sim.boss and sim.boss.rite:
		goal = sim.boss.rite.goal_of(sim, slot)
	if sim.quest:
		var at: Vector2 = put.call(sim.quest.tower)
		draw_circle(at, 9, Color(0, 0, 0, 0.7))
		draw_circle(at, 7, QuestView.TINTS[sim.quest.family])
	if not sim.throne:
		draw_rect(Rect2((put.call(sim.guide) as Vector2) - Vector2(3, 3), Vector2(6, 6)), Color(0.5, 0.75, 1.0))
	for at in QuestView.marks(sim.quest):
		draw_circle(put.call(at), 4.5, Color(0, 0, 0, 0.8))
		draw_circle(put.call(at), 3.5, Color(1.0, 0.55, 0.9) if sim.quest.kind == Quest.FAIRIES else GOLD)
	if sim.boss and sim.boss.rite:
		for m in sim.boss.rite.movers:
			if not m["done"] and sim.time >= float(m["from"]) - 1.0:
				draw_circle(put.call(m["at"]), 4.5, Color(0, 0, 0, 0.8))
				draw_circle(put.call(m["at"]), 3.5, Color(0.55, 0.95, 1.0))
	if goal != Vector2.INF:
		var beat := 6.0 + 2.5 * sin(age * 5.0)
		draw_arc(put.call(goal), beat, 0, TAU, 20, GOLD, 2.5, true)
	if sim.closing < INF:
		draw_arc(put.call(Vector2.ZERO), sim.closing / span * r.size.x, 0, TAU, 48, Look.RED, 2.5, true)
	for i in sim.players.size():
		var p := sim.players[i]
		if p.gone:
			continue
		var at: Vector2 = put.call(p.pos)
		draw_circle(at, 6.5 if i == slot else 5.0, Color.WHITE if i == slot else Color.BLACK)
		draw_circle(at, 4.5 if i == slot else 4.0, HeroInfo.LIST[p.hero]["tone"] if p.alive else Look.RED)


## Big short messages in the upper half of the screen.
func announce(news: Array[StringName]) -> void:
	_gather_finds()
	for n in news:
		if n == &"friend_down" and not sim.players[slot].alive:
			continue                     # the team display already says so, bigger
		talk(n)
		if n == &"rite":
			toast_left = 0.0             # his demand stands below his bar, _rite
			toast_next = []
			rite_age = 0.0
		if n == &"boon":
			_tell(Boons.LIST[sim.players[slot].boon]["name"], Boons.LIST[sim.players[slot].boon]["text"])
		elif n == &"quest_new" and sim.quest:
			_tell(Quest.NAMES[sim.quest.kind], Quest.TEXTS[sim.quest.kind])
		elif n == &"breath" and Waves.number(sim.time) == Waves.COUNT:
			_tell("Son dalga bitti", "%s yolda: iyileş ve hazırlan" % Maps.LIST[sim.map]["boss"])
		elif n == &"wave" and Waves.number(sim.time) == Waves.COUNT:
			_tell("Son dalga", NEWS[n][1])
		elif n == &"ult_unlocked":
			var said: PackedStringArray = str(HeroInfo.LIST[sim.players[slot].hero]["unlocked"]).split(": ")
			_tell(said[0], said[1] if said.size() > 1 else "")
		elif n == &"rite_failed" and sim.boss:
			_tell(NEWS[n][0], _why(sim.boss.failed, sim.boss.failed_by))
		elif n in NEWS:
			var said := [str(NEWS[n][0]).replace("%w", str(Waves.number(sim.time))).replace("%s", Maps.LIST[sim.map]["boss"]).replace("%p", Maps.LIST[sim.map]["pack"]), str(NEWS[n][1]).replace("%k", Kings.of(sim.map)["place"])]
			if n in [&"boss_angry", &"boss_furious", &"flood"] and (&"rite_failed" in news or &"rite_done" in news):
				toast_next = said            # first how his demand went
			else:
				_tell(said[0], said[1])


## What went wrong with his demand, and because of whom.
func _why(what: int, whom: int) -> String:
	if what < 0:
		return ""
	if sim.party() == 1 or whom == 1 << slot:
		return Rite.WHY_ME[what]
	if not Rite.WHY[what].contains("%s"):
		return Rite.WHY[what]
	var who := range(sim.players.size()).filter(func(i: int) -> bool: return whom & (1 << i) != 0).map(func(i: int) -> String: return str(names[i]) if i < names.size() else "Oyuncu %d" % (i + 1))
	return Rite.WHY[what] % ("Bazılarınız" if who.size() > 2 or who.is_empty() else " ve ".join(who))


func _tell(head: String, line: String) -> void:
	toast = [head, line]
	toast_left = TOAST_SECONDS
	toast_next = []


func say(line: String) -> void:
	_tell(line, "")


const PLACE_SECONDS := 3.4


## Once in every run the places of the map say what they are called.
func _find_place(p: PlayerState, dt: float) -> void:
	place_left = maxf(place_left - dt, 0.0)
	if places_of != sim:
		places_of = sim
		places_seen.clear()
		place_left = 0.0
	if not p.alive or sim.boss or toast_left > 0.0 or place_left > 0.0 or sim.time < 1.5 or sim.phase != RunSim.Phase.PLAYING:
		return
	for site: Dictionary in Maps.SITES[sim.map]:
		if not site["name"] in places_seen and p.pos.distance_to(site["at"]) < 7.5:
			places_seen.append(site["name"])
			place = site["name"]
			place_left = PLACE_SECONDS
			return


func _place_name(w: float) -> void:
	if place_left <= 0.0 or toast_left > 0.0 or sim.phase == RunSim.Phase.CHOOSING:
		return
	var a := clampf(place_left * 1.6, 0.0, 1.0) * clampf((PLACE_SECONDS - place_left) * 2.5, 0.0, 1.0)
	var y := 268.0
	var wide := Look.title().get_string_size(Look.caps(place), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x * 0.5
	Look.words(self, Vector2(w * 0.5, y), place, 32, Color(TEXT, a), HORIZONTAL_ALIGNMENT_CENTER, Look.title(), 9)
	for side: float in [-1.0, 1.0]:
		var from := Vector2(w * 0.5 + side * (wide + 22.0), y - 11.0)
		draw_polygon(PackedVector2Array([from, from + Vector2(side * 120.0, -1.0), from + Vector2(side * 120.0, 1.0), from + Vector2(0, 2)]), PackedColorArray([Color(GOLD, a), Color(GOLD, 0), Color(GOLD, 0), Color(GOLD, a)]))


## Where an announcement stands right now, or nothing.
func news_box() -> Rect2:
	if sim == null or toast_left <= 0.2 or toast.is_empty() or sim.phase == RunSim.Phase.CHOOSING:
		return Rect2()
	return Rect2(size.x * 0.5 - 330, _news_y(), 660, 104)


func _news_y() -> float:
	return (262.0 if sim.boss == null or sim.boss.rite == null else 300.0) if sim.players[slot].alive or watching() else 640.0      # up there stands how long I am down


func _banner(w: float) -> void:
	if toast_left <= 0.0 or sim.phase == RunSim.Phase.CHOOSING:
		return
	var a := clampf(toast_left * 2.5, 0.0, 1.0)
	var grow := 1.0 + 0.25 * clampf((toast_left - TOAST_SECONDS + 0.18) / 0.18, 0.0, 1.0)
	var px := int(36 * grow)
	var wide := maxf(Look.title().get_string_size(Look.caps(toast[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, Look.plain().get_string_size(toast[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x) + 180
	var y := _news_y()
	var tall := 104.0 if toast[1] != "" else 72.0
	var shade := PackedColorArray([Color(0, 0, 0, 0), Color(0.03, 0.02, 0.05, 0.85 * a), Color(0.03, 0.02, 0.05, 0.85 * a), Color(0, 0, 0, 0)])
	var l := w * 0.5 - wide * 0.5
	for k in 3:
		var x0: float = [l, l + 90, l + wide - 90][k]
		var x1: float = [l + 90, l + wide - 90, l + wide][k]
		draw_polygon(PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1, y + tall), Vector2(x0, y + tall)]), PackedColorArray([shade[k], shade[k + 1], shade[k + 1], shade[k]]))
	for edge: float in [y, y + tall]:
		draw_line(Vector2(l + 60, edge), Vector2(l + wide - 60, edge), Color(GOLD, 0.7 * a), 2.0)
	Look.words(self, Vector2(w * 0.5, y + 50), toast[0], px, Color(GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, Look.title(), 8)
	if toast[1] != "":
		Look.words(self, Vector2(w * 0.5, y + 86), toast[1], 23, Color(TEXT, a), HORIZONTAL_ALIGNMENT_CENTER, Look.plain())


func _text(at: Vector2, line: String, px: int, tint: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	Look.words(self, at, line, px, tint, align)


static func clock(seconds: float) -> String:
	return Look.clock(seconds)
