## CyberToggle — kompakter, rechteckiger Neon-Schalter (42×16 px).
## Keine Mobile-App-Pill-Optik: nur ein schmaler Knob, der links/rechts rastet.
##
## Signale:
##   toggled(on: bool)  — vererbt von Button
class_name CyberToggle
extends Button

const COL_FRAME_OFF    := Color(0.153, 0.898, 1.0,   0.40)
const COL_FRAME_ON     := Color(0.231, 0.878, 0.486, 0.92)  # PixelMenuStyle.COL_GREEN
const COL_BG           := Color(0.022, 0.036, 0.060, 0.96)
const COL_KNOB_OFF     := Color(0.553, 0.635, 0.714, 0.82)  # PixelMenuStyle.COL_STEEL_DIM
const COL_KNOB_ON      := Color(0.231, 0.878, 0.486, 1.0)
const COL_KNOB_GLOW_ON := Color(0.231, 0.878, 0.486, 0.22)
const COL_FOCUS        := Color(1.0,   0.722, 0.310, 0.92)  # PixelMenuStyle.COL_AMBER_BRIGHT

const W: float = 52.0
const H: float = 22.0
const PAD: float = 3.0

var _anim_t: float = 0.0
var _flicker_t: float = 0.0


func _init() -> void:
	toggle_mode = true


func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	clip_text = true
	text = ""
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	_anim_t = 1.0 if button_pressed else 0.0
	toggled.connect(func(on: bool):
		if SettingsManager and SettingsManager.get_reduced_motion():
			_anim_t = 1.0 if on else 0.0
			_flicker_t = 0.0
			set_process(false)
			queue_redraw()
		else:
			_flicker_t = 0.08
			set_process(true)
			queue_redraw()
	)
	resized.connect(queue_redraw)
	set_process(false)


func set_on(v: bool) -> void:
	set_pressed_no_signal(v)
	_anim_t = 1.0 if v else 0.0
	_flicker_t = 0.0
	set_process(false)
	queue_redraw()


func is_on() -> bool:
	return button_pressed


func _process(delta: float) -> void:
	var target: float = 1.0 if button_pressed else 0.0
	var new_t: float = lerp(_anim_t, target, clamp(delta * 20.0, 0.0, 1.0))
	var changed: bool = absf(new_t - _anim_t) > 0.002
	_anim_t = new_t
	if _flicker_t > 0.0:
		_flicker_t = max(_flicker_t - delta, 0.0)
		changed = true
	if changed:
		queue_redraw()
	else:
		_anim_t = target
		queue_redraw()
		set_process(false)


func _draw() -> void:
	var sz := size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return

	## 1. BG: fast schwarz, egal ob ON oder OFF.
	var bg: Color = COL_BG
	if not disabled and _flicker_t > 0.04:
		bg = Color(0.4, 0.55, 0.6, 0.7)  ## kurzer Flicker
	draw_rect(Rect2(0, 0, sz.x, sz.y), bg, true)

	## 2. 1-px Rand (dimmed cyan off, green on — neutral grau bei disabled).
	var frame: Color = Color(COL_KNOB_OFF.r, COL_KNOB_OFF.g, COL_KNOB_OFF.b, 0.35) if disabled else COL_FRAME_OFF.lerp(COL_FRAME_ON, _anim_t)
	if not disabled and is_hovered():
		frame = frame.lerp(Color(0, 0.851, 1, 0.75), 0.4)
	draw_rect(Rect2(0, 0, sz.x, sz.y), frame, false, 1.0)

	## 3. Knob: schmales Rechteck, rastet links/rechts (pixel-aligned).
	var knob_w: float = floor(sz.x * 0.42)
	var knob_h: float = floor(sz.y - PAD * 2.0)
	var knob_x: float = floor(lerp(PAD, sz.x - PAD - knob_w, _anim_t))
	var knob_col: Color = Color(COL_KNOB_OFF.r, COL_KNOB_OFF.g, COL_KNOB_OFF.b, 0.45) if disabled else COL_KNOB_OFF.lerp(COL_KNOB_ON, _anim_t)
	draw_rect(Rect2(knob_x, PAD, knob_w, knob_h), knob_col, true)

	## 4. ON-Halo: sehr dezentes grünes Rechteck hinter dem Knob (keine Ringe).
	if not disabled and _anim_t > 0.1:
		draw_rect(
			Rect2(knob_x - 2.0, 1.0, knob_w + 4.0, sz.y - 2.0),
			Color(COL_KNOB_GLOW_ON.r, COL_KNOB_GLOW_ON.g, COL_KNOB_GLOW_ON.b, COL_KNOB_GLOW_ON.a * _anim_t),
			true
		)

	## 5. Focus-Rand (außen, 1 px amber, kein Draw-Center).
	if not disabled and has_focus():
		draw_rect(Rect2(-1, -1, sz.x + 2, sz.y + 2), COL_FOCUS, false, 1.0)
