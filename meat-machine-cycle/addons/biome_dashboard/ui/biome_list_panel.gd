## BiomeListPanel — left sidebar. Shows 9 biomes, emits selection on click.
@tool
class_name BiomeListPanel
extends VBoxContainer

signal biome_selected(biome_id: StringName)

const TIER_COLORS := {
    "easy": Color(0.4, 0.8, 0.4),
    "medium": Color(0.9, 0.7, 0.3),
    "hard": Color(0.9, 0.4, 0.3),
    "boss-only": Color(0.85, 0.3, 0.3),
}

var _list: ItemList
var _refresh_btn: Button
var _biome_ids: Array[StringName] = []


func _ready() -> void:
    _build()


func _build() -> void:
    var header := Label.new()
    header.text = "Biomes"
    header.add_theme_font_size_override("font_size", 14)
    add_child(header)

    _list = ItemList.new()
    _list.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _list.item_selected.connect(_on_item_selected)
    add_child(_list)

    _refresh_btn = Button.new()
    _refresh_btn.text = "⟳ Refresh"
    _refresh_btn.pressed.connect(_on_refresh_pressed)
    add_child(_refresh_btn)


func populate(biomes: Array[Dictionary]) -> void:
    _list.clear()
    _biome_ids.clear()
    for b in biomes:
        var bd = b.get("data")
        var tier: String = bd.tier if bd != null else "medium"
        var color: Color = TIER_COLORS.get(tier, Color.WHITE)
        var order: int = bd.display_order if bd != null else 99
        var order_prefix: String = "%d. " % order if order < 99 else "—  "
        var label := "%s%s  [%s]" % [order_prefix, b.get("display_name", "Unknown"), tier]
        _list.add_item(label)
        _list.set_item_custom_fg_color(_list.item_count - 1, color)
        _biome_ids.append(b.get("id"))


func _on_item_selected(idx: int) -> void:
    if idx < 0 or idx >= _biome_ids.size():
        return
    biome_selected.emit(_biome_ids[idx])


func _on_refresh_pressed() -> void:
    var root := _find_dashboard_root()
    if root != null:
        root.request_refresh()


func _find_dashboard_root() -> Node:
    var n: Node = self
    while n != null:
        if n.has_method("request_refresh"):
            return n
        n = n.get_parent()
    return null
