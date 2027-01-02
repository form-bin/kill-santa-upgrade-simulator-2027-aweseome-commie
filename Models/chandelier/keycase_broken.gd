extends Node3D

@export var INTENSITY: float = 12.0
@export var punch_text: String = """SOMETHING
OPENED!!!"""
@export var popup_duration: float = 1.1
@export var rainbow_speed: float = 10.0

@onready var canvas: CanvasLayer = $CanvasLayer
@onready var label: Label = $CanvasLayer/Label

var _punched := false
var _tween: Tween

func _ready() -> void:
	label.visible = false
	label.pivot_offset = label.size * 0.5
	call_deferred("_explode")
	_show_punch_popup()

func punch(custom_text: String = "") -> void:
	if _punched:
		return
	_punched = true
	if custom_text != "":
		punch_text = custom_text
	

func _show_punch_popup() -> void:
	label.text = punch_text
	label.visible = true
	#label.scale = Vector2.ZERO
	label.modulate = Color.WHITE
	label.pivot_offset = label.size * 0.5

	#if _tween and _tween.is_valid():
		#_tween.kill()

	#_tween = create_tween()
	#_tween.set_parallel(false)

	# Pop in
	
	#_tween.tween_property(label, "scale", Vector2.ONE * 1.25, 0.12)\
		#.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	#_tween.tween_property(label, "scale", Vector2.ONE, 0.08)
	
	#
	label.visible = true
	

	# rainbow flash  pop out (parallel tween on label modulate)
	var rainbow := create_tween()
	var steps := maxi(1, int(popup_duration * rainbow_speed))
	var step_time := popup_duration / float(steps)
	for i in steps:
		var hue := fmod(float(i) / float(steps), 1.0)
		rainbow.tween_property(label, "modulate", Color.from_hsv(hue, 1.0, 1.0), step_time)

	#_tween.tween_interval(maxf(0.0, popup_duration - 0.35))
	#_tween.tween_property(label, "scale", Vector2.ZERO, 0.18)\
		#.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	#_tween.parallel().tween_property(label, "modulate:a", 0.0, 0.18)
	#_tween.tween_callback(func() -> void: label.visible = false)
	await get_tree().create_timer(1.0).timeout
	label.visible = false
	
	#other way

func _explode() -> void:
	for piece in get_children():
		if piece is RigidBody3D:
			var rb := piece as RigidBody3D
			rb.freeze = false
			rb.sleeping = false
			if rb.gravity_scale < 0.0:
				rb.gravity_scale = absf(rb.gravity_scale)

			var offset := Vector3.ZERO
			if rb.get_child_count() > 0 and rb.get_child(0) is Node3D:
				offset = (rb.get_child(0) as Node3D).position * 0.1

			var dir := rb.global_position - global_position
			if dir.length_squared() < 0.0001:
				dir = Vector3.UP
			else:
				dir = dir.normalized()

			rb.apply_impulse(dir * INTENSITY, offset)

	await get_tree().create_timer(10.0).timeout
	if is_inside_tree():
		for piece in get_children():
			if piece is RigidBody3D:
				piece.queue_free()
