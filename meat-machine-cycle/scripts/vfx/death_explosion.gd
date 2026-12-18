extends Node2D

const TOTAL_FRAMES := 36
const FPS := 24.0

@onready var _sprite: Sprite2D = get_node_or_null("Sprite") as Sprite2D

var _frame := 0
var _timer := 0.0
var _frame_dt := 1.0 / FPS


func _ready() -> void:
	if (SettingsManager and SettingsManager.vfx_disabled()) or not is_instance_valid(_sprite):
		queue_free()
		return
	_sprite.modulate.a *= SettingsManager.get_vfx_alpha() if SettingsManager else 1.0


func _process(delta: float) -> void:
	if not is_instance_valid(_sprite):
		queue_free()
		return
	_timer += delta
	if _timer >= _frame_dt:
		_timer -= _frame_dt
		_frame += 1
		if _frame >= TOTAL_FRAMES:
			queue_free()
			return
		_sprite.frame = _frame
