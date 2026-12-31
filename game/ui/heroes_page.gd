class_name HeroesPage
extends RefCounted
## Twelve portraits, and beside them what the one under the cursor can do.


static func draw(s: RoomScreen, main: Rect2) -> void:
	s.veil(main)
	var r := Rect2(main.get_center() - Vector2(700, 400), Vector2(1400, 800))
	s.window(r, "Kahraman seç")
	var mine: int = s.seats[s.me]["hero"]
	var look := mine
	for i in Hero.COUNT:
		var box := Rect2(r.position + Vector2(34 + (i % 4) * 176.0, 96 + (i / 4) * 226.0), Vector2(162, 188))
		var id := StringName("hero%d" % i)
		var open := Progress.hero_open(i)
		var lit := s.area(id, Rect2(box.position, box.size + Vector2(0, 30)), s._choose.bind(i))
		if s.hot == id:
			look = i
		var who := HeroInfo.LIST[i]
		Look.face(s, i, box, Color.WHITE if open else Color(0.3, 0.32, 0.38), 2.2 - 0.12 * lit)
		s.draw_rect(box, Look.GOLD if i == mine else Stage.LINE.lerp(Look.GOLD, lit), false, 4.0 if i == mine else 2.0)
		if open:
			s.say(box.position + Vector2(10, 26), str(i + 1), 18, Color(Look.TEXT, 0.7), HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		else:
			var at := Vector2(box.get_center().x, box.position.y + 24)
			s.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -20), at + Vector2(20, 0), at + Vector2(0, 20), at + Vector2(-20, 0)]), Color(0.03, 0.04, 0.05))
			s.draw_texture_rect(Look.icon("locked"), Rect2(at - Vector2(11, 11), Vector2(22, 22)), false, Look.GOLD)
		s.say(Vector2(box.get_center().x, box.end.y + 25), who["name"], 20, who["tone"] if open else Look.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
	_about(s, Rect2(r.position + Vector2(772, 92), Vector2(r.size.x - 806, r.size.y - 118)), look)


static func _about(s: RoomScreen, r: Rect2, i: int) -> void:
	var who := HeroInfo.LIST[i]
	s.draw_line(r.position - Vector2(16, 0), Vector2(r.position.x - 16, r.end.y), Stage.LINE, 1.5)
	s.say(r.position + Vector2(10, 34), who["name"], 38, who["tone"], HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.say(r.position + Vector2(10, 68), who["role"], 21, Look.DIM)
	var y := r.position.y + 108
	if not Progress.hero_open(i):
		var d := Progress.DEEDS[Progress.deed_of(i)]
		var box := Rect2(r.position.x + 10, y - 14, r.size.x - 10, 66)
		s.draw_rect(box, Color(0.14, 0.1, 0.03, 0.9))
		s.draw_rect(box, Look.GOLD.darkened(0.3), false, 1.5)
		s.say(box.position + Vector2(18, 28), "Açmak için: %s" % d["text"], 20, Look.TEXT)
		Look.bar(s, Rect2(box.position + Vector2(18, 42), Vector2(box.size.x - 130, 10)), Progress.share(d), Look.GOLD)
		s.say(Vector2(box.end.x - 16, box.end.y - 13), "%d / %d" % [mini(int(Progress.best.get(d["stat"], 0)), int(d["need"])), d["need"]], 18, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
		y += 78
	for part: Array in [["Silah", Arsenal.HERO_WEAPON[i], who["weapon"], Look.TEXT], ["Pasif", &"", who["passive"], who["special"]], ["E", Arsenal.HERO_SKILL[i], who["skill"], Look.TEXT], ["R   (6. seviye)", Arsenal.HERO_ULT[i], who["ultimate"], Look.TEXT]]:
		var icon := Rect2(r.position.x + 10, y, 78, 78)
		s.draw_rect(icon, (who["tone"] as Color).darkened(0.8))
		s.draw_texture_rect(Look.icon(str(part[1]) if part[1] != &"" else "hero%d" % i), icon.grow(-10), false, who["tone"])
		s.draw_rect(icon, Stage.LINE, false, 1.5)
		s.say(Vector2(icon.end.x + 20, y + 20), part[0], 18, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		s.tell(Vector2(icon.end.x + 20, y + 47), r.size.x - 118, part[2], 20, part[3], HORIZONTAL_ALIGNMENT_LEFT, 4)
		y += 130
