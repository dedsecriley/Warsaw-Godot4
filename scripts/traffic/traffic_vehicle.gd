extends CharacterBody3D
class_name TrafficVehicle

@export var lane_x: float = 3.1
@export var direction_z: float = 1.0
@export var cruise_speed: float = 10.5
@export var min_z: float = 22.0
@export var max_z: float = 122.0

var current_speed: float = 0.0
var wilhelm_ref: Node3D = null
var signal_red_callable: Callable

func setup(glb_path: String, start_pos: Vector3, dir_z: float, player_node: Node3D) -> void:
	collision_layer = 8 # Layer 4: vehicle
	collision_mask = 1 | 2 | 4 | 8
	position = start_pos
	lane_x = start_pos.x
	direction_z = dir_z
	wilhelm_ref = player_node
	rotation.y = 0.0 if dir_z > 0.0 else PI

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.1, 1.5, 4.4)
	col.shape = box
	col.position = Vector3(0, 0.75, 0)
	add_child(col)

	var scene_res := load(glb_path) as PackedScene
	if scene_res != null:
		var m := scene_res.instantiate()
		m.scale = Vector3.ONE * 1.15
		add_child(m)

func is_blocked_by_target(target_pos: Vector3, max_dist: float = 11.5, half_width: float = 2.6) -> bool:
	var self_pos := global_position if is_inside_tree() else position
	var to_t := target_pos - self_pos
	var fwd := Vector3(0.0, 0.0, direction_z)
	var fwd_dist := to_t.dot(fwd)
	if fwd_dist < 1.2 or fwd_dist > max_dist:
		return false
	var lat_dist := absf(to_t.x)
	return lat_dist < half_width

func _physics_process(delta: float) -> void:
	var blocked := false

	# 1. Brake smoothly if Wilhelm blocks the lane
	if wilhelm_ref != null and is_blocked_by_target(wilhelm_ref.global_position, 11.5, 2.6):
		blocked = true

	# 2. Brake for vehicles ahead in the same lane
	if not blocked:
		for node in get_tree().get_nodes_in_group("traffic_vehicles"):
			if node == self or not (node is Node3D):
				continue
			if is_blocked_by_target(node.global_position, 12.0, 2.3):
				blocked = true
				break

	# 3. Yield at Puerto Solis cross-street intersection (z = 82)
	if not blocked and signal_red_callable.is_valid() and signal_red_callable.call():
		if direction_z > 0.0 and position.z > 70.0 and position.z < 75.5:
			blocked = true
		elif direction_z < 0.0 and position.z < 94.0 and position.z > 88.5:
			blocked = true

	var target_speed := 0.0 if blocked else cruise_speed
	var rate := 8.5 if blocked else 3.0
	current_speed = move_toward(current_speed, target_speed, rate * 3.0 * delta)
	velocity = Vector3(0.0, 0.0, direction_z * current_speed)
	move_and_slide()

	# Loop cleanly at road ends
	if direction_z > 0.0 and position.z > max_z:
		position.z = min_z
	elif direction_z < 0.0 and position.z < min_z:
		position.z = max_z
