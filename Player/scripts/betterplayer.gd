extends CharacterBody3D

@export var look_sensitivity : float = 0.004
@export var jump_velocity := 6.0
@export var auto_bhop := true 


const HEADBOB_MOVE_AMOUNT = 0.08
const HEADBOB_FREQ = 3.0
var headbob_time := 0.0

#ground movement
@export var walk_speed := 20.0
@export var sprint_speed := 24.5
@export var ground_accel := 4.2
@export var ground_decel := 5.0
@export var ground_friction := 10.0

#weapons lord help me
@onready var weapon_manager: WeaponManager = $Head/Camera3D/WeaponManager
@onready var camera_shake: CameraShake = $CameraShake


var was_on_floor := false

#climbing lord help me really
@onready var climbing: Node = $Climbing

#air movement. tweak these jawns.
@export var air_cap := 0.85
@export var air_accel := 500.0
@export var air_move_speed := 900.0

var wish_dir := Vector3.ZERO

@onready var camera: Camera3D = $Head/Camera3D
@onready var move_sound: AudioStreamPlayer = $AudioStreamPlayer
@onready var health: PlayerHealth = $PlayerHealth



func get_move_speed() -> float:
	return sprint_speed if Input.is_action_pressed("sprint") else walk_speed


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#camera shake
	if weapon_manager and not weapon_manager.weapon_fired.is_connected(_on_weapon_fired):
		weapon_manager.weapon_fired.connect(_on_weapon_fired)
	#climbing im so sorry this is such a mess
	if weapon_manager and climbing:
		var ice_pick := $Head/Camera3D/WeaponManager/IcePick
		climbing.set_active(weapon_manager.weapons.size() > 0 and weapon_manager.weapons[weapon_manager.current_index] == ice_pick)
		weapon_manager.weapon_changed.connect(func(w: Node3D) -> void:
			climbing.set_active(w == ice_pick)
		)

func _on_weapon_fired(_ammo_used:int) -> void:
	camera_shake.add_trauma(5.0)
	print("shake")

func _on_player_health_damaged(amount: float) -> void:
	health.take_damage(amount)
	print(amount)

func _unhandled_input(event):
	if event is InputEventMouseButton:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	#elif event.is_action_pressed("ui_cancel"):
	#	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			rotate_y(-event.relative.x * Settings.look_sensitivity)
			#this is supposed to fix funny error where player looses camera restrictions after leaving the shop
			camera.rotation.x = clamp(camera.rotation.x - event.relative.y * Settings.look_sensitivity, deg_to_rad(-90), deg_to_rad(90))
			#camera.rotate_x(-event.relative.y * Settings.look_sensitivity)
			#camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-90), deg_to_rad(90))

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

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

func _handle_air_physics(delta) -> void:
	self.velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * delta
	
	#yeahhhhhh
	var cur_speed_in_wish_dir = self.velocity.dot(wish_dir)
	#wish speed (if wish_dir > 0 length) capped to air.cap
	#commenting this because it seems important knowledge even though i dont really know what it means
	var capped_speed = min((air_move_speed * wish_dir).length(), air_cap)
	var add_speed_till_cap = capped_speed - cur_speed_in_wish_dir
	if add_speed_till_cap > 0:
		var accel_speed = air_accel * air_move_speed * delta
		accel_speed = min(accel_speed, add_speed_till_cap)
		self.velocity += accel_speed * wish_dir

func _handle_ground_physics(delta) -> void:
	#kinda like air movement but on the ground guhhhhhh puibnubh based adrew tate
	var cur_speed_in_wish_dir = self.velocity.dot(wish_dir)
	var add_speed_till_cap = get_move_speed() - cur_speed_in_wish_dir
	if add_speed_till_cap > 0:
		var accel_speed = ground_accel * delta * get_move_speed()
		accel_speed = min(accel_speed, add_speed_till_cap)
		self.velocity += accel_speed * wish_dir
	
	#friction boiiii frick boiii
	var control = max(self.velocity.length(), ground_decel)
	var drop = control * ground_friction * delta
	var new_speed = max(self.velocity.length() - drop, 0.0)
	if self.velocity.length() > 0:
		new_speed /= self.velocity.length()
	self.velocity *= new_speed
	
	_headbob_effect(delta)

func _physics_process(delta):
	
	# lord help me see if firing
	if Input.is_action_pressed("fire") and weapon_manager:
		weapon_manager.try_fire()
		#print()

	

	# --- climbing state check (added) ---
	# godot 4 cannot infer `:=` from `has_method(...) and obj.method()`, because
	# `call()` / duck-typed calls return `Variant`. declare `: bool` explicitly.
	# check before ground/air physics so gravity, air accel, and ground friction
	# cannot overwrite the climb velocity or cancel upward hoisting on this tick.
	var is_climbing: bool = climbing != null and climbing.has_method("is_climbing") and bool(climbing.call("is_climbing"))

	if is_climbing:
		# clear wish_dir and stop walk audio while anchored to a wall.
		wish_dir = Vector3.ZERO
		_walk_sound(false)
		# delegate velocity calculation (anchor pull + wasd hoist/strafe) to climbing.gd.
		#climbing.apply_climb_velocity(delta)
	else:
		# --- normal player movement (unchanged) ---
		var input_dir = Input.get_vector("left", "right", "up", "down").normalized()
		#may have to negate the imput directions
		wish_dir = self.global_transform.basis * Vector3(input_dir.x, 0., input_dir.y)
		
		var jumped := false
		if is_on_floor():
			if Input.is_action_just_pressed("jump") or (auto_bhop and Input.is_action_pressed("jump")):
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
	
	# --- single move_and_slide pass (updated) ---
	# previously a second move_and_slide() + early return ran after landing checks,
	# which fought normal physics and skipped was_on_floor / landing audio updates.
	var was_on_floor_before_move := was_on_floor
	move_and_slide()
	was_on_floor = is_on_floor()

	var climbing_now: bool = climbing != null and climbing.has_method("is_climbing") and bool(climbing.call("is_climbing"))
	if not climbing_now and not was_on_floor_before_move and is_on_floor():
		$Landing.play()
		camera_shake.add_trauma(0.4)
