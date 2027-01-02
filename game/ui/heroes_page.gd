class_name HeroesPage
extends RefCounted
## Who I am and what I carry. At the top everybody there is; the chosen one fills the page. At the left his numbers and
## what his class is good and bad at, at the right either what he can do or the stones, three for E and three for R.
## Choosing takes effect at once: what stands here is what goes into the next run.

const WIDE := 488.0                  ## of the column at the right
const LEFT := 440.0
const HARD_TONES: Array[Color] = [Color(0.45, 0.95, 0.5), Color(1.0, 0.8, 0.4), Color(1.0, 0.56, 0.44)]
const GOOD := Color(0.5, 0.95, 0.55)
const BAD := Color(1.0, 0.6, 0.42)
const COLUMNS := 5


static func draw(s: RoomScreen, main: Rect2) -> void:
	s.backdrop(main)
	var clear := Color(Stage.NIGHT, 0.0)
	s.shade(Rect2(main.end.x - 860, 0, 860, main.size.y), clear, Color(Stage.NIGHT, 0.9))
	s.area(&"", main)                       # clicks between the things do nothing
	var hero := shown(s)
	_heads(s, main, hero)
	_who(s, Rect2(40, 124, LEFT, main.size.y - 124), hero)
	_live(s, Rect2(40, main.end.y - 306, LEFT, 198), hero)
	var r := Rect2(main.end.x - WIDE - 32, 124, WIDE, main.size.y - 250)
	_tabs(s, r, hero)
	if s.stones_open:
		_bag(s, Rect2(r.position + Vector2(0, 60), r.size - Vector2(0, 60)), hero)
	else:
		_kit(s, Rect2(r.position + Vector2(0, 60), r.size - Vector2(0, 60)), hero)
	_bottom(s, main, hero)


## Whom the page is about: a locked one can be looked at, but not chosen.
static func shown(s: RoomScreen) -> int:
	return s.looked if s.looked >= 0 else int(s.seats[s.me]["hero"])


# --- everybody ------------------------------------------------------------------------------------

static func _heads(s: RoomScreen, main: Rect2, hero: int) -> void:
	var step := minf((main.size.x - 120.0) / Hero.COUNT, 84.0)
	var from := main.get_center().x - step * (Hero.COUNT - 1) * 0.5
	for i in Hero.COUNT:
		var who := HeroInfo.LIST[i]
		var id := StringName("hero%d" % i)
		var open := Progress.hero_open(i)
		var mid := Vector2(from + i * step, 58)
		var big := i == hero
		var lit := s.area(id, Rect2(mid - Vector2(step * 0.5, 40), Vector2(step, 84)), s._choose.bind(i))
		var radius := (37.0 if big else 29.0) + 3.0 * lit
		if big:
			for n in 3:
				s.draw_circle(mid, radius + 4.0 + n * 4.0, Color(who["tone"], 0.11))
		s.draw_circle(mid, radius + 2.0, Color(0.01, 0.015, 0.025))
		Look.round_face(s, i, mid, radius, Color.WHITE if open else Color(0.26, 0.28, 0.34))
		s.draw_arc(mid, radius + 1.0, 0, TAU, 48, who["tone"] if big else Stage.LINE.lerp(who["tone"], lit), 3.5 if big else 2.0, true)
		if not open:
			s.draw_texture_rect(Look.icon("locked"), Rect2(mid - Vector2(12, 12), Vector2(24, 24)), false, Look.GOLD if lit > 0.5 or big else Color(Look.GOLD, 0.8))
		elif i < 9 and not big:                  # the keys end there
			s.say(mid + Vector2(-radius * 0.9, -radius * 0.72), str(i + 1), 15, Color(Look.TEXT, 0.6), HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
		if s.hot == id and not big:
			var wide := Look.bold().get_string_size(who["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 24
			s.draw_rect(Rect2(mid.x - wide * 0.5, 98, wide, 30), Color(0.01, 0.015, 0.025, 0.94))
			s.say(Vector2(mid.x, 119), who["name"], 19, who["tone"], HORIZONTAL_ALIGNMENT_CENTER, Look.bold())


# --- the one ----------------------------------------------------------------------------------------

static func _who(s: RoomScreen, r: Rect2, hero: int) -> void:
	var who := HeroInfo.LIST[hero]
	var trait_of := Traits.LIST[hero]
	var x := r.position.x
	var y := r.position.y
	var dark := Color(Stage.NIGHT, 0.62)                 # so that the words stand on any painting
	s.draw_rect(Rect2(0, y + 150, x + r.size.x + 10, 490), dark)
	s.shade(Rect2(x + r.size.x + 10, y + 150, 90, 490), dark, Color(Stage.NIGHT, 0.0))
	s.say_in(r.size.x, Vector2(x, y + 62), who["name"], 60, who["tone"], HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.say_in(r.size.x, Vector2(x + 2, y + 96), who["role"], 22, Look.TEXT)
	# In three words: how he strikes, from where, and how hard he is to play.
	var type: int = Arsenal.HERO_TYPE[hero]
	var at := x
	for chip: Array in [["Fiziksel hasar" if type == Arsenal.Type.PHYSICAL else "Yetenek hasarı", Look.HARM[type], str(Arsenal.TYPE_ICONS[type])], ["Menzilli" if trait_of["far"] else "Yakın dövüş", Look.TEXT, "sniper" if trait_of["far"] else "brawler"], [Traits.HARD[trait_of["hard"]], HARD_TONES[trait_of["hard"]], ""]]:
		var wide := Look.bold().get_string_size(chip[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + (46.0 if chip[2] != "" else 24.0)
		var box := Rect2(at, y + 114, wide, 32)
		s.draw_rect(box, Color(chip[1] as Color, 0.12))
		s.draw_rect(box, Color(chip[1] as Color, 0.6), false, 1.5)
		if chip[2] != "":
			s.draw_texture_rect(Look.icon(chip[2]), Rect2(box.position + Vector2(9, 6), Vector2(20, 20)), false, chip[1])
		s.say(Vector2(box.end.x - 12, box.position.y + 22), chip[0], 18, chip[1], HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
		at += wide + 8.0
	y += 166
	y = _numbers(s, Rect2(x, y, r.size.x, 0), hero)
	y = _traits(s, Rect2(x, y + 18, r.size.x, 0), hero)
	# The two weapons his class handles best.
	s.say(Vector2(x, y + 32), "Yatkın silahları", 19, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.say(Vector2(x + r.size.x, y + 32), "%%%d daha sert, daha sık çıkar" % roundi((Traits.FOND - 1.0) * 100.0), 17, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	for n in 2:
		var id: StringName = trait_of["fond"][n]
		var box := Rect2(x + n * (r.size.x * 0.5 + 4.0), y + 44, r.size.x * 0.5 - 4.0, 52)
		Look.note(s, box, id, 1)
		s.draw_rect(box, Color(0.02, 0.035, 0.05, 0.8))
		s.draw_rect(box, Stage.LINE.darkened(0.2), false, 1.5)
		s.draw_texture_rect(Look.icon(str(id)), Rect2(box.position + Vector2(8, 7), Vector2(38, 38)), false, Look.HARM[Arsenal.type(id)])
		s.say_in(box.size.x - 64, box.position + Vector2(56, 33), Arsenal.LIST[id]["name"], 19, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	# And the three passives that suit it.
	y += 100
	s.say(Vector2(x, y + 22), "Yatkın pasifleri", 19, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.say(Vector2(x + r.size.x, y + 22), "daha sık çıkar", 17, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	var third := (r.size.x - 16.0) / 3.0
	for n in 3:
		var id: StringName = trait_of["calm"][n]
		var box := Rect2(x + n * (third + 8.0), y + 32, third, 38)
		Look.note(s, box, id, 1)
		s.draw_rect(box, Color(0.02, 0.035, 0.05, 0.8))
		s.draw_rect(box, Stage.LINE.darkened(0.2), false, 1.5)
		s.draw_texture_rect(Look.icon(str(id)), Rect2(box.position + Vector2(6, 7), Vector2(24, 24)), false, Look.tone(id))
		s.say_in(box.size.x - 40, box.position + Vector2(35, 25), Arsenal.LIST[id]["name"], 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())


## What he starts a run with, and in gold what the blacksmith has added.
static func _numbers(s: RoomScreen, r: Rect2, hero: int) -> float:
	var own := start(hero, false)
	var now := start(hero, true)
	var cells := [["might", "Fiziksel hasar", now.might * now.physical, own.might * own.physical, "%", &"n_physical"], ["sorcery", "Yetenek hasarı", now.might * now.sorcery, own.might * own.sorcery, "%", &"n_sorcery"],
			["max_hp", "Azami can", now.max_hp, own.max_hp, "", &""], ["armor", "Zırh", now.armor, own.armor, "", &"n_armor"],
			["haste", "Saldırı hızı", now.haste, own.haste, "%", &"n_haste"], ["crit", "Kritik şansı", now.crit, own.crit, "%", &"n_crit"]]
	for n in cells.size():
		var c: Array = cells[n]
		var box := Rect2(r.position + Vector2((n % 2) * (r.size.x * 0.5 + 4.0), (n / 2) * 40.0), Vector2(r.size.x * 0.5 - 4.0, 36))
		if BuildPanel.NUMBERS.has(c[5]):
			Look.note(s, box, c[5], 0)
		s.draw_rect(box, Color(0.02, 0.035, 0.05, 0.72))
		var tone := Look.HARM[n + 1] if n < 2 else Look.DIM
		s.draw_texture_rect(Look.icon(c[0]), Rect2(box.position + Vector2(8, 7), Vector2(22, 22)), false, tone)
		s.say(box.position + Vector2(38, 25), c[1], 18, Look.DIM)
		var words := ("%" + str(roundi(float(c[2]) * 100.0))) if c[4] == "%" else Arsenal.number(snappedf(c[2], 0.1))
		s.say(Vector2(box.end.x - 10, box.position.y + 26), words, 21, Look.GOLD if float(c[2]) > float(c[3]) + 0.001 else Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	return r.position.y + 120.0


static var _starts := {}

## The hero as he stands at the beginning of a run, with or without what was bought for him.
static func start(hero: int, bought: bool) -> PlayerState:
	var key := [hero, Progress.perks.duplicate() if bought else []]
	if not _starts.has(key):
		if _starts.size() > 80:
			_starts.clear()
		var p := PlayerState.new()
		p.hero = hero
		Hero.of(hero).setup(p)
		Traits.apply(p)
		if bought:
			Perks.apply(p, Progress.perks)
		_starts[key] = p
	return _starts[key]


## Good at the left, bad at the right.
static func _traits(s: RoomScreen, r: Rect2, hero: int) -> float:
	var half := r.size.x * 0.5
	var rows := [0, 0]
	for side in 2:
		var tone := GOOD if side == 0 else BAD
		s.say(Vector2(r.position.x + side * (half + 4.0), r.position.y + 18), ["Artıları", "Eksileri"][side], 19, tone, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		s.draw_line(Vector2(r.position.x + side * (half + 4.0), r.position.y + 27), Vector2(r.position.x + side * (half + 4.0) + half - 4.0, r.position.y + 27), Color(tone, 0.35), 1.5)
	for line: Array in Traits.lines(hero):
		var side := 0 if line[1] else 1
		var at := Vector2(r.position.x + side * (half + 4.0), r.position.y + 52 + rows[side] * 27.0)
		s.say_in(half - 8.0, at, line[0], 20, (GOOD if line[1] else BAD).lerp(Look.TEXT, 0.25), HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		rows[side] += 1
	return r.position.y + 36.0 + 27.0 * maxi(maxi(rows[0], rows[1]), 4)


## The hero fighting, with the stones he carries. Says what he is showing.
static func _live(s: RoomScreen, box: Rect2, hero: int) -> void:
	s.draw_rect(box, Color(0.02, 0.025, 0.03))
	s.live = -1
	if DisplayServer.get_name() != "headless":
		if s.demo == null:
			s.demo = Demo.new()
			s.add_child(s.demo)
		s.draw_texture_rect(s.demo.watch(hero, Progress.build(hero)), box, false)
		s.live = s.demo.act
		s.draw_rect(Rect2(box.position, Vector2(66, 32)), Color(0.01, 0.015, 0.025, 0.75))
		if s.demo.evolved:
			s.draw_rect(Rect2(box.end.x - 152, box.position.y, 152, 32), Color(0.01, 0.015, 0.025, 0.75))
		if s.demo.evolved:
			s.say(box.position + Vector2(box.size.x - 12, 24), "Evrimleşmiş hali", 17, Look.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
		s.say(box.position + Vector2(12, 24), ["Silah", "E", "R"][s.live], 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.draw_rect(box, Stage.LINE, false, 1.5)


# --- at the right: what he can do --------------------------------------------------------------------

static func _tabs(s: RoomScreen, r: Rect2, _hero: int) -> void:
	var half := (r.size.x - 8.0) * 0.5
	for n in 2:
		var on := s.stones_open == (n == 1)
		var box := Rect2(r.position + Vector2(n * (half + 8.0), 0), Vector2(half, 46))
		var lit := s.area([&"tab_kit", &"tab_stones"][n], box, func() -> void:
			s.stones_open = n == 1
			s.socket_at = -1)
		s.draw_rect(box, Color(0.09, 0.075, 0.03, 0.94) if on else Color(0.02, 0.035, 0.05, 0.88))
		s.draw_rect(box, Look.GOLD if on else Stage.LINE.lerp(Look.GOLD, lit), false, 2.0 if on else 1.5)
		var words: String = ["Yetenekler", "Taş envanteri"][n]
		s.say(box.get_center() + Vector2(0, 8), words, 21, Look.GOLD if on else Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
		if n == 1 and Progress.unseen():
			s.draw_circle(box.position + Vector2(box.size.x - 6, 6), 7, Look.GOLD)


static func _kit(s: RoomScreen, r: Rect2, hero: int) -> void:
	var who := HeroInfo.LIST[hero]
	var y := r.position.y
	var parts := [["Silah", Arsenal.HERO_WEAPON[hero], who["weapon"], 0], ["Pasif", &"", who["passive"], -1], ["E", Arsenal.HERO_SKILL[hero], who["skill"], 1], ["R   ·   %d. seviyede açılır" % PlayerState.ULT_LEVEL, Arsenal.HERO_ULT[hero], who["ultimate"], 2]]
	for part: Array in parts:
		var id: StringName = part[1]
		var no: int = part[3]
		var tall: float = [92.0, 176.0, 176.0, 112.0][no]
		var box := Rect2(r.position.x, y, r.size.x, tall)
		var on := s.live == no
		s.draw_rect(box, Color(0.02, 0.035, 0.05, 0.9))
		if on:                                  # what he is showing right now
			s.draw_rect(box, Color(who["tone"], 0.09))
		s.draw_rect(box, who["tone"] if on else Stage.LINE.darkened(0.25), false, 2.0 if on else 1.5)
		var icon := Rect2(box.position + Vector2(14, 14), Vector2(64, 64))
		if id != &"":                           # its numbers and how it evolves
			Look.note(s, Rect2(box.position, Vector2(box.size.x, 104)), id, 1)
		s.draw_rect(icon, (who["tone"] as Color).darkened(0.8))
		s.draw_texture_rect(Look.icon(str(id) if id != &"" else "hero%d" % hero), icon.grow(-7), false, who["tone"] if id != &"" else who["special"])
		s.draw_rect(icon, Stage.LINE, false, 1.5)
		s.say(box.position + Vector2(94, 30), part[0], 18, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		if id != &"":
			s.say(Vector2(box.end.x - 14, box.position.y + 30), Arsenal.TYPES[Arsenal.type(id)], 17, Look.HARM[Arsenal.type(id)], HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
		var text: String = part[2]
		var px := 20 if Look.plain().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 110, 20).y < 62.0 else 18
		s.tell(box.position + Vector2(94, 54), box.size.x - 108, text, px, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 3)
		if no > 0:
			s.draw_line(box.position + Vector2(14, 112), Vector2(box.end.x - 14, box.position.y + 112), Stage.LINE.darkened(0.4), 1.0)
			_row(s, Vector2(box.position.x + 42, box.position.y + 142), hero, no)
		y += tall + 10.0
	_builds(s, Rect2(r.position.x, y + 2, r.size.x, 42), hero)


## The three sockets of an ability with the names of what sits in them.
static func _row(s: RoomScreen, at: Vector2, hero: int, part: int) -> void:
	var own := Progress.build(hero)
	for n in Stones.SLOTS:
		var place := (part - 1) * Stones.SLOTS + n
		var id := own[place]
		var mid := at + Vector2(n * 152.0, 0)
		_socket(s, mid, 23.0, hero, place, id, Rect2(mid - Vector2(28, 28), Vector2(150, 56)))
		s.say_in(90.0, mid + Vector2(32, 6), Arsenal.LIST[id]["name"] if id != &"" else "Boş", 17, Look.tone(id).lerp(Look.TEXT, 0.35) if id != &"" else Color(0.5, 0.52, 0.57))


static func _socket(s: RoomScreen, mid: Vector2, radius: float, hero: int, place: int, id: StringName, spot: Rect2) -> void:
	var lit := s.area(StringName("socket%d" % place), spot, tap_socket.bind(s, hero, place))
	if s.stones_open and s.socket_at == place:
		s.draw_circle(mid, radius + 7.0, Color(Look.GOLD, 0.16 + 0.1 * sin(s.clock * 5.0)))
		s.draw_arc(mid, radius + 6.0, 0, TAU, 40, Look.GOLD, 2.5, true)
	Look.socket(s, mid, radius, id, Stones.tier_of(Progress.copies(id)) if id != &"" else 0, Stones.E if place < Stones.SLOTS else Stones.R, hero, lit)


## Three sets to change between, and two hands that help.
static func _builds(s: RoomScreen, r: Rect2, hero: int) -> void:
	s.say(r.position + Vector2(2, 28), "Dizilim", 19, Look.DIM)
	for n in Progress.TABS:
		var box := Rect2(r.position + Vector2(74 + n * 54.0, 0), Vector2(48, r.size.y))
		var on := Progress.tab(hero) == n
		var lit := s.area(StringName("build%d" % n), box, func() -> void:
			Progress.set_tab(hero, n)
			s.socket_at = -1
			s.bought.emit())
		s.draw_rect(box, Color(0.09, 0.075, 0.03, 0.94) if on else Color(0.02, 0.035, 0.05, 0.88))
		s.draw_rect(box, Look.GOLD if on else Stage.LINE.lerp(Look.GOLD, lit), false, 2.0 if on else 1.5)
		s.say(box.get_center() + Vector2(0, 8), Stones.ROMAN[n + 1], 20, Look.GOLD if on else Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	s.button(&"suggest", Rect2(r.end.x - 238, r.position.y, 114, r.size.y), "Öner", func() -> void:
		Progress.set_build(hero, Stones.suggest(hero, Progress.tiers()))
		s.socket_at = -1
		Sounds.ui(&"socket")
		s.bought.emit(), 19, Look.GOLD)
	var full := Progress.build(hero).any(func(id: StringName) -> bool: return id != &"")
	s.button(&"strip", Rect2(r.end.x - 116, r.position.y, 116, r.size.y), "Boşalt", _strip.bind(s, hero) if full else Callable(), 19)


static func _strip(s: RoomScreen, hero: int) -> void:
	Progress.set_build(hero, [&"", &"", &"", &"", &"", &""] as Array[StringName])
	Sounds.ui(&"unsocket")
	s.bought.emit()


# --- at the right: the stones -------------------------------------------------------------------------

static func _bag(s: RoomScreen, r: Rect2, hero: int) -> void:
	var who := HeroInfo.LIST[hero]
	var own := Progress.build(hero)
	var half := (r.size.x - 8.0) * 0.5
	for part: int in [Stones.E, Stones.R]:
		var id := Stones.ability(hero, part)
		var box := Rect2(r.position + Vector2((part - 1) * (half + 8.0), 0), Vector2(half, 140))
		s.draw_rect(box, Color(0.02, 0.035, 0.05, 0.92))
		s.draw_rect(box, who["tone"] if s.live == part else Stage.LINE.darkened(0.2), false, 2.0 if s.live == part else 1.5)
		var icon := Rect2(box.position + Vector2(10, 10), Vector2(38, 38))
		Look.note(s, Rect2(box.position, Vector2(half, 56)), id, 1)
		s.draw_rect(icon, (who["tone"] as Color).darkened(0.8))
		s.draw_texture_rect(Look.icon(str(id)), icon.grow(-4), false, who["tone"])
		s.say(box.position + Vector2(58, 37), "E" if part == Stones.E else "R", 24, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.title())
		s.say_in(half - 96, box.position + Vector2(84, 36), Arsenal.LIST[id]["name"], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		for n in Stones.SLOTS:
			var place := (part - 1) * Stones.SLOTS + n
			var mid := Vector2(box.get_center().x + (n - 1) * 74.0, box.position.y + 94)
			_socket(s, mid, 30.0, hero, place, own[place], Rect2(mid - Vector2(36, 36), Vector2(72, 76)))
	_builds(s, Rect2(r.position.x, r.position.y + 152, r.size.x, 42), hero)
	# All there are, those not found yet as a shadow.
	var top := r.position.y + 208.0
	var step := Vector2(r.size.x / COLUMNS, 88)
	var about: StringName = s.stone_at
	for i in Stones.KEYS.size():
		var id := Stones.KEYS[i]
		var box := Rect2(Vector2(r.position.x + (i % COLUMNS) * step.x, top + (i / COLUMNS) * step.y) + Vector2(2, 2), step - Vector2(4, 4))
		if box.has_point(s.cursor()):
			about = id
			s.stone_at = id
			Progress.see(id)
		_stone(s, box, id, hero, own.find(id))
	top += step.y * ceili(float(Stones.KEYS.size()) / COLUMNS) + 8.0
	_about(s, Rect2(r.position.x, top, r.size.x, r.end.y - top), about if about != &"" else _first(own), hero)


static func _first(own: Array[StringName]) -> StringName:
	for id in own:
		if id != &"":
			return id
	return Stones.KEYS[0]


static func _stone(s: RoomScreen, box: Rect2, id: StringName, hero: int, place: int) -> void:
	var copies := Progress.copies(id)
	var tier := Stones.tier_of(copies)
	var tone := Look.tone(id)
	var lit := s.area(StringName("stone_" + str(id)), box, tap_stone.bind(s, hero, id) if tier > 0 else Callable())
	var on := place >= 0
	s.draw_rect(box, Color(tone, 0.13).blend(Color(0.02, 0.03, 0.045, 0.5)) if on else Color(0.02, 0.03, 0.045, 0.9))
	s.draw_rect(box, tone if on or s.stone_at == id else Stage.LINE.darkened(0.35).lerp(tone, lit), false, 2.0 if on or s.stone_at == id else 1.5)
	var k := 27.0 + 3.0 * lit
	var mid := Vector2(box.get_center().x, box.position.y + 35)
	s.draw_texture_rect(Look.picture(id), Rect2(mid - Vector2(k, k), Vector2(k, k) * 2.0), false, Color.WHITE if tier > 0 else Color(0.2, 0.22, 0.28, 0.75))
	if tier > 0:
		Look.tier_marks(s, Vector2(mid.x, box.end.y - 12), 4.5, tier, tone, Stones.TIERS)
		if Progress.is_new(id):
			s.draw_circle(box.position + Vector2(10, 10), 5.0, Look.GOLD)
	else:
		s.draw_texture_rect(Look.icon("locked"), Rect2(Vector2(mid.x - 8, box.end.y - 21), Vector2(16, 16)), false, Color(0.45, 0.46, 0.5))
	if on:
		var tag := Rect2(box.end.x - 22, box.position.y, 22, 22)
		s.draw_rect(tag, tone.darkened(0.45))
		s.say(tag.get_center() + Vector2(0, 6), "E" if place < Stones.SLOTS else "R", 16, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())


## What the stone under the cursor would do for this hero, in E and in R.
static func _about(s: RoomScreen, r: Rect2, id: StringName, hero: int) -> void:
	var copies := Progress.copies(id)
	var tier := Stones.tier_of(copies)
	var tone := Look.tone(id)
	var box := Rect2(r.position, Vector2(r.size.x, 220.0))
	s.draw_rect(box, Color(0.015, 0.024, 0.036, 0.95))
	s.draw_rect(box, Color(tone, 0.55), false, 1.5)
	s.draw_texture_rect(Look.picture(id), Rect2(box.position + Vector2(8, 6), Vector2(62, 62)), false, Color.WHITE if tier > 0 else Color(0.3, 0.32, 0.38))
	s.say_in(210.0, box.position + Vector2(80, 32), Arsenal.LIST[id]["name"], 23, tone.lerp(Look.TEXT, 0.2), HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.say(box.position + Vector2(80, 57), "%s taşı" % Stones.GROUPS[Stones.DATA[id]["group"]], 17, Look.DIM)
	var end := box.end.x - 14
	if tier == 0:
		s.say(Vector2(end, box.position.y + 31), "Henüz düşmedi", 18, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
		s.say(Vector2(end, box.position.y + 56), "Krallar ve devler bırakır", 16, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		s.say(Vector2(end, box.position.y + 31), "%s. kademe" % Stones.ROMAN[tier], 18, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
		s.say(Vector2(end, box.position.y + 56), "en yüksek" if tier == Stones.TIERS else "sonraki için %d / %d" % [copies, Stones.NEED[tier]], 16, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	var y := box.position.y + 80.0
	for part: int in [Stones.E, Stones.R]:
		var good := Stones.fit(hero, part, id)
		s.draw_line(Vector2(box.position.x + 12, y), Vector2(end, y), Stage.LINE.darkened(0.45), 1.0)
		s.say(Vector2(box.position.x + 26, y + 26), "E" if part == Stones.E else "R", 21, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
		if good != 1:
			s.draw_circle(Vector2(box.position.x + 26, y + 42), 4.0, GOOD if good == 2 else Color(0.5, 0.5, 0.55))
		var says := Stones.says(id, part, maxi(tier, 1), hero)
		var but := Stones.why_not(hero, part, id)
		var wide := end - box.position.x - 50
		if but != "":                        # there are two lines: if what it does takes both, why it is of no use here is worth more
			says = says + "\n" + but if Look.plain().get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x < wide else Look.caps(but.substr(4, 1)) + but.substr(5)
		s.tell(Vector2(box.position.x + 50, y + 22), wide, says, 18, Look.TEXT if good > 0 else Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, 2)
		y += 54.0
	# What it brings along on the cards.
	s.draw_line(Vector2(box.position.x + 12, y), Vector2(end, y), Stage.LINE.darkened(0.45), 1.0)
	var x := box.position.x + 14.0
	x += s.say(Vector2(x, y + 22), "Sık gelen kartlar", 17, Look.DIM) + 12.0
	for of: StringName in Stones.CALLS[id]:
		var words: String = Arsenal.LIST[of]["name"]
		var wide := Look.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		Look.note(s, Rect2(x, y + 4, wide + 28, 24), of, 1)
		s.draw_texture_rect(Look.icon(str(of)), Rect2(x, y + 6, 20, 20), false, Look.tone(of))
		s.say(Vector2(x + 26, y + 22), words, 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		x += wide + 42.0


## A full socket gives its stone back, an empty one waits for the next stone.
static func tap_socket(s: RoomScreen, hero: int, place: int) -> void:
	if not s.stones_open:
		s.stones_open = true
		s.socket_at = place
		return
	if Progress.build(hero)[place] != &"":
		Progress.socket(hero, place, &"")
		Sounds.ui(&"unsocket")
		s.socket_at = place
		s.bought.emit()
	else:
		s.socket_at = -1 if s.socket_at == place else place


## A stone goes where I pointed before, or where it does most; one that is in use comes out again.
static func tap_stone(s: RoomScreen, hero: int, id: StringName) -> void:
	var own := Progress.build(hero)
	var place := s.socket_at
	if place < 0 and id in own:
		Progress.socket(hero, own.find(id), &"")
		Sounds.ui(&"unsocket")
		s.bought.emit()
		return
	if place < 0:
		place = _place_for(hero, id, own)
	if place < 0:
		s.tell_all("Altı yuva da dolu. Önce birini boşalt.")
		Sounds.ui(&"thud")
		return
	Progress.socket(hero, place, id)
	Sounds.ui(&"socket")
	s.bought.emit()
	s.socket_at = -1


static func _place_for(hero: int, id: StringName, own: Array[StringName]) -> int:
	var first := Stones.E if Stones.fit(hero, Stones.E, id) > Stones.fit(hero, Stones.R, id) else Stones.R
	for part: int in [first, Stones.E + Stones.R - first]:
		for n in Stones.SLOTS:
			if own[(part - 1) * Stones.SLOTS + n] == &"":
				return (part - 1) * Stones.SLOTS + n
	return -1


# --- below ----------------------------------------------------------------------------------------------

static func _bottom(s: RoomScreen, main: Rect2, hero: int) -> void:
	var mid := Vector2(main.get_center().x, main.end.y - 62)
	if Progress.hero_open(hero):
		s.main_button(&"main", mid, "Tamam", s.go.bind(RoomScreen.Page.LOBBY), 320.0, Stage.TEAL)
		return
	var d := Progress.DEEDS[Progress.deed_of(hero)]
	var box := Rect2(mid.x - 240, mid.y - 76, 480, 112)
	s.draw_rect(box, Color(0.06, 0.045, 0.02, 0.95))
	s.draw_rect(box, Look.GOLD.darkened(0.25), false, 2.0)
	s.draw_texture_rect(Look.icon("locked"), Rect2(box.position + Vector2(20, 24), Vector2(44, 44)), false, Look.GOLD)
	s.say(box.position + Vector2(84, 34), "Açmak için", 18, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.say_in(box.size.x - 104, box.position + Vector2(84, 62), d["text"], 21, Look.TEXT)
	Look.bar(s, Rect2(box.position + Vector2(84, 80), Vector2(box.size.x - 200, 10)), Progress.share(d), Look.GOLD)
	s.say(Vector2(box.end.x - 18, box.position.y + 90), "%d / %d" % [mini(int(Progress.best.get(d["stat"], 0)), int(d["need"])), d["need"]], 18, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
