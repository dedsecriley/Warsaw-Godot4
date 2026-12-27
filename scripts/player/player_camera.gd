extends Node3D
class_name PlayerCameraRig

## Smooth third-person follow camera with SpringArm3D collision avoidance,
## shoulder switching, aim zoom, cinematic blending, and accessible camera shake.

const NORMAL_ARM_LENGTH := 5.2
const AIM_ARM_LENGTH := 2.35
const NORMAL_SHOULDER_X := 0.55
const AIM_SHOULDER_X := 0.78
const STAND_HEIGHT := 1.62
const CROUCH_HEIGHT := 1.12

var yaw: float = 0.0
var pitch: float = -0.24
var base_fov: float = 65.0
var aim_fov: float = 46.0
var shoulder_side: float = 1.0 # +1 right shoulder, -1 left shoulder
var is_aiming: bool = false
var is_crouching: bool = false

# Accessibility-controlled camera shake
var camera_shake_enabled: bool = true
var shake_intensity: float = 1.0
var _shake_trauma: float = 0.0
var _shake_time: float = 0.0

# Cinematic transition override
var _cinematic_active: bool = false
var _cinematic_target_xform: Transform3D = Transform3D.IDENTITY
var _cinematic_target_fov: float = 55.0
var _cinematic_blend_speed: float = 4.0

var _pivot: Node3D
var _shoulder_offset: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D

func _init() -> void:
	name = "PlayerCameraRig"
	_pivot = Node3D.new()
	_pivot.name = "CameraPivot"
	_pivot.position = Vector3(0.0, STAND_HEIGHT, 0.0)
	add_child(_pivot)

	_shoulder_offset = Node3D.new()
	_shoulder_offset.name = "ShoulderOffset"
	_shoulder_offset.position = Vector3(NORMAL_SHOULDER_X, 0.0, 0.0)
	_pivot.add_child(_shoulder_offset)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "SpringArm3D"
	_spring_arm.spring_length = NORMAL_ARM_LENGTH
	_spring_arm.margin = 0.35
	# Collide against Layer 1 (world_static) and Layer 4 (vehicle) to prevent obstruction
	_spring_arm.collision_mask = 1 | 8
	_shoulder_offset.add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.name = "GameplayCamera"
	_camera.fov = base_fov
	_camera.near = 0.1
	_camera.far = 450.0
	_spring_arm.add_child(_camera)

func get_camera() -> Camera3D:
	return _camera

func get_spring_arm() -> SpringArm3D:
	return _spring_arm

func activate() -> void:
	if _camera:
		_camera.current = true

func apply_look(delta_xy: Vector2) -> void:
	if _cinematic_active:
		return
	yaw -= delta_xy.x
	pitch = clampf(pitch - delta_xy.y, -1.05, 0.58)

func toggle_shoulder() -> void:
	shoulder_side = -shoulder_side

func add_shake(amount: float) -> void:
	if not camera_shake_enabled:
		return
	_shake_trauma = minf(1.0, _shake_trauma + amount * shake_intensity)

func enter_cinematic_view(target_xform: Transform3D, target_fov: float = 52.0, blend_speed: float = 4.0) -> void:
	_cinematic_active = true
	_cinematic_target_xform = target_xform
	_cinematic_target_fov = target_fov
	_cinematic_blend_speed = blend_speed

func exit_cinematic_view() -> void:
	_cinematic_active = false

func update_camera(delta: float) -> void:
	if _cinematic_active and _camera != null:
		if _camera.is_inside_tree():
			_camera.global_transform = _camera.global_transform.interpolate_with(_cinematic_target_xform, minf(1.0, delta * _cinematic_blend_speed))
		_camera.fov = lerpf(_camera.fov, _cinematic_target_fov, minf(1.0, delta * _cinematic_blend_speed))
		return

	var target_h := CROUCH_HEIGHT if is_crouching else STAND_HEIGHT
	_pivot.position.y = lerpf(_pivot.position.y, target_h, minf(1.0, delta * 10.0))
	_pivot.rotation = Vector3(pitch, yaw, 0.0)

	var target_x := (AIM_SHOULDER_X if is_aiming else NORMAL_SHOULDER_X) * shoulder_side
	_shoulder_offset.position.x = lerpf(_shoulder_offset.position.x, target_x, minf(1.0, delta * 10.0))

	var target_len := AIM_ARM_LENGTH if is_aiming else NORMAL_ARM_LENGTH
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, target_len, minf(1.0, delta * 10.0))

	var target_fov := aim_fov if is_aiming else base_fov
	_camera.fov = lerpf(_camera.fov, target_fov, minf(1.0, delta * 10.0))

	# Camera shake decay (respects accessibility setting)
	if _shake_trauma > 0.001 and camera_shake_enabled:
		_shake_time += delta * 28.0
		var mag := _shake_trauma * _shake_trauma * 0.14
		_camera.h_offset = sin(_shake_time * 1.3) * mag
		_camera.v_offset = cos(_shake_time * 1.7) * mag
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.2)
	else:
		_shake_trauma = 0.0
		_camera.h_offset = lerpf(_camera.h_offset, 0.0, minf(1.0, delta * 16.0))
		_camera.v_offset = lerpf(_camera.v_offset, 0.0, minf(1.0, delta * 16.0))
