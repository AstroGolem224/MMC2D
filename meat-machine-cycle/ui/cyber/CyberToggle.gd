## CyberToggle — kompakter, rechteckiger Neon-Schalter (42×16 px).
## Keine Mobile-App-Pill-Optik: nur ein schmaler Knob, der links/rechts rastet.
##
## Signale:
##   toggled(on: bool)  — vererbt von Button
class_name CyberToggle
extends Button

const COL_FRAME_OFF    := Color(0.0,   0.851, 1.0,   0.35)
const COL_FRAME_ON     := Color(0.0,   1.0,   0.667, 0.85)
const COL_BG           := Color(0.012, 0.063, 0.09,  0.95)  # #031017
const COL_KNOB_OFF     := Color(0.22,  0.314, 0.353, 0.75)  # #38505a
const COL_KNOB_ON      := Color(0.0,   1.0,   0.667, 0.9)
const COL_KNOB_GLOW_ON := Color(0.0,   1.0,   0.667, 0.18)
const COL_FOCUS        := Color(1.0,   0.102, 0.784, 0.85)

const W: float = 42.0
const H: float = 16.0
const PAD: float = 2.0

var _anim_t: float = 0.0
var _flicker_t: float = 0.0


func _init() -> void:
	toggle_mode = true


func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	clip_text = true
	text = ""
	focus_mode = Control.FOCUS_ALL
	_anim_t = 1.0 if button_pressed else 0.0
	toggled.connect(func(_on):
		_flicker_t = 0.08
		queue_redraw()
	)
	resized.connect(queue_redraw)


func set_on(v: bool) -> void:
	button_pressed = v
	_anim_t = 1.0 if v else 0.0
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


func _draw() -> void:
	var sz := size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return

	## 1. BG: fast schwarz, egal ob ON oder OFF.
	var bg: Color = COL_BG
	if _flicker_t > 0.04:
		bg = Color(0.4, 0.55, 0.6, 0.7)  ## kurzer Flicker
	draw_rect(Rect2(0, 0, sz.x, sz.y), bg, true)

	## 2. 1-px Rand (dimmed cyan off, green on — kein glow).
	var frame: Color = COL_FRAME_OFF.lerp(COL_FRAME_ON, _anim_t)
	if is_hovered():
		frame = frame.lerp(Color(0, 0.851, 1, 0.75), 0.4)
	draw_rect(Rect2(0, 0, sz.x, sz.y), frame, false, 1.0)

	## 3. Knob: schmales Rechteck, rastet links/rechts (pixel-aligned).
	var knob_w: float = floor(sz.x * 0.42)
	var knob_h: float = floor(sz.y - PAD * 2.0)
	var knob_x: float = floor(lerp(PAD, sz.x - PAD - knob_w, _anim_t))
	var knob_col: Color = COL_KNOB_OFF.lerp(COL_KNOB_ON, _anim_t)
	draw_rect(Rect2(knob_x, PAD, knob_w, knob_h), knob_col, true)

	## 4. ON-Halo: sehr dezentes grünes Rechteck hinter dem Knob (keine Ringe).
	if _anim_t > 0.1:
		draw_rect(
			Rect2(knob_x - 2.0, 1.0, knob_w + 4.0, sz.y - 2.0),
			Color(COL_KNOB_GLOW_ON.r, COL_KNOB_GLOW_ON.g, COL_KNOB_GLOW_ON.b, COL_KNOB_GLOW_ON.a * _anim_t),
			true
		)

	## 5. Focus-Rand (außen, 1 px magenta, kein Draw-Center).
	if has_focus():
		draw_rect(Rect2(-1, -1, sz.x + 2, sz.y + 2), COL_FOCUS, false, 1.0)
