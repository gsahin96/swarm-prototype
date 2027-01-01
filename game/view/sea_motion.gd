class_name SeaMotion
extends HeroMotion
## She never strikes herself. The idol rises with the arm of the deep and comes down with it; the left hand commands.


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var beat := stride * TAU
	_lean(target, lerpf(-0.05, 0.14, effort), 0.05 * sin(beat) * effort)
	target[HEAD] = rx(-0.08) * target[HEAD]
	_hand_to(target, sink, true, Vector3(-0.38, 0.0, 0.26), Vector3(-1.0, -1.0, -0.2), 0.95)
	pull(target, R_HAND, rx(-1.35 + 0.06 * sin(_idle * 1.6)), 0.95)
	_hand_to(target, sink, false, Vector3(0.42, -0.16 + 0.05 * sin(beat) * effort, 0.16), Vector3(1.0, -0.4, -0.5), 0.85)
	var period := p.bolt_interval / Hero.of(p.hero).pace(p)
	var left := p.bolt_wait / Hero.of(p.hero).pace(p) if ready else 9.0
	var lead := minf(period * 0.45, 0.32)
	var fell := 1.0 - smoothstep(0.14, 0.45, shot) if shots > 0 else 0.0
	var up := smoothstep(lead, lead * 0.3, left) * (1.0 - fell)
	if maxf(up, fell) > 0.0:
		var hit := maxf(fell, smoothstep(lead * 0.25, 0.0, left))
		var share := maxf(up, fell)
		_hand_to(target, sink, true, Vector3(-0.24, 0.5, 0.06).lerp(Vector3(-0.1, 0.0, 0.56), hit), Vector3(-1.0, -0.1, -0.2), share)
		pull(target, R_HAND, rx(lerpf(-2.0, 0.1, hit)), share)
		pull(target, CHEST, ry(lerpf(-0.35, 0.3, hit)) * rx(lerpf(-0.2, 0.28, hit)), share)
	if skill < 0.75:
		# Points at the place, then tears upwards.
		var tear := smoothstep(0.12, 0.34, skill)
		var share := envelope(skill, 0.05, 0.75, 0.25)
		_hand_to(target, sink, false, Vector3(0.1, -0.16, 0.56).lerp(Vector3(0.3, 0.5, 0.24), tear), Vector3(1.0, -0.5, 0.0), share)
		pull(target, L_HAND, target[L_FORE] * rx(-0.6), share)
		pull(target, CHEST, rx(lerpf(0.3, -0.25, tear)) * ry(-0.3), share)
	if ult < 1.2:
		# A leap, and the idol rammed into the ground with both hands.
		var hit := smoothstep(0.05, 0.16, ult)
		var share := envelope(ult, 0.03, 1.2, 0.35)
		for right: bool in [true, false]:
			var side := -1.0 if right else 1.0
			_hand_to(target, sink, right, Vector3(0.06 * side, 0.52, 0.14).lerp(Vector3(0.05 * side, -0.24, 0.42), hit), Vector3(side, -0.1, 0.0), share)
		pull(target, R_HAND, rx(lerpf(-1.6, 1.35, hit)), share)
		pull(target, SPINE, rx(lerpf(-0.2, 0.4, hit)), share)
		pull(target, CHEST, rx(lerpf(-0.3, 0.55, hit)), share)
		pull(target, HEAD, rx(0.1), share)
		sink.y -= 0.24 * hit * share
	return sink
