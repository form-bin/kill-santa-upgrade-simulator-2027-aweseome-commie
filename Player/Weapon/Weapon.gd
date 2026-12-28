class_name Weapon
extends Resource

@export var id: StringName = &""
@export var weapon_name: String = ""
@export var viewmodel_scene: PackedScene     # Your Node3D rig / weapon scene
@export var frames: SpriteFrames             # Optional Doom-style HUD sprite frames

@export_group("Ballistics")
@export var damage: int = 20
@export var pellets: int = 1
@export var spread: float = 0.03
@export var fire_rate: float = 0.45
@export var ammo_cost: int = 1
@export var range_meters: float = 100.0

@export_group("Audio & Kick")
@export var fire_sfx: AudioStream
@export var empty_sfx: AudioStream
@export var recoil_kick: float = 0.08
