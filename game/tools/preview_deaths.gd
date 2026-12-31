extends SceneTree
## How every monster dies, eight moments each. Needs a window: godot --path . --script res://tools/preview_deaths.gd -- <picture.png> name ...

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
	var names := args.slice(1)
	for y in names.size():
		var id := names[y]
		var t: int = CharacterRig.TYPE_OF[id]
		var map := maxi(CharacterRig.KINGS.find(id), 0)
		var mm := Multi.make(root.get_child(root.get_child_count() - 1), CharacterRig.monster_mesh(t, map), 8, true, true, "horde", true)
		var mat: ShaderMaterial = mm.get_meta("material")
		mat.set_shader_parameter("bone_tex", CharacterRig.bake_monster_clips(t, map))
		mm.visible_instance_count = 8
		var s := minf(EnemyTypes.SCALE[t], 1.5)
		for k in 8:
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, 0.5) * s, Vector3((k - 3.5) * 3.0, 0, (y - (names.size() - 1) * 0.5) * 3.6)))
			mm.set_instance_color(k, Color(0, 0, 0, 0))
			mm.set_instance_custom_data(k, Color(54, 20, 100.0 - k * 0.13, -10.0))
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
