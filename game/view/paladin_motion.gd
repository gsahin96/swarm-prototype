class_name PaladinMotion
extends HeroMotion
## A wall that walks. Upright behind his shield, long slow steps that the ground feels; the mace goes up, waits there, drops
## like a stone, stays where it fell and has to be heaved up again. For the thrown shield he winds up like a discus thrower.

const LEAD := 0.5
const EARLY := 0.03             ## the spring is late by this much

var braced := 0.0


func _init() -> void:
	super()
	turn = 8.0
	hold = 4.0 / 60.0
	spring = Vector2(6.5, 0.95)
	steps = 0.82
	tread = 2.0


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	var pace := Hero.of(p.hero).pace(p)
	var period := p.bolt_interval / pace
	var left := p.bolt_wait / pace if ready else 9.0
	var follow := minf(period * 0.5, 0.5)
	var lead := minf(period * 0.5, LEAD)
	braced = move_toward(braced, 1.0 if ready or shot < 1.0 else 0.35, dt * 4.0)
	# Straight as a pillar, feet apart; only his breath moves him, and every step a little.
	var beat := stride * TAU
	pull(target, SPINE, rx(lerpf(-0.03, 0.05, effort)) * rz(0.05 * sin(beat) * effort), 0.9)
	pull(target, CHEST, rx(-0.04 + 0.02 * sin(_idle * 1.5)) * ry(0.07 * sin(beat) * effort) * rz(0.06 * sin(beat) * effort), 0.9)
	pull(target, HEAD, rx(0.03), 0.8)
	_plant(target, 0.3, 0.1)
	sink.y -= 0.02 * (1.0 - effort)
	# The shield stands upright before his left side, its face to the enemy; the mace rests on his shoulder.
	pull(target, CHEST, ry(-0.22) * rx(0.08), braced * 0.7)
	_hand_to(target, sink, false, Vector3(0.2, -0.12, 0.36), Vector3(1.0, -0.6, -0.1), braced)
	pull(target, L_FORE, ry(-1.15) * rx(-0.75), braced * 0.85)
	pull(target, L_HAND, target[L_FORE], braced)
	_hand_to(target, sink, true, Vector3(-0.3, 0.06, 0.1), Vector3(-0.6, -1.0, -0.4), 0.85)
	pull(target, R_HAND, rx(-2.15) * rz(0.15), 0.85)
	var raise := 0.0
	var down := 0.0
	if shot < follow and shots > 0:
		down = 1.0 - smoothstep(0.45, 1.0, _felt(p, follow) / follow)
	elif left < lead:
		var t := 1.0 - maxf(left - EARLY, 0.0) / lead
		raise = smoothstep(0.0, 0.5, t)
		down = clampf((t - 0.76) / 0.24, 0.0, 1.0)
		down *= down
	if raise > 0.0 or down > 0.0:
		var share := maxf(raise, down)
		var up := 1.0 - down
		pull(target, SPINE, ry(lerpf(0.3, -0.2, up)) * rx(lerpf(0.32, -0.16, up)), share)
		pull(target, CHEST, ry(lerpf(0.55, -0.4, up)) * rx(lerpf(0.5, -0.28, up)), share)
		pull(target, HEAD, rx(lerpf(0.2, -0.05, up)), share)
		_hand_to(target, sink, true, Vector3(-0.16, 0.44, -0.02).lerp(Vector3(-0.04, -0.12, 0.5), down), Vector3(-1.0, 0.2, -0.2), share)
		pull(target, R_HAND, rx(lerpf(0.5, -2.5, up)), share)
		sink.y += 0.03 * up * raise - down * lerpf(0.2, 0.08, effort)
		sink.z += 0.1 * down * (1.0 - effort)
		if effort < 0.5:                                 # a step into the blow
			pull(target, L_LEG, rx(-0.6), down * (1.0 - effort))
			pull(target, L_SHIN, rx(0.25), down * (1.0 - effort))
			pull(target, R_LEG, rx(0.45), down * (1.0 - effort))
			pull(target, R_SHIN, rx(0.75), down * (1.0 - effort))
	if skill < 0.5:
		# Wound up before anybody sees it; what shows is the arm flung out and slowly taken back.
		var fling := 1.0 - smoothstep(0.18, 0.5, skill)
		var open := lerpf(-0.7, 0.85, smoothstep(0.0, 0.09, skill))
		pull(target, SPINE, ry(open * 0.5), fling)
		pull(target, CHEST, ry(open), fling)
		_hand_to(target, sink, false, Vector3(lerpf(-0.2, 0.42, smoothstep(0.0, 0.09, skill)), 0.12, 0.42), Vector3(0.4, -1.0, 0.0), fling)
		pull(target, L_HAND, target[L_FORE], fling)
	if ult < 1.2:
		# Mace planted, light all around.
		sink = _overlay(target, sink, &"power_up", lerpf(0.55, 1.75, ult / 1.2), envelope(ult, 0.1, 1.2, 0.3))
	return sink
