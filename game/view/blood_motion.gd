class_name BloodMotion
extends HeroMotion
## Upright and unhurried, hands like a conductor's: they open towards whoever bleeds and close at his chest when it reaches him.


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var beat := stride * TAU
	_lean(target, lerpf(-0.06, 0.14, effort))
	target[HEAD] = rx(-0.1) * ry(0.08 * sin(_idle * 0.7)) * target[HEAD]
	# At rest one hand before the heart, the other behind his back; running, both trail.
	var calm := 1.0 - effort
	_hand_to(target, sink, true, Vector3(-0.3, -0.14, 0.24).lerp(Vector3(-0.42, -0.1, -0.16 + 0.08 * sin(beat)), effort), Vector3(-1.0, -0.5, -0.2), 0.9)
	_hand_to(target, sink, false, Vector3(0.12, 0.02 + 0.02 * sin(_idle * 1.8), 0.3).lerp(Vector3(0.42, -0.1, -0.16 - 0.08 * sin(beat)), effort), Vector3(1.0, -0.6, 0.1), 0.9)
	pull(target, L_HAND, target[L_FORE] * rx(-0.4), calm)
	var period := p.bolt_interval / Hero.of(p.hero).pace(p)
	var left := p.bolt_wait / Hero.of(p.hero).pace(p) if ready else 9.0
	var open := smoothstep(minf(period * 0.45, 0.3), 0.04, left)                # arms out, palms up
	var draw := 1.0 - smoothstep(0.1, 0.5, shot) if shots > 0 else 0.0           # and the fists pull it in
	var share := maxf(open, draw)
	if share > 0.0:
		var near := smoothstep(0.0, 0.16, shot) if draw > 0.0 and open < 0.5 else 0.0
		for right: bool in [true, false]:
			var side := -1.0 if right else 1.0
			_hand_to(target, sink, right, Vector3(0.34 * side, 0.1, 0.5).lerp(Vector3(0.1 * side, 0.0, 0.26), near), Vector3(side, -0.7, -0.2), share)
			pull(target, R_HAND if right else L_HAND, target[R_FORE if right else L_FORE] * rx(lerpf(-0.9, 0.5, near)), share)
		pull(target, CHEST, rx(lerpf(0.16, -0.22, near)), share * 0.8)
	if ult < 1.2:
		# The right hand over his head, fingers spread; then it closes and comes down.
		var shut := smoothstep(0.35, 0.55, ult)
		var much := envelope(ult, 0.1, 1.2, 0.35)
		_hand_to(target, sink, true, Vector3(-0.2, 0.52, 0.2).lerp(Vector3(-0.08, -0.02, 0.42), shut), Vector3(-1.0, -0.2, -0.2), much)
		_hand_to(target, sink, false, Vector3(0.5, 0.0, 0.2).lerp(Vector3(0.14, 0.04, 0.3), shut), Vector3(1.0, -0.5, -0.2), much)
		pull(target, R_HAND, rx(lerpf(-2.6, -0.4, shut)), much)
		pull(target, CHEST, rx(lerpf(-0.35, 0.3, shut)), much)
		pull(target, HEAD, rx(lerpf(-0.45, 0.2, shut)), much)
	if p.pool_left > 0.0 or skill < 0.2:
		# Down he goes, arms last.
		for right: bool in [true, false]:
			var side := -1.0 if right else 1.0
			_hand_to(target, sink, right, Vector3(0.24 * side, 0.52, 0.06), Vector3(side, 0.0, 0.0), 1.0)
		pull(target, HEAD, rx(-0.5), 1.0)
	return sink
