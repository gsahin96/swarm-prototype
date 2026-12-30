extends SceneTree
## Turns Mixamo FBX files (downloaded on the X Bot, T-pose) into assets/motion.res for our own rig.
## Packs in use: Pro Sword and Shield Pack, Pro Longbow Pack.
## godot --headless --path . --script res://tools/bake_mixamo.gd -- <fbx folder> <fbx folder> ...
## With "list" after one folder it only prints every clip in it. The FBX files themselves stay out of the project:
## Mixamo allows its motion in a game, not passing on the raw files.

## Our bone -> Mixamo bone. Our "x < 0" side is the character's right.
const MAP: Array[String] = ["Hips", "Spine", "Spine2", "Head", "RightArm", "RightForeArm", "LeftArm", "LeftForeArm",
		"RightUpLeg", "RightLeg", "LeftUpLeg", "LeftLeg", "RightHand", "LeftHand", "RightFoot", "LeftFoot"]
const RIGHT_ARM: Array[int] = [4, 5, 12]
const LEFT_ARM: Array[int] = [6, 7, 13]
const HIP_SCALE := 0.9 / 1.0427
## our name -> [file, loops, first second, last second (0 = end)]
const WANTED := {
	&"idle": ["sword and shield idle", true, 0.0, 0.0],
	&"run": ["sword and shield run", true, 0.0, 0.0],
	&"run_back": ["sword and shield run (2)", true, 0.0, 0.0],
	&"run_left": ["sword and shield strafe (3)", true, 0.0, 0.0],
	&"run_right": ["sword and shield strafe (4)", true, 0.0, 0.0],
	&"walk": ["sword and shield walk", true, 0.0, 0.0],
	&"bow_idle": ["standing idle 01", true, 0.0, 0.0],
	&"bow_run": ["standing run forward", true, 0.0, 0.0],
	&"bow_run_back": ["standing run back", true, 0.0, 0.0],
	&"bow_run_left": ["standing run left", true, 0.0, 0.0],
	&"bow_run_right": ["standing run right", true, 0.0, 0.0],
	&"dodge": ["standing dodge forward", false, 0.0, 0.0],
	&"dodge_back": ["standing dodge backward", false, 0.0, 0.0],
	&"dodge_left": ["standing dodge left", false, 0.0, 0.0],
	&"dodge_right": ["standing dodge right", false, 0.0, 0.0],
	&"slash_a": ["sword and shield slash", false, 0.0, 0.0],
	&"slash_b": ["sword and shield attack (2)", false, 0.0, 0.0],
	&"cast": ["sword and shield casting (2)", false, 0.0, 0.0],
	&"cast_long": ["sword and shield casting", false, 0.0, 0.0],
	&"power_up": ["sword and shield power up", false, 0.0, 0.0],
	&"block": ["sword and shield block idle", true, 0.0, 0.0],
	&"death": ["sword and shield death", false, 0.0, 0.0]}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0]
	if args.size() > 1 and args[1] == "list":
		for f in DirAccess.get_files_at(dir):
			if f.get_extension().to_lower() == "fbx" and f != "X Bot.fbx":
				var clip := bake(dir.path_join(f), 0.0, 0.0, false)
				print("%-42s %.2f s  travels %s" % [f.get_basename(), (clip["frames"] - 1) / 30.0, clip["travel"]])
		quit()
		return
	var out := MotionClips.new()
	for id: StringName in WANTED:
		var w: Array = WANTED[id]
		for folder in args:
			var path := folder.path_join(w[0] + ".fbx")
			if FileAccess.file_exists(path):
				out.clips[id] = bake(path, w[2], w[3], w[1])
		if not out.clips.has(id):
			push_error("no file for %s" % id)
	print("saved ", out.clips.size(), " clips: ", error_string(ResourceSaver.save(out, "res://assets/motion.res", ResourceSaver.FLAG_COMPRESS)))
	quit()


static func bake(path: String, from: float, to: float, looped: bool) -> Dictionary:
	var doc := FBXDocument.new()
	var st := FBXState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("cannot read " + path)
		return {}
	var scene := doc.generate_scene(st, 30.0)
	var sk: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var anim: Animation = ap.get_animation("mixamo_com")
	var bones: Array[int] = []
	for b in MAP:
		bones.append(sk.find_bone("mixamorig_" + b))
	var tracks := {}
	for t in anim.get_track_count():
		var bone := sk.find_bone(anim.track_get_path(t).get_concatenated_subnames())
		tracks["%d/%d" % [bone, anim.track_get_type(t)]] = t
	if to <= 0.0:
		to = anim.length
	var frames := int(round((to - from) * 30.0)) + 1
	var rot := PackedFloat32Array()
	var hip := PackedVector3Array()
	var globals: Array[Transform3D] = []
	globals.resize(sk.get_bone_count())
	var start := Vector3.ZERO
	var finish := Vector3.ZERO
	for f in frames:
		var time := minf(from + f / 30.0, anim.length)
		for b in sk.get_bone_count():
			var local := sk.get_bone_rest(b)
			if tracks.has("%d/%d" % [b, Animation.TYPE_ROTATION_3D]):
				local.basis = Basis(anim.rotation_track_interpolate(tracks["%d/%d" % [b, Animation.TYPE_ROTATION_3D]], time))
			if tracks.has("%d/%d" % [b, Animation.TYPE_POSITION_3D]):
				local.origin = anim.position_track_interpolate(tracks["%d/%d" % [b, Animation.TYPE_POSITION_3D]], time)
			var parent := sk.get_bone_parent(b)
			globals[b] = local if parent < 0 else globals[parent] * local
		for i in 16:
			var rest := sk.get_bone_global_rest(bones[i]).basis.get_rotation_quaternion()
			var q := globals[bones[i]].basis.get_rotation_quaternion() * rest.inverse()
			# Our arms hang down at rest, Mixamo's point sideways.
			if i in RIGHT_ARM:
				q *= Quaternion(Vector3.BACK, -PI / 2.0)
			elif i in LEFT_ARM:
				q *= Quaternion(Vector3.BACK, PI / 2.0)
			q = q.normalized()
			rot.append_array([q.x, q.y, q.z, q.w])
		var moved := globals[bones[0]].origin - sk.get_bone_global_rest(bones[0]).origin
		if f == 0:
			start = moved
		finish = moved
		hip.append(moved * HIP_SCALE)
	var travel := finish - start
	for f in frames:
		# Running on the spot: the game moves the character. Others keep their steps, starting at zero.
		hip[f] = Vector3(0, hip[f].y, 0) if looped else hip[f] - Vector3(start.x, 0, start.z) * HIP_SCALE
	scene.free()
	return {"frames": frames, "fps": 30.0, "rot": rot, "hip": hip, "travel": travel,
			"speed": Vector2(travel.x, travel.z).length() * HIP_SCALE / maxf(to - from, 0.01)}
