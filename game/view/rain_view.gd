class_name RainView
extends Node3D
## The archer's rain of arrows: a marked circle and arrows falling into it.

const POOL := 6
const ARROWS := 80

const GREEN := Color(0.24, 0.62, 0.2)
const GOLDEN := Color(1.0, 0.76, 0.16)       ## of the dragon's rain

var slots: Array[Dictionary] = []       ## id, circle, arrows
var sides: Sides


func _ready() -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	for i in POOL:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://view/shaders/warning.gdshader")
		var circle := MeshInstance3D.new()
		circle.mesh = flat
		circle.material_override = mat
		circle.visible = false
		add_child(circle)
		circle.set_instance_shader_parameter("tint", GREEN)
		circle.set_instance_shader_parameter("ours", 1.0)
		var arrows := Multi.make(self, CharacterRig.arrow_mesh(), ARROWS, false, true, "rain_arrow")
		slots.append({"id": 0, "circle": circle, "arrows": arrows})


func render(sim: RunSim, time: float) -> void:
	for s in slots:
		if s["id"] != 0 and not sim.rains.any(func(r: Dictionary) -> bool: return r["id"] == s["id"] and not sides.hides(r["by"])):
			s["id"] = 0
			(s["circle"] as MeshInstance3D).visible = false
			(s["arrows"] as MultiMesh).visible_instance_count = 0
	for r in sim.rains:
		if sides.hides(r["by"]):
			continue
		var slot := _slot_for(r)
		if slot.is_empty():
			continue
		var share := clampf((float(r["until"]) - time) / float(r["seconds"]), 0.0, 1.0)
		(slot["circle"] as MeshInstance3D).set_instance_shader_parameter("progress", share)


func _slot_for(r: Dictionary) -> Dictionary:
	for s in slots:
		if s["id"] == r["id"]:
			return s
	for s in slots:
		if s["id"] == 0:
			s["id"] = r["id"]
			_start(s, r["at"], r["radius"])
			(s["circle"] as MeshInstance3D).set_instance_shader_parameter("tint", GOLDEN if r["fire"] else GREEN)
			((s["arrows"] as MultiMesh).get_meta("material") as ShaderMaterial).set_shader_parameter("fire", 1.0 if r["fire"] else 0.0)
			return s
	return {}


func _start(s: Dictionary, at: Vector2, radius: float) -> void:
	var circle: MeshInstance3D = s["circle"]
	circle.transform = Transform3D(Basis.from_scale(Vector3(radius, 1, radius)), Vector3(at.x, 0.07, at.y))
	circle.visible = true
	var buf := PackedFloat32Array()
	buf.resize(ARROWS * 16)
	for i in ARROWS:
		var spot := at + Vector2.from_angle(randf() * TAU) * radius * sqrt(randf())
		var k := i * 16
		buf[k] = 1.0
		buf[k + 3] = spot.x
		buf[k + 5] = 1.0
		buf[k + 10] = 1.0
		buf[k + 11] = spot.y
		buf[k + 12] = randf()
		buf[k + 13] = 1.0
	var arrows: MultiMesh = s["arrows"]
	arrows.buffer = buf
	arrows.visible_instance_count = ARROWS
