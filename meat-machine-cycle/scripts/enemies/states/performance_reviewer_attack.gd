extends State
## Performance Reviewer Attack — 3er-Burst Projektile mit Ziel-Laserlinien-Telegraph.
## GDD: vor jedem Schuss projiziert er drei hauchduenne, rote Ziel-Laserlinien auf den
## Spieler, die sich vor dem Feuern in Sekundenbruchteilen verengen.

var _enemy: EnemyBase
var _attack_timer: float = 0.0
var _burst_count: int = 0
var _burst_timer: float = 0.0
const BURST_SIZE: int = 3
const BURST_INTERVAL: float = 0.12

const TELEGRAPH_TIME: float = 0.45
const TELEGRAPH_SPREAD_DEG: float = 18.0
var _telegraphing: bool = false
var _telegraph_timer: float = 0.0
var _telegraph_lines: Array[Line2D] = []
var _line_len: float = 220.0


func enter(_prev: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	_attack_timer = 0.0
	_burst_count = 0
	_telegraphing = false
	_clear_telegraph()


func exit() -> void:
	_telegraphing = false
	_clear_telegraph()


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	var dist_sq := _enemy.get_distance_squared_to_player()
	var attack_range: float = _enemy.enemy_data.attack_range if _enemy.enemy_data else 220.0

	if dist_sq > (attack_range * 2.0) * (attack_range * 2.0) or not _enemy.has_line_of_sight_to_player():
		_telegraphing = false
		_clear_telegraph()
		finished.emit("Chase", {})
		return

	# Distanz halten (kiten)
	if dist_sq < 10000.0:
		_enemy.velocity = -_enemy.get_direction_to_player() * 120.0 + _enemy.knockback_velocity
	else:
		_enemy.velocity = _enemy.knockback_velocity
	if _enemy.velocity != Vector2.ZERO:
		_enemy.move_with_fast_path(_enemy.velocity, delta, false)

	if not _enemy.can_attack or _enemy.is_target_stealthed():
		_telegraphing = false
		_burst_count = 0
		_clear_telegraph()
		return

	# Telegraph-Phase: Linien verengen sich auf den Spieler, dann feuern.
	if _telegraphing:
		_telegraph_timer -= delta
		var progress := 1.0 - clampf(_telegraph_timer / TELEGRAPH_TIME, 0.0, 1.0)
		_update_telegraph(progress)
		if _telegraph_timer <= 0.0:
			_telegraphing = false
			_clear_telegraph()
			_burst_count = BURST_SIZE
			_burst_timer = 0.0
		return

	# Burst-Phase
	if _burst_count > 0:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_fire_projectile()
			_burst_count -= 1
			_burst_timer = BURST_INTERVAL
		return

	# Bereit? → Telegraph starten
	_attack_timer -= delta
	if _attack_timer <= 0.0 and dist_sq <= attack_range * attack_range:
		_line_len = attack_range
		_start_telegraph()
		var cd: float = _enemy.enemy_data.attack_cooldown if _enemy.enemy_data else 1.0
		_attack_timer = cd


func _start_telegraph() -> void:
	_clear_telegraph()
	_telegraphing = true
	_telegraph_timer = TELEGRAPH_TIME
	for _i in 3:
		var ln := Line2D.new()
		ln.width = 1.5
		ln.default_color = Color(1.0, 0.15, 0.15, 0.25)
		ln.z_index = 5
		_enemy.add_child(ln)
		_telegraph_lines.append(ln)
	_update_telegraph(0.0)


## progress 0→1: Spread verengt sich auf 0, Linien werden kraeftiger.
func _update_telegraph(progress: float) -> void:
	if not _enemy or not is_instance_valid(_enemy):
		return
	var base := _enemy.get_direction_to_player().angle()
	var spread := deg_to_rad(TELEGRAPH_SPREAD_DEG) * (1.0 - progress)
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	var offsets := [-1.0, 0.0, 1.0]
	for i in _telegraph_lines.size():
		var ln := _telegraph_lines[i]
		if not is_instance_valid(ln):
			continue
		var a: float = base + offsets[i] * spread
		ln.points = PackedVector2Array([Vector2.ZERO, Vector2(cos(a), sin(a)) * _line_len])
		ln.default_color.a = lerpf(0.25, 0.95, progress) * vfx_scale


func _exit_tree() -> void:
	_clear_telegraph()


func _clear_telegraph() -> void:
	for ln in _telegraph_lines:
		if is_instance_valid(ln):
			ln.queue_free()
	_telegraph_lines.clear()


func _fire_projectile() -> void:
	if not _enemy or not is_instance_valid(_enemy.target) or not _enemy.can_attack or _enemy.is_target_stealthed():
		return
	var ps := preload("res://scenes/weapons/enemy_projectile.tscn") as PackedScene
	var proj: Node2D = Projectile.acquire(ps)
	if proj == null:
		proj = ps.instantiate()
	if not EnemyBase.spawn_into_scene(_enemy.get_tree(), proj):
		return
	proj.global_position = _enemy.global_position
	var dir := _enemy.get_direction_to_player()
	var dmg: float = (_enemy.enemy_data.damage_on_contact if _enemy.enemy_data else 10.0) * _enemy.outgoing_damage_multiplier
	if proj.has_method("launch"):
		proj.launch(dir, dmg, 200.0)
