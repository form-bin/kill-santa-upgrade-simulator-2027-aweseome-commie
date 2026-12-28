extends Area3D

@export var damage := 900.0

func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		var health := body.get_node_or_null("PlayerHealth") as PlayerHealth
		if health != null:
			health.take_damage(damage)
