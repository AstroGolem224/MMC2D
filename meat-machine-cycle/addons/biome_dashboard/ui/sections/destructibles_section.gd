## DestructiblesSection — list of scenes whose root extends DestructibleDecoration.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const AssetPicker := preload("res://addons/biome_dashboard/ui/pickers/asset_picker.gd")
const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")

var _vbox: VBoxContainer


func _ready() -> void:
	_vbox = VBoxContainer.new()
	add_child(_vbox)


func _rebuild() -> void:
	for c in _vbox.get_children():
		c.queue_free()

	var heading := Label.new()
	heading.text = "💥 Destructibles"
	heading.add_theme_font_size_override("font_size", 14)
	heading.modulate = Color(0.6, 0.65, 0.75)
	_vbox.add_child(heading)

	var add_btn := Button.new()
	add_btn.text = "+ assign destructible"
	add_btn.pressed.connect(_on_add_pressed)
	_vbox.add_child(add_btn)

	var root := _find_dashboard_root()
	if root == null:
		return
	var bd = view.get("data")
	var cat: Dictionary = root.repository.destructible_catalog
	var items: Array[String] = []
	for k in cat.keys():
		items.append(String(k))
	if bd:
		for x in bd.extra_destructible_ids:
			if not items.has(String(x)):
				items.append(String(x))
		var disabled := []
		for d in bd.disabled_destructible_ids:
			disabled.append(String(d))
		items = items.filter(func(e): return not disabled.has(e))

	if items.is_empty():
		var empty := Label.new()
		empty.text = "(none)"
		empty.modulate = Color(0.5, 0.5, 0.55)
		_vbox.add_child(empty)
		return

	for id in items:
		var md = cat.get(id, {}).get("metadata")
		var path: String = md.asset_path if md else ""
		var row := HBoxContainer.new()
		var name_lbl := Label.new()
		name_lbl.text = id
		name_lbl.custom_minimum_size.x = 220
		row.add_child(name_lbl)
		if path != "":
			var link := LinkButton.new()
			link.text = path.get_file() + "  ↗"
			link.pressed.connect(func():
				EditorInterface.edit_script(load(path))
				EditorInterface.set_main_screen_editor("Script"))
			row.add_child(link)
		_vbox.add_child(row)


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
	var bd = view.get("data")
	var existing_arr: Array[String] = []
	var cat: Dictionary = root.repository.destructible_catalog
	for k in cat.keys():
		existing_arr.append(String(k))
	if bd:
		for x in bd.extra_destructible_ids:
			if not existing_arr.has(String(x)):
				existing_arr.append(String(x))
	var all: Array[String] = []
	for k in cat.keys():
		if not existing_arr.has(String(k)):
			all.append(String(k))
	picker.set_candidates(all)
	picker.asset_selected.connect(_on_destructible_picked)
	EditorInterface.get_base_control().add_child(picker)
	picker.popup_centered()


func _on_destructible_picked(id: String) -> void:
	var bd = view.get("data")
	if bd == null:
		return
	var arr := PackedStringArray(bd.extra_destructible_ids)
	if not arr.has(id):
		arr.append(id)
		bd.extra_destructible_ids = arr
		SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
	_rebuild()
