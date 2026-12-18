## MMCFxOverlay — globaler Effekt-Stack (Autoload).
##
## Spawnt Single-Instances von WorldEnvironment, Haze-Layer und CRT-Overlay
## beim Boot, sodass die Effekte über ALLE Scenes hinweg laufen (Hauptmenü,
## Optionen, Charakter-Select, Arenen). Bisheriger MMCHud-spawn lief nur im
## Gameplay — Menüs hatten weder Vignette noch Scanlines.
##
## Layer-Reihenfolge:
##   90  HazeLayer      (additive Magenta-Atmung)
##   100 CRTLayer       (Scanlines + RGB-Split + Vignette + Flicker + Haze)
##
## WorldEnvironment hat keinen Layer — wirkt als Postprocess vor dem CanvasLayer-Stack.

extends Node

const _MMC_ENVIRONMENT := preload("res://hud/mmc_environment.tres")
const _CRT_OVERLAY_SHADER := preload("res://shaders/MMC_CRT_overlay.gdshader")
const _CONTRAST_SHADER := preload("res://shaders/MMC_contrast.gdshader")

var _crt_layer: CanvasLayer = null
var _crt_material: ShaderMaterial = null
var _haze_layer: CanvasLayer = null
var _haze_rect: ColorRect = null
var _haze_tween: Tween = null
var _contrast_layer: CanvasLayer = null
var _contrast_material: ShaderMaterial = null
## R2-REN-02: aktuelle Kontrast-/Sättigungs-/Helligkeits-Werte — gehalten, damit der
## Contrast-Layer beim Postprocess-Master-Wechsel korrekt re-evaluiert werden kann.
var _contrast_value: float = 1.0
var _saturation_value: float = 1.0
var _brightness_value: float = 1.0
var _world_env: WorldEnvironment = null

## Default-Haze-Stärke des CRT-Shaders — gemerkt damit wir temporär auf 0 gehen
## (z.B. während Upgrade-Screen offen ist) und danach wieder herstellen können.
const _CRT_HAZE_DEFAULT: float = 0.06

## Sichtbarkeits-State-Machine — User-Wunsch vs. temporäre Suppression.
## CRT + Haze werden sichtbar, wenn user_pref=true UND nicht gerade suppressed.
var _crt_user_visible: bool = true
var _haze_user_visible: bool = false
var _crt_suppressed: bool = false
var _reduced_motion: bool = false

## RENDER-302: Postprocess-Master (CRT-Layer + WorldEnv-Glow).
## Komposition: Postprocess sichtbar ⟺ User-Setting AN UND nicht im Menü.
##   _postprocess_user_enabled — globales User-/Preset-Setting (Low-End → OFF).
##   _menu_mode                — transienter Suppress in reinen Menüs (Title/Main).
## Der teure Screen-Copy-Pass (CRT-BackBuffer) + die Glow-Mip-Pyramide laufen
## nur im Gameplay; Menüs sparen sich ~1–4 ms/Frame auf der iGPU.
var _postprocess_user_enabled: bool = true
var _menu_mode: bool = false

## R2-REN-01: Glow-Qualitätsstufe für den WorldEnv-Halo.
##   true  → volle Mip-Pyramide (glow_levels/1..7), shared `.tres` (HIGH).
##   false → verkürzte Kette (höchste Stufen aus), Instanz-Duplikat (MEDIUM).
## Der scharfe Kern-Glow kommt ohnehin pro Label via MMC_neon_glow-Shader
## (siehe shaders/MMC_neon_glow.gdshader) — die hohen Mip-Stufen liefern nur
## den weiten, weichen Halo. Die kürzere Kette spart Down/Up-Passes auf der iGPU.
## HIGH bleibt unangetastet; nur MEDIUM nutzt das verkürzte Duplikat.
var _glow_full_quality: bool = true
## Lazy gebautes, mip-verkürztes Environment-Duplikat (nie die Shared-Resource).
var _glow_short_env: Environment = null

## DEVICE-TUNEBAR: Höchste im MEDIUM-Preset noch aktive Glow-Mip-Stufe.
## Volle Kette geht bis 7; hier auf 5 gekappt → 2 Down/Up-Passes weniger.
## Der exakte Wert (4/5/6) muss ON-DEVICE per A/B (ProfilingProbe Frame-Time
## + Halo-Look) feinjustiert werden — 5 ist ein konservativer Startpunkt.
const _GLOW_MEDIUM_MAX_LEVEL: int = 5


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	## Tree-Root erst NACH dem ersten Frame ansprechen, sonst kein gültiger Scene-Tree.
	call_deferred("_install_overlays")
	## Setting beim Start anwenden, sobald SettingsManager bereit.
	call_deferred("_apply_initial_scanline_setting")
	call_deferred("_apply_initial_postprocess_setting")
	call_deferred("_apply_initial_reduced_motion_setting")


func _exit_tree() -> void:
	_kill_haze_tween()
	_crt_material = null
	_contrast_material = null
	_glow_short_env = null


func _apply_initial_scanline_setting() -> void:
	if SettingsManager and SettingsManager.has_method("get_scanlines_enabled"):
		set_scanlines_enabled(SettingsManager.get_scanlines_enabled())


func _apply_initial_postprocess_setting() -> void:
	if SettingsManager and SettingsManager.has_method("get_postprocess_enabled"):
		set_postprocess_enabled(SettingsManager.get_postprocess_enabled())
	## R2-REN-01: Beim Boot die preset-abgeleitete Glow-Qualität anwenden, damit
	## ein gespeichertes MEDIUM-Preset die verkürzte Kette auch ohne erneutes
	## set_quality_preset() greift. Die MEDIUM→reduziert-Regel lebt ausschließlich
	## in SettingsManager.apply_glow_quality() (single source of truth) — hier kein
	## dupliziertes Magic-Compare auf den Quality-Enum-Wert.
	if SettingsManager and SettingsManager.has_method("apply_glow_quality"):
		SettingsManager.apply_glow_quality()


func _apply_initial_reduced_motion_setting() -> void:
	if SettingsManager and SettingsManager.has_method("get_reduced_motion"):
		set_reduced_motion(SettingsManager.get_reduced_motion())


## ADR-3: Reduced Motion deaktiviert CRT-Scanline-Scroll, Flicker, RGB-Split und
## Haze-Atmung, während statische Scanlines/Vignette erhalten bleiben.
func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	_apply_crt_motion_params()
	if _reduced_motion:
		_kill_haze_tween()
		if _haze_rect and is_instance_valid(_haze_rect):
			_haze_rect.color.a = 0.035
	else:
		_sync_overlay_visibility()


func _apply_crt_motion_params() -> void:
	if not _crt_material:
		return
	if _reduced_motion:
		_crt_material.set_shader_parameter("scanline_speed", 0.0)
		_crt_material.set_shader_parameter("flicker_strength", 0.0)
		_crt_material.set_shader_parameter("chromatic_offset", 0.0)
	else:
		_crt_material.set_shader_parameter("scanline_speed", 35.0)
		_crt_material.set_shader_parameter("flicker_strength", 0.009)
		_crt_material.set_shader_parameter("chromatic_offset", 0.0 if _crt_suppressed else 0.00075)


## Public API — von MMCOptions / Debug-Panel aufgerufen.
func set_scanlines_enabled(enabled: bool) -> void:
	_crt_user_visible = enabled
	_sync_overlay_visibility()


## RENDER-302: Globaler Postprocess-Master (User-Setting / Low-End-Preset).
## OFF → CRT-Layer unsichtbar (kein BackBuffer-/Screen-Pass) UND WorldEnv-Glow
## deaktiviert, IMMER (auch im Gameplay). ON → Postprocess läuft, sofern nicht
## gerade Menü-Mode aktiv ist.
func set_postprocess_enabled(enabled: bool) -> void:
	_postprocess_user_enabled = enabled
	_sync_postprocess_state()


## RENDER-302: Menü-Mode — von reinen Menü-Scenes (Title/Main-Menu) im _ready
## gesetzt, im _exit_tree zurückgenommen. Schaltet CRT + Glow temporär ab, ohne
## das User-Setting zu verändern (mirror PERF-202s _menu_cap_active-Logik).
func set_menu_mode(active: bool) -> void:
	_menu_mode = active
	_sync_postprocess_state()


## Postprocess (CRT-Layer + WorldEnv-Glow) sichtbar ⟺ User-Setting AN UND kein Menü.
func _postprocess_active() -> bool:
	return _postprocess_user_enabled and not _menu_mode


## Wendet den komponierten Postprocess-State auf CRT-Layer + WorldEnv an.
func _sync_postprocess_state() -> void:
	var active := _postprocess_active()
	set_world_env_enabled(active)
	## CRT-Sichtbarkeit hängt zusätzlich an User-Pref/Suppress — _sync_overlay_visibility
	## kombiniert den Postprocess-Master mit den feineren CRT/Haze-States.
	_sync_overlay_visibility()


func set_haze_enabled(enabled: bool) -> void:
	_haze_user_visible = enabled
	_sync_overlay_visibility()


## Toggelt die komplette "rote Atmosphäre" (CRT-Haze + Haze-Layer + RGB-Split).
## Wird vom Upgrade-Screen aufgerufen — während der Auswahl keine Effekte.
## Bei enabled=true werden die User-Prefs für Scanlines/Haze wiederhergestellt.
func set_crt_haze_enabled(enabled: bool) -> void:
	_crt_suppressed = not enabled
	## Zusätzlich den Shader-Parameter hart auf 0 setzen für den Fall dass
	## der User Scanlines aktiv hat (Layer bleibt sichtbar, aber Haze-Term tot).
	if _crt_material:
		_crt_material.set_shader_parameter("haze_strength", _CRT_HAZE_DEFAULT if enabled else 0.0)
		_crt_material.set_shader_parameter("chromatic_offset", (0.00075 if enabled else 0.0) if not _reduced_motion else 0.0)
	_sync_overlay_visibility()


## Zentrale Sichtbarkeits-Logik — kombiniert User-Pref, Suppression UND den
## Postprocess-Master (RENDER-302). Bei deaktiviertem Postprocess bleibt der
## CRT-Layer hart unsichtbar → kein BackBufferCopy/Screen-Pass.
func _sync_overlay_visibility() -> void:
	var pp := _postprocess_active()
	if _crt_layer and is_instance_valid(_crt_layer):
		_crt_layer.visible = pp and _crt_user_visible and not _crt_suppressed
	if _haze_layer and is_instance_valid(_haze_layer):
		var show_haze := pp and _haze_user_visible and not _crt_suppressed
		_haze_layer.visible = show_haze
		if show_haze:
			_ensure_haze_tween()
		else:
			_kill_haze_tween()
	_sync_contrast_visibility()


func _ensure_haze_tween() -> void:
	if _reduced_motion:
		_kill_haze_tween()
		if _haze_rect and is_instance_valid(_haze_rect):
			_haze_rect.color.a = 0.035
		return
	if _haze_tween and _haze_tween.is_valid():
		return
	if _haze_rect and is_instance_valid(_haze_rect) and _haze_rect.is_inside_tree():
		_haze_tween = _haze_rect.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		_haze_tween.tween_property(_haze_rect, "color:a", 0.05, 4.5)
		_haze_tween.tween_property(_haze_rect, "color:a", 0.02, 4.5)


func _kill_haze_tween() -> void:
	if _haze_tween and _haze_tween.is_valid():
		_haze_tween.kill()
	_haze_tween = null


## R2-REN-02: Contrast-Layer ist ein zweiter Fullscreen-SCREEN_TEXTURE-Pass
## (eigener BackBufferCopy). Er läuft nur, wenn der Postprocess-Master AN ist
## UND der User Kontrast, Sättigung oder Helligkeit vom Neutralwert (1.0) wegbewegt hat.
func _sync_contrast_visibility() -> void:
	if _contrast_layer and is_instance_valid(_contrast_layer):
		var modified := not is_equal_approx(_contrast_value, 1.0) \
			or not is_equal_approx(_saturation_value, 1.0) \
			or not is_equal_approx(_brightness_value, 1.0)
		_contrast_layer.visible = _postprocess_active() and modified


## WorldEnv toggle: macht den Glow-Postprocess sichtbar/unsichtbar via Layer-Hide.
## Setze process_mode auf DISABLED damit der Renderer ihn komplett umgeht.
func set_world_env_enabled(enabled: bool) -> void:
	if not _world_env or not is_instance_valid(_world_env):
		return
	_world_env.environment = _active_environment() if enabled else null
	_world_env.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED


## R2-REN-01: Glow-Qualität setzen (preset-konditional, vom SettingsManager).
## full=true (HIGH) → shared `.tres` mit voller Mip-Pyramide.
## full=false (MEDIUM) → mip-verkürztes Instanz-Duplikat (kürzere Glow-Kette,
## kleinerer Halo, weniger Down/Up-Passes). LOW schaltet den ganzen Postprocess
## via set_postprocess_enabled(false) ab, daher hier nicht relevant.
func set_glow_full_quality(full: bool) -> void:
	if full == _glow_full_quality:
		return
	_glow_full_quality = full
	## Wenn der WorldEnv gerade aktiv läuft, das neue Environment sofort durchreichen.
	if _world_env and is_instance_valid(_world_env) and _world_env.environment != null:
		_world_env.environment = _active_environment()


## Liefert das aktuell zu verwendende Environment je nach Glow-Qualität.
## HIGH → Shared-Resource (unverändert). MEDIUM → lazy gebautes verkürztes Duplikat.
func _active_environment() -> Environment:
	if _glow_full_quality:
		return _MMC_ENVIRONMENT
	return _get_short_glow_environment()


## Baut (einmalig) ein Duplikat der Shared-Environment mit verkürzter Glow-Kette.
## Höchste Mip-Stufen (> _GLOW_MEDIUM_MAX_LEVEL) werden auf 0 gesetzt → Godot
## rechnet die Downsample-Kette nur bis zur höchsten aktiven Stufe. Die Shared-
## Resource (HIGH) bleibt unangetastet, weil wir auf einer .duplicate(true)-Kopie
## arbeiten. DEVICE-TUNEBAR: _GLOW_MEDIUM_MAX_LEVEL.
func _get_short_glow_environment() -> Environment:
	if _glow_short_env and is_instance_valid(_glow_short_env):
		return _glow_short_env
	var env := (_MMC_ENVIRONMENT as Environment).duplicate(true) as Environment
	## Stufen oberhalb der Kappe deaktivieren (Godot: glow_levels/1..7).
	for level in range(_GLOW_MEDIUM_MAX_LEVEL + 1, 8):
		env.set_glow_level(level - 1, 0.0)
	_glow_short_env = env
	return _glow_short_env


## Live-Kontrast-Slider — driver für den eigenen Contrast-Shader-Postprocess.
## 1.0 = neutral (Layer wird unsichtbar geschaltet, kein unnötiger Pass).
func set_contrast(value: float) -> void:
	if not is_finite(value):
		return
	var safe := clampf(value, 0.5, 2.0)
	_contrast_value = safe
	if _contrast_material:
		_contrast_material.set_shader_parameter("contrast", safe)
	## Sichtbarkeit zentral: an Postprocess-Master UND neutral-Check gekoppelt.
	_sync_contrast_visibility()


func set_saturation(value: float) -> void:
	if not is_finite(value):
		return
	var safe := clampf(value, 0.0, 2.0)
	_saturation_value = safe
	if _contrast_material:
		_contrast_material.set_shader_parameter("saturation", safe)
	_sync_contrast_visibility()


func set_brightness(value: float) -> void:
	if not is_finite(value):
		return
	var safe := clampf(value, 0.5, 2.0)
	_brightness_value = safe
	if _contrast_material:
		_contrast_material.set_shader_parameter("brightness", safe)
	_sync_contrast_visibility()


func _install_overlays() -> void:
	_cleanup_duplicate_fx_layers()
	_spawn_world_environment()
	_spawn_haze_overlay()
	_spawn_contrast_overlay()
	_spawn_crt_overlay()
	## Haze standardmäßig AUS (User-Request — wirkte zu grau).
	set_haze_enabled(false)
	## RENDER-302: Postprocess-Master nach Layer-Install anwenden — deckt den Fall
	## ab, dass set_menu_mode/set_postprocess_enabled vor dem Install liefen.
	_sync_postprocess_state()
	_schedule_shader_prewarm()


const _PREWARM_SHADER_PATHS: Array[String] = [
	"res://shaders/plant_sway.gdshader",
	"res://shaders/xp_gem_pulse.gdshader",
	"res://shaders/MMC_neon_glow.gdshader",
	"res://assets/shaders/screen_invert.gdshader",
	"res://assets/shaders/shield_hit_flash.gdshader",
	"res://assets/shaders/shadow_blur.gdshader",
	"res://assets/shaders/enemy_glitch.gdshader",
	"res://assets/shaders/microwave_zone_fade.gdshader",
	"res://assets/shaders/ceo_mech_phase_glow.gdshader",
]

var _prewarm_done: bool = false


## 1-Frame 2x2-Pixel Shader-Pipeline-Warmup beim Boot (nur echter Renderer, nie headless):
## kompiliert SPIR-V-Pipelines vorab statt mitten im ersten Boss-/Treffer-Frame zu ruckeln.
func _schedule_shader_prewarm() -> void:
	if _prewarm_done or DisplayServer.get_name() == "headless":
		return
	_prewarm_done = true
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var layer := CanvasLayer.new()
	layer.name = "MMCShaderPrewarm"
	layer.layer = -128
	var x := 0.0
	for path: String in _PREWARM_SHADER_PATHS:
		if not ResourceLoader.exists(path):
			continue
		var sh := ResourceLoader.load(path) as Shader
		if sh == null:
			continue
		var rect := ColorRect.new()
		rect.position = Vector2(x, 0.0)
		rect.size = Vector2(2.0, 2.0)
		rect.color = Color(1.0, 1.0, 1.0, 0.004)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = sh
		rect.material = mat
		layer.add_child(rect)
		x += 3.0
	if layer.get_child_count() == 0:
		layer.free()
		return
	tree.root.add_child(layer)
	# Nach 2 Render-Frames komplett freigeben (0 permanente Nodes/Resources).
	tree.process_frame.connect(func() -> void:
		if not is_instance_valid(layer):
			return
		var t2 := get_tree() if is_instance_valid(self) and is_inside_tree() else null
		if t2 == null:
			layer.queue_free()
			return
		t2.process_frame.connect(func() -> void:
			if is_instance_valid(layer):
				layer.queue_free()
		, CONNECT_ONE_SHOT)
	, CONNECT_ONE_SHOT)


func _spawn_world_environment() -> void:
	var existing := get_tree().root.get_node_or_null("MMCWorldEnvironment")
	if existing:
		_world_env = existing as WorldEnvironment
		return
	var we := WorldEnvironment.new()
	we.name = "MMCWorldEnvironment"
	we.environment = _MMC_ENVIRONMENT
	_world_env = we
	get_tree().root.add_child(we)


func _spawn_haze_overlay() -> void:
	var existing := get_tree().root.get_node_or_null("MMCHazeLayer")
	if existing:
		_haze_layer = existing as CanvasLayer
		if _haze_layer.get_child_count() > 0 and _haze_layer.get_child(0) is ColorRect:
			_haze_rect = _haze_layer.get_child(0) as ColorRect
		return
	var layer := CanvasLayer.new()
	layer.name = "MMCHazeLayer"
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.visible = false
	_haze_layer = layer
	var haze := ColorRect.new()
	haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	haze.color = Color(0.6, 0.05, 0.4, 0.025)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	haze.material = mat
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(haze)
	_haze_rect = haze
	get_tree().root.add_child(layer)


func _spawn_contrast_overlay() -> void:
	var existing := get_tree().root.get_node_or_null("MMCContrastLayer")
	if existing:
		_contrast_layer = existing as CanvasLayer
		var existing_rect := _contrast_layer.get_node_or_null("Rect") as ColorRect
		if existing_rect:
			_contrast_material = existing_rect.material as ShaderMaterial
		return
	var layer := CanvasLayer.new()
	layer.name = "MMCContrastLayer"
	layer.layer = 95   ## zwischen Haze (90) und CRT (100)
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.visible = false  ## Default contrast=1.0 → unsichtbar bis Slider bewegt
	var rect := ColorRect.new()
	rect.name = "Rect"
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = _CONTRAST_SHADER
	mat.set_shader_parameter("contrast", _contrast_value)
	mat.set_shader_parameter("saturation", _saturation_value)
	mat.set_shader_parameter("brightness", _brightness_value)
	rect.material = mat
	_contrast_material = mat
	layer.add_child(rect)
	_contrast_layer = layer
	get_tree().root.add_child(layer)


func _spawn_crt_overlay() -> void:
	var existing := get_tree().root.get_node_or_null("MMCCrtOverlay")
	if existing:
		_crt_layer = existing as CanvasLayer
		## Bei Re-Entry Material wieder greifen, sonst funktioniert set_crt_haze_enabled nicht.
		var r := _crt_layer.get_child(0) if _crt_layer.get_child_count() > 0 else null
		if r and (r as CanvasItem) and (r as CanvasItem).material:
			_crt_material = (r as CanvasItem).material as ShaderMaterial
			_apply_crt_defaults(_crt_material)
		return
	var layer := CanvasLayer.new()
	layer.name = "MMCCrtOverlay"
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_crt_layer = layer
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = _CRT_OVERLAY_SHADER
	_apply_crt_defaults(mat)
	rect.material = mat
	_crt_material = mat
	layer.add_child(rect)
	get_tree().root.add_child(layer)


func _apply_crt_defaults(mat: ShaderMaterial) -> void:
	if not mat:
		return
	## Defensive normalisation: überschreibt Legacy-/Debug-Werte (z.B. zu dunkles Vignette).
	mat.set_shader_parameter("scanline_strength", 0.035)
	mat.set_shader_parameter("scanline_density", 720.0)
	mat.set_shader_parameter("scanline_speed", 0.0 if _reduced_motion else 35.0)
	mat.set_shader_parameter("chromatic_offset", 0.0 if (_reduced_motion or _crt_suppressed) else 0.00075)
	mat.set_shader_parameter("vignette_strength", 0.55)
	mat.set_shader_parameter("vignette_inner", 0.50)
	mat.set_shader_parameter("flicker_strength", 0.0 if _reduced_motion else 0.009)
	mat.set_shader_parameter("haze_color", Color(0.45, 0.05, 0.35, 1.0))
	mat.set_shader_parameter("haze_strength", 0.0 if _crt_suppressed else _CRT_HAZE_DEFAULT)


func _cleanup_duplicate_fx_layers() -> void:
	var root := get_tree().root if get_tree() else null
	if not root:
		return
	var keep := {
		"MMCWorldEnvironment": false,
		"MMCHazeLayer": false,
		"MMCContrastLayer": false,
		"MMCCrtOverlay": false,
	}
	for child in root.get_children():
		var node_name := str(child.name)
		for base_name in keep.keys():
			if not node_name.begins_with(base_name):
				continue
			if not keep[base_name]:
				keep[base_name] = true
			else:
				child.queue_free()
			break
