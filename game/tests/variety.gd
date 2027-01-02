extends SceneTree
## How much alike do the builds come out? Drafts to level 45, without a fight: every class several times, without stones and with
## two quite different sets of them.  --script res://tests/variety.gd -- [pick=first|bot] [runs=12]
## `first` always takes the first card, so it shows what is offered; `bot` chooses as the bots do.

const SETS: Array[Array] = [[&"", &"", &"", &"", &"", &""], [&"ruby", &"opal", &"sapphire", &"emerald", &"pearl", &"coral"], [&"flint", &"onyx", &"jade", &"quartz", &"bloodstone", &"amber"]]


func _initialize() -> void:
	var a := {"pick": "first", "runs": "12"}
	for word in OS.get_cmdline_user_args():
		if "=" in word:
			a[word.get_slice("=", 0)] = word.get_slice("=", 1)
	var runs := int(a["runs"])
	var all := {}                       # [hero, set]: drafts of [weapons, passives]
	for hero in Hero.COUNT:
		for k in SETS.size():
			all[[hero, k]] = []
			for s in runs:
				all[[hero, k]].append(_draft(hero, SETS[k], 100 + s * 7 + k * 1000 + hero * 100000, a["pick"] == "bot"))
	for what in 2:
		var same: Array[float] = []
		var stones: Array[float] = []
		var other: Array[float] = []
		for hero in Hero.COUNT:
			for k in SETS.size():
				_compare(all[[hero, k]], all[[hero, k]], what, same)
			_compare(all[[hero, 1]], all[[hero, 2]], what, stones)
			for b in range(hero + 1, Hero.COUNT):
				_compare(all[[hero, 0]], all[[b, 0]], what, other)
		print("%-15s in common: same class and stones %.0f %%, same class with other stones %.0f %%, another class %.0f %%" % [["common weapons", "passives"][what], _mean(same), _mean(stones), _mean(other)])
	quit()


func _draft(hero: int, stones: Array, number: int, chooses: bool) -> Array:
	var ranks := []
	for perk in Perks.LIST:
		ranks.append(0)
	var tiers := {}
	for id in Stones.KEYS:
		tiers[id] = 1
	var heroes: Array[int] = [hero]
	var sim := RunSim.new(number, heroes, [Perks.pack(ranks, Array(Perks.LOCKS), tiers, stones)], 0, 0)
	var bot := Bot.new(number + 7, 2.0)
	var p := sim.players[0]
	sim.time = Waves.RUN_SECONDS
	while p.level < 45:
		sim._add_xp(p.xp_needed())
		while sim.phase == RunSim.Phase.CHOOSING and not p.offers.is_empty():
			if chooses:
				bot.choose(sim, 0)
			else:
				sim.choose(0, 0)
		if Upgrades.due(p) and p.level % 5 == 0:
			p.pending_chests += 1
	return [p.weapons.slice(1), p.passives.duplicate()]


func _compare(a: Array, b: Array, what: int, out: Array[float]) -> void:
	for i in a.size():
		for j in b.size():
			if a == b and j <= i:
				continue
			var x: Array = a[i][what]
			var y: Array = b[j][what]
			out.append(100.0 * x.filter(func(id: StringName) -> bool: return id in y).size() / maxf(minf(x.size(), y.size()), 1.0))


func _mean(list: Array[float]) -> float:
	return list.reduce(func(sum: float, x: float) -> float: return sum + x, 0.0) / maxf(list.size(), 1.0)
