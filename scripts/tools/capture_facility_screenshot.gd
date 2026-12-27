extends SceneTree

## Captures visual evidence of Wilhelm_Hero.glb inside CharacterTestFacility.tscn
## Saves PNG to res://captures/wilhelm_test_facility.png

const OUT_PATH := "res://captures/wilhelm_test_facility.png"
var _frame: int = 0
var _facility: Node3D

func _initialize() -> void:
	var scene := load("res://scenes/CharacterTestFacility.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	_facility = scene.instantiate()
	root.add_child(_facility)

func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 4:
		var w = _facility.get("wilhelm")
		if w != null:
			# Frame Wilhelm clearly from a 3/4 hero angle showing outfit, stairs, fence, crate & vehicle
			var cam := Camera3D.new()
			_facility.add_child(cam)
			cam.look_at_from_position(Vector3(3.4, 2.2, 8.2), Vector3(0.2, 1.0, 2.2), Vector3.UP)
			cam.current = true
	if _frame >= 18:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures"))
		var tex := root.get_viewport().get_texture()
		if tex != null:
			var img := tex.get_image()
			if img != null:
				img.save_png(ProjectSettings.globalize_path(OUT_PATH))
				print("FACILITY_SCREENSHOT_SAVED: %s (%dx%d)" % [OUT_PATH, img.get_width(), img.get_height()])
		_facility.free()
		return true
	return false
