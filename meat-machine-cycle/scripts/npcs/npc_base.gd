## NpcBase — Basisklasse fuer Safe-Zone NPCs.
## Area2D-basiert; zeichnet Sprite via _draw(), zeigt Prompt bei Spieler-Naehe.
## Subklassen ueberschreiben _create_visual() und _on_interacted().

class_name NpcBase
extends Area2D

signal interacted()

const INTERACT_RADIUS: float = 90.0
const JETBRAINS_FONT := preload("res://assets/fonts/jetbrainsmono_regular.woff2")

var _player_in_range: bool = false
var _players_in_range: Array = []
var _owns_npc_pause: bool = false
var _prompt_label: Label = null
var _name_label: Label = null

@export var npc_display_name: String = "NPC"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	collision_layer = 0
	collision_mask = 2  # PlayerBody (layer 2)

	var shape := CircleShape2D.new()
	shape.radius = INTERACT_RADIUS
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)

	_create_visual()
	_build_labels()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _create_visual() -> void:
	pass  # Subklassen zeichnen ihren Sprite


func _build_labels() -> void:
	_name_label = Label.new()
	_name_label.text = npc_display_name
	_name_label.add_theme_font_override("font", JETBRAINS_FONT)
	_name_label.add_theme_font_size_override("font_size", 13)
	_name_label.add_theme_color_override("font_color", Color(0.051, 0.910, 0.961, 1.0))
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-60, -52)
	_name_label.custom_minimum_size = Vector2(120, 0)
	add_child(_name_label)

	_prompt_label = Label.new()
	_prompt_label.text = "[E] Interagieren"
	_prompt_label.add_theme_font_override("font", JETBRAINS_FONT)
	_prompt_label.add_theme_font_size_override("font_size", 11)
	_prompt_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.9))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.position = Vector2(-60, -36)
	_prompt_label.custom_minimum_size = Vector2(120, 0)
	_prompt_label.visible = false
	add_child(_prompt_label)


func _is_dialog_open() -> bool:
	return false


func _close_dialog_from_cancel() -> void:
	pass


func _acquire_npc_pause() -> void:
	if CoopManager and CoopManager.is_coop():
		return
	var tree := get_tree()
	if tree and not tree.paused:
		tree.paused = true
		_owns_npc_pause = true


func _has_external_pause_owner() -> bool:
	if OptionsMenu and OptionsMenu.visible:
		return true
	if GameManager:
		if GameManager.is_paused:
			return true
		if GameManager.current_state in [
			GameManager.GameState.UPGRADE_SELECTION,
			GameManager.GameState.SHOP,
		]:
			return true
	var tree := get_tree()
	var scene := tree.current_scene if tree else null
	if is_instance_valid(scene):
		for modal_name: String in ["UpgradeSelection", "WeaponSwapPanel", "PauseMenu", "FirstRunOverlay"]:
			var modal := scene.find_child(modal_name, true, false)
			if modal is CanvasItem and (modal as CanvasItem).is_visible_in_tree():
				return true
			if modal is CanvasLayer and (modal as CanvasLayer).visible and not bool(modal.get("_dismissed")):
				return true
	return false


func _release_npc_pause(was_dialog_open: bool = false) -> void:
	var should_release := _owns_npc_pause or (was_dialog_open and not (CoopManager and CoopManager.is_coop()))
	_owns_npc_pause = false
	if not should_release:
		return
	var tree := get_tree()
	if not tree or _has_external_pause_owner():
		return
	tree.paused = false


func _is_local_player_body(body: Node) -> bool:
	if not is_instance_valid(body) or not body.is_in_group("player"):
		return false
	if CoopManager and CoopManager.is_coop() and body.has_method("_is_my_coop_player"):
		return bool(body.call("_is_my_coop_player"))
	return true


func _unhandled_input(event: InputEvent) -> void:
	if OptionsMenu and OptionsMenu.visible:
		return
	if _is_dialog_open():
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
			_close_dialog_from_cancel()
			var vp := get_viewport()
			if vp:
				vp.set_input_as_handled()
			return
		if event.is_action_pressed(&"interact"):
			_close_dialog_from_cancel()
			var vp := get_viewport()
			if vp:
				vp.set_input_as_handled()
		return
	var tree := get_tree()
	if tree and tree.paused:
		return
	if GameManager and (GameManager.is_paused or GameManager.has_blocking_modal()):
		return
	if _player_in_range and event.is_action_pressed(&"interact"):
		_on_interacted()
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()


func _on_interacted() -> void:
	interacted.emit()


func _on_body_entered(body: Node2D) -> void:
	if _is_local_player_body(body):
		if not _players_in_range.has(body):
			_players_in_range.append(body)
		_player_in_range = true
		if _prompt_label:
			_prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_players_in_range.erase(body)
		_players_in_range = _players_in_range.filter(func(p: Variant) -> bool: return is_instance_valid(p))
		_player_in_range = not _players_in_range.is_empty()
		if _prompt_label:
			_prompt_label.visible = _player_in_range
