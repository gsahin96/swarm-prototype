class_name Overlay
extends Control
## Full-screen dialogs: level-up cards, pause and the end of a run.

signal picked(index: int)
signal resumed
signal restarted
signal quit_asked
signal change_hero_asked
signal left_asked

const GUARD := 0.3        ## ignore clicks this long, so a fight does not pick a card by accident

var column := VBoxContainer.new()
var dim := ColorRect.new()
var cards := 0
var opened_at := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.015, 0.04, 0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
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
	opened_at = Time.get_ticks_msec()
	_label(column, title, 54, Hud.GOLD)
	_label(column, subtitle, 24, Hud.TEXT)
	show()


func close() -> void:
	cards = 0
	hide()


func show_offers(p: PlayerState) -> void:
	_open("Seviye %d!" % (p.level - p.pending_levels + 1), "Bir güçlendirme seç: tıkla ya da 1, 2, 3 tuşuna bas")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	column.add_child(row)
	cards = p.offers.size()
	for i in cards:
		row.add_child(_card(i, p.offers[i], p.rank(p.offers[i])))


func show_heroes() -> void:
	_open("Kahramanını seç", "Tıkla ya da 1, 2, 3 tuşuna bas")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 34)
	column.add_child(row)
	cards = Hero.COUNT
	for i in cards:
		var who := HeroInfo.LIST[i]
		var made := _empty_card(i, Vector2(470, 520))
		row.add_child(made[0])
		var box: VBoxContainer = made[1]
		box.add_theme_constant_override("separation", 14)
		_label(box, str(i + 1), 22, Hud.DIM)
		_label(box, who["name"], 44, who["tone"])
		_label(box, who["role"], 22, Hud.TEXT)
		_label(box, "Pasif, " + str(who["passive"]), 20, who["special"])
		_label(box, "E, " + str(who["skill"]), 20, Hud.TEXT)
		_label(box, "R, " + str(who["ultimate"]), 20, Hud.TEXT)


## Mine is chosen, somebody else is still looking.
func show_waiting() -> void:
	_open("Seçildi", "Diğerleri seçiyor, birazdan devam...")


func show_pause(hero: int, in_room := false) -> void:
	if in_room:
		_open("Oyun devam ediyor", "Arkadaşların oynarken oyun durmaz. Esc ile dön")
		_label(column, "Pasif, " + str(HeroInfo.LIST[hero]["passive"]), 22, HeroInfo.LIST[hero]["special"])
		_buttons([["Devam et", resumed], ["Odadan çık", left_asked]])
		return
	_open("Duraklatıldı", "Esc ile devam et")
	_label(column, "Pasif, " + str(HeroInfo.LIST[hero]["passive"]), 22, HeroInfo.LIST[hero]["special"])
	_buttons([["Devam et", resumed], ["Yeniden başla", restarted], ["Kahraman değiştir", change_hero_asked], ["Ana menü", left_asked]])


## `mode` as in main.gd: 0 alone, 1 host, 2 friend.
func show_end(sim: RunSim, slot: int, mode := 0) -> void:
	var won := sim.phase == RunSim.Phase.WON
	var p := sim.players[slot]
	_open("Zafer!" if won else "Düştün",
			"Süre %s   ·   Seviye %d   ·   %d öldürme" % [Hud.clock(sim.time), p.level, p.kills])
	if sim.players.size() > 1:
		_label(column, "Takımın toplamı: %d öldürme" % sim.kills, 22, Hud.DIM)
	match mode:
		0: _buttons([["Yeniden oyna (R)", restarted], ["Kahraman değiştir", change_hero_asked], ["Ana menü", left_asked]])
		1: _buttons([["Yeniden oyna (R)", restarted], ["Odaya dön", change_hero_asked], ["Odayı kapat", left_asked]])
		_:
			_label(column, "Oda sahibi yeni turu başlatabilir", 22, Hud.DIM)
			_buttons([["Odadan çık", left_asked]])


func pick(index: int) -> void:
	if index < cards and Time.get_ticks_msec() - opened_at > GUARD * 1000.0:
		picked.emit(index)


func _card(index: int, id: StringName, rank: int) -> Button:
	var info := Upgrades.info(id)
	var made := _empty_card(index, Vector2(330, 300))
	var box: VBoxContainer = made[1]
	_label(box, str(index + 1), 22, Hud.DIM)
	_label(box, info["name"], 32, Hud.GOLD)
	_label(box, info["text"], 23, Hud.TEXT)
	var top: int = info["max"]
	if top > 0:
		_label(box, "%d. kademe / %d" % [rank + 1, top], 19, Hud.DIM)
	return made[0]


## A clickable card and the column inside it.
func _empty_card(index: int, card_size: Vector2) -> Array:
	var b := Button.new()
	b.custom_minimum_size = card_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _box(Color(0.08, 0.1, 0.17, 0.97), Color(0.3, 0.36, 0.5)))
	b.add_theme_stylebox_override("hover", _box(Color(0.13, 0.16, 0.27, 0.98), Hud.GOLD))
	b.add_theme_stylebox_override("pressed", _box(Color(0.18, 0.2, 0.3, 1.0), Hud.GOLD))
	b.pressed.connect(pick.bind(index))
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	return [b, box]


func _buttons(items: Array) -> void:
	for item: Array in items:
		var b := Button.new()
		var target: Signal = item[1]
		b.text = item[0]
		b.custom_minimum_size = Vector2(340, 62)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 26)
		b.add_theme_stylebox_override("normal", _box(Color(0.08, 0.1, 0.17, 0.97), Color(0.3, 0.36, 0.5)))
		b.add_theme_stylebox_override("hover", _box(Color(0.13, 0.16, 0.27, 0.98), Hud.GOLD))
		b.add_theme_stylebox_override("pressed", _box(Color(0.18, 0.2, 0.3, 1.0), Hud.GOLD))
		b.pressed.connect(func() -> void: target.emit())
		column.add_child(b)


func _label(parent: Node, words: String, px: int, tint: Color) -> void:
	var l := Label.new()
	l.text = words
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
	s.set_corner_radius_all(10)
	return s
