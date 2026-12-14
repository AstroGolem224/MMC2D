## ScreenFX — Autoload. Zentraler Vollbild-Flash-Helper.
## GD-REV P1.3 / ADR-3: deckelt die Flash-Alpha unter Reduced Motion zentral,
## statt den Blitz komplett zu entfernen (er bleibt Teil des Attack-Telegraphs).
## Boss-/Waffen-Scripts delegieren ihre lokalen Flash-Funktionen hierher.
extends Node

## Max. Alpha eines Vollbild-Flashs, wenn Reduced Motion aktiv ist.
const REDUCED_MOTION_FLASH_ALPHA_CAP: float = 0.20


## Liefert die ggf. gedeckelte Alpha fuer eine angeforderte Flash-Farbe.
## Reine Funktion → direkt testbar ohne SceneTree.
func capped_alpha(requested_alpha: float, reduced_motion: bool) -> float:
	if reduced_motion:
		return minf(requested_alpha, REDUCED_MOTION_FLASH_ALPHA_CAP)
	return requested_alpha


## Spawnt einen Vollbild-ColorRect-Flash auf einer CanvasLayer und faded ihn aus.
## host: beliebiger Node im aktuellen SceneTree (Quelle fuer current_scene).
func flash(host: Node, color: Color, duration: float) -> void:
	if host == null or not host.is_inside_tree():
		return
	var tree := host.get_tree()
	if tree == null or tree.current_scene == null:
		return
	var rm := SettingsManager != null and SettingsManager.get_reduced_motion()
	var out_color := color
	out_color.a = capped_alpha(color.a, rm)

	var layer := CanvasLayer.new()
	layer.layer = 100
	var rect := ColorRect.new()
	rect.color = out_color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	tree.current_scene.add_child(layer)

	# ignore_time_scale: Flash faded auch waehrend eines aktiven Freeze/Slow-Mo.
	var tw := layer.create_tween().set_ignore_time_scale(true)
	tw.tween_property(rect, "color:a", 0.0, duration)
	tw.tween_callback(layer.queue_free)


# GPU-05: preload statt load() — vermeidet Shader-Compile/Load-Hitch beim ersten
# invert_flash() der Session (faellt sonst exakt in den CEO-Mech P3-Einstieg).
const _INVERT_SHADER: Shader = preload("res://assets/shaders/screen_invert.gdshader")


## Vollbild-Farb-Invertierungs-Flash (z.B. CEO-Mech Phase-3-Einstieg, "farbinvertierter
## Screen-Flash"). Startet voll invertiert und faded ueber [duration] zurueck auf normal.
## Respektiert Reduced Motion (deckelt die Invert-Staerke).
func invert_flash(host: Node, duration: float = 0.25) -> void:
	if host == null or not host.is_inside_tree():
		return
	var tree := host.get_tree()
	if tree == null or tree.current_scene == null:
		return
	var rm := SettingsManager != null and SettingsManager.get_reduced_motion()
	var start_amount := capped_alpha(1.0, rm)

	var mat := ShaderMaterial.new()
	mat.shader = _INVERT_SHADER
	mat.set_shader_parameter("amount", start_amount)

	var layer := CanvasLayer.new()
	layer.layer = 100
	var rect := ColorRect.new()
	rect.material = mat
	rect.color = Color(1.0, 1.0, 1.0, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	tree.current_scene.add_child(layer)

	var tw := layer.create_tween().set_ignore_time_scale(true)
	tw.tween_method(
		func(v: float) -> void: mat.set_shader_parameter("amount", v),
		start_amount, 0.0, duration)
	tw.tween_callback(layer.queue_free)
