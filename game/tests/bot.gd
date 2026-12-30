class_name Bot
extends RefCounted
## A simple player for balance runs and unattended screenshots: runs from crowds, fetches crystals.

const LIKES: Array[StringName] = [&"bolt_count", &"bolt_splash", &"bolt_damage", &"bolt_rate", &"armor",
		&"meteor_damage", &"ice_power", &"bolt_pierce",
		&"arrow_count", &"arrow_damage", &"arrow_pierce", &"arrow_rate", &"crit", &"rain_power", &"leap_power",
		&"blade_damage", &"blade_rate", &"lifesteal", &"blade_reach", &"blade_arc", &"rage", &"charge_power", &"regen", &"max_hp"]

var rng := RandomNumberGenerator.new()
var heading := Vector2.RIGHT
## 0 = stands still, 1 = moves well but picks upgrades at random, 2 = also picks well
var skill := 1.0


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
	if skill <= 0.0:
		return c
	if sim.step % 6 == 0:
		_steer(sim, p)
	c.move = heading
	return c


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
	var near := _threats(sim.horde, p.pos, 7.5)
	# A fallen friend is worth a detour, unless one is about to fall oneself.
	var friend := Vector2.ZERO
	if p.hp > p.max_hp * 0.35:
		for other in sim.players:
			if not other.alive and not other.gone:
				var to := other.pos - p.pos
				if to.length() < 30.0:
					friend = to.normalized() * 3.0 if to.length() > Party.REVIVE_RADIUS * 0.6 else -heading * 0.8
	var fear := 1.0
	var lure := Vector2.ZERO
	if p.hero == Hero.WARRIOR and not _weak(p):
		# He has to stand in reach of them: ignore small risks and close the distance.
		fear = 0.22
		var j := sim.horde.nearest(p.pos, 14.0)
		if j >= 0:
			var to := Vector2(sim.horde.px[j], sim.horde.pz[j]) - p.pos
			lure = to.normalized() * 1.6 if to.length() > p.blade_reach * 0.8 else Vector2.ZERO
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
		if sim.boss:
			score -= _boss_danger(sim, p, dir)
		for reach: float in [8.0, 12.0]:
			var at := p.pos + dir * reach
			var edge := RunSim.ARENA - maxf(absf(at.x), absf(at.y))
			if edge < 10.0:
				score -= (10.0 - edge) * 0.25
			score -= _crowd(sim.horde, at) * 0.25 * fear
		if score > best:
			best = score
			pick = dir
	heading = pick


## How bad a second of walking this way would be, given what the boss has announced.
func _boss_danger(sim: RunSim, p: PlayerState, dir: Vector2) -> float:
	var bad := 0.0
	for s in sim.boss.strikes:
		var left := maxf(float(s["lands"]) - sim.time, 0.0)
		if Boss.covers(s, p.pos + dir * p.speed * left, 0.8):
			bad += 6.0
	for t: float in [0.15, 0.35, 0.6, 0.9]:
		var me := p.pos + dir * p.speed * t
		for i in sim.boss.shards:
			if me.distance_to(sim.boss.shard_pos[i] + sim.boss.shard_vel[i] * t) < 1.2:
				bad += 1.5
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
	var offers := sim.players[slot].offers
	var index := rng.randi() % offers.size()
	if skill >= 2.0:
		var best := 99
		for i in offers.size():
			var at := LIKES.find(offers[i])
			if at >= 0 and at < best:
				best = at
				index = i
	return index
