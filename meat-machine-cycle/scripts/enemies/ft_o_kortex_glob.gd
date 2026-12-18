## ft_o_kortex_glob.gd
## Schwerer Schild-Tank. Schild absorbiert 3 Treffer (unabhaengig von Schadenshoehe).
## Schildbruch: 1.8s Stun. Schild regeneriert nach 10s.

class_name FtOKortexGlob
extends EnemyBase

const SHIELD_HITS: int = 3
const SHIELD_REGEN_TIME: float = 10.0
const STUN_DURATION: float = 1.8

var _shield_hits_remaining: int = SHIELD_HITS
var _shield_active: bool = true
var _shield_regen_timer: float = 0.0
var _shield_overlay: ColorRect = null


func _ready() -> void:
	super._ready()
	_create_shield_overlay()
	EnemyIdleAnim.start_bob(sprite as Node2D, 1.4, 1.3)


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if _shield_active:
		return
	_shield_regen_timer += delta
	if _shield_regen_timer >= SHIELD_REGEN_TIME:
		_restore_shield()


func _on_hit_received(damage: float, knockback_force: float, direction: Vector2, source: Node) -> void:
	if _shield_active:
		_shield_hits_remaining -= 1
		if is_instance_valid(_shield_overlay) and not (SettingsManager and SettingsManager.get_reduced_motion()):
			_shield_overlay.color = Color(0.5, 0.9, 0.3, 0.9)
			var tw := create_tween()
			tw.tween_property(_shield_overlay, "color", Color(0.2, 0.7, 0.1, 0.45), 0.25)
		if _shield_hits_remaining <= 0:
			_break_shield()
		_flash_white()
		var tree := get_tree()
		if tree and is_instance_valid(tree.current_scene):
			DamageNumber.spawn(tree.current_scene, global_position, 0.0, false)
		return
	super._on_hit_received(damage, knockback_force, direction, source)


func _break_shield() -> void:
	_shield_active = false
	_shield_regen_timer = 0.0
	if _shield_overlay:
		_shield_overlay.visible = false
	stun(STUN_DURATION)
	if EventBus:
		EventBus.enemy_damaged.emit(self, 0.0)


func _restore_shield() -> void:
	_shield_hits_remaining = SHIELD_HITS
	_shield_active = true
	_shield_regen_timer = 0.0
	if _shield_overlay:
		_shield_overlay.visible = true
		_shield_overlay.color = Color(0.2, 0.7, 0.1, 0.45)


func _create_shield_overlay() -> void:
	_shield_overlay = ColorRect.new()
	_shield_overlay.size = Vector2(34.0, 34.0)
	_shield_overlay.position = Vector2(-17.0, -17.0)
	_shield_overlay.color = Color(0.2, 0.7, 0.1, 0.45)
	_shield_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE if _shield_overlay is Control else 0
	add_child(_shield_overlay)
