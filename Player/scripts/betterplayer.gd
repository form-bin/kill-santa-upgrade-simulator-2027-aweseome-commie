extends CharacterBody3D

signal speed_updated(horizontal_speed: float, vertical_speed: float)
signal dash_updated(charges: int, max_charges: int, ratio: float, dashing: bool)

#stamina
signal energy_updated(ratio: float, exhausted: bool)

@export var max_energy := 100.0
@export var energy_regen_rate := 22.0
@export var lockout_duration := 5.0
@export var dash_energy_cost := 35.0
@export var jump_energy_cost := 8.0

var energy := 100.0
var energy_used := 0.0
var _lockout := 0.0
var _exhausted := false

func is_exhausted() -> bool:
	return _exhausted

func trigger_exhaustion(duration: float, _from_fist := false) -> void:
	energy = 0.0
	energy_used = max_energy
	_exhausted = true
	_lockout = maxf(_lockout, duration)
	energy_updated.emit(0.0, true)

func try_consume_energy(amount: float) -> bool:
	if _exhausted or amount <= 0.0:
		return false
	energy_used = minf(max_energy, energy_used + amount)
	energy = maxf(0.0, max_energy - energy_used)
	if energy_used >= max_energy:
		trigger_exhaustion(lockout_duration, false)
	else:
		energy_updated.emit(energy / maxf(max_energy, 0.001), false)
	return true

func _tick_energy(delta: float) -> void:
	if _exhausted:
		_lockout = maxf(0.0, _lockout - delta)
		if _lockout <= 0.0:
			_exhausted = false
			energy_used = 0.0
			energy = max_energy
		energy_updated.emit(energy / maxf(max_energy, 0.001), _exhausted)
		return
	if energy_used > 0.0:
		energy_used = maxf(0.0, energy_used - energy_regen_rate * delta)
		energy = max_energy - energy_used
	energy_updated.emit(energy / maxf(max_energy, 0.001), false)
#stamina

@export var look_sensitivity : float = 0.004
@export var jump_velocity := 6.0
@export var auto_bhop := true 

const HEADBOB_MOVE_AMOUNT = 0.08
const HEADBOB_FREQ = 3.0
var headbob_time := 0.0

@export var walk_speed := 20.0
@export var ground_accel := 4.2
@export var ground_decel := 5.0
@export var ground_friction := 10.0

@onready var weapon_manager: WeaponManager = $Head/Camera3D/WeaponManager
@onready var camera_shake: CameraShake = $CameraShake

var was_on_floor := false

@onready var climbing: Node = $Climbing

@export var air_cap := 2.0
@export var air_accel := 14.0
@export var air_move_speed := 20.0
@export var air_control := 6.0
@export var rj_air_control_mult := 0.5

var wish_dir := Vector3.ZERO

@onready var camera: Camera3D = $Head/Camera3D
@onready var move_sound: AudioStreamPlayer = $AudioStreamPlayer
@onready var health: PlayerHealth = $PlayerHealth

@export var climb_speed := 7.0
const MAX_STEP_HEIGHT = 0.5
var _snapped_to_stairs_last_frame := false
var _last_frame_was_on_floor = -INF
var _saved_camera_global_pos = null
var _cur_ladder_climbing : Area3D = null

@export var dash_speed := 42.0
@export var dash_duration := 0.16
@export var dash_cooldown := 0.8
@export var dash_charges := 3

var _dash_timer := 0.0
var _dash_cd := 0.0
var _dash_charges := 3
var _dash_dir := Vector3.ZERO
var _dash_gust := Vector3.ZERO
var _dash_mask := -1
var _was_dashing := false

@export var rj_time := 0.25
@export var rj_friction := 0.2
var _rj_timer := 0.0

func is_dashing() -> bool:
	return _dash_timer > 0.0

func _set_dash_pass(enabled: bool) -> void:
	if enabled:
		if _dash_mask == -1:
			_dash_mask = collision_mask
		set_collision_mask_value(16, false)
	elif _dash_mask != -1:
		collision_mask = _dash_mask
		_dash_mask = -1

func get_move_speed() -> float:
	return walk_speed

func apply_knockback(impulse: Vector3) -> void:
	velocity += impulse
	_rj_timer = rj_time
	_snapped_to_stairs_last_frame = false

func _ready() -> void:
	if weapon_manager and not weapon_manager.weapon_fired.is_connected(_on_weapon_fired):
		weapon_manager.weapon_fired.connect(_on_weapon_fired)
	if weapon_manager and climbing:
		var ice_pick := $Head/Camera3D/WeaponManager/IcePick
		climbing.set_active(weapon_manager.weapons.size() > 0 and weapon_manager.weapons[weapon_manager.current_index] == ice_pick)
		weapon_manager.weapon_changed.connect(func(w: Node3D) -> void:
			climbing.set_active(w == ice_pick)
		)
	
	_dash_charges = dash_charges
	dash_updated.emit(_dash_charges, dash_charges, 1.0, false)
	#stamina
	energy = max_energy
	energy_used = 0.0
	energy_updated.emit(1.0, false)
	#stamina

func _on_weapon_fired(_ammo_used:int) -> void:
	if camera_shake:
		camera_shake.add_trauma(5.0)
	print("shake")

func _on_player_health_damaged(amount: float) -> void:
	if is_dashing():
		return
	health.take_damage(amount)
	print(amount)

func _unhandled_input(event):
	if event is InputEventMouseButton:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			rotate_y(-event.relative.x * Settings.look_sensitivity)
			camera.rotation.x = clamp(camera.rotation.x - event.relative.y * Settings.look_sensitivity, deg_to_rad(-90), deg_to_rad(90))

func _headbob_effect(delta):
	headbob_time += delta * self.velocity.length()
	camera.transform.origin = Vector3(
		cos(headbob_time * HEADBOB_FREQ * 0.5) * HEADBOB_MOVE_AMOUNT,
		sin(headbob_time * HEADBOB_FREQ) * HEADBOB_MOVE_AMOUNT,
		0
	)

func _walk_sound(is_moving_on_ground: bool) -> void:
	if is_moving_on_ground:
		if not move_sound.playing:
			move_sound.play()
	else:
		if move_sound.playing:
			move_sound.stop()

func _jump_sound() -> void:
	$Boing.pitch_scale = randf_range(0.5, 2.3)
	if Settings.jump_sound:
		$Boing.play()

func _process(_delta):
	pass

func _handle_air_physics(delta: float) -> void:
	var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	self.velocity.y -= gravity * delta
	
	var m: float = climbing.get_air_control_mult() if climbing and climbing.has_method("get_air_control_mult") else 1.0
	var horiz_wish := Vector3(wish_dir.x, 0.0, wish_dir.z)
	if horiz_wish.length_squared() < 0.0001:
		return

	var wish_dir_norm: Vector3 = horiz_wish.normalized()
	var wish_speed: float = air_cap * m
	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	var cur_speed_in_wish_dir: float = horiz_vel.dot(wish_dir_norm)
	var add_speed_till_cap: float = wish_speed - cur_speed_in_wish_dir

	if add_speed_till_cap > 0.0:
		var accel_speed: float = air_accel * wish_speed * delta
		accel_speed = minf(accel_speed, add_speed_till_cap)
		horiz_vel += wish_dir_norm * accel_speed

	var speed: float = horiz_vel.length()
	if air_control > 0.0 and speed > 0.001:
		var rj_scale: float = rj_air_control_mult if _rj_timer > 0.0 else 1.0
		var dot: float = horiz_vel.normalized().dot(wish_dir_norm)
		if dot > 0.0:
			var k: float = air_control * m * rj_scale * dot * dot * delta
			horiz_vel = horiz_vel.lerp(wish_dir_norm * speed, clampf(k, 0.0, 1.0))

	self.velocity.x = horiz_vel.x
	self.velocity.z = horiz_vel.z

func _handle_ground_physics(delta: float) -> void:
	var cur_speed_in_wish_dir: float = self.velocity.dot(wish_dir)
	var add_speed_till_cap: float = get_move_speed() - cur_speed_in_wish_dir
	if add_speed_till_cap > 0.0:
		var accel_speed: float = minf(ground_accel * delta * get_move_speed(), add_speed_till_cap)
		self.velocity += accel_speed * wish_dir

	var mult: float = rj_friction if _rj_timer > 0.0 else 1.0
	var control: float = maxf(self.velocity.length(), ground_decel)
	var drop: float = control * ground_friction * mult * delta
	var new_speed: float = maxf(self.velocity.length() - drop, 0.0)
	if self.velocity.length() > 0.0:
		new_speed /= self.velocity.length()
	self.velocity *= new_speed
	
	_headbob_effect(delta)

func is_surface_too_steep(normal : Vector3) -> bool:
	return normal.angle_to(Vector3.UP) > self.floor_max_angle

func _save_camera_pos_for_smoothing():
	if _saved_camera_global_pos == null and has_node("CameraSmooth"):
		_saved_camera_global_pos = $CameraSmooth.global_position

func _slide_camera_smooth_back_to_origin(delta):
	if _saved_camera_global_pos == null or not has_node("CameraSmooth"): return
	$CameraSmooth.global_position.y = _saved_camera_global_pos.y
	$CameraSmooth.position.y = clampf($CameraSmooth.position.y, -0.7, 0.7)
	var move_amount = max(self.velocity.length() * delta, walk_speed/2 * delta)
	$CameraSmooth.position.y = move_toward($CameraSmooth.position.y, 0.0, move_amount)
	_saved_camera_global_pos = $CameraSmooth.global_position
	if $CameraSmooth.position.y == 0:
		_saved_camera_global_pos = null

func _snap_down_to_stairs_check() -> void:
	var did_snap := false
	var stairs_below := get_node_or_null("StairsBelowRayCast3D")
	if stairs_below == null:
		_snapped_to_stairs_last_frame = false
		return
	stairs_below.force_raycast_update()
	var floor_below : bool = stairs_below.is_colliding() and not is_surface_too_steep(stairs_below.get_collision_normal())
	var was_on_floor_last_frame: bool = Engine.get_physics_frames() == _last_frame_was_on_floor
	if not is_on_floor() and velocity.y <= 0 and (was_on_floor_last_frame or _snapped_to_stairs_last_frame) and floor_below:
		var body_test_result = KinematicCollision3D.new()
		if self.test_move(self.global_transform, Vector3(0,-MAX_STEP_HEIGHT,0), body_test_result):
			_save_camera_pos_for_smoothing()
			var translate_y = body_test_result.get_travel().y
			self.position.y += translate_y
			apply_floor_snap()
			did_snap = true
	_snapped_to_stairs_last_frame = did_snap

func _snap_up_stairs_check(delta, extra_horiz := Vector3.ZERO) -> bool:
	if not is_on_floor() and not _snapped_to_stairs_last_frame: return false
	var horiz := (self.velocity + extra_horiz) * Vector3(1, 0, 1)
	if self.velocity.y > 0 or horiz.length() == 0: return false
	var stairs_ahead := get_node_or_null("StairsAheadRayCast3D")
	if stairs_ahead == null: return false
	var expected_move_motion = horiz * delta
	var step_pos_with_clearance = self.global_transform.translated(expected_move_motion + Vector3(0, MAX_STEP_HEIGHT * 2, 0))
	var down_check_result = KinematicCollision3D.new()
	if (self.test_move(step_pos_with_clearance, Vector3(0,-MAX_STEP_HEIGHT*2,0), down_check_result)
	and (down_check_result.get_collider().is_class("StaticBody3D") or down_check_result.get_collider().is_class("CSGShape3D"))):
		var step_height = ((step_pos_with_clearance.origin + down_check_result.get_travel()) - self.global_position).y
		if step_height > MAX_STEP_HEIGHT or step_height <= 0.01 or (down_check_result.get_position() - self.global_position).y > MAX_STEP_HEIGHT: return false
		stairs_ahead.global_position = down_check_result.get_position() + Vector3(0,MAX_STEP_HEIGHT,0) + expected_move_motion.normalized() * 0.1
		stairs_ahead.force_raycast_update()
		if stairs_ahead.is_colliding() and not is_surface_too_steep(stairs_ahead.get_collision_normal()):
			_save_camera_pos_for_smoothing()
			self.global_position = step_pos_with_clearance.origin + down_check_result.get_travel()
			apply_floor_snap()
			_snapped_to_stairs_last_frame = true
			return true
	return false

func _handle_ladder_physics() -> bool:
	var was_climbing_ladder := _cur_ladder_climbing and _cur_ladder_climbing.overlaps_body(self)
	if not was_climbing_ladder:
		_cur_ladder_climbing = null
		for ladder in get_tree().get_nodes_in_group("ladder_area3d"):
			if ladder.overlaps_body(self):
				_cur_ladder_climbing = ladder
				break
	if _cur_ladder_climbing == null:
		return false
	
	var ladder_gtransform : Transform3D = _cur_ladder_climbing.global_transform
	var pos_rel_to_ladder := ladder_gtransform.affine_inverse() * self.global_position
	var ladder_basis := ladder_gtransform.affine_inverse().basis
	
	var forward_move := Input.get_action_strength("up") - Input.get_action_strength("down")
	var side_move := Input.get_action_strength("right") - Input.get_action_strength("left")
	var ladder_forward_move = ladder_basis * camera.global_transform.basis * Vector3(0, 0, -forward_move)
	var ladder_side_move = ladder_basis * camera.global_transform.basis * Vector3(side_move, 0, 0)
	
	var cam_fwd := -camera.global_transform.basis.z
	var ladder_fwd := -ladder_gtransform.basis.z
	var cam_forward_amount := cam_fwd.dot(ladder_fwd)
	
	var ladder_strafe_vel : float = climb_speed * (ladder_side_move.x + ladder_forward_move.x)
	var ladder_climb_vel : float = climb_speed * -ladder_side_move.z
	var pitch_deg := -45.0 if cam_forward_amount >= 0.0 else 45.0
	var up_wish := Vector3.UP.rotated(Vector3(1,0,0), deg_to_rad(pitch_deg)).dot(ladder_forward_move)
	ladder_climb_vel += climb_speed * up_wish
	
	var should_dismount = false
	if not was_climbing_ladder:
		var top_node := _cur_ladder_climbing.get_node_or_null("TopOfLadder")
		var mounting_from_top = top_node != null and pos_rel_to_ladder.y > top_node.position.y
		if mounting_from_top:
			if ladder_climb_vel > 0: should_dismount = true
		else:
			if (ladder_basis * wish_dir).z >= 0: should_dismount = true
		if abs(pos_rel_to_ladder.z) > 0.75: should_dismount = true
	
	if is_on_floor() and ladder_climb_vel <= 0: should_dismount = true
	
	if should_dismount:
		_cur_ladder_climbing = null
		return false
	
	if was_climbing_ladder and Input.is_action_just_pressed("jump"):
		self.velocity = _cur_ladder_climbing.global_transform.basis.z * jump_velocity * 1.5
		_cur_ladder_climbing = null
		return false
	
	self.velocity = ladder_gtransform.basis * Vector3(ladder_strafe_vel, ladder_climb_vel, 0)
	
	pos_rel_to_ladder.z = 0
	self.global_position = ladder_gtransform * pos_rel_to_ladder
	
	move_and_slide()
	var real_vel := get_real_velocity()
	var horiz_speed := Vector2(real_vel.x, real_vel.z).length()
	speed_updated.emit(horiz_speed, real_vel.y)
	return true

func _handle_dash(delta: float, is_climbing: bool) -> void:
	if _dash_charges < dash_charges:
		_dash_cd -= delta
		if _dash_cd <= 0.0:
			_dash_charges += 1
			_dash_cd = dash_cooldown

	#stamina
	if Input.is_action_just_pressed("dash") and not is_climbing and _dash_timer <= 0.0 and _dash_charges > 0 and try_consume_energy(dash_energy_cost):
	#stamina
		_dash_charges -= 1
		if _dash_cd <= 0.0:
			_dash_cd = dash_cooldown
		_dash_timer = dash_duration
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		_dash_dir = fwd.normalized()
		_set_dash_pass(true)
		$DashSound.play()
		if camera_shake:
			camera_shake.add_trauma(0.5)

	var active := _dash_timer > 0.0
	var ratio := 1.0 if _dash_charges >= dash_charges else 1.0 - _dash_cd / dash_cooldown
	dash_updated.emit(_dash_charges, dash_charges, ratio, active)

	_was_dashing = false
	if active:
		_dash_timer = maxf(_dash_timer - delta, 0.0)
		var t := _dash_timer / maxf(dash_duration, 0.001)
		_dash_gust = _dash_dir * dash_speed * t * t
		if _dash_timer == 0.0:
			_dash_gust = Vector3.ZERO
			_was_dashing = true
			_set_dash_pass(false)
	else:
		_set_dash_pass(false)

func _physics_process(delta):
	#stamina
	_tick_energy(delta)
	#stamina
	if is_on_floor(): _last_frame_was_on_floor = Engine.get_physics_frames()
	_rj_timer = maxf(0.0, _rj_timer - delta)

	if Input.is_action_pressed("fire") and weapon_manager:
		weapon_manager.try_fire()

	var input_dir = Input.get_vector("left", "right", "up", "down").normalized()
	wish_dir = (self.global_transform.basis * Vector3(input_dir.x, 0., input_dir.y)).normalized()

	var is_climbing: bool = climbing != null and climbing.has_method("is_climbing") and bool(climbing.call("is_climbing"))

	if is_climbing:
		wish_dir = Vector3.ZERO
		_walk_sound(false)
	elif not _handle_ladder_physics():
		_handle_dash(delta, is_climbing)

		var jumped := false
		if is_on_floor() or _snapped_to_stairs_last_frame:
			if Input.is_action_just_pressed("jump") or (auto_bhop and Input.is_action_pressed("jump")):
				try_consume_energy(jump_energy_cost)
				self.velocity.y = jump_velocity
				jumped = true
				_walk_sound(false)
				_jump_sound()
				_handle_air_physics(delta)
			else:
				_handle_ground_physics(delta)
		else:
			_walk_sound(false)
			_handle_air_physics(delta)

		var horizontal_speed := Vector2(velocity.x, velocity.z).length()
		var moving_on_ground: bool = not jumped and is_on_floor() and horizontal_speed > 0.3 and wish_dir.length_squared() > 0.001
		_walk_sound(moving_on_ground)

	var was_on_floor_before_move := was_on_floor
	var gust := Vector3.ZERO if is_climbing else _dash_gust
	var snapped_up := false
	if is_climbing:
		velocity += gust
		move_and_slide()
		velocity -= gust
	else:
		snapped_up = _snap_up_stairs_check(delta, gust)
		if not snapped_up:
			velocity += gust
			move_and_slide()
			velocity -= gust
			if _rj_timer > 0.0:
				for i in range(get_slide_collision_count()):
					var n := get_slide_collision(i).get_normal()
					if n.y < 0.7:
						velocity = velocity.slide(n)
			_snap_down_to_stairs_check()
	was_on_floor = is_on_floor()
	_slide_camera_smooth_back_to_origin(delta)

	var climbing_now: bool = climbing != null and climbing.has_method("is_climbing") and bool(climbing.call("is_climbing"))
	if not climbing_now and not snapped_up and not is_dashing() and not _was_dashing and not _snapped_to_stairs_last_frame and not was_on_floor_before_move and is_on_floor():
		$Landing.play()
		if camera_shake:
			camera_shake.add_trauma(0.3)
			
	# reset camera yaw back to zero after awhile.
	if absf(camera.rotation.y) > 0.0001:
		camera.rotation.y = lerpf(camera.rotation.y, 0.0, 1.0 - exp(-16.0 * delta))

	var real_vel := get_real_velocity()
	var horiz_speed := Vector2(real_vel.x, real_vel.z).length()
	speed_updated.emit(horiz_speed, real_vel.y)
