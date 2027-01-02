class_name Horde
extends RefCounted
## Every common enemy as packed arrays: no nodes, no physics bodies.
## Each type owns one contiguous segment, so a MultiMesh per type can take its buffer as it is.
## Thinks at 30 Hz; the vertex shader fills in the frames between.

const TYPES := EnemyTypes.COUNT
const SEG := 1024
const CAP := TYPES * SEG
const STRIDE := 20              ## 12 transform + 4 colour + 4 custom
const HALF := 57.6
const CELL := 1.8
const GRID := 64
const LIMIT := 56.6             ## the end of the grid, well beyond the edge of every map; whoever stands there still has a cell on each side of his
const HURRY_FROM := 23.0        ## metres: whoever is further from everybody than that runs, so that the long way in costs no time
const HURRY := 4.2              ## this many times as fast at most
const ALIVE := 0
const DYING := 1
const WALK := 0
const ATTACK := 1
const DIE := 2
const THROWN := 3               ## flies, lies there, gets up: see hurl
const HURLED := 4               ## the same flight for the dead: they stay where they fall
const SWING := 0.8
const DEATH_TIME := 0.95         ## they have fallen after two thirds of it, then they dissolve
const AIR := 1.0                 ## seconds between being thrown and hitting the ground
const LIE := 0.4                 ## and then on his back
const DEAD_FAR := 1.7            ## whom a heavy blow kills flies this many times as far as whoever lives through it
const RISE := 0.5                ## and until he is on his feet again
const DOWN := AIR + LIE + RISE
const HURL_TIME := 1.7           ## what DEATH_TIME is for the dead who fly: they dissolve once they have come down
const TOSS_LAP := 64.0            ## what the eye gets of a lift: the thirtieth it began in, counted in laps of this many, and half the seconds it lasts behind the point
const LAND := 0.25               ## seconds his knees take after it, for the eye only
const WALL_ROOM := 1.5           ## nobody is thrown closer to the edge of the map than this
const SOURCES := 192
const BOSS_DEATH_TIME := 3.0

var count: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var px := PackedFloat32Array()
var pz := PackedFloat32Array()
var kx := PackedFloat32Array()
var kz := PackedFloat32Array()
var hp := PackedFloat32Array()
var full := PackedFloat32Array()    ## what he had when he came
var until := PackedFloat32Array()   ## next swing lands, or corpse disappears
var slowed := PackedFloat32Array()  ## walks slowly until this time
var frozen := PackedFloat32Array()  ## thaws at this time
var hold := PackedFloat32Array()    ## a giant stands still for his blow until this time
var rad := PackedFloat32Array()
var lands := PackedFloat32Array()   ## when he who was thrown off his feet comes down again. Never 0 afterwards: nobody is thrown twice
var fly_x := PackedFloat32Array()   ## how fast he flies until then
var fly_z := PackedFloat32Array()
var aloft := PackedFloat32Array()   ## off the ground until this time, lifted by a heavy blow: see toss. 0: both feet on it
var state := PackedByteArray()
var clip := PackedByteArray()
var uid := PackedInt32Array()       ## stable id for co-op
var head := PackedInt32Array()
var next := PackedInt32Array()
var buffers: Array[PackedFloat32Array] = []
var clip_row: Array[float] = []
var clip_len: Array[float] = []
var now := 0.0
var prev_now := 0.0
var alive := 0
var dying := 0
var boss_shell := false             ## nothing hurts him right now
var boss_guard := 0.0               ## his shield takes this much before he does, see Rite.SHELL
var boss_weak := 1.0                ## what every blow against him is multiplied with
var boss_tally := PackedFloat64Array([0, 0, 0, 0, 0])      ## health taken from him, per player
var drawn := PackedFloat32Array()               ## damage done this tick per slot, for those who live on it
var crits := PackedInt32Array()     ## critical hits per player since Powers last looked
var boss_holds := false             ## he stands still while a special move is under way
var haste := 1.0                    ## speed multiplier, grows during a run
var next_uid := 1
var dealt := 0.0                    ## health removed this tick, overkill not counted
var loud := false                   ## the damage being dealt right now is critical
static var ends := PackedByteArray()        ## how whoever it kills leaves, see Arsenal.ENDS
static var heft := PackedByteArray()        ## how heavy every weapon's blow looks, see Arsenal.HEFT
const HEFT_PART := 0.0625           ## it travels as what is left of the frame count: sixteenths, each a sixtieth of a second
const HEFT_GIANT := 2               ## giants and kings hardly stop, or their blows would be seen later than they fall
const HEFT_AGAIN := 0.3             ## seconds before the same one can be stopped again
var source := 0                     ## and comes from this weapon (Arsenal.index)
var tally := PackedFloat64Array()   ## health removed so far: player slot * SOURCES + weapon
var terrain := Terrain.new()
## Per player slot, for powers that look at distance or size: where he stands, bonus far (+) or near (-), bonus against giants.
var stand := PackedVector2Array()
var keen := PackedFloat32Array()
var giant := PackedFloat32Array()
# What every blow is multiplied with and which ability it belongs to, per player slot * SOURCES + weapon, and the stones of
# each ability. Written by Sockets, only when something about it changes.
var force := PackedFloat32Array()
var part_of := PackedByteArray()    ## 1: this player's E, 2: his R, 0: anything else
const FORGED := 5
var forged := PackedFloat64Array()  ## what the table was made of: physical, ability damage, his sword is whole, strength and chance of a critical. Exact, or it would be made again every tick
var gems := PackedFloat32Array()    ## slot * 2 + ability, times Sockets.GEMS
var lift := PackedFloat32Array()    ## what a tiger's eye or an amethyst multiplies this weapon's damage with at this moment: player slot * SOURCES + weapon
var gifts := PackedFloat64Array()   ## damage that would not have been without a stone: player slot * number of stones + stone. Aquamarine: whom it slowed
var armed := PackedInt32Array()     ## this ability was used and has not struck anybody yet
var sparks := PackedFloat32Array()  ## x, z, slot, ability: now it has. Read and emptied by Sockets
var drained := PackedFloat32Array() ## health each ability took this tick
var reaped := PackedInt32Array()    ## and whom it killed
var rng := RandomNumberGenerator.new()
# Cleared by RunSim every tick; the view and the rules read them in between.
var hits := PackedFloat32Array()    ## x, z, amount, critical, whose blow it was
var deaths := PackedFloat32Array()  ## x, z, type, killer
var attacks := PackedInt32Array()   ## player slot, type
var throws := PackedFloat32Array()  ## x, z of casters letting go of a bolt, and the slot they aim at
var kegs := PackedFloat32Array()    ## x, z where bombers reached somebody
var thuds := PackedFloat32Array()   ## x, z, type of whoever just came down after a flight


func _init(seed_value := 0) -> void:
	rng.seed = seed_value
	if heft.is_empty():
		heft = Arsenal.hefts()
		ends = Arsenal.ends()
	tally.resize(Party.MAX_PLAYERS * SOURCES)
	stand.resize(Party.MAX_PLAYERS)
	crits.resize(Party.MAX_PLAYERS)
	drawn.resize(Party.MAX_PLAYERS)
	keen.resize(Party.MAX_PLAYERS)
	giant.resize(Party.MAX_PLAYERS)
	force.resize(Party.MAX_PLAYERS * SOURCES)
	force.fill(1.0)
	part_of.resize(Party.MAX_PLAYERS * SOURCES)
	forged.resize(Party.MAX_PLAYERS * FORGED)
	lift.resize(Party.MAX_PLAYERS * SOURCES)
	lift.fill(1.0)
	gifts.resize(Party.MAX_PLAYERS * Stones.KEYS.size())
	gems.resize(Party.MAX_PLAYERS * 2 * Sockets.GEMS)
	for a: PackedInt32Array in [armed, reaped]:
		a.resize(Party.MAX_PLAYERS * 2)
	drained.resize(Party.MAX_PLAYERS * 2)
	for a: PackedFloat32Array in [px, pz, kx, kz, hp, until, frozen, slowed, hold, rad, lands, fly_x, fly_z, aloft, full]:
		a.resize(CAP)
	state.resize(CAP)
	clip.resize(CAP)
	uid.resize(CAP)
	next.resize(CAP)
	head.resize(GRID * GRID)
	head.fill(-1)
	for t in TYPES:
		var b := PackedFloat32Array()
		b.resize(SEG * STRIDE)
		buffers.append(b)
		for i in SEG:
			rad[t * SEG + i] = 0.45 * EnemyTypes.SCALE[t]
	var row := 0
	for c: Array in CharacterRig.MONSTER_CLIPS:
		clip_row.append(float(row))
		clip_len.append(-float(c[1]) if c[2] else float(c[1]))
		row += c[1]
	clip_row.append(clip_row[THROWN] + 0.5)         # the same frames, and the half tells the shader that he is dead
	clip_len.append(roundf((AIR + LIE) * CharacterRig.FPS))


func spawn(t: int, at: Vector2, health: float) -> int:
	if count[t] >= SEG:
		return -1
	var i := t * SEG + count[t]
	count[t] += 1
	alive += 1
	hp[i] = health
	full[i] = health
	state[i] = ALIVE
	uid[i] = next_uid
	next_uid += 1
	var b := buffers[t]
	var k := (i - t * SEG) * STRIDE
	b[k + 5] = EnemyTypes.SCALE[t] * (0.92 + 0.16 * float(uid[i] * 37 % 101) / 100.0 if t < EnemyTypes.ELITE else 1.0)      # for the eye only, see horde.gdshader
	frozen[i] = 0.0
	slowed[i] = 0.0
	hold[i] = 0.0
	lands[i] = 0.0
	aloft[i] = 0.0
	b[k + 7] = 0.0
	b[k + 14] = 0.0
	b[k + 15] = 0.0
	b[k + 19] = -10.0
	place(i, at)
	_set_clip(t, i, WALK, now - rng.randf())
	return i


## Puts an enemy somewhere else without a visible slide.
func place(i: int, at: Vector2) -> void:
	var t := i / SEG
	px[i] = clampf(at.x, -LIMIT, LIMIT)
	pz[i] = clampf(at.y, -LIMIT, LIMIT)
	kx[i] = 0.0
	kz[i] = 0.0
	var b := buffers[t]
	var k := (i - t * SEG) * STRIDE
	b[k + 3] = px[i]
	b[k + 11] = pz[i]
	b[k + 12] = 0.0
	b[k + 13] = 0.0


func _set_clip(t: int, i: int, c: int, start: float) -> void:
	clip[i] = c
	var b := buffers[t]
	var k := (i - t * SEG) * STRIDE
	b[k + 16] = clip_row[c] + (ends[source] * 0.125 if state[i] == DYING and t != EnemyTypes.BOSS else 0.0)
	var long := clip_len[c]
	if c < DIE:                             # whoever stands still in a blow goes on doing so
		var rest := absf(b[k + 17])
		rest -= floorf(rest)
		long += rest if long > 0.0 else -rest
	b[k + 17] = long
	b[k + 18] = start


## What the stones of this ability make of a blow, see Sockets. `_by` keeps what each of them multiplied it with, for _thank.
func _gem(i: int, t: int, amount: float, by: int, part: int) -> float:
	var g := (by * 2 + part - 1) * Sockets.GEMS
	var low := gems[g + Sockets.LOW] if hp[i] < full[i] * 0.5 else 0.0
	var big := gems[g + Sockets.BIG] if t >= EnemyTypes.ELITE else 0.0
	var held := gems[g + Sockets.HELD] if slowed[i] > now or frozen[i] > now or hold[i] > now else 0.0
	var price := gems[g + Sockets.PRICE]
	# They add up and do not multiply each other: each alone is worth a socket, three of them are still no miracle.
	var all := 1.0 + low + big + held + price
	_by[Sockets.LOW] = all / (all - low)
	_by[Sockets.BIG] = all / (all - big)
	_by[Sockets.HELD] = all / (all - held)
	_by[Sockets.PRICE] = all / (all - price)
	amount *= all / (1.0 + price)            # the onyx is in `force` already
	if gems[g + Sockets.SLOW] > 0.0:
		if slowed[i] <= now:
			gifts[by * Stones.KEYS.size() + AQUAMARINE] += 1.0
		slowed[i] = maxf(slowed[i], now + gems[g + Sockets.SLOW])
	if armed[by * 2 + part - 1] == 1:
		armed[by * 2 + part - 1] = 0
		sparks.append_array([px[i], pz[i], float(by), float(part)])
	return amount


const AQUAMARINE := 17              ## places in Stones.KEYS
const GIVERS: Array[int] = [4, 5, 6, 7, 8]      ## obsidian, garnet, moonstone, quartz, onyx: in the order of Sockets' LOW, BIG, HELD, EDGE, PRICE
var _by := PackedFloat32Array([1, 1, 1, 1, 1])


## Every stone that made this blow harder is credited with what would be missing without it. `left` is the health it met.
func _thank(at: int, by: int, part: int, amount: float, left: float) -> void:
	var k := by * Stones.KEYS.size()
	if lift[at] > 1.0:
		gifts[k + (2 if Arsenal.type_at(source) == Arsenal.Type.PHYSICAL else 3)] += minf(amount, left) - minf(amount / lift[at], left)
	if part > 0:
		for n in GIVERS.size():
			if _by[n] > 1.0:
				gifts[k + GIVERS[n]] += minf(amount, left) - minf(amount / _by[n], left)


## The only place enemies lose health.
func damage(i: int, amount: float, push: Vector2, by: int) -> void:
	if state[i] != ALIVE:
		return
	var t := i / SEG
	if t == EnemyTypes.BOSS and boss_shell:
		return
	var hard := loud
	var at := by * SOURCES + source
	var part := part_of[at]
	amount *= force[at]
	if part > 0:
		_by[Sockets.EDGE] = 1.0
		var edge := gems[(by * 2 + part - 1) * Sockets.GEMS + Sockets.EDGE]
		if edge > 0.0 and not hard and rng.randf() < edge:
			hard = true
			_by[Sockets.EDGE] = forged[by * FORGED + 3]
			amount *= forged[by * FORGED + 3]
		amount = _gem(i, t, amount, by, part)
	if hard:
		crits[by] += 1
	if keen[by] != 0.0:
		var far := clampf(stand[by].distance_to(Vector2(px[i], pz[i])) / 14.0, 0.0, 1.0)
		amount *= 1.0 + (keen[by] * far if keen[by] > 0.0 else -keen[by] * (1.0 - far))
	if t >= EnemyTypes.ELITE:
		amount *= 1.0 + giant[by]
	if t == EnemyTypes.BOSS:
		amount *= boss_weak
		if boss_guard > 0.0:
			tally[at] += minf(amount, boss_guard)
			drawn[by] += minf(amount, boss_guard)
			if part > 0:
				drained[by * 2 + part - 1] += minf(amount, boss_guard)
				reaped[by * 2 + part - 1] += 1
			if part > 0 or lift[at] > 1.0:
				_thank(at, by, part, amount, boss_guard)
			boss_guard = maxf(boss_guard - amount, 0.0)
			_feel(t, i)
			hits.append_array([px[i], pz[i], amount, 1.0 if hard else 0.0, float(by)])
			return
		boss_tally[by] += minf(amount, hp[i])
	dealt += minf(amount, hp[i])
	tally[at] += minf(amount, hp[i])
	drawn[by] += minf(amount, hp[i])
	if part > 0:
		drained[by * 2 + part - 1] += minf(amount, hp[i])
		if amount >= hp[i] or t == EnemyTypes.BOSS:             # the king has no horde around him: every blow counts for the amber
			reaped[by * 2 + part - 1] += 1
	if part > 0 or lift[at] > 1.0:
		_thank(at, by, part, amount, hp[i])
	hp[i] -= amount
	kx[i] += push.x * EnemyTypes.PUSH[t]
	kz[i] += push.y * EnemyTypes.PUSH[t]
	hits.append_array([px[i], pz[i], amount, 1.0 if hard else 0.0, float(by)])
	if hp[i] <= 0.0:
		_start_dying(t, i)
		deaths.append_array([px[i], pz[i], float(t), float(by)])
	_feel(t, i)


## What the eye gets of a blow: when it came and, in what is left of the frame count, how long it stands still in him.
func _feel(t: int, i: int) -> void:
	var b := buffers[t]
	var k := (i - t * SEG) * STRIDE
	var heavy := float(mini(heft[source], HEFT_GIANT if t >= EnemyTypes.ELITE else 15)) * HEFT_PART
	var was := absf(b[k + 17]) - floorf(absf(b[k + 17]))
	var ago := now - b[k + 19]
	if was > 0.0:
		if ago < was * 16.0 / 30.0:             # he still stands in the last one, or catches up with himself
			return
		if ago < HEFT_AGAIN:
			heavy = 0.0
	b[k + 19] = now
	if heavy > 0.0 or was > 0.0:
		var long := clip_len[clip[i]]
		if clip[i] >= THROWN:               # nobody stops in the air
			heavy = 0.0
		b[k + 17] = long + (heavy if long > 0.0 else -heavy)


func _start_dying(t: int, i: int) -> void:
	state[i] = DYING
	until[i] = now + (BOSS_DEATH_TIME if t == EnemyTypes.BOSS else DEATH_TIME)
	buffers[t][(i - t * SEG) * STRIDE + 15] = 0.0
	if clip[i] == THROWN:                   # he flies on as he did, or does not get up any more
		_fall_dead(t, i, maxf(buffers[t][(i - t * SEG) * STRIDE + 18], now - AIR))
	else:
		_set_clip(t, i, DIE, now)
	alive -= 1
	dying += 1


func _fall_dead(t: int, i: int, start: float) -> void:
	_set_clip(t, i, HURLED, start)
	until[i] = start + HURL_TIME


## Throws somebody off his feet, away from `from` and about `far` metres: he flies, lies there for a moment and gets up again.
## Until then he does nothing, and nothing moves him. Whoever falls dead by the same blow flies as well. Nobody is thrown twice
## in his life, the black knight and the kings never, and who is still climbing in stays where he is. True if he flies.
func hurl(i: int, from: Vector2, far: float) -> bool:
	var t := i / SEG
	var here := Vector2(px[i], pz[i])
	if EnemyTypes.THROW[t] <= 0.0 or lands[i] > 0.0 or terrain.edge(here) > -0.5:
		return false
	var way := here - from
	_throw(i, way.normalized() if way.length_squared() > 0.01 else Exact.from_angle(float(uid[i] * 37 % 101) * 0.0622), far)
	return true


## `wait`: seconds the blow stands still in him first.
func _throw(i: int, way: Vector2, far: float, wait := 0.0) -> void:
	var t := i / SEG
	var here := Vector2(px[i], pz[i])
	far *= EnemyTypes.THROW[t]
	var free := 0.0                         # never over the edge: he comes down before it
	while free < far and terrain.edge(here + way * (free + 1.0)) < -WALL_ROOM:
		free += 1.0
	free = minf(free, far)
	lands[i] = now + wait + AIR
	fly_x[i] = way.x * free / AIR
	fly_z[i] = way.y * free / AIR
	kx[i] = 0.0
	kz[i] = 0.0
	var b := buffers[t]
	var k := (i - t * SEG) * STRIDE
	# He looks back at what hit him, more or less.
	var look := (-way + way.orthogonal() * (float(uid[i] * 53 % 101) / 100.0 - 0.5) * 1.4).normalized() * EnemyTypes.SCALE[t]
	b[k] = look.y
	b[k + 2] = look.x
	b[k + 8] = -look.x
	b[k + 10] = look.y
	if state[i] != ALIVE:
		_fall_dead(t, i, now + wait)
	else:
		_set_clip(t, i, THROWN, now + wait)
	if wait > 0.0:
		b[k + 17] += float(mini(heft[source], 15)) * HEFT_PART
	if state[i] != ALIVE:
		return
	if frozen[i] > now:
		b[k + 14] = lands[i]                # ice holds him again once he is down
	else:
		b[k + 14] = 0.0
		b[k + 15] = 0.0


## Lifts somebody off the ground for so many seconds. Up there he does nothing, and what he was about to do starts over once he
## is down. Unlike a throw it works every time; a giant only hops, the black knight and the kings do not even that.
## `drift`: how far it carries him meanwhile. True if he leaves the ground.
func toss(i: int, seconds: float, drift := Vector2.ZERO, wait := 0.0) -> bool:
	var t := i / SEG
	seconds = roundf(seconds * EnemyTypes.LIFT[t] * 30.0) / 30.0
	wait = roundf(wait * 30.0) / 30.0
	if state[i] != ALIVE or seconds <= 0.0 or aloft[i] > now or clip[i] == THROWN or terrain.edge(Vector2(px[i], pz[i])) > -0.5:
		return false
	aloft[i] = now + wait + seconds
	fly_x[i] = drift.x * EnemyTypes.LIFT[t] / seconds
	fly_z[i] = drift.y * EnemyTypes.LIFT[t] / seconds
	kx[i] = 0.0
	kz[i] = 0.0
	if t < EnemyTypes.ELITE:
		if clip[i] != WALK:
			_set_clip(t, i, WALK, now)
		until[i] = maxf(until[i], aloft[i])
	else:
		until[i] += wait + seconds
	# Nothing below the ground is ever drawn there: the height of his place is free to tell the eye about it, see horde.gdshader.
	buffers[t][(i - t * SEG) * STRIDE + 7] = fposmod(roundf((now + wait) * 30.0), TOSS_LAP) + seconds * 0.5
	return true


## A great axe goes round in front of him: everybody it meets leaves the ground, away from him and along with the blade. The
## first time in his life he is thrown back by it, later he only goes up, and whoever it kills flies furthest.
## `way` is 1 if it goes from his right to his left, `wait` how long the blade stands still in them first. Returns how many were hit.
func heave(at: Vector2, facing: float, arc: float, reach: float, amount: float, big: float, way: float, air: float, far: float, wait: float, by: int) -> int:
	var ahead := Exact.facing(facing)
	var hit := 0
	for j in _around(at, reach):
		var d := Vector2(px[j] - at.x, pz[j] - at.y)
		var off := d.length()
		if off > reach + rad[j] or (off > 0.9 and Exact.angle_between(ahead, d) > arc * 0.5 + rad[j] / off):
			continue
		damage(j, amount * (big if j / SEG >= EnemyTypes.ELITE else 1.0), Vector2.ZERO, by)
		hit += 1
		d = d / off if off > 0.05 else ahead
		send(j, (d + Vector2(d.y, -d.x) * way * 0.7).normalized(), air, far, wait)
	return hit


## What a heavy blow makes of whoever it has just hit: see heave.
func send(i: int, way: Vector2, air: float, far: float, wait := 0.0) -> void:
	var t := i / SEG
	if state[i] == DYING and clip[i] == DIE and EnemyTypes.THROW[t] > 0.0 and terrain.edge(Vector2(px[i], pz[i])) < -0.5:
		_throw(i, way, far * DEAD_FAR * (0.75 + 0.5 * float(uid[i] * 29 % 101) / 100.0), wait)
	elif state[i] == ALIVE and far > 0.0 and lands[i] == 0.0 and EnemyTypes.THROW[t] > 0.0 and aloft[i] <= now and terrain.edge(Vector2(px[i], pz[i])) < -0.5:
		_throw(i, way, far, wait)
	else:
		toss(i, air, way * air * 1.2, wait)


## One step through the air. Rocks stand in the way as they do on the ground.
func _fly(t: int, i: int, dt: float, from: float) -> void:
	var x := px[i]
	var z := pz[i]
	if now - dt < from - 0.01:            # the blow still stands still in him
		dt = 0.0
	var to := terrain.push(Vector2(clampf(x + fly_x[i] * dt, -LIMIT, LIMIT), clampf(z + fly_z[i] * dt, -LIMIT, LIMIT)), 0.36 * EnemyTypes.SCALE[t])
	px[i] = to.x
	pz[i] = to.y
	kx[i] = 0.0
	kz[i] = 0.0
	var b := buffers[t]
	var k := (i - t * SEG) * STRIDE
	b[k + 3] = px[i]
	b[k + 11] = pz[i]
	b[k + 12] = x - px[i]
	b[k + 13] = z - pz[i]


## Nobody is left, not even a body.
func clear() -> void:
	for t in TYPES:
		count[t] = 0
	alive = 0
	dying = 0
	head.fill(-1)


## Everyone but the boss drops dead without loot or credit: he arrives, or he falls.
func scatter() -> void:
	for t in TYPES:
		if t == EnemyTypes.BOSS:
			continue
		for i in range(t * SEG, t * SEG + count[t]):
			if state[i] == ALIVE:
				_start_dying(t, i)


## Stops everyone inside the circle. The boss is only slowed.
func freeze_area(at: Vector2, radius: float, seconds: float) -> void:
	for t in TYPES:
		var b := buffers[t]
		for i in range(t * SEG, t * SEG + count[t]):
			if state[i] != ALIVE or Vector2(px[i], pz[i]).distance_to(at) > radius + rad[i]:
				continue
			var k := (i - t * SEG) * STRIDE
			if clip[i] != THROWN:
				b[k + 14] = -1.0 if t == EnemyTypes.BOSS else now
			elif frozen[i] <= now:
				b[k + 14] = maxf(now, lands[i])             # nobody stops in the air: he comes down first
			frozen[i] = now + seconds
			until[i] = frozen[i] + EnemyTypes.WINDUP[t]     # a swing starts over after thawing
			b[k + 15] = frozen[i]


func slow_area(at: Vector2, radius: float, seconds: float) -> void:
	for t in TYPES:
		for i in range(t * SEG, t * SEG + count[t]):
			if state[i] == ALIVE and Vector2(px[i], pz[i]).distance_to(at) < radius + rad[i]:
				slowed[i] = maxf(slowed[i], now + seconds)


## Holds everyone's feet for a while; only the king tears himself loose. They can still strike whoever is in reach.
func root_area(at: Vector2, radius: float, seconds: float) -> void:
	for t in TYPES:
		if t == EnemyTypes.BOSS:
			continue
		for i in range(t * SEG, t * SEG + count[t]):
			if state[i] == ALIVE and Vector2(px[i], pz[i]).distance_to(at) < radius + rad[i]:
				hold[i] = maxf(hold[i], now + seconds)


## A giant stops and raises his weapon for a special blow.
func swing(i: int) -> void:
	hold[i] = now + 0.9
	_set_clip(i / SEG, i, ATTACK, now)


## Shows the boss raising his weapon for a special move.
func boss_swing() -> void:
	_set_clip(EnemyTypes.BOSS, EnemyTypes.BOSS * SEG, ATTACK, now)


func damage_area(at: Vector2, radius: float, amount: float, push: float, by: int, skip_uid := -1, big := 1.0) -> int:
	var reach := radius + 0.45 * EnemyTypes.SCALE[TYPES - 1]
	var x0 := clampi(int((at.x - reach + HALF) / CELL), 0, GRID - 1)
	var x1 := clampi(int((at.x + reach + HALF) / CELL), 0, GRID - 1)
	var z0 := clampi(int((at.y - reach + HALF) / CELL), 0, GRID - 1)
	var z1 := clampi(int((at.y + reach + HALF) / CELL), 0, GRID - 1)
	var struck := 0
	for cz in range(z0, z1 + 1):
		for cx in range(x0, x1 + 1):
			var j := head[cz * GRID + cx]
			while j >= 0:
				var d := Vector2(px[j] - at.x, pz[j] - at.y)
				if state[j] == ALIVE and uid[j] != skip_uid and d.length() < radius + rad[j]:
					damage(j, amount * (big if j / SEG >= EnemyTypes.ELITE else 1.0), d.normalized() * push, by)
					struck += 1
				j = next[j]
	return struck


## Every enemy in front within `arc` radians. Elites and the boss take `amount` times `big`.
## Returns how many were hit.
func damage_arc(at: Vector2, facing: float, arc: float, reach: float, amount: float, big: float, push: float, by: int) -> int:
	var ahead := Exact.facing(facing)
	var hit := 0
	for j in _around(at, reach):
		var d := Vector2(px[j] - at.x, pz[j] - at.y)
		var far := d.length()
		if far > reach + rad[j]:
			continue
		# Someone standing on your toes is hit whatever the angle.
		if far > 0.9 and Exact.angle_between(ahead, d) > arc * 0.5 + rad[j] / far:
			continue
		damage(j, amount * (big if j / SEG >= EnemyTypes.ELITE else 1.0), d.normalized() * push, by)
		hit += 1
	return hit


## Someone running through: each enemy is hit once, thrown to the side and slowed.
func damage_charge(at: Vector2, dir: Vector2, width: float, amount: float, struck: PackedInt32Array, by: int) -> void:
	for j in _around(at, width):
		var d := Vector2(px[j] - at.x, pz[j] - at.y)
		if d.length() > width + rad[j] or struck.has(uid[j]):
			continue
		struck.append(uid[j])
		slowed[j] = maxf(slowed[j], now + 1.5)
		var side := dir.orthogonal() * (1.0 if dir.orthogonal().dot(d) >= 0.0 else -1.0)
		damage(j, amount, side * 26.0 + dir * 8.0, by)


## Everyone on a straight line of this half width, as far as it reaches.
func damage_beam(at: Vector2, dir: Vector2, length: float, half: float, amount: float, push: float, by: int) -> int:
	var struck := 0
	for t in TYPES:
		for i in range(t * SEG, t * SEG + count[t]):
			if state[i] != ALIVE:
				continue
			var dx := px[i] - at.x
			var dz := pz[i] - at.y
			var along := dx * dir.x + dz * dir.y
			if along < 0.0 or along > length:
				continue
			var side := dz * dir.x - dx * dir.y
			if absf(side) < half + rad[i]:
				damage(i, amount, Vector2(-dir.y, dir.x) * (push if side >= 0.0 else -push), by)
				struck += 1
	return struck


## Everyone between two circles, each only once per wave. A negative push pulls towards the middle.
func damage_ring(at: Vector2, inner: float, outer: float, amount: float, push: float, struck: PackedInt32Array, by: int) -> void:
	for j in _around(at, outer):
		var d := Vector2(px[j] - at.x, pz[j] - at.y)
		var far := d.length()
		if far > outer + rad[j] or far < inner - rad[j] or struck.has(uid[j]):
			continue
		struck.append(uid[j])
		damage(j, amount, d.normalized() * push, by)


## A wave that runs outwards from `at`: whoever it reaches between these two circles is hurt once and thrown off his feet, see hurl.
func damage_wave(at: Vector2, inner: float, outer: float, amount: float, far: float, struck: PackedInt32Array, by: int) -> void:
	for j in _around(at, outer):
		var d := Vector2(px[j] - at.x, pz[j] - at.y).length()
		if d > outer + rad[j] or d < inner - rad[j] or struck.has(uid[j]):
			continue
		struck.append(uid[j])
		damage(j, amount, Vector2.ZERO, by)
		hurl(j, at, far)


## The hook: everyone on the line is hurt, dragged to just before whoever threw it, and held there. The king does not budge.
func reel(at: Vector2, dir: Vector2, length: float, half: float, amount: float, seconds: float, by: int) -> int:
	var struck := 0
	for t in TYPES:
		for i in range(t * SEG, t * SEG + count[t]):
			if state[i] != ALIVE:
				continue
			var d := Vector2(px[i] - at.x, pz[i] - at.y)
			var along := d.dot(dir)
			if along < 0.0 or along > length + rad[i] or absf(d.dot(dir.orthogonal())) > half + rad[i]:
				continue
			if t != EnemyTypes.BOSS:
				hold[i] = maxf(hold[i], now + (seconds if t < EnemyTypes.ELITE else seconds * 0.5))
			damage(i, amount, Vector2.ZERO, by)
			struck += 1
			if t == EnemyTypes.BOSS:
				continue
			var far := d.length()
			if far > 1.8:
				var pull := -d / far * (far - 1.6) * 7.5 * minf(EnemyTypes.PUSH[t], 1.0)
				kx[i] = pull.x
				kz[i] = pull.y
	return struck


## Slows whoever stands between two circles.
func slow_ring(at: Vector2, inner: float, outer: float, seconds: float) -> void:
	for j in _around(at, outer):
		var far := Vector2(px[j] - at.x, pz[j] - at.y).length()
		if far < outer + rad[j] and far > inner - rad[j]:
			slowed[j] = maxf(slowed[j], now + seconds)


## They stop and dance. The king only taps his foot.
func dance_area(at: Vector2, radius: float, seconds: float) -> void:
	root_area(at, radius, seconds)
	for t in EnemyTypes.BOSS:
		var b := buffers[t]
		for i in range(t * SEG, t * SEG + count[t]):
			if state[i] == ALIVE and frozen[i] <= now and clip[i] != THROWN and Vector2(px[i], pz[i]).distance_to(at) < radius + rad[i]:
				var k := (i - t * SEG) * STRIDE
				b[k + 14] = -2.0                    # see horde.gdshader
				b[k + 15] = now + seconds


## Drags everyone inside the circle to about two metres from its centre.
func pull_area(at: Vector2, radius: float) -> void:
	for j in _around(at, radius):
		var d := at - Vector2(px[j], pz[j])
		var far := d.length()
		if far < radius + rad[j] and far > 2.0:
			# A shove fades by a quarter every 1/30 s, so it carries 2/15 of its speed in metres.
			var pull := d / far * (far - 2.0) * 7.5 * minf(EnemyTypes.PUSH[j / SEG], 1.0)
			kx[j] = pull.x
			kz[j] = pull.y


## Living enemies in the grid cells that a circle (plus the largest body) can touch.
func _around(at: Vector2, radius: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var span := radius + 0.45 * EnemyTypes.SCALE[TYPES - 1]
	var x0 := clampi(int((at.x - span + HALF) / CELL), 0, GRID - 1)
	var x1 := clampi(int((at.x + span + HALF) / CELL), 0, GRID - 1)
	var z0 := clampi(int((at.y - span + HALF) / CELL), 0, GRID - 1)
	var z1 := clampi(int((at.y + span + HALF) / CELL), 0, GRID - 1)
	for cz in range(z0, z1 + 1):
		for cx in range(x0, x1 + 1):
			var j := head[cz * GRID + cx]
			while j >= 0:
				if state[j] == ALIVE:
					out.append(j)
				j = next[j]
	return out


## First living enemy touching the circle and not in `ignore`, or -1.
func first_hit(x: float, z: float, radius: float, ignore: PackedInt32Array) -> int:
	var cx := int((x + HALF) / CELL)
	var cz := int((z + HALF) / CELL)
	if cx < 1 or cz < 1 or cx >= GRID - 1 or cz >= GRID - 1:
		return -1
	for gz in range(cz - 1, cz + 2):
		for gx in range(cx - 1, cx + 2):
			var j := head[gz * GRID + gx]
			while j >= 0:
				var dx := px[j] - x
				var dz := pz[j] - z
				var r := radius + rad[j]
				if dx * dx + dz * dz < r * r and state[j] == ALIVE and not ignore.has(uid[j]):
					return j
				j = next[j]
	return -1


## Living enemies whose centre lies within the circle.
func within(at: Vector2, radius: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for j in _around(at, radius):
		if (px[j] - at.x) * (px[j] - at.x) + (pz[j] - at.y) * (pz[j] - at.y) < radius * radius:
			out.append(j)
	return out


## Closest living enemy within max_range and not in `ignore`, or -1. Searches outward ring by ring.
func nearest(at: Vector2, max_range: float, ignore := PackedInt32Array()) -> int:
	var cx := clampi(int((at.x + HALF) / CELL), 0, GRID - 1)
	var cz := clampi(int((at.y + HALF) / CELL), 0, GRID - 1)
	var best := -1
	var best_d := max_range * max_range
	var rings := int(max_range / CELL) + 1
	for ring in rings + 1:
		if best >= 0 and (ring - 1) * CELL * (ring - 1) * CELL > best_d:
			break
		for gz in range(maxi(cz - ring, 0), mini(cz + ring, GRID - 1) + 1):
			var edge := absi(gz - cz) == ring
			for gx in range(cx - ring, cx + ring + 1, 1 if edge else maxi(ring * 2, 1)):
				if gx < 0 or gx >= GRID:
					continue
				var j := head[gz * GRID + gx]
				while j >= 0:
					var dx := px[j] - at.x
					var dz := pz[j] - at.y
					var d := dx * dx + dz * dz
					if d < best_d and state[j] == ALIVE and (ignore.is_empty() or not ignore.has(uid[j])):
						best_d = d
						best = j
					j = next[j]
	return best


## `lures`, one per target: how many metres nearer than he is he seems to be.
func tick(dt: float, targets: PackedVector2Array, slots: PackedInt32Array, lures := PackedFloat32Array()) -> void:
	prev_now = now
	now += dt
	if dying > 0:
		_remove_dead()
	_build_grid()
	if targets.is_empty():
		return
	for t in TYPES:
		_move_type(t, dt, targets, slots, lures)


func _remove_dead() -> void:
	for t in TYPES:
		var s := t * SEG
		var b := buffers[t]
		var i := s + count[t] - 1
		while i >= s:
			if state[i] == DYING and until[i] <= now:
				var last := s + count[t] - 1
				if i != last:
					px[i] = px[last]
					pz[i] = pz[last]
					kx[i] = kx[last]
					kz[i] = kz[last]
					hp[i] = hp[last]
					full[i] = full[last]
					until[i] = until[last]
					frozen[i] = frozen[last]
					slowed[i] = slowed[last]
					hold[i] = hold[last]
					lands[i] = lands[last]
					fly_x[i] = fly_x[last]
					fly_z[i] = fly_z[last]
					aloft[i] = aloft[last]
					state[i] = state[last]
					clip[i] = clip[last]
					uid[i] = uid[last]
					var ka := (i - s) * STRIDE
					var kb := (last - s) * STRIDE
					for o in STRIDE:
						b[ka + o] = b[kb + o]
				uid[last] = 0               # or whoever remembers this place would go on chasing a ghost
				state[last] = DYING
				count[t] -= 1
				dying -= 1
			i -= 1


func _build_grid() -> void:
	var lx := px
	var lz := pz
	var h := head
	var nx := next
	var st := state
	h.fill(-1)
	for t in TYPES:
		var s := t * SEG
		for i in range(s, s + count[t]):
			if st[i] != ALIVE:
				continue
			var c := int((lz[i] + HALF) / CELL) * GRID + int((lx[i] + HALF) / CELL)
			nx[i] = h[c]
			h[c] = i


func _move_type(t: int, dt: float, targets: PackedVector2Array, slots: PackedInt32Array, lures: PackedFloat32Array) -> void:
	var s := t * SEG
	var b := buffers[t]
	var lx := px
	var lz := pz
	var lkx := kx
	var lkz := kz
	var st := state
	var cl := clip
	var h := head
	var nx := next
	var lr := rad
	var speed := EnemyTypes.SPEED[t] * haste
	var windup := EnemyTypes.WINDUP[t]
	var ice := frozen
	var mud := slowed
	var up := aloft
	var boss := t == EnemyTypes.BOSS
	var scale := EnemyTypes.SCALE[t]
	var my_rad := 0.45 * scale
	var reach := maxf(PlayerState.RADIUS + my_rad + 0.5, EnemyTypes.STANDOFF[t])
	var bomber := t == EnemyTypes.BOMBER
	var caster := t == EnemyTypes.CASTER
	if bomber:
		reach += 0.9
	var reach2 := reach * reach
	var pcount := targets.size()
	var lured := pcount > 1 and lures.size() == pcount
	var cells := terrain.cells
	var rocks := terrain.rocks
	var k := -STRIDE
	for i in range(s, s + count[t]):
		k += STRIDE
		var x := lx[i]
		var z := lz[i]
		if up[i] > 0.0 and now > up[i] + LAND:          # the eye has seen him come down and straighten up
			up[i] = 0.0
			b[k + 7] = 0.0
		if cl[i] >= THROWN and now < lands[i] + 0.01:
			_fly(t, i, dt, lands[i] - AIR)
			if now + dt > lands[i] + 0.01:
				thuds.append_array([lx[i], lz[i], float(t)])
			continue
		if up[i] > now - 0.01:
			_fly(t, i, dt if ice[i] <= now else 0.0, up[i] - 2.0 * (b[k + 7] - floorf(b[k + 7])))
			if now + dt > up[i] + 0.01:
				thuds.append_array([lx[i], lz[i], float(t)])
			continue
		if st[i] != ALIVE:
			b[k + 12] = 0.0
			b[k + 13] = 0.0
			continue
		if ice[i] > now and not boss:
			lkx[i] = 0.0
			lkz[i] = 0.0
			b[k + 12] = 0.0
			b[k + 13] = 0.0
			continue
		if cl[i] == THROWN:
			if b[k + 14] > 0.0:             # out of the ice: what he was doing took that much longer
				b[k + 18] += maxf(ice[i] - b[k + 14], 0.0)
				b[k + 14] = 0.0
				b[k + 15] = 0.0
			if now < b[k + 18] + DOWN:
				lkx[i] = 0.0
				lkz[i] = 0.0
				b[k + 12] = 0.0
				b[k + 13] = 0.0
				continue
			_set_clip(t, i, WALK, now)
		var slot := 0
		var dx := targets[0].x - x
		var dz := targets[0].y - z
		var d2 := dx * dx + dz * dz + 0.0001
		var feels := sqrt(d2) - lures[0] if lured else d2
		for p in range(1, pcount):
			var ex := targets[p].x - x
			var ez := targets[p].y - z
			var e2 := ex * ex + ez * ez + 0.0001
			var as_if := sqrt(e2) - lures[p] if lured else e2
			if as_if < feels:
				feels = as_if
				d2 = e2
				dx = ex
				dz = ez
				slot = p
		var inv := 1.0 / sqrt(d2)
		var pace := speed
		if d2 > HURRY_FROM * HURRY_FROM and t != EnemyTypes.BOSS:
			pace = speed * minf(1.0 + (1.0 / inv - HURRY_FROM) * 0.4, HURRY)
		dx *= inv
		dz *= inv
		var vx := lkx[i]
		var vz := lkz[i]
		lkx[i] = vx * 0.75
		lkz[i] = vz * 0.75
		var seek := 0.0
		if (boss and boss_holds) or hold[i] > now:
			pass
		elif d2 > reach2:
			seek = pace * (0.4 if ice[i] > now else (0.5 if mud[i] > now else 1.0))
			if cl[i] != WALK:
				_set_clip(t, i, WALK, now)
		elif cl[i] != ATTACK:
			_set_clip(t, i, ATTACK, now)
			until[i] = now + windup
		elif now >= until[i]:
			if bomber:
				kegs.append_array([x, z])
				hp[i] = 0.0
				_start_dying(t, i)
				b[k + 12] = 0.0
				b[k + 13] = 0.0
				continue
			elif caster:
				throws.append_array([x, z, float(slots[slot])])
				_set_clip(t, i, ATTACK, now)
				until[i] = now + EnemyTypes.CASTER_REST
			else:
				attacks.append(slots[slot])
				attacks.append(t)
				until[i] = now + SWING
		# Separation: the four cells nearest to this enemy, at most 12 neighbours from each.
		# An enemy touching someone ahead of it queues instead of pushing, so crowds do not collapse.
		var sx := 0.0
		var sz := 0.0
		var gx := (x + HALF) / CELL
		var gz := (z + HALF) / CELL
		var cx := int(gx)
		var cz := int(gz)
		var ox := 1 if gx - cx > 0.5 else -1
		var row := cz * GRID
		var row2 := row + (GRID if gz - cz > 0.5 else -GRID)
		for q in 4:
			var budget := 12
			var j := h[(row if q < 2 else row2) + cx + (ox if q & 1 else 0)]
			while j >= 0 and budget > 0:
				if j != i:
					var ax := x - lx[j]
					var az := z - lz[j]
					var a2 := ax * ax + az * az
					var sep := my_rad + lr[j]
					if a2 < sep * sep:
						var dist := sqrt(a2) + 0.02
						# Bigger bodies push smaller ones aside, not the other way round.
						var push := (sep - dist) * 9.0 / dist * minf(1.0, lr[j] / my_rad)
						sx += ax * push
						sz += az * push
						if ax * dx + az * dz < -0.5 * dist and lr[j] >= my_rad * 0.9:
							seek = 0.0
					budget -= 1
				j = nx[j]
		if boss:                                   # nobody shoves the king
			sx = 0.0
			sz = 0.0
		var s2 := sx * sx + sz * sz
		if s2 > 49.0:
			var cap := 7.0 / sqrt(s2)
			sx *= cap
			sz *= cap
		vx += sx + dx * seek
		vz += sz + dz * seek
		var x2 := clampf(x + vx * dt, -LIMIT, LIMIT)
		var z2 := clampf(z + vz * dt, -LIMIT, LIMIT)
		if not boss:
			var w := cells[int((z2 + HALF) / CELL) * GRID + int((x2 + HALF) / CELL)]
			if w >= 0:
				var rock := rocks[w]
				var wx := x2 - rock.x
				var wz := z2 - rock.y
				var w2 := wx * wx + wz * wz
				var body := rock.z + my_rad * 0.8
				if w2 < body * body and w2 > 0.0001:
					# Out of the rock, and a step along it, so nobody gets stuck head-on.
					var wi := 1.0 / sqrt(w2)
					var turn := -1.0 if wx * dz - wz * dx >= 0.0 else 1.0
					x2 = rock.x + wx * wi * body + wz * wi * turn * seek * dt * 0.7
					z2 = rock.y + wz * wi * body - wx * wi * turn * seek * dt * 0.7
		lx[i] = x2
		lz[i] = z2
		b[k] = dz * scale
		b[k + 2] = dx * scale
		b[k + 3] = x2
		b[k + 8] = -dx * scale
		b[k + 10] = dz * scale
		b[k + 11] = z2
		b[k + 12] = x - x2
		b[k + 13] = z - z2
