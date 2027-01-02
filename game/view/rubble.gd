class_name Rubble
extends Node3D
## Stones a heavy blow breaks loose: chunks that fly and roll, and plates of the ground that stand up round the place and sink
## back. One MultiMesh, moved here; the rules know nothing of it.

const ROOM := 150
const PULL := 22.0
const STAY := 1.5                   ## seconds the plates stand

var crowd: MultiMesh
var tone := Color(0.5, 0.45, 0.38)
var _at := 0
var _place := PackedVector3Array()
var _speed := PackedVector3Array()
var _turn: Array[Basis] = []
var _axis := PackedVector3Array()   ## and how fast it rolls
var _size := PackedVector3Array()
var _left := PackedFloat32Array()   ## seconds until it is gone, 0 = nothing there
var _wait := PackedFloat32Array()
var _plate := PackedByteArray()
var _alive := 0


func _ready() -> void:
	var rock := SphereMesh.new()            # so few corners that it is a stone
	rock.radial_segments = 5
	rock.rings = 2
	rock.radius = 0.5
	rock.height = 0.85
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.roughness = 1.0
	skin.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	crowd = MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_colors = true
	crowd.mesh = rock
	crowd.instance_count = ROOM
	crowd.custom_aabb = AABB(Vector3(-80, -2, -80), Vector3(160, 20, 160))
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	node.material_override = skin
	add_child(node)
	for a: PackedVector3Array in [_place, _speed, _axis, _size]:
		a.resize(ROOM)
	_left.resize(ROOM)
	_wait.resize(ROOM)
	_plate.resize(ROOM)
	_turn.resize(ROOM)
	_turn.fill(Basis.IDENTITY)
	for i in ROOM:
		crowd.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -5, 0)))


func _add(at: Vector3, speed: Vector3, size: Vector3, turn: Basis, life: float, wait: float, plate: bool, tint: Color) -> void:
	var i := _at
	_at = (_at + 1) % ROOM
	_alive += 1 if _left[i] <= 0.0 else 0
	_place[i] = at
	_speed[i] = speed
	_size[i] = size
	_turn[i] = turn
	_axis[i] = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	_left[i] = life
	_wait[i] = wait
	_plate[i] = int(plate)
	var shade := randf_range(0.8, 1.15)
	crowd.set_instance_color(i, Color(tint.r * shade, tint.g * shade, tint.b * shade))


## Chunks out of one spot. `way`: where most of them go, zero for all around.
func chips(at: Vector2, way: Vector2, amount: int, strong: float, size: float, tint := tone, wait := 0.0) -> void:
	for n in (amount if Progress.rich else amount / 2):
		var a := randf() * TAU
		var out := Vector2(cos(a), sin(a)) * randf_range(0.4, 1.0) + way * randf_range(0.8, 2.2)
		var big := size * randf_range(0.5, 1.3)
		_add(Vector3(at.x + out.x * 0.25, 0.25, at.y + out.y * 0.25), Vector3(out.x * strong, randf_range(3.5, 7.5) * sqrt(strong * 0.4), out.y * strong), Vector3(big, big * 0.75, big * 0.9),
				Basis.from_euler(Vector3(a, a * 2.0, a * 3.0)), randf_range(0.9, 1.4), wait, false, tint)


## The ground stands up in a ring: plates leaning outwards.
func plates(at: Vector2, r: float, amount: int, size: float, wait := 0.0) -> void:
	var from := randf() * TAU
	for n in (amount if Progress.rich else amount / 2):
		var a := from + (n + randf_range(-0.3, 0.3)) * TAU / amount
		var out := Vector3(cos(a), 0, sin(a))
		var wide := size * randf_range(0.7, 1.25)
		var turn := Basis(Vector3.UP.cross(out).normalized(), randf_range(-0.75, -0.35)) * Basis(Vector3.UP, -a)
		_add(Vector3(at.x, 0.0, at.y) + out * r * randf_range(0.85, 1.1), Vector3.ZERO, Vector3(wide * 0.75, wide * 0.42, wide * 1.25), turn, STAY + randf_range(0.0, 0.4), wait + randf() * 0.04, true, tone)


func render(dt: float) -> void:
	if _alive == 0 or dt <= 0.0:
		return
	for i in ROOM:
		if _left[i] <= 0.0:
			continue
		if _wait[i] > 0.0:
			_wait[i] -= dt
			continue
		_left[i] -= dt
		if _left[i] <= 0.0:
			_alive -= 1
			crowd.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -5, 0)))
			continue
		var at := _place[i]
		if _plate[i] == 1:                 # up at once, back down slowly
			_speed[i].x += dt
			at.y = lerpf(-0.5, 0.02, 1.0 - pow(1.0 - minf(_speed[i].x / 0.09, 1.0), 2.0)) * _size[i].z - 0.5 * smoothstep(0.5, 0.0, _left[i])
			crowd.set_instance_transform(i, Transform3D(_turn[i] * Basis.from_scale(_size[i]), at))
			continue
		_speed[i].y -= PULL * dt
		at += _speed[i] * dt
		var low := _size[i].y * 0.35
		if at.y < low and _speed[i].y < 0.0:
			at.y = low
			_speed[i] = Vector3(_speed[i].x * 0.5, -_speed[i].y * 0.32 if _speed[i].y < -2.0 else 0.0, _speed[i].z * 0.5)
			_axis[i] *= 0.5
		_place[i] = at
		var spin := _axis[i].length() * dt
		if spin > 0.0001:
			_turn[i] = (Basis(_axis[i].normalized(), spin) * _turn[i]).orthonormalized()
		crowd.set_instance_transform(i, Transform3D(_turn[i] * Basis.from_scale(_size[i] * smoothstep(0.0, 0.25, _left[i])), at))
