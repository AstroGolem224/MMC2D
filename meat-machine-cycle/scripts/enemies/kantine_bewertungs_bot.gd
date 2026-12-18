## kantine_bewertungs_bot.gd
## Support-Buffer. Gibt Feinden im 200px-Radius +40% Armor-Resistenz (incoming_damage_multiplier).
## Repositioniert sich alle 8s zum naechsten Feind-Cluster-Zentrum.
## Fragil (60 HP), kein Angriff. Muss priorisiert werden.
## SILENCED: Aura sofort deaktiviert. CONFUSED: bewegt sich zum Spieler statt zu Feinden.

class_name KantineBewertungsBot
extends EnemyBase

const AURA_RADIUS: float = 200.0
const AURA_RADIUS_SQ: float = AURA_RADIUS * AURA_RADIUS
const ARMOR_BUFF: float = 0.40
const AURA_PULSE_INTERVAL: float = 1.5
const REPOSITION_INTERVAL: float = 8.0
const REPOSITION_SPEED: float = 110.0

var _aura_timer: float = 0.0
var _reposition_timer: float = randf_range(2.0, 6.0)
var _reposition_target: Vector2 = Vector2.ZERO
var _buffed_targets: Array[EnemyBase] = []
var _applied_buffs: Dictionary = {}
var _aura_enabled: bool = true


func _ready() -> void:
	super._ready()
	add_to_group("bewertungs_bot")


func _exit_tree() -> void:
	_remove_armor_buffs()
	super._exit_tree()


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_reposition_timer -= delta
	if _reposition_timer <= 0.0:
		_reposition_timer = REPOSITION_INTERVAL
		_calculate_reposition()
	_aura_timer += delta
	if _aura_timer >= AURA_PULSE_INTERVAL:
		_aura_timer = 0.0
		_pulse_aura()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if _reposition_target == Vector2.ZERO:
		return
	var dist := global_position.distance_to(_reposition_target)
	if dist > 20.0:
		velocity = (_reposition_target - global_position).normalized() * REPOSITION_SPEED * move_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()


func _calculate_reposition() -> void:
	# CONFUSED: drift toward player instead
	if _status_component and is_instance_valid(_status_component):
		if StatusEffectData.StatusType.CONFUSED in _status_component._active:
			if is_instance_valid(target):
				_reposition_target = target.global_position + Vector2(randf_range(-40, 40), randf_range(-40, 40))
			return
	# Normal: find centroid of nearest enemies
	var nearby: Array[Vector2] = []
	for node in EnemyQueryCache.get_enemies():
		if not is_instance_valid(node) or node == self or not node is EnemyBase:
			continue
		var dist_sq := global_position.distance_squared_to(node.global_position)
		if dist_sq <= 350.0 * 350.0:
			nearby.append(node.global_position)
	if nearby.is_empty():
		return
	var centroid := Vector2.ZERO
	for p in nearby:
		centroid += p
	centroid /= nearby.size()
	_reposition_target = centroid


func _remove_armor_buffs() -> void:
	for e in _buffed_targets:
		if is_instance_valid(e) and e != self:
			e.incoming_damage_multiplier += float(_applied_buffs.get(e, 0.0))
	_buffed_targets.clear()
	_applied_buffs.clear()


func _pulse_aura() -> void:
	# Remove buff from previous targets (symmetric delta preserves WEAKENED > 1.0)
	_remove_armor_buffs()

	# SILENCED: skip re-application
	if not can_attack:
		_aura_enabled = false
		return
	_aura_enabled = true

	# Apply buff to new targets
	for node in EnemyQueryCache.get_enemies():
		## Freed-Check zuerst: EnemyQueryCache kann stale Refs zu queue_freed Nodes halten.
		## Ohne diesen Guard crasht der `is`-Operator auf bereits freigegebenen Instanzen.
		if not is_instance_valid(node) or node == self or not node is EnemyBase:
			continue
		var e := node as EnemyBase
		if global_position.distance_squared_to(e.global_position) <= AURA_RADIUS_SQ:
			var actual := minf(ARMOR_BUFF, e.incoming_damage_multiplier - 0.1)
			if actual > 0.0:
				e.incoming_damage_multiplier -= actual
				_buffed_targets.append(e)
				_applied_buffs[e] = actual


func _on_died() -> void:
	_remove_armor_buffs()
	super._on_died()
