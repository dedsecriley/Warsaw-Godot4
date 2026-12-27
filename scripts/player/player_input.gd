extends Node
class_name PlayerInput

## Separates raw device polling (keyboard/mouse/gamepad) from movement simulation.

var enabled: bool = true
var mouse_sensitivity: float = 0.0028
var controller_sensitivity: float = 2.4
var invert_y: bool = false

var _pending_mouse_delta: Vector2 = Vector2.ZERO
var _queued_jump: bool = false
var _queued_dodge: bool = false
var _queued_crouch_toggle: bool = false
var _queued_interact: bool = false
var _queued_attack: bool = false
var _queued_heavy_attack: bool = false
var _queued_shoulder_switch: bool = false
var _queued_weapon_slot: int = 0
var _queued_quick_save: bool = false
var _queued_quick_load: bool = false

func feed_event(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_pending_mouse_delta += event.relative
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		else:
			_queued_attack = true
	elif event.is_action_pressed("jump"):
		_queued_jump = true
	elif event.is_action_pressed("dodge"):
		_queued_dodge = true
	elif event.is_action_pressed("crouch"):
		_queued_crouch_toggle = true
	elif event.is_action_pressed("interact"):
		_queued_interact = true
	elif event.is_action_pressed("attack"):
		_queued_attack = true
	elif event.is_action_pressed("heavy_attack"):
		_queued_heavy_attack = true
	elif event.is_action_pressed("switch_shoulder"):
		_queued_shoulder_switch = true
	elif event.is_action_pressed("weapon_1"):
		_queued_weapon_slot = 1
	elif event.is_action_pressed("weapon_2"):
		_queued_weapon_slot = 2
	elif event.is_action_pressed("weapon_3"):
		_queued_weapon_slot = 3
	elif event.is_action_pressed("quick_save"):
		_queued_quick_save = true
	elif event.is_action_pressed("quick_load"):
		_queued_quick_load = true

func sample_frame(delta: float) -> Dictionary:
	if not enabled:
		_clear_queued()
		return {
			"move_vec": Vector2.ZERO,
			"look_delta": Vector2.ZERO,
			"sprint_held": false,
			"aim_held": false,
			"guard_held": false,
			"jump_pressed": false,
			"dodge_pressed": false,
			"crouch_toggled": false,
			"interact_pressed": false,
			"attack_pressed": false,
			"heavy_attack_pressed": false,
			"switch_shoulder_pressed": false,
			"weapon_slot": 0,
			"quick_save_pressed": false,
			"quick_load_pressed": false,
		}

	var move_x := Input.get_axis("move_left", "move_right")
	var move_z := Input.get_axis("move_forward", "move_back")
	var move_vec := Vector2(move_x, move_z)
	if move_vec.length() > 1.0:
		move_vec = move_vec.normalized()

	# Combine mouse delta with right-stick gamepad look
	var look := _pending_mouse_delta * mouse_sensitivity
	var stick_x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var stick_y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(stick_x) > 0.15:
		look.x += stick_x * controller_sensitivity * delta
	if absf(stick_y) > 0.15:
		look.y += stick_y * controller_sensitivity * delta
	if invert_y:
		look.y = -look.y

	var snapshot := {
		"move_vec": move_vec,
		"look_delta": look,
		"sprint_held": Input.is_action_pressed("sprint"),
		"aim_held": Input.is_action_pressed("aim"),
		"guard_held": Input.is_action_pressed("guard"),
		"jump_pressed": _queued_jump or Input.is_action_just_pressed("jump"),
		"dodge_pressed": _queued_dodge,
		"crouch_toggled": _queued_crouch_toggle,
		"interact_pressed": _queued_interact,
		"attack_pressed": _queued_attack,
		"heavy_attack_pressed": _queued_heavy_attack,
		"switch_shoulder_pressed": _queued_shoulder_switch,
		"weapon_slot": _queued_weapon_slot,
		"quick_save_pressed": _queued_quick_save,
		"quick_load_pressed": _queued_quick_load,
	}
	_clear_queued()
	return snapshot

func _clear_queued() -> void:
	_pending_mouse_delta = Vector2.ZERO
	_queued_jump = false
	_queued_dodge = false
	_queued_crouch_toggle = false
	_queued_interact = false
	_queued_attack = false
	_queued_heavy_attack = false
	_queued_shoulder_switch = false
	_queued_weapon_slot = 0
	_queued_quick_save = false
	_queued_quick_load = false
