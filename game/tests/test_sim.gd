extends SceneTree
## Rule checks without a window: godot --headless --path . --script res://tests/test_sim.gd

var failed := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL  ", what)


func idle(n := 1) -> Array[PlayerCommand]:
	var out: Array[PlayerCommand] = []
	for i in n:
		out.append(PlayerCommand.new())
	return out


func quiet_sim(players := 1) -> RunSim:
	var heroes: Array[int] = []
	for i in players:
		heroes.append(Hero.MAGE)
	var s := RunSim.new(7, heroes)
	hush(s)
	return s


## A creature's blow that arrives with exactly this strength.
func struck(amount: float) -> float:
	return amount / Difficulty.BLOWS


## Takes back what the class is good and bad at (Traits), so that a blow of 50 hurts for 50.
func level_out(s: RunSim, slot: int) -> void:
	var p := s.players[slot]
	var add: Dictionary = Traits.LIST[p.hero]["add"]
	for field: String in add:
		p.set(field, p.get(field) - add[field])
		if absf(float(p.get(field)) - 1.0) < 0.0001:
			p.set(field, 1.0)
	Sockets.forge(s, slot)


## Nothing on the map but what the test puts there.
func hush(s: RunSim, rocks := false) -> void:
	for slot in s.players.size():
		level_out(s, slot)
	s.tides = false
	s.next_elite = INF
	s.next_quest = Waves.TOWERS.size()
	s.next_formation = Waves.FORMATIONS.size()
	s.loot.items.clear()
	s.loot.next_crate = INF
	s.structure.next_powder = INF
	s.structure.ready_at.fill(INF)
	s.guide = Vector2(56, 56)           # the commander stays out of it
	s.guide_was = s.guide
	s.guide_goal = s.guide
	s.guide_next = INF
	if rocks:
		return
	s.horde.terrain = Terrain.new(s.map, [])
	s.horde.terrain.rocks.clear()
	s.horde.terrain.cells.fill(-1)


## All tests, or every n-th of them: -- part=2/4 runs the second quarter, so four programs can share the work.
## -- only=maps runs those with that word in their name.
func _initialize() -> void:
	var part := 1
	var of := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = int(a.trim_prefix("part=").get_slice("/", 0))
			of = int(a.get_slice("/", 1))
	var n := 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	for m in get_script().get_script_method_list():
		if str(m["name"]).begins_with("test_"):
			if (n % of == part - 1) if only.is_empty() else str(m["name"]).contains(only):
				call(m["name"])
			n += 1
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


## Takes the save of a test away with everything beside it: the folder belongs to whoever plays here.
func sweep_save() -> void:
	for file: String in [Progress.path, Progress.past_path(), Progress.stones_path()]:
		for end: String in ["", ".bak"]:
			if Progress.path.contains("test_") and FileAccess.file_exists(file + end):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(file + end))


func test_movement() -> void:
	var s := quiet_sim()
	var c := idle()
	c[0].move = Vector2(5, 0)
	for i in 60:
		s.tick(c)
	check(absf(s.players[0].pos.x - s.players[0].speed) < 0.05, "one second of running covers `speed` metres, over-long input is capped")
	for i in 60 * 20:
		s.players[0].hp = 100.0
		s.tick(c)
		if s.phase == RunSim.Phase.CHOOSING:
			s.choose(0, 0)
	check(s.players[0].pos.x > 30.0 and absf(s.horde.terrain.edge(s.players[0].pos) + PlayerState.RADIUS) < 0.1, "the edge of the map stops the player")


func test_bolt_and_aim() -> void:
	var s := quiet_sim()
	var i := s.horde.spawn(EnemyTypes.GRUNT, Vector2(0, -8), 1.0)
	s.horde._build_grid()
	var c := idle()
	c[0].auto_aim = false
	c[0].aim = Vector2(0, 8)
	for k in 20:
		s.tick(c)
	check(s.horde.state[i] == Horde.ALIVE, "manual aim away from the enemy misses it")
	c[0].aim = Vector2(0, -8)
	for k in 60:
		s.tick(c)
	check(s.players[0].kills >= 1, "manual aim at the enemy kills it")
	s = quiet_sim()
	s.horde.spawn(EnemyTypes.GRUNT, Vector2(9, 3), 1.0)
	for k in 60:
		s.tick(idle())
	check(s.players[0].kills >= 1, "auto aim finds the enemy by itself")


func test_meteor() -> void:
	var s := quiet_sim()
	var c := idle()
	c[0].auto_aim = false
	c[0].cast = true
	c[0].aim = Vector2(10, 0)
	s.tick(c)
	check(s.meteors.size() == 1 and s.warnings.size() == 1, "casting starts a meteor and warns about it")
	var near := s.horde.spawn(EnemyTypes.BRUTE, Vector2(10, 1), 500.0)
	var far := s.horde.spawn(EnemyTypes.BRUTE, Vector2(10, 12), 500.0)
	var landed := false
	for k in 40:
		s.tick(c)
		landed = landed or s.impacts.size() == 1
	check(landed, "the meteor lands")
	check(s.horde.hp[near] < 500.0 and s.horde.hp[far] == 500.0, "it hurts what is inside the circle only")
	check(s.meteors.is_empty(), "holding the key does not cast again during the cooldown")
	s = quiet_sim()
	s.horde.spawn(EnemyTypes.GRUNT, Vector2(-3, 0), 1e6)
	s.horde._build_grid()
	c[0].auto_aim = true
	c[0].aim = Vector2(8, 6)
	s.tick(c)
	check(s.meteors[0]["at"].distance_to(Vector2(8, 6)) < 0.01, "with auto aim on, the meteor still goes to the cursor")


func test_pierce_and_splash() -> void:
	var s := quiet_sim()
	s.players[0].bolt_pierce = 1
	var ids: Array[int] = []
	for z: float in [4.0, 6.0, 8.0]:
		ids.append(s.horde.spawn(EnemyTypes.GRUNT, Vector2(0, z), 1000.0))
	s.horde._build_grid()
	s.bolts.fire(Vector2.ZERO, 0.0, s.players[0], 0)
	for k in 40:
		s.bolts.tick(RunSim.TICK, s.horde)
	var damaged := ids.filter(func(i: int) -> bool: return s.horde.hp[i] < 1000.0)
	check(damaged.size() == 2, "pierce 1 hits exactly two enemies in a row")
	check(absf(s.horde.hp[ids[0]] - (1000.0 - s.players[0].bolt_damage)) < 0.01, "a piercing bolt hits each enemy once")
	s = quiet_sim()
	s.players[0].bolt_splash = 2.0
	var a := s.horde.spawn(EnemyTypes.GRUNT, Vector2(0, 4), 1000.0)
	var b := s.horde.spawn(EnemyTypes.GRUNT, Vector2(1.5, 4), 1000.0)
	s.horde._build_grid()
	s.bolts.fire(Vector2.ZERO, 0.0, s.players[0], 0)
	for k in 40:
		s.bolts.tick(RunSim.TICK, s.horde)
	check(s.horde.hp[b] < 1000.0 and s.horde.hp[a] < s.horde.hp[b], "splash reaches the neighbour for less damage")


func test_attack_can_be_dodged() -> void:
	var s := quiet_sim()
	s.players[0].bolt_damage = 0.0
	s.players[0].regen = 0.0
	s.horde.spawn(EnemyTypes.BRUTE, Vector2(1.2, 0), 1e6)
	for k in 12:
		s.tick(idle())
	check(s.players[0].hp == 100.0, "no damage during the wind-up")
	for k in 30:
		s.tick(idle())
	check(s.players[0].hp < 100.0, "standing still gets you hit")


func test_xp_and_choice() -> void:
	var s := quiet_sim()
	var need := s.players[0].xp_needed()
	s.gems.drop(Vector2(0.5, 0), need)
	for k in 30:
		s.tick(idle())
	check(s.players[0].level == 2 and s.phase == RunSim.Phase.CHOOSING, "enough XP levels up and pauses for a choice")
	check(s.players[0].offers.size() == RunSim.OFFERS, "three upgrades are offered")
	var o := s.players[0].offers
	check(o[0] != o[1] and o[1] != o[2] and o[0] != o[2], "the three are different")
	var t := s.time
	s.tick(idle())
	check(s.time == t, "time stands still while choosing")
	s.choose(0, 9)
	check(s.phase == RunSim.Phase.CHOOSING, "an invalid pick is ignored")
	var id := o[1]
	var before := s.players[0].rank(id)
	s.choose(0, 1)
	check(s.phase == RunSim.Phase.PLAYING and s.players[0].rank(id) == before + 1, "a pick applies the upgrade and resumes")
	s._add_xp(200)
	var picks := 0
	while s.phase == RunSim.Phase.CHOOSING:
		s.choose(0, 0)
		picks += 1
	check(picks == s.players[0].level - 2, "several levels at once give several picks")


func test_all_upgrades() -> void:
	for hero in Hero.COUNT:
		upgrades_for(hero)


func fresh_player(hero: int) -> PlayerState:
	var p := PlayerState.new()
	p.hero = hero
	Hero.of(hero).setup(p)
	Upgrades.starter(p)
	return p


func upgrades_for(hero: int) -> void:
	var p := fresh_player(hero)
	var rng := RandomNumberGenerator.new()
	var early := {}
	for k in 200:
		for id in Upgrades.roll_offers(p, rng, 3):
			early[id] = true
	check(not early.has(Arsenal.HERO_ULT[hero]) and early.has(Arsenal.HERO_WEAPON[hero]), "%s waits until the ultimate is unlocked" % Arsenal.HERO_ULT[hero])
	p.level = PlayerState.ULT_LEVEL
	var picks := 0
	while picks < 200:
		var offers := Upgrades.roll_offers(p, rng, 3, Upgrades.due(p))      # a chest whenever one is worth it
		if offers[0] == &"heal":
			break
		Upgrades.apply(p, offers[0])
		picks += 1
	check(p.weapons.size() == Arsenal.WEAPON_SLOTS and p.passives.size() == Arsenal.PASSIVE_SLOTS, "all slots fill up and no more")
	var fine := true
	for id: StringName in p.ranks:
		fine = fine and p.rank(id) <= Arsenal.top(id) and int(Arsenal.LIST[id].get("hero", hero)) == hero
		if id in p.weapons and p.rank(id) < Arsenal.EVOLVED:
			fine = fine and p.rank(Arsenal.LIST[id]["pair"]) == 0
	check(fine and picks > 50, "ranks stop at their maximum, and only a weapon without its passive stays unevolved (%d picks)" % picks)


func test_two_players() -> void:
	var s := quiet_sim(2)
	s.players[1].pos = Vector2(30, 0)
	var i := s.horde.spawn(EnemyTypes.GRUNT, Vector2(24, 0), 1e6)
	for k in 30:
		s.players[0].bolt_wait = 1.0
		s.players[1].bolt_wait = 1.0
		s.tick(idle(2))
	check(s.horde.px[i] > 24.5, "enemies chase the nearest player")
	s._add_xp(ceili(s.players[0].xp_needed() * Party.pick(Party.XP_SHARE, 2)))
	check(s.players[0].level == 2 and s.players[1].level == 2, "XP is shared")
	s.choose(0, 0)
	check(s.phase == RunSim.Phase.CHOOSING, "the game waits for the second player's pick")
	s.choose(1, 0)
	check(s.phase == RunSim.Phase.PLAYING, "and goes on when both have picked")
	s.hurt_player(0, 1e6)
	s.tick(idle(2))
	check(s.phase == RunSim.Phase.PLAYING, "one death does not end a two-player run")
	s.hurt_player(1, 1e6)
	s.tick(idle(2))
	check(s.phase == RunSim.Phase.LOST, "losing everyone does")


## Friends once levelled at different moments, and everyone had to watch every single choice.
func test_party_levels_together() -> void:
	var s := quiet_sim(3)
	s.players[1].wisdom = 1.6
	s.players[2].wisdom = 1.15
	var fine := true
	var stops := 0
	for k in 400:
		s._add_xp(1 + k % 23)
		if s.phase == RunSim.Phase.CHOOSING:
			stops += 1
			fine = fine and s.together() and s.players.all(func(p: PlayerState) -> bool: return not p.offers.is_empty())
			for slot in 3:
				while not s.players[slot].offers.is_empty():
					s.choose(slot, 0)
	check(fine and stops > 10, "whoever learns faster, all level at the same moment (%d times)" % stops)
	s = quiet_sim(2)
	s.players[1].wisdom = 1.5
	s.players[0].level = 30
	s.players[1].level = 30
	s._add_xp(int(200 * Party.pick(Party.XP_SHARE, 2)))
	check(absi(s.players[0].xp - 250) <= 1 and s.players[0].xp == s.players[1].xp, "what one learns faster is split (%d)" % s.players[0].xp)
	# Someone leaves in the middle of a choice, misses a lot and comes back.
	s = quiet_sim(3)
	s._add_xp(ceili(s.players[0].xp_needed() * Party.pick(Party.XP_SHARE, 3)))
	s.choose(0, 0)
	s.choose(1, 0)
	var c := idle(3)
	c[2].gone = true
	s.tick(c)
	check(s.phase == RunSim.Phase.PLAYING and s.players[2].picks == 1, "nobody waits for someone who left")
	for k in 6:
		s._add_xp(60)
		s.loot._take(s, 0, Loot.SOUL, Vector2.ZERO)
		for slot in 2:
			while not s.players[slot].offers.is_empty():
				s.choose(slot, 0)
	check(s.players[2].level == s.players[0].level and s.players[2].level > 8, "he keeps the level of the others while away")
	for k in 60:
		s.tick(idle(3))
	check(s.phase == RunSim.Phase.PLAYING and s.together(), "and coming back stops nobody")
	var rng := RandomNumberGenerator.new()
	var seen := [false, false]
	for k in 300:
		seen[0] = seen[0] or &"sage" in Upgrades.roll_runes(s.players[0], rng, 3)
		seen[1] = seen[1] or &"sage" in Upgrades.roll_runes(s.players[0], rng, 3, true)
	check(seen[0] and not seen[1], "the power with two more picks is for lonely heroes only")


## The same in a real run, with chests, quests and a friend who bought everything at the blacksmith.
func test_party_never_waits_for_one() -> void:
	var tops := Perks.LIST.map(func(perk: Dictionary) -> int: return mini(perk["top"], 10))
	var s := RunSim.new(5, [Hero.WARRIOR, Hero.MAGE, Hero.PRIEST], [Perks.pack(tops, Array(Perks.LOCKS)), Perks.pack([], []), Perks.pack([], Array(Perks.LOCKS))])
	var bots := [Bot.new(5), Bot.new(6), Bot.new(7)]
	s.players[2].wisdom += 0.4
	var stops := 0
	var alone := 0
	while s.time < 200.0 and s.phase == RunSim.Phase.PLAYING:
		var c: Array[PlayerCommand] = []
		for slot in 3:
			s.players[slot].hp = s.players[slot].max_hp
			c.append(bots[slot].decide(s, slot) if s.players[slot].alive else PlayerCommand.new())
		s.tick(c)
		if s.phase == RunSim.Phase.CHOOSING:
			stops += 1
			alone += int(not s.together())
		while s.phase == RunSim.Phase.CHOOSING:
			for slot in 3:
				if not s.players[slot].offers.is_empty():
					bots[slot].choose(s, slot)
	check(stops > 15 and alone == 0, "in %d stops for cards nobody ever had to watch (%d)" % [stops, alone])


func test_ice_age() -> void:
	var s := quiet_sim()
	var c := idle()
	c[0].ultimate = true
	s.players[0].bolt_damage = 0.0
	s.tick(c)
	check(s.novas.is_empty(), "the ultimate is locked before level %d" % PlayerState.ULT_LEVEL)
	s.players[0].level = PlayerState.ULT_LEVEL
	var near := s.horde.spawn(EnemyTypes.BRUTE, Vector2(5, 0), 5000.0)
	var far := s.horde.spawn(EnemyTypes.BRUTE, Vector2(20, 0), 5000.0)
	s.horde._build_grid()
	s.tick(c)
	check(s.novas.size() == 1 and s.players[0].ult_wait > 40.0, "it fires once unlocked and starts its cooldown")
	check(s.horde.hp[near] < 5000.0 and s.horde.hp[far] == 5000.0, "it hurts enemies in range only")
	var at := s.horde.px[near]
	c[0].ultimate = false
	for k in 120:
		s.tick(c)
	check(s.horde.px[near] == at and s.horde.px[far] < 19.0, "frozen enemies stand still, the others keep coming")
	for k in 120:
		s.tick(c)
	check(s.horde.px[near] < at - 1.0, "they thaw")
	s = quiet_sim()
	s.players[0].bolt_damage = 0.0
	s.players[0].regen = 0.0
	s.players[0].level = PlayerState.ULT_LEVEL
	s.players[0].ice_damage = 0.0
	for k in 6:
		s.horde.spawn(EnemyTypes.GRUNT, Vector2.from_angle(k) * 1.1, 1e6)
	c[0].ultimate = true
	s.tick(c)
	for k in 170:
		s.tick(idle())
	check(s.players[0].hp == 100.0, "frozen enemies cannot hit")


func test_passive() -> void:
	var shots: Array[int] = []
	for casting: bool in [false, true]:
		var s := quiet_sim()
		var c := idle()
		c[0].auto_aim = false
		c[0].aim = Vector2(30, 0)
		var fired := 0
		for k in 150:                       # 2.5 s, inside one stretch of the passive
			c[0].cast = casting and k == 0
			var had := s.bolts.count
			s.tick(c)
			fired += maxi(s.bolts.count - had, 0)
		shots.append(fired)
	check(shots[1] > shots[0], "casting speeds up the missiles (%d instead of %d)" % [shots[1], shots[0]])
	var s := quiet_sim()
	var c := idle()
	c[0].auto_aim = false
	c[0].aim = Vector2(30, 0)
	s.tick(c)
	var plain := s.bolts.buffer[14]
	c[0].cast = true
	for k in 30:
		s.tick(c)
	check(s.bolts.count == 2 and plain == 0.0 and s.bolts.buffer[16 + 14] == 1.0, "only missiles fired meanwhile are marked")
	c[0].cast = false
	for k in int(MageHero.FLOW_SECONDS * 60.0) + 2:
		s.tick(c)
	check(s.players[0].flow == 0.0, "it runs out")
	s.players[0].level = PlayerState.ULT_LEVEL
	c[0].ultimate = true
	s.tick(c)
	check(s.players[0].flow > 0.0, "the ultimate triggers it too")


func archer_sim() -> RunSim:
	var s := RunSim.new(7, [Hero.ARCHER])
	hush(s)
	s.players[0].crit = 0.0
	return s


func test_archer_bow_and_passive() -> void:
	var s := archer_sim()
	var p := s.players[0]
	var ids: Array[int] = []
	for z: float in [5.0, 8.0, 11.0]:
		ids.append(s.horde.spawn(EnemyTypes.GRUNT, Vector2(0, z), 1e5))
	s.horde._build_grid()
	Hero.of(Hero.ARCHER).shoot(s, 0)
	for k in 50:
		s.bolts.tick(RunSim.TICK, s.horde)
	check(ids.filter(func(i: int) -> bool: return s.horde.hp[i] < 1e5).size() == 2, "a normal arrow goes through one enemy and stops in the second")
	p.stride = p.stride_needed
	check(Hero.of(Hero.ARCHER).passive_on(p), "enough running readies the giant arrow")
	var before := s.horde.hp[ids[2]]
	Hero.of(Hero.ARCHER).shoot(s, 0)
	check(p.stride == 0.0 and s.bolts.buffer[14] == 1.0 and s.bolts.buffer[15] == 1.0, "the shot uses it up and is drawn as a giant arrow")
	for k in 50:
		s.bolts.tick(RunSim.TICK, s.horde)
	check(absf(before - s.horde.hp[ids[2]] - p.bolt_damage * Bolts.POWER_DAMAGE) < 0.1, "it pierces everyone for three times the damage")
	s = archer_sim()
	p = s.players[0]
	p.bolt_wait = 1e6
	var c := idle()
	for k in 60:
		s.tick(c)
	check(p.stride == 0.0, "standing still builds nothing")
	c[0].move = Vector2.RIGHT
	for k in 60:
		s.tick(c)
	check(absf(p.stride - p.speed) < 0.1, "running builds it by the metre")
	p.crit = 1.0
	p.stride = 0.0
	Hero.of(Hero.ARCHER).shoot(s, 0)
	check(s.bolts.amount[0] == p.bolt_damage * p.crit_power, "critical arrows hit twice as hard")


func test_archer_leap() -> void:
	var s := archer_sim()
	var p := s.players[0]
	p.regen = 0.0
	p.bolt_wait = 1e6
	var c := idle()
	c[0].cast = true
	c[0].aim = Vector2(10, 0)
	s.tick(c)
	check(s.bolts.count == p.leap_arrows and s.leaps.size() == 1, "E looses a fan of arrows")
	check(s.bolts.vel[p.leap_arrows / 2].normalized().dot(Vector2.RIGHT) > 0.99, "at the cursor, also with auto aim on")
	s.hurt_player(0, 50.0)
	check(p.hp == p.max_hp, "nothing hurts him during the leap")
	for k in 20:
		s.tick(c)
	check(p.pos.x < -4.0 and p.pos.x > -8.0, "standing still, he leaps away from the cursor (%.1f m)" % p.pos.x)
	s.hurt_player(0, 50.0)
	check(p.hp < p.max_hp, "afterwards he can be hurt again")
	s = archer_sim()
	c[0].move = Vector2(0, -1)
	for k in 14:
		s.tick(c)
	check(s.players[0].pos.y < -4.0 and absf(s.players[0].pos.x) < 0.1, "running, he leaps the way he runs")
	s = archer_sim()
	s.players[0].pos = s.horde.terrain.keep(Vector2(60, 0), 1.0)
	c[0].move = Vector2.RIGHT
	for k in 60:
		s.tick(c)
	check(s.horde.terrain.edge(s.players[0].pos) < 0.0, "whoever leaps over the wall is soon back")


func test_archer_rain() -> void:
	var s := archer_sim()
	var p := s.players[0]
	p.bolt_wait = 1e6
	p.level = PlayerState.ULT_LEVEL
	var inside := s.horde.spawn(EnemyTypes.BRUTE, Vector2(15, 0), 1e5)
	var outside := s.horde.spawn(EnemyTypes.BRUTE, Vector2(-15, 0), 1e5)
	var c := idle()
	c[0].ultimate = true
	c[0].aim = Vector2(14, 0)
	s.tick(c)
	check(s.rains.size() == 1, "R starts the rain at the cursor")
	c[0].ultimate = false
	for k in 60:
		p.bolt_wait = 1e6
		s.tick(c)
	check(s.horde.hp[inside] < 1e5 - p.rain_damage * 2.0 and s.horde.hp[outside] == 1e5, "it hits again and again, inside the circle only")
	check(15.0 - s.horde.px[inside] < (s.horde.px[outside] + 15.0) * 0.75, "and slows whoever is in it")
	for k in 60 * 4:
		s.tick(c)
	check(s.rains.is_empty(), "it ends")


func warrior_sim() -> RunSim:
	var s := RunSim.new(7, [Hero.WARRIOR])
	hush(s)
	s.players[0].regen = 0.0
	s.players[0].bolt_wait = 1e6
	return s


func test_warrior_swing_and_rage() -> void:
	var s := warrior_sim()
	var p := s.players[0]
	p.facing = 0.0
	var front := s.horde.spawn(EnemyTypes.GRUNT, Vector2(0.5, 2.8), 1e6)
	var side := s.horde.spawn(EnemyTypes.GRUNT, Vector2(2.4, 1.2), 1e6)
	var back := s.horde.spawn(EnemyTypes.GRUNT, Vector2(0, -2.8), 1e6)
	var far := s.horde.spawn(EnemyTypes.GRUNT, Vector2(0, 6), 1e6)
	s.horde._build_grid()
	var hero := Hero.of(Hero.WARRIOR)
	hero.shoot(s, 0)
	check(s.horde.hp[front] < 1e6 and s.horde.hp[side] < 1e6, "one swing hits everyone in front")
	check(s.horde.hp[back] == 1e6 and s.horde.hp[far] == 1e6, "but nobody behind him or out of reach")
	check(p.rage == 2.0 and s.swings.size() == 1, "each enemy hit builds rage")
	p.rage = p.rage_needed - 1.0
	hero.shoot(s, 0)
	check(hero.passive_on(p) and p.rage == 0.0, "a full bar starts the rage")
	p.hp = 50.0
	hero.shoot(s, 0)
	check(s.horde.hp[back] < 1e6 and absf(p.hp - 50.0 - 3.0 * WarriorHero.RAGE_HEAL) < 0.01, "raging swings go all the way round and heal")
	p.max_hp = 1e6
	p.hp = 1e6
	for k in int(p.rage_seconds * 60.0) + 2:
		p.bolt_wait = 1e6
		s.tick(idle())
	check(not hero.passive_on(p), "the rage ends")


func test_warrior_against_giants() -> void:
	var s := warrior_sim()
	s.players[0].facing = 0.0
	var small := s.horde.spawn(EnemyTypes.BRUTE, Vector2(0.8, 2.5), 1e6)
	var big := s.horde.spawn(EnemyTypes.ELITE, Vector2(-0.8, 2.5), 1e6)
	s.horde._build_grid()
	Hero.of(Hero.WARRIOR).shoot(s, 0)
	check(absf((1e6 - s.horde.hp[big]) - (1e6 - s.horde.hp[small]) * WarriorHero.GIANT_SLAYER) < 0.5, "his sword bites deeper into elites and the boss")


func test_warrior_charge() -> void:
	var s := warrior_sim()
	var p := s.players[0]
	var on_path := s.horde.spawn(EnemyTypes.GRUNT, Vector2(5, 0.4), 1e6)
	var off_path := s.horde.spawn(EnemyTypes.GRUNT, Vector2(5, 6), 1e6)
	var c := idle()
	c[0].cast = true
	c[0].aim = Vector2(20, 0)
	s.tick(c)
	s.hurt_player(0, 50.0)
	check(p.hp == p.max_hp, "nothing hurts him while charging")
	for k in 30:
		s.tick(c)
	check(p.pos.x > 7.0 and p.pos.x < 10.0, "he charges at the cursor (%.1f m)" % p.pos.x)
	check(absf(1e6 - s.horde.hp[on_path] - p.charge_damage) < 0.1 and s.horde.hp[off_path] == 1e6, "everyone on the way is hit exactly once")
	check(s.horde.pz[on_path] > 1.5, "and thrown aside")


func test_warrior_challenge() -> void:
	var s := warrior_sim()
	var p := s.players[0]
	p.level = PlayerState.ULT_LEVEL
	p.armor = 0.0
	p.max_hp = 1e6
	p.hp = 1e6
	var near := s.horde.spawn(EnemyTypes.GRUNT, Vector2(8, 0), 1e6)
	var far := s.horde.spawn(EnemyTypes.GRUNT, Vector2(-16, 0), 1e6)
	s.horde._build_grid()
	var c := idle()
	c[0].ultimate = true
	s.tick(c)
	for k in 24:
		s.tick(idle())
	check(s.horde.px[near] < 3.2 and s.horde.px[far] < -13.0, "the challenge drags in those nearby only (%.1f m)" % s.horde.px[near])
	var before := p.hp
	s.hurt_player(0, 100.0)
	check(absf(before - p.hp - 100.0 * Difficulty.BLOWS * (1.0 - WarriorHero.GUARD_SHARE)) < 0.1, "he ignores most damage afterwards")
	p.guard_left = 0.0
	before = p.hp
	s.hurt_player(0, 100.0)
	check(absf(before - p.hp - 100.0 * Difficulty.BLOWS) < 0.1, "until it wears off")


## Why one wants him in a party: a shield that grows with what he carries, and a challenge that frees his friends.
func test_warrior_tank() -> void:
	var s := RunSim.new(7, [Hero.WARRIOR, Hero.MAGE, Hero.ARCHER])
	hush(s)
	var p := s.players[0]
	var c := idle(3)
	c[0].cast = true
	c[0].aim = Vector2(8, 0)
	s.tick(c)
	var plain := p.shield
	check(absf(plain - p.max_hp * 0.14 - p.armor * WarriorHero.SHIELD_ARMOR) < 0.01 and plain > 15.0, "the charge raises a shield (%.1f)" % plain)
	p.dash_left = 0.0
	var before := p.hp
	s.hurt_player(0, 10.0)
	check(p.hp == before and p.shield < plain and p.warded[&"charge"] > 0.0, "it takes the blow, and the table knows")
	for k in 60 * 6:
		s.tick(idle(3))
	check(p.shield == 0.0, "after some seconds it is gone")
	for k in 5:
		Upgrades.apply(p, &"max_hp")
		Upgrades.apply(p, &"armor")
	p.skill_wait = 0.0
	s.tick(c)
	check(p.shield > plain * 2.5, "a warrior with health and armour gets far more of it (%.1f)" % p.shield)
	s = RunSim.new(7, [Hero.MAGE, Hero.WARRIOR, Hero.ARCHER])
	hush(s)
	p = s.players[1]
	s.players[0].pos = Vector2(0, 0)
	p.pos = Vector2(9, 0)
	s.players[2].pos = Vector2(-30, 0)
	for one in s.players:
		one.bolt_wait = 1e6
		one.max_hp = 1e6
		one.hp = 1e6
	var near := s.horde.spawn(EnemyTypes.GRUNT, Vector2(-1.0, 0), 1e9)
	var far := s.horde.spawn(EnemyTypes.GRUNT, Vector2(-26, 0), 1e9)
	var knight := s.horde.spawn(EnemyTypes.WARLORD, Vector2(0, 7), 1e9)
	check(s.prey(Vector2(0, 7)) == Vector2(0, 0), "giants go for the nearest")
	var hurt := PackedFloat32Array([0, 0, 0])
	for k in 60 * 5:
		p.guard_left = 1.0
		for one in s.players:
			one.bolt_wait = 1e6
			one.gear_wait.clear()
		s.tick(idle(3))
		if k > 100:
			for i in 3:
				hurt[i] += s.hurt[i]
	check(s.prey(Vector2(0, 7)) == p.pos, "giants too while he challenges them")
	check(s.horde.px[near] > 5.0 and hurt[0] == 0.0 and hurt[1] > 0.0, "a monster at the mage's throat leaves him for the warrior (%.1f m, %.0f and %.0f)" % [s.horde.px[near], hurt[0], hurt[1]])
	check(s.horde.px[far] < -27.0 and hurt[2] > 0.0, "one far away does not care")
	check(Vector2(s.horde.px[knight], s.horde.pz[knight]).distance_to(p.pos) < 6.0, "the knight comes as well")


func test_milder() -> void:
	var s := quiet_sim()
	var p := s.players[0]
	p.armor = 0.0
	p.hp = 100.0
	p.max_hp = 100.0
	s.hurt_player(0, 10.0, false, &"grunt")
	check(absf(p.hp - 90.1) < 0.001, "creatures strike as the user asked: a tenth off, then a tenth on (%.2f)" % p.hp)
	s.hurt_player(0, 10.0, true, &"lava")
	check(absf(p.hp - 80.1) < 0.001, "lava and the rings do not")
	check(absf(Boss.new(1, 600.0, 1, 0, 0).max_hp - Boss.HEALTH * float(Kings.LIST[0]["tough"]) * 0.99) < 1.0, "their health too, and the king's")


func test_mixed_party() -> void:
	var s := RunSim.new(7, [Hero.MAGE, Hero.ARCHER])
	var c := idle(2)
	for one in c:
		one.cast = true
		one.aim = Vector2(8, 0)
	s.tick(c)
	check(s.meteors.size() == 1 and s.leaps.size() == 1, "a mage and an archer play side by side, each with their own E")
	s._add_xp(s.players[0].xp_needed() * 2)
	var mixed := false
	for slot in 2:
		for id in s.players[slot].offers:
			mixed = mixed or int(Arsenal.LIST[id].get("hero", slot)) != slot
	check(not mixed, "each is offered cards of their own class")


func boss_sim(players := 1) -> RunSim:
	var s := quiet_sim(players)
	s.time = Waves.RUN_SECONDS - 0.05
	for p in s.players:
		p.max_hp = 1e6
		p.hp = 1e6
		p.regen = 0.0
		p.bolt_damage = 0.0
	return s


## On to the king's place. Everybody who was hushed stays so.
func cross(s: RunSim) -> RunSim:
	for k in 60 * 8:
		s.tick(idle(s.players.size()))
		if s.boss:
			break
	return s


func test_boss_arrival_and_victory() -> void:
	var s := boss_sim(2)
	s.hurt_player(1, 1e9)
	for k in 40:
		s.horde.spawn(EnemyTypes.GRUNT, Vector2(20 + k * 0.5, 0), 1e6)
	s.gems.drop(Vector2(30, 0), 5)
	s.loot.drop(s, Loot.CRATE, Vector2(-20, 4))
	var heard := {}
	var quiet := false
	for k in 60 * 5:
		s.tick(idle(2))
		for n in s.news:
			heard[n] = true
		if k == 90:
			quiet = s.horde.alive == 0 and s.kills == 0
		if s.boss:
			break
	check(quiet, "the horde falls apart before the boss, without giving kills")
	check(heard.has(&"boss_coming") and s.news.has(&"boss_here") and s.boss != null and s.throne, "the party stands before the king")
	check(s.horde.terrain.throne and s.loot.items.is_empty() and s.gems.count == 0 and s.structure.spots().is_empty(), "nothing of the map came along")
	check(s.players[1].alive and s.players.all(func(p: PlayerState) -> bool: return s.horde.terrain.edge(p.pos) < -2.0 and p.pos.distance_to(s.boss.here(s)) > 14.0), "but everybody did, the fallen as well, at a safe distance")
	var most := 0
	for k in 60 * 30:
		for p in s.players:
			p.hp = 1e6
		s.tick(idle(2))
		most = maxi(most, s.horde.alive)
	check(most == 1 and s.horde.count[EnemyTypes.BOSS] == 1 and s.phase == RunSim.Phase.PLAYING, "nobody but him comes there")
	s = cross(boss_sim())
	for k in 60 * 4:
		s.tick(idle())
	s.horde.hp[Boss.INDEX] = 1.0
	s.boss.stage = 2
	s.meteors.append({"at": s.boss.here(s), "radius": 4.0, "damage": 50.0, "lands": 0.0, "by": 0})
	for k in 5:
		s.tick(idle())
	var hp := s.players[0].hp
	check(s.horde.alive == 0, "he falls")
	for k in 60 * 4:
		s.tick(idle())
	check(s.phase == RunSim.Phase.WON and s.players[0].hp == hp, "killing him wins the run and nothing hurts afterwards")
	check(cross(boss_sim(2)).boss.max_hp > Boss.HEALTH, "two players face a tougher boss")


func test_boss_strikes() -> void:
	var kinds := {}
	var fair := true
	var hits := 0
	var s := boss_sim()
	var spots := {}
	for k in 60 * 60:
		s.players[0].hp = 1e6
		s.tick(idle())
		while s.phase == RunSim.Phase.CHOOSING:
			s.choose(0, 0)
		if s.phase != RunSim.Phase.PLAYING:
			break
		for d in s.dangers:
			kinds["line" if d["line"] else "circle"] = true
			spots[d["id"]] = s.time
		for d in s.landed:
			fair = fair and s.time - float(spots[d["id"]]) > 0.75
			hits += 1 if Boss.covers(d, s.players[0].pos) else 0
		if s.shots.count > 0:
			kinds["shards"] = true
	check(kinds.size() == 3, "he uses circles, lines and shards: %s" % [kinds.keys()])
	check(fair, "every strike is announced at least 0.75 s before it lands")
	check(hits > 5, "strikes do hit someone who stands still (%d)" % hits)
	s = cross(boss_sim())
	s.players[0].pos = Vector2(s.horde.px[Boss.INDEX] + 9.0, s.horde.pz[Boss.INDEX])
	var helper := s.horde.spawn(EnemyTypes.GRUNT, s.players[0].pos + Vector2(6, 0), 1e6)
	s.horde._build_grid()
	var aimed := s._prefer_boss(s.players[0], helper)
	s.horde.place(helper, s.players[0].pos + Vector2(2, 0))
	check(aimed == Boss.INDEX and s._prefer_boss(s.players[0], helper) == helper, "auto aim picks the boss, unless a helper is close")
	s = cross(boss_sim())
	var line := {"line": true, "at": Vector2.ZERO, "dir": Vector2.RIGHT, "radius": 1.5}
	check(Boss.covers(line, Vector2(20, 1)) and not Boss.covers(line, Vector2(20, 2)) and not Boss.covers(line, Vector2(-3, 0)), "a line strike covers its strip only")
	var h := s.horde
	h.freeze_area(Vector2(h.px[Boss.INDEX], h.pz[Boss.INDEX]), 3.0, 2.0)
	var from := Vector2(h.px[Boss.INDEX], h.pz[Boss.INDEX])
	h.boss_holds = false
	for k in 10:
		h.tick(1.0 / 30.0, PackedVector2Array([from + Vector2(30, 0)]), PackedInt32Array([0]))
	var moved := Vector2(h.px[Boss.INDEX], h.pz[Boss.INDEX]).distance_to(from)
	check(moved > 0.1 and moved < 0.6, "ice slows the boss but does not stop him (%.2f m)" % moved)


func test_party_rules() -> void:
	var s := quiet_sim(2)
	s.players[1].pos = Vector2(1.5, 0)
	s.hurt_player(0, 1e6)
	for k in int(Party.REVIVE_SECONDS * 60.0) + 5:
		s.players[1].hp = 100.0
		s.tick(idle(2))
	check(s.players[0].alive and s.players[0].hp < 60.0, "a friend standing next to you lifts you up")
	var hp := s.players[0].hp
	s.hurt_player(0, 20.0)
	check(s.players[0].hp == hp, "nothing hurts right after getting up")
	s = quiet_sim(2)
	s.players[1].pos = Vector2(30, 0)
	s.hurt_player(0, 1e6)
	var waited := 0
	while not s.players[0].alive and waited < 60 * 30:
		s.players[1].hp = 100.0
		var c := idle(2)
		c[0].pick = 1
		c[1].pick = 1
		s.tick(c)
		waited += 1
	check(absf(waited / 60.0 - Party.RETURN_FIRST) < 1.0, "without help it takes %d s" % int(Party.RETURN_FIRST))
	check(s.players[0].pos == Vector2.ZERO, "and you get up where you fell")
	s.players[0].safe_left = 0.0
	s.closing = 20.0
	s.players[0].pos = Vector2(30, 0)
	s.players[1].pos = Vector2(-10, 0)
	s.hurt_player(0, 1e6)
	s.players[0].returns_in = 0.05
	for k in 6:
		s.players[1].hp = 100.0
		s.tick(idle(2))
	check(s.players[0].alive and s.players[0].pos.length() < s.closing, "only out of the lava a friend pulls you")
	s = quiet_sim(3)
	s._add_xp(ceili(s.players[0].xp_needed() * Party.pick(Party.XP_SHARE, 3)))
	var c := idle(3)
	c[0].pick = 2
	s.tick(c)
	check(s.players[0].picks == 1 and s.phase == RunSim.Phase.CHOOSING, "a pick travels with the keys, the others are waited for")
	for k in int(Party.CHOICE_SECONDS * 60.0) + 2:
		s.tick(idle(3))
	check(s.phase == RunSim.Phase.PLAYING and s.players[2].picks == 1, "but not for ever")
	c = idle(3)
	c[2].gone = true
	s.tick(c)
	check(s.party() == 2 and not s.players[2].alive, "someone without connection sits out")
	var one := Waves.target_alive(300.0, 1)
	check(Waves.target_alive(300.0, 5) > one * 2 and Waves.target_alive(600.0, 5) <= Waves.MAX_ALIVE, "more players meet more enemies, up to a limit")


func test_snapshot() -> void:
	copies([Hero.PRIEST, Hero.ROGUE, Hero.WARRIOR])


func test_snapshot_of_the_new_ones() -> void:
	copies([Hero.BARBARIAN, Hero.NECROMANCER, Hero.SHAMAN])


func test_snapshot_of_the_druid() -> void:
	copies([Hero.DRUID, Hero.ARCHER, Hero.MAGE])


func test_snapshot_of_paladin_monk_and_bard() -> void:
	copies([Hero.PALADIN, Hero.MONK, Hero.BARD])


func test_snapshot_of_blood_exile_and_rocketeer() -> void:
	copies([Hero.BLOODLORD, Hero.EXILE, Hero.ROCKETEER])


func test_snapshot_of_warden_chronist_and_seer() -> void:
	copies([Hero.WARDEN, Hero.CHRONIST, Hero.SEER])


## Somebody comes back in the middle of a fight with a king: rings, beams, pools and half a demand have to come along.
func test_snapshot_at_the_kings() -> void:
	for map: int in [Maps.KEEP, Maps.HARBOUR, Maps.GEARS]:
		var a := RunSim.new(77 + map, [Hero.WARDEN, Hero.SEER, Hero.MAGE] as Array[int], [], 0, map)
		var bots: Array[Bot] = [Bot.new(1), Bot.new(2), Bot.new(3)]
		for b in bots:
			b.lag = 0.5
		a.time = Waves.RUN_SECONDS
		var b: RunSim = null
		var met := {}
		var copied := 0
		var parted := 0
		for k in 5400:
			if k % 600 == 599:
				b = RunSim.new(1, [0, 0, 0] as Array[int])
				Snapshot.load_into(b, Snapshot.save(a))
				copied += 1
			var c: Array[PlayerCommand] = []
			for i in 3:
				for s: RunSim in [a, b]:
					if s:
						s.players[i].hp = s.players[i].max_hp
				c.append(bots[i].decide(a, i))
			a.tick(c)
			if a.boss:
				a.horde.hp[Boss.INDEX] -= a.boss.max_hp / 5000.0           # so that all three phases are seen
				met[a.boss.stage] = true
			if b:
				b.tick(c)
				if b.boss:
					b.horde.hp[Boss.INDEX] -= b.boss.max_hp / 5000.0
				if Snapshot.fingerprint(a) != Snapshot.fingerprint(b):
					parted += 1
					b = null
			if a.phase != RunSim.Phase.PLAYING:
				break
		check(copied >= 6 and parted == 0 and met.size() == 3, "%s: %d copies go on alike through %d phases, %d did not" % [Maps.LIST[map]["boss"], copied, met.size(), parted])


func copies(heroes: Array[int]) -> void:
	var a := RunSim.new(77, heroes)
	var bots: Array[Bot] = [Bot.new(1), Bot.new(2), Bot.new(3)]
	var go := func(sims: Array[RunSim], ticks: int) -> void:
		for k in ticks:
			var c: Array[PlayerCommand] = []
			for i in 3:
				for s in sims:
					s.players[i].hp = s.players[i].max_hp
				c.append(bots[i].decide(sims[0], i) if sims[0].phase == RunSim.Phase.PLAYING else PlayerCommand.new())
				c[i].pick = 1
			for s in sims:
				s.tick(c)
	go.call([a] as Array[RunSim], 60 * 60)
	var bytes := Snapshot.save(a)
	var b := RunSim.new(1, [Hero.MAGE, Hero.MAGE, Hero.MAGE])
	check(Snapshot.load_into(b, bytes) and Snapshot.fingerprint(a) == Snapshot.fingerprint(b), "a run survives being saved and loaded (%d KB)" % (bytes.size() / 1024))
	go.call([a, b] as Array[RunSim], 60 * 30)
	check(Snapshot.fingerprint(a) == Snapshot.fingerprint(b), "and both copies go on alike")
	a.time = Waves.RUN_SECONDS
	b.time = Waves.RUN_SECONDS
	go.call([a, b] as Array[RunSim], 60 * 12)
	check(a.boss != null and Snapshot.fingerprint(a) == Snapshot.fingerprint(b), "also with the boss")
	var fresh := RunSim.new(1, [Hero.MAGE, Hero.MAGE, Hero.MAGE])
	Snapshot.load_into(fresh, Snapshot.save(a))
	go.call([a, fresh] as Array[RunSim], 60 * 8)
	check(Snapshot.fingerprint(a) == Snapshot.fingerprint(fresh), "and when joining during the boss fight")
	check(not Snapshot.load_into(fresh, PackedByteArray([1, 2, 3])), "broken data is refused")


func test_exact() -> void:
	var worst := 0.0
	var turn := 0.0
	for k in 2000:
		var a := (k - 1000) * 0.0123
		worst = maxf(worst, maxf(absf(Exact.sine(a) - sin(a)), absf(Exact.cosine(a) - cos(a))))
		turn = maxf(turn, absf(wrapf(Exact.yaw_of(Vector2(sin(a), cos(a)) * 3.0) - a, -PI, PI)))
	check(worst < 0.00001 and turn < 0.0005, "our own angles are right (off by %.7f and %.5f)" % [worst, turn])


func test_bookkeeping_and_determinism() -> void:
	var marks: Array[String] = []
	for run in 2:
		var s := RunSim.new(99)
		var bot := Bot.new(5)
		for k in 60 * 100:
			s.players[0].hp = 100.0
			var c: Array[PlayerCommand] = [bot.decide(s, 0)]
			s.tick(c)
			while s.phase == RunSim.Phase.CHOOSING:
				bot.choose(s, 0)
		var seen := {}
		var living := 0
		var sane := true
		for t in Horde.TYPES:
			for i in range(t * Horde.SEG, t * Horde.SEG + s.horde.count[t]):
				seen[s.horde.uid[i]] = true
				living += 1 if s.horde.state[i] == Horde.ALIVE else 0
				sane = sane and is_finite(s.horde.px[i]) and is_finite(s.horde.pz[i])
				var k := (i - t * Horde.SEG) * Horde.STRIDE
				sane = sane and s.horde.buffers[t][k + 3] == s.horde.px[i] and s.horde.buffers[t][k + 11] == s.horde.pz[i]
		if run == 0:
			check(living == s.horde.alive, "alive counter matches the arrays after 100 s")
			check(seen.size() == living + s.horde.dying, "every enemy keeps a unique id")
			check(sane, "positions are finite and match what is drawn")
			check(s.kills > 50 and s.kills == s.players[0].kills, "kills are credited (%d)" % s.kills)
		marks.append("%d %d %.4f %.4f %d" % [s.kills, s.players[0].level, s.players[0].pos.x, s.players[0].pos.y, s.horde.next_uid])
	check(marks[0] == marks[1], "same seed and input give the same run: %s | %s" % marks)


func test_arsenal() -> void:
	var fine := true
	var pictures := true
	for id: StringName in Arsenal.LIST:
		var info: Dictionary = Arsenal.LIST[id]
		pictures = pictures and ResourceLoader.exists("res://assets/art/stones/%s.webp" % id if info["kind"] == Arsenal.Kind.STONE else "res://assets/icons/%s.svg" % id) or Look.BORROWED.has(id)
		if info.has("evo"):
			pictures = pictures and ResourceLoader.exists("res://assets/icons/%s_evo.svg" % id)
			fine = fine and info["ranks"].size() == Arsenal.TOP - 1
			for rank in range(1, Arsenal.TOP):
				fine = fine and not Arsenal.changes(id, rank).is_empty()
		if info.has("pair"):
			fine = fine and Arsenal.kind(info["pair"]) == Arsenal.Kind.PASSIVE
		if info.has("hero") and info.has("base"):
			for field: String in Arsenal.stats(id, Arsenal.EVOLVED):
				fine = fine and field in fresh_player(info["hero"])
	check(fine, "every weapon has four ranks that change something, and a passive to evolve with")
	var called := {}
	for id: StringName in Arsenal.LIST:
		for key: String in ["name", "evo_name"]:
			if Arsenal.LIST[id].has(key):
				called[Arsenal.LIST[id][key]] = int(called.get(Arsenal.LIST[id][key], 0)) + 1
	check(called.values().max() == 1, "no two things share a name: %s" % [called.keys().filter(func(k: String) -> bool: return called[k] > 1)])
	check(pictures, "and a picture for each form")
	check(Arsenal.LIST.size() < Horde.SOURCES, "the damage tally has room for all of them")
	var p := fresh_player(Hero.MAGE)
	for k in 3:
		Upgrades.apply(p, &"missiles")
	check(p.rank(&"missiles") == 4 and not Upgrades.can_evolve(p, &"missiles"), "rank 4 is not enough to evolve")
	Upgrades.apply(p, &"missiles")
	check(not Upgrades.can_evolve(p, &"missiles") and not Upgrades.allowed(p, &"missiles"), "rank 5 still needs the passive")
	Upgrades.apply(p, &"haste")
	var rng := RandomNumberGenerator.new()
	check(Upgrades.due(p) and not &"missiles" in Upgrades.roll_offers(p, rng, 3), "with it the evolution is due, but no level offers it")
	check(Upgrades.roll_offers(p, rng, 3, true) == ([&"missiles"] as Array[StringName]), "a chest does, and nothing else")
	var before := p.bolt_damage
	Upgrades.apply(p, &"missiles")
	check(p.evolved(&"missiles") and p.bolt_damage > before and p.bolt_splash > 0.0, "evolving makes it stronger and different")
	check(Arsenal.title(&"missiles", 6) != Arsenal.title(&"missiles", 5), "and gives it a new name")


## Puts a crowd around a player who carries just this one weapon.
func arena_with(id: StringName, rank: int) -> RunSim:
	var s := quiet_sim()
	var p := s.players[0]
	p.bolt_damage = 0.0
	p.regen = 0.0
	p.max_hp = 1e6
	p.hp = 1e6
	for k in rank:
		Upgrades.apply(p, id)
	for k in 60:
		s.horde.spawn(EnemyTypes.BRUTE, Exact.from_angle(k * 0.7) * (2.0 + k * 0.12), 1e6)
	return s


func test_every_weapon() -> void:
	for id in Arsenal.COMMON:
		var dealt := []
		for rank: int in [1, 5, 6]:
			var s := arena_with(id, rank)
			s.players[0].facing = 0.4
			for k in 60 * 8:
				s.tick(idle())
			dealt.append(s.horde.tally[Arsenal.index(id)])
		check(dealt[0] > 100.0 and dealt[1] > dealt[0] * 1.5 and dealt[2] > dealt[1] * 1.15, "%s hurts, grows and evolves: %d, %d, %d" % [id, dealt[0], dealt[1], dealt[2]])


func test_evolved_abilities() -> void:
	for hero in Hero.COUNT:
		for id: StringName in [Arsenal.HERO_WEAPON[hero], Arsenal.HERO_SKILL[hero], Arsenal.HERO_ULT[hero]]:
			var dealt := []
			for rank: int in [1, 6]:
				var s := RunSim.new(5, [hero])
				hush(s)
				var p := s.players[0]
				p.level = PlayerState.ULT_LEVEL
				p.crit = 0.0
				p.max_hp = 1e6
				p.hp = 1e6
				while p.rank(id) < rank:
					Upgrades.apply(p, id)
				for k in 60:
					s.horde.spawn(EnemyTypes.BRUTE, Exact.from_angle(k * 0.7) * (2.0 + k * 0.12), 1e6)
				s.horde._build_grid()
				var c := idle()
				c[0].cast = id == Arsenal.HERO_SKILL[hero]
				c[0].ultimate = id == Arsenal.HERO_ULT[hero]
				c[0].aim = Vector2(4, 0)
				for k in 60 * 9:
					s.tick(c)
				dealt.append(s.horde.tally[Arsenal.index(id)])
			check(dealt[0] > 50.0 and dealt[1] > dealt[0] * 1.8, "%s: evolved it does far more (%d, %d)" % [id, dealt[0], dealt[1]])


func test_runes() -> void:
	var s := quiet_sim()
	var p := s.players[0]
	p.pending_runes = 1
	s._offer_levels()
	check(p.offer_kind == &"rune" and p.offers.size() == 3 and Arsenal.kind(p.offers[0]) == Arsenal.Kind.RUNE, "a quest reward offers three ancient powers")
	s.choose(0, 0)
	check(s.phase == RunSim.Phase.PLAYING and p.pending_runes == 0, "one is taken and the run goes on")
	s = quiet_sim()
	p = s.players[0]
	Upgrades.apply(p, &"phoenix")
	s.hurt_player(0, 1e6)
	check(p.alive and p.hp == p.max_hp * 0.5, "the phoenix feather saves you")
	p.safe_left = 0.0
	s.hurt_player(0, 1e6)
	check(not p.alive, "but only once")
	s = quiet_sim()
	p = s.players[0]
	Upgrades.apply(p, &"sage")
	s._offer_levels()
	check(p.offer_kind == &"level" and p.pending_levels == 2, "the sage's stone gives two more picks")
	s = quiet_sim()
	p = s.players[0]
	Upgrades.apply(p, &"thorns")
	var near := s.horde.spawn(EnemyTypes.BRUTE, Vector2(2, 0), 1e5)
	s.horde._build_grid()
	s.hurt_player(0, struck(10.0))
	check(s.horde.hp[near] < 1e5, "thorns answer a blow")
	p.might = 1.0
	Upgrades.apply(p, &"wind")
	p.moving = true
	var fast := s.blow(0)
	p.moving = false
	check(fast > 1.0 and s.blow(0) < 1.0, "the child of the wind hits harder on the run")


func test_loot() -> void:
	var s := quiet_sim()
	var p := s.players[0]
	p.regen = 0.0
	p.hp = 40.0
	s.loot.drop(s, Loot.POTION, p.pos)
	s.tick(idle())
	check(absf(p.hp - 40.0 - p.max_hp * Loot.POTION_HEAL) < 0.1 and s.taken.size() == 1 and s.loot.items.is_empty(), "a potion heals and is gone")
	p.hp = p.max_hp
	s.loot.drop(s, Loot.POTION, p.pos)
	s.tick(idle())
	check(s.loot.items.size() == 1, "nobody wastes one at full health")
	s.loot.items.clear()
	s.loot.drop(s, Loot.PURSE, p.pos + Vector2(2, 0))
	for k in 40:
		s.tick(idle())
	check(p.gold == 8.0, "gold flies to you")
	s.gems.drop(Vector2(40, 40), 3)
	s.loot.drop(s, Loot.MAGNET, p.pos)
	for k in 200:
		s.tick(idle())
	check(p.xp == 3, "the magnet brings crystals from anywhere")
	s.loot.drop(s, Loot.CHEST, p.pos)
	s.tick(idle())
	check(s.phase == RunSim.Phase.CHOOSING and p.offer_kind == &"chest", "a chest gives a pick")
	s.choose(0, 0)
	var foe := s.horde.spawn(EnemyTypes.BRUTE, p.pos + Vector2(12, 0), 1e5)
	s.horde._build_grid()
	s.loot.drop(s, Loot.FIRE, p.pos)
	s.tick(idle())
	check(s.horde.hp[foe] < 1e5, "dragon fire reaches across the screen")
	s = quiet_sim()
	p = s.players[0]
	p.regen = 0.0
	p.hp = 20.0
	p.pos = s.loot.wells[0]
	s.tick(idle())
	var healed := p.hp
	p.hp = 20.0
	s.tick(idle())
	check(healed > 50.0 and p.hp == 20.0 and s.loot.fountains[0] > 40.0, "a fountain heals once and then has to fill up")
	s = RunSim.new(3)
	check(s.loot.items.size() == Loot.CRATES, "crates stand around from the start")
	s.players[0].pos = s.loot.items[0]["at"]
	s.tick(idle())
	check(s.loot.items.size() == Loot.CRATES and s.loot.items[-1]["kind"] != Loot.CRATE, "walking into one breaks it open")


## A quiet run with this tower already taken, right where the player stands.
func quest_sim(kind: int, map := 0) -> RunSim:
	var s := RunSim.new(7, [Hero.MAGE], [], 0, map)
	hush(s)
	s.players[0].max_hp = 1e6
	s.players[0].hp = 1e6
	s.players[0].regen = 0.0
	s.time = 100.0
	s.quest = Quest.new(Quest.Family.TRIAL if kind in Quest.TRIALS else Quest.Family.TASK, kind, Vector2(0, -20), s.time)
	s.players[0].pos = s.quest.tower
	for k in 60 * 3:
		if s.quest.taken:
			break
		s.tick(idle())
	return s


## Goes on until the quest is over; `each` moves the player before every tick.
func play_quest(s: RunSim, each: Callable) -> void:
	for k in 60 * 70:
		if s.quest == null or s.phase == RunSim.Phase.LOST:
			return
		s.players[0].hp = 1e6
		each.call()
		s.tick(idle())
		while s.phase == RunSim.Phase.CHOOSING and s.players[0].offer_kind != &"rune":
			s.choose(0, 0)


func test_quests() -> void:
	for kind: int in [Quest.HOLD, Quest.RACE]:
		var s := quest_sim(kind)
		var p := s.players[0]
		play_quest(s, func() -> void: p.pos = s.quest.target())
		check(s.tasks_done == 1 and p.offer_kind == &"rune" and p.gold >= 20.0, "%s: being where it asks earns a power" % Quest.NAMES[kind])
	var s := quest_sim(Quest.ROLL)
	var p := s.players[0]
	play_quest(s, func() -> void:
		for m in s.quest.movers:
			if not m["done"]:
				var way := (s.quest.points[0] - (m["at"] as Vector2)).normalized()
				p.pos = (m["at"] as Vector2) - way * 1.2
				return)
	check(s.tasks_done == 1, "pushing both balls into the ring finishes the task")
	s = quest_sim(Quest.SUPPLY)
	p = s.players[0]
	var most := [0]
	play_quest(s, func() -> void:
		most[0] = maxi(most[0], p.sacks)
		p.pos = s.quest.tower if p.sacks >= Quest.SACKS_CARRIED or s.quest.points.is_empty() else s.quest.points[0])
	check(s.tasks_done == 1 and most[0] == Quest.SACKS_CARRIED, "sacks are carried home three at a time")
	s = quest_sim(Quest.FAIRIES)
	p = s.players[0]
	play_quest(s, func() -> void:
		for m in s.quest.movers:
			if not m["done"]:
				p.pos = m["at"]
				return)
	check(s.tasks_done == 1, "catching all fairies finishes the task")
	s = quest_sim(Quest.HOLD)
	p = s.players[0]
	play_quest(s, func() -> void: p.pos = Vector2(40, 40))
	check(s.quest == null and s.quests_done == 0, "staying away fails it, and the run goes on")


func test_new_enemies() -> void:
	var s := quiet_sim()
	var p := s.players[0]
	p.bolt_wait = 1e6
	p.regen = 0.0
	s.horde.spawn(EnemyTypes.BOMBER, Vector2(4, 0), 1e6)
	var warned := false
	for k in 120:
		s.tick(idle())
		warned = warned or not s.dangers.is_empty()
		if warned and p.hp < 100.0:
			break
	check(warned and p.hp < 100.0 and s.horde.count[EnemyTypes.BOMBER] <= 1, "a bomber drops a keg you can see before it bursts")
	s = quiet_sim()
	p = s.players[0]
	p.bolt_wait = 1e6
	p.regen = 0.0
	var i := s.horde.spawn(EnemyTypes.CASTER, Vector2(12, 0), 1e6)
	var thrown := false
	for k in 60 * 6:
		s.tick(idle())
		thrown = thrown or s.shots.count > 0
	check(thrown and p.hp < 100.0 and s.horde.px[i] > 6.0, "a caster keeps its distance and throws")
	s = quiet_sim()
	p = s.players[0]
	p.bolt_damage = 0.0
	p.max_hp = 1e6
	p.hp = 1e6
	s.horde.spawn(EnemyTypes.WARLORD, Vector2(6, 0), 1e6)
	var blows := 0
	for k in 60 * 12:
		s.tick(idle())
		blows += s.dangers.size()
	check(blows >= 8, "the black knight's special blows are announced (%d)" % blows)
	p.max_hp = 100.0
	p.hp = 100.0
	p.safe_left = 0.0
	s.strikes.clear()
	for turn: float in [-0.35, 0.0, 0.35]:
		s.add_line(p.pos, Exact.turned(Vector2.RIGHT, turn), 15.0, 1.1, 0.0, 40.0)
	s._land_strikes()
	check(absf(p.hp - 100.0 + 40.0 * Difficulty.BLOWS) < 0.01, "where the arms of his fan overlap they hurt once, not three times (%.0f left)" % p.hp)
	p.max_hp = 1e6
	p.hp = 1e6
	s.players[0].pos = Vector2(30, 0)
	s.horde.damage(EnemyTypes.WARLORD * Horde.SEG, 1e7, Vector2.ZERO, 0)
	s._collect_deaths()
	check(s.loot.items.any(func(d: Dictionary) -> bool: return d["kind"] == Loot.CHEST), "and he leaves a chest")


func test_seal_and_edge() -> void:
	var s := cross(boss_sim())
	var c := idle()
	c[0].move = Vector2.RIGHT
	var out := -INF
	for k in 60 * 9:
		s.players[0].hp = 1e6
		s.tick(c)
		out = maxf(out, s.horde.terrain.edge(s.players[0].pos))
	check(out < -0.2, "nobody walks out of the king's place (%.2f)" % out)
	for k in 60 * 10:
		s.players[0].hp = 1e6
		s.tick(idle())
		if s.boss.seal != Vector2.INF:
			break
	check(s.boss.seal != Vector2.INF and s.horde.terrain.edge(s.boss.seal) < -2.0, "a seal lights up within reach")
	var before := s.horde.hp[Boss.INDEX]
	for k in 60 * 5:
		if s.boss.seal == Vector2.INF:
			break
		s.players[0].hp = 1e6
		s.players[0].pos = s.boss.seal
		s.tick(idle())
	check(before - s.horde.hp[Boss.INDEX] >= s.boss.max_hp * Boss.SEAL_SHARE * 0.99 and s.boss.stunned_until > s.time, "standing in it hurts and stuns him")


func test_priest() -> void:
	var s := RunSim.new(7, [Hero.PRIEST, Hero.WARRIOR])
	hush(s)
	var p := s.players[0]
	var friend := s.players[1]
	for k in 4:
		s.horde.spawn(EnemyTypes.GRUNT, Vector2(0, 5 + k * 2.5), 1e6)
	s.horde._build_grid()
	p.facing = 0.0
	Hero.of(Hero.PRIEST).shoot(s, 0)
	var hit := 0
	for k in 120:
		s.bolts.tick(RunSim.TICK, s.horde, s.players)
		hit += s.bolts.struck_by[0]
	check(hit == p.bolt_bounce + 1, "an orb leaps from enemy to enemy (%d hits)" % hit)
	friend.hp = 40.0
	friend.regen = 0.0
	friend.pos = p.pos + Vector2(2, 0)
	p.faith = p.faith_needed
	s.tick(idle(2))
	check(friend.hp > 45.0 and p.faith < 5.0, "full faith heals friends nearby")
	friend.hp = 40.0
	var c := idle(2)
	c[0].cast = true
	c[0].aim = p.pos + Vector2(9, 0)
	s.tick(c)
	check(s.zones.size() == 1 and s.zones[0]["at"] == p.pos, "holy ground opens around him, wherever he points")
	c[0].cast = false
	var mended := friend.mended
	var from := p.pos
	c[0].move = Vector2.RIGHT
	for k in 60 * 3:
		friend.pos = p.pos + Vector2(2, 0)
		friend.safe_left = 1.0
		s.tick(c)
	c[0].move = Vector2.ZERO
	check(p.pos.distance_to(from) > 8.0 and s.zones.size() == 1 and s.zones[0]["at"] == p.pos, "and walks with him (%.1f m)" % p.pos.distance_to(from))
	check(friend.hp > 48.0, "holy ground heals whoever stands on it")
	check(absf(friend.mended - mended - (friend.hp - 40.0)) < 1.0, "and all of it is counted for the green numbers (%.1f)" % (friend.mended - mended))
	p.level = PlayerState.ULT_LEVEL
	friend.safe_left = 0.0
	s.hurt_player(1, 1e6)
	check(not friend.alive, "a friend falls")
	c[0].ultimate = true
	s.tick(c)
	check(friend.alive and friend.safe_left > 1.0, "the miracle lifts and shields him")
	c[0].ultimate = false
	p.skill_wait = 0.0
	c[0].cast = true
	s.tick(c)
	c[0].cast = false
	var fell := p.pos
	p.safe_left = 0.0
	s.hurt_player(0, 1e6)
	p.pos += Vector2(3, 0)
	s.tick(c)
	check(not p.alive and s.zones[-1]["at"] == fell, "when he falls his ground stays where he fell")


func test_rogue() -> void:
	var s := RunSim.new(7, [Hero.ROGUE])
	hush(s)
	var p := s.players[0]
	var here := s.horde.spawn(EnemyTypes.BRUTE, Vector2(1.5, 0.5), 1e6)
	var there := s.horde.spawn(EnemyTypes.BRUTE, Vector2(8, 1.5), 1e6)
	s.horde._build_grid()
	p.bolt_damage = 0.0
	var c := idle()
	c[0].cast = true
	c[0].aim = Vector2(20, 0)
	s.tick(c)
	c[0].cast = false
	for k in 10:
		s.tick(c)
	check(p.pos.x > 7.0 and p.pos.x < 9.0 and s.horde.hp[here] < 1e6 and s.horde.hp[there] < 1e6, "the shadow step cuts at both ends (%.1f m)" % p.pos.x)
	var slow := Hero.of(Hero.ROGUE).pace(p)
	for k in 20:
		Hero.of(Hero.ROGUE).on_kill(p)
	check(Hero.of(Hero.ROGUE).pace(p) > slow * 1.3 and Hero.of(Hero.ROGUE).passive_on(p), "kills in a row speed him up")
	p.safe_left = 0.0
	s.hurt_player(0, struck(10.0))
	check(p.combo == 10.0, "a blow costs him half of it")
	p.level = PlayerState.ULT_LEVEL
	c[0].ultimate = true
	s.tick(c)
	var hp := p.hp
	for k in 60:
		s.hurt_player(0, 30.0)
		s.tick(idle())
	check(p.hp >= hp and s.horde.tally[Arsenal.index(&"dance")] > 0.0, "nothing touches him while he dances")
	p = fresh_player(Hero.ROGUE)
	s = RunSim.new(7, [Hero.ROGUE])
	hush(s)
	p = s.players[0]
	while p.rank(&"knives") < Arsenal.EVOLVED:
		Upgrades.apply(p, &"knives")
	Hero.of(Hero.ROGUE).shoot(s, 0)
	var back := false
	for k in 90:
		s.bolts.tick(RunSim.TICK, s.horde, s.players)
		back = back or (s.bolts.count > 0 and s.bolts.returning[0] == 2)
	check(back and s.bolts.count == 0, "moon blades come back to his hand")


func test_paladin() -> void:
	var s := RunSim.new(7, [Hero.PALADIN, Hero.MAGE])
	hush(s)
	var p := s.players[0]
	var friend := s.players[1]
	p.regen = 0.0
	friend.regen = 0.0
	friend.pos = Vector2(-3, 0)
	p.facing = PI / 2
	p.crit = 0.0
	var foe := s.horde.spawn(EnemyTypes.BRUTE, Vector2(2, 0), 1e6)
	s.horde._build_grid()
	p.armor = 0.0
	Hero.of(Hero.PALADIN).shoot(s, 0)
	var light := 1e6 - s.horde.hp[foe]
	p.armor = 10.0
	Hero.of(Hero.PALADIN).shoot(s, 0)
	check(light > 10.0 and absf((1e6 - s.horde.hp[foe] - light) / light - 1.4) < 0.01, "ten points of armour make the mace 40 % heavier")
	p.oath = p.oath_needed
	s.tick(idle(2))
	check(p.shield > 10.0 and friend.shield > 10.0 and p.oath < 5.0, "a kept oath shields him and his friends")
	p.armor = 0.0
	friend.hp = 50.0
	s.hurt_player(1, struck(8.0))
	check(friend.hp == 50.0 and p.warded_friends == 8.0 and friend.warded.is_empty(), "and what that shield stops counts for him")
	friend.shield_to(0.0, &"")
	p.shield_to(0.0, &"")
	for k in 6:
		s.horde.spawn(EnemyTypes.BRUTE, Vector2(5 + k * 2.0, 0.5 * (k % 2)), 1e6)
	var c := idle(2)
	c[0].cast = true
	c[0].aim = Vector2(10, 0)
	s.tick(c)
	var home := false
	for k in 180:
		s.tick(idle(2))
		home = home or (s.bolts.count > 0 and s.bolts.returning[0] == 2)
	check(s.horde.tally[Arsenal.index(&"discus")] > p.discus_damage * (p.discus_bounces + 0.9) and home and s.bolts.count == 0 and p.warded.size() + p.shield > 0.0, "the shield leaps from foe to foe, comes home and leaves him some protection")
	p.level = PlayerState.ULT_LEVEL
	c = idle(2)
	c[0].ultimate = true
	s.tick(c)
	friend.pos = p.pos + Vector2(1, 0)
	friend.shield_to(0.0, &"")
	friend.hp = 60.0
	s.hurt_player(1, struck(20.0))
	check(absf(friend.hp - 50.0) < 0.001 and p.warded[&"fort"] == 10.0, "inside the fortress blows are half as hard")
	s.horde.scatter()
	friend.hp = 50.0
	s.shots.throw(p.pos + Vector2(0, 9), Vector2(0, -8), 10.0, 1)
	for k in 120:
		s.tick(idle(2))
	check(s.shots.count == 0 and absf(friend.hp - 50.0) < 0.001, "and missiles go out at its edge")


func test_monk() -> void:
	var s := RunSim.new(7, [Hero.MONK])
	hush(s)
	s.spawn_budget = -1e9               # a level gained on the way would stop the clock
	var p := s.players[0]
	p.max_hp = 1e6
	p.hp = 1e6
	p.crit = 0.0
	p.regen = 0.0
	p.facing = PI / 2
	var ahead := s.horde.spawn(EnemyTypes.BRUTE, Vector2(1.6, 0), 1e6)
	var behind := s.horde.spawn(EnemyTypes.BRUTE, Vector2(-1.6, 0), 1e6)
	s.horde._build_grid()
	for k in 3:
		Hero.of(Hero.MONK).shoot(s, 0)
	check(s.horde.hp[ahead] < 1e6 and s.horde.hp[behind] == 1e6, "his fists hit what is in front of him")
	Hero.of(Hero.MONK).shoot(s, 0)
	check(s.horde.hp[behind] < 1e6, "the fourth blow is a kick all the way round")
	check(p.charge_top == 2, "two flying kicks to begin with")
	p.charges = 2
	p.skill_wait = 0.0
	var c := idle()
	c[0].cast = true
	c[0].aim = Vector2(30, 0)
	var from := p.pos
	s.tick(c)
	check(p.charges == 1 and p.skill_wait > 0.0 and Hero.of(Hero.MONK).passive_on(p), "a kick costs one of them and focuses him")
	for k in 20:
		s.tick(c)
	check(p.casts == 2 and p.charges == 0, "the next one follows at once")
	for k in 60:
		s.tick(c)
	check(p.casts == 2 and p.pos.x - from.x > 11.0 and p.pos.x - from.x < 15.0, "two kicks carry him %.1f m, then he has to wait" % (p.pos.x - from.x))
	for k in int(p.skill_cooldown * 60.0) * 3:
		s.tick(idle())
	check(p.charges == 2 and p.skill_wait == 0.0, "until both are back")
	p.level = PlayerState.ULT_LEVEL
	p.bolt_wait = 1e6
	for k in 12:
		s.horde.spawn(EnemyTypes.BRUTE, p.pos + Exact.from_angle(k * TAU / 12.0) * 4.5, 1e6)
	c = idle()
	c[0].ultimate = true
	s.tick(c)
	for k in 180:
		p.bolt_wait = 1e6
		s.tick(idle())
	check(s.horde.tally[Arsenal.index(&"wyrm")] > p.wyrm_damage * 40.0, "the dragon burns whoever it touches (%d)" % s.horde.tally[Arsenal.index(&"wyrm")])


func test_bard() -> void:
	var s := RunSim.new(7, [Hero.BARD, Hero.WARRIOR])
	hush(s)
	var p := s.players[0]
	var friend := s.players[1]
	p.crit = 0.0
	p.regen = 0.0
	friend.regen = 0.0
	friend.pos = Vector2(-3, 0)
	friend.bolt_wait = 1e6
	var calm := friend.haste
	for k in BardHero.CHORUS:
		Hero.of(Hero.BARD).shoot(s, 0)
	s.tick(idle(2))
	check(p.tune_left > 1.0 and friend.haste > calm + 0.1, "the chorus quickens him and his friends")
	for k in 60 * 4:
		friend.bolt_wait = 1e6
		p.bolt_wait = 1e6
		s.tick(idle(2))
	check(absf(friend.haste - calm) < 0.001, "for a while")
	var foe := s.horde.spawn(EnemyTypes.BRUTE, Vector2(4, 0), 1e6)
	var far := s.horde.spawn(EnemyTypes.BRUTE, Vector2(0, 14), 1e6)
	var c := idle(2)
	c[0].cast = true
	s.tick(c)
	var turned := false
	for k in 90:
		friend.bolt_wait = 1e6
		p.bolt_wait = 1e6
		s.tick(idle(2))
		turned = turned or (not s.echoes.is_empty() and s.echoes[0]["back"])
	check(turned and s.echoes.is_empty() and absf(1e6 - s.horde.hp[foe] - 2.0 * p.echo_damage) < 0.01 and s.horde.hp[far] == 1e6, "the echo strikes on its way out and on its way back (%.1f)" % (1e6 - s.horde.hp[foe]))
	p.level = PlayerState.ULT_LEVEL
	friend.hp = 50.0
	c = idle(2)
	c[0].ultimate = true
	s.tick(c)
	var was := Vector2(s.horde.px[foe], s.horde.pz[foe])
	for k in 60:
		friend.bolt_wait = 1e6
		p.bolt_wait = 1e6
		s.tick(idle(2))
	var danced := s.horde.buffers[EnemyTypes.BRUTE][14] == -2.0
	check(danced and was.distance_to(Vector2(s.horde.px[foe], s.horde.pz[foe])) < 0.5 and friend.hp > 51.0 and p.healed_friends > 1.0, "during the finale they dance where they stand, and friends are healed")


## Nobody starts over because of a new version: a save of 0.10.1 is read, upgrades are kept by name, a broken file is replaced.
func test_saves_outlive_versions() -> void:
	var path := Progress.path
	var keep := Progress.keep
	Progress.path = "user://test_saves_%d.cfg" % OS.get_process_id()
	Progress.keep = true
	var old := FileAccess.open(Progress.path, FileAccess.WRITE)
	old.store_string("[run]\n\ngold=156\nperks=Array[int]([1, 2, 1, 1, 1, 2, 1, 5, 3, 1, 2, 0, 0, 1, 0, 0, 0, 0])\nopened=1\nlevel=0\nmaps=2\nmap=1\ndeeds=[\"rank2\", \"rank4\", \"golemsiz\"]\nbest={\n\"kills\": 17513\n}\nwinners=[2]\ntotal_kills=57936\nbest_time=579.1\n\n[sound]\n\nvolume=0.4\nmusic=0.0\n")
	old.close()
	Progress.load_all()
	check(Progress.gold == 156 and Progress.perks.slice(0, 5) == [1, 2, 1, 1, 1] and Progress.perks[7] == 5 and Progress.maps == 2 and Progress.opened == 1, "a save of 0.10.1 is read as it was")
	check(Progress.hero_open(Hero.WARRIOR) and Progress.hero_open(Hero.PRIEST) and Progress.total_kills == 57936, "heroes and objectives included")
	check(Progress.rich, "who never chose gets the rich pictures")
	Progress.rich = false
	Progress.save_all()
	Progress.rich = true
	Progress.load_all()
	check(not Progress.rich, "and the choice of light ones is kept")
	Progress.rich = true
	Progress.save_all()
	var f := ConfigFile.new()
	f.load(Progress.path)
	var ranks: Dictionary = f.get_value("run", "ranks")
	check(ranks["wisdom"] == 5 and ranks["might"] == 1 and f.get_value("run", "perks").size() == Perks.size(), "from now on upgrades are kept by name, and older versions can still read them")
	var moved := {"wisdom": 4, "gelecekten": 3, "might": 2}
	check(Progress.ranks_from(moved)[7] == 4 and Progress.ranks_from(moved)[0] == 2 and Progress.ranks_from(moved)[1] == 0, "so their order may change, and unknown ones do no harm")
	Progress.gold = 300
	Progress.save_all()
	var broken := FileAccess.open(Progress.path, FileAccess.WRITE)
	broken.store_string("[run\ngold=")
	broken.close()
	Progress.load_all()
	check(Progress.gold == 156 and Progress.perks[7] == 5, "a broken file is replaced by the copy from before")
	for file: String in [Progress.path, Progress.path + ".bak", Progress.path + ".new", Progress.stones_path(), Progress.stones_path() + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	Progress.path = path
	Progress.keep = keep


func test_perks_and_levels() -> void:
	var clean := Perks.clean([99, -3, 2])
	check(clean.size() == Perks.size() and clean[0] == 5 and clean[1] == 0 and clean[2] == 2 and clean[5] == 0, "ranks from outside are kept within bounds")
	var a := RunSim.new(1, [Hero.MAGE, Hero.MAGE], [[5, 5], []])
	check(a.players[0].might > a.players[1].might and a.players[0].max_hp == a.players[1].max_hp + 30.0, "each player brings their own")
	var hard := RunSim.new(1, [Hero.MAGE], [], 2)
	hush(hard)
	hard.hurt_player(0, 10.0)
	check(absf(hard.players[0].max_hp - hard.players[0].hp - 10.0 * Difficulty.DAMAGE[2] * Difficulty.BLOWS) < 0.01, "nightmare hits harder")


func clear_progress() -> void:
	Progress.path = "user://test_progress_%d.cfg" % OS.get_process_id()      # several parts run at once
	Progress.keep = true
	Progress.gold = 0
	Progress.perks = Perks.clean([])
	Progress.deeds = []
	Progress.winners = []
	Progress.best = {}
	Progress.opened = 0
	Progress.maps = 0
	Progress.total_kills = 0
	Progress.stones = {}
	Progress.builds = {}
	Progress._booked = {}


func test_objectives() -> void:
	clear_progress()
	Progress.gold = 500
	check(Progress.buy(0) and Progress.gold == 380 and Progress.perks[0] == 1, "the blacksmith takes gold")
	var s := RunSim.new(1, [Hero.MAGE])
	s.time = 640.0
	s.phase = RunSim.Phase.WON
	s.players[0].gold = 100.0
	var fresh := Progress.finish(s, 0)
	var pay := 0
	for d in fresh:
		pay += int(d["gold"])
	var names := fresh.map(func(d: Dictionary) -> String: return d["id"])
	check("win0" in names and "minutes5" in names and "minutes10" in names and not "win1" in names, "a victory reaches its objectives: %s" % [names])
	check(Progress.gold == 380 + 100 + pay, "and pays for them")
	check(Progress.opened == 1 and Progress.maps == 1, "it opens the next difficulty and the next place")
	check(&"boomerang" in Progress.unlocked() and &"slot6" in Progress.unlocked(), "and things for the next run")
	check(Progress.finish(s, 0).is_empty(), "nothing is paid twice")
	var gold := Progress.gold
	Progress.gold = 0
	Progress.deeds = []
	Progress.load_all()
	check(Progress.gold == gold and Progress.perks[0] == 1 and Progress.maps == 1 and "win0" in Progress.deeds, "and is still there next time")
	Progress.refund()
	check(Progress.gold == gold + 120 and Progress.perks[0] == 0, "everything can be handed back")
	var opens := []
	for d in Progress.DEEDS:
		if d.has("open") and not str(d["open"]).begins_with("hero"):
			opens.append(d["open"])
	var all := true
	for id in Perks.LOCKS:
		all = all and opens.count(id) == 1
	check(all and opens.size() == Perks.LOCKS.size(), "every locked thing has exactly one objective that opens it")
	sweep_save()


## Two heroes at the start, seven to earn, each by an objective of its own.
func test_heroes_open_one_by_one() -> void:
	clear_progress()
	var closed := range(Hero.COUNT).filter(func(h: int) -> bool: return not Progress.hero_open(h))
	check(closed.size() == Hero.COUNT - Progress.FREE.size() and Progress.FREE.all(func(h: int) -> bool: return Progress.hero_open(h)) and Hero.MAGE in Progress.FREE and Hero.BLOODLORD in Progress.FREE, "mage, archer and three of the new ones are there from the start")
	check(closed.all(func(h: int) -> bool: return Progress.deed_of(h) >= 0), "every other hero has an objective that opens it")
	var s := RunSim.new(1, [Hero.MAGE])
	Upgrades.apply(s.players[0], &"missiles")
	s.phase = RunSim.Phase.LOST
	var fresh := Progress.finish(s, 0)
	check(Progress.hero_open(Hero.WARRIOR) and not Progress.hero_open(Hero.PRIEST) and fresh.any(func(d: Dictionary) -> bool: return d.get("open") == &"hero2"), "a weapon of rank 2 brings the warrior, even in a lost run")
	s = RunSim.new(1, [Hero.MAGE], [], 0, Maps.DESERT)
	s.phase = RunSim.Phase.WON
	s.elites_done = 30
	Progress.finish(s, 0)
	check(Progress.hero_open(Hero.BARBARIAN) and not Progress.hero_open(Hero.SHAMAN) and not Progress.hero_open(Hero.ROGUE), "the desert brings the barbarian; elites on the first difficulty do not count")
	for run in 2:
		s = RunSim.new(1, [Hero.MAGE], [], 1, Maps.DESERT)
		s.elites_done = 13
		s.trials_done = 10
		s.phase = RunSim.Phase.LOST if run == 0 else RunSim.Phase.WON
		Progress.finish(s, 0)
		check(Progress.hero_open(Hero.ROGUE) == (run == 1) and Progress.hero_open(Hero.DRUID) == (run == 1), "on hard, elites and trials add up over the runs (%d)" % (run + 1))
	check(Progress.hero_open(Hero.SHAMAN), "winning the desert on hard brings the shaman")
	Progress.load_all()
	check(Progress.hero_open(Hero.DRUID) and not Progress.hero_open(Hero.NECROMANCER), "and all that is still so next time")
	check(not Progress.unlocked().any(func(id: StringName) -> bool: return str(id).begins_with("hero")), "heroes do not travel as unlocked weapons")
	sweep_save()


## One hero, far more life than anybody can lose, no luck and no weapon of his own unless asked.
func stage(hero: int) -> RunSim:
	var s := RunSim.new(7, [hero])
	hush(s)
	s.spawn_budget = -1e9
	var p := s.players[0]
	p.crit = 0.0
	p.regen = 0.0
	p.facing = PI / 2
	p.level = PlayerState.ULT_LEVEL
	p.bolt_wait = 1e6
	return s


func press(s: RunSim, aim: Vector2, e: bool, r := false) -> void:
	var c := idle()
	c[0].aim = aim
	c[0].cast = e
	c[0].ultimate = r
	s.tick(c)
	s.players[0].bolt_wait = 1e6


func wait(s: RunSim, seconds: float) -> void:
	for k in int(seconds * 60.0):
		s.players[0].bolt_wait = 1e6
		s.tick(idle())


func test_leech() -> void:
	var s := stage(Hero.MAGE)
	var p := s.players[0]
	p.max_hp = 200.0
	p.hp = 150.0
	Upgrades.apply(p, &"drain")
	check(is_equal_approx(p.leech, 0.01) and is_equal_approx(p.leech_top, 1.0), "the passive gives a share and a limit")
	s.horde.spawn(EnemyTypes.BRUTE, Vector2(3, 0), 1e6)
	s.horde.frozen.fill(1e9)
	s.horde._build_grid()
	s.blast(0, &"meteor", Vector2(3, 0), 1.0, 40.0)
	s.tick(idle())
	check(p.leech_left < 0.05 and p.hp > 150.0 and p.hp < 150.1, "at most what the limit has gathered (%.3f)" % p.hp)
	wait(s, 1.1)
	p.hp = 150.0
	s.blast(0, &"meteor", Vector2(3, 0), 1.0, 40.0)
	s.tick(idle())
	check(absf(p.hp - 150.4) < 0.02 and p.healed.get(&"drain", 0.0) > 0.4, "one hundredth of 40 (%.2f)" % p.hp)
	wait(s, 1.1)
	p.hp = 150.0
	s.blast(0, &"meteor", Vector2(3, 0), 1.0, 4000.0)
	s.tick(idle())
	check(absf(p.hp - 151.0) < 0.02, "and never more than one a second (%.2f)" % p.hp)
	p.hp = 40.0
	wait(s, 1.5)
	var low := p.hp
	s.blast(0, &"meteor", Vector2(3, 0), 1.0, 4000.0)
	s.tick(idle())
	check(absf(p.hp - low - 2.0) < 0.03, "twice as much when badly hurt (%.2f)" % (p.hp - low))
	for id: StringName in [&"thirst", &"brim", &"glutton"]:
		Upgrades.apply(p, id)
	p.hp = p.max_hp
	wait(s, 1.2)
	s.blast(0, &"meteor", Vector2(3, 0), 1.0, 4000.0)
	s.tick(idle())
	check(p.shield > 5.0 and p.shield <= p.max_hp * Upgrades.BRIM, "what is too much becomes a shield (%.1f)" % p.shield)
	var might := p.might
	p.stolen = 400.0
	s.tick(idle())
	check(absf(p.might - might - 0.1) < 0.011, "the glutton grows stronger by what he has stolen")
	p.stolen = 1e5
	s.tick(idle())
	check(p.might - might < 0.41, "up to a limit")
	check(RunSim.new(1, [Hero.MAGE]).players[0].leech == 0.0, "nobody steals life without a card")


func test_bloodlord() -> void:
	var s := stage(Hero.BLOODLORD)
	var p := s.players[0]
	p.hp = 40.0
	for k in 5:
		s.horde.spawn(EnemyTypes.BRUTE, Exact.from_angle(k * TAU / 5.0) * 2.4, 1e6)
	s.horde.frozen.fill(1e9)
	s.horde._build_grid()
	Hero.of(Hero.BLOODLORD).shoot(s, 0)
	check(s.threads.size() == 2 and absf(p.hp - 40.0 - 2 * p.lifesteal) < 0.01, "he draws from two and heals by both")
	p.cup = p.cup_needed
	check(Hero.of(Hero.BLOODLORD).passive_on(p), "the full cup shows")
	var before := p.hp
	Hero.of(Hero.BLOODLORD).shoot(s, 0)
	check(s.threads.size() == 7 and absf(p.hp - before - 10 * p.lifesteal) < 0.01 and p.cup == 0.0, "then from everybody, twice as much, and the cup is empty")
	p.hp = p.max_hp
	Hero.of(Hero.BLOODLORD).shoot(s, 0)
	check(p.shield > 0.0 and p.hp == p.max_hp, "in full health it becomes a shield")
	for k in 400:
		Hero.of(Hero.BLOODLORD).shoot(s, 0)
	check(p.shield <= p.max_hp * BloodHero.BRIM + 0.01, "of a quarter of his health at most (%.1f)" % p.shield)
	p.shield = 0.0
	p.hp = 50.0
	p.skill_wait = 0.0
	press(s, Vector2(5, 0), true)
	s.hurt_player(0, 30.0, false, &"horde")
	check(p.hp >= 50.0 and p.pool_left > 1.0, "nobody can touch him in the pool")
	wait(s, 1.0)
	check(p.pool_left > 0.0 and p.pos == Vector2.ZERO and s.horde.slowed[EnemyTypes.BRUTE * Horde.SEG] > s.horde.now, "whoever wades through it is slow")
	wait(s, 1.0)
	s.hurt_player(0, 30.0, false, &"horde")
	check(p.pool_left == 0.0 and p.hp < 50.0 and s.zones.is_empty(), "then he has to come up (%.1f)" % p.hp)
	p.hp = 20.0
	p.ult_wait = 0.0
	press(s, Vector2(3, 0), false, true)
	check(s.zones.size() == 1, "the plague spreads")
	wait(s, BloodHero.PLAGUE_SECONDS + 0.2)
	check(p.hp > 20.0 + 2 * BloodHero.PLAGUE_HEAL and p.healed.has(&"plague"), "and brings their life to him (%.1f)" % p.hp)


func test_exile() -> void:
	var s := stage(Hero.EXILE)
	var p := s.players[0]
	check(p.charge_top == 3, "three strides")
	p.charges = 3
	p.skill_wait = 0.0
	for k in 3:
		s.horde.spawn(EnemyTypes.BRUTE, Vector2(13.5, k * 0.8 - 0.8), 1e6)
	s.horde.hold.fill(1e9)
	var wings: Array[int] = []
	for k in 50:
		press(s, Vector2(40, 0), true)
		if p.wing > 0 and not p.wing in wings:
			wings.append(p.wing)
	check(p.casts == 3 and wings == [1, 2, 3], "one after the other %s" % [wings])
	check(p.pos.x > 7.0 and p.pos.x < 14.0, "they carry %.1f m" % p.pos.x)
	check(p.runes == 3 and p.shield > 0.0, "the blade is loaded, the third shields")
	check(range(3).any(func(k: int) -> bool: return s.horde.frozen[EnemyTypes.BRUTE * Horde.SEG + k] > 0.0), "and stuns")
	s.bolts.count = 0
	Hero.of(Hero.EXILE).shoot(s, 0)
	check(p.runes == 2 and s.bolts.count == 1, "a loaded blow throws a splinter and costs a rune")
	p.runes = 0
	p.hp = p.max_hp
	s.horde.frozen.fill(1e9)
	Hero.of(Hero.EXILE).shoot(s, 0)
	check(s.bolts.count == 1, "an ordinary one does not")
	p.ult_wait = 0.0
	press(s, Vector2(40, 0), false, true)
	check(p.whole_left > 8.0 and p.runes == 3, "the sword is whole")
	wait(s, 8.9)
	s.bolts.count = 0
	wait(s, 0.3)
	check(p.whole_left == 0.0 and s.bolts.count == ExileHero.WIND_ARMS, "when it breaks up it goes out as wind")


func test_rocketeer() -> void:
	var s := stage(Hero.ROCKETEER)
	var p := s.players[0]
	for k in RocketHero.ROCKET_EVERY - 1:
		Hero.of(Hero.ROCKETEER).shoot(s, 0)
	check(range(s.bolts.count).all(func(i: int) -> bool: return s.bolts.buffer[i * 16 + 15] == Bolts.BULLET), "bullets")
	Hero.of(Hero.ROCKETEER).shoot(s, 0)
	check(s.bolts.buffer[(s.bolts.count - 1) * 16 + 15] == Bolts.ROCKET and s.bolts.splash[s.bolts.count - 1] > 1.0, "then the toad spits a rocket")
	s.bolts.count = 0
	for k in int(RocketHero.THRILL_NEEDED):
		Hero.of(Hero.ROCKETEER).on_kill(p)
	check(p.thrill_left > 4.0 and Hero.of(Hero.ROCKETEER).fire_rate(p) > 1.3 and Hero.of(Hero.ROCKETEER).run_speed(p) > p.speed, "kills make him wild")
	wait(s, 5.0)
	check(p.thrill_left == 0.0 and Hero.of(Hero.ROCKETEER).fire_rate(p) == 1.0, "for a while")
	p.skill_wait = 0.0
	press(s, Vector2(6, 0), true)
	check(s.pets.size() == 3 and s.pets.all(func(d: Dictionary) -> bool: return d["kind"] == &"trap"), "three toads")
	wait(s, 2.0)
	check(s.pets.size() == 3, "that wait")
	p.max_hp = 1e6
	p.hp = 1e6
	var fool := s.horde.spawn(EnemyTypes.BRUTE, s.pets[1]["at"], 1e6)
	wait(s, 0.3)
	check(s.pets.size() == 2 and s.horde.hp[fool] < 1e6 and s.horde.frozen[fool] > s.horde.now, "until somebody steps on one")
	wait(s, 10.0)
	check(s.pets.is_empty(), "the others do not stay for ever")
	p.ult_wait = 0.0
	var life := s.horde.hp[fool]
	press(s, Vector2(s.horde.px[fool], s.horde.pz[fool]), false, true)
	check(s.fuses.size() == 1, "the king of toads is on his way")
	s.horde.frozen[fool] = s.horde.now + 9.0
	wait(s, 1.6)
	check(s.fuses.is_empty() and s.horde.hp[fool] < life - p.king_damage, "and lands")


func test_warden() -> void:
	var s := stage(Hero.WARDEN)
	var p := s.players[0]
	var armor := p.armor
	for k in LanternHero.SOUL_NEEDED * 2:
		Hero.of(Hero.WARDEN).on_kill(p)
	check(p.soul == 2 and is_equal_approx(p.armor, armor + 2 * LanternHero.SOUL_ARMOR) and p.might > 1.0, "every thirteenth dead gives a soul")
	var sum := 0.0
	for a: Array in Care.armor(p):
		sum += a[1]
	check(is_equal_approx(sum, p.armor), "the table of armour still adds up")
	for k in LanternHero.SOUL_NEEDED * 100:
		Hero.of(Hero.WARDEN).on_kill(p)
	check(p.soul == LanternHero.SOUL_TOP, "sixty at most")
	var far: Array[int] = []
	for k in 4:
		far.append(s.horde.spawn(EnemyTypes.GRUNT, Vector2(3.0 + k * 1.6, 0), 1e6))
	var aside := s.horde.spawn(EnemyTypes.GRUNT, Vector2(4, 6), 1e6)
	p.skill_wait = 0.0
	press(s, Vector2(9, 0), true)
	wait(s, 0.6)
	check(far.all(func(j: int) -> bool: return Vector2(s.horde.px[j], s.horde.pz[j]).distance_to(p.pos) < 3.0 and s.horde.hp[j] < 1e6), "the hook brings the whole line %s" % [far.map(func(j: int) -> float: return snappedf(s.horde.px[j], 0.1))])
	check(s.horde.hp[aside] == 1e6 and p.shield >= 4 * LanternHero.HOOK_SHIELD - 0.01, "nobody else, and shields him")
	s.horde.clear()
	s.horde._build_grid()
	p.ult_wait = 0.0
	press(s, Vector2(9, 0), false, true)
	var inside := s.horde.spawn(EnemyTypes.GRUNT, Vector2(1.5, 0), 1e6)
	var crossing := s.horde.spawn(EnemyTypes.GRUNT, Vector2(p.wall_radius, 0), 1e6)
	wait(s, 0.3)
	check(s.horde.hp[crossing] < 1e6 and s.horde.hp[inside] == 1e6 and s.horde.slowed[crossing] > s.horde.now, "who stands in a wall burns, who is inside does not")
	var once := s.horde.hp[crossing]
	wait(s, 0.3)
	check(s.horde.hp[crossing] == once, "not all the time")


func test_chronist() -> void:
	var s := stage(Hero.CHRONIST)
	var p := s.players[0]
	var foe := s.horde.spawn(EnemyTypes.BRUTE, Vector2(5, 0), 1e6)
	s.horde._build_grid()
	Hero.of(Hero.CHRONIST).shoot(s, 0)
	check(s.fuses.size() == 1 and s.horde.hp[foe] == 1e6, "a bomb ticks")
	s.horde.hold[foe] = 1e6
	wait(s, 1.0)
	check(s.horde.hp[foe] < 1e6 and p.sand > 0.0 and s.fuses.is_empty(), "then it goes off and fills the hourglass")
	p.sand = TimeHero.SAND_NEEDED
	p.skill_wait = 5.0
	p.ult_wait = 9.0
	s.tick(idle())
	check(p.skill_wait < 3.5 and p.ult_wait < 7.5 and p.sand == 0.0, "when it turns E and R come sooner")
	p.skill_wait = 0.0
	press(s, Vector2(1, 0), true)
	wait(s, 0.4)
	check(p.warp_left > 0.0 and p.haste > 1.2, "in the warp we are quick")
	wait(s, 5.0)
	check(p.warp_left <= 0.0 and p.haste < 1.01, "afterwards no longer")
	wait(s, 4.2)
	p.hp = 90.0
	p.trace.clear()
	wait(s, 4.2)
	p.hp = 90.0
	var was := p.pos
	p.trace.fill(Vector3(was.x, 90.0, was.y))
	p.pos = Vector2(8, 3)
	p.hp = 20.0
	p.ult_wait = 0.0
	press(s, Vector2(1, 0), false, true)
	check(p.pos.distance_to(was) < 0.3 and absf(p.hp - 90.0) < 0.5, "back where he was, with the health he had (%s, %.1f)" % [p.pos, p.hp])
	s.hurt_player(0, 50.0, false, &"horde")
	check(p.hp > 89.0, "and for a moment nobody can touch him")


func test_rewind_in_a_party() -> void:
	var s := RunSim.new(7, [Hero.CHRONIST, Hero.MAGE, Hero.ARCHER, Hero.WARRIOR])
	hush(s)
	s.spawn_budget = -1e9
	for p in s.players:
		p.level = PlayerState.ULT_LEVEL
		p.regen = 0.0
		p.hp = p.max_hp
	s.players[2].pos = Vector2(30, 0)
	for k in 260:
		s.tick(idle(4))
	s.players[1].hp = 20.0
	s.players[2].hp = 20.0
	s.players[3].hp = 0.0
	s.players[3].alive = false
	s.players[3].returns_in = 99.0
	s.players[0].ult_wait = 0.0
	var c := idle(4)
	c[0].ultimate = true
	var before := s.players[1].pos
	s.tick(c)
	check(absf(s.players[1].hp - lerpf(20.0, s.players[1].max_hp, 0.6)) < 0.5 and s.players[1].pos.distance_to(before) < 0.1, "a friend beside him gets his health back, but stays where he is")
	check(s.players[2].hp < 21.0 and not s.players[3].alive, "one far away or down does not")
	check(s.players[0].healed_friends > 30.0, "and the table says who did it")


func test_seer() -> void:
	var s := stage(Hero.SEER)
	var p := s.players[0]
	p.hp = 50.0
	var line: Array[int] = []
	for k in 3:
		line.append(s.horde.spawn(EnemyTypes.BRUTE, Vector2(2.5 + k * 0.9, 0), 1e6))
	s.horde._build_grid()
	Hero.of(Hero.SEER).shoot(s, 0)
	check(s.slams.size() == 1 and p.hp > 50.0 and p.tide_hits > 0.0, "an arm comes down, heals and counts")
	p.tide_hits = SeaHero.TIDE_NEEDED
	wait(s, 0.5)
	check(s.pets.size() == 1 and s.pets[0]["kind"] == &"tentacle", "then one stays")
	s.slams.clear()
	Hero.of(Hero.SEER).shoot(s, 0)
	check(s.slams.size() == 2, "and strikes along with her")
	p.hp = p.max_hp
	s.horde.frozen.fill(1e9)
	for k in 6:
		p.tide_hits = SeaHero.TIDE_NEEDED
		s.tick(idle())
	check(s.pets.size() == SeaHero.STANDING, "never more than three")
	p.skill_wait = 0.0
	press(s, Vector2(4, 0), true)
	check(s.pets.size() == SeaHero.STANDING + 1 and s.slams.size() >= SeaHero.STANDING, "E plants another and calls them all")
	p.tide_hits = 0.0
	wait(s, 16.0)
	check(s.pets.is_empty(), "they sink again")
	s.horde.clear()
	s.horde.spawn(EnemyTypes.BRUTE, Vector2(4, 0), 1e6)
	s.horde.frozen.fill(1e9)
	p.ult_wait = 0.0
	press(s, Vector2(4, 0), false, true)
	check(s.pets.size() == p.kraken_arms, "the kraken wakes")
	var dealt: float = s.horde.tally[Arsenal.index(&"kraken")]
	wait(s, 3.0)
	check(s.horde.tally[Arsenal.index(&"kraken")] > dealt, "and strikes without being told")


func test_barbarian() -> void:
	var s := RunSim.new(7, [Hero.BARBARIAN])
	hush(s)
	var p := s.players[0]
	var calm := Hero.of(Hero.BARBARIAN).pace(p)
	p.hp = p.max_hp * 0.2
	check(Hero.of(Hero.BARBARIAN).pace(p) > calm * 1.4, "the less health, the faster he strikes")
	p.regen = 0.0
	for k in 5:
		s.horde.spawn(EnemyTypes.BRUTE, Vector2(1.5, k * 0.6 - 1.2), 1e6)
	s.horde._build_grid()
	p.facing = PI / 2
	var hp := p.hp
	Hero.of(Hero.BARBARIAN).shoot(s, 0)
	check(p.hp > hp, "every hit gives some of it back")
	p.level = PlayerState.ULT_LEVEL
	var c := idle()
	c[0].ultimate = true
	s.tick(c)
	for k in 60:
		p.safe_left = 0.0
		s.hurt_player(0, 1e5)
		s.tick(idle())
	check(p.alive and p.hp >= 1.0, "nothing kills him in his wrath")
	for k in 60 * 6:
		p.hp = maxf(p.hp, 5.0)
		s.tick(idle())
	p.safe_left = 0.0
	s.hurt_player(0, 1e5)
	check(not p.alive, "until it ends")
	s = RunSim.new(7, [Hero.BARBARIAN])
	hush(s)
	p = s.players[0]
	p.bolt_damage = 0.0
	var foe := s.horde.spawn(EnemyTypes.BRUTE, Vector2(7, 1), 1e6)
	c = idle()
	c[0].cast = true
	c[0].aim = Vector2(6, 0)
	s.tick(c)
	for k in int(BarbarianHero.GATHER * 60.0) - 1:
		s.tick(idle())
	check(p.pos.length() < 0.01 and p.dash_left == 0.0, "first he crouches where he is")
	p.safe_left = 0.0
	var fresh := p.hp
	s.hurt_player(0, struck(10.0))
	check(absf(fresh - p.hp - 10.0 * (1.0 - BarbarianHero.GATHER_SHARE)) < 0.01, "and takes half of what hits him (%.1f)" % (fresh - p.hp))
	for k in 32:
		s.tick(idle())
	check(absf(p.pos.x - 6.0) < 0.5 and s.horde.hp[foe] < 1e6, "he lands where the cursor was and the ground breaks (%.1f m)" % p.pos.x)


## The mage's dead leave in their own way: light from the missiles, thrown out of the crater and burning from the meteor.
func test_mage_deaths() -> void:
	var s := quiet_sim()
	var h := s.horde
	s.players[0].bolt_damage = 0.0
	s.spawn_budget = -1e6
	var sign := func(i: int) -> float: return fposmod(h.buffers[i / Horde.SEG][(i % Horde.SEG) * Horde.STRIDE + 16], 1.0)
	var at := Vector2(6, 0)
	var who: Array[int] = []
	for k in 6:
		who.append(h.spawn([EnemyTypes.GRUNT, EnemyTypes.RUNNER][k % 2], at + Exact.from_angle(k * 1.05) * 1.2, 5.0))
	var tough := h.spawn(EnemyTypes.BRUTE, at + Vector2(0, 2.0), 1e6)
	var light := h.spawn(EnemyTypes.GRUNT, Vector2(-8, 0), 5.0)
	var plain := h.spawn(EnemyTypes.GRUNT, Vector2(-8, 4), 5.0)
	h._build_grid()
	h.source = Arsenal.index(&"missiles")
	h.damage(light, 50.0, Vector2.ZERO, 0)
	h.source = Arsenal.index(&"frost")
	h.damage(plain, 50.0, Vector2.ZERO, 0)
	check(sign.call(light) == 0.125 and sign.call(plain) == 0.0, "a missile turns him into light, others lie down %s %s" % [sign.call(light), sign.call(plain)])
	var near := who.map(func(i: int) -> float: return Vector2(h.px[i], h.pz[i]).distance_to(at))
	s.meteors.append({"at": at, "lands": 0.0, "radius": 3.0, "damage": 200.0, "by": 0})
	s.tick(idle())
	check(who.all(func(i: int) -> bool: return h.state[i] == Horde.DYING and sign.call(i) == 0.75), "the meteor throws whom it kills, and he burns %s" % [who.map(sign)])
	check(h.state[tough] == Horde.ALIVE and sign.call(tough) == 0.0 and h.lands[tough] == 0.0, "whoever lives stays where he is")
	for k in 30:
		s.tick(idle())
	check(range(6).all(func(n: int) -> bool: return h.state[who[n]] != Horde.DYING or Vector2(h.px[who[n]], h.pz[who[n]]).distance_to(at) > near[n] + 1.0), "out of the crater")


## Auto aim with a weapon that takes its time: he turns while he lifts it, and never in the middle of the blow.
func test_heavy_auto_aim() -> void:
	var s := RunSim.new(7, [Hero.BARBARIAN])
	hush(s)
	s.spawn_budget = -1e9
	var p := s.players[0]
	p.max_hp = 1e7
	p.hp = 1e7
	p.safe_left = 1e6
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var jumps := 0
	var slips := 0
	var blows := 0
	var missed := 0
	var was := p.facing
	for k in 60 * 40:
		while s.horde.alive < 9:
			s.horde.spawn(EnemyTypes.GRUNT, p.pos + Exact.from_angle(rng.randf() * TAU) * (3.0 + rng.randf() * 7.0), 60.0)
		var c := idle()
		c[0].auto_aim = true
		c[0].move = Exact.from_angle(floorf(k / 25.0) * 2.1)          # he runs somewhere else all the time
		p.xp = 0
		s.phase = RunSim.Phase.PLAYING
		var dragged := p.bolt_wait > p.bolt_interval - Hero.of(p.hero).drag(p) + 0.05
		s.tick(c)
		var turn := absf(wrapf(p.facing - was, -PI, PI))
		jumps += int(turn > RunSim.AIM_TURN * RunSim.TICK * 1.01)
		slips += int(turn > 0.0 and dragged)
		was = p.facing
		for w in s.swings:
			blows += 1
			missed += int(int(w["hits"]) == 0)
	check(jumps == 0 and slips == 0, "he never turns at once, and not at all while the axe drags him (%d, %d)" % [jumps, slips])
	check(blows > 15 and missed * 6 < blows, "and hits somebody (%d blows, %d at nobody)" % [blows, missed])
	# Nobody there: the axe waits. Somebody comes: it is lifted first, and falls when he is in reach.
	s = RunSim.new(7, [Hero.BARBARIAN])
	hush(s)
	s.spawn_budget = -1e9
	p = s.players[0]
	var alone := idle()
	alone[0].auto_aim = true
	for k in 120:
		s.tick(alone)
	check(p.strikes == 0 and absf(p.bolt_wait - Hero.of(p.hero).windup(p)) < 0.03, "alone he swings at nobody")
	var foe := s.horde.spawn(EnemyTypes.BRUTE, p.pos + Vector2(0, -12), 1e6)
	var took := 0
	var near := 99.0
	while p.strikes == 0 and took < 600:
		s.tick(alone)
		took += 1
		near = Vector2(s.horde.px[foe], s.horde.pz[foe]).distance_to(p.pos) if s.swings.is_empty() else near
	check(near < p.aim_range + 0.5 and s.horde.hp[foe] < 1e6, "the first who comes runs into it (%.1f m, after %d ticks)" % [near, took])


func test_necromancer() -> void:
	var s := RunSim.new(7, [Hero.NECROMANCER])
	hush(s)
	var p := s.players[0]
	p.wisdom = 0.0                     # no cards in between
	p.max_hp = 1e6
	p.hp = 1e6
	for k in 16:
		Hero.of(Hero.NECROMANCER).on_kill(p)
	s.tick(idle())
	check(s.pets.size() == 1 and s.pets[0]["kind"] == &"bones", "sixteen kills raise a skeleton")
	p.bolt_damage = 20.0
	p.bolt_wait = 1e6
	var foe := s.horde.spawn(EnemyTypes.BRUTE, p.pos + Vector2(5, 0), 1e6)
	for k in 60 * 5:
		s.tick(idle())
	check(s.horde.hp[foe] < 1e6, "and it fights on its own")
	p.dead = 1000
	for k in 60 * 3:
		s.tick(idle())
		p.dead = 1000
	check(s.pets.size() == NecromancerHero.GUARDS, "never more than %d" % NecromancerHero.GUARDS)
	p.dead = 0
	for k in 60 * 20:
		p.dead = 0
		s.tick(idle())
	check(s.pets.is_empty(), "and in the end they crumble")
	p.level = PlayerState.ULT_LEVEL
	var c := idle()
	c[0].ultimate = true
	s.tick(c)
	check(s.pets.size() == p.army_count, "the army rises all at once")
	s = RunSim.new(7, [Hero.NECROMANCER])
	hush(s)
	var side := s.horde.spawn(EnemyTypes.BRUTE, Vector2(-5, 9), 1e6)
	s.horde._build_grid()
	s.players[0].facing = 0.0
	Hero.of(Hero.NECROMANCER).shoot(s, 0)
	for k in 90:
		s.bolts.tick(RunSim.TICK, s.horde, s.players)
	check(s.horde.hp[side] < 1e6, "his souls find somebody who stands aside")


func test_shaman() -> void:
	var s := RunSim.new(7, [Hero.SHAMAN])
	hush(s)
	var p := s.players[0]
	var foes := PackedInt32Array()
	for k in 5:
		foes.append(s.horde.spawn(EnemyTypes.BRUTE, Vector2(0, 5 + k * 3.0), 1e6))
	s.horde._build_grid()
	p.facing = 0.0
	Hero.of(Hero.SHAMAN).shoot(s, 0)
	var struck := 0
	for i in foes:
		struck += 1 if s.horde.hp[i] < 1e6 else 0
	check(struck == p.chain_jumps + 1, "lightning leaps on from the first enemy (%d struck)" % struck)
	p.bolt_damage = 0.0
	var c := idle()
	c[0].cast = true
	c[0].aim = Vector2(8, 0)
	for k in 60 * 9:
		p.hp = p.max_hp
		s.tick(c)
	check(s.pets.size() == p.totem_count and s.pets[0]["kind"] == &"totem" and s.horde.tally[Arsenal.index(&"totem")] > 0.0, "a totem stands and strikes, a new one replaces it")
	p.totem_count = 2
	for k in 60 * 9:
		p.hp = p.max_hp
		s.tick(c)
	check(s.pets.size() == 2, "later two may stand")
	var before := s.horde.tally[Arsenal.index(&"chain")]
	p.bolt_damage = 20.0
	p.spirits = p.spirits_needed
	s.horde.spawn(EnemyTypes.BRUTE, p.pos + Vector2(2, 0), 1e6)
	s.horde._build_grid()
	s.tick(idle())
	check(p.spirits < 10 and s.horde.tally[Arsenal.index(&"chain")] > before, "the ancestors shake the ground")


func test_druid() -> void:
	var s := RunSim.new(7, [Hero.DRUID, Hero.MAGE])
	hush(s)
	var p := s.players[0]
	var friend := s.players[1]
	friend.pos = Vector2(-30, -30)
	for q in s.players:
		q.regen = 0.0
	for k in 22:
		Hero.of(Hero.DRUID).on_kill(p)
	s.tick(idle(2))
	check(s.loot.items.size() == 1 and s.loot.items[0]["kind"] == Loot.FLOWER, "a flower opens after 22 kills")
	friend.hp = 50.0
	friend.pos = s.loot.items[0]["at"]
	s.tick(idle(2))
	check(friend.hp > 55.0 and s.loot.items.is_empty(), "and heals a friend who steps on it")
	friend.pos = Vector2(-40, -40)
	p.bolt_wait = 1e6
	friend.bolt_wait = 1e6
	p.max_hp = 1e6
	p.hp = 1e6
	var foe := s.horde.spawn(EnemyTypes.GRUNT, p.pos + Vector2(9, 0), 1e6)
	var c := idle(2)
	c[0].cast = true
	c[0].aim = p.pos + Vector2(9, 0)
	s.tick(c)
	var from := s.horde.px[foe]
	for k in 60 * 2:
		p.bolt_wait = 1e6
		s.tick(idle(2))
	check(absf(s.horde.px[foe] - from) < 0.6 and s.horde.hp[foe] < 1e6, "roots hold and hurt (%.2f m)" % absf(s.horde.px[foe] - from))
	p.level = PlayerState.ULT_LEVEL
	c = idle(2)
	c[0].ultimate = true
	s.tick(c)
	check(p.bear_left > 0.0 and p.shield > p.max_hp * 0.5, "the bear has a thick hide")
	for k in 60 * 9:
		s.tick(idle(2))
	check(p.bear_left == 0.0 and p.shield == 0.0, "and becomes a man again")


## The table after a run: who healed and who was spared how much, and by what.
func test_care_health() -> void:
	var s := RunSim.new(7, [Hero.PRIEST, Hero.MAGE], [[0, 0, 0, 5], []])
	hush(s)
	var p := s.players[0]
	var friend := s.players[1]
	Upgrades.apply(p, &"regen")
	Upgrades.apply(p, &"regen")
	p.hp = 40.0
	for k in 60:
		s.tick(idle(2))
	check(absf(p.healed[&"regen"] - 1.2) < 0.01 and absf(p.healed[&"born_regen"] - 0.5) < 0.01 and absf(p.healed[&"smith_regen"] - 0.5) < 0.01, "health per second is split between card, class and blacksmith %s" % p.healed)
	check(absf(Report.care_total(p.healed) - (p.hp - 40.0)) < 0.001, "and adds up to what was gained")
	p.healed.clear()
	p.hp = p.max_hp
	friend.hp = friend.max_hp - 5.0
	friend.regen = 0.0
	p.regen = 0.0
	friend.pos = p.pos + Vector2(2, 0)
	p.faith = p.faith_needed
	s.tick(idle(2))
	check(absf(p.healed[Care.PASSIVE] - 5.0) < 0.001 and absf(p.healed_friends - 5.0) < 0.001 and friend.healed.is_empty(), "only what was missing counts, and it counts for the healer")
	friend.hp = 10.0
	s.loot.drop(s, Loot.FLOWER, friend.pos, 0, Care.PASSIVE)
	s.loot.drop(s, Loot.POTION, friend.pos)
	s.tick(idle(2))
	check(absf(p.healed_friends - 5.0 - friend.max_hp * Loot.FLOWER_HEAL) < 0.001 and absf(friend.healed[&"potion"] - friend.max_hp * Loot.POTION_HEAL) < 0.001, "a flower counts for the druid, a potion for whoever picks it up")
	s = RunSim.new(7, [Hero.WARRIOR])
	hush(s)
	p = s.players[0]
	p.lifesteal = 0.08
	p.rage_left = 5.0
	p.hp = 50.0
	s.horde.spawn(EnemyTypes.BRUTE, p.pos + Vector2(1.5, 0), 1e6)
	s.horde._build_grid()
	Hero.of(Hero.WARRIOR).shoot(s, 0)
	check(absf(p.healed[&"blade"] - 0.08) < 0.001 and absf(p.healed[Care.PASSIVE] - WarriorHero.RAGE_HEAL) < 0.001, "a raging swing heals by the sword and by the passive %s" % p.healed)


func test_care_damage() -> void:
	var s := quiet_sim(2)
	var p := s.players[0]
	p.max_hp = 200.0
	p.hp = 200.0
	Upgrades.apply(p, &"armor")
	Upgrades.apply(p, &"armor")
	Upgrades.apply(p, &"bulwark")
	s.hurt_player(0, struck(16.0))
	check(absf(p.hp - 192.0) < 0.001 and absf(p.warded[&"armor"] - 3.0) < 0.001 and absf(p.warded[&"bulwark"] - 5.0) < 0.001, "armour is split between what gave it %s" % p.warded)
	p.warded.clear()
	s.hurt_player(0, 10.0, true)
	check(absf(p.hp - 182.0) < 0.001 and p.warded.is_empty(), "where armour does not help it gets no credit")
	p.armor = 0.0
	p.ranks.clear()
	p.shield_to(10.0, &"trail")
	p.shield_to(maxf(p.shield, 50.0), &"bear")
	p.shield_until = INF
	s.hurt_player(0, struck(30.0))
	check(p.hp == 182.0 and absf(p.shield - 20.0) < 0.001 and p.warded[&"trail"] == 10.0 and absf(p.warded[&"bear"] - 20.0) < 0.001, "a shield made of two is used up in turn %s" % p.warded)
	var other := quiet_sim(2)
	check(Snapshot.load_into(other, Snapshot.save(s)) and other.players[0].warded == p.warded and other.players[0].shield_parts == p.shield_parts, "a friend who comes back knows all of it")
	s.hurt_player(0, struck(50.0))
	check(absf(p.hp - 152.0) < 0.001 and p.shield == 0.0 and p.shield_parts.is_empty() and p.warded[&"bear"] == 40.0, "and breaks")
	p.guard_left = 5.0
	s.hurt_player(0, struck(10.0))
	check(absf(p.warded[&"roar"] - 10.0 * WarriorHero.GUARD_SHARE) < 0.001, "the challenge takes its share")
	p.guard_left = 0.0
	p.ice_ready = true
	s.hurt_player(0, struck(30.0))
	check(absf(p.warded[&"icearmor"] - 30.0) < 0.001, "the ice armour swallows a whole blow")
	p.safe_left = 0.0
	p.shelter(2.0, &"miracle", 1)
	p.shelter(0.1, &"dance", 0)
	s.hurt_player(0, struck(12.0))
	check(s.players[1].warded[&"miracle"] == 12.0 and s.players[1].warded_friends == 12.0 and not p.warded.has(&"dance"), "a friend's protection counts for him")
	p.safe_left = 0.0
	p.dash_left = 0.1
	s.hurt_player(0, struck(12.0))
	check(p.warded[Arsenal.HERO_SKILL[p.hero]] == 12.0, "a dash dodges")
	p.dash_left = 0.0
	p.wrath_left = 1.0
	s.hurt_player(0, 1e6)
	check(p.hp == 1.0 and p.warded[&"wrath"] == p.max_hp, "one blow never counts for more than a life")
	p.wrath_left = 0.0
	s.get_up(0)
	var before := Report.care_total(p.warded)
	s.hurt_player(0, struck(12.0))
	check(Report.care_total(p.warded) == before, "the pause after getting up is nobody's merit")


func test_dice_and_locks() -> void:
	var s := RunSim.new(3, [Hero.MAGE], [Perks.pack([], [&"golem", &"slot5"])])
	var p := s.players[0]
	check(&"boomerang" in p.locked and not &"golem" in p.locked and p.passive_slots == Arsenal.PASSIVE_SLOTS - 1, "locks travel with the player")
	check(not Upgrades.allowed(p, &"boomerang") and Upgrades.allowed(p, &"golem"), "what is locked is never offered")
	hush(s)
	p.rerolls = 1
	p.pending_levels = 1
	s._offer_levels()
	var before := p.offers.duplicate()
	var picks := p.picks
	s.choose(0, RunSim.REROLL - 1)
	check(p.offers.size() == 3 and p.offers != before and p.rerolls == 0 and p.picks == picks + 1, "the dice bring other cards")
	before = p.offers.duplicate()
	s.choose(0, RunSim.REROLL - 1)
	check(p.offers == before, "but only as often as allowed")


func test_maps_and_rocks() -> void:
	for map in Maps.LIST.size():
		var s := RunSim.new(5, [Hero.MAGE], [], 0, map)
		var again := RunSim.new(6, [Hero.MAGE], [], 0, map)
		var rocks := s.horde.terrain.rocks
		check(rocks.size() > 8 and rocks == again.horde.terrain.rocks, "%s has the same rocks for everyone (%d)" % [Maps.LIST[map]["name"], rocks.size()])
		var free := true
		for f in s.loot.wells:
			free = free and s.horde.terrain.push(f, 0.5) == f
		check(free, "and none on a fountain")
		var tight := INF
		for i in rocks.size():
			for j in range(maxi(i + 1, s.horde.terrain.loose), rocks.size()):
				tight = minf(tight, Vector2(rocks[i].x, rocks[i].y).distance_to(Vector2(rocks[j].x, rocks[j].y)) - rocks[i].z - rocks[j].z)
		check(tight > 0.9 and s.horde.terrain.loose >= 5, "room to pass everywhere (%.2f m), %d loose rocks" % [tight, s.horde.terrain.loose])
		# A crowd runs right through every place and nobody stays behind.
		for site: Dictionary in Maps.SITES[map]:
			var at: Vector2 = site["at"]
			if at == Vector2.ZERO:
				continue
			var way := at.normalized()
			var walk := RunSim.new(5, [Hero.MAGE], [], 0, map)
			hush(walk, true)
			walk.spawn_budget = -1e9
			var goal := walk.players[0]
			goal.bolt_damage = 0.0
			goal.max_hp = 1e9
			goal.hp = 1e9
			var home := walk.horde.terrain.push(at - way * 15.0, 1.0)
			for n in 24:
				walk.horde.spawn(EnemyTypes.GRUNT, at + way * 11.0 + way.orthogonal() * (n - 11.5) * 0.7, 1e9)
			walk.horde.spawn(EnemyTypes.WARLORD, at + way * 11.0, 1e9)
			for k in 60 * 24:
				goal.pos = home
				goal.hp = 1e9
				walk.tick(idle())
			var late := 0
			for t in Horde.TYPES:
				for i in range(t * Horde.SEG, t * Horde.SEG + walk.horde.count[t]):
					if walk.horde.state[i] == Horde.ALIVE and Vector2(walk.horde.px[i], walk.horde.pz[i]).distance_to(home) > 8.5:
						late += 1
			check(late == 0, "nobody gets stuck in %s (%d of 25)" % [site["model"], late])
	var s := RunSim.new(5, [Hero.MAGE])
	hush(s)
	s.horde.terrain = Terrain.new(0, [])
	var rock: Vector3 = s.horde.terrain.rocks[0]
	var p := s.players[0]
	p.bolt_damage = 0.0
	p.pos = Vector2(rock.x - rock.z - 3.0, rock.y + 0.1)
	var c := idle()
	c[0].move = Vector2.RIGHT
	var closest := INF
	for k in 90:
		s.tick(c)
		closest = minf(closest, p.pos.distance_to(Vector2(rock.x, rock.y)))
	check(closest >= rock.z + 0.2, "nobody walks through a rock (%.2f m from the middle of %.2f)" % [closest, rock.z])
	p.pos = Vector2(rock.x + rock.z + 4.0, rock.y)
	p.max_hp = 1e6
	p.hp = 1e6
	var foe := s.horde.spawn(EnemyTypes.GRUNT, Vector2(rock.x - rock.z - 4.0, rock.y), 1e6)
	closest = INF
	for k in 60 * 12:
		s.tick(idle())
		closest = minf(closest, Vector2(s.horde.px[foe], s.horde.pz[foe]).distance_to(Vector2(rock.x, rock.y)))
	check(closest >= rock.z and Vector2(s.horde.px[foe], s.horde.pz[foe]).distance_to(p.pos) < 2.5, "enemies find their way around it")


func test_structures() -> void:
	var s := quiet_sim()
	s.structure.ready_at.fill(0.0)
	var p := s.players[0]
	p.hp = 10.0
	p.pos = Vector2(1, 0)
	for k in 60 * 4:
		s.tick(idle())
	check(p.hp > 10.0 + p.max_hp * 0.45 and s.structure.ready_at[0] > s.time, "the great fountain heals and then rests")
	s = RunSim.new(7, [Hero.MAGE], [], 0, Maps.VAULT)
	hush(s)
	s.structure.ready_at.fill(0.0)
	p = s.players[0]
	p.pos = Structure.SPOTS[Maps.VAULT][0]
	p.bolt_damage = 0.0
	var foe := s.horde.spawn(EnemyTypes.BRUTE, p.pos + Vector2(15, 0), 1e6)
	for k in 60 * 3:
		s.tick(idle())
	check(s.horde.now < s.horde.frozen[foe], "the ice rune freezes the horde")
	s = RunSim.new(7, [Hero.MAGE], [], 0, Maps.DESERT)
	hush(s)
	p = s.players[0]
	p.max_hp = 1e6
	p.hp = 1e6
	p.pos = Vector2(20, 0)
	s.loot.drop(s, Loot.POWDER, p.pos)
	s.tick(idle())
	check(p.carrying == &"powder", "a powder keg is picked up")
	p.pos = Vector2(1, 0)
	s.tick(idle())
	check(p.carrying == &"" and s.structure.firing_until > s.time, "and feeds the trebuchet")
	p.bolt_damage = 0.0
	foe = s.horde.spawn(EnemyTypes.BRUTE, Vector2(8, 0), 1e6)
	for k in 60 * 5:
		s.tick(idle())
	check(s.horde.hp[foe] < 1e6, "which throws rocks at them")


## Every great structure wakes up after a while of standing on it, does what it is for, in the name of who woke it, and rests.
func test_new_structures() -> void:
	for map: int in [Maps.ISLES, Maps.HARBOUR, Maps.WOOD, Maps.GEARS, Maps.CATHEDRAL]:
		var s := RunSim.new(7, [Hero.MAGE, Hero.PRIEST], [], 0, map)
		hush(s)
		s.structure.ready_at.fill(0.0)
		var name: String = Maps.LIST[map]["name"]
		var spot: Vector2 = s.structure.spots()[0]
		var p := s.players[1]
		for q in s.players:
			q.bolt_damage = 0.0
			q.max_hp = 1e6
			q.hp = 1e6
		s.players[0].pos = spot + Vector2(9, 4)
		p.pos = spot
		var foes: Array[int] = []
		for n in 12:
			foes.append(s.horde.spawn(EnemyTypes.BRUTE, spot + Vector2.from_angle(n * TAU / 12.0) * 14.0, 1e6))
		var woke := -1.0
		var hurt := 0
		var held := 0
		var flew := 0.0
		for k in 60 * 16:
			if s.time >= s.structure.ready_at[0] and woke < 0.0:
				p.pos = spot
			s.tick(idle(2))
			if s.structure.ready_at[0] > 0.0 and woke < 0.0:
				woke = s.time
			if woke >= 0.0:
				flew = maxf(flew, p.pos.distance_to(spot))
				held = maxi(held, foes.filter(func(j: int) -> bool: return s.horde.now < s.horde.hold[j] - 0.5).size())
		hurt = foes.filter(func(j: int) -> bool: return s.horde.hp[j] < 1e6).size()
		check(woke > 0.0 and woke < Structure.NEED[map] + 0.3, "%s: it wakes after %.1f s (%.1f)" % [name, Structure.NEED[map], woke])
		check(s.structure.ready_at[0] > woke + Structure.REST[map] - 0.2, "%s: and rests" % name)
		match map:
			Maps.ISLES: check(flew > 12.0 and s.horde.terrain.edge(p.pos) < 0.0, "the gate throws people over the clouds (%.0f m)" % flew)
			Maps.WOOD: check(held > 9, "the fairies make them dance (%d)" % held)
			Maps.CATHEDRAL: check(hurt > 9 and held > 9, "the bell hurts them and holds them (%d, %d)" % [hurt, held])
			_: check(hurt > 3, "%s: what goes round hurts them (%d)" % [name, hurt])
		if map == Maps.HARBOUR or map == Maps.GEARS or map == Maps.CATHEDRAL:
			check(s.horde.tally[Horde.SOURCES + Arsenal.index({Maps.HARBOUR: &"lighthouse", Maps.GEARS: &"clockhand", Maps.CATHEDRAL: &"greatbell"}[map])] > 0.0, "%s: in the name of who woke it" % name)


## A trial just begun at (0, -20) with this party and no horde, everybody at the tower with 1000 health, but one may be `away`.
func trial(kind: int, people: int, armor := 0.0, away := -1) -> RunSim:
	var s := quiet_sim(people)
	s.spawn_budget = -1e9
	s.time = 100.0
	s.quest = Quest.new(Quest.Family.TRIAL, kind, Vector2(0, -20), s.time)
	for p in s.players:
		p.max_hp = 1000.0
		p.hp = 1000.0
		p.regen = 0.0
		p.armor = armor
		p.bolt_damage = 0.0
		p.pos = s.quest.tower
	if away >= 0:
		s.players[away].pos = Vector2(0, 30)
	for k in 60 * 3:
		if s.quest.taken:
			break
		s.tick(idle(people))
	if kind != Quest.SLAYER:
		s.horde.scatter()
	return s


## Everybody is kept where he is.
func wait_at(s: RunSim, places: Array[Vector2], seconds: float) -> void:
	for k in int(60 * seconds):
		for i in places.size():
			s.players[i].pos = places[i]
		s.tick(idle(s.players.size()))


func test_trials_in_a_party() -> void:
	var s := trial(Quest.WAVE, 3, 12.0)
	var far := Vector2(0, 30)
	wait_at(s, [Vector2(0, -12), Vector2(6, -20), far], 9.0)
	check(s.trials_done == 1 and s.players[2].hp == 1000.0, "one who got away wins the wave for all")
	check(s.players[0].hp == 500.0 and s.players[1].hp == 500.0, "and it took half of the others' health, once (%.0f, %.0f)" % [s.players[0].hp, s.players[1].hp])
	s = trial(Quest.WAVE, 2)
	wait_at(s, [Vector2(0, -12), Vector2(6, -20)], 4.0)
	check(s.trials_done == 0 and s.quest == null and s.players.all(func(p: PlayerState) -> bool: return p.alive), "when it catches everybody the trial is lost, not their lives")
	for kind: int in [Quest.SIEGE, Quest.CHAIN]:
		var name: String = Quest.NAMES[kind]
		s = trial(kind, 3, 0.0, 2)
		wait_at(s, [s.quest.tower, s.quest.tower + Vector2(0, 14), Vector2(0, 30)], 6.0)
		check(s.players[1].hp < 700.0 and s.players[2].hp == 1000.0, "%s: who stood near burns outside, a friend across the map does not (%.0f, %.0f)" % [name, s.players[1].hp, s.players[2].hp])
		s.players[0].pos = s.quest.points[0]
		s.players[2].pos = s.quest.points[0]
		s.tick(idle(3))
		check(s.quest.bound == 7 and not s.quest.outside(s, 2), "%s: whoever steps in is held from then on" % name)
		s.players[2].pos = Vector2(0, 30)
		check(s.quest.outside(s, 2), "%s: and burns if he leaves" % name)
		s.players[1].hp = 0.5
		wait_at(s, [s.quest.points[0], Vector2(0, 30), s.quest.points[0]], 0.2)
		check(not s.players[1].alive and s.quest.bound == 5 and s.players[1].felled_by == (&"siege" if kind == Quest.SIEGE else &"chain"), "%s: falling sets free, and he knows what it was" % name)


func test_armour_never_kills() -> void:
	var left := {}
	for armor: float in [0.0, 3.0, 12.0, 60.0]:
		for level in 3:
			var s := trial(Quest.SIEGE, 2, armor)
			s.level = level
			wait_at(s, [s.quest.tower, s.quest.tower + Vector2(0, 14)], 5.0)
			left[[&"siege", level]] = left.get([&"siege", level], []) + [s.players[1].hp]
			s = quiet_sim()
			s.level = level
			s.players[0].max_hp = 1000.0
			s.players[0].hp = 1000.0
			s.players[0].regen = 0.0
			s.players[0].armor = armor
			s.closing = 10.0
			s.closing_to = 10.0
			s.boss = Boss.new(1, s.time, 1, level, 0)        # he only has to be there
			for k in 60:
				s.players[0].pos = Vector2(20, 0)
				s.players[0].safe_left = 0.0
				Hazards.tick(s)
			left[[&"lava", level]] = left.get([&"lava", level], []) + [s.players[0].hp]
	check(left.values().all(func(l: Array) -> bool: return l.max() - l.min() < 0.01 and l[0] > 0.0 and l[0] < 1000.0), "outside a ring and in lava armour changes nothing: %s" % left)


## A wave is over: nobody new comes for a few seconds, but whoever is there fights on.
func test_waves() -> void:
	check(Waves.FIGHT == 51.0 and Waves.WAVE - Waves.FIGHT == 9.0, "51 seconds of fighting, 9 to breathe")
	check(not Waves.resting(0.0) and not Waves.resting(50.9) and Waves.resting(51.0) and Waves.resting(59.9) and not Waves.resting(60.0), "every minute begins with a wave and ends with a pause")
	check(Waves.number(0.0) == 1 and Waves.number(59.9) == 1 and Waves.number(60.0) == 2 and Waves.number(599.9) == Waves.COUNT, "there are ten")
	for at: Array in Waves.TOWERS + Waves.FORMATIONS:
		if at[1] is StringName or at[1] == Quest.Family.TRIAL:
			check(not Waves.resting(float(at[0])), "nothing evil begins in a pause (%s)" % [at])
	for people: int in [1, 3]:
		var s := quiet_sim(people)
		s.tides = true
		s.time = Waves.WAVE + Waves.FIGHT - 1.0
		for p in s.players:
			p.bolt_damage = 0.0
			p.bolt_wait = 1e6
			p.max_hp = 1e6
			p.hp = 1e6
			p.regen = 0.0
		for k in 30 * people:
			var foe: int = [EnemyTypes.GRUNT, EnemyTypes.RUNNER, EnemyTypes.BRUTE, EnemyTypes.CASTER][k % 4]
			s.horde.spawn(foe, s.players[k % people].pos + Vector2(4.0 + k % 7, k % 5 - 2.0), 1e6)
		var heard := {}
		for k in 60 * 2:
			s.tick(idle(people))
			for n in s.news:
				heard[n] = true
		check(s.resting() and s.calm and heard.has(&"breath") and not heard.has(&"wave"), "%d players: the pause is announced" % people)
		var hp: Array = s.players.map(func(p: PlayerState) -> float: return p.hp)
		var there := s.horde.alive
		var most := there
		for k in 60 * 7:
			s.tick(idle(people))
			most = maxi(most, s.horde.alive)
		check(there >= 30 * people and s.horde.alive == there and most == there, "%d players: nobody leaves and nobody new comes (%d, %d)" % [people, there, s.horde.alive])
		for i in people:
			check(s.players[i].hp < float(hp[i]) - 50.0, "%d players: and they fight on against %d (%.0f)" % [people, i + 1, float(hp[i]) - s.players[i].hp])
		var bytes := Snapshot.save(s)
		var other := quiet_sim(people)
		check(Snapshot.load_into(other, bytes) and other.calm and other.tides and other.resting(), "%d players: a friend who comes back finds the pause too" % people)
		heard.clear()
		for one: RunSim in [s, other]:
			one.horde.scatter()                 # room for the next wave
		for k in 60 * 5:
			s.tick(idle(people))
			other.tick(idle(people))
			for n in s.news:
				heard[n] = true
		check(heard.has(&"wave") and not s.calm and s.horde.alive > 8, "%d players: then the next wave comes (%d)" % [people, s.horde.alive])
		check(Snapshot.fingerprint(other) == Snapshot.fingerprint(s), "%d players: in both programs alike" % people)
	var t := quiet_sim()
	t.tides = true
	t.time = Waves.FIGHT + 2.0
	t.quest = Quest.new(Quest.Family.TRIAL, Quest.SLAYER, Vector2.ZERO, t.time)
	check(t.resting(), "a tower that waits disturbs nobody")
	t.quest.taken = true
	check(not t.resting(), "whoever wakes it calls the horde in the pause as well")
	var k := boss_sim()
	k.tides = true
	var wrong := false
	for n in 60 * 6:
		k.tick(idle())
		wrong = wrong or k.news.has(&"wave")
	check(k.boss != null and not k.resting() and not wrong, "the king is no wave")


func test_executioner_is_not_the_knight() -> void:
	var s := trial(Quest.SLAYER, 2)
	var shown := Hud.knights(s)
	check(shown.size() == 1 and shown[0]["name"] == "Cellat" and absf(shown[0]["share"] - 1.0) < 0.001, "the executioner comes under his own name, at full health %s" % [shown])
	s.next_elite = Waves.WARLORD_AT
	s.time = Waves.WARLORD_AT
	s.quest.until = INF
	for k in 3:
		s.tick(idle(2))
	shown = Hud.knights(s)
	check(shown.size() == 2 and shown[1]["name"] == "Kara Şövalye" and absf(shown[1]["share"] - 1.0) < 0.001, "the knight has a bar of his own %s" % [shown])
	var other := quiet_sim(2)
	check(Snapshot.load_into(other, Snapshot.save(s)) and Hud.knights(other) == shown, "a friend who comes back sees the same two")
	var from := EnemyTypes.WARLORD * Horde.SEG
	s.horde.damage(from, 1e7, Vector2.ZERO, 0)
	s._collect_deaths()
	check(s.knights_done == 0 and s.slayer == 0 and not s.news.has(&"warlord_dead"), "his death is not the knight's")
	s.time = s.quest.born + Quest.SHOW_SECONDS
	s.tick(idle(2))
	check(s.trials_done == 1, "and wins the trial")
	shown = Hud.knights(s)
	check(shown.size() == 1 and shown[0]["name"] == "Kara Şövalye", "who still stands")
	for i in range(from, from + s.horde.count[EnemyTypes.WARLORD]):
		s.horde.damage(i, 1e7, Vector2.ZERO, 0)
	s._collect_deaths()
	check(s.knights_done == 1 and s.news.has(&"warlord_dead"), "until he falls too")
	s = trial(Quest.SLAYER, 1)
	s.quest.until = s.time
	wait_at(s, [Vector2(0, 30)], 3.0)
	check(s.quest == null and Hud.knights(s)[0]["name"] == "Cellat", "after a lost trial he is still the executioner")
	s.horde.damage(from, 1e7, Vector2.ZERO, 0)
	s._collect_deaths()
	check(s.knights_done == 0, "and counts for nobody")


## The Bell of Doom throws the horde off its feet (Horde.hurl): once in a life, and never a boss.
func test_hurl() -> void:
	var s := quiet_sim(2)
	var h := s.horde
	for p in s.players:
		p.bolt_damage = 0.0
		p.max_hp = 1e6
		p.hp = 1e6
		p.ranks[&"bell"] = 1
	var kinds: Array[int] = [EnemyTypes.GRUNT, EnemyTypes.RUNNER, EnemyTypes.BRUTE, EnemyTypes.BOMBER, EnemyTypes.CASTER, EnemyTypes.ELITE, EnemyTypes.WARLORD]
	var who: Array[int] = []
	for n in kinds.size():
		who.append(h.spawn(kinds[n], Exact.from_angle(n * 0.9) * (4.0 if kinds[n] != EnemyTypes.WARLORD else 9.0), 1e6))
	s.spawn_budget = -1e6
	h._build_grid()
	var far := func() -> Array: return who.map(func(i: int) -> float: return Vector2(h.px[i], h.pz[i]).length())
	var before: Array = far.call()
	Peal.ring(s, 0)
	var hurt := 0.0
	for k in 75:
		s.tick(idle(2))
		hurt += s.hurt[0] + s.hurt[1]
	var after: Array = far.call()
	check(range(5).all(func(n: int) -> bool: return after[n] - before[n] > 4.0), "the bell throws the horde back %s -> %s" % [before, after])
	check(after[1] > after[0] and after[0] > after[2] and after[2] > after[5] and after[5] > before[5] + 2.0, "the light ones fly furthest, an elite not far")
	check(after[6] < before[6] and h.lands[who[6]] == 0.0, "the black knight walks on")
	check(hurt == 0.0 and who.all(func(i: int) -> bool: return absf(1e6 - h.hp[i] - 260.0) < 1.0), "each of them is hurt once, and nobody strikes from the air")
	var there: Array = far.call()
	for k in 24:
		for i in who:
			h.damage(i, 0.0, Vector2(30, 0), 0)
		s.tick(idle(2))
	check(range(6).all(func(n: int) -> bool: return absf(there[n] - far.call()[n]) < 0.01 and h.clip[who[n]] == Horde.THROWN), "they lie where they fell, and nothing moves them")
	for k in 84:
		s.tick(idle(2))
	check(range(6).all(func(n: int) -> bool: return h.clip[who[n]] != Horde.THROWN), "then they get up")
	check(far.call()[0] < after[0] - 1.0, "and come back")
	before = far.call()
	Peal.ring(s, 1)                                 # a friend's bell is no first time either
	for k in 60:
		s.tick(idle(2))
	after = far.call()
	check(range(7).all(func(n: int) -> bool: return after[n] < before[n] + 0.1 and h.hp[who[n]] < 1e6 - 500.0), "nobody is thrown twice, but the second bell hurts as well %s -> %s" % [before, after])
	check(tallied(s, 0, &"bell") > 1500.0 and tallied(s, 1, &"bell") > 1500.0, "each bell in the name of its owner")
	# Two bells at the same moment are one flight.
	s = quiet_sim(2)
	h = s.horde
	s.players[1].pos = Vector2(8, 0)
	s.players[1].prev_pos = s.players[1].pos
	for p in s.players:
		p.ranks[&"bell"] = 1
		p.bolt_damage = 0.0
	var mid := h.spawn(EnemyTypes.GRUNT, Vector2(4, 1), 1e6)
	h._build_grid()
	Peal.ring(s, 0)
	Peal.ring(s, 1)
	for k in 60:
		s.tick(idle(2))
	check(absf(1e6 - h.hp[mid] - 520.0) < 1.0 and Vector2(h.px[mid], h.pz[mid]).distance_to(Vector2(4, 1)) < 9.6, "two bells at once hurt twice and throw once")


## The great axe: the first blow throws back, every blow lifts, the dead fly along. Nobody up there bites.
func test_toss() -> void:
	var s := RunSim.new(7, [Hero.BARBARIAN])
	hush(s)
	s.spawn_budget = -1e9
	var p := s.players[0]
	var h := s.horde
	p.max_hp = 1e6
	p.hp = 1e6
	p.bolt_wait = 1e6
	p.regen = 0.0
	p.safe_left = 0.0
	var kinds: Array[int] = [EnemyTypes.GRUNT, EnemyTypes.RUNNER, EnemyTypes.BRUTE, EnemyTypes.BOMBER, EnemyTypes.CASTER, EnemyTypes.ELITE, EnemyTypes.WARLORD]
	var who: Array[int] = []
	for n in kinds.size():
		who.append(h.spawn(kinds[n], Exact.from_angle(n * 0.9) * (3.0 if kinds[n] != EnemyTypes.WARLORD else 5.0), 1e6))
	h._build_grid()
	p.facing = 0.0
	p.blade_arc = 360.0
	p.blade_reach = 6.0
	var swing := func() -> void:
		h._build_grid()
		Hero.of(Hero.BARBARIAN).shoot(s, 0)
	swing.call()
	check(range(6).all(func(n: int) -> bool: return h.lands[who[n]] > h.now and h.clip[who[n]] == Horde.THROWN) and h.lands[who[6]] == 0.0 and h.aloft[who[6]] == 0.0, "the first blow throws them back, not the black knight")
	check(s.swings.size() == 1 and int(s.swings[0]["hits"]) == 7, "the swing says how many it met")
	for k in 60 * 3:
		s.tick(idle())
	check(range(6).all(func(n: int) -> bool: return h.clip[who[n]] != Horde.THROWN), "they are on their feet again")
	for round_ in 3:
		h.px[who[6]] = 0.0
		h.pz[who[6]] = 5.0
		for n in 6:
			h.px[who[n]] = (Exact.from_angle(n * 0.9) * 2.6).x
			h.pz[who[n]] = (Exact.from_angle(n * 0.9) * 2.6).y
		var landed := h.lands.duplicate()
		var was := p.hp
		swing.call()
		check(range(6).all(func(n: int) -> bool: return h.aloft[who[n]] > h.now and h.lands[who[n]] == landed[who[n]]) and h.aloft[who[6]] == 0.0, "blow %d lifts all of them and throws nobody again" % (round_ + 2))
		check(h.aloft[who[5]] < h.aloft[who[0]] - 0.1, "a giant only hops")
		p.hp = was
		for n: int in [5, 6]:                   # him nothing keeps from striking, and the giant is soon down again
			h.px[who[n]] = 30.0
			h.pz[who[n]] = n * 3.0 - 15.0
		s.shots.count = 0
		s.strikes.clear()
		var twin := RunSim.new(7, [Hero.BARBARIAN])
		check(Snapshot.load_into(twin, Snapshot.save(s)) and Snapshot.fingerprint(twin) == Snapshot.fingerprint(s), "a friend who comes back sees them up there")
		var ticks := 0
		while h.aloft[who[0]] > h.now + 0.02 and ticks < 90:
			s.tick(idle())
			twin.tick(idle())
			ticks += 1
			if range(5).any(func(n: int) -> bool: return h.aloft[who[n]] > h.now and h.clip[who[n]] != Horde.WALK):
				ticks = 999
		check(ticks > 20 and ticks < 60 and p.hp == was, "up there they do nothing (%d ticks, %.0f lost)" % [ticks, was - p.hp])
		check(Snapshot.fingerprint(twin) == Snapshot.fingerprint(s), "and both computers agree on where they come down")
		for k in 30:
			s.tick(idle())
		check(range(6).all(func(n: int) -> bool: return h.buffers[kinds[n]][(who[n] - kinds[n] * Horde.SEG) * Horde.STRIDE + 7] == 0.0), "afterwards they stand on the ground")
	# Whoever dies of it flies, along with the blade: to his left when it comes from his right.
	s = RunSim.new(7, [Hero.BARBARIAN])
	hush(s)
	h = s.horde
	p = s.players[0]
	p.facing = 0.0
	var dead := h.spawn(EnemyTypes.GRUNT, Vector2(0, 3), 1.0)
	h._build_grid()
	p.strikes = 1
	Hero.of(Hero.BARBARIAN).shoot(s, 0)
	check(h.state[dead] == Horde.DYING and h.lands[dead] > h.now and h.fly_z[dead] > 1.0 and h.fly_x[dead] > 1.0, "the dead fly away from him and along with the axe")
	# In ice, and at the edge of the ground.
	var cold := h.spawn(EnemyTypes.GRUNT, Vector2(0, 3), 1e6)
	h.lands[cold] = 0.001
	h._build_grid()
	h.freeze_area(Vector2(0, 3), 1.0, 2.0)
	check(h.toss(cold, 0.6, Vector2(0, 1)), "ice does not hold him down")
	var at := h.pz[cold]
	for k in 20:
		s.tick(idle())
	check(h.pz[cold] == at, "but it holds him where he is")
	check(not h.toss(Boss.INDEX, 1.0), "nobody lifts a king")


func test_hurl_and_the_king() -> void:
	var s := RunSim.new(4, [Hero.MAGE, Hero.PRIEST])
	hush(s)
	s._cross()
	for p in s.players:
		p.ranks[&"bell"] = 1
		p.bolt_damage = 0.0
		p.safe_left = 1e6
	s.horde._build_grid()
	var i := Boss.INDEX
	s.players[0].pos = Vector2(s.horde.px[i], s.horde.pz[i]) + Vector2(3, 0)
	s.horde.boss_shell = false
	var at := Vector2(s.horde.px[i], s.horde.pz[i])
	check(not s.horde.hurl(i, s.players[0].pos, 9.0) and s.horde.lands[i] == 0.0, "the king cannot be thrown")
	s.horde.damage_wave(s.players[0].pos, 0.0, 9.0, 100.0, 9.0, PackedInt32Array(), 0)
	check(s.horde.clip[i] != Horde.THROWN and Vector2(s.horde.px[i], s.horde.pz[i]) == at and s.horde.kx[i] == 0.0, "not by the wave either")
	for map in Maps.LIST.size():
		check(EnemyTypes.THROW[EnemyTypes.BOSS] == 0.0 and EnemyTypes.THROW[EnemyTypes.WARLORD] == 0.0, "no boss can")


## The dead of the same blow fly too, and nothing is lost in the count.
func test_hurl_the_dead() -> void:
	var s := quiet_sim()
	var h := s.horde
	s.players[0].ranks[&"bell"] = Arsenal.EVOLVED
	s.players[0].bolt_damage = 0.0
	for k in 40:
		h.spawn(EnemyTypes.GRUNT, Exact.from_angle(k * 0.7) * (3.0 + k * 0.2), 5.0)
	s.spawn_budget = -1e6
	var tough := h.spawn(EnemyTypes.BRUTE, Vector2(0, 5), 1e6)
	h._build_grid()
	var at := Vector2(h.px[3], h.pz[3])
	Peal.ring(s, 0)
	for k in 50:
		s.tick(idle())
		s.players[0].hp = 100.0
	check(s.kills == 40 and h.dying == 40 and h.alive == 1, "the bell kills them (%d)" % s.kills)
	check(Vector2(h.px[3], h.pz[3]).distance_to(at) > 5.0 and h.clip[3] == Horde.HURLED, "and they fly as they die")
	check(s.gems.count >= 40, "what they leave lies there (%d)" % s.gems.count)
	h.damage(tough, 1e7, Vector2.ZERO, 0)           # in the air, by something else
	check(h.clip[tough] == Horde.HURLED and h.until[tough] > h.now + 0.5, "whoever dies in the air comes down dead")
	var was := h.pz[tough]
	s.tick(idle())
	s.tick(idle())
	check(h.pz[tough] > was, "he does not stop up there")
	for k in 90:
		s.tick(idle())
		while s.phase == RunSim.Phase.CHOOSING:
			s.choose(0, 0)
	check(h.dying == 0 and h.count[EnemyTypes.GRUNT] == 0, "then they are gone")


## Ice and flight: nobody stops in the air, and what he was doing goes on when he thaws.
func test_hurl_and_ice() -> void:
	var s := quiet_sim()
	var h := s.horde
	s.players[0].bolt_damage = 0.0
	s.players[0].ranks[&"bell"] = 1
	var first := h.spawn(EnemyTypes.GRUNT, Vector2(4, 0), 1e6)      # frozen in the air
	var second := h.spawn(EnemyTypes.GRUNT, Vector2(0, 4), 1e6)     # frozen when the bell rings
	h._build_grid()
	h.freeze_area(Vector2(0, 4), 0.5, 3.0)
	Peal.ring(s, 0)
	for k in 30:
		s.tick(idle())
	h.freeze_area(Vector2(h.px[first], h.pz[first]), 0.5, 2.5)
	for k in 42:
		s.tick(idle())
	check(h.px[first] > 10.0 and h.pz[second] > 10.0, "ice does not stop a flight (%.1f, %.1f)" % [h.px[first], h.pz[second]])
	var at := Vector2(h.px[first], h.pz[second])
	for k in 90:
		s.tick(idle())
	check(at == Vector2(h.px[first], h.pz[second]) and h.clip[first] == Horde.THROWN and h.clip[second] == Horde.THROWN, "but it holds them once they are down")
	for k in 120:
		s.tick(idle())
	check(h.clip[first] == Horde.WALK and h.clip[second] == Horde.WALK and h.px[first] < at.x - 0.5 and h.pz[second] < at.y - 0.5, "until they have thawed and got up (%d %d)" % [h.clip[first], h.clip[second]])


## On every map: nobody is thrown over the edge or into a rock, and a friend who comes back in the middle of it sees the same.
func test_hurl_on_every_map() -> void:
	for map in Maps.LIST.size():
		var s := RunSim.new(8 + map, [Hero.MAGE, Hero.BARD], [], 0, map)
		hush(s, true)
		var h := s.horde
		var off := 0
		var flown := 0
		for p in s.players:
			p.ranks[&"bell"] = 1
			p.bolt_damage = 0.0
			p.max_hp = 1e9
		var spots: Array[Vector2] = [Maps.HOMES[map], h.terrain.settle(Maps.HOMES[map] + Vector2(0, 38), 2.0), h.terrain.settle(Maps.HOMES[map] + Vector2(-50, 0), 2.0), h.terrain.settle(Maps.HOMES[map] + Vector2(40, -40), 2.0)]
		for spot in spots:
			h.clear()
			for k in 150:
				var at := spot + Exact.from_angle(k * 2.4) * (1.5 + k * 0.09)
				if h.terrain.edge(at) < -1.0 and h.terrain.push(at, 0.8) == at:
					h.spawn([EnemyTypes.GRUNT, EnemyTypes.RUNNER, EnemyTypes.BRUTE][k % 3], at, 1e6 if k % 4 else 10.0)
			h._build_grid()
			s.players[0].pos = spot
			s.players[1].pos = spot
			Peal.ring(s, 0)
			for k in 110:
				for p in s.players:
					p.hp = 1e9
					p.xp = 0                    # nobody stops to choose a card
				s.tick(idle(2))
				if k == 40 and spot == spots[1]:
					var copy := RunSim.new(1, [Hero.MAGE, Hero.MAGE])
					check(Snapshot.load_into(copy, Snapshot.save(s)), "a run is saved while they fly")
					for n in 90:
						for p in s.players + copy.players:
							p.xp = 0
						s.tick(idle(2))
						copy.tick(idle(2))
					check(s.phase == RunSim.Phase.PLAYING, "and the run goes on meanwhile")
					check(Snapshot.fingerprint(copy) == Snapshot.fingerprint(s), "%s: both copies come down alike" % Maps.LIST[map]["name"])
					break
			for t in Horde.TYPES:
				for i in range(t * Horde.SEG, t * Horde.SEG + h.count[t]):
					if h.lands[i] > 0.0:
						flown += 1
						var here := Vector2(h.px[i], h.pz[i])
						off += int(h.terrain.edge(here) > -0.4 or h.terrain.push(here, 0.2) != here)
		check(flown > 150 and off == 0, "%s: %d were thrown, %d of them off the map or into a rock" % [Maps.LIST[map]["name"], flown, off])


func tallied(s: RunSim, slot: int, id: StringName) -> float:
	return s.horde.tally[slot * Horde.SOURCES + Arsenal.index(id)]


func test_damage_goes_to_who_did_it() -> void:
	var s := cross(boss_sim(3))
	for k in 60 * 30:
		if s.boss.seal != Vector2.INF:
			break
		s.tick(idle(3))
	for k in 60 * 5:
		if s.boss.seal == Vector2.INF:
			break
		for i in 3:
			s.players[i].pos = s.boss.seal if i > 0 else Vector2(0, 20)
		s.tick(idle(3))
	var share := s.boss.max_hp * Boss.SEAL_SHARE
	check(s.seals_done == 1 and tallied(s, 0, &"seal") == 0.0 and absf(tallied(s, 1, &"seal") - share * 0.5) < 1.0 and absf(tallied(s, 2, &"seal") - share * 0.5) < 1.0, "the seal counts for those who stood in it, half each")
	s = quiet_sim(3)
	for p in s.players:
		p.bolt_damage = 0.0
	s.players[2].pos = Vector2(20, 0)
	s.horde.spawn(EnemyTypes.BRUTE, Vector2(10, 1), 1e5)
	var bomber := s.horde.spawn(EnemyTypes.BOMBER, Vector2(10, 0), 1.0)
	s.horde.damage(bomber, 5.0, Vector2.ZERO, 1)
	s._collect_deaths()
	for k in 60 * 2:
		s.tick(idle(3))
	check(tallied(s, 1, &"powder") > 0.0 and tallied(s, 0, &"powder") == 0.0, "a bomber's keg counts for who shot him")
	s.guide = Vector2(18, 0)
	s.guide_was = s.guide
	s.guide_next = 0.0
	s.tick(idle(3))
	check(tallied(s, 2, &"guide") > 0.0 and tallied(s, 0, &"guide") == 0.0, "the commander helps whoever he stands by, in his own name")
	s = RunSim.new(7, [Hero.MAGE, Hero.MAGE], [], 0, Maps.DESERT)
	hush(s)
	for p in s.players:
		p.max_hp = 1e6
		p.hp = 1e6
		p.bolt_damage = 0.0
	s.players[1].carrying = &"powder"
	s.players[1].pos = Vector2(1, 0)
	s.tick(idle(2))
	s.players[1].carrying = &"powder"
	s.tick(idle(2))
	check(s.structure.firing_until > s.time + Structure.FIRE_SECONDS * 1.9, "a second keg of powder adds to the first")
	s.horde.spawn(EnemyTypes.BRUTE, Vector2(8, 0), 1e6)
	for k in 60 * 5:
		s.tick(idle(2))
	check(tallied(s, 1, &"trebuchet") > 0.0 and tallied(s, 0, &"trebuchet") == 0.0 and tallied(s, 1, &"powder") == 0.0, "the trebuchet throws in the name of who fed it")


func test_what_brought_me_down() -> void:
	var s := boss_sim()
	s.spawn_budget = -1e9
	s.tick(idle())
	check(Perils.verdict(s) == "Sürü bu kez galip geldi", "without a king the horde has won")
	s.players[0].max_hp = 50.0
	s.players[0].hp = 50.0
	for k in 60 * 60:
		s.tick(idle())
		if s.phase == RunSim.Phase.LOST:
			break
	check(s.phase == RunSim.Phase.LOST and Perils.line(s, 0) == "Seni düşüren: Kemik Kral", "the king's blows are his: %s" % Perils.line(s, 0))
	s.horde.hp[Boss.INDEX] = s.boss.max_hp * 0.0551
	check(Perils.verdict(s) == "Kemik Kral %6 canla ayakta kaldı", "the end says how near it was: %s" % Perils.verdict(s))
	for one: Array in [[EnemyTypes.GRUNT, "Sürü"], [EnemyTypes.BOMBER, "Barut fıçısı"], [EnemyTypes.CASTER, "Büyücü"], [EnemyTypes.ELITE, "Seçkin dev"], [EnemyTypes.WARLORD, "Kara Şövalye"]]:
		s = quiet_sim()
		s.players[0].bolt_damage = 0.0
		s.players[0].max_hp = 4.0
		s.players[0].hp = 4.0
		s.horde.spawn(one[0], Vector2(6, 0), 1e6)
		for k in 60 * 15:
			s.tick(idle())
			if s.phase == RunSim.Phase.LOST:
				break
		check(Perils.line(s, 0) == "Seni düşüren: %s" % one[1], "brought down by %s: %s" % [one[1], Perils.line(s, 0)])


func test_last_tower() -> void:
	var s := quiet_sim()
	s.next_quest = Waves.TOWERS.size() - 1
	s.time = float(Waves.TOWERS[-1][0])
	s.tick(idle())
	check(s.quest.until == Waves.RUN_SECONDS - Quest.LAST_CALL, "the last tower falls in time for its task")
	s.quest = Quest.new(Quest.Family.TASK, Quest.SUPPLY, Vector2(0, -20), 560.0)
	s.time = 573.0
	s.quest.hold = Quest.TOWER_NEED
	s.players[0].pos = Vector2(0, -20)
	s.spawn_budget = -1e9
	s.tick(idle())
	check(s.quest.taken and s.quest.until == Waves.RUN_SECONDS, "a task's clock ends when the king comes")
	var said := []
	for k in 60 * 28:
		s.players[0].pos = Vector2(0, 30)
		s.tick(idle())
		said.append_array(s.news)
	check(&"quest_cut" in said and not &"quest_failed" in said and s.quest == null, "then it is left unfinished, not failed")


func _win_trial(s: RunSim, kind: int) -> void:
	var p := s.players[0]
	match kind:
		Quest.HUNT:
			s.kills += 1
		Quest.SIEGE, Quest.CHAIN:
			p.pos = s.quest.points[0]
		Quest.WAVE:
			p.pos = Vector2(0, 40)
		Quest.SLAYER:
			if s.horde.count[EnemyTypes.WARLORD] > 0:
				s.horde.damage(EnemyTypes.WARLORD * Horde.SEG, 1e7, Vector2.ZERO, 0)


func test_towers() -> void:
	var s := quiet_sim()
	s.next_quest = 0
	s.time = float(Waves.TOWERS[0][0])
	s.tick(idle())
	check(s.quest != null and not s.quest.taken and s.quest.family == Waves.TOWERS[0][1], "towers rise by the clock")
	s.quest.until = s.time
	for k in 3:
		s.tick(idle())
	check(s.quest == null and s.phase == RunSim.Phase.PLAYING, "and fall if nobody comes")
	s = quiet_sim()
	s.quest = Quest.new(Quest.Family.BOON, 0, s.players[0].pos, s.time)
	s.quest.boon = &"overload"
	for k in 60 * 3:
		s.tick(idle())
	check(s.players[0].boon == &"overload" and s.boons_done == 1, "the commander's tower gives a boon")
	for kind in Quest.TRIALS:
		s = quest_sim(kind)
		var p := s.players[0]
		check(s.quest.taken, "%s starts at its tower" % Quest.NAMES[kind])
		play_quest(s, _win_trial.bind(s, kind))
		var kinds := s.loot.items.map(func(d: Dictionary) -> int: return d["kind"])
		check(s.trials_done == 1 and Loot.SOUL in kinds and kinds.count(Loot.CHEST) >= 2, "%s can be won, for a soul and two chests" % Quest.NAMES[kind])
	s = quest_sim(Quest.WAVE)
	play_quest(s, func() -> void: s.players[0].pos = s.quest.tower + Vector2(6, 0))
	check(s.trials_done == 0, "caught by the wave, the trial is lost")
	s = quest_sim(Quest.SIEGE)
	s.players[0].pos += Vector2(20, 0)
	for k in 60 * 5:
		s.tick(idle())
	check(s.players[0].hp < 0.8e6, "outside the siege's circle health runs out")


func test_boons() -> void:
	for id: StringName in Boons.LIST:
		var s := quiet_sim()
		var p := s.players[0]
		p.max_hp = 1e6
		p.hp = 1e6
		p.regen = 0.0
		p.bolt_damage = 0.0
		for k in 40:
			s.horde.spawn(EnemyTypes.GRUNT, Exact.from_angle(k * 0.7) * (2.0 + k * 0.15), 1e5 if not id in [&"leech", &"bounty"] else 1.0)
		var was := [p.might, p.haste, p.area, p.speed, p.extra]
		Powers.give(s, 0, id)
		var better := p.shield > 0.0
		if id == &"leech":
			p.hp = 100.0
		for k in 60 * 3:
			s.tick(idle())
			better = better or p.haste > was[1] or p.area > was[2] or p.speed > was[3] or p.extra > was[4]
			if id in [&"leech", &"bounty"] and k == 30:
				p.hp = 100.0
				for i in range(0, s.horde.count[0]):
					s.horde.damage(i, 1e6, Vector2.ZERO, 0)
				s._collect_deaths()
				better = p.hp > 100.0 or not s.loot.items.is_empty()
				p.hp = 1e6
		better = better or s.horde.tally[Arsenal.index(&"dragonfire")] > 0.0 or (id == &"leech" and p.hp > 100.0) or (id == &"bounty" and p.gold + s.loot.items.size() > 0.0)
		check(better, "%s does something" % Boons.LIST[id]["name"])
		for k in 60 * 17:
			p.hp = 1e6
			s.tick(idle())
			while s.phase == RunSim.Phase.CHOOSING:
				s.choose(0, 0)
				was = [p.might, p.haste, p.area, p.speed, p.extra]
		check(p.boon == &"", "%s ends by itself (%s, %.1f, phase %d, alive %s)" % [Boons.LIST[id]["name"], p.boon, p.boon_left, s.phase, p.alive])
	var s := quiet_sim()
	var p := s.players[0]
	var speed := p.speed
	Powers.give(s, 0, &"gale")
	for k in 60 * 17:
		p.hp = 100.0
		s.tick(idle())
		while s.phase == RunSim.Phase.CHOOSING:
			s.phase = RunSim.Phase.PLAYING
			p.pending_levels = 0
			p.offers.clear()
	check(absf(p.speed - speed) < 0.001, "and leaves nothing behind (%.3f, %.3f)" % [p.speed, speed])


func test_new_powers() -> void:
	# Every ancient power can be carried for a while without upsetting the numbers.
	var fine := true
	for id: StringName in Arsenal.LIST:
		if Arsenal.kind(id) != Arsenal.Kind.RUNE:
			continue
		var s := RunSim.new(9, [Hero.ARCHER])
		var bot := Bot.new(3)
		Upgrades.apply(s.players[0], id)
		for k in 60 * 12:
			s.players[0].hp = maxf(s.players[0].hp, 30.0)
			var c: Array[PlayerCommand] = [bot.decide(s, 0)]
			s.tick(c)
			while s.phase == RunSim.Phase.CHOOSING:
				bot.choose(s, 0)
		var p := s.players[0]
		if not (p.might > 0.2 and p.haste > 0.3 and p.area > 0.5 and p.speed > 3.0 and p.speed < 20.0 and is_finite(p.hp) and p.max_hp > 20.0):
			fine = false
			print("      ", id, " ", [p.might, p.haste, p.area, p.speed, p.hp, p.max_hp])
	check(fine, "all ancient powers keep the hero's numbers sane")
	var s := quiet_sim()
	var p := s.players[0]
	p.regen = 0.0
	Upgrades.apply(p, &"statue")
	for k in 60 * 3:
		s.tick(idle())
	check(p.haste > 1.8, "standing still speeds the weapons up")
	s = quiet_sim()
	p = s.players[0]
	p.regen = 0.0
	Upgrades.apply(p, &"icearmor")
	for k in 60 * 12:
		s.tick(idle())
		if p.ice_ready:
			break
	var hp := p.hp
	s.hurt_player(0, 30.0)
	check(p.hp == hp and not p.ice_ready, "the ice armour swallows a blow and breaks")


func test_pets() -> void:
	var s := arena_with(&"golem", 3)
	for k in 60 * 3:
		s.tick(idle())
	check(s.pets.size() >= 1 and s.pets[0]["kind"] == &"golem", "the golem walks along")
	s.players[0].pos = Vector2(30, 30)
	for k in 60 * 8:
		s.tick(idle())
	check((s.pets[0]["at"] as Vector2).distance_to(s.players[0].pos) < 20.0, "and follows its master")


func king_sim(map: int, people := 1) -> RunSim:
	var heroes: Array[int] = []
	heroes.resize(people)
	heroes.fill(Hero.MAGE)
	var s := RunSim.new(11, heroes, [], 0, map)
	hush(s)
	for p in s.players:
		p.max_hp = 1e7
		p.hp = 1e7
		p.bolt_damage = 0.0
	s.time = Waves.RUN_SECONDS
	return cross(s)


func test_kings() -> void:
	check(Kings.LIST.size() == Maps.LIST.size(), "every map has a king")
	for map in Maps.LIST.size():
		var s := king_sim(map)
		check(s.boss != null and s.boss.kind == map, "%s brings its own king" % Maps.LIST[map]["boss"])
		var moves := {}
		var stayed := true
		var phases := [0]
		for k in 60 * 100:
			s.players[0].hp = 1e7
			s.players[0].max_hp = 1e7
			s.players[0].pos = Exact.from_angle(k * 0.004) * 11.0
			s.tick(idle())
			while s.phase == RunSim.Phase.CHOOSING:
				s.choose(0, 0)
			moves[s.boss.last_move] = true
			stayed = stayed and s.horde.terrain.edge(s.boss.here(s)) < 0.5 and s.horde.alive == 1
			if k % (60 * 30) == 60 * 28 and s.boss.stage < 2 and s.boss.rite == null:
				s.horde.hp[Boss.INDEX] = s.boss.max_hp * (Boss.GATES[s.boss.stage] - 0.01)
			if s.boss.stage != phases[-1]:
				phases.append(s.boss.stage)
		check(moves.size() >= 5 and stayed, "%s uses %d moves, stays inside and alone" % [Maps.LIST[map]["boss"], moves.size()])
		check(phases == [0, 1, 2] and s.boss.furious, "%s goes through three phases" % Maps.LIST[map]["boss"])
		check((s.closing < INF) == Kings.LIST[map].has("closes"), "and only the dragon lets the flames close in")
	var s := king_sim(Maps.DESERT)
	s.horde.boss_shell = true
	var before := s.horde.hp[Boss.INDEX]
	s.horde.damage(Boss.INDEX, 1000.0, Vector2.ZERO, 0)
	check(s.horde.hp[Boss.INDEX] == before, "under the sand nothing hurts him")
	s = king_sim(Maps.COURT)
	s.boss.stage = 2
	for k in 60 * 4:
		s.tick(idle())
	s.horde.hp[Boss.INDEX] = 10.0
	s.loot.drop(s, Loot.FIRE, s.players[0].pos)
	s.horde.place(Boss.INDEX, s.players[0].pos + Vector2(6, 0))
	s.horde._build_grid()
	for k in 60 * 8:
		s.tick(idle())
	check(s.phase == RunSim.Phase.WON, "the king may fall to anything, also to dragon fire from a crate")
	s = king_sim(Maps.COURT)
	s.boss.born = s.time - Boss.ENRAGE_AFTER - Boss.DOOM_AFTER + 2.0
	var told := false
	for k in 60 * 4:
		s.tick(idle())
		told = told or s.news.has(&"doom")
	check(told and s.phase == RunSim.Phase.LOST, "whoever takes too long meets his doom")



## The party does, or leaves undone, what a king demands. `obey`: everybody follows Rite.goal_of.
func rite_of(kind: int, people: int, obey: bool) -> RunSim:
	var s := king_sim(Maps.COURT, people)
	for k in 60 * 3:
		s.tick(idle(people))
	for i in people:
		s.players[i].max_hp = 1000.0
		s.players[i].hp = 1000.0
		s.players[i].regen = 0.0
		s.players[i].pos = Exact.from_angle(i * 0.5) * 8.0
	s.boss.next_seal = INF
	s.boss._demand(s, kind, true)
	for k in 60 * 20:
		if s.boss.rite == null:
			break
		var c := idle(people)
		for i in people:
			var to := s.boss.rite.goal_of(s, i) if obey else Vector2.INF
			if to != Vector2.INF and to.distance_to(s.players[i].pos) > 0.3:
				c[i].move = (to - s.players[i].pos).normalized()
			if kind == Rite.STILL and not obey:
				c[i].move = Vector2.RIGHT.rotated(s.time * 2.0)
		if obey and kind == Rite.SHELL and k == 60:
			s.horde.damage(Boss.INDEX, s.horde.boss_guard + 5.0, Vector2.ZERO, 0)
		s.tick(c)
	return s


func test_rites() -> void:
	for kind in Rite.NAMES.size():
		for people: int in [1, 2, 3, 5]:
			var s := rite_of(kind, people, true)
			var hp: Array = s.players.map(func(p: PlayerState) -> int: return roundi(p.hp))
			check(s.boss.rite == null and s.rites_done == 1 and s.players.all(func(p: PlayerState) -> bool: return p.alive), "%s, %d players: who does as told is rewarded %s" % [Rite.NAMES[kind], people, hp])
			check(s.boss.stunned_until > s.time and s.boss.stage == 1, "%s, %d players: the king sways, and the next phase begins" % [Rite.NAMES[kind], people])
			s = rite_of(kind, people, false)
			hp = s.players.map(func(p: PlayerState) -> int: return roundi(p.hp))
			check(s.rites_done == 0 and hp.min() < 720 and hp.min() > 0 and s.boss.stage == 1, "%s, %d players: ignoring him hurts badly, but kills nobody in full health %s" % [Rite.NAMES[kind], people, hp])
			if kind != Rite.SHARE and kind != Rite.SPREAD:
				check(s.players.all(func(p: PlayerState) -> bool: return p.felled_by == &"" or p.felled_by == &"rite"), "and he knows what it was")


## What people who played it found unfair.
func test_rites_are_fair() -> void:
	# A hero who walks may stop once the eye is open; whoever goes on pays once per look.
	for late: float in [0.2, 0.6]:
		var s := rite_begun(Rite.STILL, 1, [Vector2(0, 8)])
		for k in 60 * 9:
			if s.boss.rite == null:
				break
			var c := idle()
			var opened := 0.0
			while opened < 1.0 and s.boss.rite.looking(s.time - opened):
				opened += RunSim.TICK
			if opened < late:
				c[0].move = Vector2.RIGHT.rotated(s.time * 2.0)
			s.tick(c)
		check((s.rites_done == 1) == (late < 0.3), "the eye: stopping %.1f s after it opened %s" % [late, "is soon enough" if late < 0.3 else "is too late"])
		check(late < 0.3 or s.boss.failed_by == 1, "and it is known who moved")
	# Who stays away from the burden is not better off than who carries it.
	var s := rite_begun(Rite.SHARE, 2, [Vector2(0, 8), Vector2(-9, 9)])
	for k in 60 * 9:
		if s.boss.rite == null:
			break
		s.players[0].pos = s.boss.rite.places[0]
		s.players[1].pos = s.boss.rite.places[0] + Vector2(-8, 0) if s.boss.rite.places[0].x > 0.0 else s.boss.rite.places[0] + Vector2(8, 0)
		s.tick(idle(2))
	check(s.players[1].hp <= s.players[0].hp and s.boss.failed == Rite.SHARE and s.boss.failed_by == 2, "the burden: %d health for who came, %d for who did not" % [s.players[0].hp, s.players[1].hp])
	# Who was down when it began is not waited for.
	s = rite_begun(Rite.SHARE, 2, [Vector2(0, 8), Vector2(-9, 9)], 1)
	for k in 60 * 9:
		if s.boss.rite == null:
			break
		s.players[0].pos = s.boss.rite.places[0]
		if k == 240:
			s.players[1].alive = true
			s.players[1].hp = 1000.0
		s.tick(idle(2))
	check(s.rites_done == 1, "the burden: nobody waits for a friend who has just got up")
	# Two who stand apart get a post each, two who stand together one chain.
	s = rite_begun(Rite.CHAINS, 3, [Vector2(-10, 4), Vector2(10, 4), Vector2(10, 6)])
	check(s.boss.rite.owners.size() == 4 and s.boss.rite.places.size() == 1 and s.boss.rite.owners[1] < 0, "chains: who stands alone is chained to a post")
	for k in 90:
		s.tick(idle(3))
	check(s.boss.rite != null and s.rites_done == 0, "and nobody is free before he moved")
	# Everybody in his square when the time is up is enough, even if somebody has just stepped in.
	s = rite_begun(Rite.SQUARES, 2, [Vector2(0, 8), Vector2(-9, 9)])
	for k in 60 * 9:
		if s.boss.rite == null:
			break
		var last: bool = s.boss.rite.until - s.time < 0.3
		for i in 2:
			s.players[i].pos = s.boss.rite.places[i] if last or i == 0 else s.boss.rite.places[i] + Vector2(0, 3)
		s.tick(idle(2))
	check(s.rites_done == 1, "the squares: all of them taken when the time is up is enough")
	# Three souls of five are too few, and four are enough.
	for caught: int in [3, 4]:
		s = rite_begun(Rite.ORBS, 1, [Vector2(0, 30)])
		for k in 60 * 15:
			if s.boss.rite == null:
				break
			s.players[0].pos = Vector2(0, 30)
			for m: Dictionary in s.boss.rite.movers:
				if not m["done"] and s.time > m["from"] and int(s.boss.rite.progress) < caught:
					s.players[0].pos = m["at"]
			s.tick(idle())
		check((s.rites_done == 1) == (caught == 4), "the souls: %d of 5 caught" % caught)
	# A leap does not spare anybody the price.
	s = rite_begun(Rite.SQUARES, 1, [Vector2(0, 8)])
	s.players[0].hp = s.players[0].max_hp
	s.players[0].dash_left = 1.0
	s.hurt_player(0, 50.0, true, &"rite")
	check(s.players[0].hp < s.players[0].max_hp, "nobody leaps out of the price of a demand")
	# Towers keep away from what the map has built, wherever the hero stands.
	s = RunSim.new(5, [Hero.MAGE], [], 0, Maps.ISLES)
	var close := 0
	for spot: Vector2 in s.structure.spots():
		for k in 40:
			var at := s.free_spot(spot + Vector2(k % 5 - 2, k % 7 - 3) * 2.0, 11.0, 17.0)
			if s.structure.spots().any(func(o: Vector2) -> bool: return o.distance_to(at) < 5.5):
				close += 1
	check(close == 0, "%d towers of %d stand on top of a wind gate" % [close, s.structure.spots().size() * 40])
	# Stunned by a seal or by a demand that was met, he lets go of everything he was about to do.
	for met: bool in [true, false]:
		s = rite_begun(Rite.SQUARES, 1, [Vector2(0, 8)]) if met else king_sim(Maps.COURT, 1)
		for k in 60 * 20:
			if s.boss and s.time < s.boss.stunned_until:
				break
			if s.boss and not met and s.time > s.boss.born + Boss.INTRO + 3.0:
				s.boss.seal = s.players[0].pos
				s.boss.seal_until = INF
				Hazards.beam(s, s.boss.here(s), 0.0, 1.0, 20.0, 1.0, 10.0, 0.0, 9.0)
			if s.boss and s.boss.rite:
				s.players[0].pos = s.boss.rite.places[0]
			s.players[0].hp = s.players[0].max_hp
			s.tick(idle())
		var busy := 0
		while s.time < s.boss.stunned_until - 0.1:
			busy += s.beams.size() + s.hoops.size() + s.strikes.filter(func(x: Dictionary) -> bool: return x["boss"]).size()
			s.tick(idle())
		check(busy == 0 and s.boss.stunned_until > 0.0, "stunned by %s he does nothing (%d)" % ["a demand" if met else "a seal", busy])
	# The nearest square is mine.
	s = rite_begun(Rite.SQUARES, 3, [Vector2(0, 6), Vector2(1, 6), Vector2(2, 6)])
	for i in 3:
		s.players[i].pos = s.boss.rite.places[(i + 1) % 3] + Vector2(0.5, 2.5)
	check(range(3).all(func(i: int) -> bool: return s.boss.rite.goal_of(s, i) == s.boss.rite.places[(i + 1) % 3]), "the arrow leads everybody to the nearest square")
	# The moving circle goes around him and not through him.
	for begin: Vector2 in [Vector2(0, 2), Vector2(3, 3), Vector2(-9, 0)]:
		s = rite_begun(Rite.EYE, 1, [begin])
		var from := s.boss.rite.places[0]
		var far := 0.0
		for k in 60 * 9:
			if s.boss.rite == null:
				break
			s.players[0].pos = s.boss.rite.places[0]
			far = maxf(far, s.boss.rite.places[0].distance_to(from))
			s.tick(idle())
		check(far > 4.0, "the eye of the storm wanders on (%.1f m from %s)" % [far, begin])
	# A stun that was earned is not cut short by the next demand, and the ice armour does not pay for him.
	s = king_sim(Maps.COURT, 1)
	for k in 60 * 4:
		s.tick(idle())
	s.boss.stunned_until = s.time + 2.0
	s.boss.next_rite = INF
	s.horde.hp[Boss.INDEX] = s.boss.max_hp * (Boss.GATES[0] - 0.05)
	for k in 60:
		s.tick(idle())
	check(s.boss.rite == null, "no demand while he is stunned")
	for k in 90:
		s.tick(idle())
	check(s.boss.rite != null, "but right after it")
	var p := s.players[0]
	p.hp = p.max_hp
	p.ice_ready = true
	p.safe_left = 0.0
	p.dash_left = 0.0
	s.hurt_player(0, 30.0, true, &"rite")
	check(p.ice_ready and p.hp < p.max_hp, "the ice armour does not take the price of a demand")
	# A whole fan of shots at his feet is not five blows.
	p.ice_ready = false
	p.max_hp = 1000.0
	p.hp = 1000.0
	p.regen = 0.0
	s.shots.count = 0
	for n in 5:
		s.shots.throw(p.pos + Vector2(0.1 * n, 0), Vector2.ZERO, 20.0, 0, true)
	s.tick(idle())
	check(p.hp > 1000.0 - 20.0 * 2.3 * Difficulty.BLOWS and p.hp < 1000.0, "five shots of a king in one moment: %.0f health" % (1000.0 - p.hp))


## A demand that has just begun; `down`: a player who is down.
func rite_begun(kind: int, people: int, where: Array, down := -1) -> RunSim:
	var s := king_sim(Maps.COURT, people)
	for k in 60 * 3:
		s.tick(idle(people))
	for i in people:
		s.players[i].max_hp = 1000.0
		s.players[i].hp = 1000.0
		s.players[i].regen = 0.0
		s.players[i].bolt_damage = 0.0
		s.players[i].pos = where[i]
		if i == down:
			s.players[i].alive = false
			s.players[i].returns_in = 99.0
	s.boss.next_seal = INF
	s.boss._demand(s, kind, false)
	return s


func test_outlines() -> void:
	for map in Maps.LIST.size():
		var name: String = Maps.LIST[map]["name"]
		var t := Terrain.new(map, Maps.WELLS[map])
		check(t.edge(Maps.HOMES[map]) < -4.0 and t.gates.size() > 60, "%s: room at the start (%.1f), %d ways in" % [name, t.edge(Maps.HOMES[map]), t.gates.size()])
		check(Maps.WELLS[map].all(func(w: Vector2) -> bool: return t.edge(w) < -1.5), "%s: the wells stand on the ground" % name)
		check(Structure.SPOTS[map].all(func(w: Vector2) -> bool: return t.edge(w) < -2.0), "%s: so does what one can use" % name)
		for site: Dictionary in Maps.SITES[map]:
			for stone: Vector3 in site["stones"]:
				var at: Vector2 = site["at"] + Vector2(stone.x, stone.y)
				check(t.edge(at) < 0.5, "%s: %s stands on it (%.1f)" % [name, site["model"], t.edge(at)])
		# Everything that is ground can be reached on foot.
		var seen := {}
		var open: Array[Vector2i] = [Vector2i((Maps.HOMES[map] + Vector2(Horde.HALF, Horde.HALF)) / Terrain.STEP)]
		seen[open[0]] = true
		while not open.is_empty():
			var at: Vector2i = open.pop_back()
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var to := at + way
				if to.x < 0 or to.y < 0 or to.x >= Terrain.NODES or to.y >= Terrain.NODES or seen.has(to) or t.field[to.y * Terrain.NODES + to.x] > -1.2:
					continue
				seen[to] = true
				open.append(to)
		var ground := 0
		for d in t.field:
			ground += 1 if d <= -1.2 else 0
		check(seen.size() == ground, "%s: no part is cut off (%d of %d), %d square metres" % [name, seen.size(), ground, ground * Terrain.STEP * Terrain.STEP])
		var throne := Terrain.new(map, [], true)
		one_open_ground(name, t, 12.0, 20.0)
		one_open_ground(name + ", the king's place", throne, 8.0, 21.0)
		check(throne.edge(Vector2(0, 17)) < -2.0 and throne.edge(Vector2(-4, 17)) < -1.0 and throne.edge(Vector2(4, 17)) < -1.0 and throne.rocks.is_empty(), "%s: room for five before the king" % name)


## For every node of the grid: how far the nearest one is for which `belongs` says yes, in metres.
func distances(t: Terrain, belongs: Callable) -> PackedFloat32Array:
	var n := Terrain.NODES
	var way: Array[Vector2i] = []
	for k in n * n:
		way.append(Vector2i.ZERO if belongs.call(k) else Vector2i(999, 999))
	for back in [false, true]:                                  # once from each corner, handing on the way to the nearest
		for i in n * n:
			var k: int = n * n - 1 - i if back else i
			var side := -1 if back else 1
			for step: Vector2i in [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]:
				var x: int = k % n + step.x * side
				var z: int = k / n + step.y * side
				if x >= 0 and z >= 0 and x < n and z < n:
					var other := way[z * n + x] + step * side
					if other.length_squared() < way[k].length_squared():
						way[k] = other
	var out := PackedFloat32Array()
	for v in way:
		out.append(Vector2(v).length() * Terrain.STEP)
	return out


## How many pieces there are of what `belongs`.
func pieces(belongs: Callable) -> int:
	var n := Terrain.NODES
	var seen := PackedByteArray()
	seen.resize(n * n)
	var count := 0
	for start in n * n:
		if seen[start] or not belongs.call(start):
			continue
		count += 1
		seen[start] = 1
		var open := PackedInt32Array([start])
		while not open.is_empty():
			var k := open[-1]
			open.resize(open.size() - 1)
			for q: int in [k - 1 if k % n > 0 else -1, k + 1 if k % n < n - 1 else -1, k - n, k + n]:
				if q >= 0 and q < n * n and seen[q] == 0 and belongs.call(q):
					seen[q] = 1
					open.append(q)
	return count


## One piece without a hole, and no corridor: a ball of this radius rolls from any place to any other, and its middle comes
## within `reach` of every corner. All ways in lie around the outside.
func one_open_ground(name: String, t: Terrain, ball: float, reach: float) -> void:
	var beyond := pieces(func(k: int) -> bool: return t.field[k] >= 0.0)
	check(beyond == 1, "%s: no hole in it (%d)" % [name, beyond - 1])
	var room := distances(t, func(k: int) -> bool: return t.field[k] >= 0.0)
	var cores := pieces(func(k: int) -> bool: return room[k] > ball)
	check(cores == 1, "%s: one open ground, a ball %.0f m wide rolls through all of it (%d)" % [name, ball * 2.0, cores])
	var off := distances(t, func(k: int) -> bool: return room[k] > ball)
	var far := 0.0
	for k in t.field.size():
		if t.field[k] < 0.0:
			far = maxf(far, off[k])
	check(far < reach, "%s: no corner is further than %.1f m from its middle" % [name, far])
	check(Array(t.gates).all(func(at: Vector2) -> bool: return t.edge(at) > Terrain.GATE_NEAR - 0.3), "%s: everybody comes from beyond the edge" % name)


## The horde comes from beyond the edge and gets to the players.
func test_from_outside() -> void:
	for map in Maps.LIST.size():
		var s := RunSim.new(3, [Hero.MAGE, Hero.ARCHER], [], 0, map)
		hush(s, true)
		for p in s.players:
			p.max_hp = 1e9
			p.hp = 1e9
			p.bolt_damage = 0.0
		var seen := {}
		var inside := 0
		var near := INF
		var late := 0
		var came := 0
		for k in 60 * 45:
			for p in s.players:
				p.hp = 1e9
			s.tick(idle(2))
			while s.phase == RunSim.Phase.CHOOSING:
				s.choose(0, 0)
				s.choose(1, 0)
			for t in Horde.TYPES:
				for i in range(t * Horde.SEG, t * Horde.SEG + s.horde.count[t]):
					var at := Vector2(s.horde.px[i], s.horde.pz[i])
					var id := s.horde.uid[i]
					if not seen.has(id):
						seen[id] = s.time
						inside += 1 if s.horde.terrain.edge(at) < 1.0 else 0
						near = minf(near, at.distance_to(s.players[0].pos))
					elif seen[id] > 0.0 and at.distance_to(s.players[0].pos) < 9.0:
						came += 1
						late += 1 if s.time - float(seen[id]) > 14.0 else 0
						seen[id] = 0.0
		for who: Callable in [s.ring, s._stampede]:              # whole crowds at once as well
			s.horde.clear()
			who.call()
			var least := INF
			for t in Horde.TYPES:
				for i in range(t * Horde.SEG, t * Horde.SEG + s.horde.count[t]):
					least = minf(least, s.horde.terrain.edge(Vector2(s.horde.px[i], s.horde.pz[i])))
			check(s.horde.alive > 15 and least > 2.0, "%s: %d at once, the nearest %.1f m beyond the edge" % [Maps.LIST[map]["name"], s.horde.alive, least])
		check(inside == 0 and seen.size() > 30 and near > 15.0, "%s: %d came, nobody out of thin air (%d), none closer than %.0f m" % [Maps.LIST[map]["name"], seen.size(), inside, near])
		var lost := seen.values().filter(func(t: float) -> bool: return t > 0.0 and s.time - t > 16.0).size()
		check(came > 30 and (late + lost) * 10 <= came, "%s: %d of them got here, %d took longer than 14 s, %d never came" % [Maps.LIST[map]["name"], came, late, lost])


# --- damage types, traits and stones -------------------------------------------------------------

## A run for one hero with these stones of this tier, his E and R ready, nothing else on the map.
func with_stones(hero: int, e: Array, r: Array, tier := 1, people := 1) -> RunSim:
	var tiers := {}
	for id in Stones.KEYS:
		tiers[id] = tier
	var sockets: Array[StringName] = []
	for list: Array in [e, r]:
		for n in Stones.SLOTS:
			sockets.append(list[n] if n < list.size() else &"")
	var heroes: Array[int] = []
	for n in people:
		heroes.append(hero)
	var s := RunSim.new(11, heroes, [Perks.pack([], Array(Perks.LOCKS), tiers, sockets)])
	hush(s)
	for p in s.players:
		p.level = PlayerState.ULT_LEVEL
		p.regen = 0.0
		p.crit = 0.0
	return s


func use(s: RunSim, r := false, at := Vector2(3, 0), ticks := 1) -> void:
	var c := idle(s.players.size())
	c[0].cast = not r
	c[0].ultimate = r
	for k in 2:                             # the horde finds its places first
		for p in s.players:
			p.bolt_wait = 1e6
		s.tick(idle(s.players.size()))
	c[0].aim = s.players[0].pos + at
	s.tick(c)
	for k in ticks - 1:
		for p in s.players:
			p.bolt_wait = 1e6
		s.tick(idle(s.players.size()))


func test_damage_types() -> void:
	var s := RunSim.new(3, [Hero.MAGE, Hero.WARRIOR])
	var h := s.horde
	var at := func(slot: int, id: StringName) -> float: return h.force[slot * Horde.SOURCES + Arsenal.index(id)]
	check(absf(at.call(0, &"missiles") - 1.12) < 0.001 and absf(at.call(0, &"axes") - 0.75) < 0.001 and absf(at.call(0, &"lightning") - 1.12 * Traits.FOND) < 0.001, "a mage is good with magic, better with his favourites and bad with axes")
	check(at.call(1, &"blade") > 1.0 and at.call(1, &"meteor") < 1.0 and at.call(1, &"guide") == 1.0 and at.call(1, &"thorns") == 1.0, "a warrior the other way round, and the map's helpers are neither")
	h.force[5] = 77.0
	for k in 5:
		s.tick(idle(2))
	check(h.force[5] == 77.0, "the table is not made again while nothing changes")
	var before: float = at.call(0, &"missiles")
	Upgrades.apply(s.players[0], &"might")
	Upgrades.apply(s.players[0], &"sorcery")
	Upgrades.apply(s.players[0], &"sorcery")
	s.tick(idle(2))
	check(absf(at.call(0, &"missiles") - before - 0.2) < 0.001 and absf(at.call(0, &"axes") - 0.85) < 0.001 and h.force[5] != 77.0, "each passive helps its own kind of damage")
	var typed := true
	for id: StringName in Arsenal.LIST:
		if Arsenal.kind(id) in [Arsenal.Kind.WEAPON, Arsenal.Kind.SKILL, Arsenal.Kind.ULT]:
			typed = typed and Arsenal.type(id) != Arsenal.Type.NONE
	check(typed, "every weapon and ability is one or the other")
	# The cards lean the same way, or everybody would end up with the same weapons again.
	var seen := [{}, {}]
	for n in 2:
		var p := s.players[n]
		p.ranks.clear()
		p.weapons.clear()
		p.passives.clear()
		Upgrades.starter(p)
		for k in 600:
			for id in Upgrades.roll_offers(p, s.offer_rng, 3):
				seen[n][id] = int(seen[n].get(id, 0)) + 1
	check(seen[0][&"lightning"] > 2 * int(seen[1].get(&"lightning", 0)) and seen[1][&"axes"] > 2 * int(seen[0].get(&"axes", 0)) and seen[0][&"sorcery"] > 3 * int(seen[1].get(&"sorcery", 0)), "a mage is offered other cards than a warrior")


func test_traits() -> void:
	var fine := Traits.LIST.size() == Hero.COUNT
	var fond := true
	for hero in Hero.COUNT:
		var lines := Traits.lines(hero)
		var good := lines.filter(func(l: Array) -> bool: return l[1]).size()
		fine = fine and good >= 2 and lines.size() - good >= 2
		for id: StringName in Traits.LIST[hero]["fond"]:
			fond = fond and id in Arsenal.COMMON and Arsenal.type(id) == Arsenal.HERO_TYPE[hero]
		var s := RunSim.new(1, [hero])
		fine = fine and s.players[0].speed == PlayerState.SPEED and s.players[0].hp == s.players[0].max_hp
	check(fine, "every class has good and bad sides, and all run equally fast")
	check(fond, "the favourite weapons are common ones of the class's own kind of damage")


func test_stones_of_harm() -> void:
	# The same R on two strong creatures, with and without the stone.
	var hit := func(stones: Array, hurt: bool, type: int) -> float:
		var s := with_stones(Hero.MAGE, [], stones)
		var foe := s.horde.spawn(type, Vector2(4, 0), 1e6)
		if hurt:
			s.horde.hp[foe] = 4e5
		var before := s.horde.hp[foe]
		use(s, true)
		return before - s.horde.hp[foe]
	var more := func(id: StringName) -> float: return 1.0 + Stones.number(id, Stones.R, 1, "share", Hero.MAGE)
	var plain: float = hit.call([], false, EnemyTypes.BRUTE)
	check(plain > 100.0 and is_equal_approx(hit.call([], true, EnemyTypes.BRUTE), plain), "without stones it is always the same")
	check(absf(hit.call([&"obsidian"], true, EnemyTypes.BRUTE) / plain - more.call(&"obsidian")) < 0.001 and is_equal_approx(hit.call([&"obsidian"], false, EnemyTypes.BRUTE), plain), "obsidian: harder on the wounded")
	check(absf(hit.call([&"garnet"], false, EnemyTypes.ELITE) / hit.call([], false, EnemyTypes.ELITE) - more.call(&"garnet")) < 0.001 and is_equal_approx(hit.call([&"garnet"], false, EnemyTypes.BRUTE), plain), "garnet: harder on giants")
	check(absf(hit.call([&"onyx"], false, EnemyTypes.BRUTE) / plain - more.call(&"onyx")) < 0.001, "onyx: harder on everybody")
	var s := with_stones(Hero.MAGE, [], [&"onyx"])
	use(s, true)
	check(absf(s.players[0].hp - 88.0) < 0.01, "and it costs health (%.1f)" % s.players[0].hp)
	s = with_stones(Hero.MAGE, [], [&"onyx"])
	s.players[0].hp = 3.0
	use(s, true)
	check(s.players[0].hp == 1.0 and s.players[0].alive, "but never the last of it")
	s = with_stones(Hero.MAGE, [], [&"moonstone"])
	var foe := s.horde.spawn(EnemyTypes.BRUTE, Vector2(4, 0), 1e6)
	s.horde.slowed[foe] = 99.0
	use(s, true)
	check(absf((1e6 - s.horde.hp[foe]) / plain - more.call(&"moonstone")) < 0.001, "moonstone: harder on the slowed")
	s = with_stones(Hero.MAGE, [], [&"quartz"], 3)
	var crits := 0
	for k in 40:
		s.players[0].ult_wait = 0.0
		if k == 0:
			for n in 20:
				s.horde.spawn(EnemyTypes.BRUTE, Exact.from_angle(n * 0.3) * 5.0, 1e9)
		use(s, true)
		for i in range(3, s.horde.hits.size(), 5):
			crits += int(s.horde.hits[i])
	var due := 800.0 * Stones.number(&"quartz", Stones.R, 3, "share", Hero.MAGE)
	check(absf(crits - due) < 60.0, "quartz: as many blows are critical as it says (%d of 800, %.0f)" % [crits, due])
	# Tiger's eye and amethyst change the whole kind of damage for a while.
	s = with_stones(Hero.WARRIOR, [&"tigereye", &"amethyst"], [])
	use(s)
	var force := func(id: StringName) -> float: return s.horde.force[Arsenal.index(id)]
	check(absf(force.call(&"blade") - 1.1) < 0.001 and absf(force.call(&"aura") - 1.1) < 0.001, "tiger's eye and amethyst make everything of their kind stronger")
	for k in 60 * 5:
		s.tick(idle())
	check(absf(force.call(&"blade") - 1.0) < 0.001 and absf(force.call(&"aura") - 1.0) < 0.001, "for a few seconds")
	# Ruby and flint strike themselves.
	s = with_stones(Hero.MAGE, [&"ruby", &"flint"], [])
	s.horde.spawn(EnemyTypes.BRUTE, Vector2(3, 0), 1e6)
	use(s, false, Vector2(3, 0), 90)
	var ruby := s.horde.tally[Arsenal.index(&"ruby")]
	var flint := s.horde.tally[Arsenal.index(&"flint")]
	check(absf(ruby - 26.0 * Stones.growth(PlayerState.ULT_LEVEL)) < 0.1 and flint > 10.0, "ruby burns once where the ability strikes, flint flies off at once (%.1f, %.1f)" % [ruby, flint])
	s = with_stones(Hero.EXILE, [], [&"onyx"])
	s.players[0].whole_left = 5.0
	s.tick(idle())
	check(absf(s.horde.force[Arsenal.index(&"runeblade")] - more.call(&"onyx")) < 0.001 and s.horde.part_of[Arsenal.index(&"runeblade")] == Stones.R, "the exile's whole sword belongs to his R")


func test_stones_of_flow() -> void:
	var s := with_stones(Hero.MAGE, [&"sapphire"], [])
	check(absf(s.players[0].recovery(Stones.E) / s.players[0].recovery(Stones.R) - 1.15) < 0.001, "sapphire: this ability recovers quicker")
	s = with_stones(Hero.MAGE, [], [&"amber"])
	for n in 30:
		s.horde.spawn(EnemyTypes.GRUNT, Exact.from_angle(n * 0.2) * 5.0, 5.0)
	use(s, true)
	check(s.horde.deaths.size() == 120 and absf(s.players[0].ult_wait - (45.0 - 6.0)) < 0.05, "amber: thirty dead shorten R by six seconds (%.2f)" % s.players[0].ult_wait)
	for n in 400:
		s.horde.spawn(EnemyTypes.GRUNT, Exact.from_angle(n * 0.2) * (3.0 + n * 0.015), 5.0)
	s.players[0].ult_wait = 0.0
	use(s, true)
	check(absf(s.players[0].ult_wait - 45.0 * 0.85) < 0.05, "but never by more than what it says (%.2f)" % s.players[0].ult_wait)
	s = with_stones(Hero.MAGE, [&"lapis"], [&"lapis"])
	check(s.players[0].stones() == 1, "nothing sits in a hero twice")
	s.players[0].ult_wait = 20.0
	use(s)
	check(absf(s.players[0].ult_wait - 19.16) < 0.06, "lapis: E brings R closer (%.2f)" % s.players[0].ult_wait)
	s = with_stones(Hero.MONK, [], [&"lapis"])
	s.players[0].charges = 0
	s.players[0].skill_wait = 3.0
	var pace := s.players[0].recovery(Stones.E)
	use(s, true)
	check(s.players[0].charges == s.players[0].charge_top and absf(s.players[0].recovery(Stones.E) / pace - 1.4) < 0.001, "and R fills E up and quickens it")


func test_stones_of_guard() -> void:
	var s := with_stones(Hero.MAGE, [], [&"emerald", &"pearl", &"coral"], 1, 3)
	for p in s.players:
		p.hp = 50.0
	s.players[1].pos = s.players[0].pos + Vector2(3, 0)
	s.players[2].pos = s.players[0].pos + Vector2(20, 0)
	use(s, true)
	var p := s.players[0]
	check(absf(p.hp - 81.0) < 0.1 and p.max_hp == 106.0 and absf(s.players[1].hp - 62.5) < 0.1 and s.players[2].hp == 50.0, "emerald heals me and half as much whoever is near, coral makes me bigger (%.1f, %.1f)" % [p.hp, s.players[1].hp])
	check(absf(p.shield - 26.0) < 0.01 and absf(s.players[1].shield - 13.0) < 0.01 and s.players[2].shield == 0.0, "pearl shields us the same way (%.1f, %.1f)" % [p.shield, s.players[1].shield])
	check(p.healed[&"emerald"] > 20.0 and p.healed_friends > 7.0, "and the table knows it")
	for k in 20:
		p.ult_wait = 0.0
		use(s, true)
	check(p.max_hp == 140.0, "coral stops at forty")
	for k in 60 * 9:
		s.tick(idle(3))
	check(p.shield == 0.0, "the pearl's shield fades")
	s = with_stones(Hero.MAGE, [], [&"bloodstone", &"jade"])
	p = s.players[0]
	p.hp = 20.0
	for n in 20:
		s.horde.spawn(EnemyTypes.BRUTE, Exact.from_angle(n * 0.3) * 6.0, 1e6)
	var feet := p.speed
	use(s, true)
	check(absf(p.hp - 40.0) < 0.1 and p.healed[&"bloodstone"] > 19.9, "bloodstone gives back up to a fifth (%.1f)" % p.hp)
	s.tick(idle())
	check(p.armor == 7.0 and p.speed > feet * 1.15, "jade: armour and quick feet")
	var parts := 0.0
	for part in Care.armor(p):
		parts += part[1]
	check(absf(parts - p.armor) < 0.001, "which the table can tell apart")
	for k in 60 * 9:
		p.pos = Vector2(40, 40)
		s.tick(idle())
	check(p.armor == 0.0 and is_equal_approx(p.speed, feet), "until it is over")


func test_stones_of_hold() -> void:
	var s := with_stones(Hero.WARRIOR, [], [&"aquamarine", &"opal"])
	var foe := s.horde.spawn(EnemyTypes.BRUTE, Vector2(4, 0), 1e6)
	use(s, true)
	check(s.horde.slowed[foe] > s.horde.now + 2.0 and s.zones.any(func(z: Dictionary) -> bool: return z["source"] == &"opal"), "aquamarine slows, opal opens a whirl where it struck")
	use(s, true, Vector2(3, 0), 30)
	check(s.zones.filter(func(z: Dictionary) -> bool: return z["source"] == &"opal").size() == 1, "one for each use")
	var a := with_stones(Hero.ARCHER, [], [])
	var b := with_stones(Hero.ARCHER, [], [&"starstone"])
	for one: RunSim in [a, b]:
		use(one, true)
	check(absf(float(b.rains[0]["radius"]) / float(a.rains[0]["radius"]) - 1.16) < 0.001 and absf(float(b.rains[0]["seconds"]) / float(a.rains[0]["seconds"]) - 1.16) < 0.001 and b.players[0].area == 1.0, "starstone: wider and longer, this ability alone")
	b = with_stones(Hero.DRUID, [], [&"starstone"])
	use(b, true)
	b.tick(idle())
	check(absf(b.players[0].area - 1.16) < 0.001, "a bear is bigger as long as he is a bear")
	b.players[0].star_left = 0.0
	b.tick(idle())
	b.tick(idle())
	check(absf(b.players[0].area - 1.0) < 0.001, "and then no longer")


## The size of the last thing of this kind that an ability left in `list`, and of the first one.
func sizes(hero: int, r: bool, stone: bool, evolved: bool, list: StringName, key: String, kind: StringName, ticks: int) -> Array[float]:
	var s := with_stones(hero, [] if r or not stone else [&"starstone"], [&"starstone"] if r and stone else [], 3)
	var p := s.players[0]
	p.safe_left = 60.0
	if evolved:
		p.ranks[Stones.ability(hero, Stones.R if r else Stones.E)] = Arsenal.EVOLVED
	for k in 12:
		s.horde.spawn(EnemyTypes.BRUTE, Exact.from_angle(k * 0.5236) * 3.2, 1e7)
	var out: Array[float] = []
	for k in ticks:
		var c := idle()
		c[0].aim = p.pos + Vector2(3, 0)
		c[0].cast = k == 2 and not r
		c[0].ultimate = k == 2 and r
		if hero != Hero.EXILE or not r:
			p.bolt_wait = 1e6
		s.tick(c)
		for thing: Dictionary in s.get(list):
			if kind == &"" or thing.get("kind", thing.get("source", &"")) == kind:
				out.append(float(thing[key]))
	if out.is_empty():
		out.append(0.0)
	return out


## What comes after the use is as wide as the use itself: landings, traps, totems, second waves, the last beat.
func test_starstone_reaches_what_comes_later() -> void:
	for row: Array in [
			[Hero.BARBARIAN, false, false, &"bursts", "radius", &"quake", 60], [Hero.BARBARIAN, false, true, &"bursts", "radius", &"quake", 110],
			[Hero.BARBARIAN, true, true, &"bursts", "radius", &"fury", 620], [Hero.WARRIOR, false, true, &"bursts", "radius", &"quake", 60],
			[Hero.WARRIOR, true, true, &"roars", "radius", &"", 120], [Hero.MONK, false, true, &"zones", "radius", &"whirl", 60],
			[Hero.EXILE, false, false, &"bursts", "radius", &"gust", 40], [Hero.EXILE, true, false, &"swings", "reach", &"", 200],
			[Hero.ROCKETEER, false, false, &"bursts", "radius", &"firework", 120], [Hero.SHAMAN, false, false, &"bursts", "radius", &"claw", 120],
			[Hero.SEER, true, false, &"slams", "length", &"", 120], [Hero.MAGE, true, true, &"novas", "radius", &"", 420],
			[Hero.DRUID, false, true, &"zones", "radius", &"vines", 420], [Hero.BARD, true, false, &"bursts", "radius", &"applause", 620],
			[Hero.PRIEST, true, true, &"miracles", "radius", &"", 90]]:
		var plain := sizes(row[0], row[1], false, row[2], row[3], row[4], row[5], row[6])
		var wide := sizes(row[0], row[1], true, row[2], row[3], row[4], row[5], row[6])
		var more: float = Stones.number(&"starstone", Stones.R if row[1] else Stones.E, 3, "share", row[0])
		var least := 1.0 + more * (0.24 if row[3] == &"slams" else 0.55 if row[3] == &"swings" else 0.99)
		check(plain[-1] > 0.0 and (wide[0] >= plain[0] * least or row[3] == &"swings") and wide[-1] >= plain[-1] * least and wide[-1] <= plain[-1] * (1.0 + more * 1.01), "starstone with %s (%s): %s without, %s with it" % [Stones.ability(row[0], Stones.R if row[1] else Stones.E), row[3], [plain[0], plain[-1]], [wide[0], wide[-1]]])


func test_stones_and_what_abilities_do_by_themselves() -> void:
	# The aquamarine's long slow outlives the short one of the ability itself.
	for row: Array in [[Hero.BARBARIAN, 40 + int(BarbarianHero.GATHER * 60.0), 1.5], [Hero.PRIEST, 40, 0.6], [Hero.WARRIOR, 20, 1.5]]:
		var s := with_stones(row[0], [&"aquamarine"], [], 3)
		var foe := s.horde.spawn(EnemyTypes.BRUTE, Vector2(2.6, 0), 1e7)
		use(s, false, Vector2(3, 0), row[1])
		check(s.horde.slowed[foe] > s.horde.now + float(row[2]), "aquamarine with %s: %.2f s left" % [Stones.ability(row[0], Stones.E), s.horde.slowed[foe] - s.horde.now])
	# Hooks, wings and the plague hold first and hurt then, so the moonstone always finds somebody.
	for row: Array in [[Hero.WARDEN, false, 1], [Hero.EXILE, false, 3], [Hero.BLOODLORD, true, 1]]:
		var hurt: Array[float] = []
		for stone in 2:
			var s := with_stones(row[0], [&"moonstone"] if stone and not row[1] else [], [&"moonstone"] if stone and row[1] else [], 3)
			s.horde.spawn(EnemyTypes.BRUTE, Vector2(3, 0), 1e7)
			for k in row[2]:
				s.players[0].skill_wait = 0.0
				s.players[0].pos = Vector2.ZERO
				var near := EnemyTypes.BRUTE * Horde.SEG
				s.horde.px[near] = 3.0
				s.horde.pz[near] = 0.0
				s.horde.tally.fill(0.0)
				use(s, row[1], Vector2(3, 0), 20 if not row[1] else 200)
			hurt.append(s.horde.tally[Arsenal.index(Stones.ability(row[0], Stones.R if row[1] else Stones.E))])
		check(hurt[0] > 0.0 and hurt[1] > hurt[0] * 1.3, "moonstone with %s: %.0f without, %.0f with it" % [Stones.ability(row[0], Stones.R if row[1] else Stones.E), hurt[0], hurt[1]])
	# The arms her E calls strike in its name.
	var s := with_stones(Hero.SEER, [&"onyx"], [], 3)
	s.horde.spawn(EnemyTypes.BRUTE, Vector2(9, 0), 1e7)
	SeaHero.plant(s, 0, &"tentacles", Vector2(7, 0), 20.0)
	for k in 5:
		s.tick(idle())
	s.horde.tally.fill(0.0)
	use(s, false, Vector2(-8, 0), 3)
	check(s.horde.tally[Arsenal.index(&"depths")] > 0.0 and s.horde.tally[Arsenal.index(&"tentacles")] == 0.0, "arms that E calls belong to E")
	# One landing, one blow.
	for evolved: bool in [false, true]:
		s = with_stones(Hero.BARBARIAN, [], [])
		if evolved:
			s.players[0].ranks[&"slam"] = Arsenal.EVOLVED
		s.horde.spawn(EnemyTypes.BRUTE, Vector2(3, 0), 1e7)
		use(s, false, Vector2(3, 0), 90)
		check(absf(s.horde.tally[Arsenal.index(&"slam")] - s.players[0].slam_damage * s.horde.force[Arsenal.index(&"slam")] * (1.0 + 0.5 * (BarbarianHero.WAVES - 1) * int(evolved))) < 0.5, "he lands once: %.0f" % s.horde.tally[Arsenal.index(&"slam")])
	# What still burns from the last meteor does not take the ruby of this one.
	s = with_stones(Hero.MAGE, [&"ruby"], [])
	s.horde.spawn(EnemyTypes.BRUTE, Vector2(3, 0), 1e7)
	s.players[0].used[0] = 0.0
	s.add_zone(&"fire", &"meteor", 0, Vector2(3, 0), 3.0, 1.0, 0.1, 9.0, true)
	for k in 6:
		s.tick(idle())
	use(s, false, Vector2(-6, 0), 20)
	check(not s.bursts.any(func(b: Dictionary) -> bool: return b["kind"] == &"ruby") and s.horde.armed[0] == 1, "the ruby waits for its own meteor")
	# A pearl is the player's own, whoever gave him one before.
	s = with_stones(Hero.MAGE, [], [&"pearl"], 1, 2)
	s.players[0].shield_givers[&"pearl"] = {1: 0.0}
	use(s, true)
	check(s.players[0].shield_givers[&"pearl"].keys() == [0] and s.players[1].shield_givers[&"pearl"].keys() == [0], "and the friend's is mine")


## Every stone can say what it did, and says the truth: what would be missing without it.
func test_what_stones_gave() -> void:
	var one := func(hero: int, e: Array, r: Array, big := false, with_r := true) -> RunSim:
		var s := with_stones(hero, e, r)
		for n in 8:
			var foe := s.horde.spawn(EnemyTypes.ELITE if big else EnemyTypes.BRUTE, Exact.from_angle(n * 0.7) * 3.0, 1e7)
			s.horde.hp[foe] *= 0.4
			s.horde.slowed[foe] = 99.0
		use(s, with_r, Vector2(3, 0), 30)
		return s
	var bare: RunSim = one.call(Hero.MAGE, [], [], true)
	var ice := bare.horde.tally[Arsenal.index(&"ice")]
	for id: StringName in [&"obsidian", &"garnet", &"moonstone", &"onyx", &"amethyst"]:
		var row := [id, Stones.number(id, Stones.R, 1, "share", Hero.MAGE)]
		var s: RunSim = one.call(Hero.MAGE, [], [row[0]], true)
		var more := s.horde.tally[Arsenal.index(&"ice")] - ice
		check(absf(more / ice - row[1]) < 0.01 and absf(Sockets.gave(s, 0, row[0]) - more) < more * 0.01, "%s gave %.0f and says %.0f" % [row[0], more, Sockets.gave(s, 0, row[0])])
	# Two at once add up: each is credited with what would be missing without it, and none with more than there was.
	var both: RunSim = one.call(Hero.MAGE, [], [&"onyx", &"garnet"], true)
	var all := both.horde.tally[Arsenal.index(&"ice")]
	var two := [Stones.number(&"onyx", Stones.R, 1, "share", Hero.MAGE), Stones.number(&"garnet", Stones.R, 1, "share", Hero.MAGE)]
	check(absf(all / ice - (1.0 + two[0] + two[1])) < 0.01, "two stones on one blow add up")
	check(absf(Sockets.gave(both, 0, &"onyx") - ice * two[0]) < ice * 0.01 and absf(Sockets.gave(both, 0, &"garnet") - ice * two[1]) < ice * 0.01, "and each has given its part")
	# More than a creature has left is nobody's merit.
	var weak := with_stones(Hero.MAGE, [], [&"onyx"])
	weak.horde.spawn(EnemyTypes.GRUNT, Vector2(3, 0), 5.0)
	use(weak, true)
	check(Sockets.gave(weak, 0, &"onyx") == 0.0, "what dies anyway dies without a stone")
	# The ones that save time: as many seconds as it would have taken longer.
	for row: Array in [[&"sapphire", []], [&"lapis", [&"lapis"]]]:
		var waits: Array[float] = []
		for stone: bool in [false, true]:
			var s := with_stones(Hero.MAGE, [row[0]] if stone else [], [])
			s.players[0].ult_wait = 12.0
			use(s)
			var ticks := 0
			while (s.players[0].ult_wait if row[0] == &"lapis" else s.players[0].skill_wait) > 0.0 and ticks < 3000:
				s.players[0].bolt_wait = 1e6
				s.players[0].hp = s.players[0].max_hp
				s.tick(idle())
				ticks += 1
			waits.append(ticks / 60.0)
			if stone:
				check(absf(Sockets.gave(s, 0, row[0]) - (waits[0] - waits[1])) < 0.1, "%s saved %.2f s and says %.2f" % [row[0], waits[0] - waits[1], Sockets.gave(s, 0, row[0])])
	# Somebody who saves up uses gets all of them back, and hears of all of them.
	var exile := with_stones(Hero.EXILE, [], [&"lapis"])
	exile.players[0].charges = 0
	exile.players[0].skill_wait = exile.players[0].skill_cooldown
	use(exile, true, Vector2(3, 0), 1)
	check(absf(Sockets.gave(exile, 0, &"lapis") - exile.players[0].charge_top * exile.players[0].skill_cooldown / exile.players[0].haste) < 0.1, "three uses: %.2f s" % Sockets.gave(exile, 0, &"lapis"))
	var slow := with_stones(Hero.WARRIOR, [], [&"aquamarine", &"coral", &"starstone"])
	for n in 6:
		slow.horde.spawn(EnemyTypes.BRUTE, Exact.from_angle(n) * 3.0, 1e7)
	use(slow, true)
	check(Sockets.gave(slow, 0, &"aquamarine") == 6.0 and Sockets.gave(slow, 0, &"coral") == 6.0 and Sockets.gave(slow, 0, &"starstone") == 1.0, "aquamarine counts heads, coral health, the starstone uses")
	# And the page has a line for every one of the twenty.
	for id in Stones.KEYS:
		var s := with_stones(Hero.WARRIOR, [id], [])
		s.horde.tally[Arsenal.index(id)] = 10.0
		check(not Tip.about(s, 0, id, 11)["lines"].is_empty(), "%s says what it did" % id)


## What the testers found: stones that did more than they should, or nothing.
func test_stones_stay_within_bounds() -> void:
	# Nobody becomes untouchable for good: what hides a hero comes back a little sooner, not twice as often, and lasts no longer.
	for row: Array in [[Hero.BLOODLORD, Stones.E], [Hero.BARBARIAN, Stones.R], [Hero.ROGUE, Stones.R], [Hero.PRIEST, Stones.R]]:
		var share: Array[float] = []
		for stones: Array in [[], [&"sapphire", &"amber", &"starstone"]]:
			var s := with_stones(row[0], stones if row[1] == Stones.E else [], stones if row[1] == Stones.R else [], 3)
			var p := s.players[0]
			p.lasting = 1.75
			p.haste = 1.3
			var hidden := 0
			for k in 60 * 120:
				if k % 20 == 0:
					for n in 4:
						s.horde.spawn(EnemyTypes.GRUNT, p.pos + Exact.from_angle(k + n * 1.5) * 2.5, 3.0)
				p.hp = p.max_hp
				p.xp = 0                            # no cards in between
				p.bolt_wait = 1e6
				var c := idle()
				c[0].cast = row[1] == Stones.E
				c[0].ultimate = row[1] == Stones.R
				c[0].aim = p.pos + Vector2(2, 0)
				s.tick(c)
				hidden += int((p.safe_left > 0.0 and p.hero != Hero.BARBARIAN) or p.wrath_left > 0.0 or p.pool_left > 0.0 or p.dance_left > 0.0)
			share.append(hidden / 7200.0)
		check(share[0] > 0.1 and share[1] >= share[0] and share[1] < share[0] * 1.35 and share[1] < 0.8, "%s out of reach %.0f %% of the time, with three stones %.0f %%" % [HeroInfo.KEYS[row[0]], share[0] * 100.0, share[1] * 100.0])
	# A higher tier of the amber is worth having.
	var waits: Array[float] = []
	for tier: int in [1, 2, 3]:
		var s := with_stones(Hero.MAGE, [], [&"amber"], tier)
		for n in 400:
			s.horde.spawn(EnemyTypes.GRUNT, Exact.from_angle(n * 0.2) * (3.0 + n * 0.015), 5.0)
		use(s, true)
		waits.append(s.players[0].ult_wait)
	check(waits[0] > waits[1] + 1.5 and waits[1] > waits[2] + 1.5, "every tier of the amber does more than the last: %s" % [waits])
	# It works at the king too, blow by blow.
	var s := with_stones(Hero.MAGE, [], [&"amber"])
	s.boss = Boss.new(11, s.time, 1, 0, 0)
	s.horde.reaped[1] = 3
	s.players[0].ult_wait = 40.0
	Sockets.tick_world(s)
	check(absf(s.players[0].ult_wait - 39.4) < 0.001, "three of them are three times as much")
	# Critical blows: as many more as it says, whatever he has already.
	s = with_stones(Hero.WARRIOR, [], [&"quartz"])
	s.players[0].crit = 0.3
	Sockets.forge(s, 0)
	check(absf(s.horde.gems[Sockets.GEMS + Sockets.EDGE] * 0.7 - Stones.number(&"quartz", Stones.R, 1, "share", Hero.WARRIOR)) < 0.001, "quartz: as many of a hundred more are critical as it says")
	# Full health: nothing of the bloodstone is used up, and a moment later it is there.
	s = with_stones(Hero.MAGE, [], [&"bloodstone"])
	for n in 20:
		s.horde.spawn(EnemyTypes.BRUTE, Exact.from_angle(n * 0.3) * 6.0, 1e6)
	use(s, true)
	check(s.players[0].bled[1] == 0.0, "nothing to heal, nothing used up")
	s.players[0].hp = 40.0
	s.horde.drained[1] = 1e5
	Sockets.tick_world(s)
	check(absf(s.players[0].hp - 60.0) < 0.01 and absf(s.players[0].bled[1] - 20.0) < 0.01, "and later it heals in full")
	s = with_stones(Hero.BLOODLORD, [&"bloodstone"], [])
	s.horde.drained[0] = 1e5
	Sockets.tick_world(s)
	check(s.players[0].shield_parts.get(&"bloodstone", 0.0) > 1.0, "what the lord of blood takes too much becomes a shield, as always")
	# Turning back the time does not bring the price of the onyx back, nor does a miracle.
	for hero: int in [Hero.CHRONIST, Hero.PRIEST]:
		s = with_stones(hero, [], [&"onyx"])
		for k in 30:
			s.tick(idle())
		use(s, true)
		check(absf(s.players[0].hp / s.players[0].max_hp - 0.88) < 0.005, "%s pays for the onyx (%.2f)" % [HeroInfo.KEYS[hero], s.players[0].hp / s.players[0].max_hp])
	# Whoever stands in the priest's light is healed by it, out to the ring that is drawn.
	s = with_stones(Hero.PRIEST, [], [&"starstone"], 3, 2)
	s.players[1].pos = s.players[0].pos + Vector2(12.5, 0)
	s.players[1].hp = 20.0
	use(s, true)
	check(float(s.miracles[0]["radius"]) > 12.6 and s.players[1].hp > 50.0, "the starstone widens the healing too (%.1f)" % s.players[1].hp)
	# A blow that slows finds the slowed.
	var slams: Array[float] = []
	for stones: Array in [[], [&"moonstone"]]:
		s = with_stones(Hero.BARBARIAN, stones, [])
		s.horde.spawn(EnemyTypes.BRUTE, Vector2(3, 0), 1e7)
		use(s, false, Vector2(3, 0), 90)
		slams.append(s.horde.tally[Arsenal.index(&"slam")])
	check(absf(slams[1] / slams[0] - 1.0 - float(Stones.DATA[&"moonstone"]["e"]["share"])) < 0.01, "the barbarian's landing and the moonstone: %s" % [slams])


## A pearl lies on top of every other shield, is used up before it, and fades when it says so.
func test_pearl() -> void:
	var s := with_stones(Hero.MAGE, [], [&"pearl"])
	var p := s.players[0]
	p.shield_to(60.0, &"charge")
	p.shield_until = s.time + 30.0
	use(s, true)
	check(absf(p.shield - 86.0) < 0.01, "it comes on top (%.1f)" % p.shield)
	p.ult_wait = 0.0
	use(s, true)
	check(absf(p.shield - 86.0) < 0.01, "but not twice")
	p.shield_off(10.0, s.players)
	check(absf(p.shield_parts[&"pearl"] - 16.0) < 0.01 and absf(p.shield_parts[&"charge"] - 60.0) < 0.01, "it is used up first")
	for k in 60 * 9:
		s.tick(idle())
	check(absf(p.shield - 60.0) < 0.01 and not p.shield_parts.has(&"pearl"), "and fades alone, without keeping the rest or taking it along (%.1f)" % p.shield)
	p.shield_until = s.time + 1.0
	p.ult_wait = 0.0
	use(s, true)
	for k in 60 * 3:
		s.tick(idle())
	check(absf(p.shield - 26.0) < 0.01, "the rest fades and leaves it (%.1f)" % p.shield)
	p.shield_to(maxf(p.bare(), 20.0), &"charge")
	check(absf(p.shield - 46.0) < 0.01 and absf(p.bare() - 20.0) < 0.01, "and another one comes below it, not instead of it (%.1f)" % p.shield)
	p.shield_until = s.time + 1.0
	for k in 60 * 6:
		s.tick(idle())
	check(p.shield == 0.0 and p.shield_parts.is_empty(), "then nothing is left")
	# However strong the shield below it is.
	s = with_stones(Hero.MAGE, [], [&"pearl"])
	s.players[0].shield_to(150.0, &"aegis")
	s.players[0].shield_until = 99.0
	use(s, true)
	check(absf(s.players[0].shield - 176.0) < 0.01, "on top of the great shield too (%.1f)" % s.players[0].shield)
	# Two friends with a pearl each: both are thanked, each for his own.
	s = with_stones(Hero.MAGE, [], [], 1, 3)
	s.players[0].shield_to(5.0, &"pearl", 1)
	s.players[0].shield_to(14.0, &"pearl", 2)
	s.players[0].shield_off(7.0, s.players)
	check(absf(s.players[1].warded[&"pearl"] - 2.5) < 0.01 and absf(s.players[2].warded[&"pearl"] - 4.5) < 0.01, "both are thanked")
	s.players[0].shield_off(7.0, s.players)
	check(absf(s.players[1].warded_friends - 5.0) < 0.01 and absf(s.players[2].warded_friends - 9.0) < 0.01, "to the last point")
	# Nobody has touched it: using it again still starts its time anew.
	s = with_stones(Hero.MAGE, [], [&"pearl"])
	p = s.players[0]
	use(s, true)
	for k in 60 * 7:
		s.tick(idle())
	p.ult_wait = 0.0
	p.hp = p.max_hp
	use(s, true)
	check(p.pearl_until > s.time + 7.9 and absf(p.shield - 26.0) < 0.01, "a whole pearl is renewed (%.1f s)" % (p.pearl_until - s.time))
	# A friend's smaller one lasts longer than mine: his is what is left of it, and he is thanked for it.
	p.pearl_to(13.0, p.pearl_until + 3.0, 0)
	s.time = p.pearl_until
	s._fade_pearl(0)
	check(absf(p.shield - 13.0) < 0.01 and absf(p.shield_parts[&"pearl"] - 13.0) < 0.01, "the smaller one takes over (%.1f)" % p.shield)
	s.time = p.pearl_until
	s._fade_pearl(0)
	check(p.shield == 0.0 and p.shield_parts.is_empty(), "and ends in its turn")
	# A bigger one that ends sooner leaves the smaller one behind.
	s = with_stones(Hero.MAGE, [], [], 1, 2)
	p = s.players[0]
	p.pearl_to(10.0, 9.0, 1)
	p.pearl_to(25.0, 4.0, 0)
	s.time = 4.0
	s._fade_pearl(0)
	p.shield_off(10.0, s.players)
	check(p.shield == 0.0 and absf(s.players[1].warded_friends - 10.0) < 0.01, "the friend's ten points were his")
	# A shield that is put on again as strong as it was does not change hands, however the sum rounds.
	s = with_stones(Hero.PALADIN, [], [])
	p = s.players[0]
	var moved := 0
	for n in 400:
		p.shield = 0.0
		p.shield_parts.clear()
		p.shield_to(19.437 + n * 0.371, &"passive", 0)
		p.pearl_to(9.3672 + n * 0.0137, 5.0, 0)
		p.shield_off(1.733, s.players)
		p.shield_to(maxf(p.bare(), 1.0), &"trail")
		moved += int(p.shield_parts.has(&"trail"))
	check(moved == 0, "nobody takes over another's shield (%d)" % moved)
	# Mine and a friend's under one name: the friend gets his part, I get mine.
	s = with_stones(Hero.PALADIN, [], [], 1, 2)
	p = s.players[0]
	p.shield_to(10.0, &"passive")
	p.shield_to(30.0, &"passive", 1)
	p.shield_off(30.0, s.players)
	check(absf(p.warded[&"passive"] - 10.0) < 0.01 and absf(s.players[1].warded[&"passive"] - 20.0) < 0.01, "ten for me, twenty for him")


## Stones and class have a say in the cards.
func test_what_stones_call() -> void:
	var known := true
	for id in Stones.KEYS:
		var calls: Array = Stones.CALLS[id]
		known = known and calls.size() == 2 and calls[0] in Arsenal.COMMON and calls[1] in Arsenal.PASSIVES and Stones.index(id) >= 0
	check(known, "every stone calls one common weapon and one passive")
	for hero in Hero.COUNT:
		var calm: Array = Traits.LIST[hero]["calm"]
		check(calm.size() == 3 and calm.all(func(id: StringName) -> bool: return id in Arsenal.PASSIVES and id != &"might" and id != &"sorcery" and calm.count(id) == 1), "%s has three passives that suit it" % HeroInfo.KEYS[hero])
	check(Stones.KEYS[Horde.AQUAMARINE] == &"aquamarine" and Horde.GIVERS.map(func(n: int) -> StringName: return Stones.KEYS[n]) == [&"obsidian", &"garnet", &"moonstone", &"quartz", &"onyx"], "the horde knows their places")
	var seen := [{}, {}]
	for n in 2:
		var s := with_stones(Hero.MAGE, [&"opal", &"bloodstone"] if n == 1 else [], [])
		for k in 800:
			for id in Upgrades.roll_offers(s.players[0], s.offer_rng, 3):
				seen[n][id] = int(seen[n].get(id, 0)) + 1
	for id: StringName in [&"vortex", &"bats", &"drain"]:
		check(seen[1][id] > (1.3 if id == &"drain" else 1.7) * int(seen[0][id]), "%s comes more often when a stone calls it: %d and %d" % [id, seen[0][id], seen[1][id]])
	check(seen[0].get(&"might", 0) == 0, "nobody is offered more of a damage he does not deal")
	var mixed := with_stones(Hero.MAGE, [], [])
	mixed.players[0].weapons.append(&"axes")
	check(Upgrades.allowed(mixed.players[0], &"might"), "with an axe in hand he is")
	# What the dice sent away does not come straight back.
	var s := with_stones(Hero.MAGE, [], [])
	var p := s.players[0]
	var again := 0
	for k in 200:
		p.pending_runes = k % 2
		s._roll(p)
		var was := p.offers.duplicate()
		s._roll(p, p.offers)
		again += p.offers.filter(func(id: StringName) -> bool: return id in was).size()
		check(p.offers.size() == RunSim.OFFERS, "and there are still three")
	check(again == 0, "the dice bring three others (%d came back)" % again)


func test_every_stone_with_everybody() -> void:
	var texts := true
	var worst := 0
	for hero in Hero.COUNT:
		for id in Stones.KEYS:
			for part: int in [Stones.E, Stones.R]:
				for tier in [1, 2, 3]:
					var says := Stones.says(id, part, tier, hero, 20)
					texts = texts and not "{" in says and says.length() > 12
		# Every stone once in E and once in R, in threes, in a small crowd.
		for n in 7:
			var three := []
			for k in 3:
				three.append(Stones.KEYS[(n * 3 + k) % Stones.KEYS.size()])
			for r in 2:
				var s := with_stones(hero, three if r == 0 else [], three if r == 1 else [], 3)
				for k in 24:
					s.horde.spawn(EnemyTypes.GRUNT if k % 3 else EnemyTypes.BRUTE, Exact.from_angle(k * 0.7) * (1.5 + k * 0.2), 300.0)
				var p := s.players[0]
				p.safe_left = 5.0
				use(s, r == 1, Vector2(3, 0), 90)
				if not p.alive or p.hp > p.max_hp + 0.01 or is_nan(p.hp) or p.area > 1.5:
					worst += 1
					print("hero %d, %s in %s: alive %s, %.1f of %.1f, area %.2f" % [hero, three, "ER"[r], p.alive, p.hp, p.max_hp, p.area])
	check(texts, "every stone says what it does for every hero")
	check(worst == 0, "every stone works in every E and R")


func test_stones_fall() -> void:
	var s := quiet_sim(3)
	s.players[2].gone = true
	s.horde.spawn(EnemyTypes.WARLORD, Vector2(4, 0), 1.0)
	s.horde.source = 0
	s.horde.damage(EnemyTypes.WARLORD * Horde.SEG, 5.0, Vector2.ZERO, 0)
	var c := idle(3)
	c[2].gone = true
	s._collect_deaths()
	check(s.players[0].finds.size() == 1 and s.players[1].finds.size() == 1 and s.players[2].finds.is_empty() and s.stones_fell.size() == 2, "the black knight leaves a stone for everybody who is there")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var p := PlayerState.new()
	p.owned = PackedByteArray()
	p.owned.resize(Stones.KEYS.size())
	p.owned.fill(3)
	p.owned[7] = 0
	p.owned[9] = 0
	var new := 0
	for k in 200:
		new += int(Stones.draw(p, rng) in [Stones.KEYS[7], Stones.KEYS[9]])
	check(new > 110, "rather those one does not have (%d of 200)" % new)
	for hero in Hero.COUNT:
		var tiers := {&"ruby": 1, &"flint": 1, &"emerald": 2, &"opal": 3}
		var all := {}
		for id in Stones.KEYS:
			all[id] = 2
		var few := Stones.suggest(hero, tiers)
		var many := Stones.suggest(hero, all)
		if few.count(&"") != 2 or many.count(&"") != 0 or many.any(func(id: StringName) -> bool: return many.count(id) > 1):
			check(false, "suggestions for %d: %s %s" % [hero, few, many])
	# Every class is offered a set of its own, and every stone is somebody's.
	var sets := []
	var somebody := {}
	for hero in Hero.COUNT:
		var all := {}
		for id in Stones.KEYS:
			all[id] = 1
		sets.append(Stones.suggest(hero, all))
		for id: StringName in sets[hero]:
			somebody[id] = true
	var alike := 0
	var pairs := 0
	for a in Hero.COUNT:
		for b in range(a + 1, Hero.COUNT):
			if Arsenal.HERO_TYPE[a] == Arsenal.HERO_TYPE[b]:
				pairs += 1
				alike += sets[a].filter(func(id: StringName) -> bool: return id in sets[b]).size()
	check(somebody.size() == Stones.KEYS.size() and alike < pairs * 3.5, "the suggestions differ: %d stones are somebody's, two classes of a kind share %.1f" % [somebody.size(), float(alike) / pairs])


func test_stones_travel() -> void:
	var sockets: Array[StringName] = [&"ruby", &"", &"opal", &"emerald", &"ruby", &"pearl"]
	var b := Perks.pack([3, 1], [&"bell"], {&"ruby": 2, &"opal": 3, &"emerald": 1, &"starstone": 1}, sockets)
	check(b.size() == Perks.size() and b.all(func(n: int) -> bool: return n >= 0 and n < 256), "stones travel as bytes")
	var s := RunSim.new(1, [Hero.MAGE], [b])
	var p := s.players[0]
	check(p.sockets == ([&"ruby", &"", &"opal", &"emerald", &"", &""] as Array[StringName]) and p.tiers == ([2, 0, 3, 1, 0, 0] as Array[int]) and p.owned[19] == 1, "nobody brings a stone twice or one he does not have: %s %s" % [p.sockets, p.tiers])
	var wild := []
	for i in Perks.size():
		wild.append(255)
	p = RunSim.new(1, [Hero.MAGE], [wild]).players[0]
	check(p.stones() == 0, "nonsense from a stranger is no stone")
	p = RunSim.new(1, [Hero.MAGE], [[5, 5]]).players[0]
	check(p.stones() == 0, "and without a list there are none")
	# A copy of a run goes on with the same stones.
	var a := with_stones(Hero.DRUID, [&"ruby", &"amber", &"jade"], [&"starstone", &"onyx", &"opal"], 2)
	for k in 12:
		a.horde.spawn(EnemyTypes.GRUNT, Exact.from_angle(k * 0.7) * 3.0, 200.0)
	use(a, true, Vector2(3, 0), 20)
	var copy := RunSim.new(1, [Hero.MAGE])
	Snapshot.load_into(copy, Snapshot.save(a))
	for k in 400:
		for one: RunSim in [a, copy]:
			var c := idle()
			c[0].cast = k % 7 == 0
			c[0].aim = Vector2(2, 2)
			one.tick(c)
	check(Snapshot.fingerprint(a) == Snapshot.fingerprint(copy) and copy.players[0].sockets == a.players[0].sockets, "a copy of a run has the same stones")


func test_stones_are_kept() -> void:
	clear_progress()
	Progress.stones = {}
	Progress.builds = {}
	Progress.best = {"win0": 1, "win3": 2}
	Progress.deeds = ["knight"]
	Progress.thanked = false
	Progress._thank()
	check(Progress.tiers().size() == Stones.FIRST.size() + 3 and Progress.copies(&"ruby") == 1, "old victories are thanked for with stones: %s" % Progress.stones)
	var s := quiet_sim()
	s.players[0].finds.assign([&"ruby", &"ruby", &"onyx"])
	s.players[0].gold = 40.0
	var purse := Progress.gold
	Progress.take_home(s, 0)
	check(Progress.gold == purse + 40, "the gold of a run comes home")
	check(Progress.copies(&"ruby") == 3 and Progress.tiers()[&"ruby"] == 2 and Progress.copies(&"onyx") == 1 and Progress.found.size() == 3 and Progress.found[1]["tier"] == 2, "three of the same are the second tier")
	var between := quiet_sim()
	between.spawn_rng.seed = 98
	Progress.take_home(between, 0)
	s.players[0].finds.append(&"onyx")
	s.players[0].gold = 55.0
	Progress.take_home(s, 0)
	check(Progress.copies(&"ruby") == 3 and Progress.copies(&"onyx") == 2 and Progress.found.size() == 1 and Progress.gold == purse + 55, "who comes back to a run is paid for what is new only, also after another run")
	Progress.stones["ruby"] = 6
	var gold := Progress.gold
	var again := quiet_sim()
	again.spawn_rng.seed = 99
	again.players[0].finds.assign([&"ruby"])
	Progress.take_home(again, 0)
	check(Progress.copies(&"ruby") == 6 and Progress.gold == gold + Stones.SPARE_GOLD, "what is too many becomes gold")
	Progress.socket(Hero.MAGE, 0, &"ruby")
	Progress.socket(Hero.MAGE, 4, &"flint")
	Progress.socket(Hero.MAGE, 1, &"ruby")
	check(Progress.build(Hero.MAGE) == ([&"", &"ruby", &"", &"", &"flint", &""] as Array[StringName]), "a stone sits in one place only")
	Progress.socket(Hero.MAGE, 4, &"ruby")
	check(Progress.build(Hero.MAGE) == ([&"", &"flint", &"", &"", &"ruby", &""] as Array[StringName]), "two change places")
	Progress.socket(Hero.MAGE, 2, &"lapis")
	check(Progress.build(Hero.MAGE)[2] == &"", "what one does not have stays out")
	Progress.set_tab(Hero.MAGE, 1)
	check(Progress.build(Hero.MAGE).count(&"") == 6 and Progress.build(Hero.ARCHER).count(&"") == 6, "each set and each hero has its own")
	Progress.socket(Hero.MAGE, 5, &"emerald")
	Progress.stones = {}
	Progress.builds = {}
	Progress.load_all()
	check(Progress.copies(&"ruby") == 6 and Progress.tab(Hero.MAGE) == 1 and Progress.build(Hero.MAGE)[5] == &"emerald", "and is still there next time")
	Progress.set_tab(Hero.MAGE, 0)
	check(Progress.build(Hero.MAGE)[4] == &"ruby", "the first set as well")
	# A version from before the stones writes the save anew and knows nothing of them.
	var old := ConfigFile.new()
	old.load(Progress.path)
	for key in old.get_section_keys("run"):
		check(not "stone" in key and not "build" in key, "the old save holds nothing that an old version would lose (%s)" % key)
	Progress.load_all()
	check(Progress.copies(&"ruby") == 6 and Progress.thanked, "the stones outlive it")
	# Everything open for trying: what is found is kept all the same, what is socketed is not.
	Progress.all_open = true
	Progress.stones = {"ruby": 1}
	var found_now := quiet_sim()
	found_now.spawn_rng.seed = 97
	found_now.players[0].finds.assign([&"opal"])
	Progress.take_home(found_now, 0)
	Progress.set_build(Hero.MAGE, [&"onyx", &"", &"", &"", &"", &""] as Array[StringName])
	check(Progress.build(Hero.MAGE)[0] == &"onyx", "with everything open every stone can be tried")
	Progress.all_open = false
	check(Progress.stones == {"ruby": 1, "opal": 1} and Progress.build(Hero.MAGE)[4] == &"ruby" and Progress.build(Hero.MAGE)[0] == &"", "and nothing of it stays but what was found")
	Progress.stones = {"ruby": 6, "flint": 3, "emerald": 1}
	var bytes := Progress.loadout(Hero.MAGE)
	check(RunSim.new(1, [Hero.MAGE], [bytes]).players[0].sockets == Progress.build(Hero.MAGE), "and comes along into the run")
	for file: String in [Progress.path, Progress.path + ".bak", Progress.path + ".new", Progress.stones_path(), Progress.stones_path() + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
