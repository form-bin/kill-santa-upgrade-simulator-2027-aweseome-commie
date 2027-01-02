extends Node3D

@export var ammo_amount := 12
@export var glow := true
@export var audio_player: AudioStreamPlayer3D

@onready var area: Area3D = $Area3D
@onready var light: OmniLight3D = $OmniLight3D
@onready var sprite: AnimatedSprite3D = $AnimatedSprite3D

var base_y := 0.0
var _collected := false

func _ready() -> void:
	light.visible = glow
	base_y = sprite.position.y
	sprite.play()
	area.body_entered.connect(_on_body_entered)

func _process(_delta: float) -> void:
	sprite.position.y = base_y + sin(Time.get_ticks_msec() * 0.004) * 0.15

func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.is_in_group("player"):
		return

	var wm := body.get_node_or_null("Head/Camera3D/WeaponManager")
	if wm == null or not wm.has_method("current_weapon"):
		return

	var weapon = _find_ammo_weapon(wm)
	if weapon == null:
		return

	_collected = true
	if weapon.has_method("add_ammo"):
		weapon.add_ammo(ammo_amount)
	else:
		weapon.ammo += ammo_amount

	area.set_deferred("monitoring", false)
	visible = false

	if audio_player and audio_player.stream:
		audio_player.play()
		await audio_player.finished
	queue_free()

func _find_ammo_weapon(wm: Node) -> Node:
	var current = wm.current_weapon()
	if _has_ammo(current):
		return current

	# Fallback if currently holding a non-ammo weapon like IcePick
	if "weapons" in wm:
		for w in wm.weapons:
			if _has_ammo(w):
				return w
	return null

func _has_ammo(w) -> bool:
	return w != null and (w.has_method("add_ammo") or "ammo" in w)
