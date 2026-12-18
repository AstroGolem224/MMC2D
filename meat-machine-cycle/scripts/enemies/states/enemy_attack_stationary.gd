extends State
## Printer Jam: Stationaerer Ranged-Burst. Kein Movement.
## Uebergang zurueck zu Idle wenn Spieler zu weit.

var _enemy: EnemyBase
var _attack_timer: float = 0.0
var _burst_count: int = 0
var _burst_timer: float = 0.0
const BURST_SIZE: int = 3
const BURST_INTERVAL: float = 0.15


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	_attack_timer = 0.0
	_burst_count = 0


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	_enemy.velocity = _enemy.knockback_velocity
	# Nur bewegen wenn Knockback aktiv. Bei velocity==0 löst move_and_slide nur
	# Überlappungen mit anderen (deckungsgleich gespawnten) Gegnern auf → degenerierte
	# Kollisions-Normalen → "Vector2 cannot be normalized"-Spam. Stationär = kein Move nötig.
	if _enemy.velocity.length_squared() > 0.01:
		_enemy.move_and_slide()

	var dist_sq := _enemy.get_distance_squared_to_player()
	var attack_range: float = _enemy.enemy_data.attack_range if _enemy.enemy_data else 400.0

	if dist_sq > (attack_range * 1.5) * (attack_range * 1.5):
		finished.emit("Idle", {})
		return

	if not _enemy.can_attack or _enemy.is_target_stealthed():
		_burst_count = 0
		return

	if _burst_count > 0:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_fire_projectile()
			_burst_count -= 1
			_burst_timer = BURST_INTERVAL
		return

	_attack_timer -= delta
	if _attack_timer <= 0.0 and dist_sq <= attack_range * attack_range:
		_burst_count = BURST_SIZE
		_burst_timer = 0.0
		_attack_timer = _enemy.enemy_data.attack_cooldown if _enemy.enemy_data else 2.0


func _fire_projectile() -> void:
	if not _enemy or not is_instance_valid(_enemy.target) or not _enemy.can_attack or _enemy.is_target_stealthed():
		return
	var proj_scene: PackedScene
	if _enemy.enemy_data and _enemy.enemy_data.projectile_scene:
		proj_scene = _enemy.enemy_data.projectile_scene
	else:
		proj_scene = preload("res://scenes/weapons/enemy_projectile.tscn")
	if not proj_scene:
		return
	# R3-PERF-01: Gegner-Projektile poolen; Fallback auf instantiate bei Nicht-Projectile-Scene.
	var proj: Node2D = Projectile.acquire(proj_scene)
	if proj == null:
		proj = proj_scene.instantiate()
	if not EnemyBase.spawn_into_scene(_enemy.get_tree(), proj):
		return
	proj.global_position = _enemy.global_position
	var dir := _enemy.get_direction_to_player()
	var dmg: float = (_enemy.enemy_data.damage_on_contact if _enemy.enemy_data else 12.0) * _enemy.outgoing_damage_multiplier
	if proj.has_method("launch"):
		proj.launch(dir, dmg, 200.0)
