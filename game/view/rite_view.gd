class_name RiteView
extends Node3D
## What a king demands (Rite), on the ground and over the heads. Gold, turquoise and the colours of the signs: stand there.
## Red: be somewhere else.

## One for each of the party, told apart by colour and by sign (signs.gdshaderinc). None of them is red.
const TINTS: Array[Color] = [Color(1.0, 0.78, 0.16), Color(0.25, 0.9, 0.35), Color(0.3, 0.55, 1.0), Color(0.72, 0.4, 1.0), Color(0.2, 0.95, 0.9), Color(0.85, 0.87, 0.95), Color(0.85, 0.87, 0.95)]
const SAFE := Color(0.3, 1.0, 0.9)
const GOLD := Color(1.0, 0.78, 0.25)
const TILES := 7
const SPOTS := 5
const LINKS := 130

var tiles: Array[MeshInstance3D] = []
var lights: Array[MeshInstance3D] = []
var spots: Array[MeshInstance3D] = []
var signs: Array[MeshInstance3D] = []
var pillars: Array[MeshInstance3D] = []
var stones: Array[MeshInstance3D] = []
var numbers: Array[Label3D] = []
var souls: MultiMesh
var chain: MultiMesh
var links: ShaderMaterial
var whole: MeshInstance3D
var floor_: ShaderMaterial
var shell: MeshInstance3D
var posts: Array[MeshInstance3D] = []
var eye: MeshInstance3D
var lid: ShaderMaterial
var blasts: Blasts
var shown: Rite                     ## for how long it has been there
var age := 0.0
var cracked := 1.0


func _ready() -> void:
	var column := CylinderMesh.new()
	column.top_radius = 1.1
	column.bottom_radius = 1.1
	column.height = 14.0
	column.cap_top = false
	column.cap_bottom = false
	for k in TILES:
		tiles.append(_flat("tile"))
		var l := Models.place(self, column, Models.shader("pillar"), Vector3.ZERO, false)
		l.set_instance_shader_parameter("strength", 0.34)
		l.visible = false
		lights.append(l)
	for k in SPOTS:
		spots.append(_flat("warning"))
		var s := Models.place(self, Models.flat(1.1), null, Vector3.ZERO, false)
		var quad := QuadMesh.new()
		quad.size = Vector2(1.15, 1.15)
		s.mesh = quad
		var mat := Models.shader("sign")
		mat.render_priority = 22
		s.material_override = mat
		s.visible = false
		signs.append(s)
	var rock := Models.painted(0.05)
	for k in 4:
		var p := Models.place(self, CharacterRig.model("rite_pillar"), rock)
		p.visible = false
		pillars.append(p)
		var t := Models.place(self, CharacterRig.model("rite_stone"), rock)
		t.visible = false
		stones.append(t)
		var n := Label3D.new()
		n.text = str(k + 1)
		n.font = Look.title()
		n.font_size = 150
		n.outline_size = 34
		n.pixel_size = 0.011
		n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		n.no_depth_test = true
		n.render_priority = 21
		n.outline_render_priority = 20
		n.visible = false
		add_child(n)
		numbers.append(n)
	souls = Models.crowd(self, Models.soul(), 16, Models.painted(0.55), false)
	var link := TorusMesh.new()
	link.inner_radius = 0.1
	link.outer_radius = 0.24
	link.ring_segments = 6
	link.rings = 10
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.45, 0.42, 0.5)
	iron.emission_enabled = true
	iron.emission = Color(0.7, 0.04, 0.12)
	chain = Models.crowd(self, link, LINKS, iron, false)
	floor_ = Models.shader("rite_floor")
	floor_.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
	floor_.render_priority = 2
	whole = Models.place(self, Models.flat(64.0), floor_, Vector3(0, 0.065, 0), false)
	whole.visible = false
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 32
	ball.rings = 16
	shell = Models.place(self, ball, Models.shader("shell"), Vector3.ZERO, false)
	shell.visible = false
	for n in SPOTS:
		posts.append(Models.place(self, CharacterRig.model("rite_stone"), rock))
		posts[n].visible = false
	var sight := QuadMesh.new()
	sight.size = Vector2(6.0, 3.6)
	lid = Models.shader("eye")
	lid.render_priority = 21
	eye = Models.place(self, sight, lid, Vector3.ZERO, false)
	eye.visible = false


func _flat(shader: String) -> MeshInstance3D:
	var mat := Models.shader(shader)
	mat.render_priority = 5
	var m := Models.place(self, Models.flat(), mat, Vector3.ZERO, false)
	m.visible = false
	return m


func after_tick(sim: RunSim) -> void:
	if sim.news.has(&"rite_done"):
		var king := Vector2(sim.horde.px[Boss.INDEX], sim.horde.pz[Boss.INDEX])
		blasts.ring(king, 1.0, 7.0, Blasts.HOLY, 26)
		blasts.tower(king, 4.0, Blasts.HOLY)
		for p in sim.players:
			if p.alive:
				blasts.ring(p.pos, 0.4, 2.2, Blasts.HOLY, 10)
	if sim.boss and sim.time < sim.boss.stunned_until and sim.victory_at == INF and sim.step % 6 == 0:     # stars around his head
		var h := sim.horde
		for arm in 2:
			var way := Vector2.from_angle(h.now * 4.0 + arm * PI) * 1.5
			blasts.puff(Vector3(h.px[Boss.INDEX] + way.x, 5.2, h.pz[Boss.INDEX] + way.y), Vector3(-way.y * 2.0, 0.4, way.x * 2.0), 0.16, 0.3, 0.55, Blasts.HOLY, 10.0)
	var r: Rite = sim.boss.rite if sim.boss else null
	if r and r.kind == Rite.HIDE and sim.time + 0.05 > r.until:                # his rage runs over the whole floor
		for n in 24:
			blasts.puff(Vector3(r.seat.x, 1.0, r.seat.y), Vector3(cos(n * TAU / 24.0) * 26.0, 0.6, sin(n * TAU / 24.0) * 26.0), 0.5, 1.5, 0.8, Blasts.FOE, 20.0)


## Who stands where he should, for the squares.
static func _taken(sim: RunSim, r: Rite, i: int) -> bool:
	if r.kind == Rite.COLOURS:
		return r.owners[i] >= 0 and sim.players[r.owners[i]].alive and Rite.on_tile(sim.players[r.owners[i]].pos, r.places[i])
	return sim.players.any(func(p: PlayerState) -> bool: return p.alive and Rite.on_tile(p.pos, r.places[i]))


func render(sim: RunSim, heroes: Array[HeroView], seen: int, fraction: float, time: float, dt: float) -> void:
	var r: Rite = sim.boss.rite if sim.boss and sim.victory_at == INF else null
	if r != shown:
		shown = r
		age = 0.0
	age += dt
	var gone := clampf((time - r.born) / maxf(r.until - r.born, 0.1), 0.0, 1.0) if r else 0.0
	var up := 1.0 - pow(1.0 - clampf(age / 0.45, 0.0, 1.0), 3.0)
	_squares(sim, r, seen, gone, up)
	_circles(sim, r, seen, heroes, gone, fraction)
	for k in 4:
		pillars[k].visible = r != null and r.kind == Rite.HIDE and k < r.places.size()
		if pillars[k].visible:
			pillars[k].position = Vector3(r.places[k].x, -4.6 * (1.0 - up), r.places[k].y)
	_order(r, seen, sim, time)
	_souls(r, fraction, time)
	_chains(sim, r, heroes, seen)
	_floor(sim, r, gone, time)
	_shell(sim, dt)
	eye.visible = r != null and r.kind == Rite.STILL
	if eye.visible:
		var t := fmod(time - r.born, Rite.GAZE_EVERY)
		var open := smoothstep(Rite.GAZE_EVERY - Rite.GAZE_LASTS - 0.12, Rite.GAZE_EVERY - Rite.GAZE_LASTS, t) if time - r.born < Rite.GAZE_EVERY * Rite.GAZES else 0.0
		eye.position = Vector3(r.seat.x, 8.2, r.seat.y)
		lid.set_shader_parameter("open", open)
		lid.set_shader_parameter("warm", clampf(t / (Rite.GAZE_EVERY - Rite.GAZE_LASTS), 0.0, 1.0))


func _squares(sim: RunSim, r: Rite, seen: int, gone: float, up: float) -> void:
	var on := r != null and r.kind in [Rite.SQUARES, Rite.COLOURS]
	var goal := r.goal_of(sim, seen) if on else Vector2.INF
	for k in TILES:
		tiles[k].visible = on and k < r.places.size()
		lights[k].visible = tiles[k].visible
		if not tiles[k].visible:
			continue
		var at := r.places[k]
		var whose := r.owners[k] if r.kind == Rite.COLOURS else -1
		var tint := GOLD if r.kind == Rite.SQUARES else TINTS[whose] if whose >= 0 else TINTS[5]
		var taken := _taken(sim, r, k)
		tiles[k].transform = Transform3D(Basis.from_scale(Vector3(Rite.TILE, 1, Rite.TILE) * lerpf(0.4, 1.0, up)), Vector3(at.x, 0.1, at.y))
		tiles[k].set_instance_shader_parameter("tint", tint)
		tiles[k].set_instance_shader_parameter("progress", gone)
		tiles[k].set_instance_shader_parameter("taken", 1.0 if taken else 0.0)
		tiles[k].set_instance_shader_parameter("sign", 0 if r.kind == Rite.SQUARES else whose + 1 if whose >= 0 else 6 + k % 2)
		tiles[k].set_instance_shader_parameter("mine", 1.0 if r.kind == Rite.SQUARES or whose == seen else 0.0)
		lights[k].position = Vector3(at.x, 7, at.y)
		lights[k].set_instance_shader_parameter("tint", tint)
		lights[k].set_instance_shader_parameter("strength", (0.5 if at == goal else 0.2 if whose >= 0 or r.kind == Rite.SQUARES else 0.0) * up)


## Circles that are good to stand in, circles to carry away, and the signs over the heads.
func _circles(sim: RunSim, r: Rite, seen: int, heroes: Array[HeroView], gone: float, fraction: float) -> void:
	for k in SPOTS:
		var sign_on := r != null and r.kind == Rite.COLOURS and k < heroes.size() and sim.players[k].alive
		signs[k].visible = sign_on
		if sign_on:
			signs[k].position = heroes[k].position + Vector3(0, 4.3, 0)        # above his name
			signs[k].scale = Vector3.ONE * (1.25 if k == seen else 0.85)
			signs[k].set_instance_shader_parameter("tint", TINTS[k])
			signs[k].set_instance_shader_parameter("sign", k + 1)
		spots[k].visible = false
	if r == null:
		return
	match r.kind:
		Rite.SHARE:
			_spot(0, r.places[0], Rite.SHARE_RADIUS, GOLD, gone)
			lights[0].visible = true
			lights[0].position = Vector3(r.places[0].x, 7, r.places[0].y)
			lights[0].set_instance_shader_parameter("tint", GOLD)
			lights[0].set_instance_shader_parameter("strength", 0.5)
		Rite.SPREAD:
			for i in mini(r.owners.size(), SPOTS):
				var p := sim.players[r.owners[i]]
				var still := sim.time >= r.until - Rite.SPREAD_STOPS or not p.alive
				var at := r.places[i] if still else Vector2(heroes[r.owners[i]].position.x, heroes[r.owners[i]].position.z)
				_spot(i, at, Rite.SPREAD_RADIUS, Sides.FOE, gone)


func _spot(i: int, at: Vector2, radius: float, tint: Color, share: float) -> void:
	spots[i].visible = true
	spots[i].transform = Transform3D(Basis.from_scale(Vector3(radius, 1, radius)), Vector3(at.x, 0.11 + 0.002 * i, at.y))
	spots[i].set_instance_shader_parameter("tint", tint)
	spots[i].set_instance_shader_parameter("progress", share)


## The numbered stones: gold is next, green is done.
func _order(r: Rite, seen: int, sim: RunSim, time: float) -> void:
	for k in 4:
		var on := r != null and r.kind == Rite.RUNES and k < r.places.size()
		stones[k].visible = on
		numbers[k].visible = on
		if not on:
			continue
		var at := r.places[k]
		var done := k < int(r.progress)
		var next := k == int(r.progress)
		stones[k].position = Vector3(at.x, -0.12 if done else 0.0, at.y)
		numbers[k].position = Vector3(at.x, 2.0 + (0.18 * sin(time * 5.0) if next else 0.0), at.y)
		numbers[k].modulate = Color(0.4, 1.0, 0.5) if done else GOLD if next else Color(0.72, 0.76, 0.9)
		numbers[k].outline_modulate = Color(0.02, 0.03, 0.06, 0.95)
		numbers[k].scale = Vector3.ONE * (1.25 if next else 0.9)
		_spot(k, at, Rite.RUNE, Color(0.35, 1.0, 0.45) if done else GOLD if next else Color(0.4, 0.5, 0.85), 1.0 if done else 0.0)


func _souls(r: Rite, fraction: float, time: float) -> void:
	var n := 0
	if r != null and r.kind == Rite.ORBS:
		for m in r.movers:
			if m["done"] or n >= 16:
				continue
			var at := (m["was"] as Vector2).lerp(m["at"], fraction)
			var born := clampf((time - float(m["from"]) + 1.2) / 0.6, 0.0, 1.0)
			if born <= 0.0:
				continue
			souls.set_instance_transform(n, Transform3D(Basis(Vector3.UP, time * 2.0 + n).scaled(Vector3.ONE * 2.3 * born), Vector3(at.x, 0.5 + 0.2 * sin(time * 4.0 + n), at.y)))
			if n < SPOTS and time >= float(m["from"]):
				_spot(n, at, Rite.ORB_TOUCH, SAFE, 0.0)
			n += 1
	souls.visible_instance_count = n


func _chains(sim: RunSim, r: Rite, heroes: Array[HeroView], seen: int) -> void:
	var n := 0
	var on := r != null and r.kind == Rite.CHAINS
	for k in SPOTS:
		posts[k].visible = on and k < r.places.size()
		if posts[k].visible:
			posts[k].position = Vector3(r.places[k].x, 0, r.places[k].y)
	if on:
		for i in range(0, r.owners.size(), 2):
			if r.torn(i):
				continue
			var from := heroes[r.owners[i]].position + Vector3(0, 0.9, 0)
			var to := heroes[r.owners[i + 1]].position + Vector3(0, 0.9, 0) if r.owners[i + 1] >= 0 else posts[-1 - r.owners[i + 1]].position + Vector3(0, 0.4, 0)
			var long := from.distance_to(to)
			var taut := clampf(long / Rite.CHAIN_LENGTH, 0.0, 1.0)
			var many := clampi(int(long / 0.34), 1, 44)
			var way := Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z))
			for k in many:
				if n >= LINKS:
					break
				var at := from.lerp(to, float(k) / many)
				at.y -= sin(float(k) / many * PI) * 0.7 * (1.0 - taut)
				chain.set_instance_transform(n, Transform3D(way * Basis(Vector3.BACK, 1.57 * (k % 2)) * Basis.from_scale(Vector3(1, 1, 1.45)), at))
				n += 1
	chain.visible_instance_count = n


func _floor(sim: RunSim, r: Rite, gone: float, time: float) -> void:
	whole.visible = r != null and r.kind in [Rite.HIDE, Rite.EYE, Rite.STILL]
	if not whole.visible:
		return
	floor_.set_shader_parameter("seat", r.seat)
	var safe: Array[Vector4] = []
	match r.kind:
		Rite.HIDE:
			for at in r.places:
				safe.append(Vector4(at.x, at.y, Rite.PILLAR, 1))
			floor_.set_shader_parameter("mode", 0)
			floor_.set_shader_parameter("progress", gone)
			floor_.set_shader_parameter("strength", clampf(age / 0.5, 0.0, 1.0))
		Rite.EYE:
			safe.append(Vector4(r.places[0].x, r.places[0].y, Rite.EYE_RADIUS, 1))
			floor_.set_shader_parameter("mode", 1)
			floor_.set_shader_parameter("strength", clampf(0.35 + 0.65 * (time - r.born) / Rite.EYE_GRACE, 0.0, 1.0))
		Rite.STILL:
			var t := fmod(time - r.born, Rite.GAZE_EVERY)
			var looks := r.looking(time)
			floor_.set_shader_parameter("mode", 2)
			floor_.set_shader_parameter("progress", 1.0 if looks else clampf(t / (Rite.GAZE_EVERY - Rite.GAZE_LASTS), 0.0, 0.998))
			floor_.set_shader_parameter("strength", 1.0 if looks else 0.0)
	while safe.size() < 4:
		safe.append(Vector4.ZERO)
	floor_.set_shader_parameter("safe", safe)


## Around the king while nothing hurts him, and while his shield can be broken.
func _shell(sim: RunSim, dt: float) -> void:
	var h := sim.horde
	var guarded := h.boss_guard > 0.0
	shell.visible = sim.boss != null and sim.victory_at == INF and (guarded or h.boss_shell and sim.boss.rite != null)
	if not shell.visible:
		cracked = 1.0
		return
	var left := h.boss_guard / maxf(sim.boss.rite.hold, 1.0) if guarded and sim.boss.rite else 1.0
	cracked = lerpf(cracked, left, 1.0 - exp(-8.0 * dt))
	shell.transform = Transform3D(Basis.from_scale(Vector3(3.1, 3.5, 3.1)), Vector3(h.px[Boss.INDEX], 1.9, h.pz[Boss.INDEX]))
	shell.set_instance_shader_parameter("strength", 1.0 if guarded else 0.55)
	shell.set_instance_shader_parameter("left", cracked)
	shell.set_instance_shader_parameter("firm", 0.0 if guarded else 1.0)
	shell.set_instance_shader_parameter("tint", Color(1.0, 0.1, 0.16) if guarded else Color(0.75, 0.16, 0.3))
