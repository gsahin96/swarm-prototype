class_name TeamView
extends Control
## Friends: a list at the left, names over their heads, and arrows to those out of sight.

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
	var y := 128.0
	for i in sim.players.size():
		var p := sim.players[i]
		var tone: Color = HeroInfo.LIST[p.hero]["tone"]
		if i != slot:
			if not details:
				_row(Vector2(24, y), p, tone, names[i])
			y += 58.0
			if not p.gone:
				_marker(i, p, tone)
	if not sim.players[slot].alive and sim.phase == RunSim.Phase.PLAYING:
		var me := sim.players[slot]
		_text(Vector2(size.x * 0.5, size.y * 0.36), "Düştün", 54, Color(1.0, 0.45, 0.4))
		_text(Vector2(size.x * 0.5, size.y * 0.36 + 40), "Bir arkadaşın yanında durursa hemen kalkarsın. Yoksa %d saniye" % ceili(me.returns_in), 24, Hud.TEXT)


func _row(at: Vector2, p: PlayerState, tone: Color, called: String) -> void:
	draw_rect(Rect2(at, Vector2(236, 50)), Hud.PANEL)
	draw_rect(Rect2(at, Vector2(5, 50)), tone)
	_text(at + Vector2(16, 22), called, 19, tone, false)
	var bar := Rect2(at + Vector2(16, 30), Vector2(206, 12))
	draw_rect(bar, Color(0, 0, 0, 0.6))
	if p.gone:
		_text(at + Vector2(150, 22), "bağlantı yok", 14, Hud.DIM, false)
	elif not p.alive:
		draw_rect(Rect2(bar.position, Vector2(206 * p.revive, 12)), Hud.GOLD)
		_text(at + Vector2(160, 22), "düştü %d" % ceili(p.returns_in), 16, Color(1.0, 0.45, 0.4), false)
	else:
		var share := clampf(p.hp / p.max_hp, 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(206 * share, 12)), Color(0.8, 0.2, 0.2) if share < 0.3 else Color(0.3, 0.68, 0.32))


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
