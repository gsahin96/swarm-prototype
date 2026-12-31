class_name BardMotion
extends HeroMotion
## The lute lies across his chest and his right hand plays it, faster while he fights. The chorus is struck with a bow and
## a flourish; during the finale he cannot keep his own feet still either.

var beat := 0.0


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	var playing := ready or shot < 1.0
	beat += dt * (11.0 if p.finale_left > 0.0 else (7.0 if playing else 3.2))
	var sway := sin(beat * 0.5)
	pull(target, SPINE, ry(-0.12) * rz(0.05 * sway) * rx(0.05), 0.8)
	pull(target, CHEST, ry(-0.2 + 0.06 * sway) * rz(0.07 * sway) * rx(0.06), 0.85)
	pull(target, HEAD, ry(0.22) * rz(-0.1 * sway) * rx(0.12 + 0.06 * sin(beat)), 0.8)
	if effort < 0.6 and playing:                         # taps his foot
		pull(target, R_FOOT, rx(-0.3 * maxf(sin(beat), 0.0)), 1.0 - effort)
	var chorus := p.strikes % BardHero.CHORUS == 0 and shot < 0.45 and shots > 0
	var flourish := 1.0 - smoothstep(0.05, 0.45, shot) if chorus else 0.0
	var lift := 0.0
	if p.finale_left > 0.0:
		# Head back, lute high, dancing on the spot.
		lift = 0.6 + 0.4 * sin(beat)
		sink.y += 0.13 * absf(sin(beat * 0.5)) - 0.03
		sink.x += 0.05 * sway * (1.0 - effort)
		pull(target, HIPS, ry(0.35 * sway) * rz(0.08 * sway), 1.0 - effort * 0.6)
		pull(target, CHEST, rx(-0.28) * ry(-0.2 + 0.3 * sway), 0.8)
		pull(target, HEAD, rx(-0.35) * ry(0.3 * sway), 0.9)
		if effort < 0.5:
			var foot := sin(beat * 0.5)
			pull(target, R_LEG, rx(-0.95 * maxf(foot, 0.0)) * rz(-0.2), 1.0 - effort)
			pull(target, R_SHIN, rx(0.85 * maxf(foot, 0.0)), 1.0 - effort)
			pull(target, L_LEG, rx(-0.95 * maxf(-foot, 0.0)) * rz(0.2), 1.0 - effort)
			pull(target, L_SHIN, rx(0.85 * maxf(-foot, 0.0)), 1.0 - effort)
	# The neck of the lute points up to his left, the strings away from him.
	var neck := Vector3(0.82, 0.44 + 0.3 * lift + 0.25 * flourish, 0.22)
	var place := Vector3(0.36, -0.02 + 0.16 * lift + 0.12 * flourish, 0.27)
	_hand_to(target, sink, false, place, Vector3(1.0, -0.8, -0.1))
	var along := (target[CHEST] * neck).normalized()
	target[L_HAND] = Basis(-(target[CHEST] * Vector3.BACK).slide(along).normalized(), along.cross(-(target[CHEST] * Vector3.BACK).slide(along).normalized()), along).orthonormalized().get_rotation_quaternion()
	# Strumming: down with every volley, small strokes in between.
	var strum := exp(-shot * 10.0) if shots > 0 else 0.0
	var stroke := 0.06 * sin(beat * 2.0) - 0.13 * strum
	var body := place - neck.normalized() * 0.43
	var hand := body + Vector3(-0.03, 0.05 + stroke, 0.1)
	if flourish > 0.0:
		hand = hand.lerp(Vector3(-0.5, 0.42, 0.3), flourish)
	_hand_to(target, sink, true, hand, Vector3(-1.0, -0.5, -0.2))
	target[R_HAND] = target[R_FORE]
	if skill < 0.7:
		# He strikes the strings and throws the sound outwards with his whole arm.
		var open := smoothstep(0.02, 0.14, skill) * (1.0 - smoothstep(0.4, 0.7, skill))
		_hand_to(target, sink, true, Vector3(-0.62, 0.24, 0.12), Vector3(-0.4, -1.0, 0.0), open)
		pull(target, SPINE, rx(-0.18), open)
		pull(target, HEAD, rx(-0.25), open)
		sink.y += 0.05 * open
	return sink
