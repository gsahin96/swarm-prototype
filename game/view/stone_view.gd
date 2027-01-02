class_name StoneView
extends Node3D
## What the stones in E and R look like: a small accent in the tone of each when it helps, and the moment a new one falls.
## The small things are motes and rings, two draw calls that move by themselves on the graphics card. What the rules do anyway is
## drawn where its like is drawn: the fire of the ruby and the whirl of the opal by GearView, the shards of the flint among the
## missiles of RunView.

enum { GLINT, BUBBLE, CHIP, SOFT }              ## shapes of motes, see mote.gdshader
enum { LINE, FROST, STARRY, CLOSING }           ## and of rings, see stonering.gdshader

const MOTES := 300
const RINGS := 40
const STRIDE := 16
const BIG := 1.6                                ## they are seen from twenty metres
const FLINT := Bolts.KINDS                      ## what the shards are among the missiles: the rules send them as the exile's
## Red is the enemies' alone (Sides), so what glows for a red stone is golden or violet. The picture of the stone stays as it is.
const LIGHTS := {&"ruby": Color(1.0, 0.72, 0.2), &"tigereye": Color(1.0, 0.75, 0.25), &"garnet": Color(0.66, 0.36, 0.95), &"bloodstone": Color(0.62, 0.3, 1.0), &"coral": Color(1.0, 0.76, 0.34), &"obsidian": Color(0.56, 0.5, 0.86), &"onyx": Color(0.44, 0.45, 0.54)}
const FAINT := 0.5                              ## how much of it is left when it is a friend's

# A stone that falls: out of the giant, a while in the air, then to whoever it belongs to. In seconds of the run, so it waits
# while cards are on the table, and is over before the three seconds are that a king takes to die.
const HOP := 0.5
const HOVER := 1.2
const FLY := 0.45
const NEXT := 0.14                              ## between two of the same player
const LATE := 0.3                               ## after a king, who goes down in a fire of his own
const HIGH := 2.5
const WIDE := 4.6                               ## the quad; the stone is a little less than half of it
const AWAY := 2.3                               ## it does not hang right over my own hero
const SEEN := Vector4(-11.0, 11.0, -7.0, 4.0)   ## metres around him: from further off it comes flying into the picture

var blasts: Blasts
var sides: Sides
var motes: MultiMesh
var rings: MultiMesh
var bands: Array[MeshInstance3D] = []           ## jade around the feet, one for each player
var sheens: Array[MeshInstance3D] = []          ## mother-of-pearl
var sheen_born := PackedFloat32Array()
var sheen_pale := PackedFloat32Array()
var gems: Array[MeshInstance3D] = []
var beams: Array[MeshInstance3D] = []
var falling: Array[Dictionary] = []             ## gem, beam (-1 none), id, slot, from, rest, born, big
var local_slot := 0
var homes := PackedVector3Array()
var now := 0.0                                  ## as the shaders count
var _mote_buf := PackedFloat32Array()
var _ring_buf := PackedFloat32Array()
var _mote_at := 0
var _ring_at := 0
var _dirty := [true, true]
var _casts := PackedInt32Array()
var _ult_wait := PackedFloat32Array()
var _grown := PackedFloat32Array()
var _told := {}                                 ## slot * 2 + part: amber or bloodstone has already said this time that it works
var _last_id := 0
var _keen := PackedFloat32Array()

static var _pictures := {}                      ## id -> material


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	motes = Multi.make(self, quad, MOTES, true, false, "mote")
	rings = Multi.make(self, Models.flat(), RINGS, true, false, "stonering")
	(motes.get_meta("material") as ShaderMaterial).render_priority = 3
	(rings.get_meta("material") as ShaderMaterial).render_priority = 1
	_mote_buf.resize(MOTES * STRIDE)
	_ring_buf.resize(RINGS * STRIDE)
	for i in MOTES:
		_mote_buf[i * STRIDE + 2] = -1000.0
	for i in RINGS:
		_ring_buf[i * STRIDE + 1] = -1000.0
	flush()
	motes.visible_instance_count = MOTES
	rings.visible_instance_count = RINGS
	homes.resize(Party.MAX_PLAYERS)
	sheen_born.resize(Party.MAX_PLAYERS)
	sheen_born.fill(-9.0)
	sheen_pale.resize(Party.MAX_PLAYERS)
	_keen.resize(Party.MAX_PLAYERS)
	var ball := SphereMesh.new()
	ball.radius = 1.3
	ball.height = 2.6
	for i in Party.MAX_PLAYERS:
		bands.append(Models.place(self, Models.flat(3.4), Models.shader("jade"), Vector3.ZERO, false))
		sheens.append(Models.place(self, ball, Models.shader("sheen"), Vector3.ZERO, false))
	var one := QuadMesh.new()
	for i in Party.MAX_PLAYERS * 3 + 1:
		gems.append(Models.place(self, one, null, Vector3.ZERO, false))
	var column := CylinderMesh.new()
	column.top_radius = 1.0
	column.bottom_radius = 1.0
	column.height = 8.0
	column.cap_top = false
	column.cap_bottom = false
	var light := Models.shader("pillar")
	for i in 4:
		beams.append(Models.place(self, column, light, Vector3.ZERO, false))
	for m: MeshInstance3D in bands + sheens + gems + beams:
		m.visible = false


## The colour of its light: its own tone, but never red.
static func light_of(id: StringName) -> Color:
	return LIGHTS.get(id, Stones.DATA[id]["tone"])


## A long grey splinter, nose at +Z, every face a little different so that it glitters as it turns.
static func shard() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var belt := [Vector3(0.1, 0, 0.04), Vector3(0.02, 0.07, -0.02), Vector3(-0.08, 0.01, 0.05), Vector3(-0.01, -0.06, 0.0)]
	for i in 4:
		var a: Vector3 = belt[i]
		var b: Vector3 = belt[(i + 1) % 4]
		for three: Array in [[a, b, Vector3(0, 0, 0.34)], [b, a, Vector3(0.01, 0, -0.3)]]:
			st.set_normal(((three[1] - three[0]) as Vector3).cross(three[2] - three[0]).normalized())
			st.set_color(Color.from_hsv(0.62, 0.08, 0.62 + 0.1 * (i % 3)))
			for k: int in [0, 2, 1]:            # clockwise is the outside
				st.add_vertex(three[k])
	return st.commit()


static func _picture(id: StringName) -> ShaderMaterial:
	if not _pictures.has(id):
		var m := Models.shader("stone")
		m.set_shader_parameter("picture", Look.picture(id))
		m.render_priority = 12
		_pictures[id] = m
	return _pictures[id]


# --- small lights ----------------------------------------------------------------------------------

## `home` is whose body it streams to, -1 = it stays its own way.
func mote(at: Vector3, speed: Vector3, size: float, life: float, tone: Color, shape := GLINT, home := -1, delay := 0.0, heavy := 0.0) -> void:
	_write(_mote_buf, _mote_at * STRIDE, speed, Vector3(size * BIG, life, heavy), Vector3(now + delay, shape + randf() * 0.98, home), at, tone)
	_mote_at = (_mote_at + 1) % MOTES
	_dirty[0] = true


## A ring on the ground that runs from one radius to another. With `home` it stays at his feet.
func ring(at: Vector2, from: float, to: float, life: float, tone: Color, shape := LINE, home := -1, wide := 0.06) -> void:
	_write(_ring_buf, _ring_at * STRIDE, Vector3(from, to, life), Vector3(now, shape, home), Vector3(wide, 0, 0), Vector3(at.x, 0.09 + 0.002 * _ring_at, at.y), tone)
	_ring_at = (_ring_at + 1) % RINGS
	_dirty[1] = true


func _write(buf: PackedFloat32Array, k: int, a: Vector3, b: Vector3, c: Vector3, at: Vector3, tone: Color) -> void:
	for row in 3:
		buf[k + row * 4] = a[row]
		buf[k + row * 4 + 1] = b[row]
		buf[k + row * 4 + 2] = c[row]
		buf[k + row * 4 + 3] = at[row]
	var paint := tone.srgb_to_linear()
	buf[k + 12] = paint.r
	buf[k + 13] = paint.g
	buf[k + 14] = paint.b
	buf[k + 15] = tone.a


func flush() -> void:
	if _dirty[0]:
		motes.buffer = _mote_buf
	if _dirty[1]:
		rings.buffer = _ring_buf
	_dirty = [false, false]


# --- what just happened ----------------------------------------------------------------------------

func after_tick(sim: RunSim) -> void:
	now = sim.horde.now
	var n := sim.players.size()
	var fresh := _casts.size() != n             # the first look at a run that may be going on already
	if fresh:
		_casts.resize(n)
		_ult_wait.resize(n)
		_grown.resize(n)
	for slot in n:
		var p := sim.players[slot]
		for part: int in [Stones.E, Stones.R]:
			var used := p.casts > _casts[slot] if part == Stones.E else p.ult_wait > _ult_wait[slot] + 1.0
			if not used or fresh:
				continue
			_told.erase(slot * 2 + part)
			if p.stones() > 0 and not sides.hides(slot) and p.pos.distance_to(blasts.focus) < Blasts.SEEN:
				_use(sim, slot, part)
		if p.stones() > 0 and not fresh and not sides.hides(slot):
			_later(sim, slot)
		_casts[slot] = p.casts
		_ult_wait[slot] = p.ult_wait
		_grown[slot] = p.grown[0] + p.grown[1]
	for g in sim.gleams:
		if not sides.hides(g["by"]):
			_gleam(sim, g)
	for b in sim.bursts:
		if b["kind"] == &"ruby" and not sides.hides(b["by"]) and (b["at"] as Vector2).distance_to(blasts.focus) < Blasts.SEEN:
			var tone := _tone(&"ruby", b["by"])
			for k in _some(6, b["by"]):         # over the fire of GearView: glowing chips of the stone
				var way := Vector2.from_angle(k * TAU / 6.0 + randf())
				mote(Vector3(b["at"].x, 0.6, b["at"].y), Vector3(way.x * 6.5, randf_range(4.0, 6.5), way.y * 6.5), 0.2, 0.65, tone, CHIP, -1, 0.05, 13.0)
	_last_id = sim.last_id
	if not sim.stones_fell.is_empty():
		_fall(sim)
	_trail(sim)
	flush()


func _tone(id: StringName, by: int) -> Color:
	return Color(light_of(id), 1.0 if by == sides.eye else FAINT)


## Of a friend's and in light pictures there are fewer.
func _some(amount: int, by: int) -> int:
	return amount if by == sides.eye and Progress.rich else ceili(amount * 0.5)


## Somebody has used E or R: every stone in it says so once. Those that show nothing else are a glint beside him.
func _use(sim: RunSim, slot: int, part: int) -> void:
	var p := sim.players[slot]
	var here := Vector3(p.pos.x, 1.0, p.pos.y)
	for n in Stones.SLOTS:
		var id := p.sockets[(part - 1) * Stones.SLOTS + n]
		if id == &"":
			continue
		var tone := _tone(id, slot)
		var beside := here + Vector3([-0.95, 0.95, 0.0][n], [0.75, 0.75, 1.7][n], 0.2)
		match id:
			&"obsidian", &"garnet", &"moonstone", &"quartz":
				mote(beside, Vector3(0, 0.5, 0), 0.55 if slot == sides.eye else 0.4, 0.5, tone)
				for k in _some(3, slot):
					var way := Vector2.from_angle((k + randf() * 0.6) * TAU / 3.0)
					mote(beside + Vector3(way.x, way.y, 0) * 0.5, Vector3(way.x * 1.8, way.y * 1.8, 0), 0.14, 0.6, tone, GLINT, -1, 0.12)
			&"onyx":
				ring(p.pos, 2.1, 0.5, 0.45, tone, CLOSING, slot, 0.16)
				mote(here + Vector3(0, 0.5, 0.3), Vector3.ZERO, 0.5, 0.4, tone, GLINT, slot, 0.2)
			&"tigereye", &"amethyst":           # the glow that stays is in render
				for k in _some(6, slot):
					var way := Vector2.from_angle(k * TAU / 6.0)
					mote(Vector3(here.x + way.x * 0.8, 0.15, here.z + way.y * 0.8), Vector3(-way.y * 1.4, randf_range(3.2, 5.2), way.x * 1.4), 0.2, 0.6, tone, GLINT, -1, 0.03 * k)
			&"sapphire", &"lapis":
				for k in _some(6 if id == &"sapphire" or part == Stones.E else 10, slot):
					var way := Vector2.from_angle(k * 2.4 + n) * randf_range(1.9, 2.7)
					mote(Vector3(here.x + way.x, randf_range(0.3, 2.0), here.z + way.y), Vector3(-way.y, 0.6, way.x) * 0.9, 0.2, 0.62, tone, GLINT if k % 2 == 0 else SOFT, slot, 0.035 * k)
			&"flint":
				for k in _some(8, slot):        # steel on stone
					var way := Vector2.from_angle(k * TAU / 8.0 + randf())
					blasts.streak(here, Vector3(way.x * 5.0, randf_range(1.5, 4.5), way.y * 5.0), 0.05, 0.03, 0.4, 9.0, Blasts.FIRE)
				ring(p.pos, 0.5, 2.3, 0.35, tone, LINE, -1, 0.09)
			&"aquamarine", &"starstone":
				var spot := _struck(sim, slot)
				if id == &"starstone":
					var wide := float(spot[1])      # from where it would end without the stone to where it ends now
					ring(spot[0], wide / (1.0 + p.area) * (1.0 + p.area - Sockets.value(p, part, id, "share")) * 0.9, wide * 1.03, 0.9, tone, STARRY, -1, 0.08)
				else:
					ring(spot[0], float(spot[1]) * 0.35, float(spot[1]) * 0.95, 0.65, tone, FROST, -1, 0.07)


## Where it struck and how wide, as far as what the rules hand over in this tick says it; around himself otherwise.
func _struck(sim: RunSim, slot: int) -> Array:
	var best: Array = [sim.players[slot].pos, 0.0]
	for list: Array in [sim.zones, sim.rains, sim.bursts, sim.novas, sim.roars, sim.warnings]:
		for e: Dictionary in list:
			if e["by"] != slot or float(e["radius"]) <= float(best[1]) or e.get("kind") == &"ruby" or e.get("source") == &"opal" or (e.has("id") and int(e["id"]) <= _last_id):
				continue
			best = [e["at"], e["radius"]]
	return best if float(best[1]) > 1.2 else [best[0], 2.6]


## Amber and bloodstone only work when something dies or bleeds: the first time after each use it is seen to come to him.
func _later(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	for part: int in [Stones.E, Stones.R]:
		if _told.has(slot * 2 + part):
			continue
		for stone: Array in [[&"amber", p.ambered, sim.horde.deaths, 4, 3], [&"bloodstone", p.bled, sim.horde.hits, 5, 4]]:
			if float(stone[1][part - 1]) <= 0.0:
				continue
			_told[slot * 2 + part] = true
			var left := _some(4, slot)
			var list: PackedFloat32Array = stone[2]
			for i in range(0, list.size(), int(stone[3])):
				if left > 0 and int(list[i + int(stone[4])]) == slot and Vector2(list[i], list[i + 1]).distance_to(p.pos) < 14.0:
					left -= 1
					for k in 2:
						mote(Vector3(list[i], 0.9, list[i + 1]), Vector3(randf_range(-2, 2), 2.6, randf_range(-2, 2)), 0.22, 0.7, _tone(stone[0], slot), [SOFT, GLINT][k], slot, 0.07 * k + 0.04 * left)
	if p.grown[0] + p.grown[1] > _grown[slot] + 0.01:      # what is kept here is rounded
		for k in _some(6, slot):
			var way := Vector2.from_angle(k * 2.4) * randf_range(0.5, 1.0)
			mote(Vector3(p.pos.x + way.x, 0.2, p.pos.y + way.y), Vector3(way.x * 0.5, randf_range(2.4, 4.2), way.y * 0.5), randf_range(0.15, 0.3), randf_range(0.8, 1.1), _tone(&"coral", slot), BUBBLE, -1, 0.05 * k)


## A stone of `by` does this player good.
func _gleam(sim: RunSim, g: Dictionary) -> void:
	var by: int = g["by"]
	var slot: int = g["slot"]
	var at: Vector2 = g["at"]
	if at.distance_to(blasts.focus) > Blasts.SEEN:
		return
	# The rules name the emerald alone when both are in the same ability.
	var p := sim.players[by]
	var pearl: bool = g["id"] == &"pearl" or (g["id"] == &"emerald" and p.sockets.has(&"pearl") and p.shield_parts.has(&"pearl") and p.sockets.find(&"pearl") / Stones.SLOTS == p.sockets.find(&"emerald") / Stones.SLOTS)
	if g["id"] == &"emerald":
		for k in _some(8, slot):
			var way := Vector2.from_angle(k * 2.4) * randf_range(0.35, 0.95)
			mote(Vector3(at.x + way.x, randf_range(0.1, 0.5), at.y + way.y), Vector3(0, randf_range(2.6, 4.6), 0), randf_range(0.16, 0.26), randf_range(0.65, 0.95), _tone(&"emerald", by), GLINT, -1, 0.04 * k)
		ring(at, 0.5, 1.5, 0.5, _tone(&"emerald", by), LINE, slot)
	if pearl:
		sheen_born[slot] = sim.time
		sheen_pale[slot] = _tone(&"pearl", by).a


# --- a stone falls ---------------------------------------------------------------------------------

func _fall(sim: RunSim) -> void:
	var count := {}
	for s in sim.stones_fell:
		count[s["slot"]] = int(count.get(s["slot"], 0)) + 1
	var done := {}
	var late := LATE if sim.news.has(&"boss_dead") else 0.0
	for s in sim.stones_fell:
		var slot: int = s["slot"]
		var at: Vector2 = s["at"]
		var k := int(done.get(slot, 0))
		done[slot] = k + 1
		var mine := slot == local_slot
		if not mine and (at.distance_to(blasts.focus) > Blasts.SEEN or sides.hides(slot)):
			continue
		var free := gems.filter(func(m: MeshInstance3D) -> bool: return not m.visible and not falling.any(func(f: Dictionary) -> bool: return f["gem"] == m))
		if free.is_empty():
			return
		var id: StringName = s["id"]
		var gem: MeshInstance3D = free[0]
		gem.material_override = _picture(id)
		gem.set_instance_shader_parameter("tint", light_of(id))
		gem.set_instance_shader_parameter("halo", 1.0 if mine else 0.55)
		var row := (k - (int(count[slot]) - 1) * 0.5)
		var rest := at + Vector2(row * 2.6, 0.3)
		if mine:
			var off := rest - blasts.focus
			if off.length() < AWAY and absf(row) < 0.8:
				off = (off.normalized() if off.length() > 0.1 else Vector2.UP) * AWAY
			rest = blasts.focus + Vector2(clampf(off.x, SEEN.x, SEEN.y), clampf(off.y, SEEN.z, SEEN.w))
		else:
			rest = at + Vector2.from_angle(slot * TAU / 5.0 + row * 0.5) * 1.9
		falling.append({"gem": gem, "beam": beams[k] if mine and k < beams.size() and Progress.rich else null, "id": id, "slot": slot, "from": Vector3(at.x, 0.6, at.y),
				"rest": Vector3(rest.x, HIGH if mine else 1.7, rest.y), "born": sim.time + late + k * NEXT, "big": mine, "come": false})
		var tone := Color(light_of(id), 1.0 if mine else FAINT)
		for n in 9 if mine and Progress.rich else 3:
			var way := Vector2.from_angle(n * 2.4 + k)
			mote(Vector3(at.x, 0.7, at.y), Vector3(way.x * 4.5, randf_range(3.0, 7.0), way.y * 4.5), randf_range(0.18, 0.32), 0.8, tone, GLINT, -1, late + k * NEXT, 7.0)


## Sparks behind the ones that are on their way, and the moment they get there.
func _trail(sim: RunSim) -> void:
	for f in falling:
		var age := sim.time - float(f["born"]) - HOP - _hover(f)
		if age < 0.0:
			continue
		var tone := Color(light_of(f["id"]), 1.0 if f["big"] else FAINT)
		if age < FLY:
			if sim.step % (2 if f["big"] else 4) == 0:
				mote(_place(f, sim.time), Vector3(randf_range(-0.8, 0.8), randf_range(0, 0.8), randf_range(-0.8, 0.8)), 0.3 if f["big"] else 0.18, 0.45, tone, GLINT if randf() < 0.5 else SOFT)
		elif not f["come"]:
			f["come"] = true
			ring(Vector2.ZERO, 0.4, 2.2 if f["big"] else 1.2, 0.5, tone, LINE, f["slot"], 0.08)
			for n in 7 if f["big"] and Progress.rich else 3:
				var way := Vector2.from_angle(n * 2.4)
				mote(homes[f["slot"]] + Vector3(way.x * 0.3, 0, way.y * 0.3), Vector3(way.x * 3.4, randf_range(1.0, 3.4), way.y * 3.4), 0.22, 0.6, tone)


func _hover(f: Dictionary) -> float:
	return HOVER if f["big"] else HOVER * 0.5


func _place(f: Dictionary, time: float) -> Vector3:
	var age := time - float(f["born"])
	var from: Vector3 = f["from"]
	var rest: Vector3 = f["rest"]
	if age < HOP:
		var k := clampf(age / HOP, 0.0, 1.0)
		return from.lerp(rest, 1.0 - (1.0 - k) * (1.0 - k)) + Vector3(0, sin(k * PI) * (1.5 if f["big"] else 0.8), 0)
	var wait := age - HOP
	var still := rest + Vector3(0, 0.12 * sin(wait * 5.0), 0)
	var k := clampf((wait - _hover(f)) / FLY, 0.0, 1.0)
	return still.lerp(homes[f["slot"]], k * k * k) + Vector3(0, sin(k * PI) * 0.6, 0)


# --- every picture ---------------------------------------------------------------------------------

## Comes last, when everybody stands where he is drawn.
func render(sim: RunSim, heroes: Array[HeroView], time: float) -> void:
	for slot in heroes.size():
		homes[slot] = heroes[slot].position + Vector3(0, 1.1, 0)
	for mm: MultiMesh in [motes, rings]:
		(mm.get_meta("material") as ShaderMaterial).set_shader_parameter("homes", homes)
	for slot in heroes.size():
		var p := sim.players[slot]
		var shown := p.alive and not sides.hides(slot)
		var pale := 1.0 if slot == sides.eye else 0.55
		bands[slot].visible = shown and p.jade_left > 0.0
		if bands[slot].visible:
			bands[slot].position = heroes[slot].position + Vector3(0, 0.07 + 0.003 * slot, 0)
			bands[slot].set_instance_shader_parameter("strength", clampf(p.jade_left * 2.5, 0.0, 1.0) * pale)
		var age := (time - sheen_born[slot]) / 0.75
		sheens[slot].visible = shown and age >= 0.0 and age < 1.0
		if sheens[slot].visible:
			sheens[slot].position = heroes[slot].position + Vector3(0, 1.0, 0)
			sheens[slot].scale = Vector3.ONE * lerpf(1.25, 1.0, 1.0 - pow(1.0 - age, 3.0))
			sheens[slot].set_instance_shader_parameter("age", age)
			sheens[slot].set_instance_shader_parameter("strength", sheen_pale[slot])
		_glow(p, slot, heroes[slot], shown, time)
	_gems(time)


## Tiger's eye and amethyst: the edge of light every hero has turns amber or violet and stronger while they last.
func _glow(p: PlayerState, slot: int, hero: HeroView, shown: bool, time: float) -> void:
	var steel := clampf(p.keen_left[0] * 3.0, 0.0, 1.0)
	var magic := clampf(p.keen_left[1] * 3.0, 0.0, 1.0)
	var most := maxf(steel, magic) if shown else 0.0
	if most <= 0.0 and _keen[slot] <= 0.0:
		return
	_keen[slot] = most
	var base := hero.calm.lerp(Color.WHITE, 0.35)
	var tone := light_of(&"tigereye") if magic <= 0.0 else light_of(&"amethyst")
	if steel > 0.0 and magic > 0.0:             # both at once take turns
		tone = light_of(&"tigereye").lerp(light_of(&"amethyst"), smoothstep(0.3, 0.7, 0.5 + 0.5 * sin(time * 2.6)))
	var loud := 2.4 if slot == sides.eye else 1.5
	if hero.bear:                               # his fur is painted by itself; without a stone as sculpted.gdshader has it
		var fur := hero.bear.trunk.material_override as ShaderMaterial
		fur.set_shader_parameter("rim_tint", Color(0.75, 0.85, 1.0).lerp(tone, most))
		fur.set_shader_parameter("rim", lerpf(0.12, loud * 0.5, most))
	hero.material.set_shader_parameter("rim_tint", base.lerp(tone, most))
	hero.material.set_shader_parameter("rim", lerpf(hero.material.get_shader_parameter("rim"), loud, most))


func _gems(time: float) -> void:
	for beam in beams:
		beam.visible = false
	for i in range(falling.size() - 1, -1, -1):
		var f := falling[i]
		var gem: MeshInstance3D = f["gem"]
		var age := time - float(f["born"])
		var away := clampf((age - HOP - _hover(f)) / FLY, 0.0, 1.0)
		if f["come"] or age > 9.0:
			gem.visible = false
			falling.remove_at(i)
			continue
		gem.visible = age >= 0.0
		if not gem.visible:
			continue
		gem.position = _place(f, time)
		var size := (WIDE if f["big"] else WIDE * 0.42) * minf(0.35 + age * 3.2, 1.0) * lerpf(1.0, 0.35, away * away)
		gem.scale = Vector3.ONE * size
		gem.set_instance_shader_parameter("turn", -2.2 * pow(1.0 - clampf(age / HOP, 0.0, 1.0), 2.0) + 0.1 * sin(age * 4.0))
		gem.set_instance_shader_parameter("strength", 1.0)
		if f["beam"] != null:
			var beam: MeshInstance3D = f["beam"]
			var rest: Vector3 = f["rest"]
			var light := smoothstep(HOP * 0.7, HOP + 0.25, age) * (1.0 - away)
			beam.visible = light > 0.0
			beam.position = Vector3(rest.x, 4.0, rest.z)
			beam.scale = Vector3(1.05, 1, 1.05)
			beam.set_instance_shader_parameter("tint", light_of(f["id"]))
			beam.set_instance_shader_parameter("strength", light * 0.9)
