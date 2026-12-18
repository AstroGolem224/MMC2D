extends Sprite2D
## Standalone Overload-Explosion-VFX für Patch Tuesday.
##
## Spielt das 4x4 Spritesheet einmalig bei 18 FPS, dann queue_free.
## Wird vom patch_tuesday_sprite.gd beim Tod des Enemys an dessen Position gespawnt.

const FPS: float = 18.0
const COLS: int = 4
const ROWS: int = 4
const TOTAL_FRAMES: int = 16

var _frame_timer: float = 0.0


func _ready() -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		queue_free()
		return
	modulate.a *= SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	hframes = COLS
	vframes = ROWS
	frame = 0
	z_as_relative = false
	z_index = 1000
	if SettingsManager and SettingsManager.get_reduced_motion():
		set_process(false)
		frame = 5
		modulate.a *= 0.45
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.35)
		tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	_frame_timer += delta
	var frame_dur: float = 1.0 / FPS
	if _frame_timer < frame_dur:
		return
	_frame_timer -= frame_dur
	var next_frame: int = frame + 1
	if next_frame >= TOTAL_FRAMES:
		queue_free()
		return
	frame = next_frame
