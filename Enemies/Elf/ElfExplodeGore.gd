extends Node3D

@export var INTENSITY:float = 12.0;

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	#change later idk man
	_explode()
	
	

func _explode() -> void: 
	for pieces:RigidBody3D in self.get_children():
		pieces.apply_impulse( pieces.get_child(0).position *INTENSITY, self.global_position );
	
	
	await get_tree().create_timer(10).timeout;
	queue_free();

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
