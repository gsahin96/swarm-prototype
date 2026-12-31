class_name BearView
extends Node3D
## The druid's other shape. Four legs, a heavy body, and a paw that comes down with every blow.

var legs: Array[MeshInstance3D] = []
var trunk: MeshInstance3D
var head: MeshInstance3D
var walked := 0.0
var born := 0.0


func _ready() -> void:
	var fur := Models.painted()
	var parts := Models.bear()
	trunk = Models.place(self, parts["trunk"], fur, Vector3(0, 1.05, 0))
	head = Models.place(trunk, parts["head"], fur, Vector3(0, 0.22, 0.95))
	for x: float in [-0.36, 0.36]:
		for z: float in [0.62, -0.62]:
			legs.append(Models.place(trunk, parts["leg"], fur, Vector3(x, -0.15, z)))
	visible = false


## `shot` = seconds since the last blow, `metres` = moved since the last picture.
func render(p: PlayerState, shot: float, shots: int, metres: float, dt: float) -> void:
	var on := p.bear_left > 0.0 and p.alive
	born = move_toward(born, 1.0 if on else 0.0, dt * 5.0)
	visible = born > 0.0
	if not visible:
		return
	scale = Vector3.ONE * (1.24 if p.evolved(&"bear") else 1.08) * (0.3 + 0.7 * born)
	walked += metres * 2.6
	for i in 4:
		legs[i].rotation.x = sin(walked + PI * float((i % 2 + i / 2) % 2)) * minf(metres * 9.0, 0.6) if metres > 0.001 else legs[i].rotation.x * 0.8
	# Up on the hind legs, and down with one paw.
	var blow := clampf(1.0 - shot / 0.32, 0.0, 1.0)
	trunk.rotation.x = -0.35 * blow
	trunk.position.y = 1.05 + 0.25 * blow + absf(sin(walked * 0.5)) * 0.04
	legs[0 if shots % 2 == 0 else 2].rotation.x = -1.9 * blow
	head.rotation.x = 0.35 * blow
	head.rotation.y = 0.12 * sin(walked * 0.5)
