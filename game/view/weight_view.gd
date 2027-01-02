class_name WeightView
extends Node3D
## What a heavy hero does to the world around him: dust and stones where his axe goes round, the ground that breaks where he
## lands, his footfalls, and the push all this gives the camera. The barbarian, see HeroMotion.size; and the mage's meteor.

const SWAY := 34.0                 ## how stiffly the camera comes back, and how soon it is still
const STILL := 7.5
const NEAR := 14.0                 ## metres; a friend further away does not shake my picture
const BONE := Color(0.86, 0.82, 0.7)

var rubble := Rubble.new()
var blasts: Blasts
var sides: Sides
var hushed := false                ## a picture in the lobby makes no sound
var push := Vector3.ZERO           ## where the camera is beside its place
var rumble := 0.0                  ## the ground still trembles, 1..0
var _speed := Vector3.ZERO
var _clock := 0.0
var _step := PackedInt32Array()
var _deep := PackedFloat32Array()  ## how deep the axe was in the ground, and where
var _head := PackedVector2Array()


func _ready() -> void:
	add_child(rubble)


func after_tick(sim: RunSim, heroes: Array[HeroView], eye: int, loud: float) -> void:
	rubble.tone = {Maps.VAULT: Color(0.62, 0.74, 0.86)}.get(sim.map, Color(0.5, 0.45, 0.38))
	_step.resize(heroes.size())
	_deep.resize(heroes.size())
	_head.resize(heroes.size())
	for s in sim.swings:
		var slot: int = s["slot"]
		var p := sim.players[slot]
		if p.hero == Hero.BARBARIAN and not sides.hides(slot):
			_swing(sim, s, p, _share(p, slot, eye, sim) * lerpf(1.0, 0.6, loud))
	for b in sim.bursts:
		var who: int = b["by"]
		if who < 0 or who >= heroes.size() or sim.players[who].hero != Hero.BARBARIAN or sides.hides(who):
			continue
		var at: Vector2 = b["at"]
		var r: float = b["radius"]
		match b["kind"]:
			&"quake":
				rubble.plates(at, r * 0.62, 9, 0.85)
				rubble.plates(at, r * 0.95, 11, 0.55, 0.05)
				rubble.chips(at, Vector2.ZERO, 14, 4.0, 0.3)
				blasts.ring(at, r * 0.5, r * BarbarianHero.SHOCK, Blasts.DUST, 20)
				rubble.plates(at, r * 1.25, 12, 0.4, 0.11)            # the shock runs outwards under their feet
				rubble.chips(at, Vector2.ZERO, 10, 6.5, 0.16, rubble.tone, 0.05)
				var felt := _share(sim.players[who], who, eye, sim)
				_kick(Vector3(0, -8.5, 0) * felt)
				rumble = maxf(rumble, felt * lerpf(1.0, 0.5, loud))
			&"ripple":
				rubble.plates(at, r - BarbarianHero.RIPPLE * 0.5, 18, 0.7)
				rubble.chips(at, Vector2.ZERO, 6, 5.0, 0.22)
				_kick(Vector3(0, -3.5, 0) * _share(sim.players[who], who, eye, sim))
	for m in sim.impacts:
		var who: int = m["by"]
		if who < 0 or sides.hides(who):
			continue
		var at: Vector2 = m["at"]                     # a rock out of the sky
		var r: float = m["radius"]
		rubble.plates(at, r * 0.5, 8, 0.7)
		rubble.plates(at, r * 0.85, 10, 0.42, 0.05)
		rubble.chips(at, Vector2.ZERO, 12, 4.6, 0.24, Color(0.3, 0.2, 0.16))
		var felt := 1.0 if who == eye else _share(sim.players[who], who, eye, sim)
		_kick(Vector3(0, -6.0, 0) * felt)
		rumble = maxf(rumble, 0.8 * felt * lerpf(1.0, 0.5, loud))
	for i in heroes.size():
		_walk(sim.players[i], heroes[i].motion, i, i == eye)
		if heroes[i].motion is BarbarianMotion and not sides.hides(i):
			_plough(sim.players[i], heroes[i], i, _share(sim.players[i], i, eye, sim))
		if sim.players[i].gather_left > 0.0 and not sides.hides(i):
			_gather(sim.players[i], _share(sim.players[i], i, eye, sim))


## A friend shakes it less, and less the further away he is.
func _share(p: PlayerState, slot: int, eye: int, sim: RunSim) -> float:
	return 1.0 if slot == eye else 0.4 * clampf(1.0 - p.pos.distance_to(sim.players[eye].pos) / NEAR, 0.0, 1.0)


func _kick(speed: Vector3) -> void:
	_speed = (_speed + speed).limit_length(9.0)


## The blade tears up dust as it goes round, and the picture goes with it.
func _swing(sim: RunSim, s: Dictionary, p: PlayerState, share: float) -> void:
	var way: float = s["way"]
	var far: float = s["reach"]
	var arc := deg_to_rad(s["arc"])
	var ahead := Exact.facing(p.facing)
	var along := Vector2(ahead.y, -ahead.x) * way
	var n := 5 + int(arc * 1.6)
	for k in n:
		var t := (k + 0.5) / n
		var a := (t - 0.5) * arc * way
		var d := Vector2(sin(p.facing + a), cos(p.facing + a))
		var go := Vector2(d.y, -d.x) * way
		var at := p.pos + d * far * randf_range(0.72, 0.95)
		blasts.puff(Vector3(at.x, 0.12, at.y), Vector3(go.x * 2.6 + d.x, randf_range(0.5, 1.3), go.y * 2.6 + d.y), 0.16, randf_range(0.3, 0.5), randf_range(0.35, 0.55), Blasts.DUST, 24.0, maxf(t - 0.5, 0.0) * 0.3)
	var hits: int = s["hits"]
	if hits == 0:
		_kick(Vector3(along.x, 0, along.y) * 1.2 * share)
		return
	_kick((Vector3(along.x, 0, along.y) * 3.4 + Vector3(ahead.x, 0, ahead.y) * 1.6) * share * (0.6 if s["raging"] else 1.0))
	# What is left of whom it broke goes the way of the blade.
	var d := sim.horde.deaths
	var left := 5
	for i in range(0, d.size(), 4):
		var at := Vector2(d[i], d[i + 1])
		if left > 0 and at.distance_to(p.pos) < far + 1.0:
			left -= 1
			var out := (at - p.pos).normalized()
			rubble.chips(at, (out + Vector2(out.y, -out.x) * way * 0.7).normalized(), 4, 3.4, 0.13, BONE, 0.1)


## The head of the axe goes into the ground at the end of a falling blow, and comes out of it with the next one.
func _plough(p: PlayerState, hero: HeroView, slot: int, share: float) -> void:
	var deep := (hero.motion as BarbarianMotion).planted
	var was := _deep[slot]
	var old := _head[slot]
	_deep[slot] = deep
	if deep <= 0.3 and was <= 0.3:
		return
	var spot := hero.skeleton.global_transform * (hero.motion as BarbarianMotion).head_place()
	var at := Vector2(spot.x, spot.z)
	_head[slot] = at
	if at.distance_to(blasts.focus) > Blasts.SEEN or p.gather_left > 0.0 or p.dash_left > 0.0 or hero.motion.skill < 1.6:
		return                                        # the leap breaks the ground in its own way
	if deep > 0.55 and was <= 0.55:
		rubble.plates(at, 0.5, 6, 0.42)
		rubble.chips(at, (at - p.pos).normalized() * 0.5, 6, 2.6, 0.17)
		blasts.ring(at, 0.3, 1.2, Blasts.DUST, 8)
		_kick(Vector3(0, -2.4, 0) * share)
	elif deep < 0.75 and was >= 0.75:
		var go := (at - old).normalized()
		rubble.chips(at, go * 1.3, 8, 3.2, 0.18)
		blasts.ring(at, 0.2, 1.0, Blasts.DUST, 6)
	elif deep > 0.3 and at.distance_to(old) > 0.05 and at.distance_to(old) < 1.5:
		blasts.puff(Vector3(at.x, 0.12, at.y), Vector3(randf_range(-0.6, 0.6), randf_range(0.6, 1.4), randf_range(-0.6, 0.6)), 0.14, randf_range(0.25, 0.4), randf_range(0.3, 0.5), Blasts.DUST, 24.0)


## He crouches: dust is drawn in from all around, pebbles jump, and the ground sinks under him.
func _gather(p: PlayerState, share: float) -> void:
	var t := 1.0 - p.gather_left / BarbarianHero.GATHER
	if t < 0.06:
		blasts.ring(p.pos, 0.5, 1.5, Blasts.DUST, 9)
		rubble.plates(p.pos, 0.95, 7, 0.34)
		_kick(Vector3(0, -2.6, 0) * share)
	elif t < 0.8:
		for n in 2:
			var out := Vector2.from_angle(randf() * TAU)
			var from := p.pos + out * randf_range(1.9, 2.7)
			blasts.puff(Vector3(from.x, 0.15, from.y), Vector3(-out.x * 6.0, randf_range(0.1, 0.7), -out.y * 6.0), 0.3, 0.1, 0.32, Blasts.DUST, 24.0)
		if randf() < 0.3:
			rubble.chips(p.pos + Vector2.from_angle(randf() * TAU) * randf_range(0.8, 1.6), Vector2.ZERO, 1, 0.5, 0.1)
	rumble = maxf(rumble, 0.34 * t * share)


## Every step of his is felt: dust from under the foot, and for himself a little of the camera.
func _walk(p: PlayerState, motion: HeroMotion, slot: int, mine: bool) -> void:
	var step := int(motion.stride * 2.0)
	if step == _step[slot]:
		return
	_step[slot] = step
	if motion.size <= HeroMotion.RIG_SCALE * 1.1 or not p.alive or not p.moving or p.dash_left > 0.0 or p.pos.distance_to(blasts.focus) > Blasts.SEEN:
		return
	var v := (p.pos - p.prev_pos).normalized()
	var foot := p.pos + v * 0.25 + v.orthogonal() * (0.3 if step == 0 else -0.3)
	for n in 5:
		var out := Vector2.from_angle(n * TAU / 5.0 + randf())
		blasts.puff(Vector3(foot.x, 0.07, foot.y), Vector3(out.x * 1.7, randf_range(0.3, 0.8), out.y * 1.7), 0.1, randf_range(0.2, 0.3), randf_range(0.3, 0.45), Blasts.DUST, 24.0)
	if mine:
		_kick(Vector3(0, -0.55, 0))
		if is_instance_valid(Sounds.here) and not hushed:
			Sounds.here.play(&"tread", 1.0, 0.0, 0.1)


func render(dt: float) -> void:
	rubble.render(dt)
	_clock += dt
	rumble = move_toward(rumble, 0.0, dt * 1.9)
	var left := minf(dt, 0.1)
	while left > 0.0:                       # a spring, in steps small enough for any picture rate
		var h := minf(left, 1.0 / 120.0)
		_speed += (-push * SWAY * SWAY * 0.55 - _speed * STILL * 2.0) * h
		push += _speed * h
		left -= h


## The spring and the trembling together. Slow enough that nothing on the screen blurs.
func jolt() -> Vector3:
	var strong := rumble * rumble * 0.13
	return push + Vector3(sin(_clock * 53.0), sin(_clock * 41.0 + 1.0), 0.0) * strong
