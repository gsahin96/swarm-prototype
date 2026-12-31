class_name RoomScreen
extends Overlay
## Main menu, blacksmith, deeds, joining, and the room where friends gather.

signal solo_asked
signal host_asked
signal join_asked(code: String)
signal hero_asked(hero: int)
signal ready_asked
signal start_asked
signal name_changed(text: String)
signal menu_asked

enum Page { NONE, MENU, JOIN, WAIT, LOBBY, SMITH, DEEDS }

var page := Page.NONE
var code_box: LineEdit


func show_menu(my_name: String, notice := "") -> void:
	page = Page.MENU
	column.add_theme_constant_override("separation", 18)
	_open("Swarm Prototype", notice if notice != "" else "Dokuz kahraman, dört diyar, bir sürü")
	_name_row(my_name)
	_button("1   Tek başına oyna", solo_asked.emit)
	_button("2   Oda kur", host_asked.emit)
	_button("3   Odaya katıl", show_join)
	_button("4   Demirci   ·   %s altın" % Look.thousands(Progress.gold), show_smith)
	_button("5   Hedefler   ·   %d / %d" % [Progress.deeds.size(), Progress.DEEDS.size()], show_deeds)
	column.add_child(sound_row())
	_button("Çık", quit_asked.emit)
	_label(column, "Sürüm %s   ·   Simgeler: Lorc, Delapouite ve diğerleri, game-icons.net (CC BY 3.0)" % Wire.version(), 17, Hud.DIM)


## Permanent upgrades for gold.
func show_smith() -> void:
	page = Page.SMITH
	_open("Demirci", "%s altının var. Aldıkların her turda seninle" % Look.thousands(Progress.gold))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	column.add_child(grid)
	for i in Perks.LIST.size():
		grid.add_child(_perk(i))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	var back := styled_button("Hepsini iade et")
	back.pressed.connect(func() -> void:
		Progress.refund()
		show_smith())
	row.add_child(back)
	var home := styled_button("Geri")
	home.custom_minimum_size = Vector2(240, 50)
	home.pressed.connect(menu_asked.emit)
	row.add_child(home)


func _perk(i: int) -> Button:
	var perk := Perks.LIST[i]
	var rank := Progress.perks[i]
	var top: int = perk["top"]
	var made := _empty_card(i, Vector2(388, 182))
	var b: Button = made[0]
	b.pressed.disconnect(pick.bind(i))
	b.pressed.connect(func() -> void:
		if Progress.buy(i):
			show_smith())
	var box: VBoxContainer = made[1]
	box.add_theme_constant_override("separation", 3)
	_picture(box, str(perk["id"]), 38, Hud.GOLD if rank > 0 else Hud.DIM)
	_label(box, perk["name"], 26, Hud.GOLD if rank > 0 else Hud.TEXT)
	(box.get_child(-1) as Label).add_theme_font_override("font", Look.title())
	_label(box, perk["text"], 20, Hud.TEXT)
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(0, 16)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.draw.connect(func() -> void:
		if top > 5:
			Look.words(pips, Vector2(pips.size.x * 0.5, 14), "Kademe %d" % rank, 18, Hud.GOLD if rank > 0 else Hud.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.plain())
			return
		for n in top:
			var at := Vector2(pips.size.x * 0.5 + (n - (top - 1) * 0.5) * 24.0, 8)
			pips.draw_circle(at, 7, Hud.GOLD.darkened(0.55))
			pips.draw_circle(at, 5, Hud.GOLD if n < rank else Color(0.1, 0.09, 0.1)))
	box.add_child(pips)
	var price := Perks.price(i, rank)
	_label(box, "Tamamlandı" if rank >= top else "%d altın" % price, 19, Look.GREEN if rank >= top else (Hud.GOLD if Progress.gold >= price else Look.RED))
	return b


## Every objective with its bar and its prize.
func show_deeds() -> void:
	page = Page.DEEDS
	_open("Hedefler", "En uzun dayanma: %s   ·   Toplam %s düşman" % [Look.clock(Progress.best_time), Look.thousands(Progress.total_kills)])
	column.add_theme_constant_override("separation", 10)
	var list := Control.new()
	list.custom_minimum_size = Vector2(1500, 10 * 78)
	list.draw.connect(func() -> void:
		for i in Progress.DEEDS.size():
			var d := Progress.DEEDS[i]
			var done: bool = d["id"] in Progress.deeds
			var r := Rect2((i % 3) * 503.0, (i / 3) * 78.0, 494, 71)
			Look.panel(list, r, 9.0, Color(0.1, 0.08, 0.03, 0.92) if done else Look.PANEL, Look.GOLD.darkened(0.2) if done else Color(0.3, 0.28, 0.25))
			var id: StringName = d.get("open", &"")
			var won := Progress.prize(id)
			list.draw_texture_rect(Look.icon(won["icon"]), Rect2(r.position + Vector2(10, 13), Vector2(50, 50)), false, (won["tone"] as Color) if done else Color(0.5, 0.5, 0.52))
			Look.words(list, r.position + Vector2(72, 27), d["name"], 20, Look.GOLD if done else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
			Look.words(list, Vector2(r.end.x - 12, r.position.y + 27), "%d altın" % d["gold"], 17, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.plain())
			var prize: String = "   ·   açar: " + str(won["name"]) if id != &"" else ""
			Look.words(list, r.position + Vector2(72, 49), str(d["text"]) + prize, 17, Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())
			Look.bar(list, Rect2(r.position + Vector2(72, 59), Vector2(408, 7)), Progress.share(d), Look.GOLD if done else Color(0.3, 0.75, 0.75)))
	column.add_child(list)
	_button("Geri", menu_asked.emit)


## Two sliders: effects and music.
func sound_row() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for made: Array in [["Ses", Progress.volume, func(v: float) -> void: Progress.volume = v], ["Müzik", Progress.music, func(v: float) -> void: Progress.music = v]]:
		_label(row, made[0], 22, Hud.DIM)
		var bar := HSlider.new()
		bar.max_value = 1.0
		bar.step = 0.05
		bar.value = made[1]
		bar.custom_minimum_size = Vector2(190, 30)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.focus_mode = Control.FOCUS_NONE
		var set_it: Callable = made[2]
		bar.value_changed.connect(func(v: float) -> void:
			set_it.call(v)
			if is_instance_valid(Sounds.here):
				Sounds.here.set_levels()
			Progress.save_all())
		row.add_child(bar)
	return row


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
func show_lobby(list: Array, me: int, codes: Array, door: String, level := 0, opened := 0, map := 0, maps := 0) -> void:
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
	heroes.add_theme_constant_override("separation", 8)
	column.add_child(heroes)
	for h in Hero.COUNT:
		var b := _small_button("%d   %s" % [h + 1, HeroInfo.LIST[h]["name"]])
		b.custom_minimum_size = Vector2(188, 56)
		if not Progress.hero_open(h):
			b.disabled = true
			b.icon = Look.icon("locked")
			b.add_theme_font_size_override("font_size", 19)
			b.expand_icon = true
			b.tooltip_text = Progress.DEEDS[Progress.deed_of(h)]["text"]
		b.add_theme_color_override("font_color", HeroInfo.LIST[h]["tone"])
		if list[me]["hero"] == h:
			b.add_theme_stylebox_override("normal", _box(Color(0.24, 0.16, 0.05, 0.98), Hud.GOLD))
		b.pressed.connect(func() -> void: hero_asked.emit(h))
		heroes.add_child(b)
	_label(column, "Pasif, " + str(HeroInfo.LIST[list[me]["hero"]]["passive"]), 19, HeroInfo.LIST[list[me]["hero"]]["special"])
	if hosting:
		column.add_child(map_row(map, maps))
		var levels := HBoxContainer.new()
		levels.alignment = BoxContainer.ALIGNMENT_CENTER
		levels.add_theme_constant_override("separation", 14)
		column.add_child(levels)
		for i in Difficulty.NAMES.size():
			levels.add_child(level_button(i, level, opened, func() -> void: level_asked.emit(i)))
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
				3: show_smith()
				4: show_deeds()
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
	return styled_button(words)
