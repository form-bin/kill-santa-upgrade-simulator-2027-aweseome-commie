class_name ClimbingHand
extends Node3D

@export var reach := 2.4
@export var cooldown := 0.12
@export var sprite: Sprite3D
@export var open_tex: Texture2D
@export var grip_tex: Texture2D
@export var rest_offset := Vector3(-0.35, -0.25, -0.7)
@export var grip_offset := 0.04

var gripping := false
var hold_point := Vector3.ZERO
var hold_normal := Vector3.UP
var _cd := 0.0
var _setting_active := false

func _ready() -> void:
	_sync()

func set_active(enabled: bool) -> void:
	if _setting_active:
		return
	_setting_active = true
	if not enabled:
		force_reset()
	if sprite:
		sprite.visible = enabled
	_setting_active = false

func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	if not sprite or not sprite.visible:
		return
	if gripping:
		sprite.global_position = hold_point + hold_normal * grip_offset
	elif get_parent() is Node3D:
		sprite.global_position = (get_parent() as Node3D).to_global(rest_offset)

func try_grab(cam: Camera3D, exclude: RID) -> bool:
	if _cd > 0.0 or not cam:
		return false
	var c := get_viewport().get_visible_rect().size * 0.5
	var from := cam.project_ray_origin(c)
	var q := PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(c) * (reach + 0.35))
	q.exclude = [exclude]
	q.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not (hit.collider.is_in_group("climbable") or hit.normal.y < 0.7):
		return false
	gripping = true
	hold_point = hit.position
	hold_normal = hit.normal
	_cd = cooldown
	_sync()
	return true

func release() -> void:
	gripping = false
	_cd = cooldown
	_sync()

func force_reset() -> void:
	gripping = false
	_cd = 0.0
	_sync()

func _sync() -> void:
	if sprite and (grip_tex if gripping else open_tex):
		sprite.texture = grip_tex if gripping else open_tex
