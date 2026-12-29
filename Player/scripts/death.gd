extends Node

@export var deer_scene: PackedScene
@export var next_scene: PackedScene
@export var velocity_multiplier := 1.0
@export var audio_bus := "Master"
@export var min_pitch_scale := 0.08
@export var mist_scene: PackedScene

@onready var player := get_parent() as CharacterBody3D
@onready var camera: Camera3D = $"../Head/Camera3D"
@onready var health: PlayerHealth = $"../PlayerHealth"

var pitch: AudioEffectPitchShift
var _bus_idx := -1
var _added_effect := false


var dead := false
var deer: Node3D

func _ready() -> void:
	set_process(false)
	health.died.connect(_on_died)

	# audio slow on the entire game bus
	_bus_idx = AudioServer.get_bus_index(audio_bus)
	if _bus_idx != -1:
		if AudioServer.get_bus_effect_count(_bus_idx) > 0 and AudioServer.get_bus_effect(_bus_idx, 0) is AudioEffectPitchShift:
			pitch = AudioServer.get_bus_effect(_bus_idx, 0) as AudioEffectPitchShift
			AudioServer.set_bus_effect_enabled(_bus_idx, 0, true)

func _on_died() -> void:
	if dead:
		return
	dead = true

	var label := $"../Head/screenOverlay/TimerLabel" # adjust path if nested$
	label.dead = true
	label.text = "!!!!!!!!!!!!\n!!\nDIED!!!!\n!!!!!"

	$"../DeathSound".play()
	
	$"../CameraShake".add_trauma(5.0)
	
	var mist = mist_scene.instantiate()
	get_parent().add_child(mist)
	#mist.global_position = global_position
	


	#remove hud
	#FIX THIS PISTOL/WEAPON HELP ME
	#$"../Head/Camera3D/Pistol/Control/CanvasLayer".visible = false
	$"../Head/screenOverlay/MoneyLabel".visible = false
	$"../Head/Camera3D/WeaponManager/fist/Control/CanvasLayer".visible = false
	$"../Head/Camera3D/WeaponManager/Pistol/Control/CanvasLayer".visible = false

	if pitch != null:
		pitch.pitch_scale = 1.0
		var pitch_tween := create_tween()
		pitch_tween.tween_property(pitch, "pitch_scale", min_pitch_scale, 3.0)

#slow game
	Engine.time_scale = 1.0
	var time_tween := create_tween()
	time_tween.tween_property(Engine, "time_scale", 0.1, 1.0)

#make screen red
	$CanvasLayer/ColorRect.self_modulate.a = 0.0
	print($CanvasLayer/ColorRect.color, $CanvasLayer/ColorRect.self_modulate)
	$CanvasLayer/ColorRect.color = Color(0.39, 0.0, 0.0, 1.0)
	var color_tween := create_tween()
	color_tween.set_ignore_time_scale()
	color_tween.tween_property($CanvasLayer/ColorRect, "self_modulate:a", 0.2, 2.0)

	# momentum
	var inherited_velocity := player.velocity * velocity_multiplier

	# lock player
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	player.set_process(false)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	$"../AudioStreamPlayer".stop()

	# spawn deer
	if deer_scene != null:
		deer = deer_scene.instantiate() as Node3D
		if deer != null:
			#deer.scale = Vector3(0.001, 0.001, 0.001)
			deer.rotation_degrees = Vector3(30.0, 0.0, 8.0)
			deer.global_position = player.global_position
			get_tree().current_scene.add_child(deer)

			if deer is RigidBody3D:
				(deer as RigidBody3D).linear_velocity = inherited_velocity

	# zoom out
	var tween := create_tween()
	tween.tween_property(camera, "position", camera.position + Vector3(0.0, 2.2, 1.5), 1.0)
	set_process(true)

	# 3 second
	await get_tree().create_timer(3.0, true, false, true).timeout
	Engine.time_scale = 1.0
	set_process(false)
	$"../DeathSound".stop()
	_reset_audio()
	if next_scene != null:
		get_tree().change_scene_to_packed(next_scene)

func _exit_tree() -> void:
	_reset_audio()

func _reset_audio() -> void:
	if pitch != null:
		pitch.pitch_scale = 1.0
	if _added_effect and _bus_idx != -1:
		var last_idx := AudioServer.get_bus_effect_count(_bus_idx) - 1
		if last_idx >= 0 and AudioServer.get_bus_effect(_bus_idx, last_idx) == pitch:
			AudioServer.remove_bus_effect(_bus_idx, last_idx)
			_added_effect = false

func _process(_delta: float) -> void:
	if is_instance_valid(deer) and deer.is_inside_tree():
		camera.look_at(deer.global_position + Vector3(0.0, -1.75, 0.0), Vector3.UP)
