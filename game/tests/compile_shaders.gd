extends SceneTree

func _initialize() -> void:
	var dir := "res://view/shaders/"
	var n := 0
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == "gdshader":
			print("compiling ", file)
			(load(dir + file) as Shader).get_shader_uniform_list()
			n += 1
	print("Compiled %d shaders" % n)
	quit()
