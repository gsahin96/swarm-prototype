class_name MonkMotion
extends HeroMotion
## Fists up, left and right in turn, and at the end of every four a kick that spins him round.
## The dash of his skill is a flying kick, feet first.

const SPIN := 0.3               ## seconds the spinning kick takes after it has landed

var guard := 0.0


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	var pace := Hero.of(p.hero).pace(p)
	var period := p.bolt_interval / pace
	var left := p.bolt_wait / pace if ready else 9.0
	guard = move_toward(guard, 1.0 if ready or shot < 0.6 or skill < 0.6 or ult < 1.0 else 0.0, dt * 5.0)
	var bob := sin(_idle * 6.0) * 0.02 * (1.0 - effort)
	# The stance: side-on, chin down, both fists before the chest, knees soft.
	pull(target, SPINE, ry(0.25) * rx(0.12), guard * 0.8)
	pull(target, CHEST, ry(0.45) * rx(0.16), guard * 0.85)
	pull(target, HEAD, ry(0.05) * rx(0.1), guard)
	_fist(target, sink, true, 0.0, guard)
	_fist(target, sink, false, 0.0, guard)
	sink.y -= 0.06 * guard * (1.0 - effort) + bob
	var done := p.strikes % MonkHero.FINISHER
	var follow := minf(period * 0.75, 0.3)
	var lead := minf(period * 0.45, 0.13)
	if p.dash_left > 0.0 or skill < MonkHero.KICK_SECONDS:
		return _fly(target, sink, clampf(skill / 0.08, 0.0, 1.0))
	if done == 0 and shot < SPIN and shots > 0:
		_kick(target, 1.0 - smoothstep(SPIN * 0.55, SPIN, shot), lerpf(-0.4, TAU, shot / SPIN))
		sink.y += 0.12 * sin(PI * clampf(shot / SPIN, 0.0, 1.0))
	elif done == MonkHero.FINISHER - 1 and left < lead * 1.4:
		_kick(target, 1.0 - left / (lead * 1.4), lerpf(-0.4, -1.9, left / (lead * 1.4)))
	else:
		var punch := 0.0
		var with_right := done % 2 == 1
		if shot < follow and done > 0:
			punch = 1.0 - smoothstep(0.0, follow, shot)
		if left < lead and punch < 0.4:
			with_right = done % 2 == 0
			punch = 1.0 - left / lead
		if punch > 0.0:
			var twist := 0.75 * punch * (1.0 if with_right else -1.0)
			target[SPINE] = ry(twist * 0.5) * target[SPINE]
			target[CHEST] = ry(twist) * target[CHEST]
			_fist(target, sink, with_right, punch, 1.0)
			_fist(target, sink, not with_right, -0.4 * punch, 1.0)
			sink.z += 0.07 * punch * (1.0 - effort)
	if ult < 1.1:
		# Both palms rise and press outwards: the dragon leaves him.
		var press := smoothstep(0.1, 0.4, ult) * (1.0 - smoothstep(0.8, 1.1, ult))
		for right: bool in [true, false]:
			var side := -1.0 if right else 1.0
			_hand_to(target, sink, right, Vector3(lerpf(0.08, 0.6, press) * side, lerpf(-0.1, 0.42, press), 0.24), Vector3(side, -0.4, -0.2), envelope(ult, 0.08, 1.1, 0.25))
			pull(target, R_HAND if right else L_HAND, target[R_FORE if right else L_FORE], 1.0)
		sink.y += 0.16 * press
		pull(target, HEAD, rx(-0.4), press)
	return sink


## `reach` 0 = guarding the chin, 1 = stretched out, below 0 = pulled back to the hip.
func _fist(target: Array[Quaternion], sink: Vector3, right: bool, reach: float, share: float) -> void:
	var side := -1.0 if right else 1.0
	var rest := Vector3(0.13 * side, 0.12, 0.3)
	var far := Vector3(0.04 * side, 0.13, 0.62)
	var hip := Vector3(0.25 * side, -0.16, 0.06)
	var place := rest.lerp(far, reach) if reach >= 0.0 else rest.lerp(hip, -reach)
	_hand_to(target, sink, right, place, Vector3(side * 0.7, -1.0, 0.0), share)
	pull(target, R_HAND if right else L_HAND, target[R_FORE if right else L_FORE], share)


## The right leg out to the side at the height of a chest, the body leaning away from it.
func _kick(target: Array[Quaternion], share: float, turn: float) -> void:
	pull(target, HIPS, rz(0.5), share)
	pull(target, SPINE, rz(0.55), share)
	pull(target, CHEST, rz(0.62) * ry(0.3), share)
	pull(target, R_LEG, rz(-1.42), share)
	pull(target, R_SHIN, rz(-1.5), share)
	pull(target, R_FOOT, rz(-1.3) * ry(-0.6), share)
	pull(target, L_LEG, rx(-0.18), share)
	pull(target, L_SHIN, rx(0.3), share)
	_spin(target, turn * share)


func _fly(target: Array[Quaternion], sink: Vector3, share: float) -> Vector3:
	pull(target, HIPS, rx(-0.75), share)
	pull(target, SPINE, rx(-0.6), share)
	pull(target, CHEST, rx(-0.35) * ry(0.35), share)
	pull(target, HEAD, rx(0.05), share)
	pull(target, R_LEG, rx(-1.62), share)
	pull(target, R_SHIN, rx(-1.56), share)
	pull(target, R_FOOT, rx(-1.2), share)
	pull(target, L_LEG, rx(-1.35) * rz(0.2), share)
	pull(target, L_SHIN, rx(0.75), share)
	pull(target, L_FOOT, rx(0.9), share)
	for right: bool in [true, false]:
		var side := -1.0 if right else 1.0
		pull(target, R_ARM if right else L_ARM, rx(0.5) * rz(0.9 * side), share)
		pull(target, R_FORE if right else L_FORE, rx(0.9) * rz(0.5 * side), share)
	return sink + Vector3(0, 0.34 * share, 0)
