extends SceneTree
## Pictures of the kings at their places, as the game shows them with everything on the screen. Needs a window:
## godot --path . --windowed --resolution 1600x900 --script res://tools/preview_throne.gd -- <folder> map=4 [people=3] [see ...]
## What to see: `here` (he arrives), a rite by its number (rite0 ... rite10), a move by its number (move0 ... move21),
## `done` (the party did what he asked) or `cross` (the way from the map to his place).

var sim: RunSim
var view: RunView
var hud: Hud
var brains: Array = []
var folder := ""
var map := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var people := 3
	var wanted: Array[String] = []
	for a in args.slice(1):
		if a.begins_with("map="):
			map = int(a.trim_prefix("map="))
		elif a.begins_with("people="):
			people = int(a.trim_prefix("people="))
		else:
			wanted.append(a)
	await process_frame
	for w in wanted:
		await _begin(people, w != "cross")
		if w == "cross":
			for k in 200:
				if sim.boss_arrives < INF and not sim.throne and sim.boss_arrives - sim.time < 0.3:
					break
				_tick()
			await _shot("cross_a")
			for k in 80:
				_tick()
				if sim.throne and sim.time - view.crossed > 0.45:
					break
			await _shot("cross_b")
			continue
		if w == "here":
			for t: float in [0.3, 0.5, 1.5]:
				while sim.time - sim.boss.born < t:
					_tick()
				await _shot("here_%d" % int(t * 10))
			continue
		while sim.time < sim.boss.born + Boss.INTRO + 2.0:
			_tick()
		if w.begins_with("rite"):
			var what := int(w.trim_prefix("rite"))
			sim.boss.planned.clear()
			sim.boss._demand(sim, what, true)
			_draw_it()
			var early := 0.9 if what != Rite.ORBS else 3.5
			for t: float in [early, maxf(Rite.LASTS[what] * 0.55, early + 0.5)] if what != Rite.STILL else [1.4, Rite.GAZE_EVERY - 0.35]:
				while sim.boss.rite and sim.time - sim.boss.rite.born < t:
					_tick(w != "rite%d" % Rite.STILL)
				await _shot("%s_%d" % [w, int(t * 10)])
		elif w == "done":
			sim.boss.planned.clear()
			sim.boss._demand(sim, Rite.SQUARES, true)
			while sim.boss.rite:
				_tick()
			for k in 24:
				_tick()
			await _shot("done")
		elif w.begins_with("move"):
			var move := int(w.trim_prefix("move"))
			sim.boss.stage = 1
			sim.boss.next_rite = INF
			sim.boss.planned.clear()
			while not sim.strikes.is_empty():
				_tick(false)
			_force(move)
			var from := sim.time
			for t: float in [0.9, 2.1, 3.3]:
				while sim.time - from < t:
					_tick(false)
				await _shot("%s_%d" % [w, int(t * 10)])
	quit()


## Lets him do this move whatever his map's list says.
func _force(move: int) -> void:
	for k in 400:
		var was: int = sim.boss.kind
		for other in Kings.LIST.size():
			for stage in Boss.PHASES:
				if (Kings.LIST[other]["moves"][stage] as Array).has(move):
					sim.boss.kind = other
					sim.boss.stage = stage
					sim.boss.last_move = -1
					sim.boss._start_move(sim, sim.boss.here(sim))
					sim.boss.kind = was
					if sim.boss.last_move == move:
						sim.boss.next_move = sim.time + 20.0
						return
					sim.boss.planned.clear()
					Hazards.clear(sim)
					sim.strikes.clear()
	push_error("no king knows this move")


func _begin(people: int, there: bool) -> void:
	if view:
		view.queue_free()
		hud.queue_free()
		await process_frame
	var party: Array[int] = []
	for i in people:
		party.append([Hero.MAGE, Hero.PALADIN, Hero.DRUID, Hero.ROGUE, Hero.BARD][i])
	sim = RunSim.new(7, party, [], 0, map)
	brains.clear()
	for i in people:
		brains.append(load("res://tests/bot.gd").new(i + 3, 1.0))
		sim.players[i].max_hp = 5000.0
		sim.players[i].hp = 5000.0
	sim.time = Waves.RUN_SECONDS - 0.5
	sim.next_quest = 99
	view = RunView.new(sim)
	view.sides.recall(["Ada", "Bora", "Can", "Deniz", "Ece"].slice(0, people), sim.players)
	root.add_child(view)
	hud = Hud.new()
	hud.sim = sim
	hud.view = view
	hud.names = ["Ada", "Bora", "Can", "Deniz", "Ece"].slice(0, people)
	root.add_child(hud)
	if there:
		while sim.boss == null:
			_tick()


func _draw_it() -> void:
	view.after_tick()
	hud.announce(sim.news)


func _tick(moving := true) -> void:
	var orders: Array[PlayerCommand] = []
	for i in sim.players.size():
		var c: PlayerCommand = brains[i].decide(sim, i) if moving else PlayerCommand.new()
		if sim.phase == RunSim.Phase.CHOOSING:
			brains[i].choose(sim, i)
		orders.append(c)
	sim.tick(orders)
	for p in sim.players:
		p.hp = maxf(p.hp, 800.0)
	view.after_tick()
	hud.announce(sim.news)
	view.render(1.0, RunSim.TICK)


func _shot(called: String) -> void:
	for k in 3:
		view.render(1.0, 0.0)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/t%d_%s.png" % [folder, map, called])
