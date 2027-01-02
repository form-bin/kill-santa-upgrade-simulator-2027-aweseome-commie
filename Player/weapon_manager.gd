class_name WeaponManager
extends Node3D

signal weapon_fired(ammo_used: int)
signal weapon_changed(weapon: Node3D)

var weapons: Array[Node3D] = []
var current_index := 0

#stamina
var player: CharacterBody3D
#stamina

func _ready() -> void:
	#stamina
	var n: Node = self
	while n and not (n is CharacterBody3D):
		n = n.get_parent()
	player = n as CharacterBody3D
	#stamina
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
			equip(current_index - 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			equip(current_index + 1)

func equip(index: int) -> void:
	if weapons.is_empty():
		return

	current_index = wrapi(index, 0, weapons.size())

	for i in range(weapons.size()):
		var w := weapons[i]
		if not is_instance_valid(w):
			continue

		var active := i == current_index
		w.visible = active

		if active and w.has_method("equip"):
			w.equip()
		elif not active and w.has_method("unequip"):
			w.unequip()

	weapon_changed.emit(weapons[current_index])

func current_weapon() -> Node3D:
	return weapons[current_index] if not weapons.is_empty() else null

func try_fire() -> bool:
	var w := current_weapon()
	if not is_instance_valid(w) or not w.has_method("try_fire"):
		return false

	#stamina
	# guns can fire now!!
	var is_fist := w.name.to_lower() == "fist" or w.has_method("is_overheated")
	if is_fist and player and player.has_method("is_exhausted") and bool(player.call("is_exhausted")):
		return false
	#stamina

	return w.try_fire()
