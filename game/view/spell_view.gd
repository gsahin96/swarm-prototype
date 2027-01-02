class_name SpellView
extends Node3D
## What a mage's magic looks like before it flies: light that is drawn into the crystal while he gathers, the flash as he lets go,
## and what stays behind him while it flows.

var blasts: Blasts
var sides: Sides
var _lights: Array[MeshInstance3D] = []
var _shown := PackedFloat32Array()
var _shots := PackedInt32Array()


func after_tick(sim: RunSim, heroes: Array[HeroView]) -> void:
	_shots.resize(heroes.size())
	var fine := 1 if Progress.rich else 2                     # half as many where the computer is weak
	for i in heroes.size():
		var m := heroes[i].motion as MageMotion
		if m == null or sides.hides(i) or not sim.players[i].alive:
			continue
		var p := sim.players[i]
		var at := _crystal(heroes[i])
		if Vector2(at.x, at.z).distance_to(blasts.focus) > Blasts.SEEN:
			continue
		var mine := i == sides.eye
		if m.shots != _shots[i]:
			_shots[i] = m.shots
			var ahead := Vector3(sin(p.facing), 0.0, cos(p.facing))
			for n in (4 if mine else 2) / fine:            # let go: it sprays ahead, out of the crystal
				blasts.streak(at, (ahead * randf_range(5.0, 8.0) + Vector3(randf_range(-2.5, 2.5), randf_range(-0.5, 2.0), randf_range(-2.5, 2.5))), 0.045, 0.05, randf_range(0.14, 0.22), 0.0, Blasts.ARCANE)
		if m.charge > 0.12 and m.charge < 0.97 and (sim.step + i) % ((3 if m.charge > 0.62 else 5) * fine) == 0:
			var far := 0.55 + 0.75 * m.charge
			for n in (3 if m.charge > 0.62 and mine else 1):
				var out := Vector3(randf_range(-1, 1), randf_range(-0.7, 1), randf_range(-1, 1)).normalized()
				blasts.streak(at + out * far, -out * far * 4.6, 0.032, 0.05, 0.24, 0.0, Blasts.ARCANE)
		if m.aloft > 0.06 and (sim.step + i) % (7 * fine) == 0:            # what carries him
			var side := Vector2.from_angle(randf() * TAU) * randf_range(0.1, 0.34)
			blasts.streak(Vector3(p.pos.x + side.x, 0.1, p.pos.y + side.y), Vector3(0, randf_range(0.9, 1.7), 0), 0.026, 0.04, 0.4, 0.0, Blasts.ARCANE)


func _crystal(hero: HeroView) -> Vector3:
	return hero.skeleton.global_transform * (hero.motion as MageMotion).crystal()


func render(sim: RunSim, heroes: Array[HeroView], dt: float) -> void:
	while _lights.size() < heroes.size():
		var one := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2, 2)
		one.mesh = quad
		one.material_override = Models.shader("crystal")
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.visible = false
		add_child(one)
		_lights.append(one)
		_shown.append(0.0)
	for i in heroes.size():
		var m := heroes[i].motion as MageMotion
		var one := _lights[i]
		one.visible = m != null and sim.players[i].alive and not sides.hides(i)
		if not one.visible:
			continue
		# It fills slowly and is empty at once.
		_shown[i] = lerpf(_shown[i], m.charge, 1.0 - exp(-(16.0 if m.charge > _shown[i] else 26.0) * dt))
		one.position = _crystal(heroes[i])
		one.scale = Vector3.ONE * (0.3 + 0.62 * _shown[i])
		one.set_instance_shader_parameter("charge", _shown[i])
		one.set_instance_shader_parameter("friend", 0.0 if i == sides.eye else 1.0)
