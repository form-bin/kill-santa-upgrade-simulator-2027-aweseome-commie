extends HSlider

@onready var number = $Label

# sets the sensitivity 
func _ready():
	min_value = 0.001
	max_value = 0.01
	step = 0.0001
	value = Settings.look_sensitivity
	value_changed.connect(_on_value_changed)
	update_number()

 # actually changes the global var
func _on_value_changed(new_value):
	Settings.look_sensitivity = new_value
	update_number()

func update_number():
	number.text = "%.1f" % (value * 1000)
