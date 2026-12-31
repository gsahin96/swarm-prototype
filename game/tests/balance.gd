extends SceneTree
## Plays whole runs as fast as possible: ... --script res://tests/balance.gd -- seed=1 skill=1 assist=0.65
## assist = share of damage given back and extra pickup range, to stand in for a person who plays
## better than the bot. 0.65 breezes through the first build, as the user did on 2026-12-30.

func _initialize() -> void:
	var seed_value := 1
	var skill := 1.0
	var assist := 0.0
	var players := 1             ## players=3 plays with three bots, classes in turn
	var hero := Hero.MAGE        ## hero=1 plays the archer, hero=2 the warrior
	var map := 0                 ## map=3 is the keep, see Maps
	var level := 0               ## level=2 is the hardest Difficulty
	var boss_level := 0          ## boss_level=40 skips the horde and starts at the boss with that level
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv[0] == "seed": seed_value = int(kv[1])
		if kv[0] == "skill": skill = float(kv[1])
		if kv[0] == "assist": assist = float(kv[1])
		if kv[0] == "hero": hero = int(kv[1])
		if kv[0] == "players": players = int(kv[1])
		if kv[0] == "level": level = int(kv[1])
		if kv[0] == "map": map = int(kv[1])
		if kv[0] == "boss_level": boss_level = int(kv[1])
	var heroes: Array[int] = []
	var bots: Array[Bot] = []
	for i in players:
		heroes.append((hero + i) % Hero.COUNT)
		bots.append(Bot.new(seed_value + i * 101, skill))
	var sim := RunSim.new(seed_value, heroes, [], level, map)
	var line := "%d players, seed %d skill %.0f assist %.2f |" % [players, seed_value, skill, assist]
	for p in sim.players:
		p.pickup *= 1.0 + assist
	var mark := 60.0
	if boss_level > 0:
		sim.time = Waves.RUN_SECONDS
		mark = INF
		while sim.players[0].level < boss_level:
			sim._add_xp(ceili(sim.players[0].xp_needed() * Party.pick(Party.XP_SHARE, players)))
			_pick(sim, bots)
		for p in sim.players:
			p.hp = p.max_hp
		line += " boss at level %d," % boss_level
	var worst_us := 0
	var total_us := 0
	var downs := 0
	while sim.phase == RunSim.Phase.PLAYING:
		var c: Array[PlayerCommand] = []
		for i in players:
			c.append(bots[i].decide(sim, i) if sim.players[i].alive else PlayerCommand.new())
		var t0 := Time.get_ticks_usec()
		sim.tick(c)
		var us := Time.get_ticks_usec() - t0
		for i in players:
			if sim.players[i].alive:
				sim.players[i].heal(sim.hurt[i] * assist, &"assist")
		downs += sim.news.count(&"friend_down")
		worst_us = maxi(worst_us, us)
		total_us += us
		_pick(sim, bots)
		if sim.time >= mark:
			line += " %d:L%d/%de" % [int(mark / 60.0), sim.players[0].level, sim.horde.alive]
			mark += 60.0
	print("%s | %s at %s, level %d, kills %d, downs %d, boss %s, gold %d, quests %d of %d, %s | %s | tick avg %.2f ms worst %.1f ms" % [line,
			"WON" if sim.phase == RunSim.Phase.WON else "LOST", Hud.clock(sim.time), sim.players[0].level,
			sim.kills, downs, _boss_state(sim), sim.players[0].gold, sim.quests_done, sim.next_quest, _build(sim.players[0]), _shares(sim), total_us / 1000.0 / sim.step, worst_us / 1000.0])
	quit()


func _pick(sim: RunSim, bots: Array[Bot]) -> void:
	while sim.phase == RunSim.Phase.CHOOSING:
		for i in bots.size():
			if not sim.players[i].offers.is_empty():
				bots[i].choose(sim, i)


func _build(p: PlayerState) -> String:
	return " ".join(p.weapons.map(func(id: StringName) -> String: return "%s%d" % [id, p.rank(id)])) \
			+ " + " + " ".join(p.passives.map(func(id: StringName) -> String: return "%s%d" % [id, p.rank(id)]))


## Which weapon did how much, for the first player.
func _shares(sim: RunSim) -> String:
	var total := 0.0
	var list := []
	for id: StringName in Arsenal.LIST:
		var n := sim.horde.tally[Arsenal.index(id)]
		total += n
		if n > 0.0:
			list.append([n, id])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return " ".join(list.map(func(e: Array) -> String: return "%s %d%%" % [e[1], roundi(100.0 * e[0] / total)]))


func _boss_state(sim: RunSim) -> String:
	if sim.boss == null:
		return "not reached"
	if sim.phase == RunSim.Phase.WON:
		return "dead after %.0f s" % (sim.victory_at - Horde.BOSS_DEATH_TIME - sim.boss.born)
	return "left with %.0f %% after %.0f s" % [100.0 * sim.horde.hp[Boss.INDEX] / sim.boss.max_hp, sim.time - sim.boss.born]
