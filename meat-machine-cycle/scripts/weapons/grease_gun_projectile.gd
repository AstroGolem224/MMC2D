class_name GreaseGunProjectile
extends Projectile
## Robert — Industrial Grease Gun Projektil
## Setzt Knockback (450) und SLOWED (3s) direkt in _ready().
## Kein Eingriff in weapon_data noetig — Konfiguration ist selbststaendig.

const SLOW_DURATION := 3.0
const _SLOWED_DATA  := preload("res://resources/status_effects/slowed_status.tres")
const _DRECK_TEX    := preload("res://assets/weapons/sliced_projectiles/vfx_dreck_einschlag.png")
const _HIT_VFX      := preload("res://scripts/vfx/sprite_hit_vfx.gd")
static var _slowed_template: StatusEffectData = null


func _ready() -> void:
	super()
	_apply_grease_config()


## PERF-204: Knockback + SLOWED-Status werden in _ready() gesetzt, das bei Pool-Reuse aber
## NICHT erneut feuert — und _reset_for_reuse() nullt _status_effect defensiv. Daher hier
## (läuft bei jedem acquire) die selbstständige Konfiguration erneut anwenden.
func _reset_flight_state() -> void:
	_apply_grease_config()


func _apply_grease_config() -> void:
	knockback_force = 450.0
	if _slowed_template == null:
		_slowed_template = _SLOWED_DATA.duplicate() as StatusEffectData
		_slowed_template.duration = SLOW_DURATION
	set_status(_slowed_template, 1.0)


func _on_area_entered(area: Area2D) -> void:
	if not _hit and area is Hurtbox and not (area as Hurtbox).is_player:
		if not (area.get_instance_id() in _hit_rids) and not (SettingsManager and SettingsManager.vfx_disabled()):
			var vfx := _HIT_VFX.new()
			vfx.setup(_DRECK_TEX, 40.0)
			vfx.global_position = global_position
			SceneHelper.spawn_into_scene(get_tree(), vfx)
	super._on_area_entered(area)
