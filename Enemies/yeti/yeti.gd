#reusing old variables because I am lazy
extends CharacterBody3D

#gonna try a state machine again, should fix the issue of when you run from them they can't ever attack again
#enum i love you probably should have used this for the shop as well but oh well too late
enum State { IDLE, SUMMON }
var state = State.IDLE

@export var gravity: float = 18.0
@export var aggro_area: Area3D
@export var enemy_scene: PackedScene
@export var summon_anim_name: String = "attack"
@export var summon_sfx: AudioStreamPlayer3D
@export var purple_rect: ColorRect
@export var spawn_count: int = 3
@export var spawn_interval_min: float = 2.5
@export var spawn_interval_max: float = 6.0
@export var spawn_radius_min: float = 4.0
@export var spawn_radius_max: float = 10.0
@export var burrow_depth: float = 2.0
@export var emerge_time: float = 0.8

@export var death_scene: PackedScene
@export var mist_scene: PackedScene
@export var money_scene: PackedScene

# gore
@export var blood_decal_scene: PackedScene
@export var blood_textures: Array[Texture2D] = []
@export var splatter_rays: int = 14
@export var splatter_radius: float = 4.5

var attack_timer = 1.0
var _mat: ShaderMaterial

@onready var player = get_tree().get_first_node_in_group("player")
@onready var anim = $AnimatedSprite3D

func _ready() -> void:
	if aggro_area:
		aggro_area.body_entered.connect(_on_aggro)
		for b in aggro_area.get_overlapping_bodies():
			_on_aggro(b)
	if purple_rect:
		_mat = purple_rect.material as ShaderMaterial
		if _mat:
			_mat.set_shader_parameter("intensity", 0.0)
		purple_rect.visible = false

func _on_aggro(body: Node3D) -> void:
	if body.is_in_group("player"):
		player = body
		if state == State.IDLE:
			change_state(State.SUMMON)

func _physics_process(delta: float) -> void:
	#weird bug that won't ditect the player group 
	#this fixes it but it is not ideal 
	if not player:
		player = get_tree().get_first_node_in_group("player")
		return
		
	if not is_on_floor():
		velocity += get_gravity() * delta

	velocity.x = 0
	velocity.z = 0
	attack_timer -= delta
		
	match state:
		State.IDLE:
			pass
		State.SUMMON:
			if attack_timer <= 0:
				_summon_enemies()
				attack_timer = randf_range(min(spawn_interval_min, spawn_interval_max), max(spawn_interval_min, spawn_interval_max))
	
	move_and_slide()

func _summon_enemies():
	if not enemy_scene:
		return

	if anim and anim.sprite_frames.has_animation(summon_anim_name):
		anim.play(summon_anim_name)
	if summon_sfx:
		summon_sfx.play()
	if _mat:
		purple_rect.visible = true
		var t := create_tween()
		t.tween_property(_mat, "shader_parameter/intensity", 0.35, 0.15)
		t.tween_property(_mat, "shader_parameter/intensity", 0.0, 1.0)
		t.finished.connect(func(): purple_rect.visible = false)
		
		var b := create_tween()
		b.tween_property($OmniLight3D, "light_energy", 20.2, 0.40)
		b.tween_property($OmniLight3D, "light_energy", 1.0, 1.40)

#b.finished

	for i in spawn_count:
		var pos = _pick_ground_pos()
		var enemy = enemy_scene.instantiate() as Node3D
		get_parent().add_child(enemy)
		enemy.global_position = Vector3(pos.x, pos.y - burrow_depth, pos.z)

		var t := create_tween()
		t.tween_property(enemy, "global_position:y", pos.y, emerge_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _pick_ground_pos() -> Vector3:
	var space = get_world_3d().direct_space_state
	for i in 8:
		var angle = randf() * TAU
		var radius = randf_range(spawn_radius_min, spawn_radius_max)
		var origin = player.global_position + Vector3(cos(angle) * radius, 8.0, sin(angle) * radius)
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 24.0))
		if hit:
			return hit.position
	return player.global_position + Vector3(spawn_radius_min, 0.0, 0.0)

func change_state(new_state):
	state = new_state
	print(State.keys()[state])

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
