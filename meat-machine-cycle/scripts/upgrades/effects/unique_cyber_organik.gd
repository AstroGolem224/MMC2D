class_name UniqueCyberOrganik
extends UpgradeEffectBase
## Cyber-Organik (UNIQUE, Cross-Tag FLESH+CHROME): Armor regeneriert 1/10s.
## Ueberschuss-Lifesteal (Heilung wenn HP voll) → temporaere Armor-Erhoehung.
##
## Implementierung: SceneTree-Timer fuer Armor-Regen.
## player_healed-Listener prueft ob HP voll → konvertiert Heilung zu temp. Armor.

const ARMOR_REGEN_INTERVAL: float = 10.0
const ARMOR_REGEN_AMOUNT: float = 1.0
const TEMP_ARMOR_PER_HEAL: float = 0.5  # 50% der Ueberschuss-Heilung → Armor

var _temp_armor_added: float = 0.0
var _timer_active: bool = false
var _connected: bool = false


func _on_effect_applied() -> void:
	if EventBus and not _connected:
		EventBus.player_healed.connect(_on_player_healed)
		_connected = true
	_start_regen_timer()


func _on_stack_added() -> void:
	pass


func _start_regen_timer() -> void:
	if _timer_active:
		return
	if not player_node or not is_instance_valid(player_node):
		return
	_timer_active = true
	await player_node.get_tree().create_timer(ARMOR_REGEN_INTERVAL).timeout
	_timer_active = false
	if not is_instance_valid(player_node) or not owner_stats:
		return
	## Bug #19 (2026-05-28): Addiere zu temp_armor statt zur Base armor —
	## HUD kann die transiente Cyber-Organik-Schicht jetzt als separate Bar
	## anzeigen, get_effective_armor() summiert beide für die Damage-Reduktion.
	owner_stats.temp_armor += ARMOR_REGEN_AMOUNT
	_temp_armor_added += ARMOR_REGEN_AMOUNT
	if EventBus:
		EventBus.stats_recalculated.emit()
	_start_regen_timer()


func _on_player_healed(amount: float) -> void:
	if not owner_stats:
		return
	if owner_stats.current_hp < owner_stats.max_hp:
		return
	# HP ist voll → konvertiere Heilungs-Ueberschuss zu temp. Armor
	var bonus: float = amount * TEMP_ARMOR_PER_HEAL
	owner_stats.temp_armor += bonus
	_temp_armor_added += bonus
	if EventBus:
		EventBus.stats_recalculated.emit()


func cleanup() -> void:
	if owner_stats and _temp_armor_added > 0.0:
		owner_stats.temp_armor = maxf(0.0, owner_stats.temp_armor - _temp_armor_added)
	_temp_armor_added = 0.0
	_timer_active = false
	if EventBus and _connected and EventBus.player_healed.is_connected(_on_player_healed):
		EventBus.player_healed.disconnect(_on_player_healed)
	_connected = false
