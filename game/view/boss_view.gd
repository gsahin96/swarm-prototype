class_name BossView
extends Node3D
## Warnings on the ground for every announced blow, bone spikes, and what flies at the players.

const SPIKES := 256
const MARKS := 72
const ARMS := 8                 ## of the two who never leave their seat, see _raise
const ARM_LIES := 0.3           ## seconds on the ground before it draws back
## What the ground of each map throws up: colour of the spikes, of their tips, what glows at their foot, what the king throws, the
## dust it raises. All of it glows red: that is how everybody tells it from what the party does (Sides).
const STUFF: Array[Array] = [
	[Color(0.6, 0.4, 0.37), Color(0.95, 0.72, 0.66), Color(1.0, 0.02, 0.05), Color(0.8, 0.24, 0.2), Blasts.DUST],
	[Color(0.5, 0.25, 0.16), Color(0.85, 0.45, 0.3), Color(1.0, 0.05, 0.02), Color(0.78, 0.2, 0.12), Blasts.DUST],
	[Color(0.42, 0.1, 0.18), Color(1.0, 0.62, 0.66), Color(1.0, 0.02, 0.09), Color(0.85, 0.22, 0.3), Blasts.FOE],
	[Color(0.14, 0.09, 0.1), Color(0.42, 0.14, 0.12), Color(1.0, 0.05, 0.02), Color(0.8, 0.15, 0.1), Blasts.FOE],
	[Color(0.3, 0.3, 0.42), Color(1.0, 0.7, 0.62), Color(1.0, 0.04, 0.06), Color(0.92, 0.36, 0.34), Blasts.FOE],
	[Color(0.1, 0.16, 0.2), Color(0.75, 0.3, 0.32), Color(1.0, 0.02, 0.06), Color(0.62, 0.12, 0.22), Blasts.FOE],
	[Color(0.26, 0.15, 0.1), Color(0.62, 0.28, 0.2), Color(1.0, 0.03, 0.05), Color(0.7, 0.2, 0.16), Blasts.DUST],
	[Color(0.34, 0.28, 0.26), Color(0.95, 0.5, 0.36), Color(1.0, 0.05, 0.02), Color(0.9, 0.3, 0.16), Blasts.DUST],
	[Color(0.24, 0.05, 0.1), Color(0.9, 0.2, 0.28), Color(1.0, 0.02, 0.06), Color(0.95, 0.1, 0.2), Blasts.FOE]]

## Seconds from the news of a king to the moment he stands: out of the sky, the sand, thin air, or swooping in.
const LANDING: Array[float] = [0.45, 0.1, 0.35, 0.42, 0.42, 0.1, 0.1, 0.45, 0.35]

var map := 0
var lands_at := INF
var arms: Array[Dictionary] = []        ## node, id, born, lands
var crossed := false

var marks: Array[Dictionary] = []       ## {circle, line, id}
var spikes: MultiMesh
var shards: MultiMesh
var spike_buf := PackedFloat32Array()
var spike_at := 0
var dirty := false
var blasts: Blasts


func _ready() -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	for i in MARKS:
		marks.append({"circle": _mark(flat, "warning"), "line": _mark(flat, "danger_line"), "id": 0})
	var cone := CylinderMesh.new()
	cone.bottom_radius = 0.3
	cone.top_radius = 0.0
	cone.height = 2.2
	cone.radial_segments = 6
	cone.rings = 1
	spikes = Multi.make(self, cone, SPIKES, false, true, "spike", true)
	var rock: ShaderMaterial = spikes.get_meta("material")
	rock.set_shader_parameter("body", STUFF[map][0])
	rock.set_shader_parameter("tip", STUFF[map][1])
	rock.set_shader_parameter("heat", STUFF[map][2])
	spike_buf.resize(SPIKES * 16)
	for i in SPIKES:
		spike_buf[i * 16 + 12] = -100.0
		spike_buf[i * 16 + 13] = 1.0
	spikes.buffer = spike_buf
	spikes.visible_instance_count = SPIKES
	var bone := CapsuleMesh.new()
	bone.radius = 0.2
	bone.height = 1.0
	bone.radial_segments = 6
	bone.rings = 1
	shards = Multi.make(self, bone, EnemyShots.CAP, true, false, "shard")
	(shards.get_meta("material") as ShaderMaterial).set_shader_parameter("body", STUFF[map][3])


	if map in [Maps.HARBOUR, Maps.WOOD]:
		for k in ARMS:
			var limb := Models.place(self, CharacterRig.model("arm_%s" % Scenery.NAMES[map]), Models.painted(0.05))
			limb.visible = false
			arms.append({"node": limb, "id": 0, "born": 0.0, "lands": -9.0})


## A limb rises behind the edge where a strip is announced, hangs over it, comes down with the blow and is drawn back.
func _raise(d: Dictionary) -> void:
	for a in arms:
		if a["id"] == 0:
			a["id"] = d["id"]
			a["born"] = d["born"]
			a["lands"] = d["lands"]
			var way: Vector2 = d["dir"]
			a["way"] = way
			a["at"] = d["at"]
			return


func _arms(time: float) -> void:
	for a in arms:
		var limb: MeshInstance3D = a["node"]
		limb.visible = a["id"] != 0
		if not limb.visible:
			continue
		var total := maxf(float(a["lands"]) - float(a["born"]), 0.1)
		var p := (time - float(a["born"])) / total
		var after := time - float(a["lands"])
		var way: Vector2 = a["way"]
		var at: Vector2 = a["at"]
		var high := smoothstep(0.0, 0.55, p) * (1.0 - pow(clampf((p - 0.84) / 0.16, 0.0, 1.0), 2.0))
		var back := smoothstep(ARM_LIES, ARM_LIES + 0.55, after)
		var turned := Basis(Vector3.UP, atan2(way.x, way.y)) * Basis(Vector3.RIGHT, -1.05 * high - 0.06 * sin(time * 5.0 + at.x) * high)
		at -= way * back * 22.0
		limb.transform = Transform3D(turned, Vector3(at.x, -5.0 * (1.0 - smoothstep(0.0, 0.3, p)) - 1.6 * back, at.y))
		if after > ARM_LIES + 0.6:
			a["id"] = 0


func _mark(mesh: Mesh, shader: String) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/shaders/%s.gdshader" % shader)
	mat.render_priority = 6                # over our own fire and smoke: nobody may miss it
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.visible = false
	add_child(m)
	if shader == "warning":
		m.set_instance_shader_parameter("tint", Sides.FOE)
	return m


## Returns how hard the camera should shake, 0..1.
func after_tick(sim: RunSim) -> float:
	var shake := 0.0
	for d in sim.dangers:
		_show(d)
		if not arms.is_empty() and d["line"] and d["boss"] and is_equal_approx(float(d["length"]), 24.0):
			_raise(d)
	for d in sim.landed:
		_hide(d["id"])
		if d["boss"] or d["line"]:
			_erupt(d, sim.horde.now)
			shake = 0.7
	for d in sim.cancelled:
		_hide(d["id"])
		for a in arms:
			if a["id"] == d["id"]:
				a["id"] = 0
	if sim.throne and not crossed:                # what was announced on the map stays there
		crossed = true
		for m in marks:
			_hide(m["id"])
	if sim.news.has(&"boss_here"):
		lands_at = sim.horde.now + LANDING[map]
	if sim.boss and sim.horde.now >= lands_at:
		lands_at = INF
		_land(Vector2(sim.horde.px[Boss.INDEX], sim.horde.pz[Boss.INDEX]), sim.horde.now)
		shake = 1.0
	if sim.news.has(&"boss_dead"):
		for m in marks:
			_hide(m["id"])
		shake = 1.0
	if sim.news.has(&"warlord_here") or sim.news.has(&"boss_angry") or sim.news.has(&"boss_furious") or sim.news.has(&"boss_enraged"):
		shake = maxf(shake, _rise(sim))
	if sim.boss and sim.boss.furious and sim.victory_at == INF and not sim.horde.boss_shell:
		_seethe(sim)
	shards.buffer = sim.shots.buffer
	shards.visible_instance_count = sim.shots.count
	if dirty:
		spikes.buffer = spike_buf
		dirty = false
	return shake


## The black knight steps out of a column of smoke; a king who loses his temper bursts with what he is made of.
func _rise(sim: RunSim) -> float:
	var h := sim.horde
	if sim.news.has(&"warlord_here"):
		for i in range(EnemyTypes.WARLORD * Horde.SEG, EnemyTypes.WARLORD * Horde.SEG + h.count[EnemyTypes.WARLORD]):
			if h.state[i] == Horde.ALIVE:
				var at := Vector2(h.px[i], h.pz[i])
				blasts.tower(at, 4.0, Blasts.FOE)
				blasts.ring(at, 1.0, 5.5, Blasts.FOE, 20)
				blasts.scar(at, 3.5, 5.0, Blasts.FOE)
		return 0.6
	var king := Vector2(h.px[Boss.INDEX], h.pz[Boss.INDEX])
	blasts.ring(king, 1.5, 9.0, STUFF[map][4], 30)
	blasts.ring(king, 1.0, 5.0, Blasts.FOE, 18)
	for n in 20:
		_spike(king + Vector2.from_angle(n * TAU / 20.0) * randf_range(3.0, 4.6), h.now + n * 0.012, 1.1)
	return 1.0


## While he rages red fire whirls around him and the dust of his map with it, faster and all red once he has gone mad.
func _seethe(sim: RunSim) -> void:
	var mad := sim.boss.enraged
	if sim.step % (2 if mad else 4) != 0:
		return
	var h := sim.horde
	var king := Vector2(h.px[Boss.INDEX], h.pz[Boss.INDEX])
	for arm in 2:
		var a := h.now * (5.0 if mad else 3.4) + arm * PI
		var way := Vector2.from_angle(a)
		var far := 3.1 + 0.5 * sin(h.now * 2.1 + arm)
		var tone: int = Blasts.FOE if mad or arm == 1 else STUFF[map][4]
		blasts.puff(Vector3(king.x + way.x * far, 0.5 + 2.4 * absf(sin(h.now * 1.3 + arm)), king.y + way.y * far), Vector3(-way.y * 6.0, 2.0, way.x * 6.0), 0.3, randf_range(0.6, 0.95), 0.75, tone, 9.0)


## He sets foot on the ground, however he came (horde.gdshader, `manner`).
func _land(at: Vector2, now: float) -> void:
	for n in 26:
		_spike(at + Vector2.from_angle(n * TAU / 26.0) * randf_range(2.8, 4.8), now + randf() * 0.08, 1.3)
	blasts.ring(at, 1.5, 7.5, STUFF[map][4], 26)
	if map in [Maps.KEEP, Maps.ISLES, Maps.CATHEDRAL]:
		blasts.tower(at, 5.0, Blasts.FOE)
	elif map in [Maps.DESERT, Maps.HARBOUR, Maps.WOOD]:    # the sand he came out of falls back
		for n in 30:
			var way := Vector2.from_angle(n * 2.4) * randf_range(0.8, 3.2)
			blasts.puff(Vector3(at.x + way.x, 0.2, at.y + way.y), Vector3(way.x * 0.8, randf_range(5.0, 12.0), way.y * 0.8), 0.5, randf_range(0.9, 1.6), randf_range(0.9, 1.4), Blasts.DUST, 24.0, randf() * 0.5)
	blasts.scar(at, 5.5, 6.0, STUFF[map][4])


func render(sim: RunSim, time: float) -> void:
	_arms(time)
	for d in sim.strikes:
		for m in marks:
			if m["id"] == d["id"]:
				var total := float(d["lands"]) - float(d["born"])
				var node: MeshInstance3D = m["line"] if d["line"] else m["circle"]
				node.set_instance_shader_parameter("progress", clampf(1.0 - (float(d["lands"]) - time) / total, 0.0, 1.0))


func _show(d: Dictionary) -> void:
	var at: Vector2 = d["at"]
	for i in MARKS:
		var m := marks[i]
		if m["id"] != 0:
			continue
		m["id"] = d["id"]
		var height := 0.09 + 0.002 * i
		var r: float = d["radius"]
		if d["line"]:
			var dir: Vector2 = d["dir"]
			var mid := at + dir * float(d["length"]) * 0.5
			var node: MeshInstance3D = m["line"]
			node.transform = Transform3D(Basis(Vector3(dir.y, 0, -dir.x) * r, Vector3.UP,
					Vector3(dir.x, 0, dir.y) * float(d["length"]) * 0.5), Vector3(mid.x, height, mid.y))
			node.visible = true
		else:
			var node: MeshInstance3D = m["circle"]
			node.transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(at.x, height, at.y))
			node.visible = true
		return


func _hide(id: int) -> void:
	for m in marks:
		if m["id"] == id:
			m["id"] = 0
			(m["line"] as MeshInstance3D).visible = false
			(m["circle"] as MeshInstance3D).visible = false


func _erupt(d: Dictionary, now: float) -> void:
	var at: Vector2 = d["at"]
	var r: float = d["radius"]
	if d["line"]:
		var dir: Vector2 = d["dir"]
		for n in 8:
			var spot := at + dir * (1.0 + n * float(d["length"]) / 8.0)
			blasts.puff(Vector3(spot.x, 0.2, spot.y), Vector3(randf_range(-2, 2), 2.5, randf_range(-2, 2)), 0.3, randf_range(0.5, 0.8), 0.6, STUFF[map][4], 24.0, n * 0.02)
		for n in 18:
			var side := dir.orthogonal() * randf_range(-r, r) * 0.7
			_spike(at + dir * (1.5 + n * (float(d["length"]) - 2.0) / 18.0) + side, now + n * 0.008, 0.75)
	else:
		blasts.burst(at, r, Blasts.FOE)
		if map == Maps.DESERT:                            # the sand stands in the air for a while
			for n in 9:
				var way := Vector2.from_angle(n * TAU / 9.0 + randf()) * r * 0.55
				blasts.puff(Vector3(at.x + way.x, 0.3, at.y + way.y), Vector3(way.x * 0.5, randf_range(3.0, 6.5), way.y * 0.5), 0.4, randf_range(0.8, 1.3), 0.85, Blasts.DUST, 24.0, randf() * 0.08)
		for n in 16:
			_spike(at + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * 0.95, now, 0.75)


func _spike(at: Vector2, birth: float, life: float) -> void:
	var k := spike_at * 16
	spike_at = (spike_at + 1) % SPIKES
	var tilt := Basis.from_euler(Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))) * randf_range(0.8, 1.35)
	spike_buf[k] = tilt.x.x
	spike_buf[k + 1] = tilt.y.x
	spike_buf[k + 2] = tilt.z.x
	spike_buf[k + 3] = at.x
	spike_buf[k + 4] = tilt.x.y
	spike_buf[k + 5] = tilt.y.y
	spike_buf[k + 6] = tilt.z.y
	spike_buf[k + 7] = 0.8
	spike_buf[k + 8] = tilt.x.z
	spike_buf[k + 9] = tilt.y.z
	spike_buf[k + 10] = tilt.z.z
	spike_buf[k + 11] = at.y
	spike_buf[k + 12] = birth
	spike_buf[k + 13] = life
	dirty = true
