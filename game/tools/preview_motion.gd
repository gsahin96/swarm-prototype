extends SceneTree
## Every movement of a hero as a sheet of pictures, taken from real ticks of the rules. Needs a window (no --headless):
## godot --path . --script res://tools/preview_motion.gd -- <folder> [back] mage bard ...
## Rows: standing and running, one attack after the other, E, R, struck down.

const CELL := Vector2(2.9, 3.1)
const COLUMNS := 8

var stage := Node3D.new()


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 1080)
	root.add_child(stage)
	stage.add_child(Arena.new(0))
	for w: WorldEnvironment in stage.find_children("*", "WorldEnvironment", true, false):
		w.environment.fog_enabled = false
		w.environment.volumetric_fog_enabled = false
	RenderingServer.global_shader_parameter_set("horde_alpha", 1.0)
	RenderingServer.global_shader_parameter_set("tick_alpha", 1.0)
	var cam := Camera3D.new()
	cam.fov = 14.0
	stage.add_child(cam)
	cam.make_current()
	for id in args.slice(1):
		if id == "back":
			continue
		var made: Array[Node] = _sheet(CharacterRig.HEROES.find(id), "back" in args)
		cam.position = Vector3(0, 36, 50)
		cam.look_at(Vector3(0, 0.6, 0.5))
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], id])
		for n in made:
			n.free()
	quit()


func _sheet(hero: int, back: bool) -> Array[Node]:
	var pace: float = 60.0 * RunSim.new(1, [hero]).players[0].bolt_interval
	var rows: Array = []
	var row: Array = [["stand", 40], ["stand", 100]]
	for i in 6:
		row.append(["run", 60 + i * 7])
	rows.append(row)
	row = []
	for i in COLUMNS:
		row.append(["hit", 120 + int(pace * i * 0.53)])
	rows.append(row)
	row = []
	for t: int in [2, 5, 8, 12, 17, 24, 34, 48]:
		row.append(["skill", t])
	rows.append(row)
	row = []
	for t: int in [4, 12, 22, 34, 48, 62, 80, 110]:
		row.append(["ult", t])
	rows.append(row)
	row = []
	for i in 5:
		row.append(["hitrun", 120 + int(pace * i * 0.3)])
	for t: int in [8, 20, 60]:
		row.append(["fall", t])
	rows.append(row)
	var out: Array[Node] = []
	for y in rows.size():
		for x in COLUMNS:
			var cell: Array = rows[y][x]
			out.append(_one(hero, cell[0], cell[1], Vector3((x - 3.5) * CELL.x, 0, (y - 2.0) * CELL.y), PI if back else 0.0))
	return out


func _one(hero: int, what: String, ticks: int, at: Vector3, yaw: float) -> HeroView:
	var sim := RunSim.new(3, [hero])
	sim.next_elite = INF
	sim.spawn_budget = -1e9
	sim.tides = false
	sim.loot.items.clear()
	sim.horde.terrain.rocks.clear()
	sim.horde.terrain.cells.fill(-1)
	sim.guide = Vector2(40, 40)
	var view := HeroView.new(hero)
	stage.add_child(view)
	var p := sim.players[0]
	p.level = PlayerState.ULT_LEVEL
	var toward := Vector2(sin(yaw + 0.45), cos(yaw + 0.45))
	var start := 60 if what in ["skill", "ult", "fall"] else 0
	for k in ticks + start:
		var c := PlayerCommand.new()
		c.auto_aim = false
		c.aim = p.pos + toward * 6.0
		c.move = toward if what in ["run", "hitrun"] else Vector2.ZERO
		c.cast = what == "skill" and k == start
		c.ultimate = what == "ult" and k == start
		if not what in ["hit", "hitrun"]:
			p.bolt_wait = 1e6
		if what == "fall" and k == start:
			sim.hurt_player(0, 1e6)
		sim.phase = RunSim.Phase.PLAYING
		sim.tick([c])
		view.after_tick(p, 0.0)
		view.render(p, 1.0, what in ["hit", "hitrun"], RunSim.TICK)
	view.position = at
	view.set_process(false)
	return view
