extends Node3D

## Dedicated Phase 1 Character Testing Facility
## Contains stairs, 15/28/40-deg slopes, solid walls, narrow corridor, vaultable fence,
## climbable ledge, swimmable water pool, hinged interactive door, interactive props,
## vehicle entry/exit bay, and live animation/locomotion telemetry HUD.

const WilhelmControllerScript = preload("res://scripts/player/wilhelm_controller.gd")
const DevDiagnosticOverlayScript = preload("res://scripts/ui/dev_diagnostic_overlay.gd")
const AssetBrowserPanelScript = preload("res://scripts/ui/asset_browser_panel.gd")

var wilhelm: CharacterBody3D
var door_pivot: Node3D
var door_open: bool = false
var in_vehicle_test: bool = false
var hud_state_label: Label
var hud_prompt_label: Label

func _ready() -> void:
	_setup_environment()
	_build_facility_geometry()
	_spawn_wilhelm()
	_build_hud()

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.48, 0.84)
	sky_mat.sky_horizon_color = Color(0.72, 0.86, 0.96)
	sky.sky_material = sky_mat
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -35, 0)
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	add_child(sun)

func _add_box(pos: Vector3, size: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = rot_deg
	sb.collision_layer = 1
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	sb.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	mesh.material = mat
	mi.mesh = mesh
	sb.add_child(mi)
	add_child(sb)
	return sb

func _add_interactable(pos: Vector3, prompt: String, tag: String) -> Area3D:
	var area := Area3D.new()
	area.position = pos
	area.collision_layer = 64
	area.collision_mask = 0
	area.set_meta("interact_prompt", prompt)
	area.set_meta("interact_tag", tag)
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.3
	col.shape = sph
	area.add_child(col)
	add_child(area)
	return area

func _build_facility_geometry() -> void:
	# Main floor slab (60x60m)
	_add_box(Vector3(0, -0.25, 0), Vector3(60, 0.5, 60), Color(0.32, 0.34, 0.36))

	# 1. 10-Step Concrete Staircase + Upper Platform (East)
	for s in range(10):
		var h := 0.22 * float(s + 1)
		_add_box(Vector3(8.0, h * 0.5, -2.0 - float(s) * 0.44), Vector3(3.2, h, 0.48), Color(0.68, 0.66, 0.62))
	_add_box(Vector3(8.0, 1.1, -8.5), Vector3(4.5, 2.2, 4.5), Color(0.62, 0.60, 0.56))

	# 2. Sloped Ramps: 15-deg, 28-deg, 40-deg (North-East)
	_add_box(Vector3(14.0, 0.65, -4.0), Vector3(2.8, 0.3, 6.0), Color(0.45, 0.62, 0.48), Vector3(15, 0, 0))
	_add_box(Vector3(18.0, 1.05, -4.0), Vector3(2.8, 0.3, 5.5), Color(0.66, 0.60, 0.35), Vector3(28, 0, 0))
	_add_box(Vector3(22.0, 1.45, -4.0), Vector3(2.8, 0.3, 5.0), Color(0.72, 0.42, 0.35), Vector3(40, 0, 0))

	# 3. Solid Walls & Narrow Interior Corridor (North-West, camera obstruction test)
	_add_box(Vector3(-8.0, 1.8, -8.0), Vector3(0.4, 3.6, 10.0), Color(0.84, 0.82, 0.78))
	_add_box(Vector3(-5.2, 1.8, -8.0), Vector3(0.4, 3.6, 10.0), Color(0.84, 0.82, 0.78))
	_add_box(Vector3(-6.6, 3.5, -8.0), Vector3(3.2, 0.3, 10.0), Color(0.76, 0.74, 0.70))

	# 4. Functional Hinged Interactive Door at Corridor Entrance (z = -3.0)
	door_pivot = Node3D.new()
	door_pivot.name = "InteractiveDoorPivot"
	door_pivot.position = Vector3(-7.75, 0.0, -3.0)
	add_child(door_pivot)

	var door_body := StaticBody3D.new()
	door_body.position = Vector3(1.15, 1.15, 0.0)
	door_body.collision_layer = 1
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(2.3, 2.3, 0.14)
	dcol.shape = dbox
	door_body.add_child(dcol)
	var dmi := MeshInstance3D.new()
	var dmesh := BoxMesh.new()
	dmesh.size = Vector3(2.3, 2.3, 0.14)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.46, 0.26, 0.14)
	dmesh.material = dmat
	dmi.mesh = dmesh
	door_body.add_child(dmi)
	door_pivot.add_child(door_body)
	_add_interactable(Vector3(-6.6, 1.2, -2.5), "[E] Open / Close Door", "toggle_door")

	# 5. Vaultable Fence (0.95m) & Climbable Ledge (1.65m)
	_add_box(Vector3(0.0, 0.48, -6.0), Vector3(4.2, 0.96, 0.5), Color(0.58, 0.38, 0.20))
	_add_box(Vector3(0.0, 0.82, -10.5), Vector3(4.2, 1.64, 1.6), Color(0.44, 0.46, 0.52))

	# 6. Swimmable Water Pool (South-West, Layer 6: water)
	var pool := Area3D.new()
	pool.name = "SwimTestPool"
	pool.position = Vector3(-12.0, -0.1, 8.0)
	pool.collision_layer = 32
	pool.collision_mask = 2
	var pcol := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(10.0, 1.8, 10.0)
	pcol.shape = pbox
	pool.add_child(pcol)
	var pmi := MeshInstance3D.new()
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(10.0, 0.12, 10.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.10, 0.52, 0.68, 0.72)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.roughness = 0.12
	pmesh.material = pmat
	pmi.mesh = pmesh
	pmi.position = Vector3(0, 0.55, 0)
	pool.add_child(pmi)
	pool.body_entered.connect(func(b: Node3D) -> void:
		if b == wilhelm: wilhelm.set_in_water(true, 0.45))
	pool.body_exited.connect(func(b: Node3D) -> void:
		if b == wilhelm: wilhelm.set_in_water(false, 0.0))
	add_child(pool)

	# 7. Interactive Vehicle Entry/Exit Bay (South-East, CoastalPickup_s42.glb)
	var veh_res := load("res://assets/factory/vehicles/CoastalPickup_s42.glb") as PackedScene
	if veh_res != null:
		var v := veh_res.instantiate() as Node3D
		v.position = Vector3(10.0, 0.0, 8.0)
		v.rotation.y = -0.4
		add_child(v)
	_add_interactable(Vector3(8.5, 1.0, 8.0), "[E] Test Vehicle Enter / Exit Animation", "vehicle_test")

	# 8. Interactive Supply Crate Prop
	var crate_res := load("res://assets/factory/props/SupplyCrate_s14.glb") as PackedScene
	if crate_res != null:
		var c := crate_res.instantiate() as Node3D
		c.position = Vector3(2.8, 0.0, 2.5)
		add_child(c)
	_add_interactable(Vector3(2.8, 1.0, 2.5), "[E] Inspect Equipment Crate", "equip_crate")

func _spawn_wilhelm() -> void:
	wilhelm = WilhelmControllerScript.new()
	wilhelm.position = Vector3(0.0, 0.1, 4.0)
	wilhelm.interaction_prompt_changed.connect(func(txt: String) -> void:
		if hud_prompt_label: hud_prompt_label.text = txt)
	wilhelm.interacted.connect(_on_interacted)
	add_child(wilhelm)

func toggle_door() -> void:
	door_open = not door_open
	if door_pivot != null:
		door_pivot.rotation_degrees.y = 90.0 if door_open else 0.0

func _on_interacted(target: Node) -> void:
	var tag := String(target.get_meta("interact_tag", ""))
	if tag == "toggle_door":
		toggle_door()
	elif tag == "vehicle_test":
		in_vehicle_test = not in_vehicle_test
		if in_vehicle_test:
			wilhelm.trigger_vehicle_enter()
		else:
			wilhelm.trigger_vehicle_exit()

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	hud_state_label = Label.new()
	hud_state_label.position = Vector2(20, 16)
	hud_state_label.text = "CHARACTER TEST FACILITY — Wilhelm_Hero.glb (27 Animations)"
	canvas.add_child(hud_state_label)

	hud_prompt_label = Label.new()
	hud_prompt_label.position = Vector2(460, 560)
	hud_prompt_label.text = ""
	canvas.add_child(hud_prompt_label)

	var diag := DevDiagnosticOverlayScript.new()
	diag.bind_player(wilhelm)
	canvas.add_child(diag)

	var browser := AssetBrowserPanelScript.new()
	canvas.add_child(browser)

func _process(_delta: float) -> void:
	if hud_state_label and wilhelm:
		var spd := Vector2(wilhelm.velocity.x, wilhelm.velocity.z).length()
		hud_state_label.text = "TEST FACILITY | State: %s | Speed: %.1f m/s | Floor: %s | Swim: %s | [F3] Diag [F4] Assets" % [
			String(wilhelm.animator.current_state), spd, str(wilhelm.is_on_floor()), str(wilhelm.is_swimming)
		]
