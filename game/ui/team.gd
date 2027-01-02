class_name TeamView
extends Control
## Friends: their faces at the right edge, names over those who are down, arrows to those out of sight,
## and the big countdown when I am down myself.

var sim: RunSim
var view: RunView
var slot := 0
var names: Array = []
var taken: Array[Rect2] = []    ## where nothing may be written any more
var details := false            ## the Tab panel covers the list
var eye := 0                    ## whose surroundings are on the screen, see RunView.eye()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


var news := Rect2()                 ## where the Hud announces something at the moment


func _process(_dt: float) -> void:
	visible = sim != null and names.size() > 1
	if visible:
		queue_redraw()


func _draw() -> void:
	if sim == null or view == null or not is_instance_valid(view) or view.heroes.size() != sim.players.size():
		return
	eye = view.eye()
	taken = Hud.busy(sim, size, slot)
	taken.append(Rect2(size.x * 0.5 - 90, size.y * 0.5 - 125, 180, 155))          # the hero in the middle, his name and his health
	if news.has_area():
		taken.append(news)
	if eye != slot:
		taken.append(_watch_box())
	var y := 300.0 - minf(sim.players.size() - 2, 2) * 40.0
	if details:
		taken.append_array(BuildPanel.covers(sim, slot, size))
	else:
		taken.append(Rect2(size.x - 200, y - 46, 200, 108.0 * (sim.players.size() - 1)))
	for i in sim.players.size():
		var p := sim.players[i]
		var tone: Color = HeroInfo.LIST[p.hero]["tone"]
		if i != slot:
			if not details:
				_friend(Vector2(size.x - 54, y), p, tone, names[i])
				if view.sides.off.has(i):
					draw_circle(Vector2(size.x - 24, y + 24), 13, Color(0.01, 0.015, 0.03, 0.9))
					BuildPanel.eye(self, Vector2(size.x - 24, y + 24), 8.0, Look.TEXT, false)
				if i == eye:
					draw_arc(Vector2(size.x - 54, y), 40, 0, TAU, 40, Look.GOLD, 3.0, true)
			y += 108.0
		if i != eye and not p.gone:
			_marker(i, p, tone)
	if not sim.players[slot].alive and sim.phase == RunSim.Phase.PLAYING:
		if eye != slot:
			_watching(sim.players[slot])
		else:
			_down(sim.players[slot])


## Who stands next to me while I am down, or nothing.
func _helper(p: PlayerState) -> String:
	var out := ""
	for i in sim.players.size():
		if sim.players[i].alive and sim.players[i].pos.distance_to(p.pos) < Party.REVIVE_RADIUS:
			out = names[i]
	return out


func _watch_box() -> Rect2:
	return Rect2(size.x * 0.5 - 300, size.y - 366, 600, 78)


## I am down and look at a friend: whom, how long still, and how to go on or back. Small, so that the fight can be seen.
func _watching(p: PlayerState) -> void:
	var r := _watch_box()
	var friend := sim.players[eye]
	var helper := _helper(p)
	var tone: Color = HeroInfo.LIST[friend.hero]["tone"]
	Look.panel(self, r, 14.0, Color(Look.PANEL, 0.9), Look.GOLD if helper != "" else Look.EDGE)
	Look.round_face(self, friend.hero, r.position + Vector2(44, 39), 28)
	draw_arc(r.position + Vector2(44, 39), 29, 0, TAU, 40, tone, 2.5, true)
	var font := Look.bold()
	var head := "%s yanında, birazdan ayaktasın" % helper if helper != "" else "%s izleniyor" % names[eye]
	var px := 22
	while px > 14 and font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 410.0:
		px -= 1
	_text(r.position + Vector2(88, 33), head, px, Look.GOLD if helper != "" else Look.TEXT, false)
	var more := range(sim.players.size()).filter(func(i: int) -> bool: return view.can_watch(i)).size() > 1
	_text(r.position + Vector2(88, 60), ("Sol tık: sıradaki arkadaş   ·   " if more else "") + "Sağ tık: kendine dön", 17, Hud.DIM, false)
	_text(Vector2(r.end.x - 46, r.position.y + 53), str(_seconds(p, helper != "")), 42, Look.GOLD if helper != "" else Color(1.0, 0.5, 0.45))


static func _seconds(p: PlayerState, helped: bool) -> int:
	return ceili((1.0 - p.revive) * Party.REVIVE_SECONDS if helped else p.returns_in)


## I am down: how long until I am back, large and from the first moment on, and that a friend can make it faster.
func _down(p: PlayerState) -> void:
	var mid := Vector2(size.x * 0.5, 352)
	for r in Hud.busy(sim, size):                  # below the bars of the kings and knights, however many there are
		if r.position.y < 300.0 and absf(r.get_center().x - mid.x) < 1.0:
			mid.y = maxf(mid.y, r.end.y + 136.0)
	var full := minf(Party.RETURN_FIRST + Party.RETURN_STEP * (p.downs - 1), Party.RETURN_MAX)
	var helper := _helper(p)
	var helped := helper != ""
	var why := Perils.line(sim, slot)
	_text(mid - Vector2(0, 74 if why == "" else 96), "Kaldırılıyorsun!" if helped else "Düştün", 34, Look.GOLD if helped else Color(1.0, 0.45, 0.4))
	if why != "":
		_text(mid - Vector2(0, 69), why, 20, Look.TEXT)
	draw_circle(mid, 56, Color(0.01, 0.015, 0.03, 0.82))
	draw_arc(mid, 56, 0, TAU, 64, Color(1, 1, 1, 0.16), 9.0, true)
	if helped:
		draw_arc(mid, 56, -PI / 2, -PI / 2 + TAU * clampf(p.revive, 0.0, 1.0), 64, Look.GOLD, 9.0, true)
	else:
		draw_arc(mid, 56, -PI / 2, -PI / 2 + TAU * clampf(p.returns_in / maxf(full, 1.0), 0.0, 1.0), 64, Color(1.0, 0.42, 0.36), 9.0, true)
	_text(mid + Vector2(0, 20), str(_seconds(p, helped)), 56, Look.TEXT)
	var line := "%s yanında, birazdan ayaktasın" % helper if helped else "saniye sonra kalkarsın. Bir arkadaşın yanında durursa çok daha çabuk"
	var wide := Look.bold().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 48
	draw_rect(Rect2(mid.x - wide * 0.5, mid.y + 66, wide, 70), Color(0.01, 0.015, 0.03, 0.78))
	_text(mid + Vector2(0, 92), line, 22, Look.TEXT)
	_text(mid + Vector2(0, 123), "Sol tık: arkadaşlarını izle", 20, Look.GOLD)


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
		Look.life(self, bar, p, Color(0.8, 0.2, 0.2) if share < 0.3 else Color(0.3, 0.75, 0.35))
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
			_text(head, names[i] if i != slot else "Sen", 18, tone)
		return
	var middle := size * 0.5
	var way := cam.unproject_position(place) - middle
	if cam.is_position_behind(place):
		way = -way
	if way == Vector2.ZERO:
		return
	var reach := minf(absf(area.size.x * 0.5 / way.x) if way.x != 0.0 else INF, absf(area.size.y * 0.5 / way.y) if way.y != 0.0 else INF)
	var tip := area.get_center() + way * reach
	var dir := way.normalized()
	var line := "%s %d m" % [names[i] if i != slot else "Sen", int(sim.players[eye].pos.distance_to(p.pos))]
	var wide := Look.bold().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	tip = free_place(tip, dir, wide, area, taken)
	taken.append(_covered(tip, dir, wide))
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * 31 + dir.orthogonal() * 12, tip - dir * 22, tip - dir * 31 - dir.orthogonal() * 12]), tone)
	_text(_written(tip, dir, wide), line, 16, tone)


## The middle of the words behind an arrow: clear of it, whatever their length.
static func _written(tip: Vector2, dir: Vector2, wide: float) -> Vector2:
	return tip - dir * (34.0 + absf(dir.x) * wide * 0.5 + absf(dir.y) * 10.0) + Vector2(0, 6)


## What an arrow and its words cover.
static func _covered(tip: Vector2, dir: Vector2, wide: float) -> Rect2:
	var words := Rect2(_written(tip, dir, wide) - Vector2(wide * 0.5, 15), Vector2(wide, 20))
	return words.expand(tip).grow(5.0)


## The nearest place to `tip` where the arrow covers nothing else: friends in the same direction would write over
## each other, and over the quest and the map.
static func free_place(tip: Vector2, dir: Vector2, wide: float, area: Rect2, full: Array[Rect2]) -> Vector2:
	if _shifts.is_empty():
		for x in range(-26, 27):
			for y in range(-18, 19):
				_shifts.append(Vector2(x, y) * 24.0)
		_shifts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())
	for shift in _shifts:                   # the nearest first
		if not area.grow(1.0).has_point(tip + shift):
			continue
		var box := _covered(tip + shift, dir, wide)
		if not full.any(func(r: Rect2) -> bool: return r.intersects(box)):
			return tip + shift
	return tip


static var _shifts: Array[Vector2] = []


func _text(at: Vector2, words: String, px: int, tint: Color, centred := true) -> void:
	Look.words(self, at, words, px, tint, HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT, Look.bold(), 6)
