## MMC Cyberpunk HUD — Controller Script (Godot 4)
##
## Attach to MMCHud.tscn root (CanvasLayer). Replaces the old code-built HUD.
## Verkabelt sich über EventBus selbst (Player-HP/XP/Level, Boss-Spawn/HP/Death,
## Enemy-Kills, Upgrade-Pickups). Arenen rufen Legacy-API (set_timer, set_endless_wave,
## set_boss_countdown, hide_boss_countdown) direkt auf.
extends CanvasLayer
class_name MMCHud

# ── Palette ────────────────────────────────────────────────────────
# SWARM-UX-05: Werte spiegeln die semantischen UITheme-Konstanten
# (PRIMARY/INFO/DANGER/WARN/OK/TEXT/TEXT_DIM) — bei Aenderung dort nachziehen.
const C_PRIMARY   := Color(1.0, 0.168, 0.839)   # = UITheme.PRIMARY (magenta)
const C_SECONDARY := Color(0.152, 0.898, 1.0)   # = UITheme.INFO (cyan)
const C_DANGER    := Color(1.0, 0.168, 0.352)   # = UITheme.DANGER
const C_WARN      := Color(1.0, 0.812, 0.227)   # = UITheme.WARN
const C_OK        := Color(0.239, 1.0, 0.69)    # = UITheme.OK
const C_INK       := Color(0.916, 0.965, 1.0)   # = UITheme.TEXT
const C_INK_DIM   := Color(0.43, 0.48, 0.6)     # = UITheme.TEXT_DIM
const C_BG        := Color(0.02, 0.023, 0.047, 0.78)
const C_LVL_GREEN := Color(0.0, 1.0, 0.45)      # cyberpunk green — Level Diamond

const RANKS := ["I", "II", "III", "MAX"]

# ── Node refs ──────────────────────────────────────────────────────
@onready var boss_panel: PanelContainer = %BossPanel
@onready var boss_name: Label          = %BossName
@onready var boss_bar: ProgressBar     = %BossBar
@onready var boss_hp_read: Label       = %BossHpRead
@onready var phases: HBoxContainer     = %Phases
@onready var elapsed_chip: PanelContainer = %Elapsed
@onready var kills_chip: PanelContainer   = %Kills
@onready var scrap_chip: PanelContainer   = %Scrap
@onready var scrap_value: Label           = get_node_or_null("%Scrap/VB/V") as Label
@onready var combo_chip: PanelContainer   = %Combo
@onready var nextboss_chip: PanelContainer = %NextBoss
@onready var hp_bar: ProgressBar       = %HpBar
@onready var hp_read: Label            = %HpRead
## Bug #19 (2026-05-28): Temp-Armor-Anzeige (z.B. Cyber-Organik regenerating armor).
## Wird ab Wert > 0 sichtbar, sonst hidden. Referenz wird optional aufgelöst, damit
## ältere Saves/Scenes ohne den Node nicht crashen.
@onready var temp_armor_label_row: Control = get_node_or_null("Root/LeftCluster/Bars/TempArmorLabel")
@onready var temp_armor_bar: ProgressBar = get_node_or_null("%TempArmorBar")
@onready var temp_armor_read: Label      = get_node_or_null("%TempArmorRead")
@onready var xp_bar: ProgressBar       = %XpBar
@onready var xp_read: Label            = %XpRead
@onready var level_diamond: Control    = %LevelDiamond
@onready var level_num: Label          = %LevelNum
@onready var powerups_list: VBoxContainer = %List
@onready var powerups_count: Label     = %Count
@onready var powerups_panel: PanelContainer = get_node("Root/RightCluster/PowerupsPanel")
@onready var portrait_rect: TextureRect = %Portrait
@onready var portrait_name: Label      = get_node("Root/LeftCluster/PortraitWrap/VB/Name") as Label
@onready var fx_overlay: ColorRect     = %FxOverlay
@onready var root: Control             = $Root

## SWARM-UX-13: Font-Rollenmodell (siehe UITheme) — Display=Orbitron,
## Daten/Mono=JetBrains, Pixel-Akzent=Iceland. Die hud/fonts-Exoten
## (ShareTechMono, Rajdhani) sind durch die Rollen-Fonts ersetzt.
const _ORBITRON := preload("res://assets/fonts/orbitron_bold.woff2")
const _MONO     := preload("res://assets/fonts/jetbrainsmono_regular.woff2")
const _RAJDHANI := preload("res://assets/fonts/jetbrainsmono_regular.woff2")  # Ex-Rajdhani → Mono-Rolle
const _ICELAND  := preload("res://assets/fonts/iceland_regular.ttf")

const _NEON_GLOW_SHADER := preload("res://shaders/MMC_neon_glow.gdshader")
const _CRT_OVERLAY_SHADER := preload("res://shaders/MMC_CRT_overlay.gdshader")
const _MMC_ENVIRONMENT := preload("res://hud/mmc_environment.tres")

# HDR-Multiplikatoren — User-Request: größerer/weicherer Halo, aber WENIGER stark.
# Bloom-Intensity wandert ins WorldEnvironment (breitere Mip-Verteilung) — die
# Per-Label-Multiplier dürfen daher kleiner sein, ohne dass der Glow verschwindet.
const GLOW_TEXT: float  = 1.30
const GLOW_DIGIT: float = 1.15
const GLOW_LABEL: float = 1.05
const GLOW_BAR: float   = 1.20
const GLOW_FRAME: float = 1.10


static func neon(c: Color, mult: float = 2.4) -> Color:
	return Color(c.r * mult, c.g * mult, c.b * mult, c.a)

# ── Internal state ─────────────────────────────────────────────────
var _hp: float = 100.0
var _max_hp: float = 100.0
var _xp: int = 0
var _xp_needed: int = 100
var _level: int = 1
var _kills: int = 0
var _combo: int = 0
var _elapsed_ms: int = 0
var _next_boss_ms: int = -1  ## -1 = kein Boss-Countdown aktiv, Chip versteckt
## R2-PERF-02: Sekunden-Gates + gecachte V-Label-Refs für die Timer-Chips.
## arena._process ruft set_elapsed_ms/set_next_boss_ms pro Frame, die Anzeige hat
## aber nur mm:ss-Auflösung → 59/60 Updates sind identisch (String/Format-Allocs +
## NodePath-Traversal verschwendet). Wir setzen den Label-Text nur bei Sekundenwechsel.
var _last_elapsed_sec: int = -1
var _last_boss_sec: int = -1
var _last_boss_warn: int = -1  ## -1 = uninit, 0 = ETA, 1 = !! INCOMING
var _elapsed_v_label: Label = null
var _nextboss_v_label: Label = null
var _nextboss_s_label: Label = null
var _kills_v_label: Label = null
var _combo_v_label: Label = null
var _hp_low_state: int = -1  ## -1 = uninit, 0 = ok, 1 = danger
var _endless_wave: int = 0
var _boss_hp: float = 0.0
var _boss_max_hp: float = 1.0
## BUG-34: Wird true sobald das Panel offen ist UND mind. ein Boss in der "boss"-Gruppe
## lebt. Erst danach darf der Validity-Sweep das Panel aufräumen — verhindert ein
## Fehl-Verstecken im Spawn-Frame, bevor der Boss-Node in der Gruppe ist.
var _boss_seen_alive: bool = false
var _boss_phase: int = 0
var _boss_total_phases: int = 0
## R3: Mehr-Boss-HP-Leisten. boss_hp_changed trägt keine Boss-Identität → bei 2+ Bossen
## (z.B. CEO-Mech-Duo) flackerte die Einzelleiste zwischen beiden HP-Werten und der 2. fehlte.
## Lösung: ab 2 Bossen in der "boss"-Gruppe poll-basiert eine Leiste pro Boss rendern.
var _boss_names: Dictionary = {}        ## instance_id -> Anzeigename (aus boss_spawned)
var _extra_boss_rows: Array = []        ## dynamische Zusatzzeilen für Boss 2..N
## R4-CPU-01: Wert-Signatur-Cache fuer den Multi-Boss-Pfad — sort_custom + String-
## Formatierung nur bei geaenderter Signatur (Count ODER HP-Summe). Bewusst KEINE
## Signal-Subscriptions: Boss-Lifecycle bei Split/Mitose macht Connect/Disconnect riskant.
var _multi_boss_hp_sig: float = -1.0
var _multi_boss_count_sig: int = -1
var _powerups: Array[Dictionary] = []
var _glitch_t: float = 0.0
var _glitch_enabled: bool = true
var _external_connections: Array[Dictionary] = []

var _combo_reset_timer: Timer = null
var _shake_tween: Tween = null
var _root_base_pos: Vector2 = Vector2.ZERO
var _hp_bar_tween: Tween = null
var _level_flash_tween: Tween = null
var _diamond_tween: Tween = null
var _hover_name_label: Label
var _inspect_label: Label
var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _toast_tween: Tween = null
var _overclock_panel: PanelContainer = null
var _overclock_label: Label = null
var _streak_panel: PanelContainer = null
var _streak_label: Label = null
var _streak_poll_accum: float = 0.0
var _last_streak_sig: Vector3i = Vector3i(-1, -1, -1)
var _streak_expiring: bool = false
var _streak_pulse_t: float = 0.0
var _hp_bar_fill: StyleBoxFlat = null
var _hp_fill_ok_color: Color = Color(0.203, 0.85, 0.586, 1.0)
var _hp_fill_ok_shadow: Color = Color(0.239, 1.0, 0.69, 0.18)
var _low_hp_pulse_t: float = 0.0
var _boss_phase_thresholds: Array[float] = []
var _boss_ticks_overlay: Control = null
var _combo_tween: Tween = null
var _last_combo_milestone: int = 0
var _weapons_strip: HBoxContainer = null
var _weapon_slot_panels: Array[PanelContainer] = []
var _weapon_slot_icons: Array[TextureRect] = []
var _weapon_slot_labels: Array[Label] = []
var _weapon_by_id: Dictionary = {}
var _weapons_seeded: bool = false
var _dash_panel: PanelContainer = null
var _dash_fill_rect: ColorRect = null
var _dash_label: Label = null
var _last_dash_state: int = -1
var _last_dash_pct: int = -1
var _last_dash_tenths: int = -1
var _low_hp_vignette: Control = null
const _COMBO_MILESTONES: Array[int] = [25, 50, 100, 200, 500]


func _ready() -> void:
	## M5-Politur: auffindbar für den Upgrade-Controller (Koop-Powerup-Push).
	add_to_group("mmc_hud")
	## Level-Diamond Custom-Draw
	level_diamond.draw.connect(_draw_level_diamond)
	_style_level_badge()
	_apply_selected_character_portrait()
	_rebuild_phases()
	_hide_boss_panel()
	set_next_boss_ms(-1)
	_style_stats_chips()
	_style_powerups_panel()
	_apply_neon_to_labels()
	_apply_neon_glow_to_headers()
	_apply_glitch_to_boss_name()
	_style_boss_bar()
	_spawn_corner_brackets_on_panels()
	_setup_combo_timer()
	_spawn_direction_indicators()
	## WorldEnvironment + Haze + CRT laufen jetzt als MMCFxOverlay-Autoload
	## (ab Boot, in jedem Screen). Nicht mehr hier spawnen.

	_root_base_pos = root.position

	## Placeholder-Text aus .tscn überschreiben — verhindert sichtbaren "07"/"78 / 120"/"x12"/"08:34" Flash
	## vor dem ersten EventBus-Signal (passiert wenn player_stats_changed vor HUD-connect fired).
	_style_hp_bar_fill()
	set_level(_level)
	set_hp(_hp, _max_hp)
	set_xp(_xp, _xp_needed)
	set_combo(0)
	set_elapsed_ms(0)
	if scrap_value and RunManager:
		scrap_value.text = str(RunManager.scrap)

	## HUD-Desync ab Biom 2: _kills/_powerups sind Instanz-State, restore_upgrades()
	## emittiert kein upgrade_collected — beim (Re-)Instanzieren aus dem Run-State seeden.
	if RunManager:
		_kills = RunManager.kills_this_run
		set_kills(_kills)
		_seed_powerups_from_run_state()
	if powerups_count:
		powerups_count.text = "%02d" % _powerups.size()

	## EventBus-Verkabelung: HUD reagiert automatisch auf Gameplay-Signale.
	_connect_event_bus_signal(&"player_stats_changed", _on_player_stats_changed)
	_connect_event_bus_signal(&"xp_changed", _on_xp_changed)
	_connect_event_bus_signal(&"player_leveled_up", _on_leveled_up)
	## M4-D.4: Im Koop lokalen XPManager des eigenen Spielers verdrahten (deferred,
	## weil Player erst nach diesem _ready() gespawnt werden).
	if CoopManager.is_coop():
		call_deferred("_coop_connect_local_xp")
		## M5-Politur: Carry-Over-Mods des eigenen Spielers seeden (Biom 2+). Deferred, weil der
		## Player + coop_carry_restore erst nach diesem _ready laufen. Best-effort: trackt nur der
		## lokale Manager Picks (Host-eigener Spieler), für reine Clients leer (Picks laufen am Host).
		call_deferred("_coop_seed_powerups_from_player")
	_connect_event_bus_signal(&"player_damaged", _on_player_damaged)
	_connect_event_bus_signal(&"enemy_killed", _on_enemy_killed)
	_connect_event_bus_signal(&"scrap_gained", _on_scrap_changed)
	_connect_event_bus_signal(&"upgrade_collected", _on_upgrade_collected)
	## Sicherheitsnetz: sobald Upgrade-/Weapon-Screen aufgeht, den Level-Up-
	## Flash-Overlay hart resetten — verhindert einen eingefrorenen Magenta-Tint.
	_connect_event_bus_signal(&"upgrade_choice_offered", _on_upgrade_screen_opened)
	_connect_event_bus_signal(&"weapon_choice_offered", _on_upgrade_screen_opened)
	_connect_event_bus_signal(&"weapon_acquired", _on_weapon_changed_deferred)
	_connect_event_bus_signal(&"weapon_chosen", _on_weapon_changed_deferred)
	_connect_event_bus_signal(&"weapon_swap_chosen", _on_weapon_swap_refresh)
	_connect_event_bus_signal(&"boss_spawned", _on_boss_spawned)
	_connect_event_bus_signal(&"boss_hp_changed", _on_boss_hp_changed)
	_connect_event_bus_signal(&"boss_died", _on_boss_died)
	_connect_event_bus_signal(&"hud_toast_requested", show_toast)
	_connect_event_bus_signal(&"overclock_updated", _on_overclock_updated)
	_connect_external_signal(Loc, &"language_changed", _on_language_changed)
	if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed"):
		_connect_external_signal(SettingsManager, &"reduced_motion_changed", _on_reduced_motion_changed)
	_setup_hover_ui()
	_setup_toast_and_buff_ui()
	_setup_weapons_strip()
	_setup_low_hp_vignette()
	call_deferred("_refresh_weapons_strip")


func _exit_tree() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = null
	if _hp_bar_tween and _hp_bar_tween.is_valid():
		_hp_bar_tween.kill()
	_hp_bar_tween = null
	if _level_flash_tween and _level_flash_tween.is_valid():
		_level_flash_tween.kill()
	_level_flash_tween = null
	if _diamond_tween and _diamond_tween.is_valid():
		_diamond_tween.kill()
	_diamond_tween = null
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = null
	if _combo_tween and _combo_tween.is_valid():
		_combo_tween.kill()
	_combo_tween = null
	for entry: Dictionary in _external_connections:
		var emitter: Variant = entry.get("emitter")
		var signal_name: StringName = entry.get("signal", &"")
		var callback: Callable = entry.get("callback", Callable())
		if is_instance_valid(emitter) and emitter is Object and (emitter as Object).is_connected(signal_name, callback):
			(emitter as Object).disconnect(signal_name, callback)
	_external_connections.clear()


func _setup_toast_and_buff_ui() -> void:
	if root == null:
		return
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "HudToastBanner"
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -260.0
	_toast_panel.offset_right = 260.0
	_toast_panel.offset_top = 204.0
	_toast_panel.offset_bottom = 250.0
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.02, 0.03, 0.06, 0.92)
	tsb.border_color = C_SECONDARY
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(3)
	tsb.content_margin_left = 20.0
	tsb.content_margin_right = 20.0
	tsb.content_margin_top = 7.0
	tsb.content_margin_bottom = 7.0
	_toast_panel.add_theme_stylebox_override("panel", tsb)
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_override("font", _ORBITRON)
	_toast_label.add_theme_font_size_override("font_size", 18)
	_toast_label.add_theme_color_override("font_color", C_SECONDARY)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_label)
	root.add_child(_toast_panel)

	_overclock_panel = PanelContainer.new()
	_overclock_panel.name = "OverclockBadge"
	_overclock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overclock_panel.visible = false
	_overclock_panel.anchor_left = 0.5
	_overclock_panel.anchor_right = 0.5
	_overclock_panel.anchor_top = 1.0
	_overclock_panel.anchor_bottom = 1.0
	_overclock_panel.offset_left = -125.0
	_overclock_panel.offset_right = 125.0
	_overclock_panel.offset_top = -78.0
	_overclock_panel.offset_bottom = -40.0
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color(0.11, 0.03, 0.16, 0.92)
	osb.border_color = Color("e058ff")
	osb.set_border_width_all(2)
	osb.set_corner_radius_all(3)
	osb.content_margin_left = 16.0
	osb.content_margin_right = 16.0
	osb.content_margin_top = 5.0
	osb.content_margin_bottom = 5.0
	_overclock_panel.add_theme_stylebox_override("panel", osb)
	_overclock_label = Label.new()
	_overclock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overclock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_overclock_label.add_theme_font_override("font", _MONO)
	_overclock_label.add_theme_font_size_override("font_size", 15)
	_overclock_label.add_theme_color_override("font_color", Color("f2a8ff"))
	_overclock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overclock_panel.add_child(_overclock_label)
	root.add_child(_overclock_panel)

	_streak_panel = PanelContainer.new()
	_streak_panel.name = "QuestStreakBadge"
	_streak_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_panel.visible = false
	_streak_panel.anchor_left = 0.5
	_streak_panel.anchor_right = 0.5
	_streak_panel.anchor_top = 1.0
	_streak_panel.anchor_bottom = 1.0
	_streak_panel.offset_left = -165.0
	_streak_panel.offset_right = 165.0
	_streak_panel.offset_top = -78.0
	_streak_panel.offset_bottom = -40.0
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.14, 0.08, 0.01, 0.92)
	ssb.border_color = C_WARN
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(3)
	ssb.content_margin_left = 14.0
	ssb.content_margin_right = 14.0
	ssb.content_margin_top = 5.0
	ssb.content_margin_bottom = 5.0
	_streak_panel.add_theme_stylebox_override("panel", ssb)
	_streak_label = Label.new()
	_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_streak_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_streak_label.add_theme_font_override("font", _MONO)
	_streak_label.add_theme_font_size_override("font_size", 15)
	_streak_label.add_theme_color_override("font_color", Color("ffe082"))
	_streak_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_panel.add_child(_streak_label)
	root.add_child(_streak_panel)


func show_toast(text: String, color: Color = C_SECONDARY, duration: float = 2.4) -> void:
	if not is_instance_valid(_toast_panel) or not is_instance_valid(_toast_label):
		return
	if text.is_empty():
		return
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	var sb := _toast_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = color
	_toast_panel.visible = true
	var dur := clampf(duration, 0.6, 5.0)
	var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	_toast_panel.modulate = Color.WHITE
	_toast_tween = _toast_panel.create_tween()
	if reduced:
		_toast_tween.tween_interval(dur)
		_toast_tween.tween_callback(_toast_panel.hide)
	else:
		_toast_panel.scale = Vector2(0.94, 0.94)
		_toast_panel.pivot_offset = _toast_panel.size * 0.5
		_toast_tween.tween_property(_toast_panel, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		_toast_tween.tween_interval(maxf(0.4, dur - 0.5))
		_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.36)
		_toast_tween.tween_callback(_toast_panel.hide)


func _on_overclock_updated(remaining_s: float) -> void:
	if not is_instance_valid(_overclock_panel) or not is_instance_valid(_overclock_label):
		return
	if remaining_s <= 0.05:
		_overclock_panel.visible = false
	else:
		_overclock_panel.visible = true
		var secs := maxi(1, int(ceilf(remaining_s)))
		_overclock_label.text = (Loc.t("HUD_OVERCLOCK_BADGE") % secs) if Loc else ("OVERCLOCK · %ds" % secs)
	_position_streak_badge()


func _position_streak_badge() -> void:
	if not is_instance_valid(_streak_panel):
		return
	var oc_vis := is_instance_valid(_overclock_panel) and _overclock_panel.visible
	var bot := -84.0 if oc_vis else -40.0
	_streak_panel.offset_top = bot - 38.0
	_streak_panel.offset_bottom = bot


func _update_quest_streak_badge(delta: float) -> void:
	if not is_instance_valid(_streak_panel) or not is_instance_valid(_streak_label):
		return
	_streak_poll_accum += delta
	if _streak_poll_accum < 0.25:
		return
	_streak_poll_accum = 0.0
	var tree := get_tree()
	if tree == null:
		return
	var sp := tree.get_first_node_in_group("map_quest_spawner") as MapQuestSpawner
	var streak: int = sp._quest_streak if sp != null else 0
	var timer_s: float = sp._streak_timer if sp != null else 0.0
	var oc_vis: int = 1 if (is_instance_valid(_overclock_panel) and _overclock_panel.visible) else 0
	if streak < 2 or timer_s <= 0.05:
		if _streak_panel.visible:
			_streak_panel.visible = false
			_streak_panel.modulate.a = 1.0
		_streak_expiring = false
		_last_streak_sig = Vector3i(0, 0, oc_vis)
		return
	var secs := maxi(1, int(ceilf(timer_s)))
	var sig := Vector3i(streak, secs, oc_vis)
	if sig == _last_streak_sig:
		return
	_last_streak_sig = sig
	var bonus_pct := int(roundf((MapQuestSpawner.streak_multiplier(streak) - 1.0) * 100.0))
	_streak_label.text = (Loc.t("HUD_QUEST_STREAK") % [streak, bonus_pct, secs]) if Loc else ("STREAK x%d (+%d%%) · %ds" % [streak, bonus_pct, secs])
	var expiring := secs <= 10
	if expiring != _streak_expiring:
		_streak_expiring = expiring
		_streak_pulse_t = 0.0
		var ssb := _streak_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if ssb != null:
			ssb.border_color = C_DANGER if expiring else C_WARN
		_streak_label.add_theme_color_override("font_color", Color("ff9aa2") if expiring else Color("ffe082"))
		if not expiring:
			_streak_panel.modulate.a = 1.0
	_position_streak_badge()
	_streak_panel.visible = true


func _setup_weapons_strip() -> void:
	if root == null:
		return
	for w: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		if w != null:
			_weapon_by_id[str(w.weapon_id)] = w
	_weapons_strip = HBoxContainer.new()
	_weapons_strip.name = "EquippedWeaponsStrip"
	_weapons_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapons_strip.anchor_top = 1.0
	_weapons_strip.anchor_bottom = 1.0
	_weapons_strip.offset_left = 22.0
	_weapons_strip.offset_top = -246.0
	_weapons_strip.offset_right = 460.0
	_weapons_strip.offset_bottom = -208.0
	_weapons_strip.add_theme_constant_override("separation", 8)
	root.add_child(_weapons_strip)

	_weapon_slot_panels.clear()
	_weapon_slot_icons.clear()
	_weapon_slot_labels.clear()
	for slot_idx in WeaponManager.MAX_WEAPONS:
		var slot := PanelContainer.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.custom_minimum_size = Vector2(148.0, 36.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.02, 0.03, 0.06, 0.84)
		sb.border_color = C_SECONDARY if slot_idx == 0 else C_INK_DIM
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 8.0
		sb.content_margin_right = 10.0
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
		slot.add_theme_stylebox_override("panel", sb)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		slot.add_child(row)

		var idx_lbl := Label.new()
		idx_lbl.text = "%d" % (slot_idx + 1)
		idx_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		idx_lbl.add_theme_font_override("font", _MONO)
		idx_lbl.add_theme_font_size_override("font_size", 11)
		idx_lbl.add_theme_color_override("font_color", C_INK_DIM)
		idx_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(idx_lbl)

		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(24.0, 24.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.visible = false
		row.add_child(icon)

		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_override("font", _MONO)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", C_INK_DIM)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.text = Loc.t("HUD_WEAPON_EMPTY") if Loc else "EMPTY"
		row.add_child(lbl)

		_weapons_strip.add_child(slot)
		_weapon_slot_panels.append(slot)
		_weapon_slot_icons.append(icon)
		_weapon_slot_labels.append(lbl)

	_dash_panel = PanelContainer.new()
	_dash_panel.name = "DashBadge"
	_dash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dash_panel.custom_minimum_size = Vector2(96.0, 36.0)
	_dash_panel.visible = false
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.02, 0.03, 0.06, 0.84)
	dsb.border_color = C_SECONDARY
	dsb.set_border_width_all(1)
	dsb.set_corner_radius_all(3)
	dsb.set_content_margin_all(1.0)
	_dash_panel.add_theme_stylebox_override("panel", dsb)

	var d_wrap := Control.new()
	d_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_wrap.clip_contents = true
	d_wrap.custom_minimum_size = Vector2(94.0, 34.0)
	_dash_panel.add_child(d_wrap)

	_dash_fill_rect = ColorRect.new()
	_dash_fill_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dash_fill_rect.anchor_left = 0.0
	_dash_fill_rect.anchor_top = 0.0
	_dash_fill_rect.anchor_bottom = 1.0
	_dash_fill_rect.anchor_right = 1.0
	_dash_fill_rect.color = Color(0.152, 0.898, 1.0, 0.22)
	d_wrap.add_child(_dash_fill_rect)

	_dash_label = Label.new()
	_dash_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dash_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dash_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dash_label.add_theme_font_override("font", _MONO)
	_dash_label.add_theme_font_size_override("font_size", 12)
	_dash_label.add_theme_color_override("font_color", C_SECONDARY)
	_dash_label.text = "DASH"
	d_wrap.add_child(_dash_label)
	_weapons_strip.add_child(_dash_panel)


func _setup_low_hp_vignette() -> void:
	if root == null or is_instance_valid(_low_hp_vignette):
		return
	_low_hp_vignette = Control.new()
	_low_hp_vignette.name = "LowHpVignette"
	_low_hp_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_low_hp_vignette.visible = false
	_low_hp_vignette.draw.connect(_draw_low_hp_vignette)
	_low_hp_vignette.resized.connect(_low_hp_vignette.queue_redraw)
	root.add_child(_low_hp_vignette)
	root.move_child(_low_hp_vignette, 0)


func _draw_low_hp_vignette() -> void:
	if not is_instance_valid(_low_hp_vignette):
		return
	var s := _low_hp_vignette.size
	if s.x <= 2.0 or s.y <= 2.0:
		return
	var t := clampf(minf(s.x, s.y) * 0.14, 60.0, 180.0)
	var edge := Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, 0.30)
	var zero := Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, 0.0)
	var w := s.x
	var h := s.y
	_low_hp_vignette.draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - t, t), Vector2(t, t)]),
		PackedColorArray([edge, edge, zero, zero])
	)
	_low_hp_vignette.draw_polygon(
		PackedVector2Array([Vector2(0, h), Vector2(t, h - t), Vector2(w - t, h - t), Vector2(w, h)]),
		PackedColorArray([edge, zero, zero, edge])
	)
	_low_hp_vignette.draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(t, t), Vector2(t, h - t), Vector2(0, h)]),
		PackedColorArray([edge, zero, zero, edge])
	)
	_low_hp_vignette.draw_polygon(
		PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(w - t, h - t), Vector2(w - t, t)]),
		PackedColorArray([edge, edge, zero, zero])
	)


func _update_dash_badge() -> void:
	if not is_instance_valid(_dash_panel) or not is_instance_valid(_dash_fill_rect) or not is_instance_valid(_dash_label):
		return
	var player: Node = PlayerQueryCache.get_local_player() if PlayerQueryCache else null
	if not (player is CharacterController):
		if _dash_panel.visible:
			_dash_panel.visible = false
		_last_dash_state = -1
		return
	if not _dash_panel.visible:
		_dash_panel.visible = true
	var cc := player as CharacterController
	var state: int = 0
	var ratio: float = 0.0
	if cc.dash_disabled:
		state = 2
	else:
		ratio = cc.get_dash_cooldown_ratio()
		state = 1 if ratio > 0.005 else 0
	var fill_pct: int = 0 if state == 2 else (100 if state == 0 else clampi(int(roundf((1.0 - ratio) * 40.0)), 0, 40))
	var tenths: int = int(ceilf(maxf(0.0, cc._dash_cooldown_timer) * 10.0)) if state == 1 else 0
	if state == _last_dash_state and fill_pct == _last_dash_pct and tenths == _last_dash_tenths:
		return
	var state_changed := state != _last_dash_state
	_last_dash_state = state
	_last_dash_pct = fill_pct
	_last_dash_tenths = tenths
	if state_changed:
		var dsb := _dash_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if state == 0:
			if dsb != null:
				dsb.border_color = C_SECONDARY
			_dash_fill_rect.color = Color(0.152, 0.898, 1.0, 0.22)
			_dash_fill_rect.anchor_right = 1.0
			_dash_label.add_theme_color_override("font_color", C_SECONDARY)
			_dash_label.text = "DASH"
		elif state == 1:
			if dsb != null:
				dsb.border_color = Color(C_SECONDARY.r, C_SECONDARY.g, C_SECONDARY.b, 0.45)
			_dash_fill_rect.color = Color(0.152, 0.898, 1.0, 0.24)
			_dash_label.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
		else:
			if dsb != null:
				dsb.border_color = C_DANGER
			_dash_fill_rect.color = Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, 0.16)
			_dash_fill_rect.anchor_right = 0.0
			_dash_label.add_theme_color_override("font_color", C_DANGER)
			_dash_label.text = "DASH ✕"
	if state == 1:
		_dash_fill_rect.anchor_right = clampf(float(fill_pct) / 40.0, 0.0, 1.0)
		_dash_label.text = "0.%ds" % tenths if tenths < 10 else "%.1fs" % (float(tenths) / 10.0)


func _on_weapon_changed_deferred(_payload = null) -> void:
	call_deferred("_refresh_weapons_strip")


func _on_weapon_swap_refresh(_idx: int) -> void:
	call_deferred("_refresh_weapons_strip")


func _refresh_weapons_strip() -> void:
	if _weapon_slot_panels.is_empty():
		return
	var weapon_ids: Array[StringName] = []
	var player: Node = PlayerQueryCache.get_local_player() if PlayerQueryCache else null
	if is_instance_valid(player):
		var wm := player.get_node_or_null("WeaponManager")
		if wm and wm.has_method("get_weapon_ids"):
			weapon_ids = wm.get_weapon_ids()
	if weapon_ids.is_empty() and RunManager and not RunManager.saved_weapon_ids.is_empty():
		for wid in RunManager.saved_weapon_ids:
			weapon_ids.append(StringName(wid))
	if not weapon_ids.is_empty():
		_weapons_seeded = true

	var empty_txt := Loc.t("HUD_WEAPON_EMPTY") if Loc else "EMPTY"
	for slot_idx in _weapon_slot_panels.size():
		var slot := _weapon_slot_panels[slot_idx]
		var icon := _weapon_slot_icons[slot_idx]
		var lbl := _weapon_slot_labels[slot_idx]
		var sb := slot.get_theme_stylebox("panel") as StyleBoxFlat
		if slot_idx < weapon_ids.size():
			var wid_str := str(weapon_ids[slot_idx])
			var wdata: WeaponData = _weapon_by_id.get(wid_str, null) as WeaponData
			var w_icon: Texture2D = null
			var w_title := wid_str.replace("_", " ").to_upper()
			if wdata != null:
				var view := CardView.from_weapon(wdata)
				w_icon = view.icon if (view != null and view.icon != null) else wdata.icon
				var fb: String = view.title_fallback if (view != null and not view.title_fallback.is_empty()) else wdata.weapon_name
				if view != null and not view.title_key.is_empty() and Loc:
					var tr_title := Loc.t(view.title_key)
					w_title = (fb if tr_title == view.title_key else tr_title).to_upper()
				else:
					w_title = fb.to_upper()
			icon.texture = w_icon
			icon.visible = w_icon != null
			lbl.text = w_title
			lbl.add_theme_color_override("font_color", C_WARN if slot_idx == 1 else C_INK)
			if sb != null:
				sb.border_color = C_WARN if slot_idx == 1 else C_SECONDARY
		else:
			icon.texture = null
			icon.visible = false
			lbl.text = empty_txt
			lbl.add_theme_color_override("font_color", C_INK_DIM)
			if sb != null:
				sb.border_color = Color(C_INK_DIM.r, C_INK_DIM.g, C_INK_DIM.b, 0.55)


func _setup_hover_ui() -> void:
	_hover_name_label = Label.new()
	_hover_name_label.name = "HoverNameLabel"
	_hover_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_name_label.visible = false
	_hover_name_label.add_theme_color_override("font_color", C_SECONDARY)
	_hover_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_hover_name_label.add_theme_constant_override("outline_size", 6)
	root.add_child(_hover_name_label)
	_hover_name_label.move_to_front()

	_inspect_label = Label.new()
	_inspect_label.name = "InspectIndicator"
	_inspect_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspect_label.visible = false
	_inspect_label.text = Loc.t("HUD_INSPECT_HINT") if Loc else "[P] INSPECT"
	_inspect_label.add_theme_color_override("font_color", C_PRIMARY)
	_inspect_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_inspect_label.add_theme_constant_override("outline_size", 6)
	_inspect_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_inspect_label.position = Vector2(0, 24)
	root.add_child(_inspect_label)
	_inspect_label.move_to_front()


## Zeigt den Asset-Namen am Cursor (screen_pos in Viewport-Koordinaten).
func show_hover_name(text: String, screen_pos: Vector2) -> void:
	if _hover_name_label == null:
		return
	_hover_name_label.text = text
	var hover_offset := Vector2(14, 14)
	var pos := screen_pos + hover_offset
	var vp := get_viewport().get_visible_rect().size
	var lbl_size := _hover_name_label.get_minimum_size()
	pos.x = clampf(pos.x, 0.0, maxf(0.0, vp.x - lbl_size.x))
	pos.y = clampf(pos.y, 0.0, maxf(0.0, vp.y - lbl_size.y))
	_hover_name_label.position = pos
	_hover_name_label.visible = true


func hide_hover_name() -> void:
	if _hover_name_label:
		_hover_name_label.visible = false


func set_inspect_active(active: bool) -> void:
	if _inspect_label:
		_inspect_label.visible = active


func _connect_event_bus_signal(signal_name: StringName, callback: Callable) -> void:
	_connect_external_signal(EventBus, signal_name, callback)


func _connect_external_signal(emitter: Object, signal_name: StringName, callback: Callable) -> void:
	if not is_instance_valid(emitter) or not emitter.has_signal(signal_name):
		return
	if emitter.is_connected(signal_name, callback):
		return
	emitter.connect(signal_name, callback)
	_external_connections.append({
		"emitter": emitter,
		"signal": signal_name,
		"callback": callback,
	})


func _apply_selected_character_portrait() -> void:
	var char_data: CharacterData = GameManager.selected_character if GameManager else null
	if char_data == null:
		return
	var portrait_texture := CharacterPortraitResolver.get_portrait_texture(char_data)
	if portrait_texture:
		portrait_rect.texture = portrait_texture
	if portrait_name:
		portrait_name.text = CharacterPortraitResolver.get_display_name(char_data, Loc)


func _on_language_changed(_new_lang: String) -> void:
	_apply_selected_character_portrait()
	_refresh_weapons_strip()
	_last_streak_sig = Vector3i(-1, -1, -1)
	if is_instance_valid(_inspect_label):
		_inspect_label.text = Loc.t("HUD_INSPECT_HINT") if Loc else "[P] INSPECT"
	if is_instance_valid(nextboss_chip) and nextboss_chip.visible:
		if _endless_wave > 0 and _last_boss_sec == -2:
			var l_end := nextboss_chip.get_node_or_null("VB/L") as Label
			if l_end: l_end.text = Loc.t("HUD_ENDLESS_CHIP") if Loc else "ENDLESS"
			var s_end := nextboss_chip.get_node_or_null("VB/S") as Label
			if s_end: s_end.text = Loc.t("HUD_OVERTIME_SUB") if Loc else "OVERTIME"
		elif _next_boss_ms >= 0:
			var l_nb := nextboss_chip.get_node_or_null("VB/L") as Label
			if l_nb: l_nb.text = Loc.t("HUD_NEXT_BOSS") if Loc else "NEXT BOSS"
			if is_instance_valid(_nextboss_s_label):
				_nextboss_s_label.text = (Loc.t("HUD_BOSS_INCOMING") if Loc else "!! INCOMING") if _last_boss_warn == 1 else "ETA"


func _process(delta: float) -> void:
	var tree := get_tree()
	if tree == null:
		return
	# BUG-34: Boss-HP-Panel an dieselbe Lebensdauer koppeln wie den Boss-Pfeil
	# (boss_indicator.gd). Die Leiste verschwand bisher NUR via boss_died-Signal
	# oder HP<=0. Wird der Boss-Node still ge-queue_free'd (Despawn, verschluckter
	# boss_died-Emit), blieb die Leiste hängen während der Pfeil längst weg war.
	# Sweep über die "boss"-Gruppe: sobald kein Boss mehr lebt, Panel aufräumen.
	if _boss_hp > 0.0:
		# LOAD-404: Früh-Ausstieg via get_node_count_in_group() (O(1) interner Counter,
		# kein Array-Alloc). Nur wenn die Gruppe nicht-leer ist, lohnt der is_instance_valid-Walk.
		var any_boss_alive := false
		if tree.get_node_count_in_group("boss") > 0:
			for b in tree.get_nodes_in_group("boss"):
				if is_instance_valid(b):
					any_boss_alive = true
					break
		if any_boss_alive:
			_boss_seen_alive = true
		elif _boss_seen_alive:
			_hide_boss_panel()

	# R3: Mehr-Boss-Leisten poll-basiert aktualisieren (O(1)-Frühausstieg bei <2 Bossen).
	_update_multi_boss()
	_update_quest_streak_badge(delta)
	_update_dash_badge()

	if _hp_low_state == 1 and is_instance_valid(hp_bar):
		var rm: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
		if not rm:
			_low_hp_pulse_t += delta
			var k := 0.85 + 0.30 * (0.5 + 0.5 * sin(_low_hp_pulse_t * 6.0))
			if _hp_bar_tween == null or not _hp_bar_tween.is_valid() or not _hp_bar_tween.is_running():
				hp_bar.modulate = Color(k, k, k, 1.0)
			if is_instance_valid(_low_hp_vignette) and _low_hp_vignette.visible:
				_low_hp_vignette.modulate.a = 0.58 + 0.42 * (0.5 + 0.5 * sin(_low_hp_pulse_t * 6.0))
	if _streak_expiring and is_instance_valid(_streak_panel) and _streak_panel.visible and not (SettingsManager and SettingsManager.get_reduced_motion()):
		_streak_pulse_t += delta
		_streak_panel.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(_streak_pulse_t * 7.5))

	if _glitch_enabled and _boss_hp > 0.0 and not (SettingsManager and SettingsManager.get_reduced_motion()):
		_glitch_t += delta
		var phase := fmod(_glitch_t, 2.4)
		if phase < 0.1:
			boss_name.position.x = randf_range(-3, 3)
		elif boss_name.position.x != 0.0:
			boss_name.position.x = 0.0
	elif boss_name and boss_name.position.x != 0.0:
		boss_name.position.x = 0.0


# ════════════════════════════════════════════════════════════════════
# PUBLIC API
# ════════════════════════════════════════════════════════════════════

func _style_hp_bar_fill() -> void:
	if not is_instance_valid(hp_bar):
		return
	var base := hp_bar.get_theme_stylebox("fill")
	if base is StyleBoxFlat:
		_hp_bar_fill = (base as StyleBoxFlat).duplicate() as StyleBoxFlat
		_hp_fill_ok_color = _hp_bar_fill.bg_color
		_hp_fill_ok_shadow = _hp_bar_fill.shadow_color
		hp_bar.add_theme_stylebox_override("fill", _hp_bar_fill)


func set_hp(current: float, max_val: float) -> void:
	if not is_finite(current) or not is_finite(max_val):
		return
	var safe_max := maxf(1.0, max_val)
	var safe_cur := clampf(current, 0.0, safe_max)
	_hp = safe_cur
	_max_hp = safe_max
	hp_bar.max_value = _max_hp
	hp_bar.value = safe_cur
	hp_read.text = "%d / %d" % [int(ceil(safe_cur)), int(_max_hp)]
	var low_state: int = 1 if (safe_cur / _max_hp < 0.3) else 0
	if is_instance_valid(_low_hp_vignette):
		var show_vig: bool = (low_state == 1 and safe_cur > 0.0)
		if _low_hp_vignette.visible != show_vig:
			_low_hp_vignette.visible = show_vig
			_low_hp_vignette.modulate.a = 0.70
	if low_state != _hp_low_state:
		_hp_low_state = low_state
		hp_read.add_theme_color_override("font_color", C_DANGER if low_state == 1 else C_OK)
		if _hp_bar_fill != null:
			_hp_bar_fill.bg_color = C_DANGER if low_state == 1 else _hp_fill_ok_color
			_hp_bar_fill.shadow_color = Color(1.0, 0.168, 0.352, 0.36) if low_state == 1 else _hp_fill_ok_shadow
		_low_hp_pulse_t = 0.0
		if low_state == 0 and is_instance_valid(hp_bar):
			if _hp_bar_tween == null or not _hp_bar_tween.is_valid() or not _hp_bar_tween.is_running():
				hp_bar.modulate = Color.WHITE


func set_xp(current: int, needed: int) -> void:
	_xp = maxi(0, current)
	_xp_needed = maxi(1, needed)
	xp_bar.max_value = _xp_needed
	xp_bar.value = _xp
	xp_read.text = "%d / %d" % [_xp, _xp_needed]


func set_level(n: int) -> void:
	_level = n
	level_num.text = "%02d" % n
	level_diamond.queue_redraw()


func set_kills(n: int) -> void:
	_kills = n
	if _kills_v_label == null and kills_chip:
		_kills_v_label = kills_chip.get_node_or_null("VB/V") as Label
	if _kills_v_label:
		_kills_v_label.text = "%04d" % n


func set_combo(n: int) -> void:
	_combo = n
	if _combo_v_label == null and combo_chip:
		_combo_v_label = combo_chip.get_node_or_null("VB/V") as Label
	var tier_col := C_PRIMARY
	if n >= 100:
		tier_col = Color("ffe066")
	elif n >= 50:
		tier_col = C_DANGER
	elif n >= 25:
		tier_col = C_WARN
	elif n >= 10:
		tier_col = C_SECONDARY
	if _combo_v_label:
		_combo_v_label.text = "x%d" % n
		_combo_v_label.add_theme_color_override("font_color", tier_col)
	if combo_chip:
		var sb := combo_chip.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			if not combo_chip.has_meta(&"_combo_sb_dup"):
				sb = sb.duplicate() as StyleBoxFlat
				combo_chip.add_theme_stylebox_override("panel", sb)
				combo_chip.set_meta(&"_combo_sb_dup", true)
			sb.border_color = tier_col if n >= 10 else Color(C_PRIMARY.r, C_PRIMARY.g, C_PRIMARY.b, 0.72)


## Legacy-Shim: Arenen rufen set_timer(seconds: float) — Forward in elapsed_ms.
func set_timer(seconds: float) -> void:
	if not is_finite(seconds):
		return
	set_elapsed_ms(int(maxf(0.0, seconds) * 1000.0))


func set_elapsed_ms(ms: int) -> void:
	_elapsed_ms = maxi(0, ms)
	# R2-PERF-02: Nur bei Sekundenwechsel rerendern — Anzeige ist mm:ss.
	var sec: int = int(_elapsed_ms / 1000.0)
	if sec == _last_elapsed_sec:
		return
	_last_elapsed_sec = sec
	if _elapsed_v_label == null or not is_instance_valid(_elapsed_v_label):
		_elapsed_v_label = elapsed_chip.get_node_or_null("VB/V") as Label
	if _elapsed_v_label:
		_elapsed_v_label.text = _fmt_time(_elapsed_ms)


## Legacy-Shim: Arena-Countdown bis zum nächsten Boss.
func set_boss_countdown(seconds: float) -> void:
	if not is_finite(seconds):
		return
	set_next_boss_ms(int(seconds * 1000.0))


func set_next_boss_ms(ms: int) -> void:
	_next_boss_ms = ms
	if ms < 0:
		nextboss_chip.visible = false
		# R2-PERF-02: Gate-Caches resetten, damit beim nächsten Sichtbarwerden
		# (invisible→visible) V-/S-Label garantiert neu gerendert werden.
		_last_boss_sec = -1
		_last_boss_warn = -1
		return
	if not nextboss_chip.visible:
		nextboss_chip.visible = true
		var l_lbl := nextboss_chip.get_node_or_null("VB/L") as Label
		var nb_txt := Loc.t("HUD_NEXT_BOSS") if Loc else "NEXT BOSS"
		if l_lbl and l_lbl.text != nb_txt:
			l_lbl.text = nb_txt

	# R2-PERF-02: _fmt_time-String nur bei Sekundenwechsel rerendern (mm:ss-Auflösung).
	var sec: int = int(ms / 1000.0)
	if sec != _last_boss_sec:
		_last_boss_sec = sec
		if _nextboss_v_label == null or not is_instance_valid(_nextboss_v_label):
			_nextboss_v_label = nextboss_chip.get_node_or_null("VB/V") as Label
		if _nextboss_v_label:
			_nextboss_v_label.text = _fmt_time(ms)

	# Warn-Zeile nur bei Flag-Wechsel rerendern. Die Transition liegt auf einer
	# Sekundengrenze, ist also mit dem Sekunden-Gate kompatibel.
	var warn: int = 1 if ms < 10 * 1000 else 0
	if warn != _last_boss_warn:
		_last_boss_warn = warn
		if _nextboss_s_label == null or not is_instance_valid(_nextboss_s_label):
			_nextboss_s_label = nextboss_chip.get_node_or_null("VB/S") as Label
		if _nextboss_s_label:
			_nextboss_s_label.text = (Loc.t("HUD_BOSS_INCOMING") if Loc else "!! INCOMING") if warn == 1 else "ETA"


## Legacy-Shim: Boss-Countdown ausblenden (z.B. nach Boss-Tod).
func hide_boss_countdown() -> void:
	set_next_boss_ms(-1)


## Legacy-Shim: Endless-Mode-Welle; spiegelt in den NextBoss-Chip als WAVE-Badge.
func set_endless_wave(wave: int) -> void:
	if wave <= 0:
		_endless_wave = wave
		return
	if wave == _endless_wave and nextboss_chip.visible and _last_boss_sec == -2:
		return
	_endless_wave = wave
	nextboss_chip.visible = true
	(nextboss_chip.get_node("VB/L") as Label).text = Loc.t("HUD_ENDLESS_CHIP") if Loc else "ENDLESS"
	(nextboss_chip.get_node("VB/V") as Label).text = "W%02d" % wave
	(nextboss_chip.get_node("VB/S") as Label).text = Loc.t("HUD_OVERTIME_SUB") if Loc else "OVERTIME"
	# R2-PERF-02: Endless überschreibt V/S direkt → Boss-Gates invalidieren, damit
	# ein späterer set_next_boss_ms den korrekten Timer/Warn-Text garantiert neu setzt.
	_last_boss_sec = -2
	_last_boss_warn = -1


func set_boss(bname: String, hp: float, max_hp: float, phase: int, total_phases: int) -> void:
	if not is_finite(hp) or not is_finite(max_hp):
		return
	var safe_max := maxf(1.0, max_hp)
	var safe_hp := clampf(hp, 0.0, safe_max)
	boss_name.text = "▼ %s ▼" % bname
	_boss_hp = safe_hp
	_boss_max_hp = safe_max
	_boss_phase = phase
	_boss_total_phases = maxi(1, total_phases)
	boss_bar.max_value = _boss_max_hp
	boss_bar.value = safe_hp
	boss_hp_read.text = "%d / %d" % [int(ceil(safe_hp)), int(_boss_max_hp)]
	_rebuild_phases()
	_boss_seen_alive = false  # BUG-34: neuer Boss → Validity-Sweep re-armen
	boss_panel.visible = true
	# R4-CPU-01 Review-Fix: set_boss schreibt Zeile 0 am Poll vorbei (z.B. boss_spawned
	# einer Arena wie server_room_main, waehrend die Racks schon in der "boss"-Gruppe
	# sind) → Signatur invalidieren, damit der Multi-Boss-Poll Zeile 0 sicher zurueckholt.
	_multi_boss_count_sig = -1


func add_powerup(pname: String, rare: bool = false, rank: String = "I") -> void:
	for p in _powerups:
		if p.name == pname:
			var idx: int = RANKS.find(p.rank)
			p.rank = RANKS[min(idx + 1, RANKS.size() - 1)]
			_rebuild_powerups()
			return
	_powerups.append({"name": pname, "rare": rare, "rank": rank})
	_rebuild_powerups()


func take_damage(n: int) -> void:
	set_hp(max(0.0, _hp - n), _max_hp)
	_spawn_floater("-%d" % n, C_DANGER)
	_shake()


func level_up() -> void:
	set_level(_level + 1)
	_flash_level()


# ════════════════════════════════════════════════════════════════════
# EVENTBUS-BRIDGE
# ════════════════════════════════════════════════════════════════════

func _on_player_stats_changed(stats: Dictionary) -> void:
	var cur: float = stats.get("current_hp", _hp)
	var mx: float = stats.get("max_hp", _max_hp)
	set_hp(cur, mx)
	if not _weapons_seeded:
		_refresh_weapons_strip()
	# Bug #19: temp_armor-Bar updaten (versteckt wenn 0)
	var temp: float = stats.get("temp_armor", 0.0)
	var base_armor: float = stats.get("armor", 0.0)
	_set_temp_armor(temp, base_armor)


func _set_temp_armor(temp: float, base_armor: float) -> void:
	if not temp_armor_bar:
		return
	var safe_temp: float = maxf(0.0, temp) if is_finite(temp) else 0.0
	var safe_base: float = maxf(0.0, base_armor) if is_finite(base_armor) else 0.0
	var visible_now := safe_temp > 0.01
	temp_armor_bar.visible = visible_now
	if temp_armor_label_row:
		temp_armor_label_row.visible = visible_now
	if temp_armor_read:
		temp_armor_read.visible = visible_now
	if not visible_now:
		return
	# Bar zeigt temp relativ zur Base-Armor (so wirkt der Bonus proportional).
	# Wenn keine Base-Armor: fester Maxwert 40 (= ARMOR_SOFT_CAP) als Referenz.
	var ref: float = maxf(safe_base, 1.0) if safe_base > 0.0 else 40.0
	temp_armor_bar.max_value = maxf(ref, safe_temp)
	temp_armor_bar.value = safe_temp
	if temp_armor_read:
		temp_armor_read.text = "+%d" % int(round(safe_temp))


func _on_xp_changed(current_xp: int, xp_to_next: int, new_level: int) -> void:
	set_xp(current_xp, xp_to_next)
	if new_level != _level:
		set_level(new_level)


func _on_leveled_up(new_level: int) -> void:
	set_level(new_level)
	_flash_level()
	if PlayerQueryCache:
		var lp := PlayerQueryCache.get_local_player()
		if is_instance_valid(lp):
			LevelUpRing.spawn_on(lp, new_level)


func _on_player_damaged(amount: float, _source: Node) -> void:
	if not is_finite(amount) or amount <= 0.0:
		return
	# Koop: Remote-Peer-Hits auf dem Host duerfen nicht den lokalen HUD schuetteln/flashen.
	if CoopManager and CoopManager.is_coop() and EventBus:
		var ep: Variant = EventBus.active_event_player
		if is_instance_valid(ep) and ep is Node and (ep as Node).has_method("_is_my_coop_player") and not (ep as Node).call("_is_my_coop_player"):
			return
	_spawn_floater("-%d" % int(ceil(amount)), C_DANGER)
	_shake()
	_flash_hp_bar()


## Subtiler Weiß-Pulse auf HP-Bar bei Schaden (war 3.0, zu krass — User-Request).
func _flash_hp_bar() -> void:
	if not hp_bar:
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	if _hp_bar_tween:
		_hp_bar_tween.kill()
	hp_bar.modulate = Color.WHITE * 1.5
	_hp_bar_tween = hp_bar.create_tween()
	_hp_bar_tween.tween_property(hp_bar, "modulate", Color.WHITE, 0.25)


func _on_enemy_killed(_enemy: Node, _position: Vector2) -> void:
	_kills += 1
	set_kills(_kills)
	_combo += 1
	set_combo(_combo)
	if RunManager and RunManager.has_method("record_combo"):
		RunManager.record_combo(_combo)
	if Achievements:
		Achievements.notify_combo(_combo)
	if _combo in _COMBO_MILESTONES and _combo > _last_combo_milestone:
		_last_combo_milestone = _combo
		var key := "COMBO_MS_%d" % _combo
		var m_col := Color("ffe066") if _combo >= 100 else (C_DANGER if _combo >= 50 else C_WARN)
		show_toast(Loc.t(key) if Loc else ("x%d!" % _combo), m_col, 2.2)
		if SFX:
			SFX.play("levelup" if _combo >= 100 else "crystal_collection", -3.0)
		_punch_combo_chip(1.22)
		if PlayerQueryCache:
			var lp := PlayerQueryCache.get_local_player()
			if is_instance_valid(lp):
				LevelUpRing.spawn_burst(lp, "x%d!" % _combo, m_col, Color.WHITE, 96.0)
	elif _combo > 0 and _combo % 5 == 0:
		_punch_combo_chip(1.10)
	if _combo_reset_timer:
		_combo_reset_timer.start()


func _punch_combo_chip(peak: float = 1.12) -> void:
	if not is_instance_valid(combo_chip):
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	if _combo_tween and _combo_tween.is_valid():
		_combo_tween.kill()
	combo_chip.pivot_offset = combo_chip.size * 0.5
	combo_chip.scale = Vector2(peak, peak)
	_combo_tween = combo_chip.create_tween()
	_combo_tween.tween_property(combo_chip, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _setup_combo_timer() -> void:
	_combo_reset_timer = Timer.new()
	_combo_reset_timer.one_shot = true
	_combo_reset_timer.wait_time = 3.0
	_combo_reset_timer.process_mode = Node.PROCESS_MODE_PAUSABLE
	_combo_reset_timer.timeout.connect(_reset_combo_count)
	add_child(_combo_reset_timer)


func _reset_combo_count() -> void:
	_combo = 0
	_last_combo_milestone = 0
	set_combo(0)


## M4-D.4: Deferred — laeuft am Frame-Ende nach dem vollstaendigen Arena-_ready()-
## Cascade (inkl. Player-Spawn). Verbindet die lokalen XP-Signale des eigenen Spielers,
## statt auf die globalen EventBus-Signale zu warten (die im Koop per-Spieler nicht feuern).
func _coop_connect_local_xp() -> void:
	if not is_inside_tree():
		return
	for p: Variant in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p) and p is Node and (p as Node).has_method("_is_my_coop_player") and bool((p as Node).call("_is_my_coop_player")) and \
				(p as Node).has_method("get_coop_xp_manager"):
			var xpm = (p as Node).call("get_coop_xp_manager")
			if xpm == null:
				break
			_connect_external_signal(xpm, &"xp_changed_local", _on_xp_changed)
			_connect_external_signal(xpm, &"leveled_up", _on_leveled_up)
			## Initialen XP-Stand sofort anzeigen.
			_on_xp_changed(xpm.current_xp, xpm.xp_to_next_level, xpm.current_level)
			break


func _on_scrap_changed(_amount: int) -> void:
	if scrap_value and RunManager:
		scrap_value.text = str(RunManager.scrap)


func _on_upgrade_collected(upgrade_data: Resource) -> void:
	if not upgrade_data:
		return
	var pname: String = ""
	if upgrade_data.has_method("get"):
		var raw = upgrade_data.get("upgrade_name")
		if raw != null:
			pname = str(raw)
	if pname.is_empty():
		pname = "UPGRADE"
	## UNIQUE-Rarity flaggt als "rare" im Powerup-Row (UpgradeData.Rarity.UNIQUE = 6).
	var rare: bool = false
	if upgrade_data.has_method("get"):
		var r_raw = upgrade_data.get("rarity")
		rare = int(r_raw) >= 5
	add_powerup(pname.to_upper(), rare)


## Befuellt das Acquired-Mods-Panel aus RunManager.applied_upgrade_ids (Biom 2+:
## Upgrades kommen via UpgradeManager.restore_upgrades() ohne upgrade_collected-Emit).
## add_powerup() stackt Duplikate selbst auf den korrekten Rank.
func _seed_powerups_from_run_state() -> void:
	if RunManager.applied_upgrade_ids.is_empty():
		return
	var by_id: Dictionary = {}
	for ud: UpgradeData in UpgradeRegistry.build_standard_pool():
		by_id[ud.upgrade_id] = ud
	for ud: UpgradeData in UpgradeRegistry.build_unique_pool():
		by_id[ud.upgrade_id] = ud
	for uid: StringName in RunManager.applied_upgrade_ids:
		var ud: UpgradeData = by_id.get(uid)
		if ud == null:
			continue
		add_powerup(ud.upgrade_name.to_upper(), int(ud.rarity) >= 5)


## M5-Politur: Powerup-Panel im Koop befüllen. Im Koop laufen Picks über den per-Spieler
## attribuierten UpgradeManager (kein globales upgrade_collected) → der Controller pusht jede
## Wahl direkt hierher. Mirror der Rarity-Logik aus _on_upgrade_collected.
func notify_coop_upgrade(ud: Resource) -> void:
	if ud == null:
		return
	var pname: String = str(ud.get("upgrade_name")) if ud.get("upgrade_name") != null else "UPGRADE"
	if pname.is_empty():
		pname = "UPGRADE"
	var rare: bool = int(ud.get("rarity")) >= 5 if ud.get("rarity") != null else false
	add_powerup(pname.to_upper(), rare)


## M5-Politur: Carry-Over-Mods seeden (Biom 2+). Host-eigener Spieler: aus seinem lokalen coop-
## UpgradeManager. Reine Clients: aus den host-gebroadcasteten IDs (CoopManager.get_acquired_mods —
## Clients tracken Picks nicht lokal, die laufen am Host). In-Biom-Picks kommen separat optimistisch
## über notify_coop_upgrade dazu (kein Clobbern, da dies einmalig beim _ready läuft).
func _coop_seed_powerups_from_player() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	var ids: Array = []
	for p in tree.get_nodes_in_group("player"):
		if not is_instance_valid(p):
			continue
		if not (p.has_method("_is_my_coop_player") and p._is_my_coop_player()):
			continue
		if p.has_method("get_coop_upgrade_manager"):
			var um = p.get_coop_upgrade_manager()
			if um and um.has_method("get_applied_upgrade_ids"):
				ids = um.get_applied_upgrade_ids()
		break
	# Reine Clients: lokaler Manager leer → host-gebroadcastete Carry-IDs nutzen.
	if ids.is_empty():
		ids = Array(CoopManager.get_acquired_mods())
	if ids.is_empty():
		return
	var by_id: Dictionary = {}
	for ud: UpgradeData in UpgradeRegistry.build_standard_pool():
		by_id[ud.upgrade_id] = ud
	for ud: UpgradeData in UpgradeRegistry.build_unique_pool():
		by_id[ud.upgrade_id] = ud
	for uid in ids:
		var key: StringName = uid if uid is StringName else StringName(uid)
		var ud: UpgradeData = by_id.get(key)
		if ud:
			add_powerup(ud.upgrade_name.to_upper(), int(ud.rarity) >= 5)


func _resolve_boss_phase_thresholds(boss: Node) -> Array[float]:
	var out: Array[float] = []
	if not is_instance_valid(boss):
		return out
	if boss.has_method("get_phase_thresholds"):
		var raw: Variant = boss.call("get_phase_thresholds")
		if raw is Array:
			for v: Variant in raw:
				var f := float(v)
				if f > 0.01 and f < 0.99:
					out.append(f)
			out.sort()
			out.reverse()
			return out
	var scr: Script = boss.get_script() as Script
	if scr != null:
		var cmap: Dictionary = scr.get_script_constant_map()
		for k in ["PHASE2_HP_PCT", "PHASE3_HP_PCT", "PHASE4_HP_PCT", "PHASE2_THRESHOLD", "PHASE3_THRESHOLD"]:
			if cmap.has(k):
				var fv := float(cmap[k])
				if fv > 0.01 and fv < 0.99 and not out.has(fv):
					out.append(fv)
	out.sort()
	out.reverse()
	return out


func _set_boss_phase_thresholds(thresholds: Array[float]) -> void:
	_boss_phase_thresholds = thresholds
	if is_instance_valid(_boss_ticks_overlay):
		_boss_ticks_overlay.queue_redraw()


func _on_boss_spawned(_boss: Node, max_hp: float, boss_name_str: String) -> void:
	# R3: Namen pro Boss-Instanz merken (für poll-basierte Mehr-Boss-Leisten).
	if is_instance_valid(_boss):
		_boss_names[_boss.get_instance_id()] = boss_name_str.to_upper()
	var thresholds := _resolve_boss_phase_thresholds(_boss)
	_set_boss_phase_thresholds(thresholds)
	# BUG-06: query actual phase count — bosses expose get_total_phases(); fallback to thresholds + 1.
	var total_phases := maxi(1, thresholds.size() + 1)
	if is_instance_valid(_boss) and _boss.has_method("get_total_phases"):
		total_phases = maxi(total_phases, int(_boss.get_total_phases()))
	set_boss(boss_name_str.to_upper(), max_hp, max_hp, 1, total_phases)
	## Sync Glitch-Layer mit dem neuen BossName-Text.
	if _glitch_b: _glitch_b.text = boss_name.text
	if _glitch_r: _glitch_r.text = boss_name.text
	## Glitch-Burst-Loop starten falls noch nicht aktiv und reduced-motion deaktiviert.
	if not (SettingsManager and SettingsManager.get_reduced_motion()):
		_glitch_burst_loop()


func _on_boss_hp_changed(current: float, max_hp: float) -> void:
	if not is_finite(current) or not is_finite(max_hp):
		return
	var safe_max := maxf(1.0, max_hp)
	var safe_cur := clampf(current, 0.0, safe_max)
	_boss_hp = safe_cur
	_boss_max_hp = safe_max
	boss_bar.max_value = _boss_max_hp
	boss_bar.value = safe_cur
	boss_hp_read.text = "%d / %d" % [int(ceil(safe_cur)), int(_boss_max_hp)]
	if not _boss_phase_thresholds.is_empty():
		var hp_pct := safe_cur / _boss_max_hp
		var live_phase := 1
		for t_val: float in _boss_phase_thresholds:
			if hp_pct <= t_val:
				live_phase += 1
		if live_phase != _boss_phase:
			_boss_phase = mini(live_phase, maxi(1, _boss_total_phases))
			_rebuild_phases()
	# R4-CPU-01 Review-Fix: dieser signal-getriebene Zeile-0-Write laeuft am Poll vorbei
	# und kann in Multi-Boss-Situationen den falschen Boss anzeigen (boss_hp_changed traegt
	# keine Identitaet; take_damage emittiert auch bei old==new, z.B. Hit auf 0-HP-Fragment).
	# Ohne Aenderung der (Count, HP-Summe)-Signatur wuerde das Gate die Korrektur dauerhaft
	# blocken (pre-Gate: 1 Frame) → Signatur invalidieren, naechster Poll rendert neu.
	_multi_boss_count_sig = -1
	if safe_cur <= 0.0:
		## Multi-Boss: erst verstecken, wenn wirklich kein Boss mehr lebt.
		if _alive_boss_count() == 0:
			_hide_boss_panel()
	elif not boss_panel.visible:
		## Reaktivierung: lebender Boss meldet HP, Panel wurde faelschlich versteckt.
		boss_panel.visible = true


## boss_died traegt keine Boss-Identitaet: in Multi-Boss-Situationen (Wellen-Overlap,
## Reorg-Mitose) darf der Tod EINES Bosses nicht die Leiste der Ueberlebenden verstecken.
func _on_boss_died() -> void:
	if _alive_boss_count() == 0:
		_hide_boss_panel()
		if PlayerQueryCache:
			var lp := PlayerQueryCache.get_local_player()
			if is_instance_valid(lp):
				LevelUpRing.spawn_burst(lp, "BOSS DOWN", Color("ffe066"), C_DANGER, 175.0)
	else:
		_update_multi_boss()


## Zaehlt lebende Bosse in der "boss"-Gruppe — der gerade sterbende Boss kann noch in
## der Gruppe sein (queue_free pending), daher zusaetzlich HP/Deletion pruefen.
func _alive_boss_count() -> int:
	var tree := get_tree()
	if tree == null:
		return 0
	var alive := 0
	for b in tree.get_nodes_in_group("boss"):
		if not is_instance_valid(b) or (b as Node).is_queued_for_deletion():
			continue
		var hc = (b as Node).get_node_or_null("HealthComponent")
		if hc and hc.current_hp <= 0.0:
			continue
		alive += 1
	return alive


# ════════════════════════════════════════════════════════════════════
# INTERNALS
# ════════════════════════════════════════════════════════════════════

func _hide_boss_panel() -> void:
	_glitch_loop_active = false
	_boss_hp = 0.0
	_boss_seen_alive = false
	_set_boss_phase_thresholds([])
	boss_panel.visible = false
	_clear_extra_rows()
	_boss_names.clear()


## R3: Bei 2+ Bossen in der "boss"-Gruppe poll-basiert eine HP-Leiste pro Boss rendern.
## Zeile 0 = statische Panel-Nodes (Boss[0]), Boss[1..] bekommen dynamische Zusatzzeilen.
## Stabil nach instance_id sortiert, damit Zeilen nicht pro Frame springen. Behebt das
## Flackern (beide Bosse feuern boss_hp_changed an dieselbe Leiste) + den fehlenden 2. Boss.
func _update_multi_boss() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if tree.get_node_count_in_group("boss") < 2:
		if not _extra_boss_rows.is_empty():
			_clear_extra_rows()
		# BUG-25: bleibt nach einem Multi-Boss-Tod genau EIN Boss uebrig, sendet der
		# u.U. kein boss_hp_changed mehr (Reorg-Fragmente _gen>0) → Zeile 0 poll-basiert
		# weiterfuehren. Nur bei HP-Aenderung rendern (R2-PERF-02-Stil, keine Allocs/Frame).
		if boss_panel.visible:
			for b in tree.get_nodes_in_group("boss"):
				if is_instance_valid(b):
					var solo_hc = (b as Node).get_node_or_null("HealthComponent")
					if solo_hc and (solo_hc.current_hp != _boss_hp or maxf(1.0, solo_hc.max_hp) != _boss_max_hp):
						_update_primary_boss_row(b)
					break
		return
	var bosses: Array = []
	var hp_sum := 0.0
	for b in tree.get_nodes_in_group("boss"):
		if is_instance_valid(b):
			var hc = (b as Node).get_node_or_null("HealthComponent")
			if hc != null:
				bosses.append(b)
				if is_finite(hc.current_hp):
					hp_sum += hc.current_hp
	if bosses.size() < 2:
		_clear_extra_rows()
		return
	# R4-CPU-01: sort_custom + String-Formatierung nur bei geaenderter Wert-Signatur
	# (Count ODER HP-Summe). Der bosses-Aufbau oben bleibt jedes Frame (GroupManager
	# hat kein Change-Flag); _clear_extra_rows() invalidiert die Signatur.
	if bosses.size() == _multi_boss_count_sig and hp_sum == _multi_boss_hp_sig:
		return
	_multi_boss_count_sig = bosses.size()
	_multi_boss_hp_sig = hp_sum
	bosses.sort_custom(func(a: Node, c: Node) -> bool: return a.get_instance_id() < c.get_instance_id())

	boss_panel.visible = true
	_boss_seen_alive = true
	# Zeile 0 → bosses[0] über die bestehenden statischen Nodes.
	_update_primary_boss_row(bosses[0])

	# Zeilen 1..N → dynamische Zusatzzeilen.
	var extra: Array = bosses.slice(1)
	while _extra_boss_rows.size() > extra.size():
		var row: Dictionary = _extra_boss_rows.pop_back()
		if is_instance_valid(row["root"]):
			(row["root"] as Node).queue_free()
	while _extra_boss_rows.size() < extra.size():
		_extra_boss_rows.append(_make_extra_boss_row())
	for i in extra.size():
		var b: Node = extra[i]
		var row: Dictionary = _extra_boss_rows[i]
		var hc = b.get_node_or_null("HealthComponent")
		(row["name"] as Label).text = "▼ %s ▼" % String(_boss_names.get(b.get_instance_id(), "BOSS"))
		if hc and is_finite(hc.current_hp) and is_finite(hc.max_hp):
			var rmax := maxf(1.0, hc.max_hp)
			var rcur := clampf(hc.current_hp, 0.0, rmax)
			(row["bar"] as ProgressBar).max_value = rmax
			(row["bar"] as ProgressBar).value = rcur
			(row["hp"] as Label).text = "%d / %d" % [int(ceil(rcur)), int(rmax)]


## Zeile 0 (statische Panel-Nodes) aus dem HealthComponent eines Bosses befuellen.
func _update_primary_boss_row(boss: Node) -> void:
	var hc = boss.get_node_or_null("HealthComponent")
	if hc and is_finite(hc.current_hp) and is_finite(hc.max_hp):
		var safe_max := maxf(1.0, hc.max_hp)
		var safe_cur := clampf(hc.current_hp, 0.0, safe_max)
		_boss_hp = safe_cur
		_boss_max_hp = safe_max
		boss_bar.max_value = _boss_max_hp
		boss_bar.value = safe_cur
		boss_hp_read.text = "%d / %d" % [int(ceil(safe_cur)), int(_boss_max_hp)]
	var nm := "▼ %s ▼" % String(_boss_names.get(boss.get_instance_id(), "BOSS"))
	if boss_name.text != nm:
		boss_name.text = nm


## Baut eine kompakte Zusatz-Boss-Zeile (Name + roter Balken + HP-Text) unter dem Boss-Panel.
func _make_extra_boss_row() -> Dictionary:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	var nm := Label.new()
	nm.add_theme_color_override("font_color", Color.WHITE)
	nm.add_theme_color_override("font_outline_color", C_DANGER)
	nm.add_theme_constant_override("outline_size", 4)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 10)
	bar.show_percentage = false
	bar.modulate = C_DANGER
	var hp := Label.new()
	hp.add_theme_color_override("font_color", C_DANGER)
	hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(nm)
	vb.add_child(bar)
	vb.add_child(hp)
	(boss_panel.get_node("VB") as Node).add_child(vb)
	return {"root": vb, "name": nm, "bar": bar, "hp": hp}


func _clear_extra_rows() -> void:
	for row in _extra_boss_rows:
		if is_instance_valid(row["root"]):
			(row["root"] as Node).queue_free()
	_extra_boss_rows.clear()
	# R4-CPU-01: Signatur invalidieren — naechster Multi-Boss-Frame rendert garantiert neu.
	_multi_boss_count_sig = -1
	_multi_boss_hp_sig = -1.0


## Stats-Chips (Elapsed/Kills/Combo/NextBoss) — pro Chip ein farbiger Links-Akzent
## der zur V-Label-Farbe passt (Cyan/Grün/Magenta/Amber) mit sanftem Glow-Shadow.
## Numbers bekommen leichten Glow (1.25× HDR), Labels bleiben gedämpft.
const _CHIP_ACCENTS: Dictionary = {
	"Elapsed":  Color(0.152, 0.898, 1.0,  1.0),  # cyan
	"Kills":    Color(0.239, 1.0,   0.69, 1.0),  # green (OK)
	"Scrap":    Color(1.0,   0.78,  0.25, 1.0),  # amber/orange
	"Combo":    Color(1.0,   0.168, 0.839, 1.0),  # magenta (PRIMARY)
	"NextBoss": Color(1.0,   0.812, 0.227, 1.0),  # amber (WARN)
}


func _style_stats_chips() -> void:
	for chip_name in _CHIP_ACCENTS.keys():
		var chip: Node = get_node_or_null("Root/StatsRow/%s" % chip_name)
		if not chip:
			continue
		var vb: Node = chip.get_node_or_null("VB")
		if not vb:
			continue
		var accent: Color = _CHIP_ACCENTS[chip_name]
		var l: Label = vb.get_node_or_null("L") as Label
		var v: Label = vb.get_node_or_null("V") as Label
		var s: Label = vb.get_node_or_null("S") as Label
		if l:
			l.add_theme_font_override("font", _ORBITRON)
			l.add_theme_font_size_override("font_size", 11)
			l.add_theme_constant_override("outline_size", 0)
			l.add_theme_color_override("font_color", C_INK_DIM)
		if v:
			v.add_theme_font_override("font", _MONO)
			v.add_theme_font_size_override("font_size", 30)
			## Number-Farbe = Akzentfarbe + dezenter Glow.
			v.add_theme_color_override("font_color", accent)
			v.modulate = Color.WHITE * GLOW_DIGIT
		if s:
			s.add_theme_font_override("font", _RAJDHANI)
			s.add_theme_font_size_override("font_size", 10)
			s.add_theme_color_override("font_color", C_INK_DIM)
		if vb is VBoxContainer:
			(vb as VBoxContainer).add_theme_constant_override("separation", 2)
		if chip is PanelContainer:
			var sbf := StyleBoxFlat.new()
			sbf.bg_color = Color(0.02, 0.035, 0.078, 0.78)
			sbf.border_width_left = 4
			sbf.border_width_top = 0
			sbf.border_width_right = 0
			sbf.border_width_bottom = 0
			sbf.border_color = accent
			sbf.shadow_color = Color(accent.r, accent.g, accent.b, 0.22)
			sbf.shadow_size = 8
			sbf.content_margin_left = 18
			sbf.content_margin_right = 20
			sbf.content_margin_top = 10
			sbf.content_margin_bottom = 11
			(chip as PanelContainer).add_theme_stylebox_override("panel", sbf)
		if chip is Control:
			(chip as Control).size_flags_horizontal = Control.SIZE_FILL | Control.SIZE_EXPAND


## Acquired-Mods Panel: transparent + randlos.
func _style_powerups_panel() -> void:
	if not powerups_panel:
		return
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 8.0
	empty.content_margin_right = 8.0
	empty.content_margin_top = 6.0
	empty.content_margin_bottom = 6.0
	powerups_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	powerups_panel.custom_minimum_size.y = 36.0
	powerups_panel.add_theme_stylebox_override("panel", empty)


## Neon-Glow-Shader auf die wichtigsten Labels (Boss-Name + Level-Num im Diamond).
## Andere Labels bekommen keinen Shader — würde bei kleinen Schriftgrößen überstrahlen.
func _apply_neon_glow_to_headers() -> void:
	## Größerer Radius, deutlich niedrigere Intensität — weicher leuchtender Halo
	## statt scharfem Hot-Spot. Boss-Name darf etwas weiter strahlen als Level-Num.
	_apply_neon(boss_name, C_DANGER, 10.0, 1.6)
	_apply_neon(level_num, C_LVL_GREEN, 10.0, 1.6)


func _style_level_badge() -> void:
	if not level_num or not level_diamond:
		return
	level_num.add_theme_font_override("font", _ICELAND)
	level_num.add_theme_font_size_override("font_size", 30)
	level_num.add_theme_color_override("font_color", Color.WHITE)
	level_num.add_theme_color_override("font_outline_color", Color(C_LVL_GREEN.r, C_LVL_GREEN.g, C_LVL_GREEN.b, 0.9))
	level_num.add_theme_constant_override("outline_size", 5)
	## Label auf gesamten Diamond ausdehnen damit die Zahl sauber zentriert ist
	level_num.set_anchors_preset(Control.PRESET_FULL_RECT)
	level_num.offset_left   = 0.0
	level_num.offset_top    = 0.0
	level_num.offset_right  = 0.0
	level_num.offset_bottom = 0.0
	level_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_num.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	level_num.modulate = Color.WHITE * 1.5


func _apply_neon(lbl: Label, glow_color: Color, size: float, intensity: float) -> void:
	if not lbl:
		return
	var mat := ShaderMaterial.new()
	mat.shader = _NEON_GLOW_SHADER
	mat.set_shader_parameter("glow_color", glow_color)
	mat.set_shader_parameter("glow_size", size)
	mat.set_shader_parameter("glow_intensity", intensity)
	lbl.material = mat


## Richtungsindikatoren: zeigt Pfeile am Bildschirmrand zu Bossen (rot) und
## nahen Gegnern (gelb) wenn sie außerhalb des sichtbaren Bereichs sind.
const _BossIndicatorScript := preload("res://scripts/ui/boss_indicator.gd")

func _spawn_direction_indicators() -> void:
	var overlay := _DirectionIndicators.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay)

	var boss_ind: Control = _BossIndicatorScript.new()
	boss_ind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_ind)


## Off-screen-Arrows: pro Frame, schauen wir Boss + nächste Enemies und zeichnen
## an der Bildschirm-Kante einen Pfeil in ihre Richtung (nur wenn off-screen).
class _DirectionIndicators extends Control:
	const EDGE_INSET: float = 72.0       ## Abstand Pfeil vom Bildschirmrand
	const ARROW_LEN: float = 26.0
	const ARROW_WIDTH: float = 10.0
	const MAX_ENEMY_ARROWS: int = 6      ## Performance-Cap
	const ENEMY_PROXIMITY_CAP: float = 1400.0   ## Nur Enemies in Reichweite zeigen
	const ENEMY_PROXIMITY_CAP_SQ: float = ENEMY_PROXIMITY_CAP * ENEMY_PROXIMITY_CAP
	const ENEMY_COLOR := Color(1.0, 0.812, 0.227, 0.85)
	const OUTLINE_COLOR := Color(0.0, 0.0, 0.0, 0.6)

	var _redraw_tick: int = 0
	var _candidates: Array[Node2D] = []
	var _dists_sq: PackedFloat32Array = PackedFloat32Array()
	## Single-draw-call triangle batcher: up to MAX_ENEMY_ARROWS * 2 triangles (outline + fill).
	var _tri_pts: PackedVector2Array = PackedVector2Array()
	var _tri_cols: PackedColorArray = PackedColorArray()
	var _tri_idx: PackedInt32Array = PackedInt32Array()
	var _tri_vc: int = 0
	var _had_enemies: bool = false

	func _init() -> void:
		var max_v := MAX_ENEMY_ARROWS * 6
		_tri_pts.resize(max_v)
		_tri_cols.resize(max_v)
		_tri_idx.resize(max_v)
		for i in max_v:
			_tri_idx[i] = i

	func _ready() -> void:
		set_process(true)

	func _process(_delta: float) -> void:
		# Redraw every 3rd frame — off-screen direction arrows don't need 60fps precision
		_redraw_tick += 1
		if _redraw_tick >= 3:
			_redraw_tick = 0
			var has_enemies := not EnemyQueryCache.get_enemy_nodes_2d().is_empty()
			if has_enemies or _had_enemies:
				_had_enemies = has_enemies
				queue_redraw()

	func _draw() -> void:
		var cam: Camera2D = get_viewport().get_camera_2d()
		if not cam:
			return
		var vp_size := get_viewport_rect().size
		var cam_center := cam.get_screen_center_position()
		var view_half := vp_size * 0.5 / cam.zoom
		var view_rect := Rect2(cam_center - view_half, view_half * 2.0)

		_draw_enemy_arrows(cam_center, view_rect, vp_size)

	func _draw_enemy_arrows(player_pos: Vector2, view_rect: Rect2, vp_size: Vector2) -> void:
		var enemies := EnemyQueryCache.get_enemy_nodes_2d()
		var positions := EnemyQueryCache.get_enemy_positions()
		var n_count := mini(enemies.size(), positions.size())
		var has_bosses := get_tree().get_node_count_in_group(&"boss") > 0
		var px := player_pos.x
		var py := player_pos.y
		var vx0 := view_rect.position.x
		var vy0 := view_rect.position.y
		var vx1 := vx0 + view_rect.size.x
		var vy1 := vy0 + view_rect.size.y
		_candidates.clear()
		_dists_sq.clear()
		for idx in n_count:
			var npos := positions[idx]
			var nx := npos.x
			var ny := npos.y
			var dx := nx - px
			if dx > ENEMY_PROXIMITY_CAP or dx < -ENEMY_PROXIMITY_CAP:
				continue
			var dy := ny - py
			if dy > ENEMY_PROXIMITY_CAP or dy < -ENEMY_PROXIMITY_CAP:
				continue
			var dsq := dx * dx + dy * dy
			if dsq > ENEMY_PROXIMITY_CAP_SQ:
				continue
			if nx >= vx0 and nx <= vx1 and ny >= vy0 and ny <= vy1:
				continue  ## on-screen → kein Arrow nötig
			var n := enemies[idx]
			if not is_instance_valid(n):
				continue
			if has_bosses and n.is_in_group(&"boss"):
				continue  ## Bosse werden separat gezeichnet
			_candidates.append(n)
			_dists_sq.append(dsq)
		## Partial-Selection: nur die MAX_ENEMY_ARROWS nächsten werden gebraucht.
		var count := _candidates.size()
		var arrow_count := mini(count, MAX_ENEMY_ARROWS)
		_tri_vc = 0
		for i in arrow_count:
			var min_idx := i
			var min_d := _dists_sq[i]
			for j in range(i + 1, count):
				var dj := _dists_sq[j]
				if dj < min_d:
					min_d = dj
					min_idx = j
			if min_idx != i:
				var tmp_n := _candidates[i]
				_candidates[i] = _candidates[min_idx]
				_candidates[min_idx] = tmp_n
				_dists_sq[min_idx] = _dists_sq[i]
				_dists_sq[i] = min_d
			_draw_arrow_to(_candidates[i], player_pos, view_rect, vp_size,
				ENEMY_COLOR, ARROW_LEN, ARROW_WIDTH)
		if _tri_vc > 0:
			RenderingServer.canvas_item_add_triangle_array(
				get_canvas_item(),
				_tri_idx.slice(0, _tri_vc),
				_tri_pts.slice(0, _tri_vc),
				_tri_cols.slice(0, _tri_vc)
			)

	func _draw_arrow_to(target: Node2D, player_pos: Vector2, view_rect: Rect2,
			vp_size: Vector2, col: Color, arrow_len: float, arrow_w: float) -> void:
		if _tri_vc + 6 > _tri_pts.size():
			return
		var tpos := target.global_position
		if view_rect.has_point(tpos):
			return
		var dir: Vector2 = (tpos - player_pos).normalized()
		if dir == Vector2.ZERO:
			return
		var cx: float = vp_size.x * 0.5
		var cy: float = vp_size.y * 0.5
		var half_w: float = cx - EDGE_INSET
		var half_h: float = cy - EDGE_INSET
		var sx: float = INF if is_zero_approx(dir.x) else absf(half_w / dir.x)
		var sy: float = INF if is_zero_approx(dir.y) else absf(half_h / dir.y)
		var s: float = minf(sx, sy)
		var tip := Vector2(cx + dir.x * s, cy + dir.y * s)
		# Keep enemy arrows clear of HUD corners (StatsRow, Minimap, RightCluster, BossPanel, Portrait/WeaponsStrip).
		var tree := get_tree()
		if tree != null:
			var mm: Node = tree.get_first_node_in_group("wrap_minimap")
			if is_instance_valid(mm) and mm.has_method("get_hud_rect"):
				var mm_rect: Rect2 = (mm.call("get_hud_rect") as Rect2).grow(18.0)
				if mm_rect.has_point(tip):
					if tip.x >= vp_size.x - EDGE_INSET - 24.0:
						tip.y = maxf(tip.y, mm_rect.end.y + 12.0)
					else:
						tip.x = minf(tip.x, mm_rect.position.x - 14.0)
			var hud_node: Node = get_parent().get_parent() if get_parent() != null else null
			if hud_node != null:
				var sr := hud_node.get_node_or_null("Root/StatsRow") as Control
				if is_instance_valid(sr) and sr.visible:
					var sr_rect := sr.get_global_rect().grow(18.0)
					if sr_rect.has_point(tip):
						if tip.x >= vp_size.x - EDGE_INSET - 24.0:
							tip.y = maxf(tip.y, sr_rect.end.y + 14.0)
						else:
							tip.x = minf(tip.x, sr_rect.position.x - 18.0)
				var rc := hud_node.get_node_or_null("Root/RightCluster") as Control
				if is_instance_valid(rc) and rc.visible:
					var rc_rect := rc.get_global_rect().grow(14.0)
					if rc_rect.has_point(tip):
						tip.x = minf(tip.x, rc_rect.position.x - 14.0)
				var bp := hud_node.get("boss_panel") as Control
				if is_instance_valid(bp) and bp.visible:
					var bp_rect := bp.get_global_rect().grow(16.0)
					if bp_rect.has_point(tip):
						tip.y = bp_rect.end.y + 16.0
		if tip.x < 475.0 and tip.y > vp_size.y - 258.0:
			tip.y = minf(tip.y, vp_size.y - 268.0)
		var back: Vector2 = tip - dir * arrow_len
		var perp := Vector2(-dir.y, dir.x)
		var side: Vector2 = perp * (arrow_w * 0.5)
		# Crisp dark outline triangle slightly expanded behind the colored fill triangle.
		var o_tip := tip + dir * 2.4
		var o_back := back - dir * 1.8
		var o_side := perp * (arrow_w * 0.5 + 2.2)
		var b := _tri_vc
		_tri_pts[b] = o_tip
		_tri_pts[b + 1] = o_back + o_side
		_tri_pts[b + 2] = o_back - o_side
		_tri_cols[b] = OUTLINE_COLOR
		_tri_cols[b + 1] = OUTLINE_COLOR
		_tri_cols[b + 2] = OUTLINE_COLOR
		_tri_pts[b + 3] = tip
		_tri_pts[b + 4] = back + side
		_tri_pts[b + 5] = back - side
		_tri_cols[b + 3] = col
		_tri_cols[b + 4] = col
		_tri_cols[b + 5] = col
		_tri_vc = b + 6


## HDR-Modulate auf alle wichtigen Labels — sorgt dafür dass Bloom/Glow im
## WorldEnvironment greift (Werte > 1.0 werden geblurrt = Neon-Look).
func _apply_neon_to_labels() -> void:
	## HP-Bar Readout (rot) und XP-Bar Readout (cyan) — Digit-Multiplikator
	if hp_read:
		hp_read.modulate = Color.WHITE * GLOW_DIGIT
	if xp_read:
		xp_read.modulate = Color.WHITE * GLOW_DIGIT
	if level_num:
		level_num.modulate = Color.WHITE * 1.6
	## Boss-HP-Readout
	if boss_hp_read:
		boss_hp_read.modulate = Color.WHITE * GLOW_DIGIT
	## Powerups-Count + Stats-Chip-Werte (V-Labels) — bekommen GLOW_DIGIT
	if powerups_count:
		powerups_count.modulate = Color.WHITE * GLOW_DIGIT
	for chip_name in ["Elapsed", "Kills", "Scrap", "Combo", "NextBoss"]:
		var v: Label = get_node_or_null("Root/StatsRow/%s/VB/V" % chip_name) as Label
		if v:
			v.modulate = Color.WHITE * GLOW_DIGIT


## Boss-ProgressBar bekommt roten Fill (sb_bar_fill_boss) statt des Theme-Defaults (grüner HP-Fill).
func _style_boss_bar() -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.143, 0.299, 1)
	fill.corner_radius_top_left = 3
	fill.corner_radius_top_right = 3
	fill.corner_radius_bottom_right = 3
	fill.corner_radius_bottom_left = 3
	fill.anti_aliasing_size = 8.0
	fill.shadow_color = Color(1, 0.168, 0.352, 0.20)
	fill.shadow_size = 14
	boss_bar.add_theme_stylebox_override("fill", fill)
	boss_bar.self_modulate = neon(C_DANGER, GLOW_BAR)
	_boss_ticks_overlay = Control.new()
	_boss_ticks_overlay.name = "BossPhaseTicks"
	_boss_ticks_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_ticks_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_ticks_overlay.draw.connect(_draw_boss_phase_ticks)
	boss_bar.add_child(_boss_ticks_overlay)


func _draw_boss_phase_ticks() -> void:
	if not is_instance_valid(_boss_ticks_overlay) or _boss_phase_thresholds.is_empty():
		return
	var sz := _boss_ticks_overlay.size
	if sz.x <= 4.0 or sz.y <= 0.0:
		return
	for t_val: float in _boss_phase_thresholds:
		var x := clampf(sz.x * t_val, 3.0, sz.x - 3.0)
		_boss_ticks_overlay.draw_rect(Rect2(x - 2.0, -2.0, 4.0, sz.y + 4.0), Color(0.02, 0.01, 0.03, 0.94))
		_boss_ticks_overlay.draw_rect(Rect2(x - 0.75, -1.0, 1.5, sz.y + 2.0), Color(1.0, 0.96, 0.88, 0.96))


## Boss-Name als 3-Label-RGB-Glitch (Cyan + Magenta zueinander versetzt) wenn Boss aktiv.
## Nicht-Boss: nur Standard-Modulate.
var _glitch_b: Label = null
var _glitch_r: Label = null
var _glitch_loop_active: bool = false


func _apply_glitch_to_boss_name() -> void:
	if not boss_name:
		return
	boss_name.add_theme_font_override("font", _ORBITRON)
	boss_name.add_theme_font_size_override("font_size", 18)
	boss_name.add_theme_constant_override("outline_size", 2)
	## Klone als Kinder von boss_name — kein HBoxContainer-Layout-Konflikt.
	_glitch_b = _make_glitch_clone(boss_name, Color(C_SECONDARY.r, C_SECONDARY.g, C_SECONDARY.b, 0.55), Vector2(-1.5, 0))
	_glitch_r = _make_glitch_clone(boss_name, Color(C_PRIMARY.r, C_PRIMARY.g, C_PRIMARY.b, 0.55), Vector2(1.5, 0))
	boss_name.add_child(_glitch_b)
	boss_name.add_child(_glitch_r)
	var reduced := SettingsManager != null and SettingsManager.get_reduced_motion()
	_glitch_b.visible = not reduced
	_glitch_r.visible = not reduced
	## Original-BossName crisp lesbar über dem Glitch-Halo.
	boss_name.modulate = Color.WHITE * 1.15
	boss_name.add_theme_color_override("font_color", Color("ffe6ec"))


func _on_reduced_motion_changed(enabled: bool) -> void:
	if enabled and is_instance_valid(_streak_panel):
		_streak_panel.modulate.a = 1.0
	if enabled and is_instance_valid(_low_hp_vignette):
		_low_hp_vignette.modulate.a = 0.70
	if enabled and is_instance_valid(hp_bar):
		if _hp_bar_tween == null or not _hp_bar_tween.is_valid() or not _hp_bar_tween.is_running():
			hp_bar.modulate = Color.WHITE
	if is_instance_valid(_glitch_b):
		_glitch_b.visible = not enabled
		_glitch_b.position = Vector2(-1.5, 0)
		_glitch_b.visible_ratio = 1.0
	if is_instance_valid(_glitch_r):
		_glitch_r.visible = not enabled
		_glitch_r.position = Vector2(1.5, 0)
		_glitch_r.visible_ratio = 1.0
	if enabled:
		_glitch_loop_active = false
	elif is_instance_valid(boss_panel) and boss_panel.visible and not _glitch_loop_active:
		_glitch_burst_loop()


func _make_glitch_clone(orig: Label, tint: Color, pos_offset: Vector2) -> Label:
	var lbl := Label.new()
	lbl.text = orig.text
	lbl.add_theme_font_override("font", _ORBITRON)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", tint)
	lbl.modulate = Color.WHITE * 1.05
	lbl.position = pos_offset
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Additive Blend — Cyan + Magenta blenden sich auf hellem BG zu Weiß.
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lbl.material = mat
	return lbl


## Glitch-Burst-Loop für BossName — Random-Versatz alle 1.8-3.2s.
func _glitch_burst_loop() -> void:
	if _glitch_loop_active or not _glitch_b or not _glitch_r:
		return
	_glitch_loop_active = true
	while is_instance_valid(self) and is_inside_tree() and _glitch_loop_active:
		if SettingsManager and SettingsManager.get_reduced_motion():
			break
		await get_tree().create_timer(randf_range(1.8, 3.2)).timeout
		if not is_instance_valid(self) or not is_inside_tree() or not _glitch_loop_active:
			break
		if SettingsManager and SettingsManager.get_reduced_motion():
			break
		if not is_instance_valid(_glitch_b) or not is_instance_valid(_glitch_r) or not is_instance_valid(boss_panel) or not boss_panel.visible:
			continue
		for i in range(randi_range(3, 5)):
			if not is_instance_valid(self) or not is_inside_tree() or not _glitch_loop_active:
				break
			if SettingsManager and SettingsManager.get_reduced_motion():
				break
			if not is_instance_valid(_glitch_b) or not is_instance_valid(_glitch_r):
				break
			var jx: int = randi_range(-4, 4)
			var jy: int = randi_range(-1, 1)
			_glitch_b.position = Vector2(-2 + jx, jy)
			_glitch_r.position = Vector2( 2 - jx, -jy)
			_glitch_b.visible_ratio = randf_range(0.3, 1.0)
			_glitch_r.visible_ratio = randf_range(0.3, 1.0)
			await get_tree().create_timer(0.04).timeout
			if not is_instance_valid(self) or not is_inside_tree():
				return
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if is_instance_valid(_glitch_b):
			_glitch_b.position = Vector2(-2, 0)
			_glitch_b.visible_ratio = 1.0
		if is_instance_valid(_glitch_r):
			_glitch_r.position = Vector2( 2, 0)
			_glitch_r.visible_ratio = 1.0
	if is_instance_valid(self):
		_glitch_loop_active = false


## Corner-Bracket Custom-Drawer: 4 L-Striche an den Ecken eines Panels.
class _CornerBrackets extends Control:
	var bracket_color: Color = Color(1, 1, 1, 1)
	const BRACKET_SIZE: float = 14.0
	const THICKNESS: float = 2.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		queue_redraw()
	func _draw() -> void:
		var s := BRACKET_SIZE
		var t := THICKNESS
		var sz := size
		var c := bracket_color
		# Top-Left
		draw_rect(Rect2(0, 0, s, t), c)
		draw_rect(Rect2(0, 0, t, s), c)
		# Top-Right
		draw_rect(Rect2(sz.x - s, 0, s, t), c)
		draw_rect(Rect2(sz.x - t, 0, t, s), c)
		# Bottom-Left
		draw_rect(Rect2(0, sz.y - t, s, t), c)
		draw_rect(Rect2(0, sz.y - s, t, s), c)
		# Bottom-Right
		draw_rect(Rect2(sz.x - s, sz.y - t, s, t), c)
		draw_rect(Rect2(sz.x - t, sz.y - s, t, s), c)


## Setzt Corner-Brackets auf BossPanel + PowerupsPanel.
func _spawn_corner_brackets_on_panels() -> void:
	for path in ["Root/BossPanel", "Root/RightCluster/PowerupsPanel"]:
		var panel: Control = get_node_or_null(path) as Control
		if not panel:
			continue
		var br := _CornerBrackets.new()
		br.bracket_color = neon(C_SECONDARY, GLOW_FRAME)
		br.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel.add_child(br)


## WorldEnvironment einmalig in den Scene-Tree-Root einhängen — Glow/Bloom-Postprocess
## greift global (Forward+ Renderer + HDR 2D vorausgesetzt). Singleton-Verhalten.
func _spawn_world_environment() -> void:
	if get_tree().root.get_node_or_null("MMCWorldEnvironment"):
		return
	var we := WorldEnvironment.new()
	we.name = "MMCWorldEnvironment"
	we.environment = _MMC_ENVIRONMENT
	get_tree().root.add_child.call_deferred(we)


## Haze-Overlay: weicher Magenta-ColorRect mit Add-Blend, Atmungs-Tween (4.5s sin).
func _spawn_haze_overlay() -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	if get_tree().root.get_node_or_null("MMCHazeLayer"):
		return
	var canvas_layer := CanvasLayer.new()
	canvas_layer.name = "MMCHazeLayer"
	canvas_layer.layer = 90
	canvas_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var haze := ColorRect.new()
	haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	haze.color = Color(0.6, 0.05, 0.4, 0.08)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	haze.material = mat
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(haze)
	get_tree().root.add_child.call_deferred(canvas_layer)
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	## Atmung — eingehängt nach add_child via Timer (Tween benötigt parented Node).
	get_tree().create_timer(0.1).timeout.connect(func():
		if is_instance_valid(haze) and haze.is_inside_tree() and not (SettingsManager and SettingsManager.get_reduced_motion()):
			var tw := haze.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			tw.tween_property(haze, "color:a", 0.14, 4.5)
			tw.tween_property(haze, "color:a", 0.06, 4.5))


## Sweep-Line: 2px-cyan Linie wandert in 9s von oben nach unten.
func _spawn_sweep_line() -> void:
	if SettingsManager and (SettingsManager.get_reduced_motion() or SettingsManager.vfx_disabled()):
		return
	if get_tree().root.get_node_or_null("MMCSweepLayer"):
		return
	var canvas_layer := CanvasLayer.new()
	canvas_layer.name = "MMCSweepLayer"
	canvas_layer.layer = 91
	canvas_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var sweep := ColorRect.new()
	sweep.color = Color(0.153, 0.898, 1.0, 0.45)
	sweep.modulate = Color.WHITE * 2.0
	sweep.custom_minimum_size = Vector2(0, 2)
	sweep.size = Vector2(get_viewport().get_visible_rect().size.x, 2)
	sweep.anchor_right = 1.0
	sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(sweep)
	get_tree().root.add_child.call_deferred(canvas_layer)
	get_tree().create_timer(0.1).timeout.connect(func():
		if is_instance_valid(sweep) and sweep.is_inside_tree() and not (SettingsManager and SettingsManager.get_reduced_motion()):
			var vp := sweep.get_viewport()
			if vp:
				var vp_h: float = vp.get_visible_rect().size.y
				var tw := sweep.create_tween().set_loops()
				tw.tween_property(sweep, "position:y", vp_h, 9.0).from(-4.0))


## CRT-Overlay: eine CanvasLayer mit hoher Layer-Nummer, die als Full-Screen-Pass
## über dem gesamten HUD/Spielfeld liegt. Scanlines + RGB-Split + Vignette + Flicker.
func _spawn_crt_overlay() -> void:
	var existing := get_tree().root.get_node_or_null("MMCCrtOverlay")
	if existing:
		return  ## Nur ein Overlay — auch wenn mehrere Arenen durchlaufen werden.
	var canvas_layer := CanvasLayer.new()
	canvas_layer.name = "MMCCrtOverlay"
	canvas_layer.layer = 100
	canvas_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = _CRT_OVERLAY_SHADER
	## Werte aus dem Web-Parität-Brief (CLAUDE_CODE_HUD_PARITY.md §4).
	mat.set_shader_parameter("scanline_strength", 0.07)   # halbiert vs. Doku (User-Request: weniger aggressiv)
	mat.set_shader_parameter("scanline_density", 720.0)
	mat.set_shader_parameter("scanline_speed", 35.0)      # animiert!
	mat.set_shader_parameter("chromatic_offset", 0.0018)
	mat.set_shader_parameter("vignette_strength", 0.85)
	mat.set_shader_parameter("vignette_inner", 0.42)
	mat.set_shader_parameter("flicker_strength", 0.025)
	mat.set_shader_parameter("haze_color", Color(0.45, 0.05, 0.35, 1.0))
	mat.set_shader_parameter("haze_strength", 0.22)
	rect.material = mat
	canvas_layer.add_child(rect)
	get_tree().root.add_child.call_deferred(canvas_layer)


func _fmt_time(ms: int) -> String:
	var s: int = int(floor(ms / 1000.0))
	@warning_ignore("integer_division")
	return "%02d:%02d" % [s / 60, s % 60]


func _rebuild_phases() -> void:
	for c in phases.get_children():
		c.queue_free()
	for i in _boss_total_phases:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(14, 6)
		pip.color = C_DANGER if i < _boss_phase else Color(0.3, 0.05, 0.1, 0.4)
		phases.add_child(pip)


func _rebuild_powerups() -> void:
	for c in powerups_list.get_children():
		c.queue_free()
	for p in _powerups:
		powerups_list.add_child(_make_powerup_row(p))
	powerups_count.text = "%02d" % _powerups.size()


func _make_powerup_row(p: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var icon := Panel.new()
	icon.custom_minimum_size = Vector2(20, 20)
	var icon_style := StyleBoxFlat.new()
	icon_style.bg_color = Color(1.0, 0.17, 0.84, 0.12) if p.rare else Color(0.15, 0.9, 1.0, 0.12)
	icon_style.border_color = C_PRIMARY if p.rare else C_SECONDARY
	icon_style.set_border_width_all(1)
	icon.add_theme_stylebox_override("panel", icon_style)
	row.add_child(icon)

	## Größere, fettere Schrift damit die Liste auch in Hektik gut lesbar bleibt.
	## Orbitron-Bold = same family wie die anderen HUD-Headers → konsistent.
	var name_label := Label.new()
	name_label.text = p.name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_color_override("font_color", C_INK)
	name_label.add_theme_font_override("font", _ORBITRON)
	name_label.add_theme_font_size_override("font_size", 17)
	row.add_child(name_label)

	var rank_label := Label.new()
	rank_label.text = p.rank
	var rank_col := C_INK_DIM
	match p.rank:
		"II":  rank_col = C_SECONDARY
		"III": rank_col = C_PRIMARY
		"MAX": rank_col = C_WARN
	rank_label.add_theme_color_override("font_color", rank_col)
	rank_label.add_theme_font_override("font", _ORBITRON)
	rank_label.add_theme_font_size_override("font_size", 17)
	row.add_child(rank_label)

	return row


func _draw_level_diamond() -> void:
	var size: Vector2 = level_diamond.size
	var cx: float = size.x / 2.0
	var cy: float = size.y / 2.0
	var r: float = minf(size.x, size.y) / 2.0 - 2.0
	var pts := PackedVector2Array([
		Vector2(cx, cy - r),
		Vector2(cx + r, cy),
		Vector2(cx, cy + r),
		Vector2(cx - r, cy),
		Vector2(cx, cy - r),
	])
	level_diamond.draw_colored_polygon(pts, Color(C_LVL_GREEN.r, C_LVL_GREEN.g, C_LVL_GREEN.b, 0.12))
	level_diamond.draw_polyline(pts, C_LVL_GREEN, 2.5, true)
	var ri: float = r - 10.0
	var ipts := PackedVector2Array([
		Vector2(cx, cy - ri),
		Vector2(cx + ri, cy),
		Vector2(cx, cy + ri),
		Vector2(cx - ri, cy),
		Vector2(cx, cy - ri),
	])
	level_diamond.draw_polyline(ipts, Color(C_LVL_GREEN.r, C_LVL_GREEN.g, C_LVL_GREEN.b, 0.45), 1.0, true)
	var pip_size := Vector2(5, 5)
	for pt in [Vector2(cx, cy - r + 4), Vector2(cx, cy + r - 4), Vector2(cx - r + 4, cy), Vector2(cx + r - 4, cy)]:
		level_diamond.draw_rect(Rect2(pt - pip_size / 2, pip_size), C_LVL_GREEN)


# ── FX ─────────────────────────────────────────────────────────────
func _shake() -> void:
	if SettingsManager and (SettingsManager.get_reduced_motion() or not SettingsManager.get_screen_shake()):
		return
	if _shake_tween:
		_shake_tween.kill()
	_shake_tween = create_tween()
	for i in 4:
		_shake_tween.tween_property(root, "position", _root_base_pos + Vector2(randf_range(-3, 3), randf_range(-3, 3)), 0.03)
	_shake_tween.tween_property(root, "position", _root_base_pos, 0.05)


func _flash_level() -> void:
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	if _level_flash_tween and _level_flash_tween.is_valid():
		_level_flash_tween.kill()
	fx_overlay.color = Color(C_LVL_GREEN.r, C_LVL_GREEN.g, C_LVL_GREEN.b, 0.18)
	## Tween am fx_overlay (process_mode=ALWAYS) — läuft auch während Pause,
	## sonst bleibt der Magenta-Flash hängen sobald der Upgrade-Screen öffnet.
	_level_flash_tween = fx_overlay.create_tween()
	_level_flash_tween.tween_property(fx_overlay, "color", Color(0, 0, 0, 0), 0.7)
	if is_instance_valid(level_diamond):
		if _diamond_tween and _diamond_tween.is_valid():
			_diamond_tween.kill()
		_diamond_tween = create_tween()
		_diamond_tween.tween_property(level_diamond, "scale", Vector2(1.15, 1.15), 0.12)
		_diamond_tween.tween_property(level_diamond, "scale", Vector2.ONE, 0.25)


## Wird von EventBus gerufen sobald eine Upgrade- oder Weapon-Auswahl aufgeht.
## Killt laufende Flash-Tweens und setzt den FxOverlay hart auf transparent,
## damit kein eingefrorener Magenta-Tint auf dem paused Screen liegt.
func _on_upgrade_screen_opened(_payload = null) -> void:
	if _level_flash_tween and _level_flash_tween.is_valid():
		_level_flash_tween.kill()
	_level_flash_tween = null
	if fx_overlay and is_instance_valid(fx_overlay):
		fx_overlay.color = Color(0, 0, 0, 0)


func _spawn_floater(text: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", 14)
	if hp_bar and is_instance_valid(hp_bar) and root and is_instance_valid(root):
		lbl.position = hp_bar.global_position - root.global_position + Vector2(12.0, -18.0)
	else:
		lbl.position = Vector2(70, 900)
	root.add_child(lbl)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 72, 1.0)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.0)
	tw.chain().tween_callback(lbl.queue_free)
