class_name CapeMotion
extends RefCounted
## Lets a cape stream behind whoever runs, swing out in turns and settle again.

var cape := Quaternion.IDENTITY
var hem := Quaternion.IDENTITY
var _back := 0.1
var _side := 0.0
var _low_back := 0.1
var _low_side := 0.0
var _was := Vector3.ZERO
var _yaw := 0.0
var _clock := 0.0


## `at` = where the figure stands, `yaw` = where it faces.
func update(at: Vector3, yaw: float, dt: float) -> void:
	if dt <= 0.0:
		return
	_clock += dt
	var v := (at - _was) / dt
	if v.length() > 40.0:
		v = Vector3.ZERO                    # put somewhere else, not moved
	_was = at
	var turned := wrapf(yaw - _yaw, -PI, PI) / dt
	_yaw = yaw
	var ahead := clampf((v.x * sin(yaw) + v.z * cos(yaw)) / 5.6, -1.0, 2.2)
	var left := clampf((v.x * cos(yaw) - v.z * sin(yaw)) / 5.6, -1.6, 1.6)
	var pace := clampf(v.length() / 5.6, 0.0, 2.0)
	var flutter := sin(_clock * (5.0 + 6.0 * pace)) * (0.03 + 0.07 * pace)
	var back := 0.1 + (0.6 * ahead if ahead > 0.0 else 0.06 * ahead) + 0.18 * absf(left) + flutter
	var side := -0.4 * left - clampf(turned * 0.05, -0.5, 0.5) + sin(_clock * 3.1) * 0.03
	_back = lerpf(_back, back, 1.0 - exp(-11.0 * dt))
	_side = lerpf(_side, side, 1.0 - exp(-9.0 * dt))
	# The hem follows later and further.
	_low_back = lerpf(_low_back, back * 1.5 + sin(_clock * (5.0 + 6.0 * pace) - 1.3) * (0.05 + 0.12 * pace), 1.0 - exp(-6.0 * dt))
	_low_side = lerpf(_low_side, side * 1.5, 1.0 - exp(-5.0 * dt))
	cape = Quaternion(Vector3.BACK, _side) * Quaternion(Vector3.RIGHT, _back)
	hem = Quaternion(Vector3.BACK, _low_side) * Quaternion(Vector3.RIGHT, _low_back)
