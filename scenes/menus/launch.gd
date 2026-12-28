extends Control

func _ready() -> void:
	var rect := $CanvasLayer2/ColorRect2
	rect.color = Color.WHITE
	rect.self_modulate.a = 1.0

	await get_tree().create_timer(0.9, true, false, true).timeout
	$AudioStreamPlayer.play()

	var t := create_tween().set_ignore_time_scale()
	t.tween_property(rect, "self_modulate:a", 0.0, 1.8)
	await t.finished

	await get_tree().create_timer(1.3, true, false, true).timeout
	$IKilledSanta.play()
	await get_tree().create_timer(4.0, true, false, true).timeout

	Transition1.change_scene_wipe("res://scenes/menus/main_menu.tscn")
