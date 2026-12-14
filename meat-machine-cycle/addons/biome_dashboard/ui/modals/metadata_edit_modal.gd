## MetadataEditModal — generic editor for any sidecar Resource with @export properties.
## Auto-introspects the resource and renders appropriate controls per property type.
@tool
class_name BiomeDashboardMetadataEditModal
extends AcceptDialog

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")

signal saved(resource: Resource)

var _resource: Resource
var _save_path: String
var _vbox: VBoxContainer
var _fields: Dictionary = {}  # prop_name -> Control


func _ready() -> void:
	title = "Edit Metadata"
	min_size = Vector2(480, 420)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(460, 380)
	add_child(scroll)
	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_vbox)
	get_ok_button().pressed.connect(_on_save)
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
	close_requested.connect(queue_free)


func configure(resource: Resource, save_path: String) -> void:
	_resource = resource
	_save_path = save_path
	_build_fields()


func _build_fields() -> void:
	for c in _vbox.get_children():
		c.queue_free()
	_fields.clear()

	for prop in _resource.get_property_list():
		if prop.usage & PROPERTY_USAGE_EDITOR == 0:
			continue
		if prop.name.begins_with("_") or prop.name in ["resource_local_to_scene", "resource_name", "resource_path", "script"]:
			continue
		_vbox.add_child(_build_field(prop))


func _build_field(prop: Dictionary) -> Control:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = prop.name
	lbl.custom_minimum_size.x = 140
	row.add_child(lbl)

	var value = _resource.get(prop.name)
	var control: Control

	match prop.type:
		TYPE_STRING, TYPE_STRING_NAME:
			var edit := LineEdit.new()
			edit.text = String(value)
			edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			control = edit
		TYPE_INT:
			if prop.hint == PROPERTY_HINT_ENUM:
				var opt := OptionButton.new()
				var options := String(prop.hint_string).split(",")
				for o in options:
					opt.add_item(o)
				opt.selected = int(value)
				control = opt
			else:
				var spin := SpinBox.new()
				spin.min_value = -1
				spin.max_value = 99999
				spin.value = int(value)
				control = spin
		TYPE_FLOAT:
			var spin := SpinBox.new()
			spin.step = 0.1
			spin.min_value = -1.0
			spin.max_value = 99999.0
			spin.value = float(value)
			control = spin
		TYPE_PACKED_STRING_ARRAY:
			var edit := LineEdit.new()
			edit.text = ", ".join(value)
			edit.placeholder_text = "comma-separated"
			edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			control = edit
		_:
			var lbl2 := Label.new()
			lbl2.text = "(%s — read-only)" % type_string(prop.type)
			control = lbl2

	row.add_child(control)
	_fields[prop.name] = control
	return row


func _on_save() -> void:
	for prop_name in _fields.keys():
		var ctrl = _fields[prop_name]
		var prop_type := typeof(_resource.get(prop_name))
		if ctrl is LineEdit:
			if prop_type == TYPE_PACKED_STRING_ARRAY:
				var parts = (ctrl as LineEdit).text.split(",", false)
				var trimmed := PackedStringArray()
				for p in parts:
					var t := String(p).strip_edges()
					if t != "":
						trimmed.append(t)
				_resource.set(prop_name, trimmed)
			elif prop_type == TYPE_STRING_NAME:
				_resource.set(prop_name, StringName((ctrl as LineEdit).text))
			else:
				_resource.set(prop_name, (ctrl as LineEdit).text)
		elif ctrl is OptionButton:
			_resource.set(prop_name, (ctrl as OptionButton).selected)
		elif ctrl is SpinBox:
			var prop_typeof := typeof(_resource.get(prop_name))
			if prop_typeof == TYPE_FLOAT:
				_resource.set(prop_name, (ctrl as SpinBox).value)
			else:
				_resource.set(prop_name, int((ctrl as SpinBox).value))
	SidecarLoader.save(_resource, _save_path)
	saved.emit(_resource)
