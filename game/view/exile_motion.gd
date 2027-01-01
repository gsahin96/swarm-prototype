class_name ExileMotion
extends HeroMotion
## A blade too heavy for one hand, swung with the whole body. The three strides are three blows: from below, across, and a
## leap that ends with the sword in the ground.

const SLASHES := [[&"slash_a", 0.26, 0.63, 1.15], [&"slash_b", 0.24, 0.61, 1.1]]


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var pace := Hero.of(p.hero).pace(p)
	var period := p.bolt_interval / pace
	var left := p.bolt_wait / pace
	var follow := minf(period * 0.5, 0.42)
	var lead := minf(period * 0.5, 0.36)
	var busy := shot < follow or (ready and left < lead)
	if shot < follow:
		var s: Array = SLASHES[shots % 2]
		sink = _overlay(target, sink, s[0], lerpf(s[2], s[3], shot / follow), 1.0)
		target[CHEST] = ry(0.25 * (1.0 if shots % 2 == 0 else -1.0) * (1.0 - shot / follow)) * target[CHEST]
	elif ready and left < lead:
		var s: Array = SLASHES[(shots + 1) % 2]
		sink = _overlay(target, sink, s[0], lerpf(s[2], s[1], left / lead), 1.0)
	elif effort > 0.3:
		# Running with it: the blade behind him, low, the tip nearly on the ground.
		_lean(target, 0.22)
		_hand_to(target, sink, true, Vector3(-0.38, -0.34, -0.16), Vector3(-0.6, 0.0, -1.0), effort)
		pull(target, R_HAND, ry(PI - 0.35) * rx(0.28), effort)
	else:
		# Standing: sword on the shoulder.
		_hand_to(target, sink, true, Vector3(-0.26, 0.0, 0.26), Vector3(-1.0, -0.9, 0.2), 1.0 - effort)
		pull(target, R_HAND, rx(-2.35) * rz(-0.25), 1.0 - effort)
	var total := ExileHero.STEP_SECONDS + 0.24
	if (p.dash_left > 0.0 or skill < total) and p.casts > 0:
		var wing := p.wing if p.wing > 0 else 3
		var hit := smoothstep(ExileHero.STEP_SECONDS * 0.55, ExileHero.STEP_SECONDS * 1.1, skill)
		var share := envelope(skill, 0.03, total, 0.14)
		_lean(target, 0.35 * share)
		if wing == 3:
			for right: bool in [true, false]:
				var side := -1.0 if right else 1.0
				_hand_to(target, sink, right, Vector3(0.05 * side, 0.52, 0.02).lerp(Vector3(0.05 * side, -0.2, 0.44), hit), Vector3(side, -0.2, 0.0), share)
			pull(target, R_HAND, rx(lerpf(-2.5, 0.45, hit)), share)
			pull(target, SPINE, rx(lerpf(-0.25, 0.45, hit)), share)
			pull(target, CHEST, rx(lerpf(-0.35, 0.6, hit)), share)
			sink.y += 0.55 * sin(PI * clampf(skill / (ExileHero.STEP_SECONDS * 1.25), 0.0, 1.0)) - 0.2 * hit * share
		else:
			var way := 1.0 if wing == 1 else -1.0
			pull(target, SPINE, ry(lerpf(-0.6, 0.5, hit) * way) * rx(0.2), share)
			pull(target, CHEST, ry(lerpf(-1.0, 0.9, hit) * way) * rx(0.25), share)
			_hand_to(target, sink, true, Vector3(-0.16, -0.1, 0.46), Vector3(-1.0, -0.2, 0.0), share)
			pull(target, R_HAND, target[CHEST] * ry(lerpf(-0.9, 0.9, hit) * way) * rx(lerpf(0.35, -0.15, hit)), share)
		if effort > 0.2 or p.dash_left > 0.0:                                     # long legs in the air
			pull(target, R_LEG, rx(-0.95), share * 0.8)
			pull(target, R_SHIN, rx(0.1), share * 0.8)
			pull(target, L_LEG, rx(0.75), share * 0.8)
			pull(target, L_SHIN, rx(1.25), share * 0.8)
	elif busy:
		_hand_to(target, sink, false, Vector3(0.12, -0.02, 0.36), Vector3(1.0, -0.4, 0.0), 0.5)
	if ult < 1.1:
		# The pieces come together over his head.
		var up := envelope(ult, 0.12, 1.1, 0.3)
		_hand_to(target, sink, true, Vector3(-0.12, 0.54, 0.12), Vector3(-1.0, 0.0, 0.2), up)
		pull(target, R_HAND, rx(-1.5), up)
		_hand_to(target, sink, false, Vector3(0.5, -0.1, 0.05), Vector3(1.0, -0.3, -0.3), up)
		pull(target, CHEST, rx(-0.25), up)
		pull(target, HEAD, rx(-0.5), up)
	return sink
