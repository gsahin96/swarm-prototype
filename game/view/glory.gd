class_name Glory
extends Node3D
## How far a hero has come, for everyone to see: the ring under his feet gains an ornament with each of weapon, E and R
## that evolves, and with all three of them wings of light open on his back.

const FEATHERS := 7

var ring := MeshInstance3D.new()
var wings := MeshInstance3D.new()
var tier := 0.0
var open := 0.0

static var _wing_mesh: ArrayMesh


## `body` turns with the hero and carries the wings; the ring stays flat on the ground.
func _init(body: Node3D) -> void:
	ring.mesh = Models.flat(2.8)
	ring.material_override = Models.shader("foot_ring")
	ring.position.y = 0.045
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	if _wing_mesh == null:
		_wing_mesh = _feathers()
	wings.mesh = _wing_mesh
	wings.material_override = Models.shader("wings")
	wings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wings.visible = false
	body.add_child(wings)


static func evolved(p: PlayerState) -> int:
	return int(p.evolved(Arsenal.HERO_WEAPON[p.hero])) + int(p.evolved(Arsenal.HERO_SKILL[p.hero])) + int(p.evolved(Arsenal.HERO_ULT[p.hero]))


func render(p: PlayerState, tint: Color, tone: Color, back: Vector3, lean: Quaternion, shown: bool, dt: float) -> void:
	var count := evolved(p)
	tier = move_toward(tier, count, dt * 1.6)
	open = move_toward(open, 1.0 if count == 3 and p.alive and shown else 0.0, dt * (1.1 if count == 3 else 3.0))
	ring.set_instance_shader_parameter("tint", tint)
	ring.set_instance_shader_parameter("tier", tier)
	wings.visible = open > 0.0
	if wings.visible:
		wings.transform = Transform3D(Basis(Quaternion.IDENTITY.slerp(lean, 0.6)), back)
		wings.set_instance_shader_parameter("tint", tone)
		wings.set_instance_shader_parameter("open", open)
		wings.set_instance_shader_parameter("rush", 1.0 if p.moving else 0.0)


## Two fans of long feathers. UV = along the feather, across it; COLOR.r = which side, COLOR.g = which feather.
static func _feathers() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for i in FEATHERS:
			var k := float(i) / (FEATHERS - 1)
			var a := lerpf(1.15, -0.75, k)
			var long: float = [1.02, 1.2, 1.16, 1.02, 0.84, 0.66, 0.5][i]
			var dir := Vector2(cos(a), sin(a))
			var across := Vector2(-dir.y, dir.x)
			var root := Vector2(0.07 + 0.05 * (1.0 - k), 0.1 - 0.16 * k)
			var was := [root, root]
			var was_t := 0.0
			for n in range(1, 7):
				var t := n / 6.0
				var wide := 0.105 * sin(PI * minf(t * 0.62 + 0.18, 1.0)) * (1.0 if n < 6 else 0.0)
				var mid := root + dir * long * t + Vector2(0, -0.22 * t * t * long)      # the tips hang
				var now := [mid + across * wide, mid - across * wide]
				for c: Array in [[was[0], was_t, 0.0], [now[0], t, 0.0], [now[1], t, 1.0], [was[0], was_t, 0.0], [now[1], t, 1.0], [was[1], was_t, 1.0]]:
					st.set_uv(Vector2(c[1], c[2]))
					st.set_color(Color(0.5 + side * 0.5, k, 0))
					st.set_normal(Vector3.BACK)
					st.add_vertex(Vector3((c[0] as Vector2).x * side, (c[0] as Vector2).y, -0.02 * i))
				was = now
				was_t = t
	return st.commit()
