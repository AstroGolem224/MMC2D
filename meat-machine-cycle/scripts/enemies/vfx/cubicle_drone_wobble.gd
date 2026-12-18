extends Node

const BOBBLE_HEIGHT: float = 4.0
const BOBBLE_PERIOD: float = 1.2


var _spr: Node2D = null
var _origin_y: float = 0.0
var _tween: Tween = null


func _ready() -> void:
	var parent := get_parent()
	if not parent or not (parent is Node2D):
		return
	var spr := parent.get_node_or_null("Sprite")
	if not spr or not (spr is Node2D):
		return
	_spr = spr as Node2D
	_origin_y = _spr.position.y
	if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
		if not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)
	_sync_wobble()


func _exit_tree() -> void:
	if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
		if SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null


func _on_reduced_motion_changed(_enabled: bool) -> void:
	_sync_wobble()


func _sync_wobble() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null
	if not is_instance_valid(_spr):
		return
	_spr.position.y = _origin_y
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	_tween = _spr.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_spr, "position:y", _origin_y - BOBBLE_HEIGHT, BOBBLE_PERIOD * 0.5)
	_tween.tween_property(_spr, "position:y", _origin_y, BOBBLE_PERIOD * 0.5)
