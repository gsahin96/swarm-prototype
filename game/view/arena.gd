class_name Arena
extends Node3D
## Ground, light, rocks and the edge of a map, what lies behind it and its great structure. Or the place where its king is
## fought (`throne`): the same land, smaller, with nothing on it. How each of them looks is written in Scenery.

const NAMES := Scenery.NAMES

static var forced_hour := -1                ## for pictures: hour=0-2

var map := 0
var look: Dictionary
var art: Dictionary                         ## ART of this map at this hour
var hour := 0
var throne := false
var outline: Outline
var plan: Dictionary                        ## how the ground ends here, Scenery.EDGE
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
var wheels: Array[Node3D] = []              ## what turns or swings at the great structures of the newer maps
var columns: Array[MeshInstance3D] = []     ## wind and fairy light standing over them
var ray: MeshInstance3D                     ## the light of the harbour, going round
var _swing := 0.0                           ## of the bell
var braziers: Array[OmniLight3D] = []
var air := GPUParticles3D.new()


func _init(where := 0, which := 0, at_throne := false) -> void:
	map = where
	throne = at_throne
	look = Maps.LIST[where]
	hour = which % Scenery.HOURS[where].size()
	art = Scenery.ART[where].merged(Scenery.HOURS[where][hour], true)
	if throne:
		art = art.merged({"roads": [], "plazas": [Vector3(0, 0, 13)], "veins": [Vector3(17, 9, 6), Vector3(-16, 12, 6), Vector3(-13, -17, 6), Vector3(15, -15, 5)],
			"fields": [Vector3(0, 19, 9), Vector3(18, 2, 8), Vector3(-18, 4, 8), Vector3(0, -19, 8)], "strewn": (art["strewn"] as Array).map(func(n: int) -> int: return n / 5)}, true)
		storm = 1.0
	plan = Scenery.edge(where, throne)
	outline = Outline.new(Terrain.new(where, [], throne), plan["brim"])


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
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.03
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
	gm.set_shader_parameter("shape", outline.shape)
	gm.set_shader_parameter("brim", plan["brim"])
	gm.set_shader_parameter("cut", 1.0 if plan.has("drop") else 0.0)
	gm.set_shader_parameter("clouds", art["clouds"])
	for k: String in art["floor"]:
		gm.set_shader_parameter(k, art["floor"][k])
	Models.place(self, Models.flat(260.0), gm, Vector3.ZERO, false)
	if plan.has("drop"):
		_below()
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
	var paper := Image.create_empty(wide, wide, false, Image.FORMAT_RGBA8)
	var void_ := Color(plan.get("abyss", (look["growth"] as Color).darkened(0.45)), 0.55)
	var bare: Color = (look["low"] as Color).lightened(0.1)
	var grown_over: Color = (look["growth"] as Color).lerp(look["low"], 0.35)
	var cover := float(art["floor"]["cover"]) - 0.5
	for z in wide:
		for x in wide:
			var far := outline.out((Vector2(x + skip, z + skip) / 255.0 - Vector2(0.5, 0.5)) * 140.0)
			var floor_ := bare.lerp(grown_over, smoothstep(0.42, 0.62, both[((z + skip) * 256 + x + skip) * 2] / 255.0 + cover))
			paper.set_pixel(x, z, floor_.lightened(0.3 * smoothstep(-1.6, -0.6, far)) if far < 0.0 else void_)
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
	return patches.get_pixel(clampi(int(p.x), 0, 255), clampi(int(p.y), 0, 255)).r + float(art["floor"]["cover"]) - 0.5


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


## Where the ground is cut off: the cliff under it, and what lies at the bottom.
func _below() -> void:
	var rock := Models.shader("cliff")
	rock.set_shader_parameter("slabs", load("res://assets/ground/%s.png" % art["slabs"]))
	rock.set_shader_parameter("abyss", plan["abyss"])
	rock.set_shader_parameter("gleam", plan["gleam"])
	rock.set_shader_parameter("kind", plan["deep"])
	rock.set_shader_parameter("low", float(plan["deep_y"]))
	rock.set_shader_parameter("tone", Color.WHITE.lerp(look["stone"], 0.55))
	var face := outline.cliff(plan["drop"], plan["taper"], plan["ragged"])
	if face:
		Models.place(self, face, rock, Vector3.ZERO, false)
	var deep := Models.shader("deep")
	deep.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
	deep.set_shader_parameter("over", load("res://assets/ground/keep_lava.png"))
	deep.set_shader_parameter("shape", outline.shape)
	deep.set_shader_parameter("kind", plan["deep"])
	deep.set_shader_parameter("abyss", plan["abyss"])
	deep.set_shader_parameter("gleam", plan["gleam"])
	deep.set_shader_parameter("light", art["sun"])
	Models.place(self, Models.flat(260.0), deep, Vector3(0, plan["deep_y"], 0), false)


func _wall() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + map
	var stone := Models.painted()
	var rails: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var posts: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var on_rim := -0.5 if plan.has("drop") else 0.0
	for piece: Array in outline.chords():
		var from: Vector2 = piece[0]
		var to: Vector2 = piece[1]
		var out: Vector2 = piece[2]
		var long := from.distance_to(to)
		# A wall between the camera and the ground is low, or it would hide whoever fights behind it.
		var near := out.y > 0.3
		var turned := Basis(Vector3(-out.y, 0, out.x), Vector3.UP, Vector3(-out.x, 0, -out.y))
		var walled := rng.randf() < float(plan["wall"])
		if walled and long > 2.6:
			var middle := (from + to) * 0.5 + out * on_rim
			rails[0 if rng.randf() < 0.55 else 1].append(Transform3D(turned * Basis.from_scale(Vector3((long + 0.35) / 8.6, 0.55 if near else 1.0, 1.0)), Vector3(middle.x, 0, middle.y)))
		if walled or rng.randf() < 0.25:
			var at := from + out * on_rim
			posts[0 if rng.randf() < 0.45 else 1].append(Transform3D(turned * Basis.from_scale(Vector3(1, 0.6 if near else 1.0, 1) * (1.25 if throne else 1.0)), Vector3(at.x, 0, at.y)))
	for k in 2:
		_many("wall_%s_%d" % [NAMES[map], k], rails[k], stone)
		_many("post_%s_%d" % [NAMES[map], k], posts[k], stone)


## Trees, dunes, cliffs or spires on the other side of the edge, and a few large things to steer by.
func _beyond() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + map
	var sets: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var share: Array = art["beyond"]
	var near: float = plan.get("near", 5.0)
	var bigs: Array[Vector2] = []
	var ways := [Vector2(-1, -0.1), Vector2(-0.8, -0.75), Vector2(-0.35, -1), Vector2(0.4, -1), Vector2(0.85, -0.7), Vector2(1, 0.05)]   # none to the south, before the camera
	for i in ways.size():
		var way: Vector2 = ways[i].normalized()
		var at := way * 24.0
		while outline.out(at) < 9.5 or outline.out(at + way * 8.0) < 9.5:
			at += way
		bigs.append(at)
		var big := Models.place(self, CharacterRig.model("big_%s_%d" % [NAMES[map], i % 2]), Models.painted(), Vector3(at.x, _sunk(rng, 1.0), at.y))
		big.rotation.y = atan2(-at.x, -at.y)
	for iz in range(-13, 14):
		for ix in range(-13, 14):
			var at := Vector2(ix, iz) * 6.0 + Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-2.2, 2.2))
			var far := outline.out(at)
			var pick := rng.randf()
			var size := rng.randf_range(0.8, 1.3) * (1.0 + 0.02 * far)
			var turned := rng.randf() * TAU
			var high := _sunk(rng, 0.0)
			if far < near or far > 27.0 or bigs.any(func(big: Vector2) -> bool: return big.distance_to(at) < 9.5):
				continue
			var kind := 0 if pick < share[0] else 1 if pick < share[0] + share[1] else 2
			sets[kind].append(Transform3D(Basis(Vector3.UP, turned).scaled(Vector3.ONE * size), Vector3(at.x, high, at.y)))
	var paint := Models.painted()
	paint.set_shader_parameter("rim", 0.05)
	for k in 3:
		_many("far_%s_%d" % [NAMES[map], k], sets[k], paint)


## How high the things beyond the edge stand: on the ground, in the water or the lava, or anywhere in the sky.
func _sunk(rng: RandomNumberGenerator, big: float) -> float:
	if not plan.has("drop"):
		return 0.0
	match int(plan["deep"]):
		Scenery.SKY: return rng.randf_range(-9.0, -3.0) - big * 2.0
		Scenery.SEA: return float(plan["deep_y"]) - 0.1
		Scenery.LAVA: return float(plan["deep_y"]) - 0.3
	return rng.randf_range(-12.0, -7.0) if big == 0.0 else -9.0


## Grass, bones, ice and embers underfoot. Low, so nobody takes them for something in the way.
func _strew(sim: RunSim) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 140 + map
	var sets: Array = []
	var fields: Array = art["fields"]
	var wanted: Array = art["strewn"]
	var grows: Array = art["grows"]
	for kind in wanted.size():
		sets.append([] as Array[Transform3D])
		for attempt in int(wanted[kind]) * 6:
			if sets[kind].size() >= int(wanted[kind]):
				break
			var at := Vector2(rng.randf_range(-49.5, 49.5), rng.randf_range(-49.5, 49.5))
			if kind >= 3 and rng.randf() < 0.8:
				var field: Vector3 = fields[(attempt + kind) % fields.size()]
				at = Vector2(field.x, field.y) + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * field.z
			if outline.out(at) > -0.7 or throne and at.length() < 10.0:
				continue
			var dense := growth(at)
			if grows[kind] and dense < rng.randf_range(0.5, 0.72) or not grows[kind] and dense > rng.randf_range(0.35, 0.7):
				continue
			var free := true
			for spot: Vector2 in sim.structure.spots() + sim.loot.wells:
				free = free and at.distance_to(spot) > 3.0
			for rock in sim.horde.terrain.rocks:
				free = free and at.distance_to(Vector2(rock.x, rock.y)) > rock.z * 1.02
			if not throne:
				for site: Dictionary in Maps.SITES[map]:
					free = free and at.distance_to(site["at"]) > 4.2
			if free:
				var size := rng.randf_range(0.8, 1.45)
				sets[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, 0, at.y)))
	for k in sets.size():
		var plant: bool = map in [Maps.COURT, Maps.ISLES, Maps.WOOD] and k != 2 or map in [Maps.DESERT, Maps.HARBOUR, Maps.CATHEDRAL] and k == 0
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
	var drift: Array = art["air"]
	pm.direction = drift[0]
	pm.spread = 20.0
	pm.initial_velocity_min = drift[1]
	pm.initial_velocity_max = drift[2]
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.08
	pm.scale_max = drift[3]
	pm.color = drift[4]
	air.process_material = pm
	var mote := spark_quad()
	(mote.surface_get_material(0) as BaseMaterial3D).billboard_keep_scale = true
	air.draw_pass_1 = mote
	air.amount = drift[5]       # all of them only in a storm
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
	if throne:
		_throne()
		_strew(sim)
		Quality.arena(self)
		return
	var kinds: int = art["rocks"]
	var last := rng.randi() % kinds
	for rock: Vector3 in sim.horde.terrain.rocks.slice(0, sim.horde.terrain.loose):
		last = (last + 1 + rng.randi() % (kinds - 1)) % kinds
		var m := Models.place(self, CharacterRig.model("rock_%s_%d" % [NAMES[map], last]), stone, Vector3(rock.x, 0, rock.y))
		m.scale = Vector3(rock.z, 0.62 + rock.z * 0.45, rock.z)
		m.rotation.y = rng.randf() * TAU
	for site: Dictionary in Maps.SITES[map]:
		Models.place(self, CharacterRig.model(site["model"]), stone, Vector3(site["at"].x, 0, site["at"].y))
	for fire: Array in Scenery.FIRES[map]:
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
		lamp.light_color = art["lamp"]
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
			Maps.ISLES, Maps.WOOD, Maps.GEARS, Maps.CATHEDRAL:
				var built := Models.place(self, CharacterRig.model(["wind_gate", "", "fairy_ring", "clock_crank", "great_bell"][map - Maps.ISLES]), paint, at)
				if map == Maps.CATHEDRAL:
					built = Models.place(self, CharacterRig.model("great_bell_bell"), paint, at + Vector3(0, 3.95, 0))
				wheels.append(built)
				if map == Maps.ISLES or map == Maps.WOOD:
					var wide := 1.7 if map == Maps.ISLES else 2.5
					var tube := CylinderMesh.new()
					tube.top_radius = wide * 1.25
					tube.bottom_radius = wide
					tube.height = 4.2
					tube.radial_segments = 24
					tube.cap_top = false
					tube.cap_bottom = false
					var column := Models.place(self, tube, Models.shader("pillar"), at + Vector3(0, 2.1, 0), false)
					column.set_instance_shader_parameter("tint", Color(0.5, 0.85, 1.0) if map == Maps.ISLES else Color(0.7, 0.55, 1.0))
					columns.append(column)
	if map == Maps.GEARS:                    # the face of the clock, and its hand, which sleeps in the floor
		_dial()
		var hand := Models.place(self, CharacterRig.model("clock_hand"), paint)
		wheels.append(hand)
	if map == Maps.HARBOUR:
		ray = Models.place(self, Models.flat(), Models.shader("lightray"), Vector3.ZERO, false)
		ray.visible = false
	Quality.arena(self)


## Twelve hours let into the floor around the middle.
func _dial() -> void:
	Models.place(self, CharacterRig.model("throne_gears"), Models.painted(), Vector3.ZERO, false)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.6, 0.05, 2.0)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.5, 0.38, 0.22)           # dull, so nobody takes it for a warning
	brass.roughness = 0.6
	var hours := Models.crowd(self, bar, 12, brass, false)
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		var big := i % 3 == 0
		hours.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * 0.5 - way.angle()).scaled_local(Vector3(1.7 if big else 1.0, 1, 1.8 if big else 1.0)), Vector3(way.x * 24.0, 0.01, way.y * 24.0)))
	hours.visible_instance_count = 12


## The place of the king: his sign in the middle of the floor, and fires around the edge.
func _throne() -> void:
	Models.place(self, CharacterRig.model("throne_%s" % NAMES[map]), Models.painted(), Vector3.ZERO, false)
	var bowl := CharacterRig.model("brazier")
	var paint := Models.painted()
	for i in 6:
		var way := Vector2.from_angle(TAU * (i + 0.5) / 6.0 + PI / 2.0)
		var at := outline.terrain.keep(way * 27.0, 0.15)
		Models.place(self, bowl, paint, Vector3(at.x, 0, at.y))
		var glow := OmniLight3D.new()
		glow.position = Vector3(at.x, 1.8, at.y)
		glow.light_color = look["glow"]
		glow.omni_range = 8.5
		add_child(glow)
		fires.append(glow)


## Eases towards the weather that fits what happens. Called every frame.
func _weather(sim: RunSim, dt: float) -> void:
	var bad := 1.0 if (sim.boss != null or sim.boss_arrives < INF) and sim.victory_at == INF else 0.0
	var good := 1.0 if sim.victory_at < INF else 0.0
	if storm == bad and dawn == good:
		return
	storm = move_toward(storm, bad, dt / (4.0 if bad > 0.0 else 2.0))
	dawn = move_toward(dawn, good, dt / 2.5)
	var k := smoothstep(0.0, 1.0, storm)
	sun.light_color = (art["sun"] as Color).lerp(Scenery.STORM[map][0], k).lerp(Scenery.DAWN[0], dawn)
	sun.light_energy = lerpf(lerpf(art["sun_energy"], Scenery.STORM[map][1], k), Scenery.DAWN[1], dawn)
	env.ambient_light_color = (art["shade"] as Color).lerp(Scenery.STORM[map][2], k).lerp(Scenery.DAWN[2], dawn * 0.6)
	env.background_color = (art["haze"] as Color).lerp(Scenery.STORM[map][3], k)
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
			_stir(sim, i, open, share, dt)
		rings[i].set_instance_shader_parameter("tint", lamps[i].light_color if open else Color(0.25, 0.25, 0.28))
		rings[i].set_instance_shader_parameter("progress", share)
		var lit := open or share > 0.0
		lamps[i].light_energy = (2.0 + 0.4 * sin(time * 3.0)) if lit else 0.15
		hearts[i].emission_energy_multiplier = (1.3 + 0.4 * sin(time * 3.0)) if lit else 0.05
	if ray or map == Maps.GEARS and not wheels.is_empty():
		_sweep(sim, dt)
	if arm:
		var beat := fposmod(time, Structure.FIRE_EVERY) / Structure.FIRE_EVERY
		arm.rotation.x = lerpf(0.9, -0.9, smoothstep(0.0, 0.25, beat)) * (1.0 - smoothstep(0.3, 1.0, beat) * 0.0) if time < sim.structure.firing_until else 0.9



## What moves at a great structure: faster while somebody stands there, and it rests while it has to.
func _stir(sim: RunSim, i: int, open: bool, share: float, dt: float) -> void:
	match map:
		Maps.ISLES, Maps.WOOD:
			wheels[i].rotation.y += dt * ((0.35 + 5.0 * share) if open else 0.0) * (1.0 if map == Maps.ISLES else 0.25)
			var wanted := (0.22 + 0.6 * share) if open else 0.0
			if map == Maps.WOOD and sim.time < sim.structure.ready_at[i] - Structure.REST[map] + Structure.DANCE_SECONDS:
				wanted = 0.9
			columns[i].set_meta("s", lerpf(columns[i].get_meta("s", 0.0), wanted, 1.0 - exp(-5.0 * dt)))
			columns[i].set_instance_shader_parameter("strength", columns[i].get_meta("s"))
			columns[i].visible = columns[i].get_meta("s") > 0.01
		Maps.GEARS:
			wheels[i].rotation.y += dt * (3.0 * share + (2.2 if sim.structure.sweeping(sim.time) else 0.0))
		Maps.CATHEDRAL:
			var ringing := sim.structure.strokes > 0 or sim.time < sim.structure.next_stroke
			_swing = move_toward(_swing, 0.62 if ringing else 0.1 * share, dt * (1.2 if ringing else 0.25))
			wheels[i].rotation.x = _swing * sin((sim.structure.next_stroke - sim.time) / 1.1 * PI)


## The hand of the clock rises out of the floor to go round; the light of the harbour burns as long as it turns.
func _sweep(sim: RunSim, dt: float) -> void:
	var on := sim.structure.sweeping(sim.time)
	var ahead := sim.structure.sweep + ((Structure.LIGHT_SPIN if map == Maps.HARBOUR else Structure.HAND_SPIN) * clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0) * RunSim.TICK if on else 0.0)
	if ray:
		ray.visible = on
		var way := Vector2.from_angle(ahead)
		ray.transform = Transform3D(Basis(Vector3(way.y, 0, -way.x) * 2.7, Vector3.UP, Vector3(way.x, 0, way.y) * 46.0), Vector3(Structure.LIGHT_AT.x + way.x * 46.0, 0.3, Structure.LIGHT_AT.y + way.y * 46.0))
		return
	var hand: Node3D = wheels[-1]
	hand.rotation.y = PI * 0.5 - ahead
	hand.position.y = move_toward(hand.position.y, 0.0 if on else -0.74, dt * 2.6) if dt > 0.0 else (0.0 if on else -0.74)


## How the horde gets over the edge here: a leap over the wall, up from below, out of the water. See horde.gdshader.
func let_in(paint: ShaderMaterial) -> void:
	var deep := 0.0
	if plan.has("drop"):
		deep = 1.25 if plan["deep"] == Scenery.SEA else minf(-float(plan["deep_y"]) - 0.5, 5.0)
	paint.set_shader_parameter("shape", outline.shape)
	paint.set_shader_parameter("crossing", Vector3(1.5 if float(plan["wall"]) > 0.55 else 0.9, deep, plan["brim"]))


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
