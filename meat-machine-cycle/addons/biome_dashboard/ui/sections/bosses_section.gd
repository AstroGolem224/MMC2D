## BossesSection — one card per boss discovered in the biome's arena-main script.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")
const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")

var _vbox: VBoxContainer


func _ready() -> void:
	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 8)
	add_child(_vbox)


func _rebuild() -> void:
	for c in _vbox.get_children():
		c.queue_free()

	var heading := Label.new()
	heading.text = "⚔ Bosses"
	heading.add_theme_font_size_override("font_size", 14)
	heading.modulate = Color(0.6, 0.65, 0.75)
	_vbox.add_child(heading)

	var boss_paths: Array = view.get("boss_scene_paths", [])
	if boss_paths.is_empty():
		var empty := Label.new()
		empty.text = "(no boss scenes referenced in arena-main)"
		empty.modulate = Color(0.5, 0.5, 0.55)
		_vbox.add_child(empty)
		return

	for scene_path in boss_paths:
		_vbox.add_child(_build_boss_card(scene_path))


func _build_boss_card(scene_path: String) -> Control:
	var card := PanelContainer.new()
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	card.add_child(inner)

	# Resolve boss script: prefer boss_catalog, then scripts/enemies/<key>.gd, then scene basename.
	var boss_key := scene_path.get_file().get_basename()
	var script_path := ""
	var root := _find_dashboard_root()
	if root != null and root.get("repository") != null:
		var cat_entry: Dictionary = root.repository.boss_catalog.get(boss_key, {})
		script_path = String(cat_entry.get("script_path", ""))
	if script_path.is_empty():
		var candidate := "res://scripts/enemies/%s.gd" % boss_key
		script_path = candidate if ResourceLoader.exists(candidate) else scene_path.replace(".tscn", ".gd")

	var title := Label.new()
	title.text = boss_key.capitalize()
	title.add_theme_font_size_override("font_size", 16)
	inner.add_child(title)

	var link := LinkButton.new()
	link.text = script_path.get_file() + "  ↗"
	link.pressed.connect(func():
		if ResourceLoader.exists(script_path):
			var scr := load(script_path)
			if scr != null:
				EditorInterface.edit_script(scr)
				EditorInterface.set_main_screen_editor("Script"))
	inner.add_child(link)

	# Parse doc block
	var doc: Dictionary = BossDocParser.parse(script_path) if ResourceLoader.exists(script_path) else {}
	if doc.has("description") and String(doc["description"]) != "":
		var desc := Label.new()
		desc.text = doc["description"]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.modulate = Color(0.85, 0.87, 0.9)
		inner.add_child(desc)

	var phases: Array = doc.get("phases", [])
	for p in phases:
		var phase_label := Label.new()
		phase_label.text = "%s (%s): %s" % [p.get("label"), p.get("condition"), p.get("body")]
		phase_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		phase_label.modulate = Color(1.0, 0.7, 0.4)
		inner.add_child(phase_label)

	var edit_btn := Button.new()
	edit_btn.text = "Edit Metadata"
	edit_btn.pressed.connect(func(): _open_edit_modal(boss_key))
	inner.add_child(edit_btn)

	return card


const BossDocParser := preload("res://addons/biome_dashboard/data/boss_doc_parser.gd")


func _open_edit_modal(boss_key: String) -> void:
	var root := _find_dashboard_root()
	if root == null:
		return
	var entry: Dictionary = root.repository.boss_catalog.get(boss_key, {})
	var md = entry.get("metadata")
	if md == null:
		return
	var modal := MetadataEditModal.new()
	EditorInterface.get_base_control().add_child(modal)
	modal.configure(md, "res://data/biome_dashboard/bosses/%s.tres" % boss_key)
	modal.saved.connect(func(_r):
		if is_instance_valid(self):
			_rebuild())
	modal.popup_centered()


func _find_dashboard_root() -> Node:
	var n: Node = self
	while n != null:
		if n.has_method("request_refresh"):
			return n
		n = n.get_parent()
	return null
