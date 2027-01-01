extends SceneTree
## One fight with a king by slow bots: how long it takes, what hurt whom, and which of his demands were met or missed.
## --script res://tests/king.gd -- <map> <hero> <lag> <seed> [players] [difficulty]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[4]) if a.size() > 4 else 1
	var heroes: Array[int] = []
	var bots: Array[Bot] = []
	for i in n:
		heroes.append((int(a[1]) + i * 5) % Hero.COUNT)
		bots.append(Bot.new(int(a[3]) + i * 101, 2.0))
		bots[i].lag = float(a[2])
	var sim := RunSim.new(int(a[3]), heroes, [], int(a[5]) if a.size() > 5 else 0, int(a[0]))
	sim.time = Waves.RUN_SECONDS
	while sim.players[0].level < 46:
		sim._add_xp(ceili(sim.players[0].xp_needed() * Party.pick(Party.XP_SHARE, n)))
		while sim.phase == RunSim.Phase.CHOOSING:
			for i in n:
				if sim.players[i].offers.size() > 0:
					bots[i].choose(sim, i)
		for p in sim.players:
			if Upgrades.due(p) and p.level % 5 == 0:
				p.pending_chests += 1
	for p in sim.players:
		p.hp = p.max_hp
	print("map %s hero %s: hp %.0f armor %.1f regen %.1f dodge" % [a[0], a[1], sim.players[0].max_hp, sim.players[0].armor, sim.players[0].regen])
	var by := {}
	var rites := []
	var last: Rite = null
	while sim.phase == RunSim.Phase.PLAYING and sim.time < 1100.0:
		var c: Array[PlayerCommand] = []
		for i in n:
			c.append(bots[i].decide(sim, i) if sim.players[i].alive else PlayerCommand.new())
		var hp := sim.players.map(func(p: PlayerState) -> float: return p.hp + p.shield)
		sim.tick(c)
		for i in n:
			if sim.hurt[i] > 0.0:
				var k: String = str(sim.players[i].felled_by) if "felled_by" in sim.players[i] else "?"
				if not by.has(k): by[k] = [0, 0.0]
				by[k][0] += 1
				by[k][1] += sim.hurt[i]
		for w: StringName in [&"rite", &"rite_done", &"rite_failed"]:
			if sim.news.has(w):
				rites.append("%s%d@%.0f" % [w, sim.boss.rite.kind if sim.boss and sim.boss.rite else -1, sim.time - 600.0])
	print("phase %d at %.0f, boss %s, by %s" % [sim.phase, sim.time - 600.0, ("%.2f" % (sim.horde.hp[Boss.INDEX] / sim.boss.max_hp)) if sim.boss else "-", by])
	print("  ", rites)
	quit()
