class_name TimeMotion
extends HeroMotion
## An old man in no hurry, until he moves: bombs are tossed underhand like bread to birds, the warp is drawn in the air with
## both hands, and when time runs back so does he.


func _init() -> void:
	super()
	robed = true


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var beat := stride * TAU
	_lean(target, lerpf(0.08, 0.2, effort))
	target[HEAD] = rx(-0.02 + 0.04 * sin(_idle * 1.1)) * target[HEAD]
	_hand_to(target, sink, true, Vector3(-0.28, -0.12 + 0.02 * sin(beat), 0.3), Vector3(-1.0, -0.8, -0.2), 0.95)
	pull(target, R_HAND, rx(-0.1), 0.95)
	# The left hand turns the wheel of light all the time.
	var a := _idle * 2.2
	_hand_to(target, sink, false, Vector3(0.28 + 0.04 * sin(a), 0.0 + 0.04 * cos(a), 0.34), Vector3(1.0, -0.8, -0.1), 0.95)
	pull(target, L_HAND, rz(a * 1.3), 0.9)
	var period := p.bolt_interval / Hero.of(p.hero).pace(p)
	var left := p.bolt_wait / Hero.of(p.hero).pace(p) if ready else 9.0
	var lead := minf(period * 0.4, 0.26)
	var thrown := 1.0 - smoothstep(0.12, 0.42, shot) if shots > 0 else 0.0
	var back := smoothstep(lead, lead * 0.3, left) * (1.0 - thrown)
	if maxf(back, thrown) > 0.0:
		var out := maxf(thrown, smoothstep(lead * 0.3, 0.0, left))
		var share := maxf(back, thrown)
		_hand_to(target, sink, true, Vector3(-0.34, -0.36, -0.2).lerp(Vector3(-0.1, 0.3, 0.5), out), Vector3(-1.0, -0.3, -0.4), share)
		pull(target, R_HAND, rx(lerpf(0.9, -1.3, out)), share)
		pull(target, CHEST, ry(lerpf(-0.5, 0.4, out)) * rx(lerpf(0.28, -0.12, out)), share)
	if skill < 0.9:
		# A circle in the air, one hand up one side, one down the other.
		var turn := smoothstep(0.0, 0.5, skill) * PI
		var share := envelope(skill, 0.07, 0.9, 0.3)
		for right: bool in [true, false]:
			var side := -1.0 if right else 1.0
			_hand_to(target, sink, right, Vector3(0.36 * sin(turn + 0.3) * side, 0.1 + 0.34 * cos(turn) * side, 0.44), Vector3(side, -0.6, -0.2), share)
			pull(target, R_HAND if right else L_HAND, target[R_FORE if right else L_FORE] * rx(-0.8), share)
		pull(target, HEAD, rx(0.1), share)
	if ult < 1.1:
		# Drawn together and spun the wrong way round, then arms wide.
		var spin := 1.0 - smoothstep(0.0, 0.4, ult)
		var wide := smoothstep(0.35, 0.55, ult)
		var share := envelope(ult, 0.03, 1.1, 0.35)
		for right: bool in [true, false]:
			var side := -1.0 if right else 1.0
			_hand_to(target, sink, right, Vector3(-0.06 * side, 0.06, 0.28).lerp(Vector3(0.56 * side, 0.22, 0.16), wide), Vector3(side, -0.5, -0.2), share)
		pull(target, CHEST, rx(lerpf(0.35, -0.25, wide)), share)
		pull(target, HEAD, rx(lerpf(0.3, -0.35, wide)), share)
		_spin(target, -TAU * 1.5 * spin)
		sink.y += 0.24 * sin(PI * clampf(ult / 0.55, 0.0, 1.0))
	return sink
