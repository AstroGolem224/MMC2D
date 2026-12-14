class_name PassiveUnterlassungserklaerung
extends PassiveEffectBase
## Maxim — Unterlassungserklaerung
## Bei erhaltenem Schaden: Angreifer erhaelt SLOWED + SILENCED (3s).
## Maxim erhaelt einen Speed-Boost der ueber 1.5s ausschwingen (Stuhl-Drift).

const SLOW_DURATION := 3.0
const SILENCE_DURATION := 3.0
const ROLL_AWAY_SPEED := 120.0
const ROLL_AWAY_DURATION := 1.5

const _SLOWED_DATA := preload("res://resources/status_effects/slowed_status.tres")
const _SILENCED_DATA := preload("res://resources/status_effects/silenced_status.tres")

var _pre_drift_speed: float = 0.0
var _drift_tween: Tween


func _on_passive_setup() -> void:
	if EventBus:
		EventBus.player_damaged.connect(_on_player_took_damage)


func _on_player_took_damage(_amount: float, source: Node) -> void:
	if not is_instance_valid(controller):
		return

	if is_instance_valid(source) and source.has_method("apply_status"):
		var slowed := _SLOWED_DATA.duplicate() as StatusEffectData
		slowed.duration = SLOW_DURATION
		var silenced := _SILENCED_DATA.duplicate() as StatusEffectData
		silenced.duration = SILENCE_DURATION
		source.apply_status(slowed, controller)
		source.apply_status(silenced, controller)

		if source is Node2D:
			# Host/SP zeigt lokal an, Koop repliziert an Clients (rein visuell).
			FloatingCombatText.spawn(controller, (source as Node2D).global_position, "VERKLAGT!", Color(0.8, 0.0, 1.0), 16)

	_apply_drift_boost()


func _apply_drift_boost() -> void:
	if not stats:
		return
	# Tween laeuft noch: Basis-Speed merken, vorher gespeichert. Sonst aktuell.
	if not (_drift_tween and _drift_tween.is_valid()):
		_pre_drift_speed = stats.move_speed
	else:
		_drift_tween.kill()
	stats.move_speed = _pre_drift_speed + ROLL_AWAY_SPEED
	_drift_tween = controller.create_tween()
	_drift_tween.tween_property(stats, "move_speed", _pre_drift_speed, ROLL_AWAY_DURATION) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func cleanup() -> void:
	if _drift_tween and _drift_tween.is_valid():
		_drift_tween.kill()
	if stats and _pre_drift_speed > 0.0:
		stats.move_speed = _pre_drift_speed
	if EventBus and EventBus.player_damaged.is_connected(_on_player_took_damage):
		EventBus.player_damaged.disconnect(_on_player_took_damage)
