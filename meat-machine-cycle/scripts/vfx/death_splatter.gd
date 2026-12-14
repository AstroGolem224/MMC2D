extends Node2D
## Einheitliches Death-Splatter-Script. Spritesheet per @export — 3 Szenen (Meat/Machine/Mix).
## 6x6=36 Frames @ 24fps. Nach letztem Frame: Blutpool-Fade ueber 3s.
## Zufaellige Rotation (+-15deg) und Scale-Variation (+-15%) fuer natuerlicheres Aussehen.

@export var spritesheet: Texture2D

const TOTAL_FRAMES := 36
const FPS          := 36.0

@onready var _sprite: Sprite2D = $Sprite

var _frame            := 0
var _timer            := 0.0
var _dt               := 1.0 / FPS
var _playing          := true
var _boss_scale_factor: float = 1.0


func _ready() -> void:
	if spritesheet:
		_sprite.texture = spritesheet
	# Zufaellige Rotation und Scale-Variation
	rotation = randf_range(-PI / 12.0, PI / 12.0)
	_sprite.scale *= randf_range(0.8, 1.25)
	if _boss_scale_factor != 1.0:
		_sprite.scale *= _boss_scale_factor


## Wird VOR add_child() gesetzt — faktor wird in _ready() angewendet.
func set_boss_scale(factor: float) -> void:
	_boss_scale_factor = factor


func _process(delta: float) -> void:
	if not _playing:
		return
	_timer += delta
	if _timer < _dt:
		return
	_timer -= _dt
	_frame += 1
	if _frame >= TOTAL_FRAMES:
		_playing = false
		# Letzten Frame als Blutpool-Stain stehen lassen und ausblenden
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate:a", 0.0, 3.0)
		tw.tween_callback(queue_free)
		return
	_sprite.frame = _frame
