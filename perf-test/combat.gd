class_name Combat
extends RefCounted
## Projectiles, gems and damage numbers in the same array + MultiMesh style.

const MAX_SHOTS := 400
const MAX_GEMS := 500
const MAX_NUMBERS := 256
const HIT_RADIUS := 0.8

var shots := 0
var sx := PackedFloat32Array()
var sz := PackedFloat32Array()
var svx := PackedFloat32Array()
var svz := PackedFloat32Array()
var life := PackedFloat32Array()
var shot_buf := PackedFloat32Array()
var gems := 0
var gx := PackedFloat32Array()
var gz := PackedFloat32Array()
var gem_xp := PackedInt32Array()
var gem_buf := PackedFloat32Array()
var gems_dirty := true
var num_buf := PackedFloat32Array()
var num_at := 0
var numbers_dirty := true
var xp := 0


func _init() -> void:
	for a: PackedFloat32Array in [sx, sz, svx, svz, life]:
		a.resize(MAX_SHOTS)
	gx.resize(MAX_GEMS)
	gz.resize(MAX_GEMS)
	gem_xp.resize(MAX_GEMS)
	shot_buf.resize(MAX_SHOTS * 16)
	gem_buf.resize(MAX_GEMS * 16)
	num_buf.resize(MAX_NUMBERS * 16)
	for i in MAX_NUMBERS:
		num_buf[i * 16 + 13] = -10.0


func shoot(x: float, z: float, angle: float, speed: float, seconds: float) -> void:
	if shots >= MAX_SHOTS:
		return
	sx[shots] = x
	sz[shots] = z
	svx[shots] = cos(angle) * speed
	svz[shots] = sin(angle) * speed
	life[shots] = seconds
	shots += 1


func tick_shots(dt: float, sim: HordeSim, amount: float) -> void:
	var i := shots - 1
	while i >= 0:
		var ox := sx[i]
		var oz := sz[i]
		var x := ox + svx[i] * dt
		var z := oz + svz[i] * dt
		life[i] -= dt
		var j := sim.first_hit(x, z, HIT_RADIUS)
		if j >= 0:
			sim.damage(j, amount, svx[i] * 0.15, svz[i] * 0.15)
		if j >= 0 or life[i] <= 0.0:
			shots -= 1
			sx[i] = sx[shots]
			sz[i] = sz[shots]
			svx[i] = svx[shots]
			svz[i] = svz[shots]
			life[i] = life[shots]
			for o in 16:
				shot_buf[i * 16 + o] = shot_buf[shots * 16 + o]
		else:
			sx[i] = x
			sz[i] = z
			var k := i * 16
			shot_buf[k] = 1.0
			shot_buf[k + 5] = 1.0
			shot_buf[k + 10] = 1.0
			shot_buf[k + 3] = x
			shot_buf[k + 7] = 1.0
			shot_buf[k + 11] = z
			shot_buf[k + 12] = ox - x
			shot_buf[k + 13] = oz - z
		i -= 1


func drop_gem(x: float, z: float) -> void:
	if gems >= MAX_GEMS:
		gem_xp[randi() % MAX_GEMS] += 1      # full: merge instead of growing
		return
	gx[gems] = x
	gz[gems] = z
	gem_xp[gems] = 1
	_write_gem(gems)
	gems += 1


func _write_gem(i: int) -> void:
	var k := i * 16
	gem_buf[k] = 1.0
	gem_buf[k + 5] = 1.0
	gem_buf[k + 10] = 1.0
	gem_buf[k + 3] = gx[i]
	gem_buf[k + 7] = 0.3
	gem_buf[k + 11] = gz[i]
	gems_dirty = true


func tick_gems(dt: float, p: Vector2) -> void:
	var i := gems - 1
	while i >= 0:
		var dx := p.x - gx[i]
		var dz := p.y - gz[i]
		var d2 := dx * dx + dz * dz
		if d2 < 16.0:
			if d2 < 0.5:
				xp += gem_xp[i]
				gems -= 1
				gx[i] = gx[gems]
				gz[i] = gz[gems]
				gem_xp[i] = gem_xp[gems]
			else:
				var inv := 14.0 * dt / sqrt(d2)
				gx[i] += dx * inv
				gz[i] += dz * inv
			_write_gem(i)
		i -= 1


func add_number(x: float, z: float, amount: float, now: float) -> void:
	var k := num_at * 16
	num_at = (num_at + 1) % MAX_NUMBERS
	num_buf[k] = 1.0
	num_buf[k + 5] = 1.0
	num_buf[k + 10] = 1.0
	num_buf[k + 3] = x
	num_buf[k + 7] = 2.2
	num_buf[k + 11] = z
	num_buf[k + 12] = amount
	num_buf[k + 13] = now
	numbers_dirty = true
