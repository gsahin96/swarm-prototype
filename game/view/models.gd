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
	return CharacterRig.model("dagger")


static func hammer() -> ArrayMesh:
	return CharacterRig.model("hammer")


static func keg() -> ArrayMesh:
	return CharacterRig.model("keg")


static func flask() -> ArrayMesh:
	return CharacterRig.model("poison_flask")


## Wings spread along X, beak at +Z.
static func bird() -> ArrayMesh:
	return CharacterRig.model("bird")


static func coin() -> ArrayMesh:
	return CharacterRig.model("coin")


static func purse() -> ArrayMesh:
	return CharacterRig.model("purse")


static func magnet() -> ArrayMesh:
	return CharacterRig.model("lodestone")


static func dragon_flame() -> ArrayMesh:
	return CharacterRig.model("dragon_flame")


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


static func fairy() -> ArrayMesh:
	return CharacterRig.model("pixie")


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
	return CharacterRig.model("bramble")


## The druid's flower: pink petals around a heart that glows.
static func flower() -> ArrayMesh:
	return CharacterRig.model("blossom")


## A soul that hunts: a skull with a tail of fire behind it (the shader stretches what lies behind the middle).
static func skull() -> ArrayMesh:
	return CharacterRig.model("soul_skull")


static func bone_spear() -> ArrayMesh:
	return CharacterRig.model("bone_lance")


## Trunk, head and one leg, each around its own joint. Looks towards +Z.
static func bear() -> Dictionary:
	return {"trunk": CharacterRig.model("bear_trunk"), "head": CharacterRig.model("bear_head"), "leg": CharacterRig.model("bear_leg")}


## Horse and rider, galloping towards +Z.
static func rider() -> ArrayMesh:
	return CharacterRig.model("horseman")


static func boomerang() -> ArrayMesh:
	return CharacterRig.model("warblade")


## A flat half moon lying on the ground, its back towards +Z.
static func crescent() -> ArrayMesh:
	return CharacterRig.model("half_moon")


static func soul() -> ArrayMesh:
	return CharacterRig.model("soul_stone")


## A ball with a tail behind it (-Z), for whatever burns or glows on its way. The shader tears the tail to shreds.
static func comet() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var rows := 12
	var seg := 10
	for r in rows + 1:
		var t := float(r) / rows
		var z := 0.17 * cos(minf(t * 2.4, 1.0) * PI * 0.5) if t < 0.42 else -0.5 * (t - 0.42) / 0.58
		var wide := 0.17 * sin(minf(t * 2.4, 1.0) * PI * 0.5) if t < 0.42 else 0.17 * (1.0 - (t - 0.42) / 0.58)
		for k in seg:
			var a := k * TAU / seg
			v.append(Vector3(cos(a) * wide, sin(a) * wide, z))
			n.append(Vector3(cos(a), sin(a), clampf(z * 6.0, 0.0, 3.0) + 0.05).normalized())
	for r in rows:
		for k in seg:
			var a := r * seg + k
			var b := r * seg + (k + 1) % seg
			idx.append_array([a, a + seg, b, b, a + seg, b + seg])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return am


static func brazier() -> ArrayMesh:
	return CharacterRig.model("brazier")


## A flat arrowhead on the ground, pointing at +Z.
static func chevron(more := 0.0) -> ArrayMesh:
	return merge([[CharacterRig._box(0.16 + more, 0.03, 0.62 + more), Vector3(0.18, 0, 0), Color.WHITE, Basis(Vector3.UP, -0.75)], [CharacterRig._box(0.16 + more, 0.03, 0.62 + more), Vector3(-0.18, 0, 0), Color.WHITE, Basis(Vector3.UP, 0.75)]])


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


## Water of a fountain, see basin.gdshader.
static func basin(deep: Color, bright: Color) -> ShaderMaterial:
	var m := shader("basin")
	m.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("bright", bright)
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
