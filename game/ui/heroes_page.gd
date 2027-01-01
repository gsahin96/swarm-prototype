class_name HeroesPage
extends RefCounted
## Eighteen portraits, and beside them the one under the cursor: fighting (see Demo), and what he can do.


static func draw(s: RoomScreen, main: Rect2) -> void:
	s.veil(main)
	var r := Rect2(main.get_center() - Vector2(740, 480), Vector2(1480, 960))
	s.window(r, "Kahraman seç")
	var mine: int = s.seats[s.me]["hero"]
	var look := mine
	for i in Hero.COUNT:
		var box := Rect2(r.position + Vector2(34 + (i % 6) * 144.0, 100 + (i / 6) * 282.0), Vector2(134, 238))
		var id := StringName("hero%d" % i)
		var open := Progress.hero_open(i)
		var lit := s.area(id, Rect2(box.position, box.size + Vector2(0, 30)), s._choose.bind(i))
		if s.hot == id:
			look = i
		var who := HeroInfo.LIST[i]
		Look.face(s, i, box, Color.WHITE if open else Color(0.3, 0.32, 0.38), 2.0 - 0.12 * lit)
		s.draw_rect(box, Look.GOLD if i == mine else Stage.LINE.lerp(Look.GOLD, lit), false, 4.0 if i == mine else 2.0)
		if open:
			if i < 9:                          # the keys end there
				s.say(box.position + Vector2(10, 26), str(i + 1), 18, Color(Look.TEXT, 0.7), HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		else:
			var at := Vector2(box.get_center().x, box.position.y + 24)
			s.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -20), at + Vector2(20, 0), at + Vector2(0, 20), at + Vector2(-20, 0)]), Color(0.03, 0.04, 0.05))
			s.draw_texture_rect(Look.icon("locked"), Rect2(at - Vector2(11, 11), Vector2(22, 22)), false, Look.GOLD)
		s.say(Vector2(box.get_center().x, box.end.y + 25), who["name"], 20, who["tone"] if open else Look.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
	_about(s, Rect2(r.position + Vector2(926, 92), Vector2(r.size.x - 952, r.size.y - 118)), look)


static func _about(s: RoomScreen, r: Rect2, i: int) -> void:
	var who := HeroInfo.LIST[i]
	s.draw_line(r.position - Vector2(18, 0), Vector2(r.position.x - 18, r.end.y), Stage.LINE, 1.5)
	s.say(r.position + Vector2(4, 34), who["name"], 38, who["tone"], HORIZONTAL_ALIGNMENT_LEFT, Look.title())
	s.say(r.position + Vector2(4, 66), who["role"], 21, Look.DIM)
	var scene := Rect2(r.position + Vector2(2, 86), Vector2(r.size.x - 4, (r.size.x - 4) * 0.45))
	var act := _scene(s, scene, i)
	if not Progress.hero_open(i):
		var d := Progress.DEEDS[Progress.deed_of(i)]
		var box := Rect2(scene.position.x, scene.end.y - 62, scene.size.x, 62)
		s.draw_rect(box, Color(0.1, 0.075, 0.03, 0.93))
		s.draw_rect(box, Look.GOLD.darkened(0.3), false, 1.5)
		s.say(box.position + Vector2(18, 27), "Açmak için: %s" % d["text"], 20, Look.TEXT)
		Look.bar(s, Rect2(box.position + Vector2(18, 40), Vector2(box.size.x - 130, 10)), Progress.share(d), Look.GOLD)
		s.say(Vector2(box.end.x - 16, box.end.y - 11), "%d / %d" % [mini(int(Progress.best.get(d["stat"], 0)), int(d["need"])), d["need"]], 18, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	var y := scene.end.y + 22
	var no := 0
	for part: Array in [["Silah", Arsenal.HERO_WEAPON[i], who["weapon"], Look.TEXT], ["E", Arsenal.HERO_SKILL[i], who["skill"], Look.TEXT], ["R   (6. seviye)", Arsenal.HERO_ULT[i], who["ultimate"], Look.TEXT], ["Pasif", &"", who["passive"], who["special"]]]:
		var icon := Rect2(r.position.x + 4, y, 70, 70)
		if no == act:                    # what he is showing right now
			s.draw_rect(Rect2(r.position.x - 4, y - 10, r.size.x + 4, 106), Color(who["tone"], 0.1))
		if part[1] != &"":               # its numbers and how it evolves
			Look.note(s, Rect2(icon.position, Vector2(r.size.x - 8, 96)), part[1], 1)
		s.draw_rect(icon, (who["tone"] as Color).darkened(0.8))
		s.draw_texture_rect(Look.icon(str(part[1]) if part[1] != &"" else "hero%d" % i), icon.grow(-9), false, who["tone"])
		s.draw_rect(icon, who["tone"] if no == act else Stage.LINE, false, 2.5 if no == act else 1.5)
		s.say(Vector2(icon.end.x + 18, y + 16), part[0], 18, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
		s.tell(Vector2(icon.end.x + 18, y + 41), r.size.x - 100, part[2], 20, part[3], HORIZONTAL_ALIGNMENT_LEFT, 3)
		y += 116
		no += 1


## Draws the live scene and says which row belongs to what he is doing; -1 without a screen to show it on.
static func _scene(s: RoomScreen, box: Rect2, i: int) -> int:
	var act := -1
	s.draw_rect(box, Color(0.02, 0.025, 0.03))
	if DisplayServer.get_name() != "headless":
		if s.demo == null:
			s.demo = Demo.new()
			s.add_child(s.demo)
		s.draw_texture_rect(s.demo.watch(i), box, false)
		act = s.demo.act
		if s.demo.evolved:
			s.say(box.position + Vector2(box.size.x - 14, 26), "Evrimleşmiş hali", 18, Look.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	s.draw_rect(box, Stage.LINE, false, 1.5)
	return act
