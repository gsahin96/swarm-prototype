class_name RogueMotion
extends HeroMotion
## Low, side-on and quick. He does not wind up: the arm is simply out, stays there for a moment and is back at his hip before
## the other one goes. Running he is a shadow with its arms behind it, and his head does not bob.

const OUT := 0.09               ## seconds of warning a throw gives, no more
const STAYS := 0.07             ## and how long the arm stays out


func _init() -> void:
	super()
	turn = 30.0
	hold = 1.0 / 60.0
	spring = Vector2(9.5, 0.72)
	steps = 1.18
	tread = 0.35


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var pace := Hero.of(p.hero).pace(p)
	var period := p.bolt_interval / pace
	var left := p.bolt_wait / pace
	var sway := sin(_idle * 1.9)
	_lean(target, lerpf(0.34, 0.62, effort))
	target[CHEST] = ry(0.42 * (1.0 - effort) + 0.1 * effort) * target[CHEST]
	pull(target, HEAD, rx(0.02) * ry(0.1 * sway * (1.0 - effort)), 0.85)
	_plant(target, 0.16, 0.5)
	sink.y -= lerpf(0.17 + 0.012 * sway, 0.12, effort)
	# Standing: one knife before his chin, one low at the hip. Running: both behind him.
	_hand_to(target, sink, true, Vector3(-0.3, -0.24, 0.12).lerp(Vector3(-0.3, -0.46, -0.1), effort), Vector3(-1.0, 0.2, -0.8))
	_hand_to(target, sink, false, Vector3(0.14, 0.06 + 0.02 * sway, 0.34).lerp(Vector3(0.3, -0.46, -0.1), effort), Vector3(1.0, 0.0, -0.3))
	target[R_HAND] = ry(lerpf(0.1, PI + 0.3, effort)) * rx(lerpf(-0.1, -0.15, effort))
	target[L_HAND] = ry(lerpf(-0.9, PI - 0.3, effort)) * rx(lerpf(-0.35, -0.15, effort))
	if p.dance_left > 0.0:
		# Both blades out to the sides, one high, one low, and the other way round.
		var flip := sin(p.dance_left * 22.0)
		for right: bool in [true, false]:
			var side := -1.0 if right else 1.0
			_hand_to(target, sink, right, Vector3(0.56 * side, 0.08 + 0.3 * flip * side, 0.1), Vector3(side, -0.4, -0.3))
			target[R_HAND if right else L_HAND] = target[CHEST] * ry(1.3 * side) * rx(-0.5 * flip * side)
		return sink
	var back := minf(period * 0.5, 0.24)
	if shot < back and shots > 0:
		_throw(target, sink, shots % 2 == 0, 1.0, 1.0 - smoothstep(minf(STAYS, back * 0.4), back, shot))
	elif ready and left < minf(OUT, period * 0.3):
		_throw(target, sink, (shots + 1) % 2 == 0, 0.0, 1.0)
	if skill < 0.3:
		# Flat over the ground while the shadows carry him, and up out of it.
		var flat := 1.0 - smoothstep(0.1, 0.3, skill)
		_lean(target, 0.4 * flat)
		sink.y -= 0.14 * flat
	return sink


## `out`: 0 drawn back beside the ribs, 1 at full length.
func _throw(target: Array[Quaternion], sink: Vector3, right: bool, out: float, share: float) -> void:
	var side := -1.0 if right else 1.0
	pull(target, CHEST, ry(lerpf(0.5, -0.6, out) * side) * rx(lerpf(0.3, 0.42, out)), share)
	_hand_to(target, sink, right, Vector3(0.32 * side, 0.06, -0.06).lerp(Vector3(0.1 * side, 0.12, 0.57), out), Vector3(side, lerpf(0.4, -0.3, out), -0.5), share)
	pull(target, R_HAND if right else L_HAND, ry(lerpf(0.7, -0.15, out) * side) * rx(lerpf(-0.9, 0.05, out)), share)
