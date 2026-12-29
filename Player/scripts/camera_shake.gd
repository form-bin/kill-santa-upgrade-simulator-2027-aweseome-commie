class_name CameraShake
extends Node

@export var camera: Camera3D
@export var shake_decay := 3.5
@export var max_offset := Vector3(1.8, 1.8, 1.8)
@export var max_roll_deg := 5.0

var _trauma := 0.0
var _last_offset := Vector3.ZERO
var _last_roll := 0.0

func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)

func _process(delta: float) -> void:
	if camera == null:
		return

	# Undo last frame's shake first so _headbob_effect() and mouse look stay clean
	camera.position -= _last_offset
	camera.rotation.z -= _last_roll
	_last_offset = Vector3.ZERO
	_last_roll = 0.0

	if _trauma <= 0.0:
		return

	_trauma = maxf(0.0, _trauma - shake_decay * delta)
	var intensity := _trauma * _trauma

	_last_offset = Vector3(
		randf_range(-1.0, 1.0) * max_offset.x * intensity,
		randf_range(-1.0, 1.0) * max_offset.y * intensity,
		randf_range(-1.0, 1.0) * max_offset.z * intensity
	)
	_last_roll = deg_to_rad(randf_range(-1.0, 1.0) * max_roll_deg * intensity)

	camera.position += _last_offset
	camera.rotation.z += _last_roll
