class_name GearView
extends Node3D
## The weapons every class can carry: axes, hammers, kegs, flasks, birds, halos, lightning, and ground effects.

const ZONES := 110
const ZAPS := 96
const KINDS := {&"poison": 0.0, &"fire": 1.0, &"ward": 2.0, &"shadow": 3.0, &"trail": 5.0, &"vines": 6.0, &"fort": 7.0, &"whirl": 8.0, &"pool": 9.0, &"blood": 9.0, &"plague": 10.0, &"walls": 11.0, &"warp": 12.0}
const OPAL := 13.0                   ## a whirl that comes out of a stone
## Tones of Blasts. None of them is FOE: what an enemy bursts is red whatever its kind, see after_tick.
const BURST_KIND := {&"fire": 1.0, &"fury": 1.0, &"quake": 3.0, &"holy": 5.0, &"shadow": 6.0, &"frost": 4.0, &"winter": 4.0, &"claw": 0.0,
		&"spirit": 8.0, &"thorns": 2.0, &"dragon": 1.0, &"sun": 5.0, &"smite": 5.0, &"beat": 10.0, &"applause": 10.0, &"blood": 11.0, &"rune": 8.0, &"gust": 2.0, &"firework": 1.0, &"clock": 5.0, &"splash": 4.0, &"fairies": 2.0, &"ruby": 1.0, &"ripple": 3.0}
const ZAPS_PER_SECOND := 5.0         ## more lightning than that is only white
const ZAPS_SAVED := 4.0
const SPIKES := 260
const SPIKE_SECONDS := 0.55

var axes: MultiMesh
var red_axes: MultiMesh
var sheer: Dictionary[MultiMesh, MultiMesh] = {}        ## the same for those of a friend, which let more through
var hammers: MultiMesh
var big_hammers: MultiMesh
var kegs: MultiMesh
var flasks: MultiMesh
var birds: MultiMesh
var eagles: MultiMesh
var zaps: MultiMesh
var zap_at := 0
var to_zap := ZAPS_SAVED
var zones: Array[Dictionary] = []       ## node, id
var halos: Array[MeshInstance3D] = []
var blasts: Blasts
var pillars: Array[MeshInstance3D] = []
var pillar_left := PackedFloat32Array()
var golems: MultiMesh
var fairies: MultiMesh
var riders: MultiMesh
var cones: Array[MeshInstance3D] = []
var ice: Array[MeshInstance3D] = []         ## a shell while the ice armour is up
var shields: Array[MeshInstance3D] = []
var auras: Array[MeshInstance3D] = []       ## a boon of the commander
var bones: MultiMesh
var totems: MultiMesh
var spikes: MultiMesh
var spike_at := 0
var spike_born := PackedFloat32Array()
var spike_place: Array[Transform3D] = []
var bell: MeshInstance3D
var bell_left := 0.0
var peals: Array[MeshInstance3D] = []       ## the wave it sends out, on the ground
var peal_walls: Array[MeshInstance3D] = []  ## and what that pushes ahead of itself
var sides: Sides


func _ready() -> void:
	var paint := Models.painted()
	var hot := _flying(0.25, Color(1.0, 0.95, 0.6), Color(0.85, 0.62, 0.08))
	var golden := _flying(0.05, Color(0.8, 0.66, 0.42))
	var ghost := StandardMaterial3D.new()
	ghost.albedo_color = Color(0.3, 0.72, 0.7, 0.6)
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.emission_enabled = true
	ghost.emission = Color(0.1, 0.5, 0.48)
	ghost.emission_energy_multiplier = 0.5
	axes = Models.crowd(self, Models.axe(), 60, _flying(0.06))
	red_axes = Models.crowd(self, Models.axe(), 80, hot)
	hammers = Models.crowd(self, Models.hammer(), 60, _flying(0.04, Color(0.66, 0.68, 0.76)))
	big_hammers = Models.crowd(self, Models.hammer(), 80, golden)
	sheer[axes] = Models.crowd(self, Models.axe(), 60, _flying(0.06, Color.WHITE, Color.BLACK, 0.5))
	sheer[red_axes] = Models.crowd(self, Models.axe(), 80, _flying(0.25, Color(1.0, 0.95, 0.6), Color(0.85, 0.62, 0.08), 0.55))
	sheer[hammers] = Models.crowd(self, Models.hammer(), 60, _flying(0.04, Color(0.66, 0.68, 0.76), Color.BLACK, 0.5))
	sheer[big_hammers] = Models.crowd(self, Models.hammer(), 80, _flying(0.05, Color(0.8, 0.66, 0.42), Color.BLACK, 0.55))
	kegs = Models.crowd(self, Models.keg(), 80, paint)
	flasks = Models.crowd(self, Models.flask(), 60, Models.painted(0.2))
	birds = Models.crowd(self, Models.bird(), 80, paint)
	eagles = Models.crowd(self, Models.bird(), 80, ghost, false)
	golems = Models.crowd(self, Models.golem(), 10, paint)
	fairies = Models.crowd(self, Models.fairy(), 10, Models.painted(0.45), false)
	riders = Models.crowd(self, Models.rider(), 60, ghost, false)
	var risen := Models.painted(0.1, 0.0, Color(0.86, 1.0, 0.92), Color(0.05, 0.42, 0.26))      # green, so nobody takes them for enemies
	bones = Models.crowd(self, Models.soldier(), 100, risen)
	totems = Models.crowd(self, Models.totem(), 20, Models.painted(0.1))
	spikes = Models.crowd(self, Models.thorn(), SPIKES, paint)
	spikes.visible_instance_count = SPIKES
	spike_born.resize(SPIKES)
	spike_born.fill(-9.0)
	spike_place.resize(SPIKES)
	for i in SPIKES:
		spikes.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -5, 0)))
	var cloud: Texture2D = load("res://assets/vfx/noise.png")
	var cone := Models.shader("flame_cone")
	cone.set_shader_parameter("noise", cloud)
	var shell := SphereMesh.new()
	shell.radius = 1.25
	shell.height = 2.5
	for i in Party.MAX_PLAYERS:
		var c := Models.place(self, Models.flat(), cone, Vector3.ZERO, false)
		c.visible = false
		cones.append(c)
		for made: Array in [[ice, Color(0.4, 0.85, 1.0), 1.0], [shields, Color(0.95, 0.95, 1.0), 1.12]]:
			var m := Models.place(self, shell, Models.shader("guard"), Vector3.ZERO, false)
			m.set_instance_shader_parameter("tint", made[1])
			m.scale = Vector3.ONE * float(made[2])
			m.visible = false
			made[0].append(m)
		var a := Models.place(self, Models.flat(), Models.shader("zone"), Vector3.ZERO, false)
		a.set_instance_shader_parameter("kind", 2.0)
		a.scale = Vector3(1.6, 1, 1.6)
		a.visible = false
		auras.append(a)
	bell = Models.place(self, Models.flat(), Models.shader("warning"), Vector3.ZERO, false)
	bell.set_instance_shader_parameter("ours", 1.0)
	bell.scale = Vector3(23, 1, 23)
	bell.set_instance_shader_parameter("tint", Color(1.0, 0.85, 0.4))
	bell.visible = false
	var ring := CylinderMesh.new()
	ring.top_radius = 1.04
	ring.bottom_radius = 1.0
	ring.height = 1.0
	ring.radial_segments = 72
	ring.rings = 0
	ring.cap_top = false
	ring.cap_bottom = false
	for made: Array in [[peals, Models.flat(), 0.0], [peal_walls, ring, 1.0]]:
		var glow := Models.shader("peal")
		glow.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
		glow.set_shader_parameter("upright", made[2])
		for i in Party.MAX_PLAYERS:
			var m := Models.place(self, made[1], glow, Vector3.ZERO, false)
			m.visible = false
			made[0].append(m)
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	zaps = Models.crowd(self, quad, ZAPS, Models.shader("zap"), false, true)
	for i in ZAPS:
		zaps.set_instance_custom_data(i, Color(-100, 0, 0, 0))
	zaps.visible_instance_count = ZAPS
	var ground := Models.shader("zone")
	ground.set_shader_parameter("clouds", cloud)
	for i in ZONES:
		var m := Models.place(self, Models.flat(), ground, Vector3.ZERO, false)
		m.visible = false
		zones.append({"node": m, "id": 0})
	for i in Party.MAX_PLAYERS:
		var m := Models.place(self, Models.flat(), ground, Vector3.ZERO, false)
		m.set_instance_shader_parameter("kind", 4.0)
		m.visible = false
		halos.append(m)
	var column := CylinderMesh.new()
	column.top_radius = 1.0
	column.bottom_radius = 1.0
	column.height = 12.0
	column.cap_top = false
	column.cap_bottom = false
	var light := Models.shader("pillar")
	for i in 6:
		var m := Models.place(self, column, light, Vector3.ZERO, false)
		m.visible = false
		pillars.append(m)
		pillar_left.append(0.0)


## Paint for what flies around the heroes, see flying.gdshader.
static func _flying(shine: float, wash := Color.WHITE, stain := Color.BLACK, sheer := 0.0) -> ShaderMaterial:
	var m := Models.shader("flying")
	m.set_shader_parameter("shine", shine)
	m.set_shader_parameter("wash", wash)
	m.set_shader_parameter("stain", stain)
	m.set_shader_parameter("sheer", sheer)
	return m


func pillar(at: Vector2, radius: float, tint: Color, seconds := 1.0) -> void:
	var i := 0
	for k in pillars.size():
		if pillar_left[k] < pillar_left[i]:
			i = k
	pillars[i].position = Vector3(at.x, 6.0, at.y)
	pillars[i].scale = Vector3(radius, 1, radius)
	pillars[i].set_instance_shader_parameter("tint", tint)
	pillars[i].visible = true
	pillar_left[i] = seconds


## Returns how hard the camera should shake, 0..1.
func after_tick(sim: RunSim, effects: Effects) -> float:
	var now := sim.horde.now
	var shake := 0.0
	for b in sim.bursts:
		if sides.hides(b["by"]):
			continue
		var at: Vector2 = b["at"]
		var r: float = b["radius"]
		var kind: StringName = b["kind"]
		var tone := Blasts.FOE if int(b["by"]) == RunSim.FOE else int(BURST_KIND.get(kind, 0.0))
		effects.flash(at.x, at.y, r * 1.1, 0.4 if kind != &"dragon" else 0.75, tone, 0.12, now)
		if kind == &"ripple":               # WeightView breaks the ground for it
			blasts.ring(at, r - BarbarianHero.RIPPLE, r, tone, 22)
			continue
		if kind == &"claw":
			if at.distance_to(blasts.focus) < 16.0:
				blasts.sparks(Vector3(at.x, 0.8, at.y), r, tone, 3)
			continue
		if kind == &"dragon":
			shake = 1.0
			blasts.tower(at, minf(r, 9.0), tone)
		elif r > 9.0:
			blasts.ring(at, 2.0, r * 0.8, tone, 26)      # too wide to be one explosion: a wave rolling outwards
			blasts.burst(at, 5.0, tone)
		else:
			blasts.burst(at, r, tone)
		if r > 3.0:
			shake = maxf(shake, 0.35)
	to_zap = minf(to_zap + ZAPS_PER_SECOND * RunSim.TICK, ZAPS_SAVED)
	for z in sim.zaps:
		if sides.hides(z["by"]):
			continue
		var to: Vector2 = z["at"]
		var from: Vector2 = z["from"]
		var kind := 1.0 if z["evolved"] else 0.0
		if to_zap < 1.0:
			blasts.sparks(Vector3(to.x, 0.5, to.y), 1.5, Blasts.SHADOW if z["evolved"] else Blasts.ARCANE, 2)
			continue
		to_zap -= 1.0
		if from == Vector2.INF:
			_quad(Vector3(to.x, 0.05, to.y), Vector3(to.x + randf_range(-1.5, 1.5), 9.0, to.y - 1.0), 2.4, kind, now)
			effects.flash(to.x, to.y, 1.9, 0.3, 6.0 if z["evolved"] else 0.0, 0.1, now)
			blasts.sparks(Vector3(to.x, 0.3, to.y), 1.8, Blasts.SHADOW if z["evolved"] else Blasts.ARCANE, 5)
		else:
			_quad(Vector3(from.x, 1.0, from.y), Vector3(to.x, 1.0, to.y), 1.6, kind, now)
	for t in sim.thorns:
		if sides.hides(t["by"]):
			continue
		var at: Vector2 = t["at"]
		var r: float = t["radius"]
		for n in 4 if t["evolved"] else 3:
			var off := Vector2.from_angle(n * 2.2 + at.x) * r * 0.55 * float(n > 0)
			var size := (1.25 if t["evolved"] else 1.0) * (1.0 if n == 0 else 0.62) * randf_range(0.85, 1.15) * r / 1.35
			spike_place[spike_at] = Transform3D((Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, randf_range(-0.25, 0.25))).scaled(Vector3.ONE * size), Vector3(at.x + off.x, 0, at.y + off.y))
			spike_born[spike_at] = sim.time
			spike_at = (spike_at + 1) % SPIKES
		effects.flash(at.x, at.y, r, 0.22, 2.0, 0.08, now)
	for c in sim.cracked:
		if not sides.hides(c["by"]):
			blasts.burst(c["at"], c["radius"], Blasts.FROST)
	for c in sim.cuts:
		if sides.hides(c["slot"]):
			continue
		var at: Vector2 = c["at"]
		var way := Vector2.from_angle(randf() * TAU) * 1.9
		_quad(Vector3(at.x - way.x, 0.7, at.y - way.y), Vector3(at.x + way.x, 1.3, at.y + way.y), 0.5, 3.0 if c["evolved"] else 2.0, now)
	for b in sim.warnings_bell:
		if sides.hides(b["by"]):
			continue
		var at: Vector2 = b["at"]
		bell.position = Vector3(at.x, 0.1, at.y)
		bell_left = 1.5
	for w in sim.peals:
		if sides.hides(w["by"]):
			continue
		var at: Vector2 = w["at"]
		if float(w["was"]) == 0.0:
			shake = 1.0
			pillar(at, 1.8, Color(1.0, 0.85, 0.45), 0.8)
		for n in 4 if Progress.rich else 1:             # dust off the ground, all along the front
			var way := Vector2.from_angle(randf() * TAU)
			var spot := at + way * float(w["r"])
			if spot.distance_to(blasts.focus) < 17.0:
				blasts.puff(Vector3(spot.x, 0.15, spot.y), Vector3(way.x * 7.0, randf_range(1.0, 2.6), way.y * 7.0), 0.16, randf_range(0.3, 0.55), randf_range(0.4, 0.65), _dust(sim), 24.0)
	_thuds(sim)
	for m in sim.miracles:
		if sides.hides(m["by"]):
			continue
		var at: Vector2 = m["at"]
		effects.flash(at.x, at.y, float(m["radius"]), 0.8, 5.0, 0.12, now)
		pillar(at, 3.0, Color(1.0, 0.85, 0.45), 1.3)
		blasts.ring(at, 1.5, float(m["radius"]) * 0.8, Blasts.HOLY, 18)
		shake = 0.6
	_smoulder(sim)
	return shake


## What comes up where somebody hits the ground: snow in the vault, dust anywhere else.
func _dust(sim: RunSim) -> int:
	return Blasts.FROST if sim.map == Maps.VAULT else Blasts.DUST


## Dozens come down in the same moment (Horde.hurl), so each raises only a little.
func _thuds(sim: RunSim) -> void:
	var some := 16 if Progress.rich else 5
	var list := sim.horde.thuds
	for i in range(0, list.size(), 3):
		var at := Vector2(list[i], list[i + 1])
		if some <= 0 or at.distance_to(blasts.focus) > 17.0:
			continue
		some -= 1
		var big := EnemyTypes.SCALE[int(list[i + 2])]
		for side: float in [-1.0, 1.0]:
			var way := Vector2.from_angle(randf() * PI) * side
			blasts.puff(Vector3(at.x, 0.12, at.y), Vector3(way.x * 2.4, randf_range(0.5, 1.1), way.y * 2.4), 0.14 * big, randf_range(0.3, 0.46) * big, randf_range(0.4, 0.6), _dust(sim), 24.0)


## Flames licking up from burning ground, bubbles from poison, and the fire that comes out of a mouth.
func _smoulder(sim: RunSim) -> void:
	var some := 5
	for z in sim.zones:
		if some <= 0:
			break
		if sides.hides(z["by"]):
			continue
		var at: Vector2 = z["at"]
		var r: float = z["radius"]
		var fire: bool = z["kind"] == &"fire"
		if not (fire or z["kind"] in [&"poison", &"trail"]) or randf() > r * (0.075 if fire else 0.03) or at.distance_to(blasts.focus) > 20.0:
			continue
		some -= 1
		var spot := at + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * 0.85
		if fire:
			blasts.puff(Vector3(spot.x, 0.1, spot.y), Vector3(0, randf_range(3.0, 5.0), 0), randf_range(0.28, 0.45), 0.1, randf_range(0.35, 0.55), Blasts.FIRE, 8.0)
			if randf() < 0.4:
				blasts.streak(Vector3(spot.x, 0.3, spot.y), Vector3(randf_range(-1, 1), randf_range(3, 6), randf_range(-1, 1)), 0.04, 0.02, 0.7, 3.0, Blasts.FIRE)
		else:
			blasts.puff(Vector3(spot.x, 0.05, spot.y), Vector3(0, 0.8, 0), 0.05, randf_range(0.14, 0.26), 0.55, Blasts.SHADOW if z["evolved"] else Blasts.POISON, 9.0)
	for slot in sim.players.size():
		var p := sim.players[slot]
		if not p.alive or p.breath_until <= sim.time or p.rank(&"breath") == 0 or sides.hides(slot):
			continue
		var reach: float = float(Arsenal.stats(&"breath", p.rank(&"breath"))["reach"]) * p.area
		var kind := Blasts.ARCANE if p.evolved(&"breath") else Blasts.FIRE
		var ahead := Vector2(sin(heroes_yaw[slot]), cos(heroes_yaw[slot]))
		for i in 2:
			var way := ahead.rotated(randf_range(-0.36, 0.36))
			blasts.puff(Vector3(p.pos.x + way.x * 0.7, 1.0, p.pos.y + way.y * 0.7), Vector3(way.x, randf_range(-0.12, 0.1), way.y) * reach * randf_range(3.0, 4.4), 0.16, randf_range(0.42, 0.72), randf_range(0.3, 0.42), kind, 5.0)
		if randf() < 0.7:
			var way := ahead.rotated(randf_range(-0.4, 0.4))
			blasts.streak(Vector3(p.pos.x + way.x, 1.0, p.pos.y + way.y), Vector3(way.x, 0.15, way.y) * reach * 5.0, 0.05, 0.04, 0.35, 0.0, kind)


## A glowing strip between two places, turned towards the camera.
func _quad(from: Vector3, to: Vector3, wide: float, kind: float, now: float) -> void:
	var along := to - from
	var look := Vector3(0, 0.83, 0.55)
	var side := along.cross(look).normalized() * wide
	zaps.set_instance_transform(zap_at, Transform3D(Basis(side, along, side.cross(along).normalized()), (from + to) * 0.5))
	zaps.set_instance_custom_data(zap_at, Color(now, randf(), kind, 0))
	zap_at = (zap_at + 1) % ZAPS


func render(sim: RunSim, heroes: Array[HeroView], fraction: float, time: float, dt: float) -> void:
	var counts := {sheer[axes]: 0, sheer[red_axes]: 0, sheer[hammers]: 0, sheer[big_hammers]: 0, axes: 0, red_axes: 0, hammers: 0, big_hammers: 0, kegs: 0, flasks: 0, birds: 0, eagles: 0, golems: 0, fairies: 0, riders: 0, bones: 0, totems: 0}
	for slot in sim.players.size():
		var p := sim.players[slot]
		var here := heroes[slot].position
		heroes_yaw[slot] = heroes[slot].rig.rotation.y
		_shells(sim, p, slot, here, time)
		halos[slot].visible = p.alive and p.rank(&"aura") > 0 and not sides.hides(slot)
		if halos[slot].visible:
			var s := Arsenal.stats(&"aura", p.rank(&"aura"))
			var r: float = float(s["size"]) * p.area
			halos[slot].position = here + Vector3(0, 0.05 + slot * 0.004, 0)
			halos[slot].scale = Vector3(r, 1, r)
			halos[slot].set_instance_shader_parameter("friend", 0.0 if slot == sides.eye else 1.0)
			halos[slot].set_instance_shader_parameter("evolved", 1.0 if p.evolved(&"aura") else 0.0)
		if not p.alive or sides.hides(slot):
			continue
		if p.rank(&"axes") > 0:
			var s := Arsenal.stats(&"axes", p.rank(&"axes"))
			var mm := red_axes if p.evolved(&"axes") else axes
			if slot != sides.eye:
				mm = sheer[mm]
			for k in Gear.axe_count(p, s):
				var off := Gear.axe_offset(p, s, k, time)
				var size := minf(float(s["size"]) * p.area, 1.2) * (1.5 if slot == sides.eye else 1.1)       # bigger ones hide who throws them
				_put(mm, counts, Transform3D(Basis(Vector3.UP, time * 9.0 + k).scaled(Vector3.ONE * size), here + Vector3(off.x, 0.95, off.y)))
		if p.rank(&"raven") > 0:
			var evolved := p.evolved(&"raven")
			var amount := int(Arsenal.stats(&"raven", p.rank(&"raven"))["count"])
			for k in amount:
				var a := time * 1.7 + k * TAU / amount
				var place := here + Vector3(sin(a) * 1.5, 3.0 + sin(time * 3.0 + k) * 0.2, cos(a) * 1.5)
				_put(eagles if evolved else birds, counts, Transform3D(Basis(Vector3.UP, a + PI / 2).scaled(Vector3.ONE * (1.5 if evolved else 1.0)), place))
	for h in sim.hammers:
		if sides.hides(h["by"]):
			continue
		var at := Gear.hammer_place(h, time)
		var mm := big_hammers if h["evolved"] else hammers
		if int(h["by"]) != sides.eye:
			mm = sheer[mm]
		_put(mm, counts, Transform3D(Basis(Vector3.UP, -time * 7.0).scaled(Vector3.ONE * float(h["size"]) * (1.05 if int(h["by"]) == sides.eye else 0.75)), Vector3(at.x, 0.9, at.y)))
	for f in sim.fuses:
		if sides.hides(f["by"]):
			continue
		var from: Vector2 = f["from"]
		var to: Vector2 = f["at"]
		var t := clampf((time - float(f["born"])) / maxf(float(f["lands"]) - float(f["born"]), 0.01), 0.0, 1.0)
		match f["what"]:
			&"keg":
				var swell := 1.0 + 0.25 * t * t + 0.06 * sin(time * 40.0) * t
				_put(kegs, counts, Transform3D(Basis.from_scale(Vector3.ONE * swell * (1.35 if f["evolved"] else 1.0)), Vector3(to.x, 0, to.y)))
			&"flask":
				var at := from.lerp(to, t)
				_put(flasks, counts, Transform3D(Basis(Vector3.RIGHT, t * 9.0).scaled(Vector3.ONE * 1.2), Vector3(at.x, 1.2 + sin(t * PI) * 2.6 - t, at.y)))
			&"raven":
				var at := from.lerp(to, t * t)
				var way := (to - from).normalized()
				_put(eagles if f["evolved"] else birds, counts, Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)).scaled(Vector3.ONE * (2.2 if f["evolved"] else 1.5)), Vector3(at.x, lerpf(3.0, 0.8, t * t), at.y)))
	for d in sim.pets:
		var owner := sim.players[d["by"]]
		if not owner.alive or sides.hides(d["by"]) or d["kind"] in [&"trap", &"tentacle"]:        # those are CraftView's
			continue
		var at := (d["was"] as Vector2).lerp(d["at"], fraction)
		var turn := Basis(Vector3.UP, float(d["yaw"]))
		var big := owner.evolved(d["kind"])
		if d["kind"] == &"bones":
			# Up out of the ground, a hop while running, a lunge with every blow, and back into the ground.
			var up := clampf((time - float(d["born"])) * 2.2, 0.0, 1.0) * clampf((float(d["until"]) - time) * 2.0, 0.0, 1.0)
			var hack := clampf(1.0 - (Pets.BONES_EVERY / owner.haste - (float(d["next"]) - time)) * 5.0, 0.0, 1.0) if float(d["next"]) > time else 0.0
			var running := (d["was"] as Vector2).distance_to(d["at"]) > 0.01
			var strong: bool = d["source"] == &"army"
			_put(bones, counts, Transform3D((turn * Basis(Vector3.RIGHT, 0.55 * hack) * Basis(Vector3.BACK, 0.12 * sin(time * 11.0 + float(d["id"])) * float(running))).scaled(Vector3.ONE * (1.22 if strong else 1.0)),
					Vector3(at.x, lerpf(-1.8, 0.09 * absf(sin(time * 11.0 + float(d["id"]))) * float(running), up), at.y)))
			continue
		if d["kind"] == &"totem":
			var up := clampf((time - float(d["born"])) * 4.0, 0.0, 1.0) * clampf((float(d["until"]) - time) * 3.0, 0.0, 1.0)
			var hop := clampf((float(d["next"]) - time) / 0.4 - 1.0, 0.0, 1.0)
			_put(totems, counts, Transform3D(turn.scaled(Vector3(1, 1.0 + 0.14 * hop, 1) * (1.3 if big else 1.0)), Vector3(at.x, lerpf(-2.6, 0.0, up), at.y)))
			continue
		if d["kind"] == &"golem":
			var punch := clampf((float(d["next"]) - time) * 3.0, 0.0, 1.0)
			_put(golems, counts, Transform3D((turn * Basis(Vector3.RIGHT, 0.35 * punch)).scaled(Vector3.ONE * (1.75 if big else 1.05)), Vector3(at.x, 0.06 * absf(sin(time * 8.0)), at.y)))
		else:
			_put(fairies, counts, Transform3D(turn.scaled(Vector3.ONE * (2.2 if big else 1.5)), Vector3(at.x, 1.4 + 0.25 * sin(time * 6.0), at.y)))
	for r in sim.riders:
		if sides.hides(r["by"]):
			continue
		var at := (r["was"] as Vector2).lerp(r["at"], fraction)
		var dir: Vector2 = r["dir"]
		var side := dir.orthogonal()
		var turn := Basis(Vector3.UP, atan2(dir.x, dir.y))
		for n in 5:
			var spot := at + side * (n - 2) * float(r["size"]) * 0.5 - dir * absf(n - 2) * 1.3
			_put(riders, counts, Transform3D(turn.scaled(Vector3.ONE * (1.25 if r["evolved"] else 1.0)), Vector3(spot.x, 0.25 * absf(sin(time * 11.0 + n)), spot.y)))
	for i in SPIKES:
		var age := time - spike_born[i]
		if age < SPIKE_SECONDS + 0.1 and age >= 0.0:
			var high := minf(age / 0.07, 1.0) * clampf((SPIKE_SECONDS - age) / 0.2, 0.0, 1.0)
			var at := spike_place[i]
			at.origin.y = -1.7 * (1.0 - high)
			spikes.set_instance_transform(i, at if high > 0.0 else Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -5, 0)))
	if bell_left > 0.0:
		bell_left -= dt
		bell.set_instance_shader_parameter("progress", 1.0 - bell_left / 1.5)
	bell.visible = bell_left > 0.0
	for i in peals.size():
		var w: Dictionary = sim.peals[i] if i < sim.peals.size() else {}
		peals[i].visible = not w.is_empty() and not sides.hides(w["by"])
		peal_walls[i].visible = peals[i].visible
		if not peals[i].visible:
			continue
		var at: Vector2 = w["at"]
		var r := maxf(lerpf(w["was"], w["r"], fraction), 0.3)
		peals[i].transform = Transform3D(Basis.from_scale(Vector3(r * 1.12, 1, r * 1.12)), Vector3(at.x, 0.13 + 0.01 * i, at.y))
		peal_walls[i].transform = Transform3D(Basis.from_scale(Vector3(r, 1.9, r)), Vector3(at.x, 0.95, at.y))
		for m: MeshInstance3D in [peals[i], peal_walls[i]]:
			m.set_instance_shader_parameter("metres", r)
			m.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.7, 1.0, r / Peal.RADIUS))
			m.set_instance_shader_parameter("friend", 0.0 if int(w["by"]) == sides.eye else 1.0)
	for mm: MultiMesh in counts:
		mm.visible_instance_count = counts[mm]
	_render_zones(sim, heroes, time)
	for i in pillars.size():
		if pillar_left[i] > 0.0:
			pillar_left[i] -= dt
			pillars[i].set_instance_shader_parameter("strength", clampf(pillar_left[i] * 1.6, 0.0, 0.8))
			pillars[i].visible = pillar_left[i] > 0.0


## What surrounds a player: breath of fire, ice, shield, the commander's blessing.
func _shells(sim: RunSim, p: PlayerState, slot: int, here: Vector3, time: float) -> void:
	var hidden := sides.hides(slot)
	var breathing := p.alive and p.breath_until > time and p.rank(&"breath") > 0 and not hidden
	cones[slot].visible = breathing
	if breathing:
		var r: float = float(Arsenal.stats(&"breath", p.rank(&"breath"))["reach"]) * p.area
		cones[slot].transform = Transform3D(Basis(Vector3.UP, heroes_yaw[slot]).scaled(Vector3(r, 1, r)), here + Vector3(0, 0.9, 0))
		cones[slot].set_instance_shader_parameter("evolved", 1.0 if p.evolved(&"breath") else 0.0)
		cones[slot].set_instance_shader_parameter("strength", clampf((p.breath_until - time) * 4.0, 0.0, 1.0))
	ice[slot].visible = p.alive and p.ice_ready and not hidden
	shields[slot].visible = p.alive and p.shield > 0.0 and not hidden and p.pool_left <= 0.0
	for shell: MeshInstance3D in [ice[slot], shields[slot]]:
		shell.position = here + Vector3(0, 1.0, 0)
		shell.set_instance_shader_parameter("strength", 0.75)
	auras[slot].visible = p.alive and p.boon != &"" and not hidden
	auras[slot].position = here + Vector3(0, 0.062, 0)
	auras[slot].set_instance_shader_parameter("fade", clampf(p.boon_left, 0.0, 1.0))


var heroes_yaw := PackedFloat32Array([0, 0, 0, 0, 0])


static func _put(mm: MultiMesh, counts: Dictionary, at: Transform3D) -> void:
	var i: int = counts[mm]
	if i < mm.instance_count:
		mm.set_instance_transform(i, at)
		counts[mm] = i + 1


## Ground that heals or shelters me stays, even of a friend whose effects I switched off: I have to find it.
func _shown(z: Dictionary) -> bool:
	return z["kind"] in [&"ward", &"fort"] or not sides.hides(z["by"])


func _render_zones(sim: RunSim, heroes: Array[HeroView], time: float) -> void:
	var living := {}
	for z in sim.zones:
		if _shown(z):
			living[z["id"]] = z
	for s in zones:
		if s["id"] != 0 and not living.has(s["id"]):
			s["id"] = 0
			(s["node"] as MeshInstance3D).visible = false
	for z in sim.zones:
		if not living.has(z["id"]):
			continue
		var slot := {}
		for s in zones:
			if s["id"] == z["id"]:
				slot = s
				break
			if slot.is_empty() and s["id"] == 0:
				slot = s
		if slot.is_empty():
			continue
		var m: MeshInstance3D = slot["node"]
		if slot["id"] != z["id"]:
			slot["id"] = z["id"]
			var at: Vector2 = z["at"]
			var r: float = z["radius"]
			m.transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(at.x, 0.055 + 0.002 * (int(z["id"]) % 12), at.y))
			m.set_instance_shader_parameter("kind", OPAL if z["source"] == &"opal" else KINDS.get(z["kind"], 0.0))
			m.set_instance_shader_parameter("evolved", 1.0 if z["evolved"] else 0.0)
			m.visible = true
		m.set_instance_shader_parameter("friend", 0.0 if int(z["by"]) == sides.eye or (z["kind"] == &"ward" and not sides.hides(z["by"])) else 1.0)
		if z["kind"] == &"pool":                 # and so does the blood, until its owner is up again
			m.position = Vector3(heroes[z["by"]].position.x, m.position.y, heroes[z["by"]].position.z)
		if z["kind"] == &"ward":                 # the priest's ground walks with him, as smoothly as he does
			var priest := sim.players[z["by"]]
			var here := heroes[z["by"]].position if priest.alive else Vector3((z["at"] as Vector2).x, 0, (z["at"] as Vector2).y)
			m.position = Vector3(here.x, m.position.y, here.z)
		m.set_instance_shader_parameter("fade", clampf((time - float(z["born"])) * 5.0, 0.0, 1.0) * clampf((float(z["until"]) - time) * 2.5, 0.0, 1.0))
