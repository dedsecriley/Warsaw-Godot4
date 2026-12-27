extends Node3D
class_name WilhelmAnimator

## Manages Wilhelm's rigged 3D Skeleton3D, AnimationTree (locomotion state machine +
## upper-body bone-masked weapon layering + one-shot actions), BoneAttachment3D sockets,
## procedural foot placement, facial expression driver, and physics ragdoll toggle.

const BUILTIN_WEAPON_NODES := [
	"AK", "GrenadeLauncher", "Knife_1", "Knife_2", "Pistol", "Revolver",
	"Revolver_Small", "RocketLauncher", "ShortCannon", "Shotgun", "Shovel",
	"SMG", "Sniper", "Sniper_2"
]

const UPPER_BODY_BONES := [
	"Abdomen", "Torso", "Neck", "Head_2",
	"Shoulder.L", "UpperArm.L", "LowerArm.L",
	"Pinky1.L", "Pinky2.L", "Pinky3.L", "Middle1.L", "Middle2.L", "Middle3.L",
	"Index1.L", "Index2.L", "Index3.L", "Thumb1.L", "Thumb2.L",
	"Shoulder.R", "UpperArm.R", "LowerArm.R",
	"Pinky1.R", "Pinky2.R", "Pinky3.R", "Middle1.R", "Middle2.R", "Middle3.R",
	"Index1.R", "Index2.R", "Index3.R", "Thumb1.R", "Thumb2.R"
]

var model_root: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var state_machine: AnimationNodeStateMachinePlayback

var weapon_nodes: Dictionary = {}
var attachment_sockets: Dictionary = {}
var current_state: String = "Idle"
var facial_expression: String = "neutral"
var ragdoll_active: bool = false

var _upper_body_blend: float = 0.0
var _foot_offset_y: float = 0.0
var _expr_timer: float = 0.0
var _ragdoll_sim: PhysicalBoneSimulator3D

func setup_character(scene_path: String = "res://assets/factory/characters/Wilhelm_Hero.glb") -> bool:
	var scene_res := load(scene_path) as PackedScene
	if scene_res == null:
		return false

	model_root = scene_res.instantiate()
	model_root.name = "WilhelmModel"
	model_root.scale = Vector3.ONE * 0.96
	add_child(model_root)

	skeleton = _find_skeleton(model_root)
	anim_player = _find_anim_player(model_root)
	_collect_weapon_nodes(model_root)
	hide_all_weapons()
	_polish_pbr_materials(model_root)
	_create_attachment_sockets()
	_build_animation_tree()
	return true

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var f := _find_skeleton(c)
		if f != null:
			return f
	return null

func _find_anim_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _find_anim_player(c)
		if f != null:
			return f
	return null

func _collect_weapon_nodes(n: Node) -> void:
	if n is Node3D and BUILTIN_WEAPON_NODES.has(n.name):
		weapon_nodes[n.name] = n
	for c in n.get_children():
		_collect_weapon_nodes(c)

func hide_all_weapons() -> void:
	for n in weapon_nodes.values():
		n.visible = false

func show_weapon(weapon_node_name: String) -> void:
	hide_all_weapons()
	if weapon_node_name != "" and weapon_nodes.has(weapon_node_name):
		weapon_nodes[weapon_node_name].visible = true

func get_visible_weapon_names() -> Array[String]:
	var out: Array[String] = []
	for k in weapon_nodes.keys():
		if weapon_nodes[k].visible:
			out.append(String(k))
	return out

func _polish_pbr_materials(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var std := mat as StandardMaterial3D
					std.roughness = clampf(std.roughness, 0.42, 0.88)
					std.metallic = clampf(std.metallic, 0.0, 0.25)
	for c in n.get_children():
		_polish_pbr_materials(c)

func _create_attachment_sockets() -> void:
	if skeleton == null:
		return
	var socket_map := {
		"RightHandSocket": "Index1.R",
		"BackHolsterSocket": "Torso",
		"HeadSocket": "Head_2",
	}
	for socket_name in socket_map.keys():
		var bone_name: String = socket_map[socket_name]
		if skeleton.find_bone(bone_name) >= 0:
			var att := BoneAttachment3D.new()
			att.name = socket_name
			att.bone_name = bone_name
			skeleton.add_child(att)
			attachment_sockets[socket_name] = att

func _build_animation_tree() -> void:
	if anim_player == null or model_root == null:
		return

	var sm := AnimationNodeStateMachine.new()
	var state_clip_map := {
		"Idle": "Idle",
		"Walk": "Walk",
		"Jog": "Jog",
		"Run": "Run",
		"Strafe_Left": "Strafe_Left",
		"Strafe_Right": "Strafe_Right",
		"Turn_Left": "Turn_Left",
		"Turn_Right": "Turn_Right",
		"Crouch": "Duck",
		"Jump": "Jump",
		"Fall": "Jump_Idle",
		"Land": "Jump_Land",
		"Climb": "Climb",
		"Vault": "Vault",
		"Swim": "Swim",
		"Interact": "Wave",
		"Vehicle_Enter": "Vehicle_Enter",
		"Vehicle_Exit": "Vehicle_Exit",
		"Combat": "Punch",
		"Death": "Death",
	}

	var idx := 0
	for state_name in state_clip_map.keys():
		var clip_name: String = state_clip_map[state_name]
		if anim_player.has_animation(clip_name):
			var anim_node := AnimationNodeAnimation.new()
			anim_node.animation = StringName(clip_name)
			sm.add_node(StringName(state_name), anim_node, Vector2(120 * (idx % 4), 80 * int(idx / 4.0)))
			idx += 1

	# Connect Start -> Idle
	if sm.has_node(&"Idle"):
		var start_tr := AnimationNodeStateMachineTransition.new()
		start_tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
		sm.add_transition(&"Start", &"Idle", start_tr)

	# Build BlendTree: LocomotionSM -> UpperBodyBlend (bone-masked) -> ActionOneShot -> Output
	var tree_root := AnimationNodeBlendTree.new()
	tree_root.add_node(&"LocomotionSM", sm, Vector2(0, 0))

	var upper_anim := AnimationNodeAnimation.new()
	upper_anim.animation = &"Idle_Shoot" if anim_player.has_animation("Idle_Shoot") else &"Idle"
	tree_root.add_node(&"UpperWeaponPose", upper_anim, Vector2(0, 180))

	var upper_blend := AnimationNodeBlend2.new()
	upper_blend.filter_enabled = true
	if skeleton != null:
		var skel_rel := String(model_root.get_path_to(skeleton))
		for bname in UPPER_BODY_BONES:
			if skeleton.find_bone(bname) >= 0:
				upper_blend.set_filter_path(NodePath("%s:%s" % [skel_rel, bname]), true)
	tree_root.add_node(&"UpperBodyBlend", upper_blend, Vector2(260, 60))

	var oneshot_anim := AnimationNodeAnimation.new()
	oneshot_anim.animation = &"Punch" if anim_player.has_animation("Punch") else &"Idle"
	tree_root.add_node(&"OneShotAnim", oneshot_anim, Vector2(260, 240))

	var oneshot := AnimationNodeOneShot.new()
	oneshot.fadein_time = 0.08
	oneshot.fadeout_time = 0.14
	tree_root.add_node(&"ActionOneShot", oneshot, Vector2(520, 100))

	tree_root.connect_node(&"UpperBodyBlend", 0, &"LocomotionSM")
	tree_root.connect_node(&"UpperBodyBlend", 1, &"UpperWeaponPose")
	tree_root.connect_node(&"ActionOneShot", 0, &"UpperBodyBlend")
	tree_root.connect_node(&"ActionOneShot", 1, &"OneShotAnim")
	tree_root.connect_node(&"output", 0, &"ActionOneShot")

	anim_tree = AnimationTree.new()
	anim_tree.name = "WilhelmAnimationTree"
	anim_tree.tree_root = tree_root
	add_child(anim_tree)
	anim_tree.root_node = anim_tree.get_path_to(model_root) if is_inside_tree() else NodePath("../WilhelmModel")
	anim_tree.anim_player = anim_tree.get_path_to(anim_player) if is_inside_tree() else NodePath("../WilhelmModel/AnimationPlayer")
	if is_inside_tree():
		anim_tree.active = true
		state_machine = anim_tree.get("parameters/LocomotionSM/playback") as AnimationNodeStateMachinePlayback

func _ready() -> void:
	if anim_tree != null and anim_player != null:
		anim_tree.anim_player = anim_tree.get_path_to(anim_player)
		anim_tree.active = true
		state_machine = anim_tree.get("parameters/LocomotionSM/playback") as AnimationNodeStateMachinePlayback

func set_locomotion_state(state_name: String, has_weapon: bool, is_aiming: bool, delta: float) -> void:
	if ragdoll_active:
		return
	current_state = state_name

	if anim_tree != null and anim_tree.active:
		if state_machine != null and state_machine.get_current_node() != StringName(state_name):
			state_machine.travel(StringName(state_name))

		# Upper-body weapon pose layering (1.0 when armed/aiming, 0.0 when unarmed)
		var target_blend := 0.92 if (has_weapon and is_aiming) else (0.72 if has_weapon else 0.0)
		_upper_body_blend = lerpf(_upper_body_blend, target_blend, minf(1.0, delta * 10.0))
		anim_tree.set("parameters/UpperBodyBlend/blend_amount", _upper_body_blend)
	elif anim_player != null:
		var clip := state_name if anim_player.has_animation(state_name) else "Idle"
		if anim_player.current_animation != clip:
			anim_player.play(clip, 0.14)

	_update_facial_expression(delta)

func trigger_one_shot(clip_name: String) -> void:
	if ragdoll_active or anim_player == null or not anim_player.has_animation(clip_name):
		return
	if anim_tree != null and anim_tree.active:
		var bt := anim_tree.tree_root as AnimationNodeBlendTree
		var anim_node := bt.get_node(&"OneShotAnim") as AnimationNodeAnimation
		if anim_node != null:
			anim_node.animation = StringName(clip_name)
			anim_tree.set("parameters/ActionOneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	else:
		anim_player.play(clip_name, 0.08)

func set_facial_expression(expr: String) -> void:
	facial_expression = expr

func _update_facial_expression(delta: float) -> void:
	if skeleton == null:
		return
	var head_idx := skeleton.find_bone("Head_2")
	if head_idx < 0:
		return
	_expr_timer += delta
	var rot := Quaternion.IDENTITY
	match facial_expression:
		"focused":
			rot = Quaternion.from_euler(Vector3(0.06, 0.0, 0.0))
		"alert":
			rot = Quaternion.from_euler(Vector3(-0.04, sin(_expr_timer * 2.5) * 0.12, 0.0))
		"pain":
			rot = Quaternion.from_euler(Vector3(0.18, 0.0, 0.10))
		"speaking":
			rot = Quaternion.from_euler(Vector3(sin(_expr_timer * 7.0) * 0.05, cos(_expr_timer * 3.0) * 0.06, 0.0))
		_:
			rot = Quaternion.IDENTITY
	skeleton.set_bone_pose_rotation(head_idx, skeleton.get_bone_pose_rotation(head_idx).slerp(rot, minf(1.0, delta * 8.0)))

func update_foot_placement(space_state: PhysicsDirectSpaceState3D, actor_pos: Vector3, on_floor: bool, delta: float) -> void:
	if model_root == null or ragdoll_active:
		return
	var target_y := 0.0
	if on_floor and space_state != null:
		var left_q := PhysicsRayQueryParameters3D.create(actor_pos + Vector3(-0.18, 0.5, 0.0), actor_pos + Vector3(-0.18, -0.45, 0.0), 1)
		var right_q := PhysicsRayQueryParameters3D.create(actor_pos + Vector3(0.18, 0.5, 0.0), actor_pos + Vector3(0.18, -0.45, 0.0), 1)
		var hit_l := space_state.intersect_ray(left_q)
		var hit_r := space_state.intersect_ray(right_q)
		if not hit_l.is_empty() and not hit_r.is_empty():
			var lowest_y := minf(hit_l["position"].y, hit_r["position"].y)
			target_y = clampf(lowest_y - actor_pos.y, -0.18, 0.08)
	_foot_offset_y = lerpf(_foot_offset_y, target_y, minf(1.0, delta * 14.0))
	model_root.position.y = _foot_offset_y

func activate_ragdoll(impulse: Vector3 = Vector3.ZERO) -> bool:
	if skeleton == null or ragdoll_active:
		return false
	ragdoll_active = true
	if anim_tree != null:
		anim_tree.active = false
	if _ragdoll_sim == null:
		_ragdoll_sim = PhysicalBoneSimulator3D.new()
		_ragdoll_sim.name = "RagdollSimulator"
		skeleton.add_child(_ragdoll_sim)
		for bone_name in ["Hips", "Torso", "Head_2"]:
			var b_idx := skeleton.find_bone(bone_name)
			if b_idx >= 0:
				var pb := PhysicalBone3D.new()
				pb.name = "PB_" + bone_name
				pb.bone_name = bone_name
				pb.collision_layer = 128 # Layer 8: ragdoll
				pb.collision_mask = 1    # Layer 1: world_static
				var col := CollisionShape3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.16
				cap.height = 0.42
				col.shape = cap
				pb.add_child(col)
				_ragdoll_sim.add_child(pb)
	_ragdoll_sim.active = true
	_ragdoll_sim.physical_bones_start_simulation()
	if impulse.length() > 0.01 and is_inside_tree():
		for child in _ragdoll_sim.get_children():
			if child is PhysicalBone3D and child.is_inside_tree():
				child.apply_central_impulse(impulse)
	return true

func recover_from_ragdoll() -> void:
	if not ragdoll_active:
		return
	ragdoll_active = false
	if _ragdoll_sim != null:
		_ragdoll_sim.physical_bones_stop_simulation()
		_ragdoll_sim.active = false
	if anim_tree != null:
		anim_tree.active = true
