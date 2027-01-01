class_name QuestView
extends Node3D
## The towers and what they start: rings, beacons, boulders, sacks, fairies, the death wave, and the arrows
## leading there. Also the king's seal and cage.

const STEPS := 16
const BONES := 72
const TINTS: Array[Color] = [Color(0.3, 0.6, 1.0), Color(1.0, 0.75, 0.25), Color(0.6, 0.3, 1.0)]       ## never red: a red circle is one to run from

var towers: Array[MeshInstance3D] = []
var beam: MeshInstance3D
var ring: MeshInstance3D
var tower_ring: MeshInstance3D
var edge: MeshInstance3D                ## death wave and chained ring
var seal: MeshInstance3D
var pole: MeshInstance3D
var cloth: MeshInstance3D
var beacons: Array[Dictionary] = []     ## stand, flame
var balls: MultiMesh
var sacks: MultiMesh
var fairies: MultiMesh
var trail: MultiMesh
var chain: MultiMesh
var cage: MultiMesh
var blasts: Blasts
var tower_of: Quest                         ## the tower that stands, and for how long: it grows out of the ground
var tower_age := 0.0
var cage_up := 0.0


func _ready() -> void:
	var paint := Models.painted()
	for family in TINTS.size():
		var t := Models.place(self, Models.tower(family), Models.painted(0.12))
		t.visible = false
		towers.append(t)
	var column := CylinderMesh.new()
	column.top_radius = 1.2
	column.bottom_radius = 1.2
	column.height = 22.0
	column.cap_top = false
	column.cap_bottom = false
	beam = Models.place(self, column, Models.shader("pillar"), Vector3.ZERO, false)
	beam.set_instance_shader_parameter("strength", 0.4)
	beam.visible = false
	ring = _circle("warning", Color(1.0, 0.75, 0.25))
	tower_ring = _circle("warning", Color.WHITE)
	seal = _circle("warning", Color(0.35, 0.7, 1.0))
	edge = _circle("ring", Sides.FOE)
	pole = Models.place(self, Models.banner(), paint)
	cloth = Models.place(pole, Models.cloth(Color(0.14, 0.36, 0.8)), Models.painted(0.15))
	pole.visible = false
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Color(1.0, 0.8, 0.35, 0.9)
	lit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail = Models.crowd(self, Models.chevron(), STEPS, lit, false)
	balls = Models.crowd(self, Models.boulder(), Quest.BALLS, paint)
	sacks = Models.crowd(self, Models.sack(), 24, paint)
	fairies = Models.crowd(self, Models.fairy(), Quest.FAIRY_COUNT, Models.painted(0.6, 0.0, Color(0.8, 0.78, 1.0)))
	var link := TorusMesh.new()
	link.inner_radius = 0.1
	link.outer_radius = 0.24
	link.ring_segments = 6
	link.rings = 10
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.4, 0.38, 0.45)
	iron.emission_enabled = true
	iron.emission = Color(0.6, 0.05, 0.2)
	chain = Models.crowd(self, link, 120, iron, false)
	var flame := CylinderMesh.new()
	flame.bottom_radius = 0.42
	flame.top_radius = 0.0
	flame.height = 1.3
	flame.radial_segments = 7
	var hot := StandardMaterial3D.new()
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.72, 0.15)
	hot.emission_energy_multiplier = 3.0
	var stand := Models.brazier()
	for i in Quest.RACE_POINTS:
		var s := Models.place(self, stand, paint)
		var f := Models.place(s, flame, hot, Vector3(0, 2.1, 0), false)
		s.visible = false
		beacons.append({"stand": s, "flame": f})
	cage = Models.crowd(self, CharacterRig.model("rib"), BONES, Models.painted(0.1, 0.0, Color.WHITE, Color(0.35, 0.05, 0.08)))


func _circle(shader: String, tint: Color) -> MeshInstance3D:
	var m := Models.place(self, Models.flat(), Models.shader(shader), Vector3.ZERO, false)
	m.set_instance_shader_parameter("tint", tint)
	m.visible = false
	return m


func render(sim: RunSim, slot: int, me: Vector3, fraction: float, time: float, dt: float) -> void:
	var mine := sim.players[slot]
	var q := sim.quest
	var on := q != null and q.taken
	for f in towers.size():
		towers[f].visible = q != null and q.family == f
		if towers[f].visible:
			if q != tower_of:
				tower_of = q
				tower_age = 0.0
				blasts.ring(q.tower, 0.8, 4.2, Blasts.DUST, 20)
			tower_age += dt
			var up := 1.0 - pow(1.0 - clampf(tower_age / 0.9, 0.0, 1.0), 3.0)
			var shiver := 0.05 * sin(tower_age * 70.0) * (1.0 - up)
			towers[f].position = Vector3(q.tower.x + shiver, -5.6 * (1.0 - up), q.tower.y)
	beam.visible = q != null and not q.taken
	tower_ring.visible = q != null and (not q.taken or q.kind == Quest.SUPPLY)
	if q:
		beam.position = Vector3(q.tower.x, 11, q.tower.y)
		beam.set_instance_shader_parameter("tint", TINTS[q.family])
		tower_ring.set_instance_shader_parameter("tint", TINTS[q.family])
		_lay(tower_ring, q.tower, Quest.TOWER_RADIUS, clampf(q.hold / Quest.TOWER_NEED, 0.0, 1.0) if not q.taken else 0.0)
	var goal := q.target() if q else Vector2.INF
	ring.visible = on and q.kind in [Quest.HOLD, Quest.SIEGE, Quest.ROLL]
	if ring.visible:
		_lay(ring, goal, q.radius, clampf(q.progress / q.goal, 0.0, 1.0))
	pole.visible = on and q.kind == Quest.HOLD
	if pole.visible:
		pole.position = Vector3(goal.x + 1.6, 0, goal.y)
		cloth.position.y = lerpf(1.1, 4.0, clampf(q.progress / q.goal, 0.0, 1.0))
		cloth.rotation.y = 0.25 * sin(time * 2.0)
	_edges(sim, q if on else null, me)
	_things(q if on else null, sim, fraction, time)
	for i in beacons.size():
		var lit := on and q.kind == Quest.RACE and i < q.points.size()
		var s: MeshInstance3D = beacons[i]["stand"]
		var f: MeshInstance3D = beacons[i]["flame"]
		s.visible = lit
		if lit:
			s.position = Vector3(q.points[i].x, 0, q.points[i].y)
			var reached := i < int(q.progress)
			f.visible = reached or i == int(q.progress)
			f.scale = Vector3.ONE * ((1.25 if reached else 0.55) + 0.12 * sin(time * 13.0 + i))
	if on and q.kind == Quest.SUPPLY:
		# My own load decides: a friend with full hands must not send me home empty.
		if mine.sacks >= Quest.SACKS_CARRIED or (q.points.is_empty() and mine.sacks > 0):
			goal = q.tower
		elif not q.points.is_empty():
			goal = _closest(me, q.points)
	if on and q.kind == Quest.FAIRIES and not marks(q).is_empty():
		goal = _closest(me, marks(q))
	if on and q.kind == Quest.ROLL and not q.movers.is_empty():
		goal = q.points[0]
	if sim.boss and sim.boss.seal != Vector2.INF and sim.victory_at == INF:
		seal.visible = true
		_lay(seal, sim.boss.seal, Boss.SEAL_RADIUS, clampf(sim.boss.seal_charge / Boss.SEAL_NEED, 0.0, 1.0))
		goal = sim.boss.seal
	else:
		seal.visible = false
	if goal == Vector2.INF and mine.carrying != &"":
		goal = Vector2.ZERO
	_lead(me, goal, time)
	_cage(sim, dt)


func _edges(sim: RunSim, q: Quest, me: Vector3) -> void:
	edge.visible = q != null and q.kind in [Quest.WAVE, Quest.CHAIN]
	chain.visible_instance_count = 0
	if not edge.visible:
		return
	if q.kind == Quest.WAVE:
		var r := maxf(q.progress, 0.5)
		_lay(edge, q.tower, r, 0.0)
		edge.set_instance_shader_parameter("wide", clampf(0.9 / r, 0.01, 0.4))
		edge.set_instance_shader_parameter("fill", 0.35)
		return
	_lay(edge, q.points[0], q.radius, 0.0)
	edge.set_instance_shader_parameter("wide", 0.06)
	edge.set_instance_shader_parameter("fill", 0.1)
	# A chain from the middle of the ring to everybody it holds.
	var n := 0
	for i in sim.players.size():
		if not sim.players[i].alive or not q.bound & (1 << i):
			continue
		var from := Vector3(q.points[0].x, 0.5, q.points[0].y)
		var to := Vector3(sim.players[i].pos.x, 0.9, sim.players[i].pos.y)
		var links := clampi(int(from.distance_to(to) / 0.34), 0, 24)
		for k in links:
			if n < 120:
				var at := from.lerp(to, float(k) / links)
				at.y -= sin(float(k) / links * PI) * 0.3
				chain.set_instance_transform(n, Transform3D(Basis(Vector3.UP, k * 1.57) * Basis(Vector3.RIGHT, 1.2), at))
				n += 1
	chain.visible_instance_count = n


func _things(q: Quest, sim: RunSim, fraction: float, time: float) -> void:
	balls.visible_instance_count = 0
	fairies.visible_instance_count = 0
	var n := 0
	if q and q.kind == Quest.ROLL:
		for m in q.movers:
			var at := (m["was"] as Vector2).lerp(m["at"], fraction)
			balls.set_instance_transform(n, Transform3D(Basis(Vector3.RIGHT, at.y * 1.05) * Basis(Vector3.BACK, -at.x * 1.05), Vector3(at.x, 0.95, at.y)))
			n += 1
		balls.visible_instance_count = n
	elif q and q.kind == Quest.FAIRIES:
		for m in q.movers:
			if m["done"]:
				continue
			var at := (m["was"] as Vector2).lerp(m["at"], fraction)
			var vel: Vector2 = m["vel"]
			fairies.set_instance_transform(n, Transform3D(Basis(Vector3.UP, atan2(vel.x, vel.y)).scaled(Vector3.ONE * 1.7), Vector3(at.x, 1.3 + 0.3 * sin(time * 5.0 + n), at.y)))
			n += 1
		fairies.visible_instance_count = n
	n = 0
	if q and q.kind == Quest.SUPPLY:
		for at in q.points:
			sacks.set_instance_transform(n, Transform3D(Basis(Vector3.UP, at.x).scaled(Vector3.ONE * 1.3), Vector3(at.x, 0, at.y)))
			n += 1
		for p in sim.players:
			var here := p.prev_pos.lerp(p.pos, fraction)
			for k in p.sacks:
				sacks.set_instance_transform(n, Transform3D(Basis(Vector3.UP, p.facing).scaled(Vector3.ONE * 0.9), Vector3(here.x - sin(p.facing) * 0.55, 1.2 + 0.55 * k, here.y - cos(p.facing) * 0.55)))
				n += 1
	sacks.visible_instance_count = n


## Several things to find at once: the fairies still free, the sacks still lying about.
static func marks(q: Quest) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if q and q.taken and q.kind == Quest.SUPPLY:
		out.assign(q.points)
	elif q and q.taken and q.kind == Quest.FAIRIES:
		for m in q.movers:
			if not m["done"]:
				out.append(m["at"])
	return out


static func _closest(me: Vector3, list: Array[Vector2]) -> Vector2:
	var best := list[0]
	for at in list:
		if at.distance_squared_to(Vector2(me.x, me.z)) < best.distance_squared_to(Vector2(me.x, me.z)):
			best = at
	return best


func _cage(sim: RunSim, dt: float) -> void:
	cage_up = move_toward(cage_up, 1.0 if sim.cage_at != Vector2.INF else 0.0, dt * 1.5)
	cage.visible_instance_count = BONES if cage_up > 0.0 else 0
	if cage_up <= 0.0 or sim.cage_at == Vector2.INF:
		return
	var own := sim.map != Maps.COURT              # every king closes it with what his land is made of
	var made := CharacterRig.model("cage_%s" % Arena.NAMES[sim.map] if own else "rib")
	if cage.mesh != made:
		cage.mesh = made
	for i in BONES:
		var way := Vector2.from_angle(i * TAU / BONES)
		var at := sim.cage_at + way * (Boss.CAGE + 0.9)
		if own:
			var turned := Basis(Vector3.UP, atan2(-way.x, -way.y) + 0.5 * sin(i * 3.7)) * Basis(Vector3.RIGHT, 0.12 + 0.1 * sin(i * 2.4))
			cage.set_instance_transform(i, Transform3D(turned.scaled(Vector3.ONE * (0.95 + 0.25 * sin(i * 5.1))), Vector3(at.x, lerpf(-3.8, 0.0, cage_up), at.y)))
			continue
		var lean := Basis(Vector3(way.y, 0, -way.x).normalized(), -0.35 - 0.2 * sin(i * 2.4))
		cage.set_instance_transform(i, Transform3D(lean.scaled(Vector3.ONE * (0.8 + 0.3 * sin(i * 5.1))), Vector3(at.x, lerpf(-3.5, 1.6, cage_up), at.y)))


static func _lay(m: MeshInstance3D, at: Vector2, r: float, share: float) -> void:
	m.transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(at.x, 0.075, at.y))
	m.set_instance_shader_parameter("progress", share)


## Arrows on the ground from the hero towards the goal, running along.
func _lead(me: Vector3, goal: Vector2, time: float) -> void:
	var shown := 0
	if goal != Vector2.INF:
		var way := goal - Vector2(me.x, me.z)
		var far := way.length()
		way = way.normalized()
		var turn := Basis(Vector3.UP, atan2(way.x, way.y))
		for i in STEPS:
			var d := 2.0 + (i + fposmod(time * 1.4, 1.0)) * 1.15
			if d > far - 1.5:
				break
			trail.set_instance_transform(i, Transform3D(turn, Vector3(me.x + way.x * d, 0.12, me.z + way.y * d)))
			shown += 1
	trail.visible_instance_count = shown
