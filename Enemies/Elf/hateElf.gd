extends CharacterBody3D

@export var gravity: float = 18.0
@export var speed: float = 4.2
@export var sight_range: float = 25
@export var attack_range: float = 1.5
#this is new#
@export var attack_height: float = 2.0
@export var attack_windup: float = 1.0
var windup_timer := 0.0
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

var attack_timer = 1.0

@onready var player = get_tree().get_first_node_in_group("player")
@onready var anim = $AnimatedSprite3D

func _physics_process(delta):
	if not is_on_floor():
		velocity += get_gravity() * delta

	velocity.x = 0
	velocity.z = 0
	attack_timer -= delta

	if player and can_see_player():
		var direction = player.global_position - global_position
		var vertical_diff = absf(direction.y)
		direction.y = 0
		var distance = direction.length()
		direction = direction.normalized()

		if direction != Vector3.ZERO:
			look_at(global_position + direction)

#new thing
		if distance > attack_range or absf(player.global_position.y - global_position.y) > attack_height:
			windup_timer = 0.0
			if distance > attack_range:
				velocity.x = direction.x * speed
				velocity.z = direction.z * speed
		else:
			windup_timer += delta
			if windup_timer >= attack_windup and attack_timer <= 0:
				windup_timer = 0.0
				attack()
		# attack windup too
			#new thing vertical attack check that is le fixed

	move_and_slide()

	if Vector2(velocity.x, velocity.z).length() > 0.1:
		anim.play("walk")
	else:
		anim.play("idle")

func attack():
	get_tree().call_group("death", "_on_died")
	print("yog: hurt :(")
	attack_timer = attack_cooldown

func can_see_player():
	if global_position.distance_to(player.global_position) > sight_range:
		return false

	var eyes = global_position + Vector3.UP * 0.5
	var target = player.global_position + Vector3.UP * 0.5
	var query = PhysicsRayQueryParameters3D.create(eyes, target)
	query.exclude = [get_rid()]
	var hit = get_world_3d().direct_space_state.intersect_ray(query)

	return hit and hit.collider == player

func _unhandled_input(event):
	#if event is InputEventKey and event.pressed and not event.echo:
		#if event.keycode == KEY_G:
			#die()
			pass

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
