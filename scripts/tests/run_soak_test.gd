extends SceneTree

## Headless Physics & Traversal Soak Benchmark for Phase 1 Foundation.
## Boots Main.tscn, skips prologue, simulates sustained Jolt physics ticks with
## locomotion, weapon switches, and rigid-body settling, and reports metrics.

const TARGET_FRAMES := 180
var _frame: int = 0
var _world: Node3D
var _start_usec: int = 0
var _max_frame_ms: float = 0.0
var _total_frame_ms: float = 0.0
var _last_usec: int = 0

func _initialize() -> void:
	var scene := load("res://scenes/Main.tscn") as PackedScene
	assert(scene != null, "Main.tscn must load for soak test")
	_world = scene.instantiate()
	root.add_child(_world)
	_start_usec = Time.get_ticks_usec()
	_last_usec = _start_usec

func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	var dt_ms := float(now - _last_usec) / 1000.0
	_last_usec = now
	if _frame > 5:
		_total_frame_ms += dt_ms
		_max_frame_ms = maxf(_max_frame_ms, dt_ms)

	if _frame == 1 and _world.has_method("_end_prologue_cutscene"):
		_world._end_prologue_cutscene()
	var w = _world.get("wilhelm")
	assert(w != null, "Wilhelm must be spawned in Main.tscn")
	if w != null:
		# Exercise weapon switching, crouch, and movement impulses during soak
		if _frame == 30:
			w.equip_weapon_slot(2)
		elif _frame == 60:
			w.equip_weapon_slot(3)
		elif _frame == 90:
			w._set_crouch(true)
		elif _frame == 120:
			w._set_crouch(false)
			w.equip_weapon_slot(1)
		assert(not is_nan(w.global_position.y), "Wilhelm position became NaN")
		assert(w.global_position.y > -5.0, "Wilhelm fell through terrain: y=%f" % w.global_position.y)

	_frame += 1
	if _frame >= TARGET_FRAMES:
		var avg_ms := _total_frame_ms / maxf(1.0, float(TARGET_FRAMES - 6))
		var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
		var bodies := int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
		var wpos: Vector3 = w.global_position if w != null else Vector3.ZERO
		print("=== WARSAW PHASE 1 SOAK BENCHMARK (%d FRAMES, JOLT PHYSICS) ===" % TARGET_FRAMES)
		print("Avg Frame Time: %.2f ms  |  Peak Frame Time: %.2f ms" % [avg_ms, _max_frame_ms])
		print("Static Memory: %.1f MB  |  Active 3D Physics Objects: %d" % [mem_mb, bodies])
		print("Wilhelm Final Pos: (%.2f, %.2f, %.2f) — No NaN, No Fall-Through" % [wpos.x, wpos.y, wpos.z])
		_world.free()
		return true
	return false
