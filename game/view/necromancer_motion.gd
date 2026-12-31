class_name NecromancerMotion
extends HeroMotion
## He does not walk, he drifts: robe trailing, scythe upright. Souls leave the claw of his left hand.

var high := 0.0


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	var t := _idle_clock(dt)
	high = lerpf(high, 0.1 + 0.05 * effort, 1.0 - exp(-4.0 * dt))
	# Legs hang and trail behind whichever way he goes.
	var ahead := drive.y * effort
	var side := drive.x * effort
	pull(target, HIPS, rx(0.1 + 0.16 * ahead) * rz(-0.12 * side), 1.0)
	target[SPINE] = rx(0.14 + 0.16 * ahead) * rz(-0.1 * side)
	target[CHEST] = rx(0.2 + 0.14 * ahead) * ry(0.05 * sin(t * 1.3))
	target[HEAD] = rx(0.08) * rz(0.06 * sin(t * 0.9))
	for b: int in [R_LEG, L_LEG]:
		var off := 0.0 if b == R_LEG else 1.7
		target[b] = rx(0.16 + 0.42 * ahead + 0.06 * sin(t * 2.1 + off)) * rz(-0.3 * side)
		target[b + 1] = rx(0.42 + 0.55 * ahead + 0.09 * sin(t * 2.1 + off - 0.8)) * rz(-0.4 * side)
		target[R_FOOT if b == R_LEG else L_FOOT] = rx(0.95)
	sink = Vector3(0, high + 0.035 * sin(t * 1.9), 0)
	# Right hand: the scythe. Left hand: long fingers feeling ahead.
	_hand_to(target, sink, true, Vector3(-0.36, -0.06, 0.2), Vector3(-0.8, -1.0, -0.3))
	target[R_HAND] = rx(-1.42 + 0.05 * sin(t * 1.4)) * rz(0.12)
	var cast := exp(-shot * 5.5) if shots > 0 else 0.0
	if ready and p.bolt_wait < 0.16:
		cast = maxf(cast, 1.0 - p.bolt_wait / 0.16)
	var rest := Vector3(0.3, -0.05 + 0.03 * sin(t * 1.7), 0.3)
	_hand_to(target, sink, false, rest.lerp(Vector3(0.12, 0.12, 0.56), cast), Vector3(1.0, -0.4, -0.2))
	target[L_HAND] = target[L_FORE] * rx(-0.5 + 0.7 * cast)
	target[CHEST] = ry(-0.35 * cast) * target[CHEST]
	if skill < 0.75:
		# The scythe goes round once, low and wide, and the bones follow it.
		var turn := smoothstep(0.0, 0.3, skill)
		var share := envelope(skill, 0.04, 0.75, 0.3)
		pull(target, SPINE, ry(lerpf(-0.7, 0.55, turn)), share)
		pull(target, CHEST, ry(lerpf(-1.1, 0.95, turn)) * rx(0.25), share)
		_hand_to(target, sink, true, Vector3(-0.1, -0.05, 0.5), Vector3(-1.0, -0.2, 0.0), share)
		pull(target, R_HAND, target[CHEST] * ry(lerpf(-0.9, 0.7, turn)) * rz(1.2), share)
		_hand_to(target, sink, false, Vector3(0.06, -0.12, 0.4), Vector3(1.0, -0.4, 0.0), share)
	if ult < 1.5:
		# Rise: he does, and so do they.
		var up := smoothstep(0.05, 0.55, ult) * (1.0 - smoothstep(1.1, 1.5, ult))
		for right: bool in [true, false]:
			var out := -1.0 if right else 1.0
			_hand_to(target, sink, right, Vector3(0.48 * out, lerpf(-0.3, 0.42, up), 0.22), Vector3(out, -0.6, -0.3), envelope(ult, 0.1, 1.5, 0.4))
		pull(target, R_HAND, rx(-1.6), up)
		pull(target, CHEST, rx(-0.32), up)
		pull(target, HEAD, rx(-0.5), up)
		sink.y += 0.42 * up
	return sink


var _clock := 0.0
func _idle_clock(dt: float) -> float:
	_clock += dt
	return _clock
