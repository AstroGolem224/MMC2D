## cl_krypto_miner_zone.gd
## Statische Slow-Zone des Krypto-Miners. Haelt 3.5s, verlangsamt Spieler auf 40%.
## Verhindert Dashes solange der Spieler drin ist.
class_name ClKryptoMinerZone
extends Area2D

const DURATION: float = 3.5
const SLOW_FACTOR: float = 0.4
const _DASH_LOCK_META: StringName = &"_krypto_dash_locks"

var _affected_players: Array[Node] = []
var _timer: float = DURATION


func _ready() -> void:
	z_as_relative = false
	z_index = -4095
	collision_layer = 0
	collision_mask = 2  # Layer 2: PlayerBody
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_start_fade_out()


func _exit_tree() -> void:
	_release_player()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_release_player()
		queue_free()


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
