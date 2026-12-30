class_name HordeSim
extends RefCounted
## Enemies as packed arrays: no nodes, no physics bodies. Each type owns one contiguous segment.

const TYPES := 4
const SEG := 1536
const CAP := TYPES * SEG
const STRIDE := 20            ## 12 transform + 4 colour + 4 custom
const HALF := 57.6
const CELL := 1.8
const GRID := 64
const ALIVE := 0
const DYING := 1

const SPEED: Array[float] = [3.2, 5.0, 2.2, 3.0]
const SCALE: Array[float] = [1.0, 0.8, 1.6, 1.05]
const HP: Array[float] = [40.0, 25.0, 220.0, 35.0]

var count: Array[int] = [0, 0, 0, 0]
var px := PackedFloat32Array()
var pz := PackedFloat32Array()
var kx := PackedFloat32Array()
var kz := PackedFloat32Array()
var hp := PackedFloat32Array()
var until := PackedFloat32Array()
var rad := PackedFloat32Array()     ## body radius, fixed per segment
var state := PackedByteArray()
var clip := PackedByteArray()
var uid := PackedInt32Array()       ## stable id, what co-op would send
var head := PackedInt32Array()
var next := PackedInt32Array()
var buffers: Array[PackedFloat32Array] = []
var clip_row: Array[float] = []
var clip_len: Array[float] = []
var now := 0.0
var alive := 0
var dying := 0
var next_uid := 1
var kills := 0
var rng := RandomNumberGenerator.new()
var hit_events := PackedFloat32Array()    ## x, z, amount
var drop_events := PackedFloat32Array()   ## x, z
var t_grid := 0
var t_move := 0


func _init() -> void:
	rng.seed = 12345
	for a: PackedFloat32Array in [px, pz, kx, kz, hp, until, rad]:
		a.resize(CAP)
	state.resize(CAP)
	clip.resize(CAP)
	uid.resize(CAP)
	next.resize(CAP)
	head.resize(GRID * GRID)
	for t in TYPES:
		var b := PackedFloat32Array()
		b.resize(SEG * STRIDE)
		for i in SEG:
			rad[t * SEG + i] = 0.45 * SCALE[t]
		buffers.append(b)
	var row := 0
	for c: Array in EnemyMesh.CLIPS:
		clip_row.append(float(row))
		clip_len.append(-float(c[1]) if c[2] else float(c[1]))
		row += c[1]


func clear() -> void:
	count = [0, 0, 0, 0]
	alive = 0
	dying = 0
	head.fill(-1)
	hit_events.clear()
	drop_events.clear()


func spawn(t: int, x: float, z: float) -> void:
	if count[t] >= SEG:
		return
	var i := t * SEG + count[t]
	count[t] += 1
	alive += 1
	px[i] = x
	pz[i] = z
	kx[i] = 0.0
	kz[i] = 0.0
	hp[i] = HP[t]
	state[i] = ALIVE
	uid[i] = next_uid
	next_uid += 1
	var b := buffers[t]
	var k := (i - t * SEG) * STRIDE
	b[k + 5] = SCALE[t]
	b[k + 3] = x
	b[k + 11] = z
	b[k + 12] = 0.0
	b[k + 13] = 0.0
	b[k + 19] = -10.0
	_set_clip(t, i, 0, now - rng.randf())


func _set_clip(t: int, i: int, c: int, start: float) -> void:
	clip[i] = c
	var b := buffers[t]
	var k := (i - t * SEG) * STRIDE
	b[k + 16] = clip_row[c]
	b[k + 17] = clip_len[c]
	b[k + 18] = start


func damage(i: int, amount: float, push_x: float, push_z: float) -> void:
	if state[i] != ALIVE:
		return
	var t := i / SEG
	hp[i] -= amount
	kx[i] += push_x
	kz[i] += push_z
	buffers[t][(i - t * SEG) * STRIDE + 19] = now
	hit_events.append_array([px[i], pz[i], amount])
	if hp[i] <= 0.0:
		state[i] = DYING
		until[i] = now + 0.65
		_set_clip(t, i, 2, now)
		alive -= 1
		dying += 1
		kills += 1
		drop_events.append_array([px[i], pz[i]])


func damage_area(x: float, z: float, radius: float, amount: float) -> void:
	var r2 := radius * radius
	var x0 := clampi(int((x - radius + HALF) / CELL), 0, GRID - 1)
	var x1 := clampi(int((x + radius + HALF) / CELL), 0, GRID - 1)
	var z0 := clampi(int((z - radius + HALF) / CELL), 0, GRID - 1)
	var z1 := clampi(int((z + radius + HALF) / CELL), 0, GRID - 1)
	for cz in range(z0, z1 + 1):
		for cx in range(x0, x1 + 1):
			var j := head[cz * GRID + cx]
			while j >= 0:
				var dx := px[j] - x
				var dz := pz[j] - z
				var d2 := dx * dx + dz * dz
				if d2 < r2:
					var inv := 5.0 / sqrt(d2 + 0.01)
					damage(j, amount, dx * inv, dz * inv)
				j = next[j]


## First living enemy touching the circle, or -1.
func first_hit(x: float, z: float, radius: float) -> int:
	var gx := (x + HALF) / CELL
	var gz := (z + HALF) / CELL
	var cx := int(gx)
	var cz := int(gz)
	if cx < 1 or cz < 1 or cx >= GRID - 1 or cz >= GRID - 1:
		return -1
	var ox := 1 if gx - cx > 0.5 else -1
	var oz := 1 if gz - cz > 0.5 else -1
	var r2 := radius * radius
	for q in 4:
		var j := head[(cz + (oz if q > 1 else 0)) * GRID + cx + (ox if q & 1 else 0)]
		while j >= 0:
			var dx := px[j] - x
			var dz := pz[j] - z
			if dx * dx + dz * dz < r2 and state[j] == ALIVE:
				return j
			j = next[j]
	return -1


func tick(dt: float, players: PackedVector2Array) -> void:
	now += dt
	if dying > 0:
		_remove_dead()
	var t0 := Time.get_ticks_usec()
	_build_grid()
	var t1 := Time.get_ticks_usec()
	for t in TYPES:
		_move_type(t, dt, players)
	var t2 := Time.get_ticks_usec()
	t_grid = t1 - t0
	t_move = t2 - t1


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
					until[i] = until[last]
					state[i] = state[last]
					clip[i] = clip[last]
					uid[i] = uid[last]
					var ka := (i - s) * STRIDE
					var kb := (last - s) * STRIDE
					for o in STRIDE:
						b[ka + o] = b[kb + o]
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


func _move_type(t: int, dt: float, players: PackedVector2Array) -> void:
	var s := t * SEG
	var n := count[t]
	var b := buffers[t]
	var lx := px
	var lz := pz
	var lkx := kx
	var lkz := kz
	var st := state
	var cl := clip
	var h := head
	var nx := next
	var speed := SPEED[t]
	var scale := SCALE[t]
	var lr := rad
	var my_rad := 0.45 * scale
	var reach2 := (0.9 + 0.5 * scale) * (0.9 + 0.5 * scale)
	var lim := HALF - CELL * 1.5
	var pcount := players.size()
	var p0 := players[0]
	var k := -STRIDE
	for i in range(s, s + n):
		k += STRIDE
		var x := lx[i]
		var z := lz[i]
		if st[i] != ALIVE:
			b[k + 12] = 0.0
			b[k + 13] = 0.0
			continue
		var tx := p0.x
		var tz := p0.y
		if pcount > 1:
			var best := INF
			for p in players:
				var q := (p.x - x) * (p.x - x) + (p.y - z) * (p.y - z)
				if q < best:
					best = q
					tx = p.x
					tz = p.y
		var dx := tx - x
		var dz := tz - z
		var d2 := dx * dx + dz * dz + 0.0001
		var inv := 1.0 / sqrt(d2)
		dx *= inv
		dz *= inv
		var vx := lkx[i]
		var vz := lkz[i]
		lkx[i] = vx * 0.75
		lkz[i] = vz * 0.75
		var seek := 0.0
		if d2 > reach2:
			seek = speed
			if cl[i] != 0:
				_set_clip(t, i, 0, now)
		elif cl[i] != 1:
			_set_clip(t, i, 1, now)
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
						var push := (sep - dist) * 9.0 / dist
						sx += ax * push
						sz += az * push
						if ax * dx + az * dz < -0.5 * dist:
							seek = 0.0
					budget -= 1
				j = nx[j]
		var s2 := sx * sx + sz * sz
		if s2 > 49.0:                              # cap the shove at 7 m/s
			var cap := 7.0 / sqrt(s2)
			sx *= cap
			sz *= cap
		vx += sx + dx * seek
		vz += sz + dz * seek
		var x2 := clampf(x + vx * dt, -lim, lim)
		var z2 := clampf(z + vz * dt, -lim, lim)
		lx[i] = x2
		lz[i] = z2
		var sn := dx * scale
		var cs := dz * scale
		b[k] = cs
		b[k + 2] = sn
		b[k + 3] = x2
		b[k + 8] = -sn
		b[k + 10] = cs
		b[k + 11] = z2
		b[k + 12] = x - x2
		b[k + 13] = z - z2


## Share of living enemies whose nearest neighbour overlaps them by more than 40 %. Slow, test only.
func overlap_share() -> float:
	var bad := 0
	for t in TYPES:
		for i in range(t * SEG, t * SEG + count[t]):
			if state[i] != ALIVE:
				continue
			var found := false
			for u in TYPES:
				for j in range(u * SEG, u * SEG + count[u]):
					var lim := 0.6 * (rad[i] + rad[j])
					if j != i and state[j] == ALIVE and absf(px[j] - px[i]) < lim \
							and Vector2(px[j] - px[i], pz[j] - pz[i]).length() < lim:
						found = true
						break
				if found:
					break
			if found:
				bad += 1
	return float(bad) / maxi(alive, 1)
