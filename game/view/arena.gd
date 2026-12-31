class_name Arena
extends Node3D
## Ground, light, rocks and wall of a map, what lies behind it, its great structure, and the lava.

## How each map looks. `floor` goes to the ground shader; `beyond` is the mix of its three models behind the wall,
## `strewn` how many of its three small things lie around and `grows` which of them need grown-over ground.
const NAMES: Array[String] = ["court", "desert", "vault", "keep"]
const ART: Array[Dictionary] = [
	{"slabs": "court_slabs", "over": "court_grass", "floor": {"cover": 0.5, "bumps": 0.5, "warm": Color(1.0, 0.97, 0.9), "cool": Color(0.9, 0.95, 1.0)},
		"sun": Color(1.0, 0.87, 0.66), "sun_energy": 1.35, "shade": Color(0.52, 0.6, 0.85), "shade_energy": 0.6, "haze": Color(0.42, 0.5, 0.5),
		"rocks": 3, "beyond": [0.42, 0.28], "strewn": [620, 150, 130], "grows": [true, true, false]},
	{"slabs": "desert_slabs", "over": "desert_sand", "floor": {"cover": 0.62, "bumps": 0.5, "slab_size": 9.5, "over_size": 11.0, "warm": Color(1.0, 0.97, 0.9), "cool": Color(1.0, 0.92, 0.88)},
		"sun": Color(1.0, 0.86, 0.65), "sun_energy": 1.3, "shade": Color(0.68, 0.6, 0.72), "shade_energy": 0.55, "haze": Color(0.72, 0.56, 0.4),
		"rocks": 4, "beyond": [0.5, 0.38], "strewn": [240, 160, 60], "grows": [true, false, true]},
	{"slabs": "vault_slabs", "over": "vault_snow", "floor": {"cover": 0.47, "bumps": 0.6, "over_size": 12.0, "warm": Color(1.0, 0.98, 0.95), "cool": Color(0.84, 0.92, 1.0)},
		"sun": Color(1.0, 0.95, 0.88), "sun_energy": 0.95, "shade": Color(0.5, 0.61, 0.88), "shade_energy": 0.62, "haze": Color(0.38, 0.5, 0.62),
		"rocks": 4, "beyond": [0.4, 0.25], "strewn": [260, 110, 110], "grows": [true, false, false]},
	{"slabs": "keep_slabs", "over": "keep_lava", "floor": {"cover": 0.36, "bumps": 0.6, "over_size": 7.0, "heat": 0.8, "heat_outside": 3.0, "warm": Color(1.0, 0.93, 0.88), "cool": Color(0.95, 0.9, 0.95)},
		"sun": Color(1.0, 0.76, 0.6), "sun_energy": 1.35, "shade": Color(0.62, 0.45, 0.52), "shade_energy": 0.75, "haze": Color(0.26, 0.1, 0.07),
		"rocks": 4, "beyond": [0.45, 0.35], "strewn": [170, 90, 60], "grows": [false, true, false]}]

var map := 0
var look: Dictionary
var patches: Image
var rings: Array[MeshInstance3D] = []       ## around the great structure's spots
var hearts: Array[StandardMaterial3D] = []  ## what glows on it while it is ready
var lamps: Array[OmniLight3D] = []
var arm: Node3D                             ## the trebuchet's beam
var lava: MeshInstance3D
var air := GPUParticles3D.new()


func _init(where := 0) -> void:
	map = where
	look = Maps.LIST[where]


func _ready() -> void:
	var art: Dictionary = ART[map]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = art["haze"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = art["shade"]
	env.ambient_light_energy = art["shade_energy"]
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.03
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 27.0
	env.fog_depth_end = 70.0
	env.fog_density = 0.55
	env.fog_light_color = art["haze"]
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 38, 0)
	sun.light_color = art["sun"]
	sun.light_energy = art["sun_energy"]
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.88
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	_patches()
	var gm := Models.shader("ground")
	gm.set_shader_parameter("slabs", load("res://assets/ground/%s.png" % art["slabs"]))
	gm.set_shader_parameter("over", load("res://assets/ground/%s.png" % art["over"]))
	gm.set_shader_parameter("patches", ImageTexture.create_from_image(patches))
	gm.set_shader_parameter("edge", RunSim.ARENA)
	for k: String in art["floor"]:
		gm.set_shader_parameter(k, art["floor"][k])
	Models.place(self, Models.flat(260.0), gm, Vector3.ZERO, false)
	_wall()
	_beyond()
	_air()


## Where the floor is grown over (red) and where it is light or dark (green), 140 m across.
func _patches() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 31 + map
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.017
	noise.fractal_octaves = 3
	var grown := noise.get_image(256, 256)
	noise.seed = 77 + map
	noise.frequency = 0.011
	noise.fractal_octaves = 2
	var light := noise.get_image(256, 256)
	grown.convert(Image.FORMAT_L8)
	light.convert(Image.FORMAT_L8)
	var a := grown.get_data()
	var b := light.get_data()
	var both := PackedByteArray()
	both.resize(256 * 256 * 2)
	for i in a.size():
		both[i * 2] = a[i]
		both[i * 2 + 1] = b[i]
	patches = Image.create_from_data(256, 256, false, Image.FORMAT_RG8, both)


## How far the ground at this place is grown over, 0..1, as the ground shader sees it.
func _growth(at: Vector2) -> float:
	var p := (at / 140.0 + Vector2(0.5, 0.5)) * 255.0
	return patches.get_pixel(clampi(int(p.x), 0, 255), clampi(int(p.y), 0, 255)).r + float(ART[map]["floor"]["cover"]) - 0.5


## Many copies of one sculpted model.
func _many(id: String, places: Array[Transform3D], material: Material, shadow := true) -> void:
	if places.is_empty():
		return
	var mm := Models.crowd(self, CharacterRig.model(id), places.size(), material, shadow)
	mm.custom_aabb = AABB(Vector3(-90, -2, -90), Vector3(180, 24, 180))
	for i in places.size():
		mm.set_instance_transform(i, places[i])
	mm.visible_instance_count = places.size()


func _wall() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + map
	var stone := Models.painted()
	var rails: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var posts: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var edge := RunSim.ARENA + 1.6
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		var inward := turn * Basis(Vector3.UP, PI)
		# The wall nearest to the camera is low, or it would hide whoever fights in front of it.
		var rail := inward * Basis.from_scale(Vector3(1, 0.55 if side == 0 else 1.0, 1))
		var post := inward * Basis.from_scale(Vector3(1, 0.6 if side == 0 else 1.0, 1))
		for i in range(-6, 6):
			var along := i * edge / 6.0
			posts[0 if (i + 6) % 3 == 0 or rng.randf() < 0.35 else 1].append(Transform3D(post, turn * Vector3(along, 0, edge)))
			rails[0 if rng.randf() < 0.55 else 1].append(Transform3D(rail, turn * Vector3(along + edge / 12.0, 0, edge)))
	for k in 2:
		_many("wall_%s_%d" % [NAMES[map], k], rails[k], stone)
		_many("post_%s_%d" % [NAMES[map], k], posts[k], stone)


## Trees, dunes, cliffs or spires on the other side of the wall.
func _beyond() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + map
	var sets: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var share: Array = ART[map]["beyond"]
	var edge := RunSim.ARENA + 1.6
	for row in 3:
		var far := edge + 5.0 + row * 6.0
		var count := int(far * 2.0 / 6.2)
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI / 2.0)
			for i in count:
				var along := (float(i) / count * 2.0 - 1.0) * far + rng.randf_range(-1.6, 1.6)
				var pick := rng.randf()
				var kind := 0 if pick < share[0] else 1 if pick < share[0] + share[1] else 2
				var size := rng.randf_range(0.8, 1.3) * (1.0 + 0.14 * row)
				var where := turn * Vector3(along, 0, far + rng.randf_range(-1.5, 1.5))
				sets[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), where))
	var paint := Models.painted()
	paint.set_shader_parameter("rim", 0.05)
	for k in 3:
		_many("far_%s_%d" % [NAMES[map], k], sets[k], paint)


## Grass, bones, ice and embers underfoot. Low, so nobody takes them for something in the way.
func _strew(sim: RunSim) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 140 + map
	var sets: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var wanted: Array = ART[map]["strewn"]
	var grows: Array = ART[map]["grows"]
	for kind in 3:
		for attempt in int(wanted[kind]) * 6:
			if sets[kind].size() >= int(wanted[kind]):
				break
			var at := Vector2(rng.randf_range(-49.5, 49.5), rng.randf_range(-49.5, 49.5))
			var dense := _growth(at)
			if grows[kind] and dense < rng.randf_range(0.5, 0.72) or not grows[kind] and dense > rng.randf_range(0.35, 0.7):
				continue
			var free := true
			for spot: Vector2 in sim.structure.spots() + Loot.FOUNTAINS:
				free = free and at.distance_to(spot) > 3.0
			for rock in sim.horde.terrain.rocks:
				free = free and at.distance_to(Vector2(rock.x, rock.y)) > rock.z * 1.02
			if free:
				var size := rng.randf_range(0.8, 1.45)
				sets[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, 0, at.y)))
	for k in 3:
		var plant := map == Maps.COURT and k < 2 or map == Maps.DESERT and k == 0
		var paint := Models.painted(0.0, 0.35 if plant else 0.0)
		paint.set_shader_parameter("rim", 0.0)
		_many("decor_%s_%d" % [NAMES[map], k], sets[k], paint, false)


## Dust, snow or embers drifting through the picture.
func _air() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 6, 16)
	pm.direction = [Vector3(1, 0, 0.2), Vector3(1, 0.05, 0.1), Vector3(0.2, -1, 0.1), Vector3(0.1, 1, 0)][map]
	pm.spread = 20.0
	pm.initial_velocity_min = [0.2, 2.5, 1.2, 0.8][map]
	pm.initial_velocity_max = [0.6, 5.0, 2.2, 2.0][map]
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.08
	pm.scale_max = [0.14, 0.18, 0.2, 0.16][map]
	pm.color = [Color(1, 1, 0.9, 0.12), Color(1, 0.8, 0.5, 0.2), Color(0.85, 0.95, 1, 0.55), Color(1, 0.45, 0.1, 0.8)][map]
	air.process_material = pm
	var mote := spark_quad()
	(mote.surface_get_material(0) as BaseMaterial3D).billboard_keep_scale = true
	air.draw_pass_1 = mote
	air.amount = [50, 130, 220, 130][map]
	air.lifetime = 5.0
	air.preprocess = 5.0
	air.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 30, 80))
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)


## Everything that depends on the run: rocks and the great structure.
func furnish(sim: RunSim) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var paint := Models.painted()
	var stone := Models.painted()
	var kinds: int = ART[map]["rocks"]
	var last := rng.randi() % kinds
	for rock in sim.horde.terrain.rocks:
		last = (last + 1 + rng.randi() % (kinds - 1)) % kinds
		var m := Models.place(self, CharacterRig.model("rock_%s_%d" % [NAMES[map], last]), stone, Vector3(rock.x, 0, rock.y))
		m.scale = Vector3(rock.z, 0.62 + rock.z * 0.45, rock.z)
		m.rotation.y = rng.randf() * TAU
	_strew(sim)
	for spot: Vector2 in sim.structure.spots():
		var at := Vector3(spot.x, 0, spot.y)
		var ring := Models.place(self, Models.flat(), Models.shader("warning"), at + Vector3(0, 0.07, 0), false)
		ring.scale = Vector3(Structure.RADIUS, 1, Structure.RADIUS)
		rings.append(ring)
		var lamp := OmniLight3D.new()
		lamp.light_color = [Color(0.4, 1.0, 0.75), Color(1.0, 0.7, 0.3), Color(0.45, 0.85, 1.0), Color.WHITE][map]
		lamp.omni_range = 12.0
		lamp.position = at + Vector3(0, 3.5, 0)
		add_child(lamp)
		lamps.append(lamp)
		var glow := StandardMaterial3D.new()
		glow.emission_enabled = true
		glow.albedo_color = lamp.light_color.darkened(0.5)
		glow.emission = lamp.light_color
		hearts.append(glow)
		match map:
			Maps.COURT:
				Models.place(self, Models.great_fountain(), paint, at)
				var water := CylinderMesh.new()
				water.top_radius = 1.5
				water.bottom_radius = 1.5
				water.height = 0.08
				Models.place(self, water, glow, at + Vector3(0, 0.75, 0), false)
			Maps.DESERT:
				Models.place(self, Models.trebuchet_base(), paint, at)
				arm = Node3D.new()
				arm.position = at + Vector3(0, 2.5, 0)
				add_child(arm)
				Models.place(arm, Models.trebuchet_arm(), paint)
			Maps.VAULT:
				Models.place(self, Models.rune_stone(), paint, at)
				var gem := PrismMesh.new()
				gem.size = Vector3(0.9, 1.9, 0.9)
				Models.place(self, gem, glow, at + Vector3(0, 3.2, 0), false)
	if map == Maps.KEEP:
		var mat := Models.shader("lava")
		lava = Models.place(self, Models.flat(2.0), mat, Vector3(0, 0.12, 0), false)
		lava.visible = false


func render(sim: RunSim, me: Vector3, time: float) -> void:
	air.position = me + Vector3(0, 5, 0)
	for i in rings.size():
		var open := true
		var share := 0.0
		if map == Maps.DESERT:
			open = sim.players.any(func(p: PlayerState) -> bool: return p.carrying != &"")
			share = clampf((sim.structure.firing_until - time) / Structure.FIRE_SECONDS, 0.0, 1.0)
		else:
			open = time >= sim.structure.ready_at[i]
			share = sim.structure.charge[i] / Structure.NEED[map]
		rings[i].set_instance_shader_parameter("tint", lamps[i].light_color if open else Color(0.25, 0.25, 0.28))
		rings[i].set_instance_shader_parameter("progress", share)
		var lit := open or share > 0.0
		lamps[i].light_energy = (2.0 + 0.4 * sin(time * 3.0)) if lit else 0.15
		hearts[i].emission_energy_multiplier = (1.3 + 0.4 * sin(time * 3.0)) if lit else 0.05
	if arm:
		var beat := fposmod(time, Structure.FIRE_EVERY) / Structure.FIRE_EVERY
		arm.rotation.x = lerpf(0.9, -0.9, smoothstep(0.0, 0.25, beat)) * (1.0 - smoothstep(0.3, 1.0, beat) * 0.0) if time < sim.structure.firing_until else 0.9
	if lava:
		lava.visible = sim.flood < INF
		if lava.visible:
			var wide := RunSim.ARENA + 6.0 - sim.flood
			lava.scale = Vector3(wide * 0.5, 1, RunSim.ARENA + 6.0)
			lava.position = Vector3(sim.flood + wide * 0.5, 0.12, 0)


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
