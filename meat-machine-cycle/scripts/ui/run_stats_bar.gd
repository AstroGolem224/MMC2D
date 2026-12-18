class_name RunStatsBar
extends PanelContainer
## PUSS-Shop: untere Stats-Leiste — SCRAP · MEATCOINS · KILLS · ZEIT.
## Scrap/Meatcoins live über EventBus; Kills/Zeit als Snapshot beim refresh().

const JETBRAINS := preload("res://assets/fonts/jetbrainsmono_regular.woff2")

const VOID := Color("#050508")
const CHARCOAL := Color("#111118")
const AMBER := Color("#FF8C00")
const PAPER := Color("#E8E8D8")
const C_SCRAP := Color("#b44fff")
const C_KILLS := Color(1.0, 0.168, 0.352)  # = UITheme.DANGER (SWARM-UX-05: ein kanonisches Danger-Rot)
const C_TIME := Color("#4a7aff")

var _values: Dictionary = {}   # key -> Wert-Label
var _titles: Dictionary = {}   # key -> Titel-Label
var _chips: Dictionary = {}    # key -> Chip-PanelContainer
var _flash_tween: Tween = null


static func format_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	@warning_ignore("integer_division")
	return "%02d:%02d" % [total / 60, total % 60]


func _ready() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(VOID.r, VOID.g, VOID.b, 0.92)
	s.border_color = AMBER
	s.border_width_top = 2
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	add_theme_stylebox_override("panel", s)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	add_child(row)

	_add_chip(row, "scrap", "SCRAP", C_SCRAP)
	_add_chip(row, "coins", "MEATCOINS", AMBER)
	_add_chip(row, "kills", Loc.t("HUD_KILLS") if Loc else "KILLS", C_KILLS)
	_add_chip(row, "time", Loc.t("HUD_TIME") if Loc else "ZEIT", C_TIME)

	if EventBus:
		if not EventBus.scrap_gained.is_connected(_on_scrap_changed):
			EventBus.scrap_gained.connect(_on_scrap_changed)
		if not EventBus.meat_coins_earned.is_connected(_on_coins_changed):
			EventBus.meat_coins_earned.connect(_on_coins_changed)
	if Loc and Loc.has_signal(&"language_changed") and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	refresh()


## STAB-101: EventBus (Autoload) überlebt diese szenengebundene Leiste.
func _exit_tree() -> void:
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
		_flash_tween = null
	if Loc and Loc.has_signal(&"language_changed") and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	if EventBus:
		if EventBus.scrap_gained.is_connected(_on_scrap_changed):
			EventBus.scrap_gained.disconnect(_on_scrap_changed)
		if EventBus.meat_coins_earned.is_connected(_on_coins_changed):
			EventBus.meat_coins_earned.disconnect(_on_coins_changed)


func _on_language_changed(_lang: String = "") -> void:
	var kills_lbl: Label = _titles.get("kills")
	if is_instance_valid(kills_lbl):
		kills_lbl.text = Loc.t("HUD_KILLS") if Loc else "KILLS"
	var time_lbl: Label = _titles.get("time")
	if is_instance_valid(time_lbl):
		time_lbl.text = Loc.t("HUD_TIME") if Loc else "ZEIT"


func refresh() -> void:
	_set_value("scrap", str(RunManager.scrap) if RunManager else "0")
	_set_value("coins", str(MetaProgression.meat_coins) if MetaProgression else "0")
	_set_value("kills", str(RunManager.kills_this_run) if RunManager else "0")
	var time_s: float = RunManager.get_run_stats().get("time_seconds", 0.0) if RunManager else 0.0
	_set_value("time", format_time(time_s))


## Kurzes rotes Aufblitzen des Scrap-Chips (Kauf ohne Guthaben).
func flash_scrap_insufficient() -> void:
	var chip: Control = _chips.get("scrap")
	if not is_instance_valid(chip):
		return
	if _flash_tween and is_instance_valid(_flash_tween):
		_flash_tween.kill()
		_flash_tween = null
	if SettingsManager and SettingsManager.get_reduced_motion():
		chip.modulate = Color.WHITE
		return
	chip.modulate = Color(1.0, 0.3, 0.3, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(chip, "modulate", Color.WHITE, 0.35)


func _add_chip(row: HBoxContainer, key: String, title: String, col: Color) -> void:
	var chip := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = CHARCOAL
	s.set_corner_radius_all(3)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", s)
	row.add_child(chip)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	chip.add_child(hbox)

	var name_lbl := Label.new()
	name_lbl.text = title
	name_lbl.add_theme_font_override("font", JETBRAINS)
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", col)
	hbox.add_child(name_lbl)

	var value_lbl := Label.new()
	value_lbl.text = "0"
	value_lbl.add_theme_font_override("font", JETBRAINS)
	value_lbl.add_theme_font_size_override("font_size", 16)
	value_lbl.add_theme_color_override("font_color", PAPER)
	hbox.add_child(value_lbl)

	_chips[key] = chip
	_titles[key] = name_lbl
	_values[key] = value_lbl


func _set_value(key: String, text: String) -> void:
	var lbl: Label = _values.get(key)
	if lbl:
		lbl.text = text


func _on_scrap_changed(_amount: int) -> void:
	_set_value("scrap", str(RunManager.scrap) if RunManager else "0")


func _on_coins_changed(_amount: int) -> void:
	_set_value("coins", str(MetaProgression.meat_coins) if MetaProgression else "0")
