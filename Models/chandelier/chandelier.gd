extends Node3D

signal dropped(chandelier: Node3D)
signal hit_button(body: Node3D, target: Node3D)

@export var rigid_body_scene: PackedScene
@export var button_target: Node3D
@export var chandelier_mesh: Node3D
@export var punch_area: Area3D
@export var pivot_offset := Vector3(0.0, 1.5, 0.0) # local Y up to the ceiling/chain mount
@export var sway_angle_deg := 4.0
@export var sway_speed := 1.8
@export var fall_impulse := 2.0

var _fallen := false
var _triggered := false
var _t := 0.0
var _pivot := Node3D.new()
var _base_pivot_rot := Vector3.ZERO

func _ready() -> void:
	if not chandelier_mesh:
		chandelier_mesh = get_node_or_null("chandelier") as Node3D
	if not punch_area:
		punch_area = get_node_or_null("Area3D") as Area3D

	add_child(_pivot)
	_pivot.position = pivot_offset
	_base_pivot_rot = _pivot.rotation

	if chandelier_mesh:
		var old_xform: Transform3D = chandelier_mesh.global_transform
		chandelier_mesh.get_parent().remove_child(chandelier_mesh)
		_pivot.add_child(chandelier_mesh)
		chandelier_mesh.global_transform = old_xform
		chandelier_mesh.position -= pivot_offset

func _process(delta: float) -> void:
	if _fallen:
		return
	_t += delta
	_pivot.rotation = _base_pivot_rot + Vector3(0.0, 0.0, deg_to_rad(sway_angle_deg) * sin(_t * sway_speed))

func punch() -> void:
	if _fallen or not rigid_body_scene:
		return

	var inst := rigid_body_scene.instantiate()
	var body := inst as RigidBody3D
	if not body and inst:
		body = _find_rigid_body(inst)

	if not body:
		push_warning("rigid_body_scene has no RigidBody3D")
		if inst:
			inst.queue_free()
		return

	_fallen = true

	_pivot.rotation = _base_pivot_rot
	_pivot.visible = false
	_pivot.process_mode = Node.PROCESS_MODE_DISABLED
	if punch_area:
		punch_area.set_deferred("monitoring", false)
		punch_area.set_deferred("monitorable", false)

	var spawn_xform := chandelier_mesh.global_transform if chandelier_mesh else global_transform
	var parent := get_parent()
	if inst != body:
		parent.add_child(inst)
		inst.global_transform = spawn_xform
	else:
		parent.add_child(body)
		body.global_transform = spawn_xform

	body.add_to_group("chandelier")
	body.contact_monitor = true
	body.max_contacts_reported = maxi(body.max_contacts_reported, 2)
	body.freeze = false
	body.sleeping = false
	body.apply_central_impulse(Vector3.DOWN * fall_impulse)
	body.body_entered.connect(_on_body_hit.bind(body))
	dropped.emit(self)

func _find_rigid_body(node: Node) -> RigidBody3D:
	for child in node.get_children():
		if child is RigidBody3D:
			return child as RigidBody3D
		var nested := _find_rigid_body(child)
		if nested:
			return nested
	return null

func _on_body_hit(other: Node, body: RigidBody3D) -> void:
	if _triggered or not (other is Node3D):
		return
	var target: Node3D = null
	if button_target and (other == button_target or button_target.is_ancestor_of(other)):
		target = button_target
	elif other.is_in_group("button"):
		target = other
	elif other.get_parent() and other.get_parent().is_in_group("button"):
		target = other.get_parent()

	if not target:
		return

	_triggered = true
	if target.has_method("chandelierpunch"):
		target.chandelierpunch()
	hit_button.emit(body, target)
