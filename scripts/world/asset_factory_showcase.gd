extends Node3D

## Godot 4.8 Showcase Scene demonstrating all Warsaw Autonomous Asset Factory deliverables:
## 1 Rigged Character + 17 Animations, 1 Vehicle, 5 Modular Building Components,
## 5 Environmental Props, 5 Poly Haven CC0 PBR Materials, 5 FFmpeg-Normalized OGG SFX,
## and the live F4 Asset Browser.

const AssetBrowserPanelScript = preload("res://scripts/ui/asset_browser_panel.gd")

var browser_panel: Control
var loaded_counts: Dictionary = {
	"characters": 0,
	"vehicles": 0,
	"buildings": 0,
	"props": 0,
	"materials": 0,
	"audio": 0,
}

func _ready() -> void:
	_setup_lighting_and_ground()
	_spawn_factory_showcase()
	_build_ui()

func _setup_lighting_and_ground() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.45, 0.82)
	sky_mat.sky_horizon_color = Color(0.68, 0.84, 0.96)
	sky.sky_material = sky_mat
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -30, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 9.5, 22.0)
	cam.look_at(Vector3(0.0, 2.0, -2.0))
	cam.current = true
	add_child(cam)

	var ground := StaticBody3D.new()
	ground.position = Vector3(0.0, -0.25, 0.0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(80.0, 0.5, 80.0)
	col.shape = shape
	ground.add_child(col)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(80.0, 0.5, 80.0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.22, 0.32, 0.22)
	gmat.roughness = 0.9
	box.material = gmat
	mi.mesh = box
	ground.add_child(mi)
	add_child(ground)

func _spawn_glb(res_path: String, pos: Vector3, rot_y: float = 0.0) -> Node3D:
	var packed := load(res_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	inst.position = pos
	inst.rotation.y = rot_y
	add_child(inst)
	return inst

func _find_anim_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _find_anim_player(c)
		if f != null:
			return f
	return null

func _spawn_factory_showcase() -> void:
	# 1. Humanoid Character + Compatible Animation Set
	var officer := _spawn_glb("res://assets/factory/characters/PoliceOfficer_CR.glb", Vector3(-6.0, 0.0, 6.0), 0.3)
	if officer != null:
		loaded_counts["characters"] += 1
		var ap := _find_anim_player(officer)
		if ap != null and ap.has_animation("Idle"):
			ap.play("Idle")

	# 2. Vehicle
	if _spawn_glb("res://assets/factory/vehicles/CoastalPickup_s42.glb", Vector3(4.0, 0.0, 6.5), -0.45) != null:
		loaded_counts["vehicles"] += 1

	# 3. Five Modular Building Components
	var buildings := [
		["res://assets/factory/buildings/Building_Colonial_s1.glb", Vector3(-16.0, 0.0, -10.0)],
		["res://assets/factory/buildings/HouseShop_s2.glb", Vector3(-4.0, 0.0, -10.0)],
		["res://assets/factory/buildings/RoadSidewalk_s3.glb", Vector3(0.0, 0.0, 1.0)],
		["res://assets/factory/buildings/DoorWindow_s4.glb", Vector3(6.0, 0.0, -8.0)],
		["res://assets/factory/buildings/ModularInterior_s5.glb", Vector3(14.0, 0.0, -10.0)],
	]
	for b in buildings:
		if _spawn_glb(b[0], b[1]) != null:
			loaded_counts["buildings"] += 1

	# 4. Five Environmental Props
	var props := [
		["res://assets/factory/props/Streetlight_s10.glb", Vector3(-11.0, 0.0, 4.0)],
		["res://assets/factory/props/TrafficSign_s11.glb", Vector3(-8.5, 0.0, 5.0)],
		["res://assets/factory/props/TropicalPalm_s12.glb", Vector3(11.0, 0.0, 3.0)],
		["res://assets/factory/props/VolcanicRock_s13.glb", Vector3(13.5, 0.0, 6.0)],
		["res://assets/factory/props/SupplyCrate_s14.glb", Vector3(-2.0, 0.0, 6.5)],
	]
	for p in props:
		if _spawn_glb(p[0], p[1]) != null:
			loaded_counts["props"] += 1

	# 5. Five Poly Haven CC0 PBR Material Spheres
	var mat_ids := [
		"aerial_asphalt_01",
		"aerial_beach_01",
		"aerial_grass_rock",
		"aerial_mud_1",
		"aerial_rocks_01",
	]
	for i in range(mat_ids.size()):
		var mid: String = mat_ids[i]
		var diff_path := "res://assets/factory/materials/%s/%s_Diffuse.jpg" % [mid, mid]
		var nor_path := "res://assets/factory/materials/%s/%s_nor_gl.jpg" % [mid, mid]
		var rough_path := "res://assets/factory/materials/%s/%s_Rough.jpg" % [mid, mid]
		var diff_tex := load(diff_path) as Texture2D
		if diff_tex != null:
			var mi := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.85
			sph.height = 1.7
			var smat := StandardMaterial3D.new()
			smat.albedo_texture = diff_tex
			var ntex := load(nor_path) as Texture2D
			if ntex != null:
				smat.normal_enabled = true
				smat.normal_texture = ntex
			var rtex := load(rough_path) as Texture2D
			if rtex != null:
				smat.roughness_texture = rtex
			sph.material = smat
			mi.mesh = sph
			mi.position = Vector3(-6.0 + float(i) * 3.0, 1.0, 11.5)
			add_child(mi)
			loaded_counts["materials"] += 1

	# 6. Five FFmpeg-Normalized OGG Sound Effects (verified loadable AudioStream)
	var audio_ids := [
		"tropical_rain_loop",
		"ocean_surf_ambient",
		"punch_impact_heavy",
		"engine_idle_sedan",
		"ui_checkpoint_chime",
	]
	for aid in audio_ids:
		var stream := load("res://assets/factory/audio/%s.ogg" % aid) as AudioStream
		if stream != null:
			loaded_counts["audio"] += 1

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var banner := Label.new()
	banner.position = Vector2(20, 16)
	banner.text = "WARSAW AUTONOMOUS ASSET FACTORY SHOWCASE  |  Press [F4] for Asset Browser"
	canvas.add_child(banner)

	browser_panel = AssetBrowserPanelScript.new()
	canvas.add_child(browser_panel)
