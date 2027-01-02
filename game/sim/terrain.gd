class_name Terrain
extends RefCounted
## The ground of a map: its outline, and the rocks, pillars and ruins on it, circles nobody walks through. Missiles fly over
## both, dashes cross both. The horde comes from beyond the outline and does not care about it.
## The outline (Maps.SHAPES) is asked as a grid of distances, worked out once per map: below 0 inside, above 0 outside.
## Every grid cell of the horde knows the one rock that is nearest to it, so asking costs almost nothing.

const GAP := 5.6                ## between two rocks, wide enough for a giant
const KEEP_FREE := 6.5          ## around the start, wells and great structures
const NODES := 129              ## of the distance grid along one side
const STEP := 0.9               ## metres between two of them
const GATE_NEAR := 3.0          ## the horde appears this far beyond the edge, and up to
const GATE_FAR := 6.5

var rocks: Array[Vector3] = []          ## x, z, radius: first the loose ones, then what belongs to the map's places
var loose := 0                          ## how many of them lie around by chance
var cells := PackedInt32Array()         ## index into rocks, or -1
var map := 0
var throne := false                     ## the place of the king, not the map
var field := PackedFloat32Array()       ## distance to the edge, NODES x NODES
var gates := PackedVector2Array()       ## where the horde comes from, in order around the middle

static var _fields := {}                ## map, and map + 100 for its throne: the same for everyone, so kept
static var _gates := {}


func _init(which := 0, keep_free: Array = [], at_throne := false) -> void:
	map = which
	throne = at_throne
	_measure()
	cells.resize(Horde.GRID * Horde.GRID)
	cells.fill(-1)
	if throne:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + map * 17
	var wanted: int = Maps.LIST[map]["rocks"]
	for attempt in 900:
		if rocks.size() >= wanted:
			break
		var r := rng.randf_range(1.2, 2.5)
		var at := Vector2(rng.randf_range(-46.0, 46.0), rng.randf_range(-46.0, 46.0))
		var free := edge(at) < -r - 3.6 and at.distance_to(Maps.HOMES[map]) > KEEP_FREE + r
		for spot: Vector2 in keep_free:
			free = free and at.distance_to(spot) > KEEP_FREE + r
		for site: Dictionary in Maps.SITES[map]:
			free = free and (site["stones"].is_empty() or at.distance_to(site["at"]) > Maps.SITE_WIDE + r + GAP * 0.5)
		for other in rocks:
			free = free and at.distance_to(Vector2(other.x, other.y)) > other.z + r + GAP
		if free:
			_add(Vector3(at.x, at.y, r))
	loose = rocks.size()
	for site: Dictionary in Maps.SITES[map]:
		for stone: Vector3 in site["stones"]:
			_add(Vector3(site["at"].x + stone.x, site["at"].y + stone.y, stone.z))


# --- the outline --------------------------------------------------------------------------------

func _measure() -> void:
	var id := map + (100 if throne else 0)
	if not _fields.has(id):
		_fields[id] = _grid(Maps.THRONES[map] if throne else Maps.SHAPES[map])
		_gates[id] = _ways_in(_fields[id])
	field = _fields[id]
	gates = _gates[id]


static func _grid(pieces: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(NODES * NODES)
	out.fill(1e6)
	for piece: Array in pieces:
		for iz in NODES:
			var z := iz * STEP - Horde.HALF
			for ix in NODES:
				var d := _far(piece, ix * STEP - Horde.HALF, z)
				var k := iz * NODES + ix
				out[k] = minf(out[k], d)
	return out


## Signed distance to one piece, below 0 inside.
static func _far(piece: Array, x: float, z: float) -> float:
	match int(piece[0]):
		Maps.DISC:
			var dx: float = x - piece[1]
			var dz: float = z - piece[2]
			return sqrt(dx * dx + dz * dz) - piece[3]
		Maps.BOX:
			var qx: float = absf(x - piece[1]) - piece[3]
			var qz: float = absf(z - piece[2]) - piece[4]
			var ox := maxf(qx, 0.0)
			var oz := maxf(qz, 0.0)
			return sqrt(ox * ox + oz * oz) + minf(maxf(qx, qz), 0.0)
		Maps.BAR:
			var bx: float = piece[3] - piece[1]
			var bz: float = piece[4] - piece[2]
			var ax: float = x - piece[1]
			var az: float = z - piece[2]
			var t := clampf((ax * bx + az * bz) / (bx * bx + bz * bz), 0.0, 1.0)
			ax -= bx * t
			az -= bz * t
			return sqrt(ax * ax + az * az) - piece[5]
	var points: Array = piece[1]
	var n := points.size() / 2
	var best := INF
	var inside := false
	var j := n - 1
	for i in n:
		var px: float = points[i * 2]
		var pz: float = points[i * 2 + 1]
		var ex: float = points[j * 2] - px
		var ez: float = points[j * 2 + 1] - pz
		var wx := x - px
		var wz := z - pz
		var t := clampf((wx * ex + wz * ez) / (ex * ex + ez * ez), 0.0, 1.0)
		var cx := wx - ex * t
		var cz := wz - ez * t
		best = minf(best, cx * cx + cz * cz)
		if (pz > z) != (pz + ez > z) and x < ex * (z - pz) / ez + px:
			inside = not inside
		j = i
	return -sqrt(best) if inside else sqrt(best)


## Places a little way out, sorted around the middle. No map has a hole, so all of them lie around the outside of it.
static func _ways_in(grid: PackedFloat32Array) -> PackedVector2Array:
	var found: Array[Vector2] = []
	for iz in range(1, NODES - 1, 2):
		for ix in range(1, NODES - 1, 2):
			var d := grid[iz * NODES + ix]
			if d > GATE_NEAR and d < GATE_FAR:
				var at := Vector2(ix * STEP - Horde.HALF, iz * STEP - Horde.HALF)
				if absf(at.x) < Horde.LIMIT and absf(at.y) < Horde.LIMIT:
					found.append(at)
	found.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		var one := Exact.atan2_of(a.y, a.x)
		var two := Exact.atan2_of(b.y, b.x)
		return one < two if one != two else a.length_squared() < b.length_squared())
	return PackedVector2Array(found)


## How far this place lies from the edge: below 0 on the map, above 0 beyond it.
func edge(at: Vector2) -> float:
	var fx := clampf((at.x + Horde.HALF) / STEP, 0.0, NODES - 1.001)
	var fz := clampf((at.y + Horde.HALF) / STEP, 0.0, NODES - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix
	fz -= iz
	var k := iz * NODES + ix
	var f := field
	return (f[k] * (1.0 - fx) + f[k + 1] * fx) * (1.0 - fz) + (f[k + NODES] * (1.0 - fx) + f[k + NODES + 1] * fx) * fz


## The way straight out, a metre long.
func outwards(at: Vector2) -> Vector2:
	var way := Vector2(edge(at + Vector2(0.5, 0)) - edge(at - Vector2(0.5, 0)), edge(at + Vector2(0, 0.5)) - edge(at - Vector2(0, 0.5)))
	return way.normalized() if way.length_squared() > 1e-6 else Vector2.RIGHT


## `at`, or the nearest place that is at least `room` metres away from the edge.
func keep(at: Vector2, room: float) -> Vector2:
	for n in 8:
		var over := edge(at) + room
		if over <= 0.0:
			break
		at -= outwards(at) * (over + 0.02)
	return at


## `at`, or the nearest place that is at least `far` metres beyond the edge.
func beyond(at: Vector2, far: float) -> Vector2:
	for n in 8:
		var short := far - edge(at)
		if short <= 0.0:
			break
		at += outwards(at) * (short + 0.02)
	return at


# --- rocks --------------------------------------------------------------------------------------

func _add(rock: Vector3) -> void:
	var span := rock.z + 1.6
	for cz in range(int((rock.y - span + Horde.HALF) / Horde.CELL), int((rock.y + span + Horde.HALF) / Horde.CELL) + 1):
		for cx in range(int((rock.x - span + Horde.HALF) / Horde.CELL), int((rock.x + span + Horde.HALF) / Horde.CELL) + 1):
			if cx < 0 or cz < 0 or cx >= Horde.GRID or cz >= Horde.GRID:
				continue
			var c := cz * Horde.GRID + cx
			var middle := Vector2(cx + 0.5, cz + 0.5) * Horde.CELL - Vector2(Horde.HALF, Horde.HALF)
			if cells[c] >= 0:
				var other := rocks[cells[c]]
				if middle.distance_to(Vector2(other.x, other.y)) - other.z < middle.distance_to(Vector2(rock.x, rock.y)) - rock.z:
					continue
			cells[c] = rocks.size()
	rocks.append(rock)


## `at` moved out of any rock it is in, for a body of this radius.
func push(at: Vector2, body: float) -> Vector2:
	var c := int((at.y + Horde.HALF) / Horde.CELL) * Horde.GRID + int((at.x + Horde.HALF) / Horde.CELL)
	if c < 0 or c >= cells.size() or cells[c] < 0:
		return at
	var rock := rocks[cells[c]]
	var way := at - Vector2(rock.x, rock.y)
	var far := way.length()
	if far >= rock.z + body:
		return at
	return Vector2(rock.x, rock.y) + (way / far if far > 0.01 else Vector2.RIGHT) * (rock.z + body)


## Somewhere to stand: on the map, `room` from its edge, and not in a rock.
func settle(at: Vector2, room: float, body := 0.5) -> Vector2:
	return keep(push(keep(at, room), body), minf(room, 0.5))
