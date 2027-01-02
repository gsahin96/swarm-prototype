class_name Overlay
extends Control
## Dialogs over a running game: cards and pause. Everything between runs is in RoomScreen.

signal picked(index: int)
signal resumed
signal restarted
signal lobby_asked
signal left_asked
signal reroll_asked

const GUARD := 0.3        ## ignore clicks this long, so a fight does not pick a card by accident

var column := VBoxContainer.new()
var dim := ColorRect.new()
var cards := 0
var opened_at := 0
var beam_from := 0                  ## when the chest was opened, for its light
var beam := Control.new()
const CHEST_SECONDS := 0.65
var clock: Label                    ## seconds left to choose, in a party


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.015, 0.04, 0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	beam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beam.draw.connect(_draw_beam)
	add_child(beam)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 26)
	centre.add_child(column)
	hide()


func _open(title: String, subtitle: String) -> void:
	for c in column.get_children():
		column.remove_child(c)
		c.queue_free()
	cards = 0
	clock = null
	faces = null
	beam_from = 0
	beam.queue_redraw()
	opened_at = Time.get_ticks_msec()
	_label(column, title, 54, Hud.GOLD)
	(column.get_child(-1) as Label).add_theme_font_override("font", Look.title())
	_label(column, subtitle, 24, Hud.TEXT)
	show()


## Light bursts out of the chest before the card appears.
func _draw_beam() -> void:
	var t := (Time.get_ticks_msec() - beam_from) / 1000.0
	if beam_from == 0 or t > 1.6:
		return
	var mid := beam.size * 0.5
	var wide := 260.0 * minf(t * 5.0, 1.0) * (1.0 - smoothstep(1.0, 1.6, t))
	var fade := PackedColorArray([Color(1.0, 0.85, 0.45, 0.0), Color(1.0, 0.9, 0.6, 0.55), Color(1.0, 0.9, 0.6, 0.55), Color(1.0, 0.85, 0.45, 0.0)])
	for k in 2:
		var x0 := mid.x + (-wide if k == 0 else 0.0)
		var x1 := mid.x + (0.0 if k == 0 else wide)
		var c0 := fade[0 if k == 0 else 1]
		var c1 := fade[1 if k == 0 else 3]
		beam.draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, beam.size.y), Vector2(x0, beam.size.y)]), PackedColorArray([c0, c1, c1, c0]))
	var chest := 170.0 * (1.0 + 0.25 * sin(t * 30.0) * (1.0 - minf(t * 2.0, 1.0)))
	var alpha := 1.0 - smoothstep(0.4, 0.75, t)
	beam.draw_texture_rect(Look.icon("collector" if t > 0.25 else "chest"), Rect2(mid - Vector2(chest, chest) * 0.5, Vector2(chest, chest)), false, Color(1.0, 0.85, 0.45, alpha))
	for n in 26:
		var up := fposmod(n * 0.137 + t * (0.6 + 0.05 * (n % 5)), 1.0)
		beam.draw_circle(Vector2(mid.x + sin(n * 7.3) * wide * 0.8, beam.size.y * (1.0 - up)), 2.0 + n % 3, Color(1.0, 0.9, 0.6, 0.7 * (1.0 - up)))


func _process(_dt: float) -> void:
	if visible and beam_from > 0:
		beam.queue_redraw()


## Friends' faces under the cards: a tick for whoever has chosen.
func show_ready(sim: RunSim, names: Array) -> void:
	if sim.players.size() < 2 or not visible or sim.phase != RunSim.Phase.CHOOSING:
		return
	if faces == null or not is_instance_valid(faces):
		faces = HBoxContainer.new()
		faces.alignment = BoxContainer.ALIGNMENT_CENTER
		faces.add_theme_constant_override("separation", 26)
		column.add_child(faces)
	for c in faces.get_children():
		c.queue_free()
	for i in sim.players.size():
		var p := sim.players[i]
		if not p.gone:
			_label(faces, "%s  %s" % ["✔" if p.offers.is_empty() else "…", names[i] if i < names.size() else ""], 22, Look.GREEN if p.offers.is_empty() else Look.DIM)
			(faces.get_child(-1) as Label).autowrap_mode = TextServer.AUTOWRAP_OFF


var faces: HBoxContainer


func close() -> void:
	beam_from = 0
	cards = 0
	clock = null
	column.add_theme_constant_override("separation", 26)
	hide()


func show_offers(p: PlayerState, left := -1.0) -> void:
	var chest := p.offer_kind == &"chest"
	match p.offer_kind:
		&"rune": _open("Kadim Güç", "Bilgenin ödülü. Birini seç, tur boyunca seninle kalır")
		&"chest": _open("Sandıktan evrim çıktı!" if Upgrades.can_evolve(p, p.offers[0]) else "Sandık açıldı", "Tıkla ya da 1 tuşuna bas" if p.offers.size() == 1 else "Birini seç")
		_: _open("Seviye %d" % (p.level - p.pending_levels + 1), "Bir güçlendirme seç: tıkla ya da 1, 2, 3 tuşuna bas")
	if chest:
		beam_from = Time.get_ticks_msec()
	Sounds.ui((&"evolve" if Upgrades.can_evolve(p, p.offers[0]) else &"chest") if chest else (&"soul" if p.offer_kind == &"rune" else &"level"))
	if left >= 0.0:                          # above the cards: below them the panel of the hero shines through
		_label(column, "", 24, Hud.DIM)
		clock = column.get_child(-1)
		tell_time(left)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 34)
	column.add_child(row)
	cards = p.offers.size()
	for i in cards:
		var card := Card.new(p, p.offers[i], i)
		if chest:
			card.age -= CHEST_SECONDS
		card.pressed.connect(pick.bind(i))
		row.add_child(card)
	if cards == RunSim.OFFERS:
		var again := styled_button("Zar at  (%d)   ·   4" % p.rerolls)
		again.disabled = p.rerolls <= 0
		again.icon = Look.icon("dice")
		again.expand_icon = true
		again.custom_minimum_size = Vector2(250, 54)
		again.pressed.connect(func() -> void: reroll_asked.emit())
		column.add_child(again)


func tell_time(left: float) -> void:
	if clock:
		clock.text = "%d saniye" % ceili(left)


## Mine is chosen, somebody else is still looking.
func show_waiting() -> void:
	_open("Seçildi", "Diğerleri seçiyor, birazdan devam...")


## `alone`: the game really stands still. `leader`: may end the run for everybody.
func show_pause(hero: int, alone := true, leader := true) -> void:
	_open("Duraklatıldı" if alone else "Oyun devam ediyor", "Esc ile devam et" if alone else "Arkadaşların oynarken oyun durmaz. Esc ile dön")
	_label(column, "Pasif, " + str(HeroInfo.LIST[hero]["passive"]), 22, HeroInfo.LIST[hero]["special"])
	if alone:
		_buttons([["Devam et", resumed], ["Yeniden başla", restarted], ["Lobiye dön", lobby_asked]])
	elif leader:
		_buttons([["Devam et", resumed], ["Turu bitir, hep birlikte lobiye dön", lobby_asked]])
	else:
		_buttons([["Devam et", resumed], ["Odadan ayrıl", left_asked]])


func pick(index: int) -> void:
	if index == RunSim.REROLL - 1 and cards == RunSim.OFFERS and Time.get_ticks_msec() - opened_at > GUARD * 1000.0:
		reroll_asked.emit()
	elif index < cards and Time.get_ticks_msec() - opened_at > GUARD * 1000.0:
		picked.emit(index)


func _buttons(items: Array) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	for item: Array in items:
		var b := styled_button(item[0])
		var target: Signal = item[1]
		b.custom_minimum_size = Vector2(maxf(300, b.custom_minimum_size.x), 62)
		b.pressed.connect(func() -> void: target.emit())
		row.add_child(b)


func styled_button(words: String, chosen := false) -> Button:
	var b := Button.new()
	b.text = words
	b.custom_minimum_size = Vector2(Look.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 44, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", Look.bold())
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Look.GOLD if chosen else Look.TEXT)
	b.add_theme_stylebox_override("normal", _box(Color(0.24, 0.16, 0.05, 0.97) if chosen else Color(0.09, 0.08, 0.1, 0.97), Look.GOLD if chosen else Look.EDGE))
	b.add_theme_stylebox_override("hover", _box(Color(0.2, 0.15, 0.09, 0.98), Look.GOLD))
	b.add_theme_stylebox_override("pressed", _box(Color(0.28, 0.2, 0.1, 1.0), Look.GOLD))
	b.add_theme_stylebox_override("disabled", _box(Color(0.05, 0.05, 0.06, 0.9), Color(0.2, 0.2, 0.22)))
	b.pressed.connect(Sounds.ui.bind(&"click"))
	return b


func _label(parent: Node, words: String, px: int, tint: Color) -> void:
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", Look.plain())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if parent != column else TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", tint)
	parent.add_child(l)


func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	return s
