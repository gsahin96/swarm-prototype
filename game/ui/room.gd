class_name RoomScreen
extends Overlay
## Main menu, joining, and the room where friends gather.

signal solo_asked
signal host_asked
signal join_asked(code: String)
signal hero_asked(hero: int)
signal ready_asked
signal start_asked
signal name_changed(text: String)

enum Page { NONE, MENU, JOIN, WAIT, LOBBY }

var page := Page.NONE
var code_box: LineEdit


func show_menu(my_name: String, notice := "") -> void:
	page = Page.MENU
	_open("Swarm Prototype", notice if notice != "" else "Büyücü, okçu ve savaşçıyla sürüye karşı")
	_name_row(my_name)
	_button("1   Tek başına oyna", solo_asked.emit)
	_button("2   Oda kur", host_asked.emit)
	_button("3   Odaya katıl", show_join)
	_button("Çık", quit_asked.emit)
	_label(column, "Sürüm %s" % Wire.version(), 17, Hud.DIM)


func show_join() -> void:
	page = Page.JOIN
	_open("Odaya katıl", "Oda sahibinin gönderdiği kodu yapıştır")
	code_box = LineEdit.new()
	code_box.placeholder_text = "XXXX-XXXX-XXXXX"
	code_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_box.custom_minimum_size = Vector2(520, 70)
	code_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	code_box.add_theme_font_size_override("font_size", 34)
	code_box.text_submitted.connect(func(t: String) -> void: join_asked.emit(t))
	column.add_child(code_box)
	code_box.grab_focus()
	_button("Panodan yapıştır ve katıl", func() -> void:
		code_box.text = DisplayServer.clipboard_get().strip_edges().left(24)
		join_asked.emit(code_box.text))
	_button("Katıl", func() -> void: join_asked.emit(code_box.text))
	_button("Geri", left_asked.emit)


func show_wait(words: String) -> void:
	page = Page.WAIT
	_open(words, "Bu birkaç saniye sürebilir")
	_button("Vazgeç", left_asked.emit)


## `codes` = [[code, what it is for], ...], only the host has them.
func show_lobby(list: Array, me: int, codes: Array, door: String) -> void:
	page = Page.LOBBY
	var hosting := me == 0
	_open("Oda: %d kişi" % list.size(), "En çok %d kişi. Zorluk kişi sayısına göre ayarlanır." % Party.MAX_PLAYERS)
	for c: Array in codes:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 18)
		column.add_child(row)
		_label(row, c[1], 20, Hud.DIM)
		_label(row, c[0], 34 if c == codes[0] else 24, Hud.GOLD if c == codes[0] else Hud.TEXT)
		var copy := _small_button("Kopyala")
		copy.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(c[0])
			copy.text = "Kopyalandı")
		row.add_child(copy)
	if door != "":
		_label(column, door, 19, Hud.DIM)
	var seats := VBoxContainer.new()
	seats.add_theme_constant_override("separation", 8)
	column.add_child(seats)
	for i in list.size():
		var who: Dictionary = list[i]
		var info := HeroInfo.LIST[who["hero"]]
		var state := "oda sahibi" if i == 0 else ("hazır" if who["ready"] else "seçiyor")
		_label(seats, "%s%s   ·   %s   ·   %s" % [who["name"], " (sen)" if i == me else "", info["name"], state], 26, info["tone"])
	var heroes := HBoxContainer.new()
	heroes.alignment = BoxContainer.ALIGNMENT_CENTER
	heroes.add_theme_constant_override("separation", 16)
	column.add_child(heroes)
	for h in Hero.COUNT:
		var b := _small_button("%d   %s" % [h + 1, HeroInfo.LIST[h]["name"]])
		b.custom_minimum_size = Vector2(220, 56)
		b.add_theme_color_override("font_color", HeroInfo.LIST[h]["tone"])
		if list[me]["hero"] == h:
			b.add_theme_stylebox_override("normal", _box(Color(0.13, 0.16, 0.27, 0.98), Hud.GOLD))
		b.pressed.connect(func() -> void: hero_asked.emit(h))
		heroes.add_child(b)
	_label(column, "Pasif, " + str(HeroInfo.LIST[list[me]["hero"]]["passive"]), 19, HeroInfo.LIST[list[me]["hero"]]["special"])
	if hosting:
		var waiting := list.filter(func(w: Dictionary) -> bool: return not w["ready"]).size() - 1
		_button("Başlat" if waiting <= 0 else "Başlat (%d kişi hazır değil)" % waiting, start_asked.emit)
	else:
		_button("Hazır değilim" if list[me]["ready"] else "Hazırım", ready_asked.emit)
	_button("Odadan çık", left_asked.emit)


## Number keys do what the numbers on the buttons promise.
func key(index: int) -> void:
	match page:
		Page.MENU:
			match index:
				0: solo_asked.emit()
				1: host_asked.emit()
				2: show_join()
		Page.LOBBY:
			hero_asked.emit(index)


func close() -> void:
	page = Page.NONE
	super()


## Rows here are as wide as their words; only cards wrap.
func _label(parent: Node, words: String, px: int, tint: Color) -> void:
	super(parent, words, px, tint)
	(parent.get_child(-1) as Label).autowrap_mode = TextServer.AUTOWRAP_OFF


func _name_row(my_name: String) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	_label(row, "Adın", 24, Hud.DIM)
	var box := LineEdit.new()
	box.text = my_name
	box.max_length = Wire.NAME_MAX
	box.custom_minimum_size = Vector2(300, 52)
	box.add_theme_font_size_override("font_size", 24)
	box.text_changed.connect(func(t: String) -> void: name_changed.emit(t))
	row.add_child(box)


func _button(words: String, action: Callable) -> void:
	var b := _small_button(words)
	b.custom_minimum_size = Vector2(420, 58)
	b.pressed.connect(action)
	column.add_child(b)


func _small_button(words: String) -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_stylebox_override("normal", _box(Color(0.08, 0.1, 0.17, 0.97), Color(0.3, 0.36, 0.5)))
	b.add_theme_stylebox_override("hover", _box(Color(0.13, 0.16, 0.27, 0.98), Hud.GOLD))
	b.add_theme_stylebox_override("pressed", _box(Color(0.18, 0.2, 0.3, 1.0), Hud.GOLD))
	return b
