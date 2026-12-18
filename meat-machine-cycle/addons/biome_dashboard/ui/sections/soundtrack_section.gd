## SoundtrackSection — two lists: arena tracks, boss tracks.
## Previews use a local AudioStreamPlayer (editor-side only).
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")

var _vbox: VBoxContainer
var _preview_player: AudioStreamPlayer


func _ready() -> void:
	_vbox = VBoxContainer.new()
	add_child(_vbox)

	_preview_player = AudioStreamPlayer.new()
	add_child(_preview_player)


func _exit_tree() -> void:
	if is_instance_valid(_preview_player):
		_preview_player.stop()


func _rebuild() -> void:
	if is_instance_valid(_preview_player):
		_preview_player.stop()
	for c in _vbox.get_children():
		c.queue_free()

	var heading := Label.new()
	heading.text = "🎵 Soundtrack"
	heading.add_theme_font_size_override("font_size", 14)
	heading.modulate = Color(0.6, 0.65, 0.75)
	_vbox.add_child(heading)

	var bd = view.get("data")
	if bd == null:
		return

	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(split)

	split.add_child(_build_track_column("Arena Tracks", bd, "arena_tracks"))
	split.add_child(_build_track_column("Boss Tracks", bd, "boss_tracks"))


func _build_track_column(title: String, bd, prop_name: String) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var title_lbl := Label.new()
	title_lbl.text = "%s (%d)" % [title, bd.get(prop_name).size()]
	col.add_child(title_lbl)

	var tracks: Array = bd.get(prop_name)
	for i in range(tracks.size()):
		col.add_child(_build_track_row(bd, prop_name, i, tracks[i]))

	var add_btn := Button.new()
	add_btn.text = "+ add track"
	add_btn.pressed.connect(func(): _open_add_dialog(bd, prop_name))
	col.add_child(add_btn)

	return col


func _build_track_row(bd, prop_name: String, idx: int, stream: AudioStream) -> Control:
	var row := HBoxContainer.new()
	var play_btn := Button.new()
	play_btn.text = "▶"
	play_btn.custom_minimum_size = Vector2(32, 0)
	play_btn.pressed.connect(func(): _play_preview(stream))
	row.add_child(play_btn)

	var name_lbl := Label.new()
	var path := _stream_path(stream)
	name_lbl.text = _shorten(path.get_file())
	name_lbl.custom_minimum_size.x = 200
	row.add_child(name_lbl)

	var len_lbl := Label.new()
	len_lbl.text = "%.0fs" % (stream.get_length() if stream else 0.0)
	len_lbl.custom_minimum_size.x = 48
	row.add_child(len_lbl)

	var del_btn := Button.new()
	del_btn.text = "✕"
	del_btn.pressed.connect(func(): _remove_track(bd, prop_name, idx))
	row.add_child(del_btn)

	var up_btn := Button.new()
	up_btn.text = "↑"
	up_btn.disabled = idx == 0
	up_btn.pressed.connect(func(): _reorder(bd, prop_name, idx, idx - 1))
	row.add_child(up_btn)

	var down_btn := Button.new()
	down_btn.text = "↓"
	down_btn.disabled = idx >= bd.get(prop_name).size() - 1
	down_btn.pressed.connect(func(): _reorder(bd, prop_name, idx, idx + 1))
	row.add_child(down_btn)

	return row


func _shorten(fname: String) -> String:
	var stripped := fname.replace("ClawMachineGames - ", "").replace("MMC OST - ", "").replace(".ogg", "").replace(".mp3", "")
	if stripped.length() > 40:
		stripped = stripped.substr(0, 37) + "…"
	return stripped


func _stream_path(stream: AudioStream) -> String:
	return stream.resource_path if stream else ""


func _play_preview(stream: AudioStream) -> void:
	if not is_instance_valid(_preview_player):
		return
	_preview_player.stop()
	if stream == null:
		return
	_preview_player.stream = stream
	_preview_player.play()


func _remove_track(bd, prop_name: String, idx: int) -> void:
	var arr: Array = bd.get(prop_name)
	if idx < 0 or idx >= arr.size():
		return
	arr.remove_at(idx)
	bd.set(prop_name, arr)
	_persist(bd)
	_rebuild()


func _reorder(bd, prop_name: String, from_idx: int, to_idx: int) -> void:
	var arr: Array = bd.get(prop_name)
	if from_idx < 0 or from_idx >= arr.size() or to_idx < 0 or to_idx >= arr.size():
		return
	var tmp = arr[from_idx]
	arr[from_idx] = arr[to_idx]
	arr[to_idx] = tmp
	bd.set(prop_name, arr)
	_persist(bd)
	_rebuild()


func _open_add_dialog(bd, prop_name: String) -> void:
	var dlg := EditorFileDialog.new()
	dlg.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILES
	dlg.access = EditorFileDialog.ACCESS_RESOURCES
	dlg.current_dir = "res://assets/music/"
	dlg.filters = PackedStringArray(["*.ogg ; OGG", "*.mp3 ; MP3", "*.wav ; WAV"])
	dlg.files_selected.connect(func(paths: PackedStringArray):
		var arr: Array = bd.get(prop_name)
		for p in paths:
			var s: AudioStream = load(p)
			if s != null:
				arr.append(s)
		bd.set(prop_name, arr)
		_persist(bd)
		if is_instance_valid(self):
			_rebuild()
		if is_instance_valid(dlg):
			dlg.queue_free())
	dlg.canceled.connect(func():
		if is_instance_valid(dlg):
			dlg.queue_free())
	dlg.close_requested.connect(func():
		if is_instance_valid(dlg):
			dlg.queue_free())
	EditorInterface.get_base_control().add_child(dlg)
	dlg.popup_centered_ratio(0.7)


func _persist(bd) -> void:
	SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
