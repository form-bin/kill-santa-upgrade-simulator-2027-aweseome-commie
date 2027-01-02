@tool
extends CanvasLayer

@export_range(0.0, 1.0, 0.01) var preview_stamina := 1.0:
	set(value):
		preview_stamina = value
		if needle_pivot:
			needle_pivot.queue_redraw()

@export var smoothing := 14.0
@export var pivot_uv := Vector2(0.54, 0.81)

@export var min_angle_deg := -80.0
@export var max_angle_deg := 80.0

@export var invert_stamina_needle := false # true: 0 stamina = max_angle_deg, 1 = min_angle_deg
@export var stamina_needle_color := Color(0.25, 0.9, 0.45, 1.0)
@export var exhausted_needle_color := Color(1.0, 0.145, 0.1, 1.0)
@export var exhausted_jitter_boost := 2.5

@export var jitter_enabled := true
@export var jitter_amount_deg := 2.2
@export var jitter_speed := 28.0
@export var jitter_max_scale := 2.0

@export var needle_pivot: Control
@export var exhausted_label: Label
@export var super_exhausted_container: Control
@export var super_exhausted_sprite: AnimatedSprite2D
@export var super_exhausted_anim := "default"
@export var hide_label_when_super_exhausted := true

var _player: CharacterBody3D
var _fist: Node
var _has_live_stamina := false
var _target_stamina_ratio := 1.0
var _display_stamina_ratio := 1.0
var _exhausted := false
var _super_exhausted := false
var _jitter_time := 0.0
var _jitter_seed := 0.0

func _ready() -> void:
	visible = true
	_jitter_seed = randf_range(0.0, 100.0)
	if needle_pivot == null:
		needle_pivot = get_node_or_null("SpeedLabel/VBoxContainer/TextureRect/needlePivot") as Control
	_connect_draw()
	if not Engine.is_editor_hint():
		_try_connect_player()
		_find_fist()
	_sync_exhaust_ui()

func _try_connect_player() -> void:
	var p := get_parent() as CharacterBody3D
	if p == null:
		p = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if p == null:
		return
	_player = p

	var cb := Callable(self, "_on_energy_updated")
	if _player.has_signal("energy_updated") and not _player.energy_updated.is_connected(cb):
		_player.energy_updated.connect(cb)

func _find_fist() -> void:
	if _player == null:
		return
	_fist = _player.find_child("fist", true, false)
	if _fist == null:
		_fist = _player.find_child("Fist", true, false)

func _connect_draw() -> void:
	if needle_pivot and not needle_pivot.draw.is_connected(_on_needle_draw):
		needle_pivot.draw.connect(_on_needle_draw)
		needle_pivot.queue_redraw()

func _on_energy_updated(ratio: float, exhausted: bool) -> void:
	_has_live_stamina = true
	_exhausted = exhausted
	var clamped := clampf(ratio, 0.0, 1.0)
	_target_stamina_ratio = (1.0 - clamped) if invert_stamina_needle else clamped
	_sync_exhaust_ui()

func _sync_exhaust_ui() -> void:
	if Engine.is_editor_hint():
		return

	# Default exhausted state now counts as super exhausted
	var show_super := _exhausted or _super_exhausted

	if super_exhausted_container:
		super_exhausted_container.visible = show_super

	if super_exhausted_sprite:
		super_exhausted_sprite.visible = show_super
		if show_super:
			if super_exhausted_sprite.sprite_frames and super_exhausted_sprite.sprite_frames.has_animation(super_exhausted_anim):
				if super_exhausted_sprite.animation != super_exhausted_anim or not super_exhausted_sprite.is_playing():
					super_exhausted_sprite.play(super_exhausted_anim)
			elif not super_exhausted_sprite.is_playing():
				super_exhausted_sprite.play()
		else:
			super_exhausted_sprite.stop()

	if exhausted_label:
		if show_super and hide_label_when_super_exhausted:
			exhausted_label.visible = false
		else:
			exhausted_label.visible = _exhausted

func _process(delta: float) -> void:
	_connect_draw()
	if not needle_pivot:
		return

	if Engine.is_editor_hint():
		_display_stamina_ratio = preview_stamina
	else:
		if _player == null:
			_try_connect_player()
		if _fist == null and _player != null:
			_find_fist()

		var next_exhausted := _exhausted
		if _player != null and _player.has_method("is_exhausted"):
			next_exhausted = bool(_player.call("is_exhausted"))

		var next_super := false
		if _fist != null and "_overheated" in _fist:
			next_super = bool(_fist.get("_overheated"))

		if next_exhausted != _exhausted or next_super != _super_exhausted:
			_exhausted = next_exhausted
			_super_exhausted = next_super
			_sync_exhaust_ui()

		if _has_live_stamina:
			_display_stamina_ratio = lerpf(_display_stamina_ratio, _target_stamina_ratio, 1.0 - exp(-smoothing * delta))
		elif _player != null and "energy" in _player and "max_energy" in _player:
			var max_e := maxf(float(_player.get("max_energy")), 0.001)
			var ratio := clampf(float(_player.get("energy")) / max_e, 0.0, 1.0)
			var mapped := (1.0 - ratio) if invert_stamina_needle else ratio
			_display_stamina_ratio = lerpf(_display_stamina_ratio, mapped, 1.0 - exp(-smoothing * delta))

	if jitter_enabled:
		_jitter_time += delta * jitter_speed

	needle_pivot.queue_redraw()

func _compute_jitter_deg() -> float:
	if not jitter_enabled or jitter_amount_deg <= 0.0:
		return 0.0
	var wave := (
		sin(_jitter_time * 1.0 + _jitter_seed) * 0.55
		+ sin(_jitter_time * 2.37 + _jitter_seed * 1.7) * 0.30
		+ cos(_jitter_time * 4.91 + _jitter_seed * 0.4) * 0.15
	)
	var depletion := 1.0 - clampf(_display_stamina_ratio, 0.0, 1.0)
	var scale := exhausted_jitter_boost if (_exhausted or _super_exhausted) else lerpf(0.15, jitter_max_scale, depletion)
	return wave * jitter_amount_deg * scale

func _on_needle_draw() -> void:
	if not needle_pivot:
		return
	var s := needle_pivot.size
	if s == Vector2.ZERO:
		s = Vector2(400.0, 300.0)

	var pivot := Vector2(s.x * pivot_uv.x, s.y * pivot_uv.y)
	var base_angle_deg := lerpf(min_angle_deg, max_angle_deg, clampf(_display_stamina_ratio, 0.0, 1.0))
	var final_angle_deg := clampf(base_angle_deg + _compute_jitter_deg(), min_angle_deg, max_angle_deg)
	var angle := deg_to_rad(final_angle_deg)

	var length := minf(s.x, s.y) * 0.42
	var tip := pivot + Vector2(sin(angle), -cos(angle)) * length

	var line_color := exhausted_needle_color if (_exhausted or _super_exhausted) else stamina_needle_color
	needle_pivot.draw_line(pivot, tip, line_color, 6.0, true)
	needle_pivot.draw_circle(pivot, 8.0, Color.BLACK)
