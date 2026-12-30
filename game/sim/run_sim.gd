class_name RunSim
extends RefCounted
## One run of the game: all rules, no nodes, no input, no drawing.
## Advance it with tick(commands), one PlayerCommand per player, 60 times a second.
## Only this class (later: only the co-op host) spawns, damages, drops and levels.

enum Phase { PLAYING, CHOOSING, LOST, WON }

const TICK := 1.0 / 60.0
const ARENA := 50.0                 ## players stay inside this half-size
const SPAWN_NEAR := 21.0
const SPAWN_FAR := 27.0
const TOO_FAR := 36.0
const BOSS_AIM_SAFETY := 3.5
const CAST_RANGE := 26.0          ## covers everything on screen
const METEOR_DELAY := 0.55
const OFFERS := 3

var phase := Phase.PLAYING
var step := 0
var time := 0.0
var players: Array[PlayerState] = []
var horde: Horde
var bolts := Bolts.new()
var gems := Gems.new()
var kills := 0
var xp_bank := 0.0                  ## fractions of XP not yet handed out
var choice_left := 0.0              ## seconds to pick a card, party only
var boss: Boss                      ## null until the horde phase is over
var boss_arrives := INF
var victory_at := INF
var area_dealt := 0.0               ## health removed by meteors and rain this tick
var next_elite := Waves.FIRST_ELITE
var spawn_budget := 0.0
var spawn_rng := RandomNumberGenerator.new()
var offer_rng := RandomNumberGenerator.new()
var fight_rng := RandomNumberGenerator.new()
## Meteors on their way down: at, radius, damage, lands (sim time), by
var meteors: Array[Dictionary] = []
## Arrows raining on a spot: id, at, radius, damage, until, next, by
var rains: Array[Dictionary] = []
var next_rain := 1
# What happened this tick, for the view.
var impacts: Array[Dictionary] = []     ## at, radius
var warnings: Array[Dictionary] = []    ## at, radius
var novas: Array[Dictionary] = []       ## at, radius, seconds
var leaps: Array[Dictionary] = []       ## at, dir, hero: archer leaps and warrior charges
var swings: Array[Dictionary] = []      ## slot, arc, reach, raging
var roars: Array[Dictionary] = []       ## at, radius
var dangers: Array[Dictionary] = []     ## boss strikes that just appeared on the ground
var landed: Array[Dictionary] = []      ## boss strikes that just hit
var news: Array[StringName] = []        ## things to tell the player
var hurt := PackedFloat32Array()        ## damage taken per player slot


func _init(seed_value := 0, heroes: Array[int] = [Hero.MAGE]) -> void:
	spawn_rng.seed = seed_value
	offer_rng.seed = seed_value + 1
	fight_rng.seed = seed_value + 3
	horde = Horde.new(seed_value + 2)
	hurt.resize(heroes.size())
	for i in heroes.size():
		var p := PlayerState.new()
		p.hero = heroes[i]
		Hero.of(p.hero).setup(p)
		p.pos = Vector2(i * 1.5, 0.0)
		p.prev_pos = p.pos
		players.append(p)


func tick(commands: Array[PlayerCommand]) -> void:
	_clear_events()
	for i in players.size():
		players[i].gone = commands[i].gone
		if players[i].gone:
			players[i].alive = false
	if phase == Phase.CHOOSING:
		_take_picks(commands)
		return
	if phase != Phase.PLAYING:
		return
	step += 1
	time += TICK
	for i in players.size():
		if players[i].alive:
			_tick_player(i, commands[i])
		elif not players[i].gone:
			_tick_downed(i)
	if step % 2 == 0:
		_spawn()
		_recycle_stragglers()
		_tick_horde()
	if boss and victory_at == INF:
		boss.tick(self)
	_land_meteors()
	_rain()
	bolts.tick(TICK, horde)
	_collect_deaths()
	_add_xp(gems.tick(TICK, players))
	_check_end()


func choose(slot: int, index: int) -> void:
	var p := players[slot]
	if phase != Phase.CHOOSING or index < 0 or index >= p.offers.size():
		return
	Upgrades.apply(p, p.offers[index])
	p.pending_levels -= 1
	p.picks += 1
	p.offers.clear()
	_offer_levels()


## How many are really playing: the measure for difficulty.
func party() -> int:
	var n := 0
	for p in players:
		n += 0 if p.gone else 1
	return maxi(n, 1)


func _take_picks(commands: Array[PlayerCommand]) -> void:
	for i in players.size():
		if commands[i].pick > 0:
			choose(i, commands[i].pick - 1)
	if players.size() > 1 and phase == Phase.CHOOSING:
		choice_left -= TICK
		if choice_left <= 0.0:
			for i in players.size():
				if not players[i].offers.is_empty():
					choose(i, offer_rng.randi() % players[i].offers.size())
	_offer_levels()


## Friends next to a fallen player lift him up; without help it takes much longer.
func _tick_downed(slot: int) -> void:
	var p := players[slot]
	p.prev_pos = p.pos
	p.moving = false
	var helpers := 0
	var friend := -1
	for i in players.size():
		if players[i].alive:
			friend = i
			if players[i].pos.distance_to(p.pos) < Party.REVIVE_RADIUS:
				helpers += 1
	if friend < 0:
		return
	if helpers > 0:
		p.revive += TICK * helpers / Party.REVIVE_SECONDS
	else:
		p.revive = maxf(p.revive - TICK * 0.25, 0.0)
	p.returns_in -= TICK
	if p.revive >= 1.0:
		_get_up(slot)
	elif p.returns_in <= 0.0:
		p.pos = players[friend].pos
		_get_up(slot)


func _get_up(slot: int) -> void:
	var p := players[slot]
	p.prev_pos = p.pos
	p.alive = true
	p.hp = p.max_hp * Party.RETURN_HEALTH
	p.revive = 0.0
	p.dash_left = 0.0
	p.safe_left = Party.SAFE_SECONDS
	news.append(&"back_up")


func _clear_events() -> void:
	horde.dealt = 0.0
	bolts.dealt = 0.0
	area_dealt = 0.0
	horde.hits.clear()
	horde.deaths.clear()
	horde.attacks.clear()
	bolts.pops.clear()
	impacts.clear()
	warnings.clear()
	novas.clear()
	leaps.clear()
	swings.clear()
	roars.clear()
	dangers.clear()
	landed.clear()
	news.clear()
	hurt.fill(0.0)


func _tick_player(slot: int, c: PlayerCommand) -> void:
	var p := players[slot]
	var hero := Hero.of(p.hero)
	p.prev_pos = p.pos
	p.auto_aim = c.auto_aim
	p.safe_left = maxf(p.safe_left - TICK, 0.0)
	var move := c.move.limit_length(1.0)
	p.moving = move.length_squared() > 0.01
	var velocity := move * p.speed
	if p.dash_left > 0.0:
		p.dash_left -= TICK
		velocity = p.dash_dir * p.dash_speed
	p.pos = (p.pos + velocity * TICK).clampf(-ARENA, ARENA)
	p.heal(p.regen * TICK)
	hero.tick(self, slot, p.pos.distance_to(p.prev_pos))
	p.bolt_wait -= TICK * hero.fire_rate(p)
	p.skill_wait = maxf(p.skill_wait - TICK, 0.0)
	p.ult_wait = maxf(p.ult_wait - TICK, 0.0)
	var to_aim := c.aim - p.pos
	if not c.auto_aim and to_aim.length_squared() > 0.01:
		p.facing = Exact.yaw_of(to_aim)
	elif c.auto_aim and p.moving and p.bolt_wait < p.bolt_interval - 0.25:
		p.facing = Exact.yaw_of(move)
	if p.bolt_wait <= 0.0:
		_shoot(slot, c.auto_aim)
	if c.cast and p.skill_wait <= 0.0:
		p.skill_wait = p.skill_cooldown
		hero.skill(self, slot, c)
	if c.ultimate and p.ult_wait <= 0.0 and p.level >= PlayerState.ULT_LEVEL:
		p.ult_wait = p.ult_cooldown
		hero.ultimate(self, slot, c)


func _shoot(slot: int, auto_aim: bool) -> void:
	var p := players[slot]
	if auto_aim:
		var j := horde.nearest(p.pos, p.aim_range)
		if j < 0:
			p.bolt_wait = 0.0
			return
		j = _prefer_boss(p, j)
		p.facing = Exact.yaw_of(Vector2(horde.px[j], horde.pz[j]) - p.pos)
	p.bolt_wait = p.bolt_interval
	Hero.of(p.hero).shoot(self, slot)


## Auto aim goes for the boss, unless someone is about to reach the player.
func _prefer_boss(p: PlayerState, closest: int) -> int:
	if boss == null or victory_at < INF:
		return closest
	var to_boss := p.pos.distance_to(Vector2(horde.px[Boss.INDEX], horde.pz[Boss.INDEX]))
	var to_closest := p.pos.distance_to(Vector2(horde.px[closest], horde.pz[closest]))
	return Boss.INDEX if to_boss < p.aim_range and to_closest > BOSS_AIM_SAFETY else closest


func _land_meteors() -> void:
	var before := horde.dealt
	for i in range(meteors.size() - 1, -1, -1):
		var m := meteors[i]
		if time >= float(m["lands"]):
			horde.damage_area(m["at"], m["radius"], m["damage"], 12.0, m["by"])
			impacts.append({"at": m["at"], "radius": m["radius"]})
			meteors.remove_at(i)
	area_dealt += horde.dealt - before


func _rain() -> void:
	var before := horde.dealt
	for i in range(rains.size() - 1, -1, -1):
		var r := rains[i]
		if time >= float(r["until"]):
			rains.remove_at(i)
		elif time >= float(r["next"]):
			r["next"] = float(r["next"]) + ArcherHero.RAIN_EVERY
			horde.slow_area(r["at"], r["radius"], 0.4)
			horde.damage_area(r["at"], r["radius"], r["damage"], 0.0, r["by"])
	area_dealt += horde.dealt - before


func _spawn() -> void:
	if victory_at < INF:
		return
	if time >= Waves.RUN_SECONDS and boss == null:
		_bring_boss()
		return
	var want := Waves.target_alive(time, party()) if boss == null else int(Party.pick(Party.BOSS_HELPERS, party()))
	var missing := want - horde.alive
	spawn_budget = minf(spawn_budget + Waves.spawns_per_second(time, party()) * TICK * 2.0, 12.0)
	var tough := Party.pick(Party.HEALTH, party())
	for i in mini(missing, int(spawn_budget)):
		spawn_budget -= 1.0
		var t := Waves.pick_type(_wave_time(), spawn_rng.randf())
		horde.spawn(t, _spawn_point(), EnemyTypes.HP[t] * Waves.hp_scale(_wave_time()) * tough)
	if time >= next_elite and boss == null:
		next_elite += Waves.ELITE_EVERY
		horde.spawn(EnemyTypes.ELITE, _spawn_point(), EnemyTypes.HP[EnemyTypes.ELITE] * Waves.hp_scale(time) * Party.pick(Party.BOSS_HEALTH, party()))


## The horde stops growing stronger once the boss is here.
func _wave_time() -> float:
	return minf(time, Waves.RUN_SECONDS)


## The horde falls apart, a few quiet seconds pass, then the king drops in.
func _bring_boss() -> void:
	if boss_arrives == INF:
		boss_arrives = time + Waves.BOSS_ARRIVES_AFTER
		horde.scatter()
		news.append(&"boss_coming")
	elif time >= boss_arrives:
		var target := nearest_player(Vector2.ZERO)
		var at := target + (-target).normalized() * 11.0 if target.length() > 1.0 else target + Vector2(0, -11)
		boss = Boss.new(spawn_rng.randi(), time, party())
		horde.spawn(EnemyTypes.BOSS, at, boss.max_hp)
		news.append(&"boss_here")


## Nobody should see enemies pop up, wherever the friends are.
func _out_of_sight(at: Vector2) -> bool:
	for p in players:
		if p.alive and p.pos.distance_to(at) < SPAWN_NEAR * 0.85:
			return false
	return true


func nearest_player(from: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_d := INF
	for p in players:
		if p.alive and p.pos.distance_squared_to(from) < best_d:
			best_d = p.pos.distance_squared_to(from)
			best = p.pos
	return best


## Just outside the camera around a random living player, but inside the arena.
func _spawn_point() -> Vector2:
	var living := players.filter(func(p: PlayerState) -> bool: return p.alive)
	var centre: Vector2 = living[spawn_rng.randi() % living.size()].pos if living else Vector2.ZERO
	var at := centre
	for attempt in 24:
		var a := spawn_rng.randf() * TAU
		at = centre + Exact.from_angle(a) * spawn_rng.randf_range(SPAWN_NEAR, SPAWN_FAR)
		if absf(at.x) < Horde.LIMIT and absf(at.y) < Horde.LIMIT and _out_of_sight(at):
			break
	return at


## Enemies left far behind come back in front, so running in a line is not safe.
func _recycle_stragglers() -> void:
	for t in EnemyTypes.BOSS:
		for i in range(t * Horde.SEG + (step / 2) % 30, t * Horde.SEG + horde.count[t], 30):
			if horde.state[i] != Horde.ALIVE:
				continue
			var at := Vector2(horde.px[i], horde.pz[i])
			if players.all(func(p: PlayerState) -> bool: return not p.alive or p.pos.distance_to(at) > TOO_FAR):
				horde.place(i, _spawn_point())


func _tick_horde() -> void:
	var targets := PackedVector2Array()
	var slots := PackedInt32Array()
	for i in players.size():
		if players[i].alive:
			targets.append(players[i].pos)
			slots.append(i)
	horde.haste = Waves.haste(_wave_time())
	horde.tick(TICK * 2.0, targets, slots)
	for i in range(0, horde.attacks.size(), 2):
		hurt_player(horde.attacks[i], EnemyTypes.DAMAGE[horde.attacks[i + 1]] * Waves.damage_scale(_wave_time()) * Party.pick(Party.DAMAGE, party()))


## The only place players lose health.
func hurt_player(slot: int, amount: float) -> void:
	var p := players[slot]
	if not p.alive or victory_at < INF or p.dash_left > 0.0 or p.safe_left > 0.0:
		return
	var taken := maxf(amount - p.armor, amount * 0.25)
	if p.guard_left > 0.0:
		taken *= 1.0 - WarriorHero.GUARD_SHARE
	p.hp -= taken
	hurt[slot] += taken
	if p.hp <= 0.0:
		p.hp = 0.0
		p.alive = false
		p.downs += 1
		p.revive = 0.0
		p.returns_in = minf(Party.RETURN_FIRST + Party.RETURN_STEP * (p.downs - 1), Party.RETURN_MAX)
		if players.size() > 1:
			news.append(&"friend_down")


func _collect_deaths() -> void:
	var d := horde.deaths
	for i in range(0, d.size(), 4):
		kills += 1
		players[int(d[i + 3])].kills += 1
		if int(d[i + 2]) == EnemyTypes.BOSS:
			victory_at = time + Horde.BOSS_DEATH_TIME
			horde.scatter()
			boss.shards = 0
			boss.strikes.clear()
			news.append(&"boss_dead")
			continue
		gems.drop(Vector2(d[i], d[i + 1]), EnemyTypes.XP[int(d[i + 2])])


## XP is shared: every player gets the full amount.
func _add_xp(amount: int) -> void:
	if amount == 0 or victory_at < INF:
		return
	xp_bank += amount / Party.pick(Party.XP_SHARE, party())
	amount = int(xp_bank)
	xp_bank -= amount
	for p in players:
		p.xp += amount
		while p.xp >= p.xp_needed():
			p.xp -= p.xp_needed()
			p.level += 1
			p.pending_levels += 1
			if p.level == PlayerState.ULT_LEVEL:
				news.append(&"ult_unlocked")
			if p.alive:
				p.heal(PlayerState.LEVEL_HEAL)
	_offer_levels()


## Everyone waits while anybody still has a level-up to pick.
func _offer_levels() -> void:
	var waiting := false
	for p in players:
		if p.pending_levels > 0 and not p.gone:
			waiting = true
			if p.offers.is_empty():
				p.offers = Upgrades.roll_offers(p, offer_rng, OFFERS)
	if waiting and phase == Phase.PLAYING:
		choice_left = Party.CHOICE_SECONDS
	if phase == Phase.PLAYING or phase == Phase.CHOOSING:
		phase = Phase.CHOOSING if waiting else Phase.PLAYING


func _check_end() -> void:
	if players.all(func(p: PlayerState) -> bool: return not p.alive):
		phase = Phase.LOST
	elif time >= victory_at:
		phase = Phase.WON
