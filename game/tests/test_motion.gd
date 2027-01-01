extends SceneTree
## Does what you see match the rules? godot --headless --path . --script res://tests/test_motion.gd

const STEP := 1.0 / 60.0

var failed := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL  ", what)


func _initialize() -> void:
	archer_cycle()
	warrior_blow()
	mage_meteor()
	monsters_can_be_drawn()
	await the_picture_only_reads()
	for hero in Hero.COUNT:
		sane_poses(hero)
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


## The same run with and without somebody looking: drawing must not change the rules. Packed arrays are handed over as they
## are, so a picture that marks something in one marks it in the run.
func the_picture_only_reads() -> void:
	var runs: Array[RunSim] = []
	var bots: Array[Bot] = []
	for n in 2:
		var heroes: Array[int] = [Hero.MAGE, Hero.ARCHER, Hero.PALADIN]
		var sim := RunSim.new(11, heroes)
		sim.time = 300.0
		for p in sim.players:
			p.max_hp = 1e6
			p.hp = 1e6
			for id: StringName in [&"axes", &"lightning", &"keg", &"crescent", &"hammer"]:
				p.ranks[id] = Arsenal.EVOLVED
		runs.append(sim)
	for slot in 3:
		bots.append(Bot.new(slot + 1, 2.0))
	var view := RunView.new(runs[0])
	root.add_child(view)
	await process_frame
	var same := true
	for k in 60 * 12:
		var c: Array[PlayerCommand] = []
		for slot in 3:
			c.append(bots[slot].decide(runs[1], slot))
		for s in runs:
			s.tick(c)
		view.after_tick()
		if k % 3 == 0:
			view.render(1.0, 0.05)
		if k % 60 == 59:
			same = same and Snapshot.fingerprint(runs[0]) == Snapshot.fingerprint(runs[1])
	check(same and runs[0].horde.alive > 20, "looking changes nothing in the run (%d creatures)" % runs[0].horde.alive)
	check(runs[0].horde.hits == runs[1].horde.hits and runs[0].bolts.buffer == runs[1].bolts.buffer, "nor in what it hands over to be drawn")
	view.queue_free()
	await process_frame


func start(hero: int) -> Array:
	var sim := RunSim.new(3, [hero])
	sim.next_elite = INF
	sim.loot.items.clear()
	sim.loot.next_crate = INF
	return [sim, HeroMotion.of(hero)]


## Runs game and motion together; `watch` sees every frame and whether a shot left in it.
func play(sim: RunSim, m: HeroMotion, c: PlayerCommand, seconds: float, watch: Callable) -> void:
	var list: Array[PlayerCommand] = [c]
	for k in int(seconds / STEP):
		sim.players[0].hp = sim.players[0].max_hp
		var before := m.shots
		sim.tick(list)
		if sim.phase == RunSim.Phase.CHOOSING:
			sim.choose(0, 0)
		m.after_tick(sim.players[0])
		watch.call(m.shots > before)
		m.update(sim.players[0], sim.players[0].facing, true, STEP)


func archer_cycle() -> void:
	var s := start(Hero.ARCHER)
	var m: ArcherMotion = s[1]
	var c := PlayerCommand.new()
	c.auto_aim = false
	c.aim = Vector2(0, 20)
	var drawn := []
	var reached := [9.0]
	var gripped := [true]
	play(s[0], m, c, 6.0, func(shot: bool) -> void:
		if shot and m.shots > 1:
			drawn.append(m.holding and m.string_pull == 1.0 and m.cycle > 0.9)
		var mouth: Vector3 = m.bone_place(2) + m.pose[2] * ArcherMotion.QUIVER
		reached[0] = minf(reached[0], m.bone_place(12).distance_to(mouth))
		if m.cycle < ArcherMotion.REACH and m.holding:
			gripped[0] = false)
	check(drawn.size() >= 5 and not drawn.has(false), "every arrow leaves from a fully drawn bow (%d shots)" % drawn.size())
	check(reached[0] < 0.08, "the hand really gets to the quiver (%.2f m)" % reached[0])
	check(gripped[0], "the hand is empty right after a shot")
	m.facing = 0.0
	check(m._dodge(Vector2(0, -1)) == &"dodge_back" and m._dodge(Vector2(1, 0.2)) == &"dodge_left", "the leap fits its direction")


func warrior_blow() -> void:
	var s := start(Hero.WARRIOR)
	var m: HeroMotion = s[1]
	var c := PlayerCommand.new()
	c.auto_aim = false
	c.aim = Vector2(0, 20)
	var path: Array[Vector3] = []
	var moments: Array[int] = []
	play(s[0], m, c, 6.0, func(shot: bool) -> void:
		if shot and m.shots > 1:
			moments.append(path.size())
		path.append(m.bone_frame(12) * Vector3(0, 0, 1.3)))
	# The blade is fastest around the blow, not somewhere else in the cycle.
	var good := 0
	for at in moments:
		var peak := 0.0
		var when := 0
		for k in range(maxi(at - 28, 1), mini(at + 28, path.size())):
			var fast := path[k].distance_to(path[k - 1])
			if fast > peak:
				peak = fast
				when = k
		good += 1 if absi(when - at) <= 9 else 0
	check(moments.size() >= 4 and good >= moments.size() - 1, "the sword is at full speed when the blow counts (%d of %d)" % [good, moments.size()])


func mage_meteor() -> void:
	var s := start(Hero.MAGE)
	var sim: RunSim = s[0]
	var m: HeroMotion = s[1]
	var c := PlayerCommand.new()
	c.auto_aim = false
	c.aim = Vector2(0, 9)
	c.cast = true
	var raised := [0.0]
	var at_impact := [99.0]
	play(sim, m, c, 1.0, func(_shot: bool) -> void:
		var crystal: float = (m.bone_frame(12) * Vector3(0, 0, 1.08)).y
		raised[0] = maxf(raised[0], crystal)
		if not sim.impacts.is_empty():
			at_impact[0] = crystal)
	check(raised[0] > 1.9, "the staff goes up for the meteor (%.2f m)" % raised[0])
	check(at_impact[0] < raised[0] - 0.8, "and is down when it lands (%.2f m)" % at_impact[0])


## Every monster of every map exists and carries what the horde shader needs: without it nothing is drawn, and nobody says so.
func monsters_can_be_drawn() -> void:
	for map in Maps.LIST.size():
		var fine := true
		for t in Horde.TYPES:
			var mesh := CharacterRig.monster_mesh(t, map)
			fine = fine and mesh != null and (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0) != 0 and (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM2) != 0 and mesh.has_meta("offsets")
		check(fine, "all monsters of %s can be drawn" % Maps.LIST[map]["name"])


func sane_poses(hero: int) -> void:
	var s := start(hero)
	var sim: RunSim = s[0]
	var m: HeroMotion = s[1]
	sim.players[0].level = PlayerState.ULT_LEVEL
	var c := PlayerCommand.new()
	c.auto_aim = false
	c.cast = true
	c.ultimate = true
	var fine := [true]
	var above := [true]
	var low := [0.0, 0.0, 0]
	for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2(1, 1), Vector2.ZERO]:
		c.move = way
		c.aim = sim.players[0].pos + Vector2(5, 5)
		play(sim, m, c, 2.5, func(_shot: bool) -> void:
			for q in m.pose:
				fine[0] = fine[0] and q.is_finite() and absf(q.length() - 1.0) < 0.01
			for foot: int in [14, 15]:
				above[0] = above[0] and m.bone_place(foot).y > -0.12
				if m.bone_place(foot).y < low[0]:
					low[0] = m.bone_place(foot).y
					low[1] = sim.time)
	check(fine[0], "%s: every pose is valid" % HeroInfo.LIST[hero]["name"])
	check(above[0], "%s: feet stay above the ground (%.2f m at %.2f s)" % [HeroInfo.LIST[hero]["name"], low[0], low[1]])
	var still: Array = m.pose.duplicate()
	m.update(sim.players[0], 0.0, true, 0.0)
	check(still == Array(m.pose), "%s: nothing moves while the game is paused" % HeroInfo.LIST[hero]["name"])
