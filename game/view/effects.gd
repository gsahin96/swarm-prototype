class_name Effects
extends Node3D
## Meteors, hit flashes and damage numbers. Reads what happened from RunSim after each tick.

const NUMBERS := 256
const FLASHES := 256
const NUMBERS_PER_TICK := 9
const METEOR_POOL := 12
## Same order as the colours in flash.gdshader.
const TONES: Array[Color] = [Color(0.3, 0.75, 1.0), Color(1.0, 0.42, 0.1), Color(0.3, 1.0, 0.25), Color(1.0, 0.85, 0.5), Color(0.45, 0.8, 1.0),
		Color(1.0, 0.82, 0.35), Color(0.6, 0.2, 1.0), Color(0.4, 0.9, 0.1), Color(0.3, 1.0, 0.9), Color(1.0, 0.1, 0.15), Color(1.0, 0.6, 0.95)]
## Colour of a hit by missile kind, plain and evolved. Order = Bolts kinds.
const POPS := [[0.0, 10.0], [3.0, 1.0], [3.0, 8.0], [3.0, 1.0], [5.0, 5.0], [6.0, 9.0], [1.0, 1.0], [3.0, 7.0], [1.0, 1.0], [5.0, 5.0], [4.0, 6.0], [1.0, 1.0], [2.0, 7.0], [3.0, 8.0]]

var numbers: MultiMesh
var flashes: MultiMesh
var num_buf := PackedFloat32Array()
var flash_buf := PackedFloat32Array()
var num_at := 0
var flash_at := 0
var num_dirty := false
var flash_dirty := false
var warnings: Array[MeshInstance3D] = []
var rocks: Array[MeshInstance3D] = []
var blasts: Array[GPUParticles3D] = []
var lights: Array[OmniLight3D] = []
var falling: Array[Dictionary] = []     ## slot, at, start (sim time)
var pool_at := 0
var shake := 0.0


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	numbers = Multi.make(self, q, NUMBERS, false, true, "number")
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	flashes = Multi.make(self, flat, FLASHES, false, true, "flash")
	num_buf.resize(NUMBERS * 16)
	flash_buf.resize(FLASHES * 16)
	for i in NUMBERS:
		num_buf[i * 16 + 13] = -100.0
	for i in FLASHES:
		flash_buf[i * 16 + 12] = -100.0
		flash_buf[i * 16 + 14] = 1.0
	numbers.visible_instance_count = NUMBERS
	flashes.visible_instance_count = FLASHES
	numbers.buffer = num_buf
	flashes.buffer = flash_buf
	_build_meteors()
	_build_digits()


func _build_meteors() -> void:
	var wm := ShaderMaterial.new()
	wm.shader = load("res://view/shaders/warning.gdshader")
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	var rock := SphereMesh.new()
	rock.radius = 0.8
	rock.height = 1.6
	rock.radial_segments = 9
	rock.rings = 5
	var hot := StandardMaterial3D.new()
	hot.albedo_color = Color(0.25, 0.08, 0.03)
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.35, 0.05)
	hot.emission_energy_multiplier = 3.0
	rock.material = hot
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.2
	pm.direction = Vector3.UP
	pm.spread = 85.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 13.0
	pm.gravity = Vector3(0, -14, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.85, 0.45, 0.9), Color(1.0, 0.35, 0.05, 0.7), Color(0.3, 0.02, 0.0, 0.0)])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pm.color_ramp = ramp_tex
	var quad := spark_quad()
	for i in METEOR_POOL:
		_build_meteor(flat, wm, rock, pm, quad)


## A soft glowing dot that always faces the camera.
static func spark_quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	var qm := StandardMaterial3D.new()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = soft
	quad.material = qm
	return quad


func _build_meteor(flat: Mesh, wm: Material, rock: Mesh, pm: ParticleProcessMaterial, quad: Mesh) -> void:
	var w := MeshInstance3D.new()
	w.mesh = flat
	w.material_override = wm
	w.visible = false
	add_child(w)
	warnings.append(w)
	var r := MeshInstance3D.new()
	r.mesh = rock
	r.visible = false
	add_child(r)
	rocks.append(r)
	var b := GPUParticles3D.new()
	b.amount = 140
	b.lifetime = 0.8
	b.one_shot = true
	b.explosiveness = 1.0
	b.emitting = false
	b.process_material = pm
	b.draw_pass_1 = quad
	b.visibility_aabb = AABB(Vector3(-9, -1, -9), Vector3(18, 12, 18))
	add_child(b)
	blasts.append(b)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 0.0
	l.omni_range = 13.0
	add_child(l)
	lights.append(l)


func _build_digits() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 72)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for d in 10:
		var l := Label.new()
		l.text = str(d)
		l.position = Vector2(d * 48, 0)
		l.size = Vector2(48, 72)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", Look.bold())
		l.add_theme_font_size_override("font_size", 62)
		l.add_theme_constant_override("outline_size", 14)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		vp.add_child(l)
	add_child(vp)
	for i in 3:
		await get_tree().process_frame
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img:
		(numbers.get_meta("material") as ShaderMaterial).set_shader_parameter("digits", ImageTexture.create_from_image(img))


func after_tick(sim: RunSim) -> void:
	var now := sim.horde.now
	var hits := sim.horde.hits
	var shown := 0
	for i in range(0, hits.size(), 4):
		if shown >= NUMBERS_PER_TICK:
			break
		shown += 1
		number(hits[i], hits[i + 1], hits[i + 2], now, hits[i + 3])
	var pops := sim.bolts.pops
	for i in range(0, pops.size(), 4):
		var evolved := pops[i + 3] >= 20.0
		var tone: float = POPS[int(pops[i + 3]) % 20][1 if evolved else 0]
		flash(pops[i], pops[i + 1], maxf(pops[i + 2], 0.6), 0.28 if evolved else 0.2, tone, 0.9, now)
	for l in sim.leaps:
		flash((l["at"] as Vector2).x, (l["at"] as Vector2).y, 1.9, 0.35, [0.0, 2.0, 3.0, 5.0, 6.0, 9.0, 7.0, 4.0, 2.0][l["hero"]], 0.1, now)
	for r in sim.roars:
		var at: Vector2 = r["at"]
		flash(at.x, at.y, r["radius"], 0.5, 1.0, 0.15, now)
		shake = maxf(shake, 0.8)
	for w in sim.warnings:
		_start_meteor(w, sim.time)
	for m in sim.impacts:
		_land(m, now)
	if sim.news.has(&"boss_here") or sim.news.has(&"boss_dead"):
		var at := Vector2(sim.horde.px[Boss.INDEX], sim.horde.pz[Boss.INDEX])
		flash(at.x, at.y, 9.0, 0.7, 1.0, 0.12, now)
		blasts[0].position = Vector3(at.x, 1.5, at.y)
		blasts[0].scale = Vector3.ONE * 1.8
		blasts[0].restart()
	if num_dirty:
		numbers.buffer = num_buf
		num_dirty = false
	if flash_dirty:
		flashes.buffer = flash_buf
		flash_dirty = false


## style: 0 damage, 1 critical, 2 healing, 3 gold
func number(x: float, z: float, amount: float, now: float, style := 0.0) -> void:
	var k := num_at * 16
	num_at = (num_at + 1) % NUMBERS
	num_buf[k] = 1.0
	num_buf[k + 3] = x + randf_range(-0.3, 0.3)
	num_buf[k + 5] = 1.0
	num_buf[k + 7] = 2.1
	num_buf[k + 10] = 1.0
	num_buf[k + 11] = z
	num_buf[k + 12] = maxf(amount, 1.0)
	num_buf[k + 13] = now
	num_buf[k + 14] = 1.0 if style > 0.0 else clampf(0.6 + amount / 600.0, 0.6, 0.85)
	num_buf[k + 15] = style
	num_dirty = true


func flash(x: float, z: float, radius: float, seconds: float, kind: float, height: float, now: float) -> void:
	var k := flash_at * 16
	flash_at = (flash_at + 1) % FLASHES
	flash_buf[k] = 1.0
	flash_buf[k + 3] = x
	flash_buf[k + 5] = 1.0
	flash_buf[k + 7] = height
	flash_buf[k + 10] = 1.0
	flash_buf[k + 11] = z
	flash_buf[k + 12] = now
	flash_buf[k + 13] = radius
	flash_buf[k + 14] = seconds
	flash_buf[k + 15] = kind
	flash_dirty = true


func _start_meteor(w: Dictionary, time: float) -> void:
	var at: Vector2 = w["at"]
	var r: float = w["radius"]
	warnings[pool_at].position = Vector3(at.x, 0.06, at.y)
	warnings[pool_at].scale = Vector3(r, 1, r)
	warnings[pool_at].visible = true
	rocks[pool_at].scale = Vector3.ONE * (r / 3.4)
	rocks[pool_at].visible = true
	falling.append({"slot": pool_at, "at": at, "start": time, "delay": w["delay"]})
	pool_at = (pool_at + 1) % METEOR_POOL


func _land(m: Dictionary, now: float) -> void:
	var at: Vector2 = m["at"]
	for i in falling.size():
		if falling[i]["at"] == at:
			var s: int = falling[i]["slot"]
			warnings[s].visible = false
			rocks[s].visible = false
			blasts[s].position = Vector3(at.x, 0.4, at.y)
			blasts[s].scale = Vector3.ONE * (float(m["radius"]) / 3.4)
			blasts[s].restart()
			lights[s].position = Vector3(at.x, 2.5, at.y)
			lights[s].light_energy = 9.0
			falling.remove_at(i)
			break
	flash(at.x, at.y, float(m["radius"]) * 1.25, 0.45, 1.0, 0.1, now)
	shake = 1.0


func render(time: float, dt: float) -> void:
	for f in falling:
		var s: int = f["slot"]
		var t := clampf((time - float(f["start"])) / float(f["delay"]), 0.0, 1.0)
		var at: Vector2 = f["at"]
		warnings[s].set_instance_shader_parameter("progress", t)
		rocks[s].position = Vector3(at.x, 0.3, at.y) + Vector3(5.0, 17.0, -4.0) * (1.0 - t)
		rocks[s].rotation = Vector3(time * 7.0, time * 4.0, 0)
	for l in lights:
		l.light_energy = move_toward(l.light_energy, 0.0, dt * 22.0)
	shake = move_toward(shake, 0.0, dt * 3.5)
