class_name MageMotion
extends HeroMotion
## Small, old and light as a leaf: he glides along upright on many little steps, and cloak and staff come after him. Every
## spell is gathered for long and let go at once. While the magic flows he does not quite touch the ground.

const LONG := 1.08              ## from the right hand to the crystal
const GRIP := -0.3              ## the left hand on the staff when he needs both

# From one missile to the next. When, where the staff points (round to his left, up), the right hand from the chest (left, up,
# ahead), the left one, the trunk (turned to the left, bent forward).
const OVER: Array = [           # back over the right shoulder, the empty hand ahead
	[0.00, 0.00, 0.16, -0.12, -0.04, 0.42, 0.38, -0.10, -0.08, 0.36, 0.13],
	[0.10, 0.05, 0.00, -0.10, -0.02, 0.46, 0.43, -0.04, -0.16, 0.48, 0.19],
	[0.28, 0.00, 0.10, -0.12, -0.04, 0.43, 0.40, -0.08, -0.12, 0.42, 0.14],
	[0.58, -0.90, 0.95, -0.27, 0.06, 0.16, 0.16, 0.00, 0.34, -0.20, -0.05],
	[0.86, -1.75, 0.98, -0.31, 0.17, -0.02, 0.07, 0.10, 0.45, -0.60, -0.14],
	[1.00, 0.00, 0.16, -0.12, -0.04, 0.42, 0.38, -0.10, -0.08, 0.36, 0.13]]
const ACROSS: Array = [         # across him over the left shoulder, and out of the turn
	[0.00, 0.00, 0.16, -0.12, -0.04, 0.42, 0.38, -0.10, -0.08, 0.36, 0.13],
	[0.10, 0.05, 0.00, -0.10, -0.02, 0.46, 0.43, -0.04, -0.16, 0.48, 0.19],
	[0.28, 0.00, 0.10, -0.12, -0.04, 0.43, 0.40, -0.08, -0.12, 0.42, 0.14],
	[0.58, 0.95, 1.00, -0.03, 0.07, 0.26, 0.28, -0.14, 0.08, 0.50, -0.03],
	[0.86, 1.70, 1.02, 0.07, 0.15, 0.20, 0.34, -0.20, -0.08, 0.80, -0.10],
	[1.00, 0.00, 0.16, -0.12, -0.04, 0.42, 0.38, -0.10, -0.08, 0.36, 0.13]]
enum { AZ = 1, EL, RX, RY, RZ, LX, LY, LZ, TWIST, BEND }

var charge := 0.0               ## how full the crystal is, 0..1: SpellView draws it
var aloft := 0.0                ## metres he floats
var _fights := 0.0
var _trail := Vector2.ZERO      ## where he came from a moment ago: x = left, y = forward
var _aimed := 0.0
var _yaw := 0.0


func _init() -> void:
	super()
	robed = true
	size = 1.0
	steps = 1.55
	tread = 0.2
	turn = 15.0


func after_tick(p: PlayerState) -> void:
	super(p)
	if shot == 0.0:
		_aimed = p.facing


## Auto aim looks where he runs between two missiles. He himself keeps looking at whom he shoots at.
func looks(p: PlayerState) -> float:
	return _aimed if p.auto and shots > 0 and shot < _gap(p) * 1.15 else p.facing


func _gap(p: PlayerState) -> float:
	return p.bolt_interval / Hero.of(p.hero).pace(p)


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	var near := 1.0 - exp(-4.5 * dt)
	var turned := clampf(wrapf(facing - _yaw, -PI, PI) / dt, -9.0, 9.0)
	_yaw = facing
	_trail = _trail.lerp(drive * effort + Vector2(turned * 0.11, 0.0), near)
	# Upright whatever he does, and his head stays level.
	for b: int in [HIPS, SPINE, CHEST, HEAD]:
		pull(target, b, Quaternion.IDENTITY, 0.72)
	_lean(target, 0.02 + 0.09 * effort * maxf(drive.y, 0.0), 0.0)
	sink = Vector3(sink.x * 0.3, sink.y, sink.z * 0.3)
	_rest(target, sink)
	# The missiles.
	var wants := 1.0 if shots > 0 and shot < _gap(p) * 1.15 and (ready or shot < 0.3) else 0.0
	_fights = move_toward(_fights, wants, dt * (14.0 if wants > 0.0 else 3.2))
	charge = 0.0
	if _fights > 0.0:
		var t := clampf(1.0 - p.bolt_wait / p.bolt_interval, 0.0, 1.0) if wants > 0.0 else 0.28
		_fling(target, sink, OVER if shots % 2 == 0 else ACROSS, t, smoothstep(0.0, 1.0, _fights))
		charge = smoothstep(0.3, 0.95, t) * 0.6 * wants
	var high := 0.11 if p.flow > 0.0 and p.alive else 0.0
	if skill < 2.2:
		high = maxf(high, _call(p, target, sink))
	if ult < 1.25:
		high = maxf(high, _spread(target, sink))
	aloft = lerpf(aloft, high + 0.02 * sin(_idle * 2.1) * minf(high * 9.0, 1.0), 1.0 - exp(-(11.0 if high > aloft else 7.0) * dt))
	if aloft > 0.02:                        # his toes hang down
		var hang := minf(aloft / 0.3, 1.0)
		for right: bool in [true, false]:
			pull(target, R_LEG if right else L_LEG, rx(0.12 if right else -0.06), hang * 0.7)
			pull(target, R_SHIN if right else L_SHIN, rx(0.42 if right else 0.2), hang * 0.7)
			pull(target, R_FOOT if right else L_FOOT, rx(0.8), hang)
	return sink + Vector3(0, aloft, 0)


## The staff upright beside him, its head a little behind wherever he goes; the free hand trails in its sleeve.
func _rest(target: Array[Quaternion], sink: Vector3) -> void:
	var breath := sin(_idle * 1.7) * 0.012
	var back := Vector3(-_trail.x, 0.0, -_trail.y)
	_hand_to(target, sink, true, Vector3(-0.27, -0.13 + breath, 0.2) + back * 0.09, Vector3(-0.8, -0.6, -0.2))
	target[R_HAND] = frame(Vector3(-0.07, 1.0, 0.1) + back * 0.62, Vector3(0.0, 0.0, -1.0))
	_hand_to(target, sink, false, Vector3(0.22, -0.34 + breath, 0.1) + back * Vector3(0.24, 0.0, 0.3) + Vector3(0.0, 0.1, 0.0) * _trail.length(), Vector3(0.9, -0.3, -0.5))


func _fling(target: Array[Quaternion], sink: Vector3, keys: Array, t: float, share: float) -> void:
	var twist := _key(keys, t, TWIST)
	var bend := _key(keys, t, BEND)
	pull(target, SPINE, ry(twist * 0.5) * rx(bend * 0.5), share)
	pull(target, CHEST, ry(twist) * rx(bend), share)
	pull(target, HEAD, ry(twist * 0.15) * rx(0.05 + bend * 0.2), share)
	_hand_to(target, sink, true, Vector3(_key(keys, t, RX), _key(keys, t, RY), _key(keys, t, RZ)), Vector3(-0.9, -0.5, -0.2), share)
	_hand_to(target, sink, false, Vector3(_key(keys, t, LX), _key(keys, t, LY), _key(keys, t, LZ)), Vector3(0.9, -0.5, -0.2), share)
	var az := _key(keys, t, AZ)
	var el := _key(keys, t, EL)
	pull(target, R_HAND, frame(Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)), Vector3(-sin(az) * sin(el), cos(el), -cos(az) * sin(el))), share)


## The meteor: both hands on the staff, up with it and with himself, and down the moment the rock is there. Returns how high he floats.
func _call(p: PlayerState, target: Array[Quaternion], sink: Vector3) -> float:
	var lands := RunSim.METEOR_DELAY
	var more := (MageHero.METEORS - 1) * MageHero.METEOR_GAP if p.evolved(&"meteor") else 0.0
	var total := lands + more + 0.55
	if skill > total:
		return 0.0
	var share := smoothstep(0.0, 0.16, skill) * (1.0 - smoothstep(total - 0.38, total, skill))
	var up := 1.0 - pow(smoothstep(lands - 0.11, lands, skill), 2.0)
	if skill > lands and skill < lands + more:               # one more beat for each of the others
		up = 0.5 * sin(PI * fposmod(skill - lands, MageHero.METEOR_GAP) / MageHero.METEOR_GAP)
	charge = maxf(charge, up * smoothstep(0.05, lands * 0.85, skill) if skill < lands else up * 0.8)
	pull(target, SPINE, rx(lerpf(0.34, -0.16, up)), share)
	pull(target, CHEST, rx(lerpf(0.5, -0.26, up)), share)
	pull(target, HEAD, rx(lerpf(0.16, -0.34, up)), share)
	var place := Vector3(-0.05, -0.1, 0.42).lerp(Vector3(-0.05, 0.42, 0.1), up)
	_hand_to(target, sink, true, place, Vector3(-0.9, -0.2, -0.2), share)
	var way := frame(Vector3(0.0, -0.42, 0.9), Vector3(0.0, 0.9, 0.42)).slerp(frame(Vector3(0.0, 1.0, -0.22), Vector3(0.0, -0.22, -1.0)), up)
	pull(target, R_HAND, way, share)
	var grip := target[CHEST] * place + target[R_HAND] * Vector3(0.0, 0.0, GRIP)
	_hand_to(target, sink, false, target[CHEST].inverse() * grip, Vector3(0.9, -0.3, -0.2), share)
	return 0.3 * up * share if skill < lands else 0.0


## The ice breaks out of him: arms thrown wide, head back, and it carries him up.
func _spread(target: Array[Quaternion], sink: Vector3) -> float:
	var share := envelope(ult, 0.06, 1.25, 0.45)
	share = share * share * (3.0 - 2.0 * share)
	var shiver := sin(ult * 31.0) * 0.02 * (1.0 - ult / 1.25)
	charge = maxf(charge, 1.0 - smoothstep(0.0, 1.1, ult))
	pull(target, SPINE, rx(-0.14), share)
	pull(target, CHEST, rx(-0.3 + shiver), share)
	pull(target, HEAD, rx(-0.42), share)
	_hand_to(target, sink, true, Vector3(-0.47, 0.3 + shiver, 0.06), Vector3(-0.3, -0.9, -0.2), share)
	pull(target, R_HAND, frame(Vector3(-0.42, 1.0, 0.05), Vector3(0.0, 0.0, -1.0)), share)
	_hand_to(target, sink, false, Vector3(0.47, 0.3 - shiver, 0.06), Vector3(0.3, -0.9, -0.2), share)
	return 0.42 * share


## Where the crystal is, from his feet, as he is drawn without his size.
func crystal() -> Vector3:
	return bone_place(R_HAND) + pose[R_HAND] * Vector3(0.0, 0.0, LONG)
