@tool
extends Node

const LAYER_11_MASK := 1 << 10

@export var map: FuncGodotMap
@export var overlay_material: Material

func _ready() -> void:
	if map and not map.build_complete.is_connected(apply_to_layer_11):
		map.build_complete.connect(apply_to_layer_11)
	apply_to_layer_11()

func apply_to_layer_11() -> void:
	if map == null or overlay_material == null:
		return
	for mesh in map.find_children("*", "MeshInstance3D", true, false):
		var parent := mesh.get_parent()
		if parent is CollisionObject3D and (parent.collision_layer & LAYER_11_MASK) != 0:
			(mesh as MeshInstance3D).material_overlay = overlay_material
