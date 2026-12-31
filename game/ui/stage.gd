class_name Stage
extends Control
## A screen that is painted anew every frame. Whoever paints a button also says what it does with area();
## the last one painted under the cursor gets the click, so whatever lies on top covers what is below.

var spots: Array[Dictionary] = []   ## id, rect, action, tip
var glow: Dictionary[StringName, float] = {}     ## how much each button is lit, 0 to 1
var hot := &""                      ## the one under the cursor
var clock := 0.0
var opened_at := 0
const GUARD := 0.25                 ## ignore clicks this long after a page opened


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


func _process(dt: float) -> void:
	if not visible:
		return
	clock += dt
	var m := get_local_mouse_position()
	var under := {}
	for s in spots:
		if (s["rect"] as Rect2).has_point(m):
			under = s
	hot = under.get("id", &"")
	for s in spots:
		var id: StringName = s["id"]
		glow[id] = move_toward(glow.get(id, 0.0), 1.0 if id == hot else 0.0, dt * 7.0)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hot != &"" and (under["action"] as Callable).is_valid() else Control.CURSOR_ARROW
	queue_redraw()


## Says that this part of the picture can be clicked. Returns how much it is lit.
func area(id: StringName, r: Rect2, action := Callable()) -> float:
	spots.append({"id": id, "rect": r, "action": action})
	return glow.get(id, 0.0) if action.is_valid() else 0.0


## Nothing below this may be clicked.
func cover(r: Rect2) -> void:
	area(&"", r)
	if Look.written != null:
		Look.written = Look.written.filter(func(w: Array) -> bool: return not r.intersects(w[0]))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if Time.get_ticks_msec() - opened_at < GUARD * 1000.0:
			return
		for i in range(spots.size() - 1, -1, -1):
			if (spots[i]["rect"] as Rect2).has_point(event.position):
				_do(spots[i])
				return


func _do(spot: Dictionary) -> void:
	var action: Callable = spot["action"]
	if action.is_valid():
		Sounds.ui(&"click")
		action.call()


## Clicks a button by name, for keys and tests. False when it is not there.
func press(id: StringName) -> bool:
	for i in range(spots.size() - 1, -1, -1):
		if spots[i]["id"] == id and (spots[i]["action"] as Callable).is_valid():
			_do(spots[i])
			return true
	return false


# --- shapes -------------------------------------------------------------------------------------

const NIGHT := Color(0.012, 0.022, 0.035)
const PLATE := Color(0.02, 0.035, 0.05, 0.93)
const LINE := Color(0.42, 0.35, 0.21)
const TEAL := Color(0.1, 0.72, 0.72)


func say(at: Vector2, what: String, px: int, tint := Look.TEXT, align := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null) -> float:
	return Look.words(self, at, what, px, tint, align, font if font else Look.plain(), 0)


## The same for names and other text of unknown length: smaller, and at last shortened, until it fits into `room`.
func say_in(room: float, at: Vector2, what: String, px: int, tint := Look.TEXT, align := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null) -> float:
	var f := font if font else Look.plain()
	var least := maxi(int(px * 0.68), 12)
	while px > least and f.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	var short := what
	while short.length() > 2 and f.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		short = what.left(short.trim_suffix("…").length() - 1).strip_edges() + "…"
	return say(at, short, px, tint, align, f)


## Several lines; returns how high they are.
func tell(at: Vector2, wide: float, what: String, px: int, tint := Look.TEXT, align := HORIZONTAL_ALIGNMENT_LEFT, lines := -1) -> float:
	draw_multiline_string(Look.plain(), at, what, align, wide, px, lines, tint)
	var tall := Look.plain().get_multiline_string_size(what, align, wide, px, lines).y
	if Look.written != null and tint.a > 0.0:
		Look.written.append([Rect2(at.x, at.y - px * 0.72, wide, tall - px * 0.4), what, self])
	return tall


func plate(r: Rect2, lit := 0.0, chosen := false, fill := PLATE) -> void:
	draw_rect(r, fill.lerp(Color(0.09, 0.1, 0.1, fill.a), lit * 0.8))
	draw_rect(r, Look.GOLD if chosen else LINE.lerp(Look.GOLD, lit), false, 2.0 if chosen or lit > 0.5 else 1.5)


func shade(r: Rect2, left: Color, right: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([left, right, right, left]))


func shade_down(r: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, bottom, bottom]))


## A quiet button with words.
func button(id: StringName, r: Rect2, words: String, action: Callable, px := 21, tint := Look.TEXT) -> void:
	var on := action.is_valid()
	var lit := area(id, r, action)
	plate(r, lit)
	say(Vector2(r.get_center().x, r.get_center().y + px * 0.34), words, px, (tint if lit < 0.5 else Look.GOLD) if on else Color(0.4, 0.42, 0.45), HORIZONTAL_ALIGNMENT_CENTER, Look.bold())


## The big one at the bottom that gets things going.
func main_button(id: StringName, mid: Vector2, words: String, action: Callable, wide := 330.0, tone := TEAL) -> void:
	var on := action.is_valid()
	var r := Rect2(mid.x - wide * 0.5, mid.y - 36, wide, 72)
	var lit := area(id, r, action)
	var shape := PackedVector2Array([Vector2(r.position.x + 30, r.position.y), Vector2(r.end.x - 30, r.position.y), Vector2(r.end.x, r.end.y - 20), Vector2(r.end.x - 20, r.end.y), Vector2(r.position.x + 20, r.end.y), Vector2(r.position.x, r.end.y - 20)])
	var top := tone.darkened(0.72 - 0.18 * lit) if on else Color(0.07, 0.08, 0.1)
	var low := tone.darkened(0.42 - 0.22 * lit) if on else Color(0.09, 0.1, 0.12)
	draw_polygon(shape, PackedColorArray([top, top, low, low, low, low]))
	if on:
		for n in 3:
			var halo := PackedVector2Array()
			for v in shape:
				halo.append(mid + (v - mid) * Vector2(1.0 + 0.012 * (n + 1), 1.0 + 0.06 * (n + 1)))
			halo.append(halo[0])
			draw_polyline(halo, Color(tone, (0.05 + 0.13 * lit) * (1.0 + 0.4 * sin(clock * 2.6))), 5.0, true)
	shape.append(shape[0])
	draw_polyline(shape, tone.lightened(0.25 * lit) if on else Color(0.3, 0.32, 0.36), 2.5, true)
	say(mid + Vector2(0, 11), words, 30, Look.TEXT if on else Color(0.45, 0.47, 0.5), HORIZONTAL_ALIGNMENT_CENTER, Look.title())


## A round button with one icon or a cross.
func round_button(id: StringName, mid: Vector2, radius: float, action: Callable, icon := "") -> void:
	var lit := area(id, Rect2(mid - Vector2(radius, radius), Vector2(radius, radius) * 2.0), action)
	draw_circle(mid, radius, Color(0.02, 0.035, 0.05, 0.95).lerp(Color(0.14, 0.12, 0.08), lit))
	draw_arc(mid, radius, 0, TAU, 40, LINE.lerp(Look.GOLD, 0.4 + 0.6 * lit), 2.0, true)
	if icon == "":
		var k := radius * 0.32
		draw_line(mid - Vector2(k, k), mid + Vector2(k, k), Look.TEXT, 2.5, true)
		draw_line(mid + Vector2(-k, k), mid + Vector2(k, -k), Look.TEXT, 2.5, true)
	else:
		draw_texture_rect(Look.icon(icon), Rect2(mid - Vector2(radius, radius) * 0.6, Vector2(radius, radius) * 1.2), false, Look.TEXT.lerp(Look.GOLD, lit))


## Fills `r` with a picture, keeping its shape. `focus` = the part (0 to 1) that must stay in view.
func picture(t: Texture2D, r: Rect2, focus := Vector2(0.5, 0.35), tint := Color.WHITE, closer := 1.0) -> void:
	var s := t.get_size()
	var k := maxf(r.size.x / s.x, r.size.y / s.y) * closer
	var part := r.size / k
	var from := (focus * s - part * 0.5).clamp(Vector2.ZERO, s - part)
	draw_texture_rect_region(t, r, Rect2(from, part), tint)
