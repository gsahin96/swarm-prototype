extends SceneTree
## The Bell of Doom in a crowd, moment by moment, as the game's own camera sees it: who lives, who dies, who was thrown before.
## Needs a window: godot --path . --windowed --resolution 1280x720 --script res://tools/preview_hurl.gd -- <picture.png> [map=0] [dead] [twice] [near] [people=2]

const MOMENTS: Array[float] = [-0.1, 0.1, 0.25, 0.4, 0.6, 0.8, 1.0, 1.2, 1.5, 1.8, 2.1, 2.6]
const CELL := Vector2i(640, 360)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var map := 0
	var people := 1
	for a in args:
		if a.begins_with("map="):
			map = int(a.trim_prefix("map="))
		elif a.begins_with("people="):
			people = int(a.trim_prefix("people="))
	await process_frame
	var heroes: Array[int] = [Hero.MAGE, Hero.PALADIN, Hero.ARCHER, Hero.BARD, Hero.ROGUE]
	heroes.resize(people)
	var sim := RunSim.new(5, heroes, [], 0, map)
	var view := RunView.new(sim)
	root.add_child(view)
	view.zoom = 0.45 if args.has("near") else 1.0
	for p in sim.players:
		p.ranks[&"bell"] = 1
		p.pos += Vector2(0, 7)                  # out of the fountain
	for k in 30:
		_tick(sim, view)
	var types := [0, 0, 0, 1, 1, 0, 2, 3, 4, 0, 1, 0]
	for n in 260:
		var t: int = types[n % types.size()]
		sim.horde.spawn(t, sim.players[0].pos + Exact.from_angle(n * 2.39996) * (2.2 + sqrt(n) * 1.05), 1.0 if args.has("dead") and n % 3 != 0 else 1e6)
	sim.horde.spawn(EnemyTypes.ELITE, sim.players[0].pos + Vector2(5, -3), 1e6)
	sim.horde.spawn(EnemyTypes.WARLORD, sim.players[0].pos + Vector2(-6, -3), 1e6)
	for k in 20:
		_tick(sim, view)
	if args.has("twice"):
		Peal.ring(sim, 0)
		for k in 60 * 5:
			_tick(sim, view)
	var sheet := Image.create(CELL.x * 3, CELL.y * 4, false, Image.FORMAT_RGB8)
	var at := -0.1 - RunSim.TICK * 0.5
	for i in MOMENTS.size():
		while at < MOMENTS[i]:
			if at < 0.0 and at + RunSim.TICK >= 0.0:
				Peal.ring(sim, 0)
			_tick(sim, view)
			at += RunSim.TICK
		await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 3 * CELL.x, i / 3 * CELL.y))
	sheet.save_png(args[0])
	quit()


## One step of the rules; nobody new comes and the heroes only stand there.
func _tick(sim: RunSim, view: RunView) -> void:
	sim.tides = false
	sim.spawn_budget = -1e6
	sim.next_elite = INF
	sim.guide = Vector2(50, 50)
	sim.guide_goal = sim.guide
	var all: Array[PlayerCommand] = []
	for p in sim.players:
		p.hp = p.max_hp
		p.bolt_wait = 1e6
		p.xp = 0
		p.gear_wait[&"bell"] = 1e6
		all.append(PlayerCommand.new())
	sim.tick(all)
	view.after_tick()
	view.render(1.0, RunSim.TICK)
