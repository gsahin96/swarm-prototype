class_name Bolts
extends RefCounted
## Everything players shoot: missiles and arrows.

const CAP := 400
const RADIUS := 0.3
const POWER_RADIUS := 1.0       ## giant arrows
const POWER_DAMAGE := 3.0
const SPLASH_SHARE := 0.5

var count := 0
var dealt := 0.0                        ## health removed by missiles this tick
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var life := PackedFloat32Array()
var amount := PackedFloat32Array()
var splash := PackedFloat32Array()
var pierce := PackedInt32Array()
var reach := PackedFloat32Array()
var by := PackedInt32Array()
var struck: Array[PackedInt32Array] = []
var buffer := PackedFloat32Array()
var pops := PackedFloat32Array()        ## x, z, splash radius (0 = plain hit), class; cleared by RunSim


func _init() -> void:
	pos.resize(CAP)
	vel.resize(CAP)
	life.resize(CAP)
	amount.resize(CAP)
	splash.resize(CAP)
	pierce.resize(CAP)
	reach.resize(CAP)
	by.resize(CAP)
	struck.resize(CAP)
	buffer.resize(CAP * 16)


func fire(from: Vector2, angle: float, p: PlayerState, slot: int, scale := 1.0, power := false) -> void:
	if count >= CAP:
		return
	var i := count
	count += 1
	pos[i] = from
	vel[i] = Exact.facing(angle) * p.bolt_speed
	life[i] = p.bolt_life
	amount[i] = p.bolt_damage * scale * (POWER_DAMAGE if power else 1.0)
	splash[i] = p.bolt_splash
	pierce[i] = 1000 if power else p.bolt_pierce
	reach[i] = POWER_RADIUS if power else RADIUS
	by[i] = slot
	struck[i] = PackedInt32Array()
	_write(i, from)
	buffer[i * 16 + 14] = 1.0 if power or p.flow > 0.0 else 0.0     # drawn special
	buffer[i * 16 + 15] = float(p.hero)


func tick(dt: float, horde: Horde) -> void:
	var before := horde.dealt
	var i := count - 1
	while i >= 0:
		var old := pos[i]
		pos[i] = old + vel[i] * dt
		life[i] -= dt
		var gone := life[i] <= 0.0
		var j := horde.first_hit(pos[i].x, pos[i].y, reach[i], struck[i])
		if j >= 0:
			var id := horde.uid[j]
			horde.damage(j, amount[i], vel[i] * 0.12, by[i])
			if splash[i] > 0.0:
				horde.damage_area(pos[i], splash[i], amount[i] * SPLASH_SHARE, 1.5, by[i], id)
			pops.append_array([pos[i].x, pos[i].y, splash[i], buffer[i * 16 + 15]])
			if pierce[i] > 0:
				pierce[i] -= 1
				struck[i].append(id)
			else:
				gone = true
		if gone:
			_remove(i)
		else:
			_write(i, old)
		i -= 1
	dealt = horde.dealt - before


func _remove(i: int) -> void:
	count -= 1
	if i == count:
		return
	pos[i] = pos[count]
	vel[i] = vel[count]
	life[i] = life[count]
	amount[i] = amount[count]
	splash[i] = splash[count]
	pierce[i] = pierce[count]
	reach[i] = reach[count]
	by[i] = by[count]
	struck[i] = struck[count]
	for o in 16:
		buffer[i * 16 + o] = buffer[count * 16 + o]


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
