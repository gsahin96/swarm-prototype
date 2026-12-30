class_name ArcherMotion
extends HeroMotion
## Draws an arrow from the quiver, nocks it, pulls and looses, once per shot.
## The hands are solved towards real places (quiver, string, chin), so arrow and bow always meet them.

# Parts of one cycle, 0 = just loosed, 1 = next arrow leaves.
const REACH := 0.12             ## right hand starts for the quiver
const GRAB := 0.36              ## has the arrow
const NOCK := 0.6               ## arrow is on the string
const FULL := 0.94              ## fully drawn
const TURN := -0.95             ## chest turns side-on, left shoulder to the target
const UPPER_ARM := 0.28
const FORE_ARM := 0.26
## The mouth of the quiver, seen from the chest.
const QUIVER := Vector3(-0.2, 0.5, -0.24)

const LANDED := 0.42            ## seconds from the start of a leap to running again

var cycle := 1.0
var aim := 0.0                  ## 0 bow lowered, 1 levelled at the target
var tilt := 0.0                 ## up, for the rain of arrows
var holding := false            ## an arrow is in the right hand
var nocked := 0.0               ## 0 in the hand, 1 lying on the bow
var string_pull := 0.0
var nock_point := Vector3.ZERO


func _init() -> void:
	super()
	gait = "bow_"


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	var period := maxf(p.bolt_interval, 0.05)
	var now := clampf(1.0 - p.bolt_wait / period, 0.0, 1.0)
	if not ready:
		now = minf(now, NOCK)          # wait with the arrow on the string, bow down
	# Falling back to the start is a shot; everything else moves smoothly.
	cycle = now if now < cycle - 0.3 or now > cycle else move_toward(cycle, now, dt * 4.0)
	aim = move_toward(aim, 1.0 if ready or shot < 0.5 else 0.0, dt * 6.0)
	tilt = envelope(ult, 0.1, 0.7, 0.3) * 0.95
	if ult < 0.7:
		aim = 1.0
		cycle = lerpf(NOCK, 1.0, ult / 0.25) if ult < 0.25 else 0.05
	elif skill < 0.3:
		aim = 1.0
		cycle = 0.05
	# Body: side-on when aiming, head to the target.
	var turn := TURN * lerpf(0.45, 1.0, aim)
	var lean := Quaternion(Vector3.UP, turn)
	target[1] = Quaternion(Vector3.UP, turn * 0.55) * Quaternion(Vector3.RIGHT, 0.06)
	target[2] = lean * Quaternion(Vector3.BACK, tilt * 0.35)
	target[3] = Quaternion(Vector3.RIGHT, -tilt * 0.6)
	if skill < LANDED:
		# In the air exactly as long as the leap lasts, then the landing steps.
		var time := lerpf(0.33, 0.67, skill / ArcherHero.LEAP_SECONDS) if skill < ArcherHero.LEAP_SECONDS \
				else lerpf(0.67, 0.87, (skill - ArcherHero.LEAP_SECONDS) / (LANDED - ArcherHero.LEAP_SECONDS))
		_legs_from(target, _dodge(p.dash_dir), time, envelope(skill, 0.03, LANDED, 0.12))
	var chest := _chest_place(target, sink)
	var toward := Vector3(0, sin(tilt), cos(tilt)).slerp(Vector3(0.25, -0.75, 0.6).normalized(), 1.0 - aim)
	var left_shoulder := chest + target[2] * CharacterRig.offsets[6]
	var right_shoulder := chest + target[2] * CharacterRig.offsets[4]
	# Left arm: straight at the target, bow upright.
	var grip := left_shoulder + toward * 0.52
	_solve(target, 6, 7, left_shoulder, grip, Vector3(0.6, -1.0, -0.2))
	var up := (Vector3.UP - toward * Vector3.UP.dot(toward)).normalized()
	target[13] = Basis((-toward).cross(up).normalized(), -toward, up).get_rotation_quaternion() * Quaternion(Vector3.UP, 0.12)
	# Right hand: quiver, string, chin.
	var hold := grip + target[13] * Vector3(0, 0, 0)
	var string_rest := hold - toward * 0.288
	var chin := chest + Vector3(-0.1, 0.3, 0.1) + target[2] * Vector3(-0.06, 0, 0)
	chin = hold - toward * minf((hold - chin).dot(toward), 0.62)
	var quiver := chest + target[2] * QUIVER
	var after := chin - toward * 0.1 + Vector3(-0.08, 0.02, 0)
	var hand: Vector3
	holding = cycle >= GRAB
	nocked = smoothstep(GRAB + 0.04, NOCK, cycle)
	string_pull = 0.0
	if cycle < REACH:
		hand = chin.lerp(after, cycle / REACH)
	elif cycle < GRAB:
		var t := smoothstep(REACH, GRAB, cycle)
		hand = after.lerp(quiver, t) + Vector3(-0.16, 0.16, 0) * sin(t * PI)
	elif cycle < NOCK:
		var t := smoothstep(GRAB, NOCK, cycle)
		hand = quiver.lerp(string_rest, t) + Vector3(-0.2, 0.2, 0.06) * sin(t * PI)
	else:
		var t := smoothstep(NOCK, FULL, cycle)
		hand = string_rest.lerp(chin, t * aim)
		string_pull = 1.0
	_solve(target, 4, 5, right_shoulder, hand, Vector3(-1.0, 0.25, -0.5))
	target[12] = target[5]
	return sink


## The dodge that fits the direction of the leap, seen from where he is looking.
func _dodge(dir: Vector2) -> StringName:
	var ahead := dir.dot(Vector2(sin(facing), cos(facing)))
	var left := dir.dot(Vector2(cos(facing), -sin(facing)))
	if absf(ahead) >= absf(left):
		return &"dodge" if ahead > 0.0 else &"dodge_back"
	return &"dodge_left" if left > 0.0 else &"dodge_right"


func _chest_place(target: Array[Quaternion], sink: Vector3) -> Vector3:
	return CharacterRig.offsets[0] + sink + target[0] * CharacterRig.offsets[1] + target[1] * CharacterRig.offsets[2]


## Two-bone reach. Limbs hang along -Y at rest; `pole` is where the elbow should point.
static func _solve(target: Array[Quaternion], upper: int, lower: int, shoulder: Vector3, hand: Vector3, pole: Vector3) -> void:
	var to := hand - shoulder
	var far := clampf(to.length(), 0.08, UPPER_ARM + FORE_ARM - 0.005)
	var dir := to.normalized()
	var along := (UPPER_ARM * UPPER_ARM - FORE_ARM * FORE_ARM + far * far) / (2.0 * far)
	var out := (pole - dir * pole.dot(dir)).normalized()
	var elbow := shoulder + dir * along + out * sqrt(maxf(UPPER_ARM * UPPER_ARM - along * along, 0.0))
	var wrist := shoulder + dir * far
	var hinge := dir.cross(out).normalized()
	target[upper] = _along((elbow - shoulder).normalized(), hinge)
	target[lower] = _along((wrist - elbow).normalized(), hinge)


static func _along(dir: Vector3, hinge: Vector3) -> Quaternion:
	return Basis(hinge, -dir, hinge.cross(-dir)).orthonormalized().get_rotation_quaternion()
