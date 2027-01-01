class_name RocketMotion
extends HeroMotion
## Never still: bounces on the spot, runs with the gun held out ahead. Every shot kicks the arm up, and when the toad spits
## it is the whole body that staggers.

var spat := 9.0
var _last := 0


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	spat += dt
	var every := RocketHero.ROCKET_EVERY - (3 if p.evolved(&"rattler") else 0)
	if p.strikes != _last:
		if p.strikes / every != _last / every:
			spat = 0.0
		_last = p.strikes
	var wild := 1.0 if p.thrill_left > 0.0 else 0.0
	var hop := absf(sin(_idle * (4.0 + 5.0 * wild)))
	sink.y += 0.05 * hop * (1.0 - effort) * (1.0 + wild)
	_lean(target, 0.1 * effort, 0.05 * sin(_idle * 4.0) * (1.0 - effort))
	target[HEAD] = rz(0.12 * sin(_idle * 2.3)) * target[HEAD]
	# The left hand holds on to the toad.
	_hand_to(target, sink, false, Vector3(0.36, 0.14, 0.2), Vector3(1.0, -0.9, 0.0), 0.95)
	var aim := 1.0 if ready or shot < 0.5 else 0.25
	var kick := exp(-shot * 16.0) if shots > 0 else 0.0
	_hand_to(target, sink, true, Vector3(-0.3, -0.16, 0.18).lerp(Vector3(-0.16, 0.1 + 0.07 * kick, 0.56 - 0.13 * kick), aim), Vector3(-1.0, -0.8, 0.0), 1.0)
	pull(target, R_HAND, rx(lerpf(0.5, -0.03 - 0.5 * kick, aim)), 1.0)
	pull(target, CHEST, ry(0.22) * rx(0.06), aim * 0.6)
	if spat < 0.4:
		var back := 1.0 - smoothstep(0.0, 0.4, spat)
		_lean(target, -0.38 * back)
		sink += Vector3(0, -0.06, -0.14 * (1.0 - effort)) * back
	if skill < 0.55:
		# Underarm, three at once.
		var swing := smoothstep(0.05, 0.24, skill)
		var share := envelope(skill, 0.04, 0.55, 0.2)
		_hand_to(target, sink, false, Vector3(0.36, -0.32, -0.3).lerp(Vector3(0.12, 0.24, 0.54), swing), Vector3(1.0, -0.2, -0.4), share)
		pull(target, CHEST, ry(lerpf(0.7, -0.5, swing)) * rx(lerpf(0.3, 0.0, swing)), share)
	if ult < 1.0:
		# Down on one knee, head away, both hands on the tube: then it goes off.
		var gone := smoothstep(0.28, 0.36, ult)
		var share := envelope(ult, 0.08, 1.0, 0.3)
		pull(target, SPINE, rx(lerpf(0.25, -0.45, gone)), share)
		pull(target, CHEST, rx(lerpf(0.3, -0.55, gone)) * ry(-0.2), share)
		pull(target, HEAD, rx(lerpf(0.1, -0.1, gone)) * ry(-0.6), share)
		for right: bool in [true, false]:
			_hand_to(target, sink, right, Vector3(0.12 if right else 0.38, 0.12, 0.34), Vector3(-0.6 if right else 1.0, -1.0, 0.0), share)
		sink.y -= 0.16 * share * (1.0 - gone)
		sink.z -= 0.22 * share * gone * (1.0 - effort)
	return sink
