## ScreenFX — Autoload. Zentraler Vollbild-Flash-Helper.
## GD-REV P1.3 / ADR-3: deckelt die Flash-Alpha unter Reduced Motion zentral,
## statt den Blitz komplett zu entfernen (er bleibt Teil des Attack-Telegraphs).
## Boss-/Waffen-Scripts delegieren ihre lokalen Flash-Funktionen hierher.
extends Node

## Max. Alpha eines Vollbild-Flashs, wenn Reduced Motion aktiv ist.
const REDUCED_MOTION_FLASH_ALPHA_CAP: float = 0.20

# GPU-05: preload statt load() — vermeidet Shader-Compile/Load-Hitch beim ersten
# invert_flash() der Session (faellt sonst exakt in den CEO-Mech P3-Einstieg).
const _INVERT_SHADER: Shader = preload("res://assets/shaders/screen_invert.gdshader")

var _flash_layer: CanvasLayer = null
var _flash_rect: ColorRect = null
var _flash_color: Color = Color.TRANSPARENT
var _flash_start_a: float = 0.0
var _flash_elapsed: float = 0.0
var _flash_duration: float = 0.0
var _flash_active: bool = false

var _invert_layer: CanvasLayer = null
var _invert_rect: ColorRect = null
var _invert_mat: ShaderMaterial = null
var _invert_start: float = 0.0
var _invert_elapsed: float = 0.0
var _invert_duration: float = 0.0
var _invert_active: bool = false

var _last_ticks_usec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") \
			and not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)


func _on_reduced_motion_changed(enabled: bool) -> void:
	if not enabled:
		return
	if _flash_active:
		_flash_start_a = minf(_flash_start_a, REDUCED_MOTION_FLASH_ALPHA_CAP)
		if is_instance_valid(_flash_rect):
			_flash_rect.color.a = minf(_flash_rect.color.a, _flash_start_a)
	if _invert_active:
		_invert_start = minf(_invert_start, REDUCED_MOTION_FLASH_ALPHA_CAP)
		if _invert_mat:
			var cur := float(_invert_mat.get_shader_parameter("amount"))
			_invert_mat.set_shader_parameter("amount", minf(cur, _invert_start))


## Liefert die ggf. gedeckelte Alpha fuer eine angeforderte Flash-Farbe.
## Reine Funktion → direkt testbar ohne SceneTree.
func capped_alpha(requested_alpha: float, reduced_motion: bool) -> float:
	if not is_finite(requested_alpha):
		return 0.0
	if reduced_motion:
		return minf(requested_alpha, REDUCED_MOTION_FLASH_ALPHA_CAP)
	return requested_alpha


func _ensure_flash_overlay() -> void:
	if is_instance_valid(_flash_layer) and is_instance_valid(_flash_rect):
		return
	_flash_layer = CanvasLayer.new()
	_flash_layer.name = "ScreenFXFlashLayer"
	_flash_layer.layer = 100
	_flash_layer.visible = false
	_flash_rect = ColorRect.new()
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_layer.add_child(_flash_rect)
	add_child(_flash_layer)


func _ensure_invert_overlay() -> void:
	if is_instance_valid(_invert_layer) and is_instance_valid(_invert_rect) and _invert_mat != null:
		return
	_invert_mat = ShaderMaterial.new()
	_invert_mat.shader = _INVERT_SHADER
	_invert_mat.set_shader_parameter("amount", 0.0)
	_invert_layer = CanvasLayer.new()
	_invert_layer.name = "ScreenFXInvertLayer"
	_invert_layer.layer = 100
	_invert_layer.visible = false
	_invert_rect = ColorRect.new()
	_invert_rect.material = _invert_mat
	_invert_rect.color = Color.WHITE
	_invert_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_invert_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_invert_layer.add_child(_invert_rect)
	add_child(_invert_layer)


## Spawnt einen Vollbild-ColorRect-Flash auf der persistenten CanvasLayer und faded ihn aus.
## host: beliebiger Node im aktuellen SceneTree (Guard fuer aktiven Tree).
func flash(host: Node, color: Color, duration: float) -> void:
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	if not is_finite(duration) or duration <= 0.0:
		return
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var tree := host.get_tree()
	if tree == null or tree.current_scene == null:
		return
	var rm := SettingsManager != null and SettingsManager.get_reduced_motion()
	var vfx_scale := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var out_alpha := capped_alpha(color.a, rm) * vfx_scale
	if not is_finite(out_alpha) or out_alpha <= 0.001:
		return

	_ensure_flash_overlay()
	_flash_color = Color(color.r, color.g, color.b, out_alpha)
	_flash_start_a = out_alpha
	_flash_elapsed = 0.0
	_flash_duration = duration
	_flash_active = true
	_flash_rect.color = _flash_color
	_flash_layer.visible = true
	if not is_processing():
		_last_ticks_usec = Time.get_ticks_usec()
		set_process(true)


## Vollbild-Farb-Invertierungs-Flash (z.B. CEO-Mech Phase-3-Einstieg, "farbinvertierter
## Screen-Flash"). Startet voll invertiert und faded ueber [duration] zurueck auf normal.
## Respektiert Reduced Motion (deckelt die Invert-Staerke) und VFX-Alpha.
func invert_flash(host: Node, duration: float = 0.25) -> void:
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	if not is_finite(duration) or duration <= 0.0:
		return
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var tree := host.get_tree()
	if tree == null or tree.current_scene == null:
		return
	var rm := SettingsManager != null and SettingsManager.get_reduced_motion()
	var vfx_scale := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var start_amount := capped_alpha(1.0, rm) * vfx_scale
	if not is_finite(start_amount) or start_amount <= 0.001:
		return

	_ensure_invert_overlay()
	_invert_start = start_amount
	_invert_elapsed = 0.0
	_invert_duration = duration
	_invert_active = true
	_invert_mat.set_shader_parameter("amount", start_amount)
	_invert_layer.visible = true
	if not is_processing():
		_last_ticks_usec = Time.get_ticks_usec()
		set_process(true)


func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	# Real-time dt (ignore_time_scale): Flash faded auch waehrend eines aktiven Freeze/Slow-Mo.
	var dt := clampf(float(now_usec - _last_ticks_usec) * 0.000001, 0.0, 0.1)
	_last_ticks_usec = now_usec

	if _flash_active:
		_flash_elapsed += dt
		if not is_finite(_flash_duration) or _flash_duration <= 0.0 or _flash_elapsed >= _flash_duration:
			_flash_active = false
			if is_instance_valid(_flash_layer):
				_flash_layer.visible = false
		elif is_instance_valid(_flash_rect):
			var frac := 1.0 - (_flash_elapsed / _flash_duration)
			_flash_rect.color = Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_start_a * frac)

	if _invert_active:
		_invert_elapsed += dt
		if not is_finite(_invert_duration) or _invert_duration <= 0.0 or _invert_elapsed >= _invert_duration:
			_invert_active = false
			if _invert_mat:
				_invert_mat.set_shader_parameter("amount", 0.0)
			if is_instance_valid(_invert_layer):
				_invert_layer.visible = false
		elif _invert_mat:
			var frac := 1.0 - (_invert_elapsed / _invert_duration)
			_invert_mat.set_shader_parameter("amount", _invert_start * frac)

	if not _flash_active and not _invert_active:
		set_process(false)


func _exit_tree() -> void:
	if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") \
			and SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)
	_invert_mat = null
