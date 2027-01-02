#reusing old variables because I am lazy
extends CharacterBody3D

#gonna try a state machine again, should fix the issue of when you run from them they can't ever attack again
#enum i love you probably should have used this for the shop as well but oh well too late
enum State { IDLE, CHASE, ATTACK}
var state = State.IDLE

@export var gravity: float = 18.0
@export var speed: float = 4.2
@export var sight_range: float = 25
@export var attack_range: float = 1.5
#this is new
@export var attack_height: float = 2.0
@export var attack_windup: float = 1.0
var windup_timer: float = 0.3
#newthing
@export var attack_damage: int = 20
@export var attack_cooldown: float = 2.0
@export var max_hp: int = 2
@export var death_scene: PackedScene
@export var mist_scene: PackedScene
@export var money_scene: PackedScene

# gore
@export var blood_decal_scene: PackedScene
@export var blood_textures: Array[Texture2D] = []
@export var splatter_rays: int = 14
@export var splatter_radius: float = 4.5

const MAX_STEP_HEIGHT = 0.5
var _snapped_to_stairs_last_frame := false
var _last_frame_was_on_floor = -INF

var attack_timer = 1.0
var _attack_cancel_range: float = 2.6

@onready var nav_agent = $NavigationAgent3D
@onready var player = get_tree().get_first_node_in_group("player")
@onready var anim = $AnimatedSprite3D

func _physics_process(delta: float) -> void:
	#weird bug that won't ditect the player group 
	#this fixes it but it is not ideal 
	if not player:
		player = get_tree().get_first_node_in_group("player")
		return
	
	if is_on_floor():
		_last_frame_was_on_floor = Engine.get_physics_frames()
		
	if not is_on_floor() and not _snapped_to_stairs_last_frame:
		velocity += get_gravity() * delta

	velocity.x = 0
	velocity.z = 0
	attack_timer -= delta
	
	var flat_offset = player.global_position - global_position
	var height_ok = abs(flat_offset.y) <= attack_height
	flat_offset.y = 0
	var distance = flat_offset.length()
		
	match state:
		State.IDLE:
			if distance < sight_range:
				change_state(State.CHASE)
		State.CHASE:
			nav_agent.target_position = player.global_position
			var next_point = nav_agent.get_next_path_position()
			var direction = next_point - global_position
			direction.y = 0 
			direction = direction.normalized()
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			
			if distance < attack_range and height_ok:
				change_state(State.ATTACK)
			elif distance > sight_range:
				change_state(State.IDLE)
		State.ATTACK:
			if attack_timer <= 0:
				attack()
				if distance > attack_range or not height_ok:
					change_state(State.CHASE)
			elif distance > max(_attack_cancel_range, attack_range * 1.6):
				change_state(State.CHASE)
	
	if not _snap_up_stairs_check(delta):
		move_and_slide()
		_snap_down_to_stairs_check()

func is_surface_too_steep(normal : Vector3) -> bool:
	return normal.angle_to(Vector3.UP) > self.floor_max_angle

func _snap_down_to_stairs_check() -> void:
	var did_snap := false
	var was_on_floor_last_frame: bool = Engine.get_physics_frames() == _last_frame_was_on_floor
	if not is_on_floor() and velocity.y <= 0 and (was_on_floor_last_frame or _snapped_to_stairs_last_frame):
		var body_test_result = KinematicCollision3D.new()
		if self.test_move(self.global_transform, Vector3(0, -MAX_STEP_HEIGHT, 0), body_test_result):
			if not is_surface_too_steep(body_test_result.get_normal()):
				self.position.y += body_test_result.get_travel().y
				apply_floor_snap()
				did_snap = true
	_snapped_to_stairs_last_frame = did_snap

func _snap_up_stairs_check(delta) -> bool:
	if not is_on_floor() and not _snapped_to_stairs_last_frame: return false
	var horiz := self.velocity * Vector3(1, 0, 1)
	if self.velocity.y > 0 or horiz.length() == 0: return false
	var expected_move_motion = horiz * delta
	var step_pos_with_clearance = self.global_transform.translated(expected_move_motion + Vector3(0, MAX_STEP_HEIGHT * 2, 0))
	var down_check_result = KinematicCollision3D.new()
	if (self.test_move(step_pos_with_clearance, Vector3(0, -MAX_STEP_HEIGHT * 2, 0), down_check_result)
	and (down_check_result.get_collider().is_class("StaticBody3D") or down_check_result.get_collider().is_class("CSGShape3D"))):
		var step_height = ((step_pos_with_clearance.origin + down_check_result.get_travel()) - self.global_position).y
		if step_height > MAX_STEP_HEIGHT or step_height <= 0.01 or (down_check_result.get_position() - self.global_position).y > MAX_STEP_HEIGHT: return false
		if not is_surface_too_steep(down_check_result.get_normal()):
			self.global_position = step_pos_with_clearance.origin + down_check_result.get_travel()
			apply_floor_snap()
			_snapped_to_stairs_last_frame = true
			return true
	return false

func attack():
	#sad
	get_tree().call_group("death", "_on_died")
	print("yog: hurt :(")
	attack_timer = attack_cooldown

func change_state(new_state):
	state = new_state
	print(State.keys()[state])
	
	if state == State.ATTACK:
		attack_timer = min(windup_timer, attack_windup)
	

#placing die and spawn blood spatter functions here as well
func die():
	
	var climbing := get_tree().get_first_node_in_group("climbing_controller")
	if climbing and climbing.has_method("register_enemy_kill"):
		climbing.call("register_enemy_kill")
	
	var origin = global_position + Vector3.UP * 0.6

	if death_scene:
		var replacement = death_scene.instantiate()
		get_parent().add_child(replacement)
		replacement.scale *= 0.3
		replacement.global_position = global_position
		replacement.global_rotation = global_rotation
	if mist_scene:
		var mist = mist_scene.instantiate()
		get_parent().add_child(mist)
		mist.global_position = global_position
	if money_scene:
		var money = money_scene.instantiate()
		get_parent().add_child(money)
		money.global_position = global_position + Vector3(0, 0.2, 0.3)

	_spawn_blood_splatters(origin)
	queue_free()

func _spawn_blood_splatters(origin: Vector3):
	var space = get_world_3d().direct_space_state
	for i in splatter_rays:
		var dir = Vector3(randf_range(-1, 1), randf_range(-0.5, 0.3), randf_range(-1, 1)).normalized()
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + dir * splatter_radius))
		if hit:
			var d = blood_decal_scene.instantiate() as Decal
			get_parent().add_child(d)
			d.global_position = hit.position
			d.texture_albedo = blood_textures.pick_random()
			d.look_at(hit.position + hit.normal, Vector3.FORWARD if abs(hit.normal.y) > 0.99 else Vector3.UP)
			d.rotate_object_local(Vector3.RIGHT, PI / 2.0)
