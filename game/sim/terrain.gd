class_name Terrain
extends RefCounted
## Rocks, pillars and ruins of a map: circles nobody walks through. Missiles fly over them and dashes cross them.
## Every grid cell of the horde knows the one rock that is nearest to it, so asking costs almost nothing.

const GAP := 5.6                ## between two rocks, wide enough for a giant
const KEEP_FREE := 6.5          ## around the middle, fountains and great structures

var rocks: Array[Vector3] = []          ## x, z, radius: first the loose ones, then what belongs to the map's places
var loose := 0                          ## how many of them lie around by chance
var cells := PackedInt32Array()         ## index into rocks, or -1


func _init(map := 0, keep_free: Array = []) -> void:
	cells.resize(Horde.GRID * Horde.GRID)
	cells.fill(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + map * 17
	var wanted: int = Maps.LIST[map]["rocks"]
	for attempt in 600:
		if rocks.size() >= wanted:
			break
		var r := rng.randf_range(1.2, 2.5)
		var at := Vector2(rng.randf_range(-43.0, 43.0), rng.randf_range(-43.0, 43.0))
		var free := at.length() > KEEP_FREE + r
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
