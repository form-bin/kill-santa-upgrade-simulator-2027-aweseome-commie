extends Node2D

@onready var shader: ColorRect = $CanvasLayer/Shader

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_start_pressed() -> void:
	#print("start pressed | shader=", shader, " | mat=", shader.material if shader else null)
	#var mat := shader.material as ShaderMaterial
	#mat.set_shader_parameter("warp_strength", 9.0)
	#mat.set_shader_parameter("hue_speed", 9.0)

	await get_tree().create_timer(0.7).timeout
	get_tree().change_scene_to_file("res://scenes/Testmain.tscn")

func _on_start_2_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menus/Options.tscn")


func _on_start_3_pressed() -> void:
	get_tree().quit()
