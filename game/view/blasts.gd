class_name Blasts
extends Node3D
## Explosions of every element, built from four things: lumps of fire that turn to ash, sparks, a wave over the ground
## and the mark it leaves. Everything of one sort is a single draw call and moves by itself on the graphics card;
## here only the moment of birth is written down. Kinds are the tones of Effects.TONES; FOE is for enemies alone.

enum { ARCANE, FIRE, LEAF, DUST, FROST, HOLY, SHADOW, POISON, SPIRIT, FOE, STAR, BLOOD }

const PUFFS := 640
const STREAKS := 900
const SCARS := 72
const LIGHTS := 6
const STRIDE := 12
## Late in a run dozens of things explode every second. Beyond these many a second (and a few saved up) a burst is only
## its wave and a few sparks, or nobody would find his own hero.
const FULL_PER_SECOND := 5.0
const FULL_SAVED := 3.0
const SPARKS_PER_SECOND := 220.0
const SPARKS_SAVED := 60.0
const LIGHTS_PER_SECOND := 1.5     ## a light that comes and goes makes the whole ground flicker
const CLEAR := 2.6                  ## metres around my hero where lumps stay small
const SEEN := 27.0                  ## metres from my own hero; nobody sees what is further away
const AIRY: Array[int] = [HOLY, STAR, FROST]       ## light, not smoke: small lumps that fly apart, more sparks
const SOOTY: Array[int] = [FIRE, FROST, SHADOW, POISON, DUST, FOE, BLOOD]
const COOLING: Array[float] = [16.0, 15.0, 17.0, 24.0, 11.0, 10.0, 15.0, 17.0, 16.0, 18.0, 13.0, 13.0]

var puffs: MultiMesh
var streaks: MultiMesh
var scars: MultiMesh
var lights: Array[OmniLight3D] = []
var focus := Vector2.ZERO           ## where my own hero is
var now := 0.0
var full := FULL_SAVED
var spare := SPARKS_SAVED
var glare := 1.0
var _puff_buf := PackedFloat32Array()
var _streak_buf := PackedFloat32Array()
var _scar_buf := PackedFloat32Array()
var _puff_at := 0
var _streak_at := 0
var _scar_at := 0
var _light_at := 0
var _dirty := [false, false, false]


func _ready() -> void:
	var cloud: Texture2D = load("res://assets/vfx/noise.png")
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 18
	ball.rings = 9
	puffs = Multi.make(self, ball, PUFFS, false, false, "puff")
	streaks = Multi.make(self, _needle(), STREAKS, false, false, "streak")
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	scars = Multi.make(self, flat, SCARS, false, true, "scar")
	for mm: MultiMesh in [puffs, scars]:
		(mm.get_meta("material") as ShaderMaterial).set_shader_parameter("noise", cloud)
	(scars.get_meta("material") as ShaderMaterial).render_priority = -4
	_puff_buf.resize(PUFFS * STRIDE)
	_streak_buf.resize(STREAKS * STRIDE)
	_scar_buf.resize(SCARS * 16)
	for i in PUFFS:
		_puff_buf[i * STRIDE + 2] = -1000.0
	for i in STREAKS:
		_streak_buf[i * STRIDE + 2] = -1000.0
	for i in SCARS:
		_scar_buf[i * 16 + 12] = -1000.0
	_dirty = [true, true, true]
	flush()
	puffs.visible_instance_count = PUFFS
	streaks.visible_instance_count = STREAKS
	scars.visible_instance_count = SCARS
	for i in LIGHTS:
		var l := OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_range = 12.0
		l.visible = false
		add_child(l)
		lights.append(l)


## Two pyramids foot to foot.
static func _needle() -> ArrayMesh:
	var ring := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
	var points := PackedVector3Array()
	for i in 4:
		points.append_array([ring[i], Vector3(0, 1, 0), ring[(i + 1) % 4], ring[(i + 1) % 4], Vector3(0, -1, 0), ring[i]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Call before anything else in a tick.
func begin(time: float, here: Vector2) -> void:
	now = time
	focus = here
	full = minf(full + FULL_PER_SECOND * RunSim.TICK, FULL_SAVED)
	spare = minf(spare + SPARKS_PER_SECOND * RunSim.TICK, SPARKS_SAVED)
	glare = minf(glare + LIGHTS_PER_SECOND * RunSim.TICK, 1.0)


## A lump of fire. `cooling` in tenths: 6 burns to the end, 16 is soon dark, 24 is hardly ever hot.
func puff(at: Vector3, speed: Vector3, from: float, to: float, life: float, kind: int, cooling := 16.0, delay := 0.0) -> void:
	_write(_puff_buf, _puff_at * STRIDE, at, speed, Vector3(from, to, life), Vector3(now + delay, floorf(cooling) + randf() * 0.98, kind))
	_puff_at = (_puff_at + 1) % PUFFS
	_dirty[0] = true


## A spark. Without gravity it shoots out and stops; with gravity it is an ember that falls.
func streak(at: Vector3, speed: Vector3, wide: float, long: float, life: float, gravity: float, kind: int, delay := 0.0) -> void:
	_write(_streak_buf, _streak_at * STRIDE, at, speed, Vector3(wide, long, life), Vector3(now + delay, gravity, kind))
	_streak_at = (_streak_at + 1) % STREAKS
	_dirty[1] = true


func scar(at: Vector2, radius: float, life: float, kind: int) -> void:
	var k := _scar_at * 16
	_scar_buf[k] = 1.0
	_scar_buf[k + 3] = at.x
	_scar_buf[k + 5] = 1.0
	_scar_buf[k + 7] = 0.03 + 0.0004 * _scar_at
	_scar_buf[k + 10] = 1.0
	_scar_buf[k + 11] = at.y
	_scar_buf[k + 12] = now
	_scar_buf[k + 13] = radius
	_scar_buf[k + 14] = life
	_scar_buf[k + 15] = kind
	_scar_at = (_scar_at + 1) % SCARS
	_dirty[2] = true


func _write(buf: PackedFloat32Array, k: int, at: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	for row in 3:
		buf[k + row * 4] = a[row]
		buf[k + row * 4 + 1] = b[row]
		buf[k + row * 4 + 2] = c[row]
		buf[k + row * 4 + 3] = at[row]


## The whole thing, `r` metres wide. The wave itself is drawn by Effects.flash. `always` is for the few that matter.
func burst(at: Vector2, r: float, kind: int, strong := 1.0, always := false) -> void:
	if at.distance_to(focus) > SEEN:
		return
	var mid := Vector3(at.x, 0.35, at.y)
	if r < 2.0 or (full < 1.0 and not always):       # the small ones come by the dozen
		sparks(mid, r, kind, 3)
		return
	full = maxf(full - 1.0, 0.0)
	strong *= lerpf(0.5, 1.0, smoothstep(CLEAR * 0.4, CLEAR * 1.6, at.distance_to(focus)))
	var cool: float = COOLING[kind]
	var heart := clampf(r * 0.27, 0.28, 1.35) * strong
	var airy := kind in AIRY
	puff(mid, Vector3(0, 1.2, 0), heart * 0.7, heart * (0.95 if airy else 1.2), 0.2 if airy else 0.3 + r * 0.025, kind, cool * 0.8)
	var n := clampi(int(2.0 + r * 1.6), 3, 10)
	var turn := randf() * TAU
	for i in n:
		var way := Vector3.FORWARD.rotated(Vector3.UP, turn + (i + randf_range(-0.3, 0.3)) * TAU / n)
		var size := heart * (randf_range(0.28, 0.45) if airy else randf_range(0.5, 0.85))
		puff(mid + way * heart * 0.5, way * r * (randf_range(2.4, 3.6) if airy else randf_range(1.4, 2.3)) + Vector3(0, randf_range(0.3, 1.0) * r * 0.5, 0), size * 0.75, size, randf_range(0.34, 0.5) + r * 0.025, kind, cool)
	sparks(mid, r, kind, (7 if airy else 4) + int(r * 1.6))
	for i in 3 + int(r * 1.3):
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.5, 1.2) * r + Vector3(0, randf_range(1.1, 2.0) * minf(r, 5.0), 0)
		streak(mid, way, randf_range(0.05, 0.1), 0.012, randf_range(0.5, 0.85), 15.0, kind)
	if r >= 2.0 and kind in SOOTY:
		scar(at, r * 0.95, 4.5 if kind != FROST else 2.5, kind)
	if r >= 2.2 and glare >= 1.0:
		glare -= 1.0
		light(at, r, Effects.TONES[kind], 1.4 + r * 0.5)


## Bright needles shooting out flat over the ground.
func sparks(mid: Vector3, r: float, kind: int, amount: int) -> void:
	amount = mini(amount, int(spare))
	spare -= amount
	for i in amount:
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) + Vector3(0, randf_range(0.05, 0.75), 0)
		streak(mid + way * r * 0.12, way.normalized() * r * randf_range(3.6, 7.2), 0.035 + minf(r, 6.0) * 0.014, 0.05, randf_range(0.2, 0.34), 0.0, kind)


## The big one: a column of fire with a rolling head.
func tower(at: Vector2, r: float, kind: int) -> void:
	burst(at, r * 0.75, kind, 1.25, true)
	var cool: float = COOLING[kind] * 0.8
	for i in 6:
		puff(Vector3(at.x, 0.4 + i * 0.35, at.y), Vector3(randf_range(-1, 1), 5.0 + i * 2.2, randf_range(-1, 1)), 0.6, 0.85, 0.7 + i * 0.05, kind, cool, i * 0.02)
	for i in 11:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 11.0)
		puff(Vector3(at.x, 1.5, at.y) + way * 0.4, way * randf_range(6.0, 8.5) + Vector3(0, randf_range(12.0, 15.5), 0), 0.65, 1.2, randf_range(0.8, 1.05), kind, cool, 0.05)
	for i in 9:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 9.0 + 0.3)
		puff(Vector3(at.x, 0.3, at.y) + way * r * 0.2, way * r * 2.6, 0.6, 0.95, randf_range(0.6, 0.85), kind, COOLING[kind], 0.06)
	light(at, r * 1.4, Effects.TONES[kind], 7.0)


## Dust or ice thrown outwards in a circle, low over the ground.
func ring(at: Vector2, from: float, to: float, kind: int, amount: int) -> void:
	if at.distance_to(focus) > SEEN:
		return
	for i in amount:
		var way := Vector3.FORWARD.rotated(Vector3.UP, (i + randf_range(-0.3, 0.3)) * TAU / amount)
		var size := randf_range(0.35, 0.65)
		puff(Vector3(at.x, 0.2, at.y) + way * from, way * (to - from) * 4.5, size * 0.6, size, randf_range(0.45, 0.7), kind, COOLING[kind])


func light(at: Vector2, r: float, tint: Color, energy: float) -> void:
	var l := lights[_light_at]
	_light_at = (_light_at + 1) % LIGHTS
	l.position = Vector3(at.x, 2.4, at.y)
	l.light_color = tint
	l.light_energy = energy
	l.omni_range = clampf(r * 2.6, 6.0, 20.0)
	l.visible = true


func flush() -> void:
	if _dirty[0]:
		puffs.buffer = _puff_buf
	if _dirty[1]:
		streaks.buffer = _streak_buf
	if _dirty[2]:
		scars.buffer = _scar_buf
	_dirty = [false, false, false]


func render(dt: float) -> void:
	for l in lights:
		if l.visible:
			l.light_energy = maxf(l.light_energy - dt * (2.0 + l.light_energy * 3.5), 0.0)
			l.visible = l.light_energy > 0.0
