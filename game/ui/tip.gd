class_name Tip
extends Control
## Explains whatever weapon, passive or ancient power lies under the cursor while Tab or Esc shows the details.

var hud: Hud


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	visible = hud.visible and hud.details and hud.sim != null
	if visible:
		queue_redraw()


func _draw() -> void:
	var m := get_local_mouse_position()
	for spot in Look.spots:
		if (spot[0] as Rect2).has_point(m):
			_tell(m, spot[1], spot[2])
			return


func _tell(m: Vector2, id: StringName, rank: int) -> void:
	var p := hud.sim.players[hud.slot]
	var info: Dictionary = Arsenal.LIST[id]
	var lines: Array[Array] = []
	if rank > 0 and info.has("ranks"):
		var now := Arsenal.stats(id, rank)
		for k: String in now:
			if Arsenal.LABELS.has(k) and float(now[k]) < 900.0:
				lines.append([Arsenal.LABELS[k][0], Arsenal.number(now[k]) + str(Arsenal.LABELS[k][1])])
	if rank > 0 and Arsenal.kind(id) in [Arsenal.Kind.WEAPON, Arsenal.Kind.SKILL, Arsenal.Kind.ULT]:
		lines.append(["Verdiği hasar", Look.thousands(hud.sim.horde.tally[hud.slot * Horde.SOURCES + Arsenal.index(id)])])
	var foot := ""
	if rank == 0 and id in p.locked:
		foot = "Kilitli: Hedefler sayfasından açılır"
	elif info.has("pair"):
		var pair: StringName = info["pair"]
		if rank >= Arsenal.EVOLVED:
			foot = "Evrimleşti"
		else:
			foot = "Evrim: 5. kademe + %s%s + sandık" % [Arsenal.LIST[pair]["name"], " (var)" if p.rank(pair) > 0 else ""]
	var text := Arsenal.words(id, maxi(rank, 1))
	var font := Look.plain()
	var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, 372, 19).y
	var box := Rect2(m + Vector2(18, 18), Vector2(404, 62 + tall + lines.size() * 25 + (30 if foot != "" else 0)))
	box.position = box.position.clamp(Vector2(8, 8), size - box.size - Vector2(8, 8))
	var tone := Look.tone(id)
	Look.panel(self, box, 12.0, Color(0.03, 0.03, 0.06, 0.97), tone)
	Look.words(self, box.position + Vector2(16, 32), Arsenal.title(id, maxi(rank, 1)), 23, tone.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	if rank > 0 and Arsenal.top(id) > 1:
		Look.words(self, box.position + Vector2(388, 32), "Evrim" if rank >= Arsenal.EVOLVED else "Kademe %d" % rank, 18, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.plain())
	draw_multiline_string(font, box.position + Vector2(16, 58), text, HORIZONTAL_ALIGNMENT_LEFT, 372, 19, -1, Look.TEXT)
	var y := box.position.y + 58 + tall
	for line in lines:
		Look.words(self, Vector2(box.position.x + 16, y + 6), line[0], 18, Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())
		Look.words(self, Vector2(box.position.x + 388, y + 6), line[1], 19, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 25
	if foot != "":
		Look.words(self, Vector2(box.position.x + 16, y + 10), foot, 18, Look.GREEN, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())
