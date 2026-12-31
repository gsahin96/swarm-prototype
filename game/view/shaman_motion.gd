class_name ShamanMotion
extends HeroMotion
## Stooped and springy like the wolf on his head. He whips the staff at whoever the lightning is for, and beats the ground
## with it when he plants a totem.

func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	var beat := stride * TAU
	# A prowl: low, arms wide, a dip with every step.
	_lean(target, lerpf(0.16, 0.34, effort))
	target[HEAD] = rx(-0.08) * rz(0.1 * sin(beat) * effort) * ry(0.1 * sin(_idle * 0.8))
	sink.y -= 0.07 + 0.05 * effort * absf(sin(beat))
	_hand_to(target, sink, true, Vector3(-0.42, -0.02, 0.22), Vector3(-1.0, -0.7, -0.4), 0.9)
	pull(target, R_HAND, rx(-1.15) * ry(0.35), 0.9)
	_hand_to(target, sink, false, Vector3(0.44, -0.2 + 0.06 * sin(beat), 0.2 + 0.1 * sin(beat) * effort), Vector3(1.0, -0.4, -0.5), 0.8)
	# The whip: staff back over the shoulder, then the stone at its end points at them.
	var period := p.bolt_interval / Hero.of(p.hero).pace(p)
	var lead := minf(period * 0.4, 0.26)
	var left := p.bolt_wait / Hero.of(p.hero).pace(p) if ready else 9.0
	var crack := 1.0 - smoothstep(0.08, 0.36, shot) if shots > 0 else 0.0
	var back := smoothstep(lead, lead * 0.35, left) * (1.0 - crack)
	if back > 0.0 or crack > 0.0:
		var hit := maxf(crack, smoothstep(lead * 0.35, 0.0, left))
		var share := maxf(back, crack)
		pull(target, SPINE, ry(lerpf(-0.35, 0.3, hit)) * rx(lerpf(-0.05, 0.3, hit)), share)
		pull(target, CHEST, ry(lerpf(-0.65, 0.55, hit)) * rx(lerpf(-0.1, 0.35, hit)), share)
		_hand_to(target, sink, true, Vector3(-0.34, 0.34, -0.05).lerp(Vector3(-0.02, 0.08, 0.56), hit), Vector3(-1.0, 0.1, -0.3), share)
		pull(target, R_HAND, rx(lerpf(-2.4, 0.05, hit)), share)
	if skill < 0.75:
		_pound(target, skill, 0.16, 0.75)
		sink.y -= 0.16 * smoothstep(0.1, 0.16, skill) * (1.0 - smoothstep(0.4, 0.75, skill))
	if p.storm_left > 0.0:
		# He whirls the staff over his head and stamps.
		var share := minf(p.storm_left * 4.0, 1.0) * smoothstep(0.0, 0.25, ult)
		var t := ult * 9.0
		pull(target, CHEST, rx(-0.2) * ry(0.35 * sin(t)), share)
		pull(target, HEAD, rx(-0.4), share)
		_hand_to(target, sink, true, Vector3(-0.08, 0.5, 0.08), Vector3(-1.0, 0.0, 0.2), share)
		pull(target, R_HAND, ry(t * 1.6), share)
		_hand_to(target, sink, false, Vector3(0.52, 0.3 + 0.08 * sin(t), 0.12), Vector3(1.0, -0.6, 0.0), share)
		if effort < 0.6:
			var foot := sin(t * 0.7)
			pull(target, R_LEG, rx(-1.0 * maxf(foot, 0.0)) * rz(-0.25), share * (1.0 - effort))
			pull(target, R_SHIN, rx(0.7 * maxf(foot, 0.0)), share * (1.0 - effort))
			pull(target, L_LEG, rx(-1.0 * maxf(-foot, 0.0)) * rz(0.25), share * (1.0 - effort))
			pull(target, L_SHIN, rx(0.7 * maxf(-foot, 0.0)), share * (1.0 - effort))
	elif p.spirits < 6 and _was > p.spirits_needed * 0.7:
		_stomp = 0.0
	_was = p.spirits
	_stomp += dt
	if _stomp < 0.6:                                     # his ancestors answer
		_pound(target, _stomp, 0.12, 0.6)
	return sink


var _was := 0
var _stomp := 9.0


## Both hands on the staff, high, and its foot rammed into the ground `at` seconds in.
func _pound(target: Array[Quaternion], t: float, at: float, total: float) -> void:
	var hit := smoothstep(at * 0.5, at, t)
	var share := envelope(t, 0.03, total, total * 0.45)
	pull(target, SPINE, rx(lerpf(-0.2, 0.35, hit)), share)
	pull(target, CHEST, rx(lerpf(-0.3, 0.45, hit)), share)
	for right: bool in [true, false]:
		var side := -1.0 if right else 1.0
		var low := Vector3(0.05 * side, -0.06 - (0.0 if right else 0.16), 0.42)
		_hand_to(target, Vector3.ZERO, right, Vector3(0.05 * side, 0.42 - (0.0 if right else 0.16), 0.3).lerp(low, hit), Vector3(side, -0.2, 0.0), share)
	pull(target, R_HAND, rx(-1.55), share)
