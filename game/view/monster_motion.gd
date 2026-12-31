class_name MonsterMotion
extends RefCounted
## How each kind of monster walks, strikes and falls: Mixamo clips bent into characters by code.
## Everything here is baked into a texture once, at the start of a run. Rotations are relative to the
## character, not to the parent bone. `style` is the type of the monster; the four kings follow the types.

enum { HIPS, SPINE, CHEST, HEAD, R_ARM, R_FORE, L_ARM, L_FORE, R_LEG, R_SHIN, L_LEG, L_SHIN, R_HAND, L_HAND, R_FOOT, L_FOOT }
enum { KING_BONE = EnemyTypes.BOSS, KING_SAND, KING_ICE, KING_DRAGON }

const R_WEAPON: Array[int] = [R_ARM, R_FORE, R_HAND]
const FLOATING: Array[int] = [EnemyTypes.CASTER, KING_ICE]


static func _x(a: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT, a)


static func _y(a: float) -> Quaternion:
	return Quaternion(Vector3.UP, a)


static func _z(a: float) -> Quaternion:
	return Quaternion(Vector3.BACK, a)


## Bends the upper body forward and lets the head look ahead again.
static func _hunch(rot: Array[Quaternion], much: float, arms := 0.5) -> void:
	rot[SPINE] = _x(much * 0.6) * rot[SPINE]
	rot[CHEST] = _x(much) * rot[CHEST]
	rot[HEAD] = _x(much * 0.25) * rot[HEAD]
	for b: int in [R_ARM, R_FORE, R_HAND, L_ARM, L_FORE, L_HAND]:
		rot[b] = _x(much * arms) * rot[b]


static func _arm(rot: Array[Quaternion], right: bool, upper: Quaternion, fore: Quaternion, hand: Quaternion, share := 1.0) -> void:
	var at := R_ARM if right else L_ARM
	rot[at] = rot[at].slerp(upper, share)
	rot[at + 1] = rot[at + 1].slerp(fore, share)
	var h := R_HAND if right else L_HAND
	rot[h] = rot[h].slerp(hand, share)


## Cloth and tail follow what the body does.
static func _trail(rot: Array[Quaternion], beat: float, back: float, swing: float) -> void:
	rot[CharacterRig.CAPE] = _x(back + swing * 0.5 * sin(beat * 2.0)) * _z(swing * 0.4 * sin(beat))
	rot[CharacterRig.HEM] = _x(back * 1.7 + swing * sin(beat * 2.0 - 1.1)) * _z(swing * 0.7 * sin(beat - 0.8))
	rot[CharacterRig.TAIL] = _y(swing * 1.6 * sin(beat - 0.6)) * _x(0.12 * sin(beat * 2.0))


static func _wings(rot: Array[Quaternion], up: float, fold: float) -> void:
	rot[CharacterRig.WING_R] = _z(-up) * _y(-fold)
	rot[CharacterRig.WING_L] = _z(up) * _y(fold)


## `t` runs 0..1 through one loop.
static func walk(lib: MotionClips, style: int, t: float, rot: Array[Quaternion]) -> Vector3:
	var beat := t * TAU
	var gait: StringName = &"run" if style in [EnemyTypes.GRUNT, EnemyTypes.RUNNER, EnemyTypes.BOMBER] else &"walk"
	if style in FLOATING:
		return _float(lib, beat, style, rot)
	var hip := lib.sample(gait, lib.length(gait) * t, false, rot)
	_trail(rot, beat, 0.3 if gait == &"run" else 0.16, 0.09)
	match style:
		EnemyTypes.GRUNT:
			# A loose, rattling run: the sword half raised, the other arm reaching, the skull nodding.
			_hunch(rot, 0.2, 0.0)
			rot[HEAD] = _x(0.1 + 0.1 * sin(beat * 2.0)) * _z(0.12 * sin(beat)) * rot[HEAD]
			_arm(rot, true, _x(-0.5 + 0.15 * sin(beat)) * _z(-0.45), _x(-1.6) * _z(-0.2), _x(-1.1 + 0.2 * sin(beat)), 0.75)
			_arm(rot, false, _x(-1.0 + 0.3 * sin(beat)) * _z(0.2), _x(-1.5 + 0.2 * sin(beat)), _x(-1.4), 0.6)
		EnemyTypes.RUNNER:
			# Bent double and bounding, knives held out behind.
			_hunch(rot, 0.55, 0.0)
			rot[HEAD] = _x(0.05 + 0.12 * sin(beat * 2.0)) * _y(0.15 * sin(beat))
			for right: bool in [true, false]:
				var side := -1.0 if right else 1.0
				_arm(rot, right, _x(0.75 + 0.35 * sin(beat) * side) * _z(0.55 * side), _x(0.35 + 0.3 * sin(beat) * side) * _z(0.4 * side), _x(0.5) * _y(0.5 * side), 0.9)
			hip.y += 0.07 * absf(sin(beat)) - 0.06
		EnemyTypes.BRUTE:
			# Rolling steps, the club over his shoulder, the free arm hanging low.
			var roll := 0.13 * sin(beat)
			_hunch(rot, 0.22, 0.0)
			for b: int in [SPINE, CHEST]:
				rot[b] = _z(roll) * _y(0.16 * sin(beat)) * rot[b]
			_arm(rot, true, _x(-0.75) * _z(-0.35), _x(-2.35), _x(-2.35 + 0.08 * sin(beat * 2.0)) * _y(-0.25), 1.0)
			_arm(rot, false, _x(0.4 * sin(beat)) * _z(0.35), _x(-0.35 + 0.4 * sin(beat)) * _z(0.1), _x(-0.3), 0.9)
			hip.x += 0.06 * sin(beat)
			hip.y -= 0.03 + 0.03 * cos(beat * 2.0)
		EnemyTypes.BOMBER:
			# Bowed under the keg, torch held high.
			_hunch(rot, 0.42, 0.0)
			rot[HEAD] = _x(0.02) * _z(0.14 * sin(beat))
			_arm(rot, true, _x(-1.9) * _z(-0.3), _x(-2.5 + 0.15 * sin(beat * 2.0)), _x(-1.7), 1.0)
			_arm(rot, false, _x(0.5 * sin(beat)) * _z(0.5), _x(-0.7 + 0.4 * sin(beat)), _x(-0.6), 0.8)
		EnemyTypes.ELITE:
			_hunch(rot, 0.12, 0.0)
			rot[CHEST] = _y(0.2 * sin(beat)) * _z(0.06 * sin(beat)) * rot[CHEST]
			_arm(rot, true, _x(-0.25 + 0.15 * sin(beat)) * _z(-0.5), _x(-0.95) * _z(-0.1), _x(-0.35) * _y(0.35), 0.9)
			_arm(rot, false, _x(0.35 * sin(beat)) * _z(0.45), _x(-0.6 + 0.3 * sin(beat)) * _z(0.2), _x(-0.5), 0.8)
		EnemyTypes.WARLORD:
			# Upright and in no hurry; the greatsword trails behind him.
			rot[CHEST] = _y(0.14 * sin(beat)) * rot[CHEST]
			rot[HEAD] = _x(0.12)
			_arm(rot, true, _x(0.45 + 0.08 * sin(beat)) * _z(-0.4), _x(0.25) * _z(-0.25), _y(-0.3) * _x(2.72 + 0.04 * sin(beat * 2.0)), 1.0)
			_arm(rot, false, _x(0.4 * sin(beat)) * _z(0.35), _x(-0.4 + 0.4 * sin(beat)), _x(-0.3), 0.8)
		KING_BONE:
			_hunch(rot, 0.1, 0.0)
			rot[CHEST] = _y(0.16 * sin(beat)) * rot[CHEST]
			_arm(rot, true, _x(-0.35 + 0.1 * sin(beat)) * _z(-0.5), _x(-1.5) * _z(-0.15), _x(-1.0) * _y(0.2), 0.95)
			_arm(rot, false, _x(0.35 * sin(beat)) * _z(0.45), _x(-0.7 + 0.35 * sin(beat)), _x(-0.6), 0.8)
		KING_SAND:
			# Every step shakes him from side to side.
			_hunch(rot, 0.24, 0.0)
			for b: int in [SPINE, CHEST]:
				rot[b] = _z(0.16 * sin(beat)) * _y(0.22 * sin(beat)) * rot[b]
			for right: bool in [true, false]:
				var side := -1.0 if right else 1.0
				_arm(rot, right, _x(-0.2 - 0.45 * sin(beat) * side) * _z(0.35 * side), _x(-0.5 - 0.35 * sin(beat) * side) * _z(0.1 * side), _x(-0.4), 1.0)
			hip.x += 0.07 * sin(beat)
			hip.y -= 0.05 + 0.04 * cos(beat * 2.0)
		KING_DRAGON:
			_hunch(rot, 0.2, 0.0)
			rot[HEAD] = _x(0.06 * sin(beat * 2.0)) * _y(0.08 * sin(beat))
			_wings(rot, 0.14 * sin(beat * 2.0), 0.25 + 0.1 * sin(beat * 2.0 + 0.7))
			_arm(rot, true, _x(-0.2 + 0.15 * sin(beat)) * _z(-0.6), _x(-0.9) * _z(-0.2), _x(-0.4) * _y(0.3), 0.9)
			_arm(rot, false, _x(0.35 * sin(beat)) * _z(0.55), _x(-0.9 + 0.2 * sin(beat)), _x(-0.9), 0.85)
	return hip


## Robes that glide: the legs only trail, the staff stays upright.
static func _float(lib: MotionClips, beat: float, style: int, rot: Array[Quaternion]) -> Vector3:
	lib.sample(&"idle", 0.3, true, rot)
	var king := style == KING_ICE
	rot[HIPS] = _x(0.1)
	rot[SPINE] = _x(0.16) * _y(0.06 * sin(beat))
	rot[CHEST] = _x(0.14) * _y(0.1 * sin(beat))
	rot[HEAD] = _x(0.04 + 0.05 * sin(beat)) * _z(0.06 * sin(beat))
	for b: int in [R_LEG, L_LEG]:
		rot[b] = _x(0.34 + 0.07 * sin(beat + (0.0 if b == R_LEG else 1.6)))
	for b: int in [R_SHIN, L_SHIN]:
		rot[b] = _x(0.62 + 0.1 * sin(beat - 0.9 + (0.0 if b == R_SHIN else 1.6)))
	rot[R_FOOT] = _x(1.0)
	rot[L_FOOT] = _x(1.0)
	_arm(rot, true, _x(-0.55) * _z(-0.4), _x(-1.45), _x(-1.4 + 0.05 * sin(beat)) * _y(0.1))
	_arm(rot, false, _x(-0.5 + 0.1 * sin(beat)) * _z(0.55), _x(-1.5 + 0.15 * sin(beat + 0.5)) * _z(0.2), _x(-1.2))
	_trail(rot, beat, 0.34, 0.1)
	return Vector3(0, (0.16 if king else 0.1) + 0.05 * sin(beat), 0)


## The blow lands exactly `blow` seconds in; the clip runs `total` seconds.
static func attack(lib: MotionClips, style: int, t: float, blow: float, total: float, rot: Array[Quaternion]) -> Vector3:
	var before := t / blow
	var after := (t - blow) / maxf(total - blow, 0.01)
	var hip: Vector3
	# clip, where the arm starts, where it hits, where it ends
	var plan: Array = [&"slash_a", 0.25, 0.63, 1.3]
	match style:
		EnemyTypes.RUNNER, EnemyTypes.ELITE, KING_DRAGON: plan = [&"slash_b", 0.25, 0.61, 1.2]
		EnemyTypes.BRUTE, KING_SAND: plan = [&"cast_long", 0.95, 1.72, 2.05]
		EnemyTypes.CASTER, KING_ICE: plan = [&"cast_long", 0.75, 1.5, 1.95]
	hip = lib.sample(plan[0], lerpf(plan[1], plan[2], before) if t < blow else lerpf(plan[2], plan[3], after), false, rot)
	var raise := sin(clampf(before, 0.0, 1.0) * PI * 0.5) if t < blow else maxf(1.0 - after * 1.6, 0.0)
	var strike := 0.0 if t < blow else maxf(1.0 - after * 1.3, 0.0)
	_trail(rot, t * 5.0, 0.12 + 0.35 * strike, 0.08)
	match style:
		EnemyTypes.RUNNER:
			# A pounce with both knives.
			_hunch(rot, 0.4 + 0.35 * strike, 0.2)
			hip.z += 0.25 * strike
			hip.y += 0.16 * raise * (1.0 - strike)
			_arm(rot, false, _x(-2.2 * raise + 1.0 * strike) * _z(0.35), _x(-2.0 * raise + 0.6 * strike), _x(-1.6 * raise + 0.9 * strike), 0.85)
		EnemyTypes.BRUTE, KING_SAND:
			# Both arms over the head, then the whole weight comes down.
			var lift := raise * (1.0 - strike)
			var bend := -0.3 * lift + (0.6 if style == EnemyTypes.BRUTE else 0.34) * strike
			_hunch(rot, bend, 0.0)
			for right: bool in [true, false]:
				var side := -1.0 if right else 1.0
				_arm(rot, right, _x(-2.7 * lift - 0.75 * strike) * _z(0.22 * side), _x(-3.1 * lift - 0.9 * strike), _x(-2.6 * lift + 0.35 * strike), 1.0 if right or style == KING_SAND else 0.8)
			hip.y -= 0.12 * strike
		EnemyTypes.CASTER, KING_ICE:
			var spread := raise * (1.0 - strike)
			rot[HIPS] = _x(0.05)
			for b: int in [R_LEG, L_LEG, R_SHIN, L_SHIN]:
				rot[b] = _x(0.25)
			rot[CHEST] = _x(-0.25 * spread + 0.3 * strike)
			_arm(rot, true, _x(-2.4 * spread - 1.5 * strike) * _z(-0.3), _x(-2.6 * spread - 1.55 * strike), _x(-1.6 * spread - 0.35 * strike))
			_arm(rot, false, _x(-1.9 * spread - 1.4 * strike) * _z(0.6), _x(-2.3 * spread - 1.5 * strike) * _z(0.3), _x(-1.8 * spread - 1.4 * strike))
			hip = Vector3(0, 0.12 + 0.14 * spread, 0.1 * strike)
		KING_DRAGON:
			_wings(rot, 0.55 * raise - 0.4 * strike, 0.1 + 0.3 * strike)
	return hip


static func die(lib: MotionClips, style: int, t: float, rot: Array[Quaternion]) -> Vector3:
	var hip := lib.sample(&"death", lerpf(0.15, 1.7, t), false, rot)
	_trail(rot, t * 4.0, 0.25 * (1.0 - t), 0.1)
	if style == KING_DRAGON:
		_wings(rot, -0.5 * t, 0.5 * t)
	if style in FLOATING:
		hip.y += 0.12 * (1.0 - t)
	return hip
