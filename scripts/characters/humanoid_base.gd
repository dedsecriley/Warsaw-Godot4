extends CharacterBody3D
class_name HumanoidBase

## Reusable 3D Humanoid Foundation for both NPCs (Police, Civilians, Crew) and Protagonist variants.

const WilhelmAnimatorScript = preload("res://scripts/player/wilhelm_animator.gd")

@export var model_scene_path: String = "res://assets/factory/characters/PoliceOfficer_CR.glb"
@export var display_name: String = "NPC"
@export var faction_group: StringName = &"civilian"

var animator: Node3D
var health: float = 100.0
var _collider: CollisionShape3D

func _init() -> void:
	collision_layer = 4 # Layer 3: npc
	collision_mask = 1 | 2 | 4 | 8 | 16
	floor_max_angle = deg_to_rad(45.0)
	floor_snap_length = 0.3

	_collider = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.8
	_collider.shape = cap
	_collider.position = Vector3(0.0, 0.9, 0.0)
	add_child(_collider)

	animator = WilhelmAnimatorScript.new()
	add_child(animator)

func _ready() -> void:
	load_character_model(model_scene_path)

func load_character_model(path: String) -> bool:
	model_scene_path = path
	if animator.model_root == null:
		return animator.setup_character(path)
	return true
