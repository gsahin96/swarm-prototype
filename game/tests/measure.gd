extends SceneTree
## Plays a list of whole runs and prints one line of numbers for each. Started by tools/measure.py, several at a time.
## job = hero:seed:map:level:assist:players:perks:boss[:lag of the bots[:tier of their stones]]     perks: 0 none, 1 half of the blacksmith, 2 all of it, 3 a newcomer with everything locked
## boss > 0 skips the horde and starts at the king with that level.

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("jobs="):
			for job in a.trim_prefix("jobs=").split(","):
				_play(job)
	quit()


func _perks(kind: int, hero := 0, stones := 0) -> Array[int]:
	var ranks := []
	for perk in Perks.LIST:
		var top: int = mini(perk["top"], 10)
		ranks.append([0, top / 2, top, 0][kind])
	var tiers := {}
	for id in Stones.KEYS:
		tiers[id] = stones
	return Perks.pack(ranks, [] if kind == 3 else Array(Perks.LOCKS), tiers, Stones.suggest(hero, tiers))


func _play(job: String) -> void:
	var j := job.split(":")
	var players := int(j[5])
	var assist := float(j[4])
	var seed_value := int(j[1])
	var heroes: Array[int] = []
	var bots: Array[Bot] = []
	var perks := []
	for i in players:
		heroes.append((int(j[0]) + i * (2 if players > 1 else 1)) % Hero.COUNT)
		bots.append(Bot.new(seed_value + i * 101, 2.0))
		perks.append(_perks(int(j[6]), heroes[i], int(j[9]) if j.size() > 9 else 0))
		bots[i].lag = float(j[8]) if j.size() > 8 else 0.0
	var sim := RunSim.new(seed_value, heroes, perks if int(j[6]) > 0 or j.size() > 9 else [], int(j[3]), int(j[2]))
	for p in sim.players:
		p.pickup *= 1.0 + assist
	if int(j[7]) > 0:
		sim.time = Waves.RUN_SECONDS
		while sim.players[0].level < int(j[7]):
			sim._add_xp(ceili(sim.players[0].xp_needed() * Party.pick(Party.XP_SHARE, players)))
			_pick(sim, bots)
			for p in sim.players:                  # the chests such a run would have given
				if Upgrades.due(p) and p.level % 5 == 0:
					p.pending_chests += 1
		for p in sim.players:
			p.hp = p.max_hp
	var boss_came := INF
	var downs := 0
	var hurt := PackedFloat32Array([0, 0, 0])      # taken by the first player: up to 5:00, up to 10:00, at the king
	var dealt := PackedFloat32Array([0, 0, 0])
	while sim.phase == RunSim.Phase.PLAYING:
		var c: Array[PlayerCommand] = []
		for i in players:
			c.append(bots[i].decide(sim, i) if sim.players[i].alive else PlayerCommand.new())
		sim.tick(c)
		var third := 0 if sim.time < 300.0 else (1 if sim.boss == null else 2)
		hurt[third] += sim.hurt[0]
		dealt[third] += sim.horde.dealt
		for i in players:
			if sim.players[i].alive:
				sim.players[i].heal(sim.hurt[i] * assist, &"assist")
		downs += sim.news.count(&"friend_down")
		if sim.boss and boss_came == INF:
			boss_came = sim.time
		_pick(sim, bots)
	var p := sim.players[0]
	var parts := []
	var total := 0.0
	for id: StringName in Arsenal.LIST:
		total += sim.horde.tally[Arsenal.index(id)]
	for id: StringName in Arsenal.LIST:
		var share := sim.horde.tally[Arsenal.index(id)] / maxf(total, 1.0)
		if share > 0.004 or p.rank(id) > 0:
			parts.append("%s=%d/%.3f" % [id, p.rank(id), share])
	var left := 1.0
	if sim.boss:
		left = 0.0 if sim.phase == RunSim.Phase.WON else clampf(sim.horde.hp[Boss.INDEX] / sim.boss.max_hp, 0.0, 1.0)
	print("R|%s|%s|%.0f|%d|%d|%d|%d|%d|%d|%d|%d|%.3f|%.0f|%.0f/%.0f/%.0f|%.0f/%.0f/%.0f|%s" % [job, "W" if sim.phase == RunSim.Phase.WON else "L", sim.time, p.level, p.kills, sim.tasks_done, sim.trials_done, sim.boons_done,
			sim.elites_done, p.collected, downs, left, sim.time - boss_came if boss_came < INF else 0.0, hurt[0], hurt[1], hurt[2], dealt[0], dealt[1], dealt[2], " ".join(parts)])


func _pick(sim: RunSim, bots: Array[Bot]) -> void:
	while sim.phase == RunSim.Phase.CHOOSING:
		for i in sim.players.size():
			if not sim.players[i].offers.is_empty():
				bots[i].choose(sim, i)
