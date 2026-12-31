class_name PriestMotion
extends MageMotion
## Same staff work as the mage; the miracle is a long, raised blessing.


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, dt: float) -> Vector3:
	var blessing := ult
	ult = 99.0
	sink = super(p, ready, target, sink, dt)
	ult = blessing
	if ult < 1.3:
		sink = _overlay(target, sink, &"power_up", lerpf(0.55, 1.75, ult / 1.3), envelope(ult, 0.1, 1.3, 0.35))
	return sink
