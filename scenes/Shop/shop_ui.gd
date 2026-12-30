extends Control

@export var list: VBoxContainer
@export var price_label: Label
@export var money_label: Label
@export var growth = 1.5

# stat = variable name in globalplayervars.gd, amount = how much each purchase adds
var upgrades = {
	"Speed": {"price": 5, "stat": "speed_bonus", "amount": 0.5},
	"Health": {"price": 3, "stat": "max_health", "amount": 25},
	"Damage": {"price": 8, "stat": "damage_bonus", "amount": 5},
	"Time": {"price": 10, "stat": "time_limit", "amount": 5},
}

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	for item in upgrades:
		var button = list.get_node(item + "Button")
		button.pressed.connect(buy.bind(item))
		button.mouse_entered.connect(show_price.bind(item))
		button.mouse_exited.connect(price_label.set_text.bind(""))
	list.get_node("LeaveButton").pressed.connect(leave)
	price_label.text = ""
	update_money()

func get_price(item):
	return ceili(upgrades[item].price * pow(growth, Globalplayervars.levels.get(item, 0)))

func show_price(item):
	price_label.text = "Price: %d" % get_price(item)

func update_money():
	money_label.text = "Money: %d" % Globalplayervars.money

func buy(item):
	var cost = get_price(item)
	if Globalplayervars.money < cost:
		return
	Globalplayervars.money -= cost

	var stat = upgrades[item].stat
	Globalplayervars.set(stat, Globalplayervars.get(stat) + upgrades[item].amount)
	Globalplayervars.levels[item] = Globalplayervars.levels.get(item, 0) + 1

	update_money()
	show_price(item)

func leave():
	get_tree().change_scene_to_file("res://scenes/Testmain.tscn")
