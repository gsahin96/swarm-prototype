class_name DruidMotion
extends HeroMotion
## The old man of the woods leans on his staff at every other step. Thorns come out of the ground because he scoops them up;
## roots because he kneels and asks.

func _init() -> void:
	super()
	robed = true


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var beat := stride * TAU
	_lean(target, 0.12 + 0.06 * effort)
	target[HEAD] = rx(0.02) * rz(0.05 * sin(_idle * 0.7))
	# The foot of the staff swings ahead, is set down and passed.
	var swing := sin(beat) * effort
	var lift := maxf(cos(beat), 0.0) * effort
	_hand_to(target, sink, true, Vector3(-0.34, 0.0 + 0.1 * lift, 0.28 + 0.12 * swing), Vector3(-1.0, -0.8, -0.3), 0.92)
	pull(target, R_HAND, rx(-1.5 + 0.28 * swing), 0.92)
	_hand_to(target, sink, false, Vector3(0.34, -0.26, 0.16 - 0.1 * swing), Vector3(1.0, -0.4, -0.5), 0.75)
	var period := p.bolt_interval / Hero.of(p.hero).pace(p)
	var lead := minf(period * 0.4, 0.28)
	var left := p.bolt_wait / Hero.of(p.hero).pace(p) if ready else 9.0
	var pulled := 1.0 - smoothstep(0.16, 0.5, shot) if shots > 0 else 0.0
	var dig := smoothstep(lead, lead * 0.3, left) * (1.0 - pulled)
	if dig > 0.0 or pulled > 0.0:
		var up := maxf(smoothstep(0.0, 0.14, shot) if pulled > 0.0 else 0.0, 0.0)
		var share := maxf(dig, pulled)
		pull(target, SPINE, rx(lerpf(0.42, -0.1, up)), share)
		pull(target, CHEST, rx(lerpf(0.55, -0.2, up)) * ry(lerpf(-0.2, 0.3, up)), share)
		pull(target, HEAD, rx(lerpf(0.25, -0.2, up)), share)
		_hand_to(target, sink, true, Vector3(-0.16, -0.26, 0.4).lerp(Vector3(-0.12, 0.44, 0.42), up), Vector3(-1.0, -0.2, -0.2), share)
		pull(target, R_HAND, rx(lerpf(0.75, -1.05, up)), share)
		_hand_to(target, sink, false, Vector3(0.2, -0.3, 0.38).lerp(Vector3(0.3, 0.4, 0.4), up), Vector3(1.0, -0.4, 0.0), share)
		sink.y -= 0.12 * share * (1.0 - up) * (1.0 - effort)
	if skill < 1.0:
		# Down on one knee, his palm on the ground.
		var kneel := smoothstep(0.0, 0.12, skill) * (1.0 - smoothstep(0.55, 1.0, skill))
		var still := kneel * (1.0 - effort)
		pull(target, SPINE, rx(0.5), kneel)
		pull(target, CHEST, rx(0.7) * ry(0.3), kneel)
		pull(target, HEAD, rx(0.3), kneel)
		_hand_to(target, sink, true, Vector3(-0.3, 0.1, 0.42), Vector3(-1.0, -0.4, 0.0), kneel)
		pull(target, R_HAND, rx(-1.57), kneel)
		_hand_to(target, sink, false, Vector3(0.12, -0.32, 0.42), Vector3(1.0, 0.2, 0.0), kneel)
		pull(target, R_LEG, rx(0.35), still)
		pull(target, R_SHIN, rx(1.6), still)
		pull(target, L_LEG, rx(-1.35), still)
		pull(target, L_SHIN, rx(0.25), still)
		sink.y -= 0.34 * still
	return sink
