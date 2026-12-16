## CyberDropdown — Skinning-Helfer für Godot-`OptionButton`.
## Wireframe-Look: 1px cyan Rand, fast schwarzer bg, magenta Focus, kein Glow.
##
## Verwendung:
##     var ob := OptionButton.new()
##     ob.add_item("Option A", 0)
##     CyberDropdown.apply(ob)
class_name CyberDropdown
extends RefCounted

const COL_FRAME    := Color(0.153, 0.898, 1.0,   0.42)
const COL_FRAME_H  := Color(0.153, 0.898, 1.0,   0.88)
const COL_FRAME_F  := Color(1.0,   0.722, 0.310, 0.95)  # PixelMenuStyle.COL_AMBER_BRIGHT
const COL_BG       := Color(0.024, 0.040, 0.068, 0.96)
const COL_BG_H     := Color(0.042, 0.068, 0.108, 0.98)
const COL_TEXT     := Color(0.933, 0.957, 0.980, 1.0)   # PixelMenuStyle.COL_PAPER
const COL_POP_BG   := Color(0.020, 0.032, 0.054, 0.99)
const COL_POP_FRM  := Color(0.153, 0.898, 1.0,   0.65)
const FONT_MONO    := preload("res://assets/fonts/jetbrainsmono_regular.woff2")


static func apply(ob: OptionButton) -> void:
	ob.alignment = HORIZONTAL_ALIGNMENT_LEFT
	ob.flat = false
	ob.focus_mode = Control.FOCUS_ALL
	ob.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ob.custom_minimum_size = Vector2(180, 38)

	var sb_normal := _make_style(COL_BG, COL_FRAME)
	var sb_hover := _make_style(COL_BG_H, COL_FRAME_H)
	var sb_pressed := _make_style(COL_BG_H, COL_FRAME_F)
	var sb_focus := _make_style(COL_BG_H, COL_FRAME_F)

	ob.add_theme_stylebox_override("normal", sb_normal)
	ob.add_theme_stylebox_override("hover", sb_hover)
	ob.add_theme_stylebox_override("pressed", sb_pressed)
	ob.add_theme_stylebox_override("focus", sb_focus)

	ob.add_theme_font_override("font", FONT_MONO)
	ob.add_theme_font_size_override("font_size", 16)
	ob.add_theme_color_override("font_color", COL_TEXT)
	ob.add_theme_color_override("font_hover_color", COL_FRAME_H)
	ob.add_theme_color_override("font_pressed_color", COL_FRAME_F)
	ob.add_theme_color_override("font_focus_color", COL_FRAME_F)

	ob.add_theme_icon_override("arrow", _make_arrow_icon())
	ob.add_theme_constant_override("arrow_margin", 10)

	var popup: PopupMenu = ob.get_popup()
	if popup:
		var pop_panel := _make_style(COL_POP_BG, COL_POP_FRM)
		popup.add_theme_stylebox_override("panel", pop_panel)
		var pop_hover := StyleBoxFlat.new()
		pop_hover.bg_color = Color(0.14, 0.08, 0.02, 0.94)
		pop_hover.border_color = COL_FRAME_F
		pop_hover.border_width_left = 3
		pop_hover.content_margin_left = 10
		pop_hover.content_margin_right = 10
		pop_hover.content_margin_top = 6
		pop_hover.content_margin_bottom = 6
		popup.add_theme_stylebox_override("hover", pop_hover)
		popup.add_theme_font_override("font", FONT_MONO)
		popup.add_theme_font_size_override("font_size", 16)
		popup.add_theme_color_override("font_color", COL_TEXT)
		popup.add_theme_color_override("font_hover_color", COL_FRAME_F)


static func _make_style(bg: Color, border: Color, draw_center: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.draw_center = draw_center and bg.a > 0.0
	sb.border_color = border
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


## 10×6-Dreieck-Icon, zeigt nach unten, cyan, ohne Anti-Alias für Wireframe-Look.
static var _arrow_icon: ImageTexture = null
static func _make_arrow_icon() -> ImageTexture:
	if _arrow_icon != null:
		return _arrow_icon
	var w := 10
	var h := 6
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var half_w: float = float(h - y) * float(w) / float(h * 2)
		var x0: int = int(floor(float(w) * 0.5 - half_w))
		var x1: int = int(ceil(float(w) * 0.5 + half_w))
		for x in range(x0, x1):
			if x >= 0 and x < w:
				img.set_pixel(x, y, Color(0, 0.851, 1, 1))
	_arrow_icon = ImageTexture.create_from_image(img)
	return _arrow_icon
