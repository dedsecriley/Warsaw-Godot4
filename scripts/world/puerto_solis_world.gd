extends Node3D

const DevDiagnosticOverlayScript = preload("res://scripts/ui/dev_diagnostic_overlay.gd")
const AssetBrowserPanelScript = preload("res://scripts/ui/asset_browser_panel.gd")

var wilhelm: WilhelmController
var duel_controller: PoliceDuelController
var cutscene_camera: Camera3D
var cutscene_active: bool = true
var cutscene_time: float = 0.0
var signal_timer: float = 0.0

var hud_objective: Label
var hud_weapon: Label
var hud_hp: ProgressBar
var hud_stamina: ProgressBar
var hud_prompt: Label
var hud_toast: Label
var hud_subtitle: Label
var cutscene_panel: Control
var settings_panel: Control
var dev_overlay: Control
var toast_timer: float = 0.0
var mission_stage: String = "approach_safehouse"
var completed_objectives: Array[String] = []

var safehouse_guards: Array[Dictionary] = []
var police_officer: CharacterBody3D
var police_anim: AnimationPlayer

func _ready() -> void:
	_setup_environment()
	_build_puerto_solis_and_safehouse()
	_spawn_wilhelm()
	_spawn_parked_and_lane_traffic()
	_spawn_safehouse_standoff_and_police()
	_build_clean_hud()
	_start_prologue_cutscene()

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.45, 0.82)
	sky_mat.sky_horizon_color = Color(0.62, 0.80, 0.94)
	sky_mat.ground_bottom_color = Color(0.14, 0.25, 0.16)
	sky.sky_material = sky_mat
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.fog_enabled = true
	env.fog_density = 0.0025

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	add_child(sun)

func _add_solid_box(pos: Vector3, size: Vector3, color: Color, roughness: float = 0.78, metallic: float = 0.05, friction: float = 0.85, bounce: float = 0.05) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1 # Layer 1: world_static
	body.collision_mask = 0
	var phys_mat := PhysicsMaterial.new()
	phys_mat.friction = friction
	phys_mat.bounce = bounce
	body.physics_material_override = phys_mat
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	box.material = mat
	mesh_inst.mesh = box
	body.add_child(mesh_inst)
	add_child(body)
	return body

func _add_dynamic_prop(pos: Vector3, size: Vector3, mass_kg: float, color: Color, friction: float = 0.7, bounce: float = 0.12) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.position = pos
	rb.mass = mass_kg
	rb.collision_layer = 16 # Layer 5: dynamic_prop
	rb.collision_mask = 1 | 2 | 4 | 8 | 16
	var pm := PhysicsMaterial.new()
	pm.friction = friction
	pm.bounce = bounce
	rb.physics_material_override = pm
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	rb.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	mesh.material = mat
	mi.mesh = mesh
	rb.add_child(mi)
	add_child(rb)
	return rb

func _add_interactable_marker(pos: Vector3, prompt_text: String, tag: String) -> Area3D:
	var area := Area3D.new()
	area.position = pos
	area.collision_layer = 64 # Layer 7: interactable
	area.collision_mask = 0
	area.set_meta("interact_prompt", prompt_text)
	area.set_meta("interact_tag", tag)
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.15
	col.shape = sph
	area.add_child(col)
	add_child(area)
	return area

func _build_puerto_solis_and_safehouse() -> void:
	# Ground + Wet PBR Asphalt Road + Cross Street + Río Claro Bridge
	_add_solid_box(Vector3(0, -0.5, 0), Vector3(320, 1.0, 320), Color(0.18, 0.39, 0.21), 0.92)
	_add_solid_box(Vector3(0, 0.02, 74), Vector3(14, 0.05, 115), Color(0.16, 0.18, 0.22), 0.28, 0.15)
	_add_solid_box(Vector3(0, 0.025, 82), Vector3(76, 0.05, 12), Color(0.16, 0.18, 0.22), 0.28, 0.15)
	_add_solid_box(Vector3(0, 0.02, -48), Vector3(8.5, 0.05, 136), Color(0.45, 0.31, 0.21), 0.95)
	_add_solid_box(Vector3(0, 0.25, -68), Vector3(7.2, 0.5, 16.5), Color(0.48, 0.22, 0.11), 0.85)

	# Authored Puerto Solís Buildings (Clínica Solís, Escuela del Mar, Café Brisa, Hotel Palma)
	_add_solid_box(Vector3(-18, 3.75, 98), Vector3(14, 7.5, 12), Color(0.95, 0.92, 0.78), 0.72)
	_add_solid_box(Vector3(18, 4.0, 98), Vector3(14, 8.0, 12), Color(0.95, 0.80, 0.82), 0.72)
	_add_solid_box(Vector3(-18, 3.25, 68), Vector3(12, 6.5, 10), Color(0.73, 0.90, 0.98), 0.72)
	_add_solid_box(Vector3(18, 3.5, 68), Vector3(12, 7.0, 10), Color(0.98, 0.90, 0.55), 0.72)

	# Casa Segura Safehouse (open central doorway at z = -109.3, solid walls + real .glb interior furniture)
	var cz := -116.0
	_add_solid_box(Vector3(0, 0.15, cz), Vector3(16, 0.3, 14), Color(0.47, 0.26, 0.14), 0.85)
	_add_solid_box(Vector3(0, 2.4, cz - 6.7), Vector3(16, 4.6, 0.6), Color(0.90, 0.89, 0.87), 0.78)
	_add_solid_box(Vector3(-7.7, 2.4, cz), Vector3(0.6, 4.6, 14), Color(0.90, 0.89, 0.87), 0.78)
	_add_solid_box(Vector3(7.7, 2.4, cz), Vector3(0.6, 4.6, 14), Color(0.90, 0.89, 0.87), 0.78)
	_add_solid_box(Vector3(-5.25, 2.4, cz + 6.7), Vector3(5.5, 4.6, 0.6), Color(0.90, 0.89, 0.87), 0.78)
	_add_solid_box(Vector3(5.25, 2.4, cz + 6.7), Vector3(5.5, 4.6, 0.6), Color(0.90, 0.89, 0.87), 0.78)
	_add_solid_box(Vector3(0, 4.95, cz), Vector3(17.5, 0.5, 15.5), Color(0.58, 0.14, 0.14), 0.72)

	# Furnished Safehouse Interior (.glb models + solid AABB colliders)
	var props := [
		["res://assets/furniture/Sofa2.glb", Vector3(0, 0.3, cz - 4.2), Vector3(2.2, 1.0, 1.0)],
		["res://assets/furniture/Table.glb", Vector3(0, 0.3, cz - 1.5), Vector3(1.5, 0.8, 1.0)],
		["res://assets/furniture/Desk.glb", Vector3(4.4, 0.3, cz - 4.0), Vector3(1.8, 0.9, 1.0)],
		["res://assets/furniture/BedDouble.glb", Vector3(-5.0, 0.3, cz - 3.5), Vector3(2.2, 0.8, 2.0)],
	]
	for p in props:
		var res := load(p[0]) as PackedScene
		if res != null:
			var sb := StaticBody3D.new()
			sb.position = p[1]
			sb.collision_layer = 1
			var col := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = p[2]
			col.shape = bs
			col.position = Vector3(0, p[2].y * 0.5, 0)
			sb.add_child(col)
			sb.add_child(res.instantiate())
			add_child(sb)

	# Phase 1 Traversal & Physics Test Features integrated into Puerto Solís:
	# 1. Coastal Overlook Staircase (8 steps x 0.22m rise) + Terrace + 22-deg Sloped Ramp
	for s in range(8):
		var step_h := 0.22 * float(s + 1)
		_add_solid_box(Vector3(11.0, step_h * 0.5, 108.0 - float(s) * 0.45), Vector3(3.2, step_h, 0.48), Color(0.68, 0.66, 0.62), 0.85)
	_add_solid_box(Vector3(11.0, 0.88, 101.8), Vector3(4.2, 1.76, 5.2), Color(0.66, 0.64, 0.60), 0.84)
	var ramp := _add_solid_box(Vector3(11.0, 0.72, 95.8), Vector3(3.2, 0.35, 6.4), Color(0.62, 0.60, 0.56), 0.88)
	ramp.rotation_degrees.x = 17.5

	# 2. Vaultable Waist-High Walls & Market Fences (0.95m tall)
	_add_solid_box(Vector3(-9.5, 0.48, 88.0), Vector3(4.5, 0.96, 0.55), Color(0.55, 0.36, 0.20), 0.88)
	_add_solid_box(Vector3(9.5, 0.48, 60.0), Vector3(4.5, 0.96, 0.55), Color(0.55, 0.36, 0.20), 0.88)

	# 3. Swimmable Río Claro River Water Volume (Layer 6: water)
	var river := Area3D.new()
	river.name = "RioClaroWater"
	river.position = Vector3(0.0, -0.35, -68.0)
	river.collision_layer = 32 # Layer 6: water
	river.collision_mask = 2   # Layer 2: player
	var rcol := CollisionShape3D.new()
	var rbox := BoxShape3D.new()
	rbox.size = Vector3(120.0, 1.6, 18.0)
	rcol.shape = rbox
	river.add_child(rcol)
	var rmesh := MeshInstance3D.new()
	var rplane := BoxMesh.new()
	rplane.size = Vector3(120.0, 0.12, 18.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.08, 0.46, 0.58, 0.72)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.roughness = 0.14
	rmat.metallic = 0.2
	rplane.material = rmat
	rmesh.mesh = rplane
	rmesh.position = Vector3(0.0, 0.45, 0.0)
	river.add_child(rmesh)
	river.body_entered.connect(_on_water_entered)
	river.body_exited.connect(_on_water_exited)
	add_child(river)

	# 4. Movable RigidBody3D Props (crates & barrels on Layer 5: dynamic_prop)
	_add_dynamic_prop(Vector3(-5.2, 0.5, 102.0), Vector3(0.9, 0.9, 0.9), 22.0, Color(0.58, 0.38, 0.18), 0.72, 0.1)
	_add_dynamic_prop(Vector3(-4.1, 0.5, 102.0), Vector3(0.9, 0.9, 0.9), 22.0, Color(0.54, 0.35, 0.16), 0.72, 0.1)
	_add_dynamic_prop(Vector3(-4.6, 1.45, 102.0), Vector3(0.85, 0.85, 0.85), 18.0, Color(0.62, 0.42, 0.22), 0.72, 0.1)
	_add_dynamic_prop(Vector3(5.2, 0.55, cz + 8.5), Vector3(0.75, 1.05, 0.75), 35.0, Color(0.24, 0.42, 0.62), 0.6, 0.18)

	# 5. Context-Sensitive Interactables (Layer 7: interactable)
	_add_interactable_marker(Vector3(0.0, 1.0, cz - 1.5), "[E] Collect Safehouse Supplies & Checkpoint", "safehouse_supplies")
	_add_interactable_marker(Vector3(8.5, 1.0, 104.0), "[E] Inspect Puerto Solís District Map", "town_map")

func _on_water_entered(body: Node3D) -> void:
	if body == wilhelm:
		wilhelm.set_in_water(true, 0.1)

func _on_water_exited(body: Node3D) -> void:
	if body == wilhelm:
		wilhelm.set_in_water(false, 0.0)

func _spawn_wilhelm() -> void:
	wilhelm = WilhelmController.new()
	wilhelm.position = Vector3(0, 0.1, 106)
	wilhelm.player_attacked.connect(_on_wilhelm_attacked)
	wilhelm.weapon_changed.connect(_on_weapon_changed)
	wilhelm.interaction_prompt_changed.connect(_on_interaction_prompt_changed)
	wilhelm.interacted.connect(_on_wilhelm_interacted)
	wilhelm.quick_save_requested.connect(_on_quick_save)
	wilhelm.quick_load_requested.connect(_on_quick_load)
	add_child(wilhelm)

	duel_controller = PoliceDuelController.new()
	add_child(duel_controller)

func _spawn_parked_and_lane_traffic() -> void:
	# Parked cars in roadside bays (with solid colliders)
	var parked := [
		["res://assets/vehicles/SportsCar2.glb", Vector3(6.4, 0.0, 92.0)],
		["res://assets/vehicles/SportsCar.glb", Vector3(-6.4, 0.0, 74.0)],
	]
	for pk in parked:
		var sb := StaticBody3D.new()
		sb.position = pk[1]
		sb.collision_layer = 8 # Layer 4: vehicle
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.1, 1.5, 4.4)
		col.shape = bs
		col.position = Vector3(0, 0.75, 0)
		sb.add_child(col)
		var res := load(pk[0]) as PackedScene
		if res != null:
			var m := res.instantiate()
			m.scale = Vector3.ONE * 1.15
			sb.add_child(m)
		add_child(sb)

	# Active lane traffic with braking & intersection yield
	var lanes := [
		["res://assets/vehicles/Taxi.glb", Vector3(3.1, 0.0, 48.0), 1.0],
		["res://assets/vehicles/NormalCar1.glb", Vector3(-3.1, 0.0, 112.0), -1.0],
		["res://assets/vehicles/SUV.glb", Vector3(3.1, 0.0, 28.0), 1.0],
	]
	for ln in lanes:
		var tv := TrafficVehicle.new()
		tv.add_to_group("traffic_vehicles")
		tv.signal_red_callable = func() -> bool: return signal_timer > 11.0
		tv.setup(ln[0], ln[1], ln[2], wilhelm)
		add_child(tv)

func _spawn_safehouse_standoff_and_police() -> void:
	# Safehouse standoff crew (holds perimeter, NEVER attacks until Wilhelm initiates!)
	for i in range(2):
		var g := CharacterBody3D.new()
		g.position = Vector3(-3.0 + i * 6.0, 0.1, -102.0)
		var col := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.45
		cap.height = 1.8
		col.shape = cap
		col.position = Vector3(0, 0.9, 0)
		g.add_child(col)
		var res := load("res://assets/characters/Character_Enemy.gltf") as PackedScene
		if res != null:
			var gm := res.instantiate()
			_clean_npc_rig(gm, "Pistol")
			g.add_child(gm)
		add_child(g)
		safehouse_guards.append({"node": g, "hp": 80.0})

	# Street Police Officer (peaceful/warning until Wilhelm attacks police)
	police_officer = CharacterBody3D.new()
	police_officer.position = Vector3(-5.5, 0.1, 90.0)
	var pcol := CollisionShape3D.new()
	var pcap := CapsuleShape3D.new()
	pcap.radius = 0.45
	pcap.height = 1.8
	pcol.shape = pcap
	pcol.position = Vector3(0, 0.9, 0)
	police_officer.add_child(pcol)
	var pres := load("res://assets/factory/characters/PoliceOfficer_CR.glb") as PackedScene
	if pres != null:
		var pm := pres.instantiate()
		_clean_npc_rig(pm, "")
		police_officer.add_child(pm)
		police_anim = _find_anim(pm)
	add_child(police_officer)

func _clean_npc_rig(root_node: Node, keep_weapon: String) -> void:
	const WEAPON_NAMES := ["AK", "GrenadeLauncher", "Knife_1", "Knife_2", "Pistol", "Revolver", "Revolver_Small", "RocketLauncher", "ShortCannon", "Shotgun", "Shovel", "SMG", "Sniper", "Sniper_2"]
	_hide_npc_weapons(root_node, WEAPON_NAMES, keep_weapon)
	var ap := _find_anim(root_node)
	if ap != null and ap.has_animation("Idle"):
		ap.play("Idle")

func _hide_npc_weapons(n: Node, weapon_names: Array, keep_weapon: String) -> void:
	if n is Node3D and weapon_names.has(n.name):
		n.visible = (n.name == keep_weapon)
	for c in n.get_children():
		_hide_npc_weapons(c, weapon_names, keep_weapon)

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _find_anim(c)
		if f != null:
			return f
	return null

func _gate() -> Node:
	return get_node_or_null("/root/CombatInitiationGate")

func _on_wilhelm_attacked(origin: Vector3, _fwd: Vector3, damage: float, range_m: float) -> void:
	var gate := _gate()
	# Check if Wilhelm deliberately attacked the Police Officer -> opens police retaliation gate
	if police_officer != null and police_officer.global_position.distance_to(origin) <= range_m:
		if gate != null:
			gate.register_deliberate_player_attack(&"police", &"oficial_calderon")
		duel_controller.start_street_duel(wilhelm, police_officer, police_anim)
		return

	# Check if Wilhelm deliberately attacked Safehouse Standoff Crew -> opens safehouse_crew gate
	for g in safehouse_guards:
		var node: Node3D = g["node"]
		if is_instance_valid(node) and node.global_position.distance_to(origin) <= range_m:
			if gate != null:
				gate.register_deliberate_player_attack(&"safehouse_crew", &"crew_leader")
			g["hp"] -= damage
			if g["hp"] <= 0.0:
				node.queue_free()

func _build_clean_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	hud_objective = Label.new()
	hud_objective.position = Vector2(20, 18)
	hud_objective.text = "MISSION 01: Reach Casa Segura south past Río Claro"
	canvas.add_child(hud_objective)

	hud_hp = ProgressBar.new()
	hud_hp.position = Vector2(1060, 20)
	hud_hp.size = Vector2(190, 16)
	hud_hp.value = 100
	canvas.add_child(hud_hp)

	hud_stamina = ProgressBar.new()
	hud_stamina.position = Vector2(1060, 42)
	hud_stamina.size = Vector2(190, 10)
	hud_stamina.value = 100
	canvas.add_child(hud_stamina)

	hud_prompt = Label.new()
	hud_prompt.position = Vector2(460, 560)
	hud_prompt.text = ""
	canvas.add_child(hud_prompt)

	hud_toast = Label.new()
	hud_toast.position = Vector2(20, 48)
	hud_toast.text = ""
	canvas.add_child(hud_toast)

	hud_weapon = Label.new()
	hud_weapon.position = Vector2(1060, 665)
	hud_weapon.text = "FISTS [1/2/3]"
	canvas.add_child(hud_weapon)

	# Skippable Prologue Letterbox Subtitle Bar
	cutscene_panel = ColorRect.new()
	cutscene_panel.color = Color(0.03, 0.05, 0.09, 0.88)
	cutscene_panel.position = Vector2(0, 620)
	cutscene_panel.size = Vector2(1280, 100)
	canvas.add_child(cutscene_panel)

	hud_subtitle = Label.new()
	hud_subtitle.position = Vector2(40, 24)
	hud_subtitle.text = "WILHELM: Puerto Solís. Follow the coastal road south to Casa Segura. [Space to Skip]"
	cutscene_panel.add_child(hud_subtitle)

	# Controls live in Settings Menu (H), not permanently cluttering gameplay
	settings_panel = ColorRect.new()
	settings_panel.color = Color(0.05, 0.08, 0.14, 0.94)
	settings_panel.position = Vector2(390, 180)
	settings_panel.size = Vector2(500, 340)
	settings_panel.visible = false
	var st_lbl := Label.new()
	st_lbl.position = Vector2(28, 24)
	st_lbl.text = "WARSAW SETTINGS & CONTROLS [H to Close]\n\nWASD: Move   Shift: Sprint   Ctrl: Crouch   Space: Jump / Vault\nRMB: Aim   V: Switch Shoulder   E: Interact   C: Dodge\n1: Fists   2: 9mm Pistol   3: Scoped Sniper\nLMB/J: Attack   K: Heavy   Q: Guard\nF5: Quick Save   F9: Quick Load   F3: Dev Diagnostics"
	settings_panel.add_child(st_lbl)
	canvas.add_child(settings_panel)

	# Toggleable Developer Diagnostic Overlay (F3, hidden by default)
	dev_overlay = DevDiagnosticOverlayScript.new()
	dev_overlay.bind_player(wilhelm)
	canvas.add_child(dev_overlay)

	# Toggleable Internal Asset Browser (F4, hidden by default)
	var asset_browser := AssetBrowserPanelScript.new()
	canvas.add_child(asset_browser)

func _on_weapon_changed(wname: String, _grip: int) -> void:
	if hud_weapon:
		hud_weapon.text = wname

func _on_interaction_prompt_changed(prompt_text: String) -> void:
	if hud_prompt:
		hud_prompt.text = prompt_text

func _show_toast(msg: String) -> void:
	if hud_toast:
		hud_toast.text = msg
		toast_timer = 3.0

func _build_save_payload() -> Dictionary:
	var gate := _gate()
	var gate_data: Dictionary = gate.export_save_data() if (gate != null and gate.has_method("export_save_data")) else {}
	return {
		"player": {
			"position": [wilhelm.global_position.x, wilhelm.global_position.y, wilhelm.global_position.z],
			"rotation_y": wilhelm.animator.rotation.y,
			"health": wilhelm.health,
			"stamina": wilhelm.stamina,
			"cash": wilhelm.cash,
			"weapon_slot": wilhelm.current_weapon_slot,
			"inventory": wilhelm.inventory,
		},
		"mission": {
			"id": "mission_01_casa_segura",
			"stage": mission_stage,
			"completed_objectives": completed_objectives,
		},
		"combat_gate": gate_data,
		"settings": {
			"fov": wilhelm.camera_rig.base_fov,
			"mouse_sensitivity": wilhelm.input_handler.mouse_sensitivity,
			"controller_sensitivity": wilhelm.input_handler.controller_sensitivity,
			"camera_shake_enabled": wilhelm.camera_rig.camera_shake_enabled,
			"invert_y": wilhelm.input_handler.invert_y,
		},
	}

func _apply_save_payload(data: Dictionary) -> void:
	var p: Dictionary = data.get("player", {})
	var pos_arr: Array = p.get("position", [0.0, 0.1, 106.0])
	if pos_arr.size() >= 3:
		wilhelm.global_position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	wilhelm.animator.rotation.y = float(p.get("rotation_y", 0.0))
	wilhelm.health = float(p.get("health", 100.0))
	wilhelm.stamina = float(p.get("stamina", 100.0))
	wilhelm.cash = int(p.get("cash", 450))
	wilhelm.equip_weapon_slot(int(p.get("weapon_slot", 1)))
	var gate := _gate()
	if gate != null and gate.has_method("restore_save_data") and data.has("combat_gate"):
		gate.restore_save_data(data["combat_gate"])
	var s: Dictionary = data.get("settings", {})
	wilhelm.camera_rig.base_fov = float(s.get("fov", 65.0))
	wilhelm.camera_rig.camera_shake_enabled = bool(s.get("camera_shake_enabled", true))

func _on_quick_save() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.save_manual(_build_save_payload()):
		_show_toast("Game Saved (v2)")

func _on_quick_load() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null:
		_apply_save_payload(sm.load_manual())
		_show_toast("Save Loaded")

func _on_wilhelm_interacted(target: Node) -> void:
	var tag := String(target.get_meta("interact_tag", ""))
	if tag == "safehouse_supplies":
		wilhelm.health = 100.0
		if not completed_objectives.has("safehouse_checkpoint"):
			completed_objectives.append("safehouse_checkpoint")
			wilhelm.cash += 150
		mission_stage = "safehouse_standoff"
		var sm := get_node_or_null("/root/SaveManager")
		if sm != null:
			sm.save_autosave(_build_save_payload())
		_show_toast("Safehouse supplies collected — Autosaved")
	elif tag == "town_map":
		_show_toast("Puerto Solís Map: Follow south road over Río Claro bridge to Casa Segura")

func _start_prologue_cutscene() -> void:
	cutscene_active = true
	wilhelm.controls_enabled = false
	cutscene_camera = Camera3D.new()
	cutscene_camera.position = Vector3(18, 10, 124)
	add_child(cutscene_camera)
	cutscene_camera.look_at(Vector3(0, 1.5, 106))
	cutscene_camera.current = true

func _end_prologue_cutscene() -> void:
	cutscene_active = false
	cutscene_panel.visible = false
	wilhelm.controls_enabled = true
	if wilhelm.get_camera():
		wilhelm.get_camera().current = true

func _unhandled_input(event: InputEvent) -> void:
	if cutscene_active and event.is_action_pressed("jump"):
		_end_prologue_cutscene()
	elif event.is_action_pressed("settings_menu"):
		settings_panel.visible = not settings_panel.visible

func _process(delta: float) -> void:
	signal_timer = fmod(signal_timer + delta, 16.0)
	if hud_hp and wilhelm:
		hud_hp.value = wilhelm.health
	if hud_stamina and wilhelm:
		hud_stamina.value = wilhelm.stamina
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and hud_toast:
			hud_toast.text = ""

	if cutscene_active and cutscene_camera:
		cutscene_time += delta
		var t := clampf(cutscene_time / 5.0, 0.0, 1.0)
		cutscene_camera.position = Vector3(18, 10, 124).lerp(Vector3(4, 2.6, 113), t)
		cutscene_camera.look_at(Vector3(0, 1.5, 106))
		if cutscene_time >= 5.0:
			_end_prologue_cutscene()
