@tool
extends Node3D

@export var highlight_overlay: Material:
	set(value):
		highlight_overlay = value
		if is_inside_tree():
			_apply_overlay(highlight_overlay)

@export var apply_now := false:
	set(value):
		if value and is_inside_tree():
			_apply_overlay(highlight_overlay)
		apply_now = false

func set_highlight_enabled(enabled: bool) -> void:
	_apply_overlay(highlight_overlay if enabled else null)

func _apply_overlay(mat: Material) -> void:
	for child in find_children("*", "", true, false):
		if child is MeshInstance3D:
			child.material_overlay = mat
		elif child is CSGPrimitive3D:
			child.material = mat
