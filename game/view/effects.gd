class_name Effects
extends Node3D
## Meteors, waves over the ground, sparks of single hits and damage numbers. Reads what happened from RunSim after each tick.

const NUMBERS := 256
const FLASHES := 256
const NUMBERS_PER_SECOND := 36.0    ## the biggest ones of each tick; more would only be a white cloud
const NUMBERS_SAVED := 6.0
const FLASHES_PER_SECOND := 4.0     ## so many may light up with a star in their middle; the others are faint rings
const FLASHES_SAVED := 3.0
const METEOR_POOL := 12
const SPARKLING := 12               ## hits per tick that throw sparks
## Same order as in tones.gdshaderinc.
const TONES: Array[Color] = [Color(0.3, 0.75, 1.0), Color(1.0, 0.74, 0.15), Color(0.3, 1.0, 0.25), Color(1.0, 0.85, 0.5), Color(0.45, 0.8, 1.0),
		Color(1.0, 0.85, 0.42), Color(0.5, 0.3, 1.0), Color(0.4, 0.9, 0.1), Color(0.3, 1.0, 0.9), Color(1.0, 0.08, 0.1), Color(0.75, 0.68, 1.0), Color(0.68, 0.3, 1.0)]
## Colour of a hit by missile kind, plain and evolved. Order = Bolts kinds.
const POPS := [[0.0, 10.0], [3.0, 1.0], [3.0, 8.0], [3.0, 1.0], [5.0, 5.0], [6.0, 8.0], [1.0, 1.0], [3.0, 7.0], [1.0, 1.0], [5.0, 5.0], [4.0, 6.0], [1.0, 1.0], [2.0, 7.0], [3.0, 8.0], [5.0, 5.0], [8.0, 1.0], [10.0, 5.0], [8.0, 2.0], [1.0, 1.0], [1.0, 1.0]]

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
var blasts: Blasts
var sides: Sides
var falling: Array[Dictionary] = []     ## slot, at, start (sim time)
var pool_at := 0
var shake := 0.0
var to_say := NUMBERS_SAVED
var to_flash := FLASHES_SAVED


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	numbers = Multi.make(self, q, NUMBERS, false, true, "number")
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	flashes = Multi.make(self, flat, FLASHES, false, true, "flash")
	(flashes.get_meta("material") as ShaderMaterial).set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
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
	var hot := StandardMaterial3D.new()          # a dark stone with a hot skin, not a lamp
	hot.albedo_color = Color(0.17, 0.14, 0.1)
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.72, 0.12)
	hot.emission_energy_multiplier = 0.06
	rock.material = hot
	for i in METEOR_POOL:
		_build_meteor(flat, wm, rock)


func _build_meteor(flat: Mesh, wm: Material, rock: Mesh) -> void:
	var w := MeshInstance3D.new()
	w.mesh = flat
	w.material_override = wm
	w.visible = false
	add_child(w)
	w.set_instance_shader_parameter("ours", 1.0)
	warnings.append(w)
	var r := MeshInstance3D.new()
	r.mesh = rock
	r.visible = false
	add_child(r)
	rocks.append(r)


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
	to_say = minf(to_say + NUMBERS_PER_SECOND * RunSim.TICK, NUMBERS_SAVED)
	to_flash = minf(to_flash + FLASHES_PER_SECOND * RunSim.TICK, FLASHES_SAVED)
	_count_up(sim.horde.hits, now)
	_burn_down(sim.time)
	var sparkling := SPARKLING
	var pops := sim.bolts.pops
	for i in range(0, pops.size(), 5):
		if sides.hides(int(pops[i + 4])):
			continue
		var evolved := pops[i + 3] >= 20.0
		var tone: float = POPS[int(pops[i + 3]) % 20][1 if evolved else 0]
		if int(pops[i + 3]) % 20 == Bolts.SPLINTER and sim.players[int(pops[i + 4])].hero != Hero.EXILE:
			tone = float(Blasts.DUST)                # nobody else has splinters but those of a flint
		flash(pops[i], pops[i + 1], maxf(pops[i + 2], 0.6) * 1.25, 0.32 if evolved else 0.24, tone, 0.9, now)
		if sparkling > 0 and Vector2(pops[i], pops[i + 1]).distance_to(blasts.focus) < Blasts.SEEN:
			sparkling -= 1
			blasts.sparks(Vector3(pops[i], 0.9, pops[i + 1]), maxf(pops[i + 2], 0.7), int(tone), 4 if evolved else 2)
	for l in sim.leaps:
		if sides.hides(l["by"]):
			continue
		flash((l["at"] as Vector2).x, (l["at"] as Vector2).y, 1.9, 0.35, [0.0, 2.0, 3.0, 5.0, 6.0, 3.0, 7.0, 4.0, 2.0, 5.0, 8.0, 10.0, 11.0, 8.0, 1.0, 8.0, 5.0, 4.0][l["hero"]], 0.1, now)
	for r in sim.roars:
		if sides.hides(r["by"]):
			continue
		var at: Vector2 = r["at"]
		flash(at.x, at.y, r["radius"], 0.5, 1.0 if sim.players[r["by"]].hero != Hero.SEER else 4.0, 0.15, now, true)
		shake = maxf(shake, 0.8)
	for w in sim.warnings:
		if not sides.hides(w["by"]):
			_start_meteor(w, sim.time)
	for m in sim.impacts:
		_land(m, now)
	if sim.news.has(&"boss_here") or sim.news.has(&"boss_dead"):
		var at := Vector2(sim.horde.px[Boss.INDEX], sim.horde.pz[Boss.INDEX])
		flash(at.x, at.y, 9.0, 0.7, float(Blasts.FOE), 0.12, now, true)
		blasts.tower(at, 8.0, Blasts.FOE)
	if num_dirty:
		numbers.buffer = num_buf
		num_dirty = false
	if flash_dirty:
		flashes.buffer = flash_buf
		flash_dirty = false


## Only the hardest blows of a tick are written down, and never more than the eye can read. Works on a copy: packed arrays
## are handed over as they are, and the list belongs to the rules.
func _count_up(all: PackedFloat32Array, now: float) -> void:
	if to_say < 1.0 or all.is_empty():
		return
	var hits := all.duplicate()
	if not sides.off.is_empty():
		for i in range(0, hits.size(), 5):
			if sides.hides(int(hits[i + 4])):
				hits[i + 2] = 0.0
	while to_say >= 1.0:
		var best := -1
		for i in range(0, hits.size(), 5):
			if hits[i + 2] > 0.0 and (best < 0 or hits[i + 2] > hits[best + 2]) and Vector2(hits[i], hits[i + 1]).distance_squared_to(blasts.focus) < Blasts.SEEN * Blasts.SEEN:
				best = i
		if best < 0:
			return
		to_say -= 1.0
		number(hits[best], hits[best + 1], hits[best + 2], now, hits[best + 3])
		hits[best + 2] = 0.0


## style: 0 damage, 1 critical, 2 healing, 3 gold. What players get back stands over their heads, see Hud.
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


## `always` is for the few that matter; of the rest only some light up, or a crowd would flicker.
func flash(x: float, z: float, radius: float, seconds: float, kind: float, height: float, now: float, always := false) -> void:
	if not always:
		if to_flash < 1.0:
			kind += 20.0
		else:
			to_flash -= 1.0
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
	var rock: bool = w.get("rock", true)               # the king of toads is drawn by CraftView; here only his shadow
	rocks[pool_at].visible = rock
	falling.append({"slot": pool_at, "at": at, "start": time, "delay": w["delay"], "rock": rock})
	pool_at = (pool_at + 1) % METEOR_POOL


func _land(m: Dictionary, now: float) -> void:
	var at: Vector2 = m["at"]
	for i in falling.size():
		if falling[i]["at"] == at:
			var s: int = falling[i]["slot"]
			warnings[s].visible = false
			rocks[s].visible = false
			falling.remove_at(i)
			break
	if sides.hides(m["by"]):
		return
	blasts.burst(at, float(m["radius"]) * 1.1, Blasts.FIRE, 1.2, true)
	flash(at.x, at.y, float(m["radius"]) * 1.35, 0.5, 1.0, 0.1, now)
	shake = maxf(shake, 0.55)              # the rest of it is WeightView's


## Flames and sparks a falling rock leaves behind.
func _burn_down(time: float) -> void:
	for i in range(falling.size() - 1, -1, -1):
		if not falling[i]["rock"] and time - float(falling[i]["start"]) >= float(falling[i]["delay"]):
			warnings[falling[i]["slot"]].visible = false
			falling.remove_at(i)
	for f in falling:
		if not f["rock"]:
			continue
		var t := clampf((time - float(f["start"])) / float(f["delay"]), 0.0, 1.0)
		var at := _rock_at(f["at"], t)
		var size := (rocks[f["slot"]] as MeshInstance3D).scale.x
		blasts.puff(at, Vector3(randf_range(-1, 1), 2.0, randf_range(-1, 1)), 0.75 * size, 0.3 * size, 0.34, Blasts.FIRE, 9.0)
		if randf() < 0.6:
			blasts.streak(at, Vector3(5.0, 17.0, -4.0).normalized() * 8.0 + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), 0.07, 0.05, 0.3, 0.0, Blasts.FIRE)


static func _rock_at(at: Vector2, t: float) -> Vector3:
	return Vector3(at.x, 0.3, at.y) + Vector3(5.0, 17.0, -4.0) * (1.0 - t)


func render(time: float, dt: float) -> void:
	for f in falling:
		var s: int = f["slot"]
		var t := clampf((time - float(f["start"])) / float(f["delay"]), 0.0, 1.0)
		var at: Vector2 = f["at"]
		warnings[s].set_instance_shader_parameter("progress", t)
		rocks[s].position = _rock_at(at, t)
		rocks[s].rotation = Vector3(time * 7.0, time * 4.0, 0)
	shake = move_toward(shake, 0.0, dt * 3.5)
