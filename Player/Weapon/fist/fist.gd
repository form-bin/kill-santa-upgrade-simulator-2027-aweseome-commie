extends Node3D

signal fired(ammo_used: int)

@export var damage := 25
@export var fire_rate := 0.45
@export var sprite: AnimatedSprite2D
@export var punch_area: Area3D

#stamina
@export var punch_energy_cost := 25.0
@export var overheat_texture: TextureRect
var _player: CharacterBody3D
#stamina

var _cd := 0.0
var _punching := false

func _is_exhausted() -> bool:
	return _player != null and _player.has_method("is_exhausted") and bool(_player.call("is_exhausted"))

func is_overheated() -> bool:
	return _is_exhausted()

func _sync_exhaust_visuals() -> void:
	var exhausted := _is_exhausted()
	if overheat_texture:
		overheat_texture.visible = exhausted
	if sprite and sprite.sprite_frames and not _punching:
		if exhausted and sprite.sprite_frames.has_animation("bloodied"):
			if sprite.animation != "bloodied":
				sprite.play("bloodied")
		elif not exhausted and sprite.animation == "bloodied" and sprite.sprite_frames.has_animation("default"):
			sprite.play("default")

func _ready() -> void:
	if sprite:
		sprite.animation_finished.connect(_on_anim_finished)
	#stamina
	var n: Node = self
	while n and not (n is CharacterBody3D):
		n = n.get_parent()
	_player = n as CharacterBody3D
	_sync_exhaust_visuals()
	#stamina

func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	#stamina
	_sync_exhaust_visuals()
	#stamina

func equip() -> void:
	visible = true
	_punching = false
	if sprite:
		sprite.visible = true
		sprite.play("bloodied" if _is_exhausted() else "default")
	_sync_exhaust_visuals()

func unequip() -> void:
	visible = false
	_punching = false
	if sprite:
		sprite.visible = false

func try_fire() -> bool:
	#stamina
	if _is_exhausted() or _cd > 0.0 or _punching:
		return false
	#stamina

	_cd = fire_rate
	_punching = true

	if sprite:
		sprite.play("punch")
		get_tree().create_timer(fire_rate).timeout.connect(_reset_punch, CONNECT_ONE_SHOT)

	$NormalPunch.play()
	$MegaPunch.play()

	if punch_area:
		var hit_ids := {}
		for body in punch_area.get_overlapping_bodies() + punch_area.get_overlapping_areas():
			var target := _find_target(body)
			if target and not hit_ids.has(target.get_instance_id()):
				hit_ids[target.get_instance_id()] = true
				if target.has_method("punch"):
					print("HIT TARGET:", target)
					print("OVERLAPS:", punch_area.get_overlapping_bodies(), punch_area.get_overlapping_areas())
					target.punch()
				elif target.has_method("take_damage"):
					target.take_damage(damage)
				elif target.has_method("die"):
					target.die()

	#stamina
	if _player and punch_energy_cost > 0.0 and _player.has_method("try_consume_energy"):
		_player.call("try_consume_energy", punch_energy_cost)
	#stamina

	fired.emit(0)
	return true

func _find_target(node: Object) -> Object:
	while node:
		if node.has_method("take_damage") or node.has_method("punch") or node.has_method("die"):
			return node
		node = node.get_parent() if node is Node else null
	return null

func _on_anim_finished() -> void:
	_reset_punch()

func _reset_punch() -> void:
	_punching = false
	if sprite and sprite.sprite_frames:
		if _is_exhausted() and sprite.sprite_frames.has_animation("bloodied"):
			sprite.play("bloodied")
		elif sprite.sprite_frames.has_animation("default"):
			sprite.play("default")
	_sync_exhaust_visuals()
