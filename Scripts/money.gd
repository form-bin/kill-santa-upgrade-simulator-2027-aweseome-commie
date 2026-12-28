extends Node3D

@export var amount = 1

func _ready():
	$Area3D.body_entered.connect(_on_body_entered) #ayo sus 😳 doing what to his body??!!
	
func _on_body_entered(body):
	if body.is_in_group("player"):
		Globalplayervars.money += amount
		queue_free()
