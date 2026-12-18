## DecorationsSection — thumbnail grid of PNG decorations assigned to this biome,
## plus a Decorator-Scripts subsection with scripts that procedurally spawn decorations
## (e.g. ArenaRoomDecorator) and their preloaded assets.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const AssetPicker := preload("res://addons/biome_dashboard/ui/pickers/asset_picker.gd")
const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")
const ScriptAssetScraper := preload("res://addons/biome_dashboard/data/script_asset_scraper.gd")

const SIZE_LABELS := ["S", "M", "L"]

## Scripts that own the procedural decoration logic. Shown in every biome
## with their preloaded PNG assets as thumbnails + a link to open the script.
const DECORATOR_SCRIPTS: Array[String] = [
	"res://scripts/rooms/arena_room_decorator.gd",
	"res://scripts/rooms/room_decorator.gd",
]

var _vbox: VBoxContainer
var _grid: GridContainer
var _scripts_vbox: VBoxContainer


func _ready() -> void:
	_vbox = VBoxContainer.new()
	add_child(_vbox)

	var heading := Label.new()
	heading.text = "🪴 Decorations"
	heading.add_theme_font_size_override("font_size", 14)
	heading.modulate = Color(0.6, 0.65, 0.75)
	_vbox.add_child(heading)

	var add_btn := Button.new()
	add_btn.text = "+ assign decoration"
	add_btn.pressed.connect(_on_add_pressed)
	_vbox.add_child(add_btn)

	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	_vbox.add_child(_grid)

	_scripts_vbox = VBoxContainer.new()
	_scripts_vbox.add_theme_constant_override("separation", 4)
	_vbox.add_child(_scripts_vbox)


func _rebuild() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for c in _scripts_vbox.get_children():
		c.queue_free()

	var ids := _resolve_decoration_ids()
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "(no folder-based decorations)"
		empty.modulate = Color(0.5, 0.5, 0.55)
		_grid.add_child(empty)
	else:
		for id in ids:
			_grid.add_child(_build_tile(id))

	_build_decorator_scripts_subsection()


func _build_decorator_scripts_subsection() -> void:
	var sub_heading := Label.new()
	sub_heading.text = "🔗 Decorator Scripts"
	sub_heading.add_theme_font_size_override("font_size", 11)
	sub_heading.modulate = Color(0.55, 0.6, 0.7)
	_scripts_vbox.add_child(sub_heading)

	for script_path in DECORATOR_SCRIPTS:
		if not ResourceLoader.exists(script_path):
			continue
		_scripts_vbox.add_child(_build_script_card(script_path))


func _build_script_card(script_path: String) -> Control:
	var card := PanelContainer.new()
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	card.add_child(inner)

	var link := LinkButton.new()
	link.text = script_path.get_file() + "  ↗"
	link.pressed.connect(func():
		if ResourceLoader.exists(script_path):
			var scr := load(script_path)
			if scr != null:
				EditorInterface.edit_script(scr)
				EditorInterface.set_main_screen_editor("Script"))
	inner.add_child(link)

	var preloads := ScriptAssetScraper.scrape_preloads(script_path)
	var image_preloads := ScriptAssetScraper.filter_by_ext(preloads, ["png", "jpg", "webp"])
	if image_preloads.is_empty():
		var none := Label.new()
		none.text = "  (no image preloads)"
		none.modulate = Color(0.5, 0.5, 0.55)
		inner.add_child(none)
		return card

	var info := Label.new()
	info.text = "  %d preloaded image(s):" % image_preloads.size()
	info.modulate = Color(0.5, 0.55, 0.65)
	info.add_theme_font_size_override("font_size", 10)
	inner.add_child(info)

	var mini_grid := GridContainer.new()
	mini_grid.columns = 8
	mini_grid.add_theme_constant_override("h_separation", 4)
	mini_grid.add_theme_constant_override("v_separation", 4)
	inner.add_child(mini_grid)

	for asset_path in image_preloads:
		mini_grid.add_child(_build_mini_thumb(asset_path))

	return card


func _build_mini_thumb(asset_path: String) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(64, 64)
	var v := VBoxContainer.new()
	panel.add_child(v)

	if ResourceLoader.exists(asset_path):
		var tex: Texture2D = load(asset_path)
		var rect := TextureRect.new()
		rect.texture = tex
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.custom_minimum_size = Vector2(48, 48)
		v.add_child(rect)

	var name_lbl := Label.new()
	name_lbl.text = asset_path.get_file().substr(0, 14)
	name_lbl.add_theme_font_size_override("font_size", 8)
	name_lbl.modulate = Color(0.55, 0.55, 0.55)
	v.add_child(name_lbl)
	return panel


func _resolve_decoration_ids() -> Array[String]:
	# Derive biome id → look up decorations whose home_biomes includes it
	var biome_id := String(view.get("id", ""))
	var root := _find_dashboard_root()
	if root == null:
		return []
	var cat: Dictionary = root.repository.decoration_catalog

	var bd = view.get("data")
	var result: Array[String] = []
	for key in cat.keys():
		var md = cat[key].get("metadata")
		if md and Array(md.home_biomes).has(biome_id):
			result.append(String(key))
	if bd:
		for x in bd.extra_decoration_ids:
			if not result.has(String(x)):
				result.append(String(x))
		var disabled := []
		for d in bd.disabled_decoration_ids:
			disabled.append(String(d))
		result = result.filter(func(e): return not disabled.has(e))
	return result


func _build_tile(id: String) -> Control:
	var root := _find_dashboard_root()
	var cat: Dictionary = root.repository.decoration_catalog if root != null else {}
	var md = cat.get(id, {}).get("metadata")
	var path: String = md.asset_path if md else ""

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(96, 96)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_open_edit_modal(id))
	var v := VBoxContainer.new()
	panel.add_child(v)

	if path != "" and ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		var rect := TextureRect.new()
		rect.texture = tex
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.custom_minimum_size = Vector2(72, 72)
		v.add_child(rect)
	else:
		var placeholder := Label.new()
		placeholder.text = "?"
		v.add_child(placeholder)

	var badge := Label.new()
	var sz := clampi(int(md.size_class) if md else 1, 0, SIZE_LABELS.size() - 1)
	badge.text = "%s · %s" % [id.substr(0, 10), SIZE_LABELS[sz]]
	badge.add_theme_font_size_override("font_size", 9)
	badge.modulate = Color(0.6, 0.6, 0.6)
	v.add_child(badge)

	return panel


func _find_dashboard_root() -> Node:
	var n: Node = self
	while n != null:
		if n.has_method("request_refresh"):
			return n
		n = n.get_parent()
	return null


func _on_add_pressed() -> void:
	var root := _find_dashboard_root()
	if root == null:
		return
	var picker := AssetPicker.new()
	var existing := _resolve_decoration_ids()
	var all: Array[String] = []
	for k in root.repository.decoration_catalog.keys():
		var s := String(k)
		if not existing.has(s):
			all.append(s)
	picker.asset_selected.connect(_on_deco_picked)
	EditorInterface.get_base_control().add_child(picker)
	picker.set_candidates(all)
	picker.popup_centered()


func _on_deco_picked(id: String) -> void:
	var bd = view.get("data")
	if bd == null:
		return
	var arr := PackedStringArray(bd.extra_decoration_ids)
	if not arr.has(id):
		arr.append(id)
		bd.extra_decoration_ids = arr
		SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
	_rebuild()


func _open_edit_modal(id: String) -> void:
	var root := _find_dashboard_root()
	if root == null:
		return
	var entry: Dictionary = root.repository.decoration_catalog.get(id, {})
	var md = entry.get("metadata")
	if md == null:
		return
	var modal := MetadataEditModal.new()
	EditorInterface.get_base_control().add_child(modal)
	modal.configure(md, "res://data/biome_dashboard/objects/%s.tres" % id)
	modal.saved.connect(func(_r):
		if is_instance_valid(self):
			_rebuild())
	modal.popup_centered()
