class_name NodeEnemy
extends CharacterBody3D
## The textbook approach, for comparison: one physics body, skeleton and AnimationPlayer per enemy.

var target: Node3D
var speed := 3.2


func _physics_process(_delta: float) -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length_squared() > 2.0:
		velocity = to.normalized() * speed
		look_at(global_position - to, Vector3.UP)
	else:
		velocity = Vector3.ZERO
	move_and_slide()
