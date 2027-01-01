class_name BuildPanel
extends RefCounted
## What Tab shows: which passive evolves which weapon, my numbers, and what the friends carry.


static func draw(c: Control, sim: RunSim, slot: int, names: Array) -> void:
	var p := sim.players[slot]
	_evolutions(c, Vector2(24, 96), p)
	_numbers(c, Vector2(24, 96 + 13 * 50 + 64), p, sim)
	_powers(c, _powers_box(sim, slot, c.size), p)
	var at := 0
	for i in sim.players.size():
		if i != slot and not sim.players[i].gone:
			Look.whose = i
			_friend(c, _friend_box(c.size, at), sim.players[i], names[i] if i < names.size() else "")
			at += 1
	Look.whose = slot


static func _friend_box(size: Vector2, n: int) -> Rect2:
	return Rect2(size.x - 420, 100 + n * 142.0, 396, 132)


## The ancient powers, below the bars of the king and his knights when those are there.
static func _powers_box(sim: RunSim, slot: int, size: Vector2) -> Rect2:
	var own := powers(sim.players[slot]).size()
	if own == 0:
		return Rect2()
	var box := Rect2(404, 96, 214, 50 + ceili(own / 4.0) * 48)
	for bar in Hud.busy(sim, size):
		if bar.intersects(box) and bar.position.y < 400.0:
			box.position.y = bar.end.y + 8.0
	return box


static func powers(p: PlayerState) -> Array:
	return p.ranks.keys().filter(func(id: StringName) -> bool: return Arsenal.kind(id) == Arsenal.Kind.RUNE)


## What all this covers, for whoever else writes on the screen.
static func covers(sim: RunSim, slot: int, size: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(24, 96, 364, 826), _powers_box(sim, slot, size)]
	for n in sim.players.filter(func(p: PlayerState) -> bool: return not p.gone).size() - 1:
		out.append(_friend_box(size, n))
	return out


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
static func _powers(c: Control, box: Rect2, p: PlayerState) -> void:
	var own := powers(p)
	if own.is_empty():
		return
	var at := box.position
	Look.panel(c, box, 12.0, Color(Look.PANEL, 0.94))
	Look.words(c, at + Vector2(107, 30), "Kadim güçler", 20, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	for i in own.size():
		var r := Rect2(at + Vector2(14 + (i % 4) * 48, 42 + (i / 4) * 48), Vector2(42, 42))
		Look.note(c, r, own[i], 1)
		c.draw_rect(r, Color(0.14, 0.1, 0.2))
		c.draw_texture_rect(Look.icon(own[i]), r.grow(-5), false, Color.WHITE)
		c.draw_rect(r, Look.tone(own[i]), false, 2.0)


## What my numbers mean, for the cursor. Same order as the rows below.
const NUMBERS := {
	&"n_might": {"name": "Hasar", "text": "Verdiğin bütün hasar bununla çarpılır. %100 başlangıç değeridir"},
	&"n_haste": {"name": "Saldırı hızı", "text": "Silahların ne kadar sık vurur, E ve R ne kadar çabuk dolar. %150 ise aynı sürede bir buçuk kat saldırırsın. Koşma hızını değiştirmez"},
	&"n_crit": {"name": "Kritik", "text": "Bir vuruşun iki kat vurma şansı (Kılıç Ustası ile üç kat)"},
	&"n_area": {"name": "Alan", "text": "Patlamaların, halkaların ve savurmaların büyüklüğü"},
	&"n_lasting": {"name": "Süre", "text": "Ateş, zehir, dondurma ve süreli yeteneklerin ne kadar sürdüğü"},
	&"n_extra": {"name": "Ek mermi", "text": "Silahlarının fazladan attığı füze, ok, balta ya da fıçı"},
	&"n_armor": {"name": "Zırh", "text": "Aldığın her darbeden bu kadar düşer, ama en az dörtte biri yine geçer. Lavda ve sınama çemberinin dışında işe yaramaz"},
	&"n_feet": {"name": "Koşma hızı", "text": "Saniyede kaç metre koştuğun"}}


static func _numbers(c: Control, at: Vector2, p: PlayerState, sim: RunSim) -> void:
	var rows := [["Hasar", "%%%d" % roundi(p.might * 100.0)], ["Saldırı hızı", "%%%d" % roundi(p.haste * 100.0)], ["Kritik", "%%%d" % roundi(p.crit * 100.0)], ["Alan", "%%%d" % roundi(p.area * 100.0)],
			["Süre", "%%%d" % roundi(p.lasting * 100.0)], ["Ek mermi", "+%d" % p.extra], ["Zırh", Arsenal.number(snappedf(p.armor, 0.1))], ["Koşma", "%s m/sn" % Arsenal.number(snappedf(Hero.of(p.hero).run_speed(p), 0.1))]]
	Look.panel(c, Rect2(at + Vector2(0, -44), Vector2(364, 156)), 14.0, Color(Look.PANEL, 0.94))
	for i in rows.size():
		var x := at.x + 20 + (i % 2) * 176.0
		var y := at.y - 14 + (i / 2) * 34.0
		Look.note(c, Rect2(x - 8, y - 23, 166, 32), NUMBERS.keys()[i], 0)
		Look.words(c, Vector2(x, y), rows[i][0], 19, Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())
		Look.words(c, Vector2(x + 150, y), rows[i][1], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)


## A friend: E and R in front, then the weapons, and the passives below.
static func _friend(c: Control, box: Rect2, p: PlayerState, called: String) -> void:
	var at := box.position
	Look.panel(c, box, 12.0, Color(Look.PANEL, 0.94))
	Look.words(c, at + Vector2(16, 28), "%s  ·  %s  ·  Sv %d" % [called, HeroInfo.LIST[p.hero]["name"], p.level], 18, HeroInfo.LIST[p.hero]["tone"], HORIZONTAL_ALIGNMENT_LEFT)
	_skill(c, Rect2(at + Vector2(16, 40), Vector2(44, 44)), "E", Arsenal.HERO_SKILL[p.hero], p, p.skill_wait / p.skill_cooldown if p.charges == 0 or p.charge_top == 1 else 0.0, true)
	_skill(c, Rect2(at + Vector2(66, 40), Vector2(44, 44)), "R", Arsenal.HERO_ULT[p.hero], p, p.ult_wait / p.ult_cooldown, p.level >= PlayerState.ULT_LEVEL)
	c.draw_line(at + Vector2(118, 44), at + Vector2(118, 80), Look.EDGE, 2.0)
	kit(c, at + Vector2(126, 40), p, 44.0, false, -110.0)


## E or R of a friend: its rank, and a shade that sinks while it recovers.
static func _skill(c: Control, r: Rect2, key: String, id: StringName, p: PlayerState, wait: float, open: bool) -> void:
	Look.slot(c, r, id, p.rank(id), open)
	if not open:
		c.draw_rect(r, Color(0, 0, 0, 0.75))
		c.draw_texture_rect(Look.icon("locked"), r.grow(-13), false, Look.DIM)
	elif wait > 0.0:
		c.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * clampf(wait, 0.0, 1.0))), Color(0, 0, 0, 0.6))
	Look.words(c, r.position + Vector2(9, 14), key, 15, Look.TEXT if open else Look.DIM)


## Weapons and passives in two rows, or side by side. `below` moves the second row.
static func kit(c: Control, at: Vector2, p: PlayerState, px: float, one_row := false, below := 0.0) -> void:
	for i in Arsenal.WEAPON_SLOTS:
		var r := Rect2(at + Vector2(i * (px + 6.0), 0), Vector2(px, px))
		Look.slot(c, r, p.weapons[i] if i < p.weapons.size() else &"", p.rank(p.weapons[i]) if i < p.weapons.size() else 0)
	var from := at + (Vector2(5 * (px + 6.0) + 14.0, px * 0.12) if one_row else Vector2(below, px + 8.0))
	var small := px * 0.76
	for i in Arsenal.PASSIVE_SLOTS:
		var r := Rect2(from + Vector2(i * (small + 5.0), 0), Vector2(small, small))
		Look.slot(c, r, p.passives[i] if i < p.passives.size() else &"", p.rank(p.passives[i]) if i < p.passives.size() else 0)
