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
const MAX_TEMP_ARMOR: float = 50.0

var _temp_armor_added: float = 0.0
var _regen_timer: Timer = null
var _connected: bool = false


func _on_effect_applied() -> void:
	if EventBus and not _connected:
		EventBus.player_healed.connect(_on_player_healed)
		_connected = true
	_start_regen_timer()


func _on_stack_added() -> void:
	pass


func _start_regen_timer() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if is_instance_valid(_regen_timer):
		return
	if not is_instance_valid(player_node) or not player_node.is_inside_tree():
		return
	_regen_timer = Timer.new()
	_regen_timer.name = "CyberOrganikRegenTimer"
	_regen_timer.wait_time = ARMOR_REGEN_INTERVAL
	_regen_timer.one_shot = false
	_regen_timer.timeout.connect(_on_regen_tick)
	player_node.add_child(_regen_timer)
	_regen_timer.start()


func _on_regen_tick() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(player_node) or not owner_stats:
		cleanup()
		return
	var headroom: float = maxf(0.0, MAX_TEMP_ARMOR - _temp_armor_added)
	var delta: float = minf(ARMOR_REGEN_AMOUNT, headroom)
	if delta <= 0.0:
		return
	## Bug #19 (2026-05-28): Addiere zu temp_armor statt zur Base armor —
	## HUD kann die transiente Cyber-Organik-Schicht jetzt als separate Bar
	## anzeigen, get_effective_armor() summiert beide für die Damage-Reduktion.
	owner_stats.temp_armor += delta
	_temp_armor_added += delta
	if EventBus:
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = player_node
		EventBus.stats_recalculated.emit()
		EventBus.active_event_player = prev_ep


func _on_player_healed(amount: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_finite(amount) or amount <= 0.0:
		return
	if not is_instance_valid(player_node):
		return
	if EventBus and not EventBus.is_event_for_player(player_node):
		return
	if not owner_stats:
		return
	if owner_stats.current_hp < owner_stats.max_hp:
		return
	# HP ist voll → konvertiere Heilungs-Ueberschuss zu temp. Armor (gedeckelt)
	var headroom: float = maxf(0.0, MAX_TEMP_ARMOR - _temp_armor_added)
	var bonus: float = minf(amount * TEMP_ARMOR_PER_HEAL, headroom)
	if bonus <= 0.0:
		return
	owner_stats.temp_armor += bonus
	_temp_armor_added += bonus
	if EventBus:
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = player_node
		EventBus.stats_recalculated.emit()
		EventBus.active_event_player = prev_ep


func cleanup() -> void:
	if is_instance_valid(_regen_timer):
		_regen_timer.stop()
		if _regen_timer.timeout.is_connected(_on_regen_tick):
			_regen_timer.timeout.disconnect(_on_regen_tick)
		_regen_timer.queue_free()
	_regen_timer = null
	if owner_stats and _temp_armor_added > 0.0:
		owner_stats.temp_armor = maxf(0.0, owner_stats.temp_armor - _temp_armor_added)
	_temp_armor_added = 0.0
	if EventBus and _connected and EventBus.player_healed.is_connected(_on_player_healed):
		EventBus.player_healed.disconnect(_on_player_healed)
	_connected = false
