extends SceneTree
## E and R of a class among a crowd, plain and evolved, as a sheet of pictures seen by the game's own camera. Needs a window:
## godot --path . --windowed --resolution 1280x900 --script res://tools/preview_class.gd -- <folder> [map=0] paladin monk ...

const AGES: Array[float] = [0.08, 0.3, 0.7, 1.3, 2.4]
const CELL := Vector2i(480, 338)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var map := 0
	var names: Array[String] = []
	for a in args.slice(1):
		if a.begins_with("map="):
			map = int(a.trim_prefix("map="))
		else:
			names.append(a)
	await process_frame
	for id in names:
		var hero := CharacterRig.HEROES.find(id)
		var sheet := Image.create(CELL.x * AGES.size(), CELL.y * 4, false, Image.FORMAT_RGB8)
		for row in 4:
			await _strip(hero, map, row % 2 == 1, row >= 2, sheet, row)
		sheet.save_png("%s/class_%s.png" % [args[0], id])
	quit()


func _strip(hero: int, map: int, ult: bool, evolved: bool, sheet: Image, row: int) -> void:
	var sim := RunSim.new(5, [hero], [], 0, map)
	var view := RunView.new(sim)
	root.add_child(view)
	view.zoom = 0.8
	sim.next_elite = INF
	sim.next_quest = 99
	sim.next_formation = 99
	sim.horde.terrain.rocks.clear()
	sim.horde.terrain.cells.fill(-1)
	var p := sim.players[0]
	p.pos = Vector2(-9, 9)
	p.level = PlayerState.ULT_LEVEL
	p.max_hp = 1e6
	p.hp = 1e6
	var id: StringName = Arsenal.HERO_ULT[hero] if ult else Arsenal.HERO_SKILL[hero]
	while evolved and p.rank(id) < Arsenal.EVOLVED:
		Upgrades.apply(p, id)
	for k in 46:
		var at := p.pos + Vector2.from_angle(k * 2.4) * (2.2 + 0.95 * sqrt(k))
		sim.horde.spawn([EnemyTypes.GRUNT, EnemyTypes.RUNNER, EnemyTypes.GRUNT, EnemyTypes.BRUTE][k % 4], at, 1e6)
	var age := -0.5
	var shot := 0
	while shot < AGES.size():
		var c := PlayerCommand.new()
		c.auto_aim = false
		c.aim = p.pos + Vector2(6, 1)
		c.cast = not ult and absf(age) < 0.009
		c.ultimate = ult and absf(age) < 0.009
		if not ult:
			p.bolt_wait = 1e6
		sim.spawn_budget = -1e9
		sim.tides = false
		sim.guide = Vector2(40, 40)
		sim.guide_was = sim.guide
		p.xp = 0
		sim.tick([c])
		view.after_tick()
		view.render(1.0, RunSim.TICK)
		age += RunSim.TICK
		if age < AGES[shot]:
			continue
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(shot * CELL.x, row * CELL.y))
		shot += 1
	view.free()
