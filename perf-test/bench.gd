extends Node3D
## Runs every scenario in turn, prints one line per scenario, writes results.json and exits.
## Options after "--": only=<text> filters scenarios, secs=<n>, shots=<dir>, out=<file>

const TINTS: Array[Color] = [Color(0.62, 0.22, 0.2), Color(0.3, 0.5, 0.25), Color(0.4, 0.3, 0.6), Color(0.65, 0.55, 0.3)]
const MIX: Array[float] = [0.55, 0.25, 0.08, 0.12]

var scenarios: Array[Dictionary] = [
	{"name": "warmup", "n": 300, "mode": "fight"},
	{"name": "horde 550", "n": 550, "mode": "fight"},
	{"name": "horde 1000", "n": 1000, "mode": "fight"},
	{"name": "horde 2000", "n": 2000, "mode": "fight"},
	{"name": "horde 550 packed", "n": 550, "mode": "packed"},
	{"name": "horde 1000 packed", "n": 1000, "mode": "packed"},
	{"name": "horde 1000 dense mesh", "n": 1000, "mode": "fight", "dense": true},
	{"name": "horde 1000 no shadows", "n": 1000, "mode": "fight", "shadows": false},
	{"name": "horde 1000 no effects", "n": 1000, "mode": "fight", "effects": false},
	{"name": "horde 1000 spikes", "n": 1000, "mode": "spikes"},
	{"name": "nodes 100", "n": 100, "mode": "nodes"},
	{"name": "nodes 300", "n": 300, "mode": "nodes"},
	{"name": "nodes 550", "n": 550, "mode": "nodes"}]

const SETTLE := 2.0

var dense_mesh: ArrayMesh
var sim := HordeSim.new()
var combat := Combat.new()
var mesh: ArrayMesh
var library: AnimationLibrary
var horde_mm: Array[MultiMesh] = []
var shot_mm: MultiMesh
var gem_mm: MultiMesh
var num_mm: MultiMesh
var sun: DirectionalLight3D
var camera: Camera3D
var player: CharacterBody3D
var bursts: Array[GPUParticles3D] = []
var rings: Array[MeshInstance3D] = []
var node_root: Node3D
var world_bits: Node3D
var burst_at := 0
var cur := -1
var elapsed := 0.0
var step := 0
var prev_tick_time := 0.0
var last_frame_us := 0
var measure_secs := 3.5
var shot_dir := ""
var out_path := "res://results.json"
var shot_taken := false
var results: Array[Dictionary] = []
var frames := PackedFloat32Array()
var gpu := PackedFloat32Array()
var rcpu := PackedFloat32Array()
var ticks := PackedFloat32Array()
var fight := PackedFloat32Array()
var grid_ms := PackedFloat32Array()
var min_alive := 0
var angle := 0.0
var slow: Array[String] = []
var phys_ms := 0.0
var phys_steps := 0
var spread := 0.0


func _ready() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"only": only = kv[1]
			"secs": measure_secs = float(kv[1])
			"shots": shot_dir = kv[1]
			"out": out_path = kv[1]
	if only != "":
		scenarios = scenarios.filter(func(s: Dictionary) -> bool: return s.name == "warmup" or Array(only.split(",")).any(func(o: String) -> bool: return o == s.name))
	mesh = EnemyMesh.build_mesh()
	dense_mesh = EnemyMesh.build_mesh(true)
	library = EnemyMesh.build_library()
	_build_world()
	_build_horde()
	await _build_numbers()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	print("Godot %s | %s | %s | %s | %s | window %s | verts %d tris %d | dense verts %d tris %d" % [Engine.get_version_info().string,
			"release" if not OS.is_debug_build() else "debug", RenderingServer.get_current_rendering_driver_name(),
			RenderingServer.get_video_adapter_name(), OS.get_processor_name(), get_window().size,
			mesh.get_meta("verts"), mesh.get_meta("tris"),
			dense_mesh.get_meta("verts"), dense_mesh.get_meta("tris")])
	_next_scenario()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.7)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.22, 0.27, 0.2)
	ground.material_override = gm
	add_child(ground)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	body.add_child(cs)
	add_child(body)
	for i in 60:                                   # scenery that also casts shadows
		var rock := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radial_segments = 10
		m.rings = 6
		m.radius = 0.5 + 0.02 * i
		rock.mesh = m
		rock.material_override = gm
		rock.position = Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (14.0 + i * 0.6)
		add_child(rock)
	player = _rigged_body(Color(0.2, 0.5, 0.95), 1.2)
	add_child(player)
	camera = Camera3D.new()
	camera.fov = 45.0
	add_child(camera)
	node_root = Node3D.new()
	add_child(node_root)
	world_bits = Node3D.new()
	add_child(world_bits)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 10.0
	pm.gravity = Vector3(0, -9, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.color = Color(1.0, 0.5, 0.15, 0.6)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	var grad := GradientTexture2D.new()
	grad.gradient = Gradient.new()
	grad.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(1.0, 0.5)
	var qm := StandardMaterial3D.new()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = grad
	quad.material = qm
	for i in 20:
		var p := GPUParticles3D.new()
		p.amount = 160
		p.lifetime = 0.9
		p.one_shot = true
		p.explosiveness = 0.9
		p.emitting = false
		p.process_material = pm
		p.draw_pass_1 = quad
		p.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 8, 12))
		world_bits.add_child(p)
		bursts.append(p)
		if i < 4:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.6, 0.3)
			l.light_energy = 3.0
			l.omni_range = 8.0
			l.position.y = 1.5
			p.add_child(l)
	var ring_mesh := PlaneMesh.new()
	ring_mesh.size = Vector2(12, 12)
	var rm := ShaderMaterial.new()
	rm.shader = load("res://ring.gdshader")
	for i in 8:
		var r := MeshInstance3D.new()
		r.mesh = ring_mesh
		r.material_override = rm
		r.position = Vector3(0, 0.05 + 0.01 * i, 0)
		world_bits.add_child(r)
		rings.append(r)


func _rigged_body(color: Color, size: float) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.86
	b.add_child(cs)
	var rig := Node3D.new()
	rig.scale = Vector3.ONE * size
	b.add_child(rig)
	var sk := EnemyMesh.build_skeleton()
	rig.add_child(sk)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh.get_meta("skinned")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	sk.add_child(mi)
	mi.skin = sk.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	var ap := AnimationPlayer.new()
	ap.add_animation_library("", library)
	rig.add_child(ap)
	ap.autoplay = "walk"
	return b


func _multimesh(m: Mesh, n: int, colors: bool, custom: bool, mat: Material, shadows: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.use_custom_data = custom
	mm.mesh = m
	mm.instance_count = n
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 8, 120))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


func _build_horde() -> void:
	var tex := EnemyMesh.bake_texture()
	for t in HordeSim.TYPES:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://horde.gdshader")
		mat.set_shader_parameter("bone_tex", tex)
		mat.set_shader_parameter("tint", TINTS[t])
		horde_mm.append(_multimesh(mesh, HordeSim.SEG, true, true, mat, true))
	var ball := SphereMesh.new()
	ball.radius = 0.18
	ball.height = 0.36
	ball.radial_segments = 8
	ball.rings = 4
	var sm := ShaderMaterial.new()
	sm.shader = load("res://mover.gdshader")
	shot_mm = _multimesh(ball, Combat.MAX_SHOTS, true, false, sm, false)
	var gem := PrismMesh.new()
	gem.size = Vector3(0.3, 0.4, 0.3)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://mover.gdshader")
	gm.set_shader_parameter("tint", Color(0.3, 1.0, 0.5))
	gem_mm = _multimesh(gem, Combat.MAX_GEMS, true, false, gm, false)


func _build_numbers() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 48)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for d in 10:
		var l := Label.new()
		l.text = str(d)
		l.position = Vector2(d * 32, 0)
		l.size = Vector2(32, 48)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 40)
		vp.add_child(l)
	add_child(vp)
	for i in 3:
		await get_tree().process_frame
	var img := vp.get_texture().get_image()
	vp.queue_free()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://number.gdshader")
	if img:
		mat.set_shader_parameter("digits", ImageTexture.create_from_image(img))
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	num_mm = _multimesh(q, Combat.MAX_NUMBERS, false, true, mat, false)
	num_mm.visible_instance_count = Combat.MAX_NUMBERS


func _next_scenario() -> void:
	for c in node_root.get_children():
		c.queue_free()
	cur += 1
	if cur >= scenarios.size():
		_finish()
		return
	var s := scenarios[cur]
	elapsed = 0.0
	shot_taken = false
	sim.clear()
	for mm in horde_mm:
		mm.visible_instance_count = 0
		mm.mesh = dense_mesh if s.get("dense", false) else mesh
	for mm: MultiMesh in [shot_mm, gem_mm]:
		mm.visible_instance_count = 0
	num_mm.visible_instance_count = 0 if s.mode == "nodes" else Combat.MAX_NUMBERS
	combat.shots = 0
	combat.gems = 0
	combat.gems_dirty = true
	for a: PackedFloat32Array in [frames, gpu, rcpu, ticks, fight, grid_ms]:
		a.clear()
	min_alive = 1 << 30
	sun.shadow_enabled = s.get("shadows", true)
	world_bits.visible = s.get("effects", true) and s.mode != "nodes"
	player.position = Vector3.ZERO
	if s.mode == "nodes":
		for i in int(s.n):
			var e: NodeEnemy = _make_node_enemy()
			var a := sim.rng.randf() * TAU
			var r := sim.rng.randf_range(6.0, 24.0)
			e.position = Vector3(cos(a) * r, 0, sin(a) * r)
			node_root.add_child(e)
	last_frame_us = 0


func _make_node_enemy() -> NodeEnemy:
	var b := _rigged_body(TINTS[sim.rng.randi() % 4], 1.0)
	b.set_script(NodeEnemy)
	var e: NodeEnemy = b as CharacterBody3D
	e.target = player
	return e


func _spawn_one(near: float, far: float) -> void:
	var a := sim.rng.randf() * TAU
	var r := sim.rng.randf_range(near, far)
	var x := clampf(player.position.x + cos(a) * r, -54.0, 54.0)
	var z := clampf(player.position.z + sin(a) * r, -54.0, 54.0)
	var roll := sim.rng.randf()
	var t := 0
	while t < 3 and roll > MIX[t]:
		roll -= MIX[t]
		t += 1
	sim.spawn(t, x, z)


func _physics_process(dt: float) -> void:
	if cur < 0 or cur >= scenarios.size():
		return
	var s := scenarios[cur]
	step += 1
	if s.mode == "packed":
		player.velocity = Vector3.ZERO
	else:
		angle += dt * 0.35                          # kiting in a circle
		player.velocity = Vector3(-sin(angle), 0, cos(angle)) * 5.0
		player.look_at(player.position - player.velocity)
	player.move_and_slide()
	camera.position = player.position + Vector3(0, 24, 17)
	camera.look_at(player.position)
	if s.mode == "nodes":
		return
	var t0 := Time.get_ticks_usec()
	var p := Vector2(player.position.x, player.position.z)
	if step % 2 == 0:                                # horde thinks at 30 Hz
		var missing: int = int(s.n) - sim.alive
		var cap := 1000 if elapsed < 0.2 else 20
		if s.mode == "spikes" and elapsed > 0.2:
			cap = 600 if step % 120 == 0 else 0      # refill at once every 2 s
			if step % 120 == 60:
				_kill_many(300)
		for i in mini(missing, cap):
			if elapsed < 0.2:
				_spawn_one(3.0, 12.0 if s.mode == "packed" else 30.0)
			else:
				_spawn_one(20.0, 30.0)
		prev_tick_time = sim.now
		sim.tick(dt * 2.0, PackedVector2Array([p]))
		for t in HordeSim.TYPES:
			horde_mm[t].buffer = sim.buffers[t]
			horde_mm[t].visible_instance_count = sim.count[t]
		if elapsed > SETTLE:
			grid_ms.append(sim.t_grid / 1000.0)
	var t1 := Time.get_ticks_usec()
	_fight(dt, p, s.mode == "packed")
	var t2 := Time.get_ticks_usec()
	phys_ms += (t2 - t0) / 1000.0
	phys_steps += 1
	if elapsed > SETTLE:
		if step % 2 == 0:
			ticks.append((t1 - t0) / 1000.0)
		fight.append((t2 - t1) / 1000.0)
		min_alive = mini(min_alive, sim.alive)


func _kill_many(n: int) -> void:
	for t in HordeSim.TYPES:
		for i in range(t * HordeSim.SEG, t * HordeSim.SEG + sim.count[t]):
			if n > 0 and sim.state[i] == HordeSim.ALIVE:
				sim.damage(i, 9999.0, 0.0, 0.0)
				n -= 1


func _fight(dt: float, p: Vector2, harmless: bool) -> void:
	for i in 4:                                      # about 240 shots per second
		spread += 2.399963
		combat.shoot(p.x, p.y, spread, 16.0, 1.4)
	combat.tick_shots(dt, sim, 0.0 if harmless else 14.0)
	if step % 4 == 0:                                # 15 area spells per second
		var a := sim.rng.randf() * TAU
		var at := p + Vector2(cos(a), sin(a)) * sim.rng.randf_range(2.0, 11.0)
		sim.damage_area(at.x, at.y, 2.5, 0.0 if harmless else 18.0)
		var b := bursts[burst_at]
		b.position = Vector3(at.x, 0.2, at.y)
		b.restart()
		rings[burst_at % 8].position = Vector3(at.x, 0.05 + 0.01 * (burst_at % 8), at.y)
		burst_at = (burst_at + 1) % bursts.size()
	var shown := 0
	for i in range(0, sim.hit_events.size(), 3):
		if shown < 20:
			combat.add_number(sim.hit_events[i], sim.hit_events[i + 1], maxf(1.0, sim.hit_events[i + 2]), sim.now)
			shown += 1
	sim.hit_events.clear()
	for i in range(0, sim.drop_events.size(), 2):
		combat.drop_gem(sim.drop_events[i], sim.drop_events[i + 1])
	sim.drop_events.clear()
	combat.tick_gems(dt, p)
	shot_mm.buffer = combat.shot_buf
	shot_mm.visible_instance_count = combat.shots
	if combat.gems_dirty:
		gem_mm.buffer = combat.gem_buf
		gem_mm.visible_instance_count = combat.gems
		combat.gems_dirty = false
	if combat.numbers_dirty:
		num_mm.buffer = combat.num_buf
		combat.numbers_dirty = false


func _process(dt: float) -> void:
	if cur < 0 or cur >= scenarios.size():
		return
	var us := Time.get_ticks_usec()
	var f := Engine.get_physics_interpolation_fraction()
	var a := clampf((float(step % 2) + f) * 0.5, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("horde_alpha", a)
	RenderingServer.global_shader_parameter_set("horde_time", lerpf(prev_tick_time, sim.now, a))
	elapsed += dt
	if elapsed > SETTLE and last_frame_us > 0:
		frames.append((us - last_frame_us) / 1000.0)
		var vp := get_viewport().get_viewport_rid()
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		rcpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		if frames[-1] > 12.0:
			slow.append("t=%.2f %.1fms physics=%.1f(x%d) gpu=%.1f rcpu=%.1f" % [elapsed, frames[-1], phys_ms, phys_steps, gpu[-1], rcpu[-1]])
	phys_ms = 0.0
	phys_steps = 0
	last_frame_us = us
	if elapsed > SETTLE + measure_secs:
		_record()
		if shot_dir != "" and not shot_taken:
			shot_taken = true
			var img := get_viewport().get_texture().get_image()
			if img:
				img.save_png(shot_dir.path_join(str(scenarios[cur].name).replace(" ", "_") + ".png"))
		_next_scenario()


func _pct(a: PackedFloat32Array, q: float) -> float:
	if a.is_empty():
		return 0.0
	var b := a.duplicate()
	b.sort()
	return snappedf(b[mini(int(b.size() * q), b.size() - 1)], 0.01)


func _record() -> void:
	var s := scenarios[cur]
	var over := 0
	var total := 0.0
	for f in frames:
		total += f
		if f > 16.67:
			over += 1
	var r := {"name": s.name, "frames": frames.size(), "fps_avg": snappedf(1000.0 * frames.size() / total, 0.1),
		"p50": _pct(frames, 0.5), "p95": _pct(frames, 0.95), "p99": _pct(frames, 0.99), "max": _pct(frames, 1.0),
		"over_16ms": over, "gpu_p50": _pct(gpu, 0.5), "gpu_p99": _pct(gpu, 0.99), "render_cpu_p50": _pct(rcpu, 0.5),
		"horde_tick_p50": _pct(ticks, 0.5), "horde_tick_p99": _pct(ticks, 0.99), "grid_p50": _pct(grid_ms, 0.5),
		"fight_p50": _pct(fight, 0.5), "fight_p99": _pct(fight, 0.99),
		"min_alive": min_alive if s.mode != "nodes" else int(s.n), "shots": combat.shots, "gems": combat.gems, "kills": sim.kills,
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"prims": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
	r["overlap"] = snappedf(sim.overlap_share(), 0.01) if s.mode != "nodes" else 0.0
	r["slow"] = slow.slice(0, 60)
	slow.clear()
	results.append(r)
	print(JSON.stringify(r, "", false))


func _finish() -> void:
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(results, "  ", false))
		f.close()
	get_tree().quit()
