class_name ClassView
extends Node3D
## What belongs to one class alone and is neither a missile nor a mark on the ground: the monk's dragon, the paladin's
## fortress, the bard's rings of sound, and the notes over whoever he has cheered up.

const LINKS := 15               ## rings of a dragon's body between head and tail
const SPACING := 0.17           ## radians between them
const DOMES := 5
const RINGS := 15
const JINGLES := 90
const JINGLE_SECONDS := 0.95

var blasts: Blasts
var sides: Sides
var heads: MultiMesh
var bodies: MultiMesh
var tails: MultiMesh
var domes: Array[Dictionary] = []       ## node, id
var rings: Array[MeshInstance3D] = []
var notes: MultiMesh
var jingles: Array[Dictionary] = []     ## at, speed, born, size, tone: notes that fly up and vanish
var jingle_at := 0
var dance := {}                         ## the fairy ring has called: at, radius, born, seconds
var time := 0.0


func _ready() -> void:
	var spirit := Models.painted(0.28)
	spirit.set_shader_parameter("rim", 0.9)
	spirit.set_shader_parameter("rim_tint", Color(0.5, 1.0, 0.85))
	heads = Models.crowd(self, CharacterRig.model("wyrm_head"), 10, spirit)
	bodies = Models.crowd(self, CharacterRig.model("wyrm_body"), 10 * LINKS, spirit)
	tails = Models.crowd(self, CharacterRig.model("wyrm_tail"), 10, spirit)
	var half := SphereMesh.new()
	half.radius = 1.0
	half.height = 1.0
	half.is_hemisphere = true
	half.radial_segments = 48
	half.rings = 16
	var light := Models.shader("dome")
	for i in DOMES:
		var m := Models.place(self, half, light, Vector3.ZERO, false)
		m.visible = false
		domes.append({"node": m, "id": 0})
	var sound := Models.shader("echo")
	for i in RINGS:
		var m := Models.place(self, Models.flat(), sound, Vector3.ZERO, false)
		m.visible = false
		rings.append(m)
	notes = Models.crowd(self, CharacterRig.model("note"), JINGLES + 20, Models.shader("jingle"), false, true)
	for i in JINGLES:
		jingles.append({"born": -9.0, "at": Vector3.ZERO, "speed": Vector3.ZERO, "size": 1.0, "tone": 0.0})


func jingle(at: Vector3, speed: Vector3, size: float, tone: float) -> void:
	jingles[jingle_at] = {"born": time, "at": at, "speed": speed, "size": size, "tone": tone}
	jingle_at = (jingle_at + 1) % JINGLES


func after_tick(sim: RunSim) -> void:
	time = sim.time
	for b in sim.bursts:
		if sides.hides(b["by"]):
			continue
		var at: Vector2 = b["at"]
		var r: float = b["radius"]
		match b["kind"]:
			&"beat":
				for n in 7:
					var way := Vector2.from_angle((n + randf()) * TAU / 7.0)
					jingle(Vector3(at.x + way.x, 1.0, at.y + way.y), Vector3(way.x * r * 0.9, randf_range(1.6, 2.8), way.y * r * 0.9), randf_range(0.8, 1.2), float(n % 3))
			&"applause":
				# Fireworks: a flight of sparks in three colours over the spot.
				for n in 3:
					blasts.sparks(Vector3(at.x, 0.8 + n * 0.5, at.y), r, [Blasts.STAR, Blasts.HOLY, Blasts.SPIRIT][n], 5)
				jingle(Vector3(at.x, 0.8, at.y), Vector3(0, 3.0, 0), 1.3, 1.0)
	for n in sim.novas:
		if n.get("kind") == &"fairies":
			dance = {"at": n["at"], "radius": n["radius"], "born": time, "seconds": n["seconds"]}
			for k in 5:
				blasts.ring(n["at"], 1.0 + k * 2.0, float(n["radius"]) * (0.3 + 0.17 * k), [Blasts.SPIRIT, Blasts.ARCANE, Blasts.LEAF][k % 3], 18)
	if not dance.is_empty() and time < dance["born"] + dance["seconds"] and sim.step % 4 == 0:
		for n in 2:
			var way := Vector2.from_angle(randf() * TAU) * float(dance["radius"]) * sqrt(randf())
			jingle(Vector3(dance["at"].x + way.x, 0.6, dance["at"].y + way.y), Vector3(0, randf_range(1.8, 3.0), 0), randf_range(0.8, 1.2), float(randi() % 3))
	for slot in sim.players.size():
		var p := sim.players[slot]
		if p.alive and p.wyrm_left > 0.0 and sim.step % 3 == 0 and not sides.hides(slot):
			for n in MonkHero.wyrms(p):
				var back := randf() * LINKS * SPACING
				var off := MonkHero.wyrm_place(p, sim.time, n, back)
				blasts.puff(Vector3(p.pos.x + off.x, _height(sim.time, n, back) - 0.2, p.pos.y + off.y), Vector3(randf_range(-0.8, 0.8), 0.9, randf_range(-0.8, 0.8)), 0.22, 0.08, 0.45, Blasts.SPIRIT, 8.0)
	for z in sim.zones:
		if z["kind"] == &"whirl" and not sides.hides(z["by"]) and (z["at"] as Vector2).distance_to(blasts.focus) < 20.0:
			# A column of dust that turns: every puff starts on the rim and is thrown along it.
			var milky: bool = z["source"] == &"opal"          # the one that comes out of a stone is lower and thinner
			for n in 1 if milky else 2:
				var up := randf() * (0.55 if milky else 1.0)
				var rim := Vector2.from_angle(sim.time * 13.0 + n * PI + up * 3.0) * float(z["radius"]) * (0.18 + 0.42 * up)
				var along := rim.orthogonal().normalized() * -5.5
				blasts.puff(Vector3(z["at"].x + rim.x, 0.2 + 2.6 * up, z["at"].y + rim.y), Vector3(along.x, 1.6, along.y), (0.2 + 0.2 * up) * (0.6 if milky else 1.0), (0.3 + 0.25 * up) * (0.6 if milky else 1.0), 0.34, Blasts.FROST if milky and sim.step % 2 == 0 else Blasts.SPIRIT, 11.0)


## The dragon rises and dips like a swimmer.
static func _height(at_time: float, n: int, back: float) -> float:
	return 1.35 + 0.55 * sin((at_time * 3.4 - back) * 1.5 + n * 1.9)


func render(sim: RunSim, heroes: Array[HeroView], now: float) -> void:
	var h := 0
	var b := 0
	var used := 0
	for slot in sim.players.size():
		var p := sim.players[slot]
		var here := heroes[slot].position
		if p.alive and p.wyrm_left > 0.0 and not sides.hides(slot):
			var whole: float = p.wyrm_seconds * p.lasting
			var share := clampf(p.wyrm_left * 2.5, 0.0, 1.0) * clampf((whole - p.wyrm_left) * 3.0, 0.05, 1.0)
			for n in MonkHero.wyrms(p):
				for k in LINKS + 2:
					var back := k * SPACING
					var at := _spot(p, here, now, n, back)
					var ahead := _spot(p, here, now, n, back - 0.06) - at
					var turn := Basis.looking_at(-ahead.normalized(), Vector3.UP)
					if k == 0:
						heads.set_instance_transform(h, Transform3D(turn.scaled(Vector3.ONE * 1.15 * share), at))
					elif k <= LINKS:
						var thick := lerpf(1.25, 0.72, float(k) / LINKS) * share
						bodies.set_instance_transform(b, Transform3D(turn.scaled_local(Vector3(thick, thick, 1.75)), at))
						b += 1
					else:
						tails.set_instance_transform(h, Transform3D(turn.scaled(Vector3.ONE * 0.9 * share), at))
				h += 1
		for n in 2:
			if p.alive and p.tune_left > 0.0:
				var a := now * 2.4 + n * PI + slot
				_note(JINGLES + slot * 2 + n, here + Vector3(cos(a) * 0.75, 2.35 + 0.12 * sin(now * 5.0 + n * 2.0), sin(a) * 0.75), 0.55 * clampf(p.tune_left * 3.0, 0.0, 1.0), float(n + 1))
			else:
				_note(JINGLES + slot * 2 + n, Vector3(0, -5, 0), 0.0, 0.0)
	heads.visible_instance_count = h
	tails.visible_instance_count = h
	bodies.visible_instance_count = b
	for e in sim.echoes:
		if used >= RINGS or now < float(e["born"]) or sides.hides(e["by"]):
			continue
		var m := rings[used]
		used += 1
		var r: float = e["r"]
		m.visible = true
		m.position = heroes[e["by"]].position + Vector3(0, 0.35 + used * 0.01, 0)
		m.scale = Vector3(r, 1, r) * 1.15
		m.set_instance_shader_parameter("back", 1.0 if e["back"] else 0.0)
		m.set_instance_shader_parameter("evolved", 1.0 if sim.players[e["by"]].evolved(&"resound") else 0.0)
		m.set_instance_shader_parameter("metres", r)
		m.set_instance_shader_parameter("fade", clampf(r * 0.8, 0.0, 1.0) * lerpf(1.0, 0.62, clampf((r - 6.0) / 8.0, 0.0, 1.0)))
	if not dance.is_empty() and now - float(dance["born"]) < 3.6 and used < RINGS:          # three waves of the fairies' song
		var beat := fposmod(now - float(dance["born"]), 1.2) / 1.2
		var far := lerpf(2.6, dance["radius"], 1.0 - (1.0 - beat) * (1.0 - beat))
		var m := rings[used]
		used += 1
		m.visible = true
		m.position = Vector3(dance["at"].x, 0.4, dance["at"].y)
		m.scale = Vector3(far, 1, far) * 1.15
		m.set_instance_shader_parameter("back", 0.0)
		m.set_instance_shader_parameter("evolved", 0.0)
		m.set_instance_shader_parameter("metres", far)
		m.set_instance_shader_parameter("fade", 1.0 - beat * beat)
	for i in range(used, RINGS):
		rings[i].visible = false
	for i in JINGLES:
		var j := jingles[i]
		var age := (now - float(j["born"])) / JINGLE_SECONDS
		if age < 0.0 or age > 1.0:
			_note(i, Vector3(0, -5, 0), 0.0, 0.0)
			continue
		var slow := 1.0 - (1.0 - age) * (1.0 - age)
		_note(i, (j["at"] as Vector3) + (j["speed"] as Vector3) * slow * 0.7, float(j["size"]) * sin(minf(age * 5.0, 1.0) * PI * 0.5) * (1.0 - age * age), float(j["tone"]))
	notes.visible_instance_count = JINGLES + 10
	_forts(sim, now)


func _spot(p: PlayerState, here: Vector3, now: float, n: int, back: float) -> Vector3:
	var off := MonkHero.wyrm_place(p, now, n, back)
	return here + Vector3(off.x, _height(now, n, back), off.y)


func _note(i: int, at: Vector3, size: float, tone: float) -> void:
	notes.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), at))
	notes.set_instance_custom_data(i, Color(tone, float(i) * 0.37, 0, 0))


func _forts(sim: RunSim, now: float) -> void:
	var living := {}
	for z in sim.zones:
		if z["kind"] == &"fort":
			living[z["id"]] = z
	for d in domes:
		if d["id"] != 0 and not living.has(d["id"]):
			d["id"] = 0
			(d["node"] as MeshInstance3D).visible = false
	for id: int in living:
		var z: Dictionary = living[id]
		var mine := {}
		for d in domes:
			if d["id"] == id:
				mine = d
				break
			if mine.is_empty() and d["id"] == 0:
				mine = d
		if mine.is_empty():
			continue
		var m: MeshInstance3D = mine["node"]
		mine["id"] = id
		var r: float = z["radius"]
		m.position = Vector3(z["at"].x, 0.0, z["at"].y)
		m.scale = Vector3(r, r * 0.72, r)
		m.visible = true
		m.set_instance_shader_parameter("strength", minf(clampf((now - float(z["born"])) * 2.6, 0.0, 1.0), clampf((float(z["until"]) - now) * 2.0, 0.0, 1.0)))
		m.set_instance_shader_parameter("evolved", 1.0 if z["evolved"] else 0.0)
