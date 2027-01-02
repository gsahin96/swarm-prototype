class_name BarbarianMotion
extends HeroMotion
## A giant with one axe as long as himself, and it is heavier than he is. His blows go round like a lying eight: one falls from
## over his right shoulder and ends with its head in the ground on his left; the next tears it out of there, goes up through
## whoever stands before him and carries it back onto his shoulder. The hips go first, the axe comes last, and it drags him along.

const GRIP := -0.42             ## the left hand on the shaft, seen from the right one
const LONG := 1.16              ## from the right hand to the middle of the head
const FIRST_REACH := 4.2
const STUCK := 0.34             ## seconds the axe stays in the ground he broke
const RISE := 0.4               ## and he needs to get up

# One blow, seen from him: t = 0 lying where the last one left it, 1 as it meets them, 2 lying on the other side.
# When, where the head of the axe is (round to his left, up; 1 = on the ground), its edge (0 level, 1 upright), the right hand from
# the chest (left, up, ahead), the trunk (turned, bent forward, leaning over to his left), the hips (left, up, ahead).
const FALLS: Array = [
	[0.00, -2.55, 0.42, 0.0, 0.0, -0.24, 0.10, 0.24, -0.30, 0.10, -0.04, -0.03, -0.03, 0.00],
	[0.34, -2.75, 0.62, 0.0, 0.0, -0.24, 0.30, 0.10, -0.80, -0.16, -0.16, -0.10, 0.02, -0.07],
	[0.64, -2.70, 0.92, 0.0, 0.0, -0.18, 0.40, 0.08, -0.92, -0.24, -0.18, -0.11, 0.06, -0.06],
	[0.84, -1.75, 0.66, 0.0, 0.0, -0.10, 0.26, 0.34, -0.34, 0.06, -0.06, -0.02, 0.00, 0.06],
	[1.00, 0.02, 0.02, 0.0, 0.1, 0.00, -0.08, 0.48, 0.26, 0.48, 0.06, 0.05, -0.13, 0.15],
	[1.20, 1.22, -0.18, 0.3, 0.2, 0.16, -0.20, 0.44, 0.92, 0.66, 0.14, 0.11, -0.19, 0.14],
	[1.48, 2.06, -0.30, 1.0, 0.7, 0.20, -0.28, 0.38, 1.02, 0.62, 0.12, 0.12, -0.17, 0.08],
	[2.00, 1.98, -0.30, 1.0, 1.0, 0.18, -0.30, 0.36, 0.72, 0.48, 0.08, 0.06, -0.10, 0.03]]
const TEARS: Array = [
	[0.00, 1.98, -0.30, 1.0, 1.0, 0.18, -0.30, 0.36, 0.72, 0.48, 0.08, 0.06, -0.10, 0.03],
	[0.30, 2.18, -0.30, 1.0, 1.0, 0.22, -0.32, 0.34, 1.00, 0.72, 0.16, 0.10, -0.22, -0.02],
	[0.60, 2.25, -0.28, 0.9, 0.7, 0.20, -0.30, 0.38, 0.74, 0.70, 0.12, 0.06, -0.22, 0.00],
	[0.83, 1.72, -0.22, 0.45, 0.3, 0.12, -0.22, 0.46, 0.20, 0.52, 0.02, -0.02, -0.15, 0.08],
	[1.00, -0.02, 0.04, 0.0, 0.1, 0.00, -0.06, 0.48, -0.24, 0.26, -0.06, -0.07, -0.05, 0.12],
	[1.20, -1.08, 0.50, 0.0, 0.1, -0.10, 0.18, 0.40, -0.78, -0.06, -0.12, -0.11, 0.03, 0.08],
	[1.50, -2.30, 1.00, 0.0, 0.0, -0.16, 0.40, 0.14, -0.94, -0.26, -0.12, -0.12, 0.07, -0.05],
	[2.00, -2.55, 0.42, 0.0, 0.0, -0.24, 0.10, 0.24, -0.30, 0.10, -0.04, -0.03, -0.03, 0.00]]
enum { AZ = 1, EL, LOW, EDGE, HX, HY, HZ, TWIST, BEND, SIDE, SX, SY, SZ }

var side := -1.0                ## where the axe lies now: -1 on his right shoulder, 1 in the ground on his left
var turned := 0.0               ## how far round he is in a full turn
var spins := false              ## the last blow went all the way round
var axe := 1.0                  ## how much bigger it is than the one he began with: it grows with its reach
var planted := 0.0              ## how deep the head is in the ground: WeightView lets it plough
var _strikes := 0
var _drew := Vector3.ZERO       ## where the axe points


func _init() -> void:
	super()
	size = 1.42
	room = 4.2
	turn = 7.5
	hold = 7.0 / 60.0
	spring = Vector2(4.6, 0.62)
	steps = 0.76
	tread = 2.1


func _fired(p: PlayerState) -> bool:
	var new := p.strikes != _strikes
	_strikes = p.strikes
	return new


func after_tick(p: PlayerState) -> void:
	super(p)
	if shot == 0.0:
		side = 1.0 if p.strikes % 2 == 0 or p.wrath_left > 0.0 else -1.0
		spins = p.evolved(&"cleave") or p.blade_arc + p.extra * BarbarianHero.EXTRA_ARC > 300.0


func turning(p: PlayerState) -> float:
	# While it drags him he goes where it goes. In the rules he may look elsewhere already.
	if shot < BarbarianHero.DRAG_MOST * p.bolt_interval / Hero.of(p.hero).pace(p) * 0.7 and shots > 0 and p.dash_left <= 0.0 and p.gather_left <= 0.0:
		return 2.5
	return maxf(turn * 1.5, 14.0 if p.bolt_wait < 0.3 or p.gather_left > 0.0 else 0.0)


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var me := Hero.of(p.hero)
	axe = lerpf(axe, clampf(WarriorHero.reach(p) / FIRST_REACH, 1.0, 1.4), 1.0 - exp(-6.0 * _dt))
	var pace := me.pace(p)
	var left := p.bolt_wait / pace
	var follow := me.drag(p) / pace
	var lead := me.windup(p) / pace
	var beat := stride * TAU
	var breath := sin(_idle * 1.9)
	# Every step rolls through the whole body: shoulder down over the leg that carries him.
	_lean(target, lerpf(0.2 + 0.03 * breath, 0.34, effort), 0.2 * sin(beat) * effort)
	target[HIPS] = rz(0.09 * sin(beat) * effort) * target[HIPS]
	target[CHEST] = ry(0.24 * sin(beat) * effort) * target[CHEST]
	pull(target, HEAD, rx(0.1) * rz(0.08 * sin(beat) * effort), 0.75)
	_plant(target, 0.36, 0.14)
	_waddle(target)
	sink.y -= lerpf(0.07 + 0.012 * breath, 0.03, effort)
	turned = 0.0
	planted = 0.0
	if p.wrath_left > 0.0:
		return _whirl(target, sink, beat)
	if shot < follow and shots > 0:
		var t := _felt(p, follow) / follow
		sink = _blow(target, sink, side, 1.0 + t, beat)
		if spins:                                        # once round, and the axe ends where it would have
			turned = side * TAU * (1.0 - pow(1.0 - clampf(t / 0.85, 0.0, 1.0), 2.2))
			_spin(target, turned)
	elif left < lead and (ready or shot < 2.2):
		sink = _blow(target, sink, -side, 1.0 - left / lead, beat)
	else:
		sink = _blow(target, sink, side, 2.0, beat)
		if shot > 2.2 and not ready:
			sink = _shoulder(target, sink, beat, smoothstep(2.2, 2.9, shot))
	var total := BarbarianHero.GATHER + BarbarianHero.LEAP_SECONDS
	if p.casts > 0:
		if p.gather_left > 0.0:
			sink = _gather(target, sink, 1.0 - p.gather_left / BarbarianHero.GATHER, 1.0)
		elif p.dash_left > 0.0 and skill < total + 0.1:
			var flight := clampf(1.0 - p.dash_left / BarbarianHero.LEAP_SECONDS, 0.0, 1.0)
			sink = _hew(target, sink, flight, 1.0)
		elif skill < total + STUCK + RISE:
			sink = _hew(target, sink, 1.0, 1.0 - smoothstep(total + STUCK, total + STUCK + RISE, skill))
	if ult < 0.9:
		sink = _overlay(target, sink, &"power_up", lerpf(0.55, 1.75, ult / 0.9), envelope(ult, 0.08, 0.9, 0.25))
	return sink


## Legs as thick as his do not pass each other on a line.
func _waddle(target: Array[Quaternion]) -> void:
	for right: bool in [true, false]:
		var out := 0.15 * (-1.0 if right else 1.0) * effort
		for b: int in [R_LEG, R_SHIN] if right else [L_LEG, L_SHIN]:
			target[b] = rz(out) * target[b]


## Both hands on the shaft: the right one at `place` seen from the chest, the axe turned to `way`, the left one further down.
func _wield(target: Array[Quaternion], sink: Vector3, place: Vector3, way: Quaternion, share := 1.0) -> void:
	_hand_to(target, sink, true, place, Vector3(-0.9, -0.6, -0.3), share)
	pull(target, R_HAND, way, share)
	var chest := _chest_place(target, sink)
	var grip := chest + target[CHEST] * place + target[R_HAND] * Vector3(0.0, 0.0, GRIP * axe)
	_hand_to(target, sink, false, target[CHEST].inverse() * (grip - chest), Vector3(0.9, -0.6, -0.3), share)
	pull(target, L_HAND, target[R_HAND], share)


static func _key(keys: Array, t: float, what: int) -> float:
	var n := 0
	while n < keys.size() - 2 and t >= keys[n + 1][0]:
		n += 1
	var a: Array = keys[n]
	var b: Array = keys[n + 1]
	var before: Array = keys[maxi(n - 1, 0)]
	var after: Array = keys[mini(n + 2, keys.size() - 1)]
	var long: float = b[0] - a[0]
	var k := clampf((t - a[0]) / long, 0.0, 1.0)
	# Slopes from both neighbours, none where he comes to rest: no corner in it, and no swing beyond a pose that stands.
	var in_ := 0.0 if n == 0 else _slope(before, a, b, what) * long
	var out := 0.0 if n == keys.size() - 2 else _slope(a, b, after, what) * long
	var kk := k * k
	return (2.0 * kk * k - 3.0 * kk + 1.0) * a[what] + (kk * k - 2.0 * kk + k) * in_ + (3.0 * kk - 2.0 * kk * k) * b[what] + (kk * k - kk) * out


static func _slope(a: Array, b: Array, c: Array, what: int) -> float:
	var one: float = (b[what] - a[what]) / (b[0] - a[0])
	var two: float = (c[what] - b[what]) / (c[0] - b[0])
	return 0.0 if one * two <= 0.0 else 2.0 * one * two / (one + two) if absf(one + two) > 0.0001 else 0.0


## One blow: `to` = 1 falls from his right shoulder to the ground on his left, -1 comes back out of it.
func _blow(target: Array[Quaternion], sink: Vector3, to: float, t: float, beat: float) -> Vector3:
	var keys := FALLS if to > 0.0 else TEARS
	var calm := 1.0 - effort
	# The same movement runs through him from below: first the hips, then the trunk, then the shoulders, then the axe.
	var early := minf(t + 0.07, 2.0)
	var twist := _key(keys, t, TWIST)
	var bend := _key(keys, t, BEND)
	var over := _key(keys, t, SIDE)
	var roll := 0.16 * sin(beat) * effort * (1.0 if t <= 0.0 or t >= 2.0 else 0.4)
	target[HIPS] = ry(_key(keys, early, TWIST) * 0.34 * calm) * target[HIPS]
	pull(target, SPINE, ry(_key(keys, minf(t + 0.035, 2.0), TWIST) * 0.6) * rx(0.08 + bend * 0.5) * rz(-over * 0.5))
	pull(target, CHEST, ry(twist + roll) * rx(0.1 + bend) * rz(-over))
	pull(target, HEAD, ry(twist * 0.3) * rx(0.14 + bend * 0.2))           # his eyes stay on them
	sink.x += _key(keys, t, SX) * calm
	sink.y += _key(keys, t, SY) * lerpf(1.0, 0.5, effort)
	sink.z += _key(keys, t, SZ) * calm
	if effort < 0.6:
		_step(target, to, t, 1.0 - effort / 0.6)
	var place := Vector3(_key(keys, t, HX), _key(keys, t, HY), _key(keys, t, HZ))
	var low := _key(keys, t, LOW)
	_wield(target, sink, place, _points(target, sink, place, _key(keys, t, AZ), _key(keys, t, EL), low, _key(keys, t, EDGE), to))
	planted = low
	return sink


## The axe with its head round at `az` and up at `el`, or as far down as the ground is.
func _points(target: Array[Quaternion], sink: Vector3, place: Vector3, az: float, el: float, low: float, edge: float, to: float) -> Quaternion:
	if low > 0.0:
		var high := (_chest_place(target, sink) + target[CHEST] * place).y
		el = lerpf(el, -asin(clampf((high - (0.1 + 0.36 * edge) * axe) / (LONG * axe), -0.5, 0.8)), low)
	elif el < 0.0:
		el /= axe
	_drew = Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
	var along := Vector3(cos(az), 0.0, -sin(az)) * to
	return frame(_drew, along.lerp(Vector3.UP, edge))


## Where its head is, from his feet, as he is drawn without his size.
func head_place() -> Vector3:
	return bone_place(R_HAND) + pose[R_HAND] * Vector3(0.0, 0.0, LONG * axe)


## The foot on the side the axe goes to comes forward with the blow, and he stamps it down just before.
func _step(target: Array[Quaternion], to: float, t: float, share: float) -> void:
	var lifts := smoothstep(0.3, 0.62, t) * (1.0 - smoothstep(0.66, 0.92, t))
	var out := smoothstep(0.45, 0.92, t)
	var near := L_LEG if to > 0.0 else R_LEG
	var back := R_LEG if to > 0.0 else L_LEG
	# Before it he stands as the last blow left him: the other foot ahead.
	var thigh := lerpf(0.34, -0.72, out) - 0.62 * lifts
	pull(target, near, rx(thigh) * rz(0.3 * to), share)
	pull(target, near + 1, rx(lerpf(0.66, 0.3, out) + 0.5 * lifts) * rz(0.16 * to), share)
	pull(target, back, rx(lerpf(-0.72, 0.34, out)) * rz(-0.3 * to), share)
	pull(target, back + 1, rx(lerpf(0.3, 0.66, out)) * rz(-0.16 * to), share)


## Nobody left to fight: up on the shoulder with it.
func _shoulder(target: Array[Quaternion], sink: Vector3, beat: float, share: float) -> Vector3:
	planted *= 1.0 - share
	pull(target, SPINE, rx(0.1), share)
	pull(target, CHEST, ry(0.22 + 0.16 * sin(beat) * effort) * rx(0.14) * rz(0.12 * sin(beat) * effort), share)
	_hand_to(target, sink, true, Vector3(-0.3, -0.16, 0.36), Vector3(-0.8, -0.9, 0.0), share)
	pull(target, R_HAND, target[CHEST] * frame(Vector3(-0.28, 0.5, -0.82), Vector3(0.9, 0.3, 0.0)), share)
	_hand_to(target, sink, false, Vector3(0.52, -0.42, 0.14 - 0.3 * sin(beat) * effort), Vector3(0.8, 0.0, -0.8), share)
	pull(target, L_HAND, rx(0.3), share)
	return sink


## Down on his haunches, the axe far behind him, every muscle shaking: then it all comes out at once. `t`: how much of it is over.
func _gather(target: Array[Quaternion], sink: Vector3, t: float, share: float) -> Vector3:
	var down := 1.0 - pow(1.0 - clampf(t / 0.6, 0.0, 1.0), 2.4)
	var shake := sin(t * 46.0) * 0.035 * smoothstep(0.3, 1.0, t)
	pull(target, HIPS, rx(0.2 * down), share)
	pull(target, SPINE, rx(0.55 * down) * ry(-0.3 * down), share)
	pull(target, CHEST, ry(-0.62 * down + shake) * rx(0.86 * down + shake), share)
	pull(target, HEAD, ry(-0.1 * down) * rx(-0.1 * down), share)
	for right: bool in [true, false]:
		var out := -1.0 if right else 1.0
		pull(target, R_LEG if right else L_LEG, rx(-1.28 * down) * rz(0.5 * out * down), share)
		pull(target, R_SHIN if right else L_SHIN, rx(0.72 * down) * rz(0.24 * out * down), share)
	sink.y -= (0.44 + shake * 0.3) * down * share
	sink.z -= 0.1 * down * share
	var place := Vector3(-0.3, -0.2, 0.2).lerp(Vector3(-0.34, -0.3, 0.12), down)
	_wield(target, sink, place, _points(target, sink, place, -2.5 - 0.25 * down, 0.1, 0.85 * down, 0.8, 1.0), share)
	planted = maxf(planted * (1.0 - share), 0.7 * down * share)
	return sink


## Out of the crouch with the axe flying up behind him, hanging in the air bent back like a bow, and down with all of it.
## `t`: how much of the leap is over.
func _hew(target: Array[Quaternion], sink: Vector3, t: float, share: float) -> Vector3:
	var up := smoothstep(0.0, 0.42, t)
	var down := smoothstep(0.66, 1.0, t)
	down *= down
	pull(target, HIPS, rx(lerpf(0.1, -0.16, up) * (1.0 - down) + 0.16 * down), share)
	pull(target, SPINE, rx(lerpf(lerpf(0.3, -0.34, up), 0.5, down)), share)
	pull(target, CHEST, ry(-0.5 * (1.0 - up)) * rx(lerpf(lerpf(0.5, -0.52, up), 0.92, down)), share)
	pull(target, HEAD, rx(lerpf(-0.05, 0.4, down)), share)
	var place := Vector3(-0.3, -0.16, 0.24).lerp(Vector3(-0.02, 0.46, 0.04), up).lerp(Vector3(-0.02, -0.22, 0.5), down)
	# Round behind his back and over his head: -2.6 is down behind him.
	var round_ := lerpf(lerpf(-3.5, -2.45, up), 0.0, down)
	var way := rx(round_)
	if down > 0.6:
		way = way.slerp(_points(target, sink, place, 0.0, -0.3, 1.0, 1.0, 1.0), (down - 0.6) / 0.4)
	_wield(target, sink, place, way, share)
	# The legs trail, come up, and take it all as he lands.
	for right: bool in [true, false]:
		var out := -1.0 if right else 1.0
		var air := lerpf(0.5 if right else 0.15, -1.0 if right else -0.35, up)
		pull(target, R_LEG if right else L_LEG, rx(lerpf(air, -1.2, down)) * rz(0.46 * out), share)
		pull(target, R_SHIN if right else L_SHIN, rx(lerpf(lerpf(0.5, 1.25, up), 0.6, down)) * rz(0.22 * out), share)
	sink.y -= 0.38 * down * share
	planted = maxf(planted * (1.0 - share), down * share)
	return sink


## The axe at arm's length, and he hangs against it. HeroView turns him, once for every blow.
func _whirl(target: Array[Quaternion], sink: Vector3, beat: float) -> Vector3:
	pull(target, SPINE, rx(-0.12) * rz(-0.2))
	pull(target, CHEST, ry(0.5) * rx(-0.1) * rz(-0.34))
	pull(target, HEAD, ry(0.3) * rx(0.1))
	_wield(target, sink, Vector3(-0.12, -0.06, 0.58), ry(0.5) * rx(0.1) * rz(1.5))
	for right: bool in [true, false]:
		var out := -1.0 if right else 1.0
		var step := sin(_idle * 15.0 + (0.0 if right else PI))
		pull(target, R_LEG if right else L_LEG, rx(-0.25 - 0.3 * step) * rz(0.34 * out))
		pull(target, R_SHIN if right else L_SHIN, rx(0.5 + 0.35 * step) * rz(0.14 * out))
	sink.y -= 0.14 + 0.0 * beat
	sink.z -= 0.12
	return sink
