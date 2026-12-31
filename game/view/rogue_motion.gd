class_name RogueMotion
extends HeroMotion
## Left, right, left: a short flick of the wrist for every volley of knives.

## clip, start of the flick, moment of release, end
const FLICKS := [[&"slash_a", 0.44, 0.63, 0.85], [&"slash_b", 0.42, 0.61, 0.82]]


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var pace := Hero.of(p.hero).pace(p)
	var period := p.bolt_interval / pace
	var left := p.bolt_wait / pace
	var follow := minf(period * 0.55, 0.26)
	var lead := minf(period * 0.45, 0.18)
	if p.dance_left > 0.0:
		var s: Array = FLICKS[int(p.dance_left * 7.0) % 2]
		return _overlay(target, sink, s[0], lerpf(s[1], s[3], fposmod(p.dance_left * 7.0, 1.0)), 1.0)
	if shot < follow:
		var s: Array = FLICKS[shots % 2]
		sink = _overlay(target, sink, s[0], lerpf(s[2], s[3], shot / follow), 1.0)
	elif ready and left < lead:
		var s: Array = FLICKS[(shots + 1) % 2]
		sink = _overlay(target, sink, s[0], lerpf(s[2], s[1], left / lead), 1.0)
	if skill < 0.22:
		# Low and forward while the shadows carry him.
		for i: int in [1, 2]:
			target[i] = Quaternion(Vector3.RIGHT, 0.5 * (1.0 - skill / 0.22)) * target[i]
	return sink
