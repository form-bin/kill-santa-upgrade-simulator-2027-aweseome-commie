extends Node

signal timer_duration_changed(new_duration: float)

var round_duration: float = 10000.0:
	set(value):
		round_duration = max(0.05, value)
		timer_duration_changed.emit(round_duration)
