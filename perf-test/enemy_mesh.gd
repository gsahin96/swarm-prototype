class_name EnemyMesh
extends RefCounted
## Procedural stand-in for a low-poly rigged character: one mesh, 16 bones, 4 clips.

const PARENT: Array[int] = [-1, 0, 1, 2, 2, 4, 2, 6, 0, 8, 0, 10, 5, 7, 9, 11]
const FPS := 30.0
## name, frame count, loops
const CLIPS := [["walk", 30, true], ["attack", 24, true], ["die", 20, false]]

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


static func pose(clip: int, phase: float) -> Array[Vector3]:
	var r: Array[Vector3] = []
	r.resize(16)
	var s := sin(phase * TAU)
	match clip:
		0:
			r[8] = Vector3(s * 0.7, 0, 0)
			r[10] = Vector3(-s * 0.7, 0, 0)
			r[9] = Vector3(maxf(0.0, -s) * 0.9, 0, 0)
			r[11] = Vector3(maxf(0.0, s) * 0.9, 0, 0)
			r[4] = Vector3(-s * 0.6 - 0.4, 0, 0)
			r[6] = Vector3(s * 0.6 - 0.4, 0, 0)
			r[1] = Vector3(0.15, s * 0.15, 0)
			r[3] = Vector3(-0.1, -s * 0.1, 0)
		1:
			r[6] = Vector3(-2.2 + 2.0 * absf(s), 0, 0)
			r[7] = Vector3(-0.5, 0, 0)
			r[4] = Vector3(-0.5, 0, 0)
			r[2] = Vector3(0.2 * s, 0.4 * s, 0)
		2:
			r[0] = Vector3(-1.5 * phase, 0, 0)
			r[4] = Vector3(-1.2 * phase, 0, -0.6 * phase)
			r[6] = Vector3(-1.2 * phase, 0, 0.6 * phase)
			r[8] = Vector3(0.4 * phase, 0, 0)
	return r


static func build_mesh(dense := false) -> ArrayMesh:
	var limb := func(radius: float, height: float) -> PrimitiveMesh:
		var m := CapsuleMesh.new()
		m.radius = radius
		m.height = height
		m.radial_segments = 14 if dense else 7
		m.rings = 4 if dense else 1
		return m
	var box := func(size: Vector3) -> PrimitiveMesh:
		var m := BoxMesh.new()
		m.size = size
		if dense:
			m.subdivide_width = 2
			m.subdivide_height = 2
			m.subdivide_depth = 2
		return m
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.42
	head.radial_segments = 12
	head.rings = 7
	# bone, mesh, centre relative to the bone, brightness
	var parts := [
		[0, box.call(Vector3(0.38, 0.2, 0.24)), Vector3.ZERO, 0.5],
		[1, box.call(Vector3(0.36, 0.25, 0.22)), Vector3(0, 0.1, 0), 0.8],
		[2, box.call(Vector3(0.5, 0.32, 0.28)), Vector3(0, 0.08, 0), 1.0],
		[3, head, Vector3(0, 0.12, 0), 1.6],
		[4, limb.call(0.08, 0.36), Vector3(0, -0.12, 0), 0.9],
		[5, limb.call(0.07, 0.34), Vector3(0, -0.12, 0), 1.3],
		[6, limb.call(0.08, 0.36), Vector3(0, -0.12, 0), 0.9],
		[7, limb.call(0.07, 0.34), Vector3(0, -0.12, 0), 1.3],
		[8, limb.call(0.1, 0.46), Vector3(0, -0.2, 0), 0.6],
		[9, limb.call(0.08, 0.44), Vector3(0, -0.2, 0), 0.5],
		[10, limb.call(0.1, 0.46), Vector3(0, -0.2, 0), 0.6],
		[11, limb.call(0.08, 0.44), Vector3(0, -0.2, 0), 0.5],
		[12, box.call(Vector3(0.12, 0.12, 0.12)), Vector3.ZERO, 1.4],
		[13, box.call(Vector3(0.1, 0.1, 0.9)), Vector3(0, 0, 0.35), 2.0],
		[14, box.call(Vector3(0.14, 0.1, 0.26)), Vector3(0, 0, 0.06), 0.3],
		[15, box.call(Vector3(0.14, 0.1, 0.26)), Vector3(0, 0, 0.06), 0.3]]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var idx := PackedInt32Array()
	for part: Array in parts:
		var bone: int = part[0]
		var mesh: PrimitiveMesh = part[1]
		var centre: Vector3 = global_rest(bone) + part[2]
		var arr := mesh.get_mesh_arrays()
		var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var pi: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var base := v.size()
		var other := maxi(PARENT[bone], 0)
		for i in pv.size():
			v.append(pv[i] + centre)
			n.append(pn[i])
			uv2.append(Vector2(part[3], 0))
			c0.append_array([bone, other, 0, 0])
			c1.append_array([0.85, 0.15, 0, 0])
			bones.append_array([bone, other, 0, 0])
			weights.append_array([0.85, 0.15, 0, 0])
		for i in pi:
			idx.append(base + i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_CUSTOM0] = c0
	out[Mesh.ARRAY_CUSTOM1] = c1
	out[Mesh.ARRAY_INDEX] = idx
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, fmt)
	# Second mesh with real skinning data, for the node-per-enemy comparison.
	out[Mesh.ARRAY_CUSTOM0] = null
	out[Mesh.ARRAY_CUSTOM1] = null
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	var skinned := ArrayMesh.new()
	skinned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	am.set_meta("skinned", skinned)
	am.set_meta("verts", v.size())
	am.set_meta("tris", idx.size() / 3)
	return am


static func bake_texture() -> ImageTexture:
	var rows := 0
	for c: Array in CLIPS:
		rows += c[1]
	var data := PackedFloat32Array()
	for clip in CLIPS.size():
		var frames: int = CLIPS[clip][1]
		for f in frames:
			var rot := pose(clip, float(f) / (frames if CLIPS[clip][2] else frames - 1))
			var g: Array[Transform3D] = []
			for b in 16:
				var local := Transform3D(Basis.from_euler(rot[b]), offsets[b])
				g.append(local if PARENT[b] < 0 else g[PARENT[b]] * local)
			for b in 16:
				var m := g[b] * Transform3D(Basis.IDENTITY, -global_rest(b))
				data.append_array([m.basis.x.x, m.basis.y.x, m.basis.z.x, m.origin.x,
						m.basis.x.y, m.basis.y.y, m.basis.z.y, m.origin.y,
						m.basis.x.z, m.basis.y.z, m.basis.z.z, m.origin.z])
	var img := Image.create_from_data(16 * 3, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())
	return ImageTexture.create_from_image(img)


static func build_skeleton() -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Skeleton"
	for b in 16:
		sk.add_bone("b%d" % b)
	for b in 16:
		if PARENT[b] >= 0:
			sk.set_bone_parent(b, PARENT[b])
		sk.set_bone_rest(b, Transform3D(Basis.IDENTITY, offsets[b]))
	sk.reset_bone_poses()
	return sk


static func build_library() -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for clip in CLIPS.size():
		var frames: int = CLIPS[clip][1]
		var a := Animation.new()
		a.length = frames / FPS
		a.loop_mode = Animation.LOOP_LINEAR if CLIPS[clip][2] else Animation.LOOP_NONE
		for b in 16:
			var tr := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(tr, NodePath("Skeleton:b%d" % b))
			for f in range(0, frames, 3):
				a.rotation_track_insert_key(tr, f / FPS, Quaternion.from_euler(pose(clip, float(f) / frames)[b]))
		lib.add_animation(CLIPS[clip][0], a)
	return lib
