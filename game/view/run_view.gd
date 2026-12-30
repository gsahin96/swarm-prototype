class_name RunView
extends Node3D
## Draws a RunSim. Never changes it.

const CAMERA_OFFSET := Vector3(0, 19.0, 12.5)

var sim: RunSim
var horde: Array[MultiMesh] = []
var bolts: MultiMesh
var arrows: MultiMesh
var gems: MultiMesh
var heroes: Array[HeroView] = []
var effects := Effects.new()
var boss_view := BossView.new()
var ice := IceView.new()
var rain := RainView.new()
var melee := MeleeView.new()
var lead := Vector2.ZERO        ## how far ahead of the rules my own character is drawn (co-op)
var _lead := Vector2.ZERO
var camera := Camera3D.new()
var aim_mark := MeshInstance3D.new()
var zoom := 1.0
var local_slot := 0
var frozen := false             ## the player paused the game


func _init(run: RunSim) -> void:
	sim = run


func _ready() -> void:
	add_child(Arena.new())
	for t in Horde.TYPES:
		var mm := Multi.make(self, CharacterRig.monster_mesh(t), Horde.SEG, true, true, "horde", true)
		var mat: ShaderMaterial = mm.get_meta("material")
		mat.set_shader_parameter("bone_tex", CharacterRig.bake_monster_clips(t))
		mat.set_shader_parameter("rim", 1.2 if t >= EnemyTypes.ELITE else 0.0)
		mat.set_shader_parameter("hit_flash", [1.0, 1.0, 0.8, 0.4, 0.18][t])
		if t == EnemyTypes.BOSS:
			mat.set_shader_parameter("rim", 0.12)
			mat.set_shader_parameter("rim_tint", Vector3(1.0, 0.06, 0.1))
		horde.append(mm)
	var ball := SphereMesh.new()
	ball.radius = 0.17
	ball.height = 0.34
	ball.radial_segments = 8
	ball.rings = 4
	bolts = Multi.make(self, ball, Bolts.CAP, true, false, "bolt")
	arrows = Multi.make(self, CharacterRig.arrow_mesh(), Bolts.CAP, true, false, "arrow")
	var gem := SphereMesh.new()
	gem.radius = 0.17
	gem.height = 0.5
	gem.radial_segments = 4
	gem.rings = 1
	gems = Multi.make(self, gem, Gems.CAP, true, false, "gem")
	for p in sim.players:
		var m := HeroView.new(p.hero)
		add_child(m)
		heroes.append(m)
	add_child(effects)
	add_child(boss_view)
	add_child(ice)
	add_child(rain)
	add_child(melee)
	camera.fov = 45.0
	add_child(camera)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.38
	torus.ring_segments = 6
	aim_mark.mesh = torus
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.albedo_color = Color(1.0, 0.85, 0.35)
	am.no_depth_test = true
	aim_mark.material_override = am
	aim_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aim_mark)
	upload_horde()
	render(1.0, 1.0)


func show_heroes(on: bool) -> void:
	for h in heroes:
		h.visible = on


func upload_horde() -> void:
	for t in Horde.TYPES:
		if sim.horde.count[t] > 0:
			horde[t].buffer = sim.horde.buffers[t]
		horde[t].visible_instance_count = sim.horde.count[t]


func after_tick() -> void:
	if sim.step % 2 == 0:
		upload_horde()
	# Both draw the same buffer; each shader hides what is not its own.
	for mm: MultiMesh in [bolts, arrows]:
		mm.buffer = sim.bolts.buffer
		mm.visible_instance_count = sim.bolts.count
	if sim.gems.dirty:
		gems.buffer = sim.gems.buffer
		gems.visible_instance_count = sim.gems.count
		sim.gems.dirty = false
	for i in heroes.size():
		heroes[i].after_tick(sim.players[i], sim.hurt[i])
	effects.after_tick(sim)
	melee.after_tick(sim, heroes)
	effects.shake = maxf(effects.shake, maxf(boss_view.after_tick(sim), ice.after_tick(sim)))
	if sim.news.has(&"boss_furious"):
		(horde[EnemyTypes.BOSS].get_meta("material") as ShaderMaterial).set_shader_parameter("rim", 0.9)


## `fraction` is how far we are between two 60 Hz ticks; 1 while the run is paused.
func render(fraction: float, dt: float) -> void:
	var half := clampf((float(sim.step % 2) + fraction) * 0.5, 0.0, 1.0)
	if sim.phase != RunSim.Phase.PLAYING:
		half = 1.0
	RenderingServer.global_shader_parameter_set("tick_alpha", fraction)
	RenderingServer.global_shader_parameter_set("horde_alpha", half)
	RenderingServer.global_shader_parameter_set("horde_time", lerpf(sim.horde.prev_now, sim.horde.now, half))
	for i in heroes.size():
		var p := sim.players[i]
		var ready := p.alive and (not p.auto_aim or sim.horde.nearest(p.pos, p.aim_range + 1.5) >= 0)
		var paused := sim.phase == RunSim.Phase.CHOOSING or frozen
		heroes[i].render(p, fraction, ready, 0.0 if paused else dt)
		heroes[i].show_help(p, sim.players.size() > 1 and sim.phase == RunSim.Phase.PLAYING)
	_lead = _lead.lerp(lead, 1.0 - exp(-25.0 * dt))
	heroes[local_slot].position += Vector3(_lead.x, 0, _lead.y)
	melee.render(heroes, dt)
	var time := sim.time - RunSim.TICK * (1.0 - fraction)
	effects.render(time, dt)
	boss_view.render(sim, time)
	ice.render(dt)
	rain.render(sim, time)
	var focus := heroes[local_slot].position
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.22 * effects.shake * effects.shake
	camera.position = focus + CAMERA_OFFSET * zoom + jolt
	camera.look_at(focus + Vector3(0, 0.6, 0) + jolt)


## Where the mouse points in the arena, slightly above the ground so bodies are easy to hit.
func mouse_point() -> Vector2:
	return point_at(get_viewport().get_mouse_position())


func point_at(m: Vector2) -> Vector2:
	var from := camera.project_ray_origin(m)
	var dir := camera.project_ray_normal(m)
	if dir.y > -0.01:
		return sim.players[local_slot].pos
	var hit := from + dir * ((0.5 - from.y) / dir.y)
	return Vector2(hit.x, hit.z)
