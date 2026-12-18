## AssetPicker — generic single-select dialog for enemies/decorations/destructibles.
## Emits `asset_selected(id: String)` when user picks one.
@tool
class_name BiomeDashboardAssetPicker
extends AcceptDialog

signal asset_selected(id: String)

var _candidates: Array[String] = []
var _filter_edit: LineEdit
var _list: ItemList


func _ready() -> void:
	title = "Select asset"
	min_size = Vector2(400, 420)

	var v := VBoxContainer.new()
	add_child(v)

	_filter_edit = LineEdit.new()
	_filter_edit.placeholder_text = "Search…"
	_filter_edit.text_changed.connect(_on_filter_changed)
	v.add_child(_filter_edit)

	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_activated.connect(_on_item_activated)
	v.add_child(_list)

	get_ok_button().pressed.connect(_on_ok)
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
	close_requested.connect(queue_free)
	_refresh_list("")


func set_candidates(ids: Array[String]) -> void:
	_candidates = ids
	_refresh_list("")


func _refresh_list(filter: String) -> void:
	if _list == null:
		return
	_list.clear()
	var needle := filter.to_lower()
	for id in _candidates:
		if needle == "" or id.to_lower().find(needle) >= 0:
			_list.add_item(id)


func _on_filter_changed(text: String) -> void:
	_refresh_list(text)


func _on_item_activated(idx: int) -> void:
	asset_selected.emit(_list.get_item_text(idx))
	hide()
	queue_free()


func _on_ok() -> void:
	var sel := _list.get_selected_items()
	if sel.size() > 0:
		asset_selected.emit(_list.get_item_text(sel[0]))
