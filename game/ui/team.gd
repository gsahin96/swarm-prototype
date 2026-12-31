class_name TeamView
extends Control
## Friends: their faces at the right edge, names over those who are down, arrows to those out of sight,
## and the big countdown when I am down myself.

var sim: RunSim
var view: RunView
var slot := 0
var names: Array = []
var taken: Array[Vector2] = []
var details := false            ## the Tab panel covers the list


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	visible = sim != null and names.size() > 1
	if visible:
		queue_redraw()


func _draw() -> void:
	if sim == null or view == null or not is_instance_valid(view) or view.heroes.size() != sim.players.size():
		return
	taken.clear()
	var y := 300.0 - minf(sim.players.size() - 2, 2) * 40.0
	for i in sim.players.size():
		var p := sim.players[i]
		var tone: Color = HeroInfo.LIST[p.hero]["tone"]
		if i != slot:
			if not details:
				_friend(Vector2(size.x - 54, y), p, tone, names[i])
			y += 108.0
			if not p.gone:
				_marker(i, p, tone)
	if not sim.players[slot].alive and sim.phase == RunSim.Phase.PLAYING:
		_down(sim.players[slot])


## I am down: how long until I am back, large and from the first moment on, and that a friend can make it faster.
func _down(p: PlayerState) -> void:
	var mid := Vector2(size.x * 0.5, 352)
	var full := minf(Party.RETURN_FIRST + Party.RETURN_STEP * (p.downs - 1), Party.RETURN_MAX)
	var helper := ""
	for i in sim.players.size():
		if sim.players[i].alive and sim.players[i].pos.distance_to(p.pos) < Party.REVIVE_RADIUS:
			helper = names[i]
	var helped := helper != ""
	_text(mid - Vector2(0, 74), "Kaldırılıyorsun!" if helped else "Düştün", 34, Look.GOLD if helped else Color(1.0, 0.45, 0.4))
	draw_circle(mid, 56, Color(0.01, 0.015, 0.03, 0.82))
	draw_arc(mid, 56, 0, TAU, 64, Color(1, 1, 1, 0.16), 9.0, true)
	if helped:
		draw_arc(mid, 56, -PI / 2, -PI / 2 + TAU * clampf(p.revive, 0.0, 1.0), 64, Look.GOLD, 9.0, true)
	else:
		draw_arc(mid, 56, -PI / 2, -PI / 2 + TAU * clampf(p.returns_in / maxf(full, 1.0), 0.0, 1.0), 64, Color(1.0, 0.42, 0.36), 9.0, true)
	_text(mid + Vector2(0, 20), str(ceili((1.0 - p.revive) * Party.REVIVE_SECONDS if helped else p.returns_in)), 56, Look.TEXT)
	var line := "%s yanında, birazdan ayaktasın" % helper if helped else "saniye sonra kalkarsın. Bir arkadaşın yanında durursa çok daha çabuk"
	var wide := Look.bold().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 48
	draw_rect(Rect2(mid.x - wide * 0.5, mid.y + 66, wide, 38), Color(0.01, 0.015, 0.03, 0.78))
	_text(mid + Vector2(0, 92), line, 22, Look.TEXT)


## One friend at the right edge: face, level, health, and a light while the ultimate is ready.
func _friend(mid: Vector2, p: PlayerState, tone: Color, called: String) -> void:
	draw_circle(mid, 36, Color(0.01, 0.015, 0.03, 0.85))
	Look.round_face(self, p.hero, mid, 32, Color.WHITE if p.alive else Color(0.28, 0.28, 0.34))
	draw_arc(mid, 34, 0, TAU, 40, tone if p.alive else Color(0.55, 0.2, 0.2), 3.0, true)
	_text(Vector2(mid.x - 48 - Look.bold().get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, mid.y - 6), called, 17, tone, false)
	draw_circle(mid + Vector2(-28, 24), 12, Color(0.01, 0.015, 0.03))
	_text(mid + Vector2(-28, 30), str(p.level), 15, Look.GOLD)
	var bar := Rect2(mid + Vector2(-36, 42), Vector2(72, 9))
	draw_rect(bar.grow(2), Color(0, 0, 0, 0.75))
	if p.gone:
		_text(mid + Vector2(-48 - Look.bold().get_string_size("bağlantı yok", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, 14), "bağlantı yok", 14, Hud.DIM, false)
	elif not p.alive:
		_text(mid + Vector2(0, 13), str(ceili(p.returns_in)), 36, Color(1.0, 0.5, 0.45))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * p.revive, bar.size.y)), Look.GOLD)
	else:
		var share := clampf(p.hp / p.max_hp, 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), Color(0.8, 0.2, 0.2) if share < 0.3 else Color(0.3, 0.75, 0.35))
		if p.level >= PlayerState.ULT_LEVEL:
			draw_circle(mid + Vector2(0, -36), 8, Color(0.01, 0.015, 0.03))
			draw_circle(mid + Vector2(0, -36), 5.5, Color(0.35, 1.0, 0.5) if p.ult_wait <= 0.0 else Color(0.25, 0.27, 0.3))


func _marker(i: int, p: PlayerState, tone: Color) -> void:
	var cam := view.camera
	var place := view.heroes[i].position
	var head := cam.unproject_position(place + Vector3(0, 2.7, 0))
	var area := Rect2(Vector2(60, 110), size - Vector2(120, 230))
	if not p.alive:
		tone = Color(1.0, 0.4, 0.35)
	if area.has_point(head) and not cam.is_position_behind(place):
		if not p.alive:                    # the living carry their name over the health bar, see Hud
			_text(head, names[i], 18, tone)
		return
	var middle := size * 0.5
	var way := cam.unproject_position(place) - middle
	if cam.is_position_behind(place):
		way = -way
	if way == Vector2.ZERO:
		return
	var reach := minf(absf(area.size.x * 0.5 / way.x) if way.x != 0.0 else INF, absf(area.size.y * 0.5 / way.y) if way.y != 0.0 else INF)
	var tip := area.get_center() + way * reach
	# Friends in the same direction would write over each other.
	for other in taken:
		if tip.distance_to(other) < 46.0:
			tip += Vector2(0, 46) if absf(way.x) > absf(way.y) else Vector2(110, 0)
	taken.append(tip)
	var dir := way.normalized()
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * 26 + dir.orthogonal() * 13, tip - dir * 26 - dir.orthogonal() * 13]), tone)
	_text(tip - dir * 48 + Vector2(0, 6), "%s %d m" % [names[i], int(sim.players[slot].pos.distance_to(p.pos))], 16, tone)


func _text(at: Vector2, words: String, px: int, tint: Color, centred := true) -> void:
	var font := Look.bold()
	if centred:
		at.x -= font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0, 0, 0, 0.7))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
