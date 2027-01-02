class_name Bot
extends RefCounted
## A simple player for balance runs and unattended screenshots: runs from crowds, fetches crystals.

const LIKES: Array[StringName] = [&"count", &"might", &"sorcery", &"haste", &"area", &"armor", &"regen", &"max_hp", &"crit", &"lasting", &"speed", &"wisdom", &"pickup",
		&"phoenix", &"giant", &"bulwark", &"vampire", &"master", &"wind", &"flurry", &"echo", &"sage", &"thorns", &"midas", &"glass",
		&"wheel", &"nomad", &"feast", &"collector", &"plates", &"timeless", &"hunter", &"beast", &"tide", &"scholar", &"small", &"bloom", &"sniper", &"heavy",
		&"picnic", &"tonic", &"vacuum", &"mania", &"momentum", &"sprinter", &"brawler", &"tax", &"overdrive", &"statue"]

var rng := RandomNumberGenerator.new()
var heading := Vector2.RIGHT
## 0 = stands still, 1 = moves well but picks upgrades at random, 2 = also picks well
var skill := 1.0
## How much it minds danger. tests/play.gd lets somebody else decide that.
var nerve := 1.0
var errand_pull := 1.5
## Like somebody who has never met this king: sees a warning only after this many seconds, turns round less often, and in a
## quarter of the demands takes very long to understand what is wanted.
var lag := 0.0


func _init(seed_value: int, skill_value := 1.0) -> void:
	rng.seed = seed_value
	skill = skill_value


func decide(sim: RunSim, slot: int) -> PlayerCommand:
	var c := PlayerCommand.new()
	var p := sim.players[slot]
	c.auto_aim = true
	match p.hero:
		Hero.MAGE:
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.cast = best["weight"] >= 3.0
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= (10 if p.hp > p.max_hp * 0.5 else 5)
		Hero.ARCHER:
			if sim.step % 6 == 0 and (p.skill_wait <= 0.0 or p.ult_wait <= 0.0):
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.cast = _threats(sim.horde, p.pos, 2.6).size() / 4 >= 2 or best["weight"] >= 6.0
				c.ultimate = best["weight"] >= 9.0
		Hero.WARRIOR:
			var weak := _weak(p)
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				c.aim = p.pos + heading * 8.0 if weak else best["at"]
				c.cast = _threats(sim.horde, p.pos, 2.5).size() / 4 >= 3 if weak else best["weight"] >= 4.0
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= 8
		Hero.PRIEST:
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var ward := p.ward_radius * p.area
				c.cast = _threats(sim.horde, p.pos, ward).size() / 4 >= 5 or sim.players.any(func(o: PlayerState) -> bool: return o.alive and o.hp < o.max_hp * 0.7 and o.pos.distance_to(p.pos) < ward)
			var hurt := sim.players.any(func(o: PlayerState) -> bool: return not o.gone and o.pos.distance_to(p.pos) < p.miracle_radius and (not o.alive or o.hp < o.max_hp * 0.4))
			c.ultimate = hurt or _threats(sim.horde, p.pos, 5.0).size() / 4 >= 14
		Hero.ROGUE:
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				var crowded := _threats(sim.horde, p.pos, 2.4).size() / 4 >= 3
				c.aim = p.pos + heading * 8.0
				c.cast = crowded and best["weight"] >= 3.0
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= 9
		Hero.BARBARIAN:
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.cast = best["weight"] >= 4.0
			c.ultimate = p.hp < p.max_hp * 0.3 and not _threats(sim.horde, p.pos, 4.0).is_empty()
		Hero.PALADIN:
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.cast = best["weight"] >= 3.0
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= (10 if p.hp > p.max_hp * 0.5 else 4)
		Hero.MONK:
			if p.charges > 0 and sim.step % 6 == 0 and p.dash_left <= 0.0:
				var best := _thickest(sim.horde, p.pos)
				var weak := _weak(p)
				c.aim = p.pos + heading * 7.0 if weak else best["at"]
				c.cast = _threats(sim.horde, p.pos, 2.5).size() / 4 >= 3 if weak else best["weight"] >= 4.0 and p.focus_left <= 0.3
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= (9 if p.hp > p.max_hp * 0.5 else 4)
		Hero.BARD:
			c.cast = p.skill_wait <= 0.0 and sim.step % 6 == 0 and _threats(sim.horde, p.pos, 5.5).size() / 4 >= 4
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= (10 if p.hp > p.max_hp * 0.5 else 5)
		Hero.BLOODLORD:
			c.cast = p.skill_wait <= 0.0 and sim.step % 6 == 0 and _threats(sim.horde, p.pos, 2.6).size() / 4 >= (3 if _weak(p) else 7)
			if p.ult_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.ultimate = best["weight"] >= (6.0 if p.hp > p.max_hp * 0.5 else 3.0)
		Hero.EXILE:
			if p.charges > 0 and sim.step % 6 == 0 and p.dash_left <= 0.0:
				var best := _thickest(sim.horde, p.pos)
				var weak := _weak(p)
				c.aim = p.pos + heading * 7.0 if weak else best["at"]
				c.cast = _threats(sim.horde, p.pos, 2.5).size() / 4 >= 3 if weak else best["weight"] >= 4.0 and p.runes <= 1
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= 8
		Hero.ROCKETEER:
			if sim.step % 6 == 0 and (p.skill_wait <= 0.0 or p.ult_wait <= 0.0):
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.cast = best["weight"] >= 3.0
				c.ultimate = best["weight"] >= 8.0
		Hero.WARDEN:
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.cast = best["weight"] >= 4.0 and not _weak(p)
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= (9 if p.hp > p.max_hp * 0.5 else 4)
		Hero.CHRONIST:
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.cast = best["weight"] >= 4.0
			c.ultimate = p.hp < p.max_hp * 0.45 and p.trace.any(func(past: Vector3) -> bool: return past.y > p.hp + p.max_hp * 0.25) or _threats(sim.horde, p.pos, 4.0).size() / 4 >= 12
		Hero.SEER:
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.cast = best["weight"] >= 3.0
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= (8 if p.hp > p.max_hp * 0.5 else 4)
		Hero.NECROMANCER, Hero.SHAMAN, Hero.DRUID:
			if p.skill_wait <= 0.0 and sim.step % 6 == 0:
				var best := _thickest(sim.horde, p.pos)
				c.aim = best["at"]
				c.cast = best["weight"] >= 3.0
			c.ultimate = _threats(sim.horde, p.pos, 5.0).size() / 4 >= (9 if p.hp > p.max_hp * 0.5 else 5)
	if sim.boss:
		_duel(sim, p, c)
	if skill <= 0.0:
		return c
	if sim.step % (6 if lag == 0.0 else 14) == 0:
		_steer(sim, p)
	c.move = heading
	if sim.boss and sim.boss.rite:
		_obey(sim, slot, c)
	return c


## Nobody but the king: E as soon as it is there, R as well, unless it is worth keeping.
func _duel(sim: RunSim, p: PlayerState, c: PlayerCommand) -> void:
	if sim.step % 6 != 0 or sim.horde.boss_shell:
		c.cast = false
		c.ultimate = false
		return
	var king := sim.boss.here(sim)
	var far := king.distance_to(p.pos)
	c.aim = king
	c.cast = far < 11.0
	match p.hero:
		Hero.PRIEST: c.ultimate = sim.players.any(func(o: PlayerState) -> bool: return not o.gone and o.pos.distance_to(p.pos) < p.miracle_radius and (not o.alive or o.hp < o.max_hp * 0.45))
		Hero.BARBARIAN: c.ultimate = p.hp < p.max_hp * 0.35
		Hero.BLOODLORD:
			c.cast = far < 4.0 and (p.hp < p.max_hp * 0.6 or sim.step % 120 == 0)
			c.ultimate = far < 20.0
		Hero.ROCKETEER: c.ultimate = true
		Hero.CHRONIST: c.ultimate = p.trace.any(func(past: Vector3) -> bool: return past.y > p.hp + p.max_hp * 0.3)
		Hero.ROGUE, Hero.MONK, Hero.DRUID, Hero.WARRIOR, Hero.EXILE, Hero.SEER: c.ultimate = far < 6.0
		_: c.ultimate = far < 9.0


## What the king demands comes first. A bot of little skill notices it late and now and then not at all.
func _obey(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var rite := sim.boss.rite
	var p := sim.players[slot]
	var slow := lag * (2.0 + 2.5 * fposmod(rite.born * 7.13 + slot * 0.37, 1.0) + (6.0 if fposmod(rite.born * 3.7 + slot * 0.61, 1.0) < 0.25 else 0.0))
	if sim.time < rite.born + (0.5 if skill >= 2.0 else 1.3) + slow:
		return
	if rite.kind == Rite.STILL:
		if rite.looking(sim.time + 0.16) or rite.looking(sim.time):
			c.move = Vector2.ZERO
			c.cast = false
			c.ultimate = false
		return
	var to := rite.goal_of(sim, slot)
	if to == Vector2.INF:
		return
	var way := to - p.pos
	if way.length() < (2.2 if rite.kind in [Rite.EYE, Rite.SHARE] else 0.5):
		c.move = Vector2.ZERO
		return
	c.move = way.normalized()
	if sim.step % 6 == 0:                       # around what stands or burns in between
		var best := -INF
		for k in 24:
			var dir := Vector2.from_angle(k * TAU / 24.0)
			var score := dir.dot(way.normalized()) * 3.0 - _hazard(sim, p, dir) * 0.6
			for near_by: float in [0.6, 1.4]:
				var step := p.pos + dir * near_by
				if sim.horde.terrain.push(step, 0.5) != step or rite.block(step) != step or sim.horde.terrain.edge(step) > -0.5:
					score -= 1.5
			if score > best:
				best = score
				heading = dir
	c.move = heading


## The most crowded spot a player would drop a meteor on.
func _thickest(h: Horde, from: Vector2) -> Dictionary:
	var at := from
	var most := 0.0
	for k in 24:
		var spot := from + Vector2.from_angle(k * TAU / 12.0) * (3.5 if k < 12 else 7.5)
		var weight := _crowd(h, spot)
		if weight > most:
			most = weight
			at = spot
	return {"at": at, "weight": most}


func _weak(p: PlayerState) -> bool:
	return p.hp < p.max_hp * 0.45 and p.guard_left <= 0.0


## Tries 20 directions and imagines the next second: who could land a hit on the way?
func _steer(sim: RunSim, p: PlayerState) -> void:
	var gem := Vector2.ZERO
	var gem_d := 400.0
	for i in sim.gems.count:
		var d := sim.gems.pos[i].distance_squared_to(p.pos)
		if d < gem_d:
			gem_d = d
			gem = (sim.gems.pos[i] - p.pos).normalized()
	var errand := _errand(sim, p)
	if errand != Vector2.INF:
		gem = gem * 0.4 + (errand - p.pos).normalized() * errand_pull
	var near := _threats(sim.horde, p.pos, 7.5)
	# A fallen friend is worth a detour, unless one is about to fall oneself.
	var friend := Vector2.ZERO
	if p.hp > p.max_hp * 0.35:
		for other in sim.players:
			if not other.alive and not other.gone:
				var to := other.pos - p.pos
				if to.length() < 30.0:
					friend = to.normalized() * 3.0 if to.length() > Party.REVIVE_RADIUS * 0.6 else -heading * 0.8
	var fear := nerve
	var lure := Vector2.ZERO
	if sim.boss:
		var king := sim.boss.here(sim) - p.pos
		var want := 6.5
		if p.hero in [Hero.WARRIOR, Hero.BARBARIAN, Hero.PALADIN, Hero.MONK] or p.bear_left > 0.0:
			want = 3.4
		if _weak(p):
			want = 9.5
		lure = king.normalized() * clampf((king.length() - want) * 0.5, -1.4, 1.4)
		fear = 0.5 * nerve
	elif (p.hero in [Hero.WARRIOR, Hero.BARBARIAN, Hero.PALADIN, Hero.MONK] or p.bear_left > 0.0) and (not _weak(p) or p.wrath_left > 0.0):
		# He has to stand in reach of them: ignore small risks and close the distance.
		fear = 0.22 * nerve
		var j := sim.horde.nearest(p.pos, 14.0)
		if j >= 0:
			var to := Vector2(sim.horde.px[j], sim.horde.pz[j]) - p.pos
			lure = to.normalized() * 1.6 if to.length() > (DruidHero.BEAR_REACH if p.bear_left > 0.0 else (p.smash_reach + p.smash_radius if p.hero == Hero.PALADIN else p.blade_reach)) * 0.8 else Vector2.ZERO
	# Giants hit four times as hard as anybody else; people keep well away from them.
	var giants := PackedVector3Array()
	for t: int in [EnemyTypes.ELITE, EnemyTypes.WARLORD]:
		for i in range(t * Horde.SEG, t * Horde.SEG + sim.horde.count[t]):
			if sim.horde.state[i] == Horde.ALIVE and Vector2(sim.horde.px[i], sim.horde.pz[i]).distance_to(p.pos) < 16.0:
				giants.append(Vector3(sim.horde.px[i], sim.horde.pz[i], 3.5 + EnemyTypes.SCALE[t]))
	var best := -INF
	var pick := heading
	for k in 20:
		var dir := Vector2.from_angle(k * TAU / 20.0)
		var score := dir.dot(heading) * 0.8 + dir.dot(gem) * 1.4 + dir.dot(lure) + dir.dot(friend)
		for t: float in [0.3, 0.6, 1.0]:
			var me := p.pos + dir * p.speed * t
			for i in range(0, near.size(), 4):
				var gap := Vector2(near[i], near[i + 1]).distance_to(me) - near[i + 2] * t * 0.8 - near[i + 3]
				if gap < 0.3:
					score -= minf(0.3 - gap, 1.0) * 0.9 * fear
		for g in giants:
			score -= clampf(g.z - (p.pos + dir * p.speed * 0.8).distance_to(Vector2(g.x, g.y)), 0.0, 6.0) * 1.1 * fear
		if not sim.strikes.is_empty() or sim.shots.count > 0:
			score -= _announced(sim, p, dir)
		if sim.boss:
			score -= _hazard(sim, p, dir)
		for reach: float in [8.0, 12.0]:
			var at := p.pos + dir * reach
			var edge := -sim.horde.terrain.edge(at)
			if edge < 6.0:
				score -= minf(6.0 - edge, 12.0) * (0.3 if gem == Vector2.ZERO or dir.dot(gem.normalized()) < 0.7 else 0.12)
			score -= _crowd(sim.horde, at) * 0.25 * fear
			if at.length() > sim.closing - 2.0:
				score -= 6.0
		for near_by: float in [1.2, 2.4]:
			var step := p.pos + dir * near_by
			if sim.horde.terrain.push(step, 0.5) != step or sim.horde.terrain.edge(step) > -0.5:
				score -= 1.6
		if score > best:
			best = score
			pick = dir
	heading = pick


## Somewhere worth going: a fountain when hurt, a quest, a seal, loot close by.
func _errand(sim: RunSim, p: PlayerState) -> Vector2:
	if p.hp < p.max_hp * 0.5:
		for i in sim.loot.wells.size():
			if sim.time >= sim.loot.fountains[i] and p.pos.distance_to(sim.loot.wells[i]) < 30.0:
				return sim.loot.wells[i]
	if sim.quest:
		var q := sim.quest
		var to := _task(sim, p, q)
		if to != Vector2.INF:
			return to
	# Something can evolve: fetch the closest chest, however far. Otherwise one stays on the ground for later.
	var chests := sim.loot.items.filter(func(d: Dictionary) -> bool: return int(d["kind"]) == Loot.CHEST)
	if Upgrades.due(p) and not chests.is_empty():
		chests.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.pos.distance_squared_to(a["at"]) < p.pos.distance_squared_to(b["at"]))
		return chests[0]["at"]
	for i in sim.structure.spots().size():
		var spot: Vector2 = sim.structure.spots()[i]
		var far := p.pos.distance_to(spot)
		match sim.structure.kind:
			Maps.COURT:
				if sim.time >= sim.structure.ready_at[i] and p.hp < p.max_hp * 0.45 and far < 25.0 and far > 1.5:
					return spot
			Maps.DESERT:
				if p.carrying != &"":
					return spot
			Maps.ISLES:
				if i == 0 and sim.time >= sim.structure.ready_at[i] and far < 9.0 and far > 0.8 and _threats(sim.horde, p.pos, 5.0).size() / 4 >= 9:
					return spot                         # a way out of a crowd
			_:
				if sim.time >= sim.structure.ready_at[i] and far < 14.0 and far > 1.5:
					return spot
	if sim.boss and sim.boss.seal != Vector2.INF and p.pos.distance_to(sim.boss.seal) > 1.0:
		return sim.boss.seal
	var best := 12.0
	var out := Vector2.INF
	for d in sim.loot.items:
		var far := p.pos.distance_to(d["at"])
		if int(d["kind"]) == Loot.CHEST and not Upgrades.due(p) and chests.size() < 2 and sim.time < 520.0:
			continue                            # better wait until something can evolve
		if far < best and (int(d["kind"]) != Loot.POTION or p.hp < p.max_hp):
			best = far
			out = d["at"]
	return out


## Where the tower and its task want the player.
func _task(sim: RunSim, p: PlayerState, q: Quest) -> Vector2:
	if not q.taken:
		return q.tower if p.pos.distance_to(q.tower) < 32.0 and p.pos.distance_to(q.tower) > 1.0 else Vector2.INF
	match q.kind:
		Quest.HOLD, Quest.SIEGE, Quest.CHAIN:
			return q.points[0] if p.pos.distance_to(q.points[0]) > q.radius * 0.45 else Vector2.INF
		Quest.RACE:
			return q.target()
		Quest.WAVE:
			return p.pos + (p.pos - q.tower).normalized() * 10.0
		Quest.SUPPLY:
			if p.sacks >= Quest.SACKS_CARRIED or (p.sacks > 0 and q.points.is_empty()):
				return q.tower
			return _closest(p.pos, q.points)
		Quest.FAIRIES:
			var left: Array[Vector2] = []
			for m in q.movers:
				if not m["done"]:
					left.append(m["at"])
			return _closest(p.pos, left)
		Quest.ROLL:
			for m in q.movers:
				if not m["done"]:                      # get behind the ball, seen from the goal
					var ball: Vector2 = m["at"]
					var behind := ball + (ball - q.points[0]).normalized() * 1.3
					return behind if p.pos.distance_to(behind) > 0.8 and (p.pos - ball).normalized().dot((ball - q.points[0]).normalized()) < 0.8 else ball
	return Vector2.INF


static func _closest(from: Vector2, list: Array[Vector2]) -> Vector2:
	var best := Vector2.INF
	for at in list:
		if best == Vector2.INF or from.distance_squared_to(at) < from.distance_squared_to(best):
			best = at
	return best


## How bad a second of walking this way would be, given what has been announced on the ground.
func _announced(sim: RunSim, p: PlayerState, dir: Vector2) -> float:
	var bad := 0.0
	for s in sim.strikes:
		if lag > 0.0 and sim.time < float(s.get("born", 0.0)) + lag:
			continue
		var left := maxf(float(s["lands"]) - sim.time, 0.0)
		if Boss.covers(s, p.pos + dir * p.speed * left, 0.8):
			bad += 6.0
	for t: float in [0.15, 0.35, 0.6, 0.9]:
		var me := p.pos + dir * p.speed * t
		for i in sim.shots.count:
			if me.distance_to(sim.shots.pos[i] + sim.shots.vel[i] * t) < 1.2:
				bad += 1.5
	return bad


## The same for what the king leaves lying, turning and running about.
func _hazard(sim: RunSim, p: PlayerState, dir: Vector2) -> float:
	var bad := 0.0
	for t: float in [0.2, 0.5, 0.9]:
		var me := p.pos + dir * p.speed * t
		for q in sim.pools:
			var at: Vector2 = q["at"] + (q["vel"] as Vector2) * t
			if lag > 0.0 and sim.time < float(q.get("born", 0.0)) + lag:
				continue
			var gap := me.distance_to(at) - float(q["radius"]) - 0.7
			if gap < 0.0:
				bad += 2.2 + minf(-gap, 2.0) * 0.6
			elif q["kind"] == &"whirl" and gap < 4.0:
				bad += 0.7
		for b in sim.beams:
			var angle: float = float(b["angle"]) + (float(b["spin"]) * t if sim.time + t > float(b["from"]) else 0.0)
			var way: Vector2 = me - (b["at"] as Vector2)
			var ray := Vector2.from_angle(angle)
			if way.dot(ray) > 0.0 and way.dot(ray) < float(b["length"]) and absf(way.cross(ray)) < float(b["half"]) + 0.9:
				bad += 3.0
		for h in sim.hoops:
			var r: float = float(h["r"]) + float(h["speed"]) * t
			if not int(h["caught"]) & (1 << sim.players.find(p)) and absf(me.distance_to(h["at"]) - r) < 1.0 and not Hazards.through(h, me):
				bad += 2.0
	if (p.pos + dir * p.speed * 0.6).length() > sim.closing - 1.0:
		bad += 5.0
	return bad


## x, z, speed, reach for every living enemy within `radius`.
func _threats(h: Horde, from: Vector2, radius: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var span := int(radius / Horde.CELL) + 1
	var cx := int((from.x + Horde.HALF) / Horde.CELL)
	var cz := int((from.y + Horde.HALF) / Horde.CELL)
	for gz in range(maxi(cz - span, 0), mini(cz + span + 1, Horde.GRID)):
		for gx in range(maxi(cx - span, 0), mini(cx + span + 1, Horde.GRID)):
			var j := h.head[gz * Horde.GRID + gx]
			while j >= 0:
				var t := j / Horde.SEG
				out.append_array([h.px[j], h.pz[j], EnemyTypes.SPEED[t], 0.9 + 0.45 * EnemyTypes.SCALE[t]])
				j = h.next[j]
	return out


func _crowd(h: Horde, at: Vector2) -> float:
	var cx := int((at.x + Horde.HALF) / Horde.CELL)
	var cz := int((at.y + Horde.HALF) / Horde.CELL)
	var total := 0.0
	for gz in range(maxi(cz - 1, 0), mini(cz + 2, Horde.GRID)):
		for gx in range(maxi(cx - 1, 0), mini(cx + 2, Horde.GRID)):
			var j := h.head[gz * Horde.GRID + gx]
			while j >= 0:
				total += EnemyTypes.SCALE[j / Horde.SEG]
				j = h.next[j]
	return total


func choose(sim: RunSim, slot: int) -> void:
	sim.choose(slot, like(sim, slot))


## The card it would take.
func like(sim: RunSim, slot: int) -> int:
	var p := sim.players[slot]
	var offers := p.offers
	var index := rng.randi() % offers.size()
	if skill >= 2.0:
		var best := 99
		for i in offers.size():
			var at := _wish(p, offers[i])
			if at < best:
				best = at
				index = i
	return index


## Smaller = better. Evolutions first, then depth over breadth.
static func _wish(p: PlayerState, id: StringName) -> int:
	var rank := p.rank(id)
	match Arsenal.kind(id):
		Arsenal.Kind.WEAPON:
			if rank == Arsenal.TOP:
				return 0
			return 2 if rank > 0 else (4 if p.weapons.size() < 4 and Upgrades.leaning(p, id) >= 100 else 9)
		Arsenal.Kind.SKILL, Arsenal.Kind.ULT:
			return 1 if rank == Arsenal.TOP else 7
		Arsenal.Kind.PASSIVE:
			for w in p.weapons:
				if rank == 0 and Arsenal.LIST[w]["pair"] == id:
					return 3
			return 10 + LIKES.find(id) if Upgrades.leaning(p, id) >= 100 else 70
	return 10 + LIKES.find(id)
