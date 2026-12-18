## EnemiesSection — table of enemies assigned to this biome.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const AssetPicker := preload("res://addons/biome_dashboard/ui/pickers/asset_picker.gd")
const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")

const COMBAT_COLORS := {
    0: Color(0.3, 0.6, 1.0),   # melee
    1: Color(1.0, 0.6, 0.3),   # ranged
    2: Color(0.8, 0.4, 1.0),   # summoner
    3: Color(0.8, 0.4, 1.0),   # support
    4: Color(1.0, 0.3, 0.3),   # hazard
    5: Color(0.7, 0.7, 0.7),   # mixed
}
const COMBAT_LABELS := ["melee", "ranged", "summoner", "support", "hazard", "mixed"]
const SIZE_LABELS := ["small", "medium", "large", "boss-sized"]
const TIER_LABELS := ["trash", "elite", "mini-boss"]

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    _vbox.add_theme_constant_override("separation", 2)
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "👥 Enemies"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var warn := Label.new()
    warn.text = "⚠ Assign/disable changes are dashboard-only — game-side integration is v1.1. Use 'Export Change Spec' below to hand off to an implementation agent."
    warn.modulate = Color(0.9, 0.7, 0.3)
    warn.add_theme_font_size_override("font_size", 10)
    warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _vbox.add_child(warn)

    var ids := _resolve_enemy_ids()
    if ids.is_empty():
        var empty := Label.new()
        empty.text = "(no enemies)"
        empty.modulate = Color(0.5, 0.5, 0.55)
        _vbox.add_child(empty)
        return

    var header_row := _build_row(["ENEMY", "COMBAT", "SIZE", "TIER", "TAGS"], Color(0.5, 0.5, 0.55))
    _vbox.add_child(header_row)

    var add_btn := Button.new()
    add_btn.text = "+ assign enemy"
    add_btn.pressed.connect(_on_add_pressed)
    _vbox.add_child(add_btn)

    for id in ids:
        _vbox.add_child(_build_enemy_row(id))


func _resolve_enemy_ids() -> Array[String]:
    ## Returns all enemies (code + extras). Disabled ones are INCLUDED so the user
    ## can toggle them back on — they get rendered with reduced opacity instead.
    var bd = view.get("data")
    var from_code: Array = view.get("enemy_scene_keys", [])
    var merged: Array[String] = []
    for k in from_code:
        merged.append(String(k))
    if bd:
        for x in bd.extra_enemy_ids:
            if not merged.has(String(x)):
                merged.append(String(x))
    return merged


func _is_disabled(id: String) -> bool:
    var bd = view.get("data")
    if bd == null:
        return false
    for d in bd.disabled_enemy_ids:
        if String(d) == id:
            return true
    return false


func _build_enemy_row(id: String) -> Control:
    var md: EnemyMetadata = _lookup_metadata(id)
    var combat: int = clampi(int(md.combat_type) if md else 0, 0, COMBAT_LABELS.size() - 1)
    var size_i: int = clampi(int(md.size_class) if md else 1, 0, SIZE_LABELS.size() - 1)
    var tier: int = clampi(int(md.difficulty_tier) if md else 0, 0, TIER_LABELS.size() - 1)
    var tags: PackedStringArray = md.tags if md else PackedStringArray()

    var is_extra: bool = _is_extra_enemy(id)
    var disabled: bool = _is_disabled(id)
    var name_color: Color = Color(0.55, 0.85, 0.55) if is_extra else Color.WHITE

    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_STOP

    # Enabled/disabled switch — replaces the old ✕ remove button
    var toggle := CheckButton.new()
    toggle.button_pressed = not disabled
    toggle.tooltip_text = "Enabled — enemy spawns in this biome"
    toggle.toggled.connect(func(pressed: bool): _on_toggle_changed(id, pressed))
    row.add_child(toggle)

    # Only clicking on the text cells opens the edit modal — the toggle swallows its own click.
    var clickable := HBoxContainer.new()
    clickable.mouse_filter = Control.MOUSE_FILTER_STOP
    clickable.gui_input.connect(func(event: InputEvent):
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _on_enemy_row_clicked(id))
    row.add_child(clickable)

    var suffix: String = "  (extra)" if is_extra else ""
    clickable.add_child(_cell_text(id + suffix, name_color, 200))
    clickable.add_child(_cell_text(COMBAT_LABELS[combat], COMBAT_COLORS.get(combat, Color.WHITE), 90))
    clickable.add_child(_cell_text(SIZE_LABELS[size_i], Color(0.7, 0.7, 0.7), 90))
    clickable.add_child(_cell_text(TIER_LABELS[tier], Color(0.7, 0.7, 0.7), 90))
    clickable.add_child(_cell_text(", ".join(tags), Color(0.5, 0.55, 0.65), 300))

    if disabled:
        row.modulate = Color(0.45, 0.45, 0.45)
    return row


func _on_toggle_changed(id: String, enabled: bool) -> void:
    var bd = view.get("data")
    if bd == null:
        return
    var is_extra: bool = _is_extra_enemy(id)
    if is_extra:
        # Extras toggling off means removing from extras entirely
        if not enabled:
            var arr := PackedStringArray()
            for x in bd.extra_enemy_ids:
                if String(x) != id:
                    arr.append(String(x))
            bd.extra_enemy_ids = arr
    else:
        # Code enemies: toggle adds/removes from disabled list
        var arr := PackedStringArray()
        for d in bd.disabled_enemy_ids:
            if String(d) != id:
                arr.append(String(d))
        if not enabled and not arr.has(id):
            arr.append(id)
        bd.disabled_enemy_ids = arr
    SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
    _rebuild()


func _is_extra_enemy(id: String) -> bool:
    var bd = view.get("data")
    if bd == null:
        return false
    for x in bd.extra_enemy_ids:
        if String(x) == id:
            return true
    return false


func _build_row(texts: Array, color: Color) -> Control:
    var row := HBoxContainer.new()
    for t in texts:
        row.add_child(_cell_text(String(t), color, 90 if t != texts[0] else 200))
    return row


func _cell_text(text: String, color: Color, min_w: int) -> Control:
    var lbl := Label.new()
    lbl.text = text
    lbl.modulate = color
    lbl.custom_minimum_size.x = min_w
    return lbl


func _lookup_metadata(id: String) -> EnemyMetadata:
    # Find the dashboard to reach the repository (parent → detail panel → dashboard root)
    var root: Node = _find_dashboard_root()
    if root == null:
        return null
    var cat: Dictionary = root.repository.enemy_catalog
    if cat.has(id):
        return cat[id].get("metadata")
    return null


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
    var existing := _resolve_enemy_ids()
    var all: Array[String] = []
    for k in root.repository.enemy_catalog.keys():
        var s := String(k)
        if not existing.has(s):
            all.append(s)
    picker.asset_selected.connect(_on_enemy_picked)
    EditorInterface.get_base_control().add_child(picker)
    picker.set_candidates(all)
    picker.popup_centered()


func _on_enemy_picked(id: String) -> void:
    var bd = view.get("data")
    if bd == null:
        return
    var arr := PackedStringArray(bd.extra_enemy_ids)
    if not arr.has(id):
        arr.append(id)
        bd.extra_enemy_ids = arr
        SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
    _rebuild()


func _on_enemy_row_clicked(id: String) -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var entry: Dictionary = root.repository.enemy_catalog.get(id, {})
    var md = entry.get("metadata")
    if md == null:
        return
    var modal := MetadataEditModal.new()
    EditorInterface.get_base_control().add_child(modal)
    modal.configure(md, "res://data/biome_dashboard/enemies/%s.tres" % id)
    modal.saved.connect(func(_r):
        if is_instance_valid(self):
            _rebuild())
    modal.popup_centered()
