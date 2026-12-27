extends ColorRect
class_name DevDiagnosticOverlay

const UPDATE_INTERVAL := 0.2

var _label: Label
var _wilhelm: WilhelmController
var _accum: float = 0.0

func _init() -> void:
	name = "DevDiagnosticOverlay"
	color = Color(0.04, 0.06, 0.10, 0.84)
	position = Vector2(18, 56)
	size = Vector2(410, 200)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_label = Label.new()
	_label.position = Vector2(12, 10)
	_label.size = Vector2(386, 180)
	_label.add_theme_font_size_override("font_size", 13)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

func bind_player(player: WilhelmController) -> void:
	_wilhelm = player
	_refresh_text()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		visible = not visible
		if visible:
			_refresh_text()

func _process(delta: float) -> void:
	if not visible:
		return
	_accum += delta
	if _accum >= UPDATE_INTERVAL:
		_accum = 0.0
		_refresh_text()

func build_diagnostic_text() -> String:
	var fps := Engine.get_frames_per_second()
	var frame_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var active_bodies := int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)

	var pos_str := "N/A"
	var weapon_str := "N/A"
	if _wilhelm != null and is_instance_valid(_wilhelm):
		var p := _wilhelm.global_position if _wilhelm.is_inside_tree() else _wilhelm.position
		pos_str = "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]
		weapon_str = "%s (grip=%d)" % [_wilhelm.current_weapon_name, _wilhelm.current_grip]

	var open_groups_str := "none"
	var gate := get_node_or_null("/root/CombatInitiationGate") if is_inside_tree() else null
	if gate != null and gate.has_method("export_save_data"):
		var data: Dictionary = gate.export_save_data()
		var groups: Array = data.get("open_groups", [])
		if not groups.is_empty():
			open_groups_str = ", ".join(groups)

	return "WARSAW DEV DIAGNOSTICS [F3 to Hide]\n" \
		+ "FPS: %d  |  Process: %.2f ms  |  Mem: %.1f MB\n" % [fps, frame_ms, mem_mb] \
		+ "Draw Calls: %d  |  Primitives: %d\n" % [draw_calls, primitives] \
		+ "Active 3D Physics Objects: %d\n" % [active_bodies] \
		+ "Wilhelm Pos: %s\n" % [pos_str] \
		+ "Weapon: %s\n" % [weapon_str] \
		+ "Combat Gate Open Groups: %s" % [open_groups_str]

func _refresh_text() -> void:
	if _label != null:
		_label.text = build_diagnostic_text()
