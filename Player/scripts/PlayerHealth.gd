class_name PlayerHealth
extends Node

signal damaged(amount: float)
signal died

@export var max_health := 100.0
@export var invulnerability_time := 0.25

var current_health := 0.0
var _invuln_timer := 0.0

func _ready() -> void:
	current_health = max_health

func _process(delta: float) -> void:
	_invuln_timer = maxf(_invuln_timer - delta, 0.0)

func take_damage(amount: float) -> void:
	if amount <= 0.0 or current_health <= 0.0 or _invuln_timer > 0.0:
		return
	current_health = maxf(current_health - amount, 0.0)
	_invuln_timer = invulnerability_time
	damaged.emit(amount)
	if current_health <= 0.0:
		died.emit()

func heal(amount: float) -> void:
	if amount <= 0.0 or current_health <= 0.0:
		return
	current_health = minf(current_health + amount, max_health)

func reset() -> void:
	current_health = max_health
	_invuln_timer = 0.0
