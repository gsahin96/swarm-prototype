class_name Bolts
extends RefCounted
## Everything players shoot: missiles, arrows, knives, orbs, notes.

## What it looks like; the number is written into the draw buffer.
enum { STAR, ARROW, KNIFE, LANCE, ORB, FANG, WAVE, BLADE, BALL, CRESCENT, SPHERE, FIREBALL, SKULL, SPEAR, SHIELD, PALM, NOTE, SPLINTER, BULLET, ROCKET }
const KINDS := 20            ## pops add 20 to the kind of an evolved one
const HERO_KIND: Array[int] = [STAR, ARROW, WAVE, ORB, FANG, BLADE, SKULL, SPHERE, STAR, SHIELD, PALM, NOTE,
		STAR, SPLINTER, BULLET, SKULL, BALL, WAVE]

const CAP := 700
const RADIUS := 0.3
const POWER_RADIUS := 1.0       ## giant arrows
const POWER_DAMAGE := 3.0
const SPLASH_SHARE := 0.4
const HEAVY_SHARE := 0.85        ## a rocket is all about its splash
const HOMING_RANGE := 9.0
const BOUNCE_RANGE := 7.5

var count := 0
var dealt := 0.0                        ## health removed by missiles this tick
var source := -1                        ## tally the next shots under this instead of the class weapon
var struck_by := PackedInt32Array([0, 0, 0, 0, 0])     ## hits this tick per player slot, class weapon only
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var life := PackedFloat32Array()
var amount := PackedFloat32Array()
var splash := PackedFloat32Array()
var pierce := PackedInt32Array()
var bounce := PackedInt32Array()
var reach := PackedFloat32Array()
var by := PackedInt32Array()
var from := PackedInt32Array()          ## Arsenal.index of the weapon
var loud := PackedByteArray()           ## critical
var homing := PackedByteArray()
var split := PackedByteArray()          ## small blades let go at the turning point
var heavy := PackedByteArray()          ## see HEAVY_SHARE
var returning := PackedByteArray()      ## 1 = will fly back to its owner, 2 = on the way back
var struck: Array[PackedInt32Array] = []
var buffer := PackedFloat32Array()
var pops := PackedFloat32Array()        ## x, z, splash radius (0 = plain hit), kind + 20 if evolved, whose; cleared by RunSim


func _init() -> void:
	pos.resize(CAP)
	vel.resize(CAP)
	for a: PackedFloat32Array in [life, amount, splash, reach]:
		a.resize(CAP)
	for a: PackedInt32Array in [pierce, bounce, by, from]:
		a.resize(CAP)
	for a: PackedByteArray in [loud, homing, returning, split, heavy]:
		a.resize(CAP)
	struck.resize(CAP)
	buffer.resize(CAP * 16)


## The class weapon: numbers from PlayerState.
func fire(at: Vector2, angle: float, p: PlayerState, slot: int, scale := 1.0, power := false, critical := false) -> void:
	var evolved := p.evolved(Arsenal.HERO_WEAPON[p.hero])
	var i := launch(at, Exact.facing(angle) * p.bolt_speed, p.bolt_life, p.bolt_damage * scale * (POWER_DAMAGE if power else 1.0), slot, HERO_KIND[p.hero], evolved)
	if i < 0:
		return
	splash[i] = p.bolt_splash * p.area
	pierce[i] = 1000 if power else p.bolt_pierce
	bounce[i] = p.bolt_bounce
	reach[i] = POWER_RADIUS if power else RADIUS
	from[i] = source if source >= 0 else Arsenal.index(Arsenal.HERO_WEAPON[p.hero])
	loud[i] = 1 if critical else 0
	returning[i] = 1 if p.hero == Hero.ROGUE and evolved else 0
	homing[i] = 1 if p.hero == Hero.NECROMANCER else 0
	if power or p.flow > 0.0:
		buffer[i * 16 + 14] += 1.0      # drawn special


## Any missile. Returns its index for the caller to set what is out of the ordinary, or -1.
func launch(at: Vector2, velocity: Vector2, seconds: float, damage: float, slot: int, kind: int, evolved := false) -> int:
	if count >= CAP:
		return -1
	var i := count
	count += 1
	pos[i] = at
	vel[i] = velocity
	life[i] = seconds
	amount[i] = damage
	splash[i] = 0.0
	pierce[i] = 0
	bounce[i] = 0
	reach[i] = RADIUS
	by[i] = slot
	from[i] = 0
	loud[i] = 0
	homing[i] = 0
	returning[i] = 0
	split[i] = 0
	heavy[i] = 0
	struck[i] = PackedInt32Array()
	_write(i, at)
	buffer[i * 16 + 14] = 2.0 if evolved else 0.0
	buffer[i * 16 + 15] = float(kind)
	return i


func tick(dt: float, horde: Horde, players: Array[PlayerState] = []) -> void:
	struck_by.fill(0)
	var before := horde.dealt
	var i := count - 1
	while i >= 0:
		var old := pos[i]
		if homing[i] == 1:
			_steer(i, dt, horde)
		elif returning[i] == 2 and by[i] < players.size():
			vel[i] = (players[by[i]].pos - old).normalized() * vel[i].length()
		pos[i] = old + vel[i] * dt
		life[i] -= dt
		var gone := life[i] <= 0.0
		if gone and returning[i] == 1:
			returning[i] = 2
			life[i] = 1.5
			pierce[i] = 1000
			struck[i] = PackedInt32Array()
			gone = false
			for n in split[i]:
				var small := launch(pos[i], Exact.from_angle(n * TAU / split[i] + pos[i].x) * 14.0, 0.4, amount[i] * 0.5, by[i], KNIFE, true)
				if small >= 0:
					pierce[small] = 3
					from[small] = from[i]
		elif returning[i] == 2 and by[i] < players.size() and players[by[i]].pos.distance_to(pos[i]) < 0.9:
			gone = true
		var j := horde.first_hit(pos[i].x, pos[i].y, reach[i], struck[i])
		if j >= 0:
			gone = _hit(i, j, horde) or gone
			if gone and returning[i] == 1:              # nobody left to leap to: home
				returning[i] = 2
				life[i] = 1.5
				pierce[i] = 1000
				struck[i] = PackedInt32Array()
				gone = false
		if gone:
			_remove(i)
		else:
			_write(i, old)
		i -= 1
	dealt = horde.dealt - before


## Returns whether the missile is used up.
func _hit(i: int, j: int, horde: Horde) -> bool:
	var id := horde.uid[j]
	horde.loud = loud[i] == 1
	horde.source = from[i]
	horde.damage(j, amount[i], vel[i] * 0.12, by[i])
	if splash[i] > 0.0:
		horde.damage_area(pos[i], splash[i], amount[i] * (HEAVY_SHARE if heavy[i] == 1 else SPLASH_SHARE), 5.0 if heavy[i] == 1 else 1.5, by[i], id)
	horde.loud = false
	if int(buffer[i * 16 + 15]) in [ORB, SHIELD]:
		struck_by[by[i]] += 1
	pops.append_array([pos[i].x, pos[i].y, splash[i], buffer[i * 16 + 15] + (20.0 if buffer[i * 16 + 14] >= 2.0 else 0.0), float(by[i])])
	if pierce[i] > 0:
		pierce[i] -= 1
		struck[i].append(id)
		return false
	if bounce[i] > 0:
		bounce[i] -= 1
		struck[i].append(id)
		var next := horde.nearest(pos[i], BOUNCE_RANGE, struck[i])
		if next < 0:
			return true
		vel[i] = (Vector2(horde.px[next], horde.pz[next]) - pos[i]).normalized() * vel[i].length()
		life[i] = 0.7
		return false
	return true


func _steer(i: int, dt: float, horde: Horde) -> void:
	var j := horde.nearest(pos[i], HOMING_RANGE, struck[i])
	if j < 0:
		return
	var fast := vel[i].length()
	var want := (Vector2(horde.px[j], horde.pz[j]) - pos[i]).normalized()
	vel[i] = (vel[i] / fast + want * dt * 9.0).normalized() * fast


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
	bounce[i] = bounce[count]
	reach[i] = reach[count]
	by[i] = by[count]
	from[i] = from[count]
	loud[i] = loud[count]
	homing[i] = homing[count]
	returning[i] = returning[count]
	split[i] = split[count]
	heavy[i] = heavy[count]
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
