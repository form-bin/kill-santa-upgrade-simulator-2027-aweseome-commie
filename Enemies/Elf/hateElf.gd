extends CharacterBody3D


@export var gravity: float = 18.0
@export var speed: float = 4.2
@export var sight_range: float = 25
@export var attack_range: float = 1.5
@export var attack_damage: int = 20
@export var attack_cooldown: float = 2.0
@export var max_hp: int = 2
@export var death_scene: PackedScene
@export var mist_scene: PackedScene
@export var money_scene: PackedScene

var attack_timer = 1.0

@onready var player = get_tree().get_first_node_in_group("player")
@onready var anim = $AnimatedSprite3D

# moves towards player when he is near and can see him

func _physics_process(delta):
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	velocity.x = 0
	velocity.z = 0
	attack_timer -= delta
	
	if player and can_see_player():
		var direction = player.global_position - global_position
		direction.y = 0
		var distance = direction.length()
		direction = direction.normalized()

		if direction != Vector3.ZERO:
			look_at(global_position + direction)

		if distance > attack_range:
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		elif attack_timer <= 0:
			attack()
		
	move_and_slide()
	
	if Vector2(velocity.x, velocity.z).length() > 0.1:
		anim.play("walk")
	else:
		anim.play("idle")
		
func attack():
	get_tree().call_group("death", "_on_died")
	#figure this out yougrt
	#var health := body.get_node_or_null("PlayerHealth") as PlayerHealth
	#health.take_damage(damage)
	print("yog: hurt :(")
	attack_timer = attack_cooldown
# lets him see the player, duh
# tbh I have no idea why this works, nor what the difference between Vector2 and Vector3 really is.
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
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_G:
			die()

func die():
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
	queue_free()
		
