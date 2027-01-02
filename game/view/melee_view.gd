class_name MeleeView
extends Node3D
## The warrior's sword trails, and the ring of his challenge.

const TRAILS := 6
const SECONDS := 0.3

var trails: Array[Dictionary] = []      ## node, age, slot
var blasts: Blasts
var at := 0
var sides: Sides


func _ready() -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/shaders/slash.gdshader")
	mat.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
	for i in TRAILS:
		var m := MeshInstance3D.new()
		m.mesh = flat
		m.material_override = mat
		m.visible = false
		add_child(m)
		trails.append({"node": m, "age": 99.0, "slot": 0})


func after_tick(sim: RunSim, heroes: Array[HeroView]) -> void:
	for s in sim.swings:
		if sides.hides(s["slot"]):
			continue
		var t := trails[at]
		var m: MeshInstance3D = t["node"]
		var p := sim.players[s["slot"]]
		at = (at + 1) % TRAILS
		t["age"] = 0.0
		t["slot"] = s["slot"]
		var r: float = s["reach"]
		m.transform = Transform3D(Basis(Vector3.UP, p.facing) * Basis.from_scale(Vector3(r, 1, r)), Vector3.ZERO)
		m.set_instance_shader_parameter("friend", 0.0 if int(s["slot"]) == sides.eye else 1.0)
		m.set_instance_shader_parameter("arc", deg_to_rad(s["arc"]))
		m.set_instance_shader_parameter("side", 1.0 if heroes[s["slot"]].motion.shots % 2 == 0 else -1.0)
		var own: Color = {Hero.EXILE: Color(0.45, 1.0, 0.68), Hero.WARDEN: Color(0.4, 1.0, 0.92)}.get(p.hero, Color.BLACK)
		if own != Color.BLACK and s["raging"]:
			own = own.lerp(Color(0.75, 1.0, 0.3), 0.35)
		m.set_instance_shader_parameter("tint", own if own != Color.BLACK else Color(1.0, 0.94, 0.28) if s["raging"] else (Color(1.0, 0.76, 0.2) if s["evolved"] else Color(1.0, 0.9, 0.7)))
		m.visible = true


func render(heroes: Array[HeroView], dt: float) -> void:
	for t in trails:
		var m: MeshInstance3D = t["node"]
		if not m.visible:
			continue
		var whose := heroes[t["slot"]]
		var waits := whose.shown != null and whose.motion.shot < whose.motion.stuck(whose.shown)
		t["age"] = float(t["age"]) + dt * (HeroMotion.CREEP if waits else 1.0)         # with the blade
		m.position = heroes[t["slot"]].position + Vector3(0, 1.0, 0)
		m.set_instance_shader_parameter("progress", float(t["age"]) / SECONDS)
		m.visible = float(t["age"]) < SECONDS
