extends Node3D
class_name PoliceDuelController

signal duel_started(opponent_name: String)
signal duel_ended(outcome: String)

var active: bool = false
var wilhelm: WilhelmController
var opponent: CharacterBody3D
var opponent_anim: AnimationPlayer
var duel_camera: Camera3D

var p1_hp: float = 100.0
var p2_hp: float = 140.0
var ai_cooldown: float = 1.0
var p1_cooldown: float = 0.0
var arena_center: Vector3 = Vector3.ZERO

func _gate() -> Node:
	return get_node_or_null("/root/CombatInitiationGate")

func start_street_duel(player: WilhelmController, officer: CharacterBody3D, officer_anim: AnimationPlayer) -> void:
	# Strictly enforced: police duel ONLY starts if Wilhelm deliberately attacked police!
	var gate := _gate()
	if gate != null and not gate.can_group_retaliate(&"police"):
		return
	if active:
		return

	active = true
	wilhelm = player
	opponent = officer
	opponent_anim = officer_anim
	p1_hp = maxf(40.0, player.health)
	p2_hp = 140.0
	wilhelm.controls_enabled = false

	# Frame the duel IN-PLACE on the actual Puerto Solis street
	arena_center = (wilhelm.global_position + opponent.global_position) * 0.5
	arena_center.y = 0.0
	wilhelm.global_position = arena_center + Vector3(-2.4, 0.0, 0.0)
	opponent.global_position = arena_center + Vector3(2.4, 0.0, 0.0)

	if duel_camera == null:
		duel_camera = Camera3D.new()
		duel_camera.fov = 52.0
		add_child(duel_camera)
	duel_camera.global_position = arena_center + Vector3(0.0, 2.2, 6.8)
	duel_camera.look_at(arena_center + Vector3(0.0, 1.2, 0.0))
	duel_camera.current = true

	duel_started.emit("Oficial Calderón")

func _process(delta: float) -> void:
	if not active:
		return

	p1_cooldown = maxf(0.0, p1_cooldown - delta)
	ai_cooldown = maxf(0.0, ai_cooldown - delta)

	# Responsive fighting inputs (A/D footwork, J/LMB Light, K Heavy, Q Guard)
	var move_x := Input.get_axis("move_left", "move_right")
	wilhelm.global_position.x = clampf(wilhelm.global_position.x + move_x * 5.5 * delta, arena_center.x - 6.0, arena_center.x + 6.0)
	var dist := absf(wilhelm.global_position.x - opponent.global_position.x)

	if p1_cooldown <= 0.0 and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("heavy_attack")):
		var heavy := Input.is_action_just_pressed("heavy_attack")
		p1_cooldown = 0.45 if heavy else 0.25
		if dist < 3.2:
			p2_hp = maxf(0.0, p2_hp - (24.0 if heavy else 12.0))
			if opponent_anim and opponent_anim.has_animation("HitReact"):
				opponent_anim.play("HitReact", 0.06)

	# Officer AI advances and retaliates
	if dist > 2.3:
		var dir := signf(wilhelm.global_position.x - opponent.global_position.x)
		opponent.global_position.x += dir * 4.2 * delta
	elif ai_cooldown <= 0.0:
		ai_cooldown = 1.1
		var guarding := Input.is_action_pressed("guard")
		p1_hp = maxf(0.0, p1_hp - (4.0 if guarding else 11.0))
		if opponent_anim and opponent_anim.has_animation("Punch"):
			opponent_anim.play("Punch", 0.06)

	# Dynamic three-quarter framing
	var mid := (wilhelm.global_position + opponent.global_position) * 0.5
	duel_camera.global_position = duel_camera.global_position.lerp(mid + Vector3(0.0, 2.2, 6.5), minf(1.0, delta * 8.0))
	duel_camera.look_at(mid + Vector3(0.0, 1.2, 0.0))

	if p2_hp <= 0.0:
		_end_duel("win")
	elif p1_hp <= 0.0:
		_end_duel("arrested")

func _end_duel(outcome: String) -> void:
	active = false
	wilhelm.health = p1_hp if outcome == "win" else 100.0
	wilhelm.controls_enabled = true
	if wilhelm.get_camera():
		wilhelm.get_camera().current = true
	var gate := _gate()
	if gate != null:
		gate.close_group_gate(&"police")
	duel_ended.emit(outcome)
