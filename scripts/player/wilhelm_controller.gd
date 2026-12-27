extends CharacterBody3D
class_name WilhelmController

const PlayerInputScript = preload("res://scripts/player/player_input.gd")
const PlayerCameraRigScript = preload("res://scripts/player/player_camera.gd")
const WilhelmAnimatorScript = preload("res://scripts/player/wilhelm_animator.gd")

enum WeaponGrip { UNARMED, ONE_HANDED, TWO_HANDED }

const WALK_SPEED := 3.4
const JOG_SPEED := 6.5
const SPRINT_SPEED := 11.5
const CROUCH_SPEED := 2.8
const SWIM_SPEED := 4.4
const SWIM_SPRINT_SPEED := 6.8
const ACCEL := 34.0
const DECEL := 32.0
const AIR_ACCEL := 11.0
const JUMP_VELOCITY := 7.2
const GRAVITY := 20.0
const MAX_STEP_HEIGHT := 0.42
const STAND_CAPSULE_HEIGHT := 1.8
const CROUCH_CAPSULE_HEIGHT := 1.15

signal weapon_changed(weapon_name: String, grip: int)
signal player_attacked(origin: Vector3, forward: Vector3, damage: float, range_m: float)
signal interaction_prompt_changed(prompt_text: String)
signal interacted(target: Node)
signal quick_save_requested()
signal quick_load_requested()

var health: float = 100.0
var stamina: float = 100.0
var is_fatigued: bool = false
var cash: int = 450
var current_weapon_slot: int = 1
var current_grip: WeaponGrip = WeaponGrip.UNARMED
var current_weapon_name: String = "FISTS"
var inventory: Array[String] = ["FISTS", "9MM PISTOL", "SCOPED SNIPER"]
var controls_enabled: bool = true

var is_crouching: bool = false
var is_swimming: bool = false
var is_vaulting: bool = false
var water_surface_y: float = 0.0

var input_handler: Node
var camera_rig: Node3D
var animator: Node3D

var _collider: CollisionShape3D
var _capsule: CapsuleShape3D
var _one_shot_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown: float = 0.0
var _dodge_dir: Vector3 = Vector3.ZERO
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _land_timer: float = 0.0
var _was_on_floor: bool = true
var _is_guarding: bool = false
var _vault_start: Vector3 = Vector3.ZERO
var _vault_end: Vector3 = Vector3.ZERO
var _vault_t: float = 0.0
var _current_interactable: Node = null

func _init() -> void:
	name = "Wilhelm"
	# Layer 2 (player), collide with world_static (1), npc (4), vehicle (8), dynamic_prop (16)
	collision_layer = 2
	collision_mask = 1 | 4 | 8 | 16
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.35
	floor_stop_on_slope = true

	_collider = CollisionShape3D.new()
	_collider.name = "BodyCollider"
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.42
	_capsule.height = STAND_CAPSULE_HEIGHT
	_collider.shape = _capsule
	_collider.position = Vector3(0.0, STAND_CAPSULE_HEIGHT * 0.5, 0.0)
	add_child(_collider)

	input_handler = PlayerInputScript.new()
	add_child(input_handler)

	camera_rig = PlayerCameraRigScript.new()
	add_child(camera_rig)

	animator = WilhelmAnimatorScript.new()
	add_child(animator)

func _ready() -> void:
	_load_rigged_character()
	equip_weapon_slot(current_weapon_slot)
	camera_rig.activate()

func _load_rigged_character() -> void:
	if animator.model_root == null:
		animator.setup_character("res://assets/factory/characters/Wilhelm_Hero.glb")

func equip_weapon_slot(slot: int) -> void:
	current_weapon_slot = clampi(slot, 1, 3)
	match current_weapon_slot:
		1:
			current_grip = WeaponGrip.UNARMED
			current_weapon_name = "FISTS"
			animator.show_weapon("")
		2:
			current_grip = WeaponGrip.ONE_HANDED
			current_weapon_name = "9MM PISTOL"
			animator.show_weapon("Pistol")
		3:
			current_grip = WeaponGrip.TWO_HANDED
			current_weapon_name = "SCOPED SNIPER"
			animator.show_weapon("Sniper")
	weapon_changed.emit(current_weapon_name, current_grip)

func get_visible_weapon_names() -> Array[String]:
	return animator.get_visible_weapon_names()

func get_camera() -> Camera3D:
	return camera_rig.get_camera()

func set_in_water(in_water: bool, surface_y: float = 0.0) -> void:
	is_swimming = in_water
	water_surface_y = surface_y
	if in_water and is_crouching:
		_set_crouch(false)

func trigger_vehicle_enter() -> void:
	animator.trigger_one_shot("Vehicle_Enter")
	animator.set_facial_expression("focused")

func trigger_vehicle_exit() -> void:
	animator.trigger_one_shot("Vehicle_Exit")
	animator.set_facial_expression("neutral")

func _unhandled_input(event: InputEvent) -> void:
	input_handler.enabled = controls_enabled
	input_handler.feed_event(event)

func perform_attack(heavy: bool = false) -> void:
	if _one_shot_timer > 0.0 or animator.ragdoll_active:
		return
	var base_dmg := 24.0 if current_grip == WeaponGrip.UNARMED else (38.0 if current_grip == WeaponGrip.ONE_HANDED else 95.0)
	var dmg := base_dmg * (1.45 if heavy else 1.0)
	var rng := 3.0 if current_grip == WeaponGrip.UNARMED else (45.0 if current_grip == WeaponGrip.ONE_HANDED else 120.0)
	var clip := "Punch" if current_grip == WeaponGrip.UNARMED else "Idle_Shoot"
	animator.trigger_one_shot(clip)
	animator.set_facial_expression("focused")
	camera_rig.add_shake(0.28 if heavy else 0.14)
	_one_shot_timer = 0.42 if heavy else 0.30
	var yaw := animator.rotation.y
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw)).normalized()
	player_attacked.emit(global_position + Vector3(0.0, 1.25, 0.0), fwd, dmg, rng)

func _set_crouch(enable: bool) -> void:
	if enable == is_crouching:
		return
	if not enable and is_inside_tree():
		# Check overhead clearance before standing up so Wilhelm never clips into low ceilings
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.1, 0), global_position + Vector3(0, 1.9, 0), 1)
		if not space.intersect_ray(q).is_empty():
			return
	is_crouching = enable
	_capsule.height = CROUCH_CAPSULE_HEIGHT if is_crouching else STAND_CAPSULE_HEIGHT
	_collider.position.y = _capsule.height * 0.5
	camera_rig.is_crouching = is_crouching

func _try_vault_or_climb(move_dir: Vector3) -> bool:
	if not is_inside_tree() or is_vaulting or is_swimming:
		return false
	var dir := move_dir if move_dir.length() > 0.1 else Vector3(sin(animator.rotation.y), 0.0, cos(animator.rotation.y))
	dir = dir.normalized()
	var space := get_world_3d().direct_space_state
	var chest_origin := global_position + Vector3(0.0, 0.75, 0.0)
	var front_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest_origin, chest_origin + dir * 1.05, 1))
	if front_hit.is_empty():
		return false

	# Ensure space above obstacle (up to 1.85m) is open and find top surface
	var top_probe := global_position + dir * 1.15 + Vector3(0.0, 2.0, 0.0)
	var down_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top_probe, top_probe + Vector3(0.0, -1.65, 0.0), 1))
	if down_hit.is_empty():
		return false
	var ledge_y: float = down_hit["position"].y
	var height_diff := ledge_y - global_position.y
	if height_diff < 0.45 or height_diff > 1.85:
		return false

	is_vaulting = true
	_vault_start = global_position
	_vault_end = Vector3(down_hit["position"].x, ledge_y + 0.06, down_hit["position"].z)
	_vault_t = 0.0
	stamina = maxf(0.0, stamina - 10.0)
	var traversal_state := "Climb" if height_diff > 1.15 else "Vault"
	animator.set_locomotion_state(traversal_state, current_grip != WeaponGrip.UNARMED, false, 0.016)
	return true

func _try_step_up(move_dir: Vector3, delta: float) -> void:
	if not is_inside_tree() or not is_on_floor() or move_dir.length() < 0.1:
		return
	var space := get_world_3d().direct_space_state
	var low_from := global_position + Vector3(0.0, 0.12, 0.0)
	var low_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(low_from, low_from + move_dir * 0.65, 1))
	if low_hit.is_empty():
		return
	var high_from := global_position + Vector3(0.0, MAX_STEP_HEIGHT + 0.12, 0.0)
	var high_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(high_from, high_from + move_dir * 0.72, 1))
	if high_hit.is_empty():
		global_position.y += minf(MAX_STEP_HEIGHT, 3.8 * delta)

func _scan_interactables() -> void:
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0.0, 1.2, 0.0)
	var fwd := Vector3(sin(animator.rotation.y), 0.0, cos(animator.rotation.y)).normalized()
	var q := PhysicsRayQueryParameters3D.create(origin, origin + fwd * 2.4, 64) # Layer 7: interactable
	q.collide_with_areas = true
	q.collide_with_bodies = true
	var hit := space.intersect_ray(q)
	var found: Node = hit["collider"] if not hit.is_empty() else null
	if found != _current_interactable:
		_current_interactable = found
		var prompt := ""
		if found != null and found.has_meta("interact_prompt"):
			prompt = String(found.get_meta("interact_prompt"))
		interaction_prompt_changed.emit(prompt)

func _push_dynamic_bodies() -> void:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var body := col.get_collider()
		if body is RigidBody3D:
			var push_dir := -col.get_normal()
			push_dir.y = 0.0
			if push_dir.length() > 0.01:
				body.apply_central_impulse(push_dir.normalized() * 1.8)

func _physics_process(delta: float) -> void:
	input_handler.enabled = controls_enabled
	var inp: Dictionary = input_handler.sample_frame(delta)
	_one_shot_timer = maxf(0.0, _one_shot_timer - delta)
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	_land_timer = maxf(0.0, _land_timer - delta)

	if inp["switch_shoulder_pressed"]:
		camera_rig.toggle_shoulder()
	if inp["weapon_slot"] > 0:
		equip_weapon_slot(inp["weapon_slot"])
	if inp["quick_save_pressed"]:
		quick_save_requested.emit()
	if inp["quick_load_pressed"]:
		quick_load_requested.emit()

	camera_rig.is_aiming = inp["aim_held"] and current_grip != WeaponGrip.UNARMED
	camera_rig.apply_look(inp["look_delta"])
	camera_rig.update_camera(delta)

	if not controls_enabled or animator.ragdoll_active:
		animator.set_locomotion_state("Idle", current_grip != WeaponGrip.UNARMED, false, delta)
		return

	if inp["crouch_toggled"] and not is_swimming:
		_set_crouch(not is_crouching)
	if inp["attack_pressed"]:
		perform_attack(false)
	elif inp["heavy_attack_pressed"]:
		perform_attack(true)
	if inp["interact_pressed"] and _current_interactable != null:
		animator.trigger_one_shot("Wave")
		interacted.emit(_current_interactable)

	# Vault interpolation
	if is_vaulting:
		_vault_t = minf(1.0, _vault_t + delta * 2.8)
		var arc_y := sin(_vault_t * PI) * 0.45
		global_position = _vault_start.lerp(_vault_end, _vault_t) + Vector3(0.0, arc_y, 0.0)
		if _vault_t >= 1.0:
			is_vaulting = false
		return

	var move_vec: Vector2 = inp["move_vec"]
	var move_dir := (Basis(Vector3.UP, camera_rig.yaw) * Vector3(move_vec.x, 0.0, move_vec.y)).normalized()

	# Stamina & fatigue rules
	_is_guarding = inp["guard_held"]
	var can_sprint: bool = bool(inp["sprint_held"]) and not _is_guarding and not is_crouching and not bool(camera_rig.is_aiming) and not is_fatigued and move_dir.length() > 0.1
	if can_sprint:
		stamina = maxf(0.0, stamina - 14.0 * delta)
		if stamina <= 1.0:
			is_fatigued = true
	else:
		stamina = minf(100.0, stamina + (10.0 if _is_guarding else 22.0) * delta)
		if is_fatigued and stamina >= 25.0:
			is_fatigued = false

	# Directional dodge
	if inp["dodge_pressed"] and _dodge_timer <= 0.0 and _dodge_cooldown <= 0.0 and stamina >= 18.0 and not is_swimming:
		stamina -= 18.0
		_dodge_timer = 0.24
		_dodge_cooldown = 0.55
		_dodge_dir = move_dir if move_dir.length() > 0.1 else Vector3(sin(animator.rotation.y), 0.0, cos(animator.rotation.y))

	# Swimming vs Ground/Air locomotion
	if is_swimming:
		var swim_spd := SWIM_SPRINT_SPEED if can_sprint else SWIM_SPEED
		velocity.x = move_toward(velocity.x, move_dir.x * swim_spd, 16.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * swim_spd, 16.0 * delta)
		var target_y := water_surface_y - 0.9
		velocity.y = clampf((target_y - global_position.y) * 5.0, -3.0, 4.0)
		if inp["jump_pressed"]:
			velocity.y = 5.6
	else:
		if is_on_floor():
			_coyote_timer = 0.12
			if not _was_on_floor:
				_land_timer = 0.16
		else:
			_coyote_timer = maxf(0.0, _coyote_timer - delta)
			velocity.y -= GRAVITY * delta

		if inp["jump_pressed"]:
			if not _try_vault_or_climb(move_dir):
				_jump_buffer_timer = 0.12
		else:
			_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

		if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY
			_jump_buffer_timer = 0.0
			_coyote_timer = 0.0
			if is_crouching:
				_set_crouch(false)

		if _dodge_timer > 0.0:
			_dodge_timer -= delta
			velocity.x = _dodge_dir.x * 15.5
			velocity.z = _dodge_dir.z * 15.5
		else:
			var target_speed := 0.0
			if move_dir.length() > 0.05:
				if is_crouching:
					target_speed = CROUCH_SPEED
				elif can_sprint:
					target_speed = SPRINT_SPEED
				elif camera_rig.is_aiming or _is_guarding:
					target_speed = WALK_SPEED
				else:
					target_speed = JOG_SPEED

			var rate := (ACCEL if target_speed > 0.0 else DECEL) if is_on_floor() else AIR_ACCEL
			velocity.x = move_toward(velocity.x, move_dir.x * target_speed, rate * delta)
			velocity.z = move_toward(velocity.z, move_dir.z * target_speed, rate * delta)
			_try_step_up(move_dir, delta)

	# Smooth character facing (strafe when aiming/guarding, face movement otherwise)
	if camera_rig.is_aiming or _is_guarding:
		var aim_yaw: float = float(camera_rig.yaw) + PI
		animator.rotation.y = lerp_angle(animator.rotation.y, aim_yaw, minf(1.0, delta * 14.0))
	elif move_dir.length() > 0.08:
		var target_yaw := atan2(move_dir.x, move_dir.z)
		animator.rotation.y = lerp_angle(animator.rotation.y, target_yaw, minf(1.0, delta * 11.0))

	_was_on_floor = is_on_floor()
	move_and_slide()
	_push_dynamic_bodies()
	_scan_interactables()

	if is_inside_tree():
		animator.update_foot_placement(get_world_3d().direct_space_state, global_position, is_on_floor(), delta)

	# Determine animation state
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var anim_state := "Idle"
	if is_swimming:
		anim_state = "Swim"
	elif not is_on_floor():
		anim_state = "Jump" if velocity.y > 0.5 else "Fall"
	elif _land_timer > 0.0 and horiz_speed < 1.0:
		anim_state = "Land"
	elif is_crouching or _is_guarding:
		anim_state = "Crouch"
	elif camera_rig.is_aiming and absf(move_vec.x) > 0.35:
		anim_state = "Strafe_Left" if move_vec.x < 0.0 else "Strafe_Right"
	elif horiz_speed > 8.5:
		anim_state = "Run"
	elif horiz_speed > 4.2:
		anim_state = "Jog"
	elif horiz_speed > 0.35:
		anim_state = "Walk"
	animator.set_locomotion_state(anim_state, current_grip != WeaponGrip.UNARMED, camera_rig.is_aiming, delta)
