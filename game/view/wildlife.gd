class_name Wildlife
extends Node3D
## What moves about on a map without being part of the game: butterflies, birds, tumbleweeds, bubbles in the lava, drifting snow.
## Placed once; the graphics card does the rest (critter.gdshader, gust.gdshader).

enum { BUTTERFLY, BIRD, WEED, BUBBLE, PUFF }

var arena: Arena
var gusts: ShaderMaterial
var calm := 0.0                     ## strength of the gusts on a quiet day
var rng := RandomNumberGenerator.new()


func _init(where: Arena) -> void:
	arena = where
	rng.seed = 700 + where.map


func _ready() -> void:
	match arena.map:
		Maps.COURT:
			_many(BUTTERFLY, _butterfly(), _near(34, 11.0), Vector2(0.8, 1.3), Vector2(0.17, 0.27), Color(1.0, 0.62, 0.2), Color(0.45, 0.65, 1.0), 0.35)
			_many(BUTTERFLY, _butterfly(), _near(16, 11.0), Vector2(0.8, 1.3), Vector2(0.15, 0.24), Color(1.0, 1.0, 0.92), Color(1.0, 0.75, 0.85), 0.35)
			_many(BIRD, _bird(), [Vector3(-16, 3.9, -14), Vector3(-16, 4.3, -14), Vector3(-16, 3.6, -14), Vector3(18, 4.1, 12), Vector3(18, 3.7, 12)], Vector2(1.5, 1.7), Vector2(0.28, 0.36), Color(0.95, 0.95, 1.0), Color(0.8, 0.84, 0.92))
		Maps.DESERT:
			_many(BIRD, _bird(), [Vector3(-34, 4.4, -4), Vector3(-34, 4.9, -4), Vector3(12, 4.6, 16)], Vector2(0.9, 1.1), Vector2(0.4, 0.48), Color(0.3, 0.22, 0.2), Color(0.42, 0.3, 0.24))
			var lanes: Array[Vector3] = []
			for i in 9:
				lanes.append(Vector3(0, 0, -44 + i * 11 + rng.randf_range(-3, 3)))
			_many(WEED, _weed(), lanes, Vector2(0.8, 1.25), Vector2(0.75, 1.15), Color(0.72, 0.52, 0.3), Color(0.9, 0.7, 0.42))
			_gusts(26, Color(1.0, 0.84, 0.6), 0.34)
		Maps.VAULT:
			_many(BUTTERFLY, _butterfly(), _near(30, 11.0), Vector2(0.35, 0.6), Vector2(0.09, 0.14), Color(0.5, 0.9, 1.0), Color(0.75, 0.8, 1.0), 2.6)
			_gusts(34, Color(0.92, 0.97, 1.0), 0.5)
		Maps.KEEP:
			_many(BIRD, _bird(), [Vector3(-12, 5.6, -20), Vector3(-12, 6.2, -20), Vector3(-12, 5.2, -20), Vector3(-12, 5.8, -20), Vector3(16, 5.8, 14), Vector3(16, 6.3, 14)], Vector2(2.0, 2.6), Vector2(0.36, 0.48), Color(0.16, 0.1, 0.12), Color(0.24, 0.12, 0.12))
			var pools: Array[Vector3] = []
			for attempt in 4000:
				if pools.size() >= 90:
					break
				var at := Vector2(rng.randf_range(-49, 49), rng.randf_range(-49, 49))
				if arena.growth(at) > 0.62:
					pools.append(Vector3(at.x, 0.0, at.y))
			var ball := SphereMesh.new()
			ball.radius = 1.0
			ball.height = 2.0
			ball.radial_segments = 10
			ball.rings = 5
			_many(BUBBLE, ball, pools, Vector2(0.7, 1.6), Vector2(0.09, 0.24), Color(1.0, 0.3, 0.05), Color(1.0, 0.55, 0.1), 2.2, false)


		Maps.ISLES:
			_many(BUTTERFLY, _butterfly(), _near(30, 10.0), Vector2(0.8, 1.3), Vector2(0.17, 0.26), Color(1.0, 0.95, 0.75), Color(0.5, 0.8, 1.0), 0.35)
			_many(BIRD, _bird(), [Vector3(-20, 3.6, 8), Vector3(-20, 4.1, 8), Vector3(-20, 3.2, 8), Vector3(18, 3.9, -14), Vector3(18, 4.4, -14), Vector3(4, 4.2, 30)], Vector2(1.4, 1.8), Vector2(0.34, 0.46), Color(1.0, 1.0, 1.0), Color(0.85, 0.92, 1.0))
			_gusts(30, Color(0.95, 0.98, 1.0), 0.4)
		Maps.HARBOUR:
			_many(BIRD, _bird(), [Vector3(0, 4.6, -36), Vector3(0, 5.1, -36), Vector3(0, 4.2, -36), Vector3(-28, 4.3, 12), Vector3(-28, 4.8, 12), Vector3(26, 4.4, 20), Vector3(26, 4.9, 20)], Vector2(1.5, 2.0), Vector2(0.36, 0.48), Color(1.0, 1.0, 1.0), Color(0.8, 0.84, 0.88))
			_gusts(22, Color(0.85, 0.96, 0.95), 0.32)
		Maps.WOOD:
			_many(BUTTERFLY, _butterfly(), _near(46, 12.0), Vector2(0.35, 0.65), Vector2(0.08, 0.13), Color(0.75, 1.0, 0.45), Color(0.72, 0.6, 1.0), 3.0)
			_many(BUTTERFLY, _butterfly(), _near(16, 10.0), Vector2(0.6, 1.0), Vector2(0.2, 0.3), Color(0.4, 0.7, 1.0), Color(0.75, 0.5, 1.0), 0.8)
		Maps.GEARS:
			var vents: Array[Vector3] = []
			for k in 24:
				var field: Vector3 = arena.art["veins"][k % arena.art["veins"].size()]
				vents.append(Vector3(field.x + rng.randf_range(-field.z, field.z), 0.0, field.y + rng.randf_range(-field.z, field.z)))
			_many(PUFF, _puff(), vents, Vector2(0.7, 1.3), Vector2(0.24, 0.5), Color(0.8, 0.78, 0.76), Color(0.62, 0.6, 0.62), 0.12, false)
			_many(BIRD, _bird(), [Vector3(-14, 5.0, -18), Vector3(16, 5.4, 16)], Vector2(1.6, 1.9), Vector2(0.3, 0.36), Color(0.78, 0.58, 0.28), Color(0.6, 0.45, 0.25))
		Maps.CATHEDRAL:
			_many(BIRD, _bird(), [Vector3(-16, 5.0, -14), Vector3(-16, 5.5, -14), Vector3(-16, 4.6, -14), Vector3(18, 5.0, 14), Vector3(18, 5.6, 14), Vector3(0, 5.4, -36)], Vector2(1.8, 2.4), Vector2(0.3, 0.4), Color(0.14, 0.12, 0.2), Color(0.22, 0.18, 0.3))
			_many(BUTTERFLY, _butterfly(), _near(22, 10.0), Vector2(0.35, 0.6), Vector2(0.1, 0.15), Color(1.0, 0.85, 0.5), Color(0.85, 0.75, 1.0), 2.4)
			_gusts(20, Color(0.82, 0.76, 0.95), 0.34)


## A storm drives more snow and sand over the floor.
func blow(storm: float) -> void:
	if gusts:
		gusts.set_shader_parameter("strength", calm * (1.0 + 0.9 * storm))


## A puff of steam, round and soft enough.
func _puff() -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 8
	ball.rings = 4
	return ball


## Places where flowers grow.
func _near(count: int, wide: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var fields: Array = arena.art["fields"]
	for i in count:
		var field: Vector3 = fields[i % fields.size()]
		out.append(Vector3(clampf(field.x + rng.randf_range(-wide, wide), -45, 45), 0, clampf(field.y + rng.randf_range(-wide, wide), -45, 45)))
	return out


func _many(mode: int, mesh: Mesh, places: Array[Vector3], speed: Vector2, size: Vector2, one: Color, other: Color, glow := 0.0, shadow := true) -> void:
	var paint := Models.shader("critter")
	paint.set_shader_parameter("mode", mode)
	paint.set_shader_parameter("one", one)
	paint.set_shader_parameter("other", other)
	paint.set_shader_parameter("glow", glow)
	_place(mesh, places, paint, speed, size, shadow)


func _place(mesh: Mesh, places: Array[Vector3], paint: Material, speed: Vector2, size: Vector2, shadow: bool) -> void:
	var mm := Models.crowd(self, mesh, places.size(), paint, shadow, true)
	mm.custom_aabb = AABB(Vector3(-90, -2, -90), Vector3(180, 24, 180))
	for i in places.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, places[i]))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(speed.x, speed.y), rng.randf_range(size.x, size.y), rng.randf()))
	mm.visible_instance_count = places.size()


func _gusts(count: int, tint: Color, strength: float) -> void:
	var paint := Models.shader("gust")
	paint.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
	paint.set_shader_parameter("tint", tint if arena.hour == 0 else tint * (arena.art["sun"] as Color).lerp(Color.WHITE, 0.35) * 0.9)
	paint.set_shader_parameter("strength", strength)
	gusts = paint
	calm = strength
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(13, 5)
	var places: Array[Vector3] = []
	for i in count:
		places.append(Vector3(rng.randf_range(-46, 46), rng.randf_range(0.1, 0.45), rng.randf_range(-48, 48)))
	_place(sheet, places, paint, Vector2(0.7, 1.4), Vector2(0.6, 1.0), false)


## Flat pieces: each is a list of (across, along) corners on one wing, with its colours; the other wing is its mirror image.
static func _wings(pieces: Array, body: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Array in pieces:
		var corners: Array = piece[0]
		for side: float in [-1.0, 1.0]:
			for i in range(1, corners.size() - 1):
				for k: int in [0, i, i + 1]:
					var c: Vector2 = corners[k]
					st.set_color(piece[1] if k == 0 or c.x < 0.4 else piece[2])
					st.set_uv(Vector2(c.x * side, 0))
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(c.x * side, 0, c.y))
	for part: Array in body:                 # along from, to, half width, colour
		for i in 4:
			var a := Vector2.from_angle(i * PI / 2.0) * float(part[2])
			var b := Vector2.from_angle((i + 1) * PI / 2.0) * float(part[2])
			for v: Vector3 in [Vector3(a.x, a.y, part[0]), Vector3(b.x, b.y, part[0]), Vector3(0, 0, part[1]), Vector3(b.x, b.y, part[0]), Vector3(a.x, a.y, part[0]), Vector3(0, 0, float(part[0]) - float(part[2]) * 1.5)]:
				st.set_color(part[3])
				st.set_uv(Vector2.ZERO)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	return st.commit()


static func _butterfly() -> ArrayMesh:
	return _wings([[[Vector2(0.02, 0.1), Vector2(0.55, 0.85), Vector2(1.0, 0.72), Vector2(0.88, 0.2), Vector2(0.45, -0.05)], Color(1, 1, 1), Color(0.55, 0.5, 0.5)],
			[[Vector2(0.02, 0.02), Vector2(0.55, 0.0), Vector2(0.78, -0.4), Vector2(0.5, -0.72), Vector2(0.18, -0.45)], Color(0.95, 0.9, 0.9), Color(0.6, 0.55, 0.55)]], [[0.35, -0.6, 0.07, Color(0.2, 0.15, 0.15)]])


static func _bird() -> ArrayMesh:
	return _wings([[[Vector2(0.06, 0.28), Vector2(0.55, 0.42), Vector2(1.25, 0.1), Vector2(1.6, -0.22), Vector2(1.0, -0.2), Vector2(0.5, -0.22), Vector2(0.06, -0.3)], Color(1, 1, 1), Color(0.7, 0.7, 0.72)]],
			[[0.32, -0.75, 0.13, Color(1, 1, 1)], [0.34, 0.72, 0.1, Color(0.95, 0.85, 0.7)], [-0.55, -1.0, 0.16, Color(0.85, 0.85, 0.85)]])


## A ball of dry twigs.
static func _weed() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i in 46:
		var pole := Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized()
		var side := pole.cross(Vector3(0.3, 1.0, 0.2)).normalized()
		var up := pole.cross(side)
		var r := dice.randf_range(0.2, 0.44)
		var from := dice.randf() * TAU
		var shade := dice.randf_range(0.55, 1.0)
		var was := Vector3.ZERO
		for k in 7:
			var a := from + k * 0.42
			var v := (side * cos(a) + up * sin(a)) * r + pole * 0.1 * sin(k * 1.3 + i)
			if k > 0:
				var out := v.normalized() * 0.018
				for q: Vector3 in [was - out, was + out, v + out, was - out, v + out, v - out]:
					st.set_color(Color(shade, shade * 0.94, shade * 0.85, 0))
					st.set_normal(v.normalized())
					st.add_vertex(q)
			was = v
	return st.commit()
