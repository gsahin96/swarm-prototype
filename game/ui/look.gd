class_name Look
extends RefCounted
## Fonts, colours, icons and the shapes every screen is drawn with.

const GOLD := Color(0.96, 0.8, 0.42)
const TEXT := Color(0.95, 0.94, 0.9)
const DIM := Color(0.68, 0.69, 0.74)
const PANEL := Color(0.045, 0.045, 0.075, 0.86)
const EDGE := Color(0.5, 0.41, 0.25)
const GREEN := Color(0.45, 0.95, 0.5)
const RED := Color(1.0, 0.42, 0.36)
const SHIELD := Color(0.93, 0.95, 1.0)
const BOON := Color(0.45, 0.7, 1.0)

## Dark and bright tone of each kind of card. Order = Arsenal.Kind.
const TONES: Array[Array] = [[Color(0.05, 0.16, 0.2), Color(0.35, 0.85, 0.9)], [Color(0.22, 0.09, 0.04), Color(1.0, 0.6, 0.25)],
		[Color(0.24, 0.05, 0.08), Color(1.0, 0.35, 0.4)], [Color(0.13, 0.07, 0.25), Color(0.7, 0.5, 1.0)],
		[Color(0.1, 0.08, 0.16), Color(1.0, 0.95, 0.85)], [Color(0.07, 0.17, 0.08), Color(0.5, 0.95, 0.5)], [Color(0.06, 0.07, 0.1), Color(0.8, 0.86, 1.0)]]
## Of the two kinds of damage. Order = Arsenal.Type.
const HARM: Array[Color] = [Color(0.68, 0.69, 0.74), Color(1.0, 0.72, 0.36), Color(0.52, 0.74, 1.0)]

static var _icons := {}
static var _title: Font
static var _bold: Font
static var _plain: Font


static func title() -> Font:
	if _title == null:
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/Cinzel.ttf")
		var ts := TextServerManager.get_primary_interface()
		f.variation_opentype = {ts.name_to_tag("wght"): 650}
		f.opentype_features = {ts.name_to_tag("liga"): 0, ts.name_to_tag("dlig"): 0}     # joined letters swallow the dot of the i
		_title = f
	return _title


static func bold() -> Font:
	if _bold == null:
		_bold = _lined("res://assets/fonts/AlegreyaSans-ExtraBold.ttf", 2)
	return _bold


static func plain() -> Font:
	if _plain == null:
		_plain = _lined("res://assets/fonts/AlegreyaSans-Medium.ttf", 1)
	return _plain


## Figures of equal height, and a little more air between words.
static func _lined(path: String, space: int) -> Font:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
	f.spacing_space = space
	return f


static func icon(called: String) -> Texture2D:
	if not _icons.has(called):
		_icons[called] = load("res://assets/icons/%s.svg" % BORROWED.get(StringName(called), called))
	return _icons[called]


## Things without a card of their own that still turn up in the damage table.
const BORROWED := {&"powder": "keg", &"dragonfire": "breath", &"trebuchet": "site1", &"seal": "site2", &"guide": "hero2"}

static var _art := {}
## Where the face is in each hero's painting, 0 to 1, and how wide a portrait around it is.
const FACES: Array[Vector2] = [Vector2(0.512, 0.33), Vector2(0.508, 0.31), Vector2(0.493, 0.32), Vector2(0.498, 0.33), Vector2(0.5, 0.3), Vector2(0.5, 0.31), Vector2(0.508, 0.3), Vector2(0.504, 0.31), Vector2(0.508, 0.32), Vector2(0.498, 0.3), Vector2(0.5, 0.265), Vector2(0.494, 0.285),
		Vector2(0.51, 0.29), Vector2(0.5, 0.25), Vector2(0.555, 0.33), Vector2(0.495, 0.25), Vector2(0.505, 0.28), Vector2(0.5, 0.29)]


## A painting: "hero0" to "hero17", "map0" to "map8", "world".
static func art(called: String) -> Texture2D:
	if not _art.has(called):
		_art[called] = load("res://assets/art/%s.webp" % called)
	return _art[called]


## A hero's face in a circle or a square.
static func face(c: CanvasItem, hero: int, r: Rect2, tint := Color.WHITE, closer := 2.6) -> void:
	var t := art("hero%d" % hero)
	var s := t.get_size()
	var tall := s.y / closer
	var part := Vector2(tall * r.size.x / r.size.y, tall)
	c.draw_texture_rect_region(t, r, Rect2((FACES[hero] * s - part * 0.5).clamp(Vector2.ZERO, s - part), part), tint)


static func round_face(c: CanvasItem, hero: int, mid: Vector2, radius: float, tint := Color.WHITE, closer := 2.9) -> void:
	var t := art("hero%d" % hero)
	var s := t.get_size()
	var tall := s.y / closer
	var at := (FACES[hero] * s).clamp(Vector2(tall, tall) * 0.5, s - Vector2(tall, tall) * 0.5)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for n in 40:
		var way := Vector2.from_angle(n * TAU / 40.0)
		points.append(mid + way * radius)
		uvs.append((at + way * tall * 0.5) / s)
	c.draw_colored_polygon(points, tint, uvs, t)


## The picture of a weapon, ability or passive as it is at `rank`.
static func picture(id: StringName, rank := 1) -> Texture2D:
	if Stones.DATA.has(id):
		return art("stones/" + str(id))
	if BORROWED.has(id):
		return icon(BORROWED[id])
	return icon(str(id) + "_evo" if rank >= Arsenal.EVOLVED and Arsenal.LIST[id].has("evo") else str(id))


static func tone(id: StringName, rank := 1) -> Color:
	if Stones.DATA.has(id):
		return Stones.DATA[id]["tone"]
	return GOLD if rank >= Arsenal.EVOLVED else TONES[Arsenal.kind(id)][1]


## A socket with its stone, or an empty one (&""). The tier stands below it as one to three sparks. `part` and `hero` say what
## the cursor explains; `hero` -1 = whoever Look.whose is.
static func socket(c: CanvasItem, mid: Vector2, radius: float, id: StringName, tier: int, part := 0, hero := -1, lit := 0.0, sparks := true) -> void:
	var t := tone(id) if id != &"" else Color(0.42, 0.44, 0.5)
	if id != &"" and c == noting:
		spots.append([Rect2(mid - Vector2(radius, radius), Vector2(radius, radius) * 2.0), id, part * 10 + tier, whose, [], hero])
	c.draw_circle(mid, radius, Color(0.012, 0.016, 0.026, 0.96))
	if id != &"":
		c.draw_circle(mid, radius * 0.86, Color(t, 0.16 + 0.12 * lit))
		var k := radius * 0.84
		c.draw_texture_rect(picture(id), Rect2(mid - Vector2(k, k), Vector2(k, k) * 2.0), false)
	else:
		for n in 4:
			var way := Vector2.from_angle(n * PI / 2.0)
			c.draw_line(mid + way * radius * 0.24, mid + way * radius * 0.46, Color(t, 0.5 + 0.5 * lit), maxf(radius * 0.07, 1.0), true)
	c.draw_arc(mid, radius, 0, TAU, 40, t.darkened(0.25 - 0.25 * lit) if id != &"" else EDGE.darkened(0.25).lerp(GOLD, lit), maxf(radius * 0.08, 1.5) * (1.0 + 0.5 * lit), true)
	if sparks and id != &"":
		tier_marks(c, mid + Vector2(0, radius), maxf(radius * 0.17, 3.0), tier, t)


## One to three small diamonds in a row.
static func tier_marks(c: CanvasItem, mid: Vector2, px: float, tier: int, tint: Color, of := 0) -> void:
	var n := maxi(tier, of)
	for i in n:
		var at := mid + Vector2((i - (n - 1) * 0.5) * px * 2.3, 0)
		var d := PackedVector2Array([at + Vector2(0, -px), at + Vector2(px, 0), at + Vector2(0, px), at + Vector2(-px, 0)])
		c.draw_colored_polygon(d, tint.lightened(0.45) if i < tier else Color(0.1, 0.11, 0.14))
		d.append(d[0])
		c.draw_polyline(d, Color(0.01, 0.01, 0.02) if i < tier else Color(tint, 0.5), maxf(px * 0.28, 1.0), true)


## Turkish capitals. The title font has no small letters worth the name, and drawn text would lose the dot of the i.
static func caps(what: String) -> String:
	return what.replace("i", "İ").to_upper()


## Tests set this to a list to learn where every line of text went.
static var written: Variant = null


static func words(c: CanvasItem, at: Vector2, what: String, px: int, tint: Color, align := HORIZONTAL_ALIGNMENT_CENTER, font: Font = null, outline := 5) -> float:
	if font == null:
		font = bold()
	if font == title():
		what = caps(what)
	var wide := font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= wide * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= wide
	if written != null:
		written.append([Rect2(at.x, at.y - px * 0.72, wide, px * 0.74), what, c])
	if outline > 0:
		c.draw_string_outline(font, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0, 0, 0, 0.75 * tint.a))
	c.draw_string(font, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
	return wide


## A rectangle with cut corners.
static func cut(r: Rect2, by: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + by, a.y), Vector2(b.x - by, a.y), Vector2(b.x, a.y + by), Vector2(b.x, b.y - by),
			Vector2(b.x - by, b.y), Vector2(a.x + by, b.y), Vector2(a.x, b.y - by), Vector2(a.x, a.y + by)])


static func panel(c: CanvasItem, r: Rect2, by := 10.0, fill := PANEL, edge := EDGE, wide := 2.0) -> void:
	var shape := cut(r, by)
	c.draw_colored_polygon(shape, fill)
	shape.append(shape[0])
	c.draw_polyline(shape, edge, wide, true)


static func bar(c: CanvasItem, r: Rect2, share: float, tint: Color, ghost := -1.0) -> void:
	c.draw_rect(r.grow(2), Color(0, 0, 0, 0.7))
	if ghost > share:
		c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(ghost, 0.0, 1.0), r.size.y)), Color(1.0, 0.9, 0.8, 0.8))
	var fill := Rect2(r.position, Vector2(r.size.x * clampf(share, 0.0, 1.0), r.size.y))
	c.draw_rect(fill, tint)
	c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.4)), Color(1, 1, 1, 0.16))


## A player's health, and right behind it in white what his shield adds. When the two together are more than full
## health, the whole bar stands for their sum. Returns how much health its length stands for.
static func life(c: CanvasItem, r: Rect2, p: PlayerState, tint: Color, ghost := 0.0) -> float:
	var hp := clampf(p.hp, 0.0, p.max_hp)
	var whole := maxf(p.max_hp, hp + p.shield)
	bar(c, r, hp / whole, tint, ghost / whole)
	if p.shield > 0.0:
		var white := Rect2(r.position.x + r.size.x * hp / whole, r.position.y, r.size.x * p.shield / whole, r.size.y)
		c.draw_rect(white, SHIELD)
		c.draw_rect(Rect2(white.position + Vector2(0, r.size.y * 0.55), Vector2(white.size.x, r.size.y * 0.45)), Color(0.3, 0.36, 0.5, 0.28))
	return whole


## A slot with an icon; `rank` 0 = empty. Evolved ones glow and carry a star.
## Everything with an explanation that `noting` drew this frame: [place, id, rank, player, more lines]. Read by Tip.
static var spots: Array[Array] = []
static var noting: CanvasItem
static var whose := 0                ## the player the next ones belong to


static func note(c: CanvasItem, r: Rect2, id: StringName, rank: int, rows: Array = []) -> void:
	if c == noting and (id != &"" or not rows.is_empty()):
		spots.append([r, id, rank, whose, rows])


static func slot(c: CanvasItem, r: Rect2, id: StringName, rank: int, show_rank := true) -> void:
	note(c, r, id, rank)
	if rank == 0:
		c.draw_rect(r, Color(0.02, 0.02, 0.04, 0.75))
		c.draw_rect(r, Color(0.3, 0.27, 0.22, 0.8), false, 1.5)
		return
	var evolved := rank >= Arsenal.EVOLVED
	var t := tone(id, rank)
	c.draw_rect(r, Color(0.26, 0.17, 0.02) if evolved else TONES[Arsenal.kind(id)][0])
	c.draw_texture_rect(picture(id, rank), r.grow(-r.size.x * 0.1), false, t.lightened(0.25))
	c.draw_rect(r, GOLD if evolved else t.darkened(0.35), false, 3.0 if evolved else 1.5)
	if evolved:
		star(c, r.end - Vector2(7, 7), r.size.x * 0.2, GOLD)
	elif show_rank:
		words(c, Vector2(r.get_center().x, r.end.y + r.size.y * 0.06), str(rank), int(r.size.y * 0.42), TEXT)


## A weapon that goes off less often than this (in seconds, at its first rank) writes on its picture how long it still needs.
## With the quicker ones the figure would only flicker.
const SLOW := 2.0


## Seconds until this weapon goes off again. 0: it is ready, it is at work, or it is a quick one.
static func pause_left(p: PlayerState, id: StringName) -> float:
	if float(Arsenal.LIST[id].get("base", {}).get("every", 0.0)) < SLOW or (id == &"icearmor" and p.ice_ready):
		return 0.0
	var wait: float = p.gear_wait.get(id, 0.0)
	return wait / p.haste if wait > 0.2 else 0.0            # 0.2: nobody was near, it looks again all the time (Gear.tick)


## The shade that sinks while something recovers, and the seconds it still needs.
static func cooling(c: CanvasItem, r: Rect2, share: float, seconds: float, px: int, dark := 0.72, tenths := false) -> void:
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * clampf(share, 0.0, 1.0))), Color(0, 0, 0, dark))
	words(c, r.get_center() + Vector2(0, px * 0.37), ("%.1f" % seconds).replace(".", ",") if tenths and seconds < 1.0 else str(ceili(seconds)), px, TEXT)


## A weapon in the fight: the seconds it still needs in the middle, its rank small and golden in the corner, where the star of
## the evolved ones is. Two white figures one above the other could not be told apart.
static func weapon(c: CanvasItem, r: Rect2, p: PlayerState, id: StringName) -> void:
	var rank := p.rank(id)
	slot(c, r, id, rank, false)
	var left := pause_left(p, id)
	if left > 0.0:
		cooling(c, r, left * p.haste / float(Arsenal.stats(id, rank)["every"]), left, int(r.size.y * 0.46), 0.55)
	if rank >= Arsenal.EVOLVED:
		star(c, r.end - Vector2(7, 7), r.size.x * 0.2, GOLD)
	else:
		words(c, r.end - Vector2(4, 4), str(rank), int(r.size.y * 0.3), GOLD, HORIZONTAL_ALIGNMENT_RIGHT)


static func star(c: CanvasItem, at: Vector2, r: float, tint: Color) -> void:
	var p := PackedVector2Array()
	for n in 10:
		p.append(at + Vector2.from_angle(-PI / 2 + n * TAU / 10.0) * (r if n % 2 == 0 else r * 0.45))
	c.draw_colored_polygon(p, tint)
	p.append(p[0])
	c.draw_polyline(p, Color(0.2, 0.1, 0.0), 1.5, true)


static func clock(seconds: float) -> String:
	var s := maxi(int(seconds), 0)
	return "%02d:%02d" % [s / 60, s % 60]


## 12345 -> 12.345
static func thousands(n: float) -> String:
	var s := str(int(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return s + out
