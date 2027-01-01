extends SceneTree
## The great structures of the newer maps at work, and the horde on its way over the edge. Needs a window:
## --windowed --resolution 1280x720 --position 6000,200 --script res://tools/preview_structures.gd -- <folder> [map ...]
## Pictures: s<map>_rest.png, _charge.png, _awake.png and e<map>_n/_s/_w.png at the edge.

var cam := Camera3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _shoot(path: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(path)


func _look(at: Vector3) -> void:
	cam.position = at + RunView.CAMERA_OFFSET
	cam.look_at(at + Vector3(0, 0.6, 0))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var maps: Array = Array(args.slice(1)).map(func(a: String) -> int: return int(a))
	for map: int in maps if not maps.is_empty() else range(Maps.LIST.size()):
		var sim := RunSim.new(3, [Hero.MAGE], [], 0, map)
		sim.tides = false
		var view := RunView.new(sim)
		root.add_child(view)
		root.add_child(cam)
		cam.fov = 45.0
		cam.make_current()
		var c: Array[PlayerCommand] = [PlayerCommand.new()]
		if map >= Maps.ISLES:
			var spot: Vector2 = sim.structure.spots()[0]
			for part: String in ["rest", "charge", "awake"]:
				sim.players[0].pos = spot if part != "rest" else spot + Vector2(0, 7)
				var need := int(Structure.NEED[map] * 60.0)
				for k in {"rest": 30, "charge": need * 3 / 4, "awake": need / 4 + 120}[part]:
					sim.players[0].hp = sim.players[0].max_hp
					c[0].pick = k % 2
					sim.tick(c)
					view.after_tick()
					view.render(1.0, 1.0 / 60.0)
				var seen := spot if map != Maps.HARBOUR or part != "awake" else Vector2(Structure.LIGHT_AT + Vector2.from_angle(sim.structure.sweep) * 24.0)
				_look(Vector3(seen.x, 0, seen.y))
				await _shoot("%s/s%d_%s.png" % [args[0], map, part])
				view.render(1.0, 1.0 / 60.0)
		for side: Array in [["n", Vector2(0.2, -1)], ["s", Vector2(-0.3, 1)], ["w", Vector2(-1, 0.1)]]:
			sim.horde.clear() if sim.horde.has_method("clear") else null
			var brink := Vector2.ZERO
			while sim.horde.terrain.edge(brink) < 0.0 and brink.length() < 60.0:
				brink += (side[1] as Vector2).normalized() * 0.5
			sim.players[0].pos = brink - (side[1] as Vector2).normalized() * 12.0
			for n in 70:
				var at: Vector2 = brink + (side[1] as Vector2).normalized().orthogonal() * (n % 14 - 7) * 1.6
				at = at + sim.horde.terrain.outwards(at) * (n / 14 * 1.5 - sim.horde.terrain.edge(at) - 0.5)
				sim.horde.spawn(n % 5, at, 1e6)
			for k in 8:
				sim.players[0].hp = sim.players[0].max_hp
				sim.tick(c)
				view.after_tick()
				view.render(1.0, 1.0 / 60.0)
			_look(Vector3(brink.x, 0, brink.y))
			await _shoot("%s/e%d_%s.png" % [args[0], map, side[0]])
		root.remove_child(cam)
		view.queue_free()
		await process_frame
	quit()
