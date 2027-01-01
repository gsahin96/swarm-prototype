class_name Outline
extends RefCounted
## The edge of a map as the picture needs it: lines around the ground, short straight pieces of them for walls, the faces of
## the cliffs where the ground ends, and a picture of the distances for the shaders. The rules only know Terrain.edge().

const PIXELS := Terrain.NODES

var terrain: Terrain
var brim := 0.0                                  ## how far the visible ground reaches beyond the edge of the rules
var loops: Array[PackedVector2Array] = []        ## closed lines around the ground; the ground lies to the left of the way
var holes: Array[bool] = []                      ## true for a hole in the middle of the map
var shape: ImageTexture                          ## r: distance to the edge, g: 1 in a hole and around it


func _init(of: Terrain, beyond := 0.0) -> void:
	terrain = of
	brim = beyond
	_trace()
	_paint()


static func at_node(ix: int, iz: int) -> Vector2:
	return Vector2(ix, iz) * Terrain.STEP - Vector2(Horde.HALF, Horde.HALF)


## Marching squares: every cell the edge crosses gives a short line, and the lines are tied together by the grid edge they end on.
func _trace() -> void:
	var f := terrain.field
	var n := Terrain.NODES
	var next := {}                               # grid edge -> grid edge
	var point := {}                              # grid edge -> where it is crossed
	for iz in n - 1:
		for ix in n - 1:
			var k := iz * n + ix
			var a := f[k] - brim
			var b := f[k + 1] - brim
			var c := f[k + n + 1] - brim
			var d := f[k + n] - brim
			var kind := (1 if a < 0.0 else 0) | (2 if b < 0.0 else 0) | (4 if c < 0.0 else 0) | (8 if d < 0.0 else 0)
			if kind == 0 or kind == 15:
				continue
			var ids := [k * 2, (k + 1) * 2 + 1, (k + n) * 2, k * 2 + 1]
			if (a < 0.0) != (b < 0.0):
				point[ids[0]] = at_node(ix, iz).lerp(at_node(ix + 1, iz), a / (a - b))
			if (b < 0.0) != (c < 0.0):
				point[ids[1]] = at_node(ix + 1, iz).lerp(at_node(ix + 1, iz + 1), b / (b - c))
			if (d < 0.0) != (c < 0.0):
				point[ids[2]] = at_node(ix, iz + 1).lerp(at_node(ix + 1, iz + 1), d / (d - c))
			if (a < 0.0) != (d < 0.0):
				point[ids[3]] = at_node(ix, iz).lerp(at_node(ix, iz + 1), a / (a - d))
			var full := a + b + c + d < 0.0
			for way: Array in _ways(kind, full):
				next[ids[way[0]]] = ids[way[1]]
	while not next.is_empty():
		var start: int = next.keys()[0]
		var line := PackedVector2Array()
		var here := start
		while next.has(here):
			line.append(point[here])
			var there: int = next[here]
			next.erase(here)
			here = there
		if line.size() < 8:
			continue
		var area := 0.0
		for i in line.size():
			area += line[i].cross(line[(i + 1) % line.size()])
		loops.append(line)
		holes.append(area > 0.0)


static func _ways(kind: int, full: bool) -> Array:
	match kind:
		1: return [[3, 0]]
		2: return [[0, 1]]
		3: return [[3, 1]]
		4: return [[1, 2]]
		5: return [[3, 2], [1, 0]] if full else [[3, 0], [1, 2]]
		6: return [[0, 2]]
		7: return [[3, 2]]
		8: return [[2, 3]]
		9: return [[2, 0]]
		10: return [[0, 3], [2, 1]] if full else [[0, 1], [2, 3]]
		11: return [[2, 1]]
		12: return [[1, 3]]
		13: return [[1, 0]]
	return [[0, 3]]


func _paint() -> void:
	var n := PIXELS
	# Flood from the border: what it reaches is outside, any other place beyond the edge lies in a hole.
	var outside := PackedByteArray()
	outside.resize(n * n)
	var todo: Array[int] = []
	for i in n:
		for k: int in [i, (n - 1) * n + i, i * n, i * n + n - 1]:
			if terrain.field[k] > 0.0 and outside[k] == 0:
				outside[k] = 1
				todo.append(k)
	while not todo.is_empty():
		var k: int = todo.pop_back()
		for step: int in [-1, 1, -n, n]:
			var q := k + step
			if q >= 0 and q < n * n and absi(q % n - k % n) <= 1 and outside[q] == 0 and terrain.field[q] > 0.0:
				outside[q] = 1
				todo.append(q)
	var in_hole := PackedByteArray()
	in_hole.resize(n * n)
	for k in n * n:
		if terrain.field[k] > 0.0 and outside[k] == 0:
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					var q := k + dz * n + dx
					if q >= 0 and q < n * n:
						in_hole[q] = 1
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGH)
	for iz in n:
		for ix in n:
			var k := iz * n + ix
			img.set_pixel(ix, iz, Color(terrain.field[k], in_hole[k], 0))
	shape = ImageTexture.create_from_image(img)


## The distance to the edge anywhere, also far outside of the grid.
func out(at: Vector2) -> float:
	var held := at.clamp(Vector2(-Horde.HALF, -Horde.HALF), Vector2(Horde.HALF - 0.1, Horde.HALF - 0.1))
	return terrain.edge(held) + at.distance_to(held)


## Straight pieces [from, to, outward] along the edge, none longer than `long`, none further than `loose` from it.
func chords(long := 9.0, loose := 0.5) -> Array[Array]:
	var found: Array[Array] = []
	for no in loops.size():
		var line := loops[no]
		var n := line.size()
		# Begin at the sharpest corner, so that corners stay corners.
		var first := 0
		var bend := 2.0
		for i in n:
			var turn := (line[i] - line[(i + n - 3) % n]).normalized().dot((line[(i + 3) % n] - line[i]).normalized())
			if turn < bend:
				bend = turn
				first = i
		var round_ := PackedVector2Array()
		for i in n + 1:
			round_.append(line[(first + i) % n])
		var middle := n / 2
		_split(round_, 0, middle, long, loose, found, holes[no])
		_split(round_, middle, n, long, loose, found, holes[no])
	return found


func _split(line: PackedVector2Array, from: int, to: int, long: float, loose: float, found: Array[Array], hole: bool) -> void:
	var a := line[from]
	var b := line[to]
	var far := 0.0
	var at := (from + to) / 2
	for i in range(from + 1, to):
		var d := line[i].distance_to(Geometry2D.get_closest_point_to_segment(line[i], a, b))
		if d > far:
			far = d
			if d > loose:
				at = i
	if to - from > 2 and (far > loose or a.distance_to(b) > long):
		_split(line, from, at, long, loose, found, hole)
		_split(line, at, to, long, loose, found, hole)
	elif a.distance_to(b) > 0.05:
		var way := (b - a).normalized()
		found.append([a, b, Vector2(-way.y, way.x), hole])


## The faces under the edge, from the ground down to `deep`, drawn in by `taper` metres at the bottom; and a rim of stone on top.
## UV: metres along and down. Colour: r = how far down (0..1), g = 1 on the rim, b = a number of its own for every stretch.
func cliff(deep: float, taper: float, ragged: float, only_holes := false) -> ArrayMesh:
	var rows := [0.0, 0.12, 0.35, 0.65, 1.0]
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for no in loops.size():
		if only_holes and not holes[no]:
			continue
		var line := loops[no]
		var n := line.size()
		var along := 0.0
		for i in n + 1:
			var p := line[i % n]
			var way := (line[(i + 1) % n] - line[(i + n - 1) % n]).normalized()
			var outward := Vector2(-way.y, way.x)
			# The rim: a flat band that hides where the floor is cut off.
			for k in 2:
				var q := p + outward * (0.16 if k == 1 else -0.5)
				st.set_normal(Vector3(outward.x * 0.25 * k, 1, outward.y * 0.25 * k).normalized())
				st.set_uv(Vector2(along, 0.66 * k))
				st.set_color(Color(0, 1, 0))
				st.add_vertex(Vector3(q.x, 0.1, q.y))
			for r in rows.size():
				var t: float = rows[r]
				var wild := noise.get_noise_2d(p.x * 2.0 + r * 31.0, p.y * 2.0) * ragged * t
				var q := p + outward * (0.16 - taper * t * t + wild)
				st.set_normal(Vector3(outward.x, -0.25 * taper / maxf(deep, 1.0), outward.y).normalized())
				st.set_uv(Vector2(along, deep * t))
				st.set_color(Color(t, 0, 0))
				st.add_vertex(Vector3(q.x, 0.1 - deep * t, q.y))
			if i < n:
				var w := 2 + rows.size()
				var a := base + i * w
				for pair: Vector2i in [Vector2i(0, 1)] + Array(range(2, w - 1)).map(func(v: int) -> Vector2i: return Vector2i(v, v + 1)):
					for v: int in [a + pair.x, a + pair.y, a + w + pair.x, a + w + pair.x, a + pair.y, a + w + pair.y]:
						st.add_index(v)
			along += p.distance_to(line[(i + 1) % n])
		base += (n + 1) * (2 + rows.size())
	return st.commit() if base > 0 else null
