extends Node

@export var player: CharacterBody3D
@export var camera: Camera3D
@export var left_hand: Node3D
@export var right_hand: Node3D
@export var pull_speed := 6.0
@export var climb_speed := 4.5
@export var dual_mult := 1.4
@export var fling_up := 18.0
@export var fling_back := 5.0
@export var jump_cd := 0.15
@export var fling_gravity_mult := 7.2
@export var fling_gravity_time := 0.45
#new chunk for climb air stuff (changes here)
@export var climb_air_boost := 0.85
# changes endd

#stamina
@export var climb_energy_per_sec := 18.0
#stamina

# block climbing/grappling on collision layer 11 (bit 10)
const NO_CLIMB_LAYER_BIT := 1 << 10
@export var block_climb_layer_11 := true
@export var climb_check_dist := 3.5

# grapple rig stuff
@export var grapple_body_scene: PackedScene
@export var grapple_anchor_texture: Texture2D
@export var grapple_anchor_pixel_size := 0.01
@export var grapple_marker: Node3D
@export_flags_3d_physics var grapple_stick_layers := 1
@export var grapple_throw_speed := 28.0
@export var grapple_throw_dist := 1.6
@export var grapple_pull_speed := 28.0
@export var grapple_pull_accel := 24.0
@export var grapple_hold_time := 15.0

#kill cooldown
signal grapple_charge_changed(kills: int, required: int, can_throw: bool)
@export var grapple_kills_required := 5
@export var hud_path: NodePath
var grapple_kills := 0
var can_throw_grapple := false

# runtime state, try not to touch unless yo debugging 
var active := false
var _h_prev := false # edge detector so h key throw acts like just-pressed even when swapped off sticker
var _jcd := 0.0; var _fling_t := 0.0
#new chunk for climb air stuff (changes here)
var _air_boost_t := 0.0
# changes endd
var _default_gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _g_body: RigidBody3D; var _g_anchor: Sprite3D
var _g_pt := Vector3.ZERO; var _g_norm := Vector3.UP
var _g_t := 0.0; var _g_locked := false

func _is_blocked_by_layer_11(obj: Object) -> bool:
	if not block_climb_layer_11 or not (obj is CollisionObject3D):
		return false
	return ((obj as CollisionObject3D).collision_layer & NO_CLIMB_LAYER_BIT) != 0

func _is_aiming_at_no_climb() -> bool:
	if not block_climb_layer_11 or not camera or not player:
		return false
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z * climb_check_dist)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	return _is_blocked_by_layer_11(hit.get("collider"))

func set_active(enabled: bool) -> void:
	active = enabled

	# 
	for h in [left_hand, right_hand]:
		if h: h.set_active(enabled)

func is_climbing() -> bool:
	if not player: return false
	# anchored grapple counts as climbing too so gravity le consistent consistent
	if _g_t > 0.0: return true
	return active and ((left_hand and left_hand.gripping) or (right_hand and right_hand.gripping))

func get_gravity_mult() -> float:
	# float once you reach anchor
	if _g_t > 0.0 and _g_locked: return 0.0
	return fling_gravity_mult if _fling_t > 0.0 else 1.0

#new chunk for climb air stuff (changes here)
func get_air_control_mult() -> float:
	return 2.0 if _air_boost_t > 0.0 else 1.0
# changes endd

func _clear_grapple() -> void:
	# kill the flying sticker and whatever markerry thing marks the hit
	_g_t = 0.0; _g_locked = false
	for n in [_g_body, _g_anchor]:
		if is_instance_valid(n): n.queue_free()
	_g_body = null; _g_anchor = null
	if grapple_marker: grapple_marker.visible = false

func _ready() -> void:
	# push initial state so the hud isnt lying on the first frame
	_emit_grapple_state()
	var hud := get_node_or_null(hud_path) if hud_path != NodePath() else null
	if hud and hud.has_method("bind_grapple_source"): hud.call("bind_grapple_source", self)

#enemy killed
func register_enemy_kill(amount := 1) -> void:
	if can_throw_grapple: return
	grapple_kills = mini(grapple_kills + amount, grapple_kills_required)
	can_throw_grapple = grapple_kills >= grapple_kills_required
	_emit_grapple_state()

func _emit_grapple_state() -> void:
	grapple_charge_changed.emit(grapple_kills, grapple_kills_required, can_throw_grapple)

func _on_body_hit(other: Node) -> void:
	# ignore self, layer 11, or random non stick layers
	if not is_instance_valid(_g_body) or other == player: return
	if _is_blocked_by_layer_11(other): return
	if not (other is CollisionObject3D) or (other.collision_layer & grapple_stick_layers) == 0: return
	_g_pt = _g_body.global_position
	# fake a surface normal from reverse velocity if it barely moved(???)
	_g_norm = -_g_body.linear_velocity.normalized() if _g_body.linear_velocity.length_squared() > 0.01 else Vector3.UP
	_g_body.queue_free(); _g_body = null; _g_t = grapple_hold_time
	var pos := _g_pt + _g_norm * 0.05
	if grapple_anchor_texture:
		# billboard sprite anchor
		var s := Sprite3D.new()
		s.texture = grapple_anchor_texture; s.pixel_size = grapple_anchor_pixel_size
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		get_tree().current_scene.add_child(s); s.global_position = pos; _g_anchor = s
	elif grapple_marker:
		grapple_marker.global_position = pos; grapple_marker.visible = true

func _throw_grapple() -> void:
	# throw the rigidbodtyy
	var dir := camera.project_ray_normal(get_viewport().get_visible_rect().size * 0.5)
	_g_body = grapple_body_scene.instantiate() as RigidBody3D
	_g_body.contact_monitor = true; _g_body.max_contacts_reported = 1
	_g_body.add_collision_exception_with(player); _g_body.body_entered.connect(_on_body_hit)
	get_tree().current_scene.add_child(_g_body)
	_g_body.global_position = player.global_position + Vector3.UP * 1.3 + Vector3(dir.x, 0.0, dir.z).normalized() * grapple_throw_dist
	_g_body.linear_velocity = dir * grapple_throw_speed + Vector3.UP * 3.0
	can_throw_grapple = false; grapple_kills = 0; _emit_grapple_state()

func _physics_process(delta: float) -> void:
	# tick timers even while swapped off the climbing weapon
	#new chunk for climb air stuff (changes here)
	_fling_t = maxf(0.0, _fling_t - delta); _jcd = maxf(0.0, _jcd - delta); _air_boost_t = maxf(0.0, _air_boost_t - delta)
	# changes endd

	if not player: return

	# only boost gravity after a wall-jump (compensating for player.gd's 1x gravity)
	var grapple_locked := _g_t > 0.0 and _g_locked
	if player.is_on_floor() or is_climbing() or grapple_locked:
		_fling_t = 0.0
	elif _fling_t > 0.0:
		var extra_mult := maxf(fling_gravity_mult - 1.0, 0.0)
		player.velocity.y -= _default_gravity * extra_mult * delta

	# allow grapple toggle/throw from g_grapple OR raw H even when switched to another gun
	var h_down := Input.is_key_pressed(KEY_H)
	var h_just := h_down and not _h_prev
	_h_prev = h_down
	if camera and (Input.is_action_just_pressed("g_grapple") or h_just):
		if is_instance_valid(_g_body) or _g_t > 0.0: _clear_grapple()
		elif grapple_body_scene and can_throw_grapple: _throw_grapple()

	# keep reeling the player in even if they swapped weapons mid-flight
	if _g_t > 0.0:
		_g_t = maxf(0.0, _g_t - delta)
		if _g_t == 0.0: _clear_grapple(); return
		var anchor := _g_anchor.global_position if is_instance_valid(_g_anchor) else (_g_pt + _g_norm * 0.05)
		var off := (anchor + _g_norm * 1.1) - (player.global_position + Vector3.UP * 1.1)
		_g_locked = off.length() <= 1.25
		var target := Vector3.ZERO if _g_locked else off.normalized() * minf(grapple_pull_speed * 1.6, grapple_pull_speed + off.length() * 1.4)
		player.velocity = player.velocity.lerp(target, minf(1.0, delta * grapple_pull_accel)); return

	# everything below needs the climbing setup actually active
	if not active or not camera: return
	if is_climbing() and _jcd <= 0.0 and Input.is_action_just_pressed("jump"):
		# drop both hands and launch off the wall
		var jump_norm := Vector3.ZERO; var hands := 0
		for h in [left_hand, right_hand]:
			if h and h.gripping:
				jump_norm += h.hold_normal; hands += 1; if h.has_method("force_reset"): h.force_reset()
		jump_norm = jump_norm.normalized() if jump_norm.length_squared() > 0.0001 else -camera.global_transform.basis.z
		#new chunk for climb air stuff (changes here)
		_jcd = jump_cd; _fling_t = fling_gravity_time; _air_boost_t = climb_air_boost
		# changes endd
		player.velocity = Vector3(jump_norm.x * fling_back, fling_up * (dual_mult if hands == 2 else 1.0), jump_norm.z * fling_back); return

	#stamina
	var exhausted := player.has_method("is_exhausted") and bool(player.call("is_exhausted"))
	#stamina

	# poll left/right hand inputs
	var aim_blocked := _is_aiming_at_no_climb()
	for a in [["climb_left", left_hand], ["climb_right", right_hand]]:
		var h = a[1]
		if not h or _jcd > 0.0: continue
		if Input.is_action_just_released(a[0]): h.release()
		#stamina
		elif not exhausted and not h.gripping and Input.is_action_pressed(a[0]) and not aim_blocked: h.try_grab(camera, player.get_rid())
		#stamina
		if h.gripping and _is_blocked_by_layer_11(h.get("hold_collider")):
			if h.has_method("force_reset"): h.force_reset()
			else: h.release()

	if not is_climbing(): return

	#stamina
	if climb_energy_per_sec > 0.0 and player.has_method("try_consume_energy"):
		if not bool(player.call("try_consume_energy", climb_energy_per_sec * delta)):
			for h in [left_hand, right_hand]:
				if h and h.gripping:
					if h.has_method("force_reset"): h.force_reset()
					else: h.release()
			return
	#stamina

	# average held points/normals and cancel velocity pushing straight into the wall
	var pt := Vector3.ZERO; var norm := Vector3.ZERO; var n := 0
	for h in [left_hand, right_hand]:
		if h and h.gripping: pt += h.hold_point + h.hold_normal * 0.15; norm += h.hold_normal; n += 1
	pt /= n; norm = norm.normalized() if norm.length_squared() > 0.0001 else Vector3.UP
	var mult := dual_mult if n == 2 else 1.0
	var move := Input.get_vector("left", "right", "down", "up")
	var right := Vector3(camera.global_transform.basis.x.x, 0.0, camera.global_transform.basis.x.z).normalized()
	var vel := (pt - (player.global_position + Vector3.UP * 1.1)) * pull_speed * mult + Vector3(right.x * move.x * climb_speed, move.y * climb_speed * mult, right.z * move.x * climb_speed)
	var into := vel.dot(-norm)
	if into > 0.0 and player.is_on_wall(): vel += norm * into
	player.velocity = player.velocity.lerp(vel, delta * 12.0)
