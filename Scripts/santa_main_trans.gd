extends Sprite2D

@export var sway_deg := 3.0
@export var sway_speed := 10.0
@export var shake_px := 8.0

@onready var _base_pos := position
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	if sway_deg != 0.0:
		var w := sin(_t * sway_speed)
		rotation = deg_to_rad(sway_deg) * w
		position = _base_pos + Vector2(w * shake_px, 0.0)
