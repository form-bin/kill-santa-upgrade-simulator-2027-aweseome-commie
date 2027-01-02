extends Node3D

@export var buttons: Array[Node3D] = []
@export var doors: Array[Node3D] = []

func _ready() -> void:
	var count := mini(buttons.size(), doors.size())
	for i in range(count):
		var btn := buttons[i]
		var door := doors[i]
		if btn and door and btn.has_signal("broken") and door.has_method("open_door"):
			btn.broken.connect(func(_b: Node3D) -> void:
				door.open_door()
			)
