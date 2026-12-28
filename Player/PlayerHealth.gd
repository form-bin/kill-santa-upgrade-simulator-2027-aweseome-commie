class_name PlayerHealth
extends Node

#yeah freak yeah more stolen bits and pieces of code
#i dont know what im doing man
#thank you godot tutorials
signal damaged(amount: float)
signal died

@export var max_health := 100.0
@export var invulnerability_time := 0.25

var current_health: float
var _invuln_timer := 0.0

func _ready() -> void:
	current_health = max_health

func _process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(_invuln_timer - delta, 0.0)

func take_damage(amount: float) -> void:
	if amount <= 0.0 or current_health <= 0.0 or _invuln_timer > 0.0:
		return

	current_health = maxf(current_health - amount, 0.0)
	_invuln_timer = invulnerability_time
	damaged.emit(amount)

	if current_health <= 0.0:
		died.emit()
