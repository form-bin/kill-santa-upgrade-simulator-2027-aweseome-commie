extends Node3D

signal fired(ammo_used: int)

@export var damage := 25
@export var pellets := 1
@export var spread := 0.0
@export var fire_rate := 0.45
@export var ammo := 20
@export var ammo_cost := 1
@onready var muzzle_ray: RayCast3D = $RayCast3D
@export var sprite: AnimatedSprite2D

# Muzzle lights & tear
@export var muzzle_light: OmniLight3D
@export var muzzle_flash_energy := 12.0
@export var muzzle_flash_duration := 0.06
@export var muzzle_light2d: PointLight2D
@export var muzzle_flash_2d_energy := 4.0
@export var tear_rect: ColorRect
@export var tear_strength := 0.9

# Solarize (#3)
@export var solar_rect: ColorRect
@export_range(0.0, 1.0, 0.01) var solar_strength := 0.75
@export var solar_hold_frames := 2
@export var solar_decay_duration := 0.09

# Pixel-crush
@export var crush_rect: ColorRect
@export_range(0.0, 1.0, 0.01) var crush_strength := 1.0
@export_range(16.0, 240.0, 1.0) var crush_max_blocks := 48.0
@export var crush_duration := 0.11

# Crosshair
@export var crosshair: Control
@export var crosshair_fallback_distance := 100.0
@export var crosshair_smooth_speed := 25.0
@export var crosshair_normal_color := Color.WHITE
@export var crosshair_enemy_color := Color(1.0, 0.2, 0.2, 1.0)

# Debug: flips shaders to obvious solid/unmistakable values on shot to test visibility
@export var debug_fx_test := false

var _camera: Camera3D
var _cooldown := 0.0
var _firing := false
var _flash_timer := 0.0
var _solar_hold := 0
var _solar_timer := 0.0
var _crush_timer := 0.0

func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	if sprite and not sprite.animation_finished.is_connected(_on_sprite_animation_finished):
		sprite.animation_finished.connect(_on_sprite_animation_finished)
	_reset_fx()

func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_update_crosshair(delta)

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_apply_flash(_flash_timer / maxf(muzzle_flash_duration, 0.001))

	if _solar_hold > 0:
		_solar_hold -= 1
	elif _solar_timer > 0.0:
		_solar_timer = maxf(0.0, _solar_timer - delta)
		var n := _solar_timer / maxf(solar_decay_duration, 0.001)
		_set_param(solar_rect, "flash", solar_strength * n * n)
	else:
		_set_param(solar_rect, "flash", 0.0)

	if _crush_timer > 0.0:
		_crush_timer = maxf(0.0, _crush_timer - delta)
		var c := _crush_timer / maxf(crush_duration, 0.001)
		_set_param(crush_rect, "crush", crush_strength * c * c * c)
	else:
		_set_param(crush_rect, "crush", 0.0)

func _set_param(rect: ColorRect, param: String, value: float) -> void:
	if rect == null:
		return
	var v := clampf(value, 0.0, 1.0)
	rect.visible = v > 0.001
	if rect.material is ShaderMaterial:
		var mat := rect.material as ShaderMaterial
		mat.set_shader_parameter(param, v)
		if debug_fx_test and v > 0.001:
			# Force full rect coverage & alpha in case anchors/modulate are off
			rect.modulate = Color(1, 1, 1, 1)
			rect.self_modulate = Color(1, 1, 1, 1)

func _apply_flash(t: float) -> void:
	var active := t > 0.001
	var snap := t * t
	if muzzle_light:
		muzzle_light.visible = active
		muzzle_light.light_energy = muzzle_flash_energy * t
	if muzzle_light2d:
		muzzle_light2d.visible = active
		muzzle_light2d.energy = muzzle_flash_2d_energy * t
	if tear_rect and tear_rect.material is ShaderMaterial:
		var mat := tear_rect.material as ShaderMaterial
		tear_rect.visible = active
		mat.set_shader_parameter("intensity", tear_strength * snap)
		if active and crosshair:
			var vp := get_viewport().get_visible_rect().size
			if vp.x > 0.0 and vp.y > 0.0:
				mat.set_shader_parameter("center", (crosshair.global_position / vp).clamp(Vector2.ZERO, Vector2.ONE))
				mat.set_shader_parameter("aspect_ratio", vp.x / vp.y)

func _reset_fx() -> void:
	_flash_timer = 0.0
	_solar_hold = 0
	_solar_timer = 0.0
	_crush_timer = 0.0
	_apply_flash(0.0)
	_set_param(solar_rect, "flash", 0.0)
	_set_param(crush_rect, "crush", 0.0)

func _find_damageable_target(collider: Object) -> Object:
	var hit := collider
	while hit and not hit.has_method("take_damage") and not hit.has_method("die"):
		hit = hit.get_parent()
	return hit if (hit and (hit.has_method("take_damage") or hit.has_method("die"))) else null

func _update_crosshair(delta: float) -> void:
	if _camera == null or not _camera.current or not _camera.is_inside_tree():
		_camera = get_viewport().get_camera_3d()
	if _camera == null or crosshair == null or not is_visible_in_tree():
		if crosshair:
			crosshair.visible = false
		return

	var pt := get_aim_world_point(crosshair_fallback_distance)
	if _camera.is_position_behind(pt):
		crosshair.visible = false
		return

	crosshair.visible = true
	var pos := _camera.unproject_position(pt)
	crosshair.global_position = crosshair.global_position.lerp(pos, 1.0 - exp(-crosshair_smooth_speed * delta)) if crosshair_smooth_speed > 0.0 else pos

	var on_enemy := muzzle_ray != null and muzzle_ray.is_colliding() and _find_damageable_target(muzzle_ray.get_collider()) != null
	crosshair.modulate = crosshair_enemy_color if on_enemy else crosshair_normal_color

func equip() -> void:
	visible = true
	_firing = false
	_set_sprite_visible(true)
	_play_anim(["equip", "idle"])

func unequip() -> void:
	visible = false
	_firing = false
	_reset_fx()
	_set_sprite_visible(false)

func try_fire() -> bool:
	if _cooldown > 0.0 or _firing or ammo < ammo_cost:
		return false
	_firing = true
	_cooldown = fire_rate
	ammo -= ammo_cost

	_flash_timer = muzzle_flash_duration
	_solar_hold = maxi(solar_hold_frames, 0)
	_solar_timer = solar_decay_duration
	_crush_timer = crush_duration
	_apply_flash(1.0)
	_set_param(solar_rect, "flash", solar_strength)
	if crush_rect and crush_rect.material is ShaderMaterial:
		(crush_rect.material as ShaderMaterial).set_shader_parameter("max_blocks", crush_max_blocks)
	_set_param(crush_rect, "crush", crush_strength)

	if debug_fx_test:
		print("SOLAR: ", solar_rect, " mat=", solar_rect.material if solar_rect else null, " size=", solar_rect.size if solar_rect else Vector2.ZERO)
		print("CRUSH: ", crush_rect, " mat=", crush_rect.material if crush_rect else null, " size=", crush_rect.size if crush_rect else Vector2.ZERO)

	_play_anim(["fire"])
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
		muzzle_ray.rotation = base_rot + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), 0.0)
		muzzle_ray.force_raycast_update()
		if muzzle_ray.is_colliding():
			var hit := _find_damageable_target(muzzle_ray.get_collider())
			if hit and hit.has_method("take_damage"):
				hit.take_damage(damage)
			elif hit and hit.has_method("die"):
				hit.die()
	muzzle_ray.rotation = base_rot

func _on_sprite_animation_finished() -> void:
	if sprite and sprite.animation == "fire":
		_firing = false
		_play_anim(["idle"])

func get_aim_world_point(fallback_distance := 100.0) -> Vector3:
	if muzzle_ray == null:
		return global_position - global_transform.basis.z * fallback_distance
	muzzle_ray.force_raycast_update()
	return muzzle_ray.get_collision_point() if muzzle_ray.is_colliding() else muzzle_ray.to_global(muzzle_ray.target_position)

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
