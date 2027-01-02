extends SceneTree
## How every monster dies, eight moments each. Needs a window: godot --path . --script res://tools/preview_deaths.gd -- <picture.png> name ...
## "light" or "burn" before the names: killed by the mage (Arsenal.ENDS).
## With the word "thrown" before the names: how it is thrown off its feet and gets up again (Horde.hurl). A name given twice or
## three times shows another of its kind, and they do not fly alike.

func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 1100)
	var arena := Arena.new(0)
	root.add_child(arena)
	for w: WorldEnvironment in arena.find_children("*", "WorldEnvironment", true, false):
		w.environment.fog_enabled = false
	RenderingServer.global_shader_parameter_set("horde_alpha", 1.0)
	RenderingServer.global_shader_parameter_set("horde_time", 100.0)
	var thrown := args.has("thrown")
	var names := Array(args.slice(1)).filter(func(a: String) -> bool: return not a in ["thrown", "light", "burn"])
	var end := 0.125 if args.has("light") else 0.25 if args.has("burn") else 0.0
	var seen := {}
	for y in names.size():
		var id: String = names[y]
		seen[id] = seen.get(id, -1) + 1
		var t: int = CharacterRig.TYPE_OF[id]
		var map := maxi(CharacterRig.KINGS.find(id), 0)
		var mm := Multi.make(root.get_child(root.get_child_count() - 1), CharacterRig.monster_mesh(t, map), 8, true, true, "horde", true)
		var mat: ShaderMaterial = mm.get_meta("material")
		mat.set_shader_parameter("bone_tex", CharacterRig.bake_monster_clips(t, map))
		mat.set_shader_parameter("hop", RunView.HOP[t])
		mat.set_shader_parameter("tumble", 1.0 if t != EnemyTypes.BRUTE and t != EnemyTypes.ELITE else 0.0)
		mm.visible_instance_count = 8
		var s := minf(EnemyTypes.SCALE[t], 1.5)
		for k in 8:
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, 0.5) * s, Vector3((k - 3.5) * 3.0, 0, (y - (names.size() - 1) * 0.5) * 3.6)))
			mm.set_instance_color(k, Color(0, 0, 0, 0))
			mm.set_instance_custom_data(k, Color(54 + end, 20, 100.0 - k * 0.13, -10.0))
			if thrown:
				var own := 0.94 + 0.06 * float(seen[id])
				mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, 1.2) * Basis.from_scale(Vector3(s, s * own, s)), Vector3((k - 3.5) * 3.0, 0, (y - (names.size() - 1) * 0.5) * 3.6)))
				mm.set_instance_custom_data(k, Color(74 + (end + 0.5 if end > 0.0 else 0.0), 57, 100.0 - [0.03, 0.2, 0.4, 0.6, 0.8, 1.06, 1.55, 1.72][k], -10.0))
	var cam := Camera3D.new()
	cam.fov = 22.0
	root.add_child(cam)
	cam.position = Vector3(0, 38, 42)
	cam.look_at(Vector3(0, 0.3, 0.5))
	cam.make_current()
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0])
	quit()
