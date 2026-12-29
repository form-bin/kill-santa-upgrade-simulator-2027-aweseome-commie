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

#muzzle flash
@export var muzzle_light: OmniLight3D
@export var muzzle_flash_energy := 12.0
@export var muzzle_flash_duration := 0.06

@export var muzzle_light2d: PointLight2D
@export var muzzle_flash_2d_energy := 4.0

var flash_timer := 0.0

#shader thing
@export var tear_rect: ColorRect
@export var tear_strength := 0.9

# Crosshair
@export var crosshair: Control
@export var crosshair_fallback_distance := 100.0
@export var crosshair_smooth_speed := 25.0
var _camera: Camera3D

var _cooldown := 0.0
var _firing := false

#crosshair color
@export var crosshair_normal_color := Color.WHITE
@export var crosshair_enemy_color := Color(1.0, 0.2, 0.2, 1.0)


func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	if sprite and not sprite.animation_finished.is_connected(_on_sprite_animation_finished):
		sprite.animation_finished.connect(_on_sprite_animation_finished)
	_apply_flash(0.0)

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)

	_update_crosshair(delta)

	#muzzle flash
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
		_apply_flash(flash_timer / maxf(muzzle_flash_duration, 0.001))


#func for color
func _find_damageable_target(collider: Object) -> Object:
	var hit := collider
	while hit and not hit.has_method("take_damage") and not hit.has_method("die"):
		hit = hit.get_parent()
	if hit and (hit.has_method("take_damage") or hit.has_method("die")):
		return hit
	return null


#func for shader
func _apply_flash(t: float) -> void:
	var active := t > 0.001
	# snap decay curve
	var snap_t := t * t

	if muzzle_light:
		muzzle_light.visible = active
		muzzle_light.light_energy = muzzle_flash_energy * t
	if muzzle_light2d:
		muzzle_light2d.visible = active
		muzzle_light2d.energy = muzzle_flash_2d_energy * t
	if tear_rect and tear_rect.material is ShaderMaterial:
		var mat := tear_rect.material as ShaderMaterial
		tear_rect.visible = active
		mat.set_shader_parameter("intensity", tear_strength * snap_t)
		if active and crosshair:
			var vp_size := get_viewport().get_visible_rect().size
			if vp_size.x > 0.0 and vp_size.y > 0.0:
				var uv_center := (crosshair.global_position / vp_size).clamp(Vector2.ZERO, Vector2.ONE)
				mat.set_shader_parameter("center", uv_center)
				mat.set_shader_parameter("aspect_ratio", vp_size.x / vp_size.y)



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

	#crosshair color (runs regardless of smoothing)
	var on_enemy := false
	if muzzle_ray and muzzle_ray.is_colliding():
		on_enemy = _find_damageable_target(muzzle_ray.get_collider()) != null

	crosshair.modulate = crosshair_enemy_color if on_enemy else crosshair_normal_color

func equip() -> void:
	visible = true
	_firing = false
	_set_sprite_visible(true)
	_play_anim(["equip", "idle"])

func unequip() -> void:
	visible = false
	_firing = false
	_set_sprite_visible(false)

func try_fire() -> bool:
	if _cooldown > 0.0 or _firing or ammo < ammo_cost:
		#$OutOfAmmo.play()
		return false

	_firing = true
	_cooldown = fire_rate
	ammo -= ammo_cost

	_trigger_muzzle_flash()

	_play_anim(["fire"])
	if has_node("AudioStreamPlayer"):
		$AudioStreamPlayer.play()
		

	_apply_hitscan_3d()
	fired.emit(ammo_cost)
	return true
	


#muzzle flash
func _trigger_muzzle_flash() -> void:
	if muzzle_light == null and muzzle_light2d == null and tear_rect == null:
		return
	flash_timer = muzzle_flash_duration
	_apply_flash(1.0)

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
			var hit := _find_damageable_target(muzzle_ray.get_collider())
			if hit and hit.has_method("take_damage"):
				hit.take_damage(damage)
			elif hit and hit.has_method("die"):
				hit.die()
				print("die")
	muzzle_ray.rotation = base_rot

func _on_sprite_animation_finished() -> void:
	if sprite and sprite.animation == "fire":
		_firing = false
		_play_anim(["idle"])

func get_aim_world_point(fallback_distance := 100.0) -> Vector3:
	if muzzle_ray == null:
		return global_position - global_transform.basis.z * fallback_distance

	muzzle_ray.force_raycast_update()
	if muzzle_ray.is_colliding():
		return muzzle_ray.get_collision_point()

	return muzzle_ray.to_global(muzzle_ray.target_position)

func _set_sprite_visible(v: bool) -> void:
	if sprite:
		sprite.visible = v

func _play_anim(names: Array[String]) -> void:
	if not sprite or not sprite.sprite_frames:
		return
	for anim_name in names:
		if sprite.sprite_frames.has_animation(anim_name):
			sprite.play(anim_name)
			return
