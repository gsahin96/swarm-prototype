class_name Models
extends RefCounted
## Weapons in flight, loot, helpers and buildings. Most are sculpted (tools/models/things.py), a few small ones
## are still put together here from simple shapes.

const WOOD := Color(0.42, 0.27, 0.15)
const STEEL := Color(0.75, 0.8, 0.88)
const GOLD := Color(1.0, 0.76, 0.25)


## Parts are [mesh, centre, colour, optional rotation]. Colours go into the vertices.
static func merge(parts: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for part: Array in parts:
		var arr := (part[0] as PrimitiveMesh).get_mesh_arrays()
		var turn: Basis = part[3] if part.size() > 3 else Basis.IDENTITY
		var base := v.size()
		var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in pv.size():
			v.append(turn * pv[i] + part[1])
			n.append((turn * pn[i]).normalized())
			col.append(Color(part[2] as Color, 0.0))         # as in sculpted models: sRGB, alpha = glow
		for i: int in arr[Mesh.ARRAY_INDEX]:
			idx.append(base + i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_COLOR] = col
	out[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return am


## The material of everything whose paint is in its vertices. `shine` lights the whole thing up a little,
## `sway` lets plants move in the wind, `wash` colours everything and `stain` is added on top.
static func painted(shine := 0.0, sway := 0.0, wash := Color.WHITE, stain := Color.BLACK) -> ShaderMaterial:
	var m := shader("sculpted")
	m.set_shader_parameter("shine", shine)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("wash", wash)
	m.set_shader_parameter("stain", stain)
	return m


static func axe() -> ArrayMesh:
	return CharacterRig.model("axe")


static func knife() -> ArrayMesh:
	var along := Basis(Vector3.RIGHT, PI / 2)
	return merge([[CharacterRig._cone(0.09, 0.0, 0.62), Vector3(0, 0, 0.26), STEEL.lightened(0.2), along],
			[CharacterRig._box(0.26, 0.06, 0.06), Vector3(0, 0, -0.06), GOLD],
			[CharacterRig._cone(0.04, 0.04, 0.24), Vector3(0, 0, -0.2), WOOD, along]])


static func hammer() -> ArrayMesh:
	return CharacterRig.model("hammer")


static func keg() -> ArrayMesh:
	return CharacterRig.model("keg")


static func flask(tint := Color(0.35, 0.85, 0.2)) -> ArrayMesh:
	return merge([[CharacterRig._ball(0.27), Vector3(0, 0.28, 0), tint], [CharacterRig._cone(0.11, 0.09, 0.22), Vector3(0, 0.6, 0), tint.lightened(0.4)],
			[CharacterRig._cone(0.1, 0.1, 0.1), Vector3(0, 0.74, 0), WOOD]])


## Wings spread along X, beak at +Z.
static func bird() -> ArrayMesh:
	return CharacterRig.model("bird")


static func coin() -> ArrayMesh:
	return CharacterRig.model("coin")


static func purse() -> ArrayMesh:
	return CharacterRig.model("purse")


static func magnet() -> ArrayMesh:
	var red := Color(0.9, 0.15, 0.12)
	return merge([[CharacterRig._box(0.6, 0.18, 0.18), Vector3(0, 0.3, 0), red], [CharacterRig._box(0.18, 0.4, 0.18), Vector3(0.24, 0.5, 0), red],
			[CharacterRig._box(0.18, 0.4, 0.18), Vector3(-0.24, 0.5, 0), red], [CharacterRig._box(0.19, 0.16, 0.19), Vector3(0.24, 0.76, 0), Color.WHITE],
			[CharacterRig._box(0.19, 0.16, 0.19), Vector3(-0.24, 0.76, 0), Color.WHITE]])


static func dragon_flame() -> ArrayMesh:
	return merge([[CharacterRig._ball(0.28), Vector3(0, 0.36, 0), Color(1.0, 0.35, 0.05)], [CharacterRig._cone(0.24, 0.0, 0.6), Vector3(0, 0.72, 0), Color(1.0, 0.6, 0.1)],
			[CharacterRig._cone(0.12, 0.0, 0.4), Vector3(0.18, 0.56, 0), Color(1.0, 0.8, 0.2), Basis(Vector3.BACK, -0.4)],
			[CharacterRig._cone(0.12, 0.0, 0.4), Vector3(-0.18, 0.56, 0), Color(1.0, 0.8, 0.2), Basis(Vector3.BACK, 0.4)]])


static func chest() -> ArrayMesh:
	return CharacterRig.model("chest")


static func crate() -> ArrayMesh:
	return CharacterRig.model("crate")


static func fountain() -> ArrayMesh:
	return CharacterRig.model("fountain")


static func banner() -> ArrayMesh:
	return CharacterRig.model("banner")


static func cloth(tint: Color) -> ArrayMesh:
	return merge([[CharacterRig._box(1.5, 1.7, 0.05), Vector3(0.8, 0, 0), tint], [CharacterRig._box(0.7, 0.7, 0.07), Vector3(0.8, 0.1, 0), GOLD, Basis(Vector3.BACK, PI / 4)],
			[CharacterRig._box(1.5, 0.12, 0.07), Vector3(0.8, 0.85, 0), GOLD]])


static func great_fountain() -> ArrayMesh:
	return CharacterRig.model("great_fountain")


static func trebuchet_base() -> ArrayMesh:
	return CharacterRig.model("trebuchet_base")


static func trebuchet_arm() -> ArrayMesh:
	return CharacterRig.model("trebuchet_arm")


static func rune_stone() -> ArrayMesh:
	return CharacterRig.model("rune_stone")


## The tower whose ring starts a boon, a task or a trial; the cloth on it says which.
static func tower(family: int) -> ArrayMesh:
	return CharacterRig.model("tower_%d" % family)


static func boulder() -> ArrayMesh:
	return CharacterRig.model("boulder")


static func sack() -> ArrayMesh:
	return CharacterRig.model("sack")


static func fairy(tint: Color) -> ArrayMesh:
	var parts := [[CharacterRig._ball(0.16), Vector3.ZERO, tint], [CharacterRig._cone(0.12, 0.02, 0.4), Vector3(0, -0.24, 0), tint.darkened(0.2)]]
	for side: float in [-1.0, 1.0]:
		parts.append([CharacterRig._box(0.42, 0.03, 0.26), Vector3(0.26 * side, 0.06, -0.06), Color(0.85, 1.0, 0.95), Basis(Vector3.BACK, 0.5 * side)])
		parts.append([CharacterRig._box(0.28, 0.03, 0.18), Vector3(0.2 * side, -0.1, -0.06), Color(0.85, 1.0, 0.95), Basis(Vector3.BACK, -0.4 * side)])
	return merge(parts)


static func golem() -> ArrayMesh:
	return CharacterRig.model("golem")


## The necromancer's soldier: ribs, a rusty blade, green fire in the eyes.
static func soldier() -> ArrayMesh:
	return CharacterRig.model("soldier")


## Three faces, one above the other, with wings.
static func totem() -> ArrayMesh:
	return CharacterRig.model("totem")


## A thorn, a metre and a half high, bent a little.
static func thorn() -> ArrayMesh:
	var bark := Color(0.42, 0.34, 0.16)
	return merge([[CharacterRig._cone(0.24, 0.15, 0.6), Vector3(0, 0.3, 0), bark], [CharacterRig._cone(0.15, 0.0, 0.95), Vector3(0.05, 1.02, 0), Color(0.62, 0.72, 0.22), Basis(Vector3.BACK, -0.12)],
			[CharacterRig._cone(0.07, 0.0, 0.36), Vector3(0.2, 0.5, 0), bark.lightened(0.2), Basis(Vector3.BACK, -1.1)], [CharacterRig._cone(0.07, 0.0, 0.3), Vector3(-0.17, 0.72, 0.05), bark.lightened(0.2), Basis(Vector3.BACK, 1.1)]])


## The druid's flower: pink petals around a heart that glows.
static func flower() -> ArrayMesh:
	var parts := [[CharacterRig._cone(0.04, 0.03, 0.34), Vector3(0, 0.17, 0), Color(0.3, 0.6, 0.2)], [CharacterRig._ball(0.13), Vector3(0, 0.42, 0), Color(1.0, 0.9, 0.35)]]
	for n in 6:
		var turn := Basis(Vector3.UP, n * TAU / 6.0)
		parts.append([CharacterRig._box(0.2, 0.05, 0.34), turn * Vector3(0, 0.42, 0.26), Color(1.0, 0.5, 0.72) if n % 2 == 0 else Color(1.0, 0.75, 0.85), turn * Basis(Vector3.RIGHT, -0.45)])
	for n in 3:
		var turn := Basis(Vector3.UP, n * TAU / 3.0 + 0.5)
		parts.append([CharacterRig._box(0.16, 0.03, 0.4), turn * Vector3(0, 0.05, 0.24), Color(0.35, 0.65, 0.22), turn])
	return merge(parts)


## A soul that hunts: a skull with a tail of fire behind it (the shader stretches what lies behind the middle).
static func skull() -> ArrayMesh:
	var pale := Color(0.75, 1.0, 0.82)
	return merge([[CharacterRig._ball(0.17), Vector3(0, 0.02, 0.02), pale], [CharacterRig._box(0.16, 0.1, 0.14), Vector3(0, -0.12, 0.09), pale], [CharacterRig._cone(0.15, 0.0, 0.34), Vector3(0, 0.02, -0.24), Color(0.3, 0.95, 0.6), Basis(Vector3.RIGHT, -PI / 2)],
			[CharacterRig._box(0.06, 0.06, 0.05), Vector3(0.07, 0.04, 0.16), Color(0.02, 0.1, 0.06)], [CharacterRig._box(0.06, 0.06, 0.05), Vector3(-0.07, 0.04, 0.16), Color(0.02, 0.1, 0.06)]])


static func bone_spear() -> ArrayMesh:
	var bone := Color(0.93, 0.9, 0.76)
	var along := Basis(Vector3.RIGHT, PI / 2)
	var parts := [[CharacterRig._cone(0.09, 0.07, 1.5), Vector3(0, 0, -0.1), bone, along], [CharacterRig._cone(0.2, 0.0, 0.8), Vector3(0, 0, 1.0), bone.lightened(0.2), along]]
	for n in 4:
		var turn := Basis(Vector3.BACK, n * TAU / 4.0)
		parts.append([CharacterRig._cone(0.06, 0.0, 0.42), turn * Vector3(0, 0.18, 0.55 - 0.3 * (n % 2)), bone.darkened(0.12), turn * Basis(Vector3.RIGHT, -0.7)])
	return merge(parts)


## Trunk, head and one leg, each around its own joint. Looks towards +Z.
static func bear() -> Dictionary:
	return {"trunk": CharacterRig.model("bear_trunk"), "head": CharacterRig.model("bear_head"), "leg": CharacterRig.model("bear_leg")}


## Horse and rider, galloping towards +Z.
static func rider() -> ArrayMesh:
	var coat := Color(0.75, 0.9, 1.0)
	var parts := [[CharacterRig._box(0.5, 0.6, 1.5), Vector3(0, 1.1, 0), coat], [CharacterRig._box(0.3, 0.8, 0.35), Vector3(0, 1.6, 0.75), coat, Basis(Vector3.RIGHT, 0.5)], [CharacterRig._box(0.26, 0.28, 0.6), Vector3(0, 1.95, 1.05), coat],
			[CharacterRig._box(0.45, 0.8, 0.35), Vector3(0, 1.8, -0.1), coat.darkened(0.25)], [CharacterRig._ball(0.2), Vector3(0, 2.4, -0.1), coat.darkened(0.1)], [CharacterRig._cone(0.04, 0.04, 2.6), Vector3(0.35, 1.8, 0.8), GOLD, Basis(Vector3.RIGHT, PI / 2)]]
	for x: float in [-0.18, 0.18]:
		parts.append([CharacterRig._box(0.13, 0.9, 0.15), Vector3(x, 0.45, 0.65), coat.darkened(0.1), Basis(Vector3.RIGHT, -0.5)])
		parts.append([CharacterRig._box(0.13, 0.9, 0.15), Vector3(x, 0.45, -0.6), coat.darkened(0.1), Basis(Vector3.RIGHT, 0.5)])
	return merge(parts)


static func boomerang() -> ArrayMesh:
	return merge([[CharacterRig._box(0.2, 0.07, 1.0), Vector3(0.3, 0, 0.1), STEEL.lightened(0.2), Basis(Vector3.UP, 0.75)], [CharacterRig._box(0.2, 0.07, 1.0), Vector3(-0.3, 0, 0.1), STEEL, Basis(Vector3.UP, -0.75)], [CharacterRig._cone(0.16, 0.16, 0.1), Vector3(0, 0, 0.42), GOLD]])


## A flat half moon lying on the ground, its back towards +Z.
static func crescent() -> ArrayMesh:
	var parts := []
	for n in 9:
		var a := (n - 4) * 0.3
		parts.append([CharacterRig._box(0.36, 0.05, 0.34 * (1.0 - absf(a) * 0.55)), Vector3(sin(a), 0, cos(a) - 0.8), Color(1.0, 0.95, 0.75), Basis(Vector3.UP, a)])
	return merge(parts)


static func soul() -> ArrayMesh:
	return merge([[CharacterRig._ball(0.42), Vector3(0, 0.7, 0), Color(0.5, 0.35, 1.0)], [CharacterRig._cone(0.5, 0.0, 0.5), Vector3(0, 1.2, 0), Color(0.7, 0.6, 1.0)], [CharacterRig._cone(0.0, 0.5, 0.5), Vector3(0, 0.25, 0), Color(0.7, 0.6, 1.0)]])


static func brazier() -> ArrayMesh:
	return CharacterRig.model("brazier")


## A flat arrowhead on the ground, pointing at +Z.
static func chevron() -> ArrayMesh:
	return merge([[CharacterRig._box(0.16, 0.03, 0.62), Vector3(0.18, 0, 0), Color.WHITE, Basis(Vector3.UP, -0.75)], [CharacterRig._box(0.16, 0.03, 0.62), Vector3(-0.18, 0, 0), Color.WHITE, Basis(Vector3.UP, 0.75)]])


static func place(node: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(m)
	return m


static func shader(called: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://view/shaders/%s.gdshader" % called)
	return m


static func flat(size := 2.0) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = Vector2(size, size)
	return p


## A MultiMesh whose transforms are written one by one, for a few dozen things.
static func crowd(parent: Node3D, mesh: Mesh, amount: int, material: Material, shadow := true, custom := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = amount
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 20, 120))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return mm
