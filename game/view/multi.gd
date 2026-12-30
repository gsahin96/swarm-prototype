class_name Multi
extends RefCounted
## Shared way of making a MultiMesh node whose buffer the simulation fills.


static func make(parent: Node3D, mesh: Mesh, amount: int, colors: bool, custom: bool, shader: String, shadow := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = amount
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 10, 120))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/shaders/%s.gdshader" % shader)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	mm.set_meta("material", mat)
	return mm
