class_name BuildPanel
extends RefCounted
## What Tab shows: which passive evolves which weapon, my numbers, and what the friends carry.


static func draw(c: Control, sim: RunSim, slot: int, names: Array) -> void:
	var p := sim.players[slot]
	_evolutions(c, Vector2(24, 96), p)
	_numbers(c, Vector2(24, 96 + 13 * 50 + 64), p, sim)
	_powers(c, Vector2(404, 96), p)
	var y := 100.0
	for i in sim.players.size():
		if i != slot and not sim.players[i].gone:
			Look.whose = i
			_friend(c, Vector2(c.size.x - 400, y), sim.players[i], names[i] if i < names.size() else "")
			y += 142.0
	Look.whose = slot


static func _evolutions(c: Control, at: Vector2, p: PlayerState) -> void:
	var box := Rect2(at, Vector2(364, 13 * 50 + 6))
	Look.panel(c, box, 14.0, Color(Look.PANEL, 0.94))
	Look.words(c, at + Vector2(182, 34), "Evrimler", 25, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	for n in Arsenal.PASSIVES.size():
		var id := Arsenal.PASSIVES[n]
		var y := at.y + 50 + n * 50.0
		var own := p.rank(id)
		var r := Rect2(at.x + 14, y, 42, 42)
		Look.note(c, Rect2(at.x + 14, y, 190, 42), id, own)
		c.draw_circle(r.get_center(), 21, Look.TONES[3][0] if own > 0 else Color(0.06, 0.06, 0.08))
		c.draw_arc(r.get_center(), 21, 0, TAU, 28, Look.TONES[3][1] if own > 0 else Color(0.3, 0.3, 0.34), 2.0, true)
		c.draw_texture_rect(Look.icon(id), r.grow(-8), false, Color.WHITE if own > 0 else Color(0.5, 0.5, 0.55))
		Look.words(c, Vector2(at.x + 66, y + 28), Arsenal.LIST[id]["name"], 18, Look.TEXT if own > 0 else Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())
		var x := at.x + 208.0
		for w: StringName in [Arsenal.HERO_WEAPON[p.hero]] + Arsenal.COMMON:
			if Arsenal.LIST[w]["pair"] == id:
				var rank := p.rank(w)
				var spot := Rect2(x, y, 42, 42)
				if rank > 0:
					Look.slot(c, spot, w, rank)
				else:
					Look.note(c, spot, w, 0)
					c.draw_rect(spot, Color(0.05, 0.06, 0.08))
					c.draw_texture_rect(Look.icon(w if not w in p.locked else &"locked"), spot.grow(-5), false, Color(0.42, 0.45, 0.5))
				x += 49.0


## Ancient powers gathered in this run.
static func _powers(c: Control, at: Vector2, p: PlayerState) -> void:
	var own := p.ranks.keys().filter(func(id: StringName) -> bool: return Arsenal.kind(id) == Arsenal.Kind.RUNE)
	if own.is_empty():
		return
	Look.panel(c, Rect2(at, Vector2(214, 50 + ceili(own.size() / 4.0) * 48)), 12.0, Color(Look.PANEL, 0.94))
	Look.words(c, at + Vector2(107, 30), "Kadim güçler", 20, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	for i in own.size():
		var r := Rect2(at + Vector2(14 + (i % 4) * 48, 42 + (i / 4) * 48), Vector2(42, 42))
		Look.note(c, r, own[i], 1)
		c.draw_rect(r, Color(0.14, 0.1, 0.2))
		c.draw_texture_rect(Look.icon(own[i]), r.grow(-5), false, Color.WHITE)
		c.draw_rect(r, Look.tone(own[i]), false, 2.0)


static func _numbers(c: Control, at: Vector2, p: PlayerState, sim: RunSim) -> void:
	var rows := [["Hasar", "%%%d" % roundi(p.might * 100.0)], ["Hız", "%%%d" % roundi(p.haste * 100.0)], ["Kritik", "%%%d" % roundi(p.crit * 100.0)], ["Alan", "%%%d" % roundi(p.area * 100.0)],
			["Süre", "%%%d" % roundi(p.lasting * 100.0)], ["Ek mermi", "+%d" % p.extra], ["Zırh", Arsenal.number(snappedf(p.armor, 0.1))], ["Yürüyüş", "%s m/sn" % Arsenal.number(snappedf(Hero.of(p.hero).run_speed(p), 0.1))]]
	Look.panel(c, Rect2(at + Vector2(0, -44), Vector2(364, 156)), 14.0, Color(Look.PANEL, 0.94))
	for i in rows.size():
		var x := at.x + 20 + (i % 2) * 176.0
		var y := at.y - 14 + (i / 2) * 34.0
		Look.words(c, Vector2(x, y), rows[i][0], 19, Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())
		Look.words(c, Vector2(x + 150, y), rows[i][1], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)


static func _friend(c: Control, at: Vector2, p: PlayerState, called: String) -> void:
	Look.panel(c, Rect2(at, Vector2(376, 132)), 12.0, Color(Look.PANEL, 0.94))
	Look.words(c, at + Vector2(16, 28), "%s  ·  %s  ·  Sv %d" % [called, HeroInfo.LIST[p.hero]["name"], p.level], 18, HeroInfo.LIST[p.hero]["tone"], HORIZONTAL_ALIGNMENT_LEFT)
	kit(c, at + Vector2(16, 40), p, 44.0)


## Weapons and passives in two rows, or side by side.
static func kit(c: Control, at: Vector2, p: PlayerState, px: float, one_row := false) -> void:
	for i in Arsenal.WEAPON_SLOTS:
		var r := Rect2(at + Vector2(i * (px + 6.0), 0), Vector2(px, px))
		Look.slot(c, r, p.weapons[i] if i < p.weapons.size() else &"", p.rank(p.weapons[i]) if i < p.weapons.size() else 0)
	var from := at + (Vector2(5 * (px + 6.0) + 14.0, px * 0.12) if one_row else Vector2(0, px + 8.0))
	var small := px * 0.76
	for i in Arsenal.PASSIVE_SLOTS:
		var r := Rect2(from + Vector2(i * (small + 5.0), 0), Vector2(small, small))
		Look.slot(c, r, p.passives[i] if i < p.passives.size() else &"", p.rank(p.passives[i]) if i < p.passives.size() else 0)
