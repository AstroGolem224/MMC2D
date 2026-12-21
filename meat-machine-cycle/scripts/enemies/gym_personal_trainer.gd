## gym_personal_trainer.gd
## Buffer / Snare. Aura 220px (+25% speed, +15% dmg to allies every 2s).
## Widerstandsband snare every 4s if player in 180px. Rage on last ally death.
## BURNING deaktiviert Aura UND Bands fuer 4s (Briefing: Motivations-Aura
## erlischt solange er brennt).
class_name GymPersonalTrainer
extends EnemyBase

const AURA_RADIUS: float = 220.0
const AURA_RADIUS_SQ: float = AURA_RADIUS * AURA_RADIUS
const AURA_PULSE_INTERVAL: float = 2.0
const AURA_SPEED_BUFF: float = 0.25
const AURA_DMG_BUFF: float = 0.15
const SNARE_RANGE: float = 180.0
const SNARE_COOLDOWN: float = 4.0
const SNARE_DURATION: float = 0.8
const PATROL_SPEED: float = 98.0
const RAGE_SPEED: float = 105.0
const BURNING_DISABLE_DURATION: float = 4.0

var _aura_timer: float = 0.0
var _snare_timer: float = 0.0
var _bands_disabled_timer: float = 0.0
var _aura_buffed: Array[Node] = []
var _rage_triggered: bool = false
var _patrol_target: Vector2 = Vector2.ZERO
var _patrol_timer: float = 0.0

const PATROL_INTERVAL: float = 3.5
const PATROL_RADIUS: float = 180.0


func _ready() -> void:
	super._ready()
	add_to_group(&"wrap_shift_listener")
	_patrol_target = global_position
	if EventBus.has_signal("enemy_killed"):
		EventBus.enemy_killed.connect(_on_any_enemy_killed)


func on_wrap_world_shift(shift: Vector2) -> void:
	_patrol_target += shift


## STAB-101: deckt alle Freigabe-Pfade ab (Szenenwechsel, queue_free ohne _on_died).
## _on_died trennte nur im Tod-Fall — bei Szenenwechsel blieb die Connection stehen.
func _exit_tree() -> void:
	_remove_aura_buffs()
	super._exit_tree()
	if EventBus and EventBus.enemy_killed.is_connected(_on_any_enemy_killed):
		EventBus.enemy_killed.disconnect(_on_any_enemy_killed)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_aura_timer += delta
	_snare_timer += delta
	_patrol_timer += delta
	if _bands_disabled_timer > 0.0:
		_bands_disabled_timer -= delta

	if _aura_timer >= AURA_PULSE_INTERVAL:
		_aura_timer = 0.0
		_pulse_aura()

	var player := _get_target()
	if player:
		var dist := global_position.distance_to(player.global_position)
		if _snare_timer >= SNARE_COOLDOWN and dist <= SNARE_RANGE and _bands_disabled_timer <= 0.0:
			_snare_timer = 0.0
			_apply_snare(player)

	_update_movement(delta)


func _update_movement(_delta: float) -> void:
	var base_spd := enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else PATROL_SPEED
	var speed := base_spd * (RAGE_SPEED / PATROL_SPEED) if _rage_triggered else base_spd
	if _patrol_timer >= PATROL_INTERVAL:
		_patrol_timer = 0.0
		var angle := randf() * TAU
		_patrol_target = global_position + Vector2(cos(angle), sin(angle)) * randf_range(60.0, PATROL_RADIUS)

	var dir := (_patrol_target - global_position)
	if dir.length() > 8.0:
		velocity = dir.normalized() * speed * move_speed_multiplier + knockback_velocity
	else:
		velocity = knockback_velocity
	if velocity != Vector2.ZERO:
		move_with_fast_path(velocity, _delta, false)


func _pulse_aura() -> void:
	_remove_aura_buffs()
	# Burning loescht die Motivations-Aura komplett
	if _bands_disabled_timer > 0.0:
		return
	for enemy in EnemyQueryCache.get_enemies():
		if enemy == self or not is_instance_valid(enemy):
			continue
		if global_position.distance_squared_to(enemy.global_position) <= AURA_RADIUS_SQ:
			enemy.move_speed_multiplier += AURA_SPEED_BUFF
			enemy.outgoing_damage_multiplier += AURA_DMG_BUFF
			_aura_buffed.append(enemy)


func _remove_aura_buffs() -> void:
	for enemy in _aura_buffed:
		if is_instance_valid(enemy):
			enemy.move_speed_multiplier -= AURA_SPEED_BUFF
			enemy.outgoing_damage_multiplier -= AURA_DMG_BUFF
	_aura_buffed.clear()


func _apply_snare(player: Node) -> void:
	## Stop player movement briefly
	if player.has_method("stun"):
		player.stun(SNARE_DURATION)
	elif player.get("velocity") != null:
		## Fallback: zero velocity for duration via tween
		var tween := create_tween()
		player.velocity = Vector2.ZERO
		tween.tween_property(player, "velocity", Vector2.ZERO, SNARE_DURATION)


func _trigger_rage_barrage() -> void:
	if _rage_triggered or not is_inside_tree():
		return
	_rage_triggered = true
	_snare_timer = SNARE_COOLDOWN
	var player := _get_target()
	if not player:
		return
	## 3x widerstandsband in 2s
	for i in range(3):
		if not is_instance_valid(self) or not is_inside_tree():
			return
		await get_tree().create_timer(i * 0.65).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if health_component and health_component.is_dead:
			return
		if is_instance_valid(player):
			_apply_snare(player)


func _on_any_enemy_killed(_enemy: Node, _pos: Vector2) -> void:
	if CoopManager._active and not is_multiplayer_authority():
		return
	if EnemyQueryCache.get_enemies().size() <= 1:
		_trigger_rage_barrage()


func _on_hit_received(damage: float, knockback: float, dir: Vector2, source: Node) -> void:
	super._on_hit_received(damage, knockback, dir, source)
	## Check BURNING — disables bands
	if has_status(StatusEffectData.StatusType.BURNING):
		_bands_disabled_timer = BURNING_DISABLE_DURATION
		_snare_timer = 0.0


func _on_died() -> void:
	_remove_aura_buffs()
	## STAB-101: Disconnect erfolgt zentral in _exit_tree (deckt auch Nicht-Tod-Freigabe ab).
	super._on_died()
