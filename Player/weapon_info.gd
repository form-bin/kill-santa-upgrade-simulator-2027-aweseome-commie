extends CanvasLayer

@export var ready_icon: AnimatedSprite2D

var _was_ready := false

func _ready() -> void:
	var c := get_tree().get_first_node_in_group("climbing_controller")
	c.grapple_charge_changed.connect(_on_change)
	_was_ready = c.can_throw_grapple
	ready_icon.visible = _was_ready

func _on_change(_k: int, _r: int, can_throw: bool) -> void:
	ready_icon.visible = can_throw
	if can_throw and not _was_ready:
		$Control/bing.play()
	_was_ready = can_throw
