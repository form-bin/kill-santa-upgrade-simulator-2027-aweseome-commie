extends Node3D

signal fired(ammo_used: int)

@export var damage := 25
@export var fire_rate := 0.45
@export var sprite: AnimatedSprite2D
@export var punch_area: Area3D

var _cd := 0.0
var _punching := false

func _ready() -> void:
	if sprite:
		sprite.animation_finished.connect(_on_anim_finished)

func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)

func equip() -> void:
	visible = true
	_punching = false
	if sprite:
		sprite.visible = true
		sprite.play("default")

func unequip() -> void:
	visible = false
	_punching = false
	if sprite:
		sprite.visible = false

func try_fire() -> bool:
	#print("FIST try_fire") 
	if _cd > 0.0 or _punching:
		return false

	_cd = fire_rate
	_punching = true

	if sprite:
		sprite.play("punch")
		# safety reset in case "punch" is looping or missing
		get_tree().create_timer(fire_rate).timeout.connect(_reset_punch, CONNECT_ONE_SHOT)

	$NormalPunch.play()
	$MegaPunch.play()
	#if has_node("AudioStreamPlayer"):
		#$MegaPunch.play()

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
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("default"):
		sprite.play("default")
