extends SceneTree
## Turns the files written by tools/models/build.py into assets/models/<name>.res.
## godot --headless --path . --script res://tools/bake_models.gd -- <folder> [name ...]
## Colours stay sRGB (the shaders sculpted and horde make them linear); their fourth channel says how much a vertex glows.
## A mesh remembers the proportions of its skeleton in the meta "offsets".

const GRUNTS := ["grunt", "runner", "brute", "bomber", "caster", "elite", "warlord", "king"]
const HEROES := ["mage", "archer", "warrior", "priest", "rogue", "barbarian", "necromancer", "shaman", "druid", "paladin", "monk", "bard",
		"bloodlord", "exile", "rocketeer", "warden", "chronist", "seer", "commander"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0]
	DirAccess.make_dir_recursive_absolute("res://assets/models")
	var done := 0
	for f in DirAccess.get_files_at(dir):
		var id := f.get_basename()
		if f.get_extension() != "swm" or (args.size() > 1 and not id in args):
			continue
		var mesh := read(dir.path_join(f), id)
		if mesh == null:
			push_error("cannot read " + f)
			continue
		var bad := ResourceSaver.save(mesh, "res://assets/models/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
		if bad != OK:
			push_error("%s: %s" % [id, error_string(bad)])
		done += 1
	print("baked ", done, " models")
	quit()


static func read(path: String, id: String) -> ArrayMesh:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "SWM1":
		return null
	var points := f.get_32()
	var corners := f.get_32()
	var offsets := f.get_buffer(CharacterRig.ALL_BONES * 12).to_vector3_array()
	var v := f.get_buffer(points * 12).to_vector3_array()
	var n := f.get_buffer(points * 12).to_vector3_array()
	var rgba := f.get_buffer(points * 4)
	var bones := f.get_buffer(points * 4)
	var weights := f.get_buffer(points * 16).to_float32_array()
	var idx := f.get_buffer(corners * 4).to_int32_array()
	for i in range(0, corners, 3):           # Godot's front faces run clockwise
		var a := idx[i + 1]
		idx[i + 1] = idx[i + 2]
		idx[i + 2] = a
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_INDEX] = idx
	var fmt := 0
	if id in GRUNTS or id.get_slice("_", 0) in GRUNTS:       # grunt, grunt_desert...
		# The horde shader does its own skinning: bones, weights and colour travel as custom data.
		var ids := PackedFloat32Array()
		ids.resize(points * 4)
		for i in points * 4:
			ids[i] = bones[i]
		out[Mesh.ARRAY_CUSTOM0] = ids
		out[Mesh.ARRAY_CUSTOM1] = weights
		out[Mesh.ARRAY_CUSTOM2] = rgba
		fmt = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
				| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
				| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	else:
		var col := PackedColorArray()
		for i in points:
			col.append(Color8(rgba[i * 4], rgba[i * 4 + 1], rgba[i * 4 + 2], rgba[i * 4 + 3]))
		out[Mesh.ARRAY_COLOR] = col
		if id in HEROES:
			var list := PackedInt32Array()
			for b in bones:
				list.append(b)
			out[Mesh.ARRAY_BONES] = list
			out[Mesh.ARRAY_WEIGHTS] = weights
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, fmt)
	am.set_meta("offsets", offsets)
	return am
