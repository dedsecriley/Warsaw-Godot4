extends Node
## Shared single-source-of-truth Combat Initiation Gate.
## Rule: No NPC (police, rivals, mission enemies, reinforcements, or grudge-holders)
## may initiate an attack on Wilhelm. Retaliation opens ONLY after Wilhelm deliberately
## attacks a member of that group in the current encounter.

signal gate_opened(group_id: StringName)
signal gate_closed(group_id: StringName)

var _open_groups: Dictionary = {}
var _rival_memory: Dictionary = {}

func register_deliberate_player_attack(group_id: StringName, rival_id: StringName = &"") -> void:
	if group_id == &"":
		return
	var was_open := _open_groups.has(group_id)
	_open_groups[group_id] = true
	if rival_id != &"":
		var rec: Dictionary = _rival_memory.get(rival_id, {"fights": 0, "last_group": String(group_id)})
		rec["fights"] = int(rec.get("fights", 0)) + 1
		rec["last_group"] = String(group_id)
		_rival_memory[rival_id] = rec
	if not was_open:
		gate_opened.emit(group_id)

func can_group_retaliate(group_id: StringName) -> bool:
	return _open_groups.get(group_id, false)

func has_rival_grudge(rival_id: StringName) -> bool:
	if not _rival_memory.has(rival_id):
		return false
	return int(_rival_memory[rival_id].get("fights", 0)) > 0

func get_rival_fight_count(rival_id: StringName) -> int:
	if not _rival_memory.has(rival_id):
		return 0
	return int(_rival_memory[rival_id].get("fights", 0))

func close_group_gate(group_id: StringName) -> void:
	if _open_groups.erase(group_id):
		gate_closed.emit(group_id)

func reset_all_encounters() -> void:
	for k in _open_groups.keys():
		gate_closed.emit(k)
	_open_groups.clear()

func export_save_data() -> Dictionary:
	var open_list: Array[String] = []
	for k in _open_groups.keys():
		open_list.append(String(k))
	return {
		"open_groups": open_list,
		"rival_memory": _rival_memory.duplicate(true),
	}

func restore_save_data(data: Dictionary) -> void:
	_open_groups.clear()
	_rival_memory.clear()
	if data.is_empty():
		return
	for g in data.get("open_groups", []):
		_open_groups[StringName(g)] = true
	var mem = data.get("rival_memory", {})
	if mem is Dictionary:
		for k in mem.keys():
			_rival_memory[StringName(k)] = mem[k].duplicate(true)
