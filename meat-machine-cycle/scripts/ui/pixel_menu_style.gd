## PixelMenuStyle — Gemeinsames Pixelart-Terminal-Styling fuer Haupt- & Pause-Menue (MMC2D v0.4).
## Stellt 9-Slice-StyleBoxTexture-Fabriken, Pixel-Fonts, Button-Varianten und
## Fokus-Indikatoren bereit (TEXTUR_FILTER_NEAREST, SWARM-UX-05-konform).
class_name PixelMenuStyle
extends RefCounted

const FONT_PIXEL_BOLD := preload("res://assets/fonts/silkscreen_bold.ttf")
const FONT_PIXEL      := preload("res://assets/fonts/silkscreen_regular.ttf")
const FONT_MONO       := preload("res://assets/fonts/jetbrainsmono_regular.woff2")

const TEX_PANEL_TERMINAL := preload("res://assets/ui/pixel_menu/panel_terminal.png")
const TEX_PANEL_INSET    := preload("res://assets/ui/pixel_menu/panel_inset.png")
const TEX_BADGE_AMBER    := preload("res://assets/ui/pixel_menu/panel_badge_amber.png")
const TEX_BADGE_CYAN     := preload("res://assets/ui/pixel_menu/panel_badge_cyan.png")
const TEX_HAZARD_STRIP   := preload("res://assets/ui/pixel_menu/header_hazard_strip.png")

const TEX_BTN_AMBER_N    := preload("res://assets/ui/pixel_menu/btn_amber_normal.png")
const TEX_BTN_AMBER_H    := preload("res://assets/ui/pixel_menu/btn_amber_hover.png")
const TEX_BTN_CYAN_N     := preload("res://assets/ui/pixel_menu/btn_cyan_normal.png")
const TEX_BTN_CYAN_H     := preload("res://assets/ui/pixel_menu/btn_cyan_hover.png")
const TEX_BTN_GREEN_N    := preload("res://assets/ui/pixel_menu/btn_green_normal.png")
const TEX_BTN_GREEN_H    := preload("res://assets/ui/pixel_menu/btn_green_hover.png")
const TEX_BTN_DANGER_N   := preload("res://assets/ui/pixel_menu/btn_danger_normal.png")
const TEX_BTN_DANGER_H   := preload("res://assets/ui/pixel_menu/btn_danger_hover.png")
const TEX_BTN_DISABLED   := preload("res://assets/ui/pixel_menu/btn_disabled.png")

# Kanonische Palette (MMC2D v0.4 Pixelart-Cyberpunk, SWARM-UX-05 konform)
const COL_VOID          := Color("#070a10")
const COL_PAPER         := Color("#EEF4FA")
const COL_STEEL         := Color("#B8C9D9")
const COL_STEEL_DIM     := Color("#8DA2B6")
const COL_AMBER         := Color("#FF8C00")
const COL_AMBER_BRIGHT  := Color("#FFB84F")
const COL_CYAN          := Color("#27E5FF")
const COL_CYAN_BRIGHT   := Color("#B4F7FF")
const COL_GREEN         := Color("#3BE07C")
const COL_GREEN_BRIGHT  := Color("#A7F3D0")
const COL_DANGER        := Color(1.0, 0.168, 0.352)  # Spiegelung von UITheme.DANGER
const COL_DANGER_SOFT   := Color(1.0, 0.56, 0.66)


static func make_terminal_panel(
	pad_x: float = 24.0,
	pad_y: float = 22.0,
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = TEX_PANEL_TERMINAL
	sb.texture_margin_left = 30.0
	sb.texture_margin_right = 30.0
	sb.texture_margin_top = 30.0
	sb.texture_margin_bottom = 30.0
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_inset_panel(
	pad_x: float = 18.0,
	pad_y: float = 14.0,
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = TEX_PANEL_INSET
	sb.texture_margin_left = 21.0
	sb.texture_margin_right = 21.0
	sb.texture_margin_top = 21.0
	sb.texture_margin_bottom = 21.0
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_badge_panel(
	amber: bool = true,
	pad_left: float = 24.0,
	pad_right: float = 16.0,
	pad_y: float = 8.0,
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = TEX_BADGE_AMBER if amber else TEX_BADGE_CYAN
	sb.texture_margin_left = 21.0
	sb.texture_margin_right = 15.0
	sb.texture_margin_top = 15.0
	sb.texture_margin_bottom = 15.0
	sb.content_margin_left = pad_left
	sb.content_margin_right = pad_right
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_button_style(
	tex: Texture2D,
	pad_left: float = 44.0,
	pad_right: float = 22.0,
	pad_y: float = 10.0,
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 42.0
	sb.texture_margin_right = 42.0
	sb.texture_margin_top = 15.0
	sb.texture_margin_bottom = 15.0
	sb.content_margin_left = pad_left
	sb.content_margin_right = pad_right
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func apply_pixel_button(
	btn: Button,
	variant: StringName = &"cyan",
	font_size: int = 20,
	min_height: float = 64.0,
) -> void:
	if btn == null:
		return
	var tex_n: Texture2D = TEX_BTN_CYAN_N
	var tex_h: Texture2D = TEX_BTN_CYAN_H
	var col_n: Color = COL_PAPER
	var col_h: Color = COL_CYAN_BRIGHT
	var arrow_col: Color = COL_CYAN

	match variant:
		&"amber":
			tex_n = TEX_BTN_AMBER_N
			tex_h = TEX_BTN_AMBER_H
			col_n = COL_AMBER_BRIGHT
			col_h = Color.WHITE
			arrow_col = COL_AMBER_BRIGHT
		&"green":
			tex_n = TEX_BTN_GREEN_N
			tex_h = TEX_BTN_GREEN_H
			col_n = COL_GREEN
			col_h = COL_GREEN_BRIGHT
			arrow_col = COL_GREEN_BRIGHT
		&"danger":
			tex_n = TEX_BTN_DANGER_N
			tex_h = TEX_BTN_DANGER_H
			col_n = COL_DANGER_SOFT
			col_h = Color.WHITE
			arrow_col = COL_DANGER
		_:
			pass

	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.clip_text = false
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, min_height)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	btn.add_theme_font_override("font", FONT_PIXEL_BOLD)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", col_n)
	btn.add_theme_color_override("font_hover_color", col_h)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", col_h)
	btn.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.48, 0.56, 0.7))

	var sb_n := make_button_style(tex_n, 48.0, 22.0, 10.0)
	var sb_h := make_button_style(tex_h, 52.0, 22.0, 10.0)
	var sb_d := make_button_style(TEX_BTN_DISABLED, 48.0, 22.0, 10.0)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_stylebox_override("disabled", sb_d)

	_attach_focus_arrow(btn, arrow_col, font_size)


static func _attach_focus_arrow(btn: Button, arrow_col: Color, font_size: int) -> void:
	var existing := btn.get_node_or_null("PixelFocusArrow") as Label
	var arrow: Label = existing
	if arrow == null:
		arrow = Label.new()
		arrow.name = "PixelFocusArrow"
		arrow.text = ">"
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		arrow.offset_left = 29.0
		arrow.offset_right = 47.0
		arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_child(arrow)
	arrow.add_theme_font_override("font", FONT_PIXEL_BOLD)
	arrow.add_theme_font_size_override("font_size", maxi(14, font_size - 2))
	arrow.add_theme_color_override("font_color", arrow_col)

	var update_arrow := func() -> void:
		if not is_instance_valid(btn) or not is_instance_valid(arrow):
			return
		arrow.visible = (btn.has_focus() or btn.is_hovered()) and not btn.disabled

	if not btn.has_meta("_pixel_arrow_wired"):
		btn.set_meta("_pixel_arrow_wired", true)
		btn.focus_entered.connect(update_arrow)
		btn.focus_exited.connect(update_arrow)
		btn.mouse_entered.connect(update_arrow)
		btn.mouse_exited.connect(update_arrow)
	update_arrow.call()


static func make_hazard_bar(height: float = 12.0) -> TextureRect:
	var bar := TextureRect.new()
	bar.name = "HazardStrip"
	bar.texture = TEX_HAZARD_STRIP
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bar.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	bar.stretch_mode = TextureRect.STRETCH_TILE
	bar.custom_minimum_size = Vector2(0.0, height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


static func make_pixel_divider(col: Color = Color(0.153, 0.898, 1.0, 0.28)) -> ColorRect:
	var div := ColorRect.new()
	div.color = col
	div.custom_minimum_size = Vector2(0.0, 2.0)
	div.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return div


static func apply_pixel_dialog_theme(dlg: ConfirmationDialog) -> void:
	if dlg == null:
		return
	var th := Theme.new()
	th.set_stylebox("panel", "Window", make_terminal_panel(28.0, 24.0))
	th.set_font("title_font", "Window", FONT_PIXEL_BOLD)
	th.set_font_size("title_font_size", "Window", 16)
	th.set_color("title_color", "Window", COL_AMBER_BRIGHT)
	th.set_font("font", "Label", FONT_MONO)
	th.set_font_size("font_size", "Label", 16)
	th.set_color("font_color", "Label", COL_PAPER)
	dlg.theme = th
	dlg.min_size = Vector2i(480, 175)

	var ok_btn := dlg.get_ok_button()
	if ok_btn:
		ok_btn.custom_minimum_size.x = 185.0
		apply_pixel_button(ok_btn, &"danger", 16, 48.0)
	var cancel_btn := dlg.get_cancel_button()
	if cancel_btn:
		cancel_btn.custom_minimum_size.x = 185.0
		apply_pixel_button(cancel_btn, &"cyan", 16, 48.0)


static func make_input_box(focused: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.024, 0.040, 0.068, 0.96)
	sb.border_color = COL_AMBER_BRIGHT if focused else Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.42)
	sb.set_border_width_all(2 if focused else 1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


static func style_pixel_line_edit(le: LineEdit, font_size: int = 18) -> void:
	if le == null:
		return
	le.add_theme_font_override("font", FONT_MONO)
	le.add_theme_font_size_override("font_size", font_size)
	le.add_theme_color_override("font_color", COL_PAPER)
	le.add_theme_color_override("font_placeholder_color", COL_STEEL_DIM)
	le.add_theme_color_override("caret_color", COL_AMBER_BRIGHT)
	le.add_theme_color_override("selection_color", Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.28))
	le.add_theme_stylebox_override("normal", make_input_box(false))
	le.add_theme_stylebox_override("focus", make_input_box(true))
	le.add_theme_stylebox_override("read_only", make_input_box(false))


static func style_pixel_text_edit(te: TextEdit, font_size: int = 16) -> void:
	if te == null:
		return
	te.add_theme_font_override("font", FONT_MONO)
	te.add_theme_font_size_override("font_size", font_size)
	te.add_theme_color_override("font_color", COL_PAPER)
	te.add_theme_color_override("font_placeholder_color", COL_STEEL_DIM)
	te.add_theme_color_override("caret_color", COL_AMBER_BRIGHT)
	te.add_theme_color_override("selection_color", Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.28))
	te.add_theme_stylebox_override("normal", make_input_box(false))
	te.add_theme_stylebox_override("focus", make_input_box(true))
	te.add_theme_stylebox_override("read_only", make_input_box(false))

