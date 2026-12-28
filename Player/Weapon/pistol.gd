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

# Crosshair
@export var crosshair: Control
@export var crosshair_fallback_distance := 100.0
@export var crosshair_smooth_speed := 25.0
var _camera: Camera3D

var _cooldown := 0.0
var _firing := false

func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	if sprite and not sprite.animation_finished.is_connected(_on_sprite_animation_finished):
		sprite.animation_finished.connect(_on_sprite_animation_finished)

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)

	_update_crosshair(delta)

func _update_crosshair(delta: float) -> void:
	if _camera == null or not _camera.current or not _camera.is_inside_tree():
		_camera = get_viewport().get_camera_3d()

	if _camera == null or crosshair == null or not is_visible_in_tree():
		if crosshair:
			crosshair.visible = false
		return

	var world_point := get_aim_world_point(crosshair_fallback_distance)
	if _camera.is_position_behind(world_point):
		crosshair.visible = false
		return

	crosshair.visible = true
	var screen_pos := _camera.unproject_position(world_point)

	if crosshair_smooth_speed > 0.0:
		crosshair.global_position = crosshair.global_position.lerp(
			screen_pos,
			1.0 - exp(-crosshair_smooth_speed * delta)
		)
	else:
		crosshair.global_position = screen_pos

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
		$OutOfAmmo.play()
		return false


	_firing = true
	_cooldown = fire_rate
	ammo -= ammo_cost

	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("fire"):
		sprite.play("fire")
	if has_node("AudioStreamPlayer"):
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
			while hit and not hit.has_method("take_damage") and not hit.has_method("die"):
				hit = hit.get_parent()
			if hit and hit.has_method("take_damage"):
				hit.take_damage(damage)
			elif hit and hit.has_method("die"):
				hit.die()
				print("die")
	muzzle_ray.rotation = base_rot

func _on_sprite_animation_finished() -> void:
	if sprite and sprite.animation == "fire":
		_firing = false
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")

func get_aim_world_point(fallback_distance := 100.0) -> Vector3:
	if muzzle_ray == null:
		return global_position - global_transform.basis.z * fallback_distance

	muzzle_ray.force_raycast_update()
	if muzzle_ray.is_colliding():
		return muzzle_ray.get_collision_point()

	return muzzle_ray.to_global(muzzle_ray.target_position)
