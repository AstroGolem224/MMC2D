## ExportSection — generates a human-readable Markdown change-spec for one biome,
## listing every override (extras/disabled/metric overrides) the designer has made
## via the dashboard. The output is copied to clipboard and written to
## res://docs/biome_changes/<id>_YYYY-MM-DD-HHMMSS.md so it can be handed to an
## implementation agent for game-side wiring.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const EXPORT_DIR := "res://docs/biome_changes/"

var _vbox: VBoxContainer


func _ready() -> void:
	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 4)
	add_child(_vbox)


func _rebuild() -> void:
	for c in _vbox.get_children():
		c.queue_free()

	var heading := Label.new()
	heading.text = "🧾 Export Change Spec"
	heading.add_theme_font_size_override("font_size", 14)
	heading.modulate = Color(0.6, 0.65, 0.75)
	_vbox.add_child(heading)

	var desc := Label.new()
	desc.text = "Writes a Markdown file listing every dashboard-only change for this biome (extras, disabled, metric overrides). Hand the file to an implementation agent to apply the changes in game code."
	desc.modulate = Color(0.55, 0.6, 0.7)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 11)
	_vbox.add_child(desc)

	var row := HBoxContainer.new()
	_vbox.add_child(row)

	var export_btn := Button.new()
	export_btn.text = "📋 Export + copy to clipboard"
	export_btn.pressed.connect(_on_export_pressed)
	row.add_child(export_btn)


func _on_export_pressed() -> void:
	if view.is_empty():
		return
	var md := _build_markdown()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(EXPORT_DIR))
	var id := String(view.get("id", "unknown"))
	var ts := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var path := EXPORT_DIR + "%s_%s.md" % [id, ts]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_show_info("Could not write file at %s" % path)
		return
	f.store_string(md)
	f.close()
	DisplayServer.clipboard_set(md)
	_show_info("Written: %s\n(Also copied to clipboard.)" % path)


func _build_markdown() -> String:
	var bd = view.get("data")
	var scraped: Dictionary = view.get("scraped", {})
	var id := String(view.get("id", "?"))
	var display_name := String(view.get("display_name", id))
	var script_path := String(view.get("arena_main_script", ""))

	var lines: Array[String] = []
	lines.append("# Biome Change Spec — %s" % display_name)
	lines.append("")
	lines.append("**Biome ID:** `%s`  " % id)
	lines.append("**Arena script:** `%s`  " % script_path)
	lines.append("**Exported:** %s" % Time.get_datetime_string_from_system())
	lines.append("")
	lines.append("This document describes dashboard-configured changes that the game code does")
	lines.append("not yet consume. An implementation agent should apply these by editing the")
	lines.append("arena-main script (and any helpers) so runtime behavior reflects the design.")
	lines.append("")

	lines.append("## Source of truth")
	lines.append("")
	lines.append("Sidecar resource: `res://data/biome_dashboard/biomes/%s.tres`" % id)
	lines.append("")
	lines.append("Any discrepancy between this spec and the sidecar should be resolved by")
	lines.append("re-reading the sidecar — it is authoritative.")
	lines.append("")

	# --- Metric overrides ---
	lines.append("## Metric Overrides")
	lines.append("")
	var metric_lines: Array[String] = []
	if bd:
		if bd.override_max_enemies != -1:
			metric_lines.append("- `MAX_ENEMIES`: override **%d** (scraped: %s)" % [
				bd.override_max_enemies, scraped.get("max_enemies", "?")])
		if bd.override_wave_duration != -1.0:
			metric_lines.append("- `WAVE_DURATION`: override **%s** (scraped: %s)" % [
				bd.override_wave_duration, scraped.get("wave_duration", "?")])
		if bd.override_spawn_distance_min != -1.0:
			metric_lines.append("- `SPAWN_DISTANCE_MIN`: override **%s** (scraped: %s)" % [
				bd.override_spawn_distance_min, scraped.get("spawn_distance_min", "?")])
		if bd.override_spawn_distance_max != -1.0:
			metric_lines.append("- `SPAWN_DISTANCE_MAX`: override **%s** (scraped: %s)" % [
				bd.override_spawn_distance_max, scraped.get("spawn_distance_max", "?")])
	if metric_lines.is_empty():
		lines.append("_No metric overrides._")
	else:
		lines.append("Replace the corresponding `const` values in `%s` with the override values:" % script_path.get_file())
		lines.append("")
		for m in metric_lines:
			lines.append(m)
	lines.append("")

	# --- Enemy pool ---
	lines.append("## Enemy Pool")
	lines.append("")
	var from_code: Array = view.get("enemy_scene_keys", [])
	lines.append("Current code spawn pool (scraped from `ENEMY_SCENES`): %d enemies" % from_code.size())
	if from_code.size() > 0:
		lines.append("")
		lines.append("<details><summary>Code pool</summary>")
		lines.append("")
		for k in from_code:
			lines.append("- `%s`" % k)
		lines.append("")
		lines.append("</details>")
	lines.append("")

	if bd:
		if bd.extra_enemy_ids.size() > 0:
			lines.append("### + Add these enemies to the biome's spawn pool")
			lines.append("")
			for eid in bd.extra_enemy_ids:
				lines.append("- `%s`" % eid)
			lines.append("")
		if bd.disabled_enemy_ids.size() > 0:
			lines.append("### − Disable these enemies from the biome's spawn pool")
			lines.append("")
			for did in bd.disabled_enemy_ids:
				lines.append("- `%s` — remove from any spawn logic that picks this id" % did)
			lines.append("")
		if bd.extra_enemy_ids.size() == 0 and bd.disabled_enemy_ids.size() == 0:
			lines.append("_No enemy-pool changes._")
			lines.append("")

	# --- Decorations ---
	lines.append("## Decorations")
	lines.append("")
	if bd and (bd.extra_decoration_ids.size() > 0 or bd.disabled_decoration_ids.size() > 0):
		if bd.extra_decoration_ids.size() > 0:
			lines.append("### + Add decorations")
			lines.append("")
			for did in bd.extra_decoration_ids:
				lines.append("- `%s`" % did)
			lines.append("")
		if bd.disabled_decoration_ids.size() > 0:
			lines.append("### − Remove decorations")
			lines.append("")
			for did in bd.disabled_decoration_ids:
				lines.append("- `%s`" % did)
			lines.append("")
	else:
		lines.append("_No decoration changes._")
		lines.append("")

	# --- Destructibles ---
	lines.append("## Destructibles")
	lines.append("")
	if bd and (bd.extra_destructible_ids.size() > 0 or bd.disabled_destructible_ids.size() > 0):
		if bd.extra_destructible_ids.size() > 0:
			lines.append("### + Add destructibles")
			lines.append("")
			for did in bd.extra_destructible_ids:
				lines.append("- `%s`" % did)
			lines.append("")
		if bd.disabled_destructible_ids.size() > 0:
			lines.append("### − Remove destructibles")
			lines.append("")
			for did in bd.disabled_destructible_ids:
				lines.append("- `%s`" % did)
			lines.append("")
	else:
		lines.append("_No destructible changes._")
		lines.append("")

	# --- Soundtrack ---
	lines.append("## Soundtrack")
	lines.append("")
	if bd and (bd.arena_tracks.size() > 0 or bd.boss_tracks.size() > 0):
		lines.append("Already wired via `WaveArenaMain._apply_biome_data()` — no action needed.")
		lines.append("")
		if bd.arena_tracks.size() > 0:
			lines.append("Arena tracks (%d):" % bd.arena_tracks.size())
			for t in bd.arena_tracks:
				if t != null and t.resource_path != "":
					lines.append("- `%s`" % t.resource_path)
			lines.append("")
		if bd.boss_tracks.size() > 0:
			lines.append("Boss tracks (%d):" % bd.boss_tracks.size())
			for t in bd.boss_tracks:
				if t != null and t.resource_path != "":
					lines.append("- `%s`" % t.resource_path)
			lines.append("")
	else:
		lines.append("_No soundtrack configured._")
		lines.append("")

	# --- Notes + description ---
	if bd and bd.notes != "":
		lines.append("## Designer Notes")
		lines.append("")
		lines.append(bd.notes)
		lines.append("")

	# --- Hints for implementer ---
	lines.append("---")
	lines.append("")
	lines.append("## Implementation Hints")
	lines.append("")
	lines.append("- Arena-main scripts currently build hardcoded spawn-type arrays inside `_spawn_enemy_wave()` or via `ENEMY_SCENES` + subclass hooks.")
	lines.append("- A clean way to wire pool overrides is to extend `WaveArenaMain._apply_biome_data()` with helpers like `_filtered_enemy_types(base_types)` that read `BiomeData.extra_enemy_ids` / `disabled_enemy_ids`.")
	lines.append("- Metric overrides can be exposed the same way: override getters like `_get_wave_duration()` check `override_wave_duration != -1.0` before returning the constant.")
	lines.append("- Keep the sidecar authoritative — never hardcode the override values back into `.gd` source.")

	return "\n".join(lines) + "\n"


func _show_info(msg: String) -> void:
	var dlg := AcceptDialog.new()
	dlg.title = "Export complete"
	dlg.dialog_text = msg
	dlg.confirmed.connect(dlg.queue_free)
	dlg.canceled.connect(dlg.queue_free)
	dlg.close_requested.connect(dlg.queue_free)
	EditorInterface.get_base_control().add_child(dlg)
	dlg.popup_centered()
