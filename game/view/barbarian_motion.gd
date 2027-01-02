class_name BarbarianMotion
extends HeroMotion
## Bent forward, arms wide, never quite at rest. Right axe, left axe: he does not swing them, they drag him round, and where
## one blow ends the next one is already wound up. Both high over his head in the leap, both down as he lands.

const EARLY := 0.025            ## the spring is late by this much
const WOUND := 0.6              ## this part of the wind-up draws back, the rest lets go
const BACK := -1.15             ## how far he turns away first, and then past the middle
const PAST := 1.25


func _init() -> void:
	super()
	turn = 12.0
	hold = 4.0 / 60.0
	spring = Vector2(5.4, 0.45)
	steps = 0.9
	tread = 1.6


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	var pace := Hero.of(p.hero).pace(p)
	var period := p.bolt_interval / pace
	var left := p.bolt_wait / pace
	var follow := minf(period * 0.55, 0.42)
	var lead := minf(period * 0.45, 0.3)
	var beat := stride * TAU
	var breath := sin(_idle * 2.8)
	_lean(target, lerpf(0.3 + 0.05 * breath, 0.46, effort), 0.13 * sin(beat) * effort)
	target[CHEST] = ry(0.3 * sin(beat) * effort) * target[CHEST]
	pull(target, HEAD, rx(0.04) * rz(0.06 * sin(beat) * effort), 0.75)
	_plant(target, 0.34, 0.16)
	sink.y -= lerpf(0.09 + 0.015 * breath, 0.05, effort)
	for right: bool in [true, false]:
		var side := -1.0 if right else 1.0
		var pump := 0.26 * sin(beat) * side * effort
		_hand_to(target, sink, right, Vector3(0.52 * side, -0.24 + 0.03 * breath, 0.1 + pump), Vector3(side, 0.2, -0.7))
		target[R_HAND if right else L_HAND] = ry(0.45 * side) * rx(0.4 - pump)
	if p.wrath_left > 0.0:
		# He turns like a top, and the axes fly out.
		for right: bool in [true, false]:
			var side := -1.0 if right else 1.0
			_hand_to(target, sink, right, Vector3(0.64 * side, 0.02, 0.16), Vector3(side, -0.3, -0.5))
			target[R_HAND if right else L_HAND] = target[CHEST] * ry(1.35 * side) * rz(-1.45)
	elif shot < follow and shots > 0:
		sink = _sweep(target, sink, shots % 2 == 0, 1.0 + _felt(p, follow) / follow, 1.0 if ready else 1.0 - smoothstep(0.65, 1.0, shot / follow))
	elif ready:
		# While there is somebody to hit he stays wound up.
		sink = _sweep(target, sink, (shots + 1) % 2 == 0, 1.0 - maxf(left - EARLY, 0.0) / lead if left < lead else 0.0, 1.0)
	if p.dash_left > 0.0:
		sink = _overlay(target, sink, &"cast_long", lerpf(0.75, 1.3, 1.0 - p.dash_left / BarbarianHero.LEAP_SECONDS), 1.0)
	elif skill < BarbarianHero.LEAP_SECONDS + 0.35:
		sink = _overlay(target, sink, &"cast_long", 1.86, 1.0 - clampf((skill - BarbarianHero.LEAP_SECONDS) / 0.35, 0.0, 1.0))
	if ult < 0.9:
		sink = _overlay(target, sink, &"power_up", lerpf(0.55, 1.75, ult / 0.9), envelope(ult, 0.08, 0.9, 0.25))
	return sink


## One blow: `t` is 0 as he begins to wind up, 1 as it lands, 2 when he has found his feet again.
func _sweep(target: Array[Quaternion], sink: Vector3, right: bool, t: float, share: float) -> Vector3:
	var way := 1.0 if right else -1.0                    # the right axe goes to the left
	var side := -way
	var u := clampf((t - WOUND) / (1.0 - WOUND), 0.0, 1.0)
	u *= u
	var gone := 1.0 - pow(1.0 - clampf((t - 1.0) / 0.6, 0.0, 1.0), 3.0)
	var angle := lerpf(BACK, 0.1, u) + (PAST - 0.1) * gone
	var bow := u * (1.0 - 0.5 * gone)
	pull(target, SPINE, ry(angle * 0.45 * way) * rx(0.1 + 0.3 * bow), share)
	pull(target, CHEST, ry(angle * 0.85 * way) * rx(0.16 + 0.34 * bow) * rz(0.16 * way * (1.0 - 2.0 * u)), share)
	pull(target, HEAD, ry(angle * 0.2 * way) * rx(0.1 + 0.15 * bow), share)
	# From behind the shoulder, out at full length, and down past the other knee.
	var place := Vector3(0.4 * side, 0.26, -0.08).lerp(Vector3(0.12 * side, 0.04, 0.54), u).lerp(Vector3(0.0, -0.2, 0.5), gone)
	_hand_to(target, sink, right, place, Vector3(side, 0.1, -0.4), share)
	var arm := R_HAND if right else L_HAND
	pull(target, arm, target[CHEST] * ry(lerpf(-1.5, 0.15, u) * way + 0.5 * gone * way) * rx(lerpf(-0.5, 0.15, u) + 0.3 * gone) * rz(1.45 * way), share)
	# The other arm is flung back and waits there with its axe for its turn.
	_hand_to(target, sink, not right, Vector3(-0.46 * side, lerpf(-0.16, 0.2, gone), lerpf(0.2, -0.1, maxf(u, gone))), Vector3(-side, 0.2, -0.6), share)
	pull(target, L_HAND if right else R_HAND, target[CHEST] * ry(lerpf(0.5, 1.5, gone) * way) * rx(lerpf(0.3, -0.5, gone)) * rz(-1.45 * way * gone), share)
	sink.y -= 0.1 * bow * share
	sink.z += 0.12 * bow * share * (1.0 - effort)
	return sink
