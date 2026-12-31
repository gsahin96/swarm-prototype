class_name SmithPage
extends RefCounted
## The blacksmith: sixteen lasting upgrades to buy with gold, what the one under the cursor does now and what it would do.
## It opens on top of the lobby, so nobody has to leave the room to go shopping.

const TONES := {&"might": Color(1.0, 0.55, 0.2), &"max_hp": Color(0.3, 0.8, 0.4), &"armor": Color(1.0, 0.75, 0.3), &"regen": Color(0.35, 0.9, 0.55), &"speed": Color(0.95, 0.93, 0.85),
		&"pickup": Color(1.0, 0.72, 0.4), &"haste": Color(0.95, 0.95, 0.9), &"wisdom": Color(0.62, 0.5, 1.0), &"greed": Color(1.0, 0.85, 0.3), &"area": Color(0.4, 0.6, 1.0), &"lasting": Color(0.4, 0.85, 1.0),
		&"crit": Color(1.0, 0.35, 0.3), &"boon": Color(0.45, 0.7, 1.0), &"dice": Color(0.85, 0.75, 1.0), &"count": Color(1.0, 0.9, 0.55), &"spirit": Color(0.3, 0.95, 0.85)}


## How many upgrades the purse would pay for.
static func affordable() -> int:
	return range(Perks.LIST.size()).filter(func(i: int) -> bool: return Progress.perks[i] < int(Perks.LIST[i]["top"]) and Progress.gold >= Perks.price(i, Progress.perks[i])).size()


static func draw(s: RoomScreen, main: Rect2) -> void:
	s.veil(main)
	var r := Rect2(main.get_center() - Vector2(680, 440), Vector2(1360, 880))
	s.window(r, "Demirci")
	s.purse(r.position + Vector2(920, 48))
	var split := r.position.x + 952.0
	s.draw_line(Vector2(split, r.position.y + 96), Vector2(split, r.end.y), Stage.LINE, 1.5)
	s.draw_line(Vector2(r.position.x, r.position.y + 96), Vector2(r.end.x, r.position.y + 96), Stage.LINE, 1.5)
	for i in Perks.LIST.size():
		_card(s, i, Rect2(r.position + Vector2(28 + (i % 4) * 226.0, 120 + (i / 4) * 186.0), Vector2(214, 174)))
	_detail(s, Rect2(Vector2(split, r.position.y + 96), Vector2(r.end.x - split, r.size.y - 96)))


static func _card(s: RoomScreen, i: int, r: Rect2) -> void:
	var perk := Perks.LIST[i]
	var rank := Progress.perks[i]
	var top: int = perk["top"]
	var price := Perks.price(i, rank)
	var can := rank < top and Progress.gold >= price
	var id := StringName("perk%d" % i)
	var lit := s.area(id, r, func() -> void:
		if Progress.buy(i):
			Sounds.ui(&"coin")
			s.bought.emit()
		else:
			Sounds.ui(&"thud"))
	if s.hot == id:
		s.picked_perk = i
	var tone: Color = TONES[perk["id"]]
	s.plate(r, lit, s.picked_perk == i and lit > 0.0, Color(0.026, 0.042, 0.06, 0.95))
	var mid := r.get_center().x
	s.draw_texture_rect(Look.icon(str(perk["id"])), Rect2(mid - 28, r.position.y + 14, 56, 56), false, tone if can or rank > 0 else tone.darkened(0.5))
	s.say(Vector2(mid, r.position.y + 96), perk["name"], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
	if top <= 5:
		var wide := (r.size.x - 44.0) / top
		for n in top:
			s.draw_rect(Rect2(r.position.x + 22 + n * wide + 2, r.position.y + 110, wide - 4, 8), Stage.TEAL if n < rank else (Color(0.75, 0.78, 0.8, lit) if n == rank and lit > 0.0 and can else Color(0.17, 0.18, 0.21)))
	else:
		s.say(Vector2(mid, r.position.y + 120), "Kademe %d" % rank, 18, Stage.TEAL if rank > 0 else Look.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
	if rank >= top:
		s.say(Vector2(mid, r.position.y + 155), "Tamam", 19, Look.GREEN, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
	else:
		var words := Look.thousands(price)
		var wide := Look.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 58
		s.draw_rect(Rect2(mid - wide * 0.5, r.position.y + 130, wide, 34), Color(0, 0, 0, 0.45))
		s.draw_texture_rect(Look.icon("gold"), Rect2(mid - wide * 0.5 + 10, r.position.y + 136, 22, 22), false, Look.GOLD if can else Look.DIM)
		s.say(Vector2(mid + 14, r.position.y + 154), words, 20, Look.TEXT if can else Color(0.8, 0.4, 0.36), HORIZONTAL_ALIGNMENT_CENTER, Look.bold())


static func _detail(s: RoomScreen, r: Rect2) -> void:
	var i := s.picked_perk
	var perk := Perks.LIST[i]
	var rank := Progress.perks[i]
	var tone: Color = TONES[perk["id"]]
	var mid := r.get_center().x
	for n in 4:
		s.draw_circle(Vector2(mid, r.position.y + 128), 96.0 - n * 18.0, Color(tone, 0.035))
	s.draw_texture_rect(Look.icon(str(perk["id"])), Rect2(mid - 58, r.position.y + 70, 116, 116), false, tone)
	s.say(Vector2(mid, r.position.y + 240), perk["name"], 30, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	s.tell(Vector2(r.position.x + 40, r.position.y + 280), r.size.x - 80, "Her kademe: %s" % perk["text"], 21, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var now := Perks.gain(i, rank)
	var next := Perks.gain(i, rank + 1)
	var box := Rect2(r.position.x + 50, r.position.y + 368, r.size.x - 100, 54)
	s.draw_rect(box, Color(1, 1, 1, 0.06))
	if rank >= int(perk["top"]):
		s.say(box.get_center() + Vector2(0, 9), now, 26, Look.GREEN, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
	else:
		s.say(box.get_center() + Vector2(-20, 9), now, 26, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
		s.say(box.get_center() + Vector2(0, 8), "›", 28, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
		s.say(box.get_center() + Vector2(20, 9), next, 26, Look.GREEN, HORIZONTAL_ALIGNMENT_LEFT, Look.bold())
	s.tell(Vector2(r.position.x + 40, r.position.y + 474), r.size.x - 80, "Aldıkların kalıcıdır, yeni sürümlerde de durur. Arkadaşların kendi aldıklarıyla oynar." if perk["id"] != &"wisdom" else "Aldıkların kalıcıdır, yeni sürümlerde de durur. Deneyim takımın ortak malı olduğu için bu artı herkese bölüşülür.", 19, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	s.button(&"refund", Rect2(mid - 130, r.end.y - 84, 260, 50), "Hepsini iade et", func() -> void:
		Progress.refund()
		s.bought.emit(), 20)
