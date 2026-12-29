extends Node

@export var player: CharacterBody3D
@export var camera: Camera3D
@export var left_hand: ClimbingHand
@export var right_hand: ClimbingHand
@export var pull_speed := 6.0
@export var climb_speed := 4.5
@export var dual_mult := 1.4
@export var fling_up := 18.0
@export var fling_back := 5.0
@export var jump_cd := 0.15
@export var fling_gravity_mult := 7.2
@export var fling_gravity_time := 0.45

var active := false
var _jcd := 0.0
var _fling_t := 0.0

func set_active(enabled: bool) -> void:
	active = enabled
	for h in [left_hand, right_hand]:
		if h: h.set_active(enabled)

func is_climbing() -> bool:
	return active and player != null and ((left_hand and left_hand.gripping) or (right_hand and right_hand.gripping))

func get_gravity_mult() -> float:
	return fling_gravity_mult if _fling_t > 0.0 else 1.0

func _physics_process(delta: float) -> void:
	_fling_t = maxf(0.0, _fling_t - delta)
	if not active or not player or not camera: return
	_jcd = maxf(0.0, _jcd - delta)

	if is_climbing() and _jcd <= 0.0 and Input.is_action_just_pressed("jump"):
		var norm := Vector3.ZERO
		var n := 0
		for h in [left_hand, right_hand]:
			if h and h.gripping:
				norm += h.hold_normal
				n += 1
				h.force_reset()
		norm = norm.normalized() if norm.length_squared() > 0.0001 else -camera.global_transform.basis.z
		_jcd = jump_cd
		_fling_t = fling_gravity_time
		player.velocity = Vector3(norm.x * fling_back, fling_up * (dual_mult if n == 2 else 1.0), norm.z * fling_back)
		return

	for a in [["climb_left", left_hand], ["climb_right", right_hand]]:
		var h: ClimbingHand = a[1]
		if not h or _jcd > 0.0: continue
		if Input.is_action_just_released(a[0]): h.release()
		elif not h.gripping and Input.is_action_pressed(a[0]): h.try_grab(camera, player.get_rid())

	if not is_climbing(): return

	var pt := Vector3.ZERO
	var norm := Vector3.ZERO
	var n := 0
	for h in [left_hand, right_hand]:
		if h and h.gripping:
			pt += h.hold_point + h.hold_normal * 0.15
			norm += h.hold_normal
			n += 1
	pt /= n
	norm = norm.normalized() if norm.length_squared() > 0.0001 else Vector3.UP

	var mult := dual_mult if n == 2 else 1.0
	var move := Input.get_vector("left", "right", "down", "up")
	var right := Vector3(camera.global_transform.basis.x.x, 0.0, camera.global_transform.basis.x.z).normalized()
	var vel := (pt - (player.global_position + Vector3.UP * 1.1)) * pull_speed * mult + Vector3(right.x * move.x * climb_speed, move.y * climb_speed * mult, right.z * move.x * climb_speed)
	var into := vel.dot(-norm)
	if into > 0.0 and player.is_on_wall(): vel += norm * into

	player.velocity = player.velocity.lerp(vel, delta * 12.0)
	player.move_and_slide()
