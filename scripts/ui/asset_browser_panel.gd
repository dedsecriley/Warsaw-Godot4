extends ColorRect
class_name AssetBrowserPanel

## Internal Asset Management Browser (Toggle with F4, hidden by default in gameplay).
## Provides search, category filtering, live 3D/Texture/Audio preview, and full metadata inspection.

var _assets: Array = []
var _filtered: Array = []

var _search_edit: LineEdit
var _cat_filter: OptionButton
var _item_list: ItemList
var _meta_label: RichTextLabel
var _preview_viewport: SubViewport
var _preview_root: Node3D
var _preview_tex: TextureRect
var _audio_player: AudioStreamPlayer
var _play_audio_btn: Button
var _selected_asset: Dictionary = {}

func _init() -> void:
	name = "AssetBrowserPanel"
	color = Color(0.05, 0.07, 0.11, 0.94)
	position = Vector2(90, 50)
	size = Vector2(1100, 610)
	visible = false
	_build_ui()

func _ready() -> void:
	reload_registry()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F4:
		visible = not visible
		if visible:
			reload_registry()

func _build_ui() -> void:
	var title := Label.new()
	title.position = Vector2(20, 14)
	title.text = "WARSAW ASSET FACTORY BROWSER [F4 to Toggle]"
	title.add_theme_font_size_override("font_size", 18)
	add_child(title)

	_search_edit = LineEdit.new()
	_search_edit.position = Vector2(20, 52)
	_search_edit.size = Vector2(280, 32)
	_search_edit.placeholder_text = "Search assets (id, name, source)..."
	_search_edit.text_changed.connect(func(_t: String) -> void: _apply_filter())
	add_child(_search_edit)

	_cat_filter = OptionButton.new()
	_cat_filter.position = Vector2(312, 52)
	_cat_filter.size = Vector2(170, 32)
	for cat in ["All", "character", "vehicle", "building", "prop", "material", "audio", "furniture", "sound"]:
		_cat_filter.add_item(cat)
	_cat_filter.item_selected.connect(func(_idx: int) -> void: _apply_filter())
	add_child(_cat_filter)

	_item_list = ItemList.new()
	_item_list.position = Vector2(20, 96)
	_item_list.size = Vector2(462, 492)
	_item_list.item_selected.connect(_on_item_selected)
	add_child(_item_list)

	# 3D Preview SubViewport
	var vpc := SubViewportContainer.new()
	vpc.position = Vector2(504, 52)
	vpc.size = Vector2(576, 265)
	vpc.stretch = true
	add_child(vpc)

	_preview_viewport = SubViewport.new()
	_preview_viewport.size = Vector2i(576, 265)
	_preview_viewport.own_world_3d = true
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(_preview_viewport)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.13, 0.18)
	var we := WorldEnvironment.new()
	we.environment = env
	_preview_viewport.add_child(we)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 35, 0)
	light.light_energy = 1.6
	_preview_viewport.add_child(light)

	var cam := Camera3D.new()
	cam.look_at_from_position(Vector3(0.0, 2.2, 5.2), Vector3(0.0, 0.9, 0.0), Vector3.UP)
	_preview_viewport.add_child(cam)

	_preview_root = Node3D.new()
	_preview_viewport.add_child(_preview_root)

	# Texture Swatch Preview (for materials)
	_preview_tex = TextureRect.new()
	_preview_tex.position = Vector2(504, 52)
	_preview_tex.size = Vector2(576, 265)
	_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_tex.visible = false
	add_child(_preview_tex)

	# Audio Preview Controls
	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)

	_play_audio_btn = Button.new()
	_play_audio_btn.position = Vector2(504, 326)
	_play_audio_btn.size = Vector2(180, 32)
	_play_audio_btn.text = "Play Audio Preview"
	_play_audio_btn.visible = false
	_play_audio_btn.pressed.connect(_on_play_audio)
	add_child(_play_audio_btn)

	# Full Metadata Inspector
	_meta_label = RichTextLabel.new()
	_meta_label.position = Vector2(504, 368)
	_meta_label.size = Vector2(576, 220)
	_meta_label.bbcode_enabled = true
	_meta_label.text = "Select an asset to inspect source, license, triangles, collision, quality, and replacement status."
	add_child(_meta_label)

func reload_registry() -> void:
	_assets.clear()
	if FileAccess.file_exists("res://ASSET_REGISTRY.json"):
		var text := FileAccess.get_file_as_string("res://ASSET_REGISTRY.json")
		var json := JSON.new()
		if json.parse(text) == OK and json.data is Dictionary:
			var list: Variant = json.data.get("assets", [])
			if list is Array:
				_assets = list
	_apply_filter()

func get_asset_count() -> int:
	return _assets.size()

func get_filtered_count() -> int:
	return _filtered.size()

func _apply_filter() -> void:
	_filtered.clear()
	_item_list.clear()
	var q := _search_edit.text.strip_edges().to_lower()
	var cat_idx := _cat_filter.selected
	var cat := _cat_filter.get_item_text(cat_idx) if cat_idx >= 0 else "All"

	for entry in _assets:
		if not (entry is Dictionary):
			continue
		var ecat := String(entry.get("category", "")).to_lower()
		if cat != "All" and ecat != cat.to_lower():
			continue
		var hay := ("%s %s %s %s" % [
			String(entry.get("id", "")),
			String(entry.get("name", "")),
			ecat,
			String(entry.get("source", ""))
		]).to_lower()
		if q != "" and not hay.contains(q):
			continue
		_filtered.append(entry)
		var label := "[%s] %s (%s)" % [
			ecat.to_upper(),
			String(entry.get("name", entry.get("id", "unknown"))),
			String(entry.get("importStatus", "unknown"))
		]
		_item_list.add_item(label)

func _clear_3d_preview() -> void:
	for c in _preview_root.get_children():
		c.queue_free()

func _on_item_selected(index: int) -> void:
	if index < 0 or index >= _filtered.size():
		return
	_selected_asset = _filtered[index]
	_clear_3d_preview()
	_preview_tex.visible = false
	_play_audio_btn.visible = false

	var res_path := String(_selected_asset.get("resPath", ""))
	var anims: Variant = _selected_asset.get("animations", [])
	var anim_count: int = (anims as Array).size() if anims is Array else 0

	_meta_label.text = "[b]%s[/b]\n" % String(_selected_asset.get("name", _selected_asset.get("id", ""))) \
		+ "Path: %s\n" % res_path \
		+ "Category: %s  |  Import: %s\n" % [String(_selected_asset.get("category", "n/a")), String(_selected_asset.get("importStatus", "n/a"))] \
		+ "Source: %s\n" % String(_selected_asset.get("source", "Repository")) \
		+ "License: %s\n" % String(_selected_asset.get("license", "CC0-1.0")) \
		+ "Triangles: %s  |  Resolution/Info: %s\n" % [str(_selected_asset.get("triangleCount", "n/a")), String(_selected_asset.get("textureResolution", "n/a"))] \
		+ "Animations: %d  |  Collision: %s\n" % [anim_count, String(_selected_asset.get("collision", "n/a"))] \
		+ "Quality: %s  |  Replacement: %s" % [String(_selected_asset.get("qualityRating", "verified")), String(_selected_asset.get("replacementStatus", "PRODUCTION"))]

	if res_path.ends_with(".glb") or res_path.ends_with(".gltf"):
		var packed := load(res_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			_preview_root.add_child(inst)
	elif res_path.ends_with(".jpg") or res_path.ends_with(".png") or res_path.ends_with(".webp"):
		var tex := load(res_path) as Texture2D
		if tex != null:
			_preview_tex.texture = tex
			_preview_tex.visible = true
	elif res_path.ends_with(".ogg") or res_path.ends_with(".wav"):
		_play_audio_btn.visible = true

func _on_play_audio() -> void:
	var res_path := String(_selected_asset.get("resPath", ""))
	if res_path == "":
		return
	var stream := load(res_path) as AudioStream
	if stream != null:
		_audio_player.stream = stream
		_audio_player.play()

func _process(delta: float) -> void:
	if visible and _preview_root != null:
		_preview_root.rotation.y += delta * 0.65
