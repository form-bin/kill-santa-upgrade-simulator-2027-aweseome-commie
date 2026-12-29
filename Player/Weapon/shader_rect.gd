
extends ColorRect

@export var max_intensity := 0.9
@onready var _mat := material as ShaderMaterial

func _ready() -> void:
	visible = false
	_set_amount(0.0)

func set_flash(amount: float) -> void: # 0.0 to 1.0
	visible = amount > 0.001
	_set_amount(max_intensity * amount)

func _set_amount(value: float) -> void:
	if _mat:
		_mat.set_shader_parameter("intensity", value)
