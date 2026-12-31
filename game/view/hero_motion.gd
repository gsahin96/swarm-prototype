class_name HeroMotion
extends RefCounted
## Turns one PlayerState into a pose every frame. Legs follow the running direction, the upper body
## follows the weapon, and the moment a blow lands on screen is the moment it lands in the rules.
## Subclasses add what each class does with its arms.

const UPPER: Array[int] = [1, 2, 3, 4, 5, 6, 7, 12, 13]
const CLIP_SPEED := 3.6         ## metres per second of the running clips on our legs
const RIG_SCALE := 1.15

static var library: MotionClips

## Prefix of the idle and running clips this class uses.
var gait := ""
var pose: Array[Quaternion] = []        ## what is shown, relative to the character
var hip := Vector3.ZERO
var stride := 0.0                       ## 0..1 through one running cycle
var drive := Vector2.ZERO               ## smoothed running direction: x = left, y = forward
var effort := 0.0                       ## 0 standing .. 1 running
var died := 0.0
var facing := 0.0
# Timers in seconds since the last shot, E and R.
var shot := 99.0
var skill := 99.0
var ult := 99.0
var shots := 0
var _wait := 0.0
var _skill_wait := 0.0
var _ult_wait := 0.0
var _a: Array[Quaternion] = []
var _b: Array[Quaternion] = []
var _legs: Array[Quaternion] = []


static func of(hero: int) -> HeroMotion:
	match hero:
		Hero.ARCHER: return ArcherMotion.new()
		Hero.WARRIOR: return WarriorMotion.new()
		Hero.PRIEST, Hero.NECROMANCER, Hero.SHAMAN, Hero.DRUID: return PriestMotion.new()
		Hero.BARBARIAN: return BarbarianMotion.new()
		Hero.ROGUE: return RogueMotion.new()
	return MageMotion.new()


func _init() -> void:
	if library == null:
		library = load("res://assets/motion.res")
	for list: Array[Quaternion] in [pose, _a, _b, _legs]:
		list.resize(CharacterRig.BONES)
		list.fill(Quaternion.IDENTITY)


## Call after every tick: a cooldown that jumped up means something was just used.
func after_tick(p: PlayerState) -> void:
	if p.bolt_wait > _wait + 0.001:
		shot = 0.0
		shots += 1
	if p.skill_wait > _skill_wait + 0.001:
		skill = 0.0
	if p.ult_wait > _ult_wait + 0.001:
		ult = 0.0
	_wait = p.bolt_wait
	_skill_wait = p.skill_wait
	_ult_wait = p.ult_wait


## `yaw` is the way the model faces. `ready` = there is something to attack.
func update(p: PlayerState, yaw: float, ready: bool, dt: float) -> void:
	if dt <= 0.0:
		return
	facing = yaw
	shot += dt
	skill += dt
	ult += dt
	if not p.alive:
		died += dt
		var fallen := library.sample(&"death", died * 1.5, false, _a)
		_settle(_a, fallen, 1.0 - exp(-14.0 * dt))
		return
	died = 0.0
	_run(p, yaw, dt)
	var target: Array[Quaternion] = _legs.duplicate()
	var sink := hip_run
	sink = _act(p, ready, target, sink, dt)
	_settle(target, sink, 1.0 - exp(-32.0 * dt))


var hip_run := Vector3.ZERO


## Overridden: writes the arms (and, when standing, the legs) into `target`; returns the hip offset.
func _act(_p: PlayerState, _ready: bool, _target: Array[Quaternion], sink: Vector3, _dt: float) -> Vector3:
	return sink


func _run(p: PlayerState, yaw: float, dt: float) -> void:
	var v := (p.pos - p.prev_pos) / RunSim.TICK / RIG_SCALE if p.moving or p.dash_left > 0.0 else Vector2.ZERO
	var forward := Vector2(sin(yaw), cos(yaw))
	var left := Vector2(cos(yaw), -sin(yaw))
	var want := Vector2(v.dot(left), v.dot(forward))
	effort = lerpf(effort, clampf(want.length() / CLIP_SPEED, 0.0, 1.0), 1.0 - exp(-14.0 * dt))
	if want.length() > 0.3:
		drive = drive.lerp(want.normalized(), 1.0 - exp(-14.0 * dt))
	var pace := clampf(want.length() / CLIP_SPEED, 0.6, 1.7)
	stride = fposmod(stride + dt * pace / 0.7, 1.0)
	# Two neighbouring directions are enough at any moment.
	var ahead := StringName(gait + ("run" if drive.y >= 0.0 else "run_back"))
	var side := StringName(gait + ("run_left" if drive.x >= 0.0 else "run_right"))
	var share := absf(drive.x) / maxf(absf(drive.x) + absf(drive.y), 0.001)
	var h1 := library.sample(ahead, stride * library.length(ahead), false, _a)
	var h2 := library.sample(side, stride * library.length(side), false, _b)
	for i in CharacterRig.BONES:
		_legs[i] = _a[i].slerp(_b[i], share)
	hip_run = h1.lerp(h2, share)
	if effort < 0.99:
		var h3 := library.sample(StringName(gait + "idle"), idle_time(dt), true, _a)
		for i in CharacterRig.BONES:
			_legs[i] = _a[i].slerp(_legs[i], effort)
		hip_run = h3.lerp(hip_run, effort)


var _idle := 0.0
func idle_time(dt: float) -> float:
	_idle += dt
	return _idle


## Lays a clip over the pose: arms fully by `weight`, legs only as far as the character stands still.
func _overlay(target: Array[Quaternion], sink: Vector3, clip: StringName, time: float, weight: float) -> Vector3:
	var h := library.sample(clip, time, false, _a)
	var planted := weight * (1.0 - effort)
	for i in CharacterRig.BONES:
		target[i] = target[i].slerp(_a[i], weight if i in UPPER else planted)
	return sink.lerp(Vector3(0, h.y, 0), planted)


func _settle(target: Array[Quaternion], sink: Vector3, share: float) -> void:
	for i in CharacterRig.BONES:
		pose[i] = pose[i].slerp(target[i], share)
	hip = hip.lerp(sink, share)


## Takes only the hips and legs of a clip.
func _legs_from(target: Array[Quaternion], clip: StringName, time: float, weight: float) -> void:
	library.sample(clip, time, false, _a)
	for i in CharacterRig.BONES:
		if not i in UPPER:
			target[i] = target[i].slerp(_a[i], weight)


## Rises over `rise` seconds, stays, and falls over the last `fall` of `total`.
static func envelope(t: float, rise: float, total: float, fall: float) -> float:
	return clampf(t / rise, 0.0, 1.0) * clampf((total - t) / fall, 0.0, 1.0)


## Where a bone ends up, relative to the character's feet.
func bone_place(bone: int) -> Vector3:
	var chain: Array[int] = []
	var b := bone
	while b > 0:
		chain.append(b)
		b = CharacterRig.PARENT[b]
	var at := CharacterRig.offsets[0] + hip
	for i in range(chain.size() - 1, -1, -1):
		at += pose[CharacterRig.PARENT[chain[i]]] * CharacterRig.offsets[chain[i]]
	return at


func bone_frame(bone: int) -> Transform3D:
	return Transform3D(Basis(pose[bone]), bone_place(bone))
