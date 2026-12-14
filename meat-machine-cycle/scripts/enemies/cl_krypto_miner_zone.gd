## cl_krypto_miner_zone.gd
## Statische Slow-Zone des Krypto-Miners. Haelt 3.5s, verlangsamt Spieler auf 40%.
## Verhindert Dashes solange der Spieler drin ist.
class_name ClKryptoMinerZone
extends Area2D

const DURATION: float = 3.5
const SLOW_FACTOR: float = 0.4

var _player: Node = null
var _orig_speed: float = 0.0
var _timer: float = DURATION


func _ready() -> void:
	z_as_relative = false
	z_index = -4095
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_start_fade_out()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_release_player()
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player = body
		var st: CharacterStats = body.get("stats") as CharacterStats
		if st:
			_orig_speed = st.move_speed
			st.move_speed = _orig_speed * SLOW_FACTOR
			body.set("dash_disabled", true)


func _on_body_exited(body: Node) -> void:
	if body == _player:
		_release_player()


func _release_player() -> void:
	if not is_instance_valid(_player):
		_player = null
		return
	var st: CharacterStats = _player.get("stats") as CharacterStats
	if st:
		st.move_speed = _orig_speed
	_player.set("dash_disabled", false)
	_player = null


func _start_fade_out() -> void:
	var tween := create_tween()
	tween.tween_interval(DURATION * 0.6)
	tween.tween_property(self, "modulate:a", 0.0, DURATION * 0.4)
