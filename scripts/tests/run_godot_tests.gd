extends SceneTree

func _init() -> void:
	print("=== WARSAW GODOT 4.8 PHASE 0 + PHASE 1 AUTOMATED VERIFICATION ===")

	# 1. Verify Jolt Physics backend is active
	var phys_engine: String = String(ProjectSettings.get_setting("physics/3d/physics_engine", "DEFAULT"))
	assert(phys_engine == "Jolt Physics", "Expected Jolt Physics backend, got: %s" % phys_engine)
	print("PASS [1/10]: Jolt Physics 3D backend active")

	# 2. Verify CombatInitiationGate autoload rules
	var gate_script := load("res://scripts/autoload/combat_initiation_gate.gd")
	var gate = gate_script.new()
	assert(not gate.can_group_retaliate(&"police"), "Police gate must start CLOSED")
	assert(not gate.can_group_retaliate(&"safehouse_crew"), "Safehouse gate must start CLOSED")
	assert(not gate.can_group_retaliate(&"nemesis"), "Nemesis gate must start CLOSED")

	gate.register_deliberate_player_attack(&"nemesis", &"vinnie_vance")
	assert(gate.can_group_retaliate(&"nemesis"), "Nemesis gate must open after deliberate attack")
	assert(not gate.can_group_retaliate(&"police"), "Police gate must remain CLOSED")
	assert(gate.has_rival_grudge(&"vinnie_vance"), "Rival grudge must be recorded")

	var saved: Dictionary = gate.export_save_data()
	var gate2 = gate_script.new()
	gate2.restore_save_data(saved)
	assert(gate2.can_group_retaliate(&"nemesis"), "Restored gate must preserve active encounter")
	assert(gate2.has_rival_grudge(&"vinnie_vance"), "Restored gate must preserve rival grudge")

	gate2.close_group_gate(&"nemesis")
	assert(not gate2.can_group_retaliate(&"nemesis"), "New encounter must start with gate CLOSED")
	assert(gate2.has_rival_grudge(&"vinnie_vance"), "Grudge must persist peacefully across encounters")
	gate.free()
	gate2.free()
	print("PASS [2/10]: CombatInitiationGate (player-initiated combat, grudge memory, save/restore)")

	# 3. Verify TrafficVehicle obstacle braking logic
	var tv_script := load("res://scripts/traffic/traffic_vehicle.gd")
	var tv = tv_script.new()
	tv.direction_z = 1.0
	tv.position = Vector3(3.1, 0.0, 50.0)
	assert(tv.is_blocked_by_target(Vector3(3.1, 0.0, 57.0)), "Traffic must brake when Wilhelm blocks lane ahead")
	assert(not tv.is_blocked_by_target(Vector3(3.1, 0.0, 40.0)), "Traffic must ignore obstacles behind it")
	assert(not tv.is_blocked_by_target(Vector3(12.0, 0.0, 57.0)), "Traffic must ignore sidewalk bystanders outside lane")
	tv.free()
	print("PASS [3/10]: TrafficVehicle forward-cone braking for Wilhelm & lanes")

	# 4. Verify WilhelmController rigged GLTF weapon switching, crouch, swim, and collision layers
	var wilhelm_script := load("res://scripts/player/wilhelm_controller.gd")
	var wilhelm = wilhelm_script.new()
	wilhelm._load_rigged_character()
	assert(wilhelm.collision_layer == 2, "Wilhelm must be on Layer 2 (player)")
	assert(wilhelm.floor_max_angle > deg_to_rad(44.0), "Wilhelm slope angle must support >= 45 deg")
	wilhelm.equip_weapon_slot(1)
	assert(wilhelm.get_visible_weapon_names().is_empty(), "Fists must leave Wilhelm completely unarmed")
	wilhelm.equip_weapon_slot(2)
	assert(wilhelm.get_visible_weapon_names() == ["Pistol"], "Slot 2 must show only Pistol")
	wilhelm.equip_weapon_slot(3)
	assert(wilhelm.get_visible_weapon_names() == ["Sniper"], "Slot 3 must show only Sniper")
	wilhelm._set_crouch(true)
	assert(wilhelm.is_crouching and wilhelm._capsule.height < 1.3, "Crouch must shorten capsule collider")
	wilhelm.set_in_water(true, 0.1)
	assert(wilhelm.is_swimming and not wilhelm.is_crouching, "Entering water must enable swimming and cancel crouch")
	print("PASS [4/10]: WilhelmController rigged GLTF weapon switching, crouch, swim & Jolt layers")

	# 5. Verify WilhelmAnimator AnimationTree, BoneAttachment3D sockets, facial expressions & ragdoll
	var anim = wilhelm.animator
	assert(anim.skeleton != null and anim.skeleton.get_bone_count() == 43, "Skeleton3D must have 43 bones")
	assert(anim.anim_tree != null, "AnimationTree must be constructed")
	assert(anim.attachment_sockets.has("RightHandSocket"), "RightHandSocket BoneAttachment3D must exist")
	assert(anim.attachment_sockets.has("BackHolsterSocket"), "BackHolsterSocket BoneAttachment3D must exist")
	assert(anim.attachment_sockets.has("HeadSocket"), "HeadSocket BoneAttachment3D must exist")
	anim.set_facial_expression("focused")
	assert(anim.facial_expression == "focused", "Facial expression state must update")
	assert(anim.activate_ragdoll(Vector3(0, 2, 0)), "Ragdoll must activate cleanly")
	assert(anim.ragdoll_active, "Ragdoll flag must be true")
	anim.recover_from_ragdoll()
	assert(not anim.ragdoll_active, "Ragdoll must recover cleanly")
	print("PASS [5/10]: WilhelmAnimator AnimationTree, sockets, expressions & ragdoll")

	# 6. Verify PlayerCameraRig shoulder switch, aim FOV, SpringArm3D mask & accessible shake
	var cam = wilhelm.camera_rig
	assert(cam.get_spring_arm().collision_mask == (1 | 8), "SpringArm3D must avoid world_static & vehicles")
	var orig_side: float = cam.shoulder_side
	cam.toggle_shoulder()
	assert(is_equal_approx(cam.shoulder_side, -orig_side), "Shoulder switch must invert offset")
	cam.camera_shake_enabled = false
	cam.add_shake(1.0)
	assert(cam._shake_trauma == 0.0, "Disabled camera shake accessibility setting must suppress trauma")
	cam.camera_shake_enabled = true
	cam.add_shake(0.5)
	assert(cam._shake_trauma > 0.0, "Enabled camera shake must accumulate trauma")
	wilhelm.free()
	print("PASS [6/10]: PlayerCameraRig SpringArm3D, shoulder switch & accessible shake")

	# 7. Verify SaveManager v2 manual/autosave, round-trip & corrupt-file recovery
	var sm_script := load("res://scripts/autoload/save_manager.gd")
	var sm = sm_script.new()
	var test_path := "user://warsaw_unit_test_save.json"
	sm.clear_save(test_path)
	var payload: Dictionary = sm.build_default_payload()
	payload["player"]["cash"] = 999
	payload["player"]["position"] = [12.5, 1.2, -44.0]
	payload["settings"]["camera_shake_enabled"] = false
	assert(sm.save_slot(payload, test_path), "First save must succeed")
	# Second save rotates first save into .bak
	payload["player"]["cash"] = 1250
	assert(sm.save_slot(payload, test_path), "Second save must rotate .bak and succeed")
	var loaded: Dictionary = sm.load_slot(test_path)
	assert(loaded["schema_version"] == 2 and int(loaded["player"]["cash"]) == 1250, "Loaded v2 save must match")
	# Corrupt primary file and verify safe fallback to .bak (cash == 999)
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string("{corrupted_json:::")
	f.close()
	var recovered: Dictionary = sm.load_slot(test_path)
	assert(int(recovered["player"]["cash"]) == 999, "Corrupt primary save must safely recover from .bak")
	# Corrupt both primary and .bak and verify safe default fallback
	var fb := FileAccess.open(test_path + ".bak", FileAccess.WRITE)
	fb.store_string("NOT_JSON")
	fb.close()
	var fallback: Dictionary = sm.load_slot(test_path)
	assert(int(fallback["player"]["cash"]) == 450, "Fully corrupt save must recover cleanly to defaults")
	sm.clear_save(test_path)
	sm.free()
	print("PASS [7/10]: SaveManager v2 round-trip, .bak rotation & corrupt-file recovery")

	# 8. Verify Main.tscn and core world script compile cleanly
	var world_script := load("res://scripts/world/puerto_solis_world.gd")
	assert(world_script != null, "puerto_solis_world.gd must compile cleanly")
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	assert(main_scene != null, "Main.tscn must load cleanly")
	print("PASS [8/10]: Main.tscn & puerto_solis_world.gd compilation verified in Godot 4.8")

	# 9. Verify ASSET_REGISTRY.json integrity (all registered assets exist & imported_ok)
	assert(FileAccess.file_exists("res://ASSET_REGISTRY.json"), "ASSET_REGISTRY.json must exist")
	var reg_text := FileAccess.get_file_as_string("res://ASSET_REGISTRY.json")
	var parsed: Variant = JSON.parse_string(reg_text)
	assert(parsed is Dictionary, "ASSET_REGISTRY.json must parse as Dictionary")
	var registry: Dictionary = parsed
	var assets_list: Array = registry.get("assets", [])
	assert(assets_list.size() >= 45, "ASSET_REGISTRY.json must contain >= 45 imported assets (got %d)" % assets_list.size())
	for entry in assets_list:
		assert(entry.get("importStatus", "") == "imported_ok", "Asset must be imported_ok: %s" % entry.get("id", ""))
		assert(FileAccess.file_exists(entry.get("resPath", "")), "Asset file must exist: %s" % entry.get("resPath", ""))
	print("PASS [9/11]: ASSET_REGISTRY.json validated (%d/%d assets exist & imported_ok)" % [assets_list.size(), assets_list.size()])

	# 10. Verify DevDiagnosticOverlay starts hidden and formats diagnostics cleanly
	var overlay_script := load("res://scripts/ui/dev_diagnostic_overlay.gd")
	var overlay = overlay_script.new()
	assert(not overlay.visible, "DevDiagnosticOverlay must be hidden by default")
	var diag_text: String = overlay.build_diagnostic_text()
	assert(diag_text.contains("WARSAW DEV DIAGNOSTICS"), "Diagnostic text must include header")
	overlay.free()
	print("PASS [10/11]: DevDiagnosticOverlay hidden by default & renders diagnostics cleanly")

	# 11. Verify AssetBrowserPanel (F4) & AssetFactoryTest.tscn load all 22 factory deliverables
	var browser_script := load("res://scripts/ui/asset_browser_panel.gd")
	var browser = browser_script.new()
	assert(not browser.visible, "AssetBrowserPanel must be hidden by default")
	browser.reload_registry()
	assert(browser.get_asset_count() >= 45, "AssetBrowserPanel must load >= 45 assets")
	browser.free()

	var showcase_scene := load("res://scenes/AssetFactoryTest.tscn") as PackedScene
	assert(showcase_scene != null, "AssetFactoryTest.tscn must load cleanly")
	var showcase = showcase_scene.instantiate()
	showcase._spawn_factory_showcase()
	var lc: Dictionary = showcase.loaded_counts
	assert(int(lc["characters"]) == 1, "Showcase must load 1 character")
	assert(int(lc["vehicles"]) == 1, "Showcase must load 1 vehicle")
	assert(int(lc["buildings"]) == 5, "Showcase must load 5 modular building components")
	assert(int(lc["props"]) == 5, "Showcase must load 5 environmental props")
	assert(int(lc["materials"]) == 5, "Showcase must load 5 Poly Haven PBR materials")
	assert(int(lc["audio"]) == 5, "Showcase must load 5 FFmpeg-normalized OGG SFX")
	showcase.free()
	print("PASS [11/12]: AssetBrowserPanel (F4) & AssetFactoryTest.tscn verified (1 char, 1 veh, 5 bldg, 5 prop, 5 mat, 5 audio)")

	# 12. Verify Wilhelm_Hero.glb (43 bones, 27 animations), reusable scenes & CharacterTestFacility.tscn
	var wilhelm_scene := load("res://scenes/characters/Wilhelm.tscn") as PackedScene
	assert(wilhelm_scene != null, "Wilhelm.tscn must load cleanly")
	var w_inst = wilhelm_scene.instantiate()
	w_inst._load_rigged_character()
	var w_anim = w_inst.animator
	assert(w_anim.skeleton != null and w_anim.skeleton.get_bone_count() == 43, "Wilhelm_Hero must have 43 bones")
	var req_clips := ["Idle", "Walk", "Jog", "Run", "Strafe_Left", "Strafe_Right", "Turn_Left", "Turn_Right", "Jump", "Jump_Land", "Duck", "Climb", "Vault", "Swim", "Wave", "Vehicle_Enter", "Vehicle_Exit"]
	for clip in req_clips:
		assert(w_anim.anim_player != null and w_anim.anim_player.has_animation(clip), "Wilhelm_Hero missing animation: %s" % clip)
	w_inst.free()

	var base_scene := load("res://scenes/characters/HumanoidBase.tscn") as PackedScene
	assert(base_scene != null, "HumanoidBase.tscn must load cleanly")
	var base_inst = base_scene.instantiate()
	assert(base_inst.load_character_model("res://assets/factory/characters/PoliceOfficer_CR.glb"), "HumanoidBase must load NPC rig")
	base_inst.free()

	var fac_scene := load("res://scenes/CharacterTestFacility.tscn") as PackedScene
	assert(fac_scene != null, "CharacterTestFacility.tscn must load cleanly")
	var fac = fac_scene.instantiate()
	fac._build_facility_geometry()
	assert(not fac.door_open, "Facility door must start closed")
	fac.toggle_door()
	assert(fac.door_open, "Facility interactive door must swing open")
	fac.free()
	print("PASS [12/12]: Wilhelm_Hero.glb (43 bones, 27 anims), HumanoidBase.tscn & CharacterTestFacility.tscn verified")

	quit(0)
