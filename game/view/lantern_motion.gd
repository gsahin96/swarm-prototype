class_name LanternMotion
extends HeroMotion
## Bent and slow above, quick below: the lantern goes ahead of him in the left hand, the sickle whistles round on its chain.

const SWEEP := 0.34


func _init() -> void:
	super()
	robed = true


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var beat := stride * TAU
	_lean(target, lerpf(0.18, 0.3, effort), 0.05 * sin(beat) * effort)
	target[HEAD] = rx(-0.12) * ry(0.14 * sin(_idle * 0.6)) * target[HEAD]
	# The lantern: arm half stretched, swinging with the step.
	_hand_to(target, sink, false, Vector3(0.34, 0.06 + 0.03 * sin(beat * 2.0) * effort, 0.42), Vector3(1.0, -1.0, 0.0), 1.0)
	pull(target, L_HAND, rx(0.18 * sin(beat) * effort + 0.06 * sin(_idle * 1.7)) * rz(0.1 * sin(_idle * 1.3)), 1.0)
	_hand_to(target, sink, true, Vector3(-0.4, -0.22, 0.1), Vector3(-1.0, -0.4, -0.6), 0.9)
	pull(target, R_HAND, rx(0.35) * ry(0.3), 0.9)
	var period := p.bolt_interval / Hero.of(p.hero).pace(p)
	var left := p.bolt_wait / Hero.of(p.hero).pace(p) if ready else 9.0
	var way := 1.0 if shots % 2 == 0 else -1.0
	var back := smoothstep(minf(period * 0.4, 0.3), 0.02, left)
	if shot < SWEEP and shots > 0:
		_sweep(target, sink, lerpf(0.0, 1.35, 1.0 - pow(1.0 - shot / SWEEP, 2.0)) * way, 1.0 - smoothstep(SWEEP * 0.65, SWEEP, shot))
	elif back > 0.0:
		_sweep(target, sink, lerpf(-0.4, -1.25, smoothstep(0.0, 0.6, left / 0.3)) * -way, back)
	if skill < 0.8:
		# Thrown over the shoulder, then hauled in with the whole weight.
		var thrown := smoothstep(0.02, 0.16, skill)
		var haul := smoothstep(0.24, 0.55, skill)
		var share := envelope(skill, 0.03, 0.8, 0.25)
		_hand_to(target, sink, true, Vector3(-0.3, 0.4, -0.1).lerp(Vector3(-0.06, 0.12, 0.6), thrown).lerp(Vector3(-0.3, -0.22, 0.02), haul), Vector3(-1.0, -0.2, -0.4), share)
		pull(target, R_HAND, rx(lerpf(-1.9, 0.0, thrown)), share)
		pull(target, CHEST, ry(lerpf(lerpf(-0.6, 0.6, thrown), -0.7, haul)) * rx(lerpf(0.3, -0.4, haul)), share)
		pull(target, SPINE, rx(lerpf(0.2, -0.3, haul)), share)
		sink.z -= 0.18 * haul * share * (1.0 - effort)
	if ult < 1.3:
		# The lantern as high as he can hold it.
		var up := envelope(ult, 0.14, 1.3, 0.35)
		_hand_to(target, sink, false, Vector3(0.16, 0.54, 0.16), Vector3(1.0, 0.0, 0.0), up)
		pull(target, L_HAND, Quaternion.IDENTITY, up)
		_hand_to(target, sink, true, Vector3(-0.52, -0.06, 0.1), Vector3(-1.0, -0.4, -0.4), up)
		pull(target, CHEST, rx(-0.3), up)
		pull(target, HEAD, rx(-0.5), up)
	return sink


## The sickle out to the side on a stretched arm, the body turning under it.
func _sweep(target: Array[Quaternion], sink: Vector3, turn: float, share: float) -> void:
	pull(target, SPINE, ry(turn * 0.4) * rx(0.2), share)
	pull(target, CHEST, ry(turn * 0.75) * rx(0.25), share)
	_hand_to(target, sink, true, Vector3(-0.16 - 0.1 * absf(turn), -0.04, 0.52), Vector3(-1.0, -0.2, 0.0), share)
	pull(target, R_HAND, target[CHEST] * ry(turn * 0.35) * rz(1.45), share)
