class_name MageMotion
extends HeroMotion
## Thrusts the staff with every missile, raises it for the meteor and drives it into the ground as it lands.


func _init() -> void:
	super()
	robed = true


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	# Missiles come fast, so the staff stays levelled and only the thrust pulses.
	var busy := 1.0 - clampf((shot - 0.45) / 0.35, 0.0, 1.0)
	if ready:
		busy = maxf(busy, 1.0 - clampf(p.bolt_wait / 0.2, 0.0, 1.0))
	if busy > 0.0:
		var thrust := exp(-shot * 9.0)
		sink = _overlay(target, sink, &"cast", lerpf(0.07, 0.3, thrust), busy)
		target[2] = Quaternion(Vector3.UP, 0.25 * thrust) * target[2]
	if skill < 1.0:
		var t := skill / RunSim.METEOR_DELAY
		var clip := lerpf(0.75, 1.2, t / 0.55) if t < 0.55 else lerpf(1.2, 1.86, minf((t - 0.55) / 0.45, 1.0))
		sink = _overlay(target, sink, &"cast_long", clip, envelope(skill, 0.07, 1.0, 0.3))
	if ult < 0.95:
		sink = _overlay(target, sink, &"cast_long", lerpf(1.3, 1.9, minf(ult / 0.1, 1.0)), envelope(ult, 0.04, 0.95, 0.3))
	return sink
