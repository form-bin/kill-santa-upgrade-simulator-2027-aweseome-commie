extends Area3D

@export var color_rect: ColorRect
@export var fade_duration := 0.2
@export var capture_interval := 0.08 # ~12.5 echo snaps/sec max, zero work when idle
@export var echo_scale := 0.25 # quarter-res cuts readback/upload bandwidth ~16x

var _had_enemies := false
var _tween: Tween
var _mat: ShaderMaterial
var _timer := 0.0
var _ring: Array[ImageTexture] = []
var _idx := 0
var _busy := false

func _ready() -> void:
	if Engine.is_editor_hint() or not color_rect:
		return
	_mat = color_rect.material as ShaderMaterial
	if _mat:
		_mat.set_shader_parameter("fade", 0.0)
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	color_rect.show()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var has_enemies := get_overlapping_bodies().any(func(b): return is_instance_valid(b) and b.is_in_group("enemy"))
	if has_enemies != _had_enemies:
		_had_enemies = has_enemies
		if _tween and _tween.is_valid():
			_tween.kill()
		if _mat:
			_tween = create_tween()
			_tween.tween_property(_mat, "shader_parameter/fade", 1.0 if has_enemies else 0.0, fade_duration)

	if not _mat or (not has_enemies and _get_fade() <= 0.01):
		_timer = 0.0
		return

	_timer += delta
	if _timer >= capture_interval and not _busy:
		_timer = 0.0
		_capture_async()

func _get_fade() -> float:
	return float(_mat.get_shader_parameter("fade")) if _mat else 0.0

func _capture_async() -> void:
	_busy = true
	var img := get_viewport().get_texture().get_image()
	if img and not img.is_empty():
		var w := maxi(1, int(img.get_width() * echo_scale))
		var h := maxi(1, int(img.get_height() * echo_scale))
		img.resize(w, h, Image.INTERPOLATE_NEAREST)

		if _ring.size() < 2:
			_ring.append(ImageTexture.create_from_image(img))
			_ring.append(ImageTexture.create_from_image(img))
		else:
			_ring[_idx].update(img)

		var near_tex := _ring[_idx]
		var far_tex := _ring[(_idx + 1) % _ring.size()]
		_idx = (_idx + 1) % _ring.size()

		_mat.set_shader_parameter("echo_near", near_tex)
		_mat.set_shader_parameter("echo_far", far_tex)
	_busy = false
