extends Node3D

@export var starts_open := false
@export var open: AnimatedSprite3D
@export var closed: AnimatedSprite3D
@export var collision: StaticBody3D




# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$closed.play("default")

func open_door() -> void:
	$StaticBody3D/CollisionShape3D.disabled = true
	$closed.visible = false
	$open.visible = true
	$open.play("default")




# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
