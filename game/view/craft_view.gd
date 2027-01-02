class_name CraftView
extends Node3D
## What the six of 0.19.0 throw, plant and call up: strands of blood, the hook on its chain, toads that wait, rockets with a
## toad's face, ticking bombs, bats, arms of the deep, and the keeper's five walls.

const STRANDS := 56
const SECONDS := {&"blood": 0.38, &"feast": 0.55, &"hook": 0.62, &"rewind": 0.9, &"bat": 0.4}
const KINDS := {&"blood": 0.0, &"feast": 1.0, &"hook": 2.0, &"rewind": 3.0, &"bat": 4.0}
const WIDE := {&"blood": 0.9, &"feast": 1.3, &"hook": 1.7, &"rewind": 0.9, &"bat": 0.8}
const ARMS := 90
const SLAMS := 40                   ## of them for blows, the others stand
const SLAM_SECONDS := 0.72
const WALLS := 5                    ## of light at a time
const KING := 3.3                   ## how much bigger the king of toads is

var blasts: Blasts
var sides: Sides
var strands: MultiMesh
var lines: Array[Dictionary] = []       ## born, by, far, kind, seed
var line_at := 0
var arms: MultiMesh
var blows: Array[Dictionary] = []       ## born, at, yaw, size, evolved, by
var blow_at := 0
var toads: MultiMesh
var rockets: MultiMesh
var clocks: MultiMesh
var bats: MultiMesh
var walls: Array[Dictionary] = []       ## node, id
var bubbling := 0


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	strands = Models.crowd(self, quad, STRANDS, Models.shader("strand"), false, true)
	arms = Models.crowd(self, CharacterRig.model("tentacle"), ARMS, Models.shader("tentacle"), true, true)
	toads = Models.crowd(self, CharacterRig.model("toad_trap"), 50, Models.painted(0.14))
	rockets = Models.crowd(self, CharacterRig.model("toad_rocket"), 40, Models.painted(0.12))
	clocks = Models.crowd(self, CharacterRig.model("clock_bomb"), 90, Models.painted(0.16))
	bats = Models.crowd(self, CharacterRig.model("bat"), 120, Models.painted(0.5), false)
	for i in STRANDS:
		lines.append({"born": -9.0, "by": 0, "far": Vector2.ZERO, "kind": &"blood", "seed": 0.0})
	for i in SLAMS:
		blows.append({"born": -9.0, "at": Vector2.ZERO, "yaw": 0.0, "size": 1.0, "evolved": false, "by": 0})
	var glass := Models.shader("lightwall")
	glass.set_shader_parameter("clouds", load("res://assets/vfx/noise.png"))
	var fence := _fence()
	for i in WALLS:
		var m := Models.place(self, fence, glass, Vector3.ZERO, false)
		m.visible = false
		walls.append({"node": m, "id": 0})


## Five panes around the middle, corners a little outside the circle the rules know and their middles a little inside.
static func _fence() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for n in 5:
		var a := Vector3(sin(n * TAU / 5.0), 0, cos(n * TAU / 5.0)) * 1.1
		var b := Vector3(sin((n + 1) * TAU / 5.0), 0, cos((n + 1) * TAU / 5.0)) * 1.1
		var up := Vector3(0, 1, 0)
		v.append_array([a, b, a + up, b, b + up, a + up])
		uv.append_array([Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return mesh


func after_tick(sim: RunSim) -> void:
	var now := sim.time
	for t in sim.threads:
		if sides.hides(t["by"]):
			continue
		lines[line_at] = {"born": now, "by": t["by"], "far": t["from"] if t["kind"] != &"rewind" else t["from"], "kind": t["kind"], "seed": randf()}
		line_at = (line_at + 1) % STRANDS
	for s in sim.slams:
		if sides.hides(s["by"]):
			continue
		var at: Vector2 = s["at"]
		var way: Vector2 = s["dir"]
		var long: float = s["length"]
		for k in 3:                                     # the water it throws up along its way
			var spot := at + way * long * (0.35 + 0.3 * k)
			if spot.distance_to(blasts.focus) < 20.0:
				blasts.sparks(Vector3(spot.x, 0.25, spot.y), 1.1, Blasts.FROST if not s["evolved"] else Blasts.STAR, 3)
				blasts.puff(Vector3(spot.x, 0.1, spot.y), Vector3(way.y * randf_range(-2, 2), 1.4, way.x * randf_range(-2, 2)), 0.1, 0.3, 0.32, Blasts.FROST, 9.0)
		if sim.pets.any(func(d: Dictionary) -> bool: return d["kind"] == &"tentacle" and (d["at"] as Vector2).distance_squared_to(at) < 0.01):
			continue                                    # one that stands there did it itself
		blows[blow_at] = {"born": now, "at": at, "yaw": atan2(way.x, way.y), "size": long / SeaHero.LENGTH, "evolved": s["evolved"], "by": s["by"]}
		blow_at = (blow_at + 1) % SLAMS
	for i in sim.bolts.count:                           # smoke behind the rockets
		if int(sim.bolts.buffer[i * 16 + 15]) == Bolts.ROCKET and (sim.step + i) % 2 == 0 and not sides.hides(sim.bolts.by[i]) and sim.bolts.pos[i].distance_to(blasts.focus) < 20.0:
			var back := -sim.bolts.vel[i].normalized()
			blasts.puff(Vector3(sim.bolts.pos[i].x + back.x * 0.7, 0.9, sim.bolts.pos[i].y + back.y * 0.7), Vector3(back.x * 2.0, 0.6, back.y * 2.0), 0.12, 0.26, 0.3, Blasts.FIRE, 20.0)
	for f in sim.fuses:
		if f["what"] == &"toadking" and not sides.hides(f["by"]):
			var at := _flight(f, now, 0.0)
			if sim.step % 2 == 0:
				blasts.puff(at.origin - at.basis.z.normalized() * 2.4, -at.basis.z.normalized() * randf_range(2, 5) + Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)), 0.3, 0.6, 0.3, Blasts.FIRE, 20.0)
	_bubble(sim)


## Drops over the blood, motes over the slow place.
func _bubble(sim: RunSim) -> void:
	for z in sim.zones:
		if sides.hides(z["by"]) or (z["at"] as Vector2).distance_to(blasts.focus) > 20.0:
			continue
		var kind: StringName = z["kind"]
		if not kind in [&"pool", &"blood", &"plague", &"warp"] or randf() > 0.3:
			continue
		var spot: Vector2 = z["at"] + Vector2.from_angle(randf() * TAU) * float(z["radius"]) * sqrt(randf()) * 0.9
		if kind == &"warp":
			blasts.streak(Vector3(spot.x, 0.2, spot.y), Vector3(0, 1.6, 0), 0.035, 0.05, 0.6, 0.0, Blasts.HOLY)
		else:
			blasts.puff(Vector3(spot.x, 0.06, spot.y), Vector3(0, 1.1 if kind != &"plague" else 2.4, 0), 0.05, randf_range(0.12, 0.24), 0.5, Blasts.BLOOD, 9.0)


func render(sim: RunSim, heroes: Array[HeroView], now: float) -> void:
	_strands(heroes, now)
	_arms(sim, now)
	var t := 0
	var b := 0
	for d in sim.pets:
		if d["kind"] != &"trap" or sides.hides(d["by"]) or t >= toads.instance_count:
			continue
		var at: Vector2 = d["at"]
		var from: Vector2 = d["from"]
		var fly := clampf((now - float(d["born"])) / RocketHero.TRAP_ARMS, 0.0, 1.0)
		var spot := from.lerp(at, fly)
		var high := sin(fly * PI) * 2.3
		var squash := 1.0 + 0.07 * sin(now * 5.0 + float(d["id"])) if fly >= 1.0 else 1.18
		squash *= 1.0 - 0.35 * exp(-maxf(now - float(d["born"]) - RocketHero.TRAP_ARMS, 0.0) * 12.0) * float(fly >= 1.0)
		var size := 1.05 * clampf((float(d["until"]) - now) * 5.0, 0.01, 1.0) * (1.25 if int(d["bites"]) > 1 else 1.0)
		var turn := Basis(Vector3.UP, float(d["yaw"])) * Basis(Vector3.RIGHT, -0.9 * (1.0 - fly) * sin(fly * PI))
		toads.set_instance_transform(t, Transform3D(turn.scaled_local(Vector3(size / sqrt(squash), size * squash, size / sqrt(squash))), Vector3(spot.x, high, spot.y)))
		t += 1
	toads.visible_instance_count = t
	var r := 0
	var c := 0
	for f in sim.fuses:
		if sides.hides(f["by"]):
			continue
		match f["what"]:
			&"toadking", &"toadling":
				if r < rockets.instance_count:
					rockets.set_instance_transform(r, _flight(f, now, 1.0))
					r += 1
			&"clockbomb":
				if c < clocks.instance_count:
					var fly := clampf((now - float(f["born"])) / TimeHero.FLIGHT, 0.0, 1.0)
					var at := (f["from"] as Vector2).lerp(f["at"], fly)
					var left := float(f["lands"]) - now
					var ring := (1.0 + 0.09 * sin(now * 55.0)) if fly >= 1.0 else 1.0
					var size := (1.25 if sim.players[f["by"]].evolved(&"clockbomb") else 1.0) * lerpf(1.45, 1.1, clampf(left / TimeHero.FUSE, 0.0, 1.0)) * ring
					var turn := Basis(Vector3.BACK, 0.16 * sin(now * 48.0) * float(fly >= 1.0)) * Basis(Vector3.RIGHT, (1.0 - fly) * 7.0)
					clocks.set_instance_transform(c, Transform3D(turn.scaled(Vector3.ONE * size), Vector3(at.x, 1.3 * (1.0 - fly) + sin(fly * PI) * 2.2, at.y)))
					c += 1
			&"bats":
				var fly := clampf((now - float(f["born"])) / maxf(float(f["lands"]) - float(f["born"]), 0.01), 0.0, 1.0)
				var from: Vector2 = f["from"]
				var to: Vector2 = f["at"]
				var side := (to - from).orthogonal().normalized()
				for n in 3:
					if b >= bats.instance_count:
						break
					var bend := sin(fly * PI) * (n - 1) * 1.1 + 0.3 * sin(float(f["id"]) * 2.0) * sin(fly * PI)
					var at := from.lerp(to, minf(fly * 1.05, 1.0)) + side * bend
					var flap := 0.45 + 0.55 * absf(sin(now * 21.0 + n * 1.3 + float(f["id"])))
					var size := (1.25 if f["evolved"] else 0.95) * (1.0 - 0.12 * n)
					var turn := Basis(Vector3.UP, atan2(to.x - from.x, to.y - from.y) - bend * 0.35 * cos(fly * PI))
					bats.set_instance_transform(b, Transform3D(turn.scaled_local(Vector3(flap, 1.5 - flap, 1) * size), Vector3(at.x, 1.35 + 0.5 * sin(fly * PI) + 0.12 * sin(now * 15.0 + n * 2.0), at.y)))
					b += 1
	rockets.visible_instance_count = r
	clocks.visible_instance_count = c
	# The swarm at rest circles its owner.
	for slot in sim.players.size():
		var p := sim.players[slot]
		if not p.alive or p.rank(&"bats") == 0 or sides.hides(slot):
			continue
		for n in 3:
			if b >= bats.instance_count:
				break
			var a := -now * 2.3 + n * TAU / 3.0
			var flap := 0.45 + 0.55 * absf(sin(now * 15.0 + n))
			bats.set_instance_transform(b, Transform3D(Basis(Vector3.UP, a - PI / 2).scaled_local(Vector3(flap, 1.5 - flap, 1) * (0.9 if p.evolved(&"bats") else 0.7)), heroes[slot].position + Vector3(sin(a) * 1.15, 2.35 + 0.15 * sin(now * 4.0 + n * 2.0), cos(a) * 1.15)))
			b += 1
	bats.visible_instance_count = b
	_fences(sim, now)


## The king of toads and his children on their way: up in an arc, nose first down again.
func _flight(f: Dictionary, now: float, _all: float) -> Transform3D:
	var king: bool = f["what"] == &"toadking"
	var fly := clampf((now - float(f["born"])) / maxf(float(f["lands"]) - float(f["born"]), 0.01), 0.0, 1.0)
	var from: Vector2 = f["from"]
	var to: Vector2 = f["at"]
	var high := 6.5 if king else 3.2
	var place := func(t: float) -> Vector3:
		var at := from.lerp(to, t)
		return Vector3(at.x, lerpf(1.2, 0.5, t) + sin(t * PI) * high, at.y)
	var here: Vector3 = place.call(fly)
	var way: Vector3 = (place.call(minf(fly + 0.03, 1.03)) - here) as Vector3
	if way.length() < 0.001:
		way = Vector3(0, -1, 0.01)
	var up := Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT
	var size := (KING if king else 1.5) * clampf(0.35 + fly * 6.0, 0.35, 1.0)
	return Transform3D((Basis.looking_at(-way.normalized(), up) * Basis(Vector3.BACK, now * 2.0 * float(not king))).scaled(Vector3.ONE * size), here)


func _strands(heroes: Array[HeroView], now: float) -> void:
	var used := 0
	for l in lines:
		var kind: StringName = l["kind"]
		var t := (now - float(l["born"])) / float(SECONDS[kind])
		if t < 0.0 or t >= 1.0:
			continue
		var far: Vector2 = l["far"]
		var end := Vector3(far.x, 1.0 if kind != &"rewind" else 0.3, far.y)
		var here := heroes[l["by"]].position + Vector3(0, 1.15 if kind != &"rewind" else 0.3, 0)
		var along := end - here
		if along.length() < 0.2:
			continue
		var side := along.cross(Vector3(0, 0.83, 0.55)).normalized() * float(WIDE[kind])
		# UV.y = 0 is the top of a quad, so the top belongs to the hero.
		strands.set_instance_transform(used, Transform3D(Basis(side, -along, side.cross(-along).normalized()), (end + here) * 0.5))
		strands.set_instance_custom_data(used, Color(t, l["seed"], KINDS[kind], along.length()))
		used += 1
	strands.visible_instance_count = used


func _arms(sim: RunSim, now: float) -> void:
	var n := 0
	for b in blows:
		var age := now - float(b["born"])
		if age < 0.0 or age > SLAM_SECONDS:
			continue
		var bend := lerpf(0.1, 1.0, smoothstep(0.0, 0.07, age))
		var out := smoothstep(0.0, 0.03, age) * (1.0 - smoothstep(0.34, SLAM_SECONDS, age))
		_arm(n, b["at"], b["yaw"], b["size"], bend, out, float(b["born"]) * 7.0, b["evolved"], b["by"])
		n += 1
	for d in sim.pets:
		if d["kind"] != &"tentacle" or sides.hides(d["by"]) or n >= ARMS:
			continue
		var out := smoothstep(0.0, 0.35, now - float(d["born"])) * smoothstep(0.0, 0.45, float(d["until"]) - now)
		var since := now - float(d["done"])
		var bend := smoothstep(0.0, 0.06, since) * (1.0 - smoothstep(0.26, 0.62, since)) if since < 0.62 else 0.0
		if d["source"] == &"kraken" and since > 0.62:
			bend = -0.45 * smoothstep(0.3, 0.0, float(d["next"]) - now)
		var evolved: bool = sim.players[d["by"]].evolved(d["source"])
		_arm(n, d["at"], d["yaw"], 1.0 if not evolved else 1.25, bend, out, float(d["id"]) * 0.37, evolved, d["by"])
		n += 1
	arms.visible_instance_count = n


func _arm(n: int, at: Vector2, yaw: float, size: float, bend: float, out: float, seed_: float, evolved: bool, by: int) -> void:
	if n >= ARMS:
		return
	arms.set_instance_transform(n, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size * (1.0 if by == sides.eye else 0.72)), Vector3(at.x, 0, at.y)))
	arms.set_instance_custom_data(n, Color(bend, out, fposmod(seed_, 1.0), float(evolved) + 2.0 * float(by != sides.eye)))


func _fences(sim: RunSim, now: float) -> void:
	var at := 0
	for z in sim.zones:
		if z["kind"] != &"walls" or sides.hides(z["by"]) or at >= WALLS:
			continue
		var m: MeshInstance3D = walls[at]["node"]
		at += 1
		var r: float = z["radius"]
		m.visible = true
		m.transform = Transform3D(Basis.from_scale(Vector3(r, 2.1, r)), Vector3(z["at"].x, 0.02, z["at"].y))
		m.set_instance_shader_parameter("strength", minf(clampf((now - float(z["born"])) * 3.0, 0.0, 1.0), clampf((float(z["until"]) - now) * 2.5, 0.0, 1.0)) * (1.0 if int(z["by"]) == sides.eye else 0.8))
		m.set_instance_shader_parameter("evolved", 1.0 if z["evolved"] else 0.0)
	for i in range(at, WALLS):
		(walls[i]["node"] as MeshInstance3D).visible = false
