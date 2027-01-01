extends Node3D

signal fired(ammo_used: int)

@export var damage := 25
@export var pellets := 1
@export var spread := 0.0
@export var fire_rate := 0.45
@export var ammo := 20
@export var ammo_cost := 1

@export var player_body: Node3D
@export var recoil_force := 12.0
@export var recoil_upward_boost := 2.0
@export var air_recoil_multiplier := 0.35
@export var air_upward_boost_multiplier := 0.0
@export var recoil_uses_camera_direction := true

# Crosshair (matches the pistol script's setup)
@export var crosshair: Control
@export var crosshair_fallback_distance := 100.0
@export var crosshair_smooth_speed := 25.0
@export var crosshair_normal_color := Color.WHITE
@export var crosshair_enemy_color := Color(1.0, 0.2, 0.2, 1.0)

@export var sprite: AnimatedSprite2D
@onready var muzzle_ray: RayCast3D = $RayCast3D

var _camera: Camera3D
var _cooldown := 0.0
var _firing := false

func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	if player_body == null:
		player_body = _find_body()
	if sprite and not sprite.animation_finished.is_connected(_on_anim_finished):
		sprite.animation_finished.connect(_on_anim_finished)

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

	var on_enemy := false
	if muzzle_ray and muzzle_ray.is_colliding():
		on_enemy = _find_target(muzzle_ray.get_collider()) != null

	crosshair.modulate = crosshair_enemy_color if on_enemy else crosshair_normal_color

func equip() -> void:
	visible = true
	_firing = false
	if sprite:
		sprite.visible = true
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")

func unequip() -> void:
	visible = false
	_firing = false
	if sprite:
		sprite.visible = false

func try_fire() -> bool:
	if _cooldown > 0.0 or _firing or ammo < ammo_cost:
		return false

	_cooldown = fire_rate
	_firing = true
	ammo -= ammo_cost

	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("fire"):
		sprite.play("fire")
	else:
		_firing = false

	var sfx := get_node_or_null("AudioStreamPlayer")
	if sfx and sfx is AudioStreamPlayer:
		(sfx as AudioStreamPlayer).play()

	_shoot()
	_recoil()
	fired.emit(ammo_cost)
	return true

func _shoot() -> void:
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
			var target := _find_target(muzzle_ray.get_collider())
			if target and target.has_method("take_damage"):
				target.take_damage(damage)
			elif target and target.has_method("die"):
				target.die()
	muzzle_ray.rotation = base_rot

# fling yo playa
func _recoil() -> void:
	var body := player_body if player_body else _find_body()
	if body == null or recoil_force == 0.0:
		return

	if _camera == null or not _camera.current:
		_camera = get_viewport().get_camera_3d()

	var is_grounded := true
	if body is CharacterBody3D:
		is_grounded = (body as CharacterBody3D).is_on_floor()

	var horiz_scale: float = 1.0 if is_grounded else air_recoil_multiplier
	var vert_scale: float = 1.0 if is_grounded else air_upward_boost_multiplier

	var source: Node3D = self
	if recoil_uses_camera_direction and _camera != null:
		source = _camera

	var back_dir: Vector3 = source.global_transform.basis.z

	if is_grounded:
		# Allow upward recoil when aiming down (+Y), but block downward self-push (-Y).
		back_dir.y = maxf(back_dir.y, 0.0)
	# In the air, keep full 3D back_dir.y so aiming up pushes down and aiming down pushes up.

	if back_dir.length_squared() < 0.0001:
		back_dir = Vector3(body.global_transform.basis.z.x, 0.0, body.global_transform.basis.z.z)
	back_dir = back_dir.normalized()

	var impulse: Vector3 = back_dir * (recoil_force * horiz_scale) + Vector3.UP * (recoil_upward_boost * vert_scale)

	if body.has_method("apply_knockback"):
		body.apply_knockback(impulse)
	elif body is RigidBody3D:
		(body as RigidBody3D).apply_central_impulse(impulse)
	elif body is CharacterBody3D:
		(body as CharacterBody3D).velocity += impulse

func get_aim_world_point(fallback_distance := 100.0) -> Vector3:
	if muzzle_ray == null:
		return global_position - global_transform.basis.z * fallback_distance

	muzzle_ray.force_raycast_update()
	if muzzle_ray.is_colliding():
		return muzzle_ray.get_collision_point()

	return muzzle_ray.to_global(muzzle_ray.target_position)

func _find_body() -> Node3D:
	var n := get_parent()
	while n:
		if n is CharacterBody3D or n is RigidBody3D:
			return n
		n = n.get_parent()
	return null

func _find_target(collider: Object) -> Object:
	var hit := collider
	while hit and not hit.has_method("take_damage") and not hit.has_method("die"):
		hit = hit.get_parent()
	return hit

func _on_anim_finished() -> void:
	if sprite and sprite.animation == "fire":
		_firing = false
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")
