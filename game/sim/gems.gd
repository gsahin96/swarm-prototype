class_name Gems
extends RefCounted
## XP crystals on the ground. When the pool is full, new drops merge into old ones.

const CAP := 600

var count := 0
var pos := PackedVector2Array()
var value := PackedInt32Array()
var owner := PackedInt32Array()         ## player slot it is flying to, or -1
var pull := PackedFloat32Array()        ## current flying speed
var buffer := PackedFloat32Array()
var dirty := true
var picked := PackedInt32Array([0, 0, 0, 0, 0])      ## crystals per player this tick
var _merge_at := 0


func _init() -> void:
	pos.resize(CAP)
	value.resize(CAP)
	owner.resize(CAP)
	pull.resize(CAP)
	buffer.resize(CAP * 16)


func drop(at: Vector2, xp: int) -> void:
	if count >= CAP:
		_merge_at = (_merge_at + 1) % CAP
		value[_merge_at] += xp
		_write(_merge_at, pos[_merge_at])
		return
	pos[count] = at
	value[count] = xp
	owner[count] = -1
	pull[count] = 6.0
	_write(count, at)
	count += 1


## Moves flying crystals and returns the XP picked up this tick.
func tick(dt: float, players: Array[PlayerState]) -> int:
	var gained := 0
	picked.fill(0)
	var i := count - 1
	while i >= 0:
		var old := pos[i]
		if owner[i] < 0:
			for s in players.size():
				var p := players[s]
				if p.alive and old.distance_squared_to(p.pos) < p.pickup * p.pickup:
					owner[i] = s
		if owner[i] >= 0:
			var p := players[owner[i]]
			pull[i] += 40.0 * dt
			var to := p.pos - old
			var stride := pull[i] * dt
			if not p.alive:
				owner[i] = -1
			elif to.length() < stride + 0.4:
				gained += value[i]
				picked[owner[i]] += 1
				_remove(i)
			else:
				pos[i] = old + to.normalized() * stride
				_write(i, old)
		i -= 1
	return gained


func _remove(i: int) -> void:
	count -= 1
	dirty = true
	if i == count:
		return
	pos[i] = pos[count]
	value[i] = value[count]
	owner[i] = owner[count]
	pull[i] = pull[count]
	for o in 16:
		buffer[i * 16 + o] = buffer[count * 16 + o]


func _write(i: int, old: Vector2) -> void:
	var k := i * 16
	var size := 1.0 if value[i] < 4 else (1.5 if value[i] < 20 else 2.2)
	buffer[k] = size
	buffer[k + 3] = pos[i].x
	buffer[k + 5] = size
	buffer[k + 7] = 0.35 * size
	buffer[k + 10] = size
	buffer[k + 11] = pos[i].y
	buffer[k + 12] = old.x - pos[i].x
	buffer[k + 13] = old.y - pos[i].y
	buffer[k + 14] = 0.0 if value[i] < 4 else (0.5 if value[i] < 20 else 1.0)
	dirty = true
