class_name CharacterRig
extends RefCounted
## Models, a rig of 16 bones that Mixamo motion fits, and a few more bones for what hangs from a body.
## Monsters are baked to a texture for the horde shader; heroes use a normal Skeleton3D.

const BONES := 16
const FPS := 30.0
const BOW_HALF := 0.72          ## grip to tip
const PARENT: Array[int] = [-1, 0, 1, 2, 2, 4, 2, 6, 0, 8, 0, 10, 5, 7, 9, 11, 2, 2, 0, 2, 19]
## Behind the 16 moved by clips: right wing, left wing, tail, cape, lower half of the cape. Moved by code.
enum { WING_R = 16, WING_L, TAIL, CAPE, HEM, ALL_BONES }
## name, frame count, loops. The order must match Horde.WALK, ATTACK, DIE, THROWN.
const MONSTER_CLIPS := [["walk", 30, true], ["attack", 24, true], ["die", 20, false], ["thrown", 57, false]]

## hips, spine, chest, head, arm L (2), arm R (2), leg L (2), leg R (2), hands, feet
static var offsets: Array[Vector3] = [
	Vector3(0, 0.9, 0), Vector3(0, 0.15, 0), Vector3(0, 0.25, 0), Vector3(0, 0.25, 0),
	Vector3(-0.27, 0.12, 0), Vector3(0, -0.28, 0), Vector3(0.27, 0.12, 0), Vector3(0, -0.28, 0),
	Vector3(-0.13, -0.05, 0), Vector3(0, -0.4, 0), Vector3(0.13, -0.05, 0), Vector3(0, -0.4, 0),
	Vector3(0, -0.26, 0), Vector3(0, -0.26, 0), Vector3(0, -0.38, 0), Vector3(0, -0.38, 0)]
## The same for wings, tail, cape and hem.
const EXTRA: Array[Vector3] = [Vector3(-0.12, 0.17, -0.17), Vector3(0.12, 0.17, -0.17), Vector3(0, 0, -0.1), Vector3(0, 0.18, -0.16), Vector3(0, -0.5, -0.06)]


static func _capsule(radius: float, height: float) -> PrimitiveMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 8
	m.rings = 1
	return m


static func _box(x: float, y: float, z: float) -> PrimitiveMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func _cone(bottom: float, top: float, height: float) -> PrimitiveMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = 12
	m.rings = 1
	return m


static func _ball(radius: float) -> PrimitiveMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 12
	m.rings = 6
	return m


## The kings, one per map, and the names of all sculpted monsters (assets/models, made by tools/models).
const KINGS: Array[String] = ["king_bone", "king_sand", "king_ice", "king_dragon", "king_storm", "king_deep", "king_root", "king_gear", "king_blood"]
const MONSTERS: Array[String] = ["grunt", "runner", "brute", "bomber", "caster", "elite", "warlord"]
const TYPE_OF := {"grunt": EnemyTypes.GRUNT, "runner": EnemyTypes.RUNNER, "brute": EnemyTypes.BRUTE, "bomber": EnemyTypes.BOMBER, "caster": EnemyTypes.CASTER,
		"elite": EnemyTypes.ELITE, "warlord": EnemyTypes.WARLORD, "king_bone": EnemyTypes.BOSS, "king_sand": EnemyTypes.BOSS, "king_ice": EnemyTypes.BOSS, "king_dragon": EnemyTypes.BOSS,
		"king_storm": EnemyTypes.BOSS, "king_deep": EnemyTypes.BOSS, "king_root": EnemyTypes.BOSS, "king_gear": EnemyTypes.BOSS, "king_blood": EnemyTypes.BOSS}


static func model(id: String) -> ArrayMesh:
	return load("res://assets/models/%s.res" % id)


## Monsters and giants dress differently on every map (tools/models/skins.py).
static func monster_mesh(type: int, map := 0) -> ArrayMesh:
	if type == EnemyTypes.BOSS:
		return model(KINGS[map])
	return model(MONSTERS[type] if map == 0 else "%s_%s" % [MONSTERS[type], Arena.NAMES[map]])


const HEROES: Array[String] = ["mage", "archer", "warrior", "priest", "rogue", "barbarian", "necromancer", "shaman", "druid", "paladin", "monk", "bard",
		"bloodlord", "exile", "rocketeer", "warden", "chronist", "seer"]


static func hero_mesh(hero: int) -> ArrayMesh:
	return model(HEROES[hero])


## Points along +Z, a bit over a metre long.
static func arrow_mesh() -> ArrayMesh:
	var along := Basis(Vector3.RIGHT, PI / 2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(_cone(0.035, 0.035, 0.95), 0, Transform3D(along, Vector3.ZERO))
	st.append_from(_cone(0.1, 0.0, 0.26), 0, Transform3D(along, Vector3(0, 0, 0.56)))
	st.append_from(_box(0.2, 0.015, 0.2), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.48)))
	st.append_from(_box(0.015, 0.2, 0.2), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.48)))
	return st.commit()


## One row per frame, three texels per bone: the top three rows of its skinning matrix.
## Every type has its own texture and its own proportions, so big ones walk, small ones run,
## and each blow lands at its WINDUP.
static func bake_monster_clips(type: int, map := 0) -> ImageTexture:
	var lib: MotionClips = load("res://assets/motion.res")
	var places: PackedVector3Array = monster_mesh(type, map).get_meta("offsets")
	var rest: Array[Vector3] = []
	for b in ALL_BONES:
		rest.append(places[b] + (rest[PARENT[b]] if PARENT[b] >= 0 else Vector3.ZERO))
	var style := type if type != EnemyTypes.BOSS else MonsterMotion.KINGS[map]
	var tall := places[0].y / 0.9
	var data := PackedFloat32Array()
	var rows := 0
	var rot: Array[Quaternion] = []
	rot.resize(ALL_BONES)
	for c: Array in MONSTER_CLIPS:
		var frames: int = c[1]
		if c[0] == "thrown" and EnemyTypes.THROW[type] <= 0.0:          # the last one, so nothing moves up
			break
		rows += frames
		for f in frames:
			var hip := Vector3.ZERO
			for b in range(BONES, ALL_BONES):
				rot[b] = Quaternion.IDENTITY
			match c[0]:
				"walk": hip = MonsterMotion.walk(lib, style, float(f) / frames, rot)
				"attack": hip = MonsterMotion.attack(lib, style, f / FPS, EnemyTypes.WINDUP[type], frames / FPS, rot)
				"thrown": hip = MonsterMotion.thrown(lib, style, f / FPS, rot)
				_: hip = MonsterMotion.die(lib, style, float(f) / (frames - 1), rot)
			var at: Array[Vector3] = []
			for b in ALL_BONES:
				at.append(places[0] + hip * tall if PARENT[b] < 0 else at[PARENT[b]] + rot[PARENT[b]] * places[b])
				var m := Transform3D(Basis(rot[b]), at[b]) * Transform3D(Basis.IDENTITY, -rest[b])
				data.append_array([m.basis.x.x, m.basis.y.x, m.basis.z.x, m.origin.x,
						m.basis.x.y, m.basis.y.y, m.basis.z.y, m.origin.y,
						m.basis.x.z, m.basis.y.z, m.basis.z.z, m.origin.z])
	var img := Image.create_from_data(ALL_BONES * 3, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())
	return ImageTexture.create_from_image(img)


## `places`: what the mesh says about its own proportions (its meta "offsets"). Most heroes share the usual ones.
static func hero_skeleton(places := PackedVector3Array()) -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Skeleton"
	for b in ALL_BONES:
		sk.add_bone("b%d" % b)
	for b in ALL_BONES:
		if PARENT[b] >= 0:
			sk.set_bone_parent(b, PARENT[b])
		sk.set_bone_rest(b, Transform3D(Basis.IDENTITY, places[b] if not places.is_empty() else (offsets[b] if b < BONES else EXTRA[b - BONES])))
	sk.reset_bone_poses()
	return sk


## Poses a hero skeleton from rotations given relative to the character (see MotionClips).
static func apply_pose(sk: Skeleton3D, pose: Array[Quaternion], hip: Vector3, cape := Quaternion.IDENTITY, hem := Quaternion.IDENTITY, root := offsets[0]) -> void:
	sk.set_bone_pose_position(0, root + hip)
	for b in BONES:
		var parent := PARENT[b]
		sk.set_bone_pose_rotation(b, pose[b] if parent < 0 else (pose[parent].inverse() * pose[b]).normalized())
	sk.set_bone_pose_rotation(CAPE, (pose[PARENT[CAPE]].inverse() * cape).normalized())
	sk.set_bone_pose_rotation(HEM, (cape.inverse() * hem).normalized())
