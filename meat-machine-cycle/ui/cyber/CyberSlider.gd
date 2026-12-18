## CyberSlider — schmaler, segmentierter Pegelbalken im Wireframe-Stil.
## Wrappt einen unsichtbaren HSlider für alle Godot-Input-Gesten
## (Click, Drag, Keyboard, Focus); Rendering ist 100% _draw().
##
## Design-Ziele (lt. Referenz):
##   * Track 8 px hoch, 1px cyan-gedimmter Rand
##   * Segment-Trennlinien alle 12 px
##   * Gefüllter Bereich Cyan → Magenta linear interpoliert, pixelweise
##   * Kein runder Knob — nur ein schmaler 3-px magenta End-Cap
##   * Hover/Focus nur subtil (Rand leicht heller)
##
## Signale:
##   value_changed(value: float)
class_name CyberSlider
extends Control

signal value_changed(value: float)

const COL_TRACK_BG     := Color(0.022, 0.036, 0.060, 0.96)
const COL_TRACK_BORDER := Color(0.153, 0.898, 1.0,   0.35)
const COL_SEG_LINE     := Color(0.020, 0.030, 0.050, 0.72)
const COL_FILL_CYAN    := Color(0.153, 0.898, 1.0,   0.88)  # PixelMenuStyle.COL_CYAN
const COL_FILL_MAGENTA := Color(1.0,   0.620, 0.140, 0.92)  # PixelMenuStyle.COL_AMBER_BRIGHT
const COL_END_CAP      := Color(1.0,   0.722, 0.310, 1.0)
const COL_END_HALO     := Color(1.0,   0.549, 0.0,   0.26)
const COL_HOVER_RIM    := Color(1.0,   0.722, 0.310, 0.78)

const TRACK_HEIGHT: float = 12.0
const SEGMENT_WIDTH: float = 14.0
const END_CAP_W: float = 4.0
const END_HALO_W: float = 8.0

var _slider: HSlider
var _hover_t: float = 0.0
var _is_hover: bool = false
var _is_focus: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(0, 24)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_NONE  ## Focus wandert an den internen HSlider.
	mouse_filter = Control.MOUSE_FILTER_PASS
	_ensure_slider()
	resized.connect(queue_redraw)
	mouse_entered.connect(func():
		_is_hover = true
		set_process(true)
		queue_redraw()
	)
	mouse_exited.connect(func():
		_is_hover = false
		set_process(true)
		queue_redraw()
	)
	set_process(false)


func setup(min_v: float, max_v: float, step_v: float, val: float) -> void:
	_ensure_slider()
	_slider.min_value = min_v
	_slider.max_value = max_v
	_slider.step = step_v
	_slider.value = val
	queue_redraw()


func set_value(v: float) -> void:
	_ensure_slider()
	_slider.set_value_no_signal(v)
	queue_redraw()


func get_value() -> float:
	_ensure_slider()
	return _slider.value


func _ensure_slider() -> void:
	if _slider != null:
		return
	_slider = HSlider.new()
	_slider.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slider.focus_mode = Control.FOCUS_ALL
	var empty := StyleBoxEmpty.new()
	_slider.add_theme_stylebox_override("slider", empty)
	_slider.add_theme_stylebox_override("grabber_area", empty)
	_slider.add_theme_stylebox_override("grabber_area_highlight", empty)
	var empty_icon := _make_empty_icon()
	_slider.add_theme_icon_override("grabber", empty_icon)
	_slider.add_theme_icon_override("grabber_highlight", empty_icon)
	_slider.add_theme_icon_override("grabber_disabled", empty_icon)
	add_child(_slider)
	_slider.value_changed.connect(func(v: float):
		value_changed.emit(v)
		queue_redraw()
	)
	_slider.focus_entered.connect(func():
		_is_focus = true
		set_process(true)
		queue_redraw()
	)
	_slider.focus_exited.connect(func():
		_is_focus = false
		set_process(true)
		queue_redraw()
	)


func _process(delta: float) -> void:
	var target: float = 1.0 if (_is_hover or _is_focus) else 0.0
	var new_t: float = lerp(_hover_t, target, clamp(delta * 12.0, 0.0, 1.0))
	if absf(new_t - _hover_t) > 0.005:
		_hover_t = new_t
		queue_redraw()
	else:
		_hover_t = target
		queue_redraw()
		set_process(false)


func _draw() -> void:
	if _slider == null:
		return
	var sz := size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return

	## Pixel-genaue Track-Position.
	var y: float = floor(sz.y * 0.5 - TRACK_HEIGHT * 0.5)
	var w: float = floor(sz.x)
	var track_rect := Rect2(0.0, y, w, TRACK_HEIGHT)

	## 1. Track-Hintergrund + 1px Rand (keine Schatten, kein Bloom).
	draw_rect(track_rect, COL_TRACK_BG, true)
	draw_rect(track_rect, COL_TRACK_BORDER, false, 1.0)

	## 2. Segment-Trennlinien (dünner cyan, 1 px, pixel-aligned).
	var seg_count: int = int(w / SEGMENT_WIDTH)
	for i in range(1, seg_count):
		var sx: float = floor(float(i) * SEGMENT_WIDTH)
		draw_line(Vector2(sx, y + 1.0), Vector2(sx, y + TRACK_HEIGHT - 1.0), COL_SEG_LINE, 1.0)

	## 3. Gefüllter Bereich: pixelweise Cyan→Magenta-Gradient. 1-px-Schritte,
	##    dünne Linien innerhalb der Track-Höhe (1 px Rand bleibt frei).
	var v_min: float = _slider.min_value
	var v_max: float = _slider.max_value
	var range_v: float = max(v_max - v_min, 0.0001)
	var pct: float = clamp((_slider.value - v_min) / range_v, 0.0, 1.0)
	var filled_w: float = floor(w * pct)

	if filled_w >= 1.0:
		draw_primitive(
			PackedVector2Array([
				Vector2(0.0,      y + 1.0),
				Vector2(filled_w, y + 1.0),
				Vector2(filled_w, y + TRACK_HEIGHT - 1.0),
				Vector2(0.0,      y + TRACK_HEIGHT - 1.0),
			]),
			PackedColorArray([COL_FILL_CYAN, COL_FILL_MAGENTA, COL_FILL_MAGENTA, COL_FILL_CYAN]),
			PackedVector2Array()
		)

		## 4. End-Cap: schmales magenta Rechteck + dezenter halo darunter.
		var cap_x: float = floor(filled_w - END_CAP_W)
		cap_x = clamp(cap_x, 0.0, w - END_CAP_W)
		## Halo (breiteres, transparentes Rect für minimalen Glow).
		draw_rect(
			Rect2(cap_x - 2.0, y - 1.0, END_HALO_W, TRACK_HEIGHT + 2.0),
			COL_END_HALO,
			true
		)
		## Solid-Cap.
		draw_rect(
			Rect2(cap_x, y - 1.0, END_CAP_W, TRACK_HEIGHT + 2.0),
			COL_END_CAP,
			true
		)

	## 5. Hover/Focus: dünner cyan Rand außen heller.
	if _hover_t > 0.01:
		var rim := Color(COL_HOVER_RIM.r, COL_HOVER_RIM.g, COL_HOVER_RIM.b, COL_HOVER_RIM.a * _hover_t)
		draw_rect(track_rect.grow(1.0), rim, false, 1.0)


static var _empty_icon: ImageTexture = null
static func _make_empty_icon() -> ImageTexture:
	if _empty_icon != null:
		return _empty_icon
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color(0, 0, 0, 0))
	_empty_icon = ImageTexture.create_from_image(img)
	return _empty_icon
