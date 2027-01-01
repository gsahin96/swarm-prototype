extends SceneTree
## Every place of the maps as a player sees it, and each map from above.
## Run with a window: --windowed --resolution 1280x720 --position 6000,200 --script res://tools/preview_maps.gd -- <folder> [hour=0-2] [throne] [few] [map ...]
## Pictures: m<map>_top.png, m<map>_<place>.png, m<map>_n.png / _w.png / _e.png at the walls, m<map>_mid.png, _storm.png and _dawn.png.

var cam := Camera3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _shoot(path: String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(path)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("hour="):
			Arena.forced_hour = int(a.trim_prefix("hour="))
	var maps: Array = Array(args.slice(1)).filter(func(a: String) -> bool: return a.is_valid_int()).map(func(a: String) -> int: return int(a))
	if maps.is_empty():
		maps = range(Maps.LIST.size())
	for map: int in maps:
		var stage := Node3D.new()
		root.add_child(stage)
		var sim := RunSim.new(3, [Hero.MAGE], [], 0, map)
		var throne := "throne" in args
		if throne:
			sim.throne = true
			sim.horde.terrain = Terrain.new(map, [], true)
		var arena := Arena.new(map, maxi(Arena.forced_hour, 0), throne)
		stage.add_child(arena)
		arena.furnish(sim)
		stage.add_child(cam)
		var spots := {"mid": Vector2.ZERO, "n": Vector2(14, -46), "w": Vector2(-46, -18), "e": Vector2(46, 18), "s": Vector2(-12, 46)}
		if "few" in args:
			spots = {"mid": Vector2.ZERO, "s": Vector2(0, 22)}
		if throne:
			spots = {"throne": Vector2(0, 4), "throne_n": Vector2(5, -14)}
		var no := 0
		for site: Dictionary in Maps.SITES[map] if not throne and not "few" in args else []:
			spots[str(no)] = site["at"]
			no += 1
		cam.fov = 45.0
		cam.make_current()
		for spot: String in spots:
			var at := Vector3(spots[spot].x, 0, spots[spot].y)
			cam.position = at + RunView.CAMERA_OFFSET
			cam.look_at(at + Vector3(0, 0.6, 0))
			arena.render(sim, at, 5.0)
			await _shoot("%s/m%d_%s.png" % [args[0], map, spot])
		var at := Vector3(10, 0, 8)
		cam.position = at + RunView.CAMERA_OFFSET
		cam.look_at(at + Vector3(0, 0.6, 0))
		for sky: Array in [["storm", 0.0, INF], ["dawn", 0.0, 0.0]] if not throne and not "few" in args else []:          # the king is here, the king has fallen
			sim.boss_arrives = sky[1]
			sim.victory_at = sky[2]
			arena.render(sim, at, 5.0, 10.0)
			for i in 40:
				await process_frame
			await _shoot("%s/m%d_%s.png" % [args[0], map, sky[0]])
		for w: WorldEnvironment in arena.find_children("*", "WorldEnvironment", true, false):
			w.environment.fog_enabled = false
		cam.fov = 40.0
		cam.position = Vector3(0, 165, 40)
		cam.look_at(Vector3(0, 0, 0))
		await _shoot("%s/m%d_%s.png" % [args[0], map, "ttop" if throne else "top"])
		stage.remove_child(cam)
		stage.queue_free()
		await process_frame
	quit()
