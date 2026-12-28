extends CanvasLayer

@export var default_wipe_shader: Shader = preload("res://Transitions/transition_3.gdshader")
@onready var wipe_rect: TextureRect = $TextureRect

var _busy := false
var _snapshot_tex: ImageTexture

func change_scene_wipe(path: String, duration := 1.1, shader: Shader = null) -> void:
	if _busy:
		return
	if wipe_rect == null:
		push_error("Transition: TextureRect not found.")
		return

	var mat := wipe_rect.material as ShaderMaterial
	if mat == null:
		push_error("Transition: TextureRect is missing a ShaderMaterial.")
		return

	_busy = true

	var active_shader := shader if shader != null else default_wipe_shader
	if active_shader != null:
		mat.shader = active_shader

	var img := get_viewport().get_texture().get_image()
	if _snapshot_tex == null:
		_snapshot_tex = ImageTexture.create_from_image(img)
	else:
		_snapshot_tex.update(img)

	wipe_rect.texture = _snapshot_tex
	mat.set_shader_parameter("progress", 0.0)

	wipe_rect.visible = true
	wipe_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame

	var tween := create_tween().set_ignore_time_scale().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, duration)
	await tween.finished

	wipe_rect.visible = false
	wipe_rect.texture = null
	wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
