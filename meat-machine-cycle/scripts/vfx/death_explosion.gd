extends Node2D

const TOTAL_FRAMES := 36
const FPS := 24.0

@onready var _sprite: Sprite2D = $Sprite

var _frame := 0
var _timer := 0.0
var _frame_dt := 1.0 / FPS


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= _frame_dt:
		_timer -= _frame_dt
		_frame += 1
		if _frame >= TOTAL_FRAMES:
			queue_free()
			return
		_sprite.frame = _frame
