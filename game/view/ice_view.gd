class_name IceView
extends Node3D
## The mage's ultimate: frost over the ground, a burst of ice and a cold flash.

var frost := MeshInstance3D.new()
var burst := GPUParticles3D.new()
var light := OmniLight3D.new()
var blasts: Blasts


func _ready() -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	frost.mesh = flat
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/shaders/frost.gdshader")
	frost.material_override = mat
	add_child(frost)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 1.5
	pm.emission_ring_inner_radius = 0.5
	pm.emission_ring_height = 0.6
	pm.direction = Vector3.UP
	pm.spread = 35.0
	pm.radial_velocity_min = 12.0
	pm.radial_velocity_max = 26.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 4.0
	pm.gravity = Vector3(0, -7, 0)
	pm.damping_min = 14.0
	pm.damping_max = 20.0
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.angle_max = 360.0
	var chip := PrismMesh.new()
	chip.size = Vector3(0.22, 0.5, 0.22)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.7, 0.9, 1.0)
	cm.emission_enabled = true
	cm.emission = Color(0.3, 0.7, 1.0)
	cm.emission_energy_multiplier = 1.2
	chip.material = cm
	burst.process_material = pm
	burst.draw_pass_1 = chip
	burst.amount = 220
	burst.lifetime = 0.9
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.emitting = false
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.visibility_aabb = AABB(Vector3(-16, -1, -16), Vector3(32, 8, 32))
	add_child(burst)
	light.light_color = Color(0.45, 0.8, 1.0)
	light.light_energy = 0.0
	light.omni_range = 18.0
	add_child(light)


func after_tick(sim: RunSim) -> float:
	for n in sim.novas:
		var at: Vector2 = n["at"]
		var r: float = n["radius"]
		frost.transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(at.x, 0.05, at.y))
		frost.set_instance_shader_parameter("birth", sim.horde.now)
		frost.set_instance_shader_parameter("seconds", n["seconds"])
		burst.position = Vector3(at.x, 0.5, at.y)
		burst.restart()
		blasts.ring(at, 1.2, r * 0.85, Blasts.FROST, 20)
		blasts.ring(at, 0.6, r * 0.45, Blasts.FROST, 10)
		light.position = Vector3(at.x, 3.5, at.y)
		light.light_energy = 8.0
	return 0.0 if sim.novas.is_empty() else 0.8


func render(dt: float) -> void:
	light.light_energy = move_toward(light.light_energy, 0.0, dt * 12.0)
