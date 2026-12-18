class_name FloatingCombatText
extends Node2D
## Selbst-animierender Floating-Text für Passive-Feedback (VERKLAGT! / NOTFALL-BREMSE! /
## AKTE GESCHLOSSEN). Rein visuell: steigt auf, blendet aus, gibt sich selbst frei.
##
## Replizierbar: wird via wave_arena_main._coop_spawn_effect_class an Koop-Clients
## verteilt (init_props werden VOR _ready gesetzt). Die statische spawn()-Hilfe macht
## beides in einem — lokale Anzeige (Host/SP) + Client-Replikation.

const _SCRIPT_PATH := "res://scripts/passives/floating_combat_text.gd"
const _MAX_ACTIVE: int = 24

static var _active_count: int = 0

var text: String = ""
var color: Color = Color.WHITE
var font_size: int = 16
var rise: float = 50.0
var dur: float = 0.8
var _counted: bool = false


func _ready() -> void:
	if _active_count >= _MAX_ACTIVE or (SettingsManager and (SettingsManager.vfx_disabled() or not SettingsManager.get_show_damage_numbers())):
		queue_free()
		return
	_active_count += 1
	_counted = true
	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var vfx_alpha: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	# Label als Kind animieren (lokal) — unabhängig davon, wann der RPC-Handler die
	# global_position des Knotens setzt (passiert erst NACH add_child auf Clients).
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	lbl.modulate.a = vfx_alpha
	lbl.position = Vector2(0.0 if reduced_motion else randf_range(-20.0, 20.0), -40.0)
	add_child(lbl)
	var tw := create_tween()
	if not reduced_motion and rise != 0.0:
		tw.tween_property(lbl, "position:y", lbl.position.y - rise, dur)
		tw.parallel().tween_property(lbl, "modulate:a", 0.0, dur).set_delay(0.2)
	else:
		tw.tween_property(lbl, "modulate:a", 0.0, dur).set_delay(0.2)
	tw.tween_callback(queue_free)


func _exit_tree() -> void:
	if _counted:
		_counted = false
		_active_count = maxi(0, _active_count - 1)


## Zeigt einen Floating-Text bei pos an (Host/SP lokal) und repliziert ihn im Koop
## an alle Clients. controller = Node mit Tree-Zugang (CharacterController im Spiel).
static func spawn(controller: Node, pos: Vector2, txt: String, col: Color, size: int = 16) -> void:
	if not is_instance_valid(controller) or not controller.is_inside_tree():
		return
	if not is_finite(pos.x) or not is_finite(pos.y):
		return
	var tree := controller.get_tree()
	if not tree:
		return
	# Lokal (Host/SP): direkt in die aktuelle Szene (nur wenn lokal sichtbar & unter Cap).
	var local_allowed: bool = _active_count < _MAX_ACTIVE and (
		not SettingsManager or (not SettingsManager.vfx_disabled() and SettingsManager.get_show_damage_numbers())
	)
	var scene_root := tree.current_scene
	if local_allowed and is_instance_valid(scene_root):
		var node := FloatingCombatText.new()
		node.text = txt
		node.color = col
		node.font_size = size
		scene_root.add_child(node)
		node.global_position = pos
	# Koop: Clients erhalten eine identische Kopie über den generischen Effekt-RPC
	# (Schaden/Logik gibt es hier keinen — rein visuell; Client prüft eigenes Setting in _ready).
	if CoopManager.is_coop() and CoopManager.is_host():
		var arena := tree.get_first_node_in_group("wave_arena")
		if is_instance_valid(arena) and arena.has_method("_coop_spawn_effect_class"):
			arena.call("_coop_spawn_effect_class", _SCRIPT_PATH, pos,
				{"text": txt, "color": col, "font_size": size})
