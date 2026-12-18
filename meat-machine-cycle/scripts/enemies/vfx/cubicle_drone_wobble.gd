extends Node

const BOBBLE_HEIGHT: float = 4.0
const BOBBLE_PERIOD: float = 1.2


func _ready() -> void:
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	var parent := get_parent()
	if not parent or not parent is Node2D:
		return
	var spr := parent.get_node_or_null("Sprite")
	if not spr or not spr is Node2D:
		return
	var origin: float = (spr as Node2D).position.y
	var tw := (spr as Node2D).create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(spr, "position:y", origin - BOBBLE_HEIGHT, BOBBLE_PERIOD * 0.5)
	tw.tween_property(spr, "position:y", origin, BOBBLE_PERIOD * 0.5)
