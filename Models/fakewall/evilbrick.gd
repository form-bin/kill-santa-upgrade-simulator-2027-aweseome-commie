extends Node3D

signal broken(button: Node3D)

@export var broken_debris_scene: PackedScene
@export var spawn_parent: Node3D # optional; defaults to get_parent()
@export var spawn_point: Node3D # optional; defaults to self
@export var debris_y_offset := 0.0 # shifts along local Y in origin_xform space
@export var sfx_break: AudioStreamPlayer3D # optional

var _is_broken := false

func die() -> void:
	if _is_broken:
		return
	_is_broken = true
	print("broke")

	var origin_xform := spawn_point.global_transform if spawn_point else global_transform
	var parent := spawn_parent if spawn_parent else get_parent()

	_spawn_broken_debris(parent, origin_xform)
	_play_break_sfx(parent, origin_xform)

	broken.emit(self)
	queue_free()

func _spawn_broken_debris(parent: Node, origin_xform: Transform3D) -> void:
	if not broken_debris_scene or not parent:
		return

	var replacement := broken_debris_scene.instantiate()
	parent.add_child(replacement)

	if replacement is Node3D:
		var offset_xform := origin_xform * Transform3D(Basis.IDENTITY, Vector3(0.0, debris_y_offset, 0.0))
		replacement.global_transform = offset_xform

func _play_break_sfx(parent: Node, origin_xform: Transform3D) -> void:
	if sfx_break and sfx_break.stream:
		var player := AudioStreamPlayer3D.new()
		player.stream = sfx_break.stream
		player.bus = sfx_break.bus
		parent.add_child(player)
		player.global_transform = origin_xform
		player.play()
		player.finished.connect(player.queue_free)

	for node_name in ["AudioStreamPlayer", "AudioStreamPlayer2", "AudioStreamPlayer3"]:
		var existing := get_node_or_null(node_name)
		if existing and existing.has_method("play"):
			existing.play()
