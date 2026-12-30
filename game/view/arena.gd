class_name Arena
extends Node3D
## Ground, light and the wall that marks the edge.


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.025, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.55, 0.8)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	ground.mesh = plane
	var gm := ShaderMaterial.new()
	gm.shader = load("res://view/shaders/ground.gdshader")
	ground.material_override = gm
	add_child(ground)
	_wall()


func _wall() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.2, 0.22, 0.28)
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Color(0.3, 0.7, 1.0)
	glow.emission_energy_multiplier = 2.0
	var post := BoxMesh.new()
	post.size = Vector3(1.4, 3.2, 1.4)
	post.material = stone
	var rail := BoxMesh.new()
	rail.size = Vector3(8.0, 1.0, 0.7)
	rail.material = stone
	var crystal := PrismMesh.new()
	crystal.size = Vector3(0.6, 0.9, 0.6)
	crystal.material = glow
	var edge := RunSim.ARENA + 1.6
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		for i in range(-6, 7):
			var along := i * edge / 6.0
			_put(post, turn * Vector3(along, 1.6, edge), turn)
			_put(crystal, turn * Vector3(along, 3.7, edge), turn)
			if i < 6:
				_put(rail, turn * Vector3(along + edge / 12.0, 0.5, edge), turn)


func _put(mesh: Mesh, at: Vector3, turn: Basis) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.transform = Transform3D(turn, at)
	add_child(m)
