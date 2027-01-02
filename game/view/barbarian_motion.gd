class_name BarbarianMotion
extends HeroMotion
## A giant with one axe as long as himself. It is heavier than he is: he heaves it up, leans against it, lets go, and it drags him
## past whom he meant until its head hits the ground on the other side. There it stays until he has found his feet, and from there
## the next blow comes back. In the leap it is high over his head, and it comes down with him.

const HEAVE := 0.66             ## seconds he needs to get it up and round, at the speed he starts with
const DRAG := 0.62              ## and until it lies still on the other side
const WOUND := 0.66             ## this part of the heave lifts it, the rest lets it go
const EARLY := 0.03             ## the spring is late by this much
const BACK := 2.05              ## how far round he winds up, and how far it carries him
const FRONT := 0.12             ## just past the middle when it counts
const GRIP := -0.42             ## the left hand on the shaft, seen from the right one
const FIRST_REACH := 4.2
const STUCK := 0.3              ## seconds the axe stays in the ground he broke

var side := -1.0                ## where the axe lies now: -1 on his right
var turned := 0.0               ## how far round he is in a full turn
var spins := false              ## the last blow went all the way round
var axe := 1.0                 ## how much bigger it is than the one he began with: it grows with its reach
var planted := 0.0              ## how deep the head stands in the ground, for the dust


func _init() -> void:
	super()
	size = 1.42
	room = 4.2
	turn = 7.5
	hold = 7.0 / 60.0
	spring = Vector2(4.6, 0.62)
	steps = 0.76
	tread = 2.1


func after_tick(p: PlayerState) -> void:
	super(p)
	if shot == 0.0:
		side = 1.0 if p.strikes % 2 == 0 or p.wrath_left > 0.0 else -1.0
		spins = p.evolved(&"cleave") or p.blade_arc + p.extra * BarbarianHero.EXTRA_ARC > 300.0


func _act(p: PlayerState, ready: bool, target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	axe = lerpf(axe, clampf(WarriorHero.reach(p) / FIRST_REACH, 1.0, 1.4), 1.0 - exp(-6.0 * _dt))
	var pace := Hero.of(p.hero).pace(p)
	var period := p.bolt_interval / pace
	var left := p.bolt_wait / pace
	var follow := minf(period * 0.52, DRAG)
	var lead := minf(period * 0.46, HEAVE)
	var beat := stride * TAU
	var breath := sin(_idle * 1.9)
	# Every step rolls through the whole body: shoulder down over the leg that carries him.
	_lean(target, lerpf(0.2 + 0.03 * breath, 0.34, effort), 0.2 * sin(beat) * effort)
	target[HIPS] = rz(0.09 * sin(beat) * effort) * target[HIPS]
	target[CHEST] = ry(0.24 * sin(beat) * effort) * target[CHEST]
	pull(target, HEAD, rx(0.1) * rz(0.08 * sin(beat) * effort), 0.75)
	_plant(target, 0.36, 0.14)
	_waddle(target)
	sink.y -= lerpf(0.07 + 0.012 * breath, 0.03, effort)
	turned = 0.0
	planted = 0.0
	if p.wrath_left > 0.0:
		return _whirl(target, sink, beat)
	if shot < follow and shots > 0:
		var t := _felt(p, follow) / follow
		sink = _blow(target, sink, side, 1.0 + t)
		if spins:                                        # once round, and the axe ends where it would have
			turned = side * TAU * (1.0 - pow(1.0 - clampf(t / 0.85, 0.0, 1.0), 2.2))
			_spin(target, turned)
	elif ready or shot < 2.2:
		sink = _blow(target, sink, -side if left < lead and ready else side, 1.0 - maxf(left - EARLY, 0.0) / lead if left < lead and ready else 2.0)
	else:
		sink = _shoulder(target, sink, beat, smoothstep(2.2, 2.9, shot))
	var flight := 1.0 - p.dash_left / BarbarianHero.LEAP_SECONDS
	if p.dash_left > 0.0 and p.casts > 0 and skill < BarbarianHero.LEAP_SECONDS + 0.1:
		sink = _hew(target, sink, clampf(flight, 0.0, 1.0), smoothstep(0.0, 0.2, flight))
	elif skill < BarbarianHero.LEAP_SECONDS + STUCK + 0.35 and p.casts > 0:
		sink = _hew(target, sink, 1.0, 1.0 - smoothstep(BarbarianHero.LEAP_SECONDS + STUCK, BarbarianHero.LEAP_SECONDS + STUCK + 0.35, skill))
	if ult < 0.9:
		sink = _overlay(target, sink, &"power_up", lerpf(0.55, 1.75, ult / 0.9), envelope(ult, 0.08, 0.9, 0.25))
	return sink


## Legs as thick as his do not pass each other on a line.
func _waddle(target: Array[Quaternion]) -> void:
	for right: bool in [true, false]:
		var out := 0.15 * (-1.0 if right else 1.0) * effort
		for b: int in [R_LEG, R_SHIN] if right else [L_LEG, L_SHIN]:
			target[b] = rz(out) * target[b]


## Both hands on the shaft: the right one at `place` seen from the chest, the axe turned to `way`, the left one further down.
func _wield(target: Array[Quaternion], sink: Vector3, place: Vector3, way: Quaternion, share := 1.0) -> void:
	_hand_to(target, sink, true, place, Vector3(-0.9, -0.6, -0.3), share)
	pull(target, R_HAND, way, share)
	var chest := _chest_place(target, sink)
	var grip := chest + target[CHEST] * place + target[R_HAND] * Vector3(0.0, 0.0, GRIP * axe)
	_hand_to(target, sink, false, target[CHEST].inverse() * (grip - chest), Vector3(0.9, -0.6, -0.3), share)
	pull(target, L_HAND, target[R_HAND], share)


## One blow towards `to` (1 = from his right to his left): `t` is 0 with the axe on the ground, 1 as it lands, 2 when it lies on
## the other side.
func _blow(target: Array[Quaternion], sink: Vector3, to: float, t: float) -> Vector3:
	var up := smoothstep(0.0, WOUND, t)
	var go := clampf((t - WOUND) / (1.0 - WOUND), 0.0, 1.0)
	go *= go * go
	var gone := 1.0 - pow(1.0 - clampf((t - 1.0) / 0.55, 0.0, 1.0), 2.6)
	var fall := smoothstep(1.1, 1.5, t)
	var angle := to * (lerpf(-BACK, FRONT, go) + (BACK - FRONT) * gone)
	var high := up * (1.0 - go)                          # it hangs over his shoulder
	var bow := go * (1.0 - 0.45 * fall)
	# The hips go first, the axe comes last.
	var ahead := to * (1.0 - absf(2.0 * go - 1.0)) * 0.35 * float(t < 1.0)
	target[HIPS] = ry(clampf(angle * 0.22 + ahead, -0.6, 0.6) * (1.0 - effort)) * target[HIPS]
	pull(target, SPINE, ry(angle * 0.3 + ahead) * rx(lerpf(0.34, -0.1, high) + 0.16 * bow))
	pull(target, CHEST, ry(angle * 0.56 + ahead * 0.6) * rx(lerpf(0.46, -0.2, high) + 0.24 * bow) * rz(-0.26 * to * high + 0.2 * to * fall))
	pull(target, HEAD, ry(angle * 0.25) * rx(0.12 + 0.1 * bow))
	var far := lerpf(0.3, 0.56, bow)
	var place := Vector3(0.14 * signf(angle) * (1.0 - bow), lerpf(-0.3, 0.16, high) * (1.0 - bow) - 0.14 * bow, far)
	# Level as it bites; before, its head hangs high behind him; afterwards it drops to the ground.
	# The longer the axe, the flatter it lies.
	var tilt := lerpf(0.5 / (axe * axe), -0.72, high) * (1.0 - bow) + (0.2 + 0.3 * fall) * bow / (axe * axe)
	_wield(target, sink, place, ry(angle * 1.08 - 0.25 * to * high) * rx(tilt) * rz(1.5))
	planted = (1.0 - up) if t < 1.0 else fall
	sink.y += 0.05 * high - 0.13 * bow
	sink.x += 0.1 * to * (gone - 1.0 + go) * (1.0 - effort)
	sink.z += 0.1 * bow * (1.0 - effort)
	if effort < 0.5:                                     # a long step into it, with the leg the axe comes from
		var deep := bow * (1.0 - effort)
		var right := to > 0.0
		pull(target, R_LEG if right else L_LEG, rx(-0.55) * rz(-0.25 * to), deep * 0.9)
		pull(target, R_SHIN if right else L_SHIN, rx(0.4), deep * 0.9)
		pull(target, L_LEG if right else R_LEG, rx(0.4) * rz(0.25 * to), deep * 0.9)
		pull(target, L_SHIN if right else R_SHIN, rx(0.85), deep * 0.9)
	return sink


## Nobody left to fight: up on the shoulder with it.
func _shoulder(target: Array[Quaternion], sink: Vector3, beat: float, share: float) -> Vector3:
	sink = _blow(target, sink, side, 2.0) if share < 1.0 else sink
	pull(target, SPINE, rx(0.1), share)
	pull(target, CHEST, ry(0.22 + 0.16 * sin(beat) * effort) * rx(0.14) * rz(0.12 * sin(beat) * effort), share)
	_hand_to(target, sink, true, Vector3(-0.3, -0.16, 0.36), Vector3(-0.8, -0.9, 0.0), share)
	pull(target, R_HAND, target[CHEST] * frame(Vector3(-0.28, 0.5, -0.82), Vector3(0.9, 0.3, 0.0)), share)
	_hand_to(target, sink, false, Vector3(0.52, -0.42, 0.14 - 0.3 * sin(beat) * effort), Vector3(0.8, 0.0, -0.8), share)
	pull(target, L_HAND, rx(0.3), share)
	return sink


## Over his head on the way up, into the ground between his feet as he comes down. `t`: how much of the leap is over.
func _hew(target: Array[Quaternion], sink: Vector3, t: float, share: float) -> Vector3:
	var down := smoothstep(0.72, 1.0, t)
	down *= down
	pull(target, SPINE, rx(lerpf(-0.3, 0.45, down)), share)
	pull(target, CHEST, rx(lerpf(-0.45, 0.8, down)), share)
	pull(target, HEAD, rx(lerpf(-0.1, 0.35, down)), share)
	_wield(target, sink, Vector3(-0.02, 0.46, 0.06).lerp(Vector3(-0.02, -0.2, 0.54), down), rx(lerpf(-2.5, 0.72 / axe, down)), share)
	# Knees up in the air, a deep squat as he lands.
	for right: bool in [true, false]:
		var out := -1.0 if right else 1.0
		pull(target, R_LEG if right else L_LEG, rx(lerpf(-0.9 if right else -0.3, -1.05, down)) * rz(0.42 * out), share)
		pull(target, R_SHIN if right else L_SHIN, rx(lerpf(1.1 if right else 1.3, 0.5, down)) * rz(0.2 * out), share)
	sink.y -= 0.3 * down * share
	planted = maxf(planted, down * share)
	return sink


## The axe at arm's length, and he hangs against it. HeroView turns him, once for every blow.
func _whirl(target: Array[Quaternion], sink: Vector3, beat: float) -> Vector3:
	pull(target, SPINE, rx(-0.12) * rz(-0.2))
	pull(target, CHEST, ry(0.5) * rx(-0.1) * rz(-0.34))
	pull(target, HEAD, ry(0.3) * rx(0.1))
	_wield(target, sink, Vector3(-0.12, -0.06, 0.58), ry(0.5) * rx(0.1) * rz(1.5))
	for right: bool in [true, false]:
		var out := -1.0 if right else 1.0
		var step := sin(_idle * 15.0 + (0.0 if right else PI))
		pull(target, R_LEG if right else L_LEG, rx(-0.25 - 0.3 * step) * rz(0.34 * out))
		pull(target, R_SHIN if right else L_SHIN, rx(0.5 + 0.35 * step) * rz(0.14 * out))
	sink.y -= 0.14 + 0.0 * beat
	sink.z -= 0.12
	return sink
