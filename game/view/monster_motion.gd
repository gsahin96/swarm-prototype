class_name MonsterMotion
extends RefCounted
## How each kind of monster walks, strikes and falls: Mixamo clips bent into characters by code.
## Everything here is baked into a texture once, at the start of a run. Rotations are relative to the
## character, not to the parent bone. `style` is the type of the monster; the kings follow the types, and the
## nine of them share four ways to move.

enum { HIPS, SPINE, CHEST, HEAD, R_ARM, R_FORE, L_ARM, L_FORE, R_LEG, R_SHIN, L_LEG, L_SHIN, R_HAND, L_HAND, R_FOOT, L_FOOT }
enum { KING_BONE = EnemyTypes.BOSS, KING_SAND, KING_ICE, KING_DRAGON }
const KINGS: Array[int] = [KING_BONE, KING_SAND, KING_ICE, KING_DRAGON, KING_DRAGON, KING_ICE, KING_ICE, KING_SAND, KING_DRAGON]      ## by map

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
	# Some clips lunge two metres ahead. He stays where the rules have him: at the size of a king that would be ten metres.
	var lunge := Vector2(hip.x, hip.z).limit_length(0.14)
	hip = Vector3(lunge.x, hip.y, lunge.y)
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


## The whole figure turned around a point on the ground, `at` metres before its feet. Returns where its hips go.
static func _topple(rot: Array[Quaternion], q: Quaternion, at := 0.0) -> Vector3:
	for b in CharacterRig.BONES:
		rot[b] = q * rot[b]
	var hips := Vector3(0, 0.9, -at)
	return q * hips - hips


## Thrown off his feet (Horde.hurl), `t` in seconds: over backwards with arms and legs everywhere, flat on his back, up again.
## His hips stay above the place where the rules have him. How high he flies is for horde.gdshader, so that no two fly alike.
static func thrown(lib: MotionClips, style: int, t: float, rot: Array[Quaternion]) -> Vector3:
	var up := smoothstep(Horde.AIR + Horde.LIE, Horde.DOWN - 0.03, t)
	var stand: Array[Quaternion] = []
	var stand_hip := Vector3.ZERO
	if up > 0.0:
		stand.resize(rot.size())
		stand.fill(Quaternion.IDENTITY)
		stand_hip = walk(lib, style, 0.0, stand)
	lib.sample(&"idle", 0.2, true, rot)
	var air := clampf(t / Horde.AIR, 0.0, 1.0)
	var loose := minf(t * 7.0, 1.0)                                 # the blow opens him up at once
	var limp := smoothstep(0.0, 0.12, t - Horde.AIR)
	var beat := t * 15.0
	rot[SPINE] = _x(-0.3 * loose * (1.0 - limp)) * rot[SPINE]
	rot[CHEST] = _x(-0.45 * loose * (1.0 - limp)) * rot[CHEST]
	rot[HEAD] = _x(-0.2 * loose) * _z(0.35 * sin(beat * 0.7) * (1.0 - limp)) * rot[HEAD]
	for right: bool in [true, false]:
		var side := -1.0 if right else 1.0
		var wave := sin(beat + (0.0 if right else 2.1)) * (1.0 - limp)
		_arm(rot, right, _z((1.9 - 0.5 * limp + 0.45 * wave) * side) * _x(-0.5 * (1.0 - limp)), _z((2.2 - 0.6 * limp + 0.6 * wave) * side), _z((1.9 - 0.3 * limp) * side), loose)
		var kick := sin(beat * 0.8 + (1.3 if right else 0.0)) * (1.0 - limp)
		rot[R_LEG if right else L_LEG] = _x(loose * (-0.75 * (1.0 - limp) + 0.45 * kick)) * _z(0.3 * side * loose)
		rot[R_SHIN if right else L_SHIN] = _x(loose * (-0.1 * (1.0 - limp) + 0.55 * kick)) * _z(0.3 * side * loose)
	_trail(rot, beat * 0.6, 0.9 * (1.0 - limp), 0.25 * (1.0 - limp))
	var flat := _x(-1.52 * smoothstep(0.0, 0.85, air))
	for b in CharacterRig.BONES:
		rot[b] = flat * rot[b]
	var bounce := 0.13 * sin(clampf((t - Horde.AIR) / 0.2, 0.0, 1.0) * PI)
	var hip := Vector3(0, -0.72 * smoothstep(0.1, 0.95, air) + bounce, 0)
	if up > 0.0:
		for b in rot.size():
			rot[b] = rot[b].slerp(stand[b], up)
		for b: int in [R_LEG, L_LEG]:                               # by way of his knees
			rot[b] = _x(-0.9 * sin(up * PI)) * rot[b]
		for b: int in [R_SHIN, L_SHIN]:
			rot[b] = _x(0.5 * sin(up * PI)) * rot[b]
		hip = hip.lerp(stand_hip, up)
	return hip


## Every kind falls in its own way. `t` runs 0..1 over two thirds of a second; the last frame stays until they dissolve.
static func die(lib: MotionClips, style: int, t: float, rot: Array[Quaternion]) -> Vector3:
	lib.sample(&"idle", 0.2, true, rot)
	var hip := Vector3.ZERO
	var fall := t * t
	var drop := minf(fall * 2.2, 1.0)
	_trail(rot, t * 4.0, 0.25 * (1.0 - t), 0.1)
	match style:
		EnemyTypes.GRUNT, KING_BONE:
			# Nothing holds the bones together any more: straight down, limbs to all sides, the skull last.
			var splay := 1.0 - (1.0 - t) * (1.0 - t)
			hip = Vector3(0.05 * splay, -0.74 * drop, -0.05 * splay)
			rot[HIPS] = _x(-0.5 * splay) * _y(0.7 * splay)
			rot[SPINE] = _x(-0.9 * splay) * _z(0.3 * splay)
			rot[CHEST] = _x(-1.35 * splay) * _z(0.55 * splay)
			rot[HEAD] = _x(-1.9 * splay) * _z(-1.2 * splay * t)
			for right: bool in [true, false]:
				var side := -1.0 if right else 1.0
				_arm(rot, right, _z(1.45 * side * splay) * _x(-0.4 * side), _z(1.62 * side * splay) * _x(0.5 * splay), _z(1.4 * side) * _y(0.8 * side), splay)
				rot[R_LEG if right else L_LEG] = _z(1.35 * side * splay) * _x(-0.7 * splay)
				rot[R_SHIN if right else L_SHIN] = _z(1.0 * side * splay) * _x(-1.5 * splay)
		EnemyTypes.RUNNER:
			# Light as he is, he is knocked off his feet and tumbles over backwards.
			for right: bool in [true, false]:
				var side := -1.0 if right else 1.0
				_arm(rot, right, _z(2.2 * side) * _x(-0.5), _z(2.6 * side), _z(2.2 * side), minf(t * 4.0, 1.0))
				rot[R_LEG if right else L_LEG] = _x(-1.2 * minf(t * 3.0, 1.0) - 0.3 * side)
				rot[R_SHIN if right else L_SHIN] = _x(-0.3 + 0.3 * side)
			hip = _topple(rot, _x(-1.62 * minf(t * 1.25, 1.0))) * Vector3(1, 0.9, 1)
			hip.y += 0.85 * sin(minf(t * 1.25, 1.0) * PI)
			hip.z -= 0.7 * t
		EnemyTypes.BRUTE, KING_SAND:
			# He sways, does not believe it, and goes down on his face like a tree.
			var sway := sin(minf(t * 2.6, 1.0) * PI)
			var over := clampf((t - 0.3) / 0.6, 0.0, 1.0)
			over = over * over
			_hunch(rot, -0.25 * sway + 0.2 * over, 0.0)
			for right: bool in [true, false]:
				var side := -1.0 if right else 1.0
				_arm(rot, right, _x(-0.4 * sway - 2.2 * over) * _z(0.5 * side), _x(-0.5 * sway - 2.6 * over) * _z(0.3 * side), _x(-2.4 * over), 1.0)
			var bounce := 0.1 * sin(clampf((t - 0.88) / 0.12, 0.0, 1.0) * PI)
			hip = _topple(rot, _x(1.45 * over - 0.12 * sway - bounce))
			hip.y += 0.12 * over
		EnemyTypes.BOMBER:
			# Round and round under the weight of the keg.
			_arm(rot, true, _z(-1.8), _z(-2.1), _z(-1.6), 1.0)
			_arm(rot, false, _z(1.8), _z(2.1), _z(1.6), 1.0)
			rot[R_LEG] = _x(-0.5 * drop)
			rot[L_LEG] = _x(0.4 * drop)
			hip = _topple(rot, _y(t * 7.5) * _z(-1.35 * drop)) * Vector3(1, 0.86, 1)
		EnemyTypes.CASTER, KING_ICE:
			# The robe turns once and there is nobody in it.
			var gone := smoothstep(0.15, 1.0, t)
			for right: bool in [true, false]:
				var side := -1.0 if right else 1.0
				_arm(rot, right, _z(2.7 * side), _z(3.0 * side), _z(2.6 * side), 1.0 - gone * 0.4)
			rot[HEAD] = _x(-0.7 * (1.0 - gone) + 0.9 * gone)
			for b in CharacterRig.BONES:
				rot[b] = _y(t * 6.5) * rot[b]
			hip = Vector3(0, 0.22 * sin(minf(t * 3.0, 1.0) * PI) - 1.0 * gone, 0)
			rot[CharacterRig.CAPE] = _y(t * 6.5) * _x(0.9 * (1.0 - gone))
			rot[CharacterRig.HEM] = _y(t * 6.5) * _x(1.3 * (1.0 - gone))
		_:
			# Giants and lords: to their knees first, then forward over the weapon.
			var knees := smoothstep(0.0, 0.45, t)
			var over := smoothstep(0.5, 1.0, t)
			for b: int in [R_LEG, L_LEG]:
				rot[b] = _x(-0.15 * knees)
			for b: int in [R_SHIN, L_SHIN]:
				rot[b] = _x(1.5 * knees)
			_hunch(rot, 0.25 * knees + 0.35 * over, 0.4)
			rot[HEAD] = _x(0.5 * knees + 0.4 * over)
			_arm(rot, true, _x(-0.7 - 1.1 * over) * _z(-0.35), _x(-1.0 - 1.4 * over), _x(-0.4 + 0.3 * over), knees)
			_arm(rot, false, _x(0.2 - 1.6 * over) * _z(0.5), _x(-0.3 - 1.9 * over), _x(-0.3 - 1.4 * over), knees)
			hip = _topple(rot, _x(1.15 * over), 0.1)
			hip.y -= 0.42 * knees * (1.0 - over * 0.3)
			if style == KING_DRAGON:
				_wings(rot, 0.5 * (1.0 - knees) - 0.6 * over, 0.2 + 0.5 * over)
	return hip
