class_name WeaponManager
extends Node3D

signal weapon_fired(ammo_used: int)

var weapons: Array[Node3D] = []
var current_index := 0

func _ready() -> void:
	for child in get_children():
		if child is Node3D:
			weapons.append(child)
			if child.has_signal("fired"):
				child.fired.connect(weapon_fired.emit)
	if not weapons.is_empty():
		equip(0)

func _unhandled_input(event: InputEvent) -> void:
	if weapons.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var idx: int = event.keycode - KEY_1
		if idx >= 0 and idx < weapons.size():
			equip(idx)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			equip((current_index - 1 + weapons.size()) % weapons.size())
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			equip((current_index + 1) % weapons.size())

func equip(index: int) -> void:
	current_index = index
	for i in range(weapons.size()):
		var w := weapons[i]
		if i == index:
			if w.has_method("equip"):
				w.equip()
			else:
				w.visible = true
		else:
			if w.has_method("unequip"):
				w.unequip()
			else:
				w.visible = false

func try_fire() -> bool:
	if weapons.is_empty():
		return false
	var w := weapons[current_index]
	return w.try_fire() if w.has_method("try_fire") else false
