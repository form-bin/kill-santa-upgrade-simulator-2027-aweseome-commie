extends Node3D

@export var INTENSITY: float = 12.0

func _ready() -> void:
	call_deferred("_explode")

func _explode() -> void:
	for piece in get_children():
		if piece is RigidBody3D:
			var rb := piece as RigidBody3D
			rb.freeze = false
			rb.sleeping = false
			if rb.gravity_scale < 0.0:
				rb.gravity_scale = absf(rb.gravity_scale)

			var offset := Vector3.ZERO
			if rb.get_child_count() > 0 and rb.get_child(0) is Node3D:
				offset = (rb.get_child(0) as Node3D).position * 0.1

			var dir := rb.global_position - global_position
			if dir.length_squared() < 0.0001:
				dir = Vector3.UP
			else:
				dir = dir.normalized()

			rb.apply_impulse(dir * INTENSITY, offset)

	await get_tree().create_timer(10.0).timeout
	if is_inside_tree():
			for piece in get_children():
				if piece is RigidBody3D:
					var rb := piece as RigidBody3D
					queue_free()
