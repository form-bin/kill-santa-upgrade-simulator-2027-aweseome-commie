extends Timer

func _ready() -> void:
	_apply_global_duration()
	GlobalTimer.timer_duration_changed.connect(_on_global_duration_changed)

func _apply_global_duration() -> void:
	wait_time = GlobalTimer.round_duration

func _on_global_duration_changed(_new_duration: float) -> void:
	_apply_global_duration()
	# If you want the active countdown to restart with the new duration:
	#if not is_stopped():
		#start()
	




func _on_timeout() -> void:
	get_tree().call_group("death", "_on_died")
