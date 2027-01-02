extends Node

signal ammo_changed(current_ammo: int, max_ammo: int)

@export var ammo := 20
@export var max_ammo := 60 # 0 or negative = uncapped

func can_spend(cost: int) -> bool:
	return ammo >= maxi(1, cost)

func spend(cost: int) -> bool:
	var c := maxi(1, cost)
	if ammo < c:
		return false
	ammo -= c
	ammo_changed.emit(ammo, max_ammo)
	return true

func add(amount: int) -> int:
	if amount <= 0:
		return 0
	var added := amount
	if max_ammo > 0:
		added = mini(amount, maxi(0, max_ammo - ammo))
		if added <= 0:
			return 0
	ammo += added
	ammo_changed.emit(ammo, max_ammo)
	return added
