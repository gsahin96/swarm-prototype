class_name HazardView
extends Node3D
## What a king fills his place with (Hazards): rings of fire, turning beams, pools, saws, and the edge that closes in.
## Each of them is simply drawn where the rules say it is; nothing is remembered from one frame to the next.

const HOOPS := 8
const BEAMS := 10
const POOLS := 28
const SAWS := 6
const KINDS := {&"lava": 0, &"ink": 1, &"blood": 2, &"spore": 3, &"ice": 4, &"whirl": 5, &"saw": 6, &"sand": 7, &"storm": 8}

var hoops: Array[MeshInstance3D] = []
var beams: Array[MeshInstance3D] = []
var pools: Array[MeshInstance3D] = []
var saws: Array[MeshInstance3D] = []
var closing: MeshInstance3D
var floor_: ShaderMaterial
var blasts: Blasts


func _ready() -> void:
	for k in HOOPS:
		hoops.append(_flat("hoop", 5))
	for k in BEAMS:
		beams.append(_flat("beam", 5))
	for k in POOLS:
		pools.append(_flat("hazard", 3))
	for k in SAWS:
		var saw := Models.place(self, CharacterRig.model("sawblade"), Models.painted(0.08))
		saw.visible = false
		saws.append(saw)
	floor_ = Models.shader("rite_floor")
	floor_.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
	floor_.set_shader_parameter("mode", 3)
	floor_.render_priority = 2
	closing = Models.place(self, Models.flat(64.0), floor_, Vector3(0, 0.055, 0), false)
	closing.visible = false


func _flat(shader: String, above: int) -> MeshInstance3D:
	var mat := Models.shader(shader)
	mat.set_shader_parameter("noise", load("res://assets/vfx/noise.png"))
	mat.render_priority = above
	var m := Models.place(self, Models.flat(), mat, Vector3.ZERO, false)
	m.visible = false
	return m


func after_tick(sim: RunSim) -> void:
	for h in sim.hoops:                         # sparks ride on the ring
		if sim.step % 2 == 0:
			for n in 3:
				var a := randf() * TAU
				var way := Vector2.from_angle(a)
				if not Hazards.through(h, (h["at"] as Vector2) + way * 5.0):
					var at: Vector2 = (h["at"] as Vector2) + way * float(h["r"])
					blasts.puff(Vector3(at.x, 0.2, at.y), Vector3(way.x * 3.0, 2.2, way.y * 3.0), 0.16, randf_range(0.3, 0.55), randf_range(0.35, 0.55), Blasts.FOE, 20.0)
	for b in sim.beams:
		if sim.time >= float(b["from"]) and sim.step % 3 == 0:
			var way := Vector2.from_angle(b["angle"])
			var at: Vector2 = (b["at"] as Vector2) + way * randf_range(3.0, float(b["length"]))
			blasts.puff(Vector3(at.x, 0.2, at.y), Vector3(randf_range(-1, 1), 2.6, randf_range(-1, 1)), 0.14, randf_range(0.3, 0.5), 0.45, Blasts.FOE, 20.0)


func render(sim: RunSim, fraction: float, time: float) -> void:
	for i in HOOPS:
		var on := i < sim.hoops.size()
		hoops[i].visible = on
		if on:
			var h := sim.hoops[i]
			var r := lerpf(h["was"], h["r"], fraction)
			var at: Vector2 = h["at"]
			hoops[i].transform = Transform3D(Basis.from_scale(Vector3(r + 1.0, 1, r + 1.0)), Vector3(at.x, 0.1 + 0.002 * i, at.y))
			hoops[i].set_instance_shader_parameter("radius", r)
			var gaps: Array = h["gaps"]
			hoops[i].set_instance_shader_parameter("gaps", Vector4(gaps[0], gaps[1], gaps[2], h["open"]) if gaps.size() > 2 else Vector4.ZERO)
	for i in BEAMS:
		var on := i < sim.beams.size()
		beams[i].visible = on
		if on:
			var b := sim.beams[i]
			var way := Vector2.from_angle(lerpf(b["was"], b["angle"], fraction))
			var long: float = b["length"]
			var half: float = float(b["half"]) + 0.15
			var mid: Vector2 = (b["at"] as Vector2) + way * long * 0.5
			beams[i].transform = Transform3D(Basis(Vector3(way.y, 0, -way.x) * half, Vector3.UP, Vector3(way.x, 0, way.y) * long * 0.5), Vector3(mid.x, 0.16 + 0.002 * i, mid.y))
			var live := time >= float(b["from"])
			beams[i].set_instance_shader_parameter("lit", 1.0 if live else 0.0)
			beams[i].set_instance_shader_parameter("progress", clampf((time - float(b["born"])) / maxf(float(b["from"]) - float(b["born"]), 0.01), 0.0, 1.0))
	var cut := 0
	for i in POOLS:
		var on := i < sim.pools.size()
		pools[i].visible = on
		if not on:
			continue
		var q := sim.pools[i]
		var at := (q["was"] as Vector2).lerp(q["at"], fraction)
		var wide: float = float(q["radius"]) * (2.6 if q["kind"] == &"whirl" else 1.0)
		pools[i].transform = Transform3D(Basis.from_scale(Vector3(wide, 1, wide)), Vector3(at.x, 0.06 + 0.001 * i, at.y))
		pools[i].set_instance_shader_parameter("kind", KINDS.get(q["kind"], 0))
		pools[i].set_instance_shader_parameter("progress", clampf((time - float(q["born"])) / maxf(float(q["from"]) - float(q["born"]), 0.01), 0.0, 1.0))
		pools[i].set_instance_shader_parameter("fade", clampf((float(q["until"]) - time) / 0.6, 0.0, 1.0))
		if q["kind"] == &"saw" and cut < SAWS:
			var up := clampf((time - float(q["born"])) / 0.8, 0.0, 1.0)
			saws[cut].visible = true
			saws[cut].transform = Transform3D(Basis(Vector3.UP, time * 13.0) * Basis.from_scale(Vector3.ONE * float(q["radius"]) / 1.72), Vector3(at.x, lerpf(-0.8, 0.0, up), at.y))
			cut += 1
	for i in range(cut, SAWS):
		saws[i].visible = false
	closing.visible = sim.closing < INF
	if closing.visible:
		floor_.set_shader_parameter("safe", [Vector4(0, 0, sim.closing, 1), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
