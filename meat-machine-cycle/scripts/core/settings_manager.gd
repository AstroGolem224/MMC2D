## SettingsManager — Spieleinstellungen persistieren und anwenden.
## ConfigFile: user://settings.cfg
## Autoload: Muss VOR OptionsMenu geladen sein.

extends Node

signal vfx_alpha_changed(value: float)
signal global_music_changed(enabled: bool, track_index: int)
signal show_asset_names_on_hover_changed(enabled: bool)
signal reduced_motion_changed(enabled: bool)

const SAVE_PATH: String = "user://settings.cfg"
const BACKUP_PATH: String = "user://settings.cfg.bak"
const _COLORBLIND_SHADER := preload("res://assets/shaders/colorblind.gdshader")
const _ENEMY_GLITCH_MAT_PATH: String = "res://assets/shaders/enemy_glitch_mat.tres"
const _XP_GEM_PULSE_MAT_PATH: String = "res://shaders/xp_gem_pulse.tres"

enum Difficulty { EASY, NORMAL, HARD, INSANE }
## RENDER-306: Quality-Presets bündeln die einzelnen Render-Schalter
## (max_fps, postprocess/CRT+Glow, hdr_2d, screen_shake). CUSTOM = der User
## hat einen Einzelschalter abweichend vom Preset gesetzt.
## INVARIANTE: Jeder hier gebündelte Setter MUSS _mark_custom_preset() aufrufen
## UND einen No-Op-Guard (val == _feld → return) VOR der Mutation haben — sonst
## kippt ein No-Op-Repush des Settings-Dicts das Preset fälschlich auf CUSTOM.
## Labels für die UI kommen aus Loc (OPT_QUALITY_LOW/MEDIUM/HIGH/CUSTOM).
enum Quality { LOW, MEDIUM, HIGH, CUSTOM }
## GD-REV P3.2: Difficulty-Multiplikatoren leben jetzt in BalanceConfig (einzige Quelle).
const DIFFICULTY_NAMES: Array[String] = ["Intern", "Analyst", "Manager", "Exec"]
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(2560, 1080),
	Vector2i(3440, 1440),
]
## Fullscreen = RESOLUTIONS.size() (index 6). Access through _fullscreen_resolution_index().

const COLORBLIND_NAMES: Array[String] = ["Aus", "Deuteranopie", "Protanopie", "Tritanopie"]

var _master_vol: float = 1.0
var _sfx_vol: float = 0.8
var _music_vol: float = 0.7
var _resolution_index: int = 0
var _difficulty: int = Difficulty.NORMAL
var _vsync_enabled: bool = true
var _max_fps: int = 60  ## 0 = Unlimited; sonst Engine.max_fps. Optionen: 30/60/120/144/0
var _screen_shake_enabled: bool = true
var _reduced_motion: bool = false
var _colorblind_mode: int = 0

var _gamepad_deadzone: float = 0.2
var _gamepad_rumble: bool = true
var _vfx_alpha: float = 1.0
var _gore_mode: int = 0  ## 0=An (Splatter), 1=Klassisch (Explosion), 2=Aus
var _language: String = "de"
var _manual_fire: bool = false
var _show_damage_numbers: bool = true
var _show_asset_names_on_hover: bool = false
var _scanlines_enabled: bool = true
## RENDER-302: Master für den Postprocess-Stack (CRT + WorldEnv-Glow).
## Default AN (normal); Low-End-Preset (RENDER-306) zwingt ihn auf OFF →
## MMCFxOverlay zeigt CRT/Glow dann nie, auch nicht im Gameplay.
var _postprocess_enabled: bool = true
var _hdr_2d_enabled: bool = true
## RENDER-306: aktives Quality-Preset. CUSTOM sobald ein Einzelschalter abweicht.
var _quality_preset: int = Quality.HIGH
## Wenn true, leiten Einzel-Setter NICHT auf CUSTOM um (während set_quality_preset
## den Bundle anwendet, sonst würde der erste Einzel-Setter das Preset killen).
var _applying_preset: bool = false
var _global_music_enabled: bool = false
var _global_music_track_index: int = 0
var _custom_bindings: Dictionary = {}

const REMAPPABLE_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"primary_fire", &"secondary_fire", &"dash", &"interact",
	&"music_prev", &"music_next", &"pause",
]

var _colorblind_layer: CanvasLayer = null
var _colorblind_mat: ShaderMaterial = null
var _colorblind_rect: ColorRect = null

var _save_timer: Timer = null


func _ready() -> void:
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.5
	_save_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_save_timer.timeout.connect(save_settings)
	add_child(_save_timer)
	load_settings()
	_setup_colorblind_filter()


## Debounced save — resets the 0.5 s timer on every call.
## Use for high-frequency setters (sliders, deadzone) to avoid 60 disk writes/s.
func _schedule_save() -> void:
	if _save_timer:
		_save_timer.start()


func get_master_vol() -> float:
	return _master_vol

func get_sfx_vol() -> float:
	return _sfx_vol

func get_music_vol() -> float:
	return _music_vol

func get_resolution_index() -> int:
	return _resolution_index

func get_difficulty() -> int:
	return _difficulty

func get_difficulty_mult() -> float:
	var dm: Array = BalanceConfig.get_config().difficulty_mult   # GD-REV P3.2: einzige Quelle
	return dm[clampi(_difficulty, 0, Difficulty.INSANE)]

func get_vsync() -> bool:
	return _vsync_enabled

func get_max_fps() -> int:
	return _max_fps

func get_screen_shake() -> bool:
	return _screen_shake_enabled

func get_reduced_motion() -> bool:
	return _reduced_motion

func get_colorblind_mode() -> int:
	return _colorblind_mode

func get_gamepad_deadzone() -> float:
	return _gamepad_deadzone

func get_gamepad_rumble() -> bool:
	return _gamepad_rumble

func get_vfx_alpha() -> float:
	return _vfx_alpha

## LOWEND-05: True wenn vfx_alpha praktisch 0 ist. Rein kosmetische, transiente VFX
## sollen dann GAR NICHT gespawnt werden (early return), statt unsichtbar-aber-voll
## gerendert zu werden — spart echte Fragment-/Spawn-Last auf fillrate-limitierten iGPUs.
## NUR fuer kosmetische Spawns gedacht; NICHT fuer gameplay-relevante Lesbarkeit/Telegraphs.
func vfx_disabled() -> bool:
	return _vfx_alpha <= 0.05

func get_gore_mode() -> int:
	return _gore_mode

func get_language() -> String:
	return _language

func get_manual_fire() -> bool:
	return _manual_fire

func get_show_damage_numbers() -> bool:
	return _show_damage_numbers

func get_show_asset_names_on_hover() -> bool:
	return _show_asset_names_on_hover


func get_scanlines_enabled() -> bool:
	return _scanlines_enabled


func get_postprocess_enabled() -> bool:
	return _postprocess_enabled


func get_hdr_2d_enabled() -> bool:
	return _hdr_2d_enabled

func get_quality_preset() -> int:
	return _quality_preset


## R2-LOW-04 (LOWEND-04): Skaliert die gleichzeitig-aktiv-Entity-Caps (Gegner,
## XP-Gems) am Quality-Preset. Konservativ — nur LOW/MEDIUM reduzieren spürbar,
## HIGH/CUSTOM bleiben bei 1.0 (volles Spielgefühl). Reduziert NUR die obere
## Schranke gleichzeitig lebender Entities (N×_process + Draw-Calls + Kollisions-
## paare), KEIN Balance-/Spawn-Timing-Umbau.
func get_entity_density_scale() -> float:
	match _quality_preset:
		Quality.LOW:
			return 0.8
		Quality.MEDIUM:
			return 0.9
		_:
			return 1.0

func get_global_music_enabled() -> bool:
	return _global_music_enabled

func get_global_music_track_index() -> int:
	return _global_music_track_index


func set_master_vol(val: float) -> void:
	if not is_finite(val):
		return
	var v := clampf(val, 0.0, 1.0)
	if is_equal_approx(v, _master_vol):
		return
	_master_vol = v
	_apply_master()
	_schedule_save()

func set_sfx_vol(val: float) -> void:
	if not is_finite(val):
		return
	var v := clampf(val, 0.0, 1.0)
	if is_equal_approx(v, _sfx_vol):
		return
	_sfx_vol = v
	_apply_sfx()
	_schedule_save()

func set_music_vol(val: float) -> void:
	if not is_finite(val):
		return
	var v := clampf(val, 0.0, 1.0)
	if is_equal_approx(v, _music_vol):
		return
	_music_vol = v
	_apply_music()
	_schedule_save()

func set_resolution(index: int) -> void:
	var v := _clamp_resolution_index(index)
	# No-Op-Guard, s. set_max_fps: Repush mit identischem Wert darf weder
	# window_set_mode (Flicker/Mode-Flapping) noch einen Disk-Write auslösen.
	if v == _resolution_index:
		return
	_resolution_index = v
	_apply_resolution()
	save_settings()

func set_difficulty(index: int) -> void:
	var v := clampi(index, 0, Difficulty.INSANE)
	if v == _difficulty:
		return  # No-Op-Guard, s. set_max_fps
	_difficulty = v
	save_settings()

func set_vsync(enabled: bool) -> void:
	if enabled == _vsync_enabled:
		return  # No-Op-Guard, s. set_max_fps
	_vsync_enabled = enabled
	_apply_vsync()
	save_settings()

func set_max_fps(fps: int) -> void:
	var v := maxi(fps, 0)  # 0 = Unlimited
	# No-Op-Guard: ein Repush mit identischem Wert (z.B. MMCOptions pusht bei
	# JEDER Änderung das ganze Settings-Dict) darf das Quality-Preset nicht
	# auf CUSTOM kippen und keinen redundanten _apply_*/save auslösen.
	if v == _max_fps:
		return
	_max_fps = v
	_apply_max_fps()
	_mark_custom_preset()
	save_settings()

func set_screen_shake(enabled: bool) -> void:
	if enabled == _screen_shake_enabled:
		return  # No-Op-Guard, s. set_max_fps
	_screen_shake_enabled = enabled
	_mark_custom_preset()
	save_settings()

func set_reduced_motion(enabled: bool) -> void:
	if enabled == _reduced_motion:
		return
	_reduced_motion = enabled
	if MMCFxOverlay and MMCFxOverlay.has_method("set_reduced_motion"):
		MMCFxOverlay.set_reduced_motion(enabled)
	_apply_reduced_motion_shaders()
	reduced_motion_changed.emit(_reduced_motion)
	save_settings()

func set_colorblind_mode(mode: int) -> void:
	var v := clampi(mode, 0, COLORBLIND_NAMES.size() - 1)
	if v == _colorblind_mode:
		return
	_colorblind_mode = v
	_apply_colorblind()
	save_settings()

func set_gamepad_deadzone(val: float) -> void:
	if not is_finite(val):
		return
	var v := clampf(val, 0.05, 0.5)
	if is_equal_approx(v, _gamepad_deadzone):
		return
	_gamepad_deadzone = v
	if GamepadManager:
		GamepadManager.update_deadzone(_gamepad_deadzone)
	_schedule_save()

func set_gamepad_rumble(val: bool) -> void:
	if val == _gamepad_rumble:
		return
	_gamepad_rumble = val
	save_settings()

func set_vfx_alpha(val: float) -> void:
	if not is_finite(val):
		return
	var v := clampf(val, 0.0, 1.0)
	if is_equal_approx(v, _vfx_alpha):
		return
	_vfx_alpha = v
	vfx_alpha_changed.emit(_vfx_alpha)
	_schedule_save()

func set_gore_mode(val: int) -> void:
	var v := clampi(val, 0, 2)
	if v == _gore_mode:
		return
	_gore_mode = v
	save_settings()

func set_manual_fire(val: bool) -> void:
	if val == _manual_fire:
		return
	_manual_fire = val
	save_settings()

func set_show_damage_numbers(val: bool) -> void:
	if val == _show_damage_numbers:
		return
	_show_damage_numbers = val
	save_settings()

func set_show_asset_names_on_hover(val: bool) -> void:
	if val == _show_asset_names_on_hover:
		return
	_show_asset_names_on_hover = val
	show_asset_names_on_hover_changed.emit(_show_asset_names_on_hover)
	save_settings()


func set_scanlines_enabled(val: bool) -> void:
	if val == _scanlines_enabled:
		return
	_scanlines_enabled = val
	if MMCFxOverlay and MMCFxOverlay.has_method("set_scanlines_enabled"):
		MMCFxOverlay.set_scanlines_enabled(val)
	save_settings()


## RENDER-302: Postprocess-Master (CRT + Glow). OFF → MMCFxOverlay schaltet den
## kompletten Stack ab (kein BackBuffer-Pass, keine Glow-Mips), auch im Gameplay.
func set_postprocess_enabled(val: bool) -> void:
	if val == _postprocess_enabled:
		return  # No-Op-Guard, s. set_max_fps
	_postprocess_enabled = val
	if MMCFxOverlay and MMCFxOverlay.has_method("set_postprocess_enabled"):
		MMCFxOverlay.set_postprocess_enabled(val)
	# R2-REN-03 (GPU-03): Effektiven Viewport-HDR-State mitziehen. Master aus →
	# HDR effektiv aus (RGBA8, kein Glow-Konsument); Master wieder an → HDR kehrt
	# auf _hdr_2d_enabled zurück. _hdr_2d_enabled selbst bleibt unangetastet.
	_apply_hdr_2d()
	_mark_custom_preset()
	save_settings()


## HDR-2D-Toggle: schreibt das ProjectSetting + flippt den aktiven Viewport via
## RenderingServer (live ohne Restart). MMCWorldEnvironment-Glow funktioniert nur
## mit HDR an, daher sinnvoll als globales Settings-Couple.
## Kopplung an Postprocess/Glow: Die Preset-Logik (set_quality_preset) setzt die
## ABSICHT grob (LOW → hdr_2d aus, MED/HIGH → an). Der EFFEKTIV auf den Viewport
## angewandte Wert wird in _apply_hdr_2d() zusätzlich mit dem Postprocess-Master
## verknüpft (effective = _hdr_2d_enabled AND _postprocess_enabled): bei manuellem
## Postprocess-Off (CUSTOM) fällt der Framebuffer auf RGBA8 zurück, da der
## WorldEnv-Glow ohne Postprocess keinen HDR-Konsumenten hat (R2-REN-03/GPU-03).
## _hdr_2d_enabled bleibt als Absicht erhalten und kehrt zurück, sobald der
## Master wieder an ist.
func set_hdr_2d_enabled(val: bool) -> void:
	if val == _hdr_2d_enabled:
		return  # No-Op-Guard, s. set_max_fps
	_hdr_2d_enabled = val
	_apply_hdr_2d()
	_mark_custom_preset()
	save_settings()


## RENDER-306: Quality-Preset anwenden. Setzt das Bündel an Render-Schaltern
## (max_fps, postprocess/CRT+Glow, hdr_2d, screen_shake) und persistiert.
## Low = perf-first (Effekte aus, FPS-Cap), High = alles an.
## CUSTOM ist kein anwendbares Preset — es spiegelt nur einen abweichenden
## Einzelschalter und wird daher hier ignoriert (nur gespeichert).
func set_quality_preset(level: int) -> void:
	_quality_preset = clampi(level, 0, Quality.CUSTOM)
	# LOWEND-R4-01: geändertes Preset im Koop an den Host melden (Entity-Dichte/Spawn-Cap).
	# No-op im SP/als Host (announce_density_scale guarded selbst).
	if CoopManager:
		CoopManager.announce_density_scale()
	if _quality_preset == Quality.CUSTOM:
		save_settings()
		return
	# Bundle anwenden — _applying_preset verhindert, dass die Einzel-Setter
	# das gerade gesetzte Preset sofort wieder auf CUSTOM kippen.
	_applying_preset = true
	match _quality_preset:
		Quality.LOW:
			set_max_fps(60)
			set_postprocess_enabled(false)
			set_hdr_2d_enabled(false)
			set_screen_shake(false)
		Quality.MEDIUM:
			set_max_fps(60)
			set_postprocess_enabled(true)
			set_hdr_2d_enabled(true)
			set_screen_shake(true)
		Quality.HIGH:
			set_max_fps(0)  # Unlimited
			set_postprocess_enabled(true)
			set_hdr_2d_enabled(true)
			set_screen_shake(true)
	_applying_preset = false
	## R2-REN-01: WorldEnv-Glow-Qualität ans Preset koppeln. HIGH = volle
	## Mip-Pyramide (shared .tres), MEDIUM = verkürzte Glow-Kette (Instanz-Duplikat).
	## LOW schaltet den Postprocess ohnehin komplett ab.
	apply_glow_quality()
	save_settings()


## R2-REN-01: Reicht die preset-abgeleitete Glow-Qualität an MMCFxOverlay durch.
## Nur HIGH bekommt die volle Mip-Pyramide; MEDIUM nutzt die verkürzte Kette.
## CUSTOM wird wie HIGH behandelt (voller Glow), solange Postprocess an ist.
## Public, damit MMCFxOverlay die MEDIUM→reduziert-Regel beim Boot NICHT
## duplizieren muss — die Regel lebt nur hier (single source of truth).
func apply_glow_quality() -> void:
	if not (MMCFxOverlay and MMCFxOverlay.has_method("set_glow_full_quality")):
		return
	MMCFxOverlay.set_glow_full_quality(_quality_preset != Quality.MEDIUM)


## R2-LOW-01 (GPU-04/LOWEND-01): HW-bewusster Default-Preset beim Erststart.
## NIE automatisch HIGH erzwingen — bei Unsicherheit konservativ MEDIUM, bei
## erkannter Low-End-HW (iGPU oder <=4 CPU-Kerne) LOW. Wird nur einmalig beim
## Erststart angewandt (keine gespeicherte quality_preset-Section-Key vorhanden),
## danach respektiert load_settings() ausschließlich die User-/Gespeicherte-Wahl.
func _detect_default_preset() -> int:
	var gpu := RenderingServer.get_video_adapter_name().to_lower()
	var integrated_markers := ["intel", "uhd", "iris", "radeon graphics", "vega", "llvmpipe"]
	for marker in integrated_markers:
		if gpu.contains(marker):
			return Quality.LOW
	if OS.get_processor_count() <= 4:
		return Quality.LOW
	return Quality.MEDIUM


## Setzt das Preset auf CUSTOM, sobald ein Einzelschalter manuell geändert wird.
## No-op während set_quality_preset() den Bundle anwendet.
func _mark_custom_preset() -> void:
	if _applying_preset:
		return
	_quality_preset = Quality.CUSTOM

func set_global_music_enabled(val: bool) -> void:
	# No-op wenn Wert unverändert — sonst würde jede Änderung an einem anderen
	# Slider (z.B. VFX Opacity) den Music-Track via global_music_changed neu laden.
	if val == _global_music_enabled:
		return
	_global_music_enabled = val
	global_music_changed.emit(_global_music_enabled, _global_music_track_index)
	save_settings()

func set_global_music_track_index(val: int) -> void:
	# Siehe set_global_music_enabled — verhindert ungewollten Track-Restart.
	if val == _global_music_track_index:
		return
	_global_music_track_index = val
	global_music_changed.emit(_global_music_enabled, _global_music_track_index)
	save_settings()


func _apply_hdr_2d() -> void:
	# ProjectSettings nur für Persistenz/Restart: KEIN Live-Apply für bestehende
	# Viewports (Godot liest hdr_2d nur beim Viewport-Erstellen) — der Live-Flip
	# muss explizit per RenderingServer auf den Render-Root-Viewport.
	# Persistiert wird die USER-/Preset-ABSICHT (_hdr_2d_enabled), NICHT der
	# postprocess-gekoppelte Effektivwert — sonst ginge die Einstellung verloren.
	ProjectSettings.set_setting("rendering/viewport/hdr_2d", _hdr_2d_enabled)
	# R2-REN-03 (GPU-03): Effektiver Viewport-HDR-State = User-Absicht UND
	# Postprocess-Master an. Ohne Postprocess rendert der WorldEnv-Glow nicht
	# (MMCFxOverlay-Stack aus) → HDR hätte keinen Konsumenten, der RGBA16F-
	# Framebuffer wäre reine Bandbreitenverschwendung. Daher droppen wir HDR
	# am Viewport effektiv (RGBA8), sobald der Master aus ist, OHNE die
	# gespeicherte Absicht zu ändern (Master wieder an → HDR kehrt zurück).
	# Kopplung NUR an den echten Postprocess-Master (_postprocess_enabled), NICHT
	# an MMCFxOverlay._menu_mode: der Menü-Suppress ist transient und wird separat
	# getoggelt (set_menu_mode); ihn hier einzubeziehen wäre timing-fragil bei
	# Menü↔Gameplay-Wechseln. Der Bandbreiten-Hauptgewinn liegt ohnehin beim
	# echten Off-Schalter (LOW-Preset / manuelles CUSTOM-Off).
	var effective := _hdr_2d_enabled and _postprocess_enabled
	# R2-REN-03: Echter Render-Root ist das Tree-Root-Window, nicht ein evtl.
	# eigener Viewport dieses Autoload-Knotens. get_tree().root ist der Window,
	# der den aktuellen current_scene rendert und Szenenwechsel überlebt.
	var tree := get_tree()
	var vp: Viewport = tree.root if tree else get_viewport()
	if vp:
		RenderingServer.viewport_set_use_hdr_2d(vp.get_viewport_rid(), effective)


## R2-REN-03: Re-appliziert den gespeicherten hdr_2d-State auf den aktuellen
## Render-Root-Viewport. Nach einem (threaded) Szenenwechsel kann der Viewport-
## HDR-State vom gespeicherten _hdr_2d_enabled abweichen; GameManager ruft dies
## am Ende jeder Transition deferred auf, um Setting und Viewport zu re-synchronisieren.
func reapply_hdr_2d() -> void:
	_apply_hdr_2d()

func set_language(lang: String) -> void:
	if lang not in ["de", "en", "fr", "it", "es"]:
		return
	if lang == _language and (not Loc or Loc.get_language() == lang):
		return
	_language = lang
	if Loc:
		Loc.set_language(lang)
	save_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	var load_err := cfg.load(SAVE_PATH)
	if load_err != OK and FileAccess.file_exists(BACKUP_PATH):
		var bak_err := cfg.load(BACKUP_PATH)
		if bak_err == OK:
			push_warning("[SettingsManager] Settings-Datei korrupt/fehlend (err=%d): %s — aus Backup %s wiederhergestellt." % [load_err, SAVE_PATH, BACKUP_PATH])
			load_err = OK
	if load_err != OK:
		if FileAccess.file_exists(SAVE_PATH):
			push_error("[SettingsManager] Settings-Datei korrupt (err=%d): %s — Defaults geladen." % [load_err, SAVE_PATH])
		else:
			print("[SettingsManager] Kein Settings-Save gefunden — Defaults geladen (Erststart).")
		_apply_master()
		_apply_sfx()
		_apply_music()
		call_deferred("_apply_resolution")
		_apply_hdr_2d()
		_apply_vsync()
		_apply_max_fps()
		# R2-LOW-01: Keine (lesbare) config → echter Erststart. HW-bewussten,
		# konservativen Default-Preset anwenden und persistieren, damit der
		# teuerste Render-Pfad (HIGH/unlimited) nicht ungefragt auf Low-End-HW
		# läuft. set_quality_preset() läuft erst NACH den _apply_*-Calls, also
		# auf vollständig geladenem (hier: Default-)State.
		set_quality_preset(_detect_default_preset())
		return
	var raw_master := float(cfg.get_value("settings", "master_vol", 1.0))
	_master_vol = clampf(raw_master, 0.0, 1.0) if is_finite(raw_master) else 1.0
	var raw_sfx := float(cfg.get_value("settings", "sfx_vol", 0.8))
	_sfx_vol = clampf(raw_sfx, 0.0, 1.0) if is_finite(raw_sfx) else 0.8
	var raw_music := float(cfg.get_value("settings", "music_vol", 0.7))
	_music_vol = clampf(raw_music, 0.0, 1.0) if is_finite(raw_music) else 0.7
	_resolution_index = _clamp_resolution_index(int(cfg.get_value("settings", "resolution_index", 0)))
	_difficulty = clampi(int(cfg.get_value("settings", "difficulty", Difficulty.NORMAL)), 0, Difficulty.INSANE)
	_vsync_enabled = bool(cfg.get_value("settings", "vsync_enabled", true))
	_max_fps = maxi(int(cfg.get_value("settings", "max_fps", 60)), 0)
	_screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
	_reduced_motion = bool(cfg.get_value("settings", "reduced_motion", false))
	_colorblind_mode = clampi(int(cfg.get_value("settings", "colorblind_mode", 0)), 0, COLORBLIND_NAMES.size() - 1)
	var raw_dz := float(cfg.get_value("gamepad", "deadzone", 0.2))
	_gamepad_deadzone = clampf(raw_dz, 0.05, 0.5) if is_finite(raw_dz) else 0.2
	_gamepad_rumble = bool(cfg.get_value("gamepad", "rumble", true))
	# LOWEND-05: Auf [0,1] clampen (spiegelt set_vfx_alpha), damit ein gespeicherter 0.0-Wert
	# nach Reload erhalten bleibt und das "VFX aus"-Gate (<=0.05) persistent greift.
	var raw_vfx := float(cfg.get_value("settings", "vfx_alpha", 1.0))
	_vfx_alpha = clampf(raw_vfx, 0.0, 1.0) if is_finite(raw_vfx) else 1.0
	_gore_mode = clampi(int(cfg.get_value("settings", "gore_mode", 0)), 0, 2)
	var raw_lang := str(cfg.get_value("settings", "language", "de"))
	_language = raw_lang if raw_lang in ["de", "en", "fr", "it", "es"] else "de"
	_manual_fire = bool(cfg.get_value("settings", "manual_fire", false))
	_show_damage_numbers = bool(cfg.get_value("settings", "show_damage_numbers", true))
	_show_asset_names_on_hover = bool(cfg.get_value("settings", "show_asset_names_on_hover", false))
	_scanlines_enabled = bool(cfg.get_value("settings", "scanlines_enabled", true))
	_postprocess_enabled = bool(cfg.get_value("settings", "postprocess_enabled", true))
	_hdr_2d_enabled = bool(cfg.get_value("settings", "hdr_2d_enabled", true))
	# R2-LOW-01: has_section_key unterscheidet "User/Save hatte ein Preset" (auch
	# explizit HIGH) von "noch nie gesetzt" — der get_value-Default allein kann das
	# NICHT. Fehlt der Key (Erststart / Pre-Preset-Save), wenden wir unten nach den
	# _apply_*-Calls einen HW-bewussten Default an statt blind HIGH zu laden.
	var has_saved_preset := cfg.has_section_key("settings", "quality_preset")
	_quality_preset = clampi(int(cfg.get_value("settings", "quality_preset", Quality.HIGH)), 0, Quality.CUSTOM)
	_global_music_enabled = bool(cfg.get_value("settings", "global_music_enabled", false))
	_global_music_track_index = maxi(int(cfg.get_value("settings", "global_music_track_index", 0)), 0)
	# Load custom key bindings
	_custom_bindings.clear()
	for action in REMAPPABLE_ACTIONS:
		var kc: int = int(cfg.get_value("bindings", str(action), -1))
		if kc > 0:
			_custom_bindings[action] = kc
			_apply_key_binding(action, kc)
	_apply_master()
	_apply_sfx()
	_apply_music()
	_apply_resolution()
	_apply_hdr_2d()
	_apply_vsync()
	_apply_max_fps()
	_apply_colorblind()
	_apply_reduced_motion_shaders()
	# R2-LOW-01: Erststart-Default NUR wenn kein Preset gespeichert war. Erst hier
	# (nach allen _apply_*) ausführen, damit set_quality_preset() auf vollständig
	# geladenem State arbeitet und nicht von halb-initialisierten Feldern abhängt.
	# Bei vorhandenem gespeichertem Preset bleibt die User-Wahl unverändert.
	if not has_saved_preset:
		set_quality_preset(_detect_default_preset())


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "master_vol", _master_vol)
	cfg.set_value("settings", "sfx_vol", _sfx_vol)
	cfg.set_value("settings", "music_vol", _music_vol)
	cfg.set_value("settings", "resolution_index", _resolution_index)
	cfg.set_value("settings", "difficulty", _difficulty)
	cfg.set_value("settings", "vsync_enabled", _vsync_enabled)
	cfg.set_value("settings", "max_fps", _max_fps)
	cfg.set_value("settings", "screen_shake_enabled", _screen_shake_enabled)
	cfg.set_value("settings", "reduced_motion", _reduced_motion)
	cfg.set_value("settings", "colorblind_mode", _colorblind_mode)
	cfg.set_value("settings", "vfx_alpha", _vfx_alpha)
	cfg.set_value("settings", "gore_mode", _gore_mode)
	cfg.set_value("settings", "language", _language)
	cfg.set_value("settings", "manual_fire", _manual_fire)
	cfg.set_value("settings", "show_damage_numbers", _show_damage_numbers)
	cfg.set_value("settings", "show_asset_names_on_hover", _show_asset_names_on_hover)
	cfg.set_value("settings", "scanlines_enabled", _scanlines_enabled)
	cfg.set_value("settings", "postprocess_enabled", _postprocess_enabled)
	cfg.set_value("settings", "hdr_2d_enabled", _hdr_2d_enabled)
	cfg.set_value("settings", "quality_preset", _quality_preset)
	cfg.set_value("settings", "global_music_enabled", _global_music_enabled)
	cfg.set_value("settings", "global_music_track_index", _global_music_track_index)
	cfg.set_value("gamepad", "deadzone", _gamepad_deadzone)
	cfg.set_value("gamepad", "rumble", _gamepad_rumble)
	for action in _custom_bindings:
		cfg.set_value("bindings", str(action), _custom_bindings[action])
	var tmp_path := SAVE_PATH + ".tmp"
	var err := cfg.save(tmp_path)
	if err != OK or not FileAccess.file_exists(tmp_path):
		push_error("[SettingsManager] settings.cfg.tmp konnte nicht gespeichert werden: %s" % err)
		return
	if not _replace_settings_with_tmp(tmp_path, SAVE_PATH, BACKUP_PATH):
		push_error("[SettingsManager] settings.cfg wurde nicht ersetzt; vorherige Settings bleiben erhalten.")


func _replace_settings_with_tmp(tmp_path: String, final_path: String, backup_path: String) -> bool:
	var dir := DirAccess.open("user://")
	if not dir:
		push_error("[SettingsManager] Konnte user:// fuer atomic settings save nicht oeffnen.")
		return false

	var tmp_file := tmp_path.get_file()
	var final_file := final_path.get_file()
	var backup_file := backup_path.get_file()
	var had_previous := FileAccess.file_exists(final_path)

	if FileAccess.file_exists(backup_path):
		var remove_backup_err := dir.remove(backup_file)
		if remove_backup_err != OK:
			push_error("[SettingsManager] Altes Settings-Backup konnte nicht ersetzt werden: %s" % remove_backup_err)
			return false

	if had_previous:
		var backup_err := dir.rename(final_file, backup_file)
		if backup_err != OK:
			push_error("[SettingsManager] Bestehende Settings konnten nicht gesichert werden: %s" % backup_err)
			return false

	var rename_err := dir.rename(tmp_file, final_file)
	if rename_err == OK:
		return true

	push_error("[SettingsManager] Settings-Rename fehlgeschlagen: %s" % rename_err)
	if had_previous and FileAccess.file_exists(backup_path):
		var restore_err := dir.rename(backup_file, final_file)
		if restore_err != OK:
			push_error("[SettingsManager] Settings-Wiederherstellung fehlgeschlagen: %s" % restore_err)
	return false


func _apply_master() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(_master_vol, 0.001)))


func _apply_sfx() -> void:
	var idx := AudioServer.get_bus_index("SFX")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(_sfx_vol, 0.001)))


func _apply_music() -> void:
	var idx := AudioServer.get_bus_index("Music")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(_music_vol, 0.001)))


func _fullscreen_resolution_index() -> int:
	return RESOLUTIONS.size()


func _clamp_resolution_index(index: int) -> int:
	return clampi(index, 0, _fullscreen_resolution_index())


func _apply_resolution() -> void:
	_resolution_index = _clamp_resolution_index(_resolution_index)
	if _resolution_index == _fullscreen_resolution_index():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	var mode := DisplayServer.window_get_mode()
	if mode != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		# Kurz warten, damit OS/Driver das Fenster wirklich umschaltet (v.a. Vollbild → Fenster)
		var tree := get_tree()
		if tree:
			var t := tree.create_timer(0.08)
			t.timeout.connect(_apply_window_size, CONNECT_ONE_SHOT)
		else:
			call_deferred("_apply_window_size")
		return
	_apply_window_size()


func _apply_window_size() -> void:
	if _resolution_index < 0 or _resolution_index >= RESOLUTIONS.size():
		return
	var res := RESOLUTIONS[_resolution_index]
	DisplayServer.window_set_size(res)
	var screen := DisplayServer.screen_get_size()
	var win := DisplayServer.window_get_size()
	DisplayServer.window_set_position(Vector2i(Vector2(screen - win) / 2.0))


func _apply_vsync() -> void:
	# VSYNC_ADAPTIVE (FIFO_RELAXED) prevents tearing at >=refresh rate while avoiding hard
	# 60->30 FPS stutter cliffs on single late frames; drivers without support fall back to FIFO.
	var mode := DisplayServer.VSYNC_ADAPTIVE if _vsync_enabled else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(mode)


## FPS-Cap: 0 = Unlimited (Engine.max_fps = 0), sonst hartes Limit.
## Bei aktivem Menü-Cap wird hart auf <=60 begrenzt — auch wenn der User
## in den In-Menü-Optionen 144/Unlimited wählt (OptionsMenu ist ein Overlay,
## kein Szenenwechsel, der den Cap sonst neu setzen würde).
## Verhindert ungekapptes Rendern (iGPU-Hitze/Coil-Whine) v.a. in Menüs.
const MENU_FPS_CAP: int = 60
var _menu_cap_active: bool = false

func _apply_max_fps() -> void:
	if _menu_cap_active:
		Engine.max_fps = MENU_FPS_CAP if _max_fps == 0 else mini(_max_fps, MENU_FPS_CAP)
	else:
		Engine.max_fps = _max_fps


## Menü-Hardcap: reine Menüs (Title/Main-Menu) brauchen nie mehr als 60 FPS.
## Aktiviert low_processor_usage_mode → iGPU-Watt/Temp sinken im Idle.
## Beim Verlassen restore_user_fps() aufrufen.
func apply_menu_fps_cap() -> void:
	_menu_cap_active = true
	OS.low_processor_usage_mode = true
	_apply_max_fps()


## Stellt das User-FPS-Limit wieder her und deaktiviert low_processor_usage_mode.
func restore_user_fps() -> void:
	_menu_cap_active = false
	OS.low_processor_usage_mode = false
	_apply_max_fps()


func _setup_colorblind_filter() -> void:
	var shader := _COLORBLIND_SHADER as Shader
	if not shader:
		return
	_colorblind_mat = ShaderMaterial.new()
	_colorblind_mat.shader = shader

	_colorblind_rect = ColorRect.new()
	_colorblind_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_colorblind_rect.material = _colorblind_mat
	_colorblind_rect.visible = false

	_colorblind_layer = CanvasLayer.new()
	_colorblind_layer.layer = 127
	_colorblind_layer.name = "ColorblindFilter"
	_colorblind_layer.add_child(_colorblind_rect)
	add_child(_colorblind_layer)

	var vp := get_viewport()
	if vp:
		_colorblind_rect.size = vp.get_visible_rect().size
		if not vp.size_changed.is_connected(_on_viewport_size_changed):
			vp.size_changed.connect(_on_viewport_size_changed)
	_apply_colorblind()


func _on_viewport_size_changed() -> void:
	var vp := get_viewport()
	if vp and is_instance_valid(_colorblind_rect):
		_colorblind_rect.size = vp.get_visible_rect().size


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_flush_pending_save()


func _flush_pending_save() -> void:
	if is_instance_valid(_save_timer) and not _save_timer.is_stopped():
		_save_timer.stop()
		save_settings()


func _exit_tree() -> void:
	_flush_pending_save()
	var vp := get_viewport()
	if vp and vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.disconnect(_on_viewport_size_changed)
	if is_instance_valid(_save_timer):
		_save_timer.stop()


func _apply_reduced_motion_shaders() -> void:
	if ResourceLoader.exists(_ENEMY_GLITCH_MAT_PATH):
		var mat := ResourceLoader.load(_ENEMY_GLITCH_MAT_PATH) as ShaderMaterial
		if mat:
			mat.set_shader_parameter("glitch_rate", 0.0 if _reduced_motion else 1.0)
			mat.set_shader_parameter("ca_base", 0.0 if _reduced_motion else 0.003)
	if ResourceLoader.exists(_XP_GEM_PULSE_MAT_PATH):
		var xp_mat := ResourceLoader.load(_XP_GEM_PULSE_MAT_PATH) as ShaderMaterial
		if xp_mat:
			xp_mat.set_shader_parameter("motion_scale", 0.0 if _reduced_motion else 1.0)


func _apply_colorblind() -> void:
	if not _colorblind_mat or not _colorblind_rect:
		return
	_colorblind_mat.set_shader_parameter("mode", _colorblind_mode)
	_colorblind_rect.visible = _colorblind_mode != 0

func set_key_binding(action: StringName, keycode: int) -> void:
	if keycode <= 0 or not InputMap.has_action(action):
		return
	_custom_bindings[action] = keycode
	_apply_key_binding(action, keycode)
	save_settings()


func reset_key_bindings() -> void:
	_custom_bindings.clear()
	InputMap.load_from_project_settings()
	save_settings()


func get_action_keycode(action: StringName) -> int:
	if not InputMap.has_action(action):
		return -1
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var kc: int = int(event.physical_keycode)
			if kc != KEY_NONE:
				return kc
			return int(event.keycode)
	return -1


func _replace_action_key_event(action: StringName, keycode: int) -> void:
	if keycode <= 0 or not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action).duplicate():
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode as Key
	InputMap.action_add_event(action, ev)


func _apply_key_binding(action: StringName, keycode: int) -> void:
	_replace_action_key_event(action, keycode)
	if action == &"secondary_fire" and InputMap.has_action(&"weapon_special"):
		_replace_action_key_event(&"weapon_special", keycode)
