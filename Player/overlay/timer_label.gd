extends Label

@export var timer: Timer

@export var spin: float = 1.5
@export var sway: float = 12.0 # Degrees; set to 0.0 if you want a full spin instead
@export var sway_speed: float = 3.0

var dead := false


var _spin_clock: float = 0.0

const WORDS := {
	0: "None.",
	1: "NONE.",
	2: "ONE",
	3: "Two",
	4: "Three",
	5: "Four!",
	6: "Five",
	7: "Six",
	8: "seven",
	9: "Eight",
	10: "Nine",
	11: "Ten",
}

const OUTLINE_PALETTE: Array[Color] = [
	Color("ff1f1bff"),
	Color("00ff44ff"),
	# Color("007cebff"),
]

@export var cycle_speed: float = 2.8

var _color_clock: float = 0.0

func _process(delta: float) -> void:
	
	if dead:
		return
	
	if timer == null:
		text = "--"
		return

	var current_seconds: int
	if timer.is_stopped():
		current_seconds = ceili(GlobalTimer.round_duration)
	else:
		current_seconds = ceili(timer.time_left)

	text = WORDS.get(current_seconds, str(current_seconds))

	_update_outline_color(delta)
	_update_rotation(delta)

func _update_rotation(delta: float) -> void:
	pivot_offset = size * 0.5
	_spin_clock += delta

	if sway != 0.0:
		rotation = deg_to_rad(sway) * sin(_spin_clock * sway_speed)
	else:
		rotation = fmod(rotation + spin * delta, TAU)

func _update_outline_color(delta: float) -> void:
	_color_clock += delta * cycle_speed
	var count := OUTLINE_PALETTE.size()
	if count == 0:
		return
	var idx_a := int(floor(_color_clock)) % count
	var idx_b := (idx_a + 1) % count
	var t: float = _color_clock - floor(_color_clock)

	var blended := OUTLINE_PALETTE[idx_a].lerp(OUTLINE_PALETTE[idx_b], t)

	if label_settings != null:
		label_settings.outline_color = blended
	else:
		add_theme_color_override("font_outline_color", blended)
