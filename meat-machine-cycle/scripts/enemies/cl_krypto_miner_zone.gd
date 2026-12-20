## cl_krypto_miner_zone.gd
## Statische Slow-Zone des Krypto-Miners. Haelt 3.5s, verlangsamt Spieler auf 40%.
## Verhindert Dashes solange der Spieler drin ist.
class_name ClKryptoMinerZone
extends Area2D

const DURATION: float = 3.5
const SLOW_FACTOR: float = 0.4
const _DASH_LOCK_META: StringName = &"_krypto_dash_locks"

const _SCAN_INTERVAL: float = 0.1
const _MAX_ACTIVE: int = 16
static var _active: Array[ClKryptoMinerZone] = []

var _affected_players: Array[Node] = []
var _timer: float = DURATION
var _scan_accum: float = 0.0
var _radius_sq: float = 4900.0


static func clear_registry() -> void:
	_active.clear()


func _ready() -> void:
	z_as_relative = false
	z_index = -4095
	collision_layer = 0
	collision_mask = 2  # Layer 2: PlayerBody
	monitoring = false
	monitorable = false
	var r := 56.0
	for ch in get_children():
		if ch is CollisionShape2D:
			var col := ch as CollisionShape2D
			if col.shape is CircleShape2D:
				r = (col.shape as CircleShape2D).radius
			col.disabled = true
	_radius_sq = (r + 14.0) * (r + 14.0)
	var i := _active.size() - 1
	while i >= 0:
		var z := _active[i]
		if not is_instance_valid(z) or not z.is_inside_tree() or z.is_queued_for_deletion():
			_active.remove_at(i)
		i -= 1
	while _active.size() >= _MAX_ACTIVE:
		var oldest: ClKryptoMinerZone = _active.pop_front()
		if is_instance_valid(oldest) and not oldest.is_queued_for_deletion():
			oldest._release_player()
			oldest.queue_free()
	_active.append(self)
	_start_fade_out()


func _exit_tree() -> void:
	_active.erase(self)
	_release_player()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_release_player()
		queue_free()
		return
	if CoopManager.should_simulate():
		_scan_accum += delta
		if _scan_accum >= _SCAN_INTERVAL:
			_scan_accum = 0.0
			var live := EnemyBase.get_live_players()
			var my_pos := global_position
			var i := _affected_players.size() - 1
			while i >= 0:
				var p := _affected_players[i]
				if not is_instance_valid(p) or not EnemyBase.is_live_player(p) or not (p is Node2D) \
						or my_pos.distance_squared_to((p as Node2D).global_position) > _radius_sq:
					_on_body_exited(p)
				i -= 1
			for lp: Node2D in live:
				if my_pos.distance_squared_to(lp.global_position) <= _radius_sq:
					_on_body_entered(lp)


func _on_body_entered(body: Node) -> void:
	if not CoopManager.should_simulate():
		return
	if not is_instance_valid(body) or not body.is_in_group("player") or not EnemyBase.is_live_player(body) or body in _affected_players:
		return
	_affected_players.append(body)
	var st: CharacterStats = body.get("stats") as CharacterStats
	if st:
		st.move_speed *= SLOW_FACTOR
	var locks: int = int(body.get_meta(_DASH_LOCK_META, 0)) + 1
	body.set_meta(_DASH_LOCK_META, locks)
	body.set("dash_disabled", true)


func _on_body_exited(body: Node) -> void:
	if body not in _affected_players:
		return
	_release_single_player(body)
	_affected_players.erase(body)


func _release_single_player(p: Node) -> void:
	if not is_instance_valid(p):
		return
	var st: CharacterStats = p.get("stats") as CharacterStats
	if st:
		st.move_speed /= SLOW_FACTOR
	var locks: int = maxi(0, int(p.get_meta(_DASH_LOCK_META, 1)) - 1)
	p.set_meta(_DASH_LOCK_META, locks)
	if locks == 0:
		p.set("dash_disabled", false)


func _release_player() -> void:
	for p in _affected_players:
		_release_single_player(p)
	_affected_players.clear()


func _start_fade_out() -> void:
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	modulate.a *= vfx_scale
	var tween := create_tween().bind_node(self)
	tween.tween_interval(DURATION * 0.6)
	tween.tween_property(self, "modulate:a", 0.0, DURATION * 0.4)
