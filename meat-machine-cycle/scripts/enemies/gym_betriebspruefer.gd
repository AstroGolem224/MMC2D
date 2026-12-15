## gym_betriebspruefer.gd
## Mini-Boss. Drains 5 Scrap per hit on player. 0 Scrap → 30 HP damage instead.
## NACHFORDERUNG every 20s: all enemies +20% damage for 5s.
## At 40% HP: scrap drain doubles (10), NACHFORDERUNG every 10s.
## Aktenkofferschlag: melee 60px, 40 dmg, 1.5s stun.
class_name GymBetriebspruefer
extends EnemyBase

const SCRAP_DRAIN_NORMAL: float = 5.0
const SCRAP_DRAIN_RAGE: float = 10.0
const SCRAP_ZERO_HP_PENALTY: float = 30.0
const NACHFORDERUNG_INTERVAL_NORMAL: float = 20.0
const NACHFORDERUNG_INTERVAL_RAGE: float = 10.0
const NACHFORDERUNG_BUFF: float = 0.20
const NACHFORDERUNG_DURATION: float = 5.0
const ATTACK_COOLDOWN: float = 1.8
const MELEE_RANGE: float = 60.0
const MELEE_DAMAGE: float = 24.0
const MELEE_STUN: float = 0.6
const RAGE_HP_THRESHOLD: float = 0.40

var _attack_timer: float = 0.0
var _nachforderung_timer: float = 0.0
var _in_rage: bool = false
var _melee_cooldown: float = 0.0
var _nachforderung_interval: float = NACHFORDERUNG_INTERVAL_NORMAL
var _current_scrap_drain: float = SCRAP_DRAIN_NORMAL


func _ready() -> void:
	super._ready()
	health_component.health_changed.connect(_on_health_changed_rage)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_attack_timer += delta
	_nachforderung_timer += delta
	_melee_cooldown -= delta

	if _nachforderung_timer >= _nachforderung_interval:
		_nachforderung_timer = 0.0
		_trigger_nachforderung()

	var player := _get_target()
	if not player:
		_move_idle(delta)
		return

	var dist := global_position.distance_to(player.global_position)

	## Move toward player (slowly, methodically)
	if dist > (enemy_data.attack_range if enemy_data and enemy_data.attack_range > 0.0 else MELEE_RANGE) * 0.8 or not has_line_of_sight_to_player():
		var dir := get_navigation_direction_to_player()
		velocity = dir * enemy_data.move_speed * move_speed_multiplier + knockback_velocity
	else:
		velocity = knockback_velocity
	move_and_slide()

	## Contact / melee attack
	if dist <= (enemy_data.attack_range if enemy_data and enemy_data.attack_range > 0.0 else MELEE_RANGE) and _attack_timer >= (enemy_data.attack_cooldown if enemy_data and enemy_data.attack_cooldown > 0.0 else ATTACK_COOLDOWN):
		_attack_timer = 0.0
		_do_melee_hit(player)


func _move_idle(_delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()


func _do_melee_hit(player: Node2D) -> void:
	var player_hc := player.get_node_or_null("HealthComponent") as HealthComponent
	if not player_hc:
		return

	## Scrap drain — attempt via player method first, fallback to EventBus
	var _scrap_drained: float = 0.0
	if player.has_method("drain_scrap"):
		_scrap_drained = player.drain_scrap(_current_scrap_drain)
	else:
		## Fallback: emit negative scrap event; actual deduction handled by listener
		if EventBus.has_signal("scrap_gained"):
			EventBus.scrap_gained.emit(-_current_scrap_drain)
		_scrap_drained = _current_scrap_drain

	## If player was at 0 scrap, deal HP damage
	var player_scrap: float = player.get("scrap") if player.get("scrap") != null else 1.0
	if player_scrap <= 0.0:
		## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
		player.take_damage(SCRAP_ZERO_HP_PENALTY * outgoing_damage_multiplier, self)

	## Aktenkofferschlag on melee range — stun
	if _melee_cooldown <= 0.0:
		_melee_cooldown = 6.0
		player.take_damage((enemy_data.damage_on_contact if enemy_data and enemy_data.damage_on_contact > 0.0 else MELEE_DAMAGE) * outgoing_damage_multiplier, self)
		if player.has_method("stun"):
			player.stun(MELEE_STUN)


func _trigger_nachforderung() -> void:
	var enemies := EnemyQueryCache.get_enemies()
	var buffed: Array[Node] = []
	for enemy in enemies:
		if enemy == self or not is_instance_valid(enemy):
			continue
		enemy.outgoing_damage_multiplier += NACHFORDERUNG_BUFF
		buffed.append(enemy)
	## Remove buff after duration (coroutine)
	_revert_nachforderung(buffed)


func _revert_nachforderung(buffed: Array[Node]) -> void:
	await get_tree().create_timer(NACHFORDERUNG_DURATION).timeout
	for enemy in buffed:
		if is_instance_valid(enemy):
			enemy.outgoing_damage_multiplier -= NACHFORDERUNG_BUFF


func _on_health_changed_rage(_old: float, current: float, max_hp: float) -> void:
	if max_hp <= 0.0:
		return
	if not _in_rage and current / max_hp <= RAGE_HP_THRESHOLD:
		_in_rage = true
		_current_scrap_drain = SCRAP_DRAIN_RAGE
		_nachforderung_interval = NACHFORDERUNG_INTERVAL_RAGE
		_nachforderung_timer = 0.0  ## Trigger immediately
