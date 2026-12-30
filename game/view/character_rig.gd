class_name CharacterRig
extends RefCounted
## Box-model stand-ins until real art arrives: meshes, a 16 bone rig and procedural clips.
## Monsters are baked to a texture for the horde shader; the mage uses a normal Skeleton3D.

const BONES := 16
const FPS := 30.0
const BOW_HALF := 0.72          ## grip to tip
const PARENT: Array[int] = [-1, 0, 1, 2, 2, 4, 2, 6, 0, 8, 0, 10, 5, 7, 9, 11]
## name, frame count, loops. The order must match Horde.WALK, ATTACK, DIE.
const MONSTER_CLIPS := [["walk", 30, true], ["attack", 24, true], ["die", 20, false]]

## hips, spine, chest, head, arm L (2), arm R (2), leg L (2), leg R (2), hands, feet
static var offsets: Array[Vector3] = [
	Vector3(0, 0.9, 0), Vector3(0, 0.15, 0), Vector3(0, 0.25, 0), Vector3(0, 0.25, 0),
	Vector3(-0.27, 0.12, 0), Vector3(0, -0.28, 0), Vector3(0.27, 0.12, 0), Vector3(0, -0.28, 0),
	Vector3(-0.13, -0.05, 0), Vector3(0, -0.4, 0), Vector3(0.13, -0.05, 0), Vector3(0, -0.4, 0),
	Vector3(0, -0.26, 0), Vector3(0, -0.26, 0), Vector3(0, -0.38, 0), Vector3(0, -0.38, 0)]


static func global_rest(bone: int) -> Vector3:
	var o := offsets[bone]
	var p := PARENT[bone]
	while p >= 0:
		o += offsets[p]
		p = PARENT[p]
	return o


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


## Parts are [bone, mesh, centre relative to the bone, colour, optional rotation].
static func _body(cloth: Color, skin: Color, legs: Color) -> Array:
	return [
		[0, _box(0.38, 0.2, 0.24), Vector3.ZERO, legs],
		[1, _box(0.36, 0.25, 0.22), Vector3(0, 0.1, 0), cloth],
		[2, _box(0.5, 0.32, 0.28), Vector3(0, 0.08, 0), cloth],
		[3, _ball(0.2), Vector3(0, 0.14, 0), skin],
		[4, _capsule(0.08, 0.36), Vector3(0, -0.12, 0), cloth],
		[5, _capsule(0.07, 0.34), Vector3(0, -0.12, 0), skin],
		[6, _capsule(0.08, 0.36), Vector3(0, -0.12, 0), cloth],
		[7, _capsule(0.07, 0.34), Vector3(0, -0.12, 0), skin],
		[8, _capsule(0.1, 0.46), Vector3(0, -0.2, 0), legs],
		[9, _capsule(0.08, 0.44), Vector3(0, -0.2, 0), legs],
		[10, _capsule(0.1, 0.46), Vector3(0, -0.2, 0), legs],
		[11, _capsule(0.08, 0.44), Vector3(0, -0.2, 0), legs],
		[14, _box(0.14, 0.1, 0.26), Vector3(0, 0, 0.06), legs.darkened(0.4)],
		[15, _box(0.14, 0.1, 0.26), Vector3(0, 0, 0.06), legs.darkened(0.4)]]


static func monster_mesh(type: int) -> ArrayMesh:
	var parts: Array
	match type:
		EnemyTypes.GRUNT:
			parts = _body(Color(0.45, 0.3, 0.26), Color(0.85, 0.8, 0.66), Color(0.3, 0.24, 0.24))
			parts.append([12, _box(0.07, 0.1, 0.85), Vector3(0, 0, 0.38), Color(0.75, 0.78, 0.85)])
		EnemyTypes.RUNNER:
			parts = _body(Color(0.35, 0.62, 0.22), Color(0.5, 0.8, 0.3), Color(0.22, 0.36, 0.16))
			for side: float in [-1.0, 1.0]:
				parts.append([3, _cone(0.07, 0.0, 0.34), Vector3(0.24 * side, 0.22, 0), Color(0.5, 0.8, 0.3),
						Basis(Vector3.BACK, -1.1 * side)])
				parts.append([12 if side < 0 else 13, _box(0.05, 0.05, 0.3), Vector3(0, 0, 0.14), Color(0.9, 0.9, 0.8)])
		EnemyTypes.BRUTE:
			parts = _body(Color(0.6, 0.2, 0.16), Color(0.75, 0.36, 0.28), Color(0.3, 0.14, 0.14))
			parts.append([2, _box(0.72, 0.3, 0.4), Vector3(0, 0.12, 0), Color(0.42, 0.14, 0.12)])
			parts.append([12, _cone(0.08, 0.19, 0.9), Vector3(0, 0, 0.4), Color(0.36, 0.24, 0.16), Basis(Vector3.RIGHT, PI / 2)])
			_add_horns(parts, 0.3)
		EnemyTypes.BOSS:
			var bone := Color(0.88, 0.83, 0.7)
			var iron := Color(0.2, 0.2, 0.26)
			var gold := Color(0.95, 0.72, 0.22)
			var blood := Color(0.5, 0.05, 0.1)
			parts = _body(iron, bone, iron.darkened(0.2))
			for n in 3:                                # ribs over the breastplate
				parts.append([2, _box(0.4 - 0.05 * n, 0.045, 0.05), Vector3(0, 0.17 - 0.1 * n, 0.15), bone])
			parts.append([2, _box(0.6, 1.05, 0.05), Vector3(0, -0.32, -0.2), blood, Basis(Vector3.RIGHT, 0.12)])
			for side: float in [-1.0, 1.0]:
				parts.append([2, _ball(0.19), Vector3(0.33 * side, 0.2, 0), bone])
				parts.append([2, _cone(0.06, 0.0, 0.34), Vector3(0.4 * side, 0.42, 0), bone, Basis(Vector3.BACK, -0.45 * side)])
				parts.append([3, _box(0.07, 0.05, 0.05), Vector3(0.075 * side, 0.16, 0.18), Color(1.0, 0.1, 0.1)])
			parts.append([3, _cone(0.2, 0.22, 0.08), Vector3(0, 0.29, 0), gold])
			for n in 6:
				var a := n * TAU / 6.0
				parts.append([3, _cone(0.045, 0.0, 0.22), Vector3(sin(a) * 0.2, 0.42, cos(a) * 0.2), gold])
			parts.append([12, _cone(0.04, 0.04, 1.5), Vector3(0, 0, 0.35), Color(0.25, 0.16, 0.12), Basis(Vector3.RIGHT, PI / 2)])
			parts.append([12, _box(0.07, 0.62, 0.4), Vector3(0, 0.12, 1.0), Color(0.7, 0.72, 0.8)])
			parts.append([12, _box(0.09, 0.2, 0.5), Vector3(0, 0.0, 1.0), gold])
		_:
			parts = _body(Color(0.45, 0.2, 0.7), Color(0.72, 0.5, 0.95), Color(0.2, 0.12, 0.34))
			parts.append([2, _box(0.75, 0.22, 0.42), Vector3(0, 0.18, 0), Color(0.95, 0.75, 0.25)])
			parts.append([3, _cone(0.17, 0.24, 0.12), Vector3(0, 0.34, 0), Color(0.95, 0.75, 0.25)])
			parts.append([12, _box(0.08, 0.24, 1.2), Vector3(0, 0, 0.55), Color(0.95, 0.75, 0.25)])
			_add_horns(parts, 0.42)
	return _merge(parts, false)


static func _add_horns(parts: Array, length: float) -> void:
	for side: float in [-1.0, 1.0]:
		parts.append([3, _cone(0.06, 0.0, length), Vector3(0.2 * side, 0.3, 0), Color(0.92, 0.88, 0.75),
				Basis(Vector3.BACK, -0.7 * side)])


static func hero_mesh(hero: int) -> ArrayMesh:
	match hero:
		Hero.ARCHER: return archer_mesh()
		Hero.WARRIOR: return warrior_mesh()
	return mage_mesh()


static func archer_mesh() -> ArrayMesh:
	var green := Color(0.13, 0.42, 0.19)
	var leather := Color(0.42, 0.27, 0.15)
	var gold := Color(0.93, 0.76, 0.32)
	var parts := _body(green, Color(0.93, 0.74, 0.57), Color(0.27, 0.2, 0.14))
	parts.append([0, _cone(0.3, 0.21, 0.3), Vector3(0, -0.08, 0), green.darkened(0.2)])
	parts.append([0, _cone(0.24, 0.23, 0.08), Vector3(0, 0.08, 0), leather])
	parts.append([2, _box(0.09, 0.42, 0.32), Vector3(0.0, 0.08, 0), leather, Basis(Vector3.BACK, -0.75)])
	# A red cloak, so he stands out from goblins and crystals.
	parts.append([2, _box(0.56, 0.85, 0.04), Vector3(0, -0.22, -0.19), Color(0.78, 0.14, 0.1), Basis(Vector3.RIGHT, 0.2)])
	parts.append([2, _cone(0.3, 0.2, 0.12), Vector3(0, 0.25, -0.02), Color(0.78, 0.14, 0.1)])
	# Hood with a peak, and a feather.
	parts.append([3, _ball(0.235), Vector3(0, 0.17, -0.035), green])
	parts.append([3, _cone(0.19, 0.0, 0.4), Vector3(0, 0.32, -0.16), green, Basis(Vector3.RIGHT, -0.9)])
	parts.append([3, _box(0.02, 0.34, 0.08), Vector3(0.2, 0.36, -0.1), Color(0.9, 0.2, 0.15), Basis(Vector3.RIGHT, -0.5)])
	# Quiver.
	parts.append([2, _cone(0.075, 0.095, 0.55), Vector3(-0.1, 0.16, -0.27), leather, Basis(Vector3.BACK, 0.35)])
	for n in 3:
		parts.append([2, _box(0.035, 0.16, 0.035), Vector3(-0.16 - 0.04 * n, 0.47, -0.27), Color(0.92, 0.92, 0.88), Basis(Vector3.BACK, 0.35)])
	# Bow in the left fist: limbs along Z, tips bent back towards him. The string is drawn by HeroView.
	for n in range(-4, 5):
		var a := n * 0.27
		parts.append([13, _box(0.055, 0.06, 0.24), Vector3(0, 0.62 - cos(a) * 0.62 - 0.04, sin(a) * BOW_HALF / sin(1.08)),
				gold if absi(n) == 4 else leather, Basis(Vector3.RIGHT, -atan2(0.62 * sin(a), 0.82 * cos(a)))])
	return _merge(parts, true)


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


static func warrior_mesh() -> ArrayMesh:
	var steel := Color(0.62, 0.66, 0.74)
	var dark := Color(0.3, 0.32, 0.4)
	var gold := Color(0.95, 0.74, 0.28)
	var cloth := Color(0.85, 0.36, 0.1)
	var parts := _body(dark, steel.darkened(0.25), dark)
	parts.append([2, _box(0.56, 0.36, 0.34), Vector3(0, 0.08, 0), steel])
	parts.append([2, _box(0.12, 0.3, 0.02), Vector3(0, 0.08, 0.18), gold])
	parts.append([0, _cone(0.31, 0.22, 0.3), Vector3(0, -0.1, 0), cloth])
	parts.append([0, _cone(0.25, 0.24, 0.09), Vector3(0, 0.08, 0), gold])
	parts.append([2, _box(0.56, 0.95, 0.04), Vector3(0, -0.28, -0.22), cloth, Basis(Vector3.RIGHT, 0.16)])
	for arm: int in [4, 6]:
		parts.append([arm, _ball(0.17), Vector3(0, 0.02, 0), steel])
		parts.append([arm, _cone(0.18, 0.18, 0.04), Vector3(0, -0.06, 0), gold])
	for leg: int in [9, 11]:
		parts.append([leg, _box(0.17, 0.3, 0.19), Vector3(0, -0.2, 0.01), steel])
	# Helmet with a slit and a crest.
	parts.append([3, _ball(0.235), Vector3(0, 0.15, 0), steel])
	parts.append([3, _box(0.3, 0.05, 0.06), Vector3(0, 0.14, 0.2), Color(0.05, 0.05, 0.08)])
	parts.append([3, _box(0.05, 0.2, 0.05), Vector3(0, 0.05, 0.215), gold])
	parts.append([3, _box(0.07, 0.2, 0.44), Vector3(0, 0.39, -0.05), cloth])
	# Sword in the right fist, shield on the left forearm.
	parts.append([12, _box(0.045, 0.13, 1.15), Vector3(0, -0.02, 0.78), Color(0.85, 0.9, 1.0)])
	parts.append([12, _box(0.07, 0.38, 0.07), Vector3(0, -0.02, 0.18), gold])
	parts.append([12, _box(0.06, 0.06, 0.3), Vector3(0, -0.02, 0.0), dark])
	parts.append([7, _cone(0.45, 0.45, 0.07), Vector3(0.13, -0.16, 0.02), cloth, Basis(Vector3.BACK, PI / 2)])
	parts.append([7, _cone(0.49, 0.49, 0.04), Vector3(0.11, -0.16, 0.02), gold, Basis(Vector3.BACK, PI / 2)])
	parts.append([7, _ball(0.13), Vector3(0.17, -0.16, 0.02), steel])
	return _merge(parts, true)


static func mage_mesh() -> ArrayMesh:
	var robe := Color(0.13, 0.26, 0.72)
	var trim := Color(0.95, 0.78, 0.3)
	var parts := _body(robe, Color(0.95, 0.76, 0.6), Color(0.1, 0.14, 0.34))
	parts.append([0, _cone(0.4, 0.2, 0.62), Vector3(0, -0.22, 0), robe])
	parts.append([0, _cone(0.42, 0.41, 0.07), Vector3(0, -0.5, 0), trim])
	parts.append([0, _cone(0.24, 0.23, 0.08), Vector3(0, 0.08, 0), trim])
	parts.append([3, _cone(0.42, 0.4, 0.04), Vector3(0, 0.24, 0), robe])
	parts.append([3, _cone(0.23, 0.22, 0.07), Vector3(0, 0.29, 0), trim])
	parts.append([3, _cone(0.22, 0.0, 0.62), Vector3(0, 0.6, -0.05), robe, Basis(Vector3.RIGHT, -0.18)])
	parts.append([3, _cone(0.02, 0.13, 0.26), Vector3(0, -0.04, 0.15), Color(0.92, 0.92, 0.95)])
	# Staff in the right fist, crystal on the thumb side.
	parts.append([12, _cone(0.035, 0.035, 1.6), Vector3(0, 0, 0.2), Color(0.42, 0.27, 0.15), Basis(Vector3.RIGHT, PI / 2)])
	parts.append([12, _ball(0.13), Vector3(0, 0, 1.08), Color(0.45, 0.95, 1.0)])
	return _merge(parts, true)


## Horde meshes carry bones in CUSTOM0/1 for the shader; skinned ones use real bone arrays.
static func _merge(parts: Array, skinned: bool) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var rgb := PackedByteArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var idx := PackedInt32Array()
	for part: Array in parts:
		var bone: int = part[0]
		var mesh: PrimitiveMesh = part[1]
		var tint: Color = part[3]
		var turn: Basis = part[4] if part.size() > 4 else Basis.IDENTITY
		var centre: Vector3 = global_rest(bone) + part[2]
		var arr := mesh.get_mesh_arrays()
		var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var pi: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var base := v.size()
		for i in pv.size():
			v.append(turn * pv[i] + centre)
			n.append(turn * pn[i])
			# Linear here, because StandardMaterial3D.vertex_color_is_srgb caused z-fighting (4.7.2, RX 6700).
			col.append(tint.srgb_to_linear())
			rgb.append_array([tint.r8, tint.g8, tint.b8, 255])
			bones.append_array([bone, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
		for i in pi:
			idx.append(base + i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_INDEX] = idx
	var fmt := 0
	if skinned:
		out[Mesh.ARRAY_COLOR] = col
		out[Mesh.ARRAY_BONES] = bones
		out[Mesh.ARRAY_WEIGHTS] = weights
	else:
		var ids := PackedFloat32Array()
		for b in bones:
			ids.append(float(b))
		out[Mesh.ARRAY_CUSTOM0] = ids
		out[Mesh.ARRAY_CUSTOM1] = weights
		out[Mesh.ARRAY_CUSTOM2] = rgb
		fmt = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
				| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
				| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, fmt)
	return am


## One row per frame, three texels per bone: the top three rows of its skinning matrix.
## Every type has its own texture, so big ones walk, small ones run, and each blow lands at its WINDUP.
static func bake_monster_clips(type: int) -> ImageTexture:
	var lib: MotionClips = load("res://assets/motion.res")
	var data := PackedFloat32Array()
	var rows := 0
	var rot: Array[Quaternion] = []
	rot.resize(BONES)
	for c: Array in MONSTER_CLIPS:
		var frames: int = c[1]
		rows += frames
		for f in frames:
			var hip := Vector3.ZERO
			match c[0]:
				"walk":
					var gait: StringName = &"run" if type <= EnemyTypes.RUNNER else &"walk"
					hip = lib.sample(gait, lib.length(gait) * f / frames, false, rot)
				"attack":
					var t := f / FPS
					var blow := EnemyTypes.WINDUP[type]
					var at := lerpf(0.25, 0.63, t / blow) if t < blow else lerpf(0.63, 1.3, (t - blow) / (frames / FPS - blow))
					hip = lib.sample(&"slash_a", at, false, rot)
				_:
					hip = lib.sample(&"death", lerpf(0.15, 1.7, float(f) / (frames - 1)), false, rot)
			var at: Array[Vector3] = []
			for b in BONES:
				at.append(offsets[0] + hip if PARENT[b] < 0 else at[PARENT[b]] + rot[PARENT[b]] * offsets[b])
				var m := Transform3D(Basis(rot[b]), at[b]) * Transform3D(Basis.IDENTITY, -global_rest(b))
				data.append_array([m.basis.x.x, m.basis.y.x, m.basis.z.x, m.origin.x,
						m.basis.x.y, m.basis.y.y, m.basis.z.y, m.origin.y,
						m.basis.x.z, m.basis.y.z, m.basis.z.z, m.origin.z])
	var img := Image.create_from_data(BONES * 3, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())
	return ImageTexture.create_from_image(img)


static func hero_skeleton() -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Skeleton"
	for b in BONES:
		sk.add_bone("b%d" % b)
	for b in BONES:
		if PARENT[b] >= 0:
			sk.set_bone_parent(b, PARENT[b])
		sk.set_bone_rest(b, Transform3D(Basis.IDENTITY, offsets[b]))
	sk.reset_bone_poses()
	return sk


## Poses a hero skeleton from rotations given relative to the character (see MotionClips).
static func apply_pose(sk: Skeleton3D, pose: Array[Quaternion], hip: Vector3) -> void:
	sk.set_bone_pose_position(0, offsets[0] + hip)
	for b in BONES:
		var parent := PARENT[b]
		sk.set_bone_pose_rotation(b, pose[b] if parent < 0 else (pose[parent].inverse() * pose[b]).normalized())
