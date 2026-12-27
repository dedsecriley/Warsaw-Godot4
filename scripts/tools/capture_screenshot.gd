extends SceneTree

## Automated Visual QA Screenshot Capture Tool (non-headless)
## Run with:
##   Godot_v4.8-stable_win64.exe --path "WarsawGodot4" --script "res://scripts/tools/capture_screenshot.gd"

const OUT_PATH := "res://captures/latest_capture.png"
var _frame: int = 0
var _world: Node3D

func _initialize() -> void:
	var scene := load("res://scenes/Main.tscn") as PackedScene
	if scene == null:
		push_error("Failed to load Main.tscn")
		quit(1)
		return
	_world = scene.instantiate()
	root.add_child(_world)

func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 2 and _world.has_method("_end_prologue_cutscene"):
		_world._end_prologue_cutscene()
	if _frame >= 15:
		var abs_dir := ProjectSettings.globalize_path("res://captures")
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var tex := root.get_viewport().get_texture()
		if tex != null:
			var img := tex.get_image()
			if img != null:
				img.save_png(ProjectSettings.globalize_path(OUT_PATH))
				print("SCREENSHOT_SAVED: %s (%dx%d)" % [OUT_PATH, img.get_width(), img.get_height()])
		_world.free()
		return true
	return false
