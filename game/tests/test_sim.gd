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
	s.next_elite = INF
	return s


func _initialize() -> void:
	test_movement()
	test_bolt_and_aim()
	test_meteor()
	test_pierce_and_splash()
	test_attack_can_be_dodged()
	test_xp_and_choice()
	test_all_upgrades()
	test_two_players()
	test_ice_age()
	test_passive()
	test_archer_bow_and_passive()
	test_archer_leap()
	test_archer_rain()
	test_warrior_swing_and_rage()
	test_warrior_against_giants()
	test_warrior_charge()
	test_warrior_challenge()
	test_mixed_party()
	test_boss_arrival_and_victory()
	test_boss_strikes()
	test_party_rules()
	test_snapshot()
	test_exact()
	test_bookkeeping_and_determinism()
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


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
	check(s.players[0].pos.x <= RunSim.ARENA, "the arena edge stops the player")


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
	s.choose(0, 1)
	check(s.phase == RunSim.Phase.PLAYING and s.players[0].rank(id) == 1, "a pick applies the upgrade and resumes")
	s._add_xp(200)
	var picks := 0
	while s.phase == RunSim.Phase.CHOOSING:
		s.choose(0, 0)
		picks += 1
	check(picks == s.players[0].level - 2, "several levels at once give several picks")


func test_all_upgrades() -> void:
	for hero in Hero.COUNT:
		upgrades_for(hero)


func upgrades_for(hero: int) -> void:
	var p := PlayerState.new()
	p.hero = hero
	Hero.of(hero).setup(p)
	var rng := RandomNumberGenerator.new()
	var early := {}
	for k in 200:
		for id in Upgrades.roll_offers(p, rng, 3):
			early[id] = true
	var late: StringName = [&"ice_power", &"rain_power", &"roar_power"][hero]
	var soon: StringName = [&"bolt_damage", &"arrow_damage", &"blade_damage"][hero]
	check(not early.has(late) and early.has(soon), "%s waits until the ultimate is unlocked" % late)
	p.level = PlayerState.ULT_LEVEL
	var picks := 0
	while true:
		var offers := Upgrades.roll_offers(p, rng, 3)
		if offers[0] == Upgrades.HEAL:
			break
		Upgrades.apply(p, offers[0])
		picks += 1
	var total := 0
	for id: StringName in Upgrades.LIST:
		if not Upgrades.allowed(p, id):
			check(p.rank(id) == 0, "%s stays with its own class" % id)
			continue
		total += int(Upgrades.LIST[id]["max"])
		check(p.rank(id) == int(Upgrades.LIST[id]["max"]), "%s stops at its maximum" % id)
	check(picks == total, "healing is offered only when everything is maxed")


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
	s.next_elite = INF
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
	check(s.bolts.amount[0] == p.bolt_damage * ArcherHero.CRIT_DAMAGE, "critical arrows hit twice as hard")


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
	s.players[0].pos = Vector2(RunSim.ARENA - 1.0, 0)
	c[0].move = Vector2.RIGHT
	for k in 20:
		s.tick(c)
	check(s.players[0].pos.x <= RunSim.ARENA, "he cannot leap over the wall")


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
	s.next_elite = INF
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
	check(absf(before - p.hp - 100.0 * (1.0 - WarriorHero.GUARD_SHARE)) < 0.1, "he ignores most damage afterwards")
	p.guard_left = 0.0
	before = p.hp
	s.hurt_player(0, 100.0)
	check(absf(before - p.hp - 100.0) < 0.1, "until it wears off")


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
			mixed = mixed or int(Upgrades.info(id).get("hero", slot)) != slot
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


func test_boss_arrival_and_victory() -> void:
	var s := boss_sim()
	for k in 40:
		s.horde.spawn(EnemyTypes.GRUNT, Vector2(20 + k * 0.5, 0), 1e6)
	var heard := {}
	var quiet := false
	for k in 60 * 5:
		s.tick(idle())
		for n in s.news:
			heard[n] = true
		if k == 90:
			quiet = s.horde.alive == 0 and s.kills == 0
	check(quiet, "the horde falls apart before the boss, without giving kills")
	check(heard.has(&"boss_coming") and heard.has(&"boss_here") and s.boss != null, "the boss arrives")
	check(s.horde.count[EnemyTypes.BOSS] == 1 and s.phase == RunSim.Phase.PLAYING, "there is one boss and the run goes on")
	s.horde.damage(Boss.INDEX, s.boss.max_hp * 0.6, Vector2.ZERO, 0)
	s.tick(idle())
	check(s.boss.furious, "below half health the second phase starts")
	s.horde.hp[Boss.INDEX] = 1.0
	s.meteors.append({"at": Vector2(s.horde.px[Boss.INDEX], s.horde.pz[Boss.INDEX]), "radius": 4.0, "damage": 50.0, "lands": 0.0, "by": 0})
	for k in 5:
		s.tick(idle())
	var hp := s.players[0].hp
	check(s.horde.alive == 0, "his helpers fall with him")
	for k in 60 * 4:
		s.tick(idle())
	check(s.phase == RunSim.Phase.WON and s.players[0].hp == hp, "killing him wins the run and nothing hurts afterwards")
	s = boss_sim(2)
	for k in 60 * 4:
		s.tick(idle(2))
	check(s.boss.max_hp > Boss.HEALTH, "two players face a tougher boss")


func test_boss_strikes() -> void:
	var kinds := {}
	var fair := true
	var hits := 0
	var s := boss_sim()
	var spots := {}
	for k in 60 * 60:
		s.players[0].hp = 1e6
		s.tick(idle())
		if s.phase != RunSim.Phase.PLAYING:
			break
		for d in s.dangers:
			kinds["line" if d["line"] else "circle"] = true
			spots[d["id"]] = s.time
		for d in s.landed:
			fair = fair and s.time - float(spots[d["id"]]) > 0.8
			hits += 1 if Boss.covers(d, s.players[0].pos) else 0
		if s.boss and s.boss.shards > 0:
			kinds["shards"] = true
	check(kinds.size() == 3, "he uses circles, lines and shards: %s" % [kinds.keys()])
	check(fair, "every strike is announced at least 0.8 s before it lands")
	check(hits > 5, "strikes do hit someone who stands still (%d)" % hits)
	s = boss_sim()
	for k in 60 * 4:
		s.tick(idle())
	s.horde.scatter()
	s.players[0].pos = Vector2(s.horde.px[Boss.INDEX] + 9.0, s.horde.pz[Boss.INDEX])
	var helper := s.horde.spawn(EnemyTypes.GRUNT, s.players[0].pos + Vector2(6, 0), 1e6)
	s.horde._build_grid()
	var aimed := s._prefer_boss(s.players[0], helper)
	s.horde.place(helper, s.players[0].pos + Vector2(2, 0))
	check(aimed == Boss.INDEX and s._prefer_boss(s.players[0], helper) == helper, "auto aim picks the boss, unless a helper is close")
	s = boss_sim()
	for k in 60 * 4:
		s.tick(idle())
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
	check(s.players[0].pos.distance_to(s.players[1].pos) < 3.0, "and brings you to a friend")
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
	var a := RunSim.new(77, [Hero.MAGE, Hero.ARCHER, Hero.WARRIOR])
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
