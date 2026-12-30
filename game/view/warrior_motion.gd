class_name WarriorMotion
extends HeroMotion
## Two alternating slashes; the blade crosses the front exactly when the rules deal the damage.

## clip, start of the wind-up, moment of the hit, end of the follow-through
## The hit is where the blade's tip crosses the front at full speed, measured from the clips.
const SLASHES := [[&"slash_a", 0.3, 0.63, 1.1], [&"slash_b", 0.28, 0.61, 1.05]]


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var period := p.bolt_interval / Hero.of(p.hero).fire_rate(p)
	var left := p.bolt_wait / Hero.of(p.hero).fire_rate(p)
	var follow := minf(period * 0.5, 0.42)
	var lead := minf(period * 0.5, 0.36)
	if shot < follow:
		var s: Array = SLASHES[shots % 2]
		sink = _overlay(target, sink, s[0], lerpf(s[2], s[3], shot / follow), 1.0)
	elif ready and left < lead:
		var s: Array = SLASHES[(shots + 1) % 2]
		sink = _overlay(target, sink, s[0], lerpf(s[2], s[1], left / lead), 1.0)
	if p.dash_left > 0.0 or skill < WarriorHero.CHARGE_SECONDS + 0.12:
		sink = _overlay(target, sink, &"block", 0.3, 1.0)
		# Shoulder down behind the shield.
		for i: int in [1, 2]:
			target[i] = Quaternion(Vector3.RIGHT, 0.45) * target[i]
	if ult < 1.0:
		sink = _overlay(target, sink, &"power_up", lerpf(0.55, 1.75, ult), envelope(ult, 0.08, 1.0, 0.25))
	return sink
