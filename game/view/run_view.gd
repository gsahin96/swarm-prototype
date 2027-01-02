class_name RunView
extends Node3D
## Draws a RunSim. Never changes it.

const CAMERA_OFFSET := Vector3(0, 19.0, 12.5)

var sim: RunSim
var horde: Array[MultiMesh] = []
var missiles: Array[MultiMesh] = []     ## all share one buffer; each draws its own kind
var gems: Array[MultiMesh] = []         ## one for each size, all with the same buffer
var heroes: Array[HeroView] = []
var blasts := Blasts.new()
var effects := Effects.new()
var boss_view := BossView.new()
var ice := IceView.new()
var rain := RainView.new()
var melee := MeleeView.new()
var gear := GearView.new()
var classes := ClassView.new()
var crafts := CraftView.new()
var loot := LootView.new()
var quests := QuestView.new()
var guide := GuideView.new()
var hazards := HazardView.new()
var rites := RiteView.new()
var stones := StoneView.new()
var weight := WeightView.new()
var spells := SpellView.new()
var sides := Sides.new()        ## whose effects I do not want to see
var arena: Arena
var lead := Vector2.ZERO        ## how far ahead of the rules my own character is drawn (co-op)
var _lead := Vector2.ZERO
var camera := Camera3D.new()
var aim_mark := MeshInstance3D.new()
var self_mark := MeshInstance3D.new()       ## the ring and the point under my own hero, over everything
var zoom := 1.0
var local_slot := 0
var watched := -1               ## the friend I look at while I am down, -1 = my own body
var down_for := 0.0             ## seconds
var _eye := 0                   ## whose surroundings were on the screen last
var _flint := Arsenal.index(&"flint")
var _slip := Vector3.ZERO       ## what is left of the camera's way from one to the other
var rush := 0.0                 ## how much happens, smoothed over two seconds, see _listen
## The edge of what is left while a monster dissolves.
const EMBERS: Array[Color] = [Color(1.0, 0.45, 0.12), Color(1.0, 0.45, 0.12), Color(0.35, 0.75, 1.0), Color(1.0, 0.3, 0.05), Color(0.6, 0.85, 1.0), Color(0.15, 0.9, 0.75), Color(0.6, 1.0, 0.25), Color(1.0, 0.6, 0.15), Color(0.75, 0.3, 1.0)]
const MANNERS: Array[int] = [0, 1, 2, 3, 3, 1, 1, 0, 2]      ## how each king comes: out of the sky, the ground, thin air, or swooping in
const HOP: Array[float] = [2.4, 2.9, 1.4, 2.0, 2.4, 0.8, 0.0, 0.0]       ## metres each type goes up when it is thrown off its feet
const VEIL := 0.55              ## seconds it takes to get dark before the king's place, and light again there
var crossed := INF              ## when we got there
const HOME_EARLY := 1.0         ## seconds before I get up the camera is back with me
var frozen := false             ## the player paused the game


func _init(run: RunSim) -> void:
	sim = run


func _ready() -> void:
	_eye = local_slot
	_lay_out()
	for t in Horde.TYPES:
		var mm := Multi.make(self, CharacterRig.monster_mesh(t, sim.map), Horde.SEG, true, true, "horde", true)
		var mat: ShaderMaterial = mm.get_meta("material")
		mat.set_shader_parameter("bone_tex", CharacterRig.bake_monster_clips(t, sim.map))
		mat.set_shader_parameter("rim", 0.35 if t >= EnemyTypes.ELITE else 0.0)
		if t < EnemyTypes.BOSS:
			var tint: Color = Color.WHITE.lerp(Maps.LIST[sim.map]["tint"], 0.12)
			mat.set_shader_parameter("map_tint", Vector3(tint.r, tint.g, tint.b))
		mat.set_shader_parameter("chill", 0.75 if t != EnemyTypes.BOSS else 0.3)
		mat.set_shader_parameter("death_time", Horde.DEATH_TIME if t != EnemyTypes.BOSS else Horde.BOSS_DEATH_TIME)
		mat.set_shader_parameter("hop", HOP[t])
		mat.set_shader_parameter("tumble", 1.0 if t != EnemyTypes.BRUTE and t != EnemyTypes.ELITE else 0.0)
		mat.set_shader_parameter("ember", EMBERS[sim.map] if t != EnemyTypes.CASTER and t != EnemyTypes.ELITE else Sides.FOE)
		mat.set_shader_parameter("hit_flash", [1.0, 1.0, 0.8, 1.0, 1.0, 0.4, 0.3, 0.18][t])
		if t == EnemyTypes.ELITE:
			mat.set_shader_parameter("rim_tint", Vector3(1.0, 0.16, 0.1))
		if t == EnemyTypes.WARLORD:
			mat.set_shader_parameter("rim", 0.3)
			mat.set_shader_parameter("rim_tint", Vector3(1.0, 0.1, 0.05))
		if t == EnemyTypes.BOSS:
			mat.set_shader_parameter("rim", 0.12)
			mat.set_shader_parameter("rim_tint", Vector3(1.0, 0.06, 0.1))
		arena.let_in(mat)
		horde.append(mm)
	var ball := SphereMesh.new()
	ball.radius = 0.17
	ball.height = 0.34
	ball.radial_segments = 10
	ball.rings = 5
	var comet := Models.comet()
	var knife := Models.knife()
	_missile(Bolts.STAR, comet, {"comet": 1.0, "size": 1.25, "tail": 2.2, "size_evolved": 1.55, "tail_evolved": 3.0, "dark_evolved": Color(0.5, 0.36, 1.0), "light_evolved": Color(1.0, 0.95, 0.75)})
	_missile(Bolts.ORB, comet, {"comet": 1.0, "size": 1.4, "size_evolved": 1.7, "tail": 1.6, "tail_evolved": 2.8, "dark": Color(1.0, 0.72, 0.2), "light": Color(1.0, 0.97, 0.85), "dark_evolved": Color(1.0, 0.72, 0.12)})
	_missile(Bolts.KNIFE, knife, {"glow": 0.0, "size": 1.1, "size_evolved": 1.35, "dark_evolved": Color(0.05, 0.7, 0.65), "light_evolved": Color(0.6, 1.0, 0.95)})
	_missile(Bolts.FANG, knife, {"glow": 0.35, "size": 1.05, "size_evolved": 1.8, "spin_evolved": 26.0, "dark": Color(0.34, 0.18, 0.85), "light": Color(0.82, 0.74, 1.0), "dark_evolved": Color(0.1, 0.5, 0.9), "light_evolved": Color(0.7, 1.0, 1.0)})
	missiles.append(Multi.make(self, CharacterRig.arrow_mesh(), Bolts.CAP, true, false, "arrow"))
	var lance := Multi.make(self, CharacterRig.arrow_mesh(), Bolts.CAP, true, false, "arrow")
	(lance.get_meta("material") as ShaderMaterial).set_shader_parameter("kind", float(Bolts.LANCE))
	(lance.get_meta("material") as ShaderMaterial).set_shader_parameter("size", 2.0)
	missiles.append(lance)
	missiles.append(Multi.make(self, Models.flat(), Bolts.CAP, false, true, "wave"))
	_missile(Bolts.BLADE, Models.boomerang(), {"glow": 0.15, "size": 1.25, "size_evolved": 1.6, "spin": 18.0, "spin_evolved": 24.0, "dark": Color(0.6, 0.7, 0.9), "light": Color(0.9, 0.95, 1.0), "dark_evolved": Color(0.2, 0.7, 0.2), "light_evolved": Color(0.95, 1.0, 0.5)})
	_missile(Bolts.BALL, ball, {"glow": 0.7, "size": 2.4, "size_evolved": 3.2, "dark": Color(0.12, 0.1, 0.12), "light": Color(0.7, 0.6, 0.38), "dark_evolved": Color(0.9, 0.62, 0.05), "light_evolved": Color(1.0, 0.94, 0.5)})
	_missile(Bolts.CRESCENT, Models.crescent(), {"size": 1.5, "size_evolved": 2.5, "dark": Color(0.85, 0.64, 0.14), "light": Color(0.95, 0.84, 0.45), "dark_evolved": Color(0.82, 0.62, 0.12), "light_evolved": Color(0.98, 0.88, 0.5)})
	_missile(Bolts.SPHERE, comet, {"comet": 1.0, "size": 1.5, "size_evolved": 1.5, "tail": 2.2, "tail_evolved": 2.2, "dark": Color(0.15, 0.75, 0.9), "light": Color(0.8, 1.0, 1.0), "dark_evolved": Color(0.34, 0.16, 0.9), "light_evolved": Color(0.75, 0.66, 1.0)})
	_missile(Bolts.FIREBALL, comet, {"comet": 1.0, "size": 2.4, "tail": 3.2, "dark": Color(1.0, 0.66, 0.05), "light": Color(1.0, 0.95, 0.6)})
	_missile(Bolts.SKULL, Models.skull(), {"glow": 0.75, "size": 1.35, "size_evolved": 1.55, "tail": 2.0, "tail_evolved": 2.6, "dark": Color(0.05, 0.6, 0.35), "light": Color(0.75, 1.0, 0.85), "dark_evolved": Color(0.3, 0.75, 0.1), "light_evolved": Color(0.92, 1.0, 0.6)})
	_missile(Bolts.SPEAR, Models.bone_spear(), {"glow": 0.12, "size": 1.35, "size_evolved": 1.6, "dark": Color(0.8, 0.75, 0.55), "light": Color(1.0, 0.98, 0.88), "dark_evolved": Color(0.2, 0.75, 0.45), "light_evolved": Color(0.95, 1.0, 0.85)})
	_missile(Bolts.SHIELD, CharacterRig.model("flying_shield"), {"glow": 0.12, "size": 1.35, "size_evolved": 1.6, "spin": 21.0, "spin_evolved": 26.0, "dark": Color(0.35, 0.5, 1.0), "light": Color(1.0, 0.97, 0.85), "dark_evolved": Color(1.0, 0.72, 0.16), "light_evolved": Color(1.0, 0.98, 0.8)})
	_missile(Bolts.PALM, CharacterRig.model("palm"), {"glow": 0.35, "size": 1.5, "size_evolved": 1.7, "tail": 1.8, "tail_evolved": 2.4, "dark": Color(0.05, 0.7, 0.55), "light": Color(0.8, 1.0, 0.85), "dark_evolved": Color(0.05, 0.75, 0.6), "light_evolved": Color(1.0, 0.97, 0.7)})
	_missile(Bolts.NOTE, CharacterRig.model("note"), {"upright": 1.0, "size": 1.05, "size_evolved": 1.3, "dark": Color(0.55, 0.42, 1.0), "dark_evolved": Color(1.0, 0.72, 0.12)})
	_missile(Bolts.SPLINTER, Models.crescent(), {"size": 1.5, "size_evolved": 2.3, "dark": Color(0.1, 0.75, 0.4), "light": Color(0.75, 1.0, 0.85), "dark_evolved": Color(0.05, 0.8, 0.62), "light_evolved": Color(0.9, 1.0, 0.8)})
	_missile(Bolts.BULLET, comet, {"comet": 0.0, "size": 0.72, "tail": 2.6, "size_evolved": 0.9, "tail_evolved": 3.2, "dark": Color(1.0, 0.74, 0.1), "light": Color(1.0, 0.97, 0.75), "dark_evolved": Color(1.0, 0.72, 0.05), "light_evolved": Color(0.85, 1.0, 1.0)})
	_missile(Bolts.ROCKET, CharacterRig.model("toad_rocket"), {"glow": 0.0, "size": 1.0, "size_evolved": 1.25, "dark_evolved": Color(1.0, 0.72, 0.12), "light_evolved": Color(1.0, 0.97, 0.7)})
	_missile(StoneView.FLINT, StoneView.shard(), {"glow": 0.55, "size": 1.5, "size_evolved": 1.9, "dark": Color(0.2, 0.205, 0.23), "light": Color(0.58, 0.6, 0.66), "dark_evolved": Color(0.22, 0.225, 0.25), "light_evolved": Color(0.62, 0.64, 0.7)})
	for n in 3:
		var crystals := Multi.make(self, CharacterRig.model("gem_%d" % n), Gems.CAP, true, false, "gem")
		(crystals.get_meta("material") as ShaderMaterial).set_shader_parameter("tier", n * 0.5)
		gems.append(crystals)
	for p in sim.players:
		var m := HeroView.new(p.hero)
		add_child(m)
		heroes.append(m)
	for one: Node in [effects, gear, melee, weight, spells, ice, boss_view, classes, crafts, quests, hazards, rites, stones]:
		one.set("blasts", blasts)
	for one: Node in [effects, gear, melee, weight, spells, ice, rain, classes, crafts, stones]:
		one.set("sides", sides)
	add_child(blasts)
	add_child(effects)
	boss_view.map = sim.map
	add_child(hazards)
	add_child(rites)
	add_child(boss_view)
	add_child(ice)
	add_child(rain)
	add_child(melee)
	add_child(weight)
	add_child(spells)
	add_child(gear)
	add_child(classes)
	add_child(crafts)
	add_child(loot)
	loot.furnish(sim)
	add_child(quests)
	add_child(guide)
	add_child(stones)
	camera.fov = 45.0
	add_child(camera)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.38
	torus.ring_segments = 6
	aim_mark.mesh = torus
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.albedo_color = Color(1.0, 0.85, 0.35)
	am.no_depth_test = true
	aim_mark.material_override = am
	aim_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aim_mark)
	self_mark.mesh = Models.flat(4.4)
	var mark := Models.shader("self_mark")
	mark.render_priority = 20
	self_mark.material_override = mark
	self_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(self_mark)
	upload_horde()
	render(1.0, 1.0)


## The ground under everything. Another one at the king's place.
func _lay_out() -> void:
	if arena:
		arena.queue_free()
		remove_child(arena)
	arena = Arena.new(sim.map, Arena.hour_of(sim), sim.throne)
	add_child(arena)
	arena.furnish(sim)
	for mm in horde:
		arena.let_in(mm.get_meta("material"))


## How dark the picture is, 0 to 1, on the way from the map to the king's place.
func veil() -> float:
	if sim.boss_arrives < INF and not sim.throne:
		return clampf(1.0 - (sim.boss_arrives - sim.time) / VEIL, 0.0, 1.0)
	return clampf(1.0 - (sim.time - crossed - 0.15) / VEIL, 0.0, 1.0) if crossed < INF else 0.0


func _missile(kind: int, mesh: Mesh, looks: Dictionary) -> void:
	var mm := Multi.make(self, mesh, Bolts.CAP, false, true, "missile")
	var mat: ShaderMaterial = mm.get_meta("material")
	mat.set_shader_parameter("kind", float(kind))
	mat.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
	for k: String in looks:
		mat.set_shader_parameter(k, looks[k])
	missiles.append(mm)


func upload_horde() -> void:
	for t in Horde.TYPES:
		if sim.horde.count[t] > 0:
			horde[t].buffer = sim.horde.buffers[t]
		horde[t].visible_instance_count = sim.horde.count[t]


func after_tick() -> void:
	if sim.throne and not arena.throne:
		crossed = sim.time
		_lay_out()
		arena.storm = 1.0
		_slip = Vector3.ZERO
	if sim.step % 2 == 0:
		upload_horde()
	sides.eye = eye()
	_listen()
	var flying := _whose(sim.bolts.buffer)
	for mm in missiles:
		mm.buffer = flying
		mm.visible_instance_count = sim.bolts.count
	if sim.gems.dirty:
		for mm in gems:
			mm.buffer = sim.gems.buffer
			mm.visible_instance_count = sim.gems.count
		sim.gems.dirty = false
	for i in heroes.size():
		heroes[i].motion.won = sim.victory_at < INF
		var me := sim.players[i]
		heroes[i].motion.helping = me.alive and not me.moving and sim.players.any(func(o: PlayerState) -> bool:
				return not o.alive and not o.gone and o.pos.distance_to(me.pos) < Party.REVIVE_RADIUS)
		if sim.players[i].hero == Hero.PALADIN:
			heroes[i].unarmed = _flies(i)
		heroes[i].hushed = sides.hides(i)
		heroes[i].after_tick(sim.players[i], sim.hurt[i])
		if heroes[i].motion.hold > 0.0 and heroes[i].motion.shot == 0.0:
			heroes[i].motion.bites = _bites(i)
	blasts.begin(sim.horde.now, sim.players[eye()].pos)
	for i in sim.players.size():                      # dust, or snow, off their heels
		var p := sim.players[i]
		if p.alive and p.moving and (sim.step + i * 5) % 13 == 0 and p.pos.distance_to(blasts.focus) < Blasts.SEEN:
			var back := (p.prev_pos - p.pos).normalized()
			var foot := p.pos + back * 0.35 + back.orthogonal() * (0.16 if sim.step % 2 == 0 else -0.16)
			for n in 2:
				blasts.puff(Vector3(foot.x, 0.06, foot.y), Vector3(back.x * randf_range(0.6, 1.6), randf_range(0.4, 1.0), back.y * randf_range(0.6, 1.6)), 0.05, randf_range(0.13, 0.22), randf_range(0.3, 0.45), Blasts.FROST if sim.map == Maps.VAULT else Blasts.DUST, 24.0)
	_fallen_giants()
	effects.after_tick(sim)
	melee.after_tick(sim, heroes)
	effects.shake = maxf(effects.shake, gear.after_tick(sim, effects))
	weight.after_tick(sim, heroes, eye(), loud())
	spells.after_tick(sim, heroes)
	classes.after_tick(sim)
	crafts.after_tick(sim)
	loot.after_tick(sim, effects, gear)
	effects.shake = maxf(effects.shake, maxf(boss_view.after_tick(sim), ice.after_tick(sim)))
	hazards.after_tick(sim)
	rites.after_tick(sim)
	stones.local_slot = local_slot
	stones.after_tick(sim)
	blasts.flush()
	if sim.news.has(&"boss_here"):
		var king: ShaderMaterial = horde[EnemyTypes.BOSS].get_meta("material")
		king.set_shader_parameter("arrived", sim.horde.now)
		king.set_shader_parameter("manner", MANNERS[sim.map])
	if sim.news.has(&"boss_furious"):
		(horde[EnemyTypes.BOSS].get_meta("material") as ShaderMaterial).set_shader_parameter("rim", 0.9)


## How loud the fight is, 0 to 1: blows, explosions and missiles. The louder, the softer every effect is drawn
## (calm.gdshaderinc), slowly enough that nobody sees it happen.
func _listen() -> void:
	var flying := sim.bolts.count
	if not sides.off.is_empty():
		for i in sim.bolts.count:
			flying -= int(sides.hides(sim.bolts.by[i]))
	var now := sim.horde.hits.size() * 0.2 + (sides.seen(sim.bursts) + sides.seen(sim.zaps) + sides.seen(sim.impacts)) * 3.0 + flying * 0.04
	if sim.boss:                                # few blows, but everybody throws all he has at one spot, and the king's warnings have to be read
		now = maxf(now, 4.5 + 1.5 * sim.party())
	rush = lerpf(rush, now, 1.0 / 120.0)


func loud() -> float:
	return smoothstep(1.5, 12.0, rush)


## Marks the missiles of friends in what the cards draw, so that my own stand out. Those I do not want to see get a kind
## that no mesh draws, and the shards of a flint one of their own.
func _whose(buffer: PackedFloat32Array) -> PackedFloat32Array:
	var flint := sim.bolts.from.find(_flint) >= 0           # also what flew last time, which costs nothing but the look
	if sim.players.size() > 1 or flint:
		buffer = buffer.duplicate()             # packed arrays are handed over as they are, and the rules go on using this one
	if flint:
		for i in sim.bolts.count:
			if sim.bolts.from[i] == _flint:
				buffer[i * 16 + 15] = StoneView.FLINT
	if sim.players.size() > 1:
		var me := eye()
		for i in sim.bolts.count:
			if sim.bolts.by[i] != me:
				buffer[i * 16 + 14] += 4.0
				if sides.hides(sim.bolts.by[i]):
					buffer[i * 16 + 15] = -9.0
	return buffer


## Did he hit anybody near him in this tick? A weapon that went through the air does not stand still in it.
func _bites(slot: int) -> bool:
	var h := sim.horde.hits
	for k in range(0, h.size(), 5):
		if int(h[k + 4]) == slot and Vector2(h[k], h[k + 1]).distance_to(sim.players[slot].pos) < 8.0:
			return true
	return false


## Is the shield of this paladin on its way?
func _flies(slot: int) -> bool:
	for i in sim.bolts.count:
		if sim.bolts.by[i] == slot and sim.bolts.returning[i] > 0 and int(sim.bolts.buffer[i * 16 + 15]) == Bolts.SHIELD:
			return true
	return false


## Elites and the black knight do not just lie down.
func _fallen_giants() -> void:
	var d := sim.horde.deaths
	for i in range(0, d.size(), 4):
		var type := int(d[i + 2])
		if type == EnemyTypes.ELITE or type == EnemyTypes.WARLORD:
			blasts.burst(Vector2(d[i], d[i + 1]), 3.4 if type == EnemyTypes.ELITE else 5.0, Blasts.DUST, 1.0, true)         # dust, and not red: nobody has to run from the dead


# --- watching friends while I am down --------------------------------------------------------------

## Whose surroundings are on the screen: mine, or while I am down those of the friend I chose.
func eye() -> int:
	var me := sim.players[local_slot]
	if me.alive or not can_watch(watched) or me.returns_in < HOME_EARLY or (1.0 - me.revive) * Party.REVIVE_SECONDS < HOME_EARLY:
		return local_slot
	return watched


func can_watch(slot: int) -> bool:
	return slot >= 0 and slot != local_slot and slot < sim.players.size() and sim.players[slot].alive and not sim.players[slot].gone


## The next friend who still stands. Not in the moment I fall: that click was meant for something else.
func watch_next() -> void:
	if sim.players[local_slot].alive or down_for < 0.4 or sim.phase != RunSim.Phase.PLAYING:
		return
	var from := watched if watched >= 0 else local_slot
	for k in range(1, sim.players.size() + 1):
		var slot := (from + k) % sim.players.size()
		if can_watch(slot):
			watched = slot
			return


func watch_me() -> void:
	watched = -1


## Whoever I watch may fall too: then it goes on to the next one.
func _keep_watching(dt: float) -> void:
	if sim.players[local_slot].alive:
		watched = -1
		down_for = 0.0
		return
	down_for += dt
	if watched >= 0 and not can_watch(watched):
		var was := watched
		watch_next()
		if watched == was:
			watched = -1


## `fraction` is how far we are between two 60 Hz ticks; 1 while the run is paused.
func render(fraction: float, dt: float) -> void:
	var half := clampf((float(sim.step % 2) + fraction) * 0.5, 0.0, 1.0)
	if sim.phase != RunSim.Phase.PLAYING:
		half = 1.0
	RenderingServer.global_shader_parameter_set("tick_alpha", fraction)
	RenderingServer.global_shader_parameter_set("horde_alpha", half)
	RenderingServer.global_shader_parameter_set("horde_time", lerpf(sim.horde.prev_now, sim.horde.now, half))
	for i in heroes.size():
		var p := sim.players[i]
		var ready := p.alive and (not p.auto_aim or sim.horde.nearest(p.pos, p.aim_range + 1.5) >= 0)
		var paused := sim.phase == RunSim.Phase.CHOOSING or frozen
		heroes[i].render(p, fraction, ready, 0.0 if paused else dt)
		heroes[i].show_help(p, sim.players.size() > 1 and sim.phase == RunSim.Phase.PLAYING)
	_lead = _lead.lerp(lead, 1.0 - exp(-25.0 * dt))
	heroes[local_slot].position += Vector3(_lead.x, 0, _lead.y)
	_keep_watching(dt)
	var seen := eye()
	if seen != _eye and _eye < heroes.size():
		_slip += heroes[_eye].position - heroes[seen].position
		_eye = seen
	_slip *= exp(-7.0 * dt)
	var focus := heroes[seen].position + _slip
	melee.render(heroes, dt)
	var time := sim.time - RunSim.TICK * (1.0 - fraction)
	blasts.render(dt)
	weight.render(dt)
	spells.render(sim, heroes, dt)
	effects.render(time, dt)
	boss_view.render(sim, time)
	hazards.render(sim, fraction, time)
	rites.render(sim, heroes, seen, fraction, time, dt)
	ice.render(dt)
	rain.render(sim, time)
	gear.render(sim, heroes, fraction, time, dt)
	classes.render(sim, heroes, time)
	crafts.render(sim, heroes, time)
	loot.render(sim, fraction, time)
	quests.render(sim, seen, heroes[seen].position, fraction, time, dt)
	guide.render(sim, fraction, dt)
	arena.render(sim, focus, time, dt)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.22 * effects.shake * effects.shake * lerpf(1.0, 0.4, loud())
	jolt += weight.jolt()
	camera.position = focus + CAMERA_OFFSET * zoom + jolt
	camera.look_at(focus + Vector3(0, 0.6, 0) + jolt)
	_keep_clear(heroes[seen].position)
	var seen_one := sim.players[seen]
	self_mark.visible = seen_one.alive and sim.victory_at == INF
	self_mark.position = heroes[seen].position + Vector3(0, 0.05, 0)
	self_mark.set_instance_shader_parameter("tint", HeroInfo.glow(seen_one.hero))
	self_mark.set_instance_shader_parameter("yaw", seen_one.facing)
	self_mark.set_instance_shader_parameter("strength", lerpf(0.3, 1.0, loud()))
	for i in heroes.size():                  # and he shines a little more than the others
		heroes[i].material.set_shader_parameter("rim", 0.75 + (0.75 * loud() if i == seen else 0.0))
		heroes[i].material.set_shader_parameter("shine", 0.16 + (0.3 * loud() if i == seen else 0.0))
	stones.render(sim, heroes, time)


## Tells every effect where my own hero stands on the screen and how much is going on, see calm.gdshaderinc.
func _keep_clear(here: Vector3) -> void:
	var room := get_viewport().get_visible_rect().size
	var at := camera.unproject_position(here + Vector3(0, 0.9, 0)) / room
	RenderingServer.global_shader_parameter_set("fray", Vector4(at.x, at.y, loud(), room.x / maxf(room.y, 1.0)))


## Where the mouse points in the arena, slightly above the ground so bodies are easy to hit.
func mouse_point() -> Vector2:
	return point_at(get_viewport().get_mouse_position())


func point_at(m: Vector2) -> Vector2:
	var from := camera.project_ray_origin(m)
	var dir := camera.project_ray_normal(m)
	if dir.y > -0.01:
		return sim.players[local_slot].pos
	var hit := from + dir * ((0.5 - from.y) / dir.y)
	return Vector2(hit.x, hit.z)
