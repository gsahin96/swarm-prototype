class_name Card
extends Button
## One choice after a level, a chest or a quest. Weapons have cut corners, passives are arched;
## evolutions and ancient powers shimmer. Whatever strikes says which kind of damage it deals.

const SIZE := Vector2(330, 452)

var id: StringName
var rank := 0                       ## before taking it
var number := 1
var p: PlayerState
var kind := 0
var type := 0                       ## of its damage, for the two passives of the one they add to; Arsenal.Type
var evolves := false
var rare := false
var age := 0.0
var lift := 0.0


func _init(player: PlayerState, card: StringName, at: int) -> void:
	p = player
	id = card
	number = at + 1
	rank = p.rank(id)
	kind = Arsenal.kind(id)
	type = Arsenal.TYPE_ICONS.find(id) if kind == Arsenal.Kind.PASSIVE else Arsenal.type(id)
	evolves = rank == Arsenal.TOP and Arsenal.top(id) == Arsenal.EVOLVED
	rare = evolves or kind == Arsenal.Kind.RUNE
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_NONE
	flat = true
	for s: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	age = -0.07 * at


func _process(dt: float) -> void:
	age += dt
	lift = move_toward(lift, 1.0 if is_hovered() else 0.0, dt * 7.0)
	queue_redraw()


func _draw() -> void:
	var born := clampf(age / 0.22, 0.0, 1.0)
	if born <= 0.0:
		return
	var ease_out := 1.0 - (1.0 - born) * (1.0 - born)
	var grow := lerpf(0.86, 1.0, ease_out) * (1.0 + 0.035 * lift)
	draw_set_transform(size * 0.5 * (1.0 - grow) + Vector2(0, 40.0 * (1.0 - ease_out) - 10.0 * lift), 0.0, Vector2(grow, grow))
	modulate.a = born
	var tones := Look.TONES[kind]
	var bright: Color = Look.GOLD if evolves else tones[1]
	var dark: Color = Color(0.2, 0.12, 0.02) if evolves else tones[0]
	if kind == Arsenal.Kind.PASSIVE and type > 0:
		bright = Look.HARM[type]
		dark = bright.darkened(0.83)
	var r := Rect2(Vector2.ZERO, SIZE)
	var shape := _shape(r)
	if rare or lift > 0.0:
		for n in 5:
			var glow := _shape(r.grow(4.0 + n * 5.0))
			glow.append(glow[0])
			draw_polyline(glow, Color(_shimmer(0.0) if rare else bright, 0.16 * (1.0 - n / 5.0) * (1.0 if rare else lift)), 7.0, true)
	var fill := PackedColorArray()
	for v in shape:
		fill.append(Color(dark.lerp(Color(0.02, 0.02, 0.035), clampf(v.y / SIZE.y, 0.0, 1.0)), 0.97))
	draw_polygon(shape, fill)
	if evolves:
		_rays(Vector2(SIZE.x * 0.5, 132))
	var edge := shape.duplicate()
	edge.append(shape[0])
	var colours := PackedColorArray()
	for i in edge.size():
		colours.append(_shimmer(i * 0.13) if rare else bright.darkened(0.15 - 0.15 * lift))
	draw_polyline_colors(edge, colours, 5.0 if rare else 3.5, true)
	_words(bright)
	draw_set_transform(Vector2.ZERO)


func _shape(r: Rect2) -> PackedVector2Array:
	if kind in [Arsenal.Kind.WEAPON, Arsenal.Kind.SKILL, Arsenal.Kind.ULT]:
		return Look.cut(r, 26.0)
	var out := PackedVector2Array()
	for n in 13:
		var a := PI + n * PI / 12.0
		out.append(Vector2(r.get_center().x + cos(a) * r.size.x * 0.5, r.position.y + 44.0 + sin(a) * 44.0))
	out.append(r.end - Vector2(0, 14))
	out.append(r.end - Vector2(14, 0))
	out.append(Vector2(r.position.x + 14, r.end.y))
	out.append(Vector2(r.position.x, r.end.y - 14))
	return out


func _shimmer(at: float) -> Color:
	if evolves:
		return Look.GOLD.lerp(Color(1.0, 0.98, 0.85), 0.5 + 0.5 * sin(age * 3.0 + at * 9.0))
	return Color.from_hsv(fmod(maxf(age, 0.0) * 0.12 + at, 1.0), 0.38, 1.0)


func _rays(at: Vector2) -> void:
	for n in 12:
		var a := n * TAU / 12.0 + age * 0.35
		draw_colored_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - 0.09) * 118, at + Vector2.from_angle(a + 0.09) * 118]), Color(1.0, 0.8, 0.35, 0.13))


func _words(bright: Color) -> void:
	var mid := SIZE.x * 0.5
	var after := rank + 1
	var tag := "Kademe %d" % after
	if evolves:
		tag = "EVRİM"
	elif kind == Arsenal.Kind.RUNE:
		tag = "KADİM GÜÇ"
	elif kind == Arsenal.Kind.GIFT:
		tag = "HEDİYE"
	elif rank == 0:
		tag = "YENİ"
	Look.words(self, Vector2(mid, 42), tag, 21, bright, HORIZONTAL_ALIGNMENT_CENTER, Look.title() if rare else Look.bold())
	var pic := Vector2(mid, 132)
	if kind == Arsenal.Kind.PASSIVE or kind == Arsenal.Kind.RUNE:
		draw_circle(pic, 66, Color(0, 0, 0, 0.35))
		draw_arc(pic, 66, 0, TAU, 48, Color(bright, 0.5), 2.0, true)
	else:
		draw_rect(Rect2(pic - Vector2(66, 66), Vector2(132, 132)), Color(0, 0, 0, 0.42))
		draw_rect(Rect2(pic - Vector2(66, 66), Vector2(132, 132)), Color(bright, 0.8), false, 2.5)
	draw_texture_rect(Look.picture(id, after), Rect2(pic - Vector2(54, 54), Vector2(108, 108)), false, bright.lightened(0.35))
	if evolves:
		Look.star(self, pic + Vector2(60, 60), 17, Look.GOLD)
	var top := Arsenal.top(id)
	if kind != Arsenal.Kind.RUNE and kind != Arsenal.Kind.GIFT:
		var dots := mini(top, Arsenal.TOP)
		for n in dots:
			var at := Vector2(mid + (n - (dots - 1) * 0.5) * 21.0, 216)
			draw_circle(at, 6.5, Color(0, 0, 0, 0.6))
			draw_circle(at, 4.8, bright if n < after else Color(0.3, 0.3, 0.33))
	var called := Arsenal.title(id, after)
	var px := 24
	while Look.title().get_string_size(Look.caps(called), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > SIZE.x - 34 and px > 17:
		px -= 1
	Look.words(self, Vector2(mid, 256), called, px, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	var changes := Arsenal.changes(id, rank)
	var y := 286.0
	if type > 0 and kind != Arsenal.Kind.PASSIVE:
		_harm(mid, 281.0)
		y = 311.0
	if changes.is_empty() or evolves:
		y += _several(Arsenal.words(id, after), y) + 6.0
	if kind == Arsenal.Kind.PASSIVE and after > 1:
		Look.words(self, Vector2(mid, y + 8.0), "Kademeler toplanır: şimdi %d katı" % after, 18, Look.GREEN, HORIZONTAL_ALIGNMENT_CENTER, Look.plain(), 0)
	if kind == Arsenal.Kind.PASSIVE and type > 0:
		_helped(mid)
	changes = changes.slice(0, 2 if evolves else 4)
	var axis := mid + 2.0                       # between what it is called and how much it is, to the left for long numbers
	for c: Array in changes:
		axis = minf(axis, SIZE.x - 16.0 - Look.plain().get_string_size(c[1] + "  ›  ", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x - Look.bold().get_string_size(c[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x)
	for i in changes.size():
		var c: Array = changes[i]
		Look.words(self, Vector2(axis - 14, y + i * 27.0), c[0], 20, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.plain(), 0)
		var wide := Look.words(self, Vector2(axis, y + i * 27.0), c[1] + "  ›  ", 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.plain(), 0)
		Look.words(self, Vector2(axis + wide, y + i * 27.0), c[2], 21, Look.GREEN, HORIZONTAL_ALIGNMENT_LEFT, Look.bold(), 0)
	_partners(mid)
	Look.words(self, Vector2(SIZE.x - 22, SIZE.y - 16), str(number), 20, Color(bright, 0.8))


## Might and sorcery: whatever of mine deals their kind of damage, in front E and R.
func _helped(mid: float) -> void:
	var mine: Array = ([Arsenal.HERO_SKILL[p.hero], Arsenal.HERO_ULT[p.hero]] + p.weapons).filter(func(w: StringName) -> bool: return Arsenal.type(w) == type)
	if mine.is_empty():
		Look.words(self, Vector2(mid, 356), "Silahlarından hiçbiri bu türden değil", 17, Look.RED.lightened(0.2), HORIZONTAL_ALIGNMENT_CENTER, Look.plain(), 0)
		return
	Look.words(self, Vector2(mid, 348), "Güçlendirdiklerin", 17, Look.HARM[type], HORIZONTAL_ALIGNMENT_CENTER, Look.plain(), 0)
	for i in mine.size():
		var r := Rect2(mid + (i - mine.size() * 0.5) * 34.0 + 2.0, 355, 30, 30)
		draw_rect(r, Color(0, 0, 0, 0.45))
		draw_texture_rect(Look.picture(mine[i], p.rank(mine[i])), r.grow(-3), false, Look.HARM[type].lightened(0.3))
		draw_rect(r, Color(Look.HARM[type], 0.45), false, 1.0)


## Which of the two kinds of damage it deals, and whether this class handles it better than others do.
func _harm(mid: float, y: float) -> void:
	var what := "Fiziksel hasar" if type == Arsenal.Type.PHYSICAL else "Yetenek hasarı"
	var more := "Yatkın +%%%d" % roundi((Traits.FOND - 1.0) * 100.0) if Traits.fond(p.hero, id) else ""
	var wide := 22.0 + Look.plain().get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var mark := 30.0 + Look.bold().get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var x := mid - (wide + (mark + 12.0 if more != "" else 0.0)) * 0.5
	draw_texture_rect(Look.icon(Arsenal.TYPE_ICONS[type]), Rect2(x - 2, y - 16, 20, 20), false, Look.HARM[type])
	Look.words(self, Vector2(x + 22, y), what, 18, Look.HARM[type], HORIZONTAL_ALIGNMENT_LEFT, Look.plain(), 0)
	if more != "":
		var chip := Rect2(x + wide + 12.0, y - 17, mark, 23)
		draw_rect(chip, Color(Look.GREEN, 0.13))
		draw_rect(chip, Color(Look.GREEN, 0.55), false, 1.0)
		var up := chip.position + Vector2(13, 11.5)
		draw_colored_polygon(PackedVector2Array([up + Vector2(0, -5.5), up + Vector2(5.5, 1), up + Vector2(2, 1), up + Vector2(2, 5.5), up + Vector2(-2, 5.5), up + Vector2(-2, 1), up + Vector2(-5.5, 1)]), Look.GREEN)
		Look.words(self, Vector2(chip.position.x + 23, y), more, 16, Look.GREEN, HORIZONTAL_ALIGNMENT_LEFT, null, 0)


## Lines in the middle of the card, smaller when there are many. Returns how high they are.
func _several(what: String, y: float) -> float:
	var room := SIZE.x - 44.0
	var font := Look.plain()
	var px := 21
	while px > 18 and font.get_multiline_string_size(what, HORIZONTAL_ALIGNMENT_CENTER, room, px).y > 80.0:
		px -= 1
	var tall := font.get_multiline_string_size(what, HORIZONTAL_ALIGNMENT_CENTER, room, px).y
	draw_multiline_string(font, Vector2(22, y), what, HORIZONTAL_ALIGNMENT_CENTER, room, px, -1, Look.TEXT)
	if Look.written != null:
		Look.written.append([Rect2(22, y - px * 0.72, room, tall - px * 0.4), what, self])
	return tall


## A weapon names the passive that evolves it; a passive shows whom of mine it helps.
func _partners(mid: float) -> void:
	var y := SIZE.y - 62.0
	if kind == Arsenal.Kind.WEAPON and not evolves:
		var pair: StringName = Arsenal.LIST[id]["pair"]
		var have := p.rank(pair) > 0
		var text := "Evrim: " + str(Arsenal.LIST[pair]["name"])
		var wide := Look.plain().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var x := mid - wide * 0.5 - 17
		draw_circle(Vector2(x, y + 18), 16, Look.TONES[3][0])
		draw_texture_rect(Look.icon(pair), Rect2(x - 12, y + 6, 24, 24), false, Color.WHITE if have else Look.DIM)
		Look.words(self, Vector2(x + 24, y + 24), text, 18, Look.GREEN if have else Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.plain(), 0)
	elif kind == Arsenal.Kind.PASSIVE:
		var mine := p.weapons.filter(func(w: StringName) -> bool: return Arsenal.LIST[w]["pair"] == id and not p.evolved(w))
		if mine.is_empty():
			return
		Look.words(self, Vector2(mid - 6, y + 24), "Evrimleştirir", 18, Look.GREEN, HORIZONTAL_ALIGNMENT_RIGHT if mine.size() > 0 else HORIZONTAL_ALIGNMENT_CENTER, Look.plain(), 0)
		for i in mine.size():
			Look.slot(self, Rect2(mid + 8 + i * 38.0, y + 1, 34, 34), mine[i], p.rank(mine[i]), false)
