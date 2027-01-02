extends SceneTree
## One blow of a hero, picture by picture as the game's own camera sees it: how he winds up, what stands still, who falls.
## Needs a window: godot --path . --windowed --resolution 1280x720 --script res://tools/preview_weight.gd -- <folder> [run] [every=2] [haste=1] [film] paladin barbarian rogue

const CELL := Vector2i(400, 300)
const COLUMNS := 6
const ROWS := 4


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var every := 2
	var haste := 1.0
	for a in args:
		if a.begins_with("every="):
			every = int(a.trim_prefix("every="))
		elif a.begins_with("haste="):
			haste = float(a.trim_prefix("haste="))
	await process_frame
	for id in args.slice(1):
		if id in CharacterRig.HEROES:
			await _one(args[0], id, every, haste, args.has("run"), args.has("film"))
	quit()


func _one(folder: String, id: String, every: int, haste: float, running: bool, film: bool) -> void:
	var sim := RunSim.new(5, [CharacterRig.HEROES.find(id)])
	var view := RunView.new(sim)
	root.add_child(view)
	view.zoom = 0.26
	sim.tides = false
	sim.next_elite = INF
	sim.loot.items.clear()
	sim.loot.next_crate = INF
	sim.guide = Vector2(40, 40)
	sim.guide_was = sim.guide
	sim.guide_goal = sim.guide
	var p := sim.players[0]
	p.pos += Vector2(0, 7)                      # out of the fountain
	p.haste *= haste
	p.max_hp = 1e6
	p.hp = 1e6
	var ahead := Vector2(0.85, 0.53)            # down to the right, where the camera sees the arms
	var n := 0
	var last := 1e9
	var blows := 0
	var left := every * COLUMNS * ROWS
	var sheet := Image.create(CELL.x * COLUMNS, CELL.y * ROWS, false, Image.FORMAT_RGB8)
	for k in 60 * 12:
		# Somebody always stands before him: every third falls of one blow.
		if sim.horde.alive < 5:
			var t: int = [0, 1, 0, 0, 1][n % 5]
			sim.horde.spawn(t, p.pos + ahead.rotated((n % 5 - 2) * 0.32) * (2.3 + n % 3 * 0.5), 1.0 if n % 3 != 0 else 400.0)
			n += 1
		# They keep a step away from him, or nobody sees the blow.
		for h in Horde.CAP:
			if sim.horde.state[h] == Horde.ALIVE:
				var off := Vector2(sim.horde.px[h], sim.horde.pz[h]) - p.pos
				if off.length() < 1.7:
					off = off.normalized() * 1.7 if off.length() > 0.01 else ahead * 1.7
					sim.horde.px[h] = p.pos.x + off.x
					sim.horde.pz[h] = p.pos.y + off.y
		var c := PlayerCommand.new()
		c.auto_aim = false
		c.aim = p.pos + ahead * 6.0
		c.move = ahead.rotated(1.2 if k % 160 < 80 else -1.9) if running else Vector2.ZERO
		sim.phase = RunSim.Phase.PLAYING
		sim.spawn_budget = -1e9
		p.xp = 0
		sim.tick([c])
		view.after_tick()
		view.render(1.0, RunSim.TICK)
		if p.bolt_wait > last + 0.001:
			blows += 1
		last = p.bolt_wait
		var begins := blows == 3 and p.bolt_wait < every * 7.0 / 60.0 * p.haste or blows > 3
		if k < 100 or not begins:
			continue
		if film or left % every == 0:
			await process_frame
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			var at := every * COLUMNS * ROWS - left
			if film:
				shot.save_png("%s/%s_%03d.png" % [folder, id, at])
			else:
				var size := shot.get_size()
				var cut := Vector2i(size.y * CELL.x / CELL.y, size.y)
				shot = shot.get_region(Rect2i((size - cut) / 2, cut))
				shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
				var cell := at / every
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(cell % COLUMNS * CELL.x, cell / COLUMNS * CELL.y))
		left -= 1
		if left <= 0:
			break
	if not film:
		sheet.save_png("%s/%s.png" % [folder, id])
	view.free()
