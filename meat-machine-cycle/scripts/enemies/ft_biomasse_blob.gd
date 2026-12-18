## ft_biomasse_blob.gd
## Tank-Gegner mit Zwei-Treffer-Schild. Langsam aber hoher Kontaktschaden.
## Schild absorbiert 2 Treffer (unabhaengig von Schadenshoehe).
## Schildbruch: 1.5s Stun-Fenster. FROZEN verlaengert auf 3s.
## Schild regeneriert nach 8s. SILENCED verhindert Regeneration.
## Schwaeche: schnelle Burst-Waffen (Tacker, Staplerpistole) brechen Schild in 2 Bursts.

class_name FtBiomassBlob
extends EnemyBase

const SHIELD_HITS: int = 2
const SHIELD_REGEN_TIME: float = 8.0
const STUN_BASE: float = 1.5
const STUN_FROZEN: float = 3.0

## Schild-Visualisierung: Overlay-Rechteck ueber dem Sprite
var _shield_hits_remaining: int = SHIELD_HITS
var _shield_active: bool = true
var _shield_regen_timer: float = 0.0


func _ready() -> void:
	super._ready()
	_apply_shield_tint()


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if not _shield_active:
		if can_attack:
			_shield_regen_timer += delta
			if _shield_regen_timer >= SHIELD_REGEN_TIME:
				_restore_shield()


func _on_hit_received(damage: float, knockback_force: float, direction: Vector2, source: Node) -> void:
	if _shield_active:
		_shield_hits_remaining -= 1
		if _shield_hits_remaining <= 0:
			_break_shield()
		_flash_white()
		DamageNumber.spawn(get_tree().current_scene, global_position, 0.0, false)
		return
	super._on_hit_received(damage, knockback_force, direction, source)


func _break_shield() -> void:
	_shield_active = false
	_shield_regen_timer = 0.0
	if sprite:
		sprite.modulate = Color.WHITE
	var stun_duration := STUN_FROZEN if _is_frozen() else STUN_BASE
	stun(stun_duration)
	if EventBus:
		EventBus.enemy_damaged.emit(self, 0.0)


func _restore_shield() -> void:
	_shield_hits_remaining = SHIELD_HITS
	_shield_active = true
	_shield_regen_timer = 0.0
	_apply_shield_tint()


func _apply_shield_tint() -> void:
	if sprite and _shield_active:
		sprite.modulate = Color(0.72, 0.88, 1.0, 1.0)


func _is_frozen() -> bool:
	if not _status_component or not is_instance_valid(_status_component):
		return false
	return StatusEffectData.StatusType.FROZEN in _status_component._active
