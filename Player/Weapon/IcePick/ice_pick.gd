extends Node3D

signal fired(ammo_used: int)

@export var climbing: Node

func equip() -> void:
	visible = true
	var c := _climbing()
	if c and c.has_method("set_active"):
		c.set_active(true)

func unequip() -> void:
	visible = false
	var c := _climbing()
	if c and c.has_method("set_active"):
		c.set_active(false)

func try_fire() -> bool:
	return false

func _climbing() -> Node:
	return climbing if climbing else (owner.get_node_or_null("Climbing") if owner else null)
