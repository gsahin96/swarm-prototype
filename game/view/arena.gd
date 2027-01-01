class_name Arena
extends Node3D
## Ground, light, rocks and wall of a map, what lies behind it, its great structure, and the lava.

## How each map looks. `floor` goes to the ground shader; `beyond` is the mix of its three models behind the wall,
## `strewn` how many of its six small things lie around and `grows` which of them need grown-over ground; `fields` are the
## places (x, z, radius) where the last three of them gather. `roads` are kept clear ([width, points...]), `veins` are grown over.
## `clouds` drift over the floor. What moves about there is in wildlife.gd.
const NAMES: Array[String] = ["court", "desert", "vault", "keep"]
const ART: Array[Dictionary] = [
	{"slabs": "court_slabs", "over": "court_grass", "floor": {"cover": 0.5, "bumps": 0.5, "warm": Color(1.0, 0.97, 0.9), "cool": Color(0.9, 0.95, 1.0)},
		"sun": Color(1.0, 0.87, 0.66), "sun_energy": 1.35, "shade": Color(0.52, 0.6, 0.85), "shade_energy": 0.6, "haze": Color(0.42, 0.5, 0.5),
		"rocks": 3, "beyond": [0.42, 0.28], "strewn": [620, 150, 130, 46, 110, 170], "grows": [true, true, false, true, true, true],
		"fields": [Vector3(-14, 34, 12), Vector3(-34, -12, 13), Vector3(34, 13, 14), Vector3(33, -13, 12), Vector3(14, 36, 10)], "clouds": 0.2,
		"roads": [[3.2, Vector2(0, -5), Vector2(-1, -16), Vector2(0, -28)], [3.2, Vector2(5, 0), Vector2(17, 1), Vector2(28, 0)], [3.2, Vector2(0, 5), Vector2(2, 16), Vector2(1, 28)], [3.2, Vector2(-5, 0), Vector2(-17, -1), Vector2(-28, 0)],
			[1.7, Vector2(-6, -5), Vector2(-15, -16), Vector2(-27, -25)], [1.7, Vector2(6, -5), Vector2(17, -13), Vector2(28, -23)], [1.7, Vector2(-6, 5), Vector2(-13, 17), Vector2(-24, 27)], [1.7, Vector2(6, 5), Vector2(16, 15), Vector2(26, 26)]],
		"plazas": [Vector3(0, 0, 9), Vector3(0, -34, 9), Vector3(-27, -25, 4), Vector3(28, -23, 4), Vector3(-24, 27, 4), Vector3(26, 26, 4)],
		"veins": [Vector3(35, 0, 8), Vector3(-37, -4, 9), Vector3(1, 35, 8), Vector3(14, -28, 8), Vector3(-15, 22, 8)]},
	{"slabs": "desert_slabs", "over": "desert_sand", "floor": {"cover": 0.62, "bumps": 0.5, "slab_size": 9.5, "over_size": 11.0, "warm": Color(1.0, 0.97, 0.9), "cool": Color(1.0, 0.92, 0.88)},
		"sun": Color(1.0, 0.86, 0.65), "sun_energy": 1.3, "shade": Color(0.68, 0.6, 0.72), "shade_energy": 0.55, "haze": Color(0.72, 0.56, 0.4),
		"rocks": 4, "beyond": [0.5, 0.38], "strewn": [240, 160, 60, 70, 60, 60], "grows": [true, false, true, true, false, true],
		"fields": [Vector3(36, 1, 12), Vector3(18, -35, 12), Vector3(0, 33, 12), Vector3(-18, 15, 12), Vector3(20, 14, 10)], "clouds": 0.1,
		"roads": [[3.4, Vector2(0, 6), Vector2(-5, 14), Vector2(3, 22), Vector2(0, 30)], [3.0, Vector2(5, 0), Vector2(14, -5), Vector2(22, 3), Vector2(29, 1)], [3.0, Vector2(-1, -6), Vector2(5, -15), Vector2(-2, -24), Vector2(1, -31)],
			[1.8, Vector2(-5, 2), Vector2(-14, -5), Vector2(-27, -25)]],
		"plazas": [Vector3(0, 0, 8), Vector3(0, 35, 8), Vector3(-27, -25, 5), Vector3(28, -23, 5), Vector3(-24, 27, 5), Vector3(26, 26, 5)],
		"veins": [Vector3(-37, 0, 13), Vector3(36, 1, 9), Vector3(14, 14, 7), Vector3(-14, -34, 9)]},
	{"slabs": "vault_slabs", "over": "vault_snow", "floor": {"cover": 0.47, "bumps": 0.6, "over_size": 12.0, "warm": Color(1.0, 0.98, 0.95), "cool": Color(0.84, 0.92, 1.0)},
		"sun": Color(1.0, 0.95, 0.88), "sun_energy": 0.95, "shade": Color(0.5, 0.61, 0.88), "shade_energy": 0.62, "haze": Color(0.38, 0.5, 0.62),
		"rocks": 4, "beyond": [0.4, 0.25], "strewn": [260, 110, 110, 120, 80, 34], "grows": [true, false, false, true, true, false],
		"fields": [Vector3(0, 34, 12), Vector3(-34, 14, 11), Vector3(35, -15, 11), Vector3(0, -32, 12), Vector3(-36, -34, 10)], "clouds": 0.0,
		"roads": [[3.6, Vector2(0, -9), Vector2(0, -30)], [3.6, Vector2(0, 8), Vector2(0, 28)], [2.6, Vector2(-9, 0), Vector2(-25, 3)], [2.6, Vector2(9, 0), Vector2(25, -3)], [2.2, Vector2(-25, 3), Vector2(-27, -25)], [2.2, Vector2(25, -3), Vector2(28, -23)], [2.2, Vector2(-25, 3), Vector2(-24, 27)], [2.2, Vector2(25, -3), Vector2(26, 26)]],
		"plazas": [Vector3(0, 34, 7), Vector3(-25, 3, 6), Vector3(25, -3, 6)],
		"veins": [Vector3(0, 0, 8), Vector3(-13, -15, 8), Vector3(14, 15, 8), Vector3(38, 8, 8), Vector3(-39, -10, 8), Vector3(0, -42, 9)]},
	{"slabs": "keep_slabs", "over": "keep_lava", "floor": {"cover": 0.36, "bumps": 0.6, "over_size": 7.0, "heat": 0.8, "heat_outside": 3.0, "warm": Color(1.0, 0.93, 0.88), "cool": Color(0.95, 0.9, 0.95)},
		"sun": Color(1.0, 0.76, 0.6), "sun_energy": 1.35, "shade": Color(0.62, 0.45, 0.52), "shade_energy": 0.75, "haze": Color(0.26, 0.1, 0.07),
		"rocks": 4, "beyond": [0.45, 0.35], "strewn": [170, 90, 60, 34, 60, 34], "grows": [false, true, false, false, true, false],
		"fields": [Vector3(-35, 0, 12), Vector3(35, 0, 12), Vector3(0, 33, 12), Vector3(-15, -33, 11), Vector3(20, 18, 10)], "clouds": 0.0,
		"roads": [[3.4, Vector2(0, -28), Vector2(0, 0), Vector2(0, 40)], [2.6, Vector2(-28, 0), Vector2(0, 0), Vector2(28, 0)]],
		"plazas": [Vector3(0, 0, 9), Vector3(0, -33, 8), Vector3(35, 0, 7), Vector3(-35, 0, 6)],
		"veins": [Vector3(-17, -14, 5), Vector3(-23, -20, 4), Vector3(17, 14, 5), Vector3(22, 20, 4), Vector3(-16, 18, 5), Vector3(18, -17, 5), Vector3(-11, -8, 3), Vector3(12, 9, 3), Vector3(36, 40, 8), Vector3(-38, -38, 8), Vector3(40, -38, 8), Vector3(-40, 38, 8)]}]

## Other hours of the day, so the same place is not always the same: what differs from ART, how the light falls, how much
## brighter fires burn. Which one it is comes from the run's seed, so a whole party sees the same sky.
const HOURS: Array[Array] = [
	[{}, {"sun": Color(1.0, 0.66, 0.4), "sun_energy": 1.5, "shade": Color(0.56, 0.5, 0.78), "shade_energy": 0.58, "haze": Color(0.55, 0.4, 0.36), "light": Vector3(-34, 62, 0), "fires": 1.3},
		{"sun": Color(0.6, 0.74, 1.0), "sun_energy": 0.85, "shade": Color(0.36, 0.46, 0.86), "shade_energy": 0.72, "haze": Color(0.13, 0.19, 0.32), "light": Vector3(-52, -30, 0), "fires": 2.2}],
	[{}, {"sun": Color(1.0, 0.72, 0.52), "sun_energy": 1.25, "shade": Color(0.6, 0.53, 0.8), "shade_energy": 0.62, "haze": Color(0.66, 0.44, 0.36), "light": Vector3(-32, 66, 0), "fires": 1.4},
		{"sun": Color(0.62, 0.74, 1.0), "sun_energy": 0.85, "shade": Color(0.44, 0.44, 0.8), "shade_energy": 0.72, "haze": Color(0.2, 0.2, 0.34), "light": Vector3(-50, -36, 0), "fires": 2.4}],
	[{}, {"sun": Color(0.62, 1.0, 0.84), "sun_energy": 0.8, "shade": Color(0.42, 0.54, 0.86), "shade_energy": 0.66, "haze": Color(0.2, 0.44, 0.46), "light": Vector3(-46, -28, 0), "fires": 1.4},
		{"sun": Color(0.82, 0.74, 1.0), "sun_energy": 0.78, "shade": Color(0.46, 0.46, 0.9), "shade_energy": 0.68, "haze": Color(0.3, 0.28, 0.5), "light": Vector3(-54, 20, 0), "fires": 1.5}],
	[{}, {"sun": Color(1.0, 0.72, 0.56), "sun_energy": 1.15, "shade": Color(0.54, 0.44, 0.66), "shade_energy": 0.74, "haze": Color(0.24, 0.1, 0.12), "light": Vector3(-36, 60, 0), "fires": 1.5},
		{"sun": Color(0.74, 0.7, 0.95), "sun_energy": 0.85, "shade": Color(0.46, 0.4, 0.66), "shade_energy": 0.78, "haze": Color(0.12, 0.07, 0.12), "light": Vector3(-50, -32, 0), "fires": 2.0}]]

const HOUR_NAMES: Array[Array] = [["Gündüz", "Gün batımı", "Ay ışığı"], ["Öğle sıcağı", "Gün batımı", "Çöl gecesi"], ["Donuk gün", "Kutup ışığı", "Mor gece"], ["Kızıl gün", "Kor akşamı", "Kül gecesi"]]

## The weather when the king comes: light, its strength, shade, haze; and how it clears up once he has fallen.
const STORM: Array[Array] = [
	[Color(0.86, 0.8, 0.96), 0.95, Color(0.47, 0.5, 0.82), Color(0.24, 0.25, 0.38)],
	[Color(1.0, 0.77, 0.56), 0.98, Color(0.6, 0.53, 0.68), Color(0.58, 0.4, 0.27)],
	[Color(0.8, 0.9, 1.0), 0.7, Color(0.42, 0.53, 0.88), Color(0.28, 0.38, 0.54)],
	[Color(0.95, 0.68, 0.68), 1.05, Color(0.5, 0.4, 0.6), Color(0.22, 0.06, 0.1)]]
## Fires and lanterns at the places of each map: where, how high, colour, reach. They flicker.
const FIRES: Array[Array] = [
	[[Vector3(0, 2.6, -39.2), Color(0.55, 0.9, 1.0), 6.0], [Vector3(-35, 1.4, -1.2), Color(0.25, 1.0, 0.6), 6.5], [Vector3(-29.8, 1.0, -2.0), Color(1.0, 0.65, 0.25), 3.5], [Vector3(-34.4, 1.0, 4.6), Color(1.0, 0.65, 0.25), 3.5]],
	[[Vector3(-4.0, 2.2, 32.2), Color(1.0, 0.7, 0.35), 5.5], [Vector3(3.6, 2.2, 32.0), Color(1.0, 0.7, 0.35), 5.5], [Vector3(0.2, 1.8, 41.0), Color(1.0, 0.6, 0.3), 5.0]],
	[[Vector3(0, 2.8, 34), Color(0.4, 0.8, 1.0), 8.0], [Vector3(0, 3.4, -39.6), Color(0.45, 0.85, 1.0), 7.0], [Vector3(0, 1.2, 0), Color(0.2, 0.6, 1.0), 8.0]],
	[[Vector3(-5.2, 2.5, -36.4), Color(1.0, 0.5, 0.15), 6.0], [Vector3(5.2, 2.5, -36.4), Color(1.0, 0.5, 0.15), 6.0], [Vector3(-5.2, 2.5, -30.4), Color(1.0, 0.5, 0.15), 6.0], [Vector3(5.2, 2.5, -30.4), Color(1.0, 0.5, 0.15), 6.0],
		[Vector3(35, 1.4, -1.4), Color(1.0, 0.42, 0.1), 8.0], [Vector3(-8.6, 2.2, 36.2), Color(1.0, 0.5, 0.15), 6.0], [Vector3(8.6, 2.2, 36.2), Color(1.0, 0.5, 0.15), 6.0]]]
const DAWN: Array = [Color(1.0, 0.85, 0.6), 1.55, Color(0.7, 0.66, 0.78)]

static var forced_hour := -1                ## for pictures: hour=0-2

var map := 0
var look: Dictionary
var art: Dictionary                         ## ART of this map at this hour
var hour := 0
var env := Environment.new()
var sun := DirectionalLight3D.new()
var life: Wildlife
var fires: Array[OmniLight3D] = []
var strewn: Array[MultiMesh] = []           ## grass, bones, flowers: what lies about
var pool: ShaderMaterial                    ## light on the water of the oasis, on the ice of the pond
var storm := 0.0                            ## 0 a quiet day, 1 the king is here
var dawn := 0.0                             ## 1 he has fallen
var patches: Image
var chart: ImageTexture                     ## the floor from above, for the little map
var rings: Array[MeshInstance3D] = []       ## around the great structure's spots
var hearts: Array[StandardMaterial3D] = []  ## what glows on it while it is ready
var lamps: Array[OmniLight3D] = []
var arm: Node3D                             ## the trebuchet's beam
var lava: MeshInstance3D
var air := GPUParticles3D.new()


func _init(where := 0, which := 0) -> void:
	map = where
	look = Maps.LIST[where]
	hour = which % HOURS[where].size()
	art = ART[where].merged(HOURS[where][hour], true)


## The hour of this run: the same on every computer of the party.
static func hour_of(sim: RunSim) -> int:
	return forced_hour if forced_hour >= 0 else posmod(hash(sim.spawn_rng.seed), 3)


func _ready() -> void:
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
	sun.rotation_degrees = art.get("light", Vector3(-50, 38, 0))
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
	gm.set_shader_parameter("clouds", art["clouds"])
	for k: String in art["floor"]:
		gm.set_shader_parameter(k, art["floor"][k])
	Models.place(self, Models.flat(260.0), gm, Vector3.ZERO, false)
	_wall()
	_beyond()
	_air()
	life = Wildlife.new(self)
	add_child(life)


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
	# What somebody laid out here before it was left alone: `_lay` pulls the growth down on roads and places and up in the veins.
	var clear := 0.24 - (float(art["floor"]["cover"]) - 0.5)
	for road: Array in art["roads"]:
		for i in range(1, road.size() - 1):
			_lay(both, road[i], road[i + 1], road[0], clear, 0.8)
	for vein: Vector3 in art["veins"]:
		_lay(both, Vector2(vein.x, vein.y), Vector2(vein.x, vein.y), vein.z * 0.72, 0.86 - (float(art["floor"]["cover"]) - 0.5), 0.75)
	for place: Vector3 in art["plazas"]:
		_lay(both, Vector2(place.x, place.y), Vector2(place.x, place.y), place.z * 0.8, clear, 0.8)
	patches = Image.create_from_data(256, 256, false, Image.FORMAT_RG8, both)
	var wide := int(RunSim.ARENA * 2.0 / 140.0 * 256.0)
	var skip := (256 - wide) / 2
	var paper := Image.create_empty(wide, wide, false, Image.FORMAT_RGB8)
	var bare: Color = (look["low"] as Color).lightened(0.1)
	var grown_over: Color = (look["growth"] as Color).lerp(look["low"], 0.35)
	var cover := float(art["floor"]["cover"]) - 0.5
	for z in wide:
		for x in wide:
			paper.set_pixel(x, z, bare.lerp(grown_over, smoothstep(0.42, 0.62, both[((z + skip) * 256 + x + skip) * 2] / 255.0 + cover)))
	chart = ImageTexture.create_from_image(paper)


## Pulls the growth within `wide` metres of a line towards `goal`, softer at the edge, and leaves some of what was there.
func _lay(both: PackedByteArray, from: Vector2, to: Vector2, wide: float, goal: float, force: float) -> void:
	var reach := wide * 1.75
	var low := ((from.min(to) - Vector2(reach, reach)) / 140.0 + Vector2(0.5, 0.5)) * 255.0
	var high := ((from.max(to) + Vector2(reach, reach)) / 140.0 + Vector2(0.5, 0.5)) * 255.0
	for z in range(maxi(int(low.y), 0), mini(int(high.y) + 1, 255) + 1):
		for x in range(maxi(int(low.x), 0), mini(int(high.x) + 1, 255) + 1):
			var at := (Vector2(x, z) / 255.0 - Vector2(0.5, 0.5)) * 140.0
			var far := at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to)) if from != to else at.distance_to(from)
			var i := (z * 256 + x) * 2
			var share := smoothstep(reach, wide * 0.6, far + (both[i] / 255.0 - 0.5) * wide * 1.4) * force
			both[i] = clampi(int(lerpf(both[i], goal * 255.0, share)), 0, 255)


## How far the ground at this place is grown over, 0..1, as the ground shader sees it.
func growth(at: Vector2) -> float:
	var p := (at / 140.0 + Vector2(0.5, 0.5)) * 255.0
	return patches.get_pixel(clampi(int(p.x), 0, 255), clampi(int(p.y), 0, 255)).r + float(ART[map]["floor"]["cover"]) - 0.5


## Many copies of one sculpted model.
func _many(id: String, places: Array[Transform3D], material: Material, shadow := true) -> MultiMesh:
	if places.is_empty():
		return null
	var mm := Models.crowd(self, CharacterRig.model(id), places.size(), material, shadow)
	mm.custom_aabb = AABB(Vector3(-90, -2, -90), Vector3(180, 24, 180))
	for i in places.size():
		mm.set_instance_transform(i, places[i])
	mm.visible_instance_count = places.size()
	return mm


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
	# Something large to steer by on three sides; to the south it would stand in front of the camera.
	var bigs: Array[Vector3] = []            # x, z, turned by
	for side: int in [1, 2, 3]:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		for k in 2:
			var at := turn * Vector3((-21.0 if k == 0 else 22.0) + rng.randf_range(-4, 4), 0, edge + 8.5)
			bigs.append(at)
			var big := Models.place(self, CharacterRig.model("big_%s_%d" % [NAMES[map], (k + side) % 2]), Models.painted(), at)
			big.rotation.y = side * PI / 2.0 + PI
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
				var turned := rng.randf() * TAU
				if bigs.all(func(big: Vector3) -> bool: return Vector2(big.x - where.x, big.z - where.z).length() > 9.5):
					sets[kind].append(Transform3D(Basis(Vector3.UP, turned).scaled(Vector3.ONE * size), where))
	var paint := Models.painted()
	paint.set_shader_parameter("rim", 0.05)
	for k in 3:
		_many("far_%s_%d" % [NAMES[map], k], sets[k], paint)


## Grass, bones, ice and embers underfoot. Low, so nobody takes them for something in the way.
func _strew(sim: RunSim) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 140 + map
	var sets: Array = []
	var fields: Array = ART[map]["fields"]
	var wanted: Array = ART[map]["strewn"]
	var grows: Array = ART[map]["grows"]
	for kind in wanted.size():
		sets.append([] as Array[Transform3D])
		for attempt in int(wanted[kind]) * 6:
			if sets[kind].size() >= int(wanted[kind]):
				break
			var at := Vector2(rng.randf_range(-49.5, 49.5), rng.randf_range(-49.5, 49.5))
			if kind >= 3 and rng.randf() < 0.8:
				var field: Vector3 = fields[(attempt + kind) % fields.size()]
				at = Vector2(field.x, field.y) + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * field.z
				if maxf(absf(at.x), absf(at.y)) > 49.0:
					continue
			var dense := growth(at)
			if grows[kind] and dense < rng.randf_range(0.5, 0.72) or not grows[kind] and dense > rng.randf_range(0.35, 0.7):
				continue
			var free := true
			for spot: Vector2 in sim.structure.spots() + Loot.FOUNTAINS:
				free = free and at.distance_to(spot) > 3.0
			for rock in sim.horde.terrain.rocks:
				free = free and at.distance_to(Vector2(rock.x, rock.y)) > rock.z * 1.02
			for site: Dictionary in Maps.SITES[map]:
				free = free and at.distance_to(site["at"]) > 4.2
			if free:
				var size := rng.randf_range(0.8, 1.45)
				sets[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, 0, at.y)))
	for k in sets.size():
		var plant := map == Maps.COURT and k != 2 or map != Maps.KEEP and k == 0 and map != Maps.VAULT
		var paint := Models.painted(0.0, 0.35 if plant else 0.0)
		paint.set_shader_parameter("rim", 0.0)
		var made := _many("decor_%s_%d" % [NAMES[map], k], sets[k], paint, false)
		if made:
			strewn.append(made)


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
	air.amount = [125, 325, 550, 325][map]       # all of them only in a storm
	air.amount_ratio = 0.4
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
	for rock: Vector3 in sim.horde.terrain.rocks.slice(0, sim.horde.terrain.loose):
		last = (last + 1 + rng.randi() % (kinds - 1)) % kinds
		var m := Models.place(self, CharacterRig.model("rock_%s_%d" % [NAMES[map], last]), stone, Vector3(rock.x, 0, rock.y))
		m.scale = Vector3(rock.z, 0.62 + rock.z * 0.45, rock.z)
		m.rotation.y = rng.randf() * TAU
	for site: Dictionary in Maps.SITES[map]:
		Models.place(self, CharacterRig.model(site["model"]), stone, Vector3(site["at"].x, 0, site["at"].y))
	for fire: Array in FIRES[map]:
		var glow := OmniLight3D.new()
		glow.position = fire[0]
		glow.light_color = fire[1]
		glow.omni_range = fire[2]
		add_child(glow)
		fires.append(glow)
	if map == Maps.DESERT or map == Maps.VAULT:
		pool = Models.shader("pool")
		pool.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
		pool.set_shader_parameter("frozen", 1.0 if map == Maps.VAULT else 0.0)
		var over := Models.place(self, Models.flat(), pool, Vector3(36, 0.1, 1) if map == Maps.DESERT else Vector3(0, 0.075, 0), false)
		over.scale = Vector3(5.8, 1, 4.55) if map == Maps.DESERT else Vector3(7.4, 1, 5.3)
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
				var top := Models.place(self, Models.flat(), Models.basin(Color(0.02, 0.36, 0.5), Color(0.65, 1.0, 1.0)), at + Vector3(0, 0.8, 0), false)
				top.scale = Vector3(1.5, 1, 1.5)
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
	Quality.arena(self)
	if map == Maps.KEEP:
		var mat := Models.shader("lava")
		lava = Models.place(self, Models.flat(2.0), mat, Vector3(0, 0.12, 0), false)
		lava.visible = false


## Eases towards the weather that fits what happens. Called every frame.
func _weather(sim: RunSim, dt: float) -> void:
	var bad := 1.0 if (sim.boss != null or sim.boss_arrives < INF) and sim.victory_at == INF else 0.0
	var good := 1.0 if sim.victory_at < INF else 0.0
	if storm == bad and dawn == good:
		return
	storm = move_toward(storm, bad, dt / (4.0 if bad > 0.0 else 2.0))
	dawn = move_toward(dawn, good, dt / 2.5)
	var k := smoothstep(0.0, 1.0, storm)
	sun.light_color = (art["sun"] as Color).lerp(STORM[map][0], k).lerp(DAWN[0], dawn)
	sun.light_energy = lerpf(lerpf(art["sun_energy"], STORM[map][1], k), DAWN[1], dawn)
	env.ambient_light_color = (art["shade"] as Color).lerp(STORM[map][2], k).lerp(DAWN[2], dawn * 0.6)
	env.background_color = (art["haze"] as Color).lerp(STORM[map][3], k)
	env.fog_light_color = env.background_color
	env.fog_depth_begin = lerpf(27.0, 23.0, k)
	air.speed_scale = 1.0 + 1.5 * k
	air.amount_ratio = lerpf(0.4, 1.0, k)
	life.blow(k)


func render(sim: RunSim, me: Vector3, time: float, dt := 0.0) -> void:
	_weather(sim, dt)
	air.position = me + Vector3(0, 5, 0)
	if pool and map == Maps.DESERT:
		var feet: Array[Vector4] = []
		for i in 5:
			var p: PlayerState = sim.players[i] if i < sim.players.size() else null
			feet.append(Vector4(p.pos.x, p.pos.y, 1.0 if p.moving else 0.0, 1.0) if p and p.alive else Vector4.ZERO)
		pool.set_shader_parameter("feet", feet)
	for i in fires.size():
		fires[i].light_energy = (1.7 + 0.35 * sin(time * 9.0 + i * 2.1) + 0.2 * sin(time * 23.0 + i)) * (1.0 + 0.6 * storm) * float(art.get("fires", 1.0))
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
