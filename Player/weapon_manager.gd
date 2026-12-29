class_name WeaponManager
extends Node3D

signal weapon_fired(ammo_used: int)
signal weapon_changed(weapon: Node3D)

var weapons: Array[Node3D] = []
var current_index := 0

func _ready() -> void:
	for c in get_children():
		if c is Node3D:
			weapons.append(c)
			if c.has_signal("fired"):
				c.fired.connect(weapon_fired.emit)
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
		var active := i == index
		w.visible = active
		if active and w.has_method("equip"):
			w.equip()
		elif not active and w.has_method("unequip"):
			w.unequip()
	weapon_changed.emit(weapons[current_index])

func current_weapon() -> Node3D:
	return weapons[current_index] if not weapons.is_empty() else null

func try_fire() -> bool:
	print("CLICK")
	if weapons.is_empty():
		return false
	var w := weapons[current_index]
	return w.try_fire() if w.has_method("try_fire") else false
