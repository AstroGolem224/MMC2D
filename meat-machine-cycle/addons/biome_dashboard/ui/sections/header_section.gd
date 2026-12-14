## HeaderSection — name, tier, arena-type, metrics, description, tags.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")

var _vbox: VBoxContainer


func _ready() -> void:
	_vbox = VBoxContainer.new()
	add_child(_vbox)


func _rebuild() -> void:
	for c in _vbox.get_children():
		c.queue_free()

	var bd = view.get("data")
	var scraped: Dictionary = view.get("scraped", {})

	var title_row := HBoxContainer.new()
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(title_row)

	var name_lbl := Label.new()
	var order_prefix: String = ""
	if bd and bd.display_order < 99:
		order_prefix = "%d. " % bd.display_order
	name_lbl.text = order_prefix + (bd.display_name if bd else String(view.get("id", "")))
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(name_lbl)

	var edit_btn := Button.new()
	edit_btn.text = "✎ Edit Biome Info"
	edit_btn.pressed.connect(_open_biome_edit_modal)
	title_row.add_child(edit_btn)

	var sub := Label.new()
	sub.text = "Tier: %s   ·   ID: %s   ·   Script: %s" % [
		(bd.tier if bd else "?"),
		String(view.get("id", "")),
		String(view.get("arena_main_script", "")).get_file(),
	]
	sub.modulate = Color(0.75, 0.78, 0.82)
	_vbox.add_child(sub)

	var metrics := Label.new()
	metrics.text = "MAX_ENEMIES: %s  ·  SPAWN: %s–%s  ·  WAVE_DURATION: %ss" % [
		_merge_metric(bd, "override_max_enemies", -1, scraped.get("max_enemies", "?")),
		_merge_metric(bd, "override_spawn_distance_min", -1.0, scraped.get("spawn_distance_min", "?")),
		_merge_metric(bd, "override_spawn_distance_max", -1.0, scraped.get("spawn_distance_max", "?")),
		_merge_metric(bd, "override_wave_duration", -1.0, scraped.get("wave_duration", "?")),
	]
	metrics.modulate = Color(0.6, 0.65, 0.7)
	_vbox.add_child(metrics)

	# Override hint — shown only when at least one override is active
	if bd and _has_any_override(bd):
		var hint := Label.new()
		hint.text = "✎ values marked with * are overrides (edit via 'Edit Biome Info')"
		hint.modulate = Color(0.9, 0.7, 0.3)
		hint.add_theme_font_size_override("font_size", 10)
		_vbox.add_child(hint)

	if bd and bd.description != "":
		var desc := Label.new()
		desc.text = bd.description
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_vbox.add_child(desc)

	if bd and bd.tags.size() > 0:
		var tag_line := Label.new()
		tag_line.text = "Tags: " + ", ".join(bd.tags)
		tag_line.modulate = Color(0.55, 0.8, 1.0)
		_vbox.add_child(tag_line)


## Picks an override value from BiomeData if set, otherwise the scraped fallback.
## Marks overrides with a trailing *.
func _merge_metric(bd, prop_name: String, sentinel, fallback) -> String:
	if bd == null:
		return str(fallback)
	var v = bd.get(prop_name)
	if v != null and v != sentinel:
		return "%s*" % str(v)
	return str(fallback)


func _has_any_override(bd) -> bool:
	return bd.override_max_enemies != -1 \
		or bd.override_wave_duration != -1.0 \
		or bd.override_spawn_distance_min != -1.0 \
		or bd.override_spawn_distance_max != -1.0


func _open_biome_edit_modal() -> void:
	var bd = view.get("data")
	if bd == null:
		return
	var modal := MetadataEditModal.new()
	EditorInterface.get_base_control().add_child(modal)
	modal.configure(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
	modal.saved.connect(_on_biome_saved)
	modal.popup_centered()


func _on_biome_saved(_r: Resource) -> void:
	# Ask the dashboard root to refresh so the list panel re-sorts + re-renders.
	var n: Node = self
	while n != null:
		if n.has_method("request_refresh"):
			n.request_refresh()
			return
		n = n.get_parent()
