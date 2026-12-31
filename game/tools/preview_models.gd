extends SceneTree
## Pictures of models in motion, as the game draws them. Needs a window (no --headless).
## godot --path . --script res://tools/preview_models.gd -- <picture.png> [near] [small] [map=0] name name ...
## Every name gets one column: monsters walk, strike and fall; heroes stand, run and strike. "near" goes closer.

var stage := Node3D.new()


var where := 0                      ## the common monsters dress as on this map


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var picture := args[0]
	var near := "near" in args
	var map := 0
	var names: Array[String] = []
	for a in args.slice(1):
		if a.begins_with("map="):
			map = int(a.trim_prefix("map="))
			where = map
		elif not a in ["near", "small"]:
			names.append(a)
	root.size = Vector2i(1600, 1000)
	root.add_child(stage)
	var arena := Arena.new(map)
	stage.add_child(arena)
	RenderingServer.global_shader_parameter_set("horde_alpha", 1.0)
	RenderingServer.global_shader_parameter_set("horde_time", 100.0)
	var wide := 0.0
	for w: WorldEnvironment in arena.find_children("*", "WorldEnvironment", true, false):
		w.environment.fog_enabled = false
	for id in names:
		wide += _room(id)
	var x := -wide * 0.5
	for id in names:
		x += _room(id) * 0.5
		if id == "bear" or id in CharacterRig.HEROES:
			_hero(id, x)
		elif CharacterRig.TYPE_OF.has(id):
			_monster(id, x)
		else:
			var mat := Models.painted()
			var m := Models.place(stage, load("res://assets/models/%s.res" % id), mat, Vector3(x, 0, 0))
			m.rotation.y = 0.5 if not (id.begins_with("site_") or id.begins_with("big_")) else 0.0
			if "small" in args:
				m.position.y = 0.6 - m.get_aabb().get_center().y
		x += _room(id) * 0.5
	var cam := Camera3D.new()
	cam.fov = 45.0 if not near else 30.0
	stage.add_child(cam)
	var tallest := 0.0
	for id in names:
		tallest = maxf(tallest, _room(id))
	var far := maxf(maxf(wide * (0.72 if not near else 1.05), tallest * 2.6), 4.0)
	var way := Vector3(0, 19.0, 12.5).normalized() if not near else Vector3(0.0, 0.42, 1.0).normalized()
	cam.position = way * far + Vector3(0, 1.0, 0)
	cam.look_at(Vector3(0, 0.9, 0.6 if not near else 0.0))
	cam.make_current()
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(picture)
	quit()


func _room(id: String) -> float:
	if id.begins_with("site_") or id.begins_with("big_"):
		return 16.0
	if CharacterRig.TYPE_OF.has(id):
		return 2.4 * EnemyTypes.SCALE[CharacterRig.TYPE_OF[id]]
	return 2.6 if id == "bear" or id in CharacterRig.HEROES or not "small" in OS.get_cmdline_user_args() else 1.3


func _monster(id: String, x: float) -> void:
	var t: int = CharacterRig.TYPE_OF[id]
	var map := CharacterRig.KINGS.find(id) if t == EnemyTypes.BOSS else where
	var mm := Multi.make(stage, CharacterRig.monster_mesh(t, map), 3, true, true, "horde", true)
	var mat: ShaderMaterial = mm.get_meta("material")
	mat.set_shader_parameter("bone_tex", CharacterRig.bake_monster_clips(t, map))
	mat.set_shader_parameter("rim", 0.35 if t >= EnemyTypes.ELITE else 0.0)
	mm.visible_instance_count = 3
	var s := EnemyTypes.SCALE[t]
	var rows := [0, 30, 54]
	for k in 3:
		var turn := Basis(Vector3.UP, [0.5, 0.2, -0.3][k]) * s
		mm.set_instance_transform(k, Transform3D(turn, Vector3(x, 0, (k - 1) * 2.1 * s)))
		mm.set_instance_color(k, Color(0, 0, 0, 0))
		var at: float = [0.2, EnemyTypes.WINDUP[t], 0.5][k]
		mm.set_instance_custom_data(k, Color(rows[k], [-30.0, 24.0, 20.0][k], 100.0 - at, -10.0))


func _hero(id: String, x: float) -> void:
	var no := CharacterRig.HEROES.find(id) if id != "bear" else Hero.DRUID
	for k in 3:
		var sim := RunSim.new(3, [no])
		var view := HeroView.new(no)
		stage.add_child(view)
		var p := sim.players[0]
		p.pos = Vector2.ZERO
		p.prev_pos = Vector2.ZERO
		p.facing = [0.4, 0.9, -0.2][k]
		for i in 60:
			p.bear_left = 5.0 if id == "bear" else 0.0
			if k == 1:
				p.moving = true
				p.prev_pos = Vector2.ZERO
				p.pos = Vector2(sin(p.facing), cos(p.facing)) * 5.6 * RunSim.TICK
			if k == 2:
				p.bolt_wait = p.bolt_interval if i == 54 else maxf(p.bolt_wait - RunSim.TICK, 0.0)
			view.after_tick(p, 0.0)
			view.render(p, 1.0, k == 2, RunSim.TICK)
		view.position = Vector3(x, 0, (k - 1) * 2.3)
		view.set_process(false)
