## Firmenchronik — scrollt von unten nach oben.
## Musik: MusicManager.stop_all() -> Credits-Track -> title_screen.tscn wenn Song endet.
## ESC oder Klick: sofort schließen, Menümusik fortsetzen.

class_name CreditsScreen
extends CanvasLayer

const BG_PIXEL_TEX    := preload("res://assets/ui/pixel_menu/menu_bg_pixel.png")
const CRT_SHADER      := preload("res://assets/shaders/crt_overlay.gdshader")
const CREDITS_MUSIC   := preload("res://assets/music/menus/mmc_ost_aiislove_new_best.ogg")

const BG_VOID     := PixelMenuStyle.COL_VOID
const AMBER       := PixelMenuStyle.COL_AMBER
const AMBER_GLOW  := PixelMenuStyle.COL_AMBER_BRIGHT
const CYAN        := PixelMenuStyle.COL_CYAN
const ACCENT_PINK := Color(1.0, 0.25, 0.55, 1.0)
const SMOKE       := PixelMenuStyle.COL_STEEL_DIM
const PAPER       := PixelMenuStyle.COL_PAPER
const HAZARD      := PixelMenuStyle.COL_DANGER  # = UITheme.DANGER (SWARM-UX-05: ein kanonisches Danger-Rot)

const CONTENT_W    := 860.0
const SCROLL_SPEED := 45.0

const ENTRIES: Array = [
	["spacer", 30],

	# ── Memo Header ──
	["title", "MEATCORP // FIRMENCHRONIK"],
	["spacer", 28],
	["memo", "FROM:"],
	["memo_val", "THE MANAGEMENT"],
	["spacer", 8],
	["memo", "TO:"],
	["memo_val", "ALL STAFF"],
	["spacer", 8],
	["memo", "RE:"],
	["memo_val", "END OF SERVICE ACKNOWLEDGEMENTS"],
	["spacer", 8],
	["memo", "DATE:"],
	["memo_val", "[REDACTED]"],
	["spacer", 8],
	["memo", "CLASSIFICATION:"],
	["memo_val", "INTERNAL — DO NOT DISTRIBUTE"],
	["spacer", 50],
	["divider"],
	["spacer", 40],

	# ── Departments ──
	["section", "DEPARTMENT: ENGINEERING"],
	["credit",  "Senior Compliance Engineer — Forge (Agent)"],
	["credit",  "Systems Architect — Prism (Agent)"],
	["credit",  "Junior Threat Analyst — Druid"],
	["spacer", 36],

	["section", "DEPARTMENT: VISUAL PROPAGANDA"],
	["credit",  "Chief Morale Officer — Prism"],
	["credit",  "Asset Fabrication Specialist — 3080Ti"],
	["spacer", 36],

	["section", "DEPARTMENT: AUDIO SURVEILLANCE"],
	["credit",  "Sound Compliance Director — 3080Ti (Agent-Pipeline)"],
	["credit",  "Frequency Control Operator — Suno (AI-Pipeline)"],
	["spacer", 36],

	["section", "DEPARTMENT: STRATEGIC IDEATION"],
	["credit",  "Chief Disruption Officer — Druid"],
	["credit",  "Neural Consultants — GPT-5.4 / Kimi / Gemini"],
	["credit",  "Cognitive Augmentation — Perplexity / Forge / Claude"],
	["spacer", 36],

	["section", "DEPARTMENT: OVERSIGHT & COMPLIANCE"],
	["credit",  "Project Enforcement Lead — Legion (Agent)"],
	["credit",  "Quality Assurance Interrogator — Druid"],
	["spacer", 70],

	["divider"],
	["spacer", 30],

	# ── Drittanbieter-Lizenzen (Notice-Pflicht: Volltexte in LICENSES.md neben dem Spiel) ──
	["section", "DRITTANBIETER-LIZENZEN"],
	["credit",  "Godot Engine — MIT"],
	["credit",  "Orbitron, VT323, Silkscreen, Genos, Iceland — SIL OFL 1.1"],
	["credit",  "Dokdo, Barlow Condensed, JetBrains Mono, Rubik Iso — SIL OFL 1.1"],
	["credit",  "Rajdhani, Share Tech Mono — SIL OFL 1.1"],
	["credit",  "godot-webrtc-native (libdatachannel, libjuice, libsrtp,"],
	["credit",  "usrsctp, Mbed TLS, plog) — MIT / MPL-2.0 / Apache-2.0 / BSD"],
	["footnote", "* Volltexte: LICENSES.md im Spielverzeichnis neben der ausfuehrbaren Datei."],
	["spacer", 50],

	["divider"],
	["spacer", 30],

	# ── Footnotes ──
	["footnote", "* Overtime compensation pending review (indefinitely)"],
	["footnote", "* This document will self-destruct upon reading. It has not."],
	["footnote", "* Any resemblance to actual corporate dysfunction is intentional."],
	["spacer", 50],

	["divider"],
	["spacer", 40],

	["closing", "THE MANAGEMENT THANKS YOU FOR YOUR SERVICE."],
	["closing", "RETURN TO YOUR DESIGNATED AREA."],
	["spacer", 40],

	["copyright", "ClayMachineGames UG (haftungsbeschraenkt) 2026"],
	["spacer", 80],

	["divider"],
	["spacer", 60],

	["ai_love", "AI IS LOVE"],

	["spacer", 750],
]

## Vom Aufrufer gesetzt: true = ESC/Klick wechselt zum Titelbildschirm (Victory-Finale —
## darunter liegt nur der verbrauchte Victory-Screen); false = Overlay schließen (Hauptmenü).
var skip_to_title: bool = false

var _vbox:        VBoxContainer = null
var _music:       AudioStreamPlayer = null
var _vp_h:        float = 0.0
var _closing:     bool = false

## "AI IS LOVE" pin: Referenz im Vbox + fixiertes Overlay-Label
var _ai_love_ref: Label = null
var _ai_love_pin: Label = null
var _ai_pinned:   bool = false


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size if vp else Vector2(2404.0, 1315.0)
	_vp_h = vp_size.y
	_build_ui(vp_size)
	if vp and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	if MusicManager:
		MusicManager.stop_all()
	_play_music()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	var vp := get_viewport()
	if not vp:
		return
	var vp_size := vp.get_visible_rect().size
	var arc_w: float = minf(vp_size.x, vp_size.y * 16.0 / 9.0)
	var arc_h: float = arc_w * 9.0 / 16.0
	_vp_h = arc_h
	if is_instance_valid(_vbox):
		_vbox.position.x = (arc_w - CONTENT_W) * 0.5
	if is_instance_valid(_ai_love_pin):
		_ai_love_pin.position = Vector2((vp_size.x - CONTENT_W) * 0.5, vp_size.y * 0.5 - 50.0)


func _play_music() -> void:
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	_music.stream = CREDITS_MUSIC
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	_music.finished.connect(_on_music_finished)
	add_child(_music)
	_music.play()


func _process(delta: float) -> void:
	if _closing or not _vbox:
		return
	var speed := SCROLL_SPEED * 0.4 if (SettingsManager and SettingsManager.get_reduced_motion()) else SCROLL_SPEED
	_vbox.position.y -= speed * delta
	_check_ai_love_pin()


func _check_ai_love_pin() -> void:
	if _ai_pinned or not _ai_love_ref or not is_instance_valid(_ai_love_ref):
		return
	var ref_center_y := _vbox.position.y + _ai_love_ref.position.y + _ai_love_ref.size.y * 0.5
	if ref_center_y <= _vp_h * 0.5:
		_ai_love_ref.visible = false
		_ai_love_pin.visible = true
		_ai_pinned = true


func _unhandled_input(event: InputEvent) -> void:
	if _closing or (OptionsMenu and OptionsMenu.visible):
		return
	if event.is_action_pressed("ui_cancel"):
		_close(skip_to_title)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_close(skip_to_title)
		get_viewport().set_input_as_handled()


func _on_music_finished() -> void:
	_close(skip_to_title)


# ── Build ──────────────────────────────────────────────────────────────────────

func _build_ui(vp: Vector2) -> void:
	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.color = BG_VOID
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	## STOP konsumiert Mausklicks als GUI-Input — _unhandled_input sieht sie nie.
	## Klick-Skip daher direkt am bg abgreifen (STOP bleibt, damit nichts durchklickt).
	bg.gui_input.connect(func(ev: InputEvent) -> void:
		if OptionsMenu and OptionsMenu.visible:
			return
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and not _closing:
			_close(skip_to_title)
	)
	add_child(bg)

	# Dezenter Pixelart-Terminal-Backdrop fuer stilistische Einheitlichkeit
	var bg_art := TextureRect.new()
	bg_art.name = "PixelBackdrop"
	bg_art.texture = BG_PIXEL_TEX
	bg_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_art.modulate = Color(1.0, 1.0, 1.0, 0.22)
	bg_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_art)

	var veil := ColorRect.new()
	veil.name = "DimVeil"
	veil.color = Color(0.024, 0.036, 0.056, 0.78)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	var arc := AspectRatioContainer.new()
	arc.ratio = 16.0 / 9.0
	arc.stretch_mode = AspectRatioContainer.STRETCH_FIT
	arc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arc)

	var clip := Control.new()
	clip.clip_contents = true
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arc.add_child(clip)

	var arc_w: float = minf(vp.x, vp.y * 16.0 / 9.0)
	var arc_h: float = arc_w * 9.0 / 16.0
	_vp_h = arc_h
	_vbox = VBoxContainer.new()
	_vbox.set_custom_minimum_size(Vector2(CONTENT_W, 0))
	_vbox.set_size(Vector2(CONTENT_W, 0))
	_vbox.add_theme_constant_override("separation", 0)
	_vbox.position = Vector2((arc_w - CONTENT_W) * 0.5, arc_h)
	_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_vbox)

	for entry: Array in ENTRIES:
		_add_entry(entry)

	## Fixiertes "AI IS LOVE"-Overlay — initial unsichtbar, erscheint wenn gescrollt
	_ai_love_pin = _make_ai_love_label()
	_ai_love_pin.visible = false
	_ai_love_pin.position = Vector2((vp.x - CONTENT_W) * 0.5, vp.y * 0.5 - 50.0)
	_ai_love_pin.set_custom_minimum_size(Vector2(CONTENT_W, 100.0))
	_ai_love_pin.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ai_love_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ai_love_pin)

	# Pixelart-Terminal-Rahmenbalken oben & unten (klare Kante ueber dem Scroll-Clip)
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.020, 0.030, 0.048, 0.92)
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 20.0
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	var top_hazard := PixelMenuStyle.make_hazard_bar(10.0)
	top_hazard.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_hazard.offset_top = 10.0
	top_hazard.offset_bottom = 20.0
	add_child(top_hazard)

	var bot_bar := ColorRect.new()
	bot_bar.color = Color(0.020, 0.030, 0.048, 0.92)
	bot_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_bar.offset_top = -56.0
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bot_bar)

	var bot_hazard := PixelMenuStyle.make_hazard_bar(8.0)
	bot_hazard.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_hazard.offset_top = -56.0
	bot_hazard.offset_bottom = -48.0
	add_child(bot_hazard)

	var crt_mat := ShaderMaterial.new()
	crt_mat.shader = CRT_SHADER
	crt_mat.set_shader_parameter("scanline_opacity", 0.18)
	crt_mat.set_shader_parameter("grain_opacity", 0.03)
	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	crt_mat.set_shader_parameter("time_scale", 0.0 if reduced_motion else 1.0)
	var crt := ColorRect.new()
	crt.visible = false  # globaler MMCFxOverlay übernimmt CRT
	crt.material = crt_mat
	crt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crt.color = Color(1, 1, 1, 1)
	add_child(crt)

	var hint := _lbl(Loc.t("CREDITS_SKIP"), 15, SMOKE, PixelMenuStyle.FONT_MONO)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.anchor_top    = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top    = -42
	hint.offset_bottom = -8
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)


func _add_entry(entry: Array) -> void:
	match entry[0]:
		"title":
			var lbl := _lbl(entry[1], 32, AMBER_GLOW, PixelMenuStyle.FONT_PIXEL_BOLD)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_constant_override("outline_size", 4)
			lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.95))
			_vbox.add_child(lbl)

		"memo":
			var lbl := _lbl(entry[1], 14, CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_vbox.add_child(lbl)

		"memo_val":
			var lbl := _lbl(entry[1], 20, PAPER, PixelMenuStyle.FONT_MONO)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_vbox.add_child(lbl)

		"section":
			_vbox.add_child(_sep())
			_vbox.add_child(_sp(14))
			var lbl := _lbl(entry[1], 20, AMBER_GLOW, PixelMenuStyle.FONT_PIXEL_BOLD)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_vbox.add_child(lbl)
			_vbox.add_child(_sp(10))

		"credit":
			var lbl := _lbl(entry[1], 18, PAPER, PixelMenuStyle.FONT_MONO)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_vbox.add_child(lbl)
			_vbox.add_child(_sp(4))

		"footnote":
			var lbl := _lbl(entry[1], 14, SMOKE, PixelMenuStyle.FONT_MONO)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_vbox.add_child(lbl)
			_vbox.add_child(_sp(4))

		"closing":
			var lbl := _lbl(entry[1], 20, AMBER_GLOW, PixelMenuStyle.FONT_PIXEL_BOLD)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_vbox.add_child(lbl)

		"divider":
			_vbox.add_child(_sep())

		"copyright":
			var lbl := _lbl(entry[1], 14, SMOKE, PixelMenuStyle.FONT_MONO)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_vbox.add_child(lbl)

		"ai_love":
			var lbl := _make_ai_love_label()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ai_love_ref = lbl
			_vbox.add_child(lbl)

		"spacer":
			_vbox.add_child(_sp(entry[1] as int))


func _make_ai_love_label() -> Label:
	var lbl := Label.new()
	lbl.text = "AI IS LOVE"
	lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	lbl.add_theme_font_size_override("font_size", 56)
	lbl.add_theme_color_override("font_color", ACCENT_PINK)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.95))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return lbl


## go_to_title=true: Song-Ende → title_screen.tscn (keine Menümusik, title_screen startet sie selbst)
## go_to_title=false: ESC/Klick → queue_free + Menümusik sofort fortsetzen
func _close(go_to_title: bool) -> void:
	if _closing:
		return
	_closing = true
	if _music and is_instance_valid(_music):
		_music.stop()
	if not go_to_title and MusicManager:
		MusicManager.play_menu()
	if go_to_title and RunManager:
		RunManager.force_reset_run()
	if SettingsManager and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion():
		if go_to_title:
			if is_inside_tree():
				get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")
		else:
			queue_free()
		return
	# CanvasLayer hat kein modulate — schwarze Overlay-Rect einblenden als Fade-Out
	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.02, 0.03, 0.0)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 10
	add_child(overlay)
	var tw := create_tween()
	tw.tween_property(overlay, "color:a", 1.0, 0.28)
	if go_to_title:
		tw.tween_callback(func() -> void:
			if is_instance_valid(self) and is_inside_tree():
				get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")
		)
	else:
		tw.tween_callback(queue_free)


# ── Helpers ────────────────────────────────────────────────────────────────────

func _lbl(text: String, font_size: int, color: Color, font: FontFile) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _sp(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _sep() -> ColorRect:
	return PixelMenuStyle.make_pixel_divider(Color(AMBER.r, AMBER.g, AMBER.b, 0.42))
