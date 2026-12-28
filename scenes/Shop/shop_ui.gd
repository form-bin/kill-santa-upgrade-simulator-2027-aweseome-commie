extends Control

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	$VBoxContainer/SpeedButton.pressed.connect(buy_speed)
	$VBoxContainer/HealthButton.pressed.connect(buy_health)
	$VBoxContainer/DamageButton.pressed.connect(buy_damage)
	$VBoxContainer/GoagainButton.pressed.connect(leave)

func _process(_delta):
	$VBoxContainer/MoneyLabel.text = "Money: %d" % Globalplayervars.money

func spend(price):
	if Globalplayervars.money < price:
		return false
	Globalplayervars.money -= price
	return true
func buy_health():
	if spend(3):
		Globalplayervars.max_health += 25

func buy_speed():
	if spend(5):
		Globalplayervars.speed_bonus += 0.5

func buy_damage():
	if spend(7):
		Globalplayervars.damange_bonus += 0.5

func leave():
	get_tree().change_scene_to_file("res://scenes/Testmain.tscn")
