extends Node

## Versioned Save & Persistence System with manual/autosave slots,
## backup (.bak) rotation, schema validation, and safe corruption recovery.

const SAVE_SCHEMA_VERSION := 2
const MANUAL_SAVE_PATH := "user://warsaw_save_manual.json"
const AUTOSAVE_PATH := "user://warsaw_save_auto.json"
const LEGACY_SAVE_PATH := "user://warsaw_godot4_save.json"

func build_default_payload() -> Dictionary:
	return {
		"schema_version": SAVE_SCHEMA_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"player": {
			"position": [0.0, 0.1, 106.0],
			"rotation_y": 0.0,
			"health": 100.0,
			"stamina": 100.0,
			"cash": 450,
			"weapon_slot": 1,
			"inventory": ["FISTS", "9MM PISTOL", "SCOPED SNIPER"],
		},
		"mission": {
			"id": "mission_01_casa_segura",
			"stage": "approach_safehouse",
			"completed_objectives": [],
		},
		"combat_gate": {
			"open_groups": [],
			"rival_grudges": {},
		},
		"settings": {
			"fov": 65.0,
			"mouse_sensitivity": 0.0028,
			"controller_sensitivity": 2.4,
			"camera_shake_enabled": true,
			"invert_y": false,
		},
	}

func _validate_and_normalize(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d: Dictionary = raw
	if not d.has("player") or not (d["player"] is Dictionary):
		return {}
	var base := build_default_payload()
	base["schema_version"] = SAVE_SCHEMA_VERSION
	base["saved_at_unix"] = int(d.get("saved_at_unix", base["saved_at_unix"]))
	for section in ["player", "mission", "combat_gate", "settings"]:
		if d.has(section) and d[section] is Dictionary:
			var merged: Dictionary = base[section].duplicate(true)
			for k in d[section].keys():
				merged[k] = d[section][k]
			base[section] = merged
	return base

func save_slot(payload: Dictionary, path: String = MANUAL_SAVE_PATH) -> bool:
	var normalized := _validate_and_normalize(payload)
	if normalized.is_empty():
		return false
	normalized["schema_version"] = SAVE_SCHEMA_VERSION
	normalized["saved_at_unix"] = int(Time.get_unix_time_from_system())

	# Rotate previous valid save to .bak before overwriting
	var bak_path := path + ".bak"
	if FileAccess.file_exists(path):
		var old_text := FileAccess.get_file_as_string(path)
		var bak_file := FileAccess.open(bak_path, FileAccess.WRITE)
		if bak_file != null:
			bak_file.store_string(old_text)
			bak_file.close()

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(normalized, "\t"))
	file.close()
	return true

func save_manual(payload: Dictionary) -> bool:
	return save_slot(payload, MANUAL_SAVE_PATH)

func save_autosave(payload: Dictionary) -> bool:
	return save_slot(payload, AUTOSAVE_PATH)

func _try_read_valid(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return {}
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	return _validate_and_normalize(json.data)

func load_slot(path: String = MANUAL_SAVE_PATH) -> Dictionary:
	# 1. Try primary save file
	var primary := _try_read_valid(path)
	if not primary.is_empty():
		return primary
	# 2. Safe recovery from .bak backup if primary is corrupt or truncated
	var backup := _try_read_valid(path + ".bak")
	if not backup.is_empty():
		return backup
	# 3. Clean fallback default payload (never crashes on invalid/corrupt save files)
	return build_default_payload()

func load_manual() -> Dictionary:
	return load_slot(MANUAL_SAVE_PATH)

func load_autosave() -> Dictionary:
	return load_slot(AUTOSAVE_PATH)

func has_valid_save(path: String = MANUAL_SAVE_PATH) -> bool:
	return not _try_read_valid(path).is_empty() or not _try_read_valid(path + ".bak").is_empty()

# Legacy Phase 0 compatibility wrappers
func save_checkpoint(payload: Dictionary) -> bool:
	return save_slot(payload, LEGACY_SAVE_PATH)

func load_checkpoint() -> Dictionary:
	return load_slot(LEGACY_SAVE_PATH)

func clear_save(path: String = MANUAL_SAVE_PATH) -> void:
	for p in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
