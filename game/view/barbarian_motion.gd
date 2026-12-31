class_name BarbarianMotion
extends HeroMotion
## Left axe, right axe, without a pause; both high over his head in the leap, both down as he lands.

## clip, start of the wind-up, moment of the hit, end of the follow-through (as measured for the warrior)
const CHOPS := [[&"slash_a", 0.36, 0.63, 0.95], [&"slash_b", 0.34, 0.61, 0.92]]


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var pace := Hero.of(p.hero).pace(p)
	var period := p.bolt_interval / pace
	var left := p.bolt_wait / pace
	var follow := minf(period * 0.5, 0.3)
	var lead := minf(period * 0.5, 0.24)
	if shot < follow:
		var s: Array = CHOPS[shots % 2]
		sink = _overlay(target, sink, s[0], lerpf(s[2], s[3], shot / follow), 1.0)
	elif ready and left < lead:
		var s: Array = CHOPS[(shots + 1) % 2]
		sink = _overlay(target, sink, s[0], lerpf(s[2], s[1], left / lead), 1.0)
	if p.dash_left > 0.0:
		sink = _overlay(target, sink, &"cast_long", lerpf(0.75, 1.3, 1.0 - p.dash_left / BarbarianHero.LEAP_SECONDS), 1.0)
	elif skill < BarbarianHero.LEAP_SECONDS + 0.35:
		sink = _overlay(target, sink, &"cast_long", 1.86, 1.0 - clampf((skill - BarbarianHero.LEAP_SECONDS) / 0.35, 0.0, 1.0))
	if ult < 0.9:
		sink = _overlay(target, sink, &"power_up", lerpf(0.55, 1.75, ult / 0.9), envelope(ult, 0.08, 0.9, 0.25))
	return sink
