class_name HeroMotion
extends RefCounted
## Turns one PlayerState into a pose every frame. Legs follow the running direction, the upper body
## follows the weapon, and the moment a blow lands on screen is the moment it lands in the rules.
## Subclasses add what each class does with its arms.

const UPPER: Array[int] = [1, 2, 3, 4, 5, 6, 7, 12, 13]
const CLIP_SPEED := 3.6         ## metres per second of the running clips on our legs
const RIG_SCALE := 1.15
enum { HIPS, SPINE, CHEST, HEAD, R_ARM, R_FORE, L_ARM, L_FORE, R_LEG, R_SHIN, L_LEG, L_SHIN, R_HAND, L_HAND, R_FOOT, L_FOOT }

static var library: MotionClips

# His skeleton: how far every joint is from the one before it. It comes with the model.
var joints := PackedVector3Array(CharacterRig.offsets)
var upper_arm := 0.28
var fore_arm := 0.26

# What his body weighs. Whoever leaves these alone moves as everybody did before 0.21.90.
var size := RIG_SCALE                   ## how big he is drawn. The rules know nothing of it
var room := 1.3                         ## metres between what of him is nearest to the eye and what is furthest
var turn := 18.0                        ## how soon he faces another way, per second
var hold := 0.0                         ## seconds his weapon stands still in what it hit
var spring := Vector2.ZERO              ## the upper body swings towards its pose: x = swings per second, y = 1 settles at once, less goes past it and comes back
var steps := 1.0                        ## how many he takes for the same way: fewer are longer ones
var tread := 1.0                        ## how deep he sinks into each of them
const CREEP := 0.12                     ## what is left of the movement while the weapon stands still
const HOLD_SHARE := 0.1                 ## never more of the time between two blows than this
const ON_TIME := 18.0                   ## a blow goes where the rules send it, however slowly he turns otherwise

## Prefix of the idle and running clips this class uses.
var gait := ""
## A long robe: short steps and a narrow stance, or the legs come through the cloth.
var robed := false
var pose: Array[Quaternion] = []        ## what is shown, relative to the character
var hip := Vector3.ZERO
var stride := 0.0                       ## 0..1 through one running cycle
var drive := Vector2.ZERO               ## smoothed running direction: x = left, y = forward
var effort := 0.0                       ## 0 standing .. 1 running
var died := 0.0
var facing := 0.0
# Timers in seconds since the last shot, E and R.
var shot := 99.0
var skill := 99.0
var ult := 99.0
var shots := 0
var bites := true                       ## the last blow hit somebody; only then does the weapon stand still
var flinch := 0.0                       ## 1 when a blow has just landed on him
var won := false                        ## the king has fallen: weapons up
var _wait := 0.0
var _casts := 0
var _ult_wait := 0.0
var _a: Array[Quaternion] = []
var _b: Array[Quaternion] = []
var _legs: Array[Quaternion] = []
var _speed: PackedVector3Array = []     ## of the upper body's bones, while it has a spring


static func of(hero: int) -> HeroMotion:
	var m := _made(hero)
	m.joints = CharacterRig.hero_mesh(hero).get_meta("offsets")
	m.upper_arm = -m.joints[R_FORE].y
	m.fore_arm = -m.joints[R_HAND].y
	return m


static func _made(hero: int) -> HeroMotion:
	match hero:
		Hero.ARCHER: return ArcherMotion.new()
		Hero.WARRIOR: return WarriorMotion.new()
		Hero.PRIEST: return PriestMotion.new()
		Hero.NECROMANCER: return NecromancerMotion.new()
		Hero.SHAMAN: return ShamanMotion.new()
		Hero.DRUID: return DruidMotion.new()
		Hero.PALADIN: return PaladinMotion.new()
		Hero.MONK: return MonkMotion.new()
		Hero.BARD: return BardMotion.new()
		Hero.BARBARIAN: return BarbarianMotion.new()
		Hero.ROGUE: return RogueMotion.new()
		Hero.BLOODLORD: return BloodMotion.new()
		Hero.EXILE: return ExileMotion.new()
		Hero.ROCKETEER: return RocketMotion.new()
		Hero.WARDEN: return LanternMotion.new()
		Hero.CHRONIST: return TimeMotion.new()
		Hero.SEER: return SeaMotion.new()
	return MageMotion.new()


func _init() -> void:
	if library == null:
		library = load("res://assets/motion.res")
	for list: Array[Quaternion] in [pose, _a, _b, _legs]:
		list.resize(CharacterRig.BONES)
		list.fill(Quaternion.IDENTITY)
	_speed.resize(UPPER.size())


## Call after every tick: a cooldown that jumped up means something was just used.
func after_tick(p: PlayerState) -> void:
	if _fired(p):
		shot = 0.0
		shots += 1
	if p.casts != _casts:
		skill = 0.0
		_casts = p.casts
	if p.ult_wait > _ult_wait + 0.001:
		ult = 0.0
	_wait = p.bolt_wait
	_ult_wait = p.ult_wait


func _fired(p: PlayerState) -> bool:
	return p.bolt_wait > _wait + 0.001


## `yaw` is the way the model faces. `ready` = there is something to attack.
func update(p: PlayerState, yaw: float, ready: bool, dt: float) -> void:
	if dt <= 0.0:
		return
	facing = yaw
	shot += dt
	skill += dt
	ult += dt
	if not p.alive:
		died += dt
		var fallen := library.sample(&"death", died * 1.5, false, _a)
		_settle(_a, fallen, 1.0 - exp(-14.0 * dt))
		_speed.fill(Vector3.ZERO)
		return
	died = 0.0
	_run(p, yaw, dt)
	var target: Array[Quaternion] = _legs.duplicate()
	if robed:
		for b: int in [R_LEG, L_LEG, R_SHIN, L_SHIN]:
			target[b] = target[b].slerp(target[HIPS], lerpf(0.72, 0.36, effort))
	var sink := hip_run
	sink = _act(p, ready, target, sink, dt)
	_calm = 0.0 if ready or effort > 0.1 or shot < 1.0 or skill < 1.2 or ult < 1.5 or flinch > 0.0 else _calm + dt
	if _calm > 1.2:
		_look_around(target, smoothstep(1.2, 2.2, _calm))
	flinch = move_toward(flinch, 0.0, dt * 4.5)
	if flinch > 0.0:
		_lean(target, -0.42 * flinch * flinch, 0.14 * flinch * (1.0 if shots % 2 == 0 else -1.0))
	if won:
		sink = _cheer(target, sink, dt)
	_help = move_toward(_help, 1.0 if helping and effort < 0.25 else 0.0, dt * 4.0)
	if _help > 0.0:
		sink = _kneel(target, sink, smoothstep(0.0, 1.0, _help))
	_settle(target, sink, 1.0 - exp(-32.0 * dt), spring == Vector2.ZERO)
	if spring != Vector2.ZERO:
		_swing(target, dt)
	_bend_knees()


## How long the weapon stands still in what it hit this time.
func stuck(p: PlayerState) -> float:
	return minf(hold, p.bolt_interval / Hero.of(p.hero).pace(p) * HOLD_SHARE) if bites and shots > 0 else 0.0


## Seconds since the blow as the arms feel them: nearly none while the weapon stands still, and caught up when the
## follow-through ends. The next blow is never late.
func _felt(p: PlayerState, follow: float) -> float:
	var still := minf(stuck(p), follow * 0.5)
	if shot >= follow or still <= 0.0:
		return shot
	return shot * CREEP if shot < still else lerpf(still * CREEP, follow, (shot - still) / (follow - still))


## Where his body faces. In the rules that is `facing`.
func looks(p: PlayerState) -> float:
	return p.facing


## How fast he turns right now.
func turning(p: PlayerState) -> float:
	return maxf(turn, ON_TIME) if shot < 0.12 or p.bolt_wait < 0.2 else turn


## The upper body on springs: a heavy one comes late and stays, a wild one is carried past its aim.
func _swing(target: Array[Quaternion], dt: float) -> void:
	var w := TAU * spring.x
	var parts := ceili(dt * w / 0.6)
	var h := dt / parts
	for n in UPPER.size():
		var b := UPPER[n]
		var v := _speed[n]
		var q := pose[b]
		for k in parts:
			var off := target[b] * q.inverse()
			if off.w < 0.0:
				off = -off
			var way := Vector3(off.x, off.y, off.z)
			var long := way.length()
			if long > 0.00001:
				way *= 2.0 * atan2(long, off.w) / long
			v += (way * w * w - v * 2.0 * spring.y * w) * h
			var a := v.length() * h
			if a > 0.00001:
				q = (Quaternion(v.normalized(), a) * q).normalized()
		_speed[n] = v
		pose[b] = q


## Whoever crouches bends his knees: legs that would reach into the ground fold until the foot stands on it.
func _bend_knees() -> void:
	for leg: int in [R_LEG, L_LEG]:
		var foot := R_FOOT if leg == R_LEG else L_FOOT
		for again in 3:
			var deep := FOOT_LOW - bone_place(foot).y
			if deep < 0.01:
				break
			var fold := acos(clampf(1.0 - deep / (joints[leg + 1].length() + joints[foot].length()), 0.0, 1.0)) * 0.6
			pose[leg] = rx(-fold) * pose[leg]
			pose[leg + 1] = rx(fold) * pose[leg + 1]


const FOOT_LOW := -0.04
var hip_run := Vector3.ZERO


## Overridden: writes the arms (and, when standing, the legs) into `target`; returns the hip offset.
func _act(_p: PlayerState, _ready: bool, _target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	return sink


func _run(p: PlayerState, yaw: float, dt: float) -> void:
	var v := (p.pos - p.prev_pos) / RunSim.TICK / size if p.moving or p.dash_left > 0.0 else Vector2.ZERO
	var forward := Vector2(sin(yaw), cos(yaw))
	var left := Vector2(cos(yaw), -sin(yaw))
	var want := Vector2(v.dot(left), v.dot(forward))
	effort = lerpf(effort, clampf(want.length() / CLIP_SPEED, 0.0, 1.0), 1.0 - exp(-14.0 * dt))
	if want.length() > 0.3:
		drive = drive.lerp(want.normalized(), 1.0 - exp(-14.0 * dt))
	var pace := clampf(want.length() / CLIP_SPEED, 0.6, 1.7)
	stride = fposmod(stride + dt * pace * steps / 0.7, 1.0)
	# Two neighbouring directions are enough at any moment.
	var ahead := StringName(gait + ("run" if drive.y >= 0.0 else "run_back"))
	var side := StringName(gait + ("run_left" if drive.x >= 0.0 else "run_right"))
	var share := absf(drive.x) / maxf(absf(drive.x) + absf(drive.y), 0.001)
	var h1 := library.sample(ahead, stride * library.length(ahead), false, _a)
	var h2 := library.sample(side, stride * library.length(side), false, _b)
	for i in CharacterRig.BONES:
		_legs[i] = _a[i].slerp(_b[i], share)
	hip_run = h1.lerp(h2, share)
	if tread != 1.0:
		hip_run.y += (tread - 1.0) * (hip_run.y - lerpf(_level(ahead), _level(side), share))
	if steps != 1.0:                        # the same way with fewer steps takes longer ones
		for b: int in [R_LEG, R_SHIN, L_LEG, L_SHIN]:
			_legs[b] = _legs[HIPS] * Quaternion.IDENTITY.slerp(_legs[HIPS].inverse() * _legs[b], 1.0 / steps)
	if effort < 0.99:
		var h3 := library.sample(StringName(gait + "idle"), idle_time(dt), true, _a)
		for i in CharacterRig.BONES:
			_legs[i] = _a[i].slerp(_legs[i], effort)
		hip_run = h3.lerp(hip_run, effort)


static var _levels: Dictionary[StringName, float] = {}
## How high the hips are on average in a clip.
static func _level(clip: StringName) -> float:
	if not _levels.has(clip):
		var sum := 0.0
		var hips: PackedVector3Array = library.clips[clip]["hip"]
		for h in hips:
			sum += h.y
		_levels[clip] = sum / hips.size()
	return _levels[clip]


var _idle := 0.0
func idle_time(dt: float) -> float:
	_idle += dt
	return _idle


## Lays a clip over the pose: arms fully by `weight`, legs only as far as the character stands still.
func _overlay(target: Array[Quaternion], sink: Vector3, clip: StringName, time: float, weight: float) -> Vector3:
	var h := library.sample(clip, time, false, _a)
	var planted := weight * (1.0 - effort)
	for i in CharacterRig.BONES:
		target[i] = target[i].slerp(_a[i], weight if i in UPPER else planted)
	return sink.lerp(Vector3(0, h.y, 0), planted)


func _settle(target: Array[Quaternion], sink: Vector3, share: float, arms := true) -> void:
	for i in CharacterRig.BONES:
		if arms or not i in UPPER:
			pose[i] = pose[i].slerp(target[i], share)
	hip = hip.lerp(sink, share)


## Takes only the hips and legs of a clip.
func _legs_from(target: Array[Quaternion], clip: StringName, time: float, weight: float) -> void:
	library.sample(clip, time, false, _a)
	for i in CharacterRig.BONES:
		if not i in UPPER:
			target[i] = target[i].slerp(_a[i], weight)


## Rises over `rise` seconds, stays, and falls over the last `fall` of `total`.
static func envelope(t: float, rise: float, total: float, fall: float) -> float:
	return clampf(t / rise, 0.0, 1.0) * clampf((total - t) / fall, 0.0, 1.0)


## Where a bone ends up, relative to the character's feet.
func bone_place(bone: int) -> Vector3:
	var chain: Array[int] = []
	var b := bone
	while b > 0:
		chain.append(b)
		b = CharacterRig.PARENT[b]
	var at := joints[0] + hip
	for i in range(chain.size() - 1, -1, -1):
		at += pose[CharacterRig.PARENT[chain[i]]] * joints[chain[i]]
	return at


func bone_frame(bone: int) -> Transform3D:
	return Transform3D(Basis(pose[bone]), bone_place(bone))


# --- movements written down as a table of key poses: first column when, the others what -------------------------------------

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


# --- for poses made by hand -------------------------------------------------------------------------------------------
# Rotations are relative to the character. A limb hangs along -Y at rest: rx(-PI/2) points it ahead, and a weapon,
# which lies along +Z, straight up.

static func rx(a: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT, a)


static func ry(a: float) -> Quaternion:
	return Quaternion(Vector3.UP, a)


static func rz(a: float) -> Quaternion:
	return Quaternion(Vector3.BACK, a)


## The orientation in which what lay along +Z points along `ahead` and what lay along +Y points towards `up`.
static func frame(ahead: Vector3, up: Vector3) -> Quaternion:
	var z := ahead.normalized()
	var x := up.cross(z).normalized()
	return Basis(x, z.cross(x), z).get_rotation_quaternion()


static func pull(target: Array[Quaternion], bone: int, to: Quaternion, share := 1.0) -> void:
	target[bone] = target[bone].slerp(to, share)


## Bends everything above the hips: forward (or back), and to the side.
static func _lean(target: Array[Quaternion], ahead: float, side := 0.0) -> void:
	for b in UPPER:
		var much := 0.45 if b == SPINE else (0.3 if b == HEAD else 1.0)
		target[b] = rx(ahead * much) * rz(side * much) * target[b]


## Feet apart for whoever stands: `wide` to the sides, `deep` the left one ahead and the right one back.
func _plant(target: Array[Quaternion], wide: float, deep: float, share := 1.0) -> void:
	share *= 1.0 - effort
	for right: bool in [true, false]:
		var side := -1.0 if right else 1.0
		pull(target, R_LEG if right else L_LEG, rz(wide * side) * rx(-deep * side), share)
		pull(target, R_SHIN if right else L_SHIN, rz(wide * 0.7 * side) * rx(-deep * side + absf(deep) * 0.5), share)
		pull(target, R_FOOT if right else L_FOOT, ry(wide * 1.4 * side), share)


## Turns the whole figure on the spot.
static func _spin(target: Array[Quaternion], angle: float) -> void:
	for i in CharacterRig.BONES:
		target[i] = ry(angle) * target[i]


## Puts a hand somewhere, seen from the middle of the chest and turned with it.
func _hand_to(target: Array[Quaternion], sink: Vector3, right: bool, place: Vector3, pole: Vector3, share := 1.0) -> void:
	var a := R_ARM if right else L_ARM
	var was := target[a]
	var low := target[a + 1]
	var chest := _chest_place(target, sink)
	_solve(target, a, a + 1, chest + target[CHEST] * joints[a], chest + target[CHEST] * place, target[CHEST] * pole)
	if share < 1.0:
		target[a] = was.slerp(target[a], share)
		target[a + 1] = low.slerp(target[a + 1], share)


## Smooth 0..1..0 over the time around a blow: up during `lead` before it, back during `follow` after it.
static func _beat(since: float, until: float, lead: float, follow: float) -> float:
	return maxf(1.0 - smoothstep(0.0, follow, since), smoothstep(lead, 0.0, until))


var _calm := 0.0                        ## how long there has been nothing to do
## Nobody to fight: he looks left, looks right, and shifts his weight from one leg to the other.
func _look_around(target: Array[Quaternion], share: float) -> void:
	var t := _calm - 1.2
	var turn := 0.75 * (smoothstep(0.1, 0.5, sin(t * 0.9)) - smoothstep(0.1, 0.5, sin(t * 0.9 + PI)))
	target[HEAD] = target[HEAD].slerp(ry(turn) * rx(-0.06) * target[HEAD], share)
	for b: int in [CHEST, R_ARM, R_FORE, R_HAND, L_ARM, L_FORE, L_HAND]:
		target[b] = target[b].slerp(ry(turn * 0.28) * target[b], share)
	var sway := 0.05 * sin(t * 0.9 + 0.6)
	for b: int in [HIPS, SPINE, CHEST]:
		target[b] = target[b].slerp(rz(sway) * target[b], share)


var helping := false                    ## a fallen friend lies within reach
var _help := 0.0
## Down on one knee beside him, a hand under his shoulder; the weapon waits on the ground.
func _kneel(target: Array[Quaternion], sink: Vector3, share: float) -> Vector3:
	var busy := 0.05 * sin(_idle * 3.2)
	pull(target, HIPS, rx(0.16), share)
	pull(target, SPINE, rx(0.42), share)
	pull(target, CHEST, rx(0.62 + busy), share)
	pull(target, HEAD, rx(0.5), share)
	sink.y -= 0.36 * share
	_hand_to(target, sink, false, Vector3(0.14, -0.3 + busy, 0.44), Vector3(1.0, -0.3, 0.0), share)
	_hand_to(target, sink, true, Vector3(-0.22, -0.34 - busy, 0.36), Vector3(-1.0, -0.3, 0.0), share)
	pull(target, R_HAND, rx(0.25), share)
	pull(target, R_LEG, rx(0.3), share)
	pull(target, R_SHIN, rx(1.55), share)
	pull(target, L_LEG, rx(-1.3), share)
	pull(target, L_SHIN, rx(0.2), share)
	return sink


var _joy := 0.0
## The king is dead: jumping, weapon in the air.
func _cheer(target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	_joy += dt
	var share := smoothstep(0.3, 0.7, _joy) * (1.0 - effort * 0.7)
	var hop := absf(sin(_joy * 5.2))
	for right: bool in [true, false]:
		var side := -1.0 if right else 1.0
		pull(target, R_ARM if right else L_ARM, rx(-2.75 + 0.25 * hop) * rz(0.35 * side), share)
		pull(target, R_FORE if right else L_FORE, rx(-3.0 + 0.3 * hop) * rz(0.15 * side), share)
		pull(target, R_HAND if right else L_HAND, rx(-1.7 + 0.3 * hop), share)
	pull(target, HEAD, rx(-0.35), share)
	return sink + Vector3(0, 0.2 * hop * share, 0)


func _chest_place(target: Array[Quaternion], sink: Vector3) -> Vector3:
	return joints[0] + sink + target[0] * joints[1] + target[1] * joints[2]


## Two-bone reach. Limbs hang along -Y at rest; `pole` is where the elbow should point.
func _solve(target: Array[Quaternion], upper: int, lower: int, shoulder: Vector3, hand: Vector3, pole: Vector3) -> void:
	var to := hand - shoulder
	var far := clampf(to.length(), 0.08, upper_arm + fore_arm - 0.005)
	var dir := to.normalized()
	var along := (upper_arm * upper_arm - fore_arm * fore_arm + far * far) / (2.0 * far)
	var out := (pole - dir * pole.dot(dir)).normalized()
	var elbow := shoulder + dir * along + out * sqrt(maxf(upper_arm * upper_arm - along * along, 0.0))
	var wrist := shoulder + dir * far
	var hinge := dir.cross(out).normalized()
	target[upper] = _along((elbow - shoulder).normalized(), hinge)
	target[lower] = _along((wrist - elbow).normalized(), hinge)


static func _along(dir: Vector3, hinge: Vector3) -> Quaternion:
	return Basis(hinge, -dir, hinge.cross(-dir)).orthonormalized().get_rotation_quaternion()
