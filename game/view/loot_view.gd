class_name LootView
extends Node3D
## Gold, potions, magnets, flames, chests, crates and the four fountains.

var kinds: Array[MultiMesh] = []
var waters: Array[MeshInstance3D] = []
var glows: Array[OmniLight3D] = []
var chest_light: Array[MeshInstance3D] = []


func _ready() -> void:
	var paint := Models.painted()
	var shiny := Models.painted(0.35)
	for made: Array in [[Models.coin(), shiny], [Models.purse(), paint], [CharacterRig.model("potion"), shiny], [Models.magnet(), shiny],
			[Models.dragon_flame(), Models.painted(0.35)], [Models.chest(), shiny], [Models.crate(), paint], [Models.soul(), Models.painted(0.35)], [Models.keg(), shiny], [Models.flower(), Models.painted(0.25)]]:
		kinds.append(Models.crowd(self, made[0], Loot.CAP + 40, made[1]))
	var stone := Models.fountain()
	var water := CylinderMesh.new()
	water.top_radius = 1.7
	water.bottom_radius = 1.7
	water.height = 0.06
	for at in Loot.FOUNTAINS:
		Models.place(self, stone, paint, Vector3(at.x, 0, at.y))
		var blue := StandardMaterial3D.new()
		blue.albedo_color = Color(0.1, 0.5, 0.35)
		blue.emission_enabled = true
		blue.roughness = 0.1
		waters.append(Models.place(self, water, blue, Vector3(at.x, 0.5, at.y), false))
		var l := OmniLight3D.new()
		l.light_color = Color(0.3, 1.0, 0.6)
		l.omni_range = 7.0
		l.position = Vector3(at.x, 2.4, at.y)
		add_child(l)
		glows.append(l)
	var column := CylinderMesh.new()
	column.top_radius = 0.7
	column.bottom_radius = 0.7
	column.height = 9.0
	column.cap_top = false
	column.cap_bottom = false
	var light := Models.shader("pillar")
	for i in 6:
		var m := Models.place(self, column, light, Vector3.ZERO, false)
		m.set_instance_shader_parameter("tint", Color(1.0, 0.8, 0.3))
		m.set_instance_shader_parameter("strength", 0.45)
		m.visible = false
		chest_light.append(m)


func after_tick(sim: RunSim, effects: Effects, gear: GearView) -> void:
	var now := sim.horde.now
	for t in sim.taken:
		var at: Vector2 = t["at"]
		match int(t["kind"]):
			Loot.COIN, Loot.PURSE:
				effects.number(at.x, at.y, float(t["amount"]), now, 3.0)
			Loot.POTION:
				effects.number(at.x, at.y, float(t["amount"]), now, 2.0)
				effects.flash(at.x, at.y, 1.6, 0.4, 2.0, 0.15, now)
			Loot.FLOWER:
				effects.number(at.x, at.y, float(t["amount"]), now, 2.0)
				effects.flash(at.x, at.y, 1.8, 0.45, 10.0, 0.12, now)
			Loot.MAGNET:
				effects.flash(at.x, at.y, 9.0, 0.5, 4.0, 0.12, now)
			Loot.CHEST:
				gear.pillar(at, 1.6, Color(1.0, 0.8, 0.3), 1.4)
			Loot.SOUL:
				gear.pillar(at, 2.2, Color(0.6, 0.45, 1.0), 1.4)
				effects.flash(at.x, at.y, 7.0, 0.6, 6.0, 0.12, now)
			Loot.CRATE:
				effects.flash(at.x, at.y, 1.4, 0.25, 3.0, 0.3, now)


func render(sim: RunSim, fraction: float, time: float) -> void:
	var counts := PackedInt32Array()
	counts.resize(kinds.size())
	var chests := 0
	for d in sim.loot.items:
		var kind: int = d["kind"]
		var at := (d["was"] as Vector2).lerp(d["at"], fraction)
		var i := counts[kind]
		if i >= kinds[kind].instance_count:
			continue
		var turn := Basis.IDENTITY
		var high := 0.0
		if kind == Loot.CRATE:
			turn = Basis(Vector3.UP, at.x * 3.0)
		elif kind == Loot.CHEST or kind == Loot.SOUL or kind == Loot.POWDER:
			if chests < chest_light.size():
				chest_light[chests].position = Vector3(at.x, 4.5, at.y)
				chest_light[chests].set_instance_shader_parameter("tint", [Color(1.0, 0.8, 0.3), Color.WHITE, Color(0.6, 0.45, 1.0), Color(1.0, 0.4, 0.15)][kind - Loot.CHEST])
				chests += 1
		else:
			turn = Basis(Vector3.UP, time * 2.4 + at.x)
			high = 0.12 + 0.1 * sin(time * 3.0 + at.y)
		if kind >= Loot.POTION and kind <= Loot.FIRE:
			turn = turn.scaled(Vector3.ONE * 1.35)
		kinds[kind].set_instance_transform(i, Transform3D(turn, Vector3(at.x, high, at.y)))
		counts[kind] = i + 1
	for k in kinds.size():
		kinds[k].visible_instance_count = counts[k]
	for k in chest_light.size():
		chest_light[k].visible = k < chests
	for i in waters.size():
		var full := time >= sim.loot.fountains[i]
		var share := 1.0 if full else 1.0 - (sim.loot.fountains[i] - time) / Loot.FOUNTAIN_REST
		waters[i].position.y = lerpf(0.2, 0.5, clampf(share, 0.0, 1.0))
		(waters[i].material_override as StandardMaterial3D).emission = Color(0.1, 0.9, 0.45) * (1.0 + 0.3 * sin(time * 3.0)) if full else Color(0.0, 0.05, 0.05)
		glows[i].light_energy = 2.2 if full else 0.0
