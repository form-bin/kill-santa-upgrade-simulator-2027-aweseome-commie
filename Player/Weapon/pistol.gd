extends Node3D

signal fired(ammo_used: int)

@export var damage := 25
@export var pellets := 1
@export var spread := 0.00
@export var fire_rate := 0.45
@export var ammo := 20
@export var ammo_cost := 1
#@export var muzzle_ray: RayCast3D
@onready var muzzle_ray: RayCast3D = $RayCast3D
@export var sprite: AnimatedSprite2D

var _cooldown := 0.0
var _firing := false

func _ready() -> void:
	if sprite and not sprite.animation_finished.is_connected(_on_sprite_animation_finished):
		sprite.animation_finished.connect(_on_sprite_animation_finished)

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)

func equip() -> void:
	visible = true
	_firing = false
	if sprite:
		sprite.visible = true
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("equip"):
			sprite.play("equip")
		elif sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")

func unequip() -> void:
	visible = false
	_firing = false
	if sprite:
		sprite.visible = false

func try_fire() -> bool:
	if _cooldown > 0.0 or _firing or ammo < ammo_cost:
		return false

	_firing = true
	_cooldown = fire_rate
	ammo -= ammo_cost

	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("fire"):
		sprite.play("fire")
		$AudioStreamPlayer.play()

	_apply_hitscan_3d()
	fired.emit(ammo_cost)
	return true

func _apply_hitscan_3d() -> void:
	if muzzle_ray == null:
		return

	var base_rot := muzzle_ray.rotation
	for _i in range(pellets):
		muzzle_ray.rotation = base_rot + Vector3(
			randf_range(-spread, spread),
			randf_range(-spread, spread),
			0.0
		)
		muzzle_ray.force_raycast_update()
		if muzzle_ray.is_colliding():
			
			print("collide?")
			var hit := muzzle_ray.get_collider()
			if hit.has_method("take_damage"):
				hit.take_damage(damage)
			elif hit.has_method("die"):
				hit.die()
				print("die")
				#show_hit(muzzle_ray.get_collision_point())
	muzzle_ray.rotation = base_rot

func _on_sprite_animation_finished() -> void:
	if sprite and sprite.animation == "fire":
		_firing = false
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")
