class_name EnemyShots
extends RefCounted
## What flies at the players: the casters' dark bolts and the boss's bone shards.

const CAP := 260
const LIFE := 4.5
const GRAZE_SECONDS := 0.4
const GRAZE := 0.2
const RADIUS := 0.42

var count := 0
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var left := PackedFloat32Array()
var harm := PackedFloat32Array()
var royal := PackedByteArray()          ## thrown by the king
var buffer := PackedFloat32Array()


func _init() -> void:
	pos.resize(CAP)
	vel.resize(CAP)
	left.resize(CAP)
	harm.resize(CAP)
	royal.resize(CAP)
	buffer.resize(CAP * 16)


## kind: 0 bone, 1 dark magic
func throw(from: Vector2, velocity: Vector2, damage: float, kind: int, by_king := false) -> void:
	if count >= CAP:
		return
	pos[count] = from
	vel[count] = velocity
	left[count] = LIFE
	harm[count] = damage
	royal[count] = 1 if by_king else 0
	buffer[count * 16 + 14] = float(kind)
	buffer[count * 16 + 15] = 1.0
	_write(count, from)
	count += 1


func tick(sim: RunSim) -> void:
	var forts := sim.zones.filter(func(z: Dictionary) -> bool: return z["kind"] == &"fort")
	var i := count - 1
	while i >= 0:
		var old := pos[i]
		pos[i] = old + vel[i] * RunSim.TICK
		left[i] -= RunSim.TICK
		var gone := left[i] <= 0.0
		for z: Dictionary in forts:
			gone = gone or pos[i].distance_to(z["at"]) < float(z["radius"])
		for slot in sim.players.size():
			var p := sim.players[slot]
			if p.alive and not gone and p.pos.distance_to(pos[i]) < RADIUS + PlayerState.RADIUS:
				# Right at his feet a whole fan of a king's would strike in the same moment: the first counts, the rest graze.
				var grazes := royal[i] == 1 and sim.time < p.shot_until
				if royal[i] == 1 and not grazes:
					p.shot_until = sim.time + GRAZE_SECONDS
				sim.hurt_player(slot, harm[i] * (GRAZE if grazes else 1.0), false, &"boss" if royal[i] == 1 else &"caster")
				gone = true
		if gone:
			count -= 1
			pos[i] = pos[count]
			vel[i] = vel[count]
			left[i] = left[count]
			harm[i] = harm[count]
			royal[i] = royal[count]
			for o in 16:
				buffer[i * 16 + o] = buffer[count * 16 + o]
		else:
			_write(i, old)
		i -= 1


func _write(i: int, old: Vector2) -> void:
	var k := i * 16
	var d := vel[i].normalized()
	buffer[k] = d.y
	buffer[k + 2] = d.x
	buffer[k + 3] = pos[i].x
	buffer[k + 5] = 1.0
	buffer[k + 7] = 1.0
	buffer[k + 8] = -d.x
	buffer[k + 10] = d.y
	buffer[k + 11] = pos[i].y
	buffer[k + 12] = old.x - pos[i].x
	buffer[k + 13] = old.y - pos[i].y
