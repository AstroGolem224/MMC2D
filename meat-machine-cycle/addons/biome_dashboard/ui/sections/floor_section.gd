## FloorSection — shows the Floor class name referenced by _create_floor(),
## a link to the *_floor.gd script, and thumbnails of every tile texture
## the floor script preloads (CEO_Floor2_0.png etc.).
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const ScriptAssetScraper := preload("res://addons/biome_dashboard/data/script_asset_scraper.gd")

## Fallback floor-script candidate paths when the default <id>_floor.gd is missing.
## First successful lookup wins.
const FALLBACK_FLOORS: Dictionary = {
	&"buero": ["res://scripts/rooms/office_buero_floor.gd", "res://scripts/rooms/infinite_floor.gd"],
	&"fleshtek": ["res://scripts/rooms/fleshtek_lab_floor.gd"],
	&"fleshtek_outpost": ["res://scripts/rooms/outpost_floor.gd", "res://scripts/rooms/fleshtek_lab_floor.gd"],
}

var _vbox: VBoxContainer


func _ready() -> void:
	_vbox = VBoxContainer.new()
	add_child(_vbox)


func _rebuild() -> void:
	for c in _vbox.get_children():
		c.queue_free()

	var heading := Label.new()
	heading.text = "🟦 Floor / Tiles"
	heading.add_theme_font_size_override("font_size", 14)
	heading.modulate = Color(0.6, 0.65, 0.75)
	_vbox.add_child(heading)

	var floor_script := _resolve_floor_script()
	if floor_script == "":
		var info := Label.new()
		info.text = "No floor script found for this biome."
		info.modulate = Color(0.55, 0.55, 0.55)
		_vbox.add_child(info)
		return

	var link := LinkButton.new()
	link.text = "Script: %s ↗" % floor_script.get_file()
	link.pressed.connect(func():
		if ResourceLoader.exists(floor_script):
			var scr := load(floor_script)
			if scr != null:
				EditorInterface.edit_script(scr)
				EditorInterface.set_main_screen_editor("Script"))
	_vbox.add_child(link)

	var preloads := ScriptAssetScraper.scrape_preloads(floor_script)
	var tile_images := ScriptAssetScraper.filter_by_ext(preloads, ["png", "jpg", "webp"])
	var tilesets := ScriptAssetScraper.filter_by_ext(preloads, ["tres"])

	if not tile_images.is_empty():
		var count := Label.new()
		count.text = "%d tile texture(s) preloaded:" % tile_images.size()
		count.modulate = Color(0.55, 0.6, 0.7)
		count.add_theme_font_size_override("font_size", 11)
		_vbox.add_child(count)

		var grid := GridContainer.new()
		grid.columns = 8
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		_vbox.add_child(grid)

		for asset_path in tile_images:
			grid.add_child(_build_tile_thumb(asset_path))

	if not tilesets.is_empty():
		var ts_label := Label.new()
		ts_label.text = "TileSet resource(s):"
		ts_label.modulate = Color(0.55, 0.6, 0.7)
		ts_label.add_theme_font_size_override("font_size", 11)
		_vbox.add_child(ts_label)
		for ts_path in tilesets:
			var ts_link := LinkButton.new()
			ts_link.text = "  " + ts_path.get_file() + "  ↗"
			ts_link.pressed.connect(func():
				if ResourceLoader.exists(ts_path):
					var res := load(ts_path)
					if res != null:
						EditorInterface.edit_resource(res))
			_vbox.add_child(ts_link)


func _resolve_floor_script() -> String:
	var biome_id := StringName(String(view.get("id", "")))
	# Primary: scripts/rooms/<id>_floor.gd
	var default_path := "res://scripts/rooms/%s_floor.gd" % biome_id
	if ResourceLoader.exists(default_path):
		return default_path
	# Fallback table for known aliases
	if FALLBACK_FLOORS.has(biome_id):
		for candidate in FALLBACK_FLOORS[biome_id]:
			if ResourceLoader.exists(candidate):
				return candidate
	return ""


func _build_tile_thumb(asset_path: String) -> Control:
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
