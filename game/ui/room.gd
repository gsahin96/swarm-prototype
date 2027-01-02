class_name RoomScreen
extends Stage
## The one place between runs: my hero, the map, the blacksmith, the objectives, my party, and at the right the friends
## who are around. Everything opens on top of it, so a party stays together whatever somebody is looking at.

signal start_asked
signal ready_asked
signal leave_asked
signal quit_asked
signal again_asked
signal hero_asked(hero: int)
signal level_asked(level: int)
signal map_asked(map: int)
signal open_asked(on: bool)
signal join_asked(code: String)
signal room_asked(room: Dictionary)
signal call_asked(visitor: Dictionary)
signal name_changed(text: String)
signal bought
signal page_changed
signal update_asked

enum Page { NONE, LOBBY, HEROES, PLACES, SMITH, DEEDS, CODES, WAIT, REPORT, UPDATE, HISTORY, PAST }

const SOCIAL := 384.0
const DOING: Array[String] = ["seçiyor", "hazır", "sonuçlara bakıyor", "demircide"]

var page := Page.NONE
var seats: Array = [{"name": "Oyuncu", "hero": 0, "state": 0}]
var me := 0
var hosting := true                 ## may start and choose the place: alone or as the host
var party := false                  ## a link is open, as host or as friend
var open := false                   ## friends can see my room
var codes: Array = []               ## [[code, what it is for], ...]
var door := ""
var level := 0
var opened := 0
var map := 0
var maps := 0
var beacon: Beacon
var updater: Updater
var calling := {}                   ## a friend's room I am asked into
var wait_words := ""
var notice := ""
var notice_left := 0.0
var gossip: Array[String] = []      ## who came and went
var report := {}                    ## the run that just ended: sim, slot, names, fresh, tab (what is shown below the party); `past` if it is an old one
var past_tab := 0
var _past_scroll := 0                ## where the list stood when a run was opened
var picked_perk := 0                ## last one under the cursor
var deed_tab := 0
var deed_hide := false
var scroll := 0
var looked := -1                     ## the hero page is about this one, -1 = my own
var stones_open := false             ## and shows the stones instead of what he can do
var socket_at := -1                  ## the socket that waits for a stone
var stone_at := &""                  ## the stone explained below the others
var live := -1                       ## what the small scene shows: weapon, E, R
var name_box := LineEdit.new()
var code_box := LineEdit.new()
var _shown := 0
var _before := 0
var _fade := 1.0
var _drag := &""
var pointed := Vector2(-1, -1)      ## tests and pictures put the cursor here


func _ready() -> void:
	super()
	for box: LineEdit in [name_box, code_box]:
		box.add_theme_font_size_override("font_size", 23 if box == name_box else 30)
		for look: String in ["normal", "focus"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color(0.0, 0.0, 0.0, 0.35 if look == "normal" else 0.7)
			s.border_color = LINE if look == "normal" else Look.GOLD
			s.set_border_width_all(1)
			s.content_margin_left = 10
			box.add_theme_stylebox_override(look, s)
		add_child(box)
	name_box.max_length = Wire.NAME_MAX
	name_box.add_theme_color_override("font_uneditable_color", Look.TEXT)
	name_box.text_changed.connect(func(t: String) -> void: name_changed.emit(t))
	name_box.text_submitted.connect(func(_t: String) -> void: name_box.release_focus())
	code_box.placeholder_text = "XXXX-XXXX-XXXXX"
	code_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_box.text_submitted.connect(func(t: String) -> void: join_asked.emit(t))


func cursor() -> Vector2:
	return pointed if pointed.x >= 0.0 else get_local_mouse_position()


# --- pages --------------------------------------------------------------------------------------

func go(to: Page) -> void:
	page = to
	looked = -1
	socket_at = -1
	opened_at = Time.get_ticks_msec()
	scroll = 0
	visible = to != Page.NONE
	if to == Page.NONE and demo:         # a run begins: the small one makes room
		demo.queue_free()
		demo = null
	if to == Page.CODES:
		code_box.text = ""
	queue_redraw()
	page_changed.emit()


func close() -> void:
	name_box.release_focus()
	go(Page.NONE)


## Something the player should read, for a while.
func tell_all(words: String) -> void:
	notice = words
	notice_left = 9.0


func say_who(line: String) -> void:
	gossip.append(line)
	if gossip.size() > 4:
		gossip.pop_front()


func show_wait(words: String) -> void:
	wait_words = words
	go(Page.WAIT)


func show_report(sim: RunSim, slot: int, names: Array, fresh: Array[Dictionary]) -> void:
	report = {"sim": sim, "slot": slot, "names": names, "fresh": fresh, "tab": &"damage"}
	go(Page.REPORT)


## The results of an old run, from the list.
func show_past(run: Dictionary) -> void:
	_past_scroll = scroll
	var fresh: Array[Dictionary] = []
	report = {"sim": Past.revive(run), "slot": Past.slot(run), "names": run["players"].map(func(p: Dictionary) -> String: return str(p.get("name", ""))), "fresh": fresh, "tab": &"damage", "past": run}
	go(Page.PAST)


func leave_past() -> void:
	go(Page.HISTORY)
	scroll = _past_scroll


## Esc closes what lies on top. False when there was nothing.
func back() -> bool:
	if not calling.is_empty():
		calling = {}
	elif page == Page.PAST:
		leave_past()
	elif page in [Page.HEROES, Page.PLACES, Page.SMITH, Page.DEEDS, Page.CODES, Page.UPDATE, Page.HISTORY]:
		if page == Page.UPDATE:
			updater.cancel()
		go(Page.LOBBY)
	else:
		return false
	return true


## Number keys choose the hero.
func key(index: int) -> void:
	if page in [Page.LOBBY, Page.HEROES]:
		_choose(index)


func confirm() -> void:
	if not calling.is_empty():
		press(&"call_yes")
	elif page in [Page.LOBBY, Page.REPORT, Page.PAST, Page.HEROES]:
		press(&"main")


func _choose(hero: int) -> void:
	if hero >= Hero.COUNT:
		return
	if page == Page.HEROES:
		looked = hero                        # a locked one can at least be looked at
		socket_at = -1
	if Progress.hero_open(hero):
		hero_asked.emit(hero)
	else:
		Sounds.ui(&"thud")


## The hero page, straight to the stones.
func open_stones() -> void:
	go(Page.HEROES)
	stones_open = true


var demo: Demo                       ## the hero under the cursor, fighting (HeroesPage)


func _process(dt: float) -> void:
	super(dt)
	if not visible:
		return
	notice_left = maxf(notice_left - dt, 0.0)
	var mine: int = seats[me]["hero"] if me < seats.size() else 0
	if page == Page.HEROES and looked >= 0:
		mine = looked
	if mine != _shown:
		_before = _shown
		_shown = mine
		_fade = 0.0
	_fade = move_toward(_fade, 1.0, dt * 2.6)
	name_box.position = Vector2(size.x - SOCIAL + 106, 30)
	name_box.size = Vector2(210, 40)
	name_box.editable = not party or seats.size() == 1
	code_box.visible = page == Page.CODES and calling.is_empty()
	code_box.position = Vector2((size.x - SOCIAL) * 0.5 - 250, _codes_box().end.y - 156)
	code_box.size = Vector2(500, 58)
	if _drag != &"" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_slide(_drag)
	elif _drag != &"":
		_drag = &""
		Progress.save_all()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			name_box.release_focus()
			code_box.release_focus()
			if hot in [&"sound", &"music"]:
				_drag = hot
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll = maxi(scroll - 1, 0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll += 1
	super(event)


# --- painting -----------------------------------------------------------------------------------

func _draw() -> void:
	spots.clear()
	if page == Page.NONE:
		return
	Look.noting = self
	Look.spots.clear()
	var main := Rect2(0, 0, size.x - SOCIAL, size.y)
	draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
	match page:
		Page.REPORT, Page.PAST: Report.draw(self, main)
		Page.HISTORY: PastPage.draw(self, main)
		Page.PLACES: PlacesPage.draw(self, main)
		Page.HEROES: HeroesPage.draw(self, main)
		_: _lobby(main)
	if not page in [Page.LOBBY, Page.HEROES, Page.REPORT, Page.PAST]:
		Look.spots.clear()                   # what lies under another page explains nothing
	match page:
		Page.SMITH: SmithPage.draw(self, main)
		Page.DEEDS: DeedsPage.draw(self, main)
		Page.CODES: _codes(main)
		Page.WAIT: _wait_box(main)
		Page.UPDATE: UpdatePage.draw(self, main)
	_social(Rect2(main.end.x, 0, SOCIAL, size.y))
	if notice_left > 0.0:
		_notice(main)
	if not calling.is_empty():
		_call_box(main)
	elif page in [Page.REPORT, Page.PAST, Page.HEROES, Page.LOBBY]:
		Tip.over(self, size, cursor(), report["sim"] if page in [Page.REPORT, Page.PAST] else null)


## The hero's painting over the whole page, darker towards the edges.
func backdrop(r: Rect2) -> void:
	var breath := 1.012 + 0.012 * sin(clock * 0.35)
	if _fade < 1.0:
		picture(Look.art("hero%d" % _before), r, Vector2(0.5, 0.45), Color.WHITE, breath)
	picture(Look.art("hero%d" % _shown), r, Vector2(0.5, 0.45), Color(1, 1, 1, _fade), breath)
	var clear := Color(NIGHT, 0.0)
	shade(Rect2(0, 0, 560, r.size.y), Color(NIGHT, 0.88), clear)
	shade(Rect2(r.end.x - 660, 0, 660, r.size.y), clear, Color(NIGHT, 0.94))
	shade_down(Rect2(0, 0, r.size.x, 190), Color(NIGHT, 0.88), clear)
	shade_down(Rect2(0, r.end.y - 300, r.size.x, 300), clear, Color(NIGHT, 0.94))
	_sparks(r)


func _lobby(r: Rect2) -> void:
	backdrop(r)
	say(Vector2(36, 66), "Swarm", 44, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	say(Vector2(38, 98), "On sekiz kahraman, dokuz diyar, bir sürü", 20, Look.DIM)
	_mine(Rect2(32, r.end.y - 704, 436, 168))
	_place(Rect2(32, r.end.y - 520, 436, 268))
	for i in gossip.size():
		say(Vector2(34, r.end.y - 34 - (gossip.size() - 1 - i) * 26), gossip[i], 18, Color(Look.DIM, 0.55 + 0.45 * (i + 1) / gossip.size()))
	_right_side(Rect2(r.end.x - 468, 132, 436, r.size.y - 260))
	_bottom(Vector2(r.size.x * 0.5, r.end.y - 78))


## Slow glowing dust in the hero's colour.
func _sparks(r: Rect2) -> void:
	var tone: Color = HeroInfo.LIST[_shown]["special"]
	for n in 26:
		var up := fposmod(n * 0.173 + clock * (0.018 + 0.004 * (n % 4)), 1.0)
		var at := Vector2(r.size.x * (0.27 + 0.46 * fposmod(n * 0.619, 1.0)) + 26.0 * sin(clock * 0.5 + n), r.end.y * (1.0 - up))
		draw_circle(at, 1.4 + n % 3, Color(tone, 0.55 * sin(up * PI)))


## My name and hero.
func _mine(r: Rect2) -> void:
	var hero: int = seats[me]["hero"]
	var who := HeroInfo.LIST[hero]
	var lit := area(&"hero", r, go.bind(Page.HEROES))
	plate(r, lit)
	var mid := r.position + Vector2(66, 62)
	Look.round_face(self, hero, mid, 48)
	draw_arc(mid, 49, 0, TAU, 48, (who["tone"] as Color).lerp(Look.GOLD, lit), 3.0, true)
	say_in(r.size.x - 150, r.position + Vector2(132, 46), seats[me]["name"], 27, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	say(r.position + Vector2(132, 76), who["name"], 23, who["tone"], HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	say(r.position + Vector2(132, 104), "Kahramanı değiştir", 19, Look.GOLD if lit > 0.5 else Look.DIM)
	# What sits in his E and R.
	var own := Progress.build(hero)
	draw_line(r.position + Vector2(14, 120), Vector2(r.end.x - 14, r.position.y + 120), LINE.darkened(0.35), 1.0)
	for i in own.size():
		var at := r.position + Vector2(58 + i * 52.0 + (68.0 if i >= Stones.SLOTS else 0.0), 144)
		if i % Stones.SLOTS == 0:
			say(at - Vector2(30, -7), "E" if i == 0 else "R", 20, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
		Look.socket(self, at, 18.0, own[i], Stones.tier_of(Progress.copies(own[i])) if own[i] != &"" else 0, Stones.E if i < Stones.SLOTS else Stones.R, hero, 0.0, false)


## Where it goes. Only the host decides.
func _place(r: Rect2) -> void:
	var info := Maps.LIST[map]
	var lit := area(&"map", r, go.bind(Page.PLACES) if hosting else Callable())
	picture(Look.art("map%d" % map), r, Vector2(0.5, 0.5), Color(1, 1, 1).darkened(0.12 - 0.12 * lit))
	shade_down(Rect2(r.position + Vector2(0, r.size.y * 0.45), Vector2(r.size.x, r.size.y * 0.55)), Color(NIGHT, 0.0), Color(NIGHT, 0.95))
	draw_rect(r, LINE.lerp(Look.GOLD, lit), false, 2.0)
	say(r.position + Vector2(18, r.size.y - 78), "Harita", 19, Look.DIM)
	say(r.position + Vector2(18, r.size.y - 44), info["name"], 27, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	say(r.position + Vector2(18, r.size.y - 16), "%s   ·   %s" % [Difficulty.NAMES[level], info["boss"]], 20, [Look.TEXT, Color(1.0, 0.72, 0.35), Look.RED][level])
	say(Vector2(r.end.x - 16, r.end.y - 16), "Değiştir" if hosting else "Oda sahibi seçer", 18, Look.GOLD if lit > 0.5 else Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT)


func _right_side(r: Rect2) -> void:
	var x := r.position.x
	var y := r.position.y
	var one := Rect2(x, y, r.size.x, 74)
	var lit := area(&"deeds", one, go.bind(Page.DEEDS))
	plate(one, lit)
	draw_texture_rect(Look.icon("trophy"), Rect2(x + 20, y + 19, 36, 36), false, Look.GOLD)
	say(Vector2(x + 74, y + 47), "Hedefler", 25, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	say(Vector2(r.end.x - 20, y + 46), "%d / %d" % [Progress.deeds.size(), Progress.DEEDS.size()], 22, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	y += 86
	one = Rect2(x, y, r.size.x, 74)
	lit = area(&"stones", one, open_stones)
	plate(one, lit)
	draw_texture_rect(Look.icon("gems"), Rect2(x + 20, y + 19, 36, 36), false, Look.GOLD)
	say(Vector2(x + 74, y + 47), "Taş envanteri", 25, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	say(Vector2(r.end.x - 20, y + 46), "%d / %d" % [Progress.tiers().size(), Stones.KEYS.size()], 22, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	if Progress.unseen():
		draw_circle(Vector2(r.end.x - 4, y + 4), 8, Look.GOLD)
	y += 86
	one = Rect2(x, y, r.size.x, 74)
	lit = area(&"smith", one, go.bind(Page.SMITH))
	plate(one, lit)
	draw_texture_rect(Look.icon("hammer"), Rect2(x + 20, y + 19, 36, 36), false, Look.GOLD)
	say(Vector2(x + 74, y + 47), "Demirci", 25, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	purse(Vector2(r.end.x - 16, y + 37))
	if SmithPage.affordable() > 0:
		draw_circle(Vector2(r.end.x - 4, y + 4), 8, Look.GOLD)
	y += 86
	one = Rect2(x, y, r.size.x, 74)
	lit = area(&"past", one, go.bind(Page.HISTORY))
	plate(one, lit)
	draw_texture_rect(Look.icon("wisdom"), Rect2(x + 20, y + 19, 36, 36), false, Look.GOLD)
	say(Vector2(x + 74, y + 47), "Geçmiş", 25, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	say(Vector2(r.end.x - 20, y + 46), "%d tur" % Progress.past.size(), 22, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	y += 100
	for i in seats.size():
		if i != me:
			_seat(Rect2(x, y, r.size.x, 92), i)
			y += 98
	if hosting and seats.size() < Party.MAX_PLAYERS:
		one = Rect2(x, y, r.size.x, 64)
		lit = area(&"invite", one, func() -> void:
			if not open:
				open_asked.emit(true)
			else:
				go(Page.CODES))
		draw_rect(one, Color(0.02, 0.035, 0.05, 0.6 + 0.3 * lit))
		draw_rect(one, LINE.darkened(0.25).lerp(Look.GOLD, lit), false, 1.5)
		say(Vector2(x + 28, y + 43), "+", 34, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		say(Vector2(x + 66, y + 40), "Arkadaş çağır" if open else "Odayı arkadaşlarına aç", 21, Look.TEXT if lit > 0.5 else Look.DIM)


## A friend in the party, on a strip of the hero's painting.
func _seat(r: Rect2, i: int) -> void:
	var who: Dictionary = seats[i]
	var info := HeroInfo.LIST[who["hero"]]
	draw_rect(r, Color(0.02, 0.03, 0.045, 0.96))
	Look.face(self, who["hero"], Rect2(r.position + Vector2(r.size.x * 0.42, 0), Vector2(r.size.x * 0.58, r.size.y)), Color(1, 1, 1, 0.9), 2.4)
	shade(Rect2(r.position + Vector2(r.size.x * 0.42, 0), Vector2(r.size.x * 0.36, r.size.y)), Color(0.02, 0.03, 0.045, 1.0), Color(0.02, 0.03, 0.045, 0.0))
	var state: int = who["state"]
	var tone := Look.GOLD if i == 0 else [Look.DIM, Look.GREEN, Color(0.45, 0.8, 1.0), Color(1.0, 0.72, 0.35)][state] as Color
	draw_rect(Rect2(r.position, Vector2(5, r.size.y)), tone)
	draw_rect(r, LINE.darkened(0.2), false, 1.5)
	say(r.position + Vector2(24, 32), info["name"], 20, info["tone"], HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	say_in(r.size.x * 0.62, r.position + Vector2(24, 58), who["name"], 22, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	say(r.position + Vector2(24, 81), "oda sahibi" if i == 0 and state != Wire.Seat.REPORT and state != Wire.Seat.SMITH else DOING[state], 17, tone)


func _bottom(mid: Vector2) -> void:
	var words := "Başla"
	var hint := ""
	var tone := TEAL
	var action: Callable = start_asked.emit
	if hosting:
		var busy := seats.slice(1).filter(func(s: Dictionary) -> bool: return s["state"] != Wire.Seat.READY)
		if not busy.is_empty():
			hint = "Hazır değil: " + ", ".join(busy.map(func(s: Dictionary) -> String: return s["name"]))
	else:
		action = ready_asked.emit
		if seats[me]["state"] == Wire.Seat.READY:
			words = "Hazırsın"
			tone = Color(0.3, 0.8, 0.4)
			hint = "%s başlatınca oyun açılır" % seats[0]["name"]
		else:
			words = "Hazırım"
	if party and seats.size() > 1:
		round_button(&"leave", mid - Vector2(214, -4), 25, leave_asked.emit)
	main_button(&"main", mid, words, action, 340.0, tone)
	if hint != "":
		var room := size.x - SOCIAL - 1040.0
		var wide := minf(Look.plain().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, room) + 44
		draw_rect(Rect2(mid.x - wide * 0.5, mid.y - 92, wide, 38), Color(0.02, 0.035, 0.05, 0.85))
		say_in(room, mid - Vector2(0, 66), hint, 20, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)


## Gold in a dark pill, right-aligned.
func purse(right: Vector2, amount := Progress.gold, tint := Look.GOLD) -> void:
	var words := Look.thousands(amount)
	var wide := Look.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 58
	draw_rect(Rect2(right.x - wide, right.y - 18, wide, 36), Color(0, 0, 0, 0.5))
	draw_texture_rect(Look.icon("gold"), Rect2(right.x - wide + 10, right.y - 12, 24, 24), false, tint)
	say(Vector2(right.x - 12, right.y + 8), words, 22, tint, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())


# --- friends --------------------------------------------------------------------------------------

func _social(r: Rect2) -> void:
	cover(r)
	draw_rect(r, Color(0.008, 0.016, 0.026))
	draw_line(r.position, Vector2(r.position.x, r.end.y), LINE, 1.5)
	var x := r.position.x
	var mid := Vector2(x + 56, 62)
	Look.round_face(self, seats[me]["hero"], mid, 37)
	draw_arc(mid, 39, 0, TAU, 48, Look.GOLD, 2.5, true)
	say(Vector2(x + 108, 94), "Odada %d/%d" % [seats.size(), Party.MAX_PLAYERS] if seats.size() > 1 else "Lobide", 18, Look.GREEN)
	round_button(&"quit", Vector2(r.end.x - 32, 50), 18, quit_asked.emit)
	_open_panel(Rect2(x + 1, 124, r.size.x - 1, 96))
	say(Vector2(x + 24, 262), "Arkadaşlar", 21, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	var y := 284.0
	var shown := 0
	if beacon:
		for found in beacon.rooms:
			if y < r.end.y - 366:
				_friend_room(Rect2(x + 12, y, r.size.x - 24, 74), found, shown)
				y += 80
				shown += 1
		for visitor in beacon.visitors:
			if y < r.end.y - 366 and not beacon.rooms.any(func(o: Dictionary) -> bool: return o["name"] == visitor["name"]):
				_visitor(Rect2(x + 12, y, r.size.x - 24, 74), visitor, shown)
				y += 80
				shown += 1
	if shown == 0:
		tell(Vector2(x + 24, y + 18), r.size.x - 48, "Oyunu açık olan arkadaşların burada görünür, odalarına tek tıkla girersin. Aynı evde ya da aynı Tailscale, Radmin veya Hamachi ağında olmanız yeter.", 18, Look.DIM)
	button(&"codes", Rect2(x + 24, r.end.y - 254, r.size.x - 48, 48), "Kodla katıl ya da kod gönder", go.bind(Page.CODES), 19)
	_picture_switch(Rect2(x + 24, r.end.y - 184, r.size.x - 48, 32))
	_slider(&"sound", Rect2(x + 24, r.end.y - 142, r.size.x - 48, 30), "Ses", Progress.volume)
	_slider(&"music", Rect2(x + 24, r.end.y - 104, r.size.x - 48, 30), "Müzik", Progress.music)
	say(Vector2(x + 24, r.end.y - 38), "Sürüm %s" % Wire.version(), 16, Look.DIM)
	if updater and updater.newer != "" and page != Page.UPDATE:
		var ready := updater.state == Updater.State.READY
		button(&"update", Rect2(r.end.x - 234, r.end.y - 72, 210, 34), "Yeniden aç: %s" % updater.newer if ready else "Güncelle: %s" % updater.newer, update_asked.emit, 17, Look.GOLD)
	say(Vector2(x + 24, r.end.y - 16), "Simgeler: game-icons.net (CC BY 3.0)", 14, Color(Look.DIM, 0.7))


func _open_panel(r: Rect2) -> void:
	var on := open or not hosting
	shade(r, Color(0.07, 0.24, 0.13) if on else Color(0.05, 0.06, 0.075), Color(0.12, 0.38, 0.17) if on else Color(0.07, 0.08, 0.1))
	say_in(r.size.x - (110 if hosting else 48), r.position + Vector2(24, 32), ("Oda açık" if open else "Oda kapalı") if hosting else "%s odası" % seats[0]["name"], 20, Look.TEXT if on else Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	for i in Party.MAX_PLAYERS:
		var at := r.position + Vector2(34 + i * 27, 56)
		var tint := Color(1, 1, 1, 0.95) if i < seats.size() else Color(1, 1, 1, 0.22)
		draw_circle(at, 6, tint)
		draw_rect(Rect2(at + Vector2(-9, 8), Vector2(18, 8)), tint)
	say(r.position + Vector2(24, 89), ("Arkadaşların seni görüp girebilir" if open else "Açarsan arkadaşların görüp girebilir") if hosting else "Oda sahibi başlatınca oyun açılır", 16, Color(Look.TEXT, 0.75))
	if hosting:
		var s := Rect2(r.end.x - 82, r.position.y + 14, 58, 30)
		var lit := area(&"open", s.grow(8), func() -> void: open_asked.emit(not open))
		draw_rect(s, Color(0.1, 0.55, 0.25) if open else Color(0.15, 0.16, 0.19))
		draw_rect(s, LINE.lerp(Look.GOLD, 0.4 + 0.6 * lit), false, 1.5)
		draw_circle(Vector2(s.end.x - 15 if open else s.position.x + 15, s.get_center().y), 11, Look.TEXT)


func _badge(r: Rect2, called: String, tone: Color, room := 180.0) -> void:
	var mid := r.position + Vector2(34, r.size.y * 0.5)
	draw_circle(mid, 24, Color.from_hsv(fposmod(hash(called) * 0.0001, 1.0), 0.45, 0.32))
	draw_arc(mid, 24, 0, TAU, 32, LINE, 1.5, true)
	say(mid + Vector2(0, 9), called.left(1), 25, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	draw_circle(mid + Vector2(18, 18), 6, NIGHT)
	draw_circle(mid + Vector2(18, 18), 4.5, tone)
	say_in(room, r.position + Vector2(70, 32), called, 21, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())


## Somebody else's room, one click away.
func _friend_room(r: Rect2, found: Dictionary, i: int) -> void:
	var here: bool = not hosting and found["name"] == seats[0]["name"]
	var kept: bool = found["flags"] & Beacon.YOUR_SEAT != 0
	var full: bool = int(found["players"]) >= Party.MAX_PLAYERS and not kept
	var words := "Odada %d/%d" % [found["players"], Party.MAX_PLAYERS]
	var tone := Look.GREEN
	var enter: Callable = room_asked.emit.bind(found)
	var act := "Katıl"
	if here:
		words = "Aynı odadasınız"
		enter = Callable()
	elif not found["same"]:
		words = "Sürümü farklı: %s" % found["version"]
		tone = Look.RED
		enter = Callable()
	elif found["running"]:
		words = "Oyunda   %s" % Look.clock(found["seconds"])
		tone = Color(0.45, 0.8, 1.0)
		act = "Geri dön"
		if not kept:
			enter = Callable()
	elif full:
		words = "Oda dolu"
		enter = Callable()
	if hosting and seats.size() > 1:
		enter = Callable()                  # my own friends would be put out
	var lit := area(StringName("room%d" % i), r, enter)
	plate(r, lit, false, Color(0.02, 0.035, 0.05, 0.9))
	_badge(r, found["name"], tone, 178.0 if enter.is_valid() else 280.0)
	say(r.position + Vector2(70, 57), words, 17, tone)
	if enter.is_valid():
		var b := Rect2(r.end.x - 104, r.position.y + 18, 92, 38)
		draw_rect(b, Color(0.05, 0.3, 0.3).lerp(TEAL, 0.5 * lit))
		draw_rect(b, TEAL, false, 1.5)
		say(b.get_center() + Vector2(0, 7), act, 19, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())


## A friend whose game is open while my room is.
func _visitor(r: Rect2, visitor: Dictionary, i: int) -> void:
	var asked := beacon.calling(visitor)
	var may := hosting and seats.size() < Party.MAX_PLAYERS and not asked
	var lit := area(StringName("visitor%d" % i), r, call_asked.emit.bind(visitor) if may else Callable())
	plate(r, lit, false, Color(0.02, 0.035, 0.05, 0.9))
	_badge(r, visitor["name"], Look.GREEN)
	say(r.position + Vector2(70, 57), "Lobide", 17, Look.GREEN)
	say(Vector2(r.end.x - 18, r.position.y + 45), "Çağrıldı" if asked else ("Çağır" if may else ""), 19, Look.GOLD if lit > 0.5 or asked else Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())


## Two halves, the chosen one lit. Takes effect at once, the arena with the next run.
func _picture_switch(r: Rect2) -> void:
	var lit := area(&"picture", r, _swap_picture)
	say(r.position + Vector2(0, 22), "Görüntü", 18, Look.DIM)
	var half := Vector2((r.size.x - 82) * 0.5, r.size.y)
	for i in 2:
		var box := Rect2(r.position + Vector2(76 + i * half.x, 0), half)
		var mine := (i == 0) == Progress.rich
		draw_rect(box, Color(0.16, 0.13, 0.05, 0.9) if mine else Color(0.05, 0.06, 0.07, 0.9))
		draw_rect(box, Look.GOLD if mine else LINE.lerp(Look.GOLD, lit * 0.6), false, 1.5)
		say(box.get_center() + Vector2(0, 6), ["Zengin", "Hafif"][i], 17, Look.TEXT if mine else Look.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())


func _swap_picture() -> void:
	Progress.rich = not Progress.rich
	Progress.save_all()
	Quality.apply(get_viewport())
	if demo:
		demo.queue_free()
		demo = null


func _slider(id: StringName, r: Rect2, words: String, value: float) -> void:
	area(id, r, func() -> void: pass)
	say(r.position + Vector2(0, 21), words, 18, Look.DIM)
	var track := Rect2(r.position.x + 70, r.get_center().y - 3, r.size.x - 82, 6)
	draw_rect(track, Color(0.12, 0.13, 0.15))
	draw_rect(Rect2(track.position, Vector2(track.size.x * value, 6)), Look.GOLD.darkened(0.25))
	draw_circle(Vector2(track.position.x + track.size.x * value, r.get_center().y), 9, Look.GOLD)


func _slide(id: StringName) -> void:
	var x := size.x - SOCIAL + 24.0 + 70.0
	var to := clampf((get_local_mouse_position().x - x) / (SOCIAL - 48.0 - 82.0), 0.0, 1.0)
	if id == &"sound":
		Progress.volume = to
	else:
		Progress.music = to
	if is_instance_valid(Sounds.here):
		Sounds.here.set_levels()


# --- small windows ----------------------------------------------------------------------------------

## Darkens what is behind a window; a click there closes it.
func veil(r: Rect2, close_it := true) -> void:
	area(&"", r, go.bind(Page.LOBBY) if close_it else Callable())
	draw_rect(r, Color(0.0, 0.005, 0.015, 0.66))


func window(r: Rect2, title: String) -> void:
	cover(r)
	draw_rect(r, Color(0.014, 0.026, 0.04, 0.985))
	draw_rect(r, Look.EDGE, false, 2.0)
	say(r.position + Vector2(34, 58), title, 33, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	round_button(&"close", Vector2(r.end.x - 36, r.position.y + 36), 19, go.bind(Page.LOBBY))


func _codes_box() -> Rect2:
	var tall := 420.0 + (codes.size() * 58 + 60 if hosting and open else 70)
	return Rect2((size.x - SOCIAL) * 0.5 - 400, (size.y - tall) * 0.5, 800, tall)


func _codes(main: Rect2) -> void:
	veil(main)
	var r := _codes_box()
	window(r, "Kodla katıl")
	var y := r.position.y + 104
	tell(Vector2(r.position.x + 34, y), r.size.x - 68, "Arkadaşların sağdaki listede görünüyorsa koda gerek yok. Kod, aynı ağda olmayan bir arkadaş için.", 19, Look.DIM)
	y += 74
	if hosting and open:
		for i in codes.size():
			var c: Array = codes[i]
			say(Vector2(r.position.x + 34, y + 30), c[1], 19, Look.DIM)
			say(Vector2(r.position.x + 210, y + 32), c[0], 28, Look.GOLD if i == 0 else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
			button(StringName("copy%d" % i), Rect2(r.end.x - 176, y, 142, 46), "Kopyala", func() -> void:
				DisplayServer.clipboard_set(c[0])
				tell_all("Kod kopyalandı: %s" % c[0]), 19)
			y += 58
		tell(Vector2(r.position.x + 34, y + 24), r.size.x - 68, door, 18, Look.DIM)
	elif hosting:
		button(&"open_here", Rect2(r.get_center().x - 200, y, 400, 50), "Odamı aç ve kodunu göster", func() -> void: open_asked.emit(true), 20, Look.GOLD)
	draw_line(Vector2(r.position.x + 34, r.end.y - 214), Vector2(r.end.x - 34, r.end.y - 214), LINE, 1.0)
	say(Vector2(r.get_center().x, r.end.y - 176), "Arkadaşının gönderdiği kod", 20, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	button(&"paste", Rect2(r.get_center().x - 250, r.end.y - 82, 244, 50), "Panodan yapıştır", func() -> void:
		code_box.text = DisplayServer.clipboard_get().strip_edges().left(24)
		join_asked.emit(code_box.text), 20)
	button(&"join", Rect2(r.get_center().x + 6, r.end.y - 82, 244, 50), "Katıl", func() -> void: join_asked.emit(code_box.text), 20, Look.GOLD)


func _wait_box(main: Rect2) -> void:
	veil(main, false)
	var r := Rect2(main.get_center() - Vector2(300, 120), Vector2(600, 240))
	cover(r)
	draw_rect(r, Color(0.014, 0.026, 0.04, 0.985))
	draw_rect(r, Look.EDGE, false, 2.0)
	say(Vector2(r.get_center().x, r.position.y + 66), wait_words, 28, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	for n in 5:
		draw_circle(Vector2(r.get_center().x + (n - 2) * 26, r.position.y + 112), 5.0 + 3.0 * maxf(sin(clock * 5.0 - n * 0.7), 0.0), TEAL)
	button(&"leave", Rect2(r.get_center().x - 110, r.end.y - 80, 220, 50), "Vazgeç", leave_asked.emit)


func _notice(main: Rect2) -> void:
	var a := clampf(notice_left * 2.0, 0.0, 1.0)
	var wide := minf(Look.plain().get_string_size(notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 64, main.size.x - 80)
	var r := Rect2(main.get_center().x - wide * 0.5, 24, wide, 56)
	draw_rect(r, Color(0.1, 0.07, 0.02, 0.95 * a))
	draw_rect(r, Color(Look.GOLD, a), false, 1.5)
	say(r.get_center() + Vector2(0, 8), notice, 22, Color(Look.TEXT, a), HORIZONTAL_ALIGNMENT_CENTER)


## "Ahmet calls you": yes or no.
func _call_box(main: Rect2) -> void:
	var r := Rect2(main.end.x - 520, main.end.y - 230, 500, 206)
	cover(r)
	draw_rect(r, Color(0.02, 0.06, 0.06, 0.985))
	draw_rect(r, TEAL.lerp(Color.WHITE, 0.25 + 0.25 * sin(clock * 5.0)), false, 2.5)
	say_in(r.size.x - 56, r.position + Vector2(28, 54), "%s seni çağırıyor" % calling["name"], 27, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	say(r.position + Vector2(28, 88), "%s   ·   %s   ·   %d/%d kişi" % [Maps.LIST[calling["map"]]["name"], Difficulty.NAMES[calling["level"]], calling["players"], Party.MAX_PLAYERS], 19, Look.DIM)
	button(&"call_yes", Rect2(r.position + Vector2(28, 124), Vector2(214, 54)), "Katıl", func() -> void:
		var to := calling
		calling = {}
		room_asked.emit(to), 22, Look.GOLD)
	button(&"call_no", Rect2(r.position + Vector2(258, 124), Vector2(214, 54)), "Şimdi değil", func() -> void: calling = {}, 22)
