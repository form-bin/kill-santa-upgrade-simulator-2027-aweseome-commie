extends CanvasLayer

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta):
	visible = not get_tree().paused
