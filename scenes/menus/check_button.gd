extends CheckButton

# Called when the node enters the scene tree for the first time.
func _ready():
	button_pressed = Settings.jump_sound
	toggled.connect(_on_toggled)

func _on_toggled(is_on):
	Settings.jump_sound = is_on
