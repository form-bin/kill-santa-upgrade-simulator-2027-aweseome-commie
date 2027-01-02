extends Node3D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass





func _on_remove_map_thing_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		$starting/FuncGodotMap/entity_1_func_illusionary/entity_1_mesh_instance.visible = false


func _on_bring_back_map_thing_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		$starting/FuncGodotMap/entity_1_func_illusionary/entity_1_mesh_instance.visible = true
