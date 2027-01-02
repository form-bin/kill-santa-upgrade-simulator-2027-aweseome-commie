extends Node3D

signal fired(ammo_used: int)
signal ammo_changed(current_ammo: int, shots_remaining: float)

@export_category("Combat")
@export var damage := 25
@export var pellets := 12 
@export var spread := 0.12 
@export var fire_rate := 0.65
@export var ammo := 20
@export_range(1, 999, 1) var ammo_cost := 10
@export var allow_partial_shot := false
@export var scale_effects_with_ammo := false
@export var pierce_enemies := 3

@export_category("Movement & Recoil")
@export var player_body: Node3D
@export var recoil_force := 22.0
@export var recoil_upward_boost := 4.5
@export var air_recoil_multiplier := 0.6
@export var air_upward_boost_multiplier := 0.2
@export var recoil_uses_camera_direction := true

@export_category("Screen Blast")
@export var flash_rect: ColorRect
@export var flash_peak := 0.85
@export var flash_decay := 14.0

var _flash := 0.0
var _hitstop_timer := 0.0

@export_category("Crosshair")
@export var crosshair: Control
@export var crosshair_sprite: AnimatedSprite2D # animations "1".."15" (or "0" if empty), or "0"..chunk_size (default "0".."10")
@export var crosshair_plus_label: Label # unused when sprite addition is active, kept for scene compatibility
@export var crosshair_chunk_size := 0 # 0 = match ammo_cost (10 per shot)
@export var crosshair_chunk_spacing := 44.0
@export var crosshair_fallback_distance := 100.0
@export var crosshair_smooth_speed := 25.0
@export var crosshair_normal_color := Color.WHITE
@export var crosshair_enemy_color := Color(1.0, 0.2, 0.2, 1.0)

var _last_ammo_shown := -1
var _last_chunk_size_shown := -1
var _ammo_parts_root: Node2D

@export_category("Visuals & Sprite")
@export var sprite: AnimatedSprite2D
@onready var muzzle_ray: RayCast3D = $RayCast3D

@export_category("MASSIVE EXPLOSION EFFECTS")

@export var muzzle_explosion_vfx: PackedScene

@export var impact_explosion_vfx: PackedScene

@export var muzzle_flash_light: OmniLight3D
@export var flash_intensity := 12.0
@export var flash_duration := 0.15

@export_subgroup("Camera Impact")
@export var camera_shake_strength := 0.8
@export var camera_shake_duration := 0.35
@export var camera_kick_angle := Vector3(0.12, 0.05, 0.0) # camera up kick
## hitstop
@export var hitstop_duration := 0.05

var _camera: Camera3D
var _cooldown := 0.0
var _firing := false
var _flash_timer := 0.0
var _shake_timer := 0.0
var _current_shake := 0.0
var _original_sprite_pos := Vector2.ZERO
var _base_fov := 75.0
var _fov_kick := 0.0
var _shot_power_scale := 1.0

func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	if _camera:
		_base_fov = _camera.fov
	if player_body == null:
		player_body = _find_body()
	if crosshair and crosshair_sprite == null:
		crosshair_sprite = crosshair.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if crosshair and crosshair_plus_label:
		crosshair_plus_label.visible = false
	if crosshair:
		_ammo_parts_root = Node2D.new()
		_ammo_parts_root.name = "AmmoParts"
		crosshair.add_child(_ammo_parts_root)
	if sprite:
		_original_sprite_pos = sprite.position
		if not sprite.animation_finished.is_connected(_on_anim_finished):
			sprite.animation_finished.connect(_on_anim_finished)
	if muzzle_flash_light:
		muzzle_flash_light.visible = false
	if has_node("/root/AmmoPool"):
		var pool := get_node("/root/AmmoPool")
		ammo = pool.ammo
		if pool.has_signal("ammo_changed") and not pool.ammo_changed.is_connected(_on_shared_ammo_changed):
			pool.ammo_changed.connect(_on_shared_ammo_changed)
	_sync_crosshair_ammo()

func _on_shared_ammo_changed(current_ammo: int, _max_ammo: int) -> void:
	ammo = maxi(0, current_ammo)
	_last_ammo_shown = -1
	_sync_crosshair_ammo()
	ammo_changed.emit(ammo, get_shots_remaining())

func get_ammo_cost() -> int:
	return maxi(1, ammo_cost)

func get_shots_remaining() -> float:
	return float(maxi(0, ammo)) / float(get_ammo_cost())

func get_full_shots_remaining() -> int:
	return maxi(0, ammo) / get_ammo_cost()

func can_fire() -> bool:
	if _cooldown > 0.0 or _firing:
		return false
	if allow_partial_shot:
		return ammo > 0
	return ammo >= get_ammo_cost()

func set_ammo(new_ammo: int) -> void:
	ammo = maxi(0, new_ammo)
	if has_node("/root/AmmoPool"):
		var pool := get_node("/root/AmmoPool")
		pool.ammo = ammo
		pool.ammo_changed.emit(ammo, pool.max_ammo)
	_last_ammo_shown = -1
	_sync_crosshair_ammo()
	ammo_changed.emit(ammo, get_shots_remaining())

func add_ammo(amount: int) -> void:
	if has_node("/root/AmmoPool"):
		get_node("/root/AmmoPool").add(amount)
	else:
		set_ammo(ammo + amount)

func _process(delta: float) -> void:
	if _hitstop_timer > 0.0:
		var real_delta := delta / maxf(Engine.time_scale, 0.001)
		_hitstop_timer = maxf(0.0, _hitstop_timer - real_delta)
		if _hitstop_timer == 0.0:
			Engine.time_scale = 1.0

	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)

	# handle muzzle flash light decay
	if _flash_timer > 0.0 and muzzle_flash_light:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			muzzle_flash_light.visible = false
		else:
			muzzle_flash_light.light_energy = (_flash_timer / flash_duration) * flash_intensity

	# flash overlaty
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * flash_decay)
		if flash_rect:
			var c := flash_rect.modulate
			c.a = _flash
			flash_rect.modulate = c
			if _flash <= 0.001:
				flash_rect.visible = false

	# handle camera shake decay
	if _shake_timer > 0.0:
		_shake_timer -= delta
		_apply_camera_shake(delta)

	#settle camera roll and FOV kick
	if _camera:
		if absf(_camera.rotation.z) > 0.0001:
			_camera.rotation.z = lerpf(_camera.rotation.z, 0.0, 1.0 - exp(-16.0 * delta))
		if _fov_kick > 0.01:
			_fov_kick = lerpf(_fov_kick, 0.0, 1.0 - exp(-18.0 * delta))
			_camera.fov = _base_fov + _fov_kick

	# sprite kick
	if sprite and sprite.position != _original_sprite_pos:
		sprite.position = sprite.position.lerp(_original_sprite_pos, delta * 15.0)
		sprite.rotation = lerpf(sprite.rotation, 0.0, delta * 15.0)

	_update_crosshair(delta)

func _get_crosshair_chunk_size() -> int:
	if crosshair_chunk_size > 0:
		return crosshair_chunk_size
	return get_ammo_cost()

func _sync_crosshair_ammo() -> void:
	var chunk_size := _get_crosshair_chunk_size()
	if ammo == _last_ammo_shown and chunk_size == _last_chunk_size_shown:
		return
	_last_ammo_shown = ammo
	_last_chunk_size_shown = chunk_size

	if _ammo_parts_root:
		for child in _ammo_parts_root.get_children():
			child.queue_free()

	if crosshair_sprite == null or crosshair_sprite.sprite_frames == null:
		return

	# Break ammo into chunk_size sprite chunks (default 10 per shot; e.g., 30 -> [15, 15], 20 -> [15, 5] if chunk_size=15)
	var chunks: Array[int] = []
	var remaining := maxi(0, ammo)
	if remaining == 0:
		chunks.append(0)
	else:
		while remaining > 0:
			var chunk := mini(chunk_size, remaining)
			chunks.append(chunk)
			remaining -= chunk

	# Primary sprite shows the first chunk
	crosshair_sprite.visible = true
	var first_anim := str(chunks[0])
	if crosshair_sprite.sprite_frames.has_animation(first_anim):
		crosshair_sprite.play(first_anim)

	if _ammo_parts_root == null or chunks.size() <= 1:
		return

	# Spawn "+" and additional AnimatedSprite2D chunks to the right of the primary sprite
	var cursor_x := crosshair_sprite.position.x + crosshair_chunk_spacing
	for i in range(1, chunks.size()):
		var plus := Label.new()
		plus.text = "+"
		plus.position = Vector2(cursor_x - crosshair_chunk_spacing * 0.42, crosshair_sprite.position.y - 10.0)
		_ammo_parts_root.add_child(plus)

		var extra := AnimatedSprite2D.new()
		extra.sprite_frames = crosshair_sprite.sprite_frames
		extra.scale = crosshair_sprite.scale
		extra.position = Vector2(cursor_x, crosshair_sprite.position.y)
		var anim_name := str(chunks[i])
		if extra.sprite_frames.has_animation(anim_name):
			extra.play(anim_name)
		_ammo_parts_root.add_child(extra)

		cursor_x += crosshair_chunk_spacing

func _trigger_white_flash() -> void:
	_flash = flash_peak
	if flash_rect:
		flash_rect.visible = true
		var c := flash_rect.modulate
		c.a = _flash
		flash_rect.modulate = c

func try_fire() -> bool:
	if not can_fire():
		return false

	var cost := get_ammo_cost()
	var spent := mini(ammo, cost) if allow_partial_shot else cost
	_shot_power_scale = (float(spent) / float(cost)) if scale_effects_with_ammo else 1.0

	_cooldown = fire_rate
	_firing = true
	if has_node("/root/AmmoPool"):
		var pool := get_node("/root/AmmoPool")
		if not pool.spend(spent):
			_firing = false
			return false
		ammo = pool.ammo
	else:
		ammo = maxi(0, ammo - spent)
	_sync_crosshair_ammo()
	ammo_changed.emit(ammo, get_shots_remaining())

	# kick 2d sprite
	if sprite:
		sprite.position = _original_sprite_pos + Vector2(randf_range(-15, -5), randf_range(-30, -15))
		sprite.rotation = randf_range(-0.15, -0.05)
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("fire"):
			sprite.play("fire")
	else:
		_firing = false

	$AudioStreamPlayer.play()
	$AudioStreamPlayer2.play()
	$AudioStreamPlayer3.play()
	$AudioStreamPlayer4.play()
	$AudioStreamPlayer5.play()

	# Trigger Explosion Visuals
	_trigger_white_flash()
	_fov_kick = 10.0 * _shot_power_scale
	_trigger_explosion_vfx()
	_shoot()
	_recoil()

	# hitstop
	if hitstop_duration > 0.0:
		Engine.time_scale = 0.05
		_hitstop_timer = hitstop_duration

	fired.emit(spent)
	return true

func _trigger_explosion_vfx() -> void:
	
	if muzzle_flash_light:
		muzzle_flash_light.visible = true
		muzzle_flash_light.light_energy = flash_intensity * _shot_power_scale
		_flash_timer = flash_duration

	
	if muzzle_explosion_vfx:
		var exp_inst = muzzle_explosion_vfx.instantiate()
		get_tree().current_scene.add_child(exp_inst)
		exp_inst.global_position = muzzle_ray.global_position if muzzle_ray else global_position
		if _camera:
			exp_inst.global_transform.basis = _camera.global_transform.basis

	
	_shake_timer = camera_shake_duration
	_current_shake = camera_shake_strength * _shot_power_scale

	if _camera:
		_camera.rotation.x += camera_kick_angle.x * _shot_power_scale
		_camera.rotation.y += randf_range(-camera_kick_angle.y, camera_kick_angle.y) * _shot_power_scale
		_camera.rotation.z += randf_range(-0.045, 0.045) * _shot_power_scale

func _apply_camera_shake(delta: float) -> void:
	if _camera == null or not _camera.current:
		return
	var factor := _shake_timer / camera_shake_duration
	var offset := Vector3(
		randf_range(-1.0, 1.0),
		randf_range(-1.0, 1.0),
		randf_range(-0.5, 0.5)
	) * _current_shake * factor
	_camera.h_offset = offset.x
	_camera.v_offset = offset.y

func _shoot() -> void:
	if muzzle_ray == null:
		return

	var space_state := get_world_3d().direct_space_state
	var origin := muzzle_ray.global_position
	var base_basis := muzzle_ray.global_transform.basis
	var max_dist := muzzle_ray.target_position.length()
	if is_zero_approx(max_dist):
		max_dist = crosshair_fallback_distance

	var pellet_count := maxi(1, int(round(float(pellets) * _shot_power_scale)))
	for _i in range(pellet_count):
		var spread_basis := base_basis.rotated(base_basis.x, randf_range(-spread, spread))
		spread_basis = spread_basis.rotated(spread_basis.y, randf_range(-spread, spread))
		var dir := (-spread_basis.z).normalized()

		_fire_piercing_pellet(space_state, origin, dir, max_dist)

func _fire_piercing_pellet(
	space_state: PhysicsDirectSpaceState3D,
	origin: Vector3,
	dir: Vector3,
	max_dist: float
) -> void:
	var excluded: Array[RID] = []
	var hit_targets: Array[Object] = []
	var enemies_pierced := 0
	var current_origin := origin
	var remaining_dist := max_dist
	var pellet_damage := int(round(float(damage) * _shot_power_scale))

	while remaining_dist > 0.01:
		var query := PhysicsRayQueryParameters3D.create(
			current_origin,
			current_origin + dir * remaining_dist,
			muzzle_ray.collision_mask,
			excluded
		)
		query.collide_with_bodies = muzzle_ray.collide_with_bodies
		query.collide_with_areas = muzzle_ray.collide_with_areas

		var result := space_state.intersect_ray(query)
		if result.is_empty():
			break

		var hit_pos: Vector3 = result.position
		var hit_norm: Vector3 = result.normal
		var collider: Object = result.collider
		var rid: RID = result.rid

		if impact_explosion_vfx and randf() < 0.75:
			var imp = impact_explosion_vfx.instantiate()
			get_tree().current_scene.add_child(imp)
			imp.global_position = hit_pos
			if hit_norm.length_squared() > 0.01:
				imp.look_at(hit_pos + hit_norm, Vector3.UP)

		if collider is RigidBody3D:
			(collider as RigidBody3D).apply_impulse(-hit_norm * 18.0 * _shot_power_scale, hit_pos - collider.global_position)

		var target := _find_target(collider)
		if target != null:
			if target not in hit_targets:
				hit_targets.append(target)
				if target.has_method("take_damage"):
					target.take_damage(pellet_damage)
				elif target.has_method("die"):
					target.die()
				enemies_pierced += 1

			if enemies_pierced >= pierce_enemies:
				break

			var traveled := current_origin.distance_to(hit_pos)
			remaining_dist -= maxf(traveled, 0.05)
			current_origin = hit_pos + dir * 0.05
			if rid.is_valid():
				excluded.append(rid)
		else:
			break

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
		back_dir.y = maxf(back_dir.y, 0.0)

	if back_dir.length_squared() < 0.0001:
		back_dir = Vector3(body.global_transform.basis.z.x, 0.0, body.global_transform.basis.z.z)
	back_dir = back_dir.normalized()

	var scaled_force := recoil_force * _shot_power_scale
	var scaled_up := recoil_upward_boost * _shot_power_scale
	var impulse: Vector3 = back_dir * (scaled_force * horiz_scale) + Vector3.UP * (scaled_up * vert_scale)

	if body.has_method("apply_knockback"):
		body.apply_knockback(impulse)
	elif body is RigidBody3D:
		(body as RigidBody3D).apply_central_impulse(impulse)
	elif body is CharacterBody3D:
		(body as CharacterBody3D).velocity += impulse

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
	if has_node("/root/AmmoPool"):
		ammo = get_node("/root/AmmoPool").ammo
	_last_ammo_shown = -1
	_last_chunk_size_shown = -1
	_sync_crosshair_ammo()
	if sprite:
		sprite.visible = true
		sprite.position = _original_sprite_pos
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")

func unequip() -> void:
	visible = false
	_firing = false
	if sprite:
		sprite.visible = false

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
